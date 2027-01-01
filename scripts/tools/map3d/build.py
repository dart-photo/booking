#!/usr/bin/env python3
"""Turns the files of fetch.py into map tiles: build/map3d/out/<release>/<city>/<z>/<x>/<y>.pbf (gzip).

    python build.py [--jobs 6] [--only hn:6502/3606,...]     tiles, then the report
"""
import argparse
import gzip
import json
import math
import shutil
import subprocess
import sys

import duckdb
import mapbox_vector_tile as mvt
import numpy as np
import shapely
import shapely.affinity
from mapbox_vector_tile.encoder import on_invalid_geometry_make_valid
from pyproj import Transformer
from rasterio.features import rasterize
from affine import Affine

import landmarks
from config import BLOCK_Z, CITIES, CREDIT, EPSG, GOOGLE_PRESENCE, OVERTURE, TILE_Z, WORK
from rules import FLOOR_M, pick_height, short, soft_colour, tile_box, tile_of, usable

OUT = WORK / 'out'
RELEASE = OVERTURE.rsplit('/', 1)[1]
# Steps across a tile: 0.14 m at zoom 15, so that railings and cables keep their shape.
EXTENT = {14: 4096, 15: 8192}
SLOPED = {'hipped', 'pyramidal', 'gabled', 'dome', 'onion', 'round', 'half_hipped', 'gambrel', 'mansard'}
POINTED = {'pyramidal', 'dome', 'onion', 'round'}
TO_M = Transformer.from_crs(4326, EPSG, always_xy=True)


def metres(g):
    return shapely.transform(g, lambda c: np.column_stack(TO_M.transform(c[:, 0], c[:, 1])))


def degrees(g):
    return shapely.transform(g, lambda c: np.column_stack(TO_M.transform(c[:, 0], c[:, 1], direction='INVERSE')))


def polygons(g):
    return [p for p in shapely.get_parts(g if g.is_valid else shapely.make_valid(g)) if p.geom_type == 'Polygon' and p.area > 1]


def google_heights(geo, a, at, res):
    """Mean height Google sees over each footprint; nan where it sees no building."""
    if not len(geo):
        return np.zeros(0)
    x0, y1 = at
    hh, pp = a.astype('float32')
    n = len(geo)
    label = rasterize(((g, i + 1) for i, g in enumerate(geo)), out_shape=hh.shape,
                      transform=Affine(res, 0, x0, 0, -res, y1), dtype='int32')
    seen = (label > 0) & (pp > GOOGLE_PRESENCE) & np.isfinite(hh)
    count = np.bincount(label[seen], minlength=n + 1)[1:]
    total = np.bincount(label[seen], weights=hh[seen], minlength=n + 1)[1:]
    with np.errstate(all='ignore'):
        h = np.where(count > 0, total / count, np.nan)
    # A small house can miss every cell centre: take the cell it stands on.
    missed = np.bincount(label[label > 0], minlength=n + 1)[1:] == 0
    c = shapely.point_on_surface(geo)
    col, row = ((shapely.get_x(c) - x0) / res).astype(int), ((y1 - shapely.get_y(c)) / res).astype(int)
    i = np.where(missed & (row >= 0) & (col >= 0) & (row < hh.shape[0]) & (col < hh.shape[1]))[0]
    h[i] = np.where(pp[row[i], col[i]] > GOOGLE_PRESENCE, hh[row[i], col[i]], np.nan)
    return h


def roof(g, base, top, shape, rise, props):
    """A body and slabs that step in: as near to a sloped roof as extrusion gets."""
    out = [(g, dict(props, b=base, h=top - rise))]
    box = np.array(g.minimum_rotated_rectangle.exterior.coords)
    width = min(np.hypot(*np.diff(box[:3], axis=0).T))
    n = 4
    for i in range(n):
        t = (i + .5) / n
        if shape in ('dome', 'onion', 'round'):
            t = 1 - math.sqrt(1 - t * t)
        s = (shapely.affinity.scale(g, 1 - t, 1 - t, origin=g.centroid) if shape in POINTED
             else g.buffer(-width / 2 * t * .92, join_style='mitre'))
        out += [(p, dict(props, b=top - rise + rise * i / n, h=top - rise + rise * (i + 1) / n, r=1)) for p in polygons(s)]
    return out


def solid(g, base, top, r, props, detail):
    """One building or part as features, with its roof when it is known and [detail] is asked for."""
    shape, rise = r.get('roof_shape'), r.get('roof_height')
    if detail and shape in SLOPED:
        rise = min(rise if usable(rise) else min((top - base) * .35, 3.5), (top - base) * .8)
        return roof(g, base, top, shape, rise, props)
    return [(g, dict(props, b=base, h=top))]


def tree(x, y, height, crown):
    """Trunk, crown and a smaller crown on top. Unknown sizes vary a little, always the same way for a place."""
    r = crown / 2 if usable(crown) else 2.4 + (x * 7 + y * 3) % 1.4
    h = height if usable(height) else 7 + (x * 3 + y * 5) % 3.5
    p = shapely.Point(x, y)
    return [(p.buffer(.3, quad_segs=1), dict(b=0, h=h * .45, t=1)),
            (p.buffer(r, quad_segs=2), dict(b=h * .4, h=h * .8)),
            (p.buffer(r * .62, quad_segs=2), dict(b=h * .8, h=h))]


def number(v):
    try:
        return float(str(v).split()[0])
    except (ValueError, IndexError):
        return None


def rows(city, name, box):
    w, s, e, n = box
    r = duckdb.sql(f"select * from '{WORK / city / (name + '.parquet')}' where x between {w} and {e} and y between {s} and {n}")
    cols = r.columns
    return [dict(zip(cols, v)) for v in r.fetchall()]


def block_features(city, block):
    """(buildings with roofs, buildings without, trees, counts) of one block, in metres."""
    pad = .002
    w, s, e, n = tile_box(*block, BLOCK_Z)
    near = (w - pad, s - pad, e + pad, n + pad)
    k = np.load(WORK / city / f'g_{block[0]}_{block[1]}.npz')
    west, south, east, north = CITIES[city]

    def mine(g):
        c = degrees(shapely.points(g.centroid.x, g.centroid.y))
        return tile_of(c.x, c.y, BLOCK_Z) == block and west <= c.x <= east and south <= c.y <= north

    models = landmarks.models(city)
    cleared = shapely.STRtree([c for _, c in models])

    def replaced(g):
        return any(g.intersection(models[i][1]).area > .5 * g.area for i in cleared.query(g))

    parts = []
    for r in rows(city, 'parts', near):
        g = metres(shapely.from_wkb(bytes(r['g'])))
        top = r['height'] if usable(r['height']) else (r['num_floors'] or 0) * FLOOR_M
        base = r['min_height'] if usable(r['min_height']) else (r['min_floor'] or 0) * FLOOR_M
        if top > base and not replaced(g):
            parts += [(p, base, top, r) for p in polygons(g)]
    part_tree = shapely.STRtree([p[0] for p in parts])

    fine, plain, count = [], [], dict(osm=0, floors=0, google=0, none=0, parts=0, landmarks=0, trees=0)
    B = rows(city, 'buildings', near)
    G = metres(shapely.from_wkb([bytes(r['g']) for r in B])) if B else np.array([])
    for g, r, seen in zip(G, B, google_heights(G, k['a'], k['at'], 2.0)):
        if not mine(g) or replaced(g):
            continue
        shapes = polygons(g)
        area = sum(p.area for p in shapes)
        if not area:
            continue
        # Its parts say more than its outline when they cover it, or reach its full height.
        over = [(parts[i], sum(p.intersection(parts[i][0]).area for p in shapes)) for i in part_tree.query(g)]
        tallest = max([q[2] for q, a in over if a > .5 * q[0].area], default=0)
        if sum(a for _, a in over) > .5 * area or (usable(r['height']) and tallest >= .8 * r['height']):
            count['parts'] += 1
            continue
        top, source = pick_height(r['height'], r['num_floors'], seen)
        count[source] += 1
        base = r['min_height'] if usable(r['min_height']) and r['min_height'] < top else 0
        colour = soft_colour(r['colour'])
        props = dict(c=colour) if colour else {}
        for p in shapes:
            fine += solid(p, base, top, r, props, True)
            plain += solid(p, base, top, r, props, False)
    for p, base, top, r in parts:
        if mine(p):
            colour = soft_colour(r['colour'])
            props = dict(c=colour) if colour else {}
            fine += solid(p, base, top, r, props, True)
            plain += solid(p, base, top, r, props, False)
    for solids, _ in models:
        own = [(g, p) for g, p in solids if mine(g)]
        count['landmarks'] += bool(own)
        fine += own
        plain += own

    trees = []
    for r in rows(city, 'trees', near):
        g = metres(shapely.from_wkb(bytes(r['g'])))
        at = [g] if g.geom_type == 'Point' else [g.interpolate(d) for d in np.arange(0, g.length, 8)] if g.geom_type == 'LineString' else []
        for p in at:
            if mine(p):
                trees += tree(p.x, p.y, number(r['height']), number(r['crown']))
                count['trees'] += 1
    return fine, plain, trees, count


def tidy(p):
    q = dict(p, h=short(p['h']))
    if short(p['b']):
        q['b'] = short(p['b'])
    else:
        q.pop('b')
    return q


def write_tiles(folder, z, layers):
    """[layers] is {name: [(geometry in metres, properties)]}; a feature goes into the tile of its centre."""
    n = 2 ** z
    tiles = {}
    for name, feats in layers.items():
        if not feats:
            continue
        geo = degrees(np.array([g for g, _ in feats]))

        def world(c):
            y = (1 - np.arcsinh(np.tan(np.radians(c[:, 1]))) / math.pi) / 2
            return np.column_stack([(c[:, 0] + 180) / 360 * n, y * n])
        geo = shapely.transform(geo, world)
        home = np.floor(shapely.get_coordinates(shapely.centroid(geo))).astype(int)
        for g, (x, y), (_, p) in zip(geo, home, feats):
            tiles.setdefault((int(x), int(y)), {}).setdefault(name, []).append(dict(
                geometry=shapely.transform(g, lambda c: np.round((c - [x, y]) * EXTENT[z])), properties=tidy(p)))
    sizes = []
    for (x, y), by_name in tiles.items():
        data = gzip.compress(mvt.encode(
            [dict(name=k, features=v) for k, v in by_name.items()],
            default_options=dict(y_coord_down=True, extents=EXTENT[z], on_invalid_geometry=on_invalid_geometry_make_valid)), 9, mtime=0)
        out = folder / str(z) / str(x) / f'{y}.pbf'
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_bytes(data)
        sizes.append(len(data))
    return sizes


def build_block(city, block):
    fine, plain, trees, count = block_features(city, block)
    folder = OUT / RELEASE / city
    sizes = {14: write_tiles(folder, 14, dict(building=plain)),
             15: write_tiles(folder, 15, dict(building=fine, tree=trees))}
    return dict(city=city, block=block, count=count, sizes=sizes)


def all_blocks():
    from fetch import blocks
    return [(c, b) for c in CITIES for b in blocks(c)]


def main():
    a = argparse.ArgumentParser()
    a.add_argument('--jobs', type=int, default=6)
    a.add_argument('--only', help='blocks to build, city:x/y, separated by commas')
    a.add_argument('--shard', help=argparse.SUPPRESS)
    a = a.parse_args()
    if a.shard:
        for item in a.shard.split(','):
            city, at = item.split(':')
            print(json.dumps(build_block(city, tuple(map(int, at.split('/'))))), flush=True)
        return
    todo = a.only.split(',') if a.only else [f'{c}:{b[0]}/{b[1]}' for c, b in all_blocks()]
    if not a.only and (OUT / RELEASE).exists():
        shutil.rmtree(OUT / RELEASE)
    # Heavy blocks sit side by side, so deal them out like cards.
    procs = [subprocess.Popen([sys.executable, __file__, '--shard', ','.join(todo[i::a.jobs])], stdout=subprocess.PIPE, text=True)
             for i in range(min(a.jobs, len(todo)))]
    done = [json.loads(line) for p in procs for line in p.communicate()[0].splitlines()]
    if any(p.returncode for p in procs):
        sys.exit('a block failed')
    report(done)
    write_manifest()


def report(done):
    for city in CITIES:
        mine = [d for d in done if d['city'] == city]
        if not mine:
            continue
        total = {k: sum(d['count'][k] for d in mine) for k in mine[0]['count']}
        print(city, total)
        for z in TILE_Z:
            s = sorted(v for d in mine for v in d['sizes'][str(z)])
            if s:
                print(f'  z{z}: {len(s)} tiles, {sum(s) / 1e6:.1f} MB, middle {s[len(s) // 2] // 1024} KB, largest {s[-1] // 1024} KB')


def write_manifest():
    """What the app reads first. Only this file changes in place; tiles live under their release."""
    (OUT / 'index.json').write_text(json.dumps(dict(
        version=1, credit=CREDIT, minzoom=TILE_Z[0], maxzoom=TILE_Z[1],
        cities=[dict(id=c, bounds=b, tiles=f'{RELEASE}/{c}/{{z}}/{{x}}/{{y}}.pbf') for c, b in CITIES.items()]),
        ensure_ascii=False, indent=1) + '\n')


if __name__ == '__main__':
    main()
