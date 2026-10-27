"""The soldier weapons of the Warcamp's orcs, the Troll Caverns' trolls, the Ember Forge's
demons and the Dragon's Roost's dragonkin (docs/design/races.md): three each, a Grunt's,
a Champion's and an Elite's, drawn like the other held weapons (grip at the top, modeled along
-z). weapons.py merges WEAPONS from here.

  orc_hatchet, orc_waraxe, orc_greataxe              crude iron axes lashed to wood
  troll_club, troll_maul, troll_treetrunk            a knobbed club, a boulder maul, an uprooted tree
  demon_cinderblade, demon_hellblade, demon_glaive   black iron, glowing orange edges
  drake_fang, drake_saber, drake_wyrmspear           gold-edged scale-green blades and a spear
"""
import math

from weapons import *  # noqa: F401,F403 (the shapes and the colors)

ORC_IRON = "#6a6e5e"
ORC_EDGE = "#c4c8b4"
ORC_HIDE = "#6a4a2c"
ORC_RED = "#9a2a22"
STONE = "#8a8c88"
STONE_DARK = "#5c5e5c"
STONE_LIGHT = "#b4b6b0"
TROLL_WOOD = "#6a5a3a"
MOSSY = "#5f8c3a"
HELL_IRON = "#2e2528"
HELL_MID = "#4a3a3c"
HELL_GLOW = "#ff7a22"
HELL_GLOW_LIGHT = "#ffc060"
SCALE = "#2f7a68"
SCALE_DARK = "#1d4c42"
DRAKE_GOLD = "#e0b440"
DRAKE_GOLD_DARK = "#9c7a2a"
DRAKE_BONE = "#e8dcc0"


def glowing(mesh):
    mesh.glow[:] = True
    return mesh


# --- Orcs ---

def orc_hatchet():
    """A short haft and a squat iron axe head with a hooked beard, lashed on with hide."""
    m = shaft(1, -42, 2.3, WOOD_DARK, r1=2.7)
    m += bands([-3, -7, -11], 2.8, ORC_HIDE, 2)
    m += blade([(-3, -20), (-3, -36), (6, -44), (18, -40), (17, -28), (11, -20)], 3.4, ORC_IRON, inset=0.3)
    m += blade([(16.0, -29), (18.2, -28.6), (17.4, -40.4), (15.4, -39.6)], 3.5, ORC_EDGE, inset=0.15)
    m += cone((12, 0, -21), (14, 0, -13), 2.4, 4, ORC_IRON)
    return m


def orc_waraxe():
    """A double-bitted axe: two crescent blades on a long haft, a skull-red band between."""
    m = shaft(1, -52, 2.5, WOOD_DARK, r1=3.0)
    m += bands([-4, -8, -12], 3.0, ORC_HIDE, 2)
    m += sphere((0, 0, 2), (3.2, 3.2, 3.2), 5, 3, ORC_RED)
    for side in (-1, 1):
        m += blade([(side * 3, -26), (side * 8, -22), (side * 18, -26), (side * 20, -41), (side * 14, -50), (side * 8, -42),
                    (side * 3, -40)], 3.6, ORC_IRON, inset=0.3)
        m += blade([(side * 19.0, -27), (side * 21.4, -28), (side * 21.0, -42), (side * 18.6, -43)], 3.7, ORC_EDGE, inset=0.15)
    m += box((0, 0, -33), (6.0, 4.4, 3.0), ORC_RED)
    m += cone((0, 0, -50), (0, 0, -60), 2.6, 4, ORC_IRON)
    return m


def orc_greataxe():
    """A huge two-handed axe: a long haft, a giant crescent blade with a notched edge and a spiked back."""
    L = 100
    m = shaft(1, -L + 36, 2.8, WOOD_DARK, r1=3.2)
    m += bands([-6, -12, -50], 3.6, ORC_HIDE, 3)
    m += blade([(-3, -L + 56), (-3, -L + 4), (8, -L), (24, -L + 6), (28, -L + 28), (22, -L + 52), (12, -L + 56)], 4.2, ORC_IRON,
               inset=0.4)
    m += blade([(25.0, -L + 28), (28.2, -L + 28), (27.4, -L + 6), (24.4, -L + 5)], 4.3, ORC_EDGE, inset=0.15)
    for z in (-L + 46, -L + 34, -L + 22, -L + 10):
        m += cone((-2.5, 0, z), (-9.0, 0, z + 2.0), 2.4, 4, ORC_IRON)
    m += sphere((10, 2.4, -L + 30), (3.6, 1.4, 3.8), 5, 3, ORC_RED)
    return m


# --- Trolls ---

def troll_club():
    """A knotted lump of wood with stone studs, bound with hide."""
    m = shaft(1, -22, 2.8, TROLL_WOOD, r1=3.6)
    m += bands([-4, -8], 3.6, ORC_HIDE, 2)
    m += column([(-18, 4.2, 3.8), (-30, 8.5, 7.6), (-44, 11.0, 9.6), (-52, 9.0, 8.0), (-56, 4.0, 3.5)], 7, TROLL_WOOD).jitter(0.7, 3)
    for x, z in ((-6, -40), (5, -34), (-1, -50), (7, -44), (-5, -29)):
        m += sphere((x, 7.0 + (abs(x) % 3) * 0.3, z), 1.8, 4, 2, STONE)
    return m


def troll_maul():
    """A boulder lashed to a thick haft with hide, studded with spikes of stone."""
    m = shaft(1, -50, 2.8, TROLL_WOOD, r1=3.4)
    m += bands([-4, -8, -12], 3.4, ORC_HIDE, 2)
    m += sphere((0, 0, -50), (13.0, 11.0, 14.0), 7, 4, STONE).jitter(1.2, 5)
    m += sphere((-5, 5, -54), (6.0, 4.0, 6.0), 5, 3, STONE_LIGHT).jitter(0.8, 7)
    m += bands([-38], 6.0, ORC_HIDE, 3)
    for ang, z in ((20, -44), (100, -52), (200, -46), (290, -56), (160, -62), (330, -40)):
        a = math.radians(ang)
        m += cone((math.cos(a) * 9, math.sin(a) * 7.5, z), (math.cos(a) * 16, math.sin(a) * 13, z - 2), 2.6, 4, STONE_DARK)
    m += sphere((8, 6, -64), (3, 2.5, 3), 4, 2, MOSSY)
    return m


def troll_treetrunk():
    """A whole young tree pulled up by the root: a long trunk, a knot of roots and a few leaves at the top."""
    L = 100
    m = shaft(1, -L + 30, 3.4, TROLL_WOOD, r1=4.6)
    m += column([(-L + 34, 5.0, 4.4), (-L + 20, 9.4, 8.6), (-L + 6, 12.0, 11.0), (-L - 2, 8.0, 7.0)], 7, TROLL_WOOD).jitter(0.9, 11)
    for k in range(7):
        a = k * 0.9
        m += cone((math.cos(a) * 8, math.sin(a) * 7, -L + 4), (math.cos(a) * 15, math.sin(a) * 13, -L - 4 + (k % 3) * 2), 2.4, 4,
                  BARK_DARK)
    for z in (-L + 40, -L + 28):
        m += cone((4, 0, z), (13, 0, z + 5), 2.2, 4, BARK)
    m += sphere((-4, 3, -L + 18), (5.0, 3.0, 4.6), 5, 3, MOSSY).jitter(0.6, 2)
    m += bands([-8, -14, -48], 4.0, ORC_HIDE, 3)
    return m


# --- Demons ---

def demon_cinderblade():
    """A short black blade with a jagged edge that glows like coals."""
    m = shaft(1, -13, 2.0, HELL_IRON, r1=2.2)
    m += sphere((0, 0, 2), (3.0, 3.0, 3.0), 5, 3, HELL_GLOW_LIGHT, glow=True)
    m += box((0, 0, -13.5), (14, 3.4, 2.4), HELL_MID)
    for sx in (-1, 1):
        m += cone((sx * 7, 0, -13.5), (sx * 9, 0, -9), 1.8, 3, HELL_MID)
    m += blade([(-3.4, -14), (-3.4, -36), (-1, -44), (3.6, -52), (4.4, -36), (3.6, -14)], 3.0, HELL_IRON, inset=0.3)
    m += glowing(blade([(3.4, -15), (4.8, -28), (4.0, -32), (5.0, -46), (3.2, -34)], 3.1, HELL_GLOW, inset=0.0))
    for z in (-22, -32):
        m += cone((-3.6, 0, z + 2), (-6.4, 0, z), 1.8, 3, HELL_IRON)
    return m


def demon_hellblade():
    """A long wavy blade of black iron, a horned guard and cracks of fire along it."""
    m = shaft(1, -16, 2.2, HELL_IRON, r1=2.4)
    m += bands([-4, -8, -12], 2.8, HELL_MID, 2)
    m += sphere((0, 0, 2.5), (3.4, 3.4, 3.4), 5, 3, HELL_GLOW, glow=True)
    m += box((0, 0, -16.5), (18, 3.8, 2.6), HELL_MID)
    for sx in (-1, 1):
        m += cone((sx * 9, 0, -16.5), (sx * 12, 0, -11.5), 2.2, 4, HELL_IRON)
    pts_l = [(-4, -18), (-5.6, -30), (-3.2, -42), (-5.0, -54), (-1.5, -66)]
    pts_r = [(4, -18), (5.4, -30), (3.6, -42), (5.4, -54), (-1.5, -66)]
    m += blade(pts_l + list(reversed(pts_r)), 3.4, HELL_IRON, inset=0.35)
    m += glowing(blade([(-0.5, -20), (0.8, -32), (-0.6, -44), (0.7, -56), (0.0, -62), (-0.9, -50), (0.4, -38), (-0.8, -26)], 3.5,
                       HELL_GLOW, inset=0.0))
    return m


def demon_glaive():
    """A two-handed glaive: a long haft, a broad curved blade of black iron and a flame-lit spike."""
    L = 104
    m = shaft(1, -L + 34, 2.6, HELL_IRON, r1=3.0)
    m += bands([-6, -12, -48], 3.4, HELL_MID, 3)
    m += blade([(-2, -L + 34), (-6, -L + 20), (-3, -L + 6), (4, -L), (12, -L + 12), (10, -L + 26), (3, -L + 34)], 3.8, HELL_IRON,
               inset=0.4)
    m += glowing(blade([(9.4, -L + 12), (11.8, -L + 12), (9.6, -L + 26), (7.8, -L + 25)], 3.9, HELL_GLOW, inset=0.0))
    m += cone((0, 0, -L + 2), (0, 0, -L - 8), 2.4, 4, HELL_GLOW_LIGHT, phase=0.3)
    m += sphere((0, 0, -L + 36), (4.0, 4.0, 4.0), 5, 3, HELL_GLOW, glow=True)
    return m


# --- Dragonkin ---

def drake_fang():
    """A curved short blade like a fang: bone white at the base, a gold-edged tip, a scaled grip."""
    m = shaft(1, -13, 2.0, SCALE_DARK, r1=2.2)
    m += bands([-3, -7, -11], 2.5, SCALE, 2)
    m += box((0, 0, -13.5), (10, 3.2, 2.2), DRAKE_GOLD_DARK)
    m += blade([(-3.0, -14), (-3.6, -30), (-1.0, -44), (5.0, -54), (6.4, -42), (4.4, -28), (3.2, -14)], 3.0, DRAKE_BONE, inset=0.3)
    m += blade([(5.4, -28), (6.6, -40), (5.2, -52), (4.6, -50), (5.4, -40), (4.2, -28)], 3.1, DRAKE_GOLD, inset=0.1)
    return m


def drake_saber():
    """A long curved saber with a dragon-wing guard and a gold edge."""
    m = shaft(1, -16, 2.2, SCALE_DARK, r1=2.4)
    m += bands([-4, -8, -12], 2.8, SCALE, 2)
    m += sphere((0, 0, 2.5), (3.4, 3.2, 3.2), 5, 3, DRAKE_GOLD)
    m += box((0, 0, -16.5), (14, 3.6, 2.4), DRAKE_GOLD_DARK)
    for sx in (-1, 1):
        m += blade([(sx * 6, -15.5), (sx * 15, -12), (sx * 17, -17), (sx * 9, -19)], 3.0, SCALE, inset=0.2)
    m += blade([(-4, -18), (-4.4, -36), (-2, -52), (4.0, -66), (7.0, -60), (5.0, -44), (4.2, -18)], 3.2, STEEL_MID, inset=0.35)
    m += blade([(5.0, -40), (7.2, -60), (4.4, -64), (5.6, -50), (4.4, -38)], 3.3, DRAKE_GOLD, inset=0.12)
    return m


def drake_wyrmspear():
    """A two-handed spear: a long scaled haft, a leaf blade of dragon bone with a gold socket and two barbs."""
    L = 112
    m = shaft(1, -L + 38, 2.6, SCALE_DARK, r1=2.9)
    m += bands([-6, -12, -48, -56], 3.3, SCALE, 3)
    m += column([(-L + 38, 2.8, 2.8), (-L + 30, 4.0, 4.0)], 6, DRAKE_GOLD)
    m += blade([(-4.6, -L + 30), (-5.4, -L + 18), (-2, -L + 6), (0, -L), (2, -L + 6), (5.4, -L + 18), (4.6, -L + 30)], 3.6,
               DRAKE_BONE, inset=0.4)
    m += blade([(-0.6, -L + 28), (0.6, -L + 28), (0.5, -L + 4), (-0.5, -L + 4)], 3.8, DRAKE_GOLD, inset=0.0)
    for sx in (-1, 1):
        m += cone((sx * 3, 0, -L + 36), (sx * 11, 0, -L + 44), 2.0, 4, DRAKE_GOLD_DARK)
    return m


WEAPONS = {
    "orc_hatchet": (orc_hatchet, (34, 64), False),
    "orc_waraxe": (orc_waraxe, (50, 74), False),
    "orc_greataxe": (orc_greataxe, (66, 110), False),
    "troll_club": (troll_club, (40, 66), False),
    "troll_maul": (troll_maul, (54, 82), False),
    "troll_treetrunk": (troll_treetrunk, (62, 112), False),
    "demon_cinderblade": (demon_cinderblade, (30, 62), False),
    "demon_hellblade": (demon_hellblade, (36, 80), False),
    "demon_glaive": (demon_glaive, (40, 116), False),
    "drake_fang": (drake_fang, (30, 62), False),
    "drake_saber": (drake_saber, (42, 80), False),
    "drake_wyrmspear": (drake_wyrmspear, (36, 120), False),
}
