"""The weapons of the Cinder Spine's field bosses and Aurelion (docs/design/dragonkin-lands.md), drawn like the other
held weapons (grip at the top, modeled along -z). weapons.py merges WEAPONS from here.

  skaldrake_spear   Skaldrake: a long spear with a forked head of storm steel, lightning arcing between the tines
  emberquill_axe    Emberquill: a haft with a fan of ember quills for the axe blade, flame at the tips
  ossuun_staff      Wyrm-Priest Ossuun: a bone staff topped by a fanged skull holding a venom-green flame
  vael_glaive       Glacial Vael: a pole of frozen blue with a cluster of ice spears for a head
  aurelion_glaive   Aurelion: a gold haft and a great disc of a blade with a ring of sun rays
"""
import math

from late_boss_weapons import *  # noqa: F401,F403 (the shapes and the colors)

STORM = "#4a3a8a"
STORM_DARK = "#2a2058"
STORM_STEEL = "#8a86b8"
BOLT = "#8fe4ff"
QUILL = "#d8501c"
QUILL_DARK = "#8e2c12"
QUILL_LIGHT = "#ff9a3a"
FLAME = "#ffd860"
CINDER = "#2e2422"
CINDER_LIGHT = "#54403a"
FANG = "#ece2c4"
FANG_DARK = "#b9ac88"
VENOM_GLOW = "#b8ff6a"
VENOM = "#6ab83a"
ICE_PLATE = "#cfe6f4"
ICE_MID = "#8cb8d8"
ICE_DEEP = "#3e6a98"
ICE_GLOW = "#9fe8ff"
SUN_GOLD = "#f0c040"
SUN_GOLD_DARK = "#a47a22"
SUN_WHITE = "#fff4d0"
SUN_CORE = "#fff0a0"


def skaldrake_spear():
    L = 132
    m = shaft(1, -L + 30, 2.4, STORM_DARK, r1=2.6)
    m += bands([-6, -12, -50, -58], 3.2, STORM_STEEL, 3)
    m += glowing(sphere((0, 0, 3), (3.2, 3.2, 3.2), 6, 3, BOLT))
    m += box((0, 0, -L + 30), (7.0, 6.0, 6.0), STORM_STEEL)
    # A long central blade and two curved tines, a bolt arcing between them.
    m += blade([(-3.4, -L + 28), (-4.6, -L + 12), (0.0, -L - 16), (4.6, -L + 12), (3.4, -L + 28)], 3.6, STORM_STEEL, inset=0.4)
    for side in (-1, 1):
        m += blade([(side * 3.0, -L + 28), (side * 12.0, -L + 20), (side * 14.0, -L + 2), (side * 10.0, -L + 10), (side * 6.0, -L + 20)], 3.2, STORM,
                   inset=0.3)
    m += glowing(tube([(-12.0, 0, -L + 4), (-4.0, 1, -L + 10), (3.0, 1, -L + 4), (12.0, 0, -L + 8)], [0.7, 0.8, 0.8, 0.7], 3, BOLT))
    m += glowing(cone((0, 0, -L - 14), (0, 0, -L - 22), 1.8, 4, BOLT))
    return m


def emberquill_axe():
    L = 112
    m = shaft(1, -L + 34, 2.8, CINDER, r1=3.0)
    m += bands([-6, -12, -46, -54], 3.5, CINDER_LIGHT, 3)
    m += box((0, 0, -L + 34), (8.0, 7.0, 8.0), QUILL_DARK)
    # The axe head is a fan of long quills spread to one side, ember-tipped.
    for k in range(7):
        a = math.radians(-40 + k * 20)
        tip = (10.0 + 30.0 * math.cos(a), 0.0, -L + 30 + 32.0 * math.sin(a))
        m += cone((4.0, 0, -L + 32), tip, 3.0, 4, QUILL if k % 2 else QUILL_LIGHT)
        m += glowing(cone((tip[0] - 5.0 * math.cos(a), 0, tip[2] - 5.0 * math.sin(a)), (tip[0] + 3.0 * math.cos(a), 0, tip[2] + 3.0 * math.sin(a)), 1.4, 3, FLAME))
    # A short quill spike on the back.
    m += cone((-4.0, 0, -L + 32), (-12.0, 0, -L + 40), 2.4, 4, QUILL_DARK)
    m += glowing(sphere((0, 3.6, -L + 34), (1.8, 1.0, 1.8), 4, 3, FLAME))
    return m


def ossuun_staff():
    L = 124
    m = shaft(1, -L + 24, 2.2, FANG_DARK, r1=2.6)
    m += bands([-6, -14, -50, -70], 3.2, VENOM, 3)
    for z in (-30, -40, -60, -80):
        m += cone((2.2, 0, z), (6.4, 0, z - 4), 1.6, 4, FANG)
    # A skull with a ring of fangs round it and venom fire burning in its crown.
    sk = (0, 0, -L + 14)
    m += sphere(sk, (8.0, 7.0, 8.4), 7, 4, FANG)
    m += box((0, 1.0, sk[2] - 7.0), (6.0, 5.0, 4.0), FANG_DARK)
    for side in (-1, 1):
        m += glowing(sphere((side * 3.0, 6.0, sk[2] + 1.0), (1.6, 0.8, 1.8), 4, 2, VENOM_GLOW))
    for k in range(7):
        a = math.radians(k * 360 / 7)
        m += cone((10.0 * math.sin(a), 8.0 * math.cos(a), sk[2] + 3.0), (15.0 * math.sin(a), 12.0 * math.cos(a), sk[2] + 14.0), 1.8, 4, FANG if k % 2 else FANG_DARK)
    m += glowing(sphere((0, 0, sk[2] + 12.0), (5.0, 5.0, 6.4), 6, 4, VENOM))
    m += glowing(cone((0, 0, sk[2] + 12.0), (1, 1, sk[2] + 24.0), 3.0, 4, VENOM_GLOW))
    return m


def vael_glaive():
    L = 118
    m = shaft(1, -L + 38, 2.8, ICE_DEEP, r1=3.0)
    m += bands([-6, -12, -50, -62], 3.4, ICE_PLATE, 3)
    m += glowing(sphere((0, 0, 3), (3.4, 3.4, 3.4), 6, 3, ICE_GLOW))
    m += box((0, 0, -L + 38), (8.0, 7.0, 7.0), ICE_MID)
    # A cluster of ice spears: one tall, two leaning out, small shards round the base.
    m += glowing(cone((0, 0, -L + 36), (0, 0, -L - 20), 5.0, 5, ICE_PLATE))
    m += glowing(cone((-3, 0, -L + 36), (-16, 0, -L - 2), 3.6, 5, ICE_MID))
    m += glowing(cone((3, 0, -L + 36), (16, 0, -L - 4), 3.6, 5, ICE_MID))
    m += glowing(cone((0, 4, -L + 36), (0, 11, -L + 10), 3.0, 4, ICE_GLOW))
    m += glowing(cone((0, -4, -L + 36), (0, -10, -L + 12), 3.0, 4, ICE_DEEP))
    for x, z in ((-8, -L + 40), (8, -L + 40), (0, -L + 44)):
        m += cone((x, 0, z), (x * 1.5, 0, z + 8.0), 2.0, 4, ICE_PLATE)
    return m


def aurelion_glaive():
    L = 138
    m = shaft(1, -L + 40, 3.0, SUN_GOLD_DARK, r1=3.2)
    m += bands([-6, -12, -50, -60, -70], 3.8, SUN_GOLD, 3)
    m += glowing(sphere((0, 0, 4), (4.0, 4.0, 4.0), 6, 3, SUN_CORE))
    m += box((0, 0, -L + 40), (9.0, 8.0, 8.0), SUN_GOLD)
    # The blade is a great white-gold disc standing on the haft with a ring of rays and a core of sun.
    c = (0, 0, -L + 8)
    outline = [(c[0] + 26.0 * math.sin(math.radians(t)), c[2] + 26.0 * math.cos(math.radians(t))) for t in range(0, 360, 30)]
    m += blade(outline, 3.6, SUN_WHITE, inset=0.5)
    ring = [(c[0] + 17.0 * math.sin(math.radians(t)), c[2] + 17.0 * math.cos(math.radians(t))) for t in range(0, 360, 30)]
    m += glowing(blade(ring, 3.8, SUN_CORE, inset=0.3))
    for k in range(12):
        a = math.radians(k * 30)
        m += glowing(cone((c[0] + 26.0 * math.sin(a), 0, c[2] + 26.0 * math.cos(a)),
                          (c[0] + (40.0 if k % 2 == 0 else 33.0) * math.sin(a), 0, c[2] + (40.0 if k % 2 == 0 else 33.0) * math.cos(a)), 2.4, 4,
                          SUN_GOLD if k % 2 == 0 else SUN_WHITE))
    m += cone((0, 0, -L + 40), (0, 0, c[2] + 26.0), 3.2, 4, SUN_GOLD_DARK)
    return m


WEAPONS = {
    "skaldrake_spear": (skaldrake_spear, (60, 150), False),
    "emberquill_axe": (emberquill_axe, (84, 136), False),
    "ossuun_staff": (ossuun_staff, (60, 140), False),
    "vael_glaive": (vael_glaive, (60, 140), False),
    "aurelion_glaive": (aurelion_glaive, (80, 170), False),
}
