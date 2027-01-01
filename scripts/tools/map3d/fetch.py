#!/usr/bin/env python3
"""Downloads what build.py needs into build/map3d/<city>/.

    python fetch.py hn hcm          both sources; files that are already there are kept
"""
import json
import os
import sys
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor

import duckdb
import numpy as np
import rasterio
from pyproj import Transformer
from rasterio.enums import Resampling
from rasterio.windows import from_bounds

from config import BLOCK_Z, CITIES, EPSG, GOOGLE, GOOGLE_RES_M, OVERTURE, WORK
from rules import tile_box, tile_of

GDAL = dict(GDAL_DISABLE_READDIR_ON_OPEN='EMPTY_DIR', GDAL_HTTP_MULTIPLEX='YES', GDAL_HTTP_MAX_RETRY=5,
            GDAL_HTTP_RETRY_DELAY=1, VSI_CACHE='TRUE')
TO_M = Transformer.from_crs(4326, EPSG, always_xy=True)
MARGIN_M = 150  # a house belongs to the block of its centre and may reach into the next one


def blocks(city):
    w, s, e, n = CITIES[city]
    (x0, y0), (x1, y1) = tile_of(w, n, BLOCK_Z), tile_of(e, s, BLOCK_Z)
    return [(x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)]


def connect():
    """DuckDB does not read the proxy variables the way curl does."""
    home = WORK / 'duckdb'
    home.mkdir(parents=True, exist_ok=True)
    c = duckdb.connect(config={'home_directory': str(home), 'extension_directory': str(home / 'ext')})
    p = urllib.parse.urlparse(os.environ.get('HTTPS_PROXY') or os.environ.get('HTTP_PROXY') or '')
    if p.hostname:
        for k, v in (('http_proxy', f'{p.hostname}:{p.port}'), ('http_proxy_username', p.username or ''),
                     ('http_proxy_password', p.password or '')):
            c.execute(f"SET {k}='{v}'")
    c.execute("INSTALL httpfs;LOAD httpfs;INSTALL spatial;LOAD spatial;SET s3_region='us-west-2';SET threads=16")
    return c


COLUMNS = {
    'buildings/type=building': "id,height,num_floors,min_height,facade_color colour,roof_shape,roof_height,"
                               "names.primary as name,sources[1].dataset as source",
    'buildings/type=building_part': "id,building_id,height,num_floors,min_height,min_floor,facade_color colour,"
                                    "roof_shape,roof_height",
    'base/type=land': "id,class,source_tags['height'] height,source_tags['diameter_crown'] crown",
}


def overture(c, what, name, only='true'):
    """One file per city. The files that touch a city are found from their statistics first."""
    todo = [x for x in CITIES if x in ARGS and not (WORK / x / f'{name}.parquet').exists()]
    if not todo:
        return
    src = f'{OVERTURE}/theme={what}/*.parquet'
    stats = c.cursor().execute(f"""
        select file_name, row_group_id,
          min(case when path_in_schema='bbox, xmin' then stats_min::double end),
          min(case when path_in_schema='bbox, ymin' then stats_min::double end),
          max(case when path_in_schema='bbox, xmin' then stats_max::double end),
          max(case when path_in_schema='bbox, ymin' then stats_max::double end)
        from parquet_metadata('{src}') where path_in_schema in ('bbox, xmin','bbox, ymin') group by 1,2""").fetchall()

    def one(city):
        w, s, e, n = CITIES[city]
        files = sorted({r[0] for r in stats if r[2] < e and r[3] < n and r[4] > w and r[5] > s})
        out = WORK / city / f'{name}.parquet'
        tmp = out.with_suffix('.tmp')
        count = c.cursor().execute(f"""copy (select {COLUMNS[what]}, ST_AsWKB(geometry) g, bbox.xmin x, bbox.ymin y
            from read_parquet({files}, hive_partitioning=false)
            where bbox.xmin between {w} and {e} and bbox.ymin between {s} and {n} and {only})
            to '{tmp}' (format parquet)""").fetchone()[0]
        tmp.rename(out)
        print(city, name, count, flush=True)
    with ThreadPoolExecutor(2) as ex:
        list(ex.map(one, todo))


def google(city):
    """Height and presence of Google's grid, one file per block."""
    m = json.loads(MANIFEST.read_text())
    prefix = m['uriPrefix'].replace('gs://', '/vsicurl/https://storage.googleapis.com/')
    tiles = [(t['affineTransform']['translateX'], t['affineTransform']['translateY'],
              t['dimensions']['width'] * .5, t['dimensions']['height'] * .5, prefix + t['uris'][0])
             for s in m['tilesets'] for t in s['sources']]

    def block(b):
        out = WORK / city / f'g_{b[0]}_{b[1]}.npz'
        if out.exists():
            return
        w, s, e, n = tile_box(*b, BLOCK_Z)
        px, py = TO_M.transform([w, w, e, e], [s, n, s, n])
        r = GOOGLE_RES_M
        x0, y0, x1, y1 = (round(v / r) * r for v in
                          (min(px) - MARGIN_M, min(py) - MARGIN_M, max(px) + MARGIN_M, max(py) + MARGIN_M))
        a = np.full((2, round((y1 - y0) / r), round((x1 - x0) / r)), np.nan, 'float32')
        for tx, ty, tw, th, url in tiles:
            left, bottom, right, top = max(x0, tx), max(y0, ty - th), min(x1, tx + tw), min(y1, ty)
            c0, c1, r0, r1 = (round(v / r) for v in (left - x0, right - x0, y1 - top, y1 - bottom))
            if c1 <= c0 or r1 <= r0:
                continue
            with rasterio.Env(**GDAL), rasterio.open(url) as d:
                v = d.read([2, 3], window=from_bounds(left, bottom, right, top, d.transform),
                           out_shape=(2, r1 - r0, c1 - c0), resampling=Resampling.nearest)
            v[v == -99] = np.nan
            np.copyto(a[:, r0:r1, c0:c1], v, where=np.isnan(a[:, r0:r1, c0:c1]))
        tmp = out.with_suffix('.tmp.npz')
        np.savez_compressed(tmp, a=a.astype('float16'), at=(x0, y1))
        tmp.rename(out)
    todo = blocks(city)
    with ThreadPoolExecutor(10) as ex:
        for i, _ in enumerate(ex.map(block, todo), 1):
            if i % 10 == 0 or i == len(todo):
                print(city, 'google', f'{i}/{len(todo)}', flush=True)


MANIFEST = WORK / 'google.json'
ARGS = sys.argv[1:] or list(CITIES)
if __name__ == '__main__':
    for city in ARGS:
        (WORK / city).mkdir(parents=True, exist_ok=True)
    # Once, before the cities start side by side.
    if not MANIFEST.exists():
        urllib.request.urlretrieve(GOOGLE, MANIFEST.with_suffix('.tmp'))
        MANIFEST.with_suffix('.tmp').rename(MANIFEST)
    con = connect()
    with ThreadPoolExecutor(5) as pool:
        jobs = [pool.submit(overture, con, 'buildings/type=building', 'buildings', 'coalesce(not is_underground,true)'),
                pool.submit(overture, con, 'buildings/type=building_part', 'parts', 'coalesce(not is_underground,true)'),
                pool.submit(overture, con, 'base/type=land', 'trees', "class in ('tree','tree_row')")]
        jobs += [pool.submit(google, city) for city in ARGS]
        for j in jobs:
            j.result()
