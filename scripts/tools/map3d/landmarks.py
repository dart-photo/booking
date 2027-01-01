"""Famous places that OpenStreetMap and Google draw as a flat block, modelled from boxes.

Places, outlines and directions come from OpenStreetMap; the heights in the comments from published figures.
Everything else (width of a tower, height of a wing) is an estimate that keeps the place recognisable.

A model works in metres around its centre: +y is where the front looks, +x is to the right of somebody
standing inside and looking out. `clear` is the ground on which the model replaces the ordinary buildings.
"""
import math

import numpy as np
import shapely
import shapely.ops
from pyproj import Transformer

from config import EPSG

TO_M = Transformer.from_crs(4326, EPSG, always_xy=True)
BRICK, ROSE, YELLOW, CREAM = '#cf9478', '#eab0ae', '#ecd08c', '#f0e3c0'
WHITE, STONE, TILE, RED, STEEL, GREY = '#f3eee4', '#cfc6b4', '#b9836a', '#cc6249', '#98a39e', '#b7b4aa'


class Model:
    def __init__(self, lat, lng, front):
        self.x0, self.y0 = TO_M.transform(lng, lat)
        a = math.radians(front)
        self.fx, self.fy = math.sin(a), math.cos(a)
        self.solids, self.ground = [], shapely.Polygon()

    def _place(self, g):
        def move(c):
            x, y = c[:, 0], c[:, 1]
            return np.column_stack([self.x0 + x * self.fy + y * self.fx, self.y0 - x * self.fx + y * self.fy])
        return shapely.transform(g, move)

    def shape(self, g, b, h, c):
        self.solids.append((self._place(g), dict(b=b, h=h, c=c)))

    def box(self, x, y, w, d, b, h, c):
        self.shape(shapely.box(x - w / 2, y - d / 2, x + w / 2, y + d / 2), b, h, c)

    def pair(self, x, *a):
        self.box(-x, *a)
        self.box(x, *a)

    def round(self, x, y, r, b, h, c, sides=8):
        a = [math.tau * (i + .5) / sides for i in range(sides)]
        self.shape(shapely.Polygon([(x + r * math.cos(t), y + r * math.sin(t)) for t in a]), b, h, c)

    def spire(self, x, y, w, b, h, c, n=6, sides=4, tip=.12):
        """Slabs that get narrower up to the point."""
        for i in range(n):
            k = 1 - (1 - tip) * i / (n - 1)
            z = (b + (h - b) * i / n, b + (h - b) * (i + 1) / n)
            if sides == 4:
                self.box(x, y, w * k, w * k, *z, c)
            else:
                self.round(x, y, w / 2 * k, *z, c, sides)

    def gable(self, x, y, w, d, b, h, c, n=4, across=False):
        """A roof whose ridge runs along y, or along x when [across]."""
        for i in range(n):
            k = 1 - (i + .4) / n
            z = (b + (h - b) * i / n, b + (h - b) * (i + 1) / n)
            self.box(x, y, w if across else w * k, d * k if across else d, *z, c)

    def hip(self, x, y, w, d, b, h, c, n=3, last=.35):
        for i in range(n):
            k = 1 - (1 - last) * i / (n - 1)
            self.box(x, y, w * k, d * k, b + (h - b) * i / n, b + (h - b) * (i + 1) / n, c)

    def clear(self, x, y, w, d):
        self.ground = self.ground.union(self._place(shapely.box(x - w / 2, y - d / 2, x + w / 2, y + d / 2)))

    def done(self):
        return self.solids, self.ground


def duc_ba():
    """Notre-Dame, 1880: nave about 21 m high inside, two towers of 57 m with their spires, cross at 60.5 m."""
    m = Model(10.779767, 106.699016, 133)
    m.clear(0, 0, 40, 94)
    m.box(0, 2, 26, 66, 0, 12, BRICK)
    m.box(0, 2, 14, 68, 12, 20, BRICK)
    m.gable(0, 2, 15, 68, 20, 26, TILE)
    m.box(0, -7, 34, 12, 0, 18, BRICK)
    m.gable(0, -7, 34, 13, 18, 24, TILE, across=True)
    m.round(0, -33, 12, 0, 14, BRICK, 10)
    m.spire(0, -33, 22, 14, 21, TILE, 4, 10, .3)
    m.box(0, 38, 13, 9, 0, 27, BRICK)
    m.gable(0, 38, 13, 9, 27, 31, BRICK, 3)
    m.pair(10.5, 38, 8.5, 9, 0, 36.6, BRICK)
    for x in (-10.5, 10.5):
        m.spire(x, 38, 8, 36.6, 57, GREY, 7, 8, .1)
        m.box(x, 38, .5, .5, 57, 60.5, GREY)
    return m.done()


def tan_dinh():
    """The pink church: main tower 52.6 m with its 3 m cross."""
    m = Model(10.788333, 106.690649, 36)
    m.clear(0, 0, 36, 56)
    m.box(0, 2, 22, 36, 0, 10, ROSE)
    m.box(0, 2, 13, 38, 10, 16, ROSE)
    m.gable(0, 2, 14, 38, 16, 21, TILE)
    m.round(0, -17, 9, 0, 13, ROSE, 10)
    m.spire(0, -17, 16, 13, 18, TILE, 3, 10, .3)
    m.box(0, 22, 21, 6, 0, 17, ROSE)
    m.box(0, 22, 8, 8, 17, 28, ROSE)
    m.box(0, 22, 7, 7, 28, 38, WHITE)
    m.spire(0, 22, 6.6, 38, 49.6, ROSE, 6, 8, .1)
    m.box(0, 22, .5, .5, 49.6, 52.6, GREY)
    for x in (-8.5, 8.5):
        m.box(x, 22, 4.5, 6, 17, 22, ROSE)
        m.spire(x, 22, 4.2, 22, 30, ROSE, 5, 8, .1)
    return m.done()


def ben_thanh():
    """The market hall with the clock tower over its south gate."""
    m = Model(10.772565, 106.698017, 149)
    m.clear(0, 0, 100, 140)
    m.box(0, 0, 92, 124, 0, 6, CREAM)
    m.hip(0, 0, 92, 124, 6, 8.5, TILE, 3, .8)
    m.box(0, -4, 34, 92, 8.5, 11, CREAM)
    m.hip(0, -4, 36, 94, 11, 13.5, TILE, 3, .5)
    m.box(0, 62, 26, 9, 0, 11, CREAM)
    m.box(0, 64, 9, 9, 11, 21, YELLOW)
    m.box(0, 64, 5, 9.8, 15, 20, WHITE)  # the clock faces
    m.box(0, 64, 9.8, 5, 15, 20, WHITE)
    m.hip(0, 64, 9.6, 9.6, 21, 25, TILE, 4, .15)
    m.box(0, -62, 16, 8, 0, 11, CREAM)
    m.hip(0, -62, 18, 10, 11, 14, TILE)
    for x in (-46, 46):
        m.box(x, 0, 8, 16, 0, 11, CREAM)
        m.hip(x, 0, 10, 18, 11, 14, TILE)
    return m.done()


def uy_ban():
    """City Hall at the head of Nguyễn Huệ: middle tower, two end pavilions. The wings behind stay as they are."""
    m = Model(10.776636, 106.700917, 131)
    x, y = 5.5, 14
    m.clear(x, y, 40, 14)
    m.box(x, y, 66, 13, 0, 13, YELLOW)
    m.hip(x, y, 66, 13, 13, 17, TILE, 3, .7)
    for side in (-30, 30):
        m.box(x + side, y + 1, 10, 14, 0, 16, YELLOW)
        m.hip(x + side, y + 1, 10, 14, 16, 21, TILE)
    m.box(x, y + 2, 18, 14, 0, 18, YELLOW)
    m.gable(x, y + 2, 18, 14, 18, 22, WHITE)
    m.box(x, y + 1, 6.5, 6.5, 22, 28, YELLOW)
    m.spire(x, y + 1, 7, 28, 35, TILE, 5, 4, .1)
    return m.done()


def nha_hat():
    """The opera house of 1900: arch at the front, stage tower at the back (26 m in OpenStreetMap)."""
    m = Model(10.776701, 106.703210, 222)
    m.clear(0, 0, 36, 70)
    m.box(0, -2, 30, 60, 0, 14, CREAM)
    m.gable(0, 4, 26, 34, 14, 20, TILE)
    m.box(0, -20, 24, 18, 14, 22, CREAM)
    m.hip(0, -20, 25, 19, 22, 26, TILE)
    m.box(0, 26, 24, 10, 0, 15, CREAM)
    for i, w in enumerate((22, 20, 16, 10)):  # the round pediment
        m.box(0, 28, w, 5, 15 + i * 1.6, 16.6 + i * 1.6, WHITE)
    m.pair(12, 27, 5, 9, 0, 17, CREAM)
    m.box(0, 32, 16, 3, 0, 2, STONE)
    return m.done()


def doc_lap():
    """Independence Palace, 26 m to the terrace on the roof."""
    m = Model(10.776932, 106.695315, 42)
    m.clear(0, 0, 90, 80)
    m.box(0, 24, 86, 26, 0, 2, STONE)
    m.box(0, 24, 80, 22, 2, 15, GREY)
    m.box(0, 24, 86, 27, 15, 17, WHITE)
    for i in range(19):  # the stone "bamboo" screen
        m.box(-36 + i * 4, 36.3, 1.2, 1.6, 2, 15, WHITE)
    m.box(0, 24, 38, 20, 17, 21, GREY)
    m.box(0, 24, 42, 24, 21, 22, WHITE)
    m.box(0, 24, 14, 12, 22, 25.4, GREY)
    m.box(0, 24, 18, 16, 25.4, 26, WHITE)
    m.box(1, -4, 27, 30, 0, 16, WHITE)
    m.box(0, -28, 32, 20, 0, 16, WHITE)
    m.box(0, 41, 24, 8, 4.5, 5.3, WHITE)
    return m.done()


def ba_son():
    """Ba Son bridge: tower of 113 m that leans to Thủ Thiêm, main span of 200 m, 56 cables.

    The tower stands where the river ends on the Thủ Thiêm side; no source gives its exact place.
    """
    m = Model(10.779284, 106.710714, 301)  # +y looks to Ba Son, district 1
    deck, half = 14, 13
    for y in range(-230, 240, 10):
        z = deck - max(0, abs(y - 70) - 160) * .055
        m.box(0, y, 2 * half, 10, z - 2, z, STONE)
        m.pair(half - .4, y, .5, 10, z, z + 1.1, WHITE)
    m.pair(8, 200, 4, 5, 0, deck - 2, STONE)
    top, n = 113, 26

    def leg(t):  # how far apart, how far back
        return (half + 3) * math.sqrt(max(0, 1 - t ** 2.2)), -30 * t ** 1.7
    for i in range(n):
        x, y = leg((i + .5) / n)
        if x < 3:
            m.box(0, y, 2 * x + 5, 6, top * i / n, top * (i + 1) / n, WHITE)
        else:
            m.pair(x, y, 6.5 - 2 * i / n, 8 - 2 * i / n, top * i / n, top * (i + 1) / n, WHITE)
    for k in range(8):  # one cable drawn for several
        t = .55 + .05 * k
        x1, y1 = leg(t)
        for y0 in (45 + 20 * k, -40 - 11 * k):
            pieces = 30
            thick = (top * t - deck) / pieces / 2 + .3
            for i in range(pieces):
                s = (i + .5) / pieces
                z = deck + (top * t - deck) * s
                m.pair(half + (x1 - half) * s, y0 + (y1 - y0) * s, .45, abs(y1 - y0) / pieces, z - thick, z + thick, YELLOW)
    return m.done()


def along(points):
    """A line in metres from (lat, lng) points."""
    xy = [TO_M.transform(lng, lat) for lat, lng in points]
    return shapely.LineString(xy)



def anh_sao():
    """The Starlight footbridge, a low curve with lamps."""
    line = along([(10.7247677, 106.7192263), (10.7247303, 106.7190368), (10.7247115, 106.7188578), (10.7247122, 106.7186766),
                  (10.7247392, 106.7184846), (10.7247885, 106.7183006), (10.7248586, 106.7181399), (10.7249355, 106.7179971),
                  (10.7250044, 106.7178713)])
    solids, n = [], 20
    for i in range(n):
        piece = shapely.ops.substring(line, i / n, (i + 1) / n, normalized=True)
        z = 2 + 2.2 * math.sin(math.pi * (i + .5) / n)
        deck = piece.buffer(4.15, cap_style='flat')
        solids.append((deck, dict(b=z - .8, h=z, c=WHITE)))
        for side in (4, -4):
            solids.append((piece.offset_curve(side).buffer(.12, cap_style='flat'), dict(b=z, h=z + 1.1, c=STEEL)))
            if i % 2:
                p = piece.offset_curve(side).interpolate(.5, normalized=True)
                solids.append((p.buffer(.18, quad_segs=1), dict(b=z, h=z + 5, c=GREY)))
    return solids, shapely.Polygon()


def khue_van_cac():
    """The pavilion on four brick pillars, just under 9 m."""
    m = Model(21.028583, 105.835889, 160)
    m.clear(0, 0, 9, 9)
    m.box(0, 0, 8, 8, 0, .4, STONE)
    for x in (-2.6, 2.6):
        for y in (-2.6, 2.6):
            m.box(x, y, 1, 1, .4, 4.2, WHITE)
    m.box(0, 0, 6.8, 6.8, 4.2, 4.6, RED)
    m.box(0, 0, 4.4, 4.4, 4.6, 6.4, RED)
    m.hip(0, 0, 6.6, 6.6, 6.2, 7, TILE, 3, .65)
    m.box(0, 0, 3.4, 3.4, 7, 7.6, RED)
    m.hip(0, 0, 5, 5, 7.6, 8.9, TILE, 4, .15)
    return m.done()


def mot_cot():
    """One Pillar Pagoda: 4 m of pillar, a room of 3 m, a curved roof."""
    m = Model(21.035855, 105.833614, 114)
    m.clear(0, 0, 9, 9)
    m.round(0, 0, .65, 0, 4, STONE)
    m.box(0, 0, 2.6, 2.6, 3.2, 4, RED)
    m.box(0, 0, 4.4, 4.4, 4, 4.3, RED)
    m.box(0, 0, 3, 3, 4.3, 6.2, RED)
    m.hip(0, 0, 5.6, 5.6, 6, 8, TILE, 4, .2)
    for i in range(6):  # the stairs
        m.box(0, 7.4 - i, 1.4, 1, 0, .7 + i * .65, STONE)
    return m.done()


def tran_quoc():
    """The lotus tower of Trấn Quốc: eleven floors, 15 m."""
    m = Model(21.047986, 105.837123, 92)
    m.clear(0, 0, 6, 6)
    m.round(0, 0, 2.7, 0, .8, STONE, 6)
    for i in range(11):
        r, z = 2.3 - .11 * i, .8 + i * 1.18
        m.round(0, 0, r, z, z + .9, ROSE, 6)
        m.round(0, 0, r + .35, z + .9, z + 1.18, TILE, 6)
    m.spire(0, 0, 1.4, 13.78, 15, STONE, 3, 6, .3)
    return m.done()


def thap_rua():
    """Turtle Tower: 8.8 m, three floors and a small lookout of 2 m on top."""
    m = Model(21.027873, 105.852293, 90)
    m.clear(0, 0, 8, 8)
    m.box(0, 0, 8, 6.4, 0, .5, STONE)
    for w, d, b, h in ((6.3, 4.6, .5, 3.2), (4.8, 3.6, 3.2, 5.6), (3.4, 2.7, 5.6, 7.1), (2, 2, 7.1, 8.2)):
        m.box(0, 0, w, d, b, h - .25, STONE)
        m.box(0, 0, w + .4, d + .4, h - .25, h, GREY)
    m.spire(0, 0, 2, 8.2, 8.8, GREY, 3)
    return m.done()


def the_huc():
    """The red arched footbridge to Ngọc Sơn temple."""
    line = along([(21.0307489, 105.8530037), (21.0307899, 105.8525607)])
    solids, n = [], 16
    for i in range(n):
        piece = shapely.ops.substring(line, i / n, (i + 1) / n, normalized=True)
        z = .8 + 1.7 * math.sin(math.pi * (i + .5) / n)
        solids.append((piece.buffer(1.3, cap_style='flat'), dict(b=z - .35, h=z, c=RED)))
        for side in (1.25, -1.25):
            solids.append((piece.offset_curve(side).buffer(.1, cap_style='flat'), dict(b=z, h=z + 1, c=RED)))
            p = piece.offset_curve(side).interpolate(.5, normalized=True)
            solids.append((p.buffer(.15, quad_segs=1), dict(b=0, h=z, c=RED)))
    return solids, line.buffer(3)  # OpenStreetMap draws its railings as straight beams


def long_bien():
    """Long Biên bridge as built: 19 spans, 78.7 m at the ends, 75 m and 106.2 m in turn between them."""
    line = along([(21.0400905, 105.8503281), (21.0461298, 105.8656965)])
    (xa, ya), (xb, yb) = line.coords
    front = math.degrees(math.atan2(xb - xa, yb - ya))
    m = Model(21.0400905, 105.8503281, front)
    spans = [78.7] + [75 if i % 2 == 0 else 106.2 for i in range(17)] + [78.7]
    y, deck = (line.length - sum(spans)) / 2, 11
    m.box(0, y / 2, 11, y, deck - 1, deck, STONE)
    end = y + sum(spans)
    m.box(0, (end + line.length) / 2, 11, line.length - end, deck - 1, deck, STONE)
    for span in spans:
        m.box(0, y, 12, 4, 0, deck - 1.2, STONE)
        n = round(span / 9.4)
        step = span / n
        for i in range(n):
            t = (i + .5) / n
            tall = 6.5 + 10 * abs(2 * t - 1) ** 1.6  # high over the piers, low in the middle
            at = y + span * t
            m.box(0, at, 12.5, step, deck - 1, deck, GREY)
            m.pair(2.7, at, .5, step, deck + tall - .7, deck + tall, STEEL)
            m.pair(2.7, at, .5, .5, deck, deck + tall, STEEL)
        y += span
        m.pair(2.7, y, .8, .8, deck, deck + 16.5, STEEL)
    m.box(0, end, 12, 4, 0, deck - 1.2, STONE)
    return m.done()


ALL = {
    'hcm': (duc_ba, tan_dinh, ben_thanh, uy_ban, nha_hat, doc_lap, ba_son, anh_sao),
    'hn': (khue_van_cac, mot_cot, tran_quoc, thap_rua, the_huc, long_bien),
}


def models(city):
    """[(solids, ground)] of a city, in metres."""
    return [make() for make in ALL[city]]
