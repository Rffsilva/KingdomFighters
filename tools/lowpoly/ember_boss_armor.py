"""The armor of the Ember Marches' four field bosses and their god (docs/design/ember-marches.md): five sets of four
pieces on the humans' sprite contract, each with a shape of its own. armor.py merges SETS from here.

  cinderwick_*  Cinderwick the Contractor: a tall black clerk's hat with a red band and a paper badge, a long black
                frock coat with ledger-red lapels and brass quill buttons, ink-stained cuffs, striped trousers
  brimstone_*   Lady Brimstone: a crown of black glass spikes round a glowing gem, a molten flared gown with thorned
                pauldrons, long gloves, a skirt whose hem is lava
  magistrate_*  The Ashen Magistrate: a high wig of grey curls crowned in green flame, a judge's black robe with a
                white jabot and green piping, wide cuffs, robe skirts
  axel_*        Forgeborn Axel: a smith's helm with a blue-hot visor slit, a heavy leather and steel apron over a
                blue-furnace chest, anvil pauldrons, tong gauntlets, slag boots
  zul_*         Zul'Vahar, the Ember Crown: a tall crown of black glass spikes ringed in floating flame, a long
                cracked-glass robe with ember seams, huge shards for shoulders, clawed gauntlets, an ember hem
"""
import math

from more_boss_armor import *  # noqa: F401,F403 (the helpers, the shapes and the colors)

BLK = "#121014"
GLASS = "#1d1a24"
GLASS_MID = "#34303f"
GLASS_LIGHT = "#5a5470"
LEDGER = "#a32a2a"
LEDGER_DARK = "#6a1a1c"
PAPER = "#e9dfc2"
PAPER_DARK = "#bfb18c"
QUILL = "#c8982e"
RED_FLAME = "#ff4a30"
LAVA = "#ff7a22"
LAVA_DARK = "#c4441a"
LAVA_LIGHT = "#ffc060"
GREEN_FLAME = "#6fe052"
GREEN_FLAME_LIGHT = "#c4ffa8"
GREY_CURL = "#bdbab2"
GREY_CURL_DARK = "#8a877f"
ROBE = "#1c1a1e"
ROBE_MID = "#2e2b32"
BLUE_HOT = "#5ab4ff"
BLUE_HOT_LIGHT = "#bfe4ff"
APRON = "#4a3a30"
APRON_DARK = "#2e231d"
FORGE_STEEL = "#4a5262"
FORGE_STEEL_LIGHT = "#7a8498"
SLAG = "#3a2c2a"
EMBER_GOLD = "#ffb030"


def _flame(base, h, r, color, light):
    """A tongue of flame: a glowing cone with a lighter core."""
    m = Mesh()
    m += glowing(cone(base, (base[0], base[1], base[2] + h), r, 5, color))
    m += glowing(cone((base[0], base[1], base[2] + 0.3), (base[0], base[1], base[2] + h * 0.6), r * 0.5, 4, light))
    return m


# =====================================================================
# Cinderwick the Contractor
# =====================================================================

def cinderwick_hat():
    """A tall, narrow black hat with a wide brim, a red ledger band, a paper badge and a brass quill."""
    m = Mesh()
    m += head_band(3.0, 5.2, 1.4, BLK)
    m += tube([at_skull(0, 0.0, 4.0), at_skull(0, 0.0, 18.0)], [7.4, 4.4], 8, BLK)
    m += head_band(5.0, 8.6, 2.0, LEDGER)
    m += box(at_skull(0, 9.6, 3.4), (4.6, 0.9, 3.6), PAPER)
    m += box(at_skull(0, 9.9, 3.4), (3.0, 0.5, 0.6), BLK)
    for side in (-1, 1):
        b = at_skull(side * 70, 6.8, 7.0)
        m += tube([b, (b[0] + side * 2.5, b[1] - 1.0, b[2] + 8.0), (b[0] + side * 4.5, b[1] - 3.0, b[2] + 14.0)],
                  [0.7, 0.6, 0.0], 4, QUILL if side > 0 else PAPER)
    m += glowing(sphere(at_skull(0, 0, 18.0), (1.6, 1.6, 1.6), 5, 3, RED_FLAME))
    return m


def cinderwick_coat():
    """A long black frock coat, ledger-red lapels and cuffs, brass quill buttons, a cravat of paper."""
    m = Mesh()
    m += torso(BLK, pad=1.5)
    m += column([(HIP_Z + 2, 10.5, 8.2, 0, 1.0), (HIP_Z - 8, 12.0, 9.5, 0, 1.2)], 9, BLK)
    for side in (-1, 1):
        m += slab([(side * 1.0, 50.0), (side * 7.0, 44.0), (side * 6.0, 30.0), (side * 1.0, 33.0)], 1.0, LEDGER_DARK,
                  axis="y", center=(0, front(40.0, 2.4)[1] + 0.4, 0))
    for z in (46.0, 41.0, 36.0, 31.0):
        m += sphere(front(z, 2.8), (0.9, 0.5, 0.9), 4, 2, QUILL)
    m += box(front(51.0, 2.0), (4.0, 1.6, 4.0), PAPER)
    for side in (-1, 1):
        m += pauldron(side, BLK, 1.3, LEDGER_DARK, layers=2)
    m += cape(BLK, top=SHOULDER_Z - 2.0, bottom=10.0, spread=0.9, rows=6, cols=7, back=1.2, seed=11)
    m += tube([front(24.0, 3.4, 8.0), front(19.0, 3.8, 9.0), front(15.0, 3.4, 8.4)], [0.8] * 3, 4, QUILL)
    return m


def cinderwick_cuffs():
    m = arm_sleeve(BLK, (5.6, 4.8))
    m += cuff(-4.0, 5.6, LEDGER, 2.2, 0.5)
    m += forearm(BLK, (4.8, 4.2), z=(-9.6, -17.0))
    m += cuff(-12.0, 4.6, PAPER, 1.4, 0.4)
    m += fist(BLK, 0.2)
    m += tube([(-3.0, 4.4, FIST_Z + 0.4), (0.0, 7.0, FIST_Z + 1.0), (3.0, 4.4, FIST_Z + 0.4)], [0.5] * 3, 3, LEDGER)
    return m


def cinderwick_trousers(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 6.2, 5.0, BLK)
        shin = shin_tube(side, 5.0, 4.0, GLASS_MID)
        foot = boot_mesh(BLK, (8.0, 11.4, 5.8), toe=LEDGER_DARK)
        return thigh, shin, foot
    hips = H.pelvis(BLK, 1.2)
    for dx in (-8.0, -3.0, 3.0, 8.0):
        hips += tatter(dx, 8.2, HIP_Z + 1.0, 17.0, 5.0, BLK, seed=int(abs(dx)) + 2)
    return legs_piece(frame, per_leg, hips)


# =====================================================================
# Lady Brimstone
# =====================================================================

def brimstone_crown():
    """A band of black glass with seven tall spikes round a molten gem, lava running down the brow."""
    m = Mesh()
    m += head_band(5.0, 7.4, 2.0, GLASS)
    n = 7
    for k in range(n):
        a = -90 + k * (180.0 / (n - 1))
        b = at_skull(a, 7.4, 2.0)
        tall = 15.0 if k in (2, 3, 4) else 9.0
        m += cone(b, (b[0] * 1.02, b[1] - 0.6, b[2] + tall), 2.2, 5, GLASS_LIGHT if k == 3 else GLASS)
        m += glowing(sphere((b[0] * 1.02, b[1] - 0.6, b[2] + tall), (0.9, 0.9, 0.9), 4, 2, LAVA))
    m += glowing(sphere(at_skull(0, 9.4, 4.4), (2.8, 1.2, 3.4), 6, 4, LAVA))
    m += glowing(sphere(at_skull(0, 9.8, 4.4), (1.5, 0.8, 2.0), 5, 3, LAVA_LIGHT))
    for side in (-1, 1):
        b = at_skull(side * 40, 9.2, 4.0)
        m += glowing(tube([b, (b[0], b[1] + 0.4, b[2] - 5.0), (b[0], b[1] + 0.2, b[2] - 11.0)], [0.7, 0.6, 0.2], 4, LAVA_DARK))
    return m


def brimstone_gown():
    """A fitted molten bodice, a high collar of glass shards, thorned pauldrons and a train of cooling lava."""
    m = Mesh()
    m += torso(LAVA_DARK, pad=1.4)
    for k in range(4):
        m += torso_band(HIP_Z + 3.0 + k * 3.6, HIP_Z + 4.6 + k * 3.6, 1.9, GLASS if k % 2 else LAVA)
    m += glowing(slab([(-3.0, 38.0), (0, 47.0), (3.0, 38.0), (0, 32.0)], 1.0, LAVA_LIGHT, axis="y",
                      center=(0, front(40.0, 2.6)[1] + 0.8, 0)))
    for side in (-1, 1):
        x = side * (SHOULDER_X + 1.5)
        m += sphere((x, 0.4, SHOULDER_Z + 2.0), (6.4, 5.8, 4.2), 6, 3, GLASS_MID)
        for dx, ln in ((0.0, 13.0), (side * 3.4, 9.5), (-side * 2.8, 8.0)):
            m += cone((x + dx, 0.4, SHOULDER_Z + 4.0), (x + dx + side * 2.0, 0.4, SHOULDER_Z + 4.0 + ln), 2.0, 4, GLASS)
    for k in range(7):
        a = -70 + k * 23.0
        sa, ca = math.sin(math.radians(a)), math.cos(math.radians(a))
        m += cone((sa * 6.5, -ca * 4.0, SHOULDER_Z + 3.0), (sa * 9.0, -ca * 5.5, SHOULDER_Z + 12.0), 1.2, 4, GLASS)
    m += cape(LAVA_DARK, top=SHOULDER_Z - 1.0, bottom=6.0, spread=1.3, rows=7, cols=8, back=1.2, seed=33)
    m += glowing(cape(LAVA, top=SHOULDER_Z - 8.0, bottom=8.0, spread=0.8, rows=4, cols=5, back=1.0, seed=8).move(0, -1.2, 0))
    return m


def brimstone_gloves():
    m = arm_sleeve(LAVA_DARK, (5.6, 4.8))
    m += cuff(-4.0, 6.0, GLASS, 2.0, 0.5)
    m += forearm(GLASS_MID, (4.8, 4.2), z=(-9.6, -17.2))
    m += glowing(cuff(-13.0, 4.8, LAVA, 0.8, 0.3))
    m += fist(GLASS, 0.4)
    for x in (-2.6, -0.8, 0.8, 2.6):
        m += cone((x, 4.4, FIST_Z - 0.4), (x, 9.0, FIST_Z - 2.0), 0.9, 3, GLASS_LIGHT)
    return m


def brimstone_skirt(frame):
    """A wide flared skirt of molten layers hemmed in a ring of lava, her feet hidden."""
    def per_leg(side):
        thigh = thigh_tube(side, 7.0, 6.0, LAVA_DARK)
        shin = shin_tube(side, 5.2, 4.4, LAVA_DARK)
        return thigh, shin, boot_mesh(GLASS, (8.0, 11.0, 5.6), toe=GLASS_LIGHT)
    hips = H.pelvis(LAVA_DARK, 1.4)
    hips += ragged_skirt(HIP_Z + 3.0, KNEE_Z - 6.0, (13.6, 10.2), (20.0, 16.0), LAVA_DARK, n=12, depth=6.0, seed=3, rows=3)
    hips += glowing(ragged_skirt(HIP_Z + 1.0, KNEE_Z - 10.0, (14.0, 10.6), (19.0, 16.4), LAVA, n=10, depth=4.0, seed=9,
                                 cy=-1.6, rows=2))
    return legs_piece(frame, per_leg, hips)


# =====================================================================
# The Ashen Magistrate
# =====================================================================

def magistrate_wig():
    """A tall judge's wig of grey curls in rows, crowned with a ragged green flame."""
    m = Mesh()
    m += head_band(2.0, 6.0, 2.6, GREY_CURL_DARK)
    for row, (z, rad, cnt) in enumerate(((4.0, 7.6, 9), (8.0, 7.2, 8), (12.0, 6.2, 7), (16.0, 4.6, 5))):
        for k in range(cnt):
            a = 360.0 * k / cnt + row * 17.0
            p = at_skull(a, rad, z)
            m += sphere(p, (2.4, 2.4, 2.2), 5, 3, GREY_CURL if (k + row) % 2 else GREY_CURL_DARK)
    for side in (-1, 1):
        for j in range(3):
            p = at_skull(side * 96, 5.6, -1.0 - j * 3.2)
            m += sphere(p, (2.3, 2.3, 2.3), 5, 3, GREY_CURL)
    for dx, h in ((-2.4, 8.0), (0.0, 12.0), (2.4, 8.0)):
        b = at_skull(0, 1.0 + dx, 20.0)
        m += _flame(b, h, 2.4, GREEN_FLAME, GREEN_FLAME_LIGHT)
    return m


def magistrate_robe():
    """A judge's black robe, a white jabot at the throat, green piping down the front, a heavy hooded mantle."""
    m = Mesh()
    m += torso(ROBE, pad=1.5)
    m += column([(HIP_Z + 2, 11.0, 8.6, 0, 1.0), (HIP_Z - 10, 13.0, 10.4, 0, 1.2)], 9, ROBE)
    for side in (-1, 1):
        m += tube([front(52.0, 1.6, side * 1.0), front(40.0, 2.4, side * 2.5), front(22.0, 3.0, side * 3.0)], [0.9] * 3, 4,
                  GREEN_FLAME)
    for k in range(4):
        m += box(front(50.0 - k * 2.2, 2.2), (6.0 - k * 0.6, 1.4, 2.2), PAPER if k % 2 else GREY_CURL)
    for side in (-1, 1):
        m += pauldron(side, ROBE_MID, 1.4, ROBE, layers=2)
    m += cape(ROBE_MID, top=SHOULDER_Z - 1.0, bottom=6.0, spread=1.0, rows=7, cols=8, back=1.2, seed=17)
    m += glowing(box(front(30.0, 3.6), (10.0, 1.4, 1.6), GREEN_FLAME))
    return m


def magistrate_cuffs():
    m = arm_sleeve(ROBE_MID, (6.2, 5.4))
    m += cuff(-4.0, 6.4, GREEN_FLAME, 0.8, 0.3)
    m += forearm(ROBE, (5.8, 5.0), z=(-9.0, -17.0))
    m += cuff(-17.0, 6.0, PAPER, 2.6, 0.6)
    m += fist(GREY_CURL_DARK, 0.4)
    return m


def magistrate_hem(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 6.6, 5.4, ROBE)
        shin = shin_tube(side, 5.4, 4.4, ROBE_MID)
        return thigh, shin, boot_mesh(BLK, (8.4, 11.6, 6.0), toe=GREY_CURL_DARK)
    hips = H.pelvis(ROBE, 1.3)
    hips += ragged_skirt(HIP_Z + 3.0, KNEE_Z - 8.0, (13.0, 10.0), (17.0, 14.0), ROBE, n=12, depth=3.0, seed=4, rows=3)
    return legs_piece(frame, per_leg, hips)


# =====================================================================
# Forgeborn Axel
# =====================================================================

def axel_helm():
    """A smith's helm of dark steel with a blue-hot visor slit, a smoke-stack crest and a cooling rim."""
    m = Mesh()
    m += head_band(-6.0, 9.6, 2.6, FORGE_STEEL)
    m += head_band(-0.5, 1.6, 3.2, APRON_DARK)
    m += glowing(box(at_skull(0, 3.6, 3.2), (10.0, 1.2, 1.4), BLUE_HOT))
    m += box(at_skull(0, 0.0, 9.0), (3.0, 12.0, 4.0), FORGE_STEEL_LIGHT)
    for side in (-1, 1):
        b = at_skull(side * 70, 7.4, 7.0)
        m += tube([b, (b[0] + side * 1.0, b[1] - 2.0, b[2] + 6.0)], [2.0, 1.4], 5, FORGE_STEEL_LIGHT)
    m += glowing(tube([at_skull(0, -3.0, 10.0), at_skull(0, -3.0, 18.0)], [1.4, 0.8], 5, BLUE_HOT))
    return m


def axel_apron():
    """A heavy leather apron over a barrel chest, steel plates riveted on, a furnace window glowing blue in the belly
    and anvil-shaped pauldrons."""
    m = Mesh()
    m += torso(FORGE_STEEL, pad=1.7)
    m += box(front(34.0, 1.0), (19.0, 3.0, 26.0), APRON, top_scale=(0.9, 0.7))
    m += box(front(46.0, 1.2), (21.0, 2.6, 7.0), FORGE_STEEL_LIGHT, top_scale=(0.9, 0.8))
    m += glowing(box(front(36.0, 2.6), (7.0, 1.2, 8.0), BLUE_HOT))
    m += glowing(box(front(36.0, 3.0), (3.6, 0.8, 4.4), BLUE_HOT_LIGHT))
    m += torso_band(HIP_Z + 1.0, HIP_Z + 3.6, 2.6, APRON_DARK)
    for k in range(4):
        m += sphere(front(40.0 + (k // 2) * 6.0, 3.2, -7.0 + (k % 2) * 14.0), (0.8, 0.6, 0.8), 4, 2, FORGE_STEEL_LIGHT)
    for side in (-1, 1):
        x = side * (SHOULDER_X + 2.0)
        m += box((x, 0.4, SHOULDER_Z + 2.0), (13.0, 8.0, 5.0), FORGE_STEEL, top_scale=(0.7, 0.9))
        m += box((x + side * 1.0, 0.4, SHOULDER_Z + 6.0), (8.0, 6.0, 4.0), FORGE_STEEL_LIGHT, top_scale=(0.6, 0.8))
        m += cone((x + side * 6.0, 0.4, SHOULDER_Z + 3.0), (x + side * 13.0, 0.4, SHOULDER_Z + 2.0), 2.4, 4, FORGE_STEEL)
    m += tube([front(25.0, 3.2, -8.0), front(21.0, 3.8, 0.0), front(25.0, 3.2, 8.0)], [1.0] * 3, 4, FORGE_STEEL_LIGHT)
    return m


def axel_gauntlets():
    m = arm_sleeve(APRON, (6.6, 5.8))
    m += cuff(-4.0, 6.8, FORGE_STEEL, 2.6, 0.7)
    m += forearm(FORGE_STEEL, (6.0, 5.4), z=(-9.6, -17.4))
    m += glowing(cuff(-12.0, 5.8, BLUE_HOT, 0.8, 0.3))
    m += fist(FORGE_STEEL_LIGHT, 1.4)
    for x in (-3.0, 3.0):
        m += box((x, 3.0, FIST_Z + 2.0), (1.6, 8.0, 1.6), FORGE_STEEL_LIGHT)
    return m


def axel_boots(frame):
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 7.2, 5.9, APRON_DARK)
        shin = shin_tube(side, 6.2, 5.0, FORGE_STEEL) + sphere((x, 3.4, KNEE_Z + 0.5), (5.0, 3.2, 4.0), 6, 3, FORGE_STEEL_LIGHT)
        foot = boot_mesh(SLAG, (9.4, 13.0, 7.0), toe=FORGE_STEEL)
        foot += glowing(box((0, 4.0, 0.5), (6.0, 0.8, 1.0), BLUE_HOT))
        return thigh, shin, foot
    hips = H.pelvis(APRON_DARK, 1.5)
    for side in (-1, 0, 1):
        hips += box((side * 7.8, 6.6 if side == 0 else 4.7, HIP_Z - 1.5), (7.6, 2.2, 8.4), APRON).rot("x", 8, about=(0, 4, HIP_Z + 2))
    return legs_piece(frame, per_leg, hips)


# =====================================================================
# Zul'Vahar, the Ember Crown
# =====================================================================

def zul_crown():
    """A tall crown of nine black glass spikes round a ring of floating ember flame, a molten seam down the brow."""
    m = Mesh()
    m += head_band(4.0, 7.4, 2.4, GLASS)
    m += head_band(7.0, 8.6, 3.0, GLASS_LIGHT)
    n = 9
    for k in range(n):
        a = 360.0 * k / n
        b = at_skull(a, 8.0, 2.4)
        tall = 24.0 if k == 0 else (17.0 if k in (1, 8) else 11.0)
        m += cone(b, (b[0] * 1.15, b[1] * 1.15, b[2] + tall), 2.4, 5, GLASS_MID if k % 2 else GLASS)
        m += glowing(sphere((b[0] * 1.15, b[1] * 1.15, b[2] + tall), (1.0, 1.0, 1.0), 4, 2, LAVA))
    for k in range(6):
        a = 360.0 * k / 6
        p = at_skull(a, 6.0, 22.0)
        m += _flame(p, 7.0 + (k % 2) * 3.0, 1.8, RED_FLAME, LAVA_LIGHT)
    m += glowing(tube([at_skull(0, 8.6, 2.0), at_skull(0, 9.0, 6.0), at_skull(0, 8.6, 10.0)], [1.1, 0.9, 0.3], 4, LAVA))
    return m


def zul_robe():
    """A long robe of cracked black glass with ember seams, enormous shards for shoulders, a molten sigil on the chest."""
    m = Mesh()
    m += torso(GLASS, pad=1.6)
    m += column([(HIP_Z + 2, 11.0, 8.8, 0, 1.0), (HIP_Z - 10, 14.0, 11.0, 0, 1.2)], 9, GLASS_MID)
    for k, z in enumerate((48.0, 41.0, 34.0, 27.0)):
        m += glowing(slab([(-7.0 + k, z), (-1.0, z + 3.0), (6.0 - k, z), (0, z - 4.0)], 0.8, LAVA_DARK if k % 2 else LAVA, axis="y",
                          center=(0, front(40.0, 2.7)[1] + 0.5, 0)))
    m += glowing(slab([(-3.0, 40.0), (0, 48.0), (3.0, 40.0), (0, 33.0)], 1.0, LAVA_LIGHT, axis="y",
                      center=(0, front(40.0, 2.7)[1] + 1.0, 0)))
    for side in (-1, 1):
        x = side * (SHOULDER_X + 2.0)
        m += sphere((x, 0.4, SHOULDER_Z + 2.0), (6.8, 6.2, 4.6), 6, 3, GLASS_MID)
        for dx, ln, tilt in ((0.0, 20.0, 0.5), (side * 4.0, 15.0, 1.4), (-side * 3.0, 12.0, -0.4)):
            base = (x + dx, 0.4, SHOULDER_Z + 4.0)
            m += cone(base, (base[0] + side * (3.0 + tilt * 4.0), 0.4, base[2] + ln), 3.0, 4, GLASS if dx == 0 else GLASS_LIGHT)
            m += glowing(cone((base[0], base[1] + 0.6, base[2] + 2), (base[0] + side * 1.5, base[1] + 0.6, base[2] + ln * 0.6),
                              0.8, 3, LAVA))
    m += cape(GLASS, top=SHOULDER_Z - 1.0, bottom=2.0, spread=1.3, rows=8, cols=9, back=1.4, seed=29)
    m += glowing(cape(LAVA_DARK, top=SHOULDER_Z - 8.0, bottom=8.0, spread=0.6, rows=5, cols=5, back=1.0, seed=5).move(0, -1.4, 0))
    # The five clauses (art review 2026-11-11, second pass after Ricardo's "ok, not as fire"): two great horns
    # rise from his back, and between them his contract hangs in the air, five burning tablets of black glass in
    # an arc over his head, the fifth and largest at the top. His fight is five clauses; now his outline is too.
    for side in (-1, 1):
        base = (side * 6.0, -9.0, SHOULDER_Z - 8.0)
        mid = (side * 40.0, -11.0, SHOULDER_Z + 10.0)
        tip = (side * 50.0, -9.0, SHOULDER_Z + 40.0)
        m += tube([base, mid, tip], [5.0, 3.8, 0.3], 5, GLASS_LIGHT)
        m += glowing(tube([mid, tip], [0.9, 0.5], 3, LAVA).move(0, 1.6, 0))
    cz = SHOULDER_Z + 10.0
    pts = []
    for k in range(5):
        a = math.radians(-64.0 + k * 32.0)
        rad = 50.0 + (7.0 if k == 2 else 0.0)
        big = 1.45 if k == 2 else 1.0
        cx, cy, zz = rad * math.sin(a), -12.0, cz + rad * math.cos(a)
        pts.append((cx, cy - 0.6, zz))
        w, h = 7.0 * big, 11.2 * big
        m += slab([(-w, 0), (0, h), (w, 0), (0, -h)], 1.6, GLASS_MID, axis="y", center=(cx, cy, zz))
        m += glowing(slab([(-w * 0.62, 0), (0, h * 0.66), (w * 0.62, 0), (0, -h * 0.66)], 0.8, LAVA if k != 2 else LAVA_LIGHT, axis="y",
                          center=(cx, cy + 1.3, zz)))
        m += glowing(slab([(-w * 0.2, 0), (0, h * 0.3), (w * 0.2, 0), (0, -h * 0.3)], 0.6, LAVA_LIGHT if k != 2 else "#fff2c8", axis="y",
                          center=(cx, cy + 1.9, zz)))
    m += glowing(tube(pts, [0.7] * 5, 3, LAVA_DARK))
    return m


def zul_claws():
    m = arm_sleeve(GLASS_MID, (6.2, 5.4))
    m += cuff(-4.0, 6.6, GLASS_LIGHT, 2.4, 0.6)
    m += forearm(GLASS, (5.6, 4.8), z=(-9.6, -17.2))
    m += glowing(cuff(-13.0, 5.0, LAVA, 0.8, 0.3))
    m += fist(GLASS, 0.6)
    for x in (-2.8, -0.9, 0.9, 2.8):
        m += cone((x, 4.4, FIST_Z - 0.4), (x, 11.0, FIST_Z - 2.6), 1.0, 3, GLASS_LIGHT)
    return m


def zul_hem(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 7.0, 5.8, GLASS)
        shin = shin_tube(side, 5.8, 4.6, GLASS_MID)
        foot = boot_mesh(GLASS, (8.6, 12.0, 6.2), toe=LAVA_DARK)
        foot += glowing(cone((0, 8.0, -1.0), (0, 12.6, -0.4), 1.6, 4, LAVA))
        return thigh, shin, foot
    hips = H.pelvis(GLASS, 1.4)
    hips += ragged_skirt(HIP_Z + 3.0, KNEE_Z - 8.0, (13.4, 10.2), (19.0, 15.4), GLASS, n=12, depth=5.0, seed=6, rows=3)
    hips += glowing(ragged_skirt(HIP_Z + 1.0, KNEE_Z - 10.0, (13.8, 10.6), (18.0, 15.8), LAVA_DARK, n=10, depth=2.4, seed=12,
                                 cy=-1.6, rows=2))
    return legs_piece(frame, per_leg, hips)


SETS = {
    "cinderwick": {"helm": ("cinderwick_hat", cinderwick_hat), "chest": ("cinderwick_coat", cinderwick_coat),
                   "gloves": ("cinderwick_cuffs", cinderwick_cuffs), "pants": ("cinderwick_trousers", cinderwick_trousers)},
    "brimstone": {"helm": ("brimstone_crown", brimstone_crown), "chest": ("brimstone_gown", brimstone_gown),
                  "gloves": ("brimstone_gloves", brimstone_gloves), "pants": ("brimstone_skirt", brimstone_skirt)},
    "magistrate": {"helm": ("magistrate_wig", magistrate_wig), "chest": ("magistrate_robe", magistrate_robe),
                   "gloves": ("magistrate_cuffs", magistrate_cuffs), "pants": ("magistrate_hem", magistrate_hem)},
    "axel": {"helm": ("axel_helm", axel_helm), "chest": ("axel_apron", axel_apron),
             "gloves": ("axel_gauntlets", axel_gauntlets), "pants": ("axel_boots", axel_boots)},
    "zul": {"helm": ("zul_crown", zul_crown), "chest": ("zul_robe", zul_robe),
            "gloves": ("zul_claws", zul_claws), "pants": ("zul_hem", zul_hem)},
}

DYES = {}
HIDE_HAIR = []
