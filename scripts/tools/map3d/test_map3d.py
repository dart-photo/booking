"""python -m unittest test_map3d    (needs requirements.txt; no download)"""
import gzip
import math
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import mapbox_vector_tile as mvt
import numpy as np
import shapely

import build
import landmarks
import publish
from config import CITIES
from rules import pick_height, short, soft_colour, tile_box, tile_of


class Heights(unittest.TestCase):
    def test_openstreetmap_first_then_floors_then_google(self):
        self.assertEqual(pick_height(81, 10, 20), (81, 'osm'))
        self.assertEqual(pick_height(None, 10, 20), (33, 'floors'))
        self.assertEqual(pick_height(None, None, 20), (20, 'google'))
        self.assertEqual(pick_height(None, None, None), (4, 'none'))

    def test_a_zero_or_nan_is_no_height(self):
        self.assertEqual(pick_height(0, 0, math.nan), (4, 'none'))

    def test_google_is_kept_between_a_hut_and_its_own_ceiling(self):
        self.assertEqual(pick_height(None, None, .4)[0], 2.5)
        self.assertEqual(pick_height(None, None, 100)[0], 95)

    def test_whole_metres_are_written_without_a_decimal(self):
        self.assertEqual([short(4.0), short(3.14159)], [4, 3.1])
        self.assertIsInstance(short(4.0), int)

    def test_colours(self):
        self.assertEqual(soft_colour('#fff'), '#f8f4ed')
        self.assertIsNone(soft_colour('red'))
        self.assertIsNone(soft_colour(None))


class Tiles(unittest.TestCase):
    def test_a_place_is_inside_its_tile(self):
        x, y = tile_of(105.8522, 21.0285, 15)
        w, s, e, n = tile_box(x, y, 15)
        self.assertTrue(w <= 105.8522 < e and s < 21.0285 <= n)

    def test_a_feature_comes_back_at_its_place_and_height(self):
        at = build.TO_M.transform(105.8522, 21.0285)
        house = shapely.box(at[0] - 5, at[1] - 5, at[0] + 5, at[1] + 5)
        with tempfile.TemporaryDirectory() as d:
            build.write_tiles(Path(d), 15, dict(building=[(house, dict(b=0, h=12.34, c='#aabbcc'))], tree=[]))
            x, y = tile_of(105.8522, 21.0285, 15)
            tile = mvt.decode(gzip.decompress((Path(d) / f'15/{x}/{y}.pbf').read_bytes()),
                              default_options={'y_coord_down': True})
        self.assertEqual(list(tile), ['building'])
        f, = tile['building']['features']
        self.assertEqual(f['properties'], dict(h=12.3, c='#aabbcc'))
        w, s, e, n = tile_box(x, y, 15)
        lng = w + (e - w) * np.mean([p[0] for p in f['geometry']['coordinates'][0][:4]]) / tile['building']['extent']
        self.assertAlmostEqual(lng, 105.8522, places=5)

    def test_google_reads_the_mean_over_a_footprint_and_the_cell_of_a_small_one(self):
        a = np.full((2, 10, 10), np.nan, 'float32')
        a[1] = 0
        a[:, 2:5, 2:5] = [[[8]], [[.9]]]
        big, small, none = shapely.box(4, 10, 10, 16), shapely.box(4.1, 14.1, 4.4, 14.4), shapely.box(14, 2, 18, 6)
        h = build.google_heights(np.array([big, small, none]), a, (0, 20), 2.0)
        self.assertEqual(list(h[:2]), [8, 8])
        self.assertTrue(math.isnan(h[2]))

    def test_a_sloped_roof_ends_at_the_height(self):
        out = build.solid(shapely.box(0, 0, 10, 20), 0, 12, dict(roof_shape='gabled', roof_height=4), {}, True)
        self.assertEqual((out[0][1]['h'], out[-1][1]['h']), (8, 12))
        self.assertEqual(len(build.solid(shapely.box(0, 0, 10, 20), 0, 12, dict(roof_shape='gabled'), {}, False)), 1)


class Landmarks(unittest.TestCase):
    def test_every_solid_can_be_drawn_and_stands_in_its_city(self):
        for city, makers in landmarks.ALL.items():
            west, south, east, north = CITIES[city]
            for make in makers:
                solids, ground = make()
                self.assertTrue(solids and ground.is_valid, make.__name__)
                for g, p in solids:
                    self.assertTrue(g.is_valid and g.area > 0 and p['h'] > p['b'] >= 0, (make.__name__, p))
                    self.assertRegex(p['c'], '^#[0-9a-f]{6}$')
                    c = build.degrees(shapely.points(g.centroid.x, g.centroid.y))
                    self.assertTrue(west < c.x < east and south < c.y < north, make.__name__)

    def test_published_heights(self):
        top = {f.__name__: max(p['h'] for _, p in f()[0]) for makers in landmarks.ALL.values() for f in makers}
        want = dict(duc_ba=60.5, tan_dinh=52.6, ba_son=113, tran_quoc=15, thap_rua=8.8, doc_lap=26, nha_hat=26)
        self.assertEqual({k: round(top[k], 1) for k in want}, want)


class Publish(unittest.TestCase):
    index = dict(minzoom=14, maxzoom=15, cities=[dict(id='hn', bounds=[1, 2, 3, 4], tiles='r1/hn/{z}/{x}/{y}.pbf')])

    def test_the_offline_style_names_our_tiles_beside_the_base_map(self):
        style = publish.offline_style(dict(version=8, sources=dict(base={}), layers=[]), self.index, 'https://x/map3d')
        self.assertEqual(set(style['sources']), {'base', 'b3d-hn'})
        self.assertEqual(style['sources']['b3d-hn']['tiles'], ['https://x/map3d/r1/hn/{z}/{x}/{y}.pbf'])

    def test_the_index_goes_up_last_and_is_not_kept_long(self):
        with tempfile.TemporaryDirectory() as d, mock.patch.object(publish, 'OUT', Path(d)):
            tile = Path(d) / 'r1/hn/14/1/2.pbf'
            tile.parent.mkdir(parents=True)
            tile.write_bytes(b'x')
            tiles, last = publish.plan('https://x/map3d', self.index, {})
        self.assertEqual(tiles[0][0], 'map3d/r1/hn/14/1/2.pbf')
        self.assertEqual(tiles[0][2]['ContentEncoding'], 'gzip')
        self.assertEqual(last[-1][0], 'map3d/index.json')
        self.assertNotIn('immutable', last[-1][2]['CacheControl'])


if __name__ == '__main__':
    unittest.main()
