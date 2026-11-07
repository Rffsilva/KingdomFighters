"""The Barrowfields bosses' weapons (docs/design/barrowfields.md): drawn like the other held weapons (grip at the
top, modeled along -z). weapons.py merges WEAPONS from here.

  choirmaster_rod    the Hollow Choir: a long baton of black wood, a pale tuning fork of bone at its tip
  gravedigger_spade  Knell: a long haft and a broad dented iron spade, a lantern hooked under the blade
  wren_rapier        Sir Marrow-and-Wren: a thin rapier with a swept gold hilt and a lace-wrapped grip
  iron_compass       the Bone Cartographer: a brass pointer rod with a glowing compass ring and a needle
  hollow_sceptre     Morwen: a tall black sceptre topped by a ring of hollow light and a clock hand
"""
import math

from weapons import *  # noqa: F401,F403 (the shapes and the colors)

OSSEOUS = "#e9e1c9"
OSSEOUS_SHADE = "#bdb292"
BATON = "#25232d"
BATON_LIGHT = "#403d4e"
IRON_OLD = "#4a4a54"
IRON_OLD_LIGHT = "#6c6c7a"
MUD_WOOD = "#5a4430"
MUD_WOOD_LIGHT = "#7a6044"
BRASS = "#b9923c"
BRASS_DARK = "#7e6224"
LANTERN = "#ffcf7a"
LACE = "#e9e4d2"
STEEL_OLD = "#aeb4c0"
STEEL_OLD_DARK = "#7e8490"
CYAN = "#6fd6ff"
CYAN_DARK = "#3a9ccf"
HOLLOW = "#d8f4ff"
HOLLOW_DARK = "#7fb8d8"
GOWN = "#15131c"
GOWN_LIGHT = "#2a2736"
SILVER = "#c6c8d4"


def glowing(mesh):
    mesh.glow[:] = True
    return mesh


def choirmaster_rod():
    L = 112
    m = shaft(1, -24, 2.4, BATON, r1=2.6)
    m += bands([-4, -8, -12], 3.2, BATON_LIGHT, 1.4)
    m += sphere((0, 0, 2.4), (4.0, 4.0, 3.6), 6, 3, OSSEOUS_SHADE)
    m += shaft(-24, -L + 34, 2.2, BATON, r1=1.9)
    # A cord with a little bone charm at the grip.
    m += tube([(2.4, 0.8, -22), (4.4, 1.6, -34)], [0.5, 0.4], 3, STRAP)
    m += sphere((4.4, 1.6, -36), (1.6, 1.4, 1.8), 4, 3, OSSEOUS)
    # The tuning fork at the tip: two long bone prongs on a collar, a note's glow between.
    fork = Mesh()
    fork += column([(-2.0, 3.6, 3.6), (4.0, 4.4, 4.4), (6.0, 3.4, 3.4)], 7, BRASS_DARK)
    for sx in (-1, 1):
        fork += tube([(sx * 2.0, 0, 5.0), (sx * 4.6, 0, 12.0), (sx * 4.6, 0, 26.0), (sx * 3.8, 0, 36.0)],
                     [2.1, 2.3, 2.0, 1.4], 5, OSSEOUS)
        fork += sphere((sx * 3.8, 0, 37.0), (2.0, 2.0, 2.2), 5, 3, OSSEOUS_SHADE)
    fork += glowing(tube([(0, 0, 16.0), (0, 0, 28.0)], [0.9, 0.9], 4, HOLLOW_DARK))
    fork += glowing(sphere((0, 0, 29.0), (1.6, 1.0, 1.6), 4, 3, HOLLOW))
    fork = fork.rot("y", 180).move(0, 0, -L + 30)
    return m + fork


def gravedigger_spade():
    L = 122
    m = shaft(1, -20, 2.6, MUD_WOOD, r1=2.8)
    m += bands([-4, -8, -12, -16], 3.4, STRAP, 1.6)
    # A T-grip at the top.
    m += box((0, 0, 3.0), (14.0, 3.6, 3.4), MUD_WOOD_LIGHT)
    m += shaft(-20, -L + 42, 2.4, MUD_WOOD, r1=2.2)
    m += sphere((1.6, 0.6, -50), (2.4, 2.0, 3.0), 5, 3, MUD_WOOD_LIGHT).jitter(0.3, 5)
    # The spade: a broad dented iron blade with a collar and a rusted rim.
    top = -L + 46
    m += box((0, 0, top), (6.4, 4.4, 8.0), IRON_OLD)
    blade_pts = [(-9.0, top - 4), (9.0, top - 4), (10.6, top - 18), (7.0, top - 34), (0.0, top - 42), (-7.0, top - 34),
                 (-10.6, top - 18)]
    m += blade(blade_pts, 3.6, IRON_OLD_LIGHT, inset=0.4)
    m += blade([(-5.0, top - 8), (5.0, top - 8), (5.8, top - 18), (0, top - 30), (-5.8, top - 18)], 3.9, IRON_OLD, inset=0.3)
    for x, z in ((-6.0, top - 22), (5.0, top - 14), (2.0, top - 30)):
        m += sphere((x, 1.9, z), (1.6, 0.8, 1.8), 4, 2, "#70452f")
    # A lantern hooked under the collar: a glowing cage on a chain.
    m += tube([(3.4, 0.6, top - 1), (9.0, 1.4, top - 9)], [0.5, 0.5], 3, BRASS_DARK)
    m += box((9.4, 1.4, top - 15), (5.6, 5.0, 8.0), BRASS_DARK)
    m += glowing(box((9.4, 1.4, top - 15), (3.6, 3.0, 5.6), LANTERN))
    m += cone((9.4, 1.4, top - 11), (9.4, 1.4, top - 7.4), 3.4, 4, BRASS)
    return m


def wren_rapier():
    L = 118
    m = shaft(1, -16, 1.9, LACE, r1=2.0)
    m += bands([-3, -6, -9, -12], 2.6, BRASS_DARK, 1.0)
    m += sphere((0, 0, 2.4), (3.2, 3.2, 3.0), 6, 3, BRASS)
    # The swept hilt: a basket of gold bars and a cup guard.
    m += column([(-17.0, 7.0, 7.0), (-20.0, 6.0, 6.0), (-23.0, 2.2, 2.2)], 8, BRASS)
    for sx in (-1, 1):
        m += tube([(sx * 6.0, 0, -18.0), (sx * 11.0, 0, -22.0), (sx * 12.0, 0, -29.0), (sx * 7.0, 0, -32.0)],
                  [1.1, 1.1, 1.1, 1.1], 4, BRASS)
    m += tube([(-13.0, 0, -22.0), (-2.0, 3.0, -18.0), (13.0, 0, -22.0)], [1.3, 1.3, 1.3], 4, BRASS_DARK)
    m += box((0, 0, -24.5), (26.0, 2.6, 2.0), BRASS)
    # The thin, long blade with a central ridge, a fine point and a worn edge.
    m += blade([(-2.2, -25.0), (2.2, -25.0), (1.7, -L + 12), (0, -L), (-1.7, -L + 12)], 2.6, STEEL_OLD, inset=0.5)
    m += blade([(-0.5, -26.0), (0.5, -26.0), (0.3, -L + 30), (-0.3, -L + 30)], 2.9, STEEL_OLD_DARK, inset=0.1)
    # Faded lace tied at the guard.
    m += tube([(4.0, 1.4, -26.0), (7.4, 2.2, -36.0), (5.4, 2.6, -44.0)], [1.2, 1.1, 0.0], 4, LACE, squash=0.4)
    m += tube([(-4.0, 1.4, -26.0), (-7.0, 2.2, -33.0), (-5.0, 2.6, -39.0)], [1.2, 1.1, 0.0], 4, LACE, squash=0.4)
    return m


def iron_compass():
    L = 114
    m = shaft(1, -20, 2.4, BRASS_DARK, r1=2.6)
    m += bands([-4, -8, -12, -16], 3.2, BRASS, 1.4)
    m += sphere((0, 0, 2.4), (3.8, 3.8, 3.4), 6, 3, BRASS)
    m += shaft(-20, -L + 42, 2.0, BRASS_DARK, r1=1.8)
    for z in (-34, -50, -66):
        m += column([(z, 3.0, 3.0), (z - 1.6, 3.0, 3.0)], 6, BRASS)
    # The head: a big brass compass ring, glass, ticks, a red and a white needle.
    head = Mesh()
    pts = [(11.0 * math.sin(math.radians(t)), 0, 11.0 * math.cos(math.radians(t))) for t in range(0, 361, 30)]
    head += tube(pts, [2.2] * len(pts), 5, BRASS)
    pts2 = [(8.6 * math.sin(math.radians(t)), 0, 8.6 * math.cos(math.radians(t))) for t in range(0, 361, 30)]
    head += tube(pts2, [1.0] * len(pts2), 4, BRASS_DARK)
    head += glowing(slab([(8.0 * math.cos(math.radians(t)), 8.0 * math.sin(math.radians(t))) for t in range(0, 360, 30)], 1.4, CYAN_DARK,
                         axis="y"))
    for t in range(0, 360, 45):
        a = math.radians(t)
        head += box((7.0 * math.sin(a), 1.3, 7.0 * math.cos(a)), (1.0, 0.8, 2.6 if t % 90 == 0 else 1.4), HOLLOW).rot(
            "y", -t, about=(7.0 * math.sin(a), 1.3, 7.0 * math.cos(a)))
    head += blade([(0, 12.0), (2.0, 0), (0, -2.0), (-2.0, 0)], 1.2, "#c8402e", inset=0.1).rot("y", 28)
    head += blade([(0, -12.0), (2.0, 0), (0, 2.0), (-2.0, 0)], 1.2, HOLLOW, inset=0.1).rot("y", 28)
    head += sphere((0, 1.0, 0), (1.6, 1.0, 1.6), 4, 3, BRASS)
    # Three little legs, to stand it on a map.
    for sx in (-1, 0, 1):
        head += tube([(sx * 6.0, 0, -10.0), (sx * 8.0, 0, -17.0)], [1.0, 0.6], 3, BRASS_DARK)
    head = head.move(0, 0, -L + 24)
    m += head
    m += tube([(0, 0, -L + 36), (0, 0, -L + 44)], [3.4, 3.4], 6, BRASS)
    return m


def hollow_sceptre():
    L = 128
    m = shaft(1, -22, 2.8, GOWN, r1=3.0)
    m += bands([-4, -8, -12, -16], 3.6, GOWN_LIGHT, 1.4)
    m += sphere((0, 0, 2.6), (4.6, 4.6, 4.0), 6, 3, SILVER)
    m += shaft(-22, -L + 40, 2.6, GOWN, r1=2.2)
    # Silver rings down the shaft and a veil of ash cloth.
    for z in (-32, -52, -72):
        m += column([(z, 3.8, 3.8), (z - 1.4, 3.8, 3.8)], 7, SILVER)
    m += tube([(3.0, 0.8, -58), (6.4, 2.0, -70), (4.6, 2.4, -86)], [1.4, 1.2, 0.0], 4, "#8a8794", squash=0.4)
    m += tube([(-3.0, 0.8, -54), (-6.8, 2.0, -64), (-5.0, 2.4, -78)], [1.4, 1.2, 0.0], 4, "#6e6c78", squash=0.4)
    # The head: black prongs holding a great ring of hollow light, a clock hand across it.
    head = Mesh()
    head += column([(-2.0, 4.2, 4.2), (4.0, 5.0, 5.0), (7.0, 3.6, 3.6)], 7, SILVER)
    for a in (60, 180, 300):
        r = math.radians(a)
        head += tube([(5.0 * math.sin(r), 5.0 * math.cos(r), 6.0), (9.0 * math.sin(r), 9.0 * math.cos(r), 14.0),
                      (8.0 * math.sin(r), 8.0 * math.cos(r), 22.0)], [1.8, 1.6, 0.0], 4, GOWN_LIGHT)
    ringpts = [(12.0 * math.sin(math.radians(t)), 0, 25.0 + 12.0 * math.cos(math.radians(t))) for t in range(0, 361, 30)]
    head += glowing(tube(ringpts, [2.2] * len(ringpts), 5, HOLLOW))
    ringpts2 = [(9.4 * math.sin(math.radians(t)), 0, 25.0 + 9.4 * math.cos(math.radians(t))) for t in range(0, 361, 30)]
    head += glowing(tube(ringpts2, [1.0] * len(ringpts2), 4, HOLLOW_DARK))
    # Twelve hour ticks, the hand and a hollow centre.
    for h in range(12):
        a = math.radians(h * 30)
        head += glowing(box((7.0 * math.sin(a), 0.6, 25.0 + 7.0 * math.cos(a)), (0.9, 0.7, 2.0 if h % 3 == 0 else 1.0), HOLLOW)).rot(
            "y", -h * 30, about=(7.0 * math.sin(a), 0.6, 25.0 + 7.0 * math.cos(a)))
    head += glowing(blade([(-0.9, 25.0), (0.9, 25.0), (0.5, 36.0), (-0.5, 36.0)], 1.0, HOLLOW, inset=0.1))
    head += glowing(sphere((0, 0.4, 25.0), (1.8, 1.0, 1.8), 4, 3, HOLLOW))
    head = head.rot("y", 180).move(0, 0, -L + 36)
    return m + head


WEAPONS = {
    "choirmaster_rod": (choirmaster_rod, (46, 126), False),
    "gravedigger_spade": (gravedigger_spade, (56, 132), False),
    "wren_rapier": (wren_rapier, (50, 126), False),
    "iron_compass": (iron_compass, (46, 126), False),
    "hollow_sceptre": (hollow_sceptre, (56, 136), False),
}
