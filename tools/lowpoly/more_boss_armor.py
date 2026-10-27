"""The armor of the other two bosses of each dungeon from level 11 to 30 (docs/design/bosses.md): eight sets of
four pieces on the humans' sprite contract, each with a shape of its own (the first bosses' are in
late_boss_armor.py).

  bonecaller_*    Grasha, the Orc shaman: a bone skull mask with antlers, a bare chest in a cage of ribs and a
                  feathered violet mantle, bone bracers with little skulls, fur leg wraps hung with bones
  siegebreaker_*  Dukar Ironjaw, the Orc Siege Breaker: a closed steel helm with an iron jaw and a ram's horns,
                  a riveted steel breastplate with a blue tabard and a plate on the back, ram gauntlets
  murkgut_*       Murkgut, the Bog Troll: a crown of reeds and a snail shell, a slab of peat with moss and bog
                  lilies, a barrel belt hung with a fish skeleton, mud-caked fists and root wraps
  frostgrim_*     Frostgrim, the Ice Troll: a crown of ice shards, glacier plates with icicles under a white fur
                  mantle, frozen fists, icicle kilts
  vexara_*        Vexara, the Demon witch: black crescent horns with an ember between, a ribbed corset and a
                  ragged robe with a violet sigil, long clawed gloves, a long torn hem
  malphas_*       Malphas, the Pit Warden: a spiked executioner's visor with chains, crimson plate with a ring
                  of keys and a chain belt, chained gauntlets, plate greaves with hanging chains
  skarn_*         Skarn, the Ember Drake: a red drake crown with swept-back horns, red scale mail edged in gold,
                  clawed gauntlets, red scaled greaves
  nyssara_*       Nyssara, the Frost Wyrm: long swept horns with ice shards, white scale mail with frost trim
                  and a pale wing cape, ice-claw gauntlets, white scaled greaves

armor.py merges SETS from here.
"""
import math

from late_boss_armor import *  # noqa: F401,F403 (the helpers, the shapes and the colors)
from late_boss_armor import scale_rows, spike_ring

# --- Palettes ---
BLACK = "#0b0a0c"
BONE_W = "#e3d6b8"
BONE_W_DARK = "#b9ab8c"
SHAMAN_VIOLET = "#7a3ec8"
SHAMAN_VIOLET_DARK = "#4a2a80"
SHAMAN_FUR = "#5a4632"
SHAMAN_FUR_DARK = "#3a2c20"
FEATHER = "#2a2a3a"
STEEL = "#5a6270"
STEEL_MID = "#8a94a6"
STEEL_LIGHT = "#c4ccda"
STEEL_DARK = "#2c323c"
SIEGE_BLUE = "#2f5a9a"
SIEGE_BLUE_DARK = "#1c3a68"
BOG = "#5a5a34"
BOG_DARK = "#3a3a22"
BOG_LIGHT = "#8a8a52"
REED = "#9aa85a"
LILY = "#e8a8c8"
SHELL = "#b8905a"
ICE = "#a8d8f0"
ICE_DARK = "#5a98c0"
ICE_LIGHT = "#e4f6ff"
FROST_FUR = "#e8eef4"
FROST_FUR_DARK = "#aab8c8"
ASH = "#2a2630"
ASH_MID = "#4a4458"
ASH_LIGHT = "#7a7490"
FLAME_V = "#b25aff"
FLAME_V_LIGHT = "#e6baff"
HORN_BLACK = "#1a1418"
CRIMSON = "#7a1c1e"
CRIMSON_DARK = "#4a1012"
CRIMSON_LIGHT = "#b03a30"
CHAIN = "#8a8a90"
BRASS = "#c8982e"
DRAKE_RED = "#a8301e"
DRAKE_RED_DARK = "#661810"
DRAKE_RED_LIGHT = "#e0603a"
DRAKE_GOLD = "#e0b440"
FROST_SCALE = "#8ab8d8"
FROST_SCALE_DARK = "#4a7090"
FROST_SCALE_LIGHT = "#d0ecff"
FROST_HORN = "#e4ecf4"
EMBER_GLOW = "#ffb030"


def _horn(side, ang, dz, length, r, color, sweep=3.0, back=-2.0, n=5):
    b = at_skull(side * ang, dz, 1.6)
    pts = [b, (b[0] + side * sweep * 0.8, b[1] + back * 0.5, b[2] + length * 0.4),
           (b[0] + side * sweep * 1.8, b[1] + back * 1.5, b[2] + length * 0.8),
           (b[0] + side * sweep * 1.4, b[1] + back * 2.8, b[2] + length)]
    return tube(pts, [r, r * 0.8, r * 0.5, 0.0], n, color)


def _icicles(z, pad_x, pad_y, count, length, color, front_only=True):
    m = Mesh()
    for k in range(count):
        a = math.radians(-80 + 160 * k / max(1, count - 1))
        x, y = pad_x * math.sin(a), pad_y * math.cos(a)
        m += cone((x, y, z), (x, y + 0.4, z - length * (0.7 + 0.3 * ((k * 7) % 3) / 2)), 1.3, 3, color)
    return m


# =====================================================================
# Grasha, the Bonecaller
# =====================================================================

def bonecaller_helm():
    """A skull mask over the brow with dark sockets, two antlers of bone, a fringe of teeth."""
    m = Mesh()
    m += head_band(2.0, 9.0, 2.2, BONE_W)
    m += sphere(at_skull(0, 5.5, 2.2), (6.6, 2.4, 5.6), 6, 4, BONE_W)
    for side in (-1, 1):
        m += box(at_skull(side * 24, 4.4, 3.6), (3.2, 1.0, 3.2), BLACK)
        for dz in (0.0, 1.2, 2.4):
            b = at_skull(side * 80, 8.0 + dz * 2, 1.6)
            m += bone_horn(b, (b[0] + side * 10.0, b[1] - 1.0, b[2] + 6.0 + dz * 3), 1.6, BONE_W, bend=(side * 2.0, 0.0, 2.0))
    for k in range(-3, 4):
        m += box(at_skull(k * 14, 0.8, 2.8), (1.2, 1.0, 2.2), BONE_W)
    m += tube([at_skull(180, 6.0, 1.8), (3.0, -12.0, SKULL_TOP - 3), (6.0, -14.0, SKULL_TOP - 9)], [2.6, 2.0, 0.0], 4, SHAMAN_VIOLET)
    return m


def bonecaller_harness():
    """A bare chest in a cage of ribs, a skull on the belt, a feathered violet mantle round the shoulders."""
    m = Mesh()
    for k in range(4):
        m += rib_arc(36.0 + k * 3.4, 1.4, 1.0, BONE_W, span=62)
    m += box(front(43.0, 1.2), (1.6, 1.2, 14.0), BONE_W_DARK)
    m += torso_band(HIP_Z + 1.4, HIP_Z + 4.4, 2.0, SHAMAN_FUR_DARK)
    m += sphere(front(HIP_Z + 3.0, 3.8), (3.2, 2.4, 3.2), 6, 4, BONE_W)
    for side in (-1, 1):
        m += box(front(HIP_Z + 3.4, 5.0, side * 1.4), (0.8, 0.8, 1.4), BLACK)
        x = side * (SHOULDER_X + 1.6)
        m += sphere((x, 0.4, SHOULDER_Z + 2.0), (6.6, 6.0, 4.4), 6, 3, SHAMAN_FUR)
        for k in range(5):
            m += cone((x + side * (k - 1) * 1.4, 0.6, SHOULDER_Z + 4.0), (x + side * (3 + k * 2.4), 0.6, SHOULDER_Z + 12.0 - k * 1.0), 1.6, 3,
                      FEATHER if k % 2 else SHAMAN_VIOLET)
    m += column([(SHOULDER_Z + 1.5, 10.2, 7.4, 0, 0), (SHOULDER_Z + 3.0, 8.4, 6.0, 0, 0)], 10, SHAMAN_FUR)
    m += cape(SHAMAN_VIOLET, top=SHOULDER_Z, bottom=14.0, spread=0.9, rows=6, cols=7, back=1.1, seed=11)
    m += cape(SHAMAN_VIOLET_DARK, top=SHOULDER_Z - 3.0, bottom=20.0, spread=0.7, rows=4, cols=6, back=0.9, seed=4).move(0, -1.0, 0)
    return m


def bonecaller_gauntlets():
    m = arm_sleeve(SHAMAN_FUR_DARK, (6.0, 5.4))
    m += forearm(BONE_W_DARK, (5.6, 5.2), z=(-10.0, -17.4))
    for z in (-11.6, -14.2):
        m += cuff(z, 5.8, BONE_W, 1.2, 0.5)
    m += sphere((0, 5.4, -12.0), (2.2, 1.4, 2.4), 5, 3, BONE_W)
    m += fist(SHAMAN_FUR, 1.0)
    for x in (-2.4, 0.0, 2.4):
        m += cone((x, 4.8, FIST_Z - 0.4), (x, 8.0, FIST_Z - 1.4), 1.1, 3, BONE_W)
    return m


def bonecaller_greaves(frame):
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 7.2, 6.0, SHAMAN_FUR)
        shin = shin_tube(side, 6.0, 4.9, SHAMAN_FUR_DARK)
        for z in (KNEE_Z + 1.0, KNEE_Z - 3.0, KNEE_Z - 7.0):
            shin += cuff(z, 5.8, BONE_W_DARK, 1.0, 0.4)
        shin += cone((x + side * 5.0, 1.0, KNEE_Z + 1.0), (x + side * 6.0, 1.0, KNEE_Z - 6.0), 1.0, 3, BONE_W)
        foot = boot_mesh(SHAMAN_FUR_DARK, (9.4, 12.0, 6.4), toe=BONE_W_DARK)
        return thigh, shin, foot
    hips = H.pelvis(SHAMAN_FUR_DARK, 1.6)
    for dx in (-8.0, -4.0, 0.0, 4.0, 8.0):
        hips += cone((dx, 8.6, HIP_Z - 2), (dx, 9.4, HIP_Z - 12), 1.6, 3, BONE_W)
    hips += tatter(0, 9.2, HIP_Z - 1.0, 13.0, 8.0, SHAMAN_VIOLET, seed=2)
    return legs_piece(frame, per_leg, hips)


# =====================================================================
# Dukar Ironjaw, the Siege Breaker
# =====================================================================

def siegebreaker_helm():
    """A closed steel helm: a visor slit, an iron jaw plate across the chin, two ram's horns curling round."""
    m = Mesh()
    m += head_band(-6.0, 9.5, 2.4, STEEL)
    m += head_band(-0.5, 1.5, 3.0, STEEL_MID)
    m += box(at_skull(0, 3.0, 3.0), (10.0, 1.2, 1.6), BLACK)
    m += box(at_skull(0, -3.0, 3.2), (2.0, 1.2, 8.0), STEEL_MID)
    m += box(at_skull(0, -8.0, 2.6), (9.0, 2.6, 3.6), STEEL_MID, top_scale=(1.0, 0.8))
    for k in range(-2, 3):
        m += sphere(at_skull(k * 22, -8.4, 3.8), 0.9, 4, 2, STEEL_LIGHT)
    for side in (-1, 1):
        b = at_skull(side * 86, 4.0, 1.8)
        pts = [b, (b[0] + side * 5.0, b[1] + 1.0, b[2] + 1.5), (b[0] + side * 7.0, b[1] + 4.0, b[2] - 2.0),
               (b[0] + side * 4.0, b[1] + 6.0, b[2] - 5.0)]
        m += tube(pts, [3.2, 2.8, 2.0, 0.6], 5, STEEL_LIGHT)
    m += tube([at_skull(0, 8.0, 2.8), (0, -1.0, SKULL_TOP + 3.0), at_skull(180, 6.0, 2.8)], [1.4, 1.8, 1.4], 4, SIEGE_BLUE)
    return m


def siegebreaker_harness():
    m = Mesh()
    m += torso(STEEL, pad=1.6)
    for k in range(3):
        m += torso_band(HIP_Z + 3.0 + k * 3.8, HIP_Z + 5.6 + k * 3.8, 2.0, STEEL_MID if k % 2 else STEEL_DARK)
    m += box(front(45.0, 1.0), (19.0, 2.8, 9.0), STEEL_MID, top_scale=(0.9, 0.6))
    for x in (-7.0, -3.5, 0.0, 3.5, 7.0):
        m += sphere((x, front(45.0, 2.6)[1], 47.0), 0.9, 4, 2, STEEL_LIGHT)
    m += torso_band(HIP_Z + 1.0, HIP_Z + 3.6, 2.5, STEEL_DARK)
    m += box(front(HIP_Z - 1.5, 2.2), (8.0, 1.0, 13.0), SIEGE_BLUE)
    m += box(front(HIP_Z - 1.5, 2.6), (1.4, 0.8, 11.0), STEEL_LIGHT)
    for side in (-1, 1):
        m += pauldron(side, STEEL, 1.5, STEEL_MID, layers=3)
        m += box((side * (SHOULDER_X + 5.0), 0.4, SHOULDER_Z + 3.0), (2.4, 9.0, 8.0), STEEL_LIGHT)
    # A big steel plate strapped over the back, like a siege shield.
    m += box((0, -9.8, 40.0), (20.0, 2.4, 20.0), STEEL_MID, top_scale=(0.9, 0.9))
    m += box((0, -11.2, 40.0), (3.0, 1.0, 17.0), SIEGE_BLUE)
    m += cape(SIEGE_BLUE_DARK, top=SHOULDER_Z - 6.0, bottom=14.0, spread=0.6, rows=4, cols=5, back=1.4, seed=9)
    return m


def siegebreaker_gauntlets():
    m = arm_sleeve(STEEL_DARK, (6.4, 5.6))
    m += box((0, 1.8, -10.0), (10.0, 8.0, 6.0), STEEL_MID, top_scale=(0.9, 0.9))
    m += forearm(STEEL, (6.0, 5.6), z=(-10.0, -17.4))
    m += cuff(-17.0, 5.4, STEEL_MID, 2.4, 0.8)
    m += fist(STEEL_MID, 2.0)
    m += box((0, 5.2, FIST_Z + 0.6), (9.0, 3.0, 5.0), STEEL_LIGHT)
    return m


def siegebreaker_greaves(frame):
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 7.4, 6.2, STEEL) + thigh_tube(side, 7.9, 6.7, STEEL_MID, z0=HIP_Z - 3, z1=HIP_Z - 9)
        knee = box((x, 4.0, KNEE_Z + 0.5), (8.0, 3.6, 6.0), STEEL_LIGHT, top_scale=(0.9, 0.9))
        shin = shin_tube(side, 6.2, 5.0, STEEL_DARK) + knee
        shin += box((x, 4.2, KNEE_Z - 5), (7.0, 2.2, 8.0), STEEL_MID, top_scale=(0.85, 1.0))
        foot = boot_mesh(STEEL, (9.4, 12.6, 6.6), toe=STEEL_LIGHT)
        return thigh, shin, foot
    hips = H.pelvis(STEEL_DARK, 1.6)
    for side in (-1, 0, 1):
        hips += box((side * 8.0, 6.8 if side == 0 else 4.9, HIP_Z - 1.5), (7.6, 2.2, 9.0), SIEGE_BLUE if side == 0 else STEEL_MID).rot(
            "x", 8, about=(0, 4, HIP_Z + 2))
    return legs_piece(frame, per_leg, hips)


# =====================================================================
# Murkgut, the Bog Troll
# =====================================================================

def murkgut_crown():
    """A crown of cattail reeds standing up round a snail shell, with mud caked on and a bog lily."""
    m = Mesh()
    m += head_band(5.0, 8.4, 2.4, BOG_DARK)
    for k in range(10):
        a = 360.0 * k / 10 + 6.0
        base = at_skull(a, 8.0, 1.8)
        away = abs(((a + 180) % 360) - 180)
        ln = 8.0 + 6.0 * (away / 180.0) + (3.0 if k % 3 == 0 else 0.0)
        m += tube([base, (base[0] * 1.04, base[1] * 1.04, base[2] + ln * 0.5), (base[0] * 1.1, base[1] * 1.1, base[2] + ln)],
                  [1.1, 0.9, 0.5], 4, REED)
        if k % 2 == 0:
            m += sphere((base[0] * 1.1, base[1] * 1.1, base[2] + ln - 1.0), (1.4, 1.4, 2.4), 4, 3, BOG)
    m += sphere(at_skull(40, 9.0, 2.4), (4.0, 3.6, 3.2), 6, 4, SHELL)
    m += sphere(at_skull(40, 9.0, 4.6), (2.0, 1.6, 1.8), 5, 3, BOG_LIGHT)
    m += sphere(at_skull(-50, 8.4, 2.4), (3.0, 2.6, 1.8), 5, 3, LILY)
    m += sphere(at_skull(180, 7.0, 2.4), (6.0, 3.4, 3.2), 5, 3, BOG).jitter(0.6, 3)
    return m


def murkgut_slab():
    """A slab of caked peat on the chest, moss hanging off it, a barrel belt with a fish skeleton, lilies on the shoulders."""
    m = Mesh()
    m += box(front(41.0, 2.8), (19.0, 4.2, 17.0), BOG, top_scale=(0.9, 1.0)).jitter(0.7, 8)
    m += box(front(44.0, 4.4), (12.0, 1.6, 7.0), BOG_LIGHT).jitter(0.5, 2)
    for k in range(7):
        x = -8.0 + k * 2.7
        m += cone((x, front(36.0, 3.6)[1], 36.0), (x, front(36.0, 3.6)[1] + 0.4, 26.0 - (k % 3) * 2.0), 1.6, 3, MOSS_TROLL)
    m += torso_band(HIP_Z + 1.2, HIP_Z + 5.4, 2.4, ROOT)
    m += box(front(HIP_Z + 3.0, 4.2), (8.0, 1.4, 5.0), BOG_DARK)
    m += box(front(HIP_Z + 3.0, 5.2), (0.8, 0.8, 8.0), BONE_W)
    for k in range(4):
        m += box(front(HIP_Z + 3.0, 5.2, 0), (6.0 - k * 1.2, 0.6, 0.8), BONE_W).move(0, 0.2, 1.8 - k * 2.0)
    for side in (-1, 1):
        x = side * (SHOULDER_X + 1.5)
        m += sphere((x, 0.4, SHOULDER_Z + 2.0), (8.0, 7.0, 5.6), 6, 4, BOG).jitter(0.8, 4 + side)
        m += sphere((x + side * 1.0, 3.0, SHOULDER_Z + 5.6), (4.4, 3.6, 3.0), 5, 3, MOSS_TROLL)
        m += sphere((x + side * 2.0, 4.6, SHOULDER_Z + 7.4), (2.4, 2.0, 1.2), 5, 3, LILY)
    m += column([(SHOULDER_Z + 1.5, 10.8, 7.8, 0, 0), (SHOULDER_Z + 3.6, 8.4, 6.2, 0, 0)], 10, BOG_DARK)
    m += cape(BOG_DARK, top=SHOULDER_Z, bottom=12.0, spread=0.9, rows=5, cols=7, back=1.1, seed=13)
    return m


def murkgut_gauntlets():
    m = arm_sleeve(ROOT, (6.6, 6.0))
    m += forearm(BOG, (6.4, 6.0), z=(-10.0, -17.4))
    for k in range(4):
        m += tube([(-5.0, 2.0, -6.0 - k * 3.0), (0, 6.2, -6.0 - k * 3.0), (5.0, 2.0, -6.0 - k * 3.0)], [0.9, 0.9, 0.9], 4, ROOT)
    m += fist(BOG, 2.4)
    m += sphere((0, 3.6, FIST_Z + 1.0), (3.6, 2.6, 2.4), 5, 3, BOG_LIGHT).jitter(0.5, 2)
    for x in (-3.0, 3.0):
        m += cone((x, 5.0, FIST_Z + 1.0), (x, 8.0, FIST_Z + 1.4), 1.3, 4, BONE_W_DARK)
    return m


def murkgut_greaves(frame):
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 8.0, 6.8, BOG)
        shin = shin_tube(side, 6.8, 5.6, BOG_DARK)
        for z in (KNEE_Z + 2.0, KNEE_Z - 2.0, KNEE_Z - 6.0):
            shin += tube([(x - 6.0, 2.0, z), (x, 6.6, z), (x + 6.0, 2.0, z)], [0.9] * 3, 4, ROOT)
        foot = boot_mesh(BOG_DARK, (11.0, 14.0, 7.4), toe=BOG)
        foot += box((0, 0.6, 2.6), (10.6, 6.4, 1.6), MOSS_TROLL_DARK)
        return thigh, shin, foot
    hips = H.pelvis(ROOT, 2.2)
    hips += tatter(0, 9.2, HIP_Z - 2.0, 12.0, 8.0, MOSS_TROLL, seed=2, thick=1.0)
    hips += tatter(-8.0, -8.0, HIP_Z + 1.0, 14.0, 8.0, BOG_DARK, seed=1, thick=0.9)
    hips += tatter(8.0, -8.0, HIP_Z + 1.0, 13.0, 8.0, BOG_DARK, seed=3, thick=0.9)
    return legs_piece(frame, per_leg, hips)


# =====================================================================
# Frostgrim, the Ice Troll
# =====================================================================

def frostgrim_crown():
    """A crown of jagged ice shards, tallest at the back, with a rim of frost."""
    m = Mesh()
    m += head_band(5.0, 8.4, 2.4, ICE_DARK)
    for k in range(9):
        a = 360.0 * k / 9 + 10.0
        base = at_skull(a, 8.0, 1.6)
        away = abs(((a + 180) % 360) - 180)
        ln = 8.0 + 9.0 * (away / 180.0) + (3.0 if k % 3 == 0 else 0.0)
        m += glowing(cone(base, (base[0] * 1.08, base[1] * 1.08, base[2] + ln), 2.4, 4, ICE if k % 2 else ICE_LIGHT))
    for ang, ln in ((-34, 11.0), (30, 13.0), (150, 12.0), (-150, 10.0)):
        b = at_skull(ang, 8.6, 2.4)
        m += glowing(cone(b, (b[0] * 1.2, b[1] * 1.2, b[2] + ln), 1.6, 4, ICE_DARK))
    m += sphere(at_skull(180, 7.6, 2.4), (6.0, 3.2, 3.0), 5, 3, FROST_FUR).jitter(0.5, 3)
    return m


def frostgrim_slab():
    """Plates of glacier ice over the chest and shoulders, icicles hanging from them, a white fur mantle."""
    m = Mesh()
    m += box(front(42.0, 2.6), (18.0, 3.6, 16.0), ICE_DARK, top_scale=(0.9, 1.0))
    m += box(front(45.0, 3.8), (13.0, 1.4, 8.0), ICE)
    m += box((-3.0, front(40.0, 4.8)[1], 38.0), (1.6, 0.8, 11.0), ICE_LIGHT).rot("y", 14, about=(-3.0, 0, 38.0))
    m += _icicles(35.0, 10.0, front(35.0, 3.6)[1], 7, 8.0, ICE_LIGHT)
    m += torso_band(HIP_Z + 1.2, HIP_Z + 5.0, 2.2, FROST_FUR_DARK)
    for side in (-1, 1):
        x = side * (SHOULDER_X + 1.5)
        m += sphere((x, 0.4, SHOULDER_Z + 2.0), (9.0, 8.0, 6.4), 6, 4, ICE_DARK).jitter(0.9, 4 + side)
        for k in range(3):
            m += glowing(cone((x + side * (k - 1) * 3.0, 0.4, SHOULDER_Z + 6.0), (x + side * (k * 2.0), 0.4, SHOULDER_Z + 14.0 + k * 2.0), 2.2, 4, ICE))
    m += column([(SHOULDER_Z + 1.5, 11.6, 8.4, 0, 0), (SHOULDER_Z + 4.0, 8.4, 6.2, 0, 0)], 10, FROST_FUR)
    m += cape(FROST_FUR, top=SHOULDER_Z, bottom=14.0, spread=0.95, rows=5, cols=7, back=1.2, seed=17)
    m += cape(FROST_FUR_DARK, top=SHOULDER_Z - 3.0, bottom=20.0, spread=0.7, rows=4, cols=6, back=0.9, seed=3).move(0, -1.0, 0)
    return m


def frostgrim_gauntlets():
    m = arm_sleeve(FROST_FUR_DARK, (6.6, 6.0))
    m += cuff(-4.8, 6.6, FROST_FUR, 1.8, 0.4)
    m += forearm(ICE_DARK, (6.4, 6.0), z=(-10.0, -17.4))
    for dx, dz in ((-2.4, -12.4), (2.4, -13.6), (0.0, -15.6)):
        m += glowing(cone((dx, 5.2, dz), (dx, 8.0, dz + 1.0), 1.6, 4, ICE_LIGHT))
    m += fist(ICE, 2.2)
    m += box((0, 5.0, FIST_Z + 0.8), (9.6, 2.4, 3.6), ICE_DARK)
    for x in (-3.0, 0.0, 3.0):
        m += glowing(cone((x, 5.8, FIST_Z + 0.8), (x, 9.0, FIST_Z + 1.2), 1.4, 4, ICE_LIGHT))
    return m


def frostgrim_greaves(frame):
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 8.0, 6.8, FROST_FUR_DARK)
        thigh += thigh_tube(side, 8.5, 7.3, FROST_FUR, z0=HIP_Z - 3.0, z1=HIP_Z - 9.5)
        knee = sphere((x, 3.8, KNEE_Z + 0.5), (5.8, 4.0, 4.8), 6, 3, ICE).jitter(0.6, 5)
        knee += glowing(cone((x, 6.0, KNEE_Z + 0.6), (x, 10.0, KNEE_Z + 2.6), 1.8, 4, ICE_LIGHT))
        shin = shin_tube(side, 6.8, 5.6, ICE_DARK) + knee
        shin += _icicles_leg(x, KNEE_Z - 4.0)
        foot = boot_mesh(FROST_FUR_DARK, (11.0, 14.4, 7.4), toe=ICE)
        return thigh, shin, foot
    hips = H.pelvis(FROST_FUR_DARK, 2.2)
    for dx in (-8.0, -4.0, 0.0, 4.0, 8.0):
        hips += cone((dx, 8.8, HIP_Z - 1), (dx, 9.6, HIP_Z - 13), 1.8, 3, ICE_LIGHT if dx % 8 == 0 else ICE)
    return legs_piece(frame, per_leg, hips)


def _icicles_leg(x, z):
    m = Mesh()
    for dx in (-3.0, 0.0, 3.0):
        m += cone((x + dx, 5.0, z + 4.0), (x + dx, 5.6, z - 3.0), 1.3, 3, ICE_LIGHT)
    return m


# =====================================================================
# Vexara, the Ashen Witch
# =====================================================================

def vexara_helm():
    """A circlet of black iron with two crescent horns curving up and in, and an ember between them."""
    m = Mesh()
    m += head_band(5.2, 7.6, 2.2, ASH)
    for side in (-1, 1):
        b = at_skull(side * 58, 6.0, 1.8)
        pts = [b, (b[0] + side * 6.0, b[1] - 1.0, b[2] + 3.0), (b[0] + side * 6.5, b[1] - 2.0, b[2] + 10.0),
               (b[0] + side * 2.5, b[1] - 3.0, b[2] + 15.0)]
        m += tube(pts, [3.0, 2.6, 1.8, 0.0], 5, HORN_BLACK)
    m += sphere(at_skull(0, 11.0, 3.4), 2.4, 5, 3, FLAME_V, glow=True)
    m += sphere(at_skull(0, 11.0, 3.4), 1.2, 4, 3, FLAME_V_LIGHT, glow=True)
    m += box(at_skull(0, 7.6, 2.8), (3.0, 1.0, 3.4), FLAME_V)
    m += tube([at_skull(180, 7.0, 1.8), (0, -13.0, SKULL_TOP - 4), (0, -16.0, SKULL_TOP - 14)], [2.4, 2.0, 0.0], 4, ASH_MID)
    return m


def vexara_plate():
    """A ribbed black corset, a torn ash-grey robe with a violet sigil, spiked shoulder cups, a long ragged train."""
    m = Mesh()
    m += torso(ASH, pad=1.4)
    for k in range(5):
        m += torso_band(HIP_Z + 3.0 + k * 3.0, HIP_Z + 4.2 + k * 3.0, 1.9, ASH_MID)
    m += slab([(-4.0, 38.0), (0, 46.0), (4.0, 38.0), (0, 33.0)], 1.0, FLAME_V, axis="y", center=(0, front(40.0, 2.6)[1] + 0.8, 0), glow=True)
    m += tube([front(52.0, 1.6, -7.0), front(48.0, 2.0, 0.0), front(52.0, 1.6, 7.0)], [0.9] * 3, 4, ASH_LIGHT)
    for side in (-1, 1):
        x = side * (SHOULDER_X + 1.5)
        m += sphere((x, 0.4, SHOULDER_Z + 2.0), (6.6, 6.0, 4.4), 6, 3, ASH_MID)
        for dx, ln in ((0.0, 11.0), (side * 3.0, 8.0), (-side * 2.5, 7.0)):
            m += cone((x + dx, 0.4, SHOULDER_Z + 4.0), (x + dx + side * 1.5, 0.4, SHOULDER_Z + 4.0 + ln), 1.9, 4, HORN_BLACK)
    m += column([(SHOULDER_Z + 1.5, 10.2, 7.4, 0, 0), (SHOULDER_Z + 3.4, 8.2, 6.0, 0, 0)], 10, ASH_MID)
    m += cape(ASH_MID, top=SHOULDER_Z - 1.0, bottom=8.0, spread=1.1, rows=7, cols=8, back=1.2, seed=19)
    m += cape(FLAME_V, top=SHOULDER_Z - 5.0, bottom=14.0, spread=0.6, rows=4, cols=5, back=1.0, seed=6).move(0, -1.2, 0)
    return m


def vexara_gauntlets():
    m = arm_sleeve(ASH_MID, (5.8, 5.0))
    m += cuff(-4.0, 6.0, ASH, 2.0, 0.5)
    m += forearm(ASH, (5.0, 4.4), z=(-9.6, -17.2))
    for z in (-12.0, -14.6):
        m += cuff(z, 4.8, FLAME_V, 0.8, 0.3)
    m += fist(ASH, 0.4)
    for x in (-2.6, -0.8, 0.8, 2.6):
        m += cone((x, 4.4, FIST_Z - 0.4), (x, 9.6, FIST_Z - 2.2), 0.9, 3, HORN_BLACK)
    return m


def vexara_greaves(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 6.4, 5.2, ASH)
        shin = shin_tube(side, 5.2, 4.2, ASH_MID)
        foot = boot_mesh(ASH, (8.2, 11.6, 6.0), toe=ASH_LIGHT)
        foot += cone((0, 8.4, -1.0), (0, 12.6, -0.4), 1.6, 4, HORN_BLACK)
        return thigh, shin, foot
    hips = H.pelvis(ASH, 1.2)
    for k, dx in enumerate((-8.0, -4.0, 0.0, 4.0, 8.0)):
        hips += tatter(dx, 8.6, HIP_Z + 1.0, 18.0 - (k % 2) * 4.0, 5.0, ASH_MID if k % 2 else ASH, seed=k + 1)
    hips += tatter(0, -8.0, HIP_Z + 1.0, 20.0, 12.0, FLAME_V, seed=9, thick=0.8)
    return legs_piece(frame, per_leg, hips)


# =====================================================================
# Malphas, the Pit Warden
# =====================================================================

def malphas_helm():
    """An executioner's visor: crimson plate with a T-shaped slit, two spikes, chains hanging at the sides."""
    m = Mesh()
    m += head_band(-6.0, 10.0, 2.4, CRIMSON)
    m += head_band(-0.5, 1.4, 3.0, CRIMSON_DARK)
    m += box(at_skull(0, 3.4, 3.0), (10.0, 1.2, 1.4), BLACK)
    m += box(at_skull(0, -0.5, 3.0), (1.6, 1.2, 8.0), BLACK)
    for side in (-1, 1):
        b = at_skull(side * 60, 8.0, 1.8)
        m += cone(b, (b[0] + side * 3.0, b[1] - 1.0, b[2] + 10.0), 2.6, 4, CRIMSON_LIGHT)
        c = at_skull(side * 96, 0.0, 2.0)
        m += tube([c, (c[0] + side * 1.0, c[1] + 1.0, c[2] - 5.0), (c[0] + side * 1.4, c[1] + 2.0, c[2] - 11.0)], [0.9] * 3, 4, CHAIN)
    for k in range(5):
        m += sphere(at_skull(-40 + k * 20, 9.8, 2.8), 0.9, 4, 2, BRASS)
    return m


def malphas_plate():
    m = Mesh()
    m += torso(CRIMSON, pad=1.5)
    for k in range(3):
        m += torso_band(HIP_Z + 3.2 + k * 3.4, HIP_Z + 5.8 + k * 3.4, 2.0, CRIMSON_DARK if k % 2 else CRIMSON)
    m += box(front(46.0, 1.0), (18.0, 2.8, 9.0), CRIMSON_LIGHT, top_scale=(0.9, 0.6))
    m += box(front(41.0, 0.9), (12.0, 2.2, 4.2), CRIMSON_DARK, top_scale=(1.2, 1.0))
    # A chain belt, and a ring of keys.
    m += torso_band(HIP_Z + 1.0, HIP_Z + 3.7, 2.6, CHAIN)
    m += tube([front(HIP_Z + 3.0, 3.4, -9.0), front(HIP_Z + 2.0, 4.2, 0.0), front(HIP_Z + 3.0, 3.4, 9.0)], [1.1] * 3, 4, CHAIN)
    m += tube([front(HIP_Z + 2.0, 4.0, 9.0), front(HIP_Z - 3.0, 4.4, 10.0), front(HIP_Z - 9.0, 4.0, 9.4)], [0.9] * 3, 4, CHAIN)
    for k in range(3):
        m += box(front(HIP_Z - 8.0 - k * 1.2, 4.6, 9.4 + (k - 1) * 1.2), (1.4, 0.8, 3.4), BRASS)
    for side in (-1, 1):
        m += pauldron(side, CRIMSON, 1.45, CRIMSON_DARK, layers=3)
        x = side * (SHOULDER_X + 1.0)
        m += cone((x, 0.4, SHOULDER_Z + 6.0), (x + side * 1.5, 0.4, SHOULDER_Z + 14.0), 2.4, 5, CRIMSON_LIGHT)
        m += tube([(x + side * 2.0, 4.0, SHOULDER_Z + 2.0), (x + side * 1.0, 6.0, SHOULDER_Z - 6.0), (x, 5.0, SHOULDER_Z - 14.0)], [0.9] * 3, 4, CHAIN)
    m += cape(CRIMSON_DARK, top=SHOULDER_Z, bottom=14.0, spread=0.8, rows=5, cols=6, back=1.0, seed=21)
    return m


def malphas_gauntlets():
    m = arm_sleeve(CRIMSON_DARK, (6.2, 5.4))
    m += sphere((0, 1.6, -10.0), (4.8, 3.8, 3.6), 6, 3, CRIMSON_LIGHT)
    m += forearm(CRIMSON, (5.8, 5.2))
    m += cuff(-17.0, 5.2, CHAIN, 2.4, 0.7)
    m += tube([(-5.4, 1.0, -9.0), (0.0, 6.0, -12.0), (5.4, 1.0, -9.0)], [0.9] * 3, 4, CHAIN)
    m += fist(CRIMSON_DARK, 1.0)
    for x in (-2.8, 0.0, 2.8):
        m += cone((x, 4.8, FIST_Z + 0.6), (x, 7.8, FIST_Z + 1.0), 1.2, 4, BRASS)
    return m


def malphas_greaves(frame):
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 7.1, 5.8, CRIMSON_DARK) + thigh_tube(side, 7.5, 6.3, CRIMSON, z0=HIP_Z - 3, z1=HIP_Z - 8)
        knee = sphere((x, 3.4, KNEE_Z + 0.5), (4.9, 3.2, 4.0), 6, 3, CRIMSON_LIGHT)
        knee += cone((x, 6.2, KNEE_Z + 0.5), (x, 10.0, KNEE_Z + 1.0), 1.6, 4, BRASS)
        shin = shin_tube(side, 6.0, 4.9, CRIMSON) + knee
        shin += tube([(x - 4.0, 4.0, KNEE_Z - 2.0), (x, 5.8, KNEE_Z - 6.0), (x + 4.0, 4.0, KNEE_Z - 2.0)], [0.9] * 3, 4, CHAIN)
        foot = boot_mesh(CRIMSON_DARK, (9.0, 12.4, 6.4), toe=CRIMSON_LIGHT)
        return thigh, shin, foot
    hips = H.pelvis(CRIMSON_DARK, 1.5)
    for side in (-1, 0, 1):
        hips += box((side * 7.8, 6.6 if side == 0 else 4.7, HIP_Z - 1.5), (7.6, 2.2, 8.4), CRIMSON).rot("x", 8, about=(0, 4, HIP_Z + 2))
    return legs_piece(frame, per_leg, hips)


# =====================================================================
# Skarn, the Ember Drake
# =====================================================================

def skarn_crown():
    """A red drake crown: a gold band, two long horns swept back, a row of fins down the middle."""
    m = Mesh()
    m += head_band(5.0, 8.0, 2.4, DRAKE_GOLD)
    for side in (-1, 1):
        m += _horn(side, 64, 6.0, 15.0, 3.0, DRAKE_RED_DARK, sweep=1.6, back=-4.0)
        m += _horn(side, 46, 8.0, 8.0, 2.0, DRAKE_RED_LIGHT, sweep=1.0, back=-3.0)
    for k in range(6):
        t = k / 5.0
        z = SKULL_TOP + 1.0 - abs(t - 0.3) * 3.0
        m += cone((0, 5.0 - t * 12.0, z), (0, 4.0 - t * 12.0, z + 5.0 + 2.0 * math.sin(t * 3.0)), 1.8, 3, DRAKE_RED if k % 2 else DRAKE_GOLD)
    return m


def skarn_scales():
    """Red scale mail over the chest edged in gold, shoulders with swept spikes, a belt with a flame buckle."""
    m = Mesh()
    m += torso(DRAKE_RED_DARK, pad=1.4)
    m += scale_rows(48.0, 31.0, 6, DRAKE_RED, DRAKE_RED_LIGHT, spread=1.1, pad=1.6, span=72, edge=DRAKE_GOLD)
    m += torso_band(HIP_Z + 1.0, HIP_Z + 3.6, 2.4, DRAKE_GOLD)
    m += sphere(front(HIP_Z + 2.4, 3.2), (2.4, 1.4, 2.6), 5, 3, EMBER_GLOW, glow=True)
    for side in (-1, 1):
        x = side * (SHOULDER_X + 1.0)
        m += pauldron(side, DRAKE_RED, 1.4, DRAKE_GOLD, layers=3)
        for dx, ln in ((0.0, 9.0), (side * 3.0, 7.0), (-side * 2.0, 6.0)):
            m += cone((x + dx, 0.4, SHOULDER_Z + 5.0), (x + dx + side * 2.0, 0.4, SHOULDER_Z + 5.0 + ln), 1.9, 4, DRAKE_RED_LIGHT)
    for k in range(7):
        m += cone((0, -8.6, 32.0 + k * 3.0), (0, -12.0, 34.0 + k * 3.0), 1.5, 3, DRAKE_RED_LIGHT)
    return m



def skarn_gauntlets():
    m = arm_sleeve(DRAKE_RED_DARK, (6.0, 5.2))
    m += forearm(DRAKE_RED, (5.6, 5.0), z=(-10.0, -17.4))
    for k in range(3):
        m += box((0, 4.8, -9.0 - k * 2.8), (5.0, 1.0, 2.4), DRAKE_RED_LIGHT, top_scale=(1.0, 0.6))
    m += cuff(-17.0, 5.0, DRAKE_GOLD, 2.0, 0.6)
    m += fist(DRAKE_RED_DARK, 0.8)
    for x in (-2.8, 0.0, 2.8):
        m += cone((x, 4.6, FIST_Z - 0.6), (x, 8.6, FIST_Z - 2.0), 1.3, 3, BONE_W)
    return m


def skarn_greaves(frame):
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 6.8, 5.4, DRAKE_RED_DARK)
        knee = sphere((x, 3.2, KNEE_Z + 0.5), (4.6, 3.0, 3.8), 6, 3, DRAKE_RED)
        knee += cone((x, 5.6, KNEE_Z + 0.5), (x, 9.6, KNEE_Z + 1.4), 1.6, 4, DRAKE_GOLD)
        shin = shin_tube(side, 5.6, 4.6, DRAKE_RED) + knee
        for k in range(3):
            shin += box((x, 4.0, KNEE_Z - 3.0 - k * 2.4), (5.0, 1.0, 2.2), DRAKE_RED_LIGHT, top_scale=(1.0, 0.6))
        foot = boot_mesh(DRAKE_RED_DARK, (8.8, 12.0, 6.0), toe=DRAKE_GOLD)
        for dx in (-2.6, 0.0, 2.6):
            foot += cone((dx, 8.4, -1.0), (dx, 12.8, -0.4), 1.4, 3, BONE_W)
        return thigh, shin, foot
    hips = H.pelvis(DRAKE_RED_DARK, 1.3)
    for k in range(4):
        hips += box((0, 9.0 - k * 0.3, HIP_Z + 2.0 - k * 2.2), (9.0 - k * 1.2, 1.0, 2.2), DRAKE_RED_LIGHT if k % 2 else DRAKE_RED,
                    top_scale=(1.0, 0.6))
    return legs_piece(frame, per_leg, hips)


# =====================================================================
# Nyssara, the Frost Wyrm
# =====================================================================

def nyssara_crown():
    """A frost crown: long pale horns swept back, with shards of ice growing from the band."""
    m = Mesh()
    m += head_band(5.0, 8.0, 2.4, FROST_SCALE_DARK)
    for side in (-1, 1):
        m += _horn(side, 66, 6.0, 17.0, 2.8, FROST_HORN, sweep=1.8, back=-4.5)
        m += _horn(side, 44, 8.0, 9.0, 1.8, FROST_SCALE_LIGHT, sweep=1.0, back=-3.0)
    for k in range(7):
        a = 360.0 * k / 7 + 20.0
        away = abs(((a + 180) % 360) - 180)
        if away < 50:
            continue
        base = at_skull(a, 8.0, 1.6)
        m += glowing(cone(base, (base[0] * 1.08, base[1] * 1.08, base[2] + 7.0 + 4.0 * (away / 180.0)), 1.8, 4, ICE_LIGHT))
    m += sphere(at_skull(0, 8.4, 3.0), 1.6, 5, 3, ICE, glow=True)
    return m


def nyssara_scales():
    m = Mesh()
    m += torso(FROST_SCALE_DARK, pad=1.4)
    m += scale_rows(48.0, 31.0, 6, FROST_SCALE, FROST_SCALE_LIGHT, spread=1.1, pad=1.6, span=72, edge=ICE_LIGHT)
    m += torso_band(HIP_Z + 1.0, HIP_Z + 3.6, 2.4, FROST_SCALE_DARK)
    m += sphere(front(HIP_Z + 2.4, 3.2), (2.4, 1.4, 2.6), 5, 3, ICE, glow=True)
    for side in (-1, 1):
        x = side * (SHOULDER_X + 1.0)
        m += pauldron(side, FROST_SCALE, 1.4, FROST_SCALE_LIGHT, layers=3)
        for dx, ln in ((0.0, 10.0), (side * 3.0, 8.0), (-side * 2.0, 6.0)):
            m += glowing(cone((x + dx, 0.4, SHOULDER_Z + 5.0), (x + dx + side * 2.0, 0.4, SHOULDER_Z + 5.0 + ln), 1.9, 4, ICE_LIGHT))
    # A pale wing of a cape.
    m += cape(FROST_SCALE_LIGHT, top=SHOULDER_Z, bottom=10.0, spread=1.4, rows=6, cols=9, back=1.2, seed=23)
    m += cape(FROST_SCALE, top=SHOULDER_Z - 3.0, bottom=18.0, spread=0.9, rows=4, cols=6, back=0.9, seed=5).move(0, -1.0, 0)
    return m


def nyssara_gauntlets():
    m = arm_sleeve(FROST_SCALE_DARK, (6.0, 5.2))
    m += forearm(FROST_SCALE, (5.6, 5.0), z=(-10.0, -17.4))
    for k in range(3):
        m += box((0, 4.8, -9.0 - k * 2.8), (5.0, 1.0, 2.4), FROST_SCALE_LIGHT, top_scale=(1.0, 0.6))
    m += cuff(-17.0, 5.0, ICE_LIGHT, 2.0, 0.6)
    m += fist(FROST_SCALE_DARK, 0.8)
    for x in (-2.8, 0.0, 2.8):
        m += glowing(cone((x, 4.6, FIST_Z - 0.6), (x, 9.0, FIST_Z - 2.0), 1.3, 3, ICE_LIGHT))
    return m


def nyssara_greaves(frame):
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 6.8, 5.4, FROST_SCALE_DARK)
        knee = sphere((x, 3.2, KNEE_Z + 0.5), (4.6, 3.0, 3.8), 6, 3, FROST_SCALE)
        knee += glowing(cone((x, 5.6, KNEE_Z + 0.5), (x, 9.6, KNEE_Z + 1.4), 1.6, 4, ICE_LIGHT))
        shin = shin_tube(side, 5.6, 4.6, FROST_SCALE) + knee
        for k in range(3):
            shin += box((x, 4.0, KNEE_Z - 3.0 - k * 2.4), (5.0, 1.0, 2.2), FROST_SCALE_LIGHT, top_scale=(1.0, 0.6))
        foot = boot_mesh(FROST_SCALE_DARK, (8.8, 12.0, 6.0), toe=FROST_SCALE_LIGHT)
        for dx in (-2.6, 0.0, 2.6):
            foot += cone((dx, 8.4, -1.0), (dx, 12.8, -0.4), 1.4, 3, ICE_LIGHT)
        return thigh, shin, foot
    hips = H.pelvis(FROST_SCALE_DARK, 1.3)
    for k in range(4):
        hips += box((0, 9.0 - k * 0.3, HIP_Z + 2.0 - k * 2.2), (9.0 - k * 1.2, 1.0, 2.2), FROST_SCALE_LIGHT if k % 2 else FROST_SCALE,
                    top_scale=(1.0, 0.6))
    return legs_piece(frame, per_leg, hips)


# --- The sets (armor.py merges these) ---

MORE_BOSS_SETS = ["bonecaller", "siegebreaker", "murkgut", "frostgrim", "vexara", "malphas", "skarn", "nyssara"]

SETS = {
    "bonecaller": {"helm": ("bonecaller_helm", bonecaller_helm), "chest": ("bonecaller_harness", bonecaller_harness),
                   "gloves": ("bonecaller_gauntlets", bonecaller_gauntlets), "pants": ("bonecaller_greaves", bonecaller_greaves)},
    "siegebreaker": {"helm": ("siegebreaker_helm", siegebreaker_helm), "chest": ("siegebreaker_harness", siegebreaker_harness),
                     "gloves": ("siegebreaker_gauntlets", siegebreaker_gauntlets), "pants": ("siegebreaker_greaves", siegebreaker_greaves)},
    "murkgut": {"helm": ("murkgut_crown", murkgut_crown), "chest": ("murkgut_slab", murkgut_slab),
                "gloves": ("murkgut_gauntlets", murkgut_gauntlets), "pants": ("murkgut_greaves", murkgut_greaves)},
    "frostgrim": {"helm": ("frostgrim_crown", frostgrim_crown), "chest": ("frostgrim_slab", frostgrim_slab),
                  "gloves": ("frostgrim_gauntlets", frostgrim_gauntlets), "pants": ("frostgrim_greaves", frostgrim_greaves)},
    "vexara": {"helm": ("vexara_helm", vexara_helm), "chest": ("vexara_plate", vexara_plate),
               "gloves": ("vexara_gauntlets", vexara_gauntlets), "pants": ("vexara_greaves", vexara_greaves)},
    "malphas": {"helm": ("malphas_helm", malphas_helm), "chest": ("malphas_plate", malphas_plate),
                "gloves": ("malphas_gauntlets", malphas_gauntlets), "pants": ("malphas_greaves", malphas_greaves)},
    "skarn": {"helm": ("skarn_crown", skarn_crown), "chest": ("skarn_scales", skarn_scales),
              "gloves": ("skarn_gauntlets", skarn_gauntlets), "pants": ("skarn_greaves", skarn_greaves)},
    "nyssara": {"helm": ("nyssara_crown", nyssara_crown), "chest": ("nyssara_scales", nyssara_scales),
                "gloves": ("nyssara_gauntlets", nyssara_gauntlets), "pants": ("nyssara_greaves", nyssara_greaves)},
}

DYES = {}
