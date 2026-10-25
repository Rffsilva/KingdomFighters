"""The gear tiers' weapons (docs/design/equipment-and-loot.md, Gear tiers):
tiers 1, 3 and 4 of every archetype's weapon families but the Barbarian's
(in weapons.py), built on the tier 2 weapon's shape with their own colors and
add-ons, like the armor sets of tier_armor.py. weapons.py merges WEAPONS,
BOOKS, GLOVES and HEADS from here.
"""
import math

import numpy as np

from weapons import *  # noqa: F401,F403 (the shapes, the tier 2 builders and their colors)
from weapons import _bow, _sun
from mesh import rgb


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
    m = m.copy()
    m.glow[:] = True
    return m


BIRCH = "#e2dccb"
BIRCH_DARK = "#8a8478"
DULL_ARCANE = "#7a6a98"
RUNE = "#5a8cff"
RUNE_LIGHT = "#bfe0ff"
NIGHT = "#262a58"
STAR = "#fff2c0"
SILVER = "#d4d9e2"
SUNFIRE = "#ffb84a"
ROPE = "#a88554"
LAPIS = "#2c4c9a"
GILT = "#d8a43c"
WHITE_GOLD = "#f4ecd4"
RUST = "#8a6a50"
RUST_EDGE = "#a8a094"
BLACK_BRONZE = "#3e3632"
DARK_STEEL = "#5a5f6a"
PURPLE = "#5a2470"
FALCON = "#7a5534"
FEATHER = "#efe6d6"
STORM = "#2c3e6a"
LIGHTNING = "#bfe8ff"
LOTUS = "#d06a88"
LOTUS_LIGHT = "#f0a8bc"
LIGHT = "#fff0b0"
GREY_CLOTH = "#a8a092"
BURGUNDY = "#6a2438"
ARCHIVE = "#1e4a50"
SCRIPT = "#9ef0e0"
ELDER_BARK = "#4a3a2e"
THORN = "#d8ccb0"
SAP = "#b8f060"
BLOSSOM = "#f0a8c8"
BLOOD = "#962030"
BLACK_ICE = "#2e4a6a"
ICE = "#c8f4ff"
WRAITH = "#22202e"


def _orbit(center, r, n, color, size=1.4, tilt=0.4):
    """Little glowing bits orbiting a point (runes, stars, shards)."""
    m = Mesh()
    for k in range(n):
        a = 2 * math.pi * k / n
        p = (center[0] + r * math.cos(a), center[1] + r * math.sin(a) * tilt, center[2] + r * math.sin(a))
        m += box(p, (size, size, size), color, glow=True)
    return m


def _cage(center, rx, rz, color, n=4):
    """Gold prongs caging an orb."""
    m = Mesh()
    for k in range(n):
        a = math.pi * k / n
        pts = [(center[0] + rx * math.cos(a) * math.sin(t), center[1] + rx * math.sin(a) * math.sin(t),
                center[2] + rz * math.cos(t)) for t in np.linspace(0.15, math.pi - 0.15, 6)]
        m += tube(pts, [0.7] * 6, 4, color)
    return m


# --- Wizard ---

def _star(center, big, small, n, color, glow=False, thick=1.6, phase=0.0):
    """A flat star in the x-z plane (n points)."""
    pts = []
    for k in range(2 * n):
        a = math.pi / 2 + phase + math.pi * k / n
        r = big if k % 2 == 0 else small
        pts.append((center[0] + r * math.cos(a), center[2] + r * math.sin(a)))
    return slab(pts, thick, color, axis="y", inset=0.3, glow=glow, center=(0, center[1], 0))


def _crescent(center, r, color, thick=1.0, span=250, n=9):
    """A tube arc open at the top, cradling whatever sits at `center`."""
    pts = []
    for k in range(n):
        a = math.radians(-90 - span / 2 + span * k / (n - 1))
        pts.append((center[0] + r * math.cos(a), center[1], center[2] + r * math.sin(a)))
    return tube(pts, [thick * 0.5] + [thick] * (n - 2) + [thick * 0.5], 4, color)


def _bipyramid(center, rx, rz, color, glow=False, n=6):
    return sphere(center, (rx, rx * 0.75, rz), n, 2, color, glow=glow)


def birch_wand():
    """A crooked birch twig with one bud that glows faintly."""
    pts = [(0, 0, 1), (1.5, 0, -10), (-1.0, 0, -22), (1.0, 0, -34), (0, 0, -42)]
    m = tube(pts, [2.1, 1.8, 1.5, 1.2, 0.8], 5, BIRCH).jitter(0.25, 3)
    m += bands([-1, -4.5], 2.6, BIRCH_DARK, 1.8, 5)
    m += sphere((0, 0, -44), (2.6, 2.4, 3.4), 4, 3, DULL_ARCANE)
    m += cone((0.5, 0, -30), (5.5, 0, -33), 1.0, 3, BIRCH_DARK)
    m += cone((0.2, 0, -20), (-4.5, 0, -23), 1.0, 3, BIRCH_DARK)
    return m


def archmage_wand():
    """A black wand with a winged gilt hilt, its sapphire in a gold crescent."""
    L = 48
    m = shaft(1, -10, 2.3, "#2a2a3a")
    m += shaft(-9.5, -13, 3.4, GOLD, 8)
    for side in (-1, 1):
        m += blade([(side * 3, -10), (side * 9, -8), (side * 8, -14), (side * 3, -13)], 1.2, GOLD, inset=0.2)
    m += shaft(-13, -L + 14, 1.9, "#2a2a3a", r1=1.2)
    m += _bipyramid((0, 0, -L + 7), 3.8, 6.0, RUNE)
    m += lit(sphere((-1.2, 2.2, -L + 8), 1.2, 4, 2, RUNE_LIGHT))
    m += _crescent((0, 0, -L + 7), 6.2, GOLD, thick=1.3, span=240)
    return m


def starweaver_wand():
    """A night-blue rod ending in a glowing five-point star with orbiting sparks."""
    L = 48
    m = shaft(1, -10, 2.3, NIGHT)
    m += shaft(-9.5, -13, 3.4, SILVER, 8)
    m += shaft(-13, -L + 12, 1.8, NIGHT, r1=1.2)
    m += _star((0, 0, -L + 6), 9.5, 4.2, 5, STAR, glow=True)
    m += _orbit((0, 0, -L + 6), 11.5, 6, RUNE_LIGHT, size=1.1, tilt=0.2)
    return m


def cracked_crystal():
    """A raw, jagged shard lashed to the grip with cord."""
    m = shaft(1, -8, 2.4, STRAP)
    m += column([(-7, 4, 3), (-12, 9, 5.5)], 5, IRON)
    m += sphere((0, 0, -27), (11, 8, 16), 5, 3, DULL_ARCANE).jitter(1.6, 4)
    m += sphere((-3, 6, -22), (2.6, 1.6, 4), 4, 2, ("#a898c0"), glow=False)
    m += bands([-18, -30], 12.0, ROPE, 1.8, 6)
    for a, b in (((-4, 8.4, -22), (2, 8.6, -30)), ((5, 7.8, -25), (8, 6.4, -32))):
        m += tube([a, b], [0.4, 0.4], 3, "#3a304a")
    return m


def caged_crystal():
    """A cut blue gem in a gold lattice, a ring about its waist."""
    m = shaft(1, -8, 2.4, STRAP)
    m += column([(-7, 4, 3), (-12, 10, 6), (-14, 11, 6.5)], 6, GOLD)
    m += _bipyramid((0, 0, -29), 11, 17, RUNE)
    m += lit(sphere((-3, 5.5, -25), (2.4, 1.6, 4), 4, 2, RUNE_LIGHT))
    m += _cage((0, 0, -29), 12.4, 17.5, GOLD, n=3)
    m += tube([(11.5 * math.cos(t), 11.5 * 0.75 * math.sin(t), -29) for t in np.linspace(0, 2 * math.pi, 9)],
              [1.0] * 9, 4, GOLD)
    return m


def starheart_catalyst():
    """A dark star-heart crystal with a bright core, shards and an astral ring."""
    m = shaft(1, -8, 2.4, NIGHT)
    m += column([(-7, 4, 3), (-12, 10, 6), (-14, 11, 6.5)], 6, SILVER)
    m += _bipyramid((0, 0, -29), 9, 15, NIGHT, n=5)
    m += _star((0, 6.0, -29), 7.0, 2.8, 4, STAR, glow=True, thick=1.0)
    m += tube([(16 * math.cos(t), 6 * math.sin(t), -29 + 5 * math.sin(t) + 3 * math.cos(t)) for t in np.linspace(0, 2 * math.pi, 11)],
              [0.8] * 11, 4, SILVER)
    for side in (-1, 1):
        m += lit(_bipyramid((side * 17, 0, -22 - side * 8), 2.2, 4.2, RUNE_LIGHT, n=4))
    return m


def birch_staff():
    """A birch staff forked at the top around a rough stone."""
    L = 101
    m = shaft(1, -L + 22, 2.5, BIRCH)
    m += bands([-L + 44, -L + 62], 3.2, BIRCH_DARK, 2)
    for side in (-1, 1):
        m += tube([(0, 0, -L + 24), (side * 4, 0, -L + 16), (side * 6.5, 0, -L + 7), (side * 5, 0, -L - 1)],
                  [1.8, 1.5, 1.2, 0.5], 4, BIRCH).jitter(0.2, 2)
    m += sphere((0, 0, -L + 11), (4.2, 3.6, 6.4), 4, 3, DULL_ARCANE).jitter(0.8, 6)
    return m


def archmage_staff():
    """A black staff with gold bands, a sapphire in a crescent and wings."""
    L = 101
    m = shaft(1, -L + 22, 2.5, "#2a2a3a")
    m += bands([-L + 44, -L + 62], 3.2, GOLD, 2)
    m += shaft(-L + 22, -L + 28, 3.6, GOLD, 8)
    m += _bipyramid((0, 0, -L + 11), 5.2, 8.5, RUNE)
    m += lit(sphere((-1.5, 2.2, -L + 12), (1.6, 1.0, 2.8), 4, 2, RUNE_LIGHT))
    m += _crescent((0, 0, -L + 11), 9.0, GOLD, thick=1.8, span=250)
    for side in (-1, 1):
        m += feather(side * 2.5, -L + 29, 14, side * 125, 2.6, FEATHER)
        m += feather(side * 2.5, -L + 32, 11, side * 100, 2.2, FEATHER)
    m += _orbit((0, 0, -L + 36), 6.0, 5, RUNE_LIGHT, size=1.2, tilt=0.3)
    return m


def sunspire_staff():
    """A tall night-blue staff topped by a spire of starlight and a radiant ring."""
    L = 101
    m = shaft(1, -L + 22, 2.5, NIGHT)
    m += bands([-L + 44, -L + 62], 3.2, SILVER, 2)
    m += shaft(-L + 22, -L + 28, 3.8, SILVER, 8)
    m += _star((0, 0, -L + 8), 15, 6.0, 8, SUNFIRE, glow=True, thick=1.2)
    m += _star((0, 0.8, -L + 8), 9, 4.0, 4, STAR, glow=True, thick=1.4, phase=math.pi / 8)
    m += lit(sphere((0, 1.6, -L + 8), 3.4, 5, 3, STAR))
    m += lit(cone((0, 0, -L + 6), (0, 0, -L - 8), 2.4, 4, SUNFIRE))
    return m


# --- Cleric ---

def rope_scourge():
    return swap(penitent_lash(), {LEATHER: ROPE, GOLD: WOOD})


def hierophant_scourge():
    m = swap(penitent_lash(), {LEATHER: LAPIS})
    m += shaft(-5, -7, 2.8, GOLD, 8)
    return m


def pontiff_sunlash():
    m = swap(penitent_lash(), {LEATHER: WHITE_GOLD})
    m += sphere((0, 0, 3.0), 3.0, 6, 3, SUNFIRE, glow=True)
    return m


def wooden_ankh():
    return swap(sunward_seal(), {GOLD: WOOD, GOLD_DARK: WOOD_DARK, DAWN: (WOOD_LIGHT, False), IVORY: (WOOD_LIGHT, False)})


def hierophant_seal():
    return swap(sunward_seal(), {GOLD_DARK: LAPIS, IVORY: ("#c8202e", True)})


def blazing_ankh():
    m = swap(sunward_seal(), {GOLD: WHITE_GOLD, DAWN: SUNFIRE})
    for k in range(7):
        a = math.radians(-90 + k * 30)
        p = (9 * math.cos(a), 0, 11 + 9 * math.sin(a))
        m += lit(cone(p, (p[0] * 1.5, 0, p[2] + 5), 1.6, 3, SUNFIRE))
    return m


def acolyte_staff():
    return swap(last_rite_sceptre(), {IVORY: WOOD, GOLD: ROPE, DAWN: (WOOD_LIGHT, False)})


def solar_disc_sceptre():
    L = 105
    m = swap(last_rite_sceptre(), {IVORY: GOLD_DARK})
    c = -L + 13
    m += slab([(12 * math.cos(2 * math.pi * k / 16), c + 12 * math.sin(2 * math.pi * k / 16)) for k in range(16)],
              1.6, GOLD, axis="y", inset=0.3)
    m += _sun((0, 1.6, c), 7.5, DAWN, glow=True)
    m += cone((-4, 0, c + 13), (-9, 0, c + 15), 1.6, 4, LAPIS) + cone((4, 0, c + 13), (9, 0, c + 15), 1.6, 4, LAPIS)
    return m


def sun_pontiff_sceptre():
    L = 105
    m = swap(last_rite_sceptre(), {IVORY: WHITE_GOLD, DAWN: SUNFIRE})
    c = -L + 13
    m += _sun((0, 0, c), 17.0, SUNFIRE, rays=12, thick=1.0, glow=True).move(0, -1.0, 0)
    return m


# --- Ranger ---

def feather(x, z, length, angle, width, color, glow=False, thick=0.9):
    """A flat feather from (x, z) pointing `angle` degrees from straight down
    (positive toward +x)."""
    a = math.radians(angle)
    ux, uz = math.sin(a), -math.cos(a)
    vx, vz = -uz, ux
    prof = [(0, 0), (0.3, 1.0), (0.75, 0.7), (1.0, 0.0), (0.75, -0.7), (0.3, -1.0)]
    pts = [(x + ux * length * p + vx * width * q, z + uz * length * p + vz * width * q) for p, q in prof]
    return slab(pts, thick, color, axis="y", inset=0.2, glow=glow)


def _wing(x, z, side, spread, length, color, glow=False, n=4):
    """A fan of feathers sweeping out from (x, z), to one side."""
    m = Mesh()
    for k in range(n):
        m += feather(x, z, length - k * 1.5, side * (spread + k * 16), 2.2, color, glow)
    return m


def poacher_knives():
    """A skinning knife: short, broad and notched, a rope-bound grip, no guard."""
    m = tube([(0, 0, 0), (0, 0, -16)], [2.2, 2.0], 5, LEATHER)
    m += bands([-3, -7, -11], 2.6, ROPE, 1.8, 5)
    m += box((0, 0, 1), (3.4, 2.4, 2.4), RUST)
    m += blade([(-3.4, -17), (3.4, -17), (6.0, -27), (4.5, -36), (-0.5, -42), (-3.6, -30)], 2.2, RUST_EDGE, inset=0.35)
    m += blade([(-3.6, -30), (-0.5, -42), (-0.5, -36), (-2.4, -30)], 2.3, RUST, inset=0.2)
    for z in (-24, -29):
        m += box((5.6, 0, z), (2.2, 2.6, 1.6), "#2a2420")
    return m


def falconer_knives():
    """A talon-curved blade with a talon guard and a feather tassel."""
    m = tube([(0, 0, 0), (0, 0, -16)], [2.0, 2.0], 6, FALCON)
    m += bands([-4, -8, -12], 2.4, LEATHER, 1.6)
    m += _wing(1.6, -1, 1, 160, 9, FEATHER, n=2)
    m += _wing(-1.6, -1, -1, 160, 8, FALCON, n=1)
    m += box((0, 0, -17), (5, 2.6, 2), GILT)
    for side in (-1, 1):
        m += cone((side * 3.4, 0, -17), (side * 5.2, 0, -23), 1.3, 4, STEEL_MID)
    m += blade([(-2.6, -18), (2.8, -18), (6.2, -30), (6.4, -42), (3.4, -52), (-0.2, -56), (1.8, -44), (-0.8, -32)],
               2.2, STEEL, inset=0.4)
    m += blade([(1.8, -44), (-0.2, -56), (3.4, -52), (4.4, -46)], 2.3, FEATHER, inset=0.15)
    return m


def stormfeather_knives():
    """A long, thin lightning blade between two wings of feathers."""
    m = tube([(0, 0, 0), (0, 0, -16)], [1.9, 1.9], 6, STORM)
    m += bands([-4, -8, -12], 2.3, GOLD, 1.2)
    m += sphere((0, 0, 0.2), 2.4, 5, 3, GOLD)
    m += box((0, 0, -17), (5, 2.6, 2.2), GOLD)
    m += _wing(2.4, -17, 1, 150, 11, FEATHER, n=3) + _wing(-2.4, -17, -1, 150, 11, FEATHER, n=3)
    m += blade([(-2.2, -18), (2.2, -18), (2.0, -28), (4.2, -33), (1.4, -38), (3.2, -46), (0, -57), (-1.6, -42),
                (-1.0, -32)], 2.2, STEEL, inset=0.35)
    m += blade([(-0.6, -20), (0.6, -20), (0.8, -28), (-0.2, -34), (1.2, -38), (0.4, -48), (-0.4, -42), (0, -34),
                (-0.8, -28)], 2.5, LIGHTNING, inset=0.0, glow=True)
    return m


def poacher_crossbow():
    """A crude crossbow: a plank stock and one bent branch tied on with twine."""
    m = shaft(1, -38, 2.4, WOOD)
    m += box((0, 0, -25), (4.6, 3.6, 20), WOOD_LIGHT)
    pts = [(-17, 0, -34), (-10, 0, -42), (0, 0, -43), (10, 0, -42), (17, 0, -34)]
    m += tube(pts, [1.8, 2.4, 2.8, 2.4, 1.8], 5, WOOD_DARK).jitter(0.3, 4)
    m += bands([-34, -40], 3.4, ROPE, 2.4, 5)
    m += tube([(-17, 0.5, -34), (0, 0.5, -29), (17, 0.5, -34)], [0.5] * 3, 4, ROPE)
    m += box((0, 2.6, -33), (1.4, 1.4, 20), WOOD_DARK) + cone((0, 2.6, -43), (0, 2.6, -48), 1.5, 4, RUST_EDGE)
    return m


def falconer_crossbow():
    """A hawk-head stock, limbs swept forward like wings with feathered tips."""
    m = shaft(1, -36, 2.6, FALCON)
    m += box((0, 0, -24), (5.2, 4.2, 20), FALCON)
    m += sphere((0, 0, -43), (4.4, 3.4, 5.4), 5, 3, FALCON)
    m += cone((0, 0, -45), (0, 0, -52), 2.2, 4, GILT)
    for side in (-1, 1):
        m += sphere((side * 2.4, 2.8, -42), 0.9, 4, 2, FEATHER)
    pts = [(-23, 0, -34), (-14, 0, -42), (0, 0, -44), (14, 0, -42), (23, 0, -34)]
    m += tube(pts, [1.2, 2.2, 2.6, 2.2, 1.2], 5, STEEL)
    m += tube([(-23, 0.5, -34), (0, 0.5, -29), (23, 0.5, -34)], [0.4] * 3, 4, STRING)
    for side in (-1, 1):
        m += _wing(side * 21, -35, side, 150, 9, FEATHER, n=3)
    m += box((0, 2.6, -33), (1.4, 1.4, 20), LEATHER) + cone((0, 2.6, -43), (0, 2.6, -48), 1.6, 4, STEEL)
    return m


def stormfeather_arbalest():
    """A gold double-limbed arbalest with a lightning string and winged guard."""
    m = shaft(1, -38, 2.8, STORM)
    m += box((0, 0, -25), (6, 4.4, 22), STORM)
    m += box((0, 2.4, -25), (2.2, 0.8, 20), GOLD)
    for z, w in ((-38, 25), (-46, 20)):
        pts = [(-w, 0, z + 5), (-w * 0.55, 0, z - 1), (0, 0, z - 3), (w * 0.55, 0, z - 1), (w, 0, z + 5)]
        m += tube(pts, [1.2, 2.0, 2.4, 2.0, 1.2], 5, GOLD)
        m += lit(tube([(-w, 0.5, z + 5), (0, 0.5, z + 9), (w, 0.5, z + 5)], [0.45] * 3, 4, LIGHTNING))
        for side in (-1, 1):
            m += cone((side * w, 0, z + 5), (side * (w + 4), 0, z + 11), 1.5, 3, LIGHTNING, squash=0.4)
    for side in (-1, 1):
        m += _wing(side * 5, -28, side, 80, 13, FEATHER, n=3)
    m += box((0, 2.6, -35), (1.6, 1.6, 24), "#1e2a4a") + lit(cone((0, 2.6, -48), (0, 2.6, -56), 1.8, 4, LIGHTNING))
    return m


def poacher_shortbow():
    """A crooked branch bow with twine and a leaf-green knot."""
    m = _bow(70, 16, WOOD_DARK, grip=ROPE).jitter(0.5, 3)
    m += bands([-12, 12], 3.2, ROPE, 3, 5).move(7.2, 0, 0)
    m += cone((6, 0, 21), (11, 0, 24), 1.6, 3, WOOD_DARK)
    return m


def bone_recurve():
    """A bone recurve with hawk-beak tips and a trailing feather tassel."""
    m = _bow(86, 18, BONE, recurve=6.0, grip=FALCON)
    for z in (-6, -3, 0):
        m += cone((14, 0, z), (19, 0, z - 4), 1.6, 3, FEATHER if z % 2 else FALCON)
    for s in (-1, 1):
        m += cone((-8.0, 0, s * 43), (-12.0, 0, s * 49), 1.8, 4, GILT)
    m += _wing(-8, -42, -1, 170, 8, FALCON, n=2) + _wing(-8, -42, 1, 170, 7, FEATHER, n=1)
    return m


def stormfeather_longbow():
    """A gilt longbow whose limbs grow wings of storm feathers."""
    m = swap(_bow(94, 22, STORM, recurve=7.0, grip=GOLD), {STRING: (LIGHTNING, True)})
    for s in (-1, 1):
        for k in range(4):
            z = s * (12 + k * 8)
            m += feather(1 + k * -0.6, z, 12 - k * 1.2, -100 + s * 25, 2.4, FEATHER if k % 2 else LIGHTNING,
                         glow=bool(k % 2 == 0))
        m += box((-8.0, 0, s * 46.0), (3.4, 3.4, 3.4), GOLD)
    for z in (-8, -4, 0, 4):
        m += cone((15, 0, z), (21, 0, z - 4), 1.8, 3, FEATHER if z % 8 else LIGHTNING)
    return m


# --- Crusader ---

def squire_flail():
    return swap(censer_flail(), {GOLD: IRON, WOOD_DARK: WOOD})


def squire_flail_head():
    m = sphere((0, 0, 0), (9, 9, 9), 8, 5, IRON)
    m += spikes_on_ball((0, 0, 0), 9, 4, STEEL_DARK, n=10, base=1.6)
    m += cone((0, 0, 8), (0, 0, 11), 2.0, 6, IRON)
    return m


def lionheart_censer():
    return swap(censer_flail(), {WOOD_DARK: CRIMSON, IRON: GILT})


def lionheart_censer_head():
    m = swap(censer_head(), {IRON: GILT, GOLD: CRIMSON})
    for side in (-1, 1):
        m += sphere((side * 9, 2, 6), (2.6, 1.6, 2.6), 5, 2, GILT)
    return m


def seraph_censer():
    return swap(censer_flail(), {WOOD_DARK: WHITE_GOLD, IRON: SILVER})


def seraph_censer_head():
    m = swap(censer_head(), {IRON: WHITE_GOLD, EMBER: STAR})
    for k in range(5):
        a = math.radians(-60 + k * 30)
        m += lit(cone((8 * math.sin(a), 6, 8 * math.cos(a)), (13 * math.sin(a), 6, 13 * math.cos(a) + 3), 1.8, 3,
                      SUNFIRE))
    return m


def squire_morning_star():
    return swap(dawnbreaker(), {GOLD: IRON, RED: LEATHER, DAWN: None, STEEL: STEEL_MID})


def lionheart_morning_star():
    L = 110
    m = swap(dawnbreaker(), {GOLD: GILT, RED: CRIMSON})
    m += fur_ring_like((0, 0, -L + 36), 6.0, "#c87a2c")
    return m


def fur_ring_like(c, r, color):
    m = Mesh()
    for k in range(8):
        a = 2 * math.pi * k / 8
        m += sphere((c[0] + r * math.cos(a), r * math.sin(a), c[2]), 2.2, 4, 2, color)
    return m.jitter(0.3, 3)


def falling_star():
    L = 110
    m = swap(dawnbreaker(), {GOLD: (STAR, True), RED: WHITE_GOLD, STEEL: WHITE_GOLD, WOOD_DARK: "#e8e0cc"})
    c = (0, 0, -L + 19)
    for k in range(5):
        a = math.radians(60 + k * 15)
        m += lit(cone((c[0] + 12 * math.cos(a), 0, c[2] + 12 * math.sin(a)),
                      (c[0] + 24 * math.cos(a), 0, c[2] + 24 * math.sin(a)), 3.0 - k * 0.3, 4, SUNFIRE))
    return m


# --- Gladiator ---

def _laurel(center, r, color, n=10, size=2.2, tilt=0.5):
    """A ring of leaves around a point (the imperator's wreath)."""
    m = Mesh()
    for k in range(n):
        a = 2 * math.pi * k / n
        c = (center[0] + r * math.cos(a), center[1], center[2] + r * math.sin(a))
        m += cone((c[0], c[1], c[2] - size * 0.6), (c[0], c[1], c[2] + size), size * 0.6, 3, color, squash=tilt)
    return m


def chipped_hatchet():
    """A pit scrapper's hatchet: a small rough wedge lashed to a short shaft."""
    L = 62
    m = shaft(1, -L, 2.4, WOOD_DARK)
    m += bands([-3, -7, -11], 3.0, ROPE, 2.4)
    hz_ = -L + 18
    m += box((0, 0, hz_), (6, 5, 11), RUST)
    m += blade([(2, hz_ + 6), (11, hz_ + 8), (14, hz_ + 2), (12.5, hz_ - 3), (15, hz_ - 8), (9, hz_ - 9), (2, hz_ - 5)],
               2.8, RUST_EDGE, inset=0.35).jitter(0.3, 2)
    m += box((13.8, 0, hz_ - 1), (2.2, 3.2, 2.2), "#2a2420")
    m += tube([(0, 0, hz_ + 5), (-5, 0, hz_ + 1), (-7, 0, hz_ - 6)], [1.6, 1.4, 0.4], 4, ROPE)
    return m


def myrmidon_axe():
    """A black bronze crescent axe: horns above and below, a serrated back."""
    L = 62
    m = shaft(1, -L, 2.4, "#2a2420")
    m += bands([-3, -7], 3.0, BLACK_BRONZE, 3)
    hz_ = -L + 18
    m += box((0, 0, hz_), (8, 6, 14), BLACK_BRONZE)
    m += blade([(3, hz_ + 9), (9, hz_ + 14), (17, hz_ + 20), (13, hz_ + 8), (15, hz_ + 1), (13, hz_ - 8), (17, hz_ - 20),
                (9, hz_ - 14), (3, hz_ - 9)], 3.0, DARK_STEEL, inset=0.4)
    m += blade([(16, hz_ + 19), (13.4, hz_ + 8), (15.2, hz_ + 1), (13.4, hz_ - 8), (16, hz_ - 19), (17.6, hz_ + 1)], 3.1,
               CRIMSON, inset=0.15)
    for k in range(4):
        z = hz_ + 6 - k * 4.4
        m += cone((-3, 0, z), (-10, 0, z - 1.5), 1.5, 3, DARK_STEEL)
    return m


def imperator_axe():
    """A gold and purple double-bitted axe in a laurel wreath, with tassels."""
    L = 62
    m = shaft(1, -L, 2.4, "#3a2a30")
    m += bands([-3, -7], 3.0, GOLD, 3)
    hz_ = -L + 18
    m += box((0, 0, hz_), (7, 6, 10), GOLD)
    for side in (-1, 1):
        m += blade([(side * 3, hz_ + 6), (side * 13, hz_ + 14), (side * 18, hz_ + 4), (side * 18, hz_ - 4),
                    (side * 13, hz_ - 14), (side * 3, hz_ - 6)], 3.0, STEEL, inset=0.4)
        m += blade([(side * 17.4, hz_ + 4), (side * 18.6, hz_), (side * 17.4, hz_ - 4), (side * 15, hz_ - 8),
                    (side * 15, hz_ + 8)], 3.1, GOLD, inset=0.15)
    m += _laurel((0, 0, hz_), 8.5, GILT, n=8, size=2.0)
    for side in (-1, 1):
        m += tube([(side * 3, 0, hz_ - 6), (side * 4, 0, hz_ - 12), (side * 3.5, 0, hz_ - 19)], [1.6, 1.8, 1.0], 4, PURPLE)
    return m


def pit_halberd():
    """A pit halberd: a rusty hatchet blade lashed beside a short spike."""
    L = 124
    m = shaft(1, -L + 14, 2.4, WOOD_DARK)
    m += bands([-8, -30], 3.0, ROPE, 3)
    hz = -L + 36
    m += box((0, 0, hz), (6, 5.5, 10), RUST)
    m += blade([(2, hz + 6), (11, hz + 8), (14, hz + 1), (12, hz - 6), (2, hz - 5)], 2.8, RUST_EDGE, inset=0.35).jitter(0.3, 5)
    m += blade([(0, hz - 6), (3.6, hz - 12), (0, -L + 2), (-3.6, hz - 12)], 2.4, RUST_EDGE, inset=0.4)
    m += bands([hz + 4, hz - 2], 3.8, ROPE, 2.0)
    return m


def myrmidon_halberd():
    """A black bronze glaive: one wide serrated blade sweeping into a hook."""
    L = 124
    m = shaft(1, -L + 14, 2.4, "#2a2420")
    m += bands([-8, -30], 3.0, BLACK_BRONZE, 3)
    hz_ = -L + 36
    m += box((0, 0, hz_), (6, 5.5, 12), BLACK_BRONZE)
    m += blade([(2, hz_ + 8), (12, hz_ + 12), (18, hz_ + 4), (16, hz_ - 8), (10, hz_ - 20), (4, -L + 4), (0, -L), (-3, hz_ - 14),
                (-3, hz_ - 2)], 3.0, DARK_STEEL, inset=0.4)
    m += blade([(15, hz_ + 4), (13.6, hz_ - 8), (9, hz_ - 19), (12, hz_ - 8), (16.4, hz_ + 4)], 3.1, CRIMSON, inset=0.1)
    for k in range(5):
        z = hz_ + 8 - k * 6
        m += cone((-2.5, 0, z), (-8.5, 0, z - 2), 1.3, 3, DARK_STEEL)
    return m


def eagle_standard():
    """A legion standard: a gold eagle over a laurel wreath on the halberd's
    head, a purple banner hanging below."""
    L = 124
    m = shaft(1, -L + 14, 2.4, "#3a2a30")
    m += bands([-8, -30], 3.0, GOLD, 3)
    hz_ = -L + 36
    m += box((0, 0, hz_), (6, 5.5, 12), GOLD)
    m += blade([(2, hz_ + 8), (13, hz_ + 12), (17, hz_), (13, hz_ - 12), (2, hz_ - 6)], 3.0, STEEL, inset=0.4)
    m += blade([(15.8, hz_ + 8), (17.4, hz_), (14, hz_ - 11), (15.4, hz_ - 1)], 3.1, GOLD, inset=0.15)
    m += blade([(0, hz_ - 6), (4.5, hz_ - 14), (0, -L), (-4.5, hz_ - 14)], 2.6, STEEL)
    top = hz_ + 16
    m += sphere((0, 0, top + 2), (2.6, 2.4, 3.0), 5, 3, GOLD)
    for side in (-1, 1):
        m += slab([(0, top), (side * 12, top + 8), (side * 14, top + 2), (side * 8, top - 2)], 1.4, GOLD, axis="y",
                  inset=0.3)
    m += _laurel((0, 0, hz_ + 8), 6.0, GILT, n=8, size=1.8)
    m += slab([(-6, hz_ + 2), (6, hz_ + 2), (6, hz_ - 16), (0, hz_ - 12), (-6, hz_ - 16)], 0.8, PURPLE, axis="y",
              inset=0.0).move(0, 2.4, 0)
    return m


# --- Monk ---

def novice_wraps():
    return swap(dawnfist_wraps(), {IVORY: GREY_CLOTH, "#d6ccb6": "#8a8478", GOLD_DARK: None, GOLD: None})


def iron_lotus_fists():
    m = swap(dawnfist_wraps(), {IVORY: IRON, "#d6ccb6": STEEL_DARK, GOLD_DARK: LOTUS, GOLD: (LOTUS_LIGHT, False)})
    return m


def wraps_of_light():
    return swap(dawnfist_wraps(), {IVORY: "#fbf6ea", "#d6ccb6": (LIGHT, True), GOLD_DARK: GOLD})


def novice_scythe():
    return swap(windreaper(), {"#d8bf92": WOOD, SAFFRON: ROPE, GOLD: IRON, STEEL: STEEL_MID, "#8fd8c8": None})


def lotus_blade():
    L = 110
    m = swap(windreaper(), {SAFFRON: LOTUS, "#8fd8c8": LOTUS_LIGHT, "#d8bf92": "#3a3438"})
    c = (0, 0, -L + 12)
    for k in range(6):
        a = math.radians(k * 60)
        m += cone((c[0], 3.0, c[2]), (c[0] + 5 * math.cos(a), 3.4, c[2] + 5 * math.sin(a)), 1.6, 3, LOTUS_LIGHT,
                  squash=0.4)
    return m


def ascended_reaper():
    m = swap(windreaper(), {"#d8bf92": "#fbf6ea", SAFFRON: GOLD, STEEL: (LIGHT, True), "#8fd8c8": (LIGHT, True)})
    return m


# --- Scholar ---

def scribe_scroll():
    return swap(litany_scroll(), {DAWN: (INK, False), GOLD: WOOD_DARK, CRIMSON: None})


def loremaster_scroll():
    m = swap(litany_scroll(), {WOOD: BURGUNDY, CRIMSON: ("#b8202a", False)})
    return m


def scroll_of_ages():
    return swap(litany_scroll(), {DAWN: (SCRIPT, True), WOOD: ARCHIVE, INK: (SCRIPT, True), CRIMSON: GOLD})


def scribe_ledger():
    return swap(codex_of_ages(), {TOME: "#6a4a30", GOLD: "#4a3424", ARCANE: (INK, False), ARCANE_LIGHT: None,
                                  CRIMSON: None})


def chained_codex():
    m = swap(codex_of_ages(), {TOME: BURGUNDY, ARCANE: (RUNE, True)})
    m += tube([(-16, -2.0, 4), (-20, -2.4, -2), (-18, -2.4, -10), (-12, -2.4, -16)], [0.7] * 4, 4, IRON)
    m += box((0, -2.6, -12.5), (3.0, 1.6, 3.4), IRON)
    return m.rot("x", 0)


def lectern_tome():
    m = swap(codex_of_ages(), {TOME: ARCHIVE, ARCANE: (SCRIPT, True), ARCANE_LIGHT: (SCRIPT, True), INK: (SCRIPT, True)})
    for k, (x, z) in enumerate(((-18, 12), (17, 14), (-14, -14))):
        p = slab([(-2.4, -3), (2.4, -3), (2.4, 3), (-2.4, 3)], 0.4, PARCH, axis="y", inset=0.0)
        m += p.rot("z", 20 * (k - 1)).move(x, 3.0, z)
    return m


# --- Druid ---

def crooked_branch():
    m = tube([(0, 0, 1), (1.5, 0.3, -14), (-1.2, 0.4, -30), (2.0, 0.2, -46), (0, 0.4, -60)], [2.8, 3.2, 4.0, 5.2, 4.0],
             6, BARK).jitter(0.6, 5)
    m += cone((2.0, 0.2, -36), (7.0, 0.6, -40), 1.4, 4, BARK_DARK)
    m += cone((-1.5, 0.3, -50), (-6.0, 0.4, -55), 1.2, 4, BARK_DARK)
    m += sphere((1.0, 4.0, -48), (2.6, 1.6, 2.6), 4, 2, MOSS)
    return m


def thornwarden_cudgel():
    m = swap(thornroot_cudgel(), {BARK: ELDER_BARK, BONE: THORN, MOSS: "#54565c", LEAF: "#7a7c80"})
    for k in range(8):
        a = k * 2.0 + 1.0
        z = -32 - k * 3.6
        m += cone((math.cos(a) * 7, math.sin(a) * 6, z), (math.cos(a) * 12, math.sin(a) * 9, z + 1), 1.2, 3, THORN)
    return m


def worldroot_club():
    m = swap(thornroot_cudgel(), {BARK: ELDER_BARK, BARK_DARK: "#33281f", BONE: (SAP, True), LEAF: BLOSSOM,
                                  MOSS: "#3e6028"})
    for x, z in ((-6, -40), (6, -46), (0, -58)):
        m += sphere((x, 7.0, z), 2.0, 5, 2, BLOSSOM) + sphere((x, 8.4, z), 0.9, 4, 2, "#fde0ee", glow=True)
    return m


def sharpened_branch():
    L = 108
    m = shaft(1, -L + 18, 2.3, BARK).jitter(0.4, 7)
    m += tube([(0, 0, -L + 20), (0, 0, -L)], [2.6, 0.2], 6, WOOD_LIGHT)
    m += tube([(0, 2.0, -L + 22), (0, 2.0, -L + 28)], [2.8, 2.8], 4, ROPE)
    return m


def thornwarden_spear():
    m = swap(elderthorn_spear(), {MOSS: "#54565c", LEAF: THORN, BARK: ELDER_BARK})
    for z in (-12, -36, -62):
        m += cone((-2.0, 0.6, z), (-6.0, 1.0, z - 3), 1.2, 3, THORN)
    return m


def world_tree_spear():
    m = swap(elderthorn_spear(), {BARK: ELDER_BARK, LEAF: BLOSSOM, BONE: (SAP, True), MOSS: "#3e6028"})
    return m


# --- Assassin ---

def rusty_dagger():
    m = shaft(1, -14, 2.2, LEATHER)
    m += box((0, 0, -15), (9, 3, 2.2), RUST)
    m += blade([(-3.0, -16), (3.0, -16), (2.4, -40), (0, -48), (-2.4, -40)], 2.2, RUST_EDGE)
    m += box((2.4, 0, -30), (1.4, 2.4, 2.0), "#2a2420")
    return m


def frostfang_kris():
    return swap(rimeblood_kris(), {BLACK: BONE, CRIMSON: BLOOD, STEEL_DARK: BONE, FROST: ICE})


def wraith_kris():
    m = swap(rimeblood_kris(), {BLACK: WRAITH, CRIMSON: (ICE, True), STEEL_DARK: WRAITH, FROST: BLACK_ICE})
    m += lit(shaft(-16, -46, 0.6, ICE, 4))
    return m


def cutpurse_blade():
    return swap(gloamfrost_spellblade(), {FROST: STEEL_MID, FROST_LIGHT: (STEEL, False), CRIMSON: LEATHER,
                                          BLACK: LEATHER})


def frostfang_spellblade():
    return swap(gloamfrost_spellblade(), {CRIMSON: BLOOD, STEEL_DARK: BONE, BLACK: BONE})


def black_ice_spellblade():
    return swap(gloamfrost_spellblade(), {FROST: BLACK_ICE, FROST_LIGHT: (ICE, True), CRIMSON: (ICE, True),
                                          BLACK: WRAITH, STEEL_DARK: WRAITH})


WEAPONS = {
    "birch_wand": (birch_wand, (18, 50), False),
    "archmage_wand": (archmage_wand, (20, 52), False),
    "starweaver_wand": (starweaver_wand, (26, 56), False),
    "cracked_crystal": (cracked_crystal, (36, 46), False),
    "caged_crystal": (caged_crystal, (38, 50), False),
    "starheart_catalyst": (starheart_catalyst, (44, 52), False),
    "birch_staff": (birch_staff, (28, 103), False),
    "archmage_staff": (archmage_staff, (30, 104), False),
    "sunspire_staff": (sunspire_staff, (34, 108), False),
    "rope_scourge": (rope_scourge, (12, 20), False),
    "hierophant_scourge": (hierophant_scourge, (12, 20), False),
    "pontiff_sunlash": (pontiff_sunlash, (14, 22), False),
    "wooden_ankh": (wooden_ankh, (44, 68), True),
    "hierophant_seal": (hierophant_seal, (44, 68), True),
    "blazing_ankh": (blazing_ankh, (48, 72), True),
    "acolyte_staff": (acolyte_staff, (32, 107), False),
    "solar_disc_sceptre": (solar_disc_sceptre, (34, 108), False),
    "sun_pontiff_sceptre": (sun_pontiff_sceptre, (44, 112), False),
    "poacher_knives": (poacher_knives, (20, 55), False),
    "falconer_knives": (falconer_knives, (20, 55), False),
    "stormfeather_knives": (stormfeather_knives, (20, 55), False),
    "poacher_crossbow": (poacher_crossbow, (50, 58), False),
    "falconer_crossbow": (falconer_crossbow, (50, 58), False),
    "stormfeather_arbalest": (stormfeather_arbalest, (54, 58), False),
    "poacher_shortbow": (poacher_shortbow, (36, 80), True),
    "bone_recurve": (bone_recurve, (40, 94), True),
    "stormfeather_longbow": (stormfeather_longbow, (44, 100), True),
    "squire_flail": (squire_flail, (12, 20), False),
    "lionheart_censer": (lionheart_censer, (12, 20), False),
    "seraph_censer": (seraph_censer, (12, 20), False),
    "squire_morning_star": (squire_morning_star, (56, 106), False),
    "lionheart_morning_star": (lionheart_morning_star, (64, 112), False),
    "falling_star": (falling_star, (72, 116), False),
    "chipped_hatchet": (chipped_hatchet, (42, 64), False),
    "myrmidon_axe": (myrmidon_axe, (44, 64), False),
    "imperator_axe": (imperator_axe, (42, 64), False),
    "pit_halberd": (pit_halberd, (40, 126), False),
    "myrmidon_halberd": (myrmidon_halberd, (42, 126), False),
    "eagle_standard": (eagle_standard, (44, 130), False),
    "novice_scythe": (novice_scythe, (52, 112), False),
    "lotus_blade": (lotus_blade, (52, 112), False),
    "ascended_reaper": (ascended_reaper, (52, 112), False),
    "scribe_scroll": (scribe_scroll, (34, 44), True),
    "loremaster_scroll": (loremaster_scroll, (34, 44), True),
    "scroll_of_ages": (scroll_of_ages, (34, 44), True),
    "scribe_ledger": (scribe_ledger, (44, 40), True),
    "chained_codex": (chained_codex, (48, 44), True),
    "lectern_tome": (lectern_tome, (52, 46), True),
    "crooked_branch": (crooked_branch, (26, 66), False),
    "thornwarden_cudgel": (thornwarden_cudgel, (36, 66), False),
    "worldroot_club": (worldroot_club, (34, 66), False),
    "sharpened_branch": (sharpened_branch, (16, 110), False),
    "thornwarden_spear": (thornwarden_spear, (26, 110), False),
    "world_tree_spear": (world_tree_spear, (24, 110), False),
    "rusty_dagger": (rusty_dagger, (18, 52), False),
    "frostfang_kris": (frostfang_kris, (20, 52), False),
    "wraith_kris": (wraith_kris, (20, 52), False),
    "cutpurse_blade": (cutpurse_blade, (30, 107), False),
    "frostfang_spellblade": (frostfang_spellblade, (30, 107), False),
    "black_ice_spellblade": (black_ice_spellblade, (30, 107), False),
}

BOOKS = ("wooden_ankh", "hierophant_seal", "blazing_ankh", "scribe_scroll", "loremaster_scroll", "scroll_of_ages",
         "scribe_ledger", "chained_codex", "lectern_tome")

TURNING_BOOKS = ("scribe_ledger", "chained_codex", "lectern_tome")

GLOVES = {"novice_wraps": novice_wraps, "iron_lotus_fists": iron_lotus_fists, "wraps_of_light": wraps_of_light}

HEADS = {"squire_flail": (squire_flail_head, (26, 28)), "lionheart_censer": (lionheart_censer_head, (32, 32)),
         "seraph_censer": (seraph_censer_head, (34, 36))}
