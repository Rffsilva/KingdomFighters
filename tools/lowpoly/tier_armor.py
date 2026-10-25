"""The gear tiers' armor sets (docs/design/equipment-and-loot.md, Gear tiers):
tiers 1, 3 and 4 of every archetype but the Barbarian (whose sets are in
armor.py), built on the tier 2 sets' shapes with their own colors and
add-ons. Tier 1 is plain and worn, tier 3 grand, tier 4 legendary (glowing).
armor.py merges SETS, DYES and HIDE_HAIR from here.
"""
import math

import numpy as np

from armor import *  # noqa: F401,F403 (the shapes, the tier 2 builders and their colors)
from armor import _cut_front
from mesh import rgb


# --- Helpers ---

def swap(m, mapping):
    """The mesh with its colors swapped: {old: new}, new a color, (color,
    glow) or None to drop those triangles."""
    m = m.copy()
    src = m.cols[:, :3].copy()
    keep = np.ones(len(src), bool)
    for old, new in mapping.items():
        mask = np.all(np.abs(src - np.array(rgb(old)[:3], float)) < 0.5, axis=1)
        glow = None
        if isinstance(new, tuple):
            new, glow = new
        if new is None:
            keep &= ~mask
            continue
        m.cols[mask] = rgb(new)
        if glow is not None:
            m.glow[mask] = glow
    return Mesh(m.tris[keep], m.cols[keep], m.glow[keep], m.hold[keep])


def lit(m):
    """The mesh, glowing (unshaded)."""
    m = m.copy()
    m.glow[:] = True
    return m


def dots(points, r, color, glow=True):
    """Small gems or stars at each point."""
    m = Mesh()
    for p in points:
        m += sphere(p, r, 4, 2, color, glow=glow)
    return m


def around(z, rx, ry, n, phase=0.0, cy=0.0):
    """n points around a ring at height z."""
    return [(rx * math.sin(phase + 2 * math.pi * k / n), cy + ry * math.cos(phase + 2 * math.pi * k / n), z)
            for k in range(n)]


def feathers(base, direction, n, color, length=6.0, spread=14.0, r=1.4, tip=None, seed=0):
    """A fan of feathers (flat cones) from `base` along `direction` (a
    (dx, dz) in the x-z plane), spread over `spread` degrees."""
    m = Mesh()
    a0 = math.atan2(direction[1], direction[0])
    for k in range(n):
        a = a0 + math.radians(spread * (k / max(n - 1, 1) - 0.5))
        end = (base[0] + math.cos(a) * length, base[1] - 0.4 * k, base[2] + math.sin(a) * length)
        m += cone(base, end, r, 3, tip if tip and k % 2 else color, squash=0.35)
    return m.jitter(0.15, seed)


def halo(z, r, color, cy=-6.0, n=14, thick=0.9):
    """A glowing ring behind and above the head."""
    m = Mesh()
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        m += tube([(r * math.cos(a0), cy, z + r * math.sin(a0)), (r * math.cos(a1), cy, z + r * math.sin(a1))],
                  [thick, thick], 4, color)
    m.glow[:] = True
    return m


def page(center, w, h, color, tilt=0.0, turn=0.0):
    """A loose page floating at `center`."""
    p = slab([(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)], 0.5, color, axis="y", inset=0.0)
    return p.rot("x", tilt).rot("z", turn).move(*center)


# --- Wizard: Apprentice (grey patched wool, a floppy hat), Archmage (midnight
# blue, a starred hat, rune bands floating round the robe), Starweaver (a
# night sky of constellations, crystal shards orbiting the shoulders) ---

APP_GREY = "#7c7870"
APP_GREY_DARK = "#5a5650"
APP_GREY_LIGHT = "#9c978c"
APP_PATCH = "#6e5a44"
APP_PATCH_2 = "#5c6a5a"
MIDNIGHT = "#28307a"
MIDNIGHT_DARK = "#1a1f52"
MIDNIGHT_LIGHT = "#4450a8"
RUNE_GLOW = "#9fd8ff"
NIGHT = "#262a58"
NIGHT_DARK = "#181a3c"
NIGHT_LIGHT = "#3c4488"
STAR = "#fff2c0"
SHARD = "#b8e8ff"


def _floppy_hat(color, band, extra=None):
    rx, ry = H.skull_radius(hz(2.0), 2.4)
    m = column([(hz(1.0), rx + 8.0, ry + 8.0, 0, -0.4), (hz(2.2), rx + 5.5, ry + 5.5, 0, -0.4),
                (hz(3.0), rx, ry, 0, -0.4)], 10, color)
    m += helm_shell(2.4, hz(2.0), color)
    m += ring_band(hz(3.0), hz(4.8), rx - 0.4, ry - 0.4, band, n=10, cy=-0.4)
    # The cone, slumped over to one side.
    path = [(0, -0.6, hz(4)), (0.5, -1.5, hz(10)), (3.0, -3.0, hz(15)), (8.0, -5.0, hz(16)), (12.0, -6.0, hz(12))]
    m += tube(path, [rx - 0.5, 6.4, 4.0, 2.2, 0.0], 8, color)
    return m


def apprentice_helm():
    m = _floppy_hat(APP_GREY, ROPE_TAN)
    m += box(on_skull(30, hz(8), 3.2), (4.0, 1.0, 3.6), APP_PATCH).rot("z", -30, about=on_skull(30, hz(8), 3.2))
    return m


def apprentice_chest():
    m = swap(arcane_robe(), {VIOLET: APP_GREY, VIOLET_DARK: ROPE_TAN, VIOLET_LIGHT: APP_GREY_LIGHT,
                             GOLD: APP_GREY_DARK, CRYSTAL: None})
    m += box(front(40, 1.6, -5), (4.6, 1.0, 4.0), APP_PATCH).rot("y", 8, about=front(40, 1.6, -5))
    m += box((6.0, 13.2, 16.0), (4.0, 1.0, 3.6), APP_PATCH_2)
    return m


def apprentice_gloves():
    return swap(spellweave_gloves(), {VIOLET: APP_GREY, VIOLET_LIGHT: APP_GREY_LIGHT, GOLD: ROPE_TAN, CRYSTAL: None})


def apprentice_pants(frame):
    return swap(arcane_leggings(frame), {VIOLET: APP_GREY, VIOLET_DARK: APP_GREY_DARK, GOLD: APP_PATCH})


def archmage_helm():
    m = swap(wizard_hat(), {VIOLET: MIDNIGHT, CRYSTAL: (RUNE_GLOW, True)})
    # Gold stars up the cone and a glowing rune band round the brim.
    for k, (dy, z) in enumerate(((1.0, hz(13)), (-1.0, hz(18)), (-5.0, hz(22)))):
        m += sun((2.0 + k, 5.0 + dy - k * 2.2, z), 1.6, GOLD, rays=4)
    rx, ry = H.skull_radius(hz(2.0), 2.4)
    for p in around(hz(1.4), rx + 7.4, ry + 7.4, 12, cy=-0.4):
        m += box(p, (1.4, 1.4, 0.6), RUNE_GLOW, glow=True)
    return m


def archmage_chest():
    m = swap(arcane_robe(), {VIOLET: MIDNIGHT, VIOLET_DARK: MIDNIGHT_DARK, VIOLET_LIGHT: MIDNIGHT_LIGHT,
                             CRYSTAL: (RUNE_GLOW, True)})
    for side in (-1, 1):
        m += pauldron(side, MIDNIGHT_LIGHT, 0.8, GOLD, layers=2)
    # Two bands of runes floating round the robe.
    for z, r, n in ((38.0, 16.5, 14), (20.0, 19.0, 16)):
        for k, p in enumerate(around(z, r, r * 0.74, n, phase=0.2)):
            m += box(p, (1.6, 1.6, 1.0 + (k % 2) * 0.8), RUNE_GLOW, glow=True)
    m += sun(front(45, 2.0), 2.4, GOLD, rays=4)
    return m


def archmage_gloves():
    m = swap(spellweave_gloves(), {VIOLET: MIDNIGHT, VIOLET_LIGHT: MIDNIGHT_LIGHT, CRYSTAL: (RUNE_GLOW, True)})
    for p in around(-11.5, 6.4, 6.4, 6):
        m += box(p, (1.2, 1.2, 1.2), RUNE_GLOW, glow=True)
    return m


def archmage_pants(frame):
    return swap(arcane_leggings(frame), {VIOLET: MIDNIGHT, VIOLET_DARK: MIDNIGHT_DARK})


def starweaver_helm():
    rx, ry = H.skull_radius(hz(0), 3.2)
    rings = [ring(0, -1.0, NECK_Z - 2, 13.5, 9.5, 10), ring(0, -1.4, hz(-6), rx + 0.6, ry + 0.4, 10),
             ring(0, -1.0, hz(2), rx + 0.4, ry + 0.2, 10), ring(0, -1.2, hz(9), rx - 1.2, ry - 1.4, 10),
             ring(0, -2.4, hz(15), 4.2, 4.2, 10), [(0, -6.0, hz(19))]]
    m = _cut_front(loft(rings, NIGHT, cap_bottom=False), hz(-6.5), hz(5.5), 54)
    m += column([(NECK_Z - 2.2, 13.6, 9.6, 0, -1.0), (NECK_Z - 0.6, 13.0, 9.2, 0, -1.0)], 10, NIGHT_LIGHT)
    # A crescent and star diadem, and stars sewn into the hood.
    m += tube([on_skull(-28, hz(7.5), 3.4), on_skull(0, hz(9.5), 3.6), on_skull(28, hz(7.5), 3.4)], [0.9] * 3, 4,
              GOLD)
    m += sphere(on_skull(0, hz(10.5), 4.6), (1.6, 1.0, 1.6), 4, 2, STAR, glow=True)
    m += dots([on_skull(a, z, 3.6) for a, z in ((70, hz(4)), (110, hz(9)), (-80, hz(6)), (-130, hz(11)),
                                                   (160, hz(3)), (-170, hz(8)))], 0.8, STAR)
    return m


def starweaver_chest():
    m = swap(arcane_robe(), {VIOLET: NIGHT, VIOLET_DARK: NIGHT_DARK, VIOLET_LIGHT: NIGHT_LIGHT,
                             CRYSTAL: (STAR, True)})
    # Constellations over the robe: stars joined by faint lines.
    for pts in (((-6, 46), (-3, 41), (-7, 36), (-2, 32)), ((5, 22), (8, 18), (4, 15), (9, 13))):
        ps = [front(z, 1.8, x) if z > HIP_Z else (x, 13.4, z) for x, z in pts]
        m += dots(ps, 0.8, STAR)
        for a, b in zip(ps, ps[1:]):
            m += tube([a, b], [0.25, 0.25], 3, NIGHT_LIGHT)
    # Crystal shards orbiting the shoulders.
    for side in (-1, 1):
        for k in range(3):
            a = math.radians(40 + k * 50)
            c = (side * (SHOULDER_X + 3 + 4 * math.sin(a)), 4 * math.cos(a) - 2, SHOULDER_Z + 6 + k * 2.5)
            m += lit(cone((c[0], c[1], c[2] - 2.4), (c[0], c[1], c[2] + 2.4), 1.3, 4, SHARD).rot("y", side * 20,
                                                                                             about=c))
        m += pauldron(side, NIGHT_LIGHT, 0.75, GOLD, layers=1)
    return m


def starweaver_gloves():
    m = swap(spellweave_gloves(), {VIOLET: NIGHT, VIOLET_LIGHT: NIGHT_LIGHT, CRYSTAL: (STAR, True)})
    m += dots([(1.5, 5.4, -4.0), (-1.0, 5.8, -8.0), (0.5, 5.2, -12.5)], 0.6, STAR)
    return m


def starweaver_pants(frame):
    m = swap(arcane_leggings(frame), {VIOLET: NIGHT, VIOLET_DARK: NIGHT_DARK})
    return m


# --- Cleric: Acolyte (plain linen and rope), Hierophant (a striped nemes, a
# broad gold collar, a kilt), Sun Pontiff (a tall gold mitre, a halo, sun rays
# on the cloth) ---

ACOLYTE = "#d4c8aa"
ACOLYTE_DARK = "#b0a284"
ACOLYTE_ROPE = "#9a7a4a"
WOOD_SUN = "#8a5a34"
NEMES = "#efe9da"
LAPIS = "#2c4c9a"
LAPIS_DARK = "#1e3470"
PONTIFF = "#f4efe2"
PONTIFF_GOLD = "#f0c254"
PONTIFF_RED = "#b0202e"
SUNFIRE = "#ffe08a"


def acolyte_helm():
    return swap(runescribe_cowl(), {INKBLUE: ACOLYTE, PARCH: ACOLYTE_ROPE, GOLD: None})


def acolyte_chest():
    m = swap(dawn_chasuble(), {IVORY: ACOLYTE, IVORY_DARK: ACOLYTE_DARK, STOLE: ACOLYTE_DARK, GOLD: ACOLYTE_ROPE,
                               DAWN: WOOD_SUN})
    return m


def acolyte_gloves():
    return swap(votive_gloves(), {IVORY: ACOLYTE, GOLD: ACOLYTE_ROPE})


def acolyte_pants(frame):
    return swap(hallowed_cassock(frame), {IVORY: ACOLYTE, IVORY_DARK: ACOLYTE_DARK, STOLE: ACOLYTE_ROPE,
                                          "#d8cba8": ACOLYTE_ROPE})


def hierophant_helm():
    """A striped nemes headdress, its lappets down over the shoulders, and a
    gold sun disc on the brow."""
    m = helm_shell(2.2, hz(-1.0), NEMES)
    rx, ry = H.skull_radius(hz(0), 2.4)
    for k in range(4):
        z = hz(9 - k * 3)
        r = H.skull_radius(z, 2.5)
        m += ring_band(z - 0.6, z + 0.6, r[0], r[1], LAPIS, n=10, cy=-0.4)
    m += ring_band(hz(-1.0), hz(1.2), rx + 0.4, ry + 0.4, PONTIFF_GOLD, n=10, cy=-0.4)
    for side in (-1, 1):
        x = side * (rx + 1.0)
        for k in range(5):
            m += box((x, 1.0, hz(-2.5) - k * 3.0), (3.2, 6.8, 3.0), NEMES if k % 2 else LAPIS,
                     top_scale=(1.0, 1.0)).rot("z", side * -6, about=(x, 0, hz(-2)))
    m += box((0, -ry, hz(-6)), (rx * 1.4, 2.4, 10), NEMES)
    m += sun((0, ry + 1.4, hz(3.0)), 2.6, PONTIFF_GOLD, rays=8)
    m += sphere((0, ry + 2.2, hz(3.0)), 1.2, 4, 2, PONTIFF_RED)
    return m


def hierophant_chest():
    m = torso(NEMES, pad=1.1)
    # The broad collar: rows of gold and lapis.
    for k, c in enumerate((PONTIFF_GOLD, LAPIS, PONTIFF_GOLD)):
        z = SHOULDER_Z + 1.5 - k * 2.4
        m += column([(z - 1.6, 13.0 - k * 0.9, 9.2 - k * 0.5, 0, 0.6), (z + 0.8, 11.0 - k * 0.6, 8.0 - k * 0.4, 0, 0.4)],
                    12, c)
    m += torso_band(HIP_Z + 2.5, HIP_Z + 5.0, 1.9, PONTIFF_GOLD)
    m += box(front(HIP_Z + 1.0, 2.2), (4.0, 1.2, 9.0), LAPIS)
    m += sun(front(40, 1.8), 3.0, PONTIFF_GOLD, rays=8)
    for side in (-1, 1):
        m += pauldron(side, PONTIFF_GOLD, 0.7, LAPIS, layers=1)
    return m


def hierophant_gloves():
    m = arm_sleeve(NEMES, (6.0, 5.4))
    m += forearm(SKIN, (4.8, 4.4))
    for k, c in enumerate((PONTIFF_GOLD, LAPIS, PONTIFF_GOLD)):
        m += cuff(-10.0 - k * 2.0, 5.0, c, 2.0, 0.2)
    m += fist(SKIN, 0.0)
    return m


def hierophant_pants(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 6.4, 5.2, SKIN)
        shin = shin_tube(side, 5.0, 4.1, SKIN)
        shin += shin_tube(side, 5.2, 5.0, PONTIFF_GOLD, z0=ANKLE_Z + 3, z1=ANKLE_Z + 1.4)
        foot = boot_mesh("#c8a070", (7.8, 10.6, 3.8))
        return thigh, shin, foot
    hips = H.pelvis(NEMES, 1.2)
    hips += skirt(HIP_Z + 4, KNEE_Z + 2, (12.6, 8.8), (15.4, 11.4), NEMES, n=10)
    hips += box((0, 10.6, HIP_Z - 4), (6.0, 1.2, 14.0), LAPIS, top_scale=(0.8, 1.0))
    hips += ring_band(HIP_Z + 3, HIP_Z + 5, 12.8, 9.0, PONTIFF_GOLD)
    return legs_piece(frame, per_leg, hips)


def sun_pontiff_helm():
    m = swap(dawn_mitre(), {IVORY: PONTIFF_GOLD, GOLD: PONTIFF, DAWN: (SUNFIRE, True), STOLE: PONTIFF_RED})
    m += halo(hz(9), 15.0, SUNFIRE, cy=-9.0, n=16, thick=1.0)
    for k in range(12):
        a = 2 * math.pi * k / 12
        m += lit(cone((15.5 * math.cos(a), -9.0, hz(9) + 15.5 * math.sin(a)),
                      (19.5 * math.cos(a), -9.0, hz(9) + 19.5 * math.sin(a)), 1.1, 3, SUNFIRE))
    return m


def sun_pontiff_chest():
    m = swap(dawn_chasuble(), {IVORY: PONTIFF, IVORY_DARK: PONTIFF_GOLD, STOLE: PONTIFF_RED, GOLD: PONTIFF_GOLD,
                               DAWN: (SUNFIRE, True)})
    # Sun rays woven down the cloth from the chest's sun.
    c = front(46, 2.0)
    for k in range(7):
        a = math.radians(-150 + k * 20)
        end = (c[0] + 12 * math.cos(a), c[1] - 0.4, c[2] + 12 * math.sin(a))
        m += tube([c, end], [0.8, 0.2], 3, PONTIFF_GOLD)
    m += lit(sun(c, 4.0, SUNFIRE, rays=12))
    return m


def sun_pontiff_gloves():
    m = swap(votive_gloves(), {IVORY: PONTIFF, GOLD: PONTIFF_GOLD})
    m += sphere((0, 5.6, -10.0), (1.6, 1.0, 1.6), 4, 2, SUNFIRE, glow=True)
    return m


def sun_pontiff_pants(frame):
    m = swap(hallowed_cassock(frame), {IVORY: PONTIFF, IVORY_DARK: PONTIFF_GOLD, STOLE: PONTIFF_RED,
                                       "#d8cba8": PONTIFF_GOLD})
    return m


# --- Ranger: Poacher (drab hood and patched leather), Falconer (a hooded
# falconer's helm with a beak, a feathered mantle, one great gauntlet),
# Stormfeather (an eagle's head helm, a feather cloak, lightning) ---

POACH = "#5c5a3a"
POACH_DARK = "#403e28"
POACH_LIGHT = "#7a7652"
POACH_LEATHER = "#6a4a30"
FALCON = "#7a5534"
FALCON_DARK = "#54391f"
FALCON_CREAM = "#e8dcc0"
BEAK = "#d8b048"
STORM = "#2c3e6a"
STORM_DARK = "#1c2848"
STORM_LIGHT = "#4a62a0"
EAGLE_WHITE = "#f2eee4"
LIGHTNING = "#bfe8ff"


def poacher_helm():
    return swap(shadowweave_cowl(), {SHADOW: POACH, SHADOW_DARK: POACH_DARK, FROST: POACH_LEATHER})


def poacher_chest():
    m = swap(leather_jerkin(), {LEATHER: POACH_LEATHER, LEATHER_DARK: POACH_DARK, LEATHER_LIGHT: POACH_LIGHT})
    # A short drab cape and a rabbit pelt at the belt.
    m += cape(POACH, top=SHOULDER_Z + 1.5, bottom=34.0, spread=0.5, rows=3, cols=5, seed=21)
    m += sphere((-9.0, 7.0, HIP_Z - 2.0), (2.4, 2.0, 4.0), 5, 3, "#9a8a70").jitter(0.4, 3)
    return m


def poacher_gloves():
    return swap(leather_gloves(), {LEATHER: POACH_LEATHER, LEATHER_DARK: POACH_DARK, LEATHER_LIGHT: POACH_LIGHT})


def poacher_pants(frame):
    return swap(leather_trousers(frame), {LEATHER: POACH, LEATHER_DARK: POACH_DARK, LEATHER_LIGHT: POACH_LIGHT})


def falconer_helm():
    """A falconer's hood made a helm: leather over the crown, a hooked beak
    over the brow, cream feathers at the cheeks and a plume on top."""
    m = helm_shell(2.0, hz(-1.5), FALCON)
    rx, ry = H.skull_radius(hz(1.0), 2.2)
    m += ring_band(hz(-1.5), hz(0.5), rx + 0.4, ry + 0.4, FALCON_DARK, n=10, cy=-0.4)
    brow = on_skull(0, hz(5.5), 2.0)
    m += tube([brow, (0, brow[1] + 3.0, brow[2] - 1.0), (0, brow[1] + 3.8, brow[2] - 4.4)], [2.6, 1.8, 0.0], 5, BEAK)
    for side in (-1, 1):
        m += feathers(on_skull(side * 70, hz(0), 2.0), (side * 0.3, -1), 4, FALCON_CREAM, length=7, spread=30,
                      r=1.6, tip=FALCON, seed=4 + side)
        m += sphere(on_skull(side * 22, hz(4.5), 2.4), (1.0, 0.6, 0.8), 4, 2, "#e8b24a", glow=True)
    m += tube([(0, -1.0, SKULL_TOP + 1.5), (0, -4.0, SKULL_TOP + 6.0), (0, -9.0, SKULL_TOP + 7.0)], [1.6, 2.0, 0.2],
              4, FALCON_CREAM)
    return m


def falconer_chest():
    m = swap(duelist_doublet(), {TEAL: FALCON, TEAL_DARK: FALCON_DARK, WINE: FALCON_DARK, RUFF: FALCON_CREAM,
                                 SILVER: BEAK})
    # A mantle of feathers over the shoulders, in rows.
    for row in range(3):
        z = SHOULDER_Z + 2.5 - row * 3.2
        for k in range(14):
            a = math.radians(-120 + k * (240 / 13))
            r = 13.0 + row * 1.2
            base = (math.sin(a) * r, math.cos(a) * r * 0.66, z)
            tip = (math.sin(a) * (r + 1.5), math.cos(a) * (r * 0.66 + 1.0), z - 5.5)
            m += cone(base, tip, 1.8, 3, FALCON_CREAM if (k + row) % 2 else FALCON, squash=0.4)
    return m


def falconer_gloves():
    """The falconer's great gauntlet, flared to the elbow."""
    m = arm_sleeve(FALCON)
    m += forearm(FALCON_DARK, (5.6, 5.0))
    m += cuff(-6.5, 6.8, FALCON_DARK, 4.0, 2.0) + cuff(-6.0, 8.2, FALCON_CREAM, 0.6, 0.2)
    m += fist(FALCON_DARK, 0.9)
    m += feathers((4.0, 1.0, -8.0), (1, -0.6), 3, FALCON_CREAM, length=5, spread=24, r=1.1, seed=5)
    return m


def falconer_pants(frame):
    return swap(duelist_breeches(frame), {TEAL: FALCON, BLACK_LEATHER: FALCON_DARK})


def stormfeather_helm():
    """An eagle's head helm: white feathers over the crown, a gold beak over
    the brow, glowing eyes and a crest sweeping back."""
    m = helm_shell(2.4, hz(-2.5), EAGLE_WHITE)
    rx, ry = H.skull_radius(hz(1.0), 2.6)
    m += ring_band(hz(-2.5), hz(-0.5), rx + 0.6, ry + 0.6, STORM, n=10, cy=-0.4)
    brow = on_skull(0, hz(6.0), 2.4)
    m += tube([brow, (0, brow[1] + 4.0, brow[2] - 0.6), (0, brow[1] + 5.4, brow[2] - 5.6)], [3.0, 2.2, 0.0], 6,
              PONTIFF_GOLD)
    for side in (-1, 1):
        m += sphere(on_skull(side * 26, hz(5.0), 2.6), (1.2, 0.7, 0.9), 4, 2, LIGHTNING, glow=True)
        m += feathers(on_skull(side * 80, hz(2), 2.4), (side * 0.2, -1), 5, EAGLE_WHITE, length=8, spread=34,
                      r=1.8, tip=STORM_LIGHT, seed=8 + side)
    for k in range(5):
        a = math.radians(170 + (k - 2) * 12)
        base = on_skull(math.degrees(a) % 360 if k else 180, hz(9 - k), 2.2)
        m += cone(base, (base[0] * 1.3, base[1] - 10 - k, base[2] + 6 - k * 1.5), 2.0, 3, STORM_LIGHT if k % 2 else
                  EAGLE_WHITE, squash=0.4)
    return m


def stormfeather_chest():
    m = torso(STORM, pad=1.1)
    m += torso_band(HIP_Z + 2.5, HIP_Z + 5.0, 1.9, PONTIFF_GOLD)
    for k in range(4):
        m += box(front(36 + k * 4, 1.4), (1.6, 1.0, 1.6), PONTIFF_GOLD)
    # A lightning bolt down the front.
    bolt = [front(48, 1.8, -3), front(43, 1.8, 2), front(41, 1.8, -2), front(35, 1.8, 3)]
    m += lit(tube(bolt, [0.8] * 4, 3, LIGHTNING))
    # The feather cloak, white over blue, and feathered pauldrons.
    m += cape(STORM_DARK, bottom=8.0, spread=1.2, back=1.1, seed=13)
    for row in range(2):
        z = SHOULDER_Z + 1.5 - row * 4
        for k in range(12):
            a = math.radians(95 + k * (170 / 11))
            r = 13.6 + row
            base = (math.sin(a) * r, math.cos(a) * 9.2 - 0.5, z)
            m += cone(base, (math.sin(a) * (r + 3), math.cos(a) * 11 - 0.5, z - 12), 2.2, 3,
                      EAGLE_WHITE if (k + row) % 2 else STORM_LIGHT, squash=0.35)
    for side in (-1, 1):
        m += feathers((side * (SHOULDER_X + 1), 0, SHOULDER_Z + 3), (side, -0.4), 4, EAGLE_WHITE, length=8,
                      spread=50, r=2.0, tip=STORM_LIGHT, seed=2 + side)
    return m


def stormfeather_gloves():
    m = arm_sleeve(STORM)
    m += forearm(STORM_DARK, (5.2, 4.7))
    m += cuff(-9.0, 5.8, PONTIFF_GOLD, 2.6, 1.2)
    m += lit(tube([(1.0, 5.4, -10.5), (-1.0, 5.6, -13.0), (1.0, 5.4, -15.5)], [0.5] * 3, 3, LIGHTNING))
    m += fist(STORM_DARK, 0.6)
    return m


def stormfeather_pants(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 7.0, 5.6, STORM)
        x = side * HIP_X
        shin = shin_tube(side, 5.6, 4.6, STORM_DARK)
        shin += box((x, 3.6, KNEE_Z - 5), (5.4, 2.0, 8.0), PONTIFF_GOLD, top_scale=(0.8, 1.0))
        foot = boot_mesh(STORM_DARK, (8.2, 11.5, 5.8), toe=PONTIFF_GOLD)
        return thigh, shin, foot
    return legs_piece(frame, per_leg, H.pelvis(STORM, 1.2))


# --- Crusader: Squire (a quilted gambeson, a kettle hat), Lionheart (gilded
# plate, a lion's mane round the helm, crimson), Seraph (white and gold plate,
# wings on the helm, feathered pauldrons, a burning halo) ---

GAMBESON = "#b8a888"
GAMBESON_DARK = "#958868"
GILT = "#d8a43c"
GILT_DARK = "#a07428"
MANE = "#c87a2c"
MANE_LIGHT = "#e8a84a"
SERAPH = "#ecebe6"
SERAPH_MID = "#c8c8cc"
HALO_FIRE = "#ffc860"


def squire_helm():
    """A kettle hat: an iron cap with a wide brim, over a padded coif."""
    rx, ry = H.skull_radius(hz(0), 2.4)
    m = helm_shell(2.6, hz(2.5), STEEL_MID, top_extra=1.0)
    m += column([(hz(1.6), rx + 7.5, ry + 7.5, 0, -0.4), (hz(3.0), rx + 1.4, ry + 1.4, 0, -0.4)], 12, STEEL_MID)
    m += tube([on_skull(180, hz(3), 2.6), (0, -0.6, SKULL_TOP + 3.6), on_skull(0, hz(3), 2.6)], [0.8] * 3, 4, STEEL)
    m += column([(NECK_Z - 2, 13.0, 9.0, 0, -1.0), (hz(-6), rx + 0.8, ry + 0.4, 0, -1.4), (hz(2), rx + 0.6, ry + 0.3, 0, -1.0)],
                10, GAMBESON)
    return _cut_front(m, hz(-6.5), hz(1.5), 55)


def squire_chest():
    m = torso(GAMBESON, pad=1.5)
    for k in range(6):
        z = HIP_Z + 4 + k * 3.6
        m += torso_band(z, z + 0.7, 1.7, GAMBESON_DARK)
    m += skirt(HIP_Z + 4, 16.0, (13.2, 9.2), (14.4, 10.4), GAMBESON)
    m += torso_band(HIP_Z + 2.5, HIP_Z + 4.5, 2.1, LEATHER_DARK)
    m += box(front(HIP_Z + 3.5, 2.6), (2.6, 1.0, 2.6), STEEL)
    return m


def squire_gloves():
    return swap(leather_gloves(), {LEATHER: GAMBESON, LEATHER_DARK: LEATHER_DARK, LEATHER_LIGHT: LEATHER})


def squire_pants(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 6.8, 5.4, MAIL)
        shin = shin_tube(side, 5.4, 4.4, MAIL)
        foot = boot_mesh(LEATHER_DARK, (8.2, 11.4, 6.0))
        return thigh, shin, foot
    return legs_piece(frame, per_leg, H.pelvis(GAMBESON, 1.2))


def lionheart_helm():
    m = swap(templar_great_helm(), {STEEL: GILT, STEEL_LIGHT: GILT_DARK, GOLD: CRIMSON})
    rx, ry = H.skull_radius(hz(0), 2.6)
    # A lion's mane framing the helm: big tufts round the sides and the back,
    # from the crown down to the shoulders, and the lion's ears on top.
    mane = Mesh()
    for row, (z, grow, n) in enumerate(((hz(9), 1.0, 9), (hz(2), 2.8, 11), (hz(-5), 3.6, 12))):
        for k in range(n):
            a = math.radians(65 + k * 230 / (n - 1))
            p = ((rx + grow) * math.sin(a), (ry + grow) * math.cos(a) - 0.4, z)
            mane += sphere(p, (3.8, 3.4, 4.6), 5, 3, MANE if (k + row) % 2 else MANE_LIGHT)
    m += mane.jitter(0.5, 43)
    for side in (-1, 1):
        m += sphere((side * 7.0, -1.0, hz(13.0)), (2.6, 1.6, 2.6), 5, 2, GILT)
    return m


def lionheart_chest():
    m = swap(templar_tabard(), {TABARD: CRIMSON, CROSS: GILT, MAIL: GILT_DARK, STEEL: GILT, STEEL_MID: GILT_DARK,
                                GOLD: GILT})
    m += fur_ring(SHOULDER_Z + 2.4, 9.6, 7.2, MANE, MANE_LIGHT, n=12, size=2.8, seed=31)
    return m


def lionheart_gloves():
    return swap(templar_gauntlets(), {STEEL: GILT, STEEL_MID: GILT_DARK, MAIL: GILT_DARK, GOLD: CRIMSON})


def lionheart_pants(frame):
    m = swap(templar_greaves(frame), {STEEL: GILT, STEEL_MID: GILT_DARK, MAIL: CRIMSON})
    return m


def seraph_helm():
    m = swap(templar_great_helm(), {STEEL: SERAPH, STEEL_LIGHT: GILT})
    rx, ry = H.skull_radius(hz(4), 2.6)
    for side in (-1, 1):
        base = (side * (rx + 1.4), -1.0, hz(4))
        m += feathers(base, (side * 0.6, 1), 6, SERAPH, length=16, spread=60, r=2.6, tip=SERAPH_MID, seed=6 + side)
        m += feathers((base[0], base[1] - 1, base[2] - 3), (side * 0.9, 0.4), 5, SERAPH_MID, length=12, spread=50,
                      r=2.2, tip=SERAPH, seed=9 + side)
    m += halo(SKULL_TOP + 6.0, 9.0, HALO_FIRE, cy=-3.0, n=14, thick=1.0).rot("x", 70, about=(0, -3, SKULL_TOP + 6))
    return m


def seraph_chest():
    m = swap(templar_tabard(), {TABARD: SERAPH, CROSS: (HALO_FIRE, True), MAIL: SERAPH_MID, STEEL: SERAPH,
                                STEEL_MID: GILT, GOLD: GILT})
    for side in (-1, 1):
        for k in range(3):
            m += feathers((side * (SHOULDER_X - 1), 0.5 - k, SHOULDER_Z + 4 - k * 2.6), (side, -0.7 - k * 0.3), 4,
                          SERAPH, length=8 - k, spread=40, r=2.0, tip=GILT, seed=3 * k + side)
    m += sun(front(42, 2.6), 3.4, GILT, rays=8)
    return m


def seraph_gloves():
    return swap(templar_gauntlets(), {STEEL: SERAPH, STEEL_MID: GILT, MAIL: SERAPH_MID, GOLD: (HALO_FIRE, True)})


def seraph_pants(frame):
    return swap(templar_greaves(frame), {STEEL: SERAPH, STEEL_MID: GILT, MAIL: SERAPH_MID})


# --- Gladiator: Pit Fighter (rags and one bronze shoulder guard), Myrmidon
# (blackened bronze, a front-to-back horsehair crest), Imperator (a gold
# galea with a laurel wreath, a purple cape, a lion on the breastplate) ---

PIT_RAG = "#8a7a5a"
PIT_RAG_DARK = "#64583e"
BLACK_BRONZE = "#3e3632"
BLACK_BRONZE_MID = "#5a4e44"
HORSEHAIR = "#1e1a1a"
IMP_GOLD = "#e0b24a"
IMP_GOLD_DARK = "#a87c2e"
PURPLE = "#5a2470"
PURPLE_DARK = "#3c1650"
LAUREL = "#8aa040"


def pit_fighter_helm():
    return swap(leather_cap(), {LEATHER: PIT_RAG, LEATHER_DARK: PIT_RAG_DARK, LEATHER_LIGHT: ROPE_TAN})


def pit_fighter_chest():
    m = torso(SKIN, pad=0.3)
    for side in (-1, 1):
        m += tube([front(53, 0.9, side * 9), front(44, 1.0, 0), front(HIP_Z + 5, 0.9, -side * 9)], [1.6, 1.6, 1.6],
                  4, PIT_RAG).jitter(0.3, 2 + side)
    m += pauldron(1, BRONZE, 1.0, BRONZE_DARK, layers=2)
    m += torso_band(HIP_Z + 1, HIP_Z + 4.0, 1.6, PIT_RAG_DARK)
    m += torso_band(HIP_Z + 2.0, HIP_Z + 3.0, 2.0, ROPE_TAN)
    return m


def pit_fighter_gloves():
    m = arm_sleeve(SKIN, (5.6, 4.7))
    m += forearm(SKIN, (4.9, 4.4))
    for z in (-10.5, -13.0, -15.5):
        m += cuff(z, 4.9, PIT_RAG, 1.6, 0.3).jitter(0.2, int(-z))
    m += fist(PIT_RAG_DARK, 0.4)
    return m


def pit_fighter_pants(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 6.6, 5.4, PIT_RAG).jitter(0.3, 4 + side)
        shin = shin_tube(side, 4.8, 4.0, SKIN)
        shin += shin_tube(side, 5.0, 4.6, PIT_RAG_DARK, z0=ANKLE_Z + 4, z1=ANKLE_Z + 1)
        foot = boot_mesh(LEATHER, (7.8, 10.6, 3.8))
        return thigh, shin, foot
    hips = H.pelvis(PIT_RAG_DARK, 1.0) + ring_band(HIP_Z + 2, HIP_Z + 4, 12.0, 8.2, ROPE_TAN)
    return legs_piece(frame, per_leg, hips)


def myrmidon_helm():
    m = swap(crested_galea(), {BRONZE: BLACK_BRONZE, BRONZE_DARK: BLACK_BRONZE_MID, CREST: None})
    # A tall horsehair crest from brow to nape.
    crest = []
    for k in range(9):
        a = math.radians(-70 + 160 * k / 8)
        crest.append((0, math.cos(a + math.pi / 2) * -12.0, SKULL_TOP + 2.0 + math.sin(a + math.pi / 2) * 6.0))
    m += tube(crest, [1.6] + [2.4] * 7 + [1.0], 5, HORSEHAIR, squash=0.5).jitter(0.3, 7)
    m += tube([crest[-1], (0, crest[-1][1] - 3.0, crest[-1][2] - 10.0)], [1.8, 0.4], 4, HORSEHAIR)
    m += box(on_skull(0, hz(2.0), 2.4), (2.2, 1.0, 9.0), BLACK_BRONZE_MID)
    return m


def myrmidon_chest():
    m = swap(gladiator_half_plate(), {SKIN: BLACK_BRONZE, BRONZE: BLACK_BRONZE_MID, BRONZE_DARK: BLACK_BRONZE,
                                      CREST: CRIMSON, STRAP: BLACK_BRONZE_MID, LEATHER: LEATHER_DARK})
    m += pauldron(-1, BLACK_BRONZE_MID, 1.0, BLACK_BRONZE, layers=2)
    return m


def myrmidon_gloves():
    return swap(gladiator_manica(), {SKIN: LEATHER_DARK, STEEL: BLACK_BRONZE_MID, STEEL_MID: BLACK_BRONZE,
                                     LEATHER: LEATHER_DARK})


def myrmidon_pants(frame):
    return swap(gladiator_greaves(frame), {BRONZE: BLACK_BRONZE_MID, LEATHER_DARK: BLACK_BRONZE, CREST: CRIMSON})


def imperator_helm():
    m = swap(crested_galea(), {BRONZE: IMP_GOLD, BRONZE_DARK: IMP_GOLD_DARK, CREST: PURPLE})
    rx, ry = H.skull_radius(hz(3.0), 2.6)
    for k in range(18):
        a = math.radians(-160 + k * 320 / 17)
        p = (rx * math.sin(a), ry * math.cos(a) - 0.4, hz(3.0) + 0.8 * (k % 2))
        m += cone(p, (p[0] + 2.4 * math.cos(a), p[1] - 2.4 * math.sin(a), p[2] + 1.6), 1.2, 3, LAUREL, squash=0.4)
    return m


def imperator_chest():
    m = torso(IMP_GOLD, pad=1.0)
    # The muscle cuirass's lines and a lion's head on the chest.
    m += torso_band(HIP_Z + 1, HIP_Z + 4.5, 1.6, PURPLE)
    c = front(44, 2.0)
    m += sphere(c, (3.4, 1.6, 3.6), 6, 3, IMP_GOLD_DARK)
    m += fur_ring(c[2], 4.6, 1.0, IMP_GOLD_DARK, IMP_GOLD, n=10, size=1.6, seed=5).move(0, c[1], 0)
    m += sphere((0, c[1] + 1.4, c[2] - 1.0), (1.4, 1.0, 1.2), 4, 2, IMP_GOLD)
    for k in range(7):
        a = math.radians(-70 + k * 23)
        p = (math.sin(a) * 12.0, math.cos(a) * 8.6, HIP_Z - 4.0)
        m += box(p, (3.6, 1.0, 7.5), PURPLE if k % 2 else IMP_GOLD_DARK).rot("z", -math.degrees(a), about=p)
    for side in (-1, 1):
        m += pauldron(side, IMP_GOLD, 1.1, IMP_GOLD_DARK, layers=2)
    m += cape(PURPLE, bottom=6.0, spread=1.1, seed=17)
    return m


def imperator_gloves():
    return swap(gladiator_manica(), {SKIN: PURPLE, STEEL: IMP_GOLD, STEEL_MID: IMP_GOLD_DARK, LEATHER: IMP_GOLD_DARK})


def imperator_pants(frame):
    return swap(gladiator_greaves(frame), {BRONZE: IMP_GOLD, LEATHER_DARK: PURPLE_DARK, CREST: PURPLE,
                                           LEATHER: IMP_GOLD_DARK})


# --- Monk: Novice (grey wraps, a headband), Iron Lotus (iron forearms, a
# lotus-pink robe, a lotus on the brow), Ascended (white and gold, prayer
# beads floating round the shoulders, a mandala of light behind them) ---

NOVICE = "#8c8478"
NOVICE_DARK = "#6a6458"
LOTUS = "#d06a88"
LOTUS_DARK = "#9a4462"
LOTUS_LIGHT = "#f0a8bc"
ASCEND = "#f4f0e6"
ASCEND_GOLD = "#ecc35a"
LIGHT = "#fff0b0"


def novice_helm():
    return swap(pilgrim_headwrap(), {SAFFRON: NOVICE, SAFFRON_DARK: NOVICE_DARK, DAWN: None})


def novice_chest():
    return swap(pilgrim_wraps(), {SAFFRON: NOVICE, SAFFRON_DARK: NOVICE_DARK, WRAP: "#d8d0c0"})


def novice_gloves():
    return swap(prayer_bead_wraps(), {WRAP: "#d8d0c0"})


def novice_pants(frame):
    return swap(pilgrim_trousers(frame), {SAFFRON: NOVICE, WRAP: "#d8d0c0"})


def iron_lotus_helm():
    m = swap(pilgrim_headwrap(), {SAFFRON: LOTUS, SAFFRON_DARK: LOTUS_DARK, DAWN: IRON})
    # A lotus flower on the brow.
    c = on_skull(0, hz(6.0), 2.4)
    for k in range(6):
        a = math.radians(-75 + k * 30)
        m += cone(c, (c[0] + 4.0 * math.sin(a), c[1] + 1.0, c[2] + 4.0 * math.cos(a)), 1.4, 3,
                  LOTUS_LIGHT if k % 2 else LOTUS, squash=0.4)
    m += sphere((c[0], c[1] + 0.8, c[2] + 0.4), 1.0, 4, 2, ASCEND_GOLD)
    return m


def iron_lotus_chest():
    m = swap(pilgrim_wraps(), {SAFFRON: LOTUS, SAFFRON_DARK: LOTUS_DARK, BEAD: IRON})
    m += pauldron(-1, IRON, 0.9, STEEL_DARK, layers=2)
    c = front(42, 1.4, -3)
    for k in range(6):
        a = math.radians(k * 60)
        m += cone(c, (c[0] + 3.2 * math.cos(a), c[1] + 0.4, c[2] + 3.2 * math.sin(a)), 1.2, 3, LOTUS_LIGHT,
                  squash=0.3)
    return m


def iron_lotus_gloves():
    m = arm_sleeve(SKIN, (5.6, 4.7))
    for k in range(4):
        z = -9.0 - k * 2.4
        m += column([(z - 2.0, 5.2 + k * 0.1, 5.0 + k * 0.1), (z, 5.6 + k * 0.1, 5.4 + k * 0.1)], 6,
                    IRON if k % 2 else STEEL_DARK)
    m += fist(LOTUS_DARK, 0.4)
    return m


def iron_lotus_pants(frame):
    return swap(pilgrim_trousers(frame), {SAFFRON: LOTUS, WRAP: IRON, "#c9a77e": STEEL_DARK})


def ascended_helm():
    rx, ry = H.skull_radius(hz(4), 1.4)
    m = column([(hz(3.0), rx + 0.4, ry + 0.4, 0, -0.3), (hz(4.6), rx + 0.2, ry + 0.2, 0, -0.3)], 10, ASCEND_GOLD)
    m += sphere(on_skull(0, hz(3.8), 1.8), (1.4, 1.0, 1.6), 4, 2, LIGHT, glow=True)
    m += halo(hz(4), 13.0, LIGHT, cy=-10.0, n=16, thick=0.7)
    return m


def ascended_chest():
    m = swap(pilgrim_wraps(), {SAFFRON: ASCEND, SAFFRON_DARK: ASCEND_GOLD, WRAP: ASCEND, BEAD: ASCEND_GOLD})
    # Prayer beads floating round the shoulders, and a mandala behind them.
    m += dots(around(SHOULDER_Z + 7.0, 19.0, 12.0, 12, phase=0.26), 1.4, LIGHT)
    c = (0, -12.0, SHOULDER_Z - 2.0)
    m += halo(c[2], 13.0, ASCEND_GOLD, cy=c[1], n=16, thick=0.8)
    m += halo(c[2], 8.0, LIGHT, cy=c[1], n=12, thick=0.6)
    for k in range(8):
        a = 2 * math.pi * k / 8
        m += lit(cone((8 * math.cos(a), c[1], c[2] + 8 * math.sin(a)),
                      (13 * math.cos(a), c[1], c[2] + 13 * math.sin(a)), 1.4, 3, LIGHT))
    return m


def ascended_gloves():
    m = swap(prayer_bead_wraps(), {WRAP: ASCEND, "#d6ccb6": (LIGHT, True), BEAD: ASCEND_GOLD})
    return m


def ascended_pants(frame):
    return swap(pilgrim_trousers(frame), {SAFFRON: ASCEND, WRAP: ASCEND_GOLD, "#c9a77e": ASCEND_GOLD})


# --- Scholar: Scribe (an ink-stained smock, a soft cap, a quill), Loremaster
# (burgundy, wax seals, spectacles, a chained book), Archivist of Ages (deep
# teal, glowing script, pages orbiting the robe) ---

SCRIBE = "#8a6e4e"
SCRIBE_DARK = "#64503a"
SMOCK = "#c8b894"
INK_STAIN = "#2a2a3a"
QUILL = "#f0ece0"
BURGUNDY = "#6a2438"
BURGUNDY_DARK = "#481828"
SEAL = "#b8202a"
ARCHIVE = "#1e4a50"
ARCHIVE_DARK = "#123236"
SCRIPT = "#9ef0e0"


def scribe_helm():
    rx, ry = H.skull_radius(hz(6), 2.0)
    m = column([(hz(5.0), rx + 0.8, ry + 0.8, 0, -0.4), (hz(8.0), rx + 3.0, ry + 2.4, 1.0, -1.0),
                (hz(11.5), rx - 1.0, ry - 1.4, 1.5, -1.4)], 10, SCRIBE)
    m += helm_shell(2.0, hz(5.0), SCRIBE)
    m += ring_band(hz(4.8), hz(6.2), rx + 1.0, ry + 1.0, SCRIBE_DARK, n=10, cy=-0.4)
    side = on_skull(80, hz(3), 2.4)
    m += tube([side, (side[0] + 1.4, side[1] - 4.0, side[2] + 9.0)], [0.6, 1.4], 4, QUILL)
    return m


def scribe_chest():
    m = torso(SMOCK, pad=1.2)
    m += skirt(HIP_Z + 4, 16.0, (12.8, 9.0), (14.4, 10.6), SMOCK)
    m += torso_band(HIP_Z + 2.5, HIP_Z + 4.5, 1.8, SCRIBE_DARK)
    for x, z, s in ((-4, 42, 2.0), (3, 36, 1.4), (6, 22, 1.8), (-7, 19, 1.2)):
        p = front(z, 1.5, x) if z > HIP_Z else (x, 11.8, z)
        m += sphere(p, (s, 0.6, s * 0.8), 4, 2, INK_STAIN)
    m += tube([(7, 9.6, HIP_Z + 6), (9, 9.0, HIP_Z - 4)], [1.4, 0.4], 4, QUILL)
    return m


def scribe_gloves():
    m = arm_sleeve(SMOCK, (6.0, 5.4))
    m += forearm(SCRIBE, (4.8, 4.4))
    m += cuff(-12.5, 4.9, SCRIBE_DARK, 1.6, 0.1)
    m += fist(SKIN, 0.0)
    m += sphere((1.0, 4.0, FIST_Z - 2.0), (1.4, 0.6, 1.2), 4, 2, INK_STAIN)
    return m


def scribe_pants(frame):
    return swap(runescribe_breeches(frame), {INKBLUE: SCRIBE, PARCH: SMOCK})


def loremaster_helm():
    m = swap(runescribe_cowl(), {INKBLUE: BURGUNDY, PARCH: PARCH_DARK, GOLD: GOLD})
    # Round spectacles at the eyes.
    for side in (-1, 1):
        c = on_skull(side * 18, hz(1.5), 1.6)
        pts = [(c[0] + 1.9 * math.cos(2 * math.pi * k / 8), c[1], c[2] + 1.9 * math.sin(2 * math.pi * k / 8))
               for k in range(9)]
        m += tube(pts, [0.35] * 9, 3, GOLD)
    m += tube([on_skull(-8, hz(1.5), 2.0), on_skull(8, hz(1.5), 2.0)], [0.3, 0.3], 3, GOLD)
    return m


def loremaster_chest():
    m = swap(runescribe_robe(), {INKBLUE: BURGUNDY, INKBLUE_DARK: BURGUNDY_DARK})
    for p in (front(47, 2.0, -6), front(40, 2.0, 6), (-4, 12.6, 16)):
        m += sphere(p, (1.8, 0.8, 1.8), 6, 2, SEAL)
        m += box((p[0], p[1] - 0.2, p[2] - 2.6), (1.2, 0.4, 3.0), PARCH)
    # A chained book at the hip.
    book = (11.0, 4.0, HIP_Z - 4.0)
    m += box(book, (2.6, 6.0, 7.6), "#6a2c22") + box((book[0] + 0.3, book[1], book[2]), (2.4, 5.4, 7.0), PARCH)
    m += tube([(11.6, 6.0, HIP_Z + 3.0), (12.2, 6.4, HIP_Z), (11.6, 5.0, book[2] + 3.8)], [0.5] * 3, 3, IRON)
    return m


def loremaster_gloves():
    return swap(inkbound_gloves(), {INKBLUE: BURGUNDY, PARCH: GOLD})


def loremaster_pants(frame):
    return swap(runescribe_breeches(frame), {INKBLUE: BURGUNDY, PARCH: PARCH_DARK})


def archivist_helm():
    m = swap(runescribe_cowl(), {INKBLUE: ARCHIVE, PARCH: GOLD, GOLD: (SCRIPT, True)})
    for k, p in enumerate(around(hz(1.0), 15.0, 11.0, 10, phase=0.3, cy=-1.0)):
        if abs(p[0]) > 5 or p[1] < 0:
            m += box(p, (1.4, 1.4, 0.8 + (k % 2)), SCRIPT, glow=True)
    return m


def archivist_chest():
    m = swap(runescribe_robe(), {INKBLUE: ARCHIVE, INKBLUE_DARK: ARCHIVE_DARK, GOLD: (SCRIPT, True)})
    # Lines of glowing script down the front.
    for k in range(4):
        m += box(front(46 - k * 3.4, 1.8, 4), (5 - k % 2 * 2, 0.4, 0.8), SCRIPT, glow=True)
    # Pages orbiting the robe.
    for k, (a, z) in enumerate(((40, 44), (110, 34), (200, 40), (260, 30), (320, 24), (150, 22))):
        r = math.radians(a)
        m += page((19 * math.sin(r), 14 * math.cos(r), z), 4.6, 6.0, PARCH, tilt=12 * (k % 3 - 1),
                  turn=-a + 90)
    return m


def archivist_gloves():
    m = swap(inkbound_gloves(), {INKBLUE: ARCHIVE, PARCH: GOLD})
    m += box((0, 5.2, -9.0), (2.6, 0.5, 0.8), SCRIPT, glow=True) + box((0, 5.2, -11.0), (1.8, 0.5, 0.8), SCRIPT,
                                                                         glow=True)
    return m


def archivist_pants(frame):
    return swap(runescribe_breeches(frame), {INKBLUE: ARCHIVE, PARCH: GOLD})


# --- Druid: Grove Tender (woven grass, a grass circlet), Thornwarden (thorny
# bark, a wolf's head hood and pelt), Worldroot (blossoming antlers, sap
# glowing in the bark) ---

GRASS = "#9aa04a"
GRASS_DARK = "#727a34"
GRASS_LIGHT = "#bcc068"
WOLF = "#7a7c80"
WOLF_DARK = "#54565c"
WOLF_LIGHT = "#a8aab0"
THORN = "#d8ccb0"
ELDER_BARK = "#4a3a2e"
ELDER_BARK_DARK = "#33281f"
SAP = "#b8f060"
BLOSSOM = "#f0a8c8"
BLOSSOM_LIGHT = "#fde0ee"


def grove_tender_helm():
    rx, ry = H.skull_radius(hz(4), 1.6)
    m = fur_ring(hz(4.5), rx + 0.6, ry + 0.6, GRASS, GRASS_LIGHT, n=12, size=1.8, seed=3)
    for k in range(5):
        a = math.radians(-60 + k * 30)
        p = on_skull(math.degrees(a), hz(6), 1.8)
        m += cone(p, (p[0] * 1.05, p[1] + 0.6, p[2] + 4.0 + (k % 2) * 2), 0.9, 3, GRASS_DARK)
    return m


def grove_tender_chest():
    m = torso(GRASS, pad=1.0)
    for k in range(7):
        z = HIP_Z + 3 + k * 3.2
        m += torso_band(z, z + 1.2, 1.3 + 0.1 * (k % 2), GRASS_DARK if k % 2 else GRASS_LIGHT)
    m += skirt(HIP_Z + 4, 16.0, (12.6, 8.8), (14.6, 10.8), GRASS, points=1)
    m += torso_band(HIP_Z + 2.5, HIP_Z + 4.0, 1.7, BARK)
    return m


def grove_tender_gloves():
    m = forearm(GRASS, (5.0, 4.6))
    for z in (-10.5, -13.0, -15.5):
        m += cuff(z, 4.9, GRASS_DARK, 1.0, 0.2)
    m += fist(SKIN, 0.0)
    return m


def grove_tender_pants(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 6.8, 5.4, GRASS)
        shin = shin_tube(side, 5.0, 4.1, GRASS_DARK)
        foot = boot_mesh(BARK, (7.8, 10.6, 4.4))
        return thigh, shin, foot
    hips = H.pelvis(GRASS, 1.0)
    hips += skirt(HIP_Z + 3, KNEE_Z + 6, (12.0, 8.0), (13.6, 9.6), GRASS_LIGHT, n=12, points=1)
    return legs_piece(frame, per_leg, hips)


def thornwarden_helm():
    """A wolf's head worn as a hood: the narrow muzzle over the brow, its
    teeth showing, pointed ears and the pelt down the neck."""
    m = helm_shell(2.6, hz(2.0), WOLF_DARK).scale(1.1, 1.05, 1.0, about=(0, 0, HEAD_Z))
    rx, ry = H.skull_radius(hz(2.0), 2.6)
    m += fur_ring(hz(2.2), rx + 0.6, ry + 0.6, WOLF_DARK, WOLF_LIGHT, n=11, size=2.8, seed=37)
    top = SKULL_TOP + 1.5
    m += sphere((0, 0.6, top - 1.6), (rx - 0.4, ry - 1.2, 4.6), 8, 3, WOLF)
    m += tube([(0, ry - 3.0, top - 1.6), (0, ry + 3.0, top - 3.4), (0, ry + 9.5, top - 5.8)], [5.0, 4.0, 2.4], 8,
              WOLF_LIGHT, squash=0.7)
    m += sphere((0, ry + 9.8, top - 5.6), (1.8, 1.3, 1.3), 4, 2, "#1a1414")
    for side in (-1, 1):
        m += cone((side * 2.6, ry + 6.4, top - 6.6), (side * 2.8, ry + 7.0, top - 10.6), 1.0, 3, THORN)
        m += box((side * 3.6, ry - 0.4, top - 0.6), (3.0, 1.0, 1.4), WOLF_DARK)
        m += sphere((side * 4.2, ry - 0.2, top - 1.8), (1.3, 0.9, 1.0), 4, 2, "#e8d04a", glow=True)
        m += cone((side * (rx - 2.2), -0.5, top + 1.0), (side * (rx - 0.6), -1.0, top + 9.0), 3.0, 4, WOLF)
    # Thorns along the brow, and the pelt down the back.
    for k in range(5):
        p = on_skull(-60 + k * 30, hz(1.5), 3.0)
        m += cone(p, (p[0] * 1.15, p[1] * 1.15, p[2] + 2.0), 0.8, 3, THORN)
    m += box((0, -ry + 0.5, hz(-3.0)), (rx * 1.2, 2.4, 10.0), WOLF_DARK, top_scale=(1.1, 1.0)).jitter(0.4, 41)
    return m


def thornwarden_chest():
    m = swap(barkhide_hauberk(), {MOSS: WOLF_DARK, MOSS_DARK: WOLF, LEAF: THORN, BARK: ELDER_BARK,
                                  BARK_DARK: ELDER_BARK_DARK})
    for k in range(12):
        a = math.radians(-70 + k * 13)
        p = (math.sin(a) * 13.4, math.cos(a) * 9.4, HIP_Z + 8 + (k % 3) * 5)
        m += cone(p, (p[0] * 1.2, p[1] * 1.2, p[2] + 1.5), 0.9, 3, THORN)
    m += cape(WOLF_DARK, bottom=14.0, spread=0.9, back=1.0, rows=4, seed=27).jitter(0.4, 5)
    return m


def thornwarden_gloves():
    m = swap(rootbound_gloves(), {MOSS: WOLF_DARK, BARK_DARK: ELDER_BARK_DARK, BARK: ELDER_BARK, LEAF: THORN})
    for z in (-11.0, -14.0):
        m += cone((4.6, 1.0, z), (7.0, 1.4, z + 1.2), 0.8, 3, THORN)
    return m


def thornwarden_pants(frame):
    return swap(mossweave_leggings(frame), {MOSS: WOLF_DARK, BARK_DARK: ELDER_BARK_DARK, BARK: ELDER_BARK})


def worldroot_helm():
    m = swap(antler_crown(), {BARK: ELDER_BARK, MOSS: MOSS_DARK, LEAF: (SAP, True)})
    m = m.scale(1.15, 1.0, 1.15, about=(0, 0, hz(4)))
    # Blossoms in the antlers.
    for side in (-1, 1):
        for x, z in ((8, 12), (11, 19), (5, 17), (12, 25)):
            p = (side * x, -2.0, hz(4) + z)
            m += sphere(p, 1.7, 5, 2, BLOSSOM) + sphere((p[0], p[1] + 1.0, p[2]), 0.8, 4, 2, BLOSSOM_LIGHT, glow=True)
    m += sphere(on_skull(0, hz(5), 2.0), (1.4, 1.0, 1.8), 4, 2, SAP, glow=True)
    return m


def worldroot_chest():
    m = swap(barkhide_hauberk(), {BARK: ELDER_BARK, BARK_DARK: ELDER_BARK_DARK, MOSS: MOSS_DARK, LEAF: BLOSSOM})
    # Sap glowing in the cracks between the bark plates.
    for k in range(-2, 3):
        a = math.radians(k * 34 + 17)
        pts = [(math.sin(a) * (13.0 + r), math.cos(a) * 10.4, z) for r, z in ((0, HIP_Z + 3), (0.5, HIP_Z + 10),
                                                                               (1, HIP_Z + 17))]
        m += lit(tube(pts, [0.5] * 3, 3, SAP))
    m += dots([(SHOULDER_X - 1 + k * 1.5, -2 - k, SHOULDER_Z + 8 + k) for k in range(4)], 1.2, BLOSSOM_LIGHT)
    return m


def worldroot_gloves():
    m = swap(rootbound_gloves(), {BARK: ELDER_BARK, BARK_DARK: ELDER_BARK_DARK, MOSS: MOSS_DARK, LEAF: BLOSSOM})
    m += lit(cuff(-16.6, 5.0, SAP, 0.6, 0.1))
    return m


def worldroot_pants(frame):
    m = swap(mossweave_leggings(frame), {BARK: ELDER_BARK, BARK_DARK: (SAP, True), MOSS: MOSS_DARK})
    return m


# --- Assassin: Cutpurse (a dark hood, a scarf over the face), Frostfang (a
# bone mask with frost runes, a blood-red sash), Gloam Wraith (a smoke-ragged
# shadow cloak, an ice-crystal mask) ---

CUT = "#48423e"
CUT_DARK = "#2e2a28"
CUT_LIGHT = "#625a54"
MASK_BONE = "#e6dcc4"
WRAITH = "#22202e"
WRAITH_DARK = "#14121c"
SMOKE = "#3e3a52"
ICE = "#c8f4ff"


def cutpurse_helm():
    m = swap(shadowweave_cowl(), {SHADOW: CUT, SHADOW_DARK: CUT_DARK, FROST: CUT_LIGHT})
    rx, ry = H.skull_radius(hz(-4), 2.2)
    m += box((0, ry - 0.4, hz(-4.5)), (rx * 1.5, 3.0, 6.0), CUT_DARK, top_scale=(1.0, 0.9))
    return m


def cutpurse_chest():
    m = swap(leather_jerkin(), {LEATHER: CUT, LEATHER_DARK: CUT_DARK, LEATHER_LIGHT: CUT_LIGHT})
    m += box((-9.0, 7.4, HIP_Z - 1.0), (3.4, 2.6, 4.0), LEATHER_DARK)
    return m


def cutpurse_gloves():
    return swap(leather_gloves(), {LEATHER: CUT, LEATHER_DARK: CUT_DARK, LEATHER_LIGHT: CUT_LIGHT})


def cutpurse_pants(frame):
    return swap(leather_trousers(frame), {LEATHER: CUT, LEATHER_DARK: CUT_DARK, LEATHER_LIGHT: CUT_LIGHT})


def _mask(color, glow_color, fangs):
    """A face mask in front of the face (in the hood's opening)."""
    rx, ry = H.skull_radius(hz(0), 1.4)
    pts = [(-rx * 0.85, hz(6)), (rx * 0.85, hz(6)), (rx * 0.8, hz(-2)), (rx * 0.4, hz(-7)), (0, hz(-8.5)),
           (-rx * 0.4, hz(-7)), (-rx * 0.8, hz(-2))]
    m = slab(pts, 1.4, color, axis="y", inset=0.4).move(0, ry + 0.6, 0)
    m = m.apply(lambda p: p + np.stack([np.zeros(len(p)), -np.abs(p[:, 0]) * 0.35, np.zeros(len(p))], axis=1))
    for side in (-1, 1):
        m += box((side * 4.4, ry + 1.2, hz(1.5)), (3.4, 0.8, 1.6), "#101014", glow=True)
        m += box((side * 4.4, ry + 1.4, hz(1.5)), (1.0, 0.6, 1.0), glow_color, glow=True)
        if fangs:
            m += cone((side * 2.6, ry + 1.2, hz(-5.0)), (side * 2.2, ry + 1.4, hz(-9.5)), 0.8, 3, color)
    return m


def frostfang_helm():
    m = swap(shadowweave_cowl(), {SHADOW: SHADOW_DARK, SHADOW_DARK: BLOOD})
    m += _mask(MASK_BONE, FROST, True)
    rx, ry = H.skull_radius(hz(0), 1.4)
    m += lit(tube([(-1.5, ry + 1.6, hz(5)), (1.0, ry + 1.6, hz(3.0)), (-0.5, ry + 1.6, hz(-1.0))], [0.35] * 3, 3,
                  FROST))
    return m


def frostfang_chest():
    m = swap(shadowweave_coat(), {SHADOW: SHADOW_DARK, SHADOW_LIGHT: SHADOW})
    m += torso_band(HIP_Z + 1.5, HIP_Z + 5.0, 2.0, BLOOD)
    m += box((-6, 9.6, HIP_Z - 2.0), (3.0, 1.2, 9.0), BLOOD).rot("z", -10, about=(-6, 9, HIP_Z))
    for side in (-1, 1):
        for k in range(3):
            p = (side * (SHOULDER_X - 2 + k * 1.6), 0, SHOULDER_Z + 3.5 - k * 0.6)
            m += lit(cone(p, (p[0] + side * 1.5, p[1], p[2] + 4.0 - k), 1.1, 3, FROST))
    return m


def frostfang_gloves():
    return swap(shadowweave_wraps(), {SHADOW: SHADOW_DARK, SHADOW_DARK: BLOOD})


def frostfang_pants(frame):
    return swap(shadowweave_leggings(frame), {SHADOW: BLOOD})


def gloam_wraith_helm():
    m = swap(shadowweave_cowl(), {SHADOW: WRAITH, SHADOW_DARK: WRAITH_DARK, FROST: (ICE, True)})
    m += lit(_mask(ICE, "#ffffff", False))
    return m


def gloam_wraith_chest():
    m = swap(shadowweave_coat(), {SHADOW: WRAITH, SHADOW_DARK: WRAITH_DARK, SHADOW_LIGHT: SMOKE, BLOOD: SMOKE,
                                  FROST: (ICE, True)})
    # A ragged cloak trailing smoke, and ice crystals at the shoulders.
    m += cape(WRAITH_DARK, bottom=2.0, spread=1.5, back=1.3, rows=7, seed=33).jitter(1.0, 3)
    for k in range(6):
        m += sphere((-8 + k * 3.2, -16 - (k % 2) * 2, 6 + (k % 3) * 3), 2.6, 4, 2, SMOKE).jitter(0.5, k)
    for side in (-1, 1):
        for k in range(3):
            p = (side * (SHOULDER_X - 1 + k * 1.4), -0.5, SHOULDER_Z + 3.0)
            m += lit(cone(p, (p[0] + side * 2.0, p[1], p[2] + 5.0 - k), 1.3, 4, ICE))
    return m


def gloam_wraith_gloves():
    return swap(shadowweave_wraps(), {SHADOW: WRAITH, SHADOW_DARK: WRAITH_DARK, FROST: (ICE, True)})


def gloam_wraith_pants(frame):
    return swap(shadowweave_leggings(frame), {SHADOW: SMOKE, SHADOW_DARK: WRAITH})


# --- The sets ---

TIER_SETS = ["apprentice", "archmage", "starweaver", "acolyte", "hierophant", "sun_pontiff", "poacher", "falconer",
             "stormfeather", "squire", "lionheart", "seraph", "pit_fighter", "myrmidon", "imperator", "novice",
             "iron_lotus", "ascended", "scribe", "loremaster", "archivist", "grove_tender", "thornwarden", "worldroot",
             "cutpurse", "frostfang", "gloam_wraith"]
SETS = {name: {slot: ("%s_%s" % (name, slot), globals()["%s_%s" % (name, slot)])
               for slot in ("helm", "chest", "gloves", "pants")} for name in TIER_SETS}

# Helms that leave the hair showing (circlets, headbands); the rest cover it.
_OPEN = ["novice", "iron_lotus", "ascended", "grove_tender", "worldroot"]
HIDE_HAIR = ["%s_helm" % name for name in TIER_SETS if name not in _OPEN]

DYES = {
    "apprentice": [APP_GREY, APP_GREY_DARK, APP_GREY_LIGHT],
    "archmage": [MIDNIGHT, MIDNIGHT_DARK, MIDNIGHT_LIGHT],
    "starweaver": [NIGHT, NIGHT_DARK, NIGHT_LIGHT],
    "acolyte": [ACOLYTE_DARK],
    "hierophant": [LAPIS],
    "sun_pontiff": [PONTIFF_RED],
    "poacher": [POACH, POACH_DARK, POACH_LIGHT],
    "falconer": [FALCON, FALCON_DARK],
    "stormfeather": [STORM, STORM_DARK, STORM_LIGHT],
    "squire": [GAMBESON, GAMBESON_DARK],
    "lionheart": [CRIMSON],
    "seraph": [SERAPH_MID],
    "pit_fighter": [PIT_RAG, PIT_RAG_DARK],
    "myrmidon": [HORSEHAIR],
    "imperator": [PURPLE, PURPLE_DARK],
    "novice": [NOVICE, NOVICE_DARK],
    "iron_lotus": [LOTUS, LOTUS_DARK],
    "ascended": [ASCEND_GOLD],
    "scribe": [SMOCK],
    "loremaster": [BURGUNDY, BURGUNDY_DARK],
    "archivist": [ARCHIVE, ARCHIVE_DARK],
    "grove_tender": [GRASS, GRASS_DARK, GRASS_LIGHT],
    "thornwarden": [WOLF, WOLF_DARK],
    "worldroot": [MOSS_DARK],
    "cutpurse": [CUT, CUT_DARK],
    "frostfang": [BLOOD],
    "gloam_wraith": [SMOKE],
}
