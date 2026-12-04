"""Gem, jewel, potion and coin icons as low-poly models (docs/design/item-icons.md,
Stage 3), and the glyphs of the status effects.

A gem is a cut stone in its kind's color with the kind's symbol set on its
face: weapon gems are lozenges, armor gems rounded hexagons, and the three
sizes are the same stone at 60%, 80% and 100%. A jewel is a cluster of
crystals, a potion a flask, gold a coin. Everything is modeled in the x
(right) and z (up) plane, facing +y, and rendered flat by
tools/gen_item_icons.py. The status glyphs are greys the game recolors by the
status's element, like the Skill glyphs.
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
ATTRIBUTE_COLORS = {
    "lifesteal": "#c42f3a", "poise": "#8d94a4", "swiftness": "#e1b02e", "concussion": "#dc7226",
    "thrift": "#5aa65c", "surge": "#e6d23c", "fleetshot": "#46a9dc", "focus": "#7d58d6",
    "reserve": "#d24aa4", "lingering": "#34ab8c",
    "bulwark": "#667ca4", "vitality": "#cf3a4a", "wellspring": "#3677dc", "second_wind": "#52cba2",
    "soul_vessel": "#a24fd6", "enduring": "#c99a38", "fleetfoot": "#6fbb3c",
    # The rework (2026-10-27): attack gems, Skill gems, armor gems.
    "barbs": "#b8453a", "rending": "#a8283a", "venom": "#5e9e2e", "cinder": "#e0642a", "frost": "#5ab8e6",
    "executioner": "#7a2a3a", "momentum": "#e8a838", "breaker": "#8a6a4a", "reach": "#6a8ec8",
    "riposte": "#c8c04a", "bastion": "#7a8aa8",
    "echo": "#9a6ae0", "quickcast": "#e07ac8", "siphon_soul": "#b04a86", "soul_tap": "#4a7ae0",
    "resonance": "#d89ae0", "wide_cast": "#38b8b0", "mending": "#58c878", "warding_cast": "#4a8acc",
    "thorns": "#5a8a3a", "nimble": "#88c8a8", "stamina_reservoir": "#4ab87a", "mana_font": "#3a5ad0",
    "regrowth": "#d84a5a", "ward": "#4a6ac0", "quickmend": "#6a9ae0", "reprisal": "#c84a9a",
    "steadfast": "#a89868", "stoic": "#98a0b0", "medic": "#e8506a",
}
# How big each size is, against the biggest.
ATTRIBUTE_SCALES = (0.6, 0.8, 1.0)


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


def _spikes(n, r_in, r_out, color=PALE):
    m = Mesh()
    for k in range(n):
        a = 360.0 * k / n
        m += spike(polar(0, 0, r_in, a), polar(0, 0, r_out, a), 4.5, color)
    m.glow[:] = True
    return m


def s_barbs():
    return _spikes(8, 4, 13) + sym([(-4, 4), (4, 4), (4, -4), (-4, -4)])


def s_rending():
    return sym([(-12, 11), (-6, 11), (12, -11), (6, -11)]) + sym([(-12, 3), (-8, 3), (4, -11), (0, -11)]).move(0, 0.5, 0)


def s_venom():
    drop = sym([(0, 12), (7, 0), (8, -6), (4, -11), (-4, -11), (-8, -6), (-7, 0)])
    return drop + disc(2.6, INK, (0, -3), 7).move(0, 2.5, 0)


def s_cinder():
    m = flame(0, -12, 24, 18, PALE)
    m.glow[:] = True
    return m


def s_frost():
    m = Mesh()
    for a in (0, 60, 120):
        m += rod(polar(0, 0, 13, a), polar(0, 0, -13, a), 2.8, PALE, 3.0, glow=True)
    return m


def s_executioner():
    return sym([(-12, 12), (-6, 12), (12, -8), (12, -12), (6, -12), (-12, 6)]) + sym([(2, 12), (12, 12), (12, 2)])


def s_momentum():
    m = Mesh()
    for dx in (-8, 1):
        m += sym([(dx - 4, 10), (dx + 3, 10), (dx + 10, 0), (dx + 3, -10), (dx - 4, -10), (dx + 3, 0)])
    return m


def s_breaker():
    return sym([(-12, 4), (-2, 4), (-6, 12), (4, 0), (-1, 0), (12, -12), (2, -4), (-6, -4)])


def s_reach():
    m = rod((-12, 0), (6, 0), 3.0, PALE, 3.0, glow=True) + spike((5, 0), (14, 0), 12, PALE)
    m.glow[:] = True
    return m + sym([(-12, -7), (-12, 7), (-10, 7), (-10, -7)])


def s_riposte():
    return sym([(-12, -12), (-9, -12), (12, 9), (12, 12), (9, 12), (-12, -9)]) + sym([(12, -12), (9, -12), (-12, 9), (-12, 12), (-9, 12), (12, -9)])


def s_bastion():
    return sym([(-11, 11), (11, 11), (11, 0), (0, -13), (-11, 0)]) + poly([(-3, 5), (3, 5), (3, -3), (-3, -3)], INK, 2.0, 0.0).move(0, 2.5, 0)


def s_echo():
    m = Mesh()
    for r in (4, 8, 12):
        m += ring_(r, 2.2, PALE)
    m.glow[:] = True
    return m


def s_quickcast():
    return sym([(3, 14), (-8, -1), (-1, -1), (-4, -14), (8, 3), (1, 3)]) + sym([(-13, 5), (-9, 5), (-9, 7), (-13, 7)])


def s_siphon_soul():
    drop = sym([(0, 12), (7, 0), (8, -6), (4, -11), (-4, -11), (-8, -6), (-7, 0)])
    return drop + star(4, 5, 1.6, INK, rot=90.0, thick=2.0).move(0, 2.5, 0)


def s_soul_tap():
    return sym([(-4, 13), (4, 13), (4, 8), (11, 0), (9, -9), (-9, -9), (-11, 0), (-4, 8)]) + disc(3, INK, (0, -1), 7).move(0, 2.5, 0)


def s_resonance():
    return star(5, 13, 5.5, PALE, glow=True, rot=90.0, thick=3.0) + ring_(6, 1.8, INK).move(0, 2.5, 0)


def s_wide_cast():
    m = ring_(12, 3.0, PALE)
    m.glow[:] = True
    return m + disc(4, PALE, (0, 0), 7, glow=True)


def s_mending():
    return sym([(-3, 13), (3, 13), (3, 3), (13, 3), (13, -3), (3, -3), (3, -13), (-3, -13), (-3, -3), (-13, -3), (-13, 3), (-3, 3)])


def s_warding_cast():
    return sym([(-10, 11), (10, 11), (10, 0), (0, -13), (-10, 0)]) + star(4, 7, 2.5, INK, rot=90.0, thick=2.0).move(0, 2.5, 3)


def s_thorns():
    return _spikes(6, 3, 13) + disc(5, PALE, (0, 0), 8, glow=True)


def s_nimble():
    return sym([(-12, -9), (-12, 8), (-4, 8), (-2, 0), (12, -3), (12, -9)]) + sym([(-13, 11), (0, 11), (0, 13), (-13, 13)])


def s_stamina_reservoir():
    return sym([(-8, 12), (8, 12), (8, -12), (-8, -12)]) + poly([(-5, -9), (5, -9), (5, 2), (-5, 2)], INK, 2.0, 0.0).move(0, 2.5, 0)


def s_mana_font():
    m = flame(0, -12, 24, 16, PALE)
    m.glow[:] = True
    return m + ring_(12, 2.0, PALE)


def s_regrowth():
    return sym([(0, -12), (-12, 0), (-12, 7), (-7, 11), (0, 6), (7, 11), (12, 7), (12, 0)]) + sym([(-1.5, -9), (1.5, -9), (1.5, 1), (-1.5, 1)]).move(0, 2.5, 0)


def s_ward():
    return sym([(-10, 11), (10, 11), (10, 0), (0, -13), (-10, 0)]) + ring_(5, 2.0, INK).move(0, 2.5, 0)


def s_quickmend():
    return band(4, 7, 20, 300, PALE, 10, 3.0) + sym([(6, 8), (13, 8), (10, 14)]) 


def s_reprisal():
    return sym([(-11, 11), (11, 11), (0, -13)]) + star(4, 6, 2, INK, rot=90.0, thick=2.0).move(0, 2.5, 4)


def s_steadfast():
    return sym([(-10, 12), (10, 12), (10, -12), (-10, -12)]) + rod((-6, 0), (6, 0), 2.6, INK, 2.0).move(0, 2.5, 0)


def s_stoic():
    return sym([(-12, -10), (12, -10), (12, -5), (6, -5), (6, 3), (12, 3), (12, 10), (-12, 10), (-12, 3), (-6, 3), (-6, -5), (-12, -5)])


def s_medic():
    return sym([(-5, 13), (5, 13), (5, 5), (13, 5), (13, -5), (5, -5), (5, -13), (-5, -13), (-5, -5), (-13, -5), (-13, 5), (-5, 5)])


SYMBOLS = {name[2:]: fn for name, fn in globals().items()
           if name.startswith("s_") and name[2:] in ATTRIBUTE_COLORS}


def gem(kind, weapon, size):
    """Gem `kind` at `size` (0 small, 1 medium, 2 large), centered on 0."""
    symbol = SYMBOLS[kind]()
    if weapon:
        symbol = symbol.scale(0.78, 1.0, 0.78)
    m = stone(ATTRIBUTE_COLORS[kind], weapon) + on_face(symbol)
    return m.scale(ATTRIBUTE_SCALES[size])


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


JEWELS = {"power": "#d9423a", "chance": "#45b86a", "chaos": "#8a49d0",
          "upgrade": "#e8b73a", "shuffle": "#3aa9d9"}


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


# --- Statuses (greys, recolored by the status's element) ---

def t_bleeding():
    m = poly([(0, 18), (11, 0), (12, -8), (6, -16), (-6, -16), (-12, -8), (-11, 0)], LIGHT, 5.0, 0.3)
    return m + poly([(-6, -2), (-3, 3), (-3, -8), (-7, -9)], CORE, 2.0, 0.0, glow=True).move(0, 3, 0)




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


def t_slowed():
    m = Mesh()
    for k in range(6):
        a = 60 * k
        m += rod((0, 0), polar(0, 0, 18, a), 3.2, LIGHT)
        for t in (9, 13):
            m += rod(polar(0, 0, t, a), polar(0, 0, t + 4.6, a + 40), 1.8, CORE, 3.0)
            m += rod(polar(0, 0, t, a), polar(0, 0, t + 4.6, a - 40), 1.8, CORE, 3.0)
    return m + disc(3.4, CORE, glow=True, n=6)




def t_uplifted():
    # Two stacked chevrons pointing up: lifted, quicker on the feet.
    m = Mesh()
    for y, c in ((-6, LIGHT), (6, CORE)):
        m += rod((-12, y + 8), (0, y - 4), 3.4, c)
        m += rod((12, y + 8), (0, y - 4), 3.4, c)
    return m + disc(2.6, CORE, glow=True, n=6).move(0, -14, 0)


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


def t_stunned():
    # A head ringed by three spinning stars.
    m = poly([(-9, 10), (-10, 2), (-5, -5), (5, -5), (10, 2), (9, 10), (4, 14), (-4, 14)], LIGHT, 5.0, 0.3)
    for ang in (-150, -90, -30):
        cx, cz = polar(0, -8, 17, ang)
        m += poly([(cx, cz - 6), (cx + 2, cz - 2), (cx + 6, cz), (cx + 2, cz + 2), (cx, cz + 6), (cx - 2, cz + 2), (cx - 6, cz), (cx - 2, cz - 2)], MID, 3.0, 0.0).move(0, 4, 0)
    return m


def t_knockback():
    # A body shoved away: a block with three speed bars behind it and an arrow head.
    m = poly([(2, -9), (14, -9), (14, 9), (2, 9)], LIGHT, 5.0, 0.3)
    for z in (-6, 0, 6):
        m += poly([(-15, z - 1.5), (-3, z - 1.5), (-3, z + 1.5), (-15, z + 1.5)], MID, 3.0, 0.0)
    return m + poly([(16, -4), (22, 0), (16, 4)], CORE, 4.0, 0.0)


def t_interrupted():
    # A cast bar cut in two by a jagged crack.
    m = poly([(-18, -5), (-3, -5), (-1, 0), (-4, 5), (-18, 5)], LIGHT, 4.0, 0.3)
    m += poly([(3, -5), (18, -5), (18, 5), (2, 5), (5, 0)], MID, 4.0, 0.3)
    return m + poly([(-2, -14), (3, -4), (0, -1), (4, 4), (-1, 14), (-2, 4), (-4, 0), (-1, -4)], CORE, 6.0, 0.0)


def t_challenged():
    # An exclamation mark: a taunt, the enemy's eyes on you.
    m = poly([(-4, -16), (4, -16), (3, 4), (-3, 4)], LIGHT, 4.0, 0.3)
    return m + poly([(-3, 8), (3, 8), (3, 14), (-3, 14)], CORE, 5.0, 0.0)


def t_ripping():
    # A wound torn wide open: the bleeding glyph, split in two.
    return t_bleeding() + poly([(-16, -2), (16, -2), (16, 2), (-16, 2)], CORE, 3.0, 0.0)


# --- Statuses of the hand-designed Skill trees (2026-12-04): simple marks built from the shapes above ---

def _page():
    # A page with ruled lines: notes in the margin.
    m = poly([(-11, -16), (11, -16), (11, 16), (-11, 16)], LIGHT, 4.0, 0.3)
    for y in (-8, -1, 6):
        m += rod((-6, y), (6, y), 1.8, DARK, 1.5)
    return m


def _shield(color=LIGHT):
    return poly([(-13, -12), (13, -12), (13, 2), (0, 17), (-13, 2)], color, 5.0, 0.3)


def t_annotated():
    return _page() + disc(3.2, CORE, glow=True, n=6).move(8, 12, 0)


def t_marginalia():
    return _page() + rod((12, -12), (12, 12), 2.6, CORE, 3.0)


def t_ascended():
    m = Mesh()
    for y, c in ((-8, LIGHT), (2, CORE), (12, LIGHT)):
        m += rod((-12, y + 8), (0, y - 4), 3.4, c)
        m += rod((12, y + 8), (0, y - 4), 3.4, c)
    return m


def t_asn_easy_prey():
    # A crosshair: this enemy is marked for the knife.
    m = Mesh()
    for a in (0, 90, 180, 270):
        m += rod(polar(0, 0, 8, a), polar(0, 0, 17, a), 2.6, LIGHT)
    for k in range(12):
        m += rod(polar(0, 0, 11, 30 * k), polar(0, 0, 11, 30 * k + 30), 2.4, CORE)
    return m + disc(2.6, CORE, glow=True, n=6)


def t_asn_eclipse():
    # A dark disc with a bright rim: the sun behind the shadow.
    m = disc(15, LIGHT, n=14) + disc(11, DARK, n=14).move(5, 2, 0)
    return m + disc(3.0, CORE, glow=True, n=6).move(-9, -7, 0)


def t_asn_killing_frost():
    m = Mesh()
    for k in range(8):
        a = 45 * k
        m += rod((0, 0), polar(0, 0, 18, a), 3.0, LIGHT)
        m += rod(polar(0, 0, 11, a), polar(0, 0, 15, a + 35), 1.8, CORE, 3.0)
        m += rod(polar(0, 0, 11, a), polar(0, 0, 15, a - 35), 1.8, CORE, 3.0)
    return m + disc(3.4, CORE, glow=True, n=6)


def t_chilled():
    m = Mesh()
    for k in range(3):
        m += rod(polar(0, 0, -16, 60 * k), polar(0, 0, 16, 60 * k), 3.2, LIGHT)
    return m + disc(3.0, CORE, glow=True, n=6)


def t_banner_blessing():
    m = rod((-8, -17), (-8, 17), 2.8, DARK, 3.0)
    return m + poly([(-7, -16), (14, -10), (6, -5), (14, 1), (-7, 4)], LIGHT, 4.0, 0.3)


def t_carried_ward():
    return _shield(LIGHT) + disc(3.4, CORE, glow=True, n=6).move(0, -2, 0)


def t_fire_shield():
    return _shield(MID) + _flame_shape(14, 16, 3, CORE, base=-7, thick=7.0)


def t_flaming_sword():
    m = rod((0, 16), (0, -10), 3.6, LIGHT)
    m += rod((-8, 10), (8, 10), 3.0, DARK)
    return m + _flame_shape(10, 12, 2, CORE, base=-10, thick=6.0)


def t_guardian_angel():
    m = Mesh()
    for s in (-1, 1):
        m += poly([(s * 3, 4), (s * 17, 12), (s * 20, 0), (s * 15, -8), (s * 4, -4)], LIGHT, 4.0, 0.3)
    return m + disc(5.0, CORE, glow=True, n=8).move(0, -12, 0)


def t_judged():
    # Scales: the verdict is out.
    m = rod((0, -16), (0, 14), 2.6, DARK) + rod((-14, -10), (14, -10), 2.6, LIGHT)
    for s in (-1, 1):
        m += rod((s * 14, -10), (s * 14, 0), 1.4, DARK)
        m += poly([(s * 14 - 7, 0), (s * 14 + 7, 0), (s * 14 + 4, 6), (s * 14 - 4, 6)], CORE, 3.0, 0.0)
    return m


def t_judgment_mark():
    m = Mesh()
    for k in range(12):
        m += rod(polar(0, 0, 14, 30 * k), polar(0, 0, 14, 30 * k + 30), 2.6, LIGHT)
    return m + poly([(-6, -6), (6, -6), (0, 8)], CORE, 4.0, 0.0, glow=True)


def t_monk_dojo():
    # A gate: two posts and a lintel.
    m = rod((-11, 16), (-11, -8), 3.4, LIGHT) + rod((11, 16), (11, -8), 3.4, LIGHT)
    m += rod((-16, -10), (16, -10), 3.8, CORE)
    return m + rod((-9, -3), (9, -3), 2.4, DARK)


def t_monk_vault_blessing():
    m = Mesh()
    for y, c in ((-4, LIGHT), (6, CORE)):
        m += rod((-12, y + 8), (0, y - 4), 3.4, c)
        m += rod((12, y + 8), (0, y - 4), 3.4, c)
    for k in range(10):
        m += rod(polar(0, -12, 6, 36 * k), polar(0, -12, 6, 36 * k + 36), 1.8, LIGHT)
    return m


def t_sanctuary_ward():
    m = Mesh()
    for k in range(14):
        m += rod(polar(0, 0, 16, 360 / 14 * k), polar(0, 0, 16, 360 / 14 * (k + 1)), 2.8, LIGHT)
    return m + rod((0, -9), (0, 9), 3.2, CORE) + rod((-6, -2), (6, -2), 3.2, CORE)


def t_sentenced():
    # Bars: the court has spoken.
    m = Mesh()
    for x in (-10, -3.5, 3.5, 10):
        m += rod((x, -15), (x, 15), 3.0, LIGHT)
    return m + rod((-14, -15), (14, -15), 3.2, DARK) + rod((-14, 15), (14, 15), 3.2, DARK)


def t_sentenced_gagged():
    return t_sentenced() + rod((-15, 0), (15, 0), 4.4, CORE)

def t_wield_dawn():
    # A rising sun over a blade: the weapon shines.
    m = rod((0, 16), (0, -4), 3.2, LIGHT) + rod((-7, 8), (7, 8), 2.8, DARK)
    for k in range(7):
        m += rod(polar(0, -8, 8, 180 + 30 * k), polar(0, -8, 14, 180 + 30 * k), 2.2, CORE)
    return m + disc(4.0, CORE, glow=True, n=8).move(0, -8, 0)



STATUS_GLYPHS = {name[2:]: fn for name, fn in globals().items() if name.startswith("t_")}
