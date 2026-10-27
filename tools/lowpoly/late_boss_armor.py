"""The armor of the four bosses of the dungeons from level 11 to 30 (docs/design/bosses.md): four
sets of four pieces on the humans' sprite contract (the same canvases and anchors as the soldier
sets in armor.py), worn on the orc, troll, demon and dragonkin heads and drawn bigger for a boss, so
the shapes are big and simple and the details chunky.

  warchief_*   Throk Bloodaxe, the Orc Warchief: a bull-horned iron helm and a red mohawk, a studded
               harness, spiked iron pauldrons, a torn red war banner down the back
  mountain_*   Mogrash, the Mountain Troll: a crown of rough stone and green crystal, a slab of stone
               for a breastplate, boulder shoulders, moss and roots
  forgelord_*  Azrakul, the Demon Forgelord: black plate cracked with molten orange, a horned visor, a
               smith's apron and chains, vents of fire at the shoulders
  wyrm_*       Vyrathax, the Elder Wyrm: overlapping teal scales edged with gold, a spined golden crown,
               gold-spiked pauldrons and a wing of a cape

armor.py merges SETS from here.
"""
import math

from grave_boss_armor import *  # noqa: F401,F403 (the helpers, shapes, colors and the human's measures)
from grave_boss_armor import at_skull, bone_horn, glowing, head_band, tatter

# --- Warchief Throk: dull iron, hide, bone and war red ---
WAR_IRON = "#4a4c46"
WAR_IRON_MID = "#6a6e62"
WAR_IRON_LIGHT = "#9a9e8c"
WAR_HIDE = "#6a4a2c"
WAR_HIDE_DARK = "#473020"
WAR_RED = "#a8251e"
WAR_RED_DARK = "#6e1712"
WAR_BONE = "#e3d6b8"

# --- Mogrash: stone, moss, roots and green crystal ---
STONE = "#8a8c88"
STONE_DARK = "#5c5e5c"
STONE_LIGHT = "#b4b6b0"
CRYSTAL_GREEN = "#7dffa0"
CRYSTAL_GREEN_DARK = "#3dd86c"
MOSS_TROLL = "#5f8c3a"
MOSS_TROLL_DARK = "#3e6028"
ROOT = "#5a4630"

# --- Azrakul: black plate, molten orange, brass ---
FORGE_BLACK = "#2a2226"
FORGE_MID = "#463a3c"
FORGE_LIGHT = "#6a5a58"
MOLTEN = "#ff7a22"
MOLTEN_LIGHT = "#ffc060"
FORGE_LEATHER = "#4a3024"
FORGE_BRASS = "#b8862e"
SOOT_GREY = "#18161a"

# --- Vyrathax: teal scales, gold, bone ---
SCALE_TEAL = "#2f7a68"
SCALE_TEAL_DARK = "#1d4c42"
SCALE_TEAL_LIGHT = "#4fa88e"
WYRM_GOLD = "#e0b440"
WYRM_GOLD_DARK = "#9c7a2a"
WYRM_BONE = "#e8dcc0"
WYRM_RED = "#a82a24"


def spike_ring(z, pad, count, length, color, base_color=None, skip_front=0, tilt=0.3):
    """A ring of spikes round the head at height `z` (dz): `count` of them, longer at the back."""
    m = Mesh()
    for k in range(count):
        a = 360.0 * k / count + 180.0 / count
        away = abs(((a + 180) % 360) - 180)
        if away < skip_front:
            continue
        ln = length * (0.6 + 0.4 * (away / 180.0))
        base = at_skull(a, z, pad)
        out = (math.sin(math.radians(a)), math.cos(math.radians(a)))
        tip = (base[0] + out[0] * ln * tilt, base[1] + out[1] * ln * tilt, base[2] + ln)
        if base_color:
            m += box((base[0], base[1], base[2] - 0.2), (3.2, 3.2, 1.2), base_color)
        m += cone((base[0], base[1], base[2]), tip, 1.5 + length * 0.05, 4, color)
    return m


def scale_rows(z0, z1, rows, color_a, color_b, spread=1.0, pad=1.0, span=70, edge=None, n=9):
    """Overlapping scales over the torso's front: `rows` arcs of small plates from z0 down to z1."""
    m = Mesh()
    for r in range(rows):
        z = z0 + (z1 - z0) * r / max(1, rows - 1)
        for k in range(n):
            a = -span + 2 * span * k / (n - 1) + (span / n if r % 2 else 0.0)
            if abs(a) > span:
                continue
            x, y, _ = torso_ring(z, pad, a)
            plate = box((x, y, z), (4.6 * spread, 1.2, 4.2), color_a if (r + k) % 2 else color_b, top_scale=(0.9, 1.0))
            m += plate.rot("z", -a * 0.5, about=(x, y, z))
            if edge:
                m += box((x, y + 0.5, z - 1.8), (4.0 * spread, 0.9, 0.7), edge)
    return m


# =====================================================================
# Throk Bloodaxe, the Warchief
# =====================================================================

def warchief_helm():
    """An iron brow band with two big bull horns, a red mohawk of bristles over the crown, cheek
    plates riveted on; the topknot and the tusks show."""
    m = Mesh()
    m += head_band(4.4, 7.8, 2.1, WAR_IRON_MID)
    m += head_band(4.0, 4.8, 2.6, WAR_IRON)
    for k in range(9):
        m += sphere(at_skull(-120 + k * 30, 6.0, 2.8), (0.9, 0.9, 0.9), 4, 2, WAR_IRON_LIGHT)
    for side in (-1, 1):
        b = at_skull(side * 86, 6.4, 1.8)
        m += bone_horn(b, (b[0] + side * 11.0, b[1] - 1.0, b[2] + 4.0), 3.2, WAR_BONE, bend=(side * 3.0, 0.0, -3.0))
        m += bone_horn((b[0] + side * 11.0, b[1] - 1.0, b[2] + 4.0), (b[0] + side * 14.0, b[1] - 1.0, b[2] + 14.0), 2.2, WAR_BONE,
                       bend=(side * 1.0, 0.0, 2.0))
        m += box(at_skull(side * 60, 1.6, 1.6), (1.8, 5.4, 9.0), WAR_IRON).rot("z", -side * 60, about=at_skull(side * 60, 1.6, 1.6))
    # The mohawk: a row of red spikes from the brow back over the crown.
    for k in range(8):
        t = k / 7.0
        z = SKULL_TOP + 1.2 - abs(t - 0.4) * 5.0
        y = 4.0 - t * 12.0
        m += cone((0, y, z - 1.0), (0, y - 1.4, z + 6.0 + 2.6 * math.sin(t * 3.1)), 1.9, 4, WAR_RED if k % 2 else WAR_RED_DARK)
    m += tube([at_skull(0, 7.0, 2.0), (0, 0.6, SKULL_TOP + 2.0), (0, -5.0, SKULL_TOP + 1.0)], [1.4, 1.5, 1.4], 4, WAR_IRON_MID)
    return m


def warchief_harness():
    """A bare, scarred chest in a harness of studded hide straps, a wide iron belt with a skull
    plate, big spiked iron pauldrons, and a torn red banner cape with a white axe mark."""
    m = Mesh()
    m += torso_band(HIP_Z + 1.4, HIP_Z + 5.0, 2.2, WAR_HIDE_DARK)
    m += box(front(HIP_Z + 3.2, 3.8), (7.0, 1.6, 4.8), WAR_IRON_MID)
    m += sphere(front(HIP_Z + 3.2, 4.8), (2.4, 1.0, 2.6), 5, 3, WAR_BONE)
    # Two crossing hide straps over the chest, with iron studs, and a heavy chest plate piece.
    for side in (-1, 1):
        pts = [(side * 9.0, front(SHOULDER_Z - 1.0, 1.8, side * 9.0)[1], SHOULDER_Z - 1.0),
               (0, front(40.0, 2.2)[1], 40.0), (-side * 9.0, front(HIP_Z + 5.0, 1.8)[1], HIP_Z + 5.0)]
        m += tube(pts, [1.5, 1.5, 1.5], 4, WAR_HIDE)
        for t in (0.15, 0.4, 0.7):
            x = side * 9.0 * (1 - 2 * t) * (1 if False else 1)
            z = SHOULDER_Z - 1.0 + (HIP_Z + 5.0 - SHOULDER_Z + 1.0) * t
            m += sphere((x, front(z, 2.6)[1] + 0.2, z), (0.9, 0.9, 0.9), 4, 2, WAR_IRON_LIGHT)
    m += box(front(44.0, 2.4), (12.0, 1.8, 6.0), WAR_IRON, top_scale=(0.9, 1.0))
    for x in (-4.0, 0.0, 4.0):
        m += sphere((x, front(44.0, 3.4)[1], 44.0), (0.9, 0.9, 0.9), 4, 2, WAR_IRON_LIGHT)
    for side in (-1, 1):
        m += pauldron(side, WAR_IRON_MID, 1.5, WAR_IRON, layers=3)
        x = side * (SHOULDER_X + 2.0)
        for dx, dz, ln in ((0.0, 5.0, 8.0), (3.0 * side, 3.0, 6.0), (-2.0 * side, 3.0, 5.0)):
            m += cone((x + dx, 0.4, SHOULDER_Z + dz), (x + dx + side * 1.5, 0.4, SHOULDER_Z + dz + ln), 2.0, 4, WAR_IRON_LIGHT)
    m += column([(SHOULDER_Z + 1.5, 10.2, 7.4, 0, 0), (SHOULDER_Z + 3.4, 8.2, 6.0, 0, 0)], 10, WAR_HIDE_DARK)
    # The banner cape: torn red cloth with an axe mark in white.
    m += cape(WAR_RED, top=SHOULDER_Z, bottom=9.0, spread=1.0, rows=6, cols=8, back=1.1, seed=5)
    m += cape(WAR_RED_DARK, top=SHOULDER_Z - 4.0, bottom=14.0, spread=0.8, rows=5, cols=6, back=0.9, seed=2).move(0, -1.2, 0)
    m += box((0, -13.6, 34.0), (1.6, 1.0, 14.0), WAR_BONE)
    m += slab([(-5.5, 40.0), (0, 43.0), (5.5, 40.0), (3.0, 31.0), (-3.0, 31.0)], 1.0, WAR_BONE, axis="y", center=(0, -13.6, 0))
    return m


def warchief_gauntlets():
    m = arm_sleeve(WAR_HIDE, (6.4, 5.8))
    m += cuff(-4.6, 6.4, WAR_HIDE_DARK, 1.8, 0.4)
    m += forearm(WAR_IRON, (6.2, 5.8), z=(-10.0, -17.4))
    for z in (-12.2, -14.6):
        m += cuff(z, 6.1, WAR_IRON_MID, 1.0, 0.5)
    for k in range(5):
        a = math.radians(k * 72)
        m += cone((6.2 * math.sin(a), 5.8 * math.cos(a), -11.0), (7.4 * math.sin(a), 6.8 * math.cos(a), -11.0 - 3.0), 1.4, 3,
                  WAR_IRON_LIGHT)
    m += fist(WAR_IRON, 1.8)
    for x in (-3.2, 0.0, 3.2):
        m += cone((x, 5.2, FIST_Z + 0.6), (x, 8.6, FIST_Z + 1.0), 1.3, 4, WAR_IRON_LIGHT)
    return m


def warchief_greaves(frame):
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 7.4, 6.4, WAR_HIDE)
        thigh += thigh_tube(side, 7.8, 6.8, WAR_IRON, z0=HIP_Z - 3.0, z1=HIP_Z - 9.0)
        knee = sphere((x, 3.8, KNEE_Z + 0.5), (5.2, 3.8, 4.4), 6, 3, WAR_IRON_MID)
        knee += cone((x, 6.0, KNEE_Z + 0.6), (x, 11.0, KNEE_Z + 1.6), 2.2, 4, WAR_IRON_LIGHT)
        shin = shin_tube(side, 6.3, 5.3, WAR_IRON) + knee
        shin += box((x, 4.4, KNEE_Z - 5.0), (6.6, 2.2, 8.0), WAR_IRON_MID, top_scale=(0.8, 1.0))
        foot = boot_mesh(WAR_HIDE_DARK, (10.0, 13.4, 7.0), toe=WAR_IRON)
        foot += cone((0, 8.2, -1.0), (0, 12.6, -0.4), 1.8, 4, WAR_IRON_LIGHT)
        return thigh, shin, foot
    hips = H.pelvis(WAR_HIDE_DARK, 1.8)
    hips += tatter(0, 8.8, HIP_Z - 2.0, 14.0, 7.0, WAR_RED, seed=2, thick=1.0)
    hips += tatter(-8.0, -8.0, HIP_Z + 1.0, 13.0, 7.0, WAR_RED_DARK, seed=1, thick=0.9)
    hips += tatter(8.0, -8.0, HIP_Z + 1.0, 12.0, 7.0, WAR_RED_DARK, seed=3, thick=0.9)
    return legs_piece(frame, per_leg, hips)


# =====================================================================
# Mogrash, the Mountain Troll
# =====================================================================

def mountain_crown():
    """A crown of rough stone slabs standing up round the brow like teeth, with green crystals
    growing out of it and moss between."""
    m = Mesh()
    m += head_band(5.0, 8.4, 2.4, STONE_DARK)
    for k in range(9):
        a = 360.0 * k / 9 + 10.0
        away = abs(((a + 180) % 360) - 180)
        ln = 7.0 + 8.0 * (away / 180.0) + (2.5 if k % 3 == 0 else 0.0)
        base = at_skull(a, 8.0, 1.6)
        out = (math.sin(math.radians(a)), math.cos(math.radians(a)))
        m += box((base[0], base[1], base[2] + ln / 2), (4.4, 3.2, ln), STONE if k % 2 else STONE_LIGHT, top_scale=(0.55, 0.6)).rot(
            "z", -a * 0.0, about=base).move(out[0] * 0.6, out[1] * 0.6, 0)
    for ang, z, ln in ((-34, 8.6, 11.0), (30, 9.0, 13.0), (150, 8.6, 12.0), (-150, 8.8, 10.0), (0, 9.4, 9.0)):
        b = at_skull(ang, z, 2.4)
        m += glowing(cone(b, (b[0] * 1.1, b[1] * 1.1, b[2] + ln), 2.2, 5, CRYSTAL_GREEN))
        m += glowing(cone((b[0] + 1.2, b[1], b[2]), (b[0] * 1.2 + 1.2, b[1] * 1.1, b[2] + ln * 0.6), 1.5, 5, CRYSTAL_GREEN_DARK))
    m += sphere(at_skull(180, 7.6, 2.4), (5.0, 3.0, 2.8), 5, 3, MOSS_TROLL).jitter(0.5, 3)
    return m


def mountain_slab():
    """A breastplate of a cracked stone slab tied on with root-rope, boulder pauldrons with crystal,
    a belt of vines and a mossy hide over the back."""
    m = Mesh()
    m += box(front(41.0, 2.6), (18.0, 3.6, 16.0), STONE, top_scale=(0.9, 1.0))
    m += box(front(45.0, 3.8), (13.0, 1.4, 7.0), STONE_LIGHT)
    m += box((-3.0, front(40.0, 4.8)[1], 38.0), (2.0, 0.8, 10.0), STONE_DARK).rot("y", 14, about=(-3.0, 0, 38.0))
    for z in (47.0, 36.0):
        m += tube([(-9.0, front(z, 3.0)[1], z), (0, front(z, 4.0)[1], z), (9.0, front(z, 3.0)[1], z)], [1.1, 1.1, 1.1], 4, ROOT)
    m += glowing(cone(front(43.0, 4.6), (0, front(43.0, 4.6)[1] + 3.0, 49.0), 2.0, 5, CRYSTAL_GREEN))
    m += torso_band(HIP_Z + 1.2, HIP_Z + 5.0, 2.2, MOSS_TROLL_DARK)
    for k in range(7):
        a = math.radians(-80 + k * 27)
        m += sphere((11.8 * math.sin(a), front(HIP_Z + 3.0, 3.0)[1] * math.cos(a), HIP_Z + 3.2), (1.6, 1.6, 1.6), 4, 2, MOSS_TROLL)
    for side in (-1, 1):
        x = side * (SHOULDER_X + 1.5)
        m += sphere((x, 0.4, SHOULDER_Z + 2.0), (9.0, 8.0, 6.4), 6, 4, STONE).jitter(0.9, 4 + side)
        m += sphere((x + side * 1.0, 3.0, SHOULDER_Z + 6.0), (5.2, 4.0, 3.6), 5, 3, MOSS_TROLL).jitter(0.5, 2)
        m += glowing(cone((x + side * 2.0, 0.4, SHOULDER_Z + 6.0), (x + side * 4.0, 0.4, SHOULDER_Z + 17.0), 2.4, 5, CRYSTAL_GREEN))
    m += column([(SHOULDER_Z + 1.5, 10.8, 7.8, 0, 0), (SHOULDER_Z + 3.6, 8.4, 6.2, 0, 0)], 10, MOSS_TROLL_DARK)
    m += cape(MOSS_TROLL_DARK, top=SHOULDER_Z, bottom=14.0, spread=0.9, rows=5, cols=7, back=1.1, seed=7)
    m += cape(ROOT, top=SHOULDER_Z - 3.0, bottom=20.0, spread=0.7, rows=4, cols=6, back=0.9, seed=3).move(0, -1.0, 0)
    return m


def mountain_gauntlets():
    m = arm_sleeve(ROOT, (6.6, 6.0))
    m += cuff(-4.8, 6.6, MOSS_TROLL_DARK, 1.8, 0.4)
    m += forearm(STONE_DARK, (6.4, 6.0), z=(-10.0, -17.4))
    for dx, dz in ((-2.4, -12.4), (2.4, -13.6), (0.0, -15.6)):
        m += box((dx, 5.4, dz), (3.4, 1.6, 3.0), STONE_LIGHT)
    m += fist(STONE, 2.2)
    m += box((0, 5.0, FIST_Z + 0.8), (9.6, 2.4, 3.6), STONE_DARK)
    for x in (-3.0, 0.0, 3.0):
        m += cone((x, 5.8, FIST_Z + 0.8), (x, 9.0, FIST_Z + 1.2), 1.4, 4, STONE_LIGHT)
    m += glowing(cone((0, 4.0, -9.0), (0, 8.0, -4.0), 2.0, 5, CRYSTAL_GREEN))
    return m


def mountain_greaves(frame):
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 8.0, 6.8, ROOT)
        thigh += thigh_tube(side, 8.5, 7.3, STONE_DARK, z0=HIP_Z - 3.0, z1=HIP_Z - 9.5)
        knee = sphere((x, 3.8, KNEE_Z + 0.5), (5.8, 4.0, 4.8), 6, 3, STONE).jitter(0.6, 5)
        knee += glowing(cone((x, 6.0, KNEE_Z + 0.6), (x, 10.0, KNEE_Z + 2.6), 1.8, 5, CRYSTAL_GREEN))
        shin = shin_tube(side, 6.8, 5.6, STONE_DARK) + knee
        shin += box((x, 4.6, KNEE_Z - 5.0), (7.0, 2.4, 8.0), STONE, top_scale=(0.8, 1.0))
        foot = boot_mesh(STONE_DARK, (11.0, 14.4, 7.4), toe=STONE)
        foot += box((0, 0.6, 2.6), (10.6, 6.4, 1.6), MOSS_TROLL_DARK)
        return thigh, shin, foot
    hips = H.pelvis(ROOT, 2.2)
    hips += tatter(0, 9.2, HIP_Z - 2.0, 12.0, 8.0, MOSS_TROLL_DARK, seed=2, thick=1.0)
    hips += tatter(-8.0, -8.0, HIP_Z + 1.0, 13.0, 8.0, ROOT, seed=1, thick=0.9)
    hips += tatter(8.0, -8.0, HIP_Z + 1.0, 12.0, 8.0, ROOT, seed=3, thick=0.9)
    return legs_piece(frame, per_leg, hips)


# =====================================================================
# Azrakul, the Demon Forgelord
# =====================================================================

def forgelord_helm():
    """A black iron brow band under two huge swept horns edged with fire, a spiked ridge between
    them, cheek plates and a glowing brow stone."""
    m = Mesh()
    m += head_band(4.8, 8.2, 2.2, FORGE_BLACK)
    m += head_band(4.4, 5.2, 2.7, FORGE_MID)
    for side in (-1, 1):
        b = at_skull(side * 58, 8.0, 1.8)
        m += bone_horn(b, (b[0] + side * 8.0, b[1] - 9.0, b[2] + 17.0), 4.0, FORGE_BLACK, bend=(side * 6.0, -1.0, 2.0))
        m += glowing(bone_horn((b[0] + side * 0.4, b[1] + 0.4, b[2] + 1.0), (b[0] + side * 8.2, b[1] - 8.4, b[2] + 16.6), 1.3,
                               MOLTEN, bend=(side * 6.0, -1.0, 2.0)))
        m += box(at_skull(side * 62, 1.4, 1.6), (1.8, 5.4, 9.4), FORGE_MID).rot("z", -side * 62, about=at_skull(side * 62, 1.4, 1.6))
    for k in range(5):
        base = at_skull(0 if k == 0 else 180, 10.0 - (0 if k == 0 else k * 1.2), 0.6)
        m += cone(base, (base[0], base[1] + (1.0 if k == 0 else -3.2), base[2] + 5.0 + (k % 2)), 1.5, 4, FORGE_MID)
    c = at_skull(0, 7.0, 2.8)
    m += box((c[0], c[1] - 0.2, c[2]), (4.4, 1.4, 4.4), FORGE_BRASS).rot("y", 45, about=c)
    m += glowing(sphere((c[0], c[1] + 0.9, c[2]), (1.6, 0.9, 2.0), 4, 3, MOLTEN_LIGHT))
    return m


def forgelord_plate():
    """Black plate over the chest with cracks of molten orange, a smith's leather apron with a
    brass buckle, vents of fire on the shoulders and chains looped across the front."""
    m = Mesh()
    m += column([(SHOULDER_Z - 2.0, 15.0, 9.0, 0, 0), (SHOULDER_Z - 12.0, 13.4, 8.4, 0, 0), (HIP_Z + 6.0, 12.0, 8.0, 0, 0)], 10,
                FORGE_BLACK).jitter(0.2, 3)
    for z in (47.0, 41.0, 35.0):
        m += torso_band(z, z + 1.4, 1.6, FORGE_MID)
    for k, (x0, x1) in enumerate(((-7.0, -2.0), (1.0, 6.0), (-3.0, 4.0))):
        z = (45.0, 40.0, 34.0)[k]
        m += glowing(box((x0 / 2 + x1 / 2, front(z, 2.6)[1] + 0.3, z), (abs(x1 - x0), 0.7, 0.9), MOLTEN)
                     .rot("y", 12 if k % 2 else -12, about=((x0 + x1) / 2, 0, z)))
    m += torso_band(HIP_Z + 1.4, HIP_Z + 5.0, 2.4, FORGE_LEATHER)
    m += box(front(HIP_Z + 3.2, 3.8), (4.4, 1.4, 4.0), FORGE_BRASS)
    m += strip(0, front(HIP_Z + 2.0, 3.6)[1], HIP_Z + 2.0, HIP_Z - 12.0, 13.0, FORGE_LEATHER, points=3, thick=1.2, seed=2)
    for side in (-1, 1):
        m += pauldron(side, FORGE_BLACK, 1.5, FORGE_MID, layers=3)
        x = side * (SHOULDER_X + 2.0)
        m += glowing(cone((x, 0.4, SHOULDER_Z + 4.0), (x + side * 1.5, 0.4, SHOULDER_Z + 12.0), 2.6, 5, MOLTEN))
        m += glowing(cone((x - side * 1.2, 0.4, SHOULDER_Z + 4.0), (x - side * 1.0, 0.4, SHOULDER_Z + 9.0), 1.8, 5, MOLTEN_LIGHT))
    for z in (42.0, 38.0):
        m += tube([(-12.0, 4.0, z + 3.0), (0, front(z, 3.4)[1], z - 1.5), (12.0, 4.0, z + 3.0)], [0.9, 0.9, 0.9], 4, FORGE_LIGHT)
    m += column([(SHOULDER_Z + 1.5, 10.6, 7.6, 0, 0), (SHOULDER_Z + 3.6, 8.2, 6.0, 0, 0)], 10, FORGE_MID)
    m += cape(SOOT_GREY, top=SHOULDER_Z, bottom=10.0, spread=1.0, rows=6, cols=8, back=1.1, seed=9)
    m += glowing(box((0, -13.2, 38.0), (1.4, 1.0, 22.0), MOLTEN))
    return m


def forgelord_gauntlets():
    m = arm_sleeve(FORGE_LEATHER, (6.4, 5.8))
    m += cuff(-4.6, 6.4, FORGE_BRASS, 1.6, 0.4)
    m += forearm(FORGE_BLACK, (6.2, 5.8), z=(-10.0, -17.4))
    for z in (-12.0, -14.6):
        m += cuff(z, 6.1, FORGE_MID, 1.0, 0.5)
    m += glowing(box((0, 5.8, -13.4), (3.6, 0.8, 1.0), MOLTEN))
    m += fist(FORGE_BLACK, 1.8)
    m += box((0, 4.8, FIST_Z + 0.8), (9.0, 2.2, 3.4), FORGE_MID)
    for x in (-3.0, 0.0, 3.0):
        m += glowing(sphere((x, 5.8, FIST_Z + 0.8), (0.9, 0.9, 0.9), 4, 2, MOLTEN))
    return m


def forgelord_greaves(frame):
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 7.2, 6.2, FORGE_MID)
        thigh += thigh_tube(side, 7.7, 6.7, FORGE_BLACK, z0=HIP_Z - 3.0, z1=HIP_Z - 9.0)
        knee = sphere((x, 3.8, KNEE_Z + 0.5), (5.2, 3.8, 4.4), 6, 3, FORGE_BLACK)
        knee += cone((x, 6.0, KNEE_Z + 0.6), (x, 11.0, KNEE_Z + 1.6), 2.0, 4, FORGE_LIGHT)
        shin = shin_tube(side, 6.2, 5.2, FORGE_BLACK) + knee
        shin += glowing(box((x, 5.5, KNEE_Z - 5.0), (1.2, 0.8, 7.0), MOLTEN))
        foot = boot_mesh(FORGE_BLACK, (10.0, 13.4, 7.0), toe=FORGE_MID)
        foot += cone((0, 8.2, -1.0), (0, 12.8, -0.4), 1.8, 4, FORGE_LIGHT)
        return thigh, shin, foot
    hips = H.pelvis(FORGE_BLACK, 1.8)
    hips += tatter(0, 8.8, HIP_Z - 2.0, 14.0, 6.0, SOOT_GREY, seed=2, thick=1.0)
    hips += tatter(-8.0, -8.0, HIP_Z + 1.0, 14.0, 7.0, FORGE_LEATHER, seed=1, thick=0.9)
    hips += tatter(8.0, -8.0, HIP_Z + 1.0, 12.0, 7.0, FORGE_LEATHER, seed=3, thick=0.9)
    return legs_piece(frame, per_leg, hips)


# =====================================================================
# Vyrathax, the Elder Wyrm
# =====================================================================

def wyrm_crown():
    """A tall golden crown of curved spikes round the brow, a spined ridge back over the skull and
    two long swept horns; a red stone in the brow."""
    m = Mesh()
    m += head_band(5.0, 8.4, 2.2, WYRM_GOLD)
    m += head_band(4.6, 5.4, 2.7, WYRM_GOLD_DARK)
    m += spike_ring(8.0, 1.6, 9, 12.0, WYRM_GOLD, base_color=WYRM_GOLD_DARK, skip_front=0)
    for side in (-1, 1):
        b = at_skull(side * 50, 7.6, 1.8)
        m += bone_horn(b, (b[0] + side * 6.0, b[1] - 12.0, b[2] + 10.0), 3.2, WYRM_BONE, bend=(side * 5.0, -2.0, 2.0))
    for k in range(6):
        t = k / 5.0
        z = SKULL_TOP + 1.6 - abs(t - 0.3) * 3.0
        y = 3.0 - t * 12.0
        m += cone((0, y, z - 0.8), (0, y - 1.2, z + 5.0 + 2.0 * (1 - t)), 1.7, 4, WYRM_RED if k % 2 else WYRM_GOLD_DARK)
    c = at_skull(0, 7.2, 2.8)
    m += box((c[0], c[1] - 0.2, c[2]), (4.4, 1.4, 4.4), WYRM_GOLD).rot("y", 45, about=c)
    m += glowing(sphere((c[0], c[1] + 0.9, c[2]), (1.6, 0.9, 2.0), 4, 3, WYRM_RED))
    return m


def wyrm_scales():
    """Scale mail across the chest and belly in overlapping teal and gold-edged plates, a golden
    collar of spikes, big gold-spiked pauldrons, and a cape cut like a bat's wing."""
    m = Mesh()
    m += column([(SHOULDER_Z - 2.0, 14.6, 8.8, 0, 0), (SHOULDER_Z - 12.0, 13.0, 8.2, 0, 0), (HIP_Z + 6.0, 11.8, 7.8, 0, 0)], 10,
                SCALE_TEAL_DARK)
    m += scale_rows(SHOULDER_Z - 4.0, HIP_Z + 8.0, 7, SCALE_TEAL, SCALE_TEAL_LIGHT, edge=WYRM_GOLD)
    m += torso_band(HIP_Z + 1.4, HIP_Z + 5.0, 2.4, WYRM_GOLD_DARK)
    m += sphere(front(HIP_Z + 3.2, 4.0), (2.6, 1.2, 2.8), 5, 3, WYRM_RED)
    for k in range(9):
        a = math.radians(-150 + k * 37)
        sx, sy = math.sin(a), math.cos(a)
        ln = 8.0 + 3.0 * abs(sx)
        base = (9.4 * sx, 6.4 * sy, SHOULDER_Z + 3.0)
        m += cone(base, (base[0] + sx * 2.6, base[1] + sy * 1.8, base[2] + ln), 1.7, 4, WYRM_GOLD)
    m += column([(SHOULDER_Z + 1.5, 10.8, 7.8, 0, 0), (SHOULDER_Z + 3.4, 8.4, 6.2, 0, 0)], 10, WYRM_GOLD_DARK)
    for side in (-1, 1):
        m += pauldron(side, SCALE_TEAL, 1.5, WYRM_GOLD, layers=3)
        x = side * (SHOULDER_X + 2.0)
        m += bone_horn((x, 0.4, SHOULDER_Z + 5.0), (x + side * 3.0, 0.4, SHOULDER_Z + 18.0), 2.8, WYRM_GOLD, bend=(side * 2.0, 0.0, 0.0))
        m += bone_horn((x + side * 5.0, 0.4, SHOULDER_Z + 3.0), (x + side * 13.0, 0.4, SHOULDER_Z + 8.0), 2.2, WYRM_GOLD_DARK)
    # The wing cape: two big pointed panels out to the sides and down the back.
    m += cape(SCALE_TEAL_DARK, top=SHOULDER_Z, bottom=6.0, spread=1.5, rows=6, cols=9, back=1.2, seed=13)
    m += cape(WYRM_RED, top=SHOULDER_Z - 5.0, bottom=14.0, spread=1.1, rows=5, cols=7, back=0.9, seed=6).move(0, -1.4, 0)
    for sx in (-1, 1):
        m += tube([(sx * 6.0, -11.0, SHOULDER_Z - 2.0), (sx * 18.0, -11.0, 34.0), (sx * 16.0, -11.0, 14.0)], [1.2, 1.2, 1.0], 4,
                  WYRM_GOLD_DARK)
    return m


def wyrm_gauntlets():
    m = arm_sleeve(SCALE_TEAL, (6.4, 5.8))
    m += cuff(-4.6, 6.4, WYRM_GOLD_DARK, 1.8, 0.4)
    m += forearm(SCALE_TEAL_DARK, (6.2, 5.8), z=(-10.0, -17.4))
    for k in range(6):
        a = math.radians(k * 60)
        m += box((6.4 * math.sin(a), 5.9 * math.cos(a), -12.6), (3.2, 1.0, 2.8), SCALE_TEAL_LIGHT if k % 2 else SCALE_TEAL)
    m += bone_horn((0, 4.6, -8.0), (0, 10.8, -4.8), 2.0, WYRM_GOLD)
    m += fist(SCALE_TEAL_DARK, 1.8)
    m += box((0, 4.8, FIST_Z + 0.8), (9.0, 2.2, 3.4), WYRM_GOLD_DARK)
    for x in (-3.0, 0.0, 3.0):
        m += cone((x, 5.6, FIST_Z + 0.8), (x, 9.2, FIST_Z + 1.2), 1.3, 4, WYRM_BONE)
    return m


def wyrm_greaves(frame):
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 7.4, 6.4, SCALE_TEAL)
        thigh += thigh_tube(side, 7.9, 6.9, WYRM_GOLD_DARK, z0=HIP_Z - 3.0, z1=HIP_Z - 8.0)
        knee = sphere((x, 3.8, KNEE_Z + 0.5), (5.4, 3.8, 4.6), 6, 3, WYRM_GOLD)
        knee += bone_horn((x, 6.0, KNEE_Z + 0.6), (x, 12.0, KNEE_Z + 2.4), 2.2, WYRM_BONE)
        shin = shin_tube(side, 6.3, 5.3, SCALE_TEAL_DARK) + knee
        shin += box((x, 4.6, KNEE_Z - 5.0), (6.6, 2.2, 8.0), SCALE_TEAL_LIGHT, top_scale=(0.8, 1.0))
        foot = boot_mesh(SCALE_TEAL_DARK, (10.4, 14.0, 7.0), toe=WYRM_GOLD_DARK)
        for dx in (-2.8, 0.0, 2.8):
            foot += cone((dx, 9.0, -1.0), (dx, 13.6, -0.6), 1.4, 4, WYRM_BONE)
        return thigh, shin, foot
    hips = H.pelvis(SCALE_TEAL_DARK, 1.8)
    hips += tatter(0, 8.8, HIP_Z - 2.0, 13.0, 6.0, WYRM_RED, seed=2, thick=1.0)
    hips += tatter(-8.0, -8.0, HIP_Z + 1.0, 13.0, 7.0, SCALE_TEAL, seed=1, thick=0.9)
    hips += tatter(8.0, -8.0, HIP_Z + 1.0, 12.0, 7.0, SCALE_TEAL, seed=3, thick=0.9)
    return legs_piece(frame, per_leg, hips)


# --- The other bosses: recolors of the race's first boss's pieces ---
# Every new race has 3 bosses; the 2nd and 3rd wear the 1st's shapes in their own colors (palettes below)
# until they get models of their own (docs/todo.md).

def recolor(fn, name, palette):
    """`fn` drawn with this module's color constants swapped for `palette` ({constant name: color}), named `name`."""
    def wrapped(*args, **kw):
        saved = {k: globals()[k] for k in palette}
        globals().update(palette)
        try:
            return fn(*args, **kw)
        finally:
            globals().update(saved)
    wrapped.__name__ = name
    globals()[name] = wrapped
    return wrapped


ORC_PALETTES = {
    "bonecaller": dict(WAR_IRON="#2c2438", WAR_IRON_MID="#4a3a64", WAR_IRON_LIGHT="#8a74b4", WAR_HIDE="#3e3346",
                       WAR_HIDE_DARK="#2a2230", WAR_RED="#9a5cf0", WAR_RED_DARK="#5a2aa0"),
    "siegebreaker": dict(WAR_IRON="#5a6270", WAR_IRON_MID="#8a94a6", WAR_IRON_LIGHT="#c4ccda", WAR_HIDE="#3a4452",
                         WAR_HIDE_DARK="#262e3a", WAR_RED="#2f5a9a", WAR_RED_DARK="#1c3a68"),
}
TROLL_PALETTES = {
    "murkgut": dict(STONE="#6a7a48", STONE_DARK="#46522e", STONE_LIGHT="#9aaa68", CRYSTAL_GREEN="#d0ff5a",
                    CRYSTAL_GREEN_DARK="#8ac43a", MOSS_TROLL="#4a6a28", MOSS_TROLL_DARK="#2e4a1a", ROOT="#4a3a22"),
    "frostgrim": dict(STONE="#a8c4dc", STONE_DARK="#6a88a8", STONE_LIGHT="#e4f2ff", CRYSTAL_GREEN="#8ae4ff",
                      CRYSTAL_GREEN_DARK="#3aaee0", MOSS_TROLL="#bcd8ec", MOSS_TROLL_DARK="#7a9ab8", ROOT="#8aa0b4"),
}
DEMON_PALETTES = {
    "vexara": dict(FORGE_BLACK="#2a2630", FORGE_MID="#4a4458", FORGE_LIGHT="#7a7490", MOLTEN="#b25aff",
                   MOLTEN_LIGHT="#e6baff", FORGE_LEATHER="#3a3048", FORGE_BRASS="#c8c8d8", SOOT_GREY="#16141c"),
    "malphas": dict(FORGE_BLACK="#3a1214", FORGE_MID="#5e1e20", FORGE_LIGHT="#8a3a38", MOLTEN="#ff3a2a",
                    MOLTEN_LIGHT="#ffb070", FORGE_LEATHER="#3a2418", SOOT_GREY="#1c0c0c"),
}
DRAGON_PALETTES = {
    "skarn": dict(SCALE_TEAL="#a8301e", SCALE_TEAL_DARK="#661810", SCALE_TEAL_LIGHT="#e0603a", WYRM_RED="#ffb030"),
    "nyssara": dict(SCALE_TEAL="#8ab8d8", SCALE_TEAL_DARK="#4a7090", SCALE_TEAL_LIGHT="#d0ecff", WYRM_GOLD="#e4ecf4",
                    WYRM_GOLD_DARK="#9ab0c4", WYRM_RED="#5ab0ff"),
}

# new set -> (the set it is a recolor of, its palette, the names of the 4 new pieces)
RECOLORS = {
    "bonecaller": ("warchief", ORC_PALETTES["bonecaller"], ("bonecaller_helm", "bonecaller_harness", "bonecaller_gauntlets", "bonecaller_greaves")),
    "siegebreaker": ("warchief", ORC_PALETTES["siegebreaker"], ("siegebreaker_helm", "siegebreaker_harness", "siegebreaker_gauntlets", "siegebreaker_greaves")),
    "murkgut": ("mountain", TROLL_PALETTES["murkgut"], ("murkgut_crown", "murkgut_slab", "murkgut_gauntlets", "murkgut_greaves")),
    "frostgrim": ("mountain", TROLL_PALETTES["frostgrim"], ("frostgrim_crown", "frostgrim_slab", "frostgrim_gauntlets", "frostgrim_greaves")),
    "vexara": ("forgelord", DEMON_PALETTES["vexara"], ("vexara_helm", "vexara_plate", "vexara_gauntlets", "vexara_greaves")),
    "malphas": ("forgelord", DEMON_PALETTES["malphas"], ("malphas_helm", "malphas_plate", "malphas_gauntlets", "malphas_greaves")),
    "skarn": ("wyrm", DRAGON_PALETTES["skarn"], ("skarn_crown", "skarn_scales", "skarn_gauntlets", "skarn_greaves")),
    "nyssara": ("wyrm", DRAGON_PALETTES["nyssara"], ("nyssara_crown", "nyssara_scales", "nyssara_gauntlets", "nyssara_greaves")),
}


# --- The sets (armor.py merges these) ---

LATE_BOSS_SETS = ["warchief", "mountain", "forgelord", "wyrm"] + list(RECOLORS)

SETS = {
    "warchief": {"helm": ("warchief_helm", warchief_helm), "chest": ("warchief_harness", warchief_harness),
                 "gloves": ("warchief_gauntlets", warchief_gauntlets), "pants": ("warchief_greaves", warchief_greaves)},
    "mountain": {"helm": ("mountain_crown", mountain_crown), "chest": ("mountain_slab", mountain_slab),
                 "gloves": ("mountain_gauntlets", mountain_gauntlets), "pants": ("mountain_greaves", mountain_greaves)},
    "forgelord": {"helm": ("forgelord_helm", forgelord_helm), "chest": ("forgelord_plate", forgelord_plate),
                  "gloves": ("forgelord_gauntlets", forgelord_gauntlets), "pants": ("forgelord_greaves", forgelord_greaves)},
    "wyrm": {"helm": ("wyrm_crown", wyrm_crown), "chest": ("wyrm_scales", wyrm_scales),
             "gloves": ("wyrm_gauntlets", wyrm_gauntlets), "pants": ("wyrm_greaves", wyrm_greaves)},
}

for _new, (_base, _palette, _names) in RECOLORS.items():
    SETS[_new] = {}
    for _slot, _new_name in zip(("helm", "chest", "gloves", "pants"), _names):
        _old_folder, _old_fn = SETS[_base][_slot]
        SETS[_new][_slot] = (_new_name, recolor(_old_fn, _new_name, _palette))

DYES = {}
