"""The weapons of the other two bosses of each dungeon from level 11 to 30 (docs/design/bosses.md), each its own
model, drawn like the other held weapons (grip at the top, modeled along -z). weapons.py merges WEAPONS from here.

  bonecaller_spear   Grasha: a spear of bone with a leaf blade, a skull under the head, feathers and charms
  siege_hammer       Dukar: a battering ram on a haft: an iron-capped log head with ram's horns and blue bands
  murkgut_log        Murkgut: a gnarled bog log with roots, moss, a hooked branch and a fish skeleton
  frostgrim_maul     Frostgrim: a block of glacier ice on a frozen haft, spikes and icicles
  vexara_scythe      Vexara: a black scythe with a long violet-edged crescent blade and a skull ornament
  malphas_axe        Malphas: an executioner's axe, a chain-wrapped haft, a wide curved blade and a hook
  skarn_axe          Skarn: a dragonbone axe, two crescent blades edged in red scale, an ember stone
  nyssara_glaive     Nyssara: a frost glaive, a long curved ice blade on a pale shaft with a blue gem
"""
import math

from late_boss_weapons import *  # noqa: F401,F403 (the shapes and the colors)

BONE_W = "#e3d6b8"
BONE_W_DARK = "#b9ab8c"
VIOLET = "#7a3ec8"
VIOLET_DARK = "#4a2a80"
VIOLET_GLOW = "#b25aff"
FEATHER = "#2a2a3a"
STEEL = "#5a6270"
STEEL_MID = "#8a94a6"
STEEL_LIGHT = "#c4ccda"
SIEGE_BLUE = "#2f5a9a"
BOG = "#5a5a34"
BOG_DARK = "#3a3a22"
BOG_LIGHT = "#8a8a52"
MOSS = "#5f8c3a"
ICE = "#a8d8f0"
ICE_DARK = "#5a98c0"
ICE_LIGHT = "#e4f6ff"
FROZEN_WOOD = "#9aa8b4"
ASH = "#2a2630"
ASH_MID = "#4a4458"
CRIMSON = "#7a1c1e"
CRIMSON_DARK = "#4a1012"
CRIMSON_LIGHT = "#b03a30"
CHAIN_GREY = "#8a8a90"
BRASS = "#c8982e"
DRAKE_RED = "#a8301e"
DRAKE_RED_LIGHT = "#e0603a"
EMBER = "#ffb030"
FROST_SCALE = "#8ab8d8"
FROST_HORN = "#e4ecf4"


def bonecaller_spear():
    L = 118
    m = shaft(1, -L + 36, 2.6, BONE_W_DARK, r1=2.8)
    m += bands([-8, -16, -64, -72], 3.4, VIOLET_DARK, 3)
    m += sphere((0, 0, 3), (3.4, 3.4, 3.4), 6, 3, BONE_W)
    for k, dx in enumerate((-3.6, 3.6)):
        m += cone((dx, 0, -56), (dx * 2.4, 0, -78 - k * 6), 1.4, 3, FEATHER if k else VIOLET)
    # A skull under the blade and a bone leaf blade on top.
    m += sphere((0, 0, -L + 38), (5.2, 4.6, 4.6), 6, 4, BONE_W)
    m += box((0, 3.2, -L + 37), (1.6, 1.0, 1.6), BLACK)
    m += box((-2.0, 3.8, -L + 38.5), (1.6, 1.0, 1.6), BLACK)
    m += box((2.0, 3.8, -L + 38.5), (1.6, 1.0, 1.6), BLACK)
    outline = [(-5.0, -L + 36), (-8.0, -L + 22), (-5.0, -L + 8), (0.0, -L - 4), (5.0, -L + 8), (8.0, -L + 22), (5.0, -L + 36)]
    m += blade(outline, 3.6, BONE_W, inset=0.4)
    m += glowing(blade([(-1.0, -L + 30), (0, -L + 6), (1.0, -L + 30)], 3.7, VIOLET_GLOW, inset=0.1))
    for dx in (-5.0, 5.0):
        m += tube([(dx, 1.0, -L + 38), (dx * 1.1, 1.0, -L + 46), (dx * 1.2, 1.0, -L + 52)], [0.6, 0.6, 0.6], 3, BONE_W)
    return m


def siege_hammer():
    L = 112
    m = shaft(1, -L + 28, 3.2, WOOD_DARK, r1=3.6)
    m += bands([-6, -12, -18, -50, -58], 4.0, STEEL, 3)
    # The ram's head: a heavy log capped in iron at both ends, with a ram's horn curling from each cap.
    m += box((0, 0, -L + 16), (46.0, 15.0, 15.0), WOOD, top_scale=(1.0, 1.0))
    m += box((0, 0, -L + 16), (40.0, 17.0, 11.0), STEEL, top_scale=(0.95, 0.95))
    for side in (-1, 1):
        m += box((side * 22.0, 0, -L + 16), (7.0, 18.0, 19.0), STEEL_MID)
        m += box((side * 22.0, 0, -L + 16), (3.0, 12.0, 14.0), STEEL_LIGHT).move(side * 3.0, 0, 0)
        pts = [(side * 24.0, 0, -L + 24), (side * 30.0, 1.0, -L + 28), (side * 33.0, 3.0, -L + 20), (side * 30.0, 4.0, -L + 14)]
        m += tube(pts, [3.0, 2.6, 1.8, 0.6], 5, STEEL_LIGHT)
    for x in (-10.0, 0.0, 10.0):
        m += box((x, 8.6, -L + 16), (3.6, 1.0, 14.0), SIEGE_BLUE)
    m += box((0, 0, -L + 28), (10.0, 8.0, 5.0), STEEL)
    m += cone((0, 0, -L + 2), (0, 0, -L - 8), 3.2, 4, STEEL_MID)
    return m


def murkgut_log():
    L = 100
    m = shaft(1, -L + 30, 3.8, WOOD_DARK, r1=4.8)
    m += tube([(0, 0, -50), (2.0, 0, -62), (0, 0, -L + 36)], [4.6, 5.2, 5.6], 6, BOG_DARK)
    m += bands([-8, -14], 4.4, MOSS, 3)
    # The head: a knot of the log with roots and thorns, moss caked on, a hooked branch and a fish skeleton hanging.
    m += sphere((0, 0, -L + 16), (15.0, 13.0, 18.0), 7, 4, BOG).jitter(1.6, 11)
    m += sphere((0, 5.0, -L + 20), (9.0, 6.0, 9.0), 6, 3, BOG_LIGHT).jitter(1.0, 5)
    for k in range(6):
        a = math.radians(k * 60)
        m += tube([(8.0 * math.sin(a), 8.0 * math.cos(a), -L + 12), (13.0 * math.sin(a), 13.0 * math.cos(a), -L + 6),
                   (15.0 * math.sin(a), 15.0 * math.cos(a), -L - 2)], [2.6, 1.8, 0.6], 4, WOOD_DARK)
    for dx, dz in ((-9.0, 26.0), (8.0, 22.0), (0.0, 10.0)):
        m += cone((dx, 8.0, -L + dz), (dx * 1.3, 11.0, -L + dz + 6.0), 1.6, 3, BONE_W_DARK)
    m += sphere((-6.0, 6.0, -L + 28), (5.6, 3.6, 2.4), 5, 3, MOSS).jitter(0.6, 3)
    pts = [(5.0, 0, -L + 30), (14.0, 0, -L + 36), (18.0, 0, -L + 30), (16.0, 0, -L + 22)]
    m += tube(pts, [2.2, 1.8, 1.4, 0.6], 4, WOOD_DARK)
    m += tube([(0, 2.0, -50), (0, 4.0, -58)], [0.6, 0.6], 3, MOSS)
    for k in range(4):
        m += box((0, 4.0, -60 - k * 3.0), (5.0 - k * 0.8, 0.8, 0.8), BONE_W)
    m += box((0, 4.0, -66), (0.8, 0.8, 12.0), BONE_W)
    return m


def frostgrim_maul():
    L = 100
    m = shaft(1, -L + 26, 3.2, FROZEN_WOOD, r1=3.8)
    m += bands([-8, -14, -48], 4.0, ICE_DARK, 3)
    m += box((0, 0, -L + 14), (34.0, 22.0, 34.0), ICE_DARK, top_scale=(1.0, 1.0)).jitter(1.2, 6)
    m += box((0, 0, -L + 14), (28.0, 24.0, 28.0), ICE, top_scale=(0.9, 0.9)).jitter(1.0, 3)
    m += box((-8.0, 8.0, -L + 20), (10.0, 4.0, 14.0), ICE_LIGHT).jitter(0.7, 2)
    for side in (-1, 1):
        m += glowing(cone((side * 17.0, 0, -L + 18), (side * 26.0, 0, -L + 26), 4.0, 5, ICE_LIGHT))
        m += glowing(cone((side * 16.0, 0, -L + 8), (side * 22.0, 0, -L + 2), 3.0, 5, ICE))
    for k in range(5):
        x = -12.0 + k * 6.0
        m += glowing(cone((x, 6.0, -L + 0), (x, 6.6, -L - 10.0 - (k % 3) * 3.0), 1.8, 4, ICE_LIGHT))
    m += glowing(cone((0, 0, -L + 30), (0, 0, -L + 42), 3.6, 5, ICE_LIGHT))
    return m


def vexara_scythe():
    L = 126
    m = shaft(1, -L + 30, 2.4, ASH_MID, r1=2.8)
    m += bands([-6, -12, -70], 3.2, VIOLET_DARK, 3)
    m += glowing(sphere((0, 0, 3), (3.0, 3.0, 3.0), 5, 3, VIOLET_GLOW))
    m += sphere((0, 0, -L + 34), (4.0, 3.6, 3.8), 6, 3, BONE_W)
    for dx in (-1.6, 1.6):
        m += box((dx, 3.0, -L + 34.6), (1.2, 1.0, 1.4), BLACK)
    m += box((0, 0, -L + 30), (6.0, 5.0, 6.0), ASH)
    # A long crescent blade sweeping out to one side, edged in violet.
    outline = [(0.0, -L + 32), (14.0, -L + 30), (32.0, -L + 22), (50.0, -L + 8), (60.0, -L - 6), (54.0, -L + 2), (36.0, -L + 12),
               (18.0, -L + 20), (2.0, -L + 24)]
    m += blade(outline, 3.2, ASH, inset=0.3)
    m += glowing(blade([(56.0, -L - 2), (60.0, -L - 6), (50.0, -L + 8), (46.0, -L + 8)], 3.3, VIOLET_GLOW, inset=0.1))
    for k in range(4):
        x = 12.0 + k * 11.0
        m += cone((x, 0, -L + 26 - k * 5.0), (x + 1.0, 0, -L + 30 - k * 5.0), 1.2, 3, VIOLET)
    return m


def malphas_axe():
    L = 112
    m = shaft(1, -L + 30, 3.0, CRIMSON_DARK, r1=3.2)
    m += chain(-14, -L + 56, 3.6, CHAIN_GREY).move(3.4, 0, 0)
    m += chain(-14, -L + 56, 3.6, CHAIN_GREY).move(-3.4, 0, 0)
    m += bands([-6, -12, -62], 3.8, BRASS, 3)
    m += sphere((0, 0, 3), (3.6, 3.6, 3.6), 6, 3, BRASS)
    m += box((0, 0, -L + 34), (8.0, 6.0, 40.0), CRIMSON_DARK)
    # A wide curved blade on one side, a hooked spike on the other.
    outline = [(3.0, -L + 56), (12.0, -L + 60), (30.0, -L + 56), (42.0, -L + 40), (44.0, -L + 20), (36.0, -L + 8), (18.0, -L + 4), (3.0, -L + 10)]
    m += blade(outline, 4.4, CRIMSON, inset=0.4)
    m += blade([(40.0, -L + 44), (45.0, -L + 36), (45.0, -L + 20), (41.0, -L + 12), (40.0, -L + 28)], 4.5, CRIMSON_LIGHT, inset=0.12)
    m += tube([(-3.0, 0, -L + 36), (-12.0, 0, -L + 40), (-17.0, 0, -L + 32), (-14.0, 0, -L + 22)], [2.6, 2.2, 1.8, 0.6], 5, CHAIN_GREY)
    m += cone((0, 0, -L + 2), (0, 0, -L - 10), 3.0, 4, BRASS)
    return m


def skarn_axe():
    L = 108
    m = shaft(1, -L + 36, 2.8, BONE_W_DARK, r1=3.0)
    m += bands([-6, -12, -52, -60], 3.6, DRAKE_RED, 3)
    m += sphere((0, 0, 3), (3.8, 3.8, 3.8), 6, 3, DRAKE_RED_LIGHT)
    for z in (-24, -32, -40):
        m += cone((2.4, 0, z), (6.4, 0, z - 3), 1.6, 4, BONE_W)
    m += box((0, 0, -L + 36), (8.0, 6.0, 8.0), DRAKE_RED)
    m += glowing(sphere((0, 3.4, -L + 36), (2.6, 1.4, 2.6), 5, 3, EMBER))
    for side in (-1, 1):
        outline = [(side * 3.0, -L + 52), (side * 14.0, -L + 56), (side * 30.0, -L + 48), (side * 36.0, -L + 30),
                   (side * 30.0, -L + 12), (side * 14.0, -L + 6), (side * 3.0, -L + 12)]
        m += blade(outline, 4.0, BONE_W, inset=0.4)
        m += blade([(side * 33.0, -L + 44), (side * 37.0, -L + 30), (side * 33.0, -L + 14), (side * 30.0, -L + 18),
                    (side * 33.0, -L + 30), (side * 30.0, -L + 42)], 4.1, DRAKE_RED_LIGHT, inset=0.12)
        for z in (-L + 42, -L + 26):
            m += cone((side * 20.0, 2.2, z), (side * 20.0, 5.0, z), 1.4, 4, DRAKE_RED)
    m += cone((0, 0, -L + 2), (0, 0, -L - 12), 2.6, 4, BONE_W)
    return m


def nyssara_glaive():
    L = 122
    m = shaft(1, -L + 42, 2.6, FROST_HORN, r1=2.8)
    m += bands([-6, -12, -52, -62], 3.2, ICE_DARK, 3)
    m += glowing(sphere((0, 0, 3), (3.4, 3.4, 3.4), 6, 3, ICE))
    for k, z in enumerate((-24, -32, -40)):
        m += tube([(2.0, 0, z), (5.0, 0, z - 4), (7.0 + k, 0, z - 10)], [0.8, 0.7, 0.2], 3, ICE_LIGHT)
    m += box((0, 0, -L + 42), (7.0, 6.0, 6.0), FROST_SCALE)
    m += glowing(sphere((0, 3.2, -L + 42), (2.4, 1.2, 2.4), 5, 3, ICE_LIGHT))
    outline = [(-4.0, -L + 40), (-7.0, -L + 28), (-6.0, -L + 10), (0.0, -L + 0), (14.0, -L - 6), (28.0, -L + 6),
               (26.0, -L + 20), (16.0, -L + 32), (6.0, -L + 40)]
    m += glowing(blade(outline, 3.6, ICE, inset=0.4))
    m += blade([(26.6, -L + 8), (29.0, -L + 6), (26.8, -L + 22), (24.6, -L + 21)], 3.7, ICE_LIGHT, inset=0.12)
    for z in (-L + 30, -L + 16):
        m += glowing(cone((-6.8, 0, z + 2), (-12.0, 0, z - 2), 2.2, 4, ICE_DARK))
    m += glowing(cone((0, 0, -L + 3), (0, 0, -L - 12), 2.6, 4, ICE_LIGHT))
    return m


WEAPONS = {
    "bonecaller_spear": (bonecaller_spear, (60, 140), False),
    "siege_hammer": (siege_hammer, (84, 136), False),
    "murkgut_log": (murkgut_log, (70, 120), False),
    "frostgrim_maul": (frostgrim_maul, (70, 120), False),
    "vexara_scythe": (vexara_scythe, (60, 140), False),
    "malphas_axe": (malphas_axe, (84, 136), False),
    "skarn_axe": (skarn_axe, (84, 136), False),
    "nyssara_glaive": (nyssara_glaive, (60, 140), False),
}
