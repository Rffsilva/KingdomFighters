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


# --- The other bosses' weapons: recolors of the first bosses' ---

def recolor(fn, palette):
    def wrapped():
        saved = {k: globals()[k] for k in palette}
        globals().update(palette)
        try:
            return fn()
        finally:
            globals().update(saved)
    return wrapped


RECOLORED = {
    "bonecaller_spear": (wyrm_glaive, dict(WYRM_BONE="#d8cdb0", WYRM_BONE_DARK="#a89c80", WYRM_GOLD="#9a78e0",
                                           WYRM_GOLD_DARK="#5a3aa0", WYRM_RED="#b25aff"), (60, 140)),
    "siege_hammer": (forgelord_hammer, dict(FORGE="#3a424e", FORGE_MID="#5c6676", FORGE_LIGHT="#9aa6b8", MOLTEN="#8ac4ff",
                                            MOLTEN_LIGHT="#d0eaff"), (84, 136)),
    "murkgut_log": (mountain_maul, dict(SLAB="#6a7a48", SLAB_DARK="#46522e", SLAB_LIGHT="#9aaa68", TRUNK="#4a4228",
                                        ROOTS="#3a4a22", CRYSTAL="#d0ff5a", CRYSTAL_DARK="#8ac43a"), (70, 120)),
    "frostgrim_maul": (mountain_maul, dict(SLAB="#a8c4dc", SLAB_DARK="#6a88a8", SLAB_LIGHT="#e4f2ff", TRUNK="#7a8ea4",
                                           ROOTS="#8aa0b4", CRYSTAL="#8ae4ff", CRYSTAL_DARK="#3aaee0"), (70, 120)),
    "vexara_scythe": (wyrm_glaive, dict(WYRM_BONE="#3a3448", WYRM_BONE_DARK="#262030", WYRM_GOLD="#8a7ab0",
                                        WYRM_GOLD_DARK="#5a4c78", WYRM_RED="#b25aff"), (60, 140)),
    "malphas_axe": (warchief_greataxe, dict(IRON="#3a1414", IRON_MID="#7a3030", IRON_EDGE="#e0a090", HIDE_RED="#d02a1a",
                                            HIDE_RED_DARK="#7a1410", WOOD_DARK="#2a1a14"), (84, 136)),
    "skarn_axe": (warchief_greataxe, dict(IRON="#bdb292", IRON_MID="#e8dcc0", IRON_EDGE="#fff0d0", HIDE_RED="#e0603a",
                                          HIDE_RED_DARK="#a83a1e", WOOD_DARK="#a89c80"), (84, 136)),
    "nyssara_glaive": (wyrm_glaive, dict(WYRM_BONE="#d0ecff", WYRM_BONE_DARK="#8ab0cc", WYRM_GOLD="#8ae4ff",
                                         WYRM_GOLD_DARK="#4a90b8", WYRM_RED="#5ab0ff"), (60, 140)),
}


WEAPONS = {
    "warchief_greataxe": (warchief_greataxe, (84, 136), False),
    "mountain_maul": (mountain_maul, (70, 120), False),
    "forgelord_hammer": (forgelord_hammer, (84, 136), False),
    "wyrm_glaive": (wyrm_glaive, (60, 140), False),
}
for _id, (_fn, _palette, _size) in RECOLORED.items():
    WEAPONS[_id] = (recolor(_fn, _palette), _size, False)
