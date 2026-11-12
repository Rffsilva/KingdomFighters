"""The outfits of the Kingdom's NPCs (art pass 2026-11-08, Ricardo: "they lost their character and look like generic
humans now. Dedicated models for each of them, more based on what their roles are"): a set of four pieces for every
NPC on the humans' sprite contract (helm, chest, gloves, pants), each built round the job so the silhouette says it
before the name does. Until now the NPCs wore borrowed player and soldier sets.

  guide_*      the Helper: a wide brimmed traveler's hat with a feather, a teal coat with a bandolier, a satchel and a
               little cape, a map case at the hip
  trainer_*    the Trainer: a red sweatband, a bare chest in a leather harness, white hand wraps, loose linen trousers
  smith_*      the Celestial Blacksmith: a sooty bandana with goggles, a long leather apron with tongs and tool loops,
               bare arms in thick gauntlets, scorched trousers
  keeper_*     the Armory keeper: a padded arming cap, a studded oxblood jerkin, a ring of big keys and a coin purse,
               striped hose
  master_*     the Weapon Master: a headband with an iron plate, a long coat with a fur collar and sword hilts over
               both shoulders, a belt of daggers, wide trousers
  timekeeper_* the Timeline Manager: a deep teal hood with a clock-face brooch, a robe with gear shoulders, a pocket
               watch and an hourglass at the belt
  warden_*     the Gatekeeper: a plumed great helm, a mail shirt under a portcullis tabard, pauldrons, a bunch of keys
  pitboss_*    the Arena Master: a circlet of bone horns, a bare chest with one spiked pauldron, trophy skulls on a
               belt, a chain kilt
  marshal_*    the Pit Marshal: a tricorn with a white plume, a white frock coat with gold buttons and a red sash,
               lace cuffs, striped breeches and tall boots
  herald_*     the Herald: a tall feathered cap, a quartered tabard, long white gloves, hose in two colors
  peddler_*    the Quartermaster: a knotted headscarf, a patched apron, a backpack with a bedroll and pots, pouches
  teller_*     the Bank teller: a green eyeshade, a waistcoat with gold buttons, red sleeve garters, a bow tie
  gambler_*    the Gambler: a plum top hat with a playing card and a gold coin in its band, a plum waistcoat over a
               green shirt with a string of big dice across it and a fat coin purse, ringed fingerless gloves,
               harlequin hose in plum and gold
  farmer_*     an outpost's farmer: a wide straw hat, a canvas smock with braces, a rope belt and a water skin, patched
               leather breeches
  healer_*     an outpost's healer: a white coif, a sage robe under a white apron, bandage rolls, herbs and a satchel
  farrier_*    an outpost's farrier: a leather cap, a split leather apron over a linen shirt, a horseshoe at the belt

  steward_*    the Steward (the castle, 2026-11-12): a lean man in a long slate coat buttoned high to a standing
               collar, a plain iron chain of office, a long chatelaine of iron keys at the right hip, an inkhorn and
               a quill case at the left, a cord belt; grey breeches and soft shoes. He carries the ledger.

armor.py merges SETS and HIDE_HAIR from here. The data (`data/npc_gear/`) is written by tools/gen_npc_gear.py.
"""
import math

from grave_boss_armor import *  # noqa: F401,F403 (the helpers, shapes, colors and the human's measures)
from grave_boss_armor import at_skull, glowing, head_band, tatter

# Materials.
LEATHER_N = "#7a5232"
LEATHER_NDARK = "#4a3020"
LEATHER_NLIGHT = "#a67a4c"
CANVAS = "#cdbb94"
CANVAS_DARK = "#9a8a68"
LINEN = "#e6dcc4"
LINEN_DARK = "#bfb294"
SOOT = "#2c2628"
SOOT_LIGHT = "#4a4044"
BRASS_N = "#c8923a"
BRASS_NDARK = "#8a6020"
IRON_N = "#7a7e86"
IRON_NDARK = "#4c5058"
RED_N = "#a8302a"
RED_NDARK = "#6e1e1c"
OXBLOOD = "#6a2230"
OXBLOOD_DARK = "#431420"
TEAL_N = "#2f6a72"
TEAL_NDARK = "#1c4048"
TEAL_NLIGHT = "#4c969c"
NAVY = "#243a66"
NAVY_DARK = "#16254a"
GOLD_N = "#e0b440"
GOLD_NDARK = "#9c7a2a"
GREEN_N = "#3e8a52"
GREEN_NDARK = "#245234"
PLUM = "#4a2a66"
PLUM_DARK = "#2e1844"
WHITE_N = "#f1ece0"
WHITE_NDARK = "#c9c2b0"
BONE_N = "#e6dcc0"
BONE_NDARK = "#b4a888"
FUR_N = "#8a6a4a"
FUR_NLIGHT = "#b49470"
GLASS_N = "#9fe0e8"
CLAY = "#a8644a"


# ------------------------------------------------------------------ shared pieces
def _hat_brim(dz, extra, color, thick=1.0, droop=0.0):
    """A flat brim round the head at height dz, `extra` wider than the skull."""
    rx, ry = H.skull_radius(hz(dz), extra)
    return column([(hz(dz) - droop, rx, ry, 0, -0.4), (hz(dz) + thick, rx * 0.86, ry * 0.86, 0, -0.4)], 14, color)


def _sleeves(sleeve, fore, trim=None, fist_color=None, fist_size=0.8, bare_upper=False, knuckles=None):
    """The arm piece: upper sleeve, forearm, optional cuffs and a fist."""
    m = Mesh()
    if not bare_upper:
        m += arm_sleeve(sleeve, (5.8, 5.2))
    m += forearm(fore, (5.2, 4.8))
    if trim:
        for z in (-9.0, -13.0):
            m += cuff(z, 5.4, trim, 1.8, 0.5)
    m += fist(fist_color or fore, fist_size)
    if knuckles:
        for x in (-2.4, 0.0, 2.4):
            m += sphere((x, 4.6, FIST_Z + 0.6), (1.0, 1.0, 1.0), 4, 2, knuckles)
    return m


def _legs(frame, thigh_c, shin_c, boot_c, toe_c, hip_c, size=(8.6, 11.6, 6.0), shin_extra=None, hips_extra=None, bulk=0.0):
    def per_leg(side):
        thigh = thigh_tube(side, 7.0 + bulk, 5.6 + bulk, thigh_c)
        shin = shin_tube(side, 5.4 + bulk, 4.4 + bulk, shin_c)
        if shin_extra:
            shin += shin_extra(side)
        foot = boot_mesh(boot_c, size, toe=toe_c)
        return thigh, shin, foot
    hips = H.pelvis(hip_c, 1.3)
    if hips_extra:
        hips += hips_extra()
    return legs_piece(frame, per_leg, hips)


def _belt(color, buckle, z=HIP_Z + 3.0, pad=2.0):
    m = torso_band(z - 1.8, z + 1.8, pad, color)
    m += box(front(z, pad + 0.8), (3.4, 1.0, 3.0), buckle)
    return m


def _key(x, y, z, color=BRASS_N, size=1.0):
    k = tube([(x, y, z), (x, y, z - 5.0 * size)], [0.5, 0.5], 3, color)
    k += tube([(x, y, z), (x, y, z + 1.4 * size)], [1.5 * size, 1.5 * size], 5, color)
    k += box((x + 0.9 * size, y, z - 4.0 * size), (1.8 * size, 0.6, 0.8), color)
    k += box((x + 0.9 * size, y, z - 5.0 * size), (1.2 * size, 0.6, 0.8), color)
    return k


# ------------------------------------------------------------------ the Helper (guide)
def guide_hat():
    m = Mesh()
    m += helm_shell(1.4, hz(0.8), TEAL_NDARK, top_extra=1.6)
    m += _hat_brim(1.0, 5.6, TEAL_NDARK, 1.0, 0.4)
    m += head_band(2.2, 4.6, 2.0, LEATHER_N)
    m += box(at_skull(0, 4.6, 2.2), (2.4, 0.8, 2.0), BRASS_N)
    m += tube([at_skull(40, 4.0, 2.2), (9.0, -2.0, hz(9.0)), (11.0, -6.0, hz(15.0)), (8.0, -8.0, hz(9.0))],
              [0.6, 1.2, 1.2, 0.2], 3, RED_N)
    return m


def guide_coat():
    m = Mesh()
    m += torso_band(HIP_Z + 1.4, SHOULDER_Z - 2.0, 1.2, TEAL_N)
    m += _belt(LEATHER_NDARK, BRASS_N)
    # A bandolier of leather from the right shoulder to the left hip with vials.
    m += tube([front(SHOULDER_Z - 4.0, 1.6, -9.0), front(42.0, 2.0, 0.0), front(HIP_Z + 4.0, 1.8, 9.0)], [1.2] * 3, 4, LEATHER_NDARK)
    for k, c in enumerate((GLASS_N, RED_N, GOLD_N)):
        m += cone(front(46.0 - k * 6.0, 2.8, -6.0 + k * 4.0), front(46.0 - k * 6.0, 2.8, -6.0 + k * 4.0)[:2] + (40.0 - k * 6.0,), 1.4, 4, c)
    # A satchel on the left hip and a map case on the right.
    m += box((12.0, 3.0, HIP_Z + 1.0), (3.6, 9.0, 9.0), LEATHER_NLIGHT)
    m += box((12.0, 3.2, HIP_Z + 5.0), (4.0, 9.4, 2.4), LEATHER_NDARK)
    m += tube([(-11.0, 4.0, HIP_Z - 2.0), (-11.0, 4.0, HIP_Z + 10.0)], [1.8, 1.8], 5, CANVAS)
    m += pauldron(-1, TEAL_NDARK, 0.7, BRASS_N, layers=1)
    m += pauldron(1, TEAL_NDARK, 0.7, BRASS_N, layers=1)
    m += cape(TEAL_NDARK, top=SHOULDER_Z, bottom=34.0, spread=0.9, rows=4, cols=6, back=1.0, seed=2)
    m += skirt(HIP_Z + 3.0, HIP_Z - 5.0, (9.8, 6.9), (11.2, 8.4), TEAL_N, n=9, points=1, seed=3)
    return m


def guide_gloves():
    return _sleeves(TEAL_N, LEATHER_N, BRASS_N, LEATHER_NDARK)


def guide_boots(frame):
    return _legs(frame, CANVAS_DARK, LEATHER_N, LEATHER_NDARK, BRASS_NDARK, LEATHER_NDARK, (8.8, 12.0, 6.6))


# ------------------------------------------------------------------ the Trainer
def trainer_band():
    m = Mesh()
    m += head_band(2.8, 5.0, 1.6, RED_N)
    m += tube([at_skull(180, 3.8, 1.8), (3.0, -11.0, hz(3.0)), (7.0, -15.0, hz(-1.0)), (9.0, -16.0, hz(-6.0))],
              [1.4, 1.2, 1.0, 0.2], 3, RED_N)
    m += box(at_skull(0, 3.8, 1.8), (3.2, 0.8, 2.4), GOLD_N)
    return m


def trainer_harness():
    m = Mesh()
    m += _belt(LEATHER_NDARK, IRON_N, HIP_Z + 3.4, 2.2)
    m += tube([front(SHOULDER_Z - 3.0, 1.6, -9.0), front(40.0, 2.2, 0.0), front(HIP_Z + 4.0, 1.8, 9.0)], [1.6] * 3, 4, LEATHER_N)
    m += tube([front(SHOULDER_Z - 3.0, 1.6, 9.0), front(40.0, 2.2, 0.0), front(HIP_Z + 4.0, 1.8, -9.0)], [1.6] * 3, 4, LEATHER_N)
    m += sphere(front(40.0, 3.0), (2.2, 0.8, 2.2), 6, 3, IRON_N)
    for side in (-1, 1):
        m += pauldron(side, LEATHER_NDARK, 0.8, IRON_NDARK, layers=1)
    # A towel over the belt and a whistle on a cord.
    m += box((-9.0, 3.4, HIP_Z + 1.0), (6.0, 1.2, 12.0), LINEN)
    m += tube([front(SHOULDER_Z + 1.0, 1.4, -4.0), front(44.0, 2.8, 0.0), front(SHOULDER_Z + 1.0, 1.4, 4.0)], [0.4] * 3, 3, LEATHER_NDARK)
    m += sphere(front(44.0, 3.2, 1.0), (0.8, 0.8, 1.6), 4, 3, BRASS_N)
    return m


def trainer_wraps():
    m = _sleeves(LEATHER_NDARK, LINEN, None, LINEN, 0.8, bare_upper=True)
    for z in (-10.0, -12.0, -14.0, -16.0):
        m += cuff(z, 5.0, LINEN_DARK if int(z) % 4 else LINEN, 1.2, 0.2)
    return m


def trainer_trousers(frame):
    def toes():
        return Mesh()
    return _legs(frame, LINEN, LINEN_DARK, LEATHER_NDARK, LINEN, RED_NDARK, (8.2, 11.0, 5.0), bulk=0.4,
                 hips_extra=lambda: tatter(0, 8.4, HIP_Z - 1.0, 9.0, 8.0, RED_N, seed=21, thick=0.9))


# ------------------------------------------------------------------ the Celestial Blacksmith
def smith_bandana():
    m = Mesh()
    m += helm_shell(1.3, hz(1.6), SOOT_LIGHT)
    m += head_band(3.0, 5.4, 1.8, RED_NDARK)
    for side in (-1, 1):
        c = at_skull(side * 24, 5.8, 3.4)
        m += sphere(c, (3.0, 1.4, 3.0), 7, 4, BRASS_NDARK)
        m += sphere((c[0], c[1] + 0.9, c[2]), (2.0, 0.7, 2.0), 6, 3, GLASS_N)
    m += tube([at_skull(-40, 6.0, 2.6), at_skull(0, 6.4, 3.4), at_skull(40, 6.0, 2.6)], [0.6] * 3, 3, LEATHER_NDARK)
    m += tube([at_skull(180, 3.0, 1.8), (-3.0, -11.0, hz(0.0)), (-5.0, -14.0, hz(-4.0))], [1.2, 1.0, 0.2], 3, RED_NDARK)
    return m


def smith_apron():
    m = Mesh()
    m += torso_band(HIP_Z + 1.4, SHOULDER_Z - 1.0, 1.1, SOOT)
    # The apron: a long leather bib over the chest, held by straps, hanging past the knee.
    m += torso_band(HIP_Z + 1.5, 46.0, 2.0, LEATHER_N)
    m += box(front(47.0, 2.4), (14.0, 1.6, 3.0), LEATHER_NDARK)
    for sx in (-6.0, 6.0):
        m += tube([front(47.0, 2.4, sx), front(SHOULDER_Z + 1.0, 1.0, sx * 1.2), (sx * 1.6, -1.0, SHOULDER_Z + 1.0)], [1.0] * 3, 3, LEATHER_NDARK)
    m += skirt(HIP_Z + 3.0, HIP_Z - 10.0, (10.0, 7.0), (11.4, 8.4), LEATHER_N, n=9, points=0, seed=4)
    m += box(front(HIP_Z + 1.0, 3.4), (12.0, 1.0, 9.0), LEATHER_NDARK)
    # Tool loops: tongs and a small hammer hang from the belt.
    m += _belt(LEATHER_NDARK, IRON_N, HIP_Z + 3.4, 2.6)
    m += tube([(-6.0, 7.5, HIP_Z + 2.0), (-6.5, 8.0, HIP_Z - 12.0)], [0.7, 0.7], 3, IRON_NDARK)
    m += tube([(-4.4, 7.5, HIP_Z + 2.0), (-3.6, 8.0, HIP_Z - 12.0)], [0.7, 0.7], 3, IRON_NDARK)
    m += box((7.0, 8.0, HIP_Z - 4.0), (1.4, 1.4, 8.0), LEATHER_NLIGHT)
    m += box((7.0, 8.0, HIP_Z - 0.5), (4.2, 1.8, 2.4), IRON_N)
    for side in (-1, 1):
        m += pauldron(side, SOOT_LIGHT, 0.7, None, layers=1)
    return m


def smith_gauntlets():
    m = _sleeves(SOOT, LEATHER_NDARK, IRON_N, LEATHER_NDARK, 1.4, bare_upper=True)
    m += column([(-8.0, 5.6, 5.4), (-15.0, 6.4, 6.2)], 7, LEATHER_N)
    return m


def smith_trousers(frame):
    return _legs(frame, SOOT, SOOT_LIGHT, LEATHER_NDARK, IRON_NDARK, SOOT, (9.0, 12.0, 6.8), bulk=0.6,
                 shin_extra=lambda s: box((s * HIP_X, 4.8, KNEE_Z - 4.0), (5.6, 1.4, 6.0), LEATHER_N))


# ------------------------------------------------------------------ the Armory keeper
def keeper_cap():
    m = Mesh()
    m += helm_shell(1.6, hz(0.4), OXBLOOD, top_extra=0.8)
    m += head_band(1.8, 4.2, 2.0, LEATHER_NLIGHT)
    for k in range(5):
        m += sphere(at_skull(-60 + k * 30, 3.0, 2.2), (0.8, 0.8, 0.8), 4, 2, BRASS_N)
    m += cone(at_skull(0, 8.0, 1.0), (0, 1.0, hz(14.0)), 1.1, 4, BRASS_NDARK)
    return m


def keeper_jerkin():
    m = Mesh()
    m += torso_band(HIP_Z + 1.4, SHOULDER_Z - 2.0, 1.6, OXBLOOD)
    for k in range(6):
        for s in (-4.0, 4.0):
            m += sphere(front(34.0 + k * 3.0, 2.8, s), (0.8, 0.6, 0.8), 4, 2, BRASS_N)
    m += _belt(LEATHER_NDARK, BRASS_N, HIP_Z + 3.4, 2.4)
    m += tube([front(SHOULDER_Z - 3.0, 1.8, -8.0), front(40.0, 2.4, 0.0), front(HIP_Z + 4.0, 2.0, 8.0)], [1.2] * 3, 4, LEATHER_NDARK)
    # A big ring of keys and a coin purse at the hip.
    ring_c = (-10.5, 4.6, HIP_Z - 0.5)
    m += tube([(ring_c[0] + 3.0 * math.cos(math.radians(a)), ring_c[1], ring_c[2] + 3.0 * math.sin(math.radians(a)))
               for a in range(0, 361, 60)], [0.6] * 7, 3, IRON_N)
    for k, dx in enumerate((-2.0, 0.0, 2.0)):
        m += _key(ring_c[0] + dx, ring_c[1] + 0.4, ring_c[2] - 2.5, BRASS_N if k % 2 else IRON_N, 0.9)
    m += sphere((10.5, 4.4, HIP_Z + 0.5), (3.2, 2.4, 3.6), 6, 4, LEATHER_NLIGHT)
    for side in (-1, 1):
        m += pauldron(side, OXBLOOD_DARK, 1.0, BRASS_NDARK, layers=1)
    m += skirt(HIP_Z + 3.0, HIP_Z - 3.0, (9.8, 6.9), (10.8, 8.0), OXBLOOD_DARK, n=9, points=1, seed=6)
    return m


def keeper_gloves():
    return _sleeves(OXBLOOD, LEATHER_N, BRASS_NDARK, LEATHER_NDARK, 0.9)


def keeper_hose(frame):
    def stripe(s):
        m = Mesh()
        for z in (KNEE_Z + 6.0, KNEE_Z + 2.0, KNEE_Z - 2.0):
            m += cuff(z, 5.9, OXBLOOD_DARK, 1.4, 0.2)
        return m
    return _legs(frame, CANVAS_DARK, LEATHER_NDARK, LEATHER_NDARK, BRASS_NDARK, LEATHER_NDARK, shin_extra=stripe)


# ------------------------------------------------------------------ the Weapon Master
def master_headband():
    m = Mesh()
    m += head_band(3.0, 5.2, 1.6, WHITE_NDARK)
    m += box(at_skull(0, 4.2, 1.8), (6.0, 1.0, 2.6), IRON_N)
    m += sphere(at_skull(0, 4.2, 2.3), (1.0, 0.5, 1.0), 4, 2, RED_N)
    m += tube([at_skull(180, 3.8, 1.8), (-3.0, -11.0, hz(2.0)), (-6.0, -15.0, hz(-3.0))], [1.2, 1.0, 0.2], 3, WHITE_NDARK)
    return m


def master_coat():
    m = Mesh()
    m += torso_band(HIP_Z + 1.4, SHOULDER_Z - 1.6, 1.6, PLUM_DARK)
    m += skirt(HIP_Z + 3.0, 8.0, (9.8, 6.9), (12.4, 9.4), PLUM_DARK, n=10, points=0, seed=8)
    m += torso_band(HIP_Z + 5.0, SHOULDER_Z - 2.0, 2.2, PLUM)
    # A broad fur collar.
    m += torso_band(SHOULDER_Z - 4.0, SHOULDER_Z + 1.5, 3.4, FUR_N)
    m += torso_band(SHOULDER_Z - 2.0, SHOULDER_Z + 2.6, 4.2, FUR_NLIGHT)
    # Two sword hilts standing over the shoulders from a pair of crossed scabbards on the back.
    for side in (-1, 1):
        m += tube([(side * 9.0, -7.0, 24.0), (side * 3.0, -8.0, 40.0), (-side * 3.0, -8.4, SHOULDER_Z + 10.0)], [1.2] * 3, 4, LEATHER_NDARK)
        m += tube([(-side * 3.0, -8.4, SHOULDER_Z + 10.0), (-side * 3.4, -8.4, SHOULDER_Z + 16.0)], [0.9, 0.9], 4, LEATHER_N)
        m += box((-side * 3.4, -8.4, SHOULDER_Z + 11.0), (6.0, 1.2, 1.2), IRON_N)
        m += sphere((-side * 3.4, -8.4, SHOULDER_Z + 17.0), (1.2, 1.2, 1.2), 4, 3, GOLD_N)
    # A belt with a row of daggers.
    m += _belt(LEATHER_NDARK, GOLD_N, HIP_Z + 3.4, 2.6)
    for k, x in enumerate((-6.0, -2.0, 2.0, 6.0)):
        m += tube([(x, 5.6, HIP_Z + 6.0), (x, 6.0, HIP_Z - 3.0)], [0.9, 0.7], 3, LEATHER_NLIGHT)
        m += box((x, 5.6, HIP_Z + 6.4), (2.4, 0.8, 0.8), IRON_N)
    for side in (-1, 1):
        m += pauldron(side, PLUM_DARK, 1.0, GOLD_NDARK, layers=1)
    return m


def master_bracers():
    return _sleeves(PLUM, LEATHER_NDARK, IRON_N, LEATHER_NDARK, 1.0, knuckles=IRON_NDARK)


def master_trousers(frame):
    return _legs(frame, PLUM_DARK, PLUM_DARK, LEATHER_NDARK, IRON_NDARK, PLUM_DARK, (9.0, 12.0, 6.4), bulk=1.0)


# ------------------------------------------------------------------ the Timeline Manager
def timekeeper_hood():
    m = Mesh()
    m += helm_shell(2.6, hz(-2.6), TEAL_NDARK, top_extra=2.6)
    m += head_band(3.8, 6.6, 2.8, TEAL_N)
    m += cone(at_skull(180, 4.0, 2.4), (0, -9.0, hz(9.0)), 2.6, 5, TEAL_NDARK)
    # A clock face brooch on the brow.
    c = at_skull(0, 6.8, 2.6)
    m += column([(c[2] - 2.6, 2.6, 0.9, c[0], c[1]), (c[2] + 2.6, 2.6, 0.9, c[0], c[1])], 10, GOLD_N)
    m += glowing(sphere((c[0], c[1] + 0.6, c[2]), (1.4, 0.5, 1.4), 6, 3, WHITE_N))
    m += tube([(c[0], c[1] + 1.0, c[2]), (c[0] + 1.0, c[1] + 1.0, c[2] + 1.2)], [0.25, 0.25], 3, SOOT)
    return m


def timekeeper_robe():
    m = Mesh()
    m += torso_band(HIP_Z + 1.4, SHOULDER_Z - 1.6, 1.8, TEAL_N)
    m += skirt(HIP_Z + 3.0, 5.0, (9.8, 6.9), (13.0, 10.4), TEAL_NDARK, n=12, points=1, seed=9)
    # A big clock medallion on a chain, with its hands.
    mc = front(41.0, 3.4)
    m += column([(mc[2] - 4.4, 4.4, 1.4, mc[0], mc[1]), (mc[2] + 4.4, 4.4, 1.4, mc[0], mc[1])], 12, GOLD_N)
    m += glowing(sphere((mc[0], mc[1] + 0.8, mc[2]), (3.4, 0.7, 3.4), 8, 4, WHITE_N))
    m += tube([(mc[0], mc[1] + 1.4, mc[2]), (mc[0], mc[1] + 1.4, mc[2] + 3.0)], [0.35, 0.35], 3, SOOT)
    m += tube([(mc[0], mc[1] + 1.4, mc[2]), (mc[0] + 2.4, mc[1] + 1.4, mc[2] - 0.8)], [0.35, 0.35], 3, SOOT)
    m += tube([front(SHOULDER_Z + 1.0, 1.4, -5.0), front(46.0, 3.0, 0.0), front(SHOULDER_Z + 1.0, 1.4, 5.0)], [0.5] * 3, 3, GOLD_NDARK)
    # Cogs on the shoulders.
    for side in (-1, 1):
        c = (side * (SHOULDER_X + 2.0), 0.6, SHOULDER_Z + 1.5)
        m += column([(c[2] - 1.2, 5.0, 5.0, c[0], c[1]), (c[2] + 1.2, 5.0, 5.0, c[0], c[1])], 8, GOLD_NDARK)
        for k in range(8):
            a = math.radians(k * 45)
            m += box((c[0] + 5.8 * math.cos(a), c[1] + 5.8 * math.sin(a), c[2]), (2.0, 2.0, 2.4), GOLD_N)
    # An hourglass hanging at the belt.
    m += _belt(GOLD_NDARK, GOLD_N, HIP_Z + 3.0, 2.4)
    hc = (-9.5, 5.0, HIP_Z - 3.0)
    m += column([(hc[2] - 4.0, 2.4, 2.4, hc[0], hc[1]), (hc[2], 0.6, 0.6, hc[0], hc[1]), (hc[2] + 4.0, 2.4, 2.4, hc[0], hc[1])], 8, GLASS_N)
    m += box((hc[0], hc[1], hc[2] + 4.4), (6.0, 6.0, 0.9), GOLD_NDARK)
    m += box((hc[0], hc[1], hc[2] - 4.4), (6.0, 6.0, 0.9), GOLD_NDARK)
    m += glowing(sphere((hc[0], hc[1], hc[2] - 2.4), (1.0, 1.0, 1.2), 4, 2, GOLD_N))
    return m


def timekeeper_gloves():
    return _sleeves(TEAL_N, TEAL_NDARK, GOLD_N, TEAL_NDARK, 0.8)


def timekeeper_hem(frame):
    def per_leg(side):
        return (thigh_tube(side, 7.0, 6.0, TEAL_NDARK), shin_tube(side, 5.6, 4.6, TEAL_NDARK),
                boot_mesh(SOOT, (8.6, 11.6, 5.6), toe=GOLD_NDARK))
    hips = H.pelvis(TEAL_NDARK, 1.4)
    hips += tatter(0, 8.8, HIP_Z - 1.0, 16.0, 10.0, TEAL_N, seed=31, thick=1.0)
    return legs_piece(frame, per_leg, hips)


# ------------------------------------------------------------------ the Gatekeeper (warden)
def warden_helm():
    m = Mesh()
    m += helm_shell(2.2, hz(-3.4), IRON_N, top_extra=1.4)
    m += head_band(-3.4, 4.6, 2.6, IRON_NDARK)
    for dz in (0.6, -0.4):
        m += box(at_skull(0, dz, 2.9), (8.0, 0.6, 0.8), SOOT)
    m += box(at_skull(0, 1.6, 3.0), (0.8, 0.6, 7.0), IRON_NDARK)
    m += box(at_skull(0, 10.0, 0.4), (1.6, 3.0, 4.0), IRON_NDARK)
    # A plume of red horsehair arching back.
    m += tube([at_skull(0, 10.0, 0.4), (0, -2.0, hz(17.0)), (0, -9.0, hz(15.0)), (0, -13.0, hz(8.0))], [1.2, 2.6, 2.6, 0.6], 4, RED_N)
    return m


def warden_tabard():
    m = Mesh()
    m += torso_band(HIP_Z + 1.4, SHOULDER_Z - 1.6, 1.6, MAIL)
    for z in (46.0, 42.0, 38.0, 34.0):
        m += box(front(z, 1.2), (13.0, 0.8, 0.8), IRON_NDARK)
    m += skirt(HIP_Z + 5.0, HIP_Z - 8.0, (9.6, 6.8), (10.4, 7.6), NAVY, n=9, points=0, seed=11)
    # The tabard front: navy with a gold portcullis.
    m += box(front(40.0, 2.4), (11.0, 1.2, 22.0), NAVY)
    for x in (-3.6, -1.2, 1.2, 3.6):
        m += box(front(40.0, 3.2, x), (0.8, 0.6, 16.0), GOLD_N)
    for z in (44.0, 40.0, 36.0):
        m += box(front(z, 3.2), (11.0, 0.6, 0.8), GOLD_N)
    for k in range(5):
        m += cone(front(32.0, 3.4, -3.6 + k * 1.8), front(32.0, 3.4, -3.6 + k * 1.8)[:2] + (28.0,), 0.5, 3, GOLD_NDARK)
    m += _belt(LEATHER_NDARK, GOLD_N, HIP_Z + 3.4, 2.4)
    m += _key(-10.0, 5.0, HIP_Z + 2.0, IRON_N, 1.3)
    m += _key(-8.0, 5.0, HIP_Z + 2.0, BRASS_N, 1.3)
    for side in (-1, 1):
        m += pauldron(side, IRON_N, 1.5, GOLD_NDARK, layers=3)
    m += cape(RED_NDARK, top=SHOULDER_Z, bottom=20.0, spread=0.9, rows=4, cols=6, back=1.0, seed=12)
    return m


def warden_gauntlets():
    m = _sleeves(MAIL, IRON_N, IRON_NDARK, IRON_NDARK, 1.5)
    m += column([(-9.0, 5.6, 5.4), (-15.0, 6.6, 6.4)], 7, IRON_N)
    return m


def warden_greaves(frame):
    def shin(s):
        m = box((s * HIP_X, 4.8, KNEE_Z - 4.0), (6.0, 1.6, 8.0), IRON_N)
        m += sphere((s * HIP_X, 4.6, KNEE_Z + 1.0), (3.6, 2.0, 3.0), 6, 3, IRON_NDARK)
        return m
    return _legs(frame, MAIL, IRON_N, IRON_NDARK, SOOT, IRON_NDARK, (9.0, 12.0, 6.6), shin_extra=shin,
                 hips_extra=lambda: tatter(-7.0, 7.0, HIP_Z + 1.0, 10.0, 6.0, NAVY, seed=33, thick=0.9) + tatter(7.0, 7.0, HIP_Z + 1.0, 10.0, 6.0, NAVY, seed=34, thick=0.9))


# ------------------------------------------------------------------ the Arena Master (pit boss)
def pitboss_circlet():
    m = Mesh()
    m += head_band(3.8, 5.6, 1.8, LEATHER_NDARK)
    for side in (-1, 1):
        b = at_skull(side * 50, 4.8, 1.8)
        m += bone_horn(b, (b[0] + side * 7.0, b[1] + 1.0, b[2] + 10.0), 2.0, BONE_N, bend=(side * 1.5, 1.0, 2.0))
    b = at_skull(0, 5.0, 2.0)
    m += sphere((b[0], b[1], b[2] + 1.0), (2.2, 1.4, 2.6), 6, 4, BONE_N)
    m += glowing(sphere((b[0] - 0.8, b[1] + 1.2, b[2] + 1.4), (0.5, 0.3, 0.5), 3, 2, RED_N))
    m += glowing(sphere((b[0] + 0.8, b[1] + 1.2, b[2] + 1.4), (0.5, 0.3, 0.5), 3, 2, RED_N))
    return m


def pitboss_pelt():
    m = Mesh()
    m += torso_band(HIP_Z + 1.4, 40.0, 1.0, LEATHER_NDARK)
    m += _belt(LEATHER_NDARK, BONE_N, HIP_Z + 3.6, 2.4)
    # A skull trophy on a cord at each hip and a harness across the bare chest.
    for sx in (-8.0, 8.0):
        m += sphere((sx, 5.8, HIP_Z + 1.0), (2.2, 1.8, 2.4), 6, 4, BONE_N)
        m += box((sx, 6.8, HIP_Z - 0.6), (1.4, 0.8, 1.0), BONE_NDARK)
    m += tube([front(SHOULDER_Z - 2.0, 1.6, 9.0), front(40.0, 2.2, 0.0), front(HIP_Z + 4.0, 1.8, -9.0)], [1.4] * 3, 4, LEATHER_NDARK)
    for k in range(4):
        m += cone(front(46.0 - k * 4.0, 3.0, 7.0 - k * 4.0), front(46.0 - k * 4.0, 3.0, 7.0 - k * 4.0)[:2] + (50.0 - k * 4.0,), 0.8, 3, IRON_NDARK)
    # One huge spiked pauldron of fur and bone on the right, bare on the left.
    m += pauldron(1, FUR_N, 2.0, BONE_N, layers=3)
    for k in range(4):
        x = SHOULDER_X + 1.0 + k * 1.5
        m += cone((x, 0.6, SHOULDER_Z + 2.0), (x + 1.0, 0.6, SHOULDER_Z + 9.0 - k), 1.4, 4, BONE_N)
    m += skirt(HIP_Z + 3.0, HIP_Z - 8.0, (9.8, 6.9), (11.0, 8.0), FUR_N, n=10, points=2, seed=13)
    m += cape(RED_NDARK, top=SHOULDER_Z - 2.0, bottom=30.0, spread=0.7, rows=3, cols=5, back=1.0, seed=14)
    return m


def pitboss_bracers():
    m = _sleeves(FUR_N, LEATHER_NDARK, IRON_NDARK, LEATHER_NDARK, 1.2, bare_upper=True)
    for z in (-8.0, -11.0, -14.0):
        for a in range(0, 360, 90):
            r = math.radians(a)
            m += cone((5.6 * math.cos(r), 5.6 * math.sin(r), z), (8.2 * math.cos(r), 8.2 * math.sin(r), z), 0.8, 3, IRON_N)
    return m


def pitboss_kilt(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 6.8, 5.6, FUR_N)
        shin = shin_tube(side, 5.4, 4.4, LEATHER_NDARK)
        foot = boot_mesh(LEATHER_NDARK, (8.8, 11.8, 6.2), toe=BONE_NDARK)
        return thigh, shin, foot
    hips = H.pelvis(LEATHER_NDARK, 1.3)
    for k in range(7):
        x = -9.0 + k * 3.0
        hips += tube([(x, 7.8, HIP_Z - 1.0), (x, 8.4, HIP_Z - 9.0)], [0.9, 0.7], 3, IRON_N)
    hips += tatter(0, 8.6, HIP_Z - 1.0, 11.0, 12.0, FUR_NLIGHT, seed=35, thick=1.0)
    return legs_piece(frame, per_leg, hips)


# ------------------------------------------------------------------ the Pit Marshal
def marshal_tricorn():
    m = Mesh()
    m += helm_shell(1.4, hz(1.2), NAVY_DARK, top_extra=1.0)
    for ang, dy in ((0, 0), (120, 0), (-120, 0)):
        a = math.radians(ang)
        c = (0.0, -0.4, hz(2.2))
        tip = (c[0] + 10.0 * math.sin(a), c[1] + 10.0 * math.cos(a), hz(3.4))
        m += tube([c, ((c[0] + tip[0]) / 2, (c[1] + tip[1]) / 2, hz(2.8)), tip], [4.2, 3.6, 0.4], 4, NAVY_DARK, squash=0.4)
    m += head_band(2.0, 3.6, 2.0, GOLD_N)
    m += tube([at_skull(30, 4.6, 2.2), (7.0, -1.0, hz(14.0)), (10.0, -6.0, hz(12.0)), (8.0, -10.0, hz(5.0))], [0.8, 1.6, 1.6, 0.2], 3, WHITE_N)
    return m


def marshal_coat():
    m = Mesh()
    m += torso_band(HIP_Z + 1.4, SHOULDER_Z - 1.6, 1.5, WHITE_N)
    m += skirt(HIP_Z + 4.0, 10.0, (9.8, 6.9), (11.8, 8.8), WHITE_N, n=10, points=1, seed=15)
    for k in range(5):
        m += sphere(front(35.0 + k * 3.2, 2.9, 0.6), (0.9, 0.6, 0.9), 4, 2, GOLD_N)
    # A red sash across the chest and a gold braid on the shoulders.
    m += tube([front(SHOULDER_Z - 3.0, 1.9, 9.0), front(42.0, 2.7, 0.0), front(HIP_Z + 2.0, 2.0, -8.0)], [1.8] * 3, 4, RED_N)
    m += tube([front(HIP_Z + 2.0, 2.0, -8.0), (-12.0, 4.0, HIP_Z - 8.0)], [1.2, 0.8], 3, RED_NDARK)
    m += _belt(NAVY_DARK, GOLD_N, HIP_Z + 3.0, 2.0)
    for side in (-1, 1):
        m += pauldron(side, WHITE_N, 0.8, GOLD_N, layers=1)
        m += tube([(side * 12.0, 1.0, SHOULDER_Z + 1.6), (side * 15.0, 4.0, SHOULDER_Z - 4.0)], [1.0, 1.0], 3, GOLD_N)
    # A white lace jabot.
    m += tube([front(SHOULDER_Z - 1.0, 1.8, -4.0), front(46.0, 3.0, 0.0), front(SHOULDER_Z - 1.0, 1.8, 4.0)], [1.6] * 3, 4, LINEN)
    return m


def marshal_cuffs():
    m = _sleeves(WHITE_N, WHITE_N, None, WHITE_NDARK, 0.8)
    m += column([(-9.0, 5.4, 5.2), (-14.0, 7.6, 7.0)], 8, LINEN)
    return m


def marshal_breeches(frame):
    def stripe(s):
        return tube([(s * HIP_X + 5.0, 0.0, KNEE_Z + 8.0), (s * HIP_X + 5.0, 0.0, KNEE_Z - 8.0)], [0.9, 0.9], 3, GOLD_N)
    return _legs(frame, WHITE_NDARK, NAVY_DARK, SOOT, GOLD_NDARK, WHITE_NDARK, (8.8, 12.4, 8.0), shin_extra=stripe)


# ------------------------------------------------------------------ the Herald
def herald_cap():
    m = Mesh()
    m += helm_shell(1.4, hz(0.6), PLUM, top_extra=2.0)
    m += head_band(2.0, 4.4, 2.0, GOLD_N)
    for side in (-1, 1):
        b = at_skull(side * 70, 3.0, 2.2)
        m += tube([b, (b[0] + side * 4.0, b[1], hz(12.0)), (b[0] + side * 3.0, b[1], hz(17.0))], [2.2, 1.6, 0.2], 4, GOLD_N)
        m += sphere((b[0] + side * 3.0, b[1], hz(17.5)), (1.0, 1.0, 1.0), 4, 3, RED_N)
    m += tube([at_skull(20, 4.0, 2.2), (4.0, -1.0, hz(18.0)), (8.0, -6.0, hz(20.0)), (10.0, -10.0, hz(14.0))], [0.8, 1.4, 1.4, 0.2], 3, WHITE_N)
    return m


def herald_tabard():
    m = Mesh()
    m += torso_band(HIP_Z + 1.4, SHOULDER_Z - 1.6, 1.4, PLUM_DARK)
    m += skirt(HIP_Z + 6.0, 14.0, (9.7, 6.8), (11.6, 8.4), PLUM, n=10, points=1, seed=16)
    # A quartered front: gold, blue, red, white.
    for dx, z, c in ((-3.6, 44.0, GOLD_N), (3.6, 44.0, NAVY), (-3.6, 36.0, RED_N), (3.6, 36.0, WHITE_N)):
        m += box(front(z, 2.6, dx), (7.0, 1.0, 8.0), c)
    m += glowing(sphere(front(40.0, 3.4), (1.2, 0.5, 1.2), 5, 3, GOLD_N))
    m += _belt(GOLD_NDARK, GOLD_N, HIP_Z + 3.0, 2.2)
    for side in (-1, 1):
        m += pauldron(side, GOLD_N, 1.0, PLUM_DARK, layers=1)
    m += cape(PLUM_DARK, top=SHOULDER_Z, bottom=24.0, spread=1.0, rows=4, cols=6, back=1.0, seed=17)
    # A horn on a cord.
    m += tube([(-10.0, 5.0, HIP_Z + 4.0), (-12.0, 6.0, HIP_Z - 2.0), (-8.0, 6.4, HIP_Z - 6.0)], [1.0, 1.8, 2.6], 4, BRASS_N)
    return m


def herald_gloves():
    m = _sleeves(PLUM, WHITE_N, GOLD_N, WHITE_N, 0.9)
    m += column([(-9.0, 5.4, 5.2), (-15.0, 6.8, 6.4)], 8, WHITE_N)
    return m


def herald_hose(frame):
    def per_leg(side):
        c = RED_N if side < 0 else NAVY
        d = RED_NDARK if side < 0 else NAVY_DARK
        return thigh_tube(side, 6.8, 5.6, c), shin_tube(side, 5.2, 4.2, c), boot_mesh(d, (8.4, 11.8, 6.0), toe=GOLD_N)
    hips = H.pelvis(PLUM_DARK, 1.2)
    return legs_piece(frame, per_leg, hips)


# ------------------------------------------------------------------ the Quartermaster (peddler)
def peddler_scarf():
    m = Mesh()
    m += helm_shell(1.8, hz(0.2), CLAY, top_extra=0.6)
    m += head_band(2.0, 4.6, 2.2, LINEN_DARK)
    m += sphere(at_skull(130, 3.0, 2.0), (2.6, 2.6, 2.6), 6, 4, CLAY)
    m += tube([at_skull(130, 3.0, 2.0), (-6.0, -8.0, hz(0.0)), (-8.0, -10.0, hz(-5.0))], [1.6, 1.2, 0.2], 3, CLAY)
    return m


def peddler_apron():
    m = Mesh()
    m += torso_band(HIP_Z + 1.4, SHOULDER_Z - 2.0, 1.2, GREEN_NDARK)
    m += torso_band(HIP_Z + 1.5, 46.0, 2.2, LINEN_DARK)
    for x, z, c in ((-3.0, 36.0, CLAY), (4.0, 31.0, GREEN_N)):
        m += box(front(z, 3.0, x), (4.0, 0.8, 4.0), c)
    m += skirt(HIP_Z + 3.0, HIP_Z - 6.0, (9.8, 6.9), (11.8, 8.8), LINEN_DARK, n=10, points=1, seed=18)
    m += _belt(LEATHER_NDARK, BRASS_N, HIP_Z + 3.4, 2.4)
    for sx in (-8.0, 0.0, 8.0):
        m += sphere((sx, 6.0, HIP_Z + 0.5), (2.4, 1.6, 3.0), 6, 4, LEATHER_NLIGHT)
    # A big pack on the back: a bedroll, a pot and a ladle.
    m += box((0.0, -9.4, 38.0), (18.0, 7.0, 22.0), CANVAS_DARK)
    m += tube([(-10.0, -9.4, SHOULDER_Z + 4.0), (10.0, -9.4, SHOULDER_Z + 4.0)], [3.4, 3.4], 6, GREEN_NDARK)
    m += sphere((8.0, -12.4, 36.0), (4.0, 3.0, 4.2), 6, 4, IRON_NDARK)
    m += tube([(-6.0, -12.0, 52.0), (-6.0, -12.4, 30.0)], [0.7, 0.7], 3, LEATHER_NLIGHT)
    for side in (-1, 1):
        m += tube([(side * 7.0, -5.0, SHOULDER_Z - 2.0), (side * 8.0, 4.0, SHOULDER_Z - 4.0)], [1.2, 1.2], 3, LEATHER_NDARK)
    return m


def peddler_mitts():
    return _sleeves(GREEN_N, LEATHER_N, None, LEATHER_NLIGHT, 0.8)


def peddler_skirt(frame):
    def per_leg(side):
        return thigh_tube(side, 6.8, 5.6, GREEN_NDARK), shin_tube(side, 5.2, 4.2, LINEN_DARK), boot_mesh(LEATHER_NDARK, (8.6, 11.6, 6.0), toe=CLAY)
    hips = H.pelvis(GREEN_NDARK, 1.4)
    hips += tatter(0, 8.8, HIP_Z - 1.0, 15.0, 11.0, GREEN_N, seed=36, thick=1.0)
    hips += tatter(-8.0, 6.0, HIP_Z - 1.0, 12.0, 6.0, CLAY, seed=37, thick=0.9)
    hips += tatter(8.0, 6.0, HIP_Z - 1.0, 12.0, 6.0, LINEN_DARK, seed=38, thick=0.9)
    return legs_piece(frame, per_leg, hips)


# ------------------------------------------------------------------ the Bank teller
def teller_visor():
    m = Mesh()
    m += head_band(3.6, 5.2, 1.6, GREEN_NDARK)
    for side in (-1, 1):
        m += tube([at_skull(side * 70, 5.0, 1.6), at_skull(side * 40, 5.2, 2.8)], [0.8, 0.8], 3, GREEN_NDARK)
    # The eyeshade: a flat green bill over the brow.
    m += box((0.0, 7.4, hz(4.6)), (11.0, 6.0, 0.9), GREEN_N)
    m += box((0.0, 7.0, hz(4.0)), (11.6, 5.0, 0.6), GREEN_NDARK)
    m += tube([at_skull(-150, 2.0, 2.0), (-8.0, 1.0, hz(7.0))], [0.5, 0.5], 3, LEATHER_NDARK)
    return m


def teller_waistcoat():
    m = Mesh()
    m += torso_band(HIP_Z + 1.4, SHOULDER_Z - 1.6, 1.4, WHITE_N)
    m += torso_band(HIP_Z + 1.8, 47.0, 2.2, GREEN_NDARK)
    for k in range(5):
        m += sphere(front(31.0 + k * 3.4, 3.4, 0.0), (0.9, 0.6, 0.9), 4, 2, GOLD_N)
    m += tube([front(47.0, 3.0, -7.0), front(33.0, 3.4, 0.0), front(47.0, 3.0, 7.0)], [0.4] * 3, 3, GOLD_N)
    m += sphere(front(48.0, 3.0), (2.0, 1.0, 1.2), 5, 3, RED_N)
    m += box(front(48.0, 3.2, 0.0), (1.2, 1.2, 1.2), RED_NDARK)
    m += _belt(LEATHER_NDARK, GOLD_N, HIP_Z + 3.0, 2.0)
    # A pocket watch chain.
    m += tube([front(40.0, 3.6, 5.0), front(36.0, 3.8, 1.0)], [0.4, 0.4], 3, GOLD_N)
    m += skirt(HIP_Z + 3.0, HIP_Z - 2.0, (9.8, 6.9), (10.4, 7.6), GREEN_NDARK, n=9, points=1, seed=19)
    return m


def teller_sleeves():
    m = _sleeves(WHITE_N, WHITE_N, None, WHITE_NDARK, 0.8)
    for z in (-3.5, -4.5):
        m += cuff(z, 5.6, RED_N, 1.0, 0.2)
    m += cuff(-12.0, 5.2, BLACK_LEATHER, 2.4, 0.4)
    return m


def teller_trousers(frame):
    def stripe(s):
        return tube([(s * HIP_X + 5.0, 0.0, KNEE_Z + 8.0), (s * HIP_X + 5.0, 0.0, KNEE_Z - 8.0)], [0.8, 0.8], 3, WHITE_N)
    return _legs(frame, SOOT, SOOT_LIGHT, SOOT, SOOT_LIGHT, SOOT, (8.6, 11.8, 5.8), shin_extra=stripe)


# ------------------------------------------------------------------ the Gambler
def _die(c, size, color=BONE_N, pip=SOOT):
    """A die at c: a cube with a pip on the faces that show."""
    m = box(c, (size, size, size), color)
    m += box((c[0], c[1] + size * 0.52, c[2]), (size * 0.26, 0.3, size * 0.26), pip)
    m += box((c[0], c[1], c[2] + size * 0.52), (size * 0.26, size * 0.26, 0.3), pip)
    return m


def gambler_tophat():
    m = Mesh()
    m += _hat_brim(3.4, 3.4, PLUM_DARK, 1.0)
    rx, ry = H.skull_radius(hz(4.0), 0.4)
    m += column([(hz(4.0), rx, ry, 0, -0.4), (hz(11.5), rx * 1.08, ry * 1.08, 0, -0.4), (hz(12.2), rx * 1.0, ry * 1.0, 0, -0.4)], 12, PLUM)
    m += head_band(4.2, 6.0, 1.0, GOLD_N)
    # A playing card tucked in the band and a gold coin beside it.
    m += box(at_skull(35, 8.0, 1.6), (0.8, 3.6, 5.2), WHITE_N)
    m += box(at_skull(35, 8.4, 2.0), (0.5, 1.2, 1.4), RED_N)
    m += sphere(at_skull(-30, 5.4, 1.6), (1.5, 0.7, 1.5), 6, 2, GOLD_N)
    return m


def gambler_waistcoat():
    m = Mesh()
    m += torso_band(HIP_Z + 1.4, SHOULDER_Z - 1.6, 1.4, GREEN_N)
    m += torso_band(HIP_Z + 1.8, 46.0, 2.2, PLUM)
    m += tube([front(46.0, 3.0, -7.0), front(34.0, 3.4, 0.0), front(46.0, 3.0, 7.0)], [0.5] * 3, 3, GOLD_N)
    for k in range(3):
        m += sphere(front(31.0 + k * 3.6, 3.4, 0.0), (0.9, 0.6, 0.9), 4, 2, GOLD_N)
    # A string of big dice from one shoulder to the other hip.
    for k, (z, x) in enumerate(((47.0, 7.0), (43.0, 3.6), (39.0, 0.2), (35.0, -3.4))):
        m += _die(front(z, 4.4, x), 2.6, BONE_N if k % 2 == 0 else RED_N, SOOT if k % 2 == 0 else WHITE_N)
    m += _belt(LEATHER_NDARK, GOLD_N, HIP_Z + 3.0, 2.0)
    # A fat coin purse on the hip, a coin peeking out.
    m += sphere((-10.5, 3.0, HIP_Z - 2.0), (3.4, 3.0, 3.8), 6, 4, LEATHER_NLIGHT)
    m += tube([(-10.5, 3.0, HIP_Z + 1.2), (-10.5, 3.0, HIP_Z + 2.6)], [1.6, 2.2], 5, LEATHER_N)
    m += sphere((-10.5, 3.4, HIP_Z + 3.2), (1.3, 0.6, 1.3), 6, 2, GOLD_N)
    m += skirt(HIP_Z + 3.0, HIP_Z - 3.0, (9.8, 6.9), (10.8, 8.0), PLUM_DARK, n=9, points=1, seed=23)
    return m


def gambler_gloves():
    m = _sleeves(GREEN_N, GREEN_NDARK, None, None, 0.8)
    m += cuff(-12.5, 5.3, PLUM, 2.6, 0.4)
    m += cuff(-9.4, 5.4, GOLD_N, 0.9, 0.3)
    for x in (-2.0, 1.2):
        m += sphere((x, 4.4, FIST_Z + 0.8), (1.0, 1.0, 1.0), 4, 2, GOLD_N)
    return m


def gambler_hose(frame):
    def diamonds(s):
        mesh = Mesh()
        for k, z in enumerate((KNEE_Z - 3.0, KNEE_Z - 8.0)):
            mesh += box((s * HIP_X, 4.6, z), (2.6, 0.6, 2.6), GOLD_N if (k + (s > 0)) % 2 == 0 else PLUM)
        return mesh
    def per_leg(side):
        a, b = (PLUM, GOLD_NDARK) if side < 0 else (GOLD_NDARK, PLUM)
        thigh = thigh_tube(side, 7.0, 5.6, a)
        shin = shin_tube(side, 5.4, 4.4, b) + diamonds(side)
        foot = boot_mesh(SOOT, (8.6, 12.2, 5.6), toe=GOLD_NDARK)
        return thigh, shin, foot
    return legs_piece(frame, per_leg, H.pelvis(PLUM_DARK, 1.3))


# ------------------------------------------------------------------ the camps' folk by job (helm and chest only)
def cook_toque():
    m = Mesh()
    m += head_band(2.0, 4.4, 1.8, WHITE_N)
    m += column([(hz(4.0), 4.6, 4.2, 0, -0.4), (hz(9.0), 6.4, 5.8, 0, -0.4), (hz(13.0), 5.6, 5.0, 0, -0.4)], 10, WHITE_N)
    m += sphere((0, -0.4, hz(14.0)), (5.6, 5.0, 2.0), 8, 4, WHITE_NDARK)
    return m


def cook_apron():
    m = Mesh()
    m += torso_band(HIP_Z + 1.4, 46.0, 2.1, WHITE_N)
    m += skirt(HIP_Z + 3.0, HIP_Z - 8.0, (9.9, 7.0), (11.2, 8.2), WHITE_N, n=9, points=0, seed=41)
    m += box(front(36.0, 3.0), (7.0, 0.8, 5.0), WHITE_NDARK)
    m += _belt(LEATHER_NDARK, BRASS_N, HIP_Z + 3.0, 2.4)
    m += tube([(9.0, 6.0, HIP_Z + 3.0), (11.0, 6.4, HIP_Z - 8.0)], [0.7, 0.9], 3, IRON_NDARK)
    m += sphere((11.0, 6.4, HIP_Z - 9.0), (2.0, 1.2, 2.0), 5, 3, IRON_N)
    for k in range(3):
        m += sphere(front(40.0 - k * 3.0, 3.2, -3.0 + k * 3.0), (1.0, 0.5, 1.0), 4, 2, RED_N)
    return m


def digger_cap():
    m = Mesh()
    m += helm_shell(1.6, hz(0.6), LEATHER_N, top_extra=0.8)
    m += head_band(1.6, 3.6, 2.0, BRASS_NDARK)
    c = at_skull(0, 5.4, 2.6)
    m += sphere(c, (2.2, 1.6, 2.2), 6, 4, BRASS_N)
    m += glowing(sphere((c[0], c[1] + 1.2, c[2]), (1.2, 0.6, 1.2), 4, 3, GOLD_N))
    return m


def digger_vest():
    m = Mesh()
    m += torso_band(HIP_Z + 1.4, SHOULDER_Z - 2.0, 1.4, LEATHER_N)
    m += tube([front(SHOULDER_Z - 3.0, 1.8, -9.0), front(40.0, 2.4, 0.0), front(HIP_Z + 4.0, 2.0, 9.0)], [1.4] * 3, 4, CANVAS_DARK)
    m += tube([front(SHOULDER_Z - 3.0, 1.8, 9.0), front(40.0, 2.4, 0.0), front(HIP_Z + 4.0, 2.0, -9.0)], [1.4] * 3, 4, CANVAS_DARK)
    m += _belt(LEATHER_NDARK, IRON_N, HIP_Z + 3.0, 2.2)
    m += tube([(-10.0, 5.0, HIP_Z + 2.0), (-10.0, 5.4, HIP_Z - 10.0)], [0.8, 0.8], 3, LEATHER_NLIGHT)
    m += box((-10.0, 5.4, HIP_Z - 11.0), (5.0, 1.6, 2.0), IRON_N)
    return m


def acolyte_hood():
    m = Mesh()
    m += helm_shell(2.4, hz(-2.2), PLUM_DARK, top_extra=2.2)
    m += cone(at_skull(180, 4.0, 2.2), (0, -8.0, hz(8.0)), 2.4, 5, PLUM_DARK)
    m += head_band(4.0, 6.0, 2.6, GOLD_NDARK)
    return m


def acolyte_robe():
    m = Mesh()
    m += torso_band(HIP_Z + 1.4, SHOULDER_Z - 1.6, 1.8, PLUM)
    m += skirt(HIP_Z + 3.0, 6.0, (9.8, 6.9), (12.6, 9.6), PLUM, n=11, points=1, seed=42)
    m += tube([front(SHOULDER_Z - 2.0, 2.0, -6.0), front(36.0, 3.0, 0.0), front(HIP_Z + 2.0, 2.0, 6.0)], [1.0] * 3, 4, GOLD_N)
    m += _belt(GOLD_NDARK, GOLD_N, HIP_Z + 3.0, 2.2)
    m += glowing(sphere(front(42.0, 3.2), (1.4, 0.6, 1.4), 5, 3, GOLD_N))
    return m


# ------------------------------------------------------------------ the war Marshal (Battles, 2026-11-12)
# An old campaigner, bare headed, grey and bearded (Ricardo's pick from the sample sheet, 2026-11-11), in a long
# crimson war coat over mail with a wolf-fur mantle, one dented pauldron, the Kingdom's gold diamond on his chest, a
# baldric with a curled war horn at the hip and a map case on the back, worn grey breeches and tall muddy boots.
def campaign_coat():
    m = Mesh()
    m += torso_band(HIP_Z + 1.4, SHOULDER_Z - 1.6, 1.6, MAIL)
    m += skirt(HIP_Z + 4.0, 8.0, (9.8, 6.9), (12.6, 9.6), RED_NDARK, n=12, points=1, seed=41)
    m += torso_band(HIP_Z + 4.0, SHOULDER_Z - 3.0, 2.2, RED_N)
    # The open front shows the mail; a gold Kingdom diamond on the chest.
    m += box(front(40.0, 2.6), (5.0, 1.0, 18.0), MAIL)
    d = front(43.0, 3.6)
    m += tube([(d[0], d[1], d[2] + 3.4), (d[0] + 2.6, d[1], d[2]), (d[0], d[1], d[2] - 3.4), (d[0] - 2.6, d[1], d[2]),
               (d[0], d[1], d[2] + 3.4)], [0.9] * 5, 3, GOLD_N)
    m += glowing(sphere(d, (1.0, 0.4, 1.0), 4, 2, GOLD_N))
    # A wolf-fur mantle over the shoulders.
    m += torso_band(SHOULDER_Z - 4.0, SHOULDER_Z + 1.8, 3.8, FUR_N)
    m += torso_band(SHOULDER_Z - 1.6, SHOULDER_Z + 2.8, 4.6, FUR_NLIGHT)
    # One old dented pauldron on the left, the right shoulder only fur.
    m += pauldron(-1, IRON_N, 1.4, GOLD_NDARK, layers=3)
    # A baldric from the right shoulder to the left hip, the war horn hanging on it.
    m += tube([front(SHOULDER_Z - 2.0, 2.0, 9.0), front(42.0, 3.0, 0.0), front(HIP_Z + 2.0, 2.4, -9.0)], [1.4] * 3, 4, LEATHER_NDARK)
    m += tube([(-9.0, 7.0, HIP_Z + 6.0), (-15.0, 8.0, HIP_Z - 1.0), (-13.0, 9.0, HIP_Z - 9.0), (-4.0, 9.0, HIP_Z - 12.0)],
              [1.0, 2.2, 3.4, 4.8], 6, BONE_N)
    m += column([(HIP_Z - 14.2, 4.6, 4.6, -3.0, 9.0), (HIP_Z - 10.0, 4.6, 4.6, -3.0, 9.0)], 8, BONE_NDARK)
    for p in ((-14.4, 8.4, HIP_Z - 1.5), (-13.6, 9.0, HIP_Z - 7.5)):
        m += sphere(p, (3.0, 3.0, 1.2), 6, 2, BRASS_N)
    m += _belt(LEATHER_NDARK, GOLD_N, HIP_Z + 3.4, 2.6)
    # A map case slung across the back and a tattered crimson cape.
    m += tube([(7.0, -8.0, 46.0), (-5.0, -8.6, 24.0)], [2.4, 2.4], 6, LEATHER_N)
    m += cape(RED_NDARK, top=SHOULDER_Z, bottom=16.0, spread=1.0, rows=4, cols=6, back=1.2, seed=43)
    return m


def campaign_gauntlets():
    m = _sleeves(RED_N, LEATHER_NDARK, IRON_N, LEATHER_NDARK, 1.1)
    m += column([(-9.0, 5.6, 5.4), (-14.0, 7.0, 6.8)], 7, LEATHER_N)
    return m


def campaign_boots(frame):
    return _legs(frame, IRON_NDARK, LEATHER_N, LEATHER_NDARK, SOOT, IRON_NDARK, (9.2, 12.4, 7.6), bulk=0.6)


# ------------------------------------------------------------------ the Steward (the castle, 2026-11-12)
# Lean and sober: a long slate coat buttoned high, an iron chain of office, a chatelaine of iron keys swinging at the
# right hip and an inkhorn at the left. No gold: the throne room's gold is the family's, not his.
SLATE = "#3e4656"
SLATE_DARK = "#272d3a"
SLATE_LIGHT = "#5a6476"


def steward_coat():
    m = Mesh()
    m += torso_band(HIP_Z + 1.0, SHOULDER_Z - 1.0, 1.4, SLATE)
    m += skirt(HIP_Z + 3.0, 7.0, (9.4, 6.6), (11.2, 8.4), SLATE_DARK, n=10, points=0, seed=51)
    # A standing collar and a row of small iron buttons up the front.
    m += torso_band(SHOULDER_Z - 1.6, SHOULDER_Z + 2.4, 2.0, SLATE_DARK)
    for k in range(7):
        m += sphere(front(HIP_Z + 6.0 + k * 3.2, 2.2), (0.7, 0.5, 0.7), 4, 2, IRON_N)
    # The chain of office: plain iron links over the shoulders, a small square seal on the chest.
    pts = [front(SHOULDER_Z - 1.0, 2.6, -9.0), front(43.0, 3.0, -4.5), front(40.5, 3.2, 0.0),
           front(43.0, 3.0, 4.5), front(SHOULDER_Z - 1.0, 2.6, 9.0)]
    m += tube(pts, [0.8] * 5, 4, IRON_N)
    m += box(front(39.0, 3.6), (3.2, 1.0, 3.2), IRON_NDARK)
    m += _belt(LEATHER_NDARK, IRON_N, HIP_Z + 3.4, 2.2)
    # The chatelaine: a long chain from the belt to the knee, a heavy ring and five keys.
    top = (-10.0, 4.2, HIP_Z + 2.0)
    ring_c = (-11.0, 5.0, HIP_Z - 10.0)
    m += tube([top, (-10.6, 4.8, HIP_Z - 4.0), (ring_c[0], ring_c[1], ring_c[2] + 3.4)], [0.5] * 3, 3, IRON_N)
    m += tube([(ring_c[0] + 3.4 * math.cos(math.radians(a)), ring_c[1], ring_c[2] + 3.4 * math.sin(math.radians(a)))
               for a in range(0, 361, 45)], [0.7] * 9, 3, IRON_NDARK)
    for k, dx in enumerate((-3.0, -1.5, 0.0, 1.5, 3.0)):
        m += _key(ring_c[0] + dx, ring_c[1] + 0.5, ring_c[2] - 2.4, IRON_N if k % 2 else IRON_NDARK, 1.1)
    # An inkhorn and a quill case at the left hip.
    m += cone((10.0, 4.6, HIP_Z + 1.0), (12.0, 5.0, HIP_Z - 6.0), 1.8, 6, BONE_NDARK)
    m += tube([(13.0, 3.8, HIP_Z + 2.0), (13.6, 4.2, HIP_Z - 7.0)], [1.0, 1.0], 5, LEATHER_N)
    return m


def steward_gloves():
    return _sleeves(SLATE, SLATE_DARK, SLATE_LIGHT, LINEN_DARK, 0.75)


def steward_shoes(frame):
    return _legs(frame, SLATE_DARK, "#5c5a60", LEATHER_NDARK, LEATHER_NDARK, SLATE_DARK, (8.0, 11.0, 5.4))


# ------------------------------------------------------------------ the Kingdom's folk at the outposts (2026-11-12)
# The people who came out with the Quartermaster to hold each land's outpost (to-do sweep, "Civilians"): a farrier
# (they wear the courtyard folk's legs, art budget 2026-11-12) who shoes the carts' horses and mends gear, a healer who tends the wounded on a cot, a farmer who feeds the camp.
STRAW = "#d8b45a"
STRAW_DARK = "#a6843a"
SAGE = "#6e8a68"
SAGE_DARK = "#4a6046"


def farmer_hat():
    m = Mesh()
    m += helm_shell(1.4, hz(1.4), STRAW_DARK, top_extra=1.0)
    m += _hat_brim(1.6, 6.4, STRAW, 1.0, 0.0)
    m += head_band(2.6, 4.8, 1.4, RED_NDARK)
    return m


def farmer_smock():
    m = Mesh()
    m += torso_band(HIP_Z + 1.4, SHOULDER_Z - 1.4, 1.6, CANVAS)
    m += skirt(HIP_Z + 3.0, HIP_Z - 7.0, (9.9, 7.0), (11.6, 8.6), CANVAS, n=9, points=1, seed=51)
    # An open collar, a rope belt with a water skin, and a patch on the chest.
    m += box(front(SHOULDER_Z - 3.0, 2.0), (5.0, 0.8, 6.0), LINEN_DARK)
    m += box(front(38.0, 2.6, 4.0), (5.0, 0.8, 5.0), CANVAS_DARK)
    m += torso_band(HIP_Z + 2.0, HIP_Z + 4.4, 2.4, STRAW_DARK)
    m += sphere((-10.0, 5.0, HIP_Z - 2.0), (3.0, 2.4, 4.4), 6, 4, LEATHER_N)
    m += tube([(-10.0, 5.0, HIP_Z + 2.0), (-9.0, 4.0, HIP_Z + 4.0)], [0.8, 0.8], 3, LEATHER_NDARK)
    # Braces over the shoulders.
    for sx in (-5.0, 5.0):
        m += tube([front(HIP_Z + 4.0, 2.6, sx), front(SHOULDER_Z - 1.0, 1.8, sx), (sx, -5.0, SHOULDER_Z - 1.0)], [0.8] * 3, 3, LEATHER_NDARK)
    return m


def farmer_sleeves():
    m = _sleeves(CANVAS, LEATHER_NLIGHT, None, LEATHER_NLIGHT, 0.9, bare_upper=False)
    m += cuff(-8.0, 5.8, CANVAS_DARK, 2.4, 0.8)
    return m



def healer_coif():
    m = Mesh()
    m += helm_shell(1.6, hz(-0.4), WHITE_N, top_extra=1.0)
    m += head_band(1.6, 4.0, 1.8, SAGE_DARK)
    # The coif's tail falls on the back of the neck.
    m += tube([at_skull(180, 2.0, 1.6), (0.0, -9.0, hz(-4.0)), (0.0, -10.0, hz(-9.0))], [2.4, 2.0, 1.0], 4, WHITE_NDARK)
    return m


def healer_robe():
    m = Mesh()
    m += torso_band(HIP_Z + 1.4, SHOULDER_Z - 1.4, 1.8, SAGE)
    m += skirt(HIP_Z + 3.0, 8.0, (9.8, 6.9), (12.4, 9.4), SAGE, n=11, points=1, seed=52)
    # A white apron over the robe and a stole of linen bands.
    m += torso_band(HIP_Z + 1.6, 44.0, 2.4, WHITE_N)
    m += skirt(HIP_Z + 3.2, 14.0, (10.2, 7.2), (11.4, 8.4), WHITE_N, n=9, points=0, seed=53)
    m += _belt(LEATHER_NDARK, BRASS_N, HIP_Z + 3.4, 2.8)
    # Rolls of bandage and a bundle of herbs at the belt, a satchel on the hip with a green leaf on its flap.
    for k in range(3):
        m += column([(HIP_Z - 1.0, 1.8, 1.8, -6.0 + k * 3.6, 8.4), (HIP_Z + 2.0, 1.8, 1.8, -6.0 + k * 3.6, 8.4)], 6, LINEN)
    m += tube([(7.0, 8.0, HIP_Z + 1.0), (8.0, 8.6, HIP_Z - 6.0)], [0.6, 1.8], 4, GREEN_N)
    m += box((12.0, 2.0, HIP_Z - 1.0), (3.6, 9.0, 9.0), LEATHER_N)
    m += box((12.0, 2.2, HIP_Z + 3.0), (4.0, 9.4, 2.6), LEATHER_NDARK)
    m += box((14.0, 2.4, HIP_Z + 0.5), (0.6, 3.0, 3.0), GREEN_N)
    m += tube([(-8.0, -4.0, SHOULDER_Z - 1.0), (0.0, 4.0, 40.0), (12.0, 3.0, HIP_Z + 4.0)], [1.0] * 3, 3, LEATHER_NDARK)
    # A small hood folded down on the back.
    m += sphere((0.0, -7.6, SHOULDER_Z - 2.0), (8.0, 3.6, 4.0), 8, 4, SAGE_DARK)
    return m


def healer_gloves():
    return _sleeves(SAGE, WHITE_N, SAGE_DARK, WHITE_NDARK, 0.8)



def farrier_cap():
    m = Mesh()
    m += helm_shell(1.4, hz(1.0), LEATHER_NDARK, top_extra=0.6)
    m += head_band(1.6, 4.0, 1.8, LEATHER_N)
    m += box(at_skull(0, 4.4, 1.0), (6.0, 2.4, 0.8), LEATHER_NDARK)
    return m


def farrier_vest():
    m = Mesh()
    m += torso_band(HIP_Z + 1.4, SHOULDER_Z - 1.4, 1.2, LINEN_DARK)
    # A short leather apron split for the knees, a horseshoe hung at the belt, nails in a pouch.
    m += torso_band(HIP_Z + 1.5, 44.0, 2.2, LEATHER_NLIGHT)
    m += box(front(45.0, 2.6), (12.0, 1.6, 2.4), LEATHER_N)
    for sx in (-6.0, 6.0):
        m += tube([front(45.0, 2.6, sx), front(SHOULDER_Z + 1.0, 1.0, sx * 1.2), (sx * 1.6, -1.0, SHOULDER_Z + 1.0)], [0.9] * 3, 3, LEATHER_N)
    for sx, seed in ((-5.0, 56), (5.0, 57)):
        m += tatter(sx, 8.4, HIP_Z + 2.0, 8.0, 12.0, LEATHER_NLIGHT, seed=seed, thick=1.0)
    m += _belt(LEATHER_NDARK, IRON_N, HIP_Z + 3.4, 2.6)
    shoe = [(9.0 + 3.0 * math.cos(math.radians(a)), 8.6, HIP_Z - 2.0 + 3.4 * math.sin(math.radians(a))) for a in range(-200, 30, 30)]
    m += tube(shoe, [0.9] * len(shoe), 3, IRON_N)
    m += sphere((-9.0, 7.0, HIP_Z - 0.5), (2.6, 2.0, 3.0), 6, 4, LEATHER_NDARK)
    return m


def farrier_gloves():
    m = _sleeves(LINEN_DARK, LEATHER_NDARK, None, LEATHER_NDARK, 1.2, bare_upper=True)
    m += column([(-8.0, 5.6, 5.4), (-14.0, 6.6, 6.4)], 7, LEATHER_N)
    return m



SETS = {
    "guide": {"helm": ("npc_guide_hat", guide_hat), "chest": ("npc_guide_coat", guide_coat),
              "gloves": ("npc_guide_gloves", guide_gloves), "pants": ("npc_guide_boots", guide_boots)},
    "trainer": {"helm": ("npc_trainer_band", trainer_band), "chest": ("npc_trainer_harness", trainer_harness),
                "gloves": ("npc_trainer_wraps", trainer_wraps), "pants": ("npc_trainer_trousers", trainer_trousers)},
    "smith": {"helm": ("npc_smith_bandana", smith_bandana), "chest": ("npc_smith_apron", smith_apron),
              "gloves": ("npc_smith_gauntlets", smith_gauntlets), "pants": ("npc_smith_trousers", smith_trousers)},
    "keeper": {"helm": ("npc_keeper_cap", keeper_cap), "chest": ("npc_keeper_jerkin", keeper_jerkin),
               "gloves": ("npc_keeper_gloves", keeper_gloves), "pants": ("npc_keeper_hose", keeper_hose)},
    "master": {"helm": ("npc_master_headband", master_headband), "chest": ("npc_master_coat", master_coat),
               "gloves": ("npc_master_bracers", master_bracers), "pants": ("npc_master_trousers", master_trousers)},
    "timekeeper": {"helm": ("npc_timekeeper_hood", timekeeper_hood), "chest": ("npc_timekeeper_robe", timekeeper_robe),
                   "gloves": ("npc_timekeeper_gloves", timekeeper_gloves), "pants": ("npc_timekeeper_hem", timekeeper_hem)},
    "warden": {"helm": ("npc_warden_helm", warden_helm), "chest": ("npc_warden_tabard", warden_tabard),
               "gloves": ("npc_warden_gauntlets", warden_gauntlets), "pants": ("npc_warden_greaves", warden_greaves)},
    "pitboss": {"helm": ("npc_pitboss_circlet", pitboss_circlet), "chest": ("npc_pitboss_pelt", pitboss_pelt),
                "gloves": ("npc_pitboss_bracers", pitboss_bracers), "pants": ("npc_pitboss_kilt", pitboss_kilt)},
    "marshal": {"helm": ("npc_marshal_tricorn", marshal_tricorn), "chest": ("npc_marshal_coat", marshal_coat),
                "gloves": ("npc_marshal_cuffs", marshal_cuffs), "pants": ("npc_marshal_breeches", marshal_breeches)},
    "herald": {"helm": ("npc_herald_cap", herald_cap), "chest": ("npc_herald_tabard", herald_tabard),
               "gloves": ("npc_herald_gloves", herald_gloves), "pants": ("npc_herald_hose", herald_hose)},
    "peddler": {"helm": ("npc_peddler_scarf", peddler_scarf), "chest": ("npc_peddler_apron", peddler_apron),
                "gloves": ("npc_peddler_mitts", peddler_mitts), "pants": ("npc_peddler_skirt", peddler_skirt)},
    "cook": {"helm": ("npc_cook_toque", cook_toque), "chest": ("npc_cook_apron", cook_apron)},
    "digger": {"helm": ("npc_digger_cap", digger_cap), "chest": ("npc_digger_vest", digger_vest)},
    "acolyte": {"helm": ("npc_acolyte_hood", acolyte_hood), "chest": ("npc_acolyte_robe", acolyte_robe)},
    "teller": {"helm": ("npc_teller_visor", teller_visor), "chest": ("npc_teller_waistcoat", teller_waistcoat),
               "gloves": ("npc_teller_sleeves", teller_sleeves), "pants": ("npc_teller_trousers", teller_trousers)},
    "campaign": {"chest": ("npc_campaign_coat", campaign_coat),
                 "gloves": ("npc_campaign_gauntlets", campaign_gauntlets), "pants": ("npc_campaign_boots", campaign_boots)},
    "steward": {"chest": ("npc_steward_coat", steward_coat), "gloves": ("npc_steward_gloves", steward_gloves),
                "pants": ("npc_steward_shoes", steward_shoes)},
    "gambler": {"helm": ("npc_gambler_tophat", gambler_tophat), "chest": ("npc_gambler_waistcoat", gambler_waistcoat),
                "gloves": ("npc_gambler_gloves", gambler_gloves), "pants": ("npc_gambler_hose", gambler_hose)},
    "farmer": {"helm": ("npc_farmer_hat", farmer_hat), "chest": ("npc_farmer_smock", farmer_smock),
               "gloves": ("npc_farmer_sleeves", farmer_sleeves)},
    "healer": {"helm": ("npc_healer_coif", healer_coif), "chest": ("npc_healer_robe", healer_robe),
               "gloves": ("npc_healer_gloves", healer_gloves)},
    "farrier": {"helm": ("npc_farrier_cap", farrier_cap), "chest": ("npc_farrier_vest", farrier_vest),
                "gloves": ("npc_farrier_gloves", farrier_gloves)},
}

# Helms that cover the hair (the others sit on top of it).
HIDE_HAIR = ["npc_smith_bandana", "npc_keeper_cap", "npc_timekeeper_hood", "npc_warden_helm", "npc_herald_cap",
             "npc_peddler_scarf", "npc_marshal_tricorn", "npc_acolyte_hood", "npc_digger_cap", "npc_cook_toque",
             "npc_healer_coif", "npc_farrier_cap"]
