"""A body of its own for every boss that did not have one (art pass 2026-11-07, Ricardo "all bosses should be unique";
the troll bosses of the Deepmoss got theirs in troll_boss_bodies.py). Each one is its race's body and arm with the marks of
that boss on them, in the same sizes and places so every armor piece and weapon still fits; the files go in
art/human/<unit id>/ (body_<dir>, arm, legs_<dir>_<frame>) and the painter draws a unit's folder when it exists.
Legs are the race's. Read together with the boss's armor: the armor covers most of the torso, so what shows is the
silhouette (a hump, a tail, a rack of spikes, a vat) and the arms.

  goblins     bomb_king (a vat of bombs, a fuse), fenwick (springs and a wrench), gutrot (a gold chain, rolls of fat),
              hexmaster (thin, ribs and hex marks), mazka (ash stripes and ember brands), snaggle (tusk scars and mud),
              warlord (nails driven in), skrabba (midden heap with coins and a porcelain shoulder)
  orcs        warchief (bull neck, tattered banner scars), bonecaller (a rack of skulls), brakka (one eye, a banner
              spike on the back), gorrek and twin (split in two colors, mirrored), hakka (chain scars, fangs),
              siegebreaker (an iron jaw frame and ram bolts), urzha (drum straps and feathers), gorthak (a furnace mouth)
  demons      ashwitch (ash and violet fire, antlers of smoke), axel (a half-forged plate welded on), brimstone (a
              floating gown of lava), cinderwick (a thin frame with a quill and ledger), forgelord (cracked black plate),
              magistrate (a grey judge's collar and wig of fire), pitwarden (chains riveted in), zulvahar (black glass)
  dragonkin   aurelion (gold and white wings), skarn, emberquill, nyssara, ossuun, skaldrake, vael, wyrm: each its own
              scale colors, wings, tail and crest
  skeletons   bone_king, cartographer, choir, grave_knight, knell, lich, marrow, morwen: each its own extra bones
  trolls      bog (Murkgut), frost (Frostgrim), mountain (Mogrash): the three older bosses of the Troll Caverns
"""
import math

import armor  # noqa: F401  (loads the armor modules in their order)
import human as H
import race_bodies as R
import skeleton as S
from human import HIP_Z, SHOULDER_Z
from mesh import Mesh, box, cone, sphere, tube, column

# --- Colors (fixed: they are not tinted by the race's skin) ---
IRON = "#4a4c52"
IRON_LIGHT = "#8e9298"
IRON_DARK = "#2a2c32"
RUST = "#7a4a2e"
NAIL = "#b8bcc0"
GOLD = "#d9a935"
GOLD_DARK = "#8f6c1c"
PORCELAIN = "#f2ead8"
PORCELAIN_SHADE = "#c9bda4"
TUSK = "#efe3c2"
MUD = "#5b4430"
MUD_DARK = "#3a2a1c"
ASH = "#8c8884"
ASH_DARK = "#5a5652"
EMBER = "#ff7a2a"
EMBER_RED = "#c8321e"
VIOLET = "#9a58d8"
VIOLET_DARK = "#5a2c8a"
SMOKE = "#3c3640"
BRASS = "#c8923a"
BOMB = "#2a2a30"
FUSE = "#d8402e"
SPARK = "#ffd070"
BANNER = "#9a1f26"
WAR_RED = "#a8251e"
WAR_BLUE = "#3a5a8a"
FANG = "#efe4c8"
CHAIN = "#7a7e84"
GLASS_BLACK = "#16141c"
GLASS_SHEEN = "#3a3050"
LAVA = "#ff6a1e"
LAVA_LIGHT = "#ffc060"
WING_GOLD = "#e0b440"
WING_WHITE = "#f4f0e4"
SCALE_RED = "#b02a24"
SCALE_RED_DARK = "#701612"
SCALE_COAL = "#3a2e2c"
SCALE_WHITE = "#e8f0f4"
SCALE_ICE = "#9ccce4"
SCALE_ICE_DARK = "#5c8cb0"
SCALE_BONE = "#dccfae"
SCALE_STORM = "#4a5a78"
SCALE_STORM_DARK = "#2a3550"
SCALE_TEAL = "#2f7a68"
SCALE_TEAL_DARK = "#1d4c42"
CRYSTAL = "#8fd8ff"
INK = "#1a1a2a"
PAPER = "#e3d8b0"
BELL_BRONZE = "#9a6a30"
SOIL = "#4a3a2a"
GRAVE_STEEL = "#5a5e68"
WREN = "#a07a4a"
HOLLOW_LIGHT = "#cfe8f5"
VEIL = "#2a2a3c"
MOSS_BOG = "#4a6a2c"
MOSS_BOG_DARK = "#2e4a1c"
SLIME = "#6a8a3a"
FROST_BLUE = "#bfe0f2"
FROST_DEEP = "#6a9cc4"
STONE = "#7a7a76"
STONE_DARK = "#4c4c4a"
CRYSTAL_GREEN = "#7dffa0"


def glowing(mesh):
    mesh.glow[:] = True
    return mesh


def _spikes(m, pts, length, r, color, out=(0.0, 0.0, 1.0)):
    for p in pts:
        m += cone(p, (p[0] + out[0] * length, p[1] + out[1] * length, p[2] + out[2] * length), r, 4, color)
    return m


def _wing(side, span, color, edge, y=-9.0, z0=50.0):
    """A bat or dragon wing folded at the shoulder: three finger bones and the membrane between."""
    m = Mesh()
    base = (side * 7.0, y, z0)
    tips = [(side * (7.0 + span * 0.55), y - 3.0, z0 + span * 0.85), (side * (7.0 + span * 0.95), y - 4.0, z0 + span * 0.45),
            (side * (7.0 + span * 0.8), y - 4.0, z0 - span * 0.2)]
    for t in tips:
        m += tube([base, ((base[0] + t[0]) / 2, y - 1.5, (base[2] + t[2]) / 2 + 1.0), t], [1.3, 1.0, 0.5], 4, edge)
    for a, b in zip(tips, tips[1:]):
        m += tube([a, ((a[0] + b[0]) / 2, y - 3.0, (a[2] + b[2]) / 2), b], [0.4, 0.3, 0.4], 3, color)
        m += cone(((a[0] + b[0] + base[0]) / 3, y - 2.5, (a[2] + b[2] + base[2]) / 3), ((a[0] + b[0]) / 2, y - 3.5, (a[2] + b[2]) / 2), 6.0, 4, color)
    return m


# =====================================================================
# Goblins
# =====================================================================

def _bomb_king_body():
    m = R.goblin_body()
    m += sphere((0, 4.0, 36.0), (12.0, 8.0, 7.0), 7, 4, H.SKIN)
    m += sphere((0, -11.0, 44.0), (11.0, 7.0, 13.0), 7, 4, IRON_DARK)
    for k in range(5):
        a = math.radians(-60 + k * 30)
        m += sphere((9.0 * math.sin(a), -15.0, 46.0 + 5.0 * math.cos(a)), (3.4, 3.4, 3.4), 5, 3, BOMB)
        m += tube([(9.0 * math.sin(a), -15.0, 49.0 + 5.0 * math.cos(a)), (9.0 * math.sin(a) * 1.1, -16.0, 54.0 + 5.0 * math.cos(a))], [0.5, 0.3], 3, FUSE)
        m += glowing(sphere((9.0 * math.sin(a) * 1.1, -16.0, 54.5 + 5.0 * math.cos(a)), 0.9, 4, 2, SPARK))
    return m


def _bomb_king_arm():
    m = R.goblin_arm()
    m += sphere((0, 0.4, -8.0), (5.0, 4.8, 3.0), 6, 4, IRON_DARK)
    m += sphere((0, 4.4, -8.0), (1.4, 1.0, 1.4), 4, 2, FUSE)
    return m


def _fenwick_body():
    m = R.goblin_body()
    for z in (34.0, 40.0, 46.0):
        m += tube([(-9.0, -7.0, z), (-3.0, -9.0, z + 1.0), (3.0, -7.0, z), (9.0, -9.0, z + 1.0)], [0.8] * 4, 4, BRASS)
    m += tube([(-12.0, 0.0, 50.0), (-12.5, 1.0, 40.0), (-11.0, 3.0, 32.0)], [0.6] * 3, 3, IRON_LIGHT)
    m += box((13.0, 2.0, 30.0), (1.6, 1.6, 16.0), IRON_LIGHT)
    m += box((13.0, 2.0, 21.0), (5.0, 2.2, 3.4), IRON_LIGHT)
    return m


def _fenwick_arm():
    m = R.goblin_arm()
    m += tube([(2.8, 0.4, -2.0), (4.2, 1.0, -6.0), (2.8, 0.4, -10.0), (4.2, 1.0, -14.0)], [0.9] * 4, 4, BRASS)
    return m


def _gutrot_body():
    m = R.goblin_body()
    m += sphere((0, 5.0, 37.0), (14.0, 9.4, 9.0), 7, 4, H.SKIN)
    m += sphere((0, 11.0, 33.0), (11.0, 3.4, 3.2), 6, 4, H.SKIN_DARK)
    m += sphere((0, 11.0, 40.0), (10.0, 3.0, 3.0), 6, 4, H.SKIN_DARK)
    m += tube([(-9.0, 4.0, 55.0), (-6.0, 9.0, 44.0), (0.0, 13.0, 34.0), (6.0, 9.0, 44.0), (9.0, 4.0, 55.0)], [1.1] * 5, 4, GOLD)
    m += sphere((0, 13.5, 34.0), (2.6, 1.2, 2.6), 5, 3, GOLD)
    for dx in (-6.0, 6.0):
        m += sphere((dx, 4.0, 52.0), (3.0, 3.0, 2.0), 5, 3, H.SKIN_DARK)
    return m


def _gutrot_arm():
    m = R.goblin_arm()
    m += sphere((0, 0.2, -4.0), (5.4, 5.2, 4.0), 6, 4, H.SKIN)
    m += tube([(0, 0, -11.0), (0, 0, -12.2)], [4.2, 4.2], 6, GOLD)
    return m


def _hexmaster_body():
    m = R.goblin_body()
    for z in (37.0, 40.0, 43.0, 46.0):
        m += box((0, 7.6, z), (11.0, 0.8, 1.0), H.SKIN_DARK)
    for k, (x, z) in enumerate(((-6, 49), (6, 49), (0, 35))):
        m += glowing(box((x, 7.8, z), (2.4, 0.5, 2.4), VIOLET))
    m += glowing(sphere((0, 8.0, 42.0), (2.0, 0.6, 3.0), 5, 3, VIOLET))
    m += cone((0, -2.0, 28.0), (0, -3.0, 20.0), 5.0, 5, VIOLET_DARK)
    return m


def _hexmaster_arm():
    m = R.goblin_arm()
    m += glowing(tube([(2.2, 1.0, -2.0), (2.6, 1.6, -9.0), (2.2, 1.0, -15.0)], [0.4] * 3, 3, VIOLET))
    return m


def _mazka_body():
    m = R.goblin_body()
    for z in (38.0, 43.0, 48.0):
        m += box((-4.0, 8.0, z), (2.0, 0.6, 3.6), ASH)
        m += box((4.0, 8.0, z), (2.0, 0.6, 3.6), ASH)
    for p in ((-5.0, 8.2, 52.0), (5.0, 8.2, 36.0), (0.0, 8.4, 44.0)):
        m += glowing(sphere(p, (1.4, 0.5, 1.4), 5, 3, EMBER))
    for dx in (-5.0, 0.0, 5.0):
        m += cone((dx, -8.0, 50.0), (dx * 1.3, -10.0, 58.0), 1.2, 4, ASH_DARK)
    return m


def _mazka_arm():
    m = R.goblin_arm()
    for z in (-3.0, -8.0, -13.0):
        m += box((0, 3.4, z), (4.4, 0.6, 1.0), ASH)
    m += glowing(sphere((0, 3.8, -16.0), (1.2, 0.5, 1.2), 4, 2, EMBER))
    return m


def _snaggle_body():
    m = R.goblin_body()
    for side in (-1, 1):
        m += cone((side * 4.0, 7.0, 53.0), (side * 7.0, 11.0, 49.0), 1.1, 4, TUSK)
    m += sphere((-6.0, 7.0, 40.0), (5.0, 1.6, 4.0), 5, 3, MUD)
    m += sphere((7.0, 6.6, 34.0), (4.0, 1.6, 3.0), 5, 3, MUD_DARK)
    for dx in (-6.0, -2.0, 2.0, 6.0):
        m += cone((dx, 7.4, 46.0), (dx * 1.2, 8.0, 41.0), 1.0, 3, MUD_DARK)
    m += tube([(-10.0, -6.0, 52.0), (-12.0, -9.0, 44.0)], [1.0, 0.4], 3, MUD)
    return m


def _snaggle_arm():
    m = R.goblin_arm()
    m += tube([(0, 0, -12.0), (0, 0, -13.4)], [3.4, 3.4], 6, GOLD)
    m += tube([(0, 0, -5.0), (0, 0, -6.4)], [3.6, 3.6], 6, GOLD)
    return m


def _warlord_body():
    m = R.goblin_body()
    m += sphere((0, 4.0, 46.0), (13.0, 7.0, 7.0), 7, 4, H.SKIN)
    for z, xs in ((50.0, (-9, -3, 3, 9)), (44.0, (-7, 0, 7)), (38.0, (-4, 4))):
        for x in xs:
            m += cone((x, 8.0, z), (x * 1.05, 10.4, z), 0.9, 4, NAIL)
    for side in (-1, 1):
        m += _spikes(Mesh(), [(side * 15.0, 0.0, 51.0), (side * 14.0, 0.0, 54.0)], 5.0, 1.4, NAIL)
    for k in range(5):
        a = -50 + k * 25
        m += cone((10.0 * math.sin(math.radians(a)), -2.0 + 6.0 * math.cos(math.radians(a)), 57.0),
                  (11.0 * math.sin(math.radians(a)), -2.0 + 6.4 * math.cos(math.radians(a)), 61.0), 0.9, 4, NAIL)
    return m


def _warlord_arm():
    m = R.goblin_arm()
    for z in (-3.0, -9.0, -14.0):
        m += _spikes(Mesh(), [(2.8, 0.4, z)], 3.4, 0.9, NAIL, out=(1.0, 0.2, 0.0))
    m += sphere((0, 0.4, 0.8), (4.4, 4.4, 3.0), 6, 4, IRON)
    return m


def _skrabba_body():
    m = R.goblin_body()
    m += sphere((0, 2.0, 34.0), (14.0, 9.0, 8.0), 7, 4, H.SKIN)
    for p in ((-9, 6, 44), (8, 7, 38), (0, 8, 48), (-4, 9, 33), (11, 5, 48)):
        m += sphere(p, (3.4, 2.2, 3.0), 5, 3, GOLD if p[0] % 2 else GOLD_DARK)
    m += sphere((-13.0, 0.0, 53.0), (5.6, 5.0, 4.4), 6, 4, PORCELAIN)
    m += sphere((-13.0, 3.6, 54.0), (2.2, 1.0, 2.4), 5, 3, PORCELAIN_SHADE)
    for p in ((10, -8, 44), (-6, -9, 40), (2, -10, 50)):
        m += sphere(p, (4.0, 3.0, 3.6), 5, 3, MUD_DARK)
    m += tube([(-6, 7, 55), (0, 10, 50), (6, 7, 55)], [0.9] * 3, 4, GOLD)
    return m


def _skrabba_arm():
    m = R.goblin_arm()
    m += sphere((0, 0.3, -6.0), (4.6, 4.4, 3.6), 6, 4, MUD_DARK)
    m += sphere((0, 0.6, -2.0), (3.6, 3.4, 2.4), 5, 3, GOLD)
    return m


# =====================================================================
# Orcs
# =====================================================================

def _warchief_body():
    m = R.orc_body()
    m += _spikes(Mesh(), [(-12, 0, 53), (12, 0, 53)], 9.0, 3.0, IRON_LIGHT, out=(0, 0, 1.0))
    m += box((0, -9.0, 46.0), (14.0, 2.0, 22.0), BANNER)
    m += sphere((0, -3.0, 55.0), (9.0, 6.0, 5.0), 6, 4, H.SKIN)
    for k in range(3):
        m += box((-4.0 + k * 4.0, 8.4, 44.0 - k * 0.4), (0.8, 0.5, 9.0), H.SKIN_DARK)
    for side in (-1, 1):
        m += cone((side * 6.0, -4.0, 57.0), (side * 8.0, -5.0, 62.0), 1.5, 4, FANG)
    m += cone((0, -8.0, 50.0), (0, -12.0, 40.0), 3.4, 4, WAR_RED)
    return m


def _warchief_arm():
    m = R.orc_arm()
    m += box((3.6, 0.6, -6.0), (0.8, 0.6, 7.0), H.SKIN_DARK)
    m += _spikes(Mesh(), [(0, 0.4, -16.4), (2.4, 0.4, -16.4)], 2.0, 1.0, FANG, out=(0, 1.0, -0.3))
    return m


def _bonecaller_body():
    m = R.orc_body()
    for k in range(5):
        m += sphere((-12.0 + k * 6.0, 9.0, 33.0 - (k % 2) * 2), (3.2, 2.8, 3.4), 6, 4, TUSK)
    m += _spikes(Mesh(), [(-9, 0, 54), (9, 0, 54)], 10.0, 2.6, TUSK, out=(0, 0, 1.0))
    for k in range(7):
        a = math.radians(-70 + k * 23)
        m += sphere((9.0 * math.sin(a), 7.0 * math.cos(a) + 1.0, 56.0 - abs(k - 3) * 0.6), (1.7, 1.5, 1.8), 5, 3, TUSK)
    for dx in (-8.0, 8.0):
        m += tube([(dx, 0.0, 53.0), (dx * 1.2, 2.0, 46.0), (dx * 1.1, 4.0, 38.0)], [0.5] * 3, 3, ASH_DARK)
        m += sphere((dx * 1.1, 4.4, 37.0), (1.5, 1.2, 1.8), 5, 3, TUSK)
    m += glowing(sphere((0, 8.0, 48.0), (1.2, 0.6, 1.2), 4, 2, VIOLET))
    m += _spikes(Mesh(), [(-6, -8, 52), (0, -9, 54), (6, -8, 52)], 6.0, 1.2, TUSK, out=(0, -0.3, 1.0))
    return m


def _bonecaller_arm():
    m = R.orc_arm()
    m += glowing(tube([(3.6, 0.8, -3.0), (3.8, 1.0, -9.0), (3.6, 0.8, -15.0)], [0.4] * 3, 3, VIOLET))
    for z in (-6.0, -12.0):
        m += sphere((4.4, 1.0, z), (1.3, 1.2, 1.5), 4, 3, TUSK)
    return m


def _brakka_body():
    m = R.orc_body()
    m += box((0, -9.0, 60.0), (16.0, 1.4, 16.0), BANNER)
    m += tube([(0, -7.0, 28.0), (0, -9.0, 50.0), (0, -9.0, 78.0)], [1.4, 1.2, 1.0], 5, IRON_DARK)
    m += box((0, -9.0, 50.0), (3.4, 1.6, 2.0), IRON_LIGHT)
    for z in (36.0, 44.0):
        m += box((0, -7.4, z), (14.0, 1.4, 1.6), BANNER)
    m += box((0, 8.4, 36.0), (11.0, 0.8, 1.4), BANNER)
    m += sphere((-5.0, 8.0, 52.0), (1.4, 0.6, 1.4), 4, 2, H.SKIN_DARK)
    return m


def _brakka_arm():
    m = R.orc_arm()
    m += box((0, 5.0, -6.0), (5.0, 0.8, 1.6), BANNER)
    m += box((0, 5.0, -10.0), (5.0, 0.8, 1.6), BANNER)
    return m


def _twin_body(a, b, b_dark):
    m = R.orc_body()
    # Painted in two halves down the middle, a red cord from the throat to the belt.
    for z0, z1 in ((29.0, 38.0), (38.0, 47.0), (47.0, 55.0)):
        m += box((-5.0, 8.0, (z0 + z1) / 2), (9.0, 0.7, z1 - z0 - 0.4), a)
        m += box((5.0, 8.0, (z0 + z1) / 2), (9.0, 0.7, z1 - z0 - 0.4), b)
    m += tube([(0, 8.8, 54.0), (0, 9.4, 42.0), (0, 9.8, 32.0)], [0.9] * 3, 4, FUSE)
    m += sphere((-12.0, 0.0, 53.0), (4.4, 4.4, 3.6), 5, 3, a)
    m += sphere((12.0, 0.0, 53.0), (4.4, 4.4, 3.6), 5, 3, b_dark)
    return m


def _gorrek_body():
    return _twin_body(WAR_BLUE, WAR_RED, "#52161a")


def _twin_brother_body():
    m = _twin_body(WAR_RED, WAR_BLUE, "#2d3e52")
    m += _spikes(Mesh(), [(-13.0, 0.0, 56.0), (13.0, 0.0, 56.0)], 4.0, 1.4, FANG, out=(0.4, 0, 1.0))
    return m


def _gorrek_arm():
    m = R.orc_arm()
    m += box((0, 4.8, -5.0), (5.4, 0.8, 5.0), WAR_BLUE)
    return m


def _twin_brother_arm():
    m = R.orc_arm()
    m += box((0, 4.8, -5.0), (5.4, 0.8, 5.0), WAR_RED)
    m += _spikes(Mesh(), [(0, 4.6, -12.0)], 3.0, 1.0, FANG, out=(0, 1.0, 0.0))
    return m


def _hakka_body():
    m = R.orc_body()
    m += _spikes(Mesh(), [(-14, 0, 52), (14, 0, 52), (-12, 0, 56), (12, 0, 56)], 8.0, 2.4, IRON_LIGHT, out=(0, 0, 1.0))
    for k in range(3):
        m += tube([(-9.0, 7.0, 52.0 - k * 4.0), (-2.0, 9.0, 46.0 - k * 4.0), (9.0, 7.0, 39.0 - k * 4.0)], [0.9] * 3, 4, CHAIN)
    for z, ang in ((50.0, 0), (45.0, 20), (40.0, 40)):
        m += box((3.0, 8.4, z), (7.0, 0.5, 0.7), EMBER_RED)
    for dx in (-8.0, 8.0):
        m += _spikes(Mesh(), [(dx, 4.0, 54.0)], 3.4, 1.2, IRON_LIGHT, out=(0.6 * (1 if dx > 0 else -1), 0, 1.0))
    for dx in (-5.0, -2.5, 0.0, 2.5, 5.0):
        m += cone((dx, 7.4, 31.0), (dx, 8.4, 27.0), 0.8, 3, FANG)
    return m


def _hakka_arm():
    m = R.orc_arm()
    m += tube([(4.6, 0.8, -2.0), (5.0, 1.2, -9.0), (4.6, 0.8, -16.0)], [0.7] * 3, 4, CHAIN)
    m += box((0, 4.2, -6.0), (5.0, 0.6, 0.8), EMBER_RED)
    return m


def _siegebreaker_body():
    m = R.orc_body()
    m += box((0, 7.0, 55.0), (12.0, 3.2, 5.0), IRON)
    m += box((0, 8.4, 52.0), (7.0, 1.6, 3.0), IRON_LIGHT)
    for dx in (-5.0, -1.7, 1.7, 5.0):
        m += cone((dx, 9.0, 52.0), (dx, 9.6, 49.0), 0.9, 3, IRON_LIGHT)
    for side in (-1, 1):
        m += box((side * 11.0, 4.0, 40.0), (3.0, 3.0, 14.0), IRON_DARK)
        for z in (36.0, 40.0, 44.0):
            m += sphere((side * 11.0, 5.8, z), 1.1, 4, 2, IRON_LIGHT)
    m += box((0, -8.0, 42.0), (12.0, 2.0, 12.0), IRON)
    return m


def _siegebreaker_arm():
    m = R.orc_arm()
    m += box((0, 0.4, -4.0), (7.6, 6.4, 3.0), IRON)
    m += box((0, 0.4, -12.0), (7.2, 6.0, 3.0), IRON_DARK)
    return m


def _urzha_body():
    m = R.orc_body()
    m += sphere((12.0, 6.0, 34.0), (6.0, 3.4, 6.0), 6, 4, "#d8c49a")
    for side in (-1, 1):
        m += tube([(side * 10.0, 4.0, 53.0), (side * 4.0, 8.0, 44.0), (-side * 6.0, 7.0, 34.0)], [1.0] * 3, 4, "#c8aa72")
    m += sphere((8.0, 7.0, 31.0), (4.6, 2.0, 4.6), 6, 3, "#d8c49a")
    m += sphere((8.0, 8.8, 31.0), (3.2, 0.6, 3.2), 6, 3, "#a88c5e")
    for k in range(7):
        a = math.radians(-60 + k * 20)
        m += cone((7.0 * math.sin(a), -3.0, 56.0), (11.0 * math.sin(a), -4.0, 66.0 - abs(k - 3)), 1.4, 4, (BANNER, "#2f8f86", "#e9dfc6")[k % 3])
    for dx in (-6.0, 6.0):
        m += tube([(dx, 0.0, 54.0), (dx * 1.2, 2.0, 49.0)], [0.4, 0.3], 3, FANG)
    return m


def _urzha_arm():
    m = R.orc_arm()
    m += tube([(0, 4.8, -4.0), (0, 5.2, -9.0)], [0.4, 0.4], 3, "#c8aa72")
    for z in (-5.0, -8.0, -11.0):
        m += cone((2.0, 4.6, z), (3.6, 4.8, z - 2.0), 0.7, 3, "#2f8f86")
    return m


def _gorthak_body():
    m = R.orc_body()
    m += box((0, 9.0, 40.0), (10.0, 2.4, 12.0), IRON_DARK)
    m += glowing(box((0, 10.4, 40.0), (7.0, 0.8, 8.0), "#ff5a1e"))
    for dx in (-3.0, 0.0, 3.0):
        m += cone((dx, 10.8, 44.5), (dx, 11.4, 41.0), 0.9, 3, FANG)
        m += cone((dx, 10.8, 35.5), (dx, 11.4, 39.0), 0.9, 3, FANG)
    for side in (-1, 1):
        m += glowing(tube([(side * 12.0, 1.0, 52.0), (side * 11.0, 3.0, 44.0), (side * 9.0, 4.0, 36.0)], [0.7] * 3, 3, "#ff5a1e"))
        m += _spikes(Mesh(), [(side * 14.0, 0.0, 53.0), (side * 11.0, 0.0, 55.0)], 7.0, 2.0, IRON, out=(side * 0.4, 0, 1.0))
    return m


def _gorthak_arm():
    m = R.orc_arm()
    m += glowing(tube([(4.8, 1.0, -3.0), (5.2, 1.4, -10.0), (4.8, 1.0, -16.0)], [0.6] * 3, 3, "#ff5a1e"))
    m += box((0, 0.4, -6.0), (7.4, 6.0, 4.0), IRON_DARK)
    return m


# =====================================================================
# Demons
# =====================================================================

def _ashwitch_body():
    m = R.demon_body()
    for side in (-1, 1):
        m += tube([(side * 4.0, -1.0, 58.0), (side * 8.0, -2.0, 66.0), (side * 7.0, -2.0, 74.0)], [1.0, 0.8, 0.4], 4, SMOKE)
        m += tube([(side * 7.0, -2.0, 66.0), (side * 13.0, -3.0, 70.0)], [0.6, 0.3], 3, SMOKE)
    for p in ((-5, 8.0, 40), (5, 8.0, 46), (0, 8.2, 34)):
        m += glowing(sphere(p, (1.6, 0.5, 2.4), 5, 3, VIOLET))
    m += tube([(0, -6.0, 56.0), (0, -9.0, 44.0), (0, -12.0, 34.0)], [3.0, 2.4, 1.0], 5, ASH)
    return m


def _ashwitch_arm():
    m = R.demon_arm()
    m += glowing(sphere((0, 0.4, -18.0), (2.4, 2.0, 3.0), 5, 3, VIOLET))
    return m


def _axel_body():
    m = R.demon_body()
    m += box((0, 8.2, 44.0), (15.0, 2.0, 12.0), IRON)
    for z in (40.0, 45.0, 50.0):
        m += sphere((-6.0, 9.4, z), 0.9, 4, 2, IRON_LIGHT)
        m += sphere((6.0, 9.4, z), 0.9, 4, 2, IRON_LIGHT)
    m += glowing(box((0, 9.4, 44.0), (1.6, 0.6, 10.0), LAVA))
    m += box((14.0, 1.0, 54.0), (7.0, 6.0, 3.6), IRON_DARK)
    m += glowing(box((-14.0, 1.0, 53.0), (3.0, 1.2, 5.0), LAVA))
    m += box((0, -8.4, 40.0), (13.0, 2.0, 14.0), IRON)
    return m


def _axel_arm():
    m = R.demon_arm()
    m += box((0, 0.4, -8.0), (6.4, 5.4, 6.0), IRON)
    m += glowing(box((0, 3.2, -8.0), (1.2, 0.5, 5.0), LAVA))
    return m


def _brimstone_body():
    m = R.demon_body()
    m += column([(30.0, 12.0, 8.0, 0, 0), (22.0, 15.0, 10.0, 0, 0), (12.0, 18.0, 12.0, 0, 0)], 10, "#701612")
    m += glowing(column([(12.0, 18.2, 12.2, 0, 0), (9.0, 17.0, 11.2, 0, 0)], 10, LAVA))
    for k in range(6):
        a = math.radians(-100 + k * 40)
        m += glowing(cone((14.0 * math.sin(a), 8.0 * math.cos(a), 12.0), (15.0 * math.sin(a), 8.5 * math.cos(a), 5.0), 1.6, 4, LAVA_LIGHT))
    for side in (-1, 1):
        m += tube([(side * 3.0, 0.0, 58.0), (side * 9.0, 1.0, 64.0), (side * 11.0, 1.0, 71.0)], [1.0, 0.8, 0.3], 4, "#701612")
    m += glowing(sphere((0, 8.2, 47.0), (2.0, 0.6, 2.0), 5, 3, LAVA))
    return m


def _brimstone_arm():
    m = R.demon_arm()
    m += glowing(tube([(0, 0.4, -10.4), (0, 0.4, -11.6)], [3.4, 3.4], 6, LAVA))
    return m


def _cinderwick_body():
    m = R.demon_body()
    m += tube([(-15.0, 2.0, 40.0), (-12.0, 2.0, 52.0), (-12.0, 3.0, 66.0)], [0.5, 0.4, 0.2], 3, "#e8dcc0")
    for k in range(6):
        m += cone((-12.0 - k * 0.3, 3.0, 66.0), (-14.0 - k * 0.5, 3.0, 66.0 - k * 1.5), 1.0, 3, "#e8dcc0")
    m += box((12.0, 6.0, 30.0), (7.0, 2.0, 9.0), "#4a1014")
    m += box((12.0, 7.2, 30.0), (5.0, 0.6, 7.0), PAPER)
    m += glowing(sphere((12.0, 7.8, 30.0), (1.2, 0.4, 1.2), 4, 2, EMBER_RED))
    for z in (36.0, 41.0, 46.0):
        m += box((0, 7.9, z), (8.0, 0.6, 0.6), H.SKIN_DARK)
    m += tube([(0, -6.0, 36.0), (0, -12.0, 30.0), (0, -18.0, 24.0), (1, -24.0, 22.0)], [0.9, 0.8, 0.7, 0.6], 4, SMOKE)
    return m


def _cinderwick_arm():
    m = R.demon_arm()
    m += tube([(1.5, 3.0, -17.0), (2.5, 6.0, -23.0)], [0.4, 0.2], 3, "#e8dcc0")
    return m


def _forgelord_body():
    m = R.demon_body()
    for p in ((-5, 8.2, 47), (6, 8.4, 40), (0, 8.6, 34), (-6, 8.0, 36)):
        m += glowing(box(p, (1.0, 0.5, 5.0), LAVA))
    m += box((0, 8.4, 44.0), (13.0, 1.6, 12.0), "#2a2226")
    m += glowing(box((0, 9.4, 44.0), (3.0, 0.5, 9.0), LAVA_LIGHT))
    for side in (-1, 1):
        m += box((side * 15.0, 0.0, 53.0), (6.0, 6.0, 4.0), "#2a2226")
        m += glowing(cone((side * 15.0, 0.0, 55.0), (side * 15.0, 0.0, 62.0), 2.0, 4, LAVA))
    m += box((0, -8.4, 44.0), (12.0, 2.0, 14.0), "#2a2226")
    return m


def _forgelord_arm():
    m = R.demon_arm()
    m += box((0, 0.4, -6.0), (6.0, 5.0, 4.0), "#2a2226")
    m += glowing(box((0, 3.0, -6.0), (1.0, 0.5, 3.4), LAVA))
    return m


def _magistrate_body():
    m = R.demon_body()
    m += column([(54.0, 6.0, 5.0, 0, 0), (50.0, 9.0, 7.0, 0, 0)], 8, ASH)
    for side in (-1, 1):
        m += box((side * 3.0, 8.0, 46.0), (3.0, 0.8, 14.0), ASH_DARK)
        m += _spikes(Mesh(), [(side * 5.0, 0.0, 59.0), (side * 8.0, -1.0, 58.0)], 8.0, 1.8, EMBER, out=(side * 0.3, 0, 1.0))
    for z in (38.0, 33.0):
        m += box((0, 8.6, z), (12.0, 0.6, 1.0), ASH_DARK)
    m += box((0, -7.0, 44.0), (10.0, 1.4, 16.0), ASH)
    m += glowing(sphere((0, -8.0, 62.0), (6.0, 3.0, 6.0), 6, 4, EMBER_RED))
    return m


def _magistrate_arm():
    m = R.demon_arm()
    m += tube([(0, 0.4, -4.0), (0, 0.4, -5.6)], [4.6, 4.6], 6, ASH)
    return m


def _pitwarden_body():
    m = R.demon_body()
    for k in range(3):
        m += tube([(-13.0, 1.0, 54.0 - k * 5), (-5.0, 9.0, 47.0 - k * 5), (6.0, 9.0, 41.0 - k * 5), (13.0, 1.0, 36.0 - k * 5)],
                  [1.0] * 4, 4, CHAIN)
    for z in (50.0, 40.0):
        m += sphere((0, 9.6, z), 1.4, 4, 3, IRON_LIGHT)
    m += box((-14.0, 1.0, 53.0), (7.0, 6.0, 4.0), IRON_DARK)
    m += box((14.0, 1.0, 53.0), (7.0, 6.0, 4.0), IRON_DARK)
    for dx in (-3.0, 3.0):
        m += tube([(dx, 3.0, 56.0), (dx, 5.0, 62.0)], [0.5, 0.4], 3, CHAIN)
    m += sphere((0, -8.4, 36.0), (3.0, 1.2, 3.0), 5, 3, IRON_LIGHT)
    return m


def _pitwarden_arm():
    m = R.demon_arm()
    m += tube([(0, 0.4, -10.0), (0, 0.4, -11.4)], [3.8, 3.8], 6, IRON)
    m += tube([(3.4, 0.6, -11.0), (4.6, 1.0, -17.0)], [0.5, 0.5], 3, CHAIN)
    return m


def _zulvahar_body():
    m = R.demon_body()
    m += box((0, 8.0, 44.0), (14.0, 1.6, 16.0), GLASS_BLACK)
    m += glowing(box((0, 9.0, 44.0), (1.2, 0.5, 14.0), EMBER))
    for side in (-1, 1):
        m += glowing(tube([(side * 4.0, 8.6, 52.0), (side * 8.0, 8.6, 44.0), (side * 5.0, 8.6, 34.0)], [0.5] * 3, 3, EMBER))
        for k in range(4):
            m += cone((side * (14.0 + k), 0.0, 52.0 + k * 3), (side * (21.0 + k * 2), 0.0, 62.0 + k * 4), 2.6, 4, GLASS_SHEEN)
    m += glowing(sphere((0, 0.0, 60.0), (4.0, 3.0, 3.0), 6, 4, EMBER))
    return m


def _zulvahar_arm():
    m = R.demon_arm()
    m += box((0, 0.4, -8.0), (5.0, 4.4, 8.0), GLASS_BLACK)
    m += glowing(box((0, 2.8, -8.0), (0.8, 0.4, 7.0), EMBER))
    return m


# =====================================================================
# Dragonkin
# =====================================================================

def _dragon(body_fn, arm_fn):
    return body_fn, arm_fn


def _aurelion_body():
    m = R.dragonkin_body()
    for side in (-1, 1):
        m += _wing(side, 34.0, WING_WHITE, WING_GOLD, z0=52.0)
        m += _spikes(Mesh(), [(side * 12.0, 0.0, 54.0), (side * 8.0, -3.0, 57.0)], 8.0, 2.0, WING_GOLD, out=(side * 0.3, 0, 1.0))
    m += glowing(sphere((0, 8.0, 46.0), (3.0, 0.6, 4.0), 6, 4, WING_GOLD))
    return m


def _aurelion_arm():
    m = R.dragonkin_arm()
    m += tube([(0, 0.4, -9.0), (0, 0.4, -10.6)], [5.0, 5.0], 6, WING_GOLD)
    return m


def _skarn_body():
    m = R.dragonkin_body()
    for side in (-1, 1):
        m += _wing(side, 20.0, SCALE_RED_DARK, SCALE_RED, z0=50.0)
    for k in range(5):
        m += glowing(cone((0, 8.0, 34.0 + k * 3.4), (0, 9.0, 34.0 + k * 3.4 + 0.1), 1.5, 3, LAVA))
    m += _spikes(Mesh(), [(-4, -3, 58), (0, -3, 60), (4, -3, 58)], 5.0, 1.4, SCALE_RED_DARK, out=(0, -0.4, 1.0))
    return m


def _skarn_arm():
    m = R.dragonkin_arm()
    m += glowing(sphere((0, 4.0, -17.0), (2.0, 1.0, 1.6), 5, 3, LAVA))
    return m


def _emberquill_body():
    m = R.dragonkin_body()
    for side in (-1, 1):
        for k in range(6):
            m += cone((side * 11.0, -3.0 - k * 0.5, 54.0 - k * 4.0), (side * 22.0 + side * k, -5.0, 52.0 - k * 5.0), 1.2, 3, "#d0a070")
        m += cone((side * 7.0, -3.0, 54.0), (side * 22.0, -4.0, 58.0), 1.6, 3, SCALE_COAL)
    m += sphere((0, 2.0, 34.0), (11.0, 8.0, 7.0), 7, 4, SCALE_COAL)
    m += glowing(sphere((0, 9.0, 36.0), (6.0, 0.6, 5.0), 6, 4, EMBER_RED))
    for dx in (-3.0, 0.0, 3.0):
        m += cone((dx, 0.0, 56.0), (dx * 1.4, -2.0, 63.0), 1.4, 4, "#d0a070")
    return m


def _emberquill_arm():
    m = R.dragonkin_arm()
    for z in (-4.0, -8.0, -12.0):
        m += cone((-3.0, 0.4, z), (-8.0, 0.4, z - 2.0), 0.9, 3, "#d0a070")
    return m


def _nyssara_body():
    m = R.dragonkin_body()
    for side in (-1, 1):
        m += _wing(side, 28.0, SCALE_ICE, SCALE_WHITE, z0=51.0)
        for k in range(3):
            m += cone((side * (24.0 + k * 3), -6.0, 56.0 + k * 3), (side * (28.0 + k * 3), -6.0, 64.0 + k * 3), 1.4, 4, CRYSTAL)
    for k in range(7):
        m += cone((0, -8.0, 32.0 + k * 3.4), (0, -12.0, 34.0 + k * 3.4), 1.6, 4, SCALE_WHITE)
    m += sphere((0, 8.4, 44.0), (4.4, 0.8, 4.0), 5, 3, SCALE_ICE_DARK)
    return m


def _nyssara_arm():
    m = R.dragonkin_arm()
    m += cone((0, 4.0, -16.0), (0, 8.0, -18.0), 1.4, 4, CRYSTAL)
    return m


def _ossuun_body():
    m = R.dragonkin_body()
    m += column([(54.0, 9.0, 6.0, 0, 0), (48.0, 11.0, 7.0, 0, 0)], 8, SCALE_BONE)
    for k in range(4):
        m += sphere((-9.0 + k * 6.0, 8.0, 56.0), (1.6, 1.4, 1.8), 5, 3, TUSK)
    for side in (-1, 1):
        m += tube([(side * 4.0, 0.0, 57.0), (side * 9.0, -1.0, 64.0), (side * 8.0, -1.0, 72.0)], [1.2, 1.0, 0.4], 4, SCALE_BONE)
    for dx in (-8.0, 8.0):
        m += sphere((dx, 8.2, 33.0), (3.0, 2.4, 3.6), 6, 4, "#d8c0a0")
        m += sphere((dx, 8.2, 33.0), (1.4, 1.2, 1.6), 5, 3, "#a89070")
    m += glowing(sphere((0, 8.4, 44.0), (1.4, 0.5, 1.4), 4, 2, "#f0e090"))
    return m


def _ossuun_arm():
    m = R.dragonkin_arm()
    m += tube([(0, 4.0, -8.0), (0, 4.4, -9.0)], [3.2, 3.2], 6, SCALE_BONE)
    return m


def _skaldrake_body():
    m = R.dragonkin_body()
    for side in (-1, 1):
        m += _wing(side, 36.0, SCALE_STORM_DARK, SCALE_STORM, z0=52.0)
    for k in range(4):
        m += glowing(tube([(-8.0 + k * 5.0, 8.4, 52.0 - k * 3.0), (-6.0 + k * 5.0, 8.8, 46.0 - k * 3.0), (-9.0 + k * 5.0, 8.4, 40.0 - k * 3.0)],
                          [0.4] * 3, 3, "#bfe0ff"))
    m += _spikes(Mesh(), [(-5, -3, 58), (0, -3, 62), (5, -3, 58), (-8, -2, 55)], 6.0, 1.6, SCALE_STORM, out=(0, -0.4, 1.0))
    return m


def _skaldrake_arm():
    m = R.dragonkin_arm()
    m += glowing(tube([(2.4, 3.0, -3.0), (3.0, 3.6, -9.0), (2.4, 3.0, -15.0)], [0.4] * 3, 3, "#bfe0ff"))
    return m


def _vael_body():
    m = R.dragonkin_body()
    for k in range(5):
        for side in (-1, 1):
            m += cone((side * (9.0 + k), -1.0, 36.0 + k * 3.6), (side * (12.0 + k * 1.6), -2.0, 34.0 + k * 3.6), 2.0, 4, FROST_BLUE)
    m += sphere((0, 2.0, 42.0), (14.0, 9.0, 14.0), 7, 4, FROST_DEEP)
    for z in (44.0, 50.0):
        m += sphere((-6.0, 8.6, z), (3.0, 1.0, 3.0), 5, 3, FROST_BLUE)
    for dx in (-6.0, 0.0, 6.0):
        m += cone((dx, 0.0, 56.0), (dx * 1.2, -1.0, 66.0), 2.0, 4, FROST_BLUE)
    return m


def _vael_arm():
    m = R.dragonkin_arm()
    m += sphere((0, 0.4, -4.0), (6.0, 5.8, 3.4), 6, 4, FROST_BLUE)
    m += cone((0, 4.0, -12.0), (0, 8.0, -13.0), 1.6, 4, FROST_BLUE)
    return m


def _wyrm_body():
    m = R.dragonkin_body()
    for side in (-1, 1):
        m += _wing(side, 30.0, SCALE_TEAL_DARK, WING_GOLD, z0=52.0)
        m += _spikes(Mesh(), [(side * 12.0, 0.0, 54.0)], 7.0, 2.0, WING_GOLD, out=(side * 0.4, 0, 1.0))
    for k in range(8):
        m += box((0, 8.4, 33.0 + k * 2.4), (6.0, 0.6, 1.6), WING_GOLD if k % 2 else SCALE_TEAL)
    m += tube([(0, -6.0, 31.0), (0, -14.0, 28.0), (0, -22.0, 22.0), (0, -30.0, 20.0)], [4.8, 4.0, 3.2, 2.2], 6, SCALE_TEAL)
    return m


def _wyrm_arm():
    m = R.dragonkin_arm()
    for z in (-5.0, -10.0):
        m += tube([(0, 0, z), (0, 0, z - 0.8)], [5.2, 5.2], 6, WING_GOLD)
    return m


# =====================================================================
# Skeletons
# =====================================================================

def _sk(extra, arm_extra=None):
    def body():
        return S.base_body() + extra()
    def arm():
        m = S.base_arm()
        if arm_extra:
            m += arm_extra()
        return m
    return body, arm


def _bone_king_extra():
    m = Mesh()
    m += _spikes(Mesh(), [(-14, 0, 55), (-10, 0, 57), (10, 0, 57), (14, 0, 55)], 11.0, 2.6, S.BONE, out=(0, 0, 1.0))
    for side in (-1, 1):
        m += sphere((side * 13.0, 0.0, 52.0), (5.4, 5.0, 4.0), 6, 4, S.BONE_DARK)
        m += _spikes(Mesh(), [(side * 14.0, 0.0, 55.0), (side * 11.0, 0.0, 56.0)], 6.0, 1.6, S.BONE, out=(side * 0.3, 0, 1.0))
    m += column([(38.0, 12.0, 8.0, 0, 0), (52.0, 11.0, 7.0, 0, 0)], 8, "#5a2230")
    m += box((0, -8.0, 44.0), (14.0, 1.4, 20.0), "#5a2230")
    return m


def _cartographer_extra():
    m = Mesh()
    m += tube([(-12.0, 4.0, 52.0), (0, 8.0, 40.0), (12.0, 4.0, 30.0)], [1.0] * 3, 4, "#6a4a2c")
    m += box((10.0, 6.0, 30.0), (7.0, 1.6, 9.0), PAPER)
    m += box((10.0, 7.0, 30.0), (4.4, 0.4, 0.6), INK)
    m += box((10.0, 7.0, 32.0), (0.6, 0.4, 3.0), INK)
    for dx in (-4.0, 0.0, 4.0):
        m += tube([(dx, -5.0, 48.0), (dx, -6.0, 36.0)], [0.4, 0.4], 3, INK)
    m += tube([(-14.0, 0.0, 56.0), (-14.0, 0.0, 66.0)], [0.4, 0.4], 3, "#6a4a2c")
    m += cone((-14.0, 0.0, 66.0), (-14.0, 0.0, 70.0), 0.5, 3, INK)
    return m


def _choir_extra():
    m = Mesh()
    for dx in (-13.0, 13.0):
        m += sphere((dx, 4.0, 52.0), (4.4, 4.0, 4.6), 6, 4, S.BONE)
    for k, dx in enumerate((-10.0, -3.5, 3.5, 10.0)):
        m += sphere((dx, 7.0, 31.0 - (k % 2) * 1.2), (2.4, 2.2, 2.6), 6, 4, S.BONE)
        m += sphere((dx - 0.8, 9.0, 31.6 - (k % 2) * 1.2), (0.6, 0.4, 0.8), 4, 2, S.HOLLOW)
        m += sphere((dx + 0.8, 9.0, 31.6 - (k % 2) * 1.2), (0.6, 0.4, 0.8), 4, 2, S.HOLLOW)
    m += box((0, 7.4, 46.0), (16.0, 1.0, 8.0), "#d8d0c0")
    m += tube([(-3.0, 8.0, 52.0), (-3.0, 8.4, 36.0)], [0.5, 0.5], 3, "#9a2a2a")
    m += tube([(3.0, 8.0, 52.0), (3.0, 8.4, 36.0)], [0.5, 0.5], 3, "#9a2a2a")
    return m


def _grave_knight_extra():
    m = Mesh()
    m += box((-16.0, 6.0, 40.0), (3.0, 3.0, 26.0), GRAVE_STEEL)
    for side in (-1, 1):
        m += box((side * 13.0, 0.0, 52.0), (7.0, 6.0, 4.0), GRAVE_STEEL)
    m += box((0, 7.0, 44.0), (15.0, 1.6, 14.0), GRAVE_STEEL)
    m += box((0, 8.2, 44.0), (2.0, 0.6, 12.0), IRON_LIGHT)
    m += box((0, 8.2, 44.0), (10.0, 0.6, 1.6), IRON_LIGHT)
    for z in (38.0, 50.0):
        for x in (-6.0, 6.0):
            m += sphere((x, 8.0, z), 0.9, 4, 2, IRON_LIGHT)
    return m


def _knell_extra():
    m = Mesh()
    m += sphere((0, -2.0, 70.0), (6.0, 6.0, 5.0), 6, 4, BELL_BRONZE)
    m += cone((0, -2.0, 62.0), (0, -2.0, 52.0), 7.0, 6, BELL_BRONZE)
    m += tube([(0, -2.0, 62.0), (0, -2.0, 64.0)], [1.0, 1.0], 4, IRON)
    m += sphere((0, -2.0, 50.0), (1.4, 1.4, 1.4), 4, 3, IRON)
    for k in range(5):
        m += sphere((-8.0 + k * 4.0, 7.4, 31.0 + (k % 2)), (2.2, 1.8, 1.6), 5, 3, SOIL)
    m += tube([(-12.0, 3.0, 54.0), (-6.0, 7.0, 40.0), (8.0, 7.0, 31.0)], [0.9] * 3, 4, "#6a4a2c")
    return m


def _lich_extra():
    m = Mesh()
    m += glowing(sphere((0, 4.0, 45.0), (3.0, 1.4, 3.0), 6, 4, "#8fd8f2"))
    for side in (-1, 1):
        m += tube([(side * 6.0, -1.0, 58.0), (side * 11.0, -2.0, 66.0), (side * 9.0, -2.0, 76.0)], [1.4, 1.1, 0.4], 4, S.BONE)
        m += glowing(sphere((side * 9.0, -2.0, 76.0), (1.0, 1.0, 1.0), 4, 2, "#8fd8f2"))
    m += column([(30.0, 12.0, 8.0, 0, 0), (24.0, 14.0, 10.0, 0, 0), (14.0, 15.0, 11.0, 0, 0)], 10, VEIL)
    m += cone((0, -2.0, 54.0), (0, -3.0, 60.0), 8.0, 6, VEIL)
    return m


def _marrow_extra():
    m = Mesh()
    m += tube([(-12.0, 0.0, 54.0), (-16.0, 0.0, 50.0)], [1.2, 1.0], 4, WREN)
    m += sphere((-12.5, 0.4, 56.0), (2.6, 2.0, 2.2), 5, 3, WREN)
    m += cone((-14.0, 0.4, 56.0), (-17.0, 0.4, 56.6), 0.7, 3, "#e0b040")
    m += cone((-11.0, -1.0, 54.0), (-8.0, -3.0, 51.0), 1.6, 3, "#8a6a3a")
    m += tube([(-9.0, 5.0, 52.0), (0, 8.0, 42.0), (9.0, 5.0, 31.0)], [0.6] * 3, 3, "#c8a050")
    m += box((0, 7.4, 36.0), (11.0, 1.0, 3.0), "#7a2030")
    return m


def _morwen_extra():
    m = Mesh()
    m += glowing(tube([(math.sin(math.radians(a)) * 12.0, -3.0, 62.0 + math.cos(math.radians(a)) * 6.0)
                       for a in range(-100, 101, 25)], [0.9] * 9, 4, HOLLOW_LIGHT))
    m += column([(30.0, 12.0, 8.0, 0, 0), (20.0, 15.0, 10.0, 0, 0), (10.0, 17.0, 12.0, 0, 0)], 10, VEIL)
    for side in (-1, 1):
        m += tube([(side * 5.0, 3.0, 56.0), (side * 11.0, 4.0, 50.0), (side * 14.0, 6.0, 38.0)], [1.8, 2.8, 4.0], 5, VEIL)
    m += glowing(sphere((0, 7.0, 46.0), (2.0, 1.0, 2.0), 5, 3, HOLLOW_LIGHT))
    return m


# =====================================================================
# The older trolls
# =====================================================================

def _bog_body():
    m = R.troll_body()
    for p in ((-10, 4, 44), (10, 2, 40), (0, -9, 48), (-6, 8, 34)):
        m += sphere(p, (4.4, 3.4, 3.0), 6, 4, MOSS_BOG)
    m += sphere((0, 0, 56.0), (7.0, 6.0, 3.0), 6, 4, MOSS_BOG_DARK)
    for dx in (-8.0, -3.0, 3.0, 8.0):
        m += tube([(dx, 9.0, 36.0), (dx, 10.0, 31.0), (dx * 1.1, 10.0, 26.0)], [1.2, 0.8, 0.3], 3, SLIME)
    for p in ((-4, 8, 52), (6, 6, 47)):
        m += sphere(p, (2.0, 1.4, 1.2), 5, 3, "#d8e090")
    m += sphere((12.0, 0.0, 52.0), (4.0, 4.0, 5.0), 6, 4, SLIME)
    return m


def _bog_arm():
    m = R.troll_arm()
    m += tube([(3.8, 1.0, -9.0), (4.4, 1.4, -14.0)], [0.9, 0.2], 3, SLIME)
    m += sphere((0, 0.4, -6.0), (5.4, 5.0, 2.6), 6, 4, MOSS_BOG_DARK)
    return m


def _frost_body():
    m = R.troll_body()
    m += sphere((0, 2.0, 42.0), (15.0, 11.0, 16.0), 7, 4, FROST_DEEP)
    for side in (-1, 1):
        m += sphere((side * 14.0, 0.0, 52.0), (7.0, 6.4, 5.4), 6, 4, FROST_BLUE)
        for k in range(3):
            m += cone((side * (11.0 + k * 3), 0.0, 55.0 + k), (side * (13.0 + k * 4), 0.0, 63.0 + k * 3), 2.0, 4, FROST_BLUE)
    for dx in (-8.0, 0.0, 8.0):
        m += cone((dx, 8.6, 36.0), (dx, 10.0, 28.0), 1.4, 4, FROST_BLUE)
    m += _spikes(Mesh(), [(-4, -8, 48), (3, -9, 42), (-2, -9, 36)], 5.0, 1.4, FROST_BLUE, out=(0, -1.0, 0.3))
    return m


def _frost_arm():
    m = R.troll_arm()
    m += sphere((0, 0.4, -9.0), (6.4, 6.0, 3.6), 6, 4, FROST_BLUE)
    m += cone((0, 5.0, -16.0), (0, 8.0, -17.0), 1.8, 4, FROST_BLUE)
    return m


def _mountain_body():
    m = R.troll_body()
    for p, sz in (((-9, 4, 46), (7, 5, 5)), ((8, 2, 50), (8, 5.4, 5)), ((0, 8, 40), (9, 3, 6)), ((-8, 7, 33), (6, 3, 4)),
                  ((10, 6, 34), (5, 3, 4)), ((0, -8, 46), (11, 5, 7))):
        m += sphere(p, sz, 6, 4, STONE if p[0] % 2 == 0 else STONE_DARK)
    for side in (-1, 1):
        m += sphere((side * 15.0, 0.0, 53.0), (8.0, 7.4, 6.0), 6, 4, STONE)
        m += cone((side * 15.0, 0.0, 57.0), (side * 16.0, 0.0, 66.0), 4.0, 5, STONE_DARK)
    m += glowing(cone((-9.0, 8.0, 52.0), (-9.0, 8.4, 58.0), 1.4, 4, CRYSTAL_GREEN))
    m += glowing(cone((7.0, 8.4, 40.0), (7.0, 8.8, 45.0), 1.2, 4, CRYSTAL_GREEN))
    return m


def _mountain_arm():
    m = R.troll_arm()
    m += sphere((0, 0.6, -5.0), (6.4, 6.0, 4.0), 6, 4, STONE)
    m += sphere((0, 4.0, H.FIST_Z + 2.0), (6.0, 5.0, 5.0), 6, 4, STONE_DARK)
    return m


# id -> (body, arm, legs)
VARIANTS = {
    "goblin_bomb_king": (_bomb_king_body, _bomb_king_arm, R.goblin_legs),
    "goblin_fenwick": (_fenwick_body, _fenwick_arm, R.goblin_legs),
    "goblin_gutrot": (_gutrot_body, _gutrot_arm, R.goblin_legs),
    "goblin_hexmaster": (_hexmaster_body, _hexmaster_arm, R.goblin_legs),
    "goblin_mazka": (_mazka_body, _mazka_arm, R.goblin_legs),
    "goblin_snaggle": (_snaggle_body, _snaggle_arm, R.goblin_legs),
    "goblin_warlord": (_warlord_body, _warlord_arm, R.goblin_legs),
    "goblin_skrabba": (_skrabba_body, _skrabba_arm, R.goblin_legs),
    "orc_warchief": (_warchief_body, _warchief_arm, R.orc_legs),
    "orc_bonecaller": (_bonecaller_body, _bonecaller_arm, R.orc_legs),
    "orc_brakka": (_brakka_body, _brakka_arm, R.orc_legs),
    "orc_gorrek": (_gorrek_body, _gorrek_arm, R.orc_legs),
    "orc_twin": (_twin_brother_body, _twin_brother_arm, R.orc_legs),
    "orc_hakka": (_hakka_body, _hakka_arm, R.orc_legs),
    "orc_siegebreaker": (_siegebreaker_body, _siegebreaker_arm, R.orc_legs),
    "orc_urzha": (_urzha_body, _urzha_arm, R.orc_legs),
    "orc_gorthak": (_gorthak_body, _gorthak_arm, R.orc_legs),
    "demon_ashwitch": (_ashwitch_body, _ashwitch_arm, R.demon_legs),
    "demon_axel": (_axel_body, _axel_arm, R.demon_legs),
    "demon_brimstone": (_brimstone_body, _brimstone_arm, R.demon_legs),
    "demon_cinderwick": (_cinderwick_body, _cinderwick_arm, R.demon_legs),
    "demon_forgelord": (_forgelord_body, _forgelord_arm, R.demon_legs),
    "demon_magistrate": (_magistrate_body, _magistrate_arm, R.demon_legs),
    "demon_pitwarden": (_pitwarden_body, _pitwarden_arm, R.demon_legs),
    "demon_zulvahar": (_zulvahar_body, _zulvahar_arm, R.demon_legs),
    "dragonkin_aurelion": (_aurelion_body, _aurelion_arm, R.dragonkin_legs),
    "dragonkin_ember": (_skarn_body, _skarn_arm, R.dragonkin_legs),
    "dragonkin_emberquill": (_emberquill_body, _emberquill_arm, R.dragonkin_legs),
    "dragonkin_frost": (_nyssara_body, _nyssara_arm, R.dragonkin_legs),
    "dragonkin_ossuun": (_ossuun_body, _ossuun_arm, R.dragonkin_legs),
    "dragonkin_skaldrake": (_skaldrake_body, _skaldrake_arm, R.dragonkin_legs),
    "dragonkin_vael": (_vael_body, _vael_arm, R.dragonkin_legs),
    "dragonkin_wyrm": (_wyrm_body, _wyrm_arm, R.dragonkin_legs),
    "troll_bog": (_bog_body, _bog_arm, R.troll_legs),
    "troll_frost": (_frost_body, _frost_arm, R.troll_legs),
    "troll_mountain": (_mountain_body, _mountain_arm, R.troll_legs),
}

_SKELETONS = {
    "skeleton_bone_king": (_bone_king_extra, None),
    "skeleton_cartographer": (_cartographer_extra, None),
    "skeleton_choir": (_choir_extra, None),
    "skeleton_grave_knight": (_grave_knight_extra, None),
    "skeleton_knell": (_knell_extra, None),
    "skeleton_lich": (_lich_extra, None),
    "skeleton_marrow": (_marrow_extra, None),
    "skeleton_morwen": (_morwen_extra, None),
}
for _id, (_e, _a) in _SKELETONS.items():
    _b, _arm = _sk(_e, _a)
    VARIANTS[_id] = (_b, _arm, S.base_legs)

for _id, _v in VARIANTS.items():
    R.BODIES[_id] = _v
