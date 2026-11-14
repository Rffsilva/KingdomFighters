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
    """A hemp lash on a plain wooden grip bound with twine."""
    m = shaft(1, -14, 2.4, WOOD)
    m += bands([-2, -5, -8, -11], 2.9, ROPE, 1.8)
    m += shaft(-13, -16.5, 2.8, WOOD_DARK, 6)
    return m


def rope_scourge_head():
    """The knotted, frayed end of the rope."""
    m = Mesh()
    for k, (x, z) in enumerate(((0, 2), (-2.6, -2), (2.6, -2.5))):
        m += sphere((x, 0, z), 2.7, 5, 3, ROPE if k % 2 else "#c9aa73")
    for x in (-4, 0, 4):
        m += cone((x, 0, -4), (x * 1.5, 0, -9), 0.9, 3, ROPE)
    return m


def hierophant_scourge():
    """A lapis grip with a gilded pommel and a crook collar."""
    m = shaft(1, -14, 2.4, LAPIS)
    m += shaft(2, -1, 3.4, GOLD, 8) + shaft(-13, -16.5, 3.4, GOLD, 8)
    m += shaft(-5, -7, 3.0, GOLD, 8) + shaft(-9, -10, 3.0, GOLD, 8)
    m += sphere((0, 2.4, -7), 1.1, 4, 2, "#c8202e", glow=True)
    return m


def hierophant_scourge_head():
    """A gilded bead with a lapis eye and two feathers."""
    m = sphere((0, 0, 0), 3.8, 6, 4, GOLD)
    m += sphere((0, 3.0, 0), 1.4, 4, 2, LAPIS)
    for side in (-1, 1):
        m += feather(side * 1.5, 2, 10, side * 150, 2.0, FEATHER)
        m += feather(side * 1.5, 1, 8, side * 170, 1.6, LAPIS)
    return m


def pontiff_sunlash():
    """A white-gold grip with a small solid sun at the pommel."""
    m = shaft(1, -14, 2.4, WHITE_GOLD)
    m += shaft(-13, -16.5, 3.0, GOLD, 8)
    m += _sunball((0, 0, 3.0), 2.6, 2.4, SUNFIRE, STAR, n=10)
    m += shaft(-5, -7, 3.0, GOLD, 8) + shaft(-9, -10, 3.0, GOLD, 8)
    return m


def pontiff_sunlash_head():
    """A blazing solid sun with a gold ring where the lash ends."""
    m = _sunball((0, 0, 0), 5.5, 7.0, SUNFIRE, STAR, n=16)
    m += _ring3((0, 0, 0), 9.5, "y", GOLD, 1.0)
    return m


def wooden_ankh():
    """Two lashed sticks and a twig loop: a crude ankh with no gem."""
    pts = []
    for k in range(19):
        a = 2 * math.pi * k / 18
        pts.append((6.5 * math.sin(a) * (0.55 + 0.45 * (1 - math.cos(a)) / 2), 0, 2 + 9 * (1 - math.cos(a))))
    m = tube(pts, [1.9] * len(pts), 5, WOOD).jitter(0.35, 2)
    m += tube([(-13, 0, 0), (13, 0, 0)], [2.2, 2.2], 5, WOOD_LIGHT).jitter(0.3, 3)
    m += tube([(0, 0, 1), (0, 0, -24)], [2.6, 3.2], 5, WOOD_LIGHT).jitter(0.3, 4)
    for z in (-1.2, 1.2):
        m += shaft(z + 0.8, z - 0.8, 3.6, ROPE, 6)
    m += column([(-1.4, 2.6, 3.0), (-3.6, 2.6, 3.2)], 6, ROPE).move(0, 0, 0)
    return m


def hierophant_seal():
    """A gold ankh with lapis wings spread from its crossbar and a red gem."""
    m = swap(sunward_seal(), {GOLD_DARK: LAPIS, IVORY: ("#c8202e", True), DAWN: ("#c8202e", True)})
    for side in (-1, 1):
        for k in range(4):
            m += feather(side * 14, 0.5 + k * 1.2, 14 - k * 1.6, side * (110 + k * 14), 2.4,
                         LAPIS if k % 2 == 0 else GOLD, thick=1.2).move(0, -1.0, 0)
    return m


def blazing_ankh():
    """A white-gold ankh before a great blazing sun."""
    m = swap(sunward_seal(), {GOLD: WHITE_GOLD, DAWN: SUNFIRE})
    m += _sun((0, -3.0, 8), 24, SUNFIRE, rays=14, thick=1.2, glow=True)
    m += lit(tube([(17 * math.cos(t), -2.0, 8 + 17 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 13)],
                  [1.0] * 13, 4, STAR))
    return m


def acolyte_staff():
    """A shepherd's crook, twine-bound, with a little brass bell."""
    L = 105
    m = shaft(1, -L + 24, 2.4, WOOD)
    m += bands([-8, -38, -68], 3.0, ROPE, 2.4)
    pts = [(0, 0, -L + 26), (0, 0, -L + 12), (4, 0, -L + 3), (11, 0, -L + 2), (15, 0, -L + 9), (12, 0, -L + 16)]
    m += tube(pts, [2.4, 2.4, 2.3, 2.1, 1.8, 1.4], 5, WOOD).jitter(0.2, 1)
    m += sphere((12, 0, -L + 19), 2.6, 5, 3, BRONZE)
    m += cone((12, 0, -L + 20), (12, 0, -L + 24), 1.0, 4, GOLD_DARK)
    return m


def solar_disc_sceptre():
    """A big gold sun disc between two lapis-blue wings, a little glow in its heart."""
    L = 105
    m = shaft(1, -L + 22, 2.2, GOLD_DARK)
    m += bands([-8, -38, -68], 3.0, GOLD, 2.4)
    c = -L + 13
    m += slab([(10.5 * math.cos(2 * math.pi * k / 20), c + 10.5 * math.sin(2 * math.pi * k / 20)) for k in range(20)],
              2.0, GOLD, axis="y", inset=0.3)
    m += _sun((0, 1.4, c), 12.0, GOLD_DARK, rays=8, glow=False, thick=1.0).move(0, -2.0, 0)
    m += slab([(8.0 * math.cos(2 * math.pi * k / 16), c + 8.0 * math.sin(2 * math.pi * k / 16)) for k in range(16)],
              1.4, DAWN, axis="y", inset=0.2, glow=True, center=(0, 1.2, 0))
    m += slab([(3.2 * math.cos(2 * math.pi * k / 10), c + 3.2 * math.sin(2 * math.pi * k / 10)) for k in range(10)],
              1.6, "#c8202e", axis="y", inset=0.2, center=(0, 2.0, 0))
    for side in (-1, 1):
        for k in range(4):
            y0 = c + 4.0 - k * 3.4
            ext = 17.0 - k * 1.3
            pts = [(side * 9.5, y0 + 2.0), (side * ext, y0 - 0.6 + 1.2), (side * (ext - 0.4), y0 - 3.2),
                   (side * 9.5, y0 - 1.6)]
            m += slab(pts, 1.4, LAPIS if k % 2 == 0 else "#4a72c8", axis="y", inset=0.2, center=(0, -1.8, 0))
    m += cone((0, 0, c + 11), (0, 0, c + 16), 2.4, 4, GOLD)
    return m


def _ring3(center, r, axis, color, thick=1.1, n=13):
    """A tube ring around a point, in the x-z plane (axis "y") or the y-z plane (axis "x")."""
    pts = []
    for t in np.linspace(0, 2 * math.pi, n):
        a, b = r * math.cos(t), r * math.sin(t)
        pts.append((center[0] + (a if axis == "y" else 0), center[1] + (b if axis == "x" else 0), center[2] + (b if axis == "y" else a)))
    return tube(pts, [thick] * n, 4, color)


def _sunball(center, r, spike, color, core, n=18):
    """A solid sun: a glowing core ringed by spikes in every direction."""
    m = lit(sphere(center, r, 6, 4, core))
    m += spikes_on_ball(center, r, spike, color, n=n, base=r * 0.32)
    return m


def sun_pontiff_sceptre():
    """A white-gold sceptre crowned by a solid sun held in a gold armillary
    of two crossed rings."""
    L = 105
    m = shaft(1, -L + 24, 2.2, WHITE_GOLD)
    m += bands([-8, -38, -68], 3.0, GOLD, 2.4)
    m += shaft(-L + 24, -L + 30, 3.8, GOLD, 8)
    c = (0, 0, -L + 11)
    m += _sunball(c, 7.5, 9.0, SUNFIRE, STAR, n=22)
    m += _ring3(c, 15.5, "y", GOLD, 1.3) + _ring3(c, 15.5, "x", GOLD, 1.3)
    for side in (-1, 1):
        m += cone((side * 15.5, 0, c[2]), (side * 19, 0, c[2]), 2.0, 4, GOLD)
    m += cone((0, 0, c[2] + 15.5), (0, 0, c[2] + 20), 2.0, 4, GOLD)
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


def _buckler(R, faces, rim, boss, spike=None, n=14):
    """A small round buckler, centered on the hand."""
    m = Mesh()
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        m += slab([(0, 0), (R * math.cos(a0), R * math.sin(a0)), (R * math.cos(a1), R * math.sin(a1))], 2.6,
                  faces[k % len(faces)], axis="y", inset=0.0)
        edge = [(R * math.cos(a0), R * math.sin(a0)), ((R + 1.3) * math.cos(a0), (R + 1.3) * math.sin(a0)),
                ((R + 1.3) * math.cos(a1), (R + 1.3) * math.sin(a1)), (R * math.cos(a1), R * math.sin(a1))]
        m += slab(edge, 3.4, rim, axis="y", inset=0.0)
    m += sphere((0, 1.8, 0), (R * 0.28, 3, R * 0.28), 7, 3, boss)
    if spike:
        m += cone((0, 3.4, 0), (0, 8, 0), 1.8, 4, spike)
    return m


def poacher_buckler():
    """A plank-and-hide buckler tied with twine."""
    return _buckler(16, [WOOD, WOOD_LIGHT], ROPE, WOOD_DARK).jitter(0.3, 5)


def _wings_emblem(spread, y, color, tip):
    """A falcon's spread wings, flat on a shield face: brown wings with cream feather tips."""
    m = Mesh()
    for sg in (-1, 1):
        outline = [(sg * 1.5, -2), (sg * 5, 5), (sg * 10, 9), (sg * spread, 7), (sg * (spread - 2.5), 3.5),
                   (sg * (spread + 0.5), 0.5), (sg * (spread - 3), -2), (sg * (spread - 1), -5.5), (sg * (spread - 5.5), -5),
                   (sg * 8, -7), (sg * 3, -8)]
        m += slab(outline, 1.0, color, axis="y", inset=0.2, center=(0, y, 0))
        tipo = [(sg * (spread - 2.5), 3.5), (sg * (spread + 0.5), 0.5), (sg * (spread - 3), -2), (sg * (spread - 1), -5.5),
                (sg * (spread - 5.5), -5), (sg * (spread - 6), -1)]
        m += slab(tipo, 1.0, tip, axis="y", inset=0.2, center=(0, y + 0.5, 0))
    return m


def falconer_buckler():
    """A cream and brown buckler, a brass rim, a falcon's spread wings and a hooked brass beak as its emblem."""
    m = _buckler(18, [FEATHER, "#e8dcc2"], "#e0b040", GILT)
    for k in range(8):
        a = 2 * math.pi * (k + 0.5) / 8
        m += sphere((19.2 * math.cos(a), 1.6, 19.2 * math.sin(a)), 1.5, 4, 2, "#e0b040")
    m += _wings_emblem(15.5, 1.8, FALCON, "#c9a678")
    # the hooked beak boss
    m += sphere((0, 3.2, 1.0), (4.2, 2.6, 4.2), 6, 3, GILT)
    m += tube([(0, 4.0, 3.5), (0, 5.4, 0.5), (0, 5.0, -4.5), (0, 3.6, -8)], [2.2, 2.0, 1.4, 0], 4, GILT)
    return m


def _bolt(y, color, s=1.0):
    pts = [(4, 17), (-7, 1), (-1, 1), (-5, -16), (8, -2), (2, -2), (7, 8), (1.5, 8)]
    pts = [(p[0] * s, p[1] * s) for p in pts]
    return slab(pts, 1.4, color, axis="y", inset=0.0, glow=True, center=(0, y, 0))


def stormfeather_buckler():
    """A storm-navy buckler with a glowing lightning bolt and a rim of white eagle feathers."""
    m = _buckler(16.5, ["#1c2a52", "#141e3c"], "#c8d4e6", "#3a5a9a")
    n = 16
    for k in range(n):
        a = 2 * math.pi * (k + 0.5) / n
        ca, sa = math.cos(a), math.sin(a)
        r0, r1 = 15.0, 21.8
        w = 3.1
        pts = [(r0 * ca, r0 * sa), (((r0 + r1) / 2) * ca - w * sa, ((r0 + r1) / 2) * sa + w * ca), (r1 * ca, r1 * sa),
               (((r0 + r1) / 2) * ca + w * sa, ((r0 + r1) / 2) * sa - w * ca)]
        m += slab(pts, 1.6 + (k % 2) * 0.6, "#f4f7fc" if k % 2 else "#dde6f2", axis="y", inset=0.2, center=(0, -0.2 + (k % 2) * 0.4, 0))
    m += _bolt(5.2, LIGHTNING)
    return m


def poacher_shortbow():
    """A crooked branch bow with twine and a leaf-green knot."""
    m = _bow(70, 16, WOOD_DARK, grip=ROPE).jitter(0.5, 3)
    m += bands([-12, 12], 3.2, ROPE, 3, 5).move(7.2, 0, 0)
    m += cone((6, 0, 21), (11, 0, 24), 1.6, 3, WOOD_DARK)
    return m


def _bow_pt(height, depth, recurve, t):
    z = (0.5 - t) * height
    x = depth * math.sin(math.pi * t) - depth * 0.55
    tip = abs(t - 0.5) * 2
    if recurve and tip > 0.75:
        x += recurve * (tip - 0.75) * 4
    return x, z


def bone_recurve():
    """A bone recurve: pale knuckled bone limbs with dark joints, carved hawk-beak tips and feather tassels
    in falcon brown and cream."""
    H, D, R = 86, 18, 6.0
    m = _bow(H, D, "#efe8d4", recurve=R, grip=FALCON)
    for t in (0.14, 0.27, 0.36, 0.64, 0.73, 0.86):
        x, z = _bow_pt(H, D, R, t)
        m += sphere((x, 0, z), (3.5, 3.3, 3.0), 5, 2, "#fbf6e6")
        m += sphere((x, 0, z + (1.8 if t < 0.5 else -1.8)), (3.1, 3.0, 1.0), 5, 2, FALCON)
    for t, s in ((0.0, 1), (1.0, -1)):
        x, z = _bow_pt(H, D, R, t)
        # a carved hawk-beak cap: hooks toward the belly
        m += tube([(x - 0.5, 0, z - s * 1.5), (x + 2.5, 0, z - s * 0.5), (x + 6.0, 0, z - s * 1.0), (x + 8.0, 0, z - s * 5.0)],
                  [2.6, 2.4, 1.8, 0], 5, FALCON)
        m += sphere((x, 0, z - s * 2.0), (2.6, 2.6, 1.8), 5, 2, "#fbf6e6")
        # the feather tassel hanging along the limb
        for dx, col, ln in ((3.2, FALCON, 15), (5.6, FEATHER, 12), (0.4, FEATHER, 10)):
            m += tube([(x + dx, 0.4, z - s * 2), (x + dx + 1.2, 0.4, z - s * (2 + ln * 0.5)), (x + dx + 0.4, 0.4, z - s * (2 + ln))],
                      [0.5, 1.6, 0], 4, col, squash=0.5)
    for z in (-6, -3, 0):
        m += cone((14, 0, z), (19, 0, z - 4), 1.8, 3, FEATHER if z % 2 else FALCON)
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
    """A plain wooden handle with iron caps."""
    m = swap(censer_flail(), {GOLD: IRON, WOOD_DARK: WOOD})
    m += bands([-4, -8], 3.0, ROPE, 1.8)
    return m


def squire_flail_head():
    m = sphere((0, 0, 0), (9, 9, 9), 8, 5, IRON)
    m += spikes_on_ball((0, 0, 0), 9, 4, STEEL_DARK, n=10, base=1.6)
    m += cone((0, 0, 8), (0, 0, 11), 2.0, 6, IRON)
    return m


def lionheart_censer():
    """A crimson handle with a gilded lion's-head pommel."""
    m = swap(censer_flail(), {WOOD_DARK: CRIMSON, GOLD: GILT, IRON: GILT})
    m += sphere((0, 0, 3.4), 3.6, 6, 3, GILT)
    for side in (-1, 1):
        m += sphere((side * 3, 0, 5), 1.4, 4, 2, GILT)
    return m


def lionheart_censer_head():
    """A gilt censer in a lion's mane: a ring of fur, ears, a crimson cap."""
    m = swap(censer_head(), {IRON: GILT, GOLD: CRIMSON})
    for k in range(11):
        a = 2 * math.pi * k / 11
        m += sphere((math.cos(a) * 12.5, 1.0, math.sin(a) * 12.5 * 0.9), (3.4, 2.6, 3.4), 5, 3, "#c87a2c")
    m += sphere((0, 9.8, -3), (5.0, 2.0, 4.0), 5, 3, "#e6a850")
    for side in (-1, 1):
        m += sphere((side * 2.4, 11.4, -2), 0.9, 4, 2, "#2a1a10")
        m += sphere((side * 8, 2, 11), (2.6, 1.6, 2.6), 5, 2, GILT)
    return m


def seraph_censer():
    """A white-gold handle with small wings at the collar."""
    m = swap(censer_flail(), {WOOD_DARK: WHITE_GOLD, IRON: SILVER})
    for side in (-1, 1):
        m += feather(side * 2, -11, 7, side * 120, 1.6, FEATHER)
    return m


def seraph_censer_head():
    """A white-gold censer with feathered wings, a halo and a crown of flames."""
    m = swap(censer_head(), {IRON: WHITE_GOLD, EMBER: STAR})
    for side in (-1, 1):
        for k in range(4):
            m += lit(feather(side * 11, 2 - k * 1.6, 17 - k * 2.4, side * (100 + k * 14), 2.8,
                             FEATHER if k % 2 else STAR))
    m += lit(tube([(8.5 * math.cos(t), 0, 17 + 3 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 11)],
                  [0.9] * 11, 4, SUNFIRE))
    for k in range(5):
        a = math.radians(-50 + k * 25)
        m += lit(cone((8 * math.sin(a), 6, -8 * math.cos(a)), (13 * math.sin(a), 6, -14 * math.cos(a) - 3), 1.8, 3,
                      SUNFIRE))
    return m


def squire_morning_star():
    """A studded wooden club: a nail-driven head instead of a ball."""
    L = 110
    m = shaft(1, -L + 52, 2.8, WOOD_DARK)
    m += bands([-6, -26, -46], 3.6, LEATHER, 4)
    m += column([(-L + 56, 3.6, 3.4), (-L + 44, 8.0, 7.5), (-L + 26, 11.0, 10.0), (-L + 10, 9.0, 8.5), (-L + 2, 3.0, 3.0)],
                7, WOOD).jitter(0.5, 3)
    m += bands([-L + 42, -L + 14], 8.0, IRON, 3.0, 8)
    for k in range(10):
        a = k * 2.4
        z = -L + 40 - k * 3.4
        m += cone((math.cos(a) * 9, math.sin(a) * 8, z), (math.cos(a) * 14, math.sin(a) * 12, z), 1.4, 3, STEEL_MID)
    m += cone((0, 0, -L + 4), (0, 0, -L - 4), 2.4, 4, STEEL_MID)
    return m


def lionheart_morning_star():
    """A gilt flanged mace in a crimson-tasselled mane."""
    L = 110
    m = shaft(1, -L + 36, 3.0, CRIMSON)
    m += bands([-6, -26, -46], 3.8, GILT, 4)
    m += shaft(-L + 44, -L + 36, 5.0, GILT, 8)
    c = -L + 20
    m += sphere((0, 0, c), (9, 9, 12), 8, 4, GILT)
    for k in range(6):
        fl = slab([(7, c + 12), (17, c + 8), (19, c), (17, c - 8), (7, c - 12)], 2.4, GILT, axis="y", inset=0.35)
        m += fl.rot("z", k * 30).move(0, 0, 0)
    m += fur_ring_like((0, 0, -L + 34), 7.0, "#c87a2c")
    for side in (-1, 1):
        m += tube([(side * 6, 0, -L + 36), (side * 8, 0, -L + 44), (side * 7, 0, -L + 52)], [1.4, 1.5, 0.5], 4, CRIMSON)
    m += sphere((0, 8.6, c), (4, 2, 4), 5, 2, "#c8202e", glow=True)
    return m


def fur_ring_like(c, r, color):
    m = Mesh()
    for k in range(8):
        a = 2 * math.pi * k / 8
        m += sphere((c[0] + r * math.cos(a), r * math.sin(a), c[2]), 2.2, 4, 2, color)
    return m.jitter(0.3, 3)


def falling_star():
    """A star-shaped mace head, white-gold with a blazing core, a streak of
    flame trailing up beside the shaft like a comet's tail."""
    L = 110
    m = shaft(1, -L + 44, 2.8, "#e8e0cc")
    m += bands([-6, -26, -46], 3.6, WHITE_GOLD, 4)
    m += shaft(-L + 50, -L + 44, 4.8, WHITE_GOLD, 8)
    c = -L + 24
    # Two crossed eight-point stars make a solid, readable burst.
    m += _star((0, 0, c), 22, 8.5, 8, WHITE_GOLD, thick=5.0)
    m += _star((0, 0, c), 17, 7, 8, STAR, glow=True, thick=7.0, phase=math.pi / 8)
    m += lit(sphere((0, 0, c), (7.5, 7.5, 7.5), 6, 4, "#ffffff"))
    # The tail: a flame streak curving up the shaft's side.
    tail = [(5, c + 12), (11, c + 22), (13, c + 34), (9, c + 46), (4, c + 58), (2, c + 66), (-1, c + 56), (-2, c + 44),
            (-2, c + 30), (0, c + 16)]
    m += lit(slab(tail, 2.4, SUNFIRE, axis="y", inset=0.3)).move(0, -2.0, 0)
    m += lit(slab([(3, c + 14), (7, c + 26), (5, c + 40), (2, c + 28)], 2.6, STAR, axis="y", inset=0.2)).move(0, -1.8, 0)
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


POLISHED = "#cdd5e0"
SHAFT_WARM = "#4a3428"


def myrmidon_axe():
    """A crescent axe in polished steel: a crimson-painted cheek, bronze langets, collar and butt cap; horns above and below."""
    L = 62
    m = shaft(1, -L, 2.4, SHAFT_WARM)
    m += bands([-3, -7], 3.0, BRONZE, 3)
    m += tube([(0, 0, 2), (0, 0, -2.5)], [3.4, 3.4], 6, BRONZE)
    hz_ = -L + 18
    m += box((0, 0, hz_), (8, 6, 14), BRONZE)
    for sx in (-1, 1):
        m += box((sx * 2.8, 0, hz_ + 20), (1.2, 4.0, 14), BRONZE)
    m += blade([(3, hz_ + 9), (9, hz_ + 14), (17, hz_ + 20), (13, hz_ + 8), (15, hz_ + 1), (13, hz_ - 8), (17, hz_ - 20),
                (9, hz_ - 14), (3, hz_ - 9)], 3.0, POLISHED, inset=0.4)
    m += blade([(4.5, hz_ + 8), (9, hz_ + 12), (12, hz_ + 7), (12.5, hz_ + 1), (12, hz_ - 7), (9, hz_ - 12), (4.5, hz_ - 8)], 3.5,
               CRIMSON, inset=0.2)
    for k in range(4):
        z = hz_ + 6 - k * 4.4
        m += cone((-3, 0, z), (-10, 0, z - 1.5), 1.5, 3, POLISHED)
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
    """A glaive in polished steel: one wide blade with a crimson-painted cheek, bronze langets, collar and butt cap."""
    L = 124
    m = shaft(1, -L + 14, 2.4, SHAFT_WARM)
    m += bands([-8, -30], 3.0, BRONZE, 3)
    m += tube([(0, 0, 2), (0, 0, -2.5)], [3.4, 3.4], 6, BRONZE)
    hz_ = -L + 36
    m += box((0, 0, hz_), (6, 5.5, 12), BRONZE)
    for sx in (-1, 1):
        m += box((sx * 2.6, 0, hz_ + 22), (1.2, 4.0, 18), BRONZE)
    m += blade([(2, hz_ + 8), (12, hz_ + 12), (18, hz_ + 4), (16, hz_ - 8), (10, hz_ - 20), (4, -L + 4), (0, -L), (-3, hz_ - 14),
                (-3, hz_ - 2)], 3.0, POLISHED, inset=0.4)
    m += blade([(4, hz_ + 7), (11, hz_ + 10), (15, hz_ + 3), (13, hz_ - 7), (8, hz_ - 16), (4, hz_ - 8)], 3.5, CRIMSON, inset=0.2)
    for k in range(5):
        z = hz_ + 8 - k * 6
        m += cone((-2.5, 0, z), (-8.5, 0, z - 2), 1.3, 3, POLISHED)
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

def _petals(center, r, n, color, length=5.0, glow=False, y=0.0):
    """Lotus petals fanned around a point, flat in the x-z plane."""
    m = Mesh()
    for k in range(n):
        a = 2 * math.pi * k / n
        c = (center[0] + r * math.cos(a), center[2] + r * math.sin(a))
        m += slab([(c[0], c[1]), (c[0] + length * 0.5 * math.cos(a + 0.5), c[1] + length * 0.5 * math.sin(a + 0.5)),
                   (c[0] + length * math.cos(a), c[1] + length * math.sin(a)),
                   (c[0] + length * 0.5 * math.cos(a - 0.5), c[1] + length * 0.5 * math.sin(a - 0.5))], 1.0, color,
                  axis="y", inset=0.2, glow=glow).move(0, y, 0)
    return m


def novice_wraps():
    """Plain grey wraps with frayed ends and no plate."""
    m = swap(dawnfist_wraps(), {IVORY: GREY_CLOTH, "#d6ccb6": "#8a8478", GOLD_DARK: None, GOLD: None})
    import human as H
    z = H.FIST_Z
    for k, x in enumerate((-3.2, 0, 3.2)):
        m += tube([(x, 4.6, z - 4), (x * 1.2, 5.0, z - 8), (x * 1.5, 4.6, z - 12)], [1.0, 0.8, 0.2], 3, GREY_CLOTH)
    return m


def iron_lotus_fists():
    """Iron-banded wraps: a lotus of petals around a plate, four short spikes."""
    m = swap(dawnfist_wraps(), {IVORY: IRON, "#d6ccb6": STEEL_DARK, GOLD_DARK: LOTUS, GOLD: (LOTUS_LIGHT, False)})
    import human as H
    z = H.FIST_Z
    for x in (-3.6, -1.2, 1.2, 3.6):
        m += cone((x, 5.2, z - 3.2), (x, 8.4, z - 3.2), 1.0, 4, STEEL)
    m += _petals((0, 0, z + 0.8), 3.4, 8, LOTUS_LIGHT, length=3.6, y=6.0)
    return m


def wraps_of_light():
    """White wraps, a gold bracer and flames of light from the knuckles."""
    m = swap(dawnfist_wraps(), {IVORY: "#fbf6ea", "#d6ccb6": (LIGHT, True), GOLD_DARK: GOLD})
    import human as H
    z = H.FIST_Z
    for zz in (-11, -14):
        m += shaft(zz, zz - 2, 5.8, GOLD, 8)
    for x in (-3.4, 0, 3.4):
        m += lit(cone((x, 5.0, z - 3), (x * 1.4, 6.0, z - 12 - abs(x)), 1.8, 3, LIGHT, squash=0.5))
    m += lit(_petals((0, 0, z + 0.8), 3.0, 6, LIGHT, length=3.0, y=6.4))
    return m


def novice_scythe():
    """A farmer's sickle on a crooked, twine-bound snath."""
    L = 110
    pts = [(0, 0, 1), (1.2, 0, -30), (-0.8, 0, -60), (0.6, 0, -90), (0, 0, -L + 10)]
    m = tube(pts, [2.3, 2.2, 2.2, 2.2, 2.2], 5, WOOD).jitter(0.3, 7)
    m += bands([-4, -40, -80], 3.0, ROPE, 3)
    m += box((0, 0, -L + 12), (5, 4, 6), IRON)
    m += slab([(2, -L + 14), (10, -L + 17), (18, -L + 26), (21, -L + 38), (17, -L + 31), (10, -L + 21), (4, -L + 10)],
              2.2, STEEL_MID, axis="y", inset=0.25)
    m += box((13, 0, -L + 24), (1.8, 2.6, 1.6), "#2a2420")
    return m


def lotus_blade():
    """A black-shafted scythe whose socket is a lotus: a broad blade edged in
    pink and a small counter-blade behind."""
    L = 110
    m = shaft(1, -L + 8, 2.3, "#2a2428")
    m += bands([-4, -40, -80], 3.0, LOTUS, 3)
    m += box((0, 0, -L + 12), (6, 5, 9), DARK_STEEL)
    m += _petals((0, 0, -L + 12), 3.0, 7, LOTUS, length=6.5, y=2.8)
    pts = [(2, -L + 15), (14, -L + 22), (27, -L + 36), (33, -L + 52), (30, -L + 40), (20, -L + 24), (6, -L + 9)]
    m += slab(pts, 2.4, DARK_STEEL, axis="y", inset=0.0)
    m += slab([(14, -L + 22), (27, -L + 36), (33, -L + 52), (31, -L + 41), (21, -L + 24)], 2.6, LOTUS, axis="y", inset=0.0)\
        .scale(1, 1, 1)
    m += slab([(-2, -L + 12), (-10, -L + 18), (-14, -L + 27), (-6, -L + 17), (-2, -L + 8)], 2.0, DARK_STEEL, axis="y")
    m += sphere((-1, 0, -L + 3), 2.0, 5, 3, LOTUS_LIGHT)
    return m


def ascended_reaper():
    """A scythe of pure light under a golden halo and a pair of wings."""
    L = 110
    m = shaft(1, -L + 8, 2.3, "#fbf6ea")
    m += bands([-4, -40, -80], 3.0, GOLD, 3)
    m += box((0, 0, -L + 12), (6, 5, 9), GOLD)
    pts = [(2, -L + 15), (14, -L + 20), (27, -L + 34), (35, -L + 54), (31, -L + 42), (22, -L + 23), (6, -L + 9)]
    m += slab(pts, 2.4, (LIGHT), axis="y", inset=0.0, glow=True)
    m += lit(slab([(26, -L + 33), (35, -L + 54), (33, -L + 40)], 2.6, "#ffffff", axis="y"))
    m += lit(tube([(10 * math.cos(t), -1.0 + 0, -L + 14 + 10 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 13)],
                  [0.9] * 13, 4, GOLD))
    for side in (-1, 1):
        for k in range(3):
            m += lit(feather(side * 3, -L + 17 + k * 2, 12 - k * 2, side * (80 + k * 18), 2.2, "#ffffff"))
    m += sphere((-1, 0, -L + 3), 2.0, 5, 3, LIGHT, glow=True)
    return m


# --- Scholar ---

def scribe_scroll():
    """A rolled scroll tied with twine, one sheet's end hanging loose."""
    m = tube([(-12, 0, 6), (12, 0, 6)], [5.4, 5.4], 7, PARCH)
    for x in (-12.5, 12.5):
        m += sphere((x, 0, 6), 3.6, 5, 3, WOOD_DARK)
    for x in (-6, 6):
        m += tube([(x - 0.6, 0, 6), (x + 0.6, 0, 6)], [5.9, 5.9], 7, ROPE)
    m += slab([(-9, 1), (9, 1), (8, -12), (-8, -12)], 0.7, PARCH, axis="y", inset=0.0).move(0, 3.4, 0)
    for k in range(3):
        m += box((-1, 3.9, -2 - k * 3.4), (12 - k * 2, 0.3, 1.0), INK)
    m += tube([(8.5, 0.6, 1), (11, 0.8, -6), (10, 0.6, -13)], [0.8, 0.8, 0.5], 3, ROPE)
    return m.rot("x", 10)


def loremaster_scroll():
    """A broad scroll in a burgundy frame, gold-tasselled, with a wax seal."""
    m = tube([(-12, 0, 15), (12, 0, 15)], [2.4, 2.4], 6, BURGUNDY)
    m += tube([(-12, 0.6, -16), (12, 0.6, -16)], [2.6, 2.6], 6, BURGUNDY)
    for x in (-13.5, 13.5):
        m += sphere((x, 0, 15), 3.0, 5, 3, GOLD) + sphere((x, 0, -16), 3.0, 5, 3, GOLD)
        m += tube([(x, 0, -18), (x * 1.04, 0, -23), (x * 1.06, 0, -27)], [1.6, 1.4, 0.4], 4, GOLD)
    m += slab([(-10, 15), (10, 15), (10.5, 0), (10, -15), (-10, -15), (-10.5, 0)], 0.8, PARCH_DARK, axis="y", inset=0.0).move(0, 1.0, 0)
    m += slab([(-8, 13), (8, 13), (8.4, 0), (8, -13), (-8, -13), (-8.4, 0)], 0.8, PARCH, axis="y", inset=0.0).move(0, 1.5, 0)
    for k in range(5):
        m += box((-1, 2.1, 10 - k * 4.4), (13 - (k % 3) * 3, 0.4, 1.0), INK)
    m += sphere((0, 2.6, -9), 2.6, 6, 3, "#b8202a")
    m += tube([(0, 1.4, -11), (2, 1.2, -18), (-1, 1.0, -24)], [1.4, 1.4, 0.6], 4, "#b8202a")
    return m.rot("x", 12)


def scroll_of_ages():
    """A teal scroll of glowing script, glyphs circling it."""
    m = swap(litany_scroll(), {DAWN: (SCRIPT, True), WOOD: ARCHIVE, INK: (SCRIPT, True), CRIMSON: GOLD})
    m += lit(slab([(-9, 14), (9, 14), (9.5, 0), (9, -14), (-9, -14), (-9.5, 0)], 0.5, "#dffcf4", axis="y", inset=0.0)
             .move(0, 0.6, 0))
    m += _orbit((0, 2, 0), 17.0, 7, SCRIPT, size=2.0, tilt=0.15)
    m += _orbit((0, 2, 0), 13.0, 5, "#ffffff", size=1.2, tilt=-0.15)
    return m


def scribe_ledger():
    """A small worn ledger with a leather strap."""
    m = swap(codex_of_ages(), {TOME: "#6a4a30", GOLD: "#4a3424", ARCANE: (INK, False), ARCANE_LIGHT: None,
                               CRIMSON: None})
    m = m.scale(0.82, 0.82, 0.82)
    m += box((0, 0.8, 0), (2.4, 0.8, 22), "#3a2818")
    return m


def chained_codex():
    """A heavy iron-bound codex: spiked bosses, a padlock and a chain."""
    m = swap(codex_of_ages(), {TOME: BURGUNDY, GOLD: IRON, ARCANE: (RUNE, True)})
    m += tube([(-16, -2.0, 4), (-20, -2.4, -2), (-18, -2.4, -10), (-12, -2.4, -16)], [0.9] * 4, 4, IRON)
    m += box((0, -2.6, -12.5), (3.6, 1.8, 4.0), STEEL_DARK)
    for side in (-1, 1):
        for z in (-8, 0, 8):
            m += cone((side * 12, -2.2, z), (side * 12.6, -4.6, z), 1.4, 4, STEEL)
    return m.rot("x", 0)


def lectern_tome():
    """An archive tome ablaze with script: loose pages and a glowing halo."""
    m = swap(codex_of_ages(), {TOME: ARCHIVE, ARCANE: (SCRIPT, True), ARCANE_LIGHT: (SCRIPT, True), INK: (SCRIPT, True)})
    for k, (x, z) in enumerate(((-18, 12), (17, 14), (-14, -14), (19, -8))):
        p = slab([(-2.4, -3), (2.4, -3), (2.4, 3), (-2.4, 3)], 0.4, PARCH, axis="y", inset=0.0)
        m += p.rot("z", 20 * (k - 1)).move(x, 3.0, z)
    m += lit(tube([(14 * math.cos(t), 8.0, 14 + 4 * math.sin(t) + 6) for t in np.linspace(0, 2 * math.pi, 13)],
                  [0.8] * 13, 4, GOLD))
    return m


# --- Druid ---

def crooked_branch():
    m = tube([(0, 0, 1), (1.5, 0.3, -14), (-1.2, 0.4, -30), (2.0, 0.2, -46), (0, 0.4, -60)], [2.8, 3.2, 4.0, 5.2, 4.0],
             6, BARK).jitter(0.6, 5)
    m += cone((2.0, 0.2, -36), (7.0, 0.6, -40), 1.4, 4, BARK_DARK)
    m += cone((-1.5, 0.3, -50), (-6.0, 0.4, -55), 1.2, 4, BARK_DARK)
    m += sphere((1.0, 4.0, -48), (2.6, 1.6, 2.6), 4, 2, MOSS)
    return m


AMBER = "#ffb02e"
BONE_WHITE = "#f6f0dc"
BERRY = "#d02438"
WARDEN_WOOD = "#3a2a26"
WARDEN_WOOD_LIGHT = "#54403a"


def _berries(points, r=2.0):
    m = Mesh()
    for p in points:
        m += sphere(p, r, 5, 2, BERRY)
    return m


def thornwarden_cudgel():
    """Dark root wood crowned with antlers: pale bone thorns, red berries and an amber sap core glowing in its head."""
    m = shaft(1, -26, 2.8, WARDEN_WOOD, r1=3.6)
    head = column([(-20, 4.4, 3.8), (-34, 8.0, 7.0), (-50, 11.5, 9.5), (-60, 9.5, 8.0), (-64, 3.0, 3.0)], 7, WARDEN_WOOD)
    m += head.jitter(1.0, 21)
    m += tube([(-3, 6.4, -30), (4, 8.6, -38), (-4, 9.6, -46), (4, 9.2, -54), (-2, 6.8, -60)], [1.3] * 5, 4, WARDEN_WOOD_LIGHT)
    # amber sap core in the head
    m += sphere((0, 8.6, -45), (4.4, 3.0, 6.0), 6, 3, AMBER, glow=True)
    m += tube([(0, 9.0, -50), (0.5, 9.2, -56), (0, 8.0, -62)], [1.8, 1.4, 0], 4, AMBER, glow=True)
    for k in range(8):
        a = k * 2.2 + 0.4
        z = -30 - k * 3.8
        r = 7.5 + k * 0.3
        m += cone((math.cos(a) * r * 0.8, math.sin(a) * r * 0.6, z), (math.cos(a) * (r + 7.5), math.sin(a) * (r + 6), z - 2),
                  2.0, 3, BONE_WHITE)
    for side in (-1, 1):
        m += tube([(side * 3, 0, -60), (side * 9, 0, -64), (side * 14, 0, -62), (side * 17, 0, -56)],
                  [2.2, 1.9, 1.4, 0.4], 4, BONE_WHITE)
        m += cone((side * 12, 0, -64), (side * 14, 0, -71), 1.4, 3, BONE_WHITE)
    m += _berries([(-7, 5.5, -26), (-9.5, 4.0, -28), (7.5, 5, -27), (-5, 6.5, -24)], 2.1)
    return m


def worldroot_club():
    """A living root-ball burning with sap, hung with blossoms."""
    m = shaft(1, -34, 2.8, ELDER_BARK, r1=3.6)
    c = -52
    m += lit(sphere((0, 0, c), (6.0, 5.0, 8.0), 5, 3, SAP))
    for k in range(9):
        a = 2 * math.pi * k / 9
        r = 13
        pts = [(2.4 * math.cos(a), 2.2 * math.sin(a), c + 15), (r * math.cos(a), r * 0.8 * math.sin(a), c + 8),
               (r * 1.05 * math.cos(a), r * 0.85 * math.sin(a), c - 6), (3 * math.cos(a), 3 * math.sin(a), c - 16)]
        m += tube(pts, [2.0, 2.3, 2.0, 1.2], 4, ELDER_BARK if k % 2 else "#33281f")
    for x, z in ((-8, c + 4), (8, c - 4), (0, c - 16), (5, c + 12)):
        m += sphere((x, 8.0, z), 2.2, 5, 2, BLOSSOM) + sphere((x, 9.4, z), 1.0, 4, 2, "#fde0ee", glow=True)
    m += tube([(0, 3.2, -4), (3, 2.5, -12), (-3, 2.8, -20), (2, 3.5, -28)], [0.8] * 4, 4, MOSS)
    return m


def sharpened_branch():
    L = 108
    m = shaft(1, -L + 18, 2.3, BARK).jitter(0.4, 7)
    m += tube([(0, 0, -L + 20), (0, 0, -L)], [2.6, 0.2], 6, WOOD_LIGHT)
    m += tube([(0, 2.0, -L + 22), (0, 2.0, -L + 28)], [2.8, 2.8], 4, ROPE)
    return m


def thornwarden_spear():
    """A dark thorn spear: bone-white thorns, red berries and an amber sap core in a forked antler head."""
    L = 108
    m = shaft(1, -L + 24, 2.5, WARDEN_WOOD).jitter(0.3, 5)
    m += tube([(0, 0, -4), (3.0, 1.0, -20), (-2.8, 1.2, -38), (3.0, 0.8, -56), (-2.6, 1.2, -72), (2.0, 1.0, -84)],
              [1.3] * 6, 4, WARDEN_WOOD_LIGHT)
    for z, sg in ((-14, -1), (-34, 1), (-54, -1), (-74, 1)):
        m += cone((sg * 2.4, 0.6, z), (sg * 9.5, 1.0, z - 3), 2.0, 3, BONE_WHITE)
    m += _berries([(3.4, 2.4, -22), (5.4, 1.6, -25), (-3.4, 2.4, -44), (-5.4, 1.6, -47), (3.4, 2.4, -64)], 2.0)
    for side in (-1, 1):
        m += tube([(side * 2, 0, -L + 34), (side * 8, 0, -L + 26), (side * 11, 0, -L + 14), (side * 9, 0, -L + 5)],
                  [2.2, 1.9, 1.5, 0.4], 4, BONE_WHITE)
        m += cone((side * 9.5, 0, -L + 24), (side * 14, 0, -L + 29), 1.5, 3, BONE_WHITE)
    m += blade([(0, -L + 26), (5.0, -L + 16), (1.5, -L + 9), (4.0, -L + 6), (0, -L), (-4.0, -L + 7), (-1.5, -L + 10),
                (-5.0, -L + 16)], 3.0, BONE_WHITE)
    m += blade([(0, -L + 22), (1.6, -L + 16), (0, -L + 8), (-1.6, -L + 16)], 3.6, AMBER, inset=0.0, glow=True)
    return m


def world_tree_spear():
    """A glowing sap-green leaf blade over a ring of blossoms, roots curling
    down the shaft."""
    L = 108
    m = swap(elderthorn_spear(), {LIVING: ELDER_BARK, LEAF_BRIGHT: BLOSSOM, LEAF_LIGHT: BLOSSOM, THORN_PALE: None, BONE: None, MOSS: "#3e6028"})
    m += lit(blade([(0, -L + 34), (8, -L + 22), (7.5, -L + 10), (0, -L), (-7.5, -L + 10), (-8, -L + 22)], 3.0, SAP, inset=0.4))
    m += lit(blade([(-0.8, -L + 32), (0.8, -L + 32), (0.6, -L + 6), (-0.6, -L + 6)], 3.4, "#e8ffc0", inset=0.1))
    for k in range(6):
        a = 2 * math.pi * k / 6
        m += sphere((4.5 * math.cos(a), 4.5 * math.sin(a), -L + 36), 1.8, 4, 2, BLOSSOM)
    return m


# --- Assassin ---

def rusty_dagger():
    m = shaft(1, -14, 2.2, LEATHER)
    m += box((0, 0, -15), (9, 3, 2.2), RUST)
    m += blade([(-3.0, -16), (3.0, -16), (2.4, -40), (0, -48), (-2.4, -40)], 2.2, RUST_EDGE)
    m += box((2.4, 0, -30), (1.4, 2.4, 2.0), "#2a2420")
    return m


def crystal_knife():
    """The Assassin's icon: a short knife cut from one frost crystal, faceted
    along its ridge, in a dark leather grip with a crystal pommel."""
    m = shaft(1, -14, 2.2, LEATHER)
    m += bands((-3, -7, -11), 2.5, BLACK_ICE, 1.2)
    m += sphere((0, 0, 2.5), 3.0, 6, 3, ICE, glow=True)
    m += box((0, 0, -15), (9, 3, 2.2), BLACK_ICE)
    m += blade([(-3.4, -16), (3.4, -16), (4.6, -30), (2.0, -46), (0, -56), (-2.0, -46), (-4.6, -30)],
               2.6, "#6fd8ff", inset=1.1)
    m += lit(blade([(-1.2, -19), (1.2, -19), (1.6, -32), (0, -48), (-1.6, -32)], 3.4, ICE, inset=0.5))
    return m


def frostfang_kris():
    """A bone-hilted fang: a curved blade, a fang guard, notched back."""
    m = shaft(1, -14, 2.2, BONE)
    m += sphere((0, 0, 1.5), 2.6, 5, 3, BLOOD)
    m += box((0, 0, -15), (7, 3, 2.4), BONE)
    for side in (-1, 1):
        m += tube([(side * 3.5, 0, -15), (side * 6.5, 0, -19), (side * 6.0, 0, -26)], [1.6, 1.3, 0.3], 4, BONE)
    m += blade([(-2.8, -16), (2.8, -16), (5.6, -26), (6.2, -38), (3.0, -50), (-0.5, -56), (0.4, -44), (-2.0, -32)],
               2.3, ICE, inset=0.4)
    for z in (-26, -33, -40):
        m += cone((-0.5, 0, z), (-4.0, 0, z - 2.5), 1.0, 3, BONE)
    return m


def wraith_kris():
    """A haunting blade: a skull pommel, a ragged spectral edge and torn trails."""
    m = shaft(1, -14, 2.2, WRAITH)
    m += sphere((0, 0, 2), 3.2, 6, 3, BONE)
    m += lit(box((-1.2, 2.6, 2.4), (1.2, 0.8, 1.2), ICE)) + lit(box((1.2, 2.6, 2.4), (1.2, 0.8, 1.2), ICE))
    m += box((0, 0, -15), (11, 3, 2.4), WRAITH)
    pts = []
    for k in range(9):
        z = -16 - k * 3.6
        w = 3.6 - k * 0.32
        x = 1.6 * math.sin(k * 1.4)
        pts.append((x + w + (0.9 if k % 2 else -0.5), z))
    pts.append((0, -52))
    for k in range(8, -1, -1):
        z = -16 - k * 3.6
        w = 3.6 - k * 0.32
        x = 1.6 * math.sin(k * 1.4)
        pts.append((x - w - (0.9 if k % 2 else -0.5), z))
    m += slab(pts, 2.4, BLACK_ICE, axis="y", inset=0.0)
    m += lit(shaft(-16, -48, 0.6, ICE, 4))
    for side in (-1, 1):
        m += lit(tube([(side * 5, 0, -15), (side * 8, 0, -22), (side * 7, 0, -30), (side * 9, 0, -36)],
                      [1.2, 1.0, 0.7, 0.2], 3, ICE, squash=0.5))
    return m


def cutpurse_blade():
    return swap(gloamfrost_spellblade(), {FROST: STEEL_MID, FROST_LIGHT: (STEEL, False), CRIMSON: LEATHER,
                                          BLACK: LEATHER})


def frostfang_spellblade():
    """A bone-hilted blade with fang guards curving down and a serrated edge."""
    L = 105
    m = swap(gloamfrost_spellblade(), {CRIMSON: BLOOD, STEEL_DARK: BONE, BLACK: BONE})
    for side in (-1, 1):
        m += tube([(side * 10, 0, -26), (side * 14, 0, -32), (side * 14, 0, -42), (side * 11, 0, -48)],
                  [2.0, 1.8, 1.4, 0.3], 4, BONE)
    for k in range(7):
        z = -40 - k * 8
        for side in (-1, 1):
            m += cone((side * 3.4, 0, z), (side * 6.6, 0, z - 3), 1.4, 3, ICE)
    return m


def black_ice_spellblade():
    """A blade of black ice: a jagged crystal with shards floating beside it."""
    L = 105
    m = swap(gloamfrost_spellblade(), {FROST: None, FROST_LIGHT: None, CRIMSON: (ICE, True), BLACK: WRAITH,
                                       STEEL_DARK: WRAITH})
    pts = [(-4.0, -28), (4.0, -28), (5.4, -42), (3.2, -52), (6.0, -64), (3.0, -76), (4.6, -90), (0, -L), (-3.6, -88),
           (-5.0, -74), (-2.6, -62), (-5.6, -50), (-3.4, -40)]
    m += slab(pts, 3.0, BLACK_ICE, axis="y", inset=0.4)
    m += lit(slab([(-1.2, -30), (1.2, -30), (1.0, -L + 10), (-1.0, -L + 10)], 3.4, ICE, axis="y", inset=0.2))
    for side, z in ((-1, -48), (1, -66), (-1, -82), (1, -40)):
        m += lit(sphere((side * 10, 0, z), (2.0, 1.6, 5.0), 4, 2, ICE))
    return m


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
    "rope_scourge": (rope_scourge, (20, 22), False),
    "hierophant_scourge": (hierophant_scourge, (20, 22), False),
    "pontiff_sunlash": (pontiff_sunlash, (20, 22), False),
    "wooden_ankh": (wooden_ankh, (44, 68), True),
    "hierophant_seal": (hierophant_seal, (60, 68), True),
    "blazing_ankh": (blazing_ankh, (60, 72), True),
    "acolyte_staff": (acolyte_staff, (32, 107), False),
    "solar_disc_sceptre": (solar_disc_sceptre, (34, 108), False),
    "sun_pontiff_sceptre": (sun_pontiff_sceptre, (44, 112), False),
    "poacher_knives": (poacher_knives, (20, 55), False),
    "falconer_knives": (falconer_knives, (20, 55), False),
    "stormfeather_knives": (stormfeather_knives, (20, 55), False),
    "poacher_buckler": (poacher_buckler, (38, 38), True),
    "falconer_buckler": (falconer_buckler, (42, 42), True),
    "stormfeather_buckler": (stormfeather_buckler, (44, 44), True),
    "poacher_shortbow": (poacher_shortbow, (36, 80), True),
    "bone_recurve": (bone_recurve, (40, 94), True),
    "stormfeather_longbow": (stormfeather_longbow, (44, 100), True),
    "squire_flail": (squire_flail, (12, 20), False),
    "lionheart_censer": (lionheart_censer, (12, 20), False),
    "seraph_censer": (seraph_censer, (12, 20), False),
    "squire_morning_star": (squire_morning_star, (56, 116), False),
    "lionheart_morning_star": (lionheart_morning_star, (64, 116), False),
    "falling_star": (falling_star, (72, 116), False),
    "chipped_hatchet": (chipped_hatchet, (42, 64), False),
    "myrmidon_axe": (myrmidon_axe, (44, 64), False),
    "imperator_axe": (imperator_axe, (42, 64), False),
    "pit_halberd": (pit_halberd, (40, 126), False),
    "myrmidon_halberd": (myrmidon_halberd, (42, 126), False),
    "eagle_standard": (eagle_standard, (44, 130), False),
    "novice_scythe": (novice_scythe, (68, 112), False),
    "lotus_blade": (lotus_blade, (68, 112), False),
    "ascended_reaper": (ascended_reaper, (68, 112), False),
    "scribe_scroll": (scribe_scroll, (34, 44), True),
    "loremaster_scroll": (loremaster_scroll, (34, 44), True),
    "scroll_of_ages": (scroll_of_ages, (34, 44), True),
    "scribe_ledger": (scribe_ledger, (44, 40), True),
    "chained_codex": (chained_codex, (48, 44), True),
    "lectern_tome": (lectern_tome, (52, 46), True),
    "crooked_branch": (crooked_branch, (26, 66), False),
    "thornwarden_cudgel": (thornwarden_cudgel, (44, 76), False),
    "worldroot_club": (worldroot_club, (40, 70), False),
    "sharpened_branch": (sharpened_branch, (16, 110), False),
    "thornwarden_spear": (thornwarden_spear, (32, 110), False),
    "world_tree_spear": (world_tree_spear, (28, 110), False),
    "rusty_dagger": (rusty_dagger, (18, 52), False),
    "frostfang_kris": (frostfang_kris, (26, 62), False),
    "wraith_kris": (wraith_kris, (28, 56), False),
    "cutpurse_blade": (cutpurse_blade, (30, 107), False),
    "frostfang_spellblade": (frostfang_spellblade, (30, 107), False),
    "black_ice_spellblade": (black_ice_spellblade, (34, 112), False),
}

BOOKS = ("wooden_ankh", "hierophant_seal", "blazing_ankh", "scribe_scroll", "loremaster_scroll", "scroll_of_ages",
         "scribe_ledger", "chained_codex", "lectern_tome")

TURNING_BOOKS = ("scribe_ledger", "chained_codex", "lectern_tome")

GLOVES = {"novice_wraps": novice_wraps, "iron_lotus_fists": iron_lotus_fists, "wraps_of_light": wraps_of_light}

HEADS = {"squire_flail": (squire_flail_head, (26, 28)), "lionheart_censer": (lionheart_censer_head, (40, 36)),
         "seraph_censer": (seraph_censer_head, (56, 44)),
         "rope_scourge": (rope_scourge_head, (18, 20)), "hierophant_scourge": (hierophant_scourge_head, (26, 28)),
         "pontiff_sunlash": (pontiff_sunlash_head, (30, 30))}
