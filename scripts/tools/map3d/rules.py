"""Which height a building gets. Standard library only, so its test runs anywhere."""
import math
import re

FLOOR_M = 3.3
UNKNOWN_M = 4.0
LOWEST_M = 2.5
# Google's heights stop at 100 m and are of no use above this: towers need OpenStreetMap.
GOOGLE_TOP_M = 95.0


def usable(v):
    return v is not None and math.isfinite(v) and v > 0


def pick_height(measured, floors, google):
    """(metres, where from): OpenStreetMap's height, its floors, Google's estimate, then a guess."""
    if usable(measured):
        return float(measured), 'osm'
    if usable(floors):
        return floors * FLOOR_M, 'floors'
    if usable(google):
        return min(max(float(google), LOWEST_M), GOOGLE_TOP_M), 'google'
    return UNKNOWN_M, 'none'


def short(v):
    """One decimal at most, and no decimal when it is whole: smaller tiles."""
    v = round(float(v), 1)
    return int(v) if v == int(v) else v


def soft_colour(c, paper=(0xEF, 0xE6, 0xD8), keep=.55):
    """A building's own colour, washed towards the map's paper; None when it is not #rgb or #rrggbb."""
    m = re.fullmatch(r'#([0-9a-f]{3}|[0-9a-f]{6})', (c or '').strip().lower())
    if not m:
        return None
    h = m[1] if len(m[1]) == 6 else ''.join(x * 2 for x in m[1])
    return '#' + ''.join(f'{round(int(h[i:i + 2], 16) * keep + p * (1 - keep)):02x}' for i, p in zip((0, 2, 4), paper))


def tile_of(lng, lat, z):
    n = 2 ** z
    y = (1 - math.asinh(math.tan(math.radians(lat))) / math.pi) / 2
    return int((lng + 180) / 360 * n), int(y * n)


def tile_box(x, y, z):
    """west, south, east, north of a tile."""
    n = 2 ** z

    def lat(v):
        return math.degrees(math.atan(math.sinh(math.pi * (1 - 2 * v / n))))
    return x / n * 360 - 180, lat(y + 1), (x + 1) / n * 360 - 180, lat(y)
