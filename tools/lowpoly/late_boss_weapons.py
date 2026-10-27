"""The weapons of the four bosses of the dungeons from level 11 to 30 (docs/design/races.md): grander than the
soldiers', drawn like the other held weapons (grip at the top, modeled along -z). weapons.py merges
WEAPONS from here.

  warchief_greataxe  Throk Bloodaxe: a huge double-bladed axe, a red-wrapped haft and a skull on the butt
  mountain_maul      Mogrash: a slab of stone lashed to a tree trunk with roots, a green crystal in it
  forgelord_hammer   Azrakul: a giant forge hammer, a black iron head with a molten face and a chain
  wyrm_glaive        Vyrathax: a dragonbone glaive with a long curved blade, gold bands and a red stone
"""
import math

from weapons import *  # noqa: F401,F403 (the shapes and the colors)

IRON = "#4a4c46"
IRON_MID = "#6a6e62"
IRON_EDGE = "#c4c8b4"
HIDE_RED = "#a8251e"
HIDE_RED_DARK = "#6e1712"
SLAB = "#8a8c88"
SLAB_DARK = "#5c5e5c"
SLAB_LIGHT = "#b4b6b0"
TRUNK = "#6a5a3a"
ROOTS = "#5a4630"
CRYSTAL = "#7dffa0"
CRYSTAL_DARK = "#3dd86c"
FORGE = "#2a2226"
FORGE_MID = "#463a3c"
FORGE_LIGHT = "#6a5a58"
MOLTEN = "#ff7a22"
MOLTEN_LIGHT = "#ffc060"
WYRM_BONE = "#e8dcc0"
WYRM_BONE_DARK = "#bdb292"
WYRM_GOLD = "#e0b440"
WYRM_GOLD_DARK = "#9c7a2a"
WYRM_RED = "#a82a24"
WYRM_TEAL = "#2f7a68"


def glowing(mesh):
    mesh.glow[:] = True
    return mesh


def warchief_greataxe():
    L = 112
    m = shaft(1, -L + 30, 3.0, WOOD_DARK, r1=3.4)
    m += bands([-6, -12, -18, -52], 3.8, HIDE_RED, 3)
    m += sphere((0, 0, 3), (3.8, 3.8, 3.8), 6, 3, BONE)
    m += sphere((0, 2.0, 3.4), (1.0, 0.7, 1.0), 4, 2, BLACK)
    for side in (-1, 1):
        outline = [(side * 3, -L + 58), (side * 10, -L + 62), (side * 26, -L + 56), (side * 32, -L + 36), (side * 28, -L + 14),
                   (side * 14, -L + 4), (side * 3, -L + 10)]
        m += blade(outline, 4.4, IRON_MID, inset=0.4)
        m += blade([(side * 30.0, -L + 52), (side * 33.4, -L + 36), (side * 29.4, -L + 16), (side * 27.0, -L + 20),
                    (side * 30.0, -L + 36), (side * 27.0, -L + 50)], 4.5, IRON_EDGE, inset=0.15)
        for z in (-L + 46, -L + 28):
            m += cone((side * 24.0, 2.4, z), (side * 24.0, 5.4, z), 1.4, 4, BONE)
    m += box((0, 0, -L + 34), (8.0, 5.4, 52.0), IRON, top_scale=(1.0, 0.9))
    m += cone((0, 0, -L + 2), (0, 0, -L - 10), 3.0, 4, IRON_MID)
    return m


def mountain_maul():
    L = 96
    m = shaft(1, -L + 24, 3.6, TRUNK, r1=4.4)
    m += bands([-8, -14, -48], 4.6, ROOTS, 3)
    m += box((0, 0, -L + 14), (30.0, 18.0, 36.0), SLAB, top_scale=(1.0, 1.0)).jitter(1.0, 6)
    m += box((0, 0, -L + 14), (26.0, 20.0, 30.0), SLAB_DARK, top_scale=(0.9, 0.9)).jitter(1.0, 3)
    m += box((-8.0, 7.0, -L + 20), (10.0, 4.0, 14.0), SLAB_LIGHT).jitter(0.7, 2)
    for side in (-1, 1):
        m += glowing(cone((side * 10.0, 2.0, -L + 30), (side * 14.0, 2.0, -L + 44), 3.0, 5, CRYSTAL))
    m += glowing(cone((0, 4.0, -L + 28), (0, 6.0, -L + 38), 2.4, 5, CRYSTAL_DARK))
    for z in (-L + 36, -L + 26, -L + 4):
        m += tube([(-14, 8, z), (0, 11, z - 1), (14, 8, z)], [1.6, 1.6, 1.6], 4, ROOTS)
    return m


def forgelord_hammer():
    L = 116
    m = shaft(1, -L + 30, 3.0, FORGE_MID, r1=3.4)
    m += bands([-6, -12, -18, -56], 3.8, FORGE, 3)
    m += box((0, 0, -L + 18), (40.0, 18.0, 28.0), FORGE, top_scale=(1.0, 1.0))
    m += box((0, 0, -L + 18), (34.0, 20.0, 22.0), FORGE_MID, top_scale=(0.95, 0.95))
    for side in (-1, 1):
        m += glowing(box((side * 18.4, 0, -L + 18), (3.6, 15.0, 20.0), MOLTEN))
        m += glowing(box((side * 19.4, 0, -L + 18), (2.0, 10.0, 12.0), MOLTEN_LIGHT))
        m += box((side * 10.0, 10.2, -L + 18), (5.0, 1.6, 20.0), FORGE_LIGHT)
    m += glowing(box((0, 10.4, -L + 18), (1.2, 0.8, 18.0), MOLTEN))
    m += cone((0, 0, -L + 4), (0, 0, -L - 8), 4.0, 4, FORGE_LIGHT)
    m += chain(-20, -L + 30, 3.4, FORGE_LIGHT).move(5.0, 3.0, 0)
    return m


def wyrm_glaive():
    L = 120
    m = shaft(1, -L + 40, 2.8, WYRM_BONE, r1=3.0)
    m += bands([-6, -12, -50, -60], 3.4, WYRM_GOLD_DARK, 3)
    m += sphere((0, 0, 3), (3.6, 3.6, 3.6), 6, 3, WYRM_GOLD)
    for z in (-26, -34, -42):
        m += cone((2.4, 0, z), (6.4, 0, z - 3), 1.6, 4, WYRM_BONE_DARK)
    m += box((0, 0, -L + 40), (7.0, 6.0, 6.0), WYRM_GOLD)
    m += glowing(sphere((0, 3.2, -L + 40), (2.2, 1.2, 2.2), 5, 3, WYRM_RED))
    # A long curved blade of dragonbone with a gold edge and a notched back.
    outline = [(-4.0, -L + 38), (-7.0, -L + 26), (-6.0, -L + 10), (0.0, -L + 2), (12.0, -L - 2), (24.0, -L + 8),
               (22.0, -L + 20), (14.0, -L + 30), (6.0, -L + 38)]
    m += blade(outline, 4.0, WYRM_BONE, inset=0.4)
    m += blade([(22.6, -L + 10), (25.0, -L + 8), (22.8, -L + 22), (20.6, -L + 21)], 4.1, WYRM_GOLD, inset=0.12)
    m += blade([(8.0, -L + 36), (16.0, -L + 28), (21.0, -L + 20), (20.0, -L + 18), (14.0, -L + 26), (7.0, -L + 33)], 4.2,
               WYRM_GOLD_DARK, inset=0.1)
    for z in (-L + 28, -L + 16):
        m += cone((-6.8, 0, z + 2), (-12.0, 0, z - 2), 2.2, 4, WYRM_BONE_DARK)
    m += cone((0, 0, -L + 3), (0, 0, -L - 12), 2.6, 4, WYRM_BONE)
    return m


WEAPONS = {
    "warchief_greataxe": (warchief_greataxe, (84, 136), False),
    "mountain_maul": (mountain_maul, (70, 120), False),
    "forgelord_hammer": (forgelord_hammer, (84, 136), False),
    "wyrm_glaive": (wyrm_glaive, (60, 140), False),
}
