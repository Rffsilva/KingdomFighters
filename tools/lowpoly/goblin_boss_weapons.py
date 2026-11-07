"""The weapons of the Scrapmoor's field bosses (art pass 2026-11-07: until now Snaggle, Fenwick, Gutrot and Mazka held
nothing on screen) and Gorrek's Twin (who held his brother's), drawn like the other held weapons (grip at the top, modeled
along -z). weapons.py merges WEAPONS from here.

  pit_queen_ladle        Snaggle: a boar-iron ladle as big as a shield, mud in the bowl, tusks lashed to the haft
  tinker_wrench          Fenwick: a long adjustable wrench with a spring and a brass gauge
  baron_scepter          Gutrot: a scepter topped with a gilded cart wheel and a bell
  flamecaller_staff      Mazka: a crooked staff with a brazier of live embers and black feathers
  twin_brother_cleavers  Gorrek's Twin: the same two cleavers as his brother's with the colors swapped, hooked
                         and serrated along the edge
"""
from late_boss_weapons import *  # noqa: F401,F403 (the shapes and the colors)
from late_boss_weapons import glowing
from orc_boss_weapons import BLUE, BLUE_LIGHT, CRIMSON, CRIMSON_LIGHT, CORD

MUD = "#5b4430"
TUSK = "#efe3c2"
BOAR_IRON = "#5e5a52"
BRASS = "#c8923a"
BRASS_DARK = "#8a6020"
GLASS = "#9fe0e8"
ASH = "#8c8884"
EMBER = "#ff8a2a"
EMBER_LIGHT = "#ffd070"
FEATHER_BLACK = "#2a2630"
BELL = "#b88a3a"


def pit_queen_ladle():
    L = 104
    m = shaft(1, -L + 30, 2.6, WOOD_DARK, r1=3.0)
    m += bands([-6, -12, -40], 3.4, STRAP, 2.4)
    m += sphere((0, 0, -L + 20), (20.0, 18.0, 11.0), 8, 4, BOAR_IRON)
    m += sphere((0, 0, -L + 23), (16.0, 14.0, 5.0), 8, 3, MUD)
    m += sphere((3, 4, -L + 24), (4.0, 3.0, 1.4), 5, 3, "#7a5a3c")
    for sx in (-1, 1):
        m += cone((sx * 3.0, 3.0, -48.0), (sx * 9.0, 7.0, -62.0), 1.6, 4, TUSK)
    m += sphere((0, 4.0, -L + 38), (2.6, 2.6, 2.6), 5, 3, GOLD)
    return m


def tinker_wrench():
    L = 108
    m = shaft(1, -L + 26, 2.2, STEEL_DARK, r1=2.6)
    m += bands([-6, -10, -52], 3.0, STRAP, 2.2)
    # The jaws: a fixed jaw and a sliding one with a worm screw between, a brass gauge on the side.
    m += box((0, 0, -L + 24), (9.0, 5.0, 12.0), STEEL_MID)
    m += box((-6.0, 0, -L + 16), (4.0, 5.0, 14.0), STEEL)
    m += box((6.0, 0, -L + 14), (4.0, 5.0, 12.0), STEEL)
    m += tube([(0, 3.4, -L + 30), (0, 3.4, -L + 20)], [1.2, 1.2], 5, BRASS)
    m += sphere((0, 4.6, -L + 36), (3.4, 1.4, 3.4), 6, 3, BRASS_DARK)
    m += glowing(sphere((0, 5.6, -L + 36), (2.2, 0.6, 2.2), 6, 3, GLASS))
    m += tube([(2.8, 2.0, -40), (5.0, 3.0, -46), (2.8, 2.0, -52), (5.0, 3.0, -58)], [0.9] * 4, 4, BRASS)
    return m


def baron_scepter():
    L = 110
    m = shaft(1, -L + 28, 2.2, WOOD_DARK, r1=2.6)
    m += bands([-6, -10, -44, -48], 3.2, GOLD_DARK, 2.0)
    wc = (0, 0, -L + 14)
    ring = [(wc[0] + 12.0 * math.cos(math.radians(a)), wc[1], wc[2] + 12.0 * math.sin(math.radians(a))) for a in range(0, 361, 30)]
    m += tube(ring, [2.2] * len(ring), 5, GOLD)
    for a in (0, 45, 90, 135):
        r = math.radians(a)
        m += tube([(wc[0] - 11.0 * math.cos(r), 0, wc[2] - 11.0 * math.sin(r)), (wc[0] + 11.0 * math.cos(r), 0, wc[2] + 11.0 * math.sin(r))],
                  [1.1, 1.1], 4, GOLD_DARK)
    m += sphere(wc, (3.4, 3.4, 3.4), 6, 4, GOLD)
    m += sphere((0, 0, -L + 30), (3.0, 3.0, 4.0), 5, 3, BELL)
    return m


def flamecaller_staff():
    L = 118
    path = [(0, 0, 1), (1.6, 0.4, -20), (-1.4, 0, -44), (1.4, 0.4, -68), (-0.6, 0, -L + 24)]
    m = tube(path, [2.6, 2.8, 3.0, 2.8, 2.4], 5, WOOD_DARK).jitter(0.3, 5)
    m += bands([-8, -12], 3.2, STRAP, 2.2)
    # A brazier cage of ash-grey iron on top, live embers inside, three black feathers on cords.
    top = -L + 18
    m += tube([(-7, 0, top + 8), (-9, 0, top), (-5, 0, top - 6), (5, 0, top - 6), (9, 0, top), (7, 0, top + 8)], [1.4] * 6, 4, ASH)
    m += tube([(0, -7, top + 8), (0, -9, top), (0, -5, top - 6), (0, 5, top - 6), (0, 9, top), (0, 7, top + 8)], [1.2] * 6, 4, ASH)
    m += glowing(sphere((0, 0, top), (6.0, 6.0, 6.0), 7, 4, EMBER))
    m += glowing(sphere((0, 0, top + 2), (3.0, 3.0, 4.0), 6, 3, EMBER_LIGHT))
    for x, z in ((-3.0, -40), (3.0, -52), (-2.0, -64)):
        m += tube([(x * 0.6, 2.0, z), (x * 1.8, 3.4, z - 10)], [0.4, 0.3], 3, STRAP)
        m += tube([(x * 1.8, 3.4, z - 10), (x * 2.4, 4.0, z - 22)], [1.6, 0.0], 4, FEATHER_BLACK, squash=0.35)
    return m


def twin_brother_cleavers():
    L = 100
    m = shaft(1, -L + 18, 2.4, WOOD_DARK, r1=2.8)
    m += bands([-4, -8, -12, -40, -44], 3.2, STRAP, 2.2)
    m += tube([(-2.6, 0.0, -14), (2.6, 0.4, -22), (-2.6, 0.8, -30), (2.6, 1.2, -38)], [0.8] * 4, 3, CORD)
    m += sphere((0, 0, 1.0), (3.8, 3.8, 3.0), 5, 3, STEEL_DARK)
    hz = -L + 20
    # Crimson to the left, blue to the right (his brother's the other way round), the edge cut into hooks.
    for sx, col, light in ((-1, CRIMSON, CRIMSON_LIGHT), (1, BLUE, BLUE_LIGHT)):
        outline = [(sx * 2, hz + 8), (sx * 14, hz + 16), (sx * 20, hz + 24), (sx * 26, hz + 14), (sx * 34, hz + 14), (sx * 30, hz + 6),
                   (sx * 36, hz - 2), (sx * 28, hz - 4), (sx * 32, hz - 14), (sx * 22, hz - 12), (sx * 18, hz - 20), (sx * 2, hz - 12)]
        m += blade(outline, 4.6, col, inset=0.34)
        edge = [(sx * 34, hz + 14), (sx * 30, hz + 6), (sx * 36, hz - 2), (sx * 28, hz - 4), (sx * 32, hz - 14)]
        for (x0, z0), (x1, z1) in zip(edge, edge[1:]):
            m += tube([(x0, 3.0, z0), (x1, 3.0, z1)], [0.5, 0.5], 3, light)
        m += sphere((sx * 8, 3.0, hz + 2), (1.2, 1.2, 1.2), 4, 2, light)
    m += tube([(-3, 0, hz + 12), (3, 0, hz + 12)], [3.0, 3.0], 6, STEEL_DARK)
    m += tube([(-3, 0, hz - 16), (3, 0, hz - 16)], [3.0, 3.0], 6, STEEL_DARK)
    return m


WEAPONS = {
    "pit_queen_ladle": (pit_queen_ladle, (60, 118), False),
    "tinker_wrench": (tinker_wrench, (40, 118), False),
    "baron_scepter": (baron_scepter, (50, 120), False),
    "flamecaller_staff": (flamecaller_staff, (50, 128), False),
    "twin_brother_cleavers": (twin_brother_cleavers, (80, 122), False),
}
