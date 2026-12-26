#!/usr/bin/env python3
"""Builds the app's own map style from OpenFreeMap's Liberty.

    python3 scripts/tools/build_map_style.py [liberty.json]

Reads Liberty (downloaded when no file is given), recolours it with the colours of
design-system/tokens.json, shows Vietnamese names and fewer places, and writes
app_flutter/assets/map/style.json. Sources, icons and fonts stay Liberty's, so tiles
downloaded for offline use with the Liberty address also serve this style.
"""
import json
import pathlib
import sys
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / 'app_flutter/assets/map/style.json'
LIBERTY = 'https://tiles.openfreemap.org/styles/liberty'

_colors = json.loads((ROOT / 'design-system/tokens.json').read_text())['primitive']['color']


def c(name, step=None):
    return (_colors[name][step] if step else _colors[name])['$value']


# Tints between two tokens; the map needs quieter tones than the UI has.
def mix(a, b, t):
    pa, pb = (tuple(int(x[i:i + 2], 16) for i in (1, 3, 5)) for x in (a, b))
    return '#%02X%02X%02X' % tuple(round(x + (y - x) * t) for x, y in zip(pa, pb))


WHITE = c('white')
LAND = c('sand', '50')
INK = c('forest', '800')
SOFT_INK = mix(INK, c('sand', '600'), .55)
WATER = mix(c('mint', '100'), c('blue', '500'), .16)
WATER_INK = mix(c('mint', '900'), c('blue', '500'), .45)
PARK = mix(mix(c('olive', '100'), c('mint', '100'), .3), c('olive', '300'), .22)
WOOD = mix(c('olive', '300'), c('mint', '300'), .3)
MAJOR = c('orange', '100')
MAJOR_EDGE = mix(c('orange', '300'), c('sand', '300'), .45)
MOTORWAY = mix(c('orange', '100'), c('orange', '300'), .55)
MINOR_EDGE = c('sand', '200')
PATH = mix(c('mint', '500'), c('olive', '500'), .35)
# Low houses stay in the background, towers stand out.
BUILDING = [
    'interpolate', ['linear'], ['coalesce', ['get', 'render_height'], 0],
    0, mix(c('sand', '100'), c('orange', '50'), .45),
    25, mix(c('sand', '200'), c('orange', '100'), .25),
    120, mix(c('sand', '300'), c('orange', '100'), .45),
]

NAME = ['coalesce', ['get', 'name:vi'], ['get', 'name'], ['get', 'name:latin']]
# Places that help two people find each other or that people photograph. Stops have a layer of their own.
PLACES = [
    'attraction', 'art_gallery', 'cafe', 'castle', 'cinema', 'college', 'ferry', 'garden', 'hospital',
    'library', 'lodging', 'monument', 'museum', 'park', 'parking', 'place_of_worship', 'restaurant',
    'school', 'stadium', 'theatre', 'town_hall', 'zoo',
]


def recolour(layer):
    i, paint, layout = layer['id'], layer.setdefault('paint', {}), layer.get('layout', {})
    kind = layer['type']

    if i == 'background':
        paint['background-color'] = LAND
    elif i in ('park', 'landcover_grass'):
        paint['fill-color'] = PARK
        paint['fill-opacity'] = .85 if i == 'park' else .6
        paint.pop('fill-outline-color', None)
    elif i == 'park_outline':
        paint['line-color'] = WOOD
    elif i == 'landcover_wood':
        paint.update({'fill-color': WOOD, 'fill-opacity': .4})
    elif i in ('landuse_pitch', 'landuse_track', 'landuse_cemetery'):
        paint['fill-color'] = mix(PARK, LAND, .35)
    elif i == 'landuse_school':
        paint['fill-color'] = mix(c('yellow', '100'), LAND, .5)
    elif i == 'landuse_hospital':
        paint['fill-color'] = mix(c('red', '100'), LAND, .5)
    elif i == 'landuse_residential':
        paint['fill-color'] = mix(c('sand', '100'), LAND, .4)
    elif i == 'water':
        paint['fill-color'] = WATER
    elif i.startswith('waterway') and kind == 'line':
        paint['line-color'] = WATER
    elif i == 'building':
        paint.update({'fill-color': c('sand', '100'), 'fill-outline-color': c('sand', '200')})
    elif i == 'building-3d':
        paint.update({'fill-extrusion-color': BUILDING, 'fill-extrusion-opacity': .92})
    elif kind == 'line' and i.startswith(('road_', 'bridge_', 'tunnel_')) and 'rail' not in i:
        casing, motorway = i.endswith('casing'), 'motorway' in i
        major = motorway or any(k in i for k in ('trunk', 'secondary', 'road_link', 'bridge_link', 'tunnel_link'))
        if 'path_pedestrian' in i:
            # Footpaths are what the app is about: a coloured dotted line.
            paint['line-color'] = LAND if casing else PATH
            if not casing:
                paint['line-width'] = ['interpolate', ['exponential', 1.2], ['zoom'], 14, 1, 17, 2.2, 20, 5]
                paint['line-dasharray'] = [.1, 2]
                layer['layout'] = {'line-cap': 'round', 'line-join': 'round'}
        elif casing:
            paint['line-color'] = MAJOR_EDGE if major else MINOR_EDGE
        else:
            paint['line-color'] = MOTORWAY if motorway else MAJOR if major else WHITE

    if kind != 'symbol':
        return
    if 'text-field' in layout and 'shield' not in i:
        layout['text-field'] = NAME
    if 'text-color' in paint:
        paint.update({'text-color': SOFT_INK, 'text-halo-color': WHITE, 'text-halo-width': 1.4, 'text-halo-blur': .4})
    if i.startswith('water'):
        paint.update({'text-color': WATER_INK, 'text-halo-color': WATER})
    elif i.startswith('poi_r'):
        layout['text-font'] = ['Noto Sans Regular']
        layout['text-size'] = 11.5
        layer['filter'] = ['all', layer['filter'], ['match', ['get', 'class'], PLACES, True, False]]
    elif i == 'poi_transit':
        layer['minzoom'] = 15
        layout['icon-size'] = .55
        paint['icon-opacity'] = .75
    elif i == 'label_other':
        # Numbered neighbourhoods ("Khu phố 3") repeat in every ward and help nobody.
        layer['filter'] = ['all', layer['filter'], ['!', ['in', 'khu phố', ['downcase', ['to-string', NAME]]]]]
    elif i.startswith('label_'):
        paint['text-color'] = INK
    elif i == 'highway-name-path':
        paint['text-color'] = c('mint', '700')


def main():
    if len(sys.argv) > 1:
        style = json.loads(pathlib.Path(sys.argv[1]).read_text())
    else:
        with urllib.request.urlopen(LIBERTY, timeout=30) as r:
            style = json.load(r)
    style['name'] = 'DartBooking'
    style['light'] = {'anchor': 'map', 'color': c('orange', '50'), 'intensity': .22, 'position': [1.2, 210, 35]}
    # US road signs never appear in Vietnam.
    style['layers'] = [x for x in style['layers'] if x['id'] not in ('highway-shield-us-interstate', 'road_shield_us')]
    for layer in style['layers']:
        recolour(layer)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(style, ensure_ascii=False, separators=(',', ':')) + '\n')
    print(f'{OUT.relative_to(ROOT)}: {len(style["layers"])} layers, {OUT.stat().st_size // 1024} KB')


if __name__ == '__main__':
    main()
