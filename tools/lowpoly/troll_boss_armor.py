"""The Deepmoss trolls' armor (art pass 2026-11-07, Ricardo "build all boss models"): five sets of four pieces on
the humans' sprite contract, drawn on the troll body and bigger for a boss (the unit's size). Each boss has its own
silhouette so none reads as another's recolor:

  mossback_*     Mossback: a crown of bark and shelf fungus with a bird's nest, a plate of living bark, fungus
                 pauldrons, a long moss cape, root-wound gauntlets
  boulderchin_*  Boulderchin: a heavy rock brow and jaw slab, a breastplate of stacked boulders held by sling
                 straps, a boulder on each shoulder, rubble fists
  greasetooth_*  Greasetooth: a dented copper pot for a hat, a tallow-stained apron with a ladle and hooks, a
                 necklace of bones, grease-dark gauntlets, a belt of pots
  stalagmaw_*    Stalagmaw: a crown of pale stalagmite teeth, a limestone ribcage plate, hanging stalactite
                 spikes, blue cave crystal, chalk fists
  ulgrim_*       Ulgrim, the Mountain: a snow-capped peak for a brow, layered cliff strata for a chest, cairns
                 for shoulders and fists, amber ore veins glowing through

armor.py merges SETS from here.
"""
import math

from late_boss_armor import *  # noqa: F401,F403 (the helpers, shapes, colors and the human's measures)
from late_boss_armor import at_skull, glowing, head_band, tatter, STONE, STONE_DARK, STONE_LIGHT, ROOT, MOSS_TROLL, MOSS_TROLL_DARK

BARK = "#6b4a30"
BARK_DARK = "#43301f"
BARK_LIGHT = "#8e6a46"
MOSS_LIGHT = "#8cc05a"
FUNGUS = "#d9893a"
FUNGUS_LIGHT = "#f0c27a"
FUNGUS_CREAM = "#eadcb8"
NEST = "#a58a52"
EGG = "#9cc7c0"

ROCK = "#7a7a76"
ROCK_DARK = "#4c4c4a"
ROCK_LIGHT = "#a8a8a0"
RUST = "#8a5a3c"
STRAP = "#5a3d28"

COPPER = "#b5683a"
COPPER_DARK = "#7a4222"
COPPER_LIGHT = "#d98f5a"
TALLOW = "#c9b27a"
TALLOW_DARK = "#8c7646"
GREASE = "#3a3022"
SMOKE_BONE = "#e0d4b4"

LIME = "#cfc8b4"
LIME_DARK = "#9a937f"
LIME_LIGHT = "#ece6d4"
CAVE_BLUE = "#8fd8ff"
CAVE_BLUE_DARK = "#4fa4d8"

STRATA_A = "#8b7a68"
STRATA_B = "#6a5a4c"
STRATA_C = "#a3917a"
SNOW = "#f2f5f7"
SNOW_SHADE = "#c3ccd4"
ORE = "#ffb24a"
ORE_DARK = "#c47a1e"
SLATE = "#5d6877"
SLATE_DARK = "#3c4450"
SLATE_LIGHT = "#8b97a6"
GEODE = "#5fe6bc"
GEODE_LIGHT = "#d2fff0"


def _crown_teeth(m, n, base_r, length, color, color2, z=8.0, lean=0.0, seed=0):
    for k in range(n):
        a = 360.0 * k / n + seed
        away = abs(((a + 180) % 360) - 180)
        ln = length * (0.7 + 0.5 * (away / 180.0)) + (length * 0.3 if k % 3 == 0 else 0.0)
        b = at_skull(a, z, 1.8)
        out = (math.sin(math.radians(a)), math.cos(math.radians(a)))
        m += cone(b, (b[0] + out[0] * lean, b[1] + out[1] * lean, b[2] + ln), base_r, 5, color if k % 2 else color2)


# ---------------------------------------------------------------- Mossback
def mossback_crown():
    m = Mesh()
    m += head_band(4.8, 8.0, 2.3, BARK_DARK)
    for k in range(7):
        a = 360.0 * k / 7 + 15
        b = at_skull(a, 7.8, 1.8)
        m += box((b[0], b[1], b[2] + 4.0), (3.8, 3.0, 8.0 + 2.0 * (k % 3)), BARK if k % 2 else BARK_LIGHT, top_scale=(0.5, 0.6))
    # Shelf fungus climbing the brow, a bird's nest on top with two eggs, a tuft of moss.
    for ang, z, r in ((-50, 6.4, 3.4), (40, 7.0, 3.0), (160, 7.4, 3.6)):
        b = at_skull(ang, z, 2.6)
        m += sphere(b, (r, r * 0.7, 1.2), 6, 3, FUNGUS).jitter(0.3, 2)
        m += sphere((b[0], b[1], b[2] - 0.9), (r * 0.9, r * 0.6, 0.7), 6, 3, FUNGUS_CREAM)
    nest = at_skull(10, 12.0, 0.4)
    m += sphere(nest, (6.0, 5.0, 2.2), 7, 4, NEST).jitter(0.5, 3)
    for dx in (-1.5, 1.6):
        m += sphere((nest[0] + dx, nest[1], nest[2] + 1.6), (1.3, 1.0, 1.6), 5, 3, EGG)
    m += sphere(at_skull(180, 7.0, 2.6), (6.0, 3.4, 3.2), 5, 3, MOSS_LIGHT).jitter(0.5, 5)
    return m


def mossback_plate():
    m = Mesh()
    m += box(front(41.0, 2.6), (19.0, 3.8, 17.0), BARK, top_scale=(0.92, 1.0))
    for x in (-6.0, 0.0, 6.0):
        m += box((x, front(41.0, 4.6)[1], 41.0), (1.2, 1.0, 15.0), BARK_DARK)
    m += sphere(front(40.0, 5.0), (7.0, 1.6, 6.0), 6, 3, MOSS_TROLL).jitter(0.5, 6)
    m += torso_band(HIP_Z + 1.2, HIP_Z + 5.0, 2.2, BARK_DARK)
    for k in range(6):
        a = math.radians(-75 + k * 30)
        m += sphere((11.8 * math.sin(a), front(HIP_Z + 3.0, 3.0)[1] * math.cos(a), HIP_Z + 3.2), (1.7, 1.7, 1.7), 4, 2, FUNGUS_CREAM)
    for side in (-1, 1):
        x = side * (SHOULDER_X + 1.5)
        m += sphere((x, 0.4, SHOULDER_Z + 2.0), (8.2, 7.4, 5.8), 6, 4, BARK_LIGHT).jitter(0.8, 4 + side)
        for j, r in enumerate((4.4, 3.4, 2.6)):
            m += sphere((x + side * (1.0 + j * 1.2), 3.6 + j * 0.4, SHOULDER_Z + 5.2 + j * 1.6), (r, r * 0.8, 1.1), 6, 3, FUNGUS if j % 2 == 0 else FUNGUS_LIGHT)
        m += sphere((x, -2.0, SHOULDER_Z + 6.5), (5.0, 3.0, 2.4), 5, 3, MOSS_LIGHT).jitter(0.5, 8)
    m += column([(SHOULDER_Z + 1.5, 10.6, 7.6, 0, 0), (SHOULDER_Z + 3.6, 8.2, 6.0, 0, 0)], 10, MOSS_TROLL_DARK)
    m += cape(MOSS_TROLL, top=SHOULDER_Z, bottom=8.0, spread=1.0, rows=6, cols=8, back=1.2, seed=11)
    m += cape(MOSS_LIGHT, top=SHOULDER_Z - 4.0, bottom=18.0, spread=0.75, rows=4, cols=6, back=0.9, seed=5).move(0, -1.0, 0)
    return m


def mossback_gauntlets():
    m = arm_sleeve(BARK, (6.8, 6.2))
    m += cuff(-4.8, 6.8, MOSS_TROLL_DARK, 1.8, 0.5)
    m += forearm(BARK_DARK, (6.6, 6.2), z=(-10.0, -17.4))
    for z in (-11.0, -13.6, -16.0):
        m += tube([(-6.4, 0.0, z), (0.0, 6.6, z), (6.4, 0.0, z)], [0.9, 0.9, 0.9], 4, ROOT)
    m += fist(BARK, 2.2)
    m += sphere((0, 5.6, -12.0), (3.4, 1.4, 1.4), 5, 3, FUNGUS)
    m += sphere((-3.2, 4.8, -9.0), (2.6, 1.0, 1.2), 5, 3, MOSS_LIGHT)
    return m


def mossback_greaves(frame):
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 8.0, 6.8, BARK_DARK)
        knee = sphere((x, 3.8, KNEE_Z + 0.5), (5.6, 3.8, 4.6), 6, 3, BARK_LIGHT).jitter(0.6, 5)
        knee += sphere((x + side * 2.0, 5.2, KNEE_Z + 2.6), (3.0, 1.2, 1.0), 5, 3, FUNGUS)
        shin = shin_tube(side, 6.8, 5.6, BARK) + knee
        shin += sphere((x, 3.6, KNEE_Z - 6.0), (5.8, 2.4, 5.0), 5, 3, MOSS_TROLL).jitter(0.5, 7)
        foot = boot_mesh(BARK_DARK, (11.0, 14.4, 7.4), toe=ROOT)
        foot += box((0, 0.6, 2.6), (10.6, 6.4, 1.6), MOSS_LIGHT)
        return thigh, shin, foot
    hips = H.pelvis(BARK_DARK, 2.2)
    for x, s in ((0.0, 2), (-8.0, 1), (8.0, 3)):
        hips += tatter(x, 9.0 if x == 0.0 else -8.0, HIP_Z - 1.0, 13.0, 8.0, MOSS_TROLL if x == 0.0 else MOSS_LIGHT, seed=s, thick=1.0)
    return legs_piece(frame, per_leg, hips)


# ---------------------------------------------------------------- Boulderchin
def boulderchin_brow():
    m = Mesh()
    m += head_band(4.6, 8.2, 2.4, ROCK_DARK)
    m += box(at_skull(0, 6.2, 3.0), (13.0, 4.6, 5.4), ROCK, top_scale=(0.9, 0.8))
    m += box(at_skull(0, 3.4, 3.4), (10.0, 3.4, 3.0), ROCK_LIGHT)
    for side in (-1, 1):
        m += box(at_skull(side * 70, 1.6, 1.8), (4.6, 6.4, 10.0), ROCK).rot("z", -side * 70, about=at_skull(side * 70, 1.6, 1.8))
    m += sphere(at_skull(0, 11.0, 0.8), (6.0, 4.6, 3.6), 6, 3, ROCK_LIGHT).jitter(0.8, 3)
    for k, a in enumerate((-30, 20, 160, -150)):
        b = at_skull(a, 9.0, 2.0)
        m += cone(b, (b[0], b[1], b[2] + 5.0 + k), 2.0, 4, ROCK_DARK)
    return m


def boulderchin_plate():
    m = Mesh()
    for row, z in enumerate((48.0, 41.0, 34.0)):
        for x in (-6.0, 6.0) if row % 2 == 0 else (-9.0, 0.0, 9.0):
            m += sphere(front(z, 2.8, x), (5.0 if row % 2 == 0 else 4.0, 3.2, 3.8), 6, 4, ROCK if (row + int(x)) % 2 else ROCK_LIGHT).jitter(0.7, row * 3 + int(abs(x)))
    for z in (50.0, 38.0):
        m += tube([(-12.0, front(z, 2.0)[1], z + 4), (0, front(z, 5.0)[1], z), (12.0, front(z, 2.0)[1], z - 4)], [0.9, 0.9, 0.9], 4, STRAP)
    m += torso_band(HIP_Z + 1.2, HIP_Z + 5.0, 2.2, STRAP)
    m += sphere(front(HIP_Z + 2.4, 4.0), (3.4, 1.4, 3.4), 6, 3, RUST)
    for side in (-1, 1):
        x = side * (SHOULDER_X + 1.8)
        m += sphere((x, 0.4, SHOULDER_Z + 3.0), (10.4, 9.0, 8.0), 6, 4, ROCK).jitter(1.0, 6 + side)
        m += sphere((x + side * 2.0, 2.4, SHOULDER_Z + 8.0), (5.0, 4.0, 3.6), 5, 3, ROCK_LIGHT).jitter(0.6, 4)
    m += column([(SHOULDER_Z + 1.5, 10.8, 7.8, 0, 0), (SHOULDER_Z + 3.6, 8.4, 6.2, 0, 0)], 10, ROCK_DARK)
    m += cape(STRAP, top=SHOULDER_Z, bottom=24.0, spread=0.8, rows=4, cols=6, back=1.0, seed=2)
    return m


def boulderchin_gauntlets():
    m = arm_sleeve(STRAP, (6.8, 6.2))
    m += forearm(ROCK_DARK, (6.6, 6.2), z=(-9.0, -17.0))
    for dx, dz in ((-2.6, -11.0), (2.6, -12.4), (0.0, -14.8)):
        m += sphere((dx, 5.0, dz), (2.8, 1.8, 2.4), 5, 3, ROCK_LIGHT).jitter(0.4, 3)
    m += fist(ROCK, 2.6)
    for x in (-3.4, 0.0, 3.4):
        m += sphere((x, 5.0, FIST_Z + 1.2), (2.2, 2.0, 2.0), 5, 3, ROCK_LIGHT).jitter(0.4, 2)
    return m


def boulderchin_greaves(frame):
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 8.2, 7.0, STRAP)
        knee = sphere((x, 4.0, KNEE_Z + 0.5), (6.4, 4.4, 5.2), 6, 3, ROCK).jitter(0.7, 5)
        shin = shin_tube(side, 7.0, 5.8, ROCK_DARK) + knee
        shin += box((x, 4.6, KNEE_Z - 5.0), (7.4, 2.8, 8.0), ROCK_LIGHT, top_scale=(0.8, 1.0))
        foot = boot_mesh(ROCK_DARK, (11.4, 14.8, 7.6), toe=ROCK)
        return thigh, shin, foot
    hips = H.pelvis(STRAP, 2.2)
    hips += tatter(0, 9.2, HIP_Z - 2.0, 12.0, 8.0, RUST, seed=4, thick=1.2)
    return legs_piece(frame, per_leg, hips)


# ---------------------------------------------------------------- Greasetooth
def greasetooth_pot():
    m = Mesh()
    m += head_band(4.6, 8.0, 2.3, COPPER_DARK)
    m += column([(8.0, 7.4, 7.0, 0, 0.4), (14.0, 8.2, 7.6, 0, 0.4), (17.0, 5.4, 5.0, 0, 0.4)], 10, COPPER)
    m += column([(17.0, 5.6, 5.2, 0, 0.4), (18.2, 1.6, 1.4, 0, 0.4)], 8, COPPER_LIGHT)
    for side in (-1, 1):
        b = at_skull(side * 90, 12.0, 3.0)
        m += sphere((b[0] + side * 0.8, b[1], b[2]), (1.4, 2.2, 2.2), 5, 3, COPPER_DARK)
    d = at_skull(40, 14.0, 2.6)
    m += sphere(d, (2.6, 0.8, 2.6), 5, 3, COPPER_DARK)  # a dent
    for k in range(4):
        b = at_skull(-60 + k * 40, 7.6, 2.2)
        m += tube([b, (b[0], b[1] + 0.6, b[2] - 3.0)], [0.5, 0.4], 4, TALLOW)  # drips of tallow
    m += sphere(at_skull(0, 11.0, 3.2), (3.0, 0.8, 3.6), 5, 3, TALLOW_DARK)
    return m


def greasetooth_apron():
    m = column(BELLY if False else [(HIP_Z + 2, 14.6, 11.0, 0, 1.4), (31.5, 17.0, 13.0, 0, 2.4), (44.0, 15.0, 11.0, 0, 2.0)], 9, TALLOW)
    for z in (44.0, 38.0, 32.0):
        m += box(front(z, 3.2), (17.0, 0.9, 2.4), GREASE)
    m += box(front(38.0, 3.6), (14.0, 0.8, 18.0), TALLOW_DARK, top_scale=(1.0, 1.0))
    # A ladle and hooks on the apron's strap, a string of bones.
    m += tube([front(50.0, 3.0, -8.0), front(44.0, 4.0, 0.0), front(50.0, 3.0, 8.0)], [0.8, 0.8, 0.8], 4, COPPER_DARK)
    for x in (-5.0, 0.0, 5.0):
        m += cone(front(46.0, 4.4, x), (x, front(46.0, 5.0)[1] + 0.6, 40.0), 1.0, 4, SMOKE_BONE)
    m += torso_band(HIP_Z + 1.2, HIP_Z + 5.0, 2.4, GREASE)
    for k in range(5):
        a = math.radians(-60 + k * 30)
        m += sphere((12.0 * math.sin(a), front(HIP_Z + 3.0, 3.4)[1] * math.cos(a), HIP_Z + 2.0), (2.2, 1.6, 2.2), 6, 3, COPPER if k % 2 else COPPER_DARK)
    for side in (-1, 1):
        x = side * (SHOULDER_X + 1.5)
        m += sphere((x, 0.4, SHOULDER_Z + 1.6), (7.0, 6.2, 4.6), 6, 4, GREASE).jitter(0.6, 4 + side)
        m += sphere((x, 2.0, SHOULDER_Z + 4.0), (4.6, 3.4, 1.4), 6, 3, COPPER_DARK)  # a pot lid
    m += column([(SHOULDER_Z + 1.5, 10.4, 7.4, 0, 0), (SHOULDER_Z + 3.2, 8.0, 6.0, 0, 0)], 10, TALLOW_DARK)
    m += cape(GREASE, top=SHOULDER_Z, bottom=20.0, spread=0.8, rows=4, cols=6, back=1.0, seed=9)
    return m


def greasetooth_gloves():
    m = arm_sleeve(TALLOW_DARK, (6.6, 6.0))
    m += cuff(-4.8, 6.6, GREASE, 1.8, 0.5)
    m += forearm(GREASE, (6.4, 6.0), z=(-10.0, -17.0))
    m += cuff(-12.0, 6.8, COPPER_DARK, 2.0, 1.2)
    m += fist(GREASE, 2.2)
    m += box((0, 5.0, FIST_Z + 1.0), (9.0, 1.6, 2.6), COPPER)
    for x in (-3.0, 0.0, 3.0):
        m += sphere((x, 5.4, FIST_Z + 1.0), (1.0, 1.0, 1.0), 4, 2, TALLOW)
    return m


def greasetooth_greaves(frame):
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 8.0, 6.8, TALLOW_DARK)
        shin = shin_tube(side, 6.8, 5.6, GREASE)
        shin += sphere((x, 3.6, KNEE_Z + 0.4), (5.2, 3.4, 4.2), 6, 3, COPPER_DARK)
        foot = boot_mesh(GREASE, (11.0, 14.4, 7.4), toe=COPPER_DARK)
        return thigh, shin, foot
    hips = H.pelvis(TALLOW_DARK, 2.2)
    hips += tatter(0, 9.2, HIP_Z - 2.0, 12.0, 8.0, TALLOW, seed=6, thick=1.0)
    for x, s in ((-8.0, 1), (8.0, 3)):
        hips += sphere((x, 6.0, HIP_Z - 3.0), (2.8, 2.0, 2.8), 6, 3, COPPER)  # pots hung from the belt
    return legs_piece(frame, per_leg, hips)


# ---------------------------------------------------------------- Stalagmaw
def stalagmaw_crown():
    m = Mesh()
    m += head_band(4.6, 8.2, 2.4, LIME_DARK)
    _crown_teeth(m, 11, 1.9, 9.0, LIME_LIGHT, LIME, z=8.0, lean=0.6, seed=8)
    for ang, ln in ((-40, 12.0), (35, 14.0), (170, 11.0)):
        b = at_skull(ang, 9.0, 2.6)
        m += glowing(cone(b, (b[0] * 1.1, b[1] * 1.1, b[2] + ln), 2.0, 5, CAVE_BLUE))
        m += glowing(cone((b[0] + 1.0, b[1], b[2]), (b[0] * 1.2 + 1.0, b[1] * 1.1, b[2] + ln * 0.6), 1.3, 5, CAVE_BLUE_DARK))
    for side in (-1, 1):  # stalactite tusks hanging at the cheeks
        b = at_skull(side * 80, 2.8, 2.0)
        m += cone((b[0], b[1], b[2] - 6.0), b, 1.8, 5, LIME)
    return m


def stalagmaw_plate():
    m = Mesh()
    for k in range(4):  # a ribcage of limestone bars
        z = 49.0 - k * 5.2
        m += box(front(z, 2.6), (17.0 - k * 1.2, 2.8, 2.6), LIME_LIGHT if k % 2 else LIME)
    m += box(front(41.0, 2.0), (3.0, 3.0, 17.0), LIME_DARK)
    m += glowing(sphere(front(41.0, 4.6), (2.6, 1.4, 2.6), 5, 3, CAVE_BLUE))
    m += torso_band(HIP_Z + 1.2, HIP_Z + 5.0, 2.2, LIME_DARK)
    for side in (-1, 1):
        x = side * (SHOULDER_X + 1.5)
        m += sphere((x, 0.4, SHOULDER_Z + 2.0), (8.2, 7.4, 5.6), 6, 4, LIME).jitter(0.8, 4 + side)
        for j in range(3):  # stalactites hanging from the shoulder
            m += cone((x + side * (j - 1) * 2.6, 0.4, SHOULDER_Z - 1.0), (x + side * (j - 1) * 2.6, 0.4, SHOULDER_Z - 8.0 - j * 1.6), 1.6, 5, LIME_LIGHT)
        m += glowing(cone((x + side * 2.0, 0.4, SHOULDER_Z + 5.0), (x + side * 4.0, 0.4, SHOULDER_Z + 14.0), 2.2, 5, CAVE_BLUE))
    m += column([(SHOULDER_Z + 1.5, 10.6, 7.6, 0, 0), (SHOULDER_Z + 3.6, 8.2, 6.0, 0, 0)], 10, LIME_DARK)
    return m


def stalagmaw_gauntlets():
    m = arm_sleeve(LIME_DARK, (6.6, 6.0))
    m += forearm(LIME, (6.4, 6.0), z=(-10.0, -17.4))
    for dx, dz in ((-2.4, -12.0), (2.4, -13.4), (0.0, -15.4)):
        m += cone((dx, 5.2, dz), (dx, 8.2, dz + 1.0), 1.5, 4, LIME_LIGHT)
    m += fist(LIME_LIGHT, 2.2)
    for x in (-3.0, 0.0, 3.0):
        m += cone((x, 5.4, FIST_Z + 0.8), (x, 9.0, FIST_Z + 1.2), 1.3, 4, LIME)
    m += glowing(cone((0, 4.0, -9.0), (0, 7.4, -5.0), 1.8, 5, CAVE_BLUE))
    return m


def stalagmaw_greaves(frame):
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 8.0, 6.8, LIME_DARK)
        knee = sphere((x, 3.8, KNEE_Z + 0.5), (5.6, 3.8, 4.6), 6, 3, LIME).jitter(0.6, 5)
        knee += cone((x, 6.0, KNEE_Z + 0.6), (x, 10.0, KNEE_Z + 2.4), 1.7, 5, LIME_LIGHT)
        shin = shin_tube(side, 6.8, 5.6, LIME_DARK) + knee
        foot = boot_mesh(LIME_DARK, (11.0, 14.4, 7.4), toe=LIME)
        for dx in (-3.0, 0.0, 3.0):
            foot += cone((dx, 6.4, 2.0), (dx, 9.4, 3.0), 1.2, 4, LIME_LIGHT)
        return thigh, shin, foot
    hips = H.pelvis(LIME_DARK, 2.2)
    for x, s in ((0.0, 2), (-8.0, 1), (8.0, 3)):
        hips += cone((x, 9.0 if x == 0 else -6.0, HIP_Z - 1.0), (x, 9.6 if x == 0 else -6.0, HIP_Z - 11.0), 2.2, 5, LIME)
    return legs_piece(frame, per_leg, hips)


# ---------------------------------------------------------------- Ulgrim, the Mountain
# Ulgrim, the Mountain (third pass, 2026-11-11, Ricardo: "busy", and the gods "are all just elements of their races.
# We can go a bit outside of the box ... extra terrestrial authorities or entities"): not a troll made of rock but
# the thing the trolls call the Mountain: a smooth black monolith that came from somewhere else. No face, one
# seam of cold light, and three obelisks that hang in the air behind it. Few shapes, all of them plain.
MONO = "#23262e"
MONO_MID = "#343946"
MONO_LIGHT = "#4d5566"
SEAM = "#7ff5d2"
SEAM_LIGHT = "#e2fff6"


def _obelisk(x, y, z0, h, w, color=MONO_MID):
    m = box((x, y, z0 + h / 2.0), (w, w * 0.7, h), color, top_scale=(0.62, 0.62))
    m += cone((x, y, z0 + h), (x, y, z0 + h + w * 0.9), w * 0.44, 4, MONO_LIGHT, phase=math.pi / 4)
    m += cone((x, y, z0), (x, y, z0 - w * 1.5), w * 0.52, 4, MONO, phase=math.pi / 4)
    m += glowing(box((x, y + w * 0.36, z0 + h * 0.5), (0.9, 0.6, h * 0.62), SEAM))
    return m


def ulgrim_peak():
    front_p, back_p = at_skull(0, 5.0, 0.0), at_skull(180, 5.0, 0.0)
    cy = (front_p[1] + back_p[1]) / 2.0
    half = abs(front_p[1] - back_p[1]) / 2.0
    cz = front_p[2]
    m = box((0, cy, cz + 5.0), (half * 2.0 + 5.0, half * 2.0 + 4.0, 38.0), MONO, top_scale=(0.7, 0.7))
    m += box((0, cy, cz - 13.0), (half * 2.0 + 8.0, half * 2.0 + 6.0, 3.0), MONO_MID)
    m += glowing(box((0, cy + half + 2.2, cz + 4.0), (1.4, 0.8, 22.0), SEAM_LIGHT))
    m += glowing(box((0, cy + half + 2.0, cz + 4.0), (3.0, 0.5, 26.0), SEAM))
    return m


def ulgrim_cliff():
    m = torso(MONO, pad=2.6)
    m += box(front(41.0, 2.4), (20.0, 3.4, 24.0), MONO_MID, top_scale=(1.0, 0.86))
    m += glowing(box(front(41.0, 4.2), (1.2, 0.8, 22.0), SEAM_LIGHT))
    m += glowing(box(front(41.0, 4.0), (2.8, 0.5, 24.0), SEAM))
    m += torso_band(HIP_Z + 1.0, HIP_Z + 4.4, 3.0, MONO_LIGHT)
    for side in (-1, 1):
        x = side * (SHOULDER_X + 2.5)
        m += box((x, 0.4, SHOULDER_Z + 3.0), (13.0, 12.0, 9.0), MONO_MID, top_scale=(0.7, 0.8))
    m += column([(SHOULDER_Z + 1.5, 11.0, 8.0, 0, 0), (SHOULDER_Z + 4.6, 8.6, 6.4, 0, 0)], 8, MONO_LIGHT)
    # Three obelisks hang in the air behind it, one tall and two lesser, not in a row.
    m += _obelisk(-33.0, -13.0, SHOULDER_Z - 2.0, 72.0, 9.6)
    m += _obelisk(29.0, -14.0, SHOULDER_Z + 12.0, 44.0, 7.4)
    m += _obelisk(45.0, -12.0, SHOULDER_Z - 8.0, 24.0, 5.6)
    return m


def ulgrim_cairns():
    m = arm_sleeve(MONO, (7.0, 6.4))
    m += forearm(MONO_MID, (6.8, 6.4), z=(-9.0, -17.4))
    m += glowing(box((0, 5.6, -13.0), (0.9, 0.6, 7.0), SEAM))
    m += fist(MONO, 2.6)
    return m


def ulgrim_foothills(frame):
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 8.4, 7.2, MONO)
        shin = shin_tube(side, 7.2, 6.0, MONO_MID)
        shin += glowing(box((x, 5.6, KNEE_Z - 5.0), (0.9, 0.6, 7.0), SEAM))
        foot = boot_mesh(MONO, (11.6, 15.0, 7.8), toe=MONO_LIGHT)
        return thigh, shin, foot
    hips = H.pelvis(MONO, 2.4)
    hips += box((0, 8.6, HIP_Z - 6.0), (9.0, 1.6, 15.0), MONO_MID, top_scale=(1.0, 1.0))
    return legs_piece(frame, per_leg, hips)


SETS = {
    "mossback": {"helm": ("mossback_crown", mossback_crown), "chest": ("mossback_plate", mossback_plate),
                 "gloves": ("mossback_gauntlets", mossback_gauntlets), "pants": ("mossback_greaves", mossback_greaves)},
    "boulderchin": {"helm": ("boulderchin_brow", boulderchin_brow), "chest": ("boulderchin_plate", boulderchin_plate),
                    "gloves": ("boulderchin_gauntlets", boulderchin_gauntlets), "pants": ("boulderchin_greaves", boulderchin_greaves)},
    "greasetooth": {"helm": ("greasetooth_pot", greasetooth_pot), "chest": ("greasetooth_apron", greasetooth_apron),
                    "gloves": ("greasetooth_gloves", greasetooth_gloves), "pants": ("greasetooth_greaves", greasetooth_greaves)},
    "stalagmaw": {"helm": ("stalagmaw_crown", stalagmaw_crown), "chest": ("stalagmaw_plate", stalagmaw_plate),
                  "gloves": ("stalagmaw_gauntlets", stalagmaw_gauntlets), "pants": ("stalagmaw_greaves", stalagmaw_greaves)},
    "ulgrim": {"helm": ("ulgrim_peak", ulgrim_peak), "chest": ("ulgrim_cliff", ulgrim_cliff),
               "gloves": ("ulgrim_cairns", ulgrim_cairns), "pants": ("ulgrim_foothills", ulgrim_foothills)},
}
