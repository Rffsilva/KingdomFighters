"""The weapons of the Deepmoss field bosses and their god (docs/design/troll-lands.md), drawn like the other held
weapons (grip at the top, modeled along -z). weapons.py merges WEAPONS from here.

  mossback_club       Mossback: a gnarled trunk wearing a clump of living moss and twigs
  boulderchin_sling   Boulderchin: a boulder in a net of rope on a short haft (he throws what he carries)
  greasetooth_ladle   Old Greasetooth: an iron ladle as big as a bathtub, green grease in the bowl
  stalagmaw_pick      Stalagmaw: a haft ending in a long pale stalagmite spike
  ulgrim_cairn        Ulgrim: a pine trunk stacked with boulders, cyan cave crystals in the gaps
"""
from late_boss_weapons import *  # noqa: F401,F403 (the shapes and the colors)

MOSS = "#4f8a3c"
MOSS_DARK = "#2f5a2a"
MOSS_GLOW = "#9be07a"
GREASE = "#9ab83a"
GREASE_DARK = "#5e7a22"
LIME = "#d8d2bc"
LIME_DARK = "#a39d86"
ROPE = "#8a7048"
CAVE_GLOW = "#57f0cc"       # Ulgrim's crystal: the cyan of the cave crystal on his back
CAVE_GLOW_DEEP = "#2f9a8c"


def mossback_club():
    L = 100
    m = shaft(1, -L + 20, 3.4, TRUNK, r1=5.0)
    m += bands([-10, -40], 4.2, ROOTS, 3)
    m += sphere((0, 0, -L + 14), (13.0, 11.0, 15.0), 6, 4, MOSS_DARK).jitter(1.4, 5)
    m += sphere((2, 3, -L + 20), (10.0, 8.0, 10.0), 5, 3, MOSS).jitter(1.0, 7)
    for k, (x, z) in enumerate(((-9, -L + 28), (9, -L + 26), (0, -L + 32), (-5, -L + 4))):
        m += cone((x, 0, z), (x * 1.6, 1, z + 10), 1.8, 4, MOSS if k % 2 else MOSS_DARK)
    m += glowing(sphere((5, 7, -L + 22), (2.2, 1.4, 2.2), 4, 3, MOSS_GLOW))
    return m


def boulderchin_sling():
    L = 84
    m = shaft(1, -L + 30, 3.0, TRUNK, r1=3.6)
    m += bands([-8, -16], 3.8, ROPE, 3)
    m += sphere((0, 0, -L + 16), (19.0, 17.0, 19.0), 7, 4, SLAB).jitter(1.6, 4)
    m += sphere((-6, 8, -L + 22), (8.0, 4.0, 8.0), 5, 3, SLAB_LIGHT).jitter(1.0, 8)
    for z in (-L + 24, -L + 14, -L + 6):
        m += tube([(-18, 0, z), (0, 18, z - 1), (18, 0, z)], [1.2, 1.2, 1.2], 4, ROPE)
    m += tube([(0, 0, -L + 30), (-6, 5, -L + 28), (-14, 8, -L + 22)], [1.3, 1.3, 1.3], 4, ROPE)
    return m


def greasetooth_ladle():
    L = 104
    m = shaft(1, -L + 34, 2.6, IRON, r1=3.0)
    m += bands([-6, -12, -44], 3.4, IRON_MID, 3)
    m += sphere((0, 0, -L + 22), (22.0, 20.0, 12.0), 8, 4, IRON_MID)
    m += sphere((0, 0, -L + 25), (18.0, 16.0, 6.0), 8, 3, GREASE_DARK)
    m += glowing(sphere((2, 0, -L + 27), (12.0, 10.0, 3.0), 7, 3, GREASE))
    for x, z in ((-14, -L + 32), (13, -L + 12), (-8, -L + 8)):
        m += glowing(sphere((x, 6, z), (2.4, 2.4, 3.6), 4, 3, GREASE))
    return m


def stalagmaw_pick():
    L = 108
    m = shaft(1, -L + 36, 3.0, TRUNK, r1=3.6)
    m += bands([-7, -14, -44], 3.8, ROOTS, 3)
    m += box((0, 0, -L + 34), (14.0, 9.0, 8.0), LIME_DARK).jitter(0.8, 3)
    m += cone((0, 0, -L + 32), (0, 0, -L - 18), 8.0, 6, LIME).jitter(0.8, 5)
    m += cone((-9, 0, -L + 30), (-18, 0, -L + 6), 4.0, 5, LIME_DARK)
    m += cone((9, 0, -L + 30), (18, 0, -L + 8), 4.0, 5, LIME_DARK)
    m += cone((0, 5, -L + 30), (0, 12, -L + 10), 3.2, 4, LIME)
    return m


def ulgrim_cairn():
    L = 132
    m = shaft(1, -L + 40, 3.8, TRUNK, r1=4.8)
    m += bands([-8, -16, -60], 5.0, ROOTS, 3)
    for i, (x, w, h) in enumerate(((0, 30.0, 20.0), (-4, 24.0, 16.0), (3, 18.0, 14.0), (-1, 12.0, 11.0))):
        z = -L + 24 - i * 0 + (0, 14, 28, 40)[i] - 24
        m += box((x, 0, z), (w, w * 0.8, h), (SLAB, SLAB_DARK, SLAB_LIGHT, SLAB)[i]).jitter(1.2, 3 + i)
    for side in (-1, 1):
        m += glowing(cone((side * 14.0, 3.0, -L + 22), (side * 20.0, 3.0, -L + 44), 3.4, 5, CAVE_GLOW))
    m += glowing(cone((0, 8.0, -L + 30), (0, 10.0, -L + 52), 3.0, 5, CAVE_GLOW_DEEP))
    return m


WEAPONS = {
    "mossback_club": (mossback_club, (72, 118), False),
    "boulderchin_sling": (boulderchin_sling, (60, 104), False),
    "greasetooth_ladle": (greasetooth_ladle, (72, 124), False),
    "stalagmaw_pick": (stalagmaw_pick, (60, 130), False),
    "ulgrim_cairn": (ulgrim_cairn, (84, 150), False),
}
