"""The boss uniques' own weapons (to-do "Own art for the uniques", 2026-11-12): until now a unique weapon was a copy of
an archetype's weapon with its icon copied too and no sprite at all (the game finds a weapon's art by its id, so the
hand was empty). Like unique_armor.py, each keeps the shape of the weapon it was built on, re-toned into its boss's
material, with one bold mark of the boss. weapons.py merges WEAPONS, SHIELDS and BOOKS from here.

    python3 tools/gen_lowpoly_art.py uniques_weapons     # their sprites (also part of `uniques`)
    python3 tools/gen_item_icons.py uniques               # their icons
"""
import math

import numpy as np

import armor  # noqa: F401,E402 (loads the armor modules in their order before unique_armor)
from weapons import *  # noqa: F401,F403 (the shapes and colors)
from weapons import shaft, bands, blade
from unique_armor import retone, lit_, bone_horn, BONE, BONE_DARK


def _base(name):
    import weapons
    return weapons.WEAPONS[name][0]()


ZHOG = ["#3a2460", "#5a3a86", "#8a64bc", "#cdbf9c"]
HEX_GLOW = "#c49cff"
FEATHER_WHITE = "#e9dfc6"
HEX_TEAL = "#3aa8a0"


def hexmasters_focus():
    """Zhog's focus: the raw shard gone hex-violet and lit from inside, a little skull bound under it and two
    white feathers with a teal charm."""
    m = retone(_base("cracked_crystal"), ZHOG)
    m += lit_(sphere((0, 3.0, -27), (5.0, 4.0, 8.0), 5, 3, HEX_GLOW))
    m += sphere((0, 6.4, -14.0), (3.4, 2.6, 3.2), 6, 3, BONE)
    for s in (-1, 1):
        m += sphere((s * 1.2, 8.6, -13.6), (0.8, 0.4, 0.8), 4, 2, "#2a1a40")
        m += slab([(0, 0), (s * 2.6, -3.0), (s * 2.0, -11.0), (0, -9.0)], 0.6, FEATHER_WHITE, axis="y").move(s * 6.0, 2.0, -12.0)
    m += lit_(sphere((0, 7.6, -18.4), (1.2, 0.8, 1.2), 4, 2, HEX_TEAL))
    return m


GRAVE = ["#18171d", "#2d2c33", "#46454f", "#64636f"]
GRAVE_GLOW = "#9a82ff"


def aegis_of_the_grave_knight():
    """The Grave Knight's aegis: the round shield in tomb-dark iron with a polished steel mirror face and a ghost-lit
    rim, and for a boss a grinning skull."""
    m = retone(_base("round_shield"), GRAVE)
    face = Mesh()
    n = 20
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        face += slab([(0, 0), (20 * math.cos(a0), 20 * math.sin(a0)), (20 * math.cos(a1), 20 * math.sin(a1))], 0.8,
                     "#a8acb8" if k % 2 else "#8e929e", axis="y").move(0, 1.8, 0)
    m += face
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        m += lit_(tube([(25.5 * math.cos(a0), 2.0, 25.5 * math.sin(a0)), (25.5 * math.cos(a1), 2.0, 25.5 * math.sin(a1))],
                       [0.8, 0.8], 3, GRAVE_GLOW))
    m += sphere((0, 4.0, 1.0), (7.0, 4.0, 7.4), 8, 4, BONE)
    m += sphere((0, 5.0, -5.0), (4.6, 2.6, 2.6), 6, 2, BONE_DARK)
    for s in (-1, 1):
        m += lit_(sphere((s * 2.8, 7.6, 1.6), (1.6, 0.6, 1.6), 5, 2, GRAVE_GLOW))
    return m


THROK = ["#2a2a26", "#4a4c46", "#6a6e62", "#9a9e8c"]
WAR_RED = "#a8251e"


def throks_bloodmaul():
    """Throk's maul: the great maul in war iron with a blood-red band round its head, a bull's horns sweeping out and
    up from the head's top and red rags on the haft."""
    L = 106
    m = retone(_base("clawband_maul"), THROK)
    m += tube([(-6, 0, -L + 18), (6, 0, -L + 18)], [19.4, 19.4], 8, WAR_RED, phase=0.5)
    for s in (-1, 1):
        b = (s * 14.0, 0.0, -L + 33.0)
        m += bone_horn(b, (s * 34.0, 0.0, -L + 44.0), 4.4, BONE, bend=(s * 2.0, 0.0, -5.0), n=6)
    m += bands([-10, -16], 4.6, WAR_RED, 4)
    return m


AZRAKUL = ["#18161a", "#2a2226", "#463a3c", "#6a5a58"]
MOLTEN = "#ff7a22"


def forgelords_hammer():
    """Azrakul's hammer: a one-handed forge hammer in black iron on a riveted haft, its head an anvil block split by
    molten cracks, a horn on its face."""
    m = shaft(1, -42, 2.8, AZRAKUL[1], r1=3.2)
    m += bands([-6, -12], 3.4, "#b8862e", 2.0)
    c = -54
    m += box((0, 0, c), (24.0, 13.0, 15.0), AZRAKUL[2], top_scale=(0.8, 0.9))
    m += box((0, 0, c + 8.4), (16.0, 10.0, 3.6), AZRAKUL[3])
    m += cone((12.0, 0, c + 3.0), (22.0, 0, c + 4.4), 4.2, 4, AZRAKUL[2])
    for f in (1, -1):
        for pts in (((-9.0, f * 6.8, c + 6.0), (-3.0, f * 6.8, c - 1.0), (-6.0, f * 6.8, c - 7.0)),
                    ((2.0, f * 6.8, c + 6.6), (6.4, f * 6.8, c + 0.4), (3.4, f * 6.8, c - 6.4))):
            m += lit_(tube(list(pts), [1.0, 0.9, 0.6], 3, MOLTEN))
    return m


MALPHAS = ["#0b0a0c", "#4a1012", "#7a1c1e", "#8a8a90"]
CHAIN = "#8a8a90"


def wardens_chainhook():
    """Malphas's chainhook: the gladiator's axe in pit-warden crimson and iron, one bit drawn into a barbed hook, a
    chain wound down the haft."""
    L = 62
    m = retone(_base("imperator_axe"), MALPHAS)
    hz_ = -L + 18
    m += blade([(-17, hz_ + 4), (-24, hz_ + 10), (-27, hz_ + 2), (-22, hz_ - 10), (-17, hz_ - 6)], 3.2, "#b03a30", inset=0.3)
    m += cone((-24, 0, hz_ + 9), (-20, 0, hz_ + 15), 1.6, 4, "#b03a30")
    for k in range(9):
        z = -6 - k * 4.0
        a = k * 70
        m += tube([(3.2 * math.cos(math.radians(a)), 3.2 * math.sin(math.radians(a)), z),
                   (3.2 * math.cos(math.radians(a + 70)), 3.2 * math.sin(math.radians(a + 70)), z - 4.0)],
                  [0.9, 0.9], 4, CHAIN)
    return m


NYSSARA = ["#4a7090", "#8ab8d8", "#d0ecff", "#e4f6ff"]
FROST = "#a8d8f0"


def seal_of_winter():
    """Nyssara's seal: the cleric's ankh in frost-pale silver before a six-armed snowflake of glowing ice in place of
    the sun."""
    m = retone(_base("sunward_seal"), NYSSARA)
    c = (0, -3.0, 8)
    for k in range(6):
        a = math.radians(k * 60)
        tip = (c[0] + 22 * math.cos(a), c[1], c[2] + 22 * math.sin(a))
        m += lit_(tube([c, tip], [1.6, 1.0], 4, FROST))
        for t, ln in ((0.55, 6.0), (0.8, 4.0)):
            p = (c[0] + 22 * t * math.cos(a), c[1], c[2] + 22 * t * math.sin(a))
            for s in (-1, 1):
                b = a + s * math.radians(50)
                m += lit_(tube([p, (p[0] + ln * math.cos(b), p[1], p[2] + ln * math.sin(b))], [0.8, 0.5], 3, FROST))
    m += lit_(sphere(c, (3.0, 1.2, 3.0), 6, 2, "#e4f6ff"))
    return m


# id -> (builder, canvas (w, h) in screen px, centered): the base weapon's canvas, grown where a mark reaches out.
WEAPONS = {
    "hexmasters_focus": (hexmasters_focus, (36, 46), False),
    "aegis_of_the_grave_knight": (aegis_of_the_grave_knight, (66, 66), True),
    "throks_bloodmaul": (throks_bloodmaul, (80, 114), False),
    "forgelords_hammer": (forgelords_hammer, (44, 72), False),
    "wardens_chainhook": (wardens_chainhook, (50, 64), False),
    "seal_of_winter": (seal_of_winter, (60, 72), True),
}
SHIELDS = ("aegis_of_the_grave_knight",)
BOOKS = ("seal_of_winter",)
