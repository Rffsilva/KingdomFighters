"""The castle table (the castle, step 1, 2026-11-12): a low-poly model of the Kingdom's castle on a hill, standing on
the throne room's table. Each of the eight buildings is a piece on the hill that grows by its level in three looks
(levels 1 to 3, 4 to 7, 8 to 10); a building not built yet is an empty plot, four stakes and a string.

  piece(id, stage)       one building at stage 0 (plot), 1 (levels 1 to 3), 2 (4 to 7) or 3 (8 to 10), at its origin
  castle(stages)         the hill with every piece in its place ({id: stage}), the wooden table under it
  stage_of(level)        the stage a building level shows
  icon(id)               a building's icon model: its grown piece on a little turf disc
  good_icon(id)          food (a sheaf), timber (logs), stone (a block)
  oath_mark()            the sworn fighters' mark: a sword laid across a wax seal
  map_table()            the map table (realm map, 2026-11-13): a low table with the painted realm map and small banners

Models only; the sample sheet is tools/castle_sample.py. Coordinates as in mesh.py (x right, y toward the camera,
z up), in screen pixels at the size the table shows them in the throne room's sample (the hill about 150 wide).
"""
import math

from mesh import Mesh, box, column, cone, slab, sphere, tube

# A painted miniature: the courtyard's stone made lighter so it reads on the table, the family's red on the roofs.
STONE = "#8f8798"
STONE_DARK = "#6a6274"
STONE_PALE = "#b0a8b8"
SLATE = "#4f4658"
WOOD = "#9a7050"
WOOD_DARK = "#5e4030"
WOOD_PALE = "#c09a6c"
THATCH = "#b89a52"
THATCH_DARK = "#8c7238"
ROOF_RED = "#8c2a2e"
ROOF_RED_DARK = "#64191e"
TURF = "#56663a"
TURF_DARK = "#3e4c2c"
EARTH = "#6e5a40"
EARTH_DARK = "#4b3c2d"
FIELD = "#a48a48"
FIELD_GREEN = "#6c7a3c"
LEAF = "#4f6a34"
LEAF_DARK = "#33472a"
CLOTH = "#d8cdb0"
STRING = "#e6dcc4"
GOLD = "#d9b04c"
IRON = "#5a5c66"
TABLE = "#6b4a32"
TABLE_DARK = "#47301f"
WAX = "#9a2228"
WAX_DARK = "#6a161c"
BONE = "#ecdfc4"

IDS = ["keep", "farm", "lumber_camp", "quarry", "storehouse", "barracks", "walls", "watchtower"]

# Where each piece stands on the hill (x, y, ground z): the keep on the summit, the walls round the plateau with
# the watchtower on their corner, the work buildings on the lower terrace.
PLATEAU_Z = 22.0
TERRACE_Z = 9.0
SPOTS = {
    "keep": (0.0, -8.0, PLATEAU_Z),
    "storehouse": (-22.0, 6.0, PLATEAU_Z),
    "barracks": (21.0, 4.0, PLATEAU_Z),
    "walls": (0.0, 0.0, PLATEAU_Z),
    "watchtower": (35.0, 20.0, PLATEAU_Z),
    "farm": (-44.0, 44.0, TERRACE_Z),
    "lumber_camp": (-62.0, -4.0, TERRACE_Z),
    "quarry": (60.0, 10.0, TERRACE_Z),
}
# The plateau's wall ring (radii) and where its gate faces (the camera).
WALL_R = (40.0, 30.0)


def stage_of(level):
    if level <= 0:
        return 0
    return 1 if level <= 3 else (2 if level <= 7 else 3)


# ------------------------------------------------------------------ helpers
def gable(x, y, z, w, d, h, color, ridge_along_x=True):
    """A gable roof: a prism `w` wide (x), `d` deep (y), `h` high, its eaves at z."""
    if ridge_along_x:
        return slab([(-d / 2 - 1.2, 0), (d / 2 + 1.2, 0), (0, h)], w + 2.0, color, axis="x", center=(x, y, z))
    return slab([(-w / 2 - 1.2, 0), (w / 2 + 1.2, 0), (0, h)], d + 2.0, color, axis="y", center=(x, y, z))


def hut(x, y, z, w, d, h, wall, roof, roof_h=None, along_x=True):
    m = box((x, y, z + h / 2), (w, d, h), wall)
    m += gable(x, y, z + h, w, d, roof_h or h * 0.8, roof, along_x)
    return m


def spire(x, y, z, r, h, color, n=4):
    return cone((x, y, z), (x, y, z + h), r, n, color, phase=0.5 if n == 4 else 0.0)


def merlons(x, y, z, w, d, size, color):
    """Crenels round the top of a w x d block at height z."""
    m = Mesh()
    nx, ny = max(2, int(w / (size * 2))), max(2, int(d / (size * 2)))
    for i in range(nx):
        px = x - w / 2 + size / 2 + i * (w - size) / (nx - 1)
        m += box((px, y + d / 2 - size / 2, z + size / 2), (size, size, size), color)
        m += box((px, y - d / 2 + size / 2, z + size / 2), (size, size, size), color)
    for j in range(1, ny - 1):
        py = y - d / 2 + size / 2 + j * (d - size) / (ny - 1)
        m += box((x - w / 2 + size / 2, py, z + size / 2), (size, size, size), color)
        m += box((x + w / 2 - size / 2, py, z + size / 2), (size, size, size), color)
    return m


def segment(p0, p1, h, thick, color, z=0.0):
    """A wall from p0 to p1 (x, y) standing on z."""
    dx, dy = p1[0] - p0[0], p1[1] - p0[1]
    length = math.hypot(dx, dy)
    m = box((0, 0, z + h / 2), (length + thick * 0.6, thick, h), color)
    return m.rot("z", math.degrees(math.atan2(dy, dx))).move((p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2, 0)


def stake(x, y, z, h=6.0, color=WOOD_PALE):
    return box((x, y, z + h / 2), (1.4, 1.4, h), color, top_scale=(0.4, 0.4))


def plot(w, d, z=0.0):
    """An empty plot: four stakes and a string round them."""
    pts = [(-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2)]
    m = Mesh()
    for x, y in pts:
        m += stake(x, y, z)
    for a, b in zip(pts, pts[1:] + pts[:1]):
        m += tube([(a[0], a[1], z + 4.6), (b[0], b[1], z + 4.6)], [0.35, 0.35], 3, STRING)
    m += box((0, 0, z + 0.3), (w - 2, d - 2, 0.6), EARTH)
    return m


def tree(x, y, z, h=16.0, seed=0):
    m = tube([(x, y, z), (x, y, z + h * 0.35)], [1.2, 1.0], 5, WOOD_DARK)
    m += cone((x, y, z + h * 0.25), (x, y, z + h), h * 0.32, 6, LEAF_DARK if seed % 2 else LEAF).jitter(0.6, seed)
    return m


def log_pile(x, y, z, n=3, length=10.0, r=1.4, along_x=True):
    m = Mesh()
    row, k = 0, 0
    while k < n:
        per = max(1, 3 - row)
        for i in range(per):
            if k >= n:
                break
            off = (i - (per - 1) / 2) * r * 2.1
            if along_x:
                a, b = (x - length / 2, y + off, z + r + row * r * 1.8), (x + length / 2, y + off, z + r + row * r * 1.8)
            else:
                a, b = (x + off, y - length / 2, z + r + row * r * 1.8), (x + off, y + length / 2, z + r + row * r * 1.8)
            m += tube([a, b], [r, r], 6, WOOD if k % 2 else WOOD_PALE)
            k += 1
        row += 1
    return m


def field(x, y, z, w, d, color, rows=4):
    m = box((x, y, z + 0.6), (w, d, 1.2), EARTH_DARK)
    for i in range(rows):
        py = y - d / 2 + (i + 0.5) * d / rows
        m += box((x, py, z + 1.6), (w - 2, d / rows * 0.6, 1.2), color, top_scale=(1.0, 0.5))
    return m


def banner_pole(x, y, z, h, color=ROOF_RED):
    m = tube([(x, y, z), (x, y, z + h)], [0.5, 0.4], 4, WOOD_DARK)
    m += slab([(0, 0), (6.0, -0.6), (5.0, -2.2), (6.0, -3.8), (0, -4.2)], 0.6, color, axis="y",
              center=(x + 0.4, y, z + h))
    m += sphere((x, y, z + h + 0.6), (0.8, 0.8, 0.8), 4, 2, GOLD)
    return m


# ------------------------------------------------------------------ the eight pieces
def keep(stage):
    if stage == 0:
        return plot(20, 18)
    if stage == 1:
        # A timber hall on the summit under a thatch roof.
        return hut(0, 0, 0, 16, 12, 9, WOOD, THATCH) + banner_pole(9, 0, 0, 18)
    if stage == 2:
        # A square stone tower with a timber hall beside it.
        m = box((-3, -1, 12), (12, 12, 24), STONE)
        m += merlons(-3, -1, 24, 12, 12, 2.4, STONE_PALE)
        m += hut(8, 2, 0, 10, 10, 8, WOOD, ROOF_RED)
        m += box((-3, 5.1, 3.6), (3.4, 0.6, 7.2), WOOD_DARK)
        m += banner_pole(-3, -1, 26.4, 10)
        return m
    # The great keep: a tall block, four corner turrets with red cones, a hall wing and the family's banner.
    m = box((0, 0, 16), (22, 18, 32), STONE)
    m += box((0, 9.2, 5.0), (5.0, 0.6, 10.0), WOOD_DARK)
    for dz in (14, 22):
        for dx in (-6, 0, 6):
            m += box((dx, 9.1, dz), (1.6, 0.4, 3.6), SLATE)
    m += merlons(0, 0, 32, 22, 18, 2.6, STONE_PALE)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx, cy = sx * 11, sy * 9
            m += column([(0, 4.2, 4.2, cx, cy), (36, 4.2, 4.2, cx, cy)], 8, STONE_PALE)
            m += spire(cx, cy, 36, 5.2, 10, ROOF_RED, n=8)
    m += hut(-17, 4, 0, 12, 12, 12, STONE_DARK, ROOF_RED, along_x=False)
    m += banner_pole(0, 0, 34.6, 14)
    return m


def farm(stage):
    if stage == 0:
        return plot(24, 16)
    m = field(0, 0, 0, 18, 12, FIELD)
    m += hut(-14, -2, 0, 7, 6, 5, WOOD, THATCH)
    if stage >= 2:
        m += field(6, 15, 0, 16, 10, FIELD_GREEN)
        m += hut(-15, 12, 0, 10, 8, 7, WOOD_DARK, THATCH_DARK, along_x=False)
    if stage >= 3:
        m += field(-14, 26, 0, 16, 10, FIELD)
        # A windmill: a round stone body, a cap and four sails.
        m += column([(0, 4.4, 4.4, 15, -6), (16, 3.2, 3.2, 15, -6)], 8, STONE_PALE)
        m += spire(15, -6, 16, 4.0, 6, ROOF_RED_DARK, n=8)
        for a in (0, 90, 180, 270):
            sail = box((0, 0, 7.5), (2.6, 0.5, 13.0), CLOTH).rot("y", a + 25)
            m += sail.move(15, -1.4, 14.0)
    return m


def lumber_camp(stage):
    if stage == 0:
        return plot(20, 16) + tree(-12, -10, 0, 14, 1) + tree(9, -12, 0, 16, 2)
    m = tree(-10, -12, 0, 16, 1) + tree(6, -14, 0, 18, 2) + tree(-16, 0, 0, 14, 3)
    m += box((-4, 6, 1.5), (2.6, 2.6, 3.0), WOOD_PALE)
    m += log_pile(4, 4, 0, 3)
    if stage >= 2:
        # A lean-to shed and a bigger pile.
        m += box((-8, 2, 4), (12, 8, 8), WOOD_DARK)
        m += gable(-8, 2, 8, 12, 8, 5, THATCH_DARK)
        m += log_pile(8, 10, 0, 6, 12)
        m += tree(14, -10, 0, 15, 4)
    if stage >= 3:
        # A saw mill with a red roof and a third pile.
        m += hut(-6, 16, 0, 14, 9, 8, WOOD, ROOF_RED, along_x=True)
        m += log_pile(14, 20, 0, 6, 12, along_x=False)
        m += tree(-20, -10, 0, 17, 5)
    return m


def quarry(stage):
    # A cut in the hill's flank: a grey face, blocks and rubble.
    face = box((0, -8, 8), (24, 6, 16), STONE_DARK, top_scale=(0.9, 0.6)).jitter(0.8, 7)
    if stage == 0:
        return plot(18, 14).move(0, 6, 0) + face
    m = face
    for i, (x, y) in enumerate(((-6, 2), (2, 4), (8, 0))):
        m += box((x, y, 1.6), (4.0, 3.4, 3.2), STONE_PALE if i % 2 else STONE).jitter(0.4, i)
    m += tube([(-10, 6, 0.5), (-6, 8, 5)], [0.3, 0.3], 3, WOOD_DARK)
    if stage >= 2:
        # Cut blocks stacked in a neat row and a second terrace in the face.
        for i in range(3):
            for j in range(2):
                m += box((-8 + i * 5.2, 10 + j * 0.2, 2.0 + j * 4.0), (4.8, 4.0, 3.8), STONE_PALE)
        m += box((0, -5, 15), (18, 3, 2), STONE)
    if stage >= 3:
        # A timber crane lifting a block.
        m += tube([(10, 6, 0), (10, 6, 22)], [1.0, 0.8], 5, WOOD)
        m += tube([(10, 6, 21), (2, 2, 25)], [0.7, 0.7], 5, WOOD)
        m += tube([(2, 2, 25), (2, 2, 14)], [0.2, 0.2], 3, STRING)
        m += box((2, 2, 12.2), (4.0, 3.6, 3.4), STONE_PALE)
        m += box((10, 6, 1.0), (6, 6, 2), WOOD_DARK)
        for i in range(3):
            m += box((12 + i * 0.4, 14, 2.0 + i * 3.8), (5.0, 4.0, 3.6), STONE_PALE)
    return m


def storehouse(stage):
    if stage == 0:
        return plot(16, 12)
    if stage == 1:
        # Crates and sacks under a lean-to.
        m = Mesh()
        for i, (x, y) in enumerate(((-4, 2), (0, 3), (-2, 2), (4, 1))):
            m += box((x, y, 1.8 + (2.6 if i == 2 else 0)), (3.4, 3.4, 3.4), WOOD_PALE if i % 2 else WOOD)
        m += box((0, -4, 4), (14, 2, 8), WOOD_DARK)
        m += slab([(-1, 0), (6, 0), (-1, 3)], 14, THATCH, axis="x", center=(0, -4, 8)).rot("z", 0)
        return m
    if stage == 2:
        return hut(0, 0, 0, 16, 11, 9, WOOD, THATCH, along_x=True) + box((0, 5.7, 3.2), (5, 0.6, 6.4), WOOD_DARK)
    # A stone granary on staddle stones under a red roof, a cart at its door.
    m = Mesh()
    for x in (-6, 0, 6):
        for y in (-3, 3):
            m += box((x, y, 1.2), (2.0, 2.0, 2.4), STONE_PALE, top_scale=(1.4, 1.4))
    m += box((0, 0, 9), (18, 12, 13), STONE)
    m += gable(0, 0, 15.5, 18, 12, 9, ROOF_RED)
    m += box((0, 6.1, 6.6), (5.0, 0.6, 7.0), WOOD_DARK)
    m += box((9, 11, 2.6), (6, 4, 2.4), WOOD) + tube([(5, 9, 1.6), (5, 13, 1.6)], [1.6, 1.6], 6, WOOD_DARK)
    return m


def barracks(stage):
    if stage == 0:
        return plot(18, 12)
    if stage == 1:
        # Two tents and a weapon rack.
        m = Mesh()
        for x in (-5, 6):
            m += slab([(-4.6, 0), (4.6, 0), (0, 6.4)], 8.0, CLOTH, axis="y", center=(x, 0, 0))
        m += tube([(-3, 7, 0), (-3, 7, 5)], [0.4, 0.4], 3, WOOD_DARK)
        m += tube([(1, 7, 0), (1, 7, 5)], [0.4, 0.4], 3, WOOD_DARK)
        m += tube([(-3.6, 7, 4.4), (1.6, 7, 4.4)], [0.4, 0.4], 3, WOOD_DARK)
        return m
    if stage == 2:
        return hut(0, 0, 0, 20, 9, 7, WOOD, THATCH_DARK) + box((0, 4.6, 2.6), (3.4, 0.6, 5.2), WOOD_DARK)
    # A stone longhouse with a red roof, a yard with a rack and the barracks' flag.
    m = box((0, 0, 5.5), (22, 10, 11), STONE)
    m += gable(0, 0, 11, 22, 10, 7, ROOF_RED)
    m += box((0, 5.1, 3.6), (3.6, 0.6, 7.2), WOOD_DARK)
    for x in (-7, 7):
        m += box((x, 5.1, 7.0), (2.4, 0.4, 2.4), SLATE)
    m += banner_pole(12, 6, 0, 18)
    return m


def walls(stage):
    """The ring round the plateau, its gate facing the camera."""
    rx, ry = WALL_R
    n = 14
    pts = [(rx * math.cos(math.radians(90 + 360 * k / n)), ry * math.sin(math.radians(90 + 360 * k / n)))
           for k in range(n)]
    gate = pts[0]
    m = Mesh()
    if stage == 0:
        for k in range(0, n, 2):
            m += stake(pts[k][0], pts[k][1], 0)
        ring_pts = [(p[0], p[1], 4.6) for p in pts + pts[:1]]
        m += tube(ring_pts, [0.35] * len(ring_pts), 3, STRING)
        return m
    if stage == 1:
        # A palisade of stakes with a gap for the gate.
        for k in range(1, n):
            a, b = pts[k], pts[(k + 1) % n]
            if (k + 1) % n == 0:
                break
            for t in (0.0, 0.33, 0.66):
                x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
                m += stake(x, y, 0, 6.5, WOOD if int(t * 3) % 2 else WOOD_PALE)
        return m
    if stage == 2:
        for k in range(1, n - 1):
            m += segment(pts[k], pts[k + 1], 7, 2.0, WOOD)
        for x in (-5, 5):
            m += box((gate[0] + x, gate[1], 6), (3.4, 3.4, 12), WOOD_DARK)
        m += box((gate[0], gate[1], 12.6), (13, 4.4, 1.6), WOOD)
        return m
    # Stone curtain walls with crenels, round towers on the ring and a gatehouse with a red roof.
    for k in range(1, n - 1):
        m += segment(pts[k], pts[k + 1], 9, 3.0, STONE)
        a, b = pts[k], pts[k + 1]
        for t in (0.25, 0.75):
            m += box((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, 10.0), (2.0, 3.4, 2.0), STONE_PALE)
    for k in (3, 7, 11):
        x, y = pts[k]
        m += column([(0, 3.8, 3.8, x, y), (13, 3.8, 3.8, x, y)], 8, STONE_PALE)
        m += spire(x, y, 13, 4.6, 6, ROOF_RED, n=8)
    for x in (-6, 6):
        m += box((gate[0] + x, gate[1], 8), (5, 5, 16), STONE_PALE)
        m += spire(gate[0] + x, gate[1], 16, 3.8, 6, ROOF_RED, n=4)
    m += box((gate[0], gate[1], 12.5), (8, 4.0, 5), STONE)
    m += box((gate[0], gate[1] + 2.1, 4.2), (6.0, 0.6, 8.4), IRON)
    return m


def watchtower(stage):
    if stage == 0:
        return plot(8, 8)
    if stage == 1:
        # A lookout platform on four stilts with a ladder.
        m = Mesh()
        for x in (-2.6, 2.6):
            for y in (-2.6, 2.6):
                m += tube([(x * 1.2, y * 1.2, 0), (x, y, 14)], [0.6, 0.5], 4, WOOD_DARK)
        m += box((0, 0, 14.6), (8, 8, 1.2), WOOD)
        m += tube([(0, 6, 0), (0, 3.4, 14)], [0.3, 0.3], 3, WOOD_PALE)
        return m
    if stage == 2:
        m = box((0, 0, 10), (7, 7, 20), WOOD)
        m += box((0, 0, 21), (10, 10, 2), WOOD_DARK)
        m += spire(0, 0, 22, 7.4, 8, THATCH_DARK)
        return m
    m = column([(0, 5.4, 5.4), (26, 4.6, 4.6)], 8, STONE_PALE)
    m += column([(26, 6.2, 6.2), (30, 6.2, 6.2)], 8, STONE)
    m += spire(0, 0, 30, 7.2, 12, ROOF_RED, n=8)
    m += box((0, 4.6, 18), (1.4, 0.6, 3.6), SLATE)
    m += banner_pole(0, 0, 41, 8)
    return m


PIECES = {"keep": keep, "farm": farm, "lumber_camp": lumber_camp, "quarry": quarry, "storehouse": storehouse,
          "barracks": barracks, "walls": walls, "watchtower": watchtower}


def piece(bid, stage):
    return PIECES[bid](stage)


# ------------------------------------------------------------------ the hill and the table
def hill():
    m = column([(0, 92, 64), (TERRACE_Z, 86, 58), (TERRACE_Z + 1.2, 72, 50), (PLATEAU_Z - 2, 50, 38),
                (PLATEAU_Z, 46, 35)], 14, TURF, phase=0.3).jitter(1.4, 11)
    # The plateau's packed earth and a road from the gate down the front slope.
    m += column([(PLATEAU_Z, 40, 30), (PLATEAU_Z + 0.4, 38, 28)], 14, EARTH, phase=0.3)
    road = [(0, 30, PLATEAU_Z + 0.2), (6, 42, TERRACE_Z + 4.0), (2, 54, TERRACE_Z + 0.6), (-6, 62, 1.0)]
    m += tube(road, [3.0, 3.0, 3.0, 3.0], 4, EARTH_DARK, squash=0.2)
    return m


def table():
    top = box((0, 0, -3), (210, 156, 6), TABLE)
    m = top + box((0, 0, -7), (214, 160, 2), TABLE_DARK)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m += box((sx * 96, sy * 68, -24), (8, 8, 34), TABLE_DARK)
    return m


def castle(stages, with_table=True):
    m = hill()
    for bid in IDS:
        x, y, z = SPOTS[bid]
        m += piece(bid, stages.get(bid, 0)).move(x, y, z)
    if with_table:
        m += table()
    return m


YOUNG = {"keep": 1, "farm": 1, "lumber_camp": 1, "quarry": 0, "storehouse": 1, "barracks": 0, "walls": 1,
         "watchtower": 0}
GROWN = {bid: 3 for bid in IDS}


# ------------------------------------------------------------------ icons
def icon(bid):
    disc = column([(-2, 13, 9), (0, 14, 10)], 10, TURF)
    return piece(bid, 3) + disc


# ------------------------------------------------------------------ the estate's outbuildings (castle management, part 3)
OUT_IDS = ["mill", "sawmill", "stonemason", "granary", "market", "stables", "workshop", "infirmary"]


def out_icon(oid):
    """An outbuilding's icon model: a small building on a turf disc, each readable on its own at 48 px."""
    disc = column([(-2, 17, 13), (0, 18, 14)], 10, TURF)
    return OUT_MODELS[oid]() + disc


def _mill():
    m = column([(0, 6.0, 6.0), (20, 4.2, 4.2)], 8, STONE_PALE)
    m += spire(0, 0, 20, 5.2, 8, ROOF_RED_DARK, n=8)
    for a in (0, 90, 180, 270):
        m += box((0, 0, 7.0), (2.8, 0.6, 14.0), CLOTH).rot("y", a + 25).move(0, -4.6, 17.0)
    m += box((0, -5.0, 3.0), (3.4, 1.0, 6.0), WOOD_DARK)
    return m


def _sawmill():
    m = hut(0, 0, 0, 16, 10, 7, WOOD, THATCH_DARK)
    m += log_pile(-4, 10, 0, 4, 12.0, 1.8)
    m += tube([(9, 4, 4), (9, 4.6, 4.2)], [4.6, 4.6], 12, IRON)
    m += box((9, 6, 2.0), (2, 2, 4), WOOD_DARK)
    return m


def _stonemason():
    m = box((-4, 0, 6), (16, 12, 12), STONE).jitter(0.6, 3)
    m += box((9, 4, 3), (7, 6, 6), STONE_PALE).jitter(0.4, 5)
    m += box((-10, 9, 2), (6, 5, 4), STONE_DARK).jitter(0.4, 2)
    m += tube([(4, -6, 12), (9, -6, 17)], [0.8, 0.8], 5, WOOD)
    m += box((9.6, -6, 18), (4.4, 2.4, 2.6), IRON)
    return m


def _granary():
    m = Mesh()
    for x in (-6, 6):
        for y in (-4, 4):
            m += box((x, y, 3), (2.2, 2.2, 6), WOOD_DARK)
    m += box((0, 0, 9.5), (17, 12, 7), WOOD)
    m += gable(0, 0, 13, 17, 12, 8, THATCH)
    m += box((0, 6.2, 9.0), (4, 0.8, 5), WOOD_DARK)
    m += sphere((-12, 2, 3), (3.4, 3.4, 4.2), 6, 3, THATCH_DARK)
    return m


def _market():
    m = box((0, 0, 3), (18, 9, 6), WOOD)
    for x in (-8.5, 8.5):
        m += box((x, 4, 8), (1.4, 1.4, 16), WOOD_DARK)
    for i in range(6):
        m += box((-7.5 + i * 3, 2, 15.5 - 0.3 * i), (3.0, 12, 1.2), ROOF_RED if i % 2 else CLOTH)
    m += box((-5, 0, 7.5), (4, 4, 3), WOOD_PALE)
    m += sphere((3, 0, 7.2), (2.4, 2.4, 2.0), 6, 3, GOLD)
    m += sphere((6, 1, 7.0), (2.0, 2.0, 1.8), 6, 3, FIELD)
    return m


def _stables():
    m = box((0, -2, 5), (22, 9, 10), WOOD)
    m += gable(0, -2, 10, 22, 9, 6, THATCH_DARK)
    m += box((0, 2.6, 4), (9, 0.8, 8), EARTH_DARK)
    for x in (-10, -5, 0, 5, 10):
        m += box((x, 10, 3), (1.2, 1.2, 6), WOOD_DARK)
    m += box((0, 10, 4.5), (22, 0.8, 1.0), WOOD_PALE)
    m += box((0, 10, 2.0), (22, 0.8, 1.0), WOOD_PALE)
    return m


def _workshop():
    m = hut(-3, -2, 0, 14, 10, 7, WOOD, ROOF_RED_DARK)
    m += box((9, 6, 2.5), (6, 3, 5), IRON)
    m += box((9, 6, 5.6), (8, 3.6, 1.6), IRON)
    m += tube([(6, 9, 6), (12, 9, 12)], [0.7, 0.7], 5, WOOD)
    m += box((12.4, 9, 12.6), (4, 2.4, 2.2), IRON)
    m += tube([(-12, 8, 4), (-12, 8.6, 4.2)], [3.6, 3.6], 12, WOOD_PALE)
    return m


def _infirmary():
    m = hut(0, 0, 0, 18, 11, 8, CLOTH, ROOF_RED, along_x=False)
    m += box((0, 5.8, 9.5), (5.4, 0.6, 1.6), WAX)
    m += box((0, 5.8, 9.5), (1.6, 0.6, 5.4), WAX)
    m += box((6, 5.8, 3.5), (3, 0.6, 5), WOOD_DARK)
    return m


OUT_MODELS = {"mill": _mill, "sawmill": _sawmill, "stonemason": _stonemason, "granary": _granary, "market": _market,
              "stables": _stables, "workshop": _workshop, "infirmary": _infirmary}


def sheaf():
    m = Mesh()
    for k in range(13):
        a = 360 * k / 13
        lean = 7 + (k % 3) * 3
        x, y = math.cos(math.radians(a)) * 2.2, math.sin(math.radians(a)) * 2.2
        tip = (x * 1.0 + math.cos(math.radians(a)) * lean, y + math.sin(math.radians(a)) * lean * 0.6, 34 - (k % 2) * 3)
        m += tube([(x * 1.6, y * 1.6, 0), (x * 0.7, y * 0.7, 14), tip], [0.9, 0.8, 0.6], 4, THATCH if k % 2 else FIELD)
        m += sphere((tip[0], tip[1], tip[2] + 2.5), (1.4, 1.4, 3.4), 5, 3, THATCH)
    m += column([(13, 3.6, 3.6), (17, 3.6, 3.6)], 8, WOOD_DARK)
    return m


def logs():
    m = Mesh()
    for i, (y, z) in enumerate(((-4.4, 4.0), (4.4, 4.0), (0.0, 11.4))):
        m += tube([(-14, y, z), (14, y, z)], [4.2, 4.2], 8, WOOD)
        for x in (-14.05, 14.05):
            m += tube([(x, y, z), (x + (0.1 if x > 0 else -0.1), y, z)], [3.4, 3.4], 8, WOOD_PALE)
    return m.rot("z", -28)


def stone_block():
    m = box((0, 0, 9), (24, 18, 18), STONE).jitter(0.6, 3)
    m += box((6, 9.2, 13), (6, 0.4, 0.6), STONE_DARK)
    m += box((-5, 9.2, 6), (0.6, 0.4, 6), STONE_DARK)
    return m.rot("z", 24)


GOODS = {"food": sheaf, "timber": logs, "stone": stone_block}


def good_icon(gid):
    return GOODS[gid]()


def oath_mark():
    """A red wax seal with a sword laid across it: the oath of a sworn fighter."""
    m = column([(0, 14, 14), (2.0, 14.6, 14.6), (3.6, 13.0, 13.0)], 14, WAX).jitter(0.5, 5)
    m += column([(3.6, 9.5, 9.5), (4.4, 9.0, 9.0)], 12, WAX_DARK)
    blade = box((0, 0, 0), (34, 3.0, 1.2), STONE_PALE, top_scale=(1.0, 0.4))
    guard = box((-12, 0, 0.6), (2.0, 10, 1.8), GOLD)
    grip = box((-16.5, 0, 0.6), (7, 2.2, 1.8), WOOD_DARK)
    pommel = sphere((-21, 0, 0.6), (1.8, 1.8, 1.8), 6, 3, GOLD)
    sword = (blade + guard + grip + pommel).move(4, 0, 6.2).rot("z", 35)
    return m + sword


# ------------------------------------------------------------------ the map table
MAP_LANDS = ["#6f8a4a", "#8a8a96", "#8a5a3a", "#3f6a52", "#a8502e", "#6a5c78"]


def map_table():
    """A low table (a hand lower than the castle table) with the realm map laid on it: parchment, six painted lands in
    two rows of three, a few roads, and small banners standing on the corners and a red pin on the home rim."""
    m = box((0, 0, -3), (130, 84, 6), TABLE) + box((0, 0, -7), (134, 88, 2), TABLE_DARK)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m += box((sx * 58, sy * 36, -22), (8, 8, 30), TABLE_DARK)
    m += box((0, 0, 0.6), (120, 76, 1.4), CLOTH)
    for i, color in enumerate(MAP_LANDS):
        cx, cy = -38 + (i % 3) * 38, -17 + (i // 3) * 34
        m += box((cx, cy, 1.6), (32, 28, 1.2), color, top_scale=(0.92, 0.9))
        m += cone((cx, cy, 2.2), (cx, cy, 6.0), 2.6, 5, STONE_PALE)
    m += box((0, 0, 1.5), (118, 1.4, 0.4), EARTH)
    m += box((-19, 0, 1.5), (1.4, 74, 0.4), EARTH)
    m += box((19, 0, 1.5), (1.4, 74, 0.4), EARTH)
    m += sphere((-44, -36, 3.2), (2.6, 2.6, 2.6), 5, 3, WAX)
    for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        m += banner_pole(sx * 60, sy * 39, 0.0, 17.0, ROOF_RED if sx * sy > 0 else GOLD)
    return m
