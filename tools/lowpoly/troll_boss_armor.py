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
  ulgrim_*       Ulgrim, the Mountain (not a troll: the capped Cave Toad they worship): the head, eyes and mushroom
                 cap for a helm, the whole squat toad with the trolls' rope collar, hide harness and cairns for a
                 chest, rope-wrapped forelegs, the mass at the ground for pants; his body, arm and legs are here too

armor.py merges SETS from here.
"""
import math

import human as H
from mesh import Mesh, column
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
# Ulgrim, the Mountain: the capped Cave Toad (2026-11-12, Ricardo: "Lets do c with mix of mushroom hat from D", the
# crystal back). Not a troll but the old thing in the deep the trolls worship and copy: a huge sleepy cavern toad
# sitting like a boulder, gold eyes under heavy lids, a mouth seam right round the head, a pale throat and belly, a
# ridge of cyan cave crystal down the back, and a great dark indigo mushroom cap grown out of his crown, a band of
# glowing gills under its brim. Over him hang the trolls' offerings, crude and bolted on by smaller hands: a rope
# collar of bone charms, a hide harness with cairn stones lashed on, rope round the forelegs and the cap's stem, charms
# and stones hung from the brim. Their hunch, their moss and their cairns copy him. Olive and pale, indigo, one glow
# (cyan).
#
# He is modeled once in drawn units (feet at z 0, the rig's center at x 0, y 0) and split onto the rig's parts:
#   ulgrim_body / ulgrim_arm / ulgrim_legs  his body, arm and legs (troll_boss_bodies.py, art/human/troll_ulgrim/)
#   ulgrim_peak       the helm: the head from below the eyes up, the eyes and the cap (it covers the troll head)
#   ulgrim_cliff      the chest: the whole squat mass above the ground (the race body canvas cannot grow), the
#                     face again under the helm (data/boss_builds.json "fused_head" keeps the two in register),
#                     the planted foreleg on the off side, the trolls' gear and the crystal ridge
#   ulgrim_cairns     the gloves: rope wrapped round the forelegs, a bone toggle and a pebble
#   ulgrim_foothills  the pants: his hind legs and the mass at the ground (the body canvas ends there), the belly's
#                     foot, the toes and the planted hand
# The body canvas shows only what stands above z = y / 2 and the legs canvas what stands above z = y / 2 - 6 (y toward
# the camera): so he sits on a rounded bottom no wider than 12 + 2 z near the ground, or the ground line is cut flat.
# The weapon arm is his foreleg on that side (no planted one there); the planted one is on the off side.
UL_SKIN = "#5d5b33"
UL_SKIN_DARK = "#403e22"
UL_SKIN_LIGHT = "#76723f"
UL_WART = "#8a8350"
UL_BLOTCH = "#34331b"
UL_BELLY = "#d2bf86"
UL_BELLY_MID = "#a1955c"
UL_MOUTH = "#17130c"
UL_EYE = "#eab434"
UL_EYE_HOT = "#ffe7a0"
UL_LID = "#4a4828"
UL_CAP = "#3a3263"
UL_CAP_MID = "#4a4078"
UL_CAP_DARK = "#221d3d"
UL_CAP_UNDER = "#17142a"
UL_CAP_SPOT = "#d6cbe0"
UL_STEM = "#cfc4a8"
UL_STEM_SHADE = "#a99d80"
UL_GLOW = "#57f0cc"
UL_GLOW_HOT = "#d8fff4"
UL_GLOW_DEEP = "#2f9a8c"
# What the trolls made for him.
UL_ROPE = "#c4a96c"
UL_ROPE_DARK = "#7d6a40"
UL_HIDE = "#a8794a"
UL_HIDE_DARK = "#6b4a2e"
UL_BONE = "#ece2c6"
UL_CAIRN = "#9a9c94"
UL_CAIRN_DARK = "#686a62"
UL_CAIRN_LIGHT = "#bdbdb2"

UL_HEAD_SCALE = 1.15   # the troll's RaceLook.head_scale (art/style/races.tres): the helm is drawn that much bigger
UL_PLANTED = 1         # the side of the planted foreleg (the off hand's); the weapon arm is the other foreleg

# The squat mass, head and trunk in one: (z, half width, half depth, x, y), sitting wide on the ground.
UL_SECS = [(0.5, 30, 27, 0, -4), (6, 40, 33, 0, -4), (18, 43, 35, 0, -3), (32, 41, 33, 0, 0), (44, 38, 31, 0, 4),
           (52, 36, 30, 0, 7), (60, 34, 28, 0, 8), (68, 30, 24, 0, 7), (74, 24, 19, 0, 4), (78, 16, 12, 0, 1),
           (80, 7, 6, 0, 0)]
UL_BACK = -8.0          # the whole toad sits this far back of the rig's center, so he fits the canvases all round
UL_SEAM_Z = 53.0        # the mouth seam's middle
UL_CAP_Z = 79.0         # where the crown pushes up into the cap's stem
UL_CAP_Y = -3.0         # the stem's center
UL_BRIM_Z = 95.0
UL_CAP_TILT = 10.0      # the cap tips back a little, so the face shows under the brim
UL_CAP_SECS = [(UL_BRIM_Z - 1.0, 42, 33, 0, UL_CAP_Y), (UL_BRIM_Z + 2.0, 46, 36, 0, UL_CAP_Y),
               (UL_BRIM_Z + 5.0, 45, 35.5, 0, UL_CAP_Y - 0.5), (UL_BRIM_Z + 10, 38, 30, 0, UL_CAP_Y - 1),
               (UL_BRIM_Z + 15, 27, 21.5, 0, UL_CAP_Y - 1.5), (UL_BRIM_Z + 19, 14, 11, 0, UL_CAP_Y - 2),
               (UL_BRIM_Z + 21, 5, 4, 0, UL_CAP_Y - 2)]


def _ul_sec(z, secs=None):
    secs = secs or UL_SECS
    for a, b in zip(secs, secs[1:]):
        if a[0] <= z <= b[0]:
            t = (z - a[0]) / (b[0] - a[0])
            return tuple(a[i] + (b[i] - a[i]) * t for i in range(1, 5))
    return secs[-1][1:] if z > secs[-1][0] else secs[0][1:]


def ul_on(z, adeg, pad=0.0, secs=None):
    """A point on the mass at height z, adeg round from the front (+y), pushed out by pad."""
    rx, ry, cx, cy = _ul_sec(z, secs)
    a = math.radians(adeg)
    return (cx + (rx + pad) * math.sin(a), cy + (ry + pad) * math.cos(a), z)


def _ul_body(m):
    """Drawn units to the body pieces' (drawn 1.5x wider and deeper than modeled: gen_lowpoly_art.BULK)."""
    return m.scale(1.0 / H.BODY_BULK, 1.0 / H.BODY_BULK, 1.0)


def _ul_head(m):
    """Drawn units to the helm's (drawn at the troll's head scale about the neck)."""
    k = 1.0 / UL_HEAD_SCALE
    return m.scale(k, k, k, about=(0, 0, NECK_Z))


def _ul_ring(z, rx, ry, r, color, cx=0.0, cy=0.0, n=18, wob=0.0):
    pts = []
    for k in range(n + 1):
        a = 2 * math.pi * k / n
        pts.append((cx + rx * math.sin(a), cy + ry * math.cos(a), z + wob * math.sin(a * 3.0)))
    return tube(pts, [r] * len(pts), 5, color)


def _ul_charm(p, ln, kind, k=1.0):
    """A bone charm on a cord hung at p: a fang, a flat plaque or a knucklebone (k scales it)."""
    x, y, z = p
    m = tube([(x, y, z), (x, y + 0.3, z - ln)], [0.6 * k, 0.6 * k], 3, UL_ROPE_DARK)
    if kind == 0:
        m += cone((x, y + 0.3, z - ln + 0.6), (x, y + 0.6, z - ln - 4.2 * k), 1.4 * k, 4, UL_BONE)
    elif kind == 1:
        m += box((x, y + 0.4, z - ln - 1.6 * k), (2.8 * k, 1.0 * k, 3.4 * k), UL_BONE, top_scale=(0.8, 1.0))
    else:
        m += sphere((x, y + 0.4, z - ln - 1.6 * k), (1.9 * k, 1.4 * k, 1.9 * k), 5, 3, UL_BONE)
    return m


def _ul_stone(c, r, color, seed=0):
    """A rough cairn stone: a squashed ball, a little lopsided."""
    return sphere(c, (r, r * 0.85, r * 0.62), 7, 3, color).jitter(r * 0.08, seed)


def _ul_cairn(x, y, z, sizes, seed=0):
    """Stones piled one on another, each a different grey and set off center: the trolls' cairn."""
    m = Mesh()
    cols = (UL_CAIRN, UL_CAIRN_DARK, UL_CAIRN_LIGHT, UL_CAIRN)
    for k, s in enumerate(sizes):
        m += _ul_stone((x + (0.8 if k % 2 else -0.6) * s * 0.2, y, z + s * 0.5), s, cols[(k + seed) % 4], seed + k)
        z += s * 1.0
    return m


def _ul_seam_z(x):
    """The mouth seam's height across the face: wide, the corners turned down."""
    u = min(1.0, abs(x) / 34.0)
    return UL_SEAM_Z - 6.0 * u ** 2.2


def _ul_mouth(pad=0.6, dz=0.0, a0=-80, a1=80, n=16):
    pts = []
    for k in range(n + 1):
        a = a0 + (a1 - a0) * k / n
        x0, _, _ = ul_on(UL_SEAM_Z, a)
        pts.append(ul_on(_ul_seam_z(x0) + dz, a, pad))
    return pts


# --- The head and face (on the helm, and on the chest under it) ---

def _ul_brow():
    """The broad forehead between and behind the eyes, swelling forward to the snout."""
    m = sphere((0, 18.0, 70.0), (15.0, 13.0, 11.0), 10, 5, UL_SKIN)
    m += sphere((0, 24.0, 64.0), (13.0, 9.0, 7.0), 10, 4, UL_SKIN)
    m += sphere((0, 12.0, 78.0), (12.0, 10.0, 6.0), 9, 4, UL_SKIN_DARK)
    m += sphere((0, 14.0, 83.0), (14.0, 12.0, 9.0), 10, 5, UL_SKIN)
    m += sphere((0, 22.0, 77.0), (9.0, 9.0, 8.0), 9, 5, UL_SKIN)
    m += sphere((0, 27.0, 72.0), (7.0, 6.0, 5.0), 8, 4, UL_SKIN_DARK)
    return m


def _ul_eyes():
    """Both eyes, a little bigger than modeled so they read at game scale."""
    m = Mesh()
    for side in (-1, 1):
        m += _ul_eye(side).scale(1.18, 1.18, 1.18, about=(side * 15.5, 20.0, 76.0))
    return m


def _ul_eye(side):
    """Bulging gold eyes on top of the head, a black bar of a pupil set low (he looks down at you), and heavy lids
    drawn over their top half with a rim of warts: sleepy, ancient, unimpressed (one side)."""
    c = (side * 15.5, 23.0, 77.0)
    m = sphere((c[0], c[1] - 3.0, c[2] - 1.0), (12.6, 11.0, 10.0), 9, 5, UL_SKIN)  # the turret
    m += sphere((c[0] + side * 0.4, c[1] + 3.6, c[2]), (10.4, 7.8, 9.4), 10, 6, UL_EYE)
    m += box((c[0] + side * 0.4, c[1] + 10.8, c[2] - 1.8), (10.4, 0.8, 2.6), UL_MOUTH)
    m += sphere((c[0] + side * 3.4, c[1] + 10.4, c[2] - 4.4), (2.0, 0.6, 1.1), 5, 3, UL_EYE_HOT)
    lid = sphere((0, 0, 0), (12.2, 9.8, 6.2), 10, 4, UL_LID).rot("x", 22.0)
    m += lid.move(c[0] + side * 0.2, c[1] + 1.4, c[2] + 4.4)
    rim = [(c[0] + side * 0.2 + 11.4 * math.sin(math.radians(a)), c[1] + 2.6 + 9.2 * math.cos(math.radians(a)),
            c[2] + 1.8 - abs(math.sin(math.radians(a))) * 1.2) for a in range(-80, 81, 20)]
    m += tube(rim, [1.6] * len(rim), 5, UL_SKIN_DARK)
    m += tube([(c[0] + side * 0.4 + 7.2 * math.sin(math.radians(a)), c[1] + 1.8 + 6.2 * math.cos(math.radians(a)),
                c[2] - 6.6 + abs(math.sin(math.radians(a))) * 2.0) for a in range(-60, 61, 30)], [1.3] * 5, 4,
              UL_SKIN_DARK)
    return m


def _ul_face():
    """The mouth seam right round the head, the lip ridge over it, nostrils, the old creases and warts."""
    m = tube(_ul_mouth(0.4), [3.0] * 17, 6, UL_MOUTH)
    m += tube(_ul_mouth(1.4, 2.6, -76, 76, 14), [2.0] * 15, 5, UL_SKIN_DARK)
    m += tube(_ul_mouth(1.2, -3.2, -76, 76, 14), [2.3] * 15, 5, UL_BELLY_MID)  # the lower lip
    for side in (-1, 1):
        m += box(ul_on(63.0, side * 7.0, 0.2), (2.6, 1.6, 1.6), UL_MOUTH)
        a, b = ul_on(64.0, side * 40.0, 0.4), ul_on(_ul_seam_z(29.0) + 3.0, side * 62.0, 0.6)
        m += tube([a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + 0.6, (a[2] + b[2]) / 2), b], [1.1, 1.3, 1.0], 4, UL_SKIN_DARK)
    for (a, z, r) in ((-28, 64, 2.4), (31, 61, 2.6), (-58, 59, 2.2), (55, 65, 2.0), (-70, 67, 2.6), (72, 58, 2.2),
                      (180, 64, 2.6), (140, 70, 2.2), (-150, 58, 2.8), (100, 70, 2.0)):
        m += sphere(ul_on(z, a, -0.4), (r, r, r * 0.8), 5, 3, UL_WART)
    for (a, z, r) in ((-110, 66, 6.0), (115, 60, 5.4), (165, 70, 5.0)):
        m += sphere(ul_on(z, a, -0.8), (r, r, r * 0.45), 7, 2, UL_BLOTCH)
    return m


def _ul_upper_mass():
    """The head above the seam as a shell: the helm's skin over the troll head."""
    z0 = UL_SEAM_Z - 9.0
    secs = [(z0,) + _ul_sec(z0)] + [s for s in UL_SECS if s[0] > z0]
    return column(secs, 14, UL_SKIN) + _ul_brow()


# --- The cap ---

def _ul_cap():
    """The cap that grew out of his crown: a stem out of the back of the crown, a collar of gills where it flares, the
    dark indigo bell with a few pale irregular spots, a cyan band of gills under the brim and glowing threads hanging
    off it (none in front of the face)."""
    m = Mesh()
    Y, B = UL_CAP_Y, UL_BRIM_Z
    m += column([(UL_CAP_Z - 6.0, 24, 21, 0, 4.0), (UL_CAP_Z + 2.0, 21, 18, 0, 2.0), (UL_CAP_Z + 8.0, 18, 15, 0, -1.0),
                 (B - 6.0, 15.5, 12.8, 0, Y)], 12, UL_SKIN)
    m += column([(B - 6.0, 15.5, 12.8, 0, Y), (B - 1.5, 26, 21, 0, Y)], 12, UL_STEM)
    for (a, z) in ((-30, UL_CAP_Z + 3), (40, UL_CAP_Z + 6), (150, UL_CAP_Z + 4), (-120, UL_CAP_Z + 8)):
        r = math.radians(a)
        m += sphere((16.6 * math.sin(r), Y + 13.6 * math.cos(r), z), (1.9, 1.9, 1.6), 5, 3, UL_WART)
    m += column([(UL_CAP_Z - 2.0, 21, 18, 0, Y + 1), (UL_CAP_Z + 1.0, 18, 15.5, 0, Y + 0.5)], 12, UL_SKIN_DARK)
    m += column([(B - 6.5, 17, 14.4, 0, Y), (B - 4.0, 22, 18, 0, Y)], 16, UL_CAP_UNDER)
    # Underneath: dark, gills raying out, the glow toward the rim.
    m += column([(B - 1.6, 25, 20, 0, Y), (B - 1.0, 41, 32, 0, Y)], 20, UL_CAP_UNDER)
    for k in range(24):
        a = 2 * math.pi * (k + 0.5) / 24
        m += tube([(23.0 * math.sin(a), Y + 18.0 * math.cos(a), B - 1.2), (41.0 * math.sin(a), Y + 32.0 * math.cos(a), B - 1.8)],
                  [0.5, 0.7], 3, UL_CAP_DARK)
    m += glowing(column([(B - 2.4, 34, 26, 0, Y), (B - 1.2, 43, 34, 0, Y)], 32, UL_GLOW))
    for k in range(16):
        a = 2 * math.pi * (k + 0.25) / 16
        m += glowing(box((39.0 * math.sin(a), Y + 30.0 * math.cos(a), B - 2.8), (2.2, 2.2, 1.4), UL_GLOW_HOT))
    m += column(UL_CAP_SECS, 18, UL_CAP)
    m += glowing(column([(B - 2.6, 45.0, 35.4, 0, Y), (B - 1.0, 46.8, 36.8, 0, Y)], 36, UL_GLOW))
    m += column([(B - 1.2, 43, 33.6, 0, Y), (B + 1.4, 46.6, 36.6, 0, Y)], 18, UL_CAP_DARK)
    m += column([(B + 9, 39, 31, 0, Y - 1.0), (B + 13, 30, 24, 0, Y - 1.4)], 18, UL_CAP_MID)
    for (adeg, z, r) in ((20, B + 11, 5.6), (-48, B + 7, 3.8), (80, B + 5, 4.4), (-110, B + 12, 3.4),
                         (150, B + 8, 5.0), (-30, B + 17, 2.8), (205, B + 16, 3.2)):
        m += sphere(ul_on(z, adeg, -0.6, UL_CAP_SECS), (r, r * 0.9, r * 0.5), 6, 3, UL_CAP_SPOT)
    for k, a in enumerate(range(-170, 180, 15)):
        if abs(a) < 64:
            continue
        r = math.radians(a)
        b = (44.0 * math.sin(r), Y + 34.5 * math.cos(r), B - 1.0)
        ln = 8 + (k * 7) % 13 + (8 if abs(a) > 110 else 0)
        m += glowing(tube([b, (b[0] * 1.02, b[1] + 0.4, b[2] - ln * 0.6), (b[0] * 0.99, b[1], b[2] - ln)],
                          [0.65, 0.5, 0.3], 3, UL_GLOW))
    return m


def _ul_cap_offerings():
    """The trolls' offerings on the cap: a thick rope knotted round the stem with its ends hanging, and four big bone
    charms and two stones on long cords from the brim, at the sides and back (never over the face)."""
    Y, B = UL_CAP_Y, UL_BRIM_Z
    m = _ul_ring(UL_CAP_Z + 9.0, 16.6, 14.0, 2.4, UL_ROPE, cy=Y, n=18, wob=0.7)
    m += _ul_ring(UL_CAP_Z + 12.0, 16.0, 13.4, 1.6, UL_ROPE_DARK, cy=Y, n=18, wob=-0.6)
    knot = (12.0, Y + 10.0, UL_CAP_Z + 9.0)
    m += sphere(knot, (3.4, 3.0, 3.0), 6, 3, UL_ROPE)
    for dx, ln in ((1.0, 11.0), (3.4, 8.0)):
        m += tube([knot, (knot[0] + dx, knot[1] + 1.6, knot[2] - ln)], [1.5, 1.1], 4, UL_ROPE)
    for k, a in enumerate((-80, 82, -132, 128, 180, -168)):
        r = math.radians(a)
        p = (44.6 * math.sin(r), Y + 35.0 * math.cos(r), B - 0.5)
        if k in (2, 5):
            m += tube([p, (p[0], p[1], p[2] - 7.0)], [0.7, 0.7], 3, UL_ROPE_DARK)
            m += _ul_stone((p[0], p[1], p[2] - 12.0), 5.2, UL_CAIRN_LIGHT if k == 2 else UL_CAIRN, k)
        else:
            m += _ul_charm(p, 5.0 + (k % 2) * 3.0, k % 3, 3.2)
    return m


def _ul_capped():
    m = _ul_cap() + _ul_cap_offerings()
    return m.rot("x", UL_CAP_TILT, about=(0, UL_CAP_Y, UL_CAP_Z))


# --- The body ---

def _ul_lower_mass():
    """The squat mass with the pale belly and throat sac blended into the olive (a mid band, spots and warts across
    the edge), the haunches folded at the sides, the big dark blotches and warts of the flanks and back."""
    m = column(UL_SECS, 14, UL_SKIN)
    m += _ul_belly()
    m += sphere((0, 25.0, 46.0), (25.0, 11.0, 6.4), 10, 4, UL_BELLY_MID)    # the throat sac under the jaw
    m += sphere((0, 27.0, 46.6), (18.0, 9.6, 4.6), 10, 4, UL_BELLY)
    for (a, z, r) in ((-34, 44, 3.2), (30, 45, 2.8), (6, 47, 2.2)):
        m += sphere(ul_on(z, a, 2.0), (r, r * 0.6, r * 0.8), 6, 3, UL_BELLY_MID)
    m += _ul_haunches()
    # Big dark blotches and big warts on the flanks and back: the broad olive needs a few marks that read.
    for (a, z, rx, rz) in ((-78, 40, 9.0, 7.0), (96, 30, 8.0, 9.0), (-128, 26, 10.0, 7.0), (140, 44, 8.0, 6.0),
                           (180, 30, 7.0, 6.0), (-160, 48, 6.0, 5.0), (70, 50, 6.0, 5.0)):
        c = ul_on(z, a, -1.4)
        m += sphere(c, (rx, rx, rz), 8, 3, UL_BLOTCH).rot("z", -a, about=c)
    for (a, z, r) in ((-64, 30, 3.0), (80, 40, 3.2), (118, 20, 3.4), (-142, 38, 3.6), (162, 22, 3.0), (-100, 16, 3.0),
                      (100, 52, 2.8), (-92, 50, 2.8)):
        m += sphere(ul_on(z, a, -0.4), (r, r, r * 0.8), 6, 3, UL_WART)
    return m


def _ul_belly():
    """The pale belly with a soft mid-tone edge round it, olive spots and warts across that edge, so it is skin and
    not a bib."""
    m = sphere((0, 16.0, 30.0), (32.0, 21.0, 24.0), 12, 6, UL_BELLY_MID)
    m += sphere((0, 18.4, 30.0), (26.0, 20.0, 20.0), 12, 6, UL_BELLY)
    for (x, z, r) in ((-24, 36, 5.0), (22, 22, 4.4), (-20, 16, 4.0), (25, 40, 3.8), (-8, 44, 3.4), (9, 12, 3.4),
                      (-29, 26, 4.2), (14, 33, 2.6), (-10, 26, 2.4)):
        y = _ul_belly_y(x, z)
        m += sphere((x, y - 0.4, z), (r, r * 0.5, r), 6, 3, UL_SKIN if r > 3.0 else UL_BELLY_MID)
    for (x, z, r) in ((-16, 22, 1.8), (6, 30, 1.6), (18, 30, 2.0), (-26, 40, 2.0), (12, 18, 1.6), (-2, 16, 1.5)):
        m += sphere((x, _ul_belly_y(x, z) - 0.2, z), (r, r, r * 0.8), 5, 3, UL_WART)
    return m


def _ul_belly_y(x, z):
    """How far forward the belly's front stands at x, z (the outer, mid-tone shell)."""
    u = (x / 32.0) ** 2 + ((z - 30.0) / 24.0) ** 2
    return 16.0 + 21.0 * math.sqrt(max(0.0, 1.0 - u))


def _ul_haunches():
    """The hind haunches folded at his sides and the hind feet splayed forward on the ground, knobbed toes."""
    m = Mesh()
    for side in (-1, 1):
        m += sphere((side * 36.0, -6.0, 18.0), (15.0, 24.0, 17.0), 10, 5, UL_SKIN)
        m += sphere((side * 38.0, -8.0, 26.0), (11.0, 16.0, 7.0), 8, 3, UL_SKIN_LIGHT)
        m += sphere((side * 39.0, 10.0, 4.0), (10.0, 14.0, 5.0), 8, 3, UL_SKIN_DARK)
        for k, dx in enumerate((-5.0, -1.0, 3.0, 7.0)):
            tip = (side * (39.0 + dx * 1.5), 24.0 - abs(dx) * 0.4, 1.6)
            m += cone((side * (39.0 + dx), 15.0, 3.8), tip, 2.4, 4, UL_SKIN_DARK)
            m += sphere(tip, (2.0, 2.0, 1.5), 5, 2, UL_WART)
    return m


def _ul_collar():
    """Where the harness meets in front: the two shoulder straps come down over the throat sac to a crude bone ring
    on his chest, a knot of rope through it and one big fang hung under it (the only charm in front)."""
    ring = ul_on(38.0, 6.0, 4.2)
    m = Mesh()
    for side in (-1, 1):
        s = [ul_on(44.0, side * 66.0, 1.6), ul_on(42.0, side * 40.0, 3.2), ul_on(39.5, side * 16.0, 4.2),
             (ring[0] + side * 3.0, ring[1], ring[2])]
        m += _ul_strap(s, 7.4 if side > 0 else 6.2, UL_HIDE if side > 0 else UL_HIDE_DARK)
    m += _ul_ring(0.0, 4.6, 4.6, 1.5, UL_BONE, n=10).rot("x", 90.0).move(ring[0], ring[1] + 1.4, ring[2])
    m += sphere((ring[0], ring[1] + 1.8, ring[2] - 0.4), (3.0, 2.2, 2.6), 6, 3, UL_ROPE_DARK)
    tip = (ring[0] + 1.6, ring[1] + 2.6, ring[2] - 15.0)
    m += tube([(ring[0], ring[1] + 2.0, ring[2] - 3.0), (ring[0] + 0.6, ring[1] + 2.4, ring[2] - 6.0)], [0.9, 0.9], 3, UL_ROPE)
    m += cone((ring[0] + 0.6, ring[1] + 2.4, ring[2] - 5.4), tip, 3.0, 5, UL_BONE)
    return m


def _ul_strap(pts, w=7.0, color=UL_HIDE):
    """A flat hide strap along pts (lying on the skin), with a dark edge."""
    m = tube(pts, [w / 2] * len(pts), 4, color, squash=0.32)
    return m


def _ul_harness():
    """The hide harness: a broad strap from the collar over each shoulder and down the back, crossing, to a belly
    band low round the haunches; bone pegs where the trolls nailed it, and their cairn stones lashed on: two on each
    shoulder and a stack at the small of the back."""
    m = Mesh()
    for side in (-1, 1):
        s = [ul_on(44.0, side * 66.0, 1.6), ul_on(47.0, side * 100.0, 1.8), ul_on(43.0, side * 140.0, 1.8),
             ul_on(32.0, side * 172.0, 2.0), ul_on(22.0, -side * 150.0, 2.2), ul_on(18.0, -side * 118.0, 2.4)]
        m += _ul_strap(s, 7.4, UL_HIDE if side > 0 else UL_HIDE_DARK)
        for p in (s[1], s[3]):
            m += sphere(p, (1.4, 1.4, 1.4), 4, 2, UL_BONE)
    band = [ul_on(17.0, a, 2.8) for a in range(-112, -250, -12)]
    m += _ul_strap(band, 6.0, UL_HIDE_DARK)
    for side in (-1, 1):
        p = ul_on(49.0, side * 118.0, 0.0)
        m += _ul_cairn(p[0], p[1], p[2] - 2.0, (11.0, 7.6) if side < 0 else (9.6, 6.4), seed=side + 2)
        m += tube([(p[0] - 6, p[1] - 1, p[2] + 2.0), (p[0] + 6, p[1] + 1, p[2] + 2.0)], [1.7, 1.7], 4, UL_ROPE_DARK)
    p = ul_on(20.0, 180.0, 1.0)
    m += _ul_cairn(p[0], p[1] - 2.0, p[2] - 3.0, (12.4, 9.0, 6.4), seed=1)
    m += tube([ul_on(27.0, 160.0, 2.4), (p[0], p[1] - 9.0, p[2] + 4.0), ul_on(27.0, -160.0, 2.4)], [1.4] * 3, 4, UL_ROPE_DARK)
    # A hide patch nailed with bone pegs over the weapon-side flank.
    p = ul_on(34.0, -UL_PLANTED * 72.0, 0.8)
    m += box(p, (11.0, 1.6, 13.0), UL_HIDE, top_scale=(0.8, 1.1)).rot("z", UL_PLANTED * 72.0, about=p)
    for dz in (-4.6, 4.6):
        m += sphere((p[0], p[1], p[2] + dz), (1.3, 1.3, 1.3), 4, 2, UL_BONE)
    return m


def _ul_crystals():
    """The cyan cave crystal down his back: a ridge down the spine below the cap and a cluster breaking out of each back
    shoulder, out and up past the flanks so it shows beside the cap from every side. The one bold back shape."""
    m = Mesh()
    spikes = [(0, 50, 30, 0.0, 0.75, 7.0), (-12, 38, 24, -0.3, 0.6, 5.6), (12, 34, 22, 0.3, 0.6, 5.2)]
    for side in (-1, 1):
        spikes += [(side * 52, 56, 38, side * 0.8, 0.75, 7.6), (side * 66, 50, 28, side * 0.95, 0.45, 6.0),
                   (side * 42, 60, 26, side * 0.5, 0.9, 5.4)]
    for k, (a, z, ln, out, up, r) in enumerate(spikes):
        x, yb, _ = ul_on(z, 180 + a, -1.5)
        tip = (x + out * ln, yb - ln * 0.45, z + up * ln)
        m += glowing(cone((x, yb, z - 2.0), tip, r, 6, UL_GLOW_DEEP if k % 3 == 1 else UL_GLOW))
        m += glowing(cone(((x + tip[0]) / 2, (yb + tip[1]) / 2, (z + tip[2]) / 2), tip, r * 0.42, 6, UL_GLOW_HOT))
    return m


# The planted foreleg on the off side (x on that side): shoulder, elbow and wrist.
UL_SH, UL_EL, UL_WR = (25.0, 22.0, 40.0), (31.0, 35.0, 22.0), (27.0, 42.0, 5.0)


def _ul_at(p, side):
    return (side * p[0], p[1], p[2])


def _ul_upper_foreleg(side):
    """The planted foreleg from the shoulder to the elbow."""
    sh, el = _ul_at(UL_SH, side), _ul_at(UL_EL, side)
    m = sphere(sh, (10.0, 9.0, 10.0), 8, 4, UL_SKIN)
    m += tube([sh, el], [9.0, 7.8], 8, UL_SKIN)
    m += sphere(el, (8.2, 7.8, 7.2), 7, 4, UL_SKIN_LIGHT)
    return m


def _ul_forearm(side):
    """The planted forearm and hand: down from the elbow to a broad hand flat on the ground, three thick knobbed
    fingers splayed forward and a thumb, wrapped in troll rope with a bone toggle tied in."""
    m = Mesh()
    el, wr = _ul_at(UL_EL, side), _ul_at(UL_WR, side)
    m += tube([el, wr], [7.6, 6.2], 8, UL_SKIN)
    m += sphere((wr[0], wr[1] + 2.0, 2.6), (8.4, 7.4, 3.0), 8, 3, UL_SKIN_DARK)
    for k, a in enumerate((-46, -6, 34)):
        r = math.radians(a)
        tip = (wr[0] + side * 11.0 * math.sin(r), wr[1] + 2.0 + 11.0 * math.cos(r), 1.4)
        m += cone((wr[0] + side * 3.0 * math.sin(r), wr[1] + 3.0, 2.6), tip, 2.8, 5, UL_SKIN)
        m += sphere(tip, (2.5, 2.5, 1.8), 5, 3, UL_WART)
    tb = (wr[0] - side * 8.0, wr[1] + 4.0, 1.8)
    m += cone((wr[0] - side * 3.0, wr[1] + 1.0, 2.8), tb, 2.4, 5, UL_SKIN)
    m += sphere(tb, (2.1, 2.1, 1.6), 5, 3, UL_WART)
    for k, t in enumerate((0.2, 0.36)):
        c = tuple(el[i] + (wr[i] - el[i]) * t for i in range(3))
        m += sphere(c, (8.4, 8.4, 2.4), 9, 2, UL_ROPE if k == 0 else UL_ROPE_DARK)
    c = tuple(el[i] + (wr[i] - el[i]) * 0.28 for i in range(3))
    m += cone((c[0] + side * 6.0, c[1] + 2.0, c[2]), (c[0] + side * 9.0, c[1] + 3.0, c[2] - 7.0), 1.7, 4, UL_BONE)
    return m


def _ul_ground():
    """The mass where it meets the ground, for the legs canvas (the body canvas ends there): the bottom of the mass,
    the belly's foot, the haunches and hind feet, and the planted forearm and hand."""
    g = column([s for s in UL_SECS if s[0] <= 32] + [(36,) + _ul_sec(36)], 14, UL_SKIN)
    g += _ul_belly().scale(1.0, 1.0, 0.6, about=(0, 0, 8.0))
    g += _ul_haunches()
    return g + _ul_forearm(UL_PLANTED)


def ulgrim_body():
    """A plain core under the chest piece, which carries the whole mass (the race body canvas cannot grow)."""
    return H.torso(UL_SKIN_DARK, pad=-1.0)


def ulgrim_arm():
    """A thick toad foreleg: a heavy upper leg, a forearm with a pale underside, and a broad hand with three thick
    knobbed fingers and a thumb round the grip."""
    m = sphere((0, 0, -1.0), (7.8, 7.8, 6.8), 8, 4, UL_SKIN)
    m += tube([(0, 0, -2.0), (0, 0.8, -10.0), (0, 1.4, -16.5)], [7.4, 6.6, 6.0], 8, UL_SKIN)
    m += sphere((0, 4.0, -9.0), (4.8, 2.8, 4.8), 6, 3, UL_BELLY_MID)
    m += sphere((-3.8, -3.6, -6.0), (2.4, 2.0, 2.2), 5, 3, UL_WART)
    m += H.fist(UL_SKIN_DARK, grow=2.4)
    for k, a in enumerate((-40, 0, 40)):
        r = math.radians(a)
        b = (3.2 * math.sin(r), 3.8, FIST_Z - 0.4)
        tip = (7.6 * math.sin(r), 7.4 + 2.6 * math.cos(r), FIST_Z - 3.0)
        m += cone(b, tip, 2.3, 5, UL_SKIN)
        m += sphere(tip, (2.1, 2.1, 1.8), 5, 3, UL_WART)
    return m


def ulgrim_legs(frame):
    """His hind legs, thick and short, mostly under the mass; toes that waddle out under the belly as he walks."""
    def per_leg(side):
        thigh = thigh_tube(side, 9.0, 7.8, UL_SKIN)
        shin = shin_tube(side, 7.4, 6.0, UL_SKIN_DARK)
        foot = Mesh()
        foot += sphere((0, 0.6, -1.4), (6.0, 5.0, 3.0), 7, 3, UL_SKIN)
        for a in (-40, 0, 40):
            r = math.radians(a)
            tip = (5.6 * math.sin(r), 0.6 + 4.6 * math.cos(r), -2.2)
            foot += cone((0, 2.0, -1.6), tip, 2.4, 4, UL_SKIN_DARK)
            foot += sphere(tip, (1.8, 1.8, 1.3), 4, 2, UL_WART)
        return thigh, shin, foot
    hips = column([(HIP_Z - 5, 13.0, 10.0, 0, 0), (HIP_Z + 4, 13.0, 10.0, 0, 0)], 8, UL_SKIN)
    return legs_piece(frame, per_leg, hips)


def ulgrim_peak():
    """The helm: his head from below the eyes up (covering the troll head), the face and eyes, and the cap with the
    trolls' offerings (a wide canvas: armor.WIDE). Also the back's crystals and the harness stones where they stand
    above the helm canvas's bottom edge, which the head shell would hide on the chest."""
    m = _ul_upper_mass() + _ul_face() + _ul_eyes() + _ul_harness() + _ul_crystals() + _ul_capped()
    return _ul_head(m.move(0, UL_BACK, 0))


def ulgrim_cliff():
    """The chest: the whole squat mass, the face again under the helm, the planted foreleg's upper half on the off
    side, the trolls' collar and harness and the crystal ridge (a wide canvas: armor.WIDE)."""
    m = _ul_lower_mass() + _ul_brow() + _ul_face() + _ul_upper_foreleg(UL_PLANTED) + _ul_forearm(UL_PLANTED)
    m += _ul_collar() + _ul_harness()
    m += _ul_crystals()
    return _ul_body(m.move(0, UL_BACK, 0))


def ulgrim_cairns():
    """Troll rope wrapped round the forelegs, uneven, a bone toggle and a pebble tied in."""
    m = ulgrim_arm()
    for k, z in enumerate((-4.6, -7.0, -12.6, -14.8)):
        m += tube([(0, 0.8, z), (0, 0.9, z - 1.4)], [7.8 - k * 0.3, 7.6 - k * 0.3], 8, UL_ROPE if k % 2 == 0 else UL_ROPE_DARK)
    m += cone((6.2, 3.6, -7.0), (9.0, 4.0, -2.6), 1.6, 4, UL_BONE)
    m += _ul_stone((-6.6, 2.4, -15.0), 3.0, UL_CAIRN, 3)
    return m


def ulgrim_foothills(frame):
    """The pants: his hind legs and the mass where it meets the ground (the body canvas ends there; a wide canvas:
    armor.WIDE)."""
    return ulgrim_legs(frame) + _ul_body(_ul_ground().move(0, UL_BACK, 0))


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
