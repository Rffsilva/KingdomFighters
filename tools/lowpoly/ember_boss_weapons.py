"""The weapons of the Ember Marches' bosses and their god (docs/design/ember-marches.md), drawn like the other held
weapons (grip at the top, modeled along -z). weapons.py merges WEAPONS from here.

  contractors_quill_lance  Cinderwick: a long black quill lance, a red-flame feather and an iron nib, a scroll wound on it
  cinder_fan               Lady Brimstone: a great folding fan of black glass ribs with molten panels and a gem pivot
  judges_gavel             The Ashen Magistrate: a huge ash-grey gavel with green flame bands and a seal on the head
  forgeborn_hammer         Forgeborn Axel: a blue-hot forge hammer, a slag-black head with a glowing face and a chain
  ember_scepter            Zul'Vahar: a tall black glass scepter ending in a crown of spikes round a burning orb
"""
import math

from late_boss_weapons import *  # noqa: F401,F403 (the shapes and the colors)

BLK = "#121014"
GLASS = "#1d1a24"
GLASS_MID = "#34303f"
GLASS_LIGHT = "#5a5470"
LEDGER = "#a32a2a"
PAPER = "#e9dfc2"
QUILL = "#c8982e"
RED_FLAME = "#ff4a30"
LAVA = "#ff7a22"
LAVA_LIGHT = "#ffc060"
GREEN_FLAME = "#6fe052"
GREEN_LIGHT = "#c4ffa8"
ASH_GREY = "#6f6c68"
ASH_DARK = "#43403d"
BLUE_HOT = "#5ab4ff"
BLUE_LIGHT = "#bfe4ff"
SLAG_BLACK = "#241c1c"
SLAG_MID = "#463a3c"


def contractors_quill_lance():
    L = 130
    m = shaft(1, -L + 24, 2.2, GLASS_MID, r1=2.0)
    m += bands([-6, -12, -50], 3.0, QUILL, 3)
    m += sphere((0, 0, 3), (3.0, 3.0, 3.0), 5, 3, QUILL)
    # A scroll wound round the shaft.
    m += shaft(-30, -44, 4.6, PAPER, n=8)
    m += bands([-30, -43], 4.9, LEDGER, 1.4, 8)
    # A feather: a flat vane flaring off the top of the shaft, its rim a flame.
    vane = [(0.0, -L + 30), (6.0, -L + 52), (9.0, -L + 80), (5.0, -L + 100), (0.0, -L + 96), (-4.0, -L + 70), (-3.0, -L + 44)]
    m += blade(vane, 1.4, BLK, inset=0.3)
    m += glowing(blade([(8.0, -L + 78), (9.4, -L + 80), (5.4, -L + 100), (4.4, -L + 98)], 1.5, RED_FLAME, inset=0.1))
    # The iron nib at the point.
    m += cone((0, 0, -L + 26), (0, 0, -L - 2), 3.0, 5, GLASS_LIGHT)
    m += box((0, 0, -L + 14), (1.0, 1.6, 10.0), BLK)
    m += glowing(sphere((0, 0, -L + 24), (2.4, 2.4, 2.4), 5, 3, RED_FLAME))
    return m


def cinder_fan():
    L = 96
    m = shaft(1, -L + 56, 2.4, GLASS_MID, r1=2.6)
    m += bands([-6, -12], 3.2, GLASS_LIGHT, 3)
    m += glowing(sphere((0, 0, -L + 54), (3.6, 3.6, 3.6), 6, 3, LAVA))
    # Seven ribs spread from the pivot; molten panels between them.
    ribs = 7
    for k in range(ribs):
        a = math.radians(-66 + k * 22)
        tip = (math.sin(a) * 52.0, -L + 54 - math.cos(a) * 52.0)
        mid = (math.sin(a) * 24.0, -L + 54 - math.cos(a) * 24.0)
        m += tube([(0, 0, -L + 54), (mid[0], 0, mid[1]), (tip[0], 0, tip[1])], [1.8, 1.5, 0.9], 4, GLASS)
        if k < ribs - 1:
            b = math.radians(-66 + (k + 1) * 22)
            pts = [(0.0, -L + 54), (math.sin(a) * 50.0, -L + 54 - math.cos(a) * 50.0),
                   (math.sin((a + b) / 2) * 56.0, -L + 54 - math.cos((a + b) / 2) * 56.0),
                   (math.sin(b) * 50.0, -L + 54 - math.cos(b) * 50.0)]
            m += glowing(blade(pts, 0.9, LAVA if k % 2 else LAVA_LIGHT, inset=0.2))
    return m


def judges_gavel():
    L = 112
    m = shaft(1, -L + 34, 3.0, ASH_DARK, r1=3.4)
    m += bands([-6, -12, -60], 3.8, GREEN_FLAME, 2.0)
    m += sphere((0, 0, 3), (3.8, 3.8, 3.8), 6, 3, ASH_GREY)
    # The head: a fat barrel across the shaft, banded in green, with a sealed face.
    head = tube([(-22.0, 0, -L + 30), (22.0, 0, -L + 30)], [9.0, 9.0], 8, ASH_GREY)
    m += head
    m += tube([(-26.0, 0, -L + 30), (-22.0, 0, -L + 30)], [8.0, 9.0], 8, ASH_DARK)
    m += tube([(26.0, 0, -L + 30), (22.0, 0, -L + 30)], [8.0, 9.0], 8, ASH_DARK)
    for x in (-14.0, 14.0):
        m += glowing(tube([(x - 1.2, 0, -L + 30), (x + 1.2, 0, -L + 30)], [9.6, 9.6], 8, GREEN_FLAME))
    m += glowing(sphere((0, 9.4, -L + 30), (4.0, 1.0, 4.0), 6, 3, GREEN_LIGHT))
    m += cone((0, 0, -L + 18), (0, 0, -L + 6), 4.0, 5, ASH_DARK)
    return m


def forgeborn_hammer():
    L = 116
    m = shaft(1, -L + 38, 3.2, SLAG_MID, r1=3.6)
    m += bands([-6, -12, -56], 4.2, BLUE_HOT, 2.0)
    m += sphere((0, 0, 3), (4.0, 4.0, 4.0), 6, 3, SLAG_MID)
    m += tube([(4, 0, -16), (10, 2, -30), (6, 4, -44), (2, 2, -52)], [1.2] * 4, 4, SLAG_MID)
    m += box((0, 0, -L + 30), (24.0, 18.0, 28.0), SLAG_BLACK, top_scale=(1.0, 0.95))
    m += box((0, 0, -L + 30), (28.0, 14.0, 6.0), SLAG_MID)
    for side in (-1, 1):
        m += glowing(box((side * 14.2, 0, -L + 30), (1.6, 12.0, 20.0), BLUE_HOT))
        m += glowing(box((side * 14.6, 0, -L + 30), (0.8, 7.0, 12.0), BLUE_LIGHT))
    m += cone((0, 0, -L + 14), (0, 0, -L + 2), 5.0, 5, SLAG_MID)
    return m


def ember_scepter():
    L = 134
    m = shaft(1, -L + 36, 2.6, GLASS_MID, r1=2.4)
    m += bands([-6, -12, -50, -62], 3.4, GLASS_LIGHT, 3)
    m += glowing(sphere((0, 0, 3), (3.2, 3.2, 3.2), 5, 3, LAVA))
    m += tube([(0, 0, -L + 40), (0, 0, -L + 26)], [4.0, 6.0], 6, GLASS)
    # A crown of spikes round a burning orb at the head.
    n = 8
    for k in range(n):
        a = math.radians(360.0 * k / n)
        tall = 20.0 if k % 2 == 0 else 13.0
        base = (math.sin(a) * 6.0, math.cos(a) * 6.0, -L + 26)
        m += cone(base, (base[0] * 1.5, base[1] * 1.5, base[2] - tall), 2.0, 4, GLASS_LIGHT if k % 2 == 0 else GLASS)
    m += glowing(sphere((0, 0, -L + 14), (6.0, 6.0, 6.0), 8, 5, LAVA))
    m += glowing(sphere((0, 0, -L + 14), (3.4, 3.4, 3.4), 6, 4, LAVA_LIGHT))
    m += cone((0, 0, -L + 2), (0, 0, -L - 12), 3.0, 4, GLASS)
    return m


WEAPONS = {
    "contractors_quill_lance": (contractors_quill_lance, (60, 140), False),
    "cinder_fan": (cinder_fan, (60, 120), False),
    "judges_gavel": (judges_gavel, (70, 130), False),
    "forgeborn_hammer": (forgeborn_hammer, (84, 136), False),
    "ember_scepter": (ember_scepter, (60, 140), False),
}
