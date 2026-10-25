"""Gem, jewel, potion and coin icons as low-poly models (docs/design/item-icons.md,
Stage 3), and the glyphs of the status effects.

A gem is a cut stone in its kind's color with the kind's symbol set on its
face: weapon gems are lozenges, armor gems rounded hexagons, and the three
sizes are the same stone at 60%, 80% and 100%. A jewel is a cluster of
crystals, a potion a flask, gold a coin. Everything is modeled in the x
(right) and z (up) plane, facing +y, and rendered flat by
tools/gen_item_icons.py. The status glyphs are greys the game recolors by the
status's damage type, like the Skill glyphs.
"""
import math

from mesh import Mesh, box, column, cone, sphere, tube
import skill_glyphs
from skill_glyphs import CORE, DARK, LIGHT, MID, band, disc, flame, orb, poly, polar, ring_, rod, spike, star

PALE = "#f6f0dc"
INK = "#2a1f2e"
# The symbol is set slightly in front of the stone's face.
FACE = 7.5

# --- Gems ---

# Each kind: (stone color, shape: "lozenge" for weapon gems, "round" for armor gems).
GEM_COLORS = {
    "lifesteal": "#c42f3a", "poise": "#8d94a4", "swiftness": "#e1b02e", "concussion": "#dc7226",
    "thrift": "#5aa65c", "surge": "#e6d23c", "fleetshot": "#46a9dc", "focus": "#7d58d6",
    "reserve": "#d24aa4", "lingering": "#34ab8c",
    "bulwark": "#667ca4", "vitality": "#cf3a4a", "wellspring": "#3677dc", "second_wind": "#52cba2",
    "soul_vessel": "#a24fd6", "enduring": "#c99a38", "fleetfoot": "#6fbb3c",
}
# How big each size is, against the biggest.
GEM_SCALES = (0.6, 0.8, 1.0)


def stone(color, weapon):
    """The cut stone: a lozenge (weapon) or a rounded hexagon (armor), faceted,
    with a lighter crown."""
    if weapon:
        body = sphere((0, 0, 0), (19, 6.5, 22), 4, 2, color)
        crown = sphere((-3.5, 3, 4), (6, 3, 8), 4, 2, _lighter(color), glow=False)
        return body + crown
    body = sphere((0, 0, 0), (19, 7.5, 19), 6, 4, color)
    crown = sphere((-4, 3.5, 5), (7, 3, 7), 6, 2, _lighter(color))
    return body + crown


def _lighter(color):
    h = color.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) for i in (0, 2, 4))
    return "#%02x%02x%02x" % tuple(min(255, int(c + (255 - c) * 0.35)) for c in (r, g, b))


def on_face(m, y=FACE):
    """A flat symbol, glowing pale, moved in front of the stone."""
    return m.move(0, y, 0)


def sym(points, thick=3.0, color=PALE):
    return poly(points, color, thick, inset=0.25, glow=True)


def s_lifesteal():
    drop = sym([(0, 12), (7, 0), (8, -6), (4, -11), (-4, -11), (-8, -6), (-7, 0)])
    return drop + poly([(-1.4, -3), (1.4, -3), (1.4, 0), (4, 0), (4, 3), (1.4, 3), (1.4, 6), (-1.4, 6), (-1.4, 3), (-4, 3),
                        (-4, 0), (-1.4, 0)], INK, 2.0, 0.0).move(0, 2.5, 0)


def s_poise():
    return (sym([(-11, -10), (11, -10), (11, -5), (6, -5), (6, 3), (11, 3), (11, 10), (-11, 10), (-11, 3), (-6, 3), (-6, -5),
                 (-11, -5)]))


def s_swiftness():
    m = Mesh()
    for dx in (-6, 5):
        m += sym([(dx - 5, 11), (dx + 2, 11), (dx + 8, 0), (dx + 2, -11), (dx - 5, -11), (dx + 1, 0)])
    return m


def s_concussion():
    return star(8, 13, 6, PALE, glow=True, rot=90.0, thick=3.0)


def s_thrift():
    m = ring_(11, 3.6, PALE).recolor(PALE)
    m.glow[:] = True
    return m + poly([(-5, -1.6), (5, -1.6), (5, 1.6), (-5, 1.6)], PALE, 3.0, 0.0, glow=True)


def s_surge():
    return sym([(3, 14), (-8, -1), (-1, -1), (-4, -14), (8, 3), (1, 3)])


def s_fleetshot():
    m = rod((-12, 0), (6, 0), 3.0, PALE, 3.0, glow=True) + spike((4, 0), (14, 0), 11, PALE)
    m.glow[:] = True
    return m + sym([(-12, 5), (-12, 9), (-7, 9)]) + sym([(-12, -5), (-12, -9), (-7, -9)])


def s_focus():
    m = ring_(11, 3.0, PALE)
    m.glow[:] = True
    return m + sym([(-1.8, -14), (1.8, -14), (1.8, 14), (-1.8, 14)]) + sym([(-14, -1.8), (14, -1.8), (14, 1.8), (-14, 1.8)])


def s_reserve():
    return star(5, 13, 5.5, PALE, glow=True, rot=90.0, thick=3.0)


def s_lingering():
    return sym([(-8, 12), (8, 12), (2, 0), (8, -12), (-8, -12), (-2, 0)])


def s_bulwark():
    return sym([(-10, 11), (10, 11), (10, 0), (0, -13), (-10, 0)])


def s_vitality():
    return sym([(0, -12), (-12, 0), (-12, 7), (-7, 11), (0, 6), (7, 11), (12, 7), (12, 0)])


def s_wellspring():
    m = Mesh()
    for k, z in enumerate((7, 0, -7)):
        pts = [(x, z + 2.6 * math.sin(x / 3.2)) for x in range(-12, 13, 3)]
        m += tube([(x, 0, zz) for x, zz in pts], [1.7] * len(pts), 4, PALE)
    m.glow[:] = True
    return m


def s_second_wind():
    m = band(5, 7.6, 20, 300, PALE, 10, 3.0) + band(10, 12.6, 80, 360, PALE, 10, 3.0)
    m.glow[:] = True
    return m


def s_soul_vessel():
    return sym([(-4, 13), (4, 13), (4, 8), (11, 0), (9, -9), (-9, -9), (-11, 0), (-4, 8)])


def s_enduring():
    m = ring_(12, 3.0, PALE)
    m.glow[:] = True
    return m + sym([(-1.6, 0), (1.6, 0), (1.6, 8), (-1.6, 8)]) + sym([(0, -1.4), (6, -4), (6, -1), (0, 1.8)])


def s_fleetfoot():
    return sym([(-12, -9), (-12, 8), (-4, 8), (-2, 0), (12, -3), (12, -9)])


SYMBOLS = {name[2:]: fn for name, fn in globals().items()
           if name.startswith("s_") and name[2:] in GEM_COLORS}


def gem(kind, weapon, size):
    """Gem `kind` at `size` (0 small, 1 medium, 2 large), centered on 0."""
    symbol = SYMBOLS[kind]()
    if weapon:
        symbol = symbol.scale(0.78, 1.0, 0.78)
    m = stone(GEM_COLORS[kind], weapon) + on_face(symbol)
    return m.scale(GEM_SCALES[size])


# --- Jewels ---

def crystal(r, h, color, at=(0, 0), lean=0.0):
    """A six-sided crystal standing on the ground at (x, z) = `at`."""
    body = column([(0.0, r * 0.8, r * 0.8), (h * 0.62, r, r)], 6, color)
    tip = cone((0, 0, h * 0.62), (0, 0, h), r * 0.95, 6, _lighter(color))
    m = body + tip
    if lean:
        m = m.rot("y", lean)
    return m.move(at[0], 0, at[1])


def jewel(color):
    """Three crystals in a cluster, the tall one in the middle."""
    return crystal(5.5, 24, color, (0, -15)) + crystal(4.5, 17, color, (-9, -15), -14) + crystal(4.5, 15, color, (9, -15), 14)


JEWELS = {"power": "#d9423a", "chance": "#45b86a", "chaos": "#8a49d0"}


# --- Potions and gold ---

GLASS = "#cfe2ea"
CORK = "#a77a4a"
POTIONS = {"health": "#d33a43", "mana": "#3a74e0"}


def potion(color):
    """A round flask with a neck and a cork, filled with `color`."""
    glass = sphere((0, 0, 0), (13, 7, 13), 8, 5, GLASS)
    liquid = sphere((0, 1, -0.5), (11.5, 6.5, 11.5), 8, 5, color)
    neck = column([(10.0, 4.4, 4.4), (19.0, 3.6, 3.6)], 8, GLASS)
    fill = column([(10.0, 3.5, 3.5), (15.0, 3.0, 3.0)], 8, color)
    cork = column([(19.0, 3.9, 3.9), (24.0, 4.6, 4.6)], 7, CORK)
    shine = sphere((-5, 7.5, 4), (2.2, 1.2, 4.5), 5, 3, "#ffffff", glow=True)
    return (glass + liquid + neck + fill + cork + shine).move(0, 0, -6)


def coin():
    """A gold coin facing front: a thick disc with a dark rim, a bright face, a raised
    inner disc and a star."""
    rim = column([(-3.5, 17.6, 17.6), (3.5, 17.6, 17.6)], 14, "#a8741f").rot("x", -90)
    face = column([(3.0, 15.4, 15.4), (4.2, 15.4, 15.4)], 14, "#e0b13a").rot("x", -90)
    inner = column([(4.2, 11.0, 11.0), (5.6, 11.0, 11.0)], 14, "#f4d46a").rot("x", -90)
    mark = star(5, 7.5, 3.2, "#b98420", glow=False, thick=2.0).move(0, 6.5, 0)
    return rim + face + inner + mark


# --- Statuses (greys, recolored by the status's damage type) ---

def t_bleeding():
    m = poly([(0, 18), (11, 0), (12, -8), (6, -16), (-6, -16), (-12, -8), (-11, 0)], LIGHT, 5.0, 0.3)
    return m + poly([(-6, -2), (-3, 3), (-3, -8), (-7, -9)], CORE, 2.0, 0.0, glow=True).move(0, 3, 0)


def t_bound():
    m = Mesh()
    for dx, w in ((-9, 0), (9, 0)):
        m += ring_(9, 3.8, LIGHT, at=(dx, 0), n=10)
    return m + rod((-9, 0), (9, 0), 3.0, MID, 4.0)


def _flame_shape(w, h, lean, color, base=-15, thick=5.0):
    """A curved flame: round at the foot, its tip bent sideways."""
    left, right = [], []
    for k in range(1, 10):
        t = k / 10.0
        half = w / 2 * math.sin(math.pi * t ** 0.62) * (1 - 0.2 * t)
        bend = lean * t ** 2
        left.append((bend - half, base + h * t))
        right.append((bend + half, base + h * t))
    tip = (lean * 1.15, base + h)
    foot = [(-w * 0.28, base - 0.5), (w * 0.28, base - 0.5)]
    pts = foot[:1] + left + [tip] + right[::-1] + foot[1:]
    return poly(pts, color, thick, 0.3)


def t_burning():
    return (_flame_shape(30, 32, 7, MID) + _flame_shape(19, 21, 4, LIGHT, thick=6.0).move(0, 1, 0)
            + _flame_shape(9, 11, 2, CORE, thick=7.0).move(0, 2, 0))


def t_chilled():
    m = Mesh()
    for k in range(6):
        a = 60 * k
        m += rod((0, 0), polar(0, 0, 18, a), 3.2, LIGHT)
        for t in (9, 13):
            m += rod(polar(0, 0, t, a), polar(0, 0, t + 4.6, a + 40), 1.8, CORE, 3.0)
            m += rod(polar(0, 0, t, a), polar(0, 0, t + 4.6, a - 40), 1.8, CORE, 3.0)
    return m + disc(3.4, CORE, glow=True, n=6)


def t_dazed():
    m = band(3, 6, 0, 300, LIGHT, 10, 4.0) + band(8.5, 11.5, 40, 340, MID, 12, 4.0) + band(14, 17, 90, 390, LIGHT, 14, 4.0)
    for k in range(3):
        c = polar(0, 0, 18, 100 + 120 * k)
        m += star(4, 5, 2, CORE, at=c, glow=True, thick=3.0)
    return m


def t_poisoned():
    skull = poly([(-12, 4), (-10, 12), (-4, 17), (4, 17), (10, 12), (12, 4), (8, -2), (7, -8), (-7, -8), (-8, -2)], LIGHT, 5.0, 0.3)
    m = skull + poly([(-7, 4), (-2, 4), (-2, 9), (-7, 9)], DARK, 2.0, 0.0).move(0, 3, 0)
    m += poly([(2, 4), (7, 4), (7, 9), (2, 9)], DARK, 2.0, 0.0).move(0, 3, 0)
    for x in (-4, 0, 4):
        m += poly([(x - 1.2, -8), (x + 1.2, -8), (x + 1.2, -13), (x - 1.2, -13)], MID, 3.0, 0.0)
    return m


def t_rooted():
    m = Mesh()
    for a in (-35, -10, 15, 40):
        pts = [(0, 6), polar(0, 6, 8, -90 + a), polar(0, 6, 16, -90 + a * 1.4), polar(0, 6, 22, -90 + a * 1.9)]
        m += tube([(x, 0, z) for x, z in pts], [3.2, 2.6, 1.8, 1.0], 5, LIGHT)
    return m + poly([(-9, 16), (9, 16), (11, 6), (0, 3), (-11, 6)], MID, 5.0, 0.3)


def t_staggered():
    m = poly([(-14, 14), (14, 14), (14, 0), (0, -16), (-14, 0)], LIGHT, 5.0, 0.3)
    crack = [(2, 14), (-3, 5), (3, 0), (-2, -7), (1, -14)]
    for a, b in zip(crack, crack[1:]):
        m += rod(a, b, 2.4, DARK, 3.0).move(0, 3.5, 0)
    return m


def t_winded():
    m = Mesh()
    for k, (r, a0, a1) in enumerate(((17, 20, 250), (11, 80, 310), (5, 150, 380))):
        m += band(r - 1.6, r + 1.6, a0, a1, LIGHT if k != 1 else MID, 12, 4.0)
    return m + spike((8, 14), (18, 8), 6, CORE)


STATUS_GLYPHS = {name[2:]: fn for name, fn in globals().items() if name.startswith("t_")}
