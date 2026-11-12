"""The throne room's furniture (the castle, step 1, 2026-11-12): the keep's great hall in the courtyard's own stone.
Each prop is a low-poly model at its origin (its feet), so the painter can render it to a sprite and stand it in the
room; `hall()` lays the floor and walls for the sample sheet only (the game draws its floor and walls itself).

  dais(), throne()                     the far end: two stone steps and a high-backed stone and oak chair
  banner_long(), banners_pair()        the family's banner: one long drop behind the throne, or two beside it with a
                                       carved crest above (the sheet's open choice)
  brazier(lit)                         a stone bowl on an iron tripod
  lectern()                            the roll of fighters: a great book open on a slanted oak stand
  window_bay()                         a tall arched window cut in the west wall's top
  hall(w, d, h)                        floor and walls, world y doubled (see castle_sample.py)

Colors are the courtyard's (ArtStyle keep_*, wood_*, banner), lifted a little because the renderer shades them.
"""
import math

from mesh import Mesh, box, column, cone, slab, sphere, tube

KEEP_LIGHT = "#5c5366"
KEEP = "#4a4252"
KEEP_DARK = "#352f3c"
FLOOR = ["#4c4456", "#453e4f", "#524a5c"]
MORTAR = "#2a2430"
OAK = "#7a583c"
OAK_DARK = "#4f3624"
IRON = "#5a5c66"
IRON_DARK = "#3a3c44"
BANNER = "#8c2a2e"
BANNER_DARK = "#5e1a1e"
GOLD = "#c9a24a"
CUSHION = "#6e2026"
PARCHMENT = "#e6dcc0"
PARCHMENT_DARK = "#bfb294"
FLAME = "#ffb04a"
FLAME_CORE = "#ffe7a8"
EMBER = "#a8442a"
ASH = "#6a6270"
GLASS = "#9fb8d0"
RUNNER = "#4a1a20"


def dais(w=220.0, d=70.0):
    """Two steps; d is the depth on screen (already doubled for the room's world y)."""
    m = box((0, 0, 5), (w, d, 10), KEEP_LIGHT)
    m += box((0, -d * 0.18, 15), (w - 40, d * 0.64, 10), KEEP_LIGHT)
    m += box((0, d / 2 + 0.2, 5), (w, 0.6, 1.0), MORTAR)
    return m


def throne():
    m = Mesh()
    # The seat block and the high back, stone framed in oak.
    m += box((0, 2, 9), (34, 26, 18), KEEP)
    m += box((0, 4, 19.5), (30, 24, 3), CUSHION)
    m += box((0, -10, 36), (36, 6, 54), KEEP_LIGHT, top_scale=(0.8, 1.0))
    m += box((0, -6.6, 34), (26, 1.2, 40), OAK_DARK)
    m += box((0, -6.0, 34), (18, 1.0, 32), CUSHION)
    for sx in (-1, 1):
        m += box((sx * 18, 2, 24), (5, 26, 6), OAK)
        m += box((sx * 18, 14, 14), (5, 4, 22), OAK_DARK)
        m += sphere((sx * 18, 14, 26), (3, 3, 3), 6, 3, OAK)
    # A plain stone crest on top: the family is in the banner, not in gold on the chair.
    m += slab([(-14, 0), (14, 0), (10, 8), (0, 14), (-10, 8)], 5, KEEP_LIGHT, axis="y", center=(0, -10, 63))
    return m


def _cloth(w, length, color, dark, emblem=True, tails=2):
    """A hanging banner from a rod: its top at z=0, hanging down, a forked hem."""
    pts = [(-w / 2, 0), (w / 2, 0), (w / 2, -length)]
    if tails == 2:
        pts += [(w / 4, -length + 10), (0, -length), (-w / 4, -length + 10)]
    pts += [(-w / 2, -length)]
    m = slab(pts, 1.2, color, axis="y")
    # Folds: three darker strips.
    for x in (-w / 3, 0, w / 3):
        m += box((x, 0.7, -length / 2 + 4), (w / 10, 0.4, length - 14), dark)
    if emblem:
        # The Kingdom's diamond, the one gold thing in the hall.
        r = w * 0.22
        m += slab([(0, r), (r * 0.8, 0), (0, -r), (-r * 0.8, 0)], 0.8, GOLD, axis="y", center=(0, 1.1, -length * 0.36))
    m += tube([(-w / 2 - 4, 0.6, 1.5), (w / 2 + 4, 0.6, 1.5)], [1.4, 1.4], 6, IRON)
    return m


def banner_long():
    """One long drop from the top of the back wall to the dais, behind the throne."""
    return _cloth(44, 98, BANNER, BANNER_DARK).move(0, 0, 124)


def banners_pair():
    """Two banners beside the throne and a carved crest above it."""
    m = _cloth(30, 92, BANNER, BANNER_DARK).move(-56, 0, 122)
    m += _cloth(30, 92, BANNER, BANNER_DARK).move(56, 0, 122)
    crest = slab([(-20, 0), (20, 0), (16, 14), (0, 22), (-16, 14)], 4, KEEP_LIGHT, axis="y", center=(0, 0.6, 100))
    crest += slab([(0, 9), (7, 0), (0, -9), (-7, 0)], 1.0, BANNER, axis="y", center=(0, 2.8, 111))
    return m + crest


def brazier(lit=True, scale=1.0):
    m = Mesh()
    for a in (90, 210, 330):
        x, y = 9 * math.cos(math.radians(a)), 9 * math.sin(math.radians(a))
        m += tube([(x * 1.5, y * 1.5, 0), (x * 0.6, y * 0.6, 26)], [1.3, 1.1], 4, IRON_DARK)
    m += column([(24, 7, 7), (30, 13, 13), (34, 14, 14)], 10, KEEP_LIGHT)
    m += column([(33.6, 11, 11), (34.2, 11, 11)], 10, EMBER if lit else ASH, glow=lit)
    if lit:
        fire = cone((0, 0, 33), (0, 0, 54), 9, 6, FLAME)
        fire.glow[:] = True
        m += fire
        core = cone((0, 0, 33), (0, 0, 46), 5, 5, FLAME_CORE)
        core.glow[:] = True
        m += core
    return m.scale(scale)


def lectern():
    """The roll of fighters: a great book open on a slanted oak stand, a quill in an inkhorn."""
    m = box((0, 0, 2), (30, 20, 4), OAK_DARK)
    m += column([(4, 4.4, 4.4), (30, 3.4, 3.4)], 6, OAK)
    top = box((0, 0, 0), (40, 28, 3), OAK)
    book = box((0, 0, 3.0), (46, 30, 3), OAK_DARK)
    for sx in (-1, 1):
        book += box((sx * 11, 0, 5.4), (21, 27, 2.4), PARCHMENT, top_scale=(1.0, 1.0)).rot("y", -sx * 4, about=(sx * 1, 0, 4))
        for k in range(5):
            book += box((sx * 11, -9 + k * 4.2, 6.9), (15, 0.6, 0.3), PARCHMENT_DARK)
    book += tube([(0, -15, 6.8), (0, 15, 6.8)], [0.6, 0.6], 3, BANNER)
    stand = (top + book).rot("x", 26).move(0, 0, 34)
    m += stand
    m += tube([(19, 8, 36), (25, 2, 52)], [0.5, 0.2], 3, PARCHMENT)
    return m


def window_bay(w=60.0, thick=30.0, h=128.0):
    """A tall window cut through the west wall: the embrasure's floor of light and the glass, seen from above."""
    m = box((0, 0, h - 1.0), (thick, w, 2.0), GLASS, glow=True)
    m += box((thick / 2 - 2, 0, h / 2), (2, w, h), GLASS, glow=True)
    return m


def hall(w=760.0, d=520.0, h=128.0, wall=30.0, windows=(110, 250, 390), door=110.0, seed=3):
    """Floor and walls for the sample: x from -w/2 to w/2, world y 0 (back wall) to d (the door), mesh y = 2 x world y.
    The west wall has window bays, the near wall is only a low stub either side of the door, as the game draws it."""
    m = Mesh()
    tile = 40.0
    nx, ny = int(w / tile), int(d / tile)
    # Flagstones in running bond: every other row shifted half a stone, some stones double length.
    for j in range(ny):
        y = (j + 0.5) * tile
        x = -w / 2 - (tile / 2 if j % 2 else 0.0)
        i = 0
        while x < w / 2:
            span = tile * (2 if (i * 5 + j * 3 + seed) % 7 == 0 else 1)
            x0, x1 = max(x, -w / 2), min(x + span, w / 2)
            k = (i * 7 + j * 13 + seed) % 3
            m += box(((x0 + x1) / 2, 2 * y, -1.0), (x1 - x0 - 2.4, 2 * tile - 4.8, 2.0), FLOOR[k])
            x += span
            i += 1
    floor_tris = len(m.tris)
    m += box((0, d, -2.6), (w, 2 * d, 1.0), MORTAR)
    # The back wall with pilasters and stone courses.
    m += box((0, -wall, h / 2), (w + 2 * wall, 2 * wall, h), KEEP)
    for r, z in enumerate(range(16, int(h), 22)):
        m += box((0, 0.3, z), (w, 0.8, 1.2), KEEP_DARK)
        for x in range(int(-w / 2) + (26 if r % 2 else 0), int(w / 2), 52):
            m += box((x, 0.3, z + 11), (1.2, 0.8, 20), KEEP_DARK)
    for x in (-w / 2 + 60, -110, 110, w / 2 - 60):
        m += box((x, 2.0, h / 2), (24, 4.0, h), KEEP_LIGHT)
    m += box((0, -wall, h + 2), (w + 2 * wall, 2 * wall, 4), KEEP_LIGHT)
    # The side walls, seen as their tops; the west one cut by tall window bays.
    for side in (-1, 1):
        x = side * (w / 2 + wall / 2)
        if side < 0:
            edges = [0] + [v for c in windows for v in (c - 30, c + 30)] + [d]
            for a, b in zip(edges[::2], edges[1::2]):
                m += box((x, a + b, h / 2), (wall, 2 * (b - a), h), KEEP)
                m += box((x, a + b, h + 2), (wall, 2 * (b - a), 4), KEEP_LIGHT)
            for c in windows:
                m += window_bay().move(x, 2 * c, 0)
        else:
            m += box((x, d, h / 2), (wall, 2 * d, h), KEEP)
            m += box((x, d, h + 2), (wall, 2 * d, 4), KEEP_LIGHT)
    # The near wall: a low stub either side of the door, the threshold between.
    stub = (w - door) / 2
    for side in (-1, 1):
        m += box((side * (door / 2 + stub / 2), 2 * d + wall, 12), (stub + wall * 2, 2 * wall, 24), KEEP)
        m += box((side * (door / 2 + 8), 2 * d + wall, 40), (16, 2 * wall, 80), KEEP_LIGHT)
    m += box((0, 2 * d + wall, 1), (door, 2 * wall, 2), KEEP_LIGHT)
    return m, floor_tris
