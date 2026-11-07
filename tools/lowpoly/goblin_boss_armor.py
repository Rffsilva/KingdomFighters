"""The armor of the Scrapmoor's four field bosses (art pass 2026-11-07, Ricardo "all bosses should be unique"): until now
Snaggle, Fenwick, Gutrot and Mazka wore the Grunt's rag vest, wraps and trousers under a helm borrowed from another boss.
Four sets of four pieces on the humans' sprite contract, drawn on the goblin body and bigger for a boss:

  snaggle_*   Snaggle the Pit Queen: a mud iron ring with a boar's tusks and a gold nose-ring chain, a boar-hide
              mantle with a necklace of tusks and gold rings, pink piglet-hide wraps with gold bangles, a mud-caked skirt
  fenwick_*   Old Fenwick Trapwright: a leather cap with two brass goggles pushed up, a vest bristling with tool pockets
              and springs, brass-clamped gloves, patched overalls with a hanging wrench
  gutrot_*    Gutrot the Cart Baron: a bucket helm with a cart wheel for a crest, a plank breastplate with an ox yoke over
              the shoulders, iron-banded fists, chaps hung with wheel chains
  mazka_*     Mazka Flamecaller: a headdress of black feathers and three tall candles alight, an ash-grey robe with ember
              sigils and bead strings, soot gloves with ember rings, a scorched hem

armor.py merges SETS and HIDE_HAIR from here.
"""
import math

from late_boss_armor import *  # noqa: F401,F403 (the helpers, shapes, colors and the human's measures)
from late_boss_armor import at_skull, bone_horn, glowing, head_band, tatter

MUD = "#5b4430"
MUD_DARK = "#3a2a1c"
MUD_IRON = "#6b6558"
TUSK = "#efe3c2"
GOLD = "#d9a935"
GOLD_DARK = "#8f6c1c"
BOAR = "#4a3426"
BOAR_LIGHT = "#6d4e38"
PIGLET = "#e3a09a"
PIGLET_DARK = "#b87a74"

LEATHER = "#7a5232"
LEATHER_DARK = "#4a3020"
BRASS = "#c8923a"
BRASS_DARK = "#8a6020"
GLASS = "#9fe0e8"
STEEL = "#8a8e96"
STEEL_DARK = "#555a62"

PLANK = "#8a6a44"
PLANK_DARK = "#5a4228"
CHAIN = "#7a7e84"
OXHIDE = "#3a2a24"

ASH = "#8c8884"
ASH_DARK = "#5a5652"
SOOT_BLACK = "#1e1a1c"
FEATHER_BLACK = "#2a2630"
FEATHER_SHEEN = "#463e5a"
WAX = "#e8dcc0"
FLAME = "#ff8a2a"
FLAME_LIGHT = "#ffd070"
EMBER_RED = "#c8321e"


# ---------------------------------------------------------------- Snaggle
def snaggle_crown():
    m = Mesh()
    m += head_band(4.4, 7.4, 2.2, MUD_IRON)
    m += head_band(4.0, 5.0, 2.6, MUD_DARK)
    for side in (-1, 1):
        b = at_skull(side * 52, 3.6, 2.2)
        m += bone_horn(b, (b[0] + side * 7.0, b[1] + 5.0, b[2] + 6.0), 2.6, TUSK, bend=(side * 1.5, 3.0, 4.0))
    for k in range(5):
        b = at_skull(-60 + k * 30, 7.4, 2.0)
        m += cone(b, (b[0], b[1], b[2] + 5.0 + (k % 2) * 3.0), 1.5, 4, MUD_IRON if k % 2 else GOLD)
    m += tube([at_skull(-30, 3.0, 2.6), at_skull(0, 1.0, 3.8), at_skull(30, 3.0, 2.6)], [0.5] * 3, 3, GOLD)
    m += sphere(at_skull(0, 0.4, 4.0), (1.6, 0.9, 1.6), 5, 3, GOLD)
    m += sphere(at_skull(40, 6.0, 2.4), (2.0, 1.4, 1.2), 5, 3, MUD)
    return m


def snaggle_mantle():
    m = Mesh()
    m += torso_band(HIP_Z + 1.2, HIP_Z + 4.6, 2.0, MUD_DARK)
    m += torso_band(36.0, SHOULDER_Z - 2.0, 1.4, BOAR)
    m += pauldron(-1, BOAR_LIGHT, 1.6, BOAR, layers=3)
    m += pauldron(1, BOAR_LIGHT, 1.6, BOAR, layers=3)
    for k in range(7):
        a = -60 + k * 20
        x, y, _ = torso_ring(SHOULDER_Z - 4.0, 2.4, a)
        m += sphere((x, y, SHOULDER_Z - 4.0), (1.5, 1.0, 1.5), 4, 2, TUSK)
        if k % 2 == 0:
            m += sphere((x, y + 0.6, SHOULDER_Z - 7.0), (0.9, 0.5, 0.9), 4, 2, GOLD)
    m += box(front(32.0, 3.0), (7.0, 1.2, 4.0), GOLD)
    m += sphere(front(32.0, 3.6), (2.0, 0.8, 1.6), 5, 3, GOLD_DARK)
    m += cape(BOAR_LIGHT, top=SHOULDER_Z, bottom=24.0, spread=0.9, rows=5, cols=7, back=1.0, seed=2)
    return m


def snaggle_wraps():
    m = arm_sleeve(PIGLET, (6.0, 5.4))
    m += forearm(PIGLET_DARK, (5.4, 5.0))
    for z in (-6.0, -12.0):
        m += cuff(z, 6.0, GOLD, 1.0, 0.4)
    m += cuff(-15.0, 5.4, MUD, 1.6, 0.4)
    m += fist(PIGLET_DARK, 0.8)
    return m


def snaggle_skirt(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 6.8, 5.6, PIGLET_DARK)
        shin = shin_tube(side, 5.4, 4.4, MUD) + shin_tube(side, 5.6, 5.6, GOLD, z0=ANKLE_Z + 9.0, z1=ANKLE_Z + 7.6)
        foot = boot_mesh(MUD_DARK, (8.6, 11.6, 6.0), toe=TUSK)
        return thigh, shin, foot
    hips = H.pelvis(MUD_DARK, 1.2)
    hips += tatter(0, 8.6, HIP_Z - 1.0, 17.0, 9.0, BOAR_LIGHT, seed=3, thick=1.0)
    hips += tatter(-8.0, -7.0, HIP_Z + 1.0, 14.0, 7.0, MUD, seed=4, thick=0.9)
    hips += tatter(8.0, -7.0, HIP_Z + 1.0, 14.0, 7.0, MUD, seed=5, thick=0.9)
    return legs_piece(frame, per_leg, hips)


# ---------------------------------------------------------------- Fenwick
def fenwick_goggles():
    m = Mesh()
    m += helm_shell(1.6, hz(0.6), LEATHER)
    m += head_band(4.2, 6.6, 2.0, LEATHER_DARK)
    for side in (-1, 1):
        c = at_skull(side * 22, 5.4, 3.6)
        m += sphere(c, (3.4, 1.6, 3.4), 7, 4, BRASS)
        m += sphere((c[0], c[1] + 1.0, c[2]), (2.4, 0.8, 2.4), 6, 3, GLASS)
        m += sphere((c[0], c[1] + 1.4, c[2] + 0.4), (0.9, 0.4, 0.9), 4, 2, "#ffffff")
    m += tube([at_skull(-40, 5.4, 3.0), at_skull(0, 5.6, 3.8), at_skull(40, 5.4, 3.0)], [0.6] * 3, 3, BRASS_DARK)
    m += tube([at_skull(180, 4.0, 2.0), (0, -12.0, hz(2.0)), (2, -15.0, hz(-2.0))], [1.2, 1.0, 0.5], 3, LEATHER_DARK)
    m += cone(at_skull(0, 8.4, 1.2), (0, 2.0, hz(15.0)), 0.8, 3, STEEL)
    m += sphere(at_skull(0, 8.4, 1.2), (1.4, 1.4, 1.0), 4, 3, BRASS)
    return m


def fenwick_vest():
    m = Mesh()
    m += torso_band(HIP_Z + 1.2, HIP_Z + 4.6, 2.0, LEATHER_DARK)
    m += torso_band(34.0, SHOULDER_Z - 3.0, 1.2, LEATHER)
    for side in (-1, 1):
        m += pauldron(side, LEATHER_DARK, 0.9, BRASS, layers=1)
    for x, z in ((-5.5, 46.0), (5.5, 46.0), (-5.5, 38.0), (5.5, 38.0)):
        m += box(front(z, 1.8, x), (5.0, 1.4, 5.0), LEATHER_DARK)
        m += box(front(z + 1.6, 2.6, x), (5.0, 0.8, 1.0), BRASS)
    m += tube([front(52, 1.4, 6.0), front(40, 2.4, 0.0), front(30, 1.8, -6.0)], [0.8] * 3, 3, STEEL)
    for k in range(5):
        m += sphere(front(51 - k * 4.5, 2.6, 3.0 - k), (0.9, 0.9, 0.9), 4, 2, STEEL_DARK)
    m += cone(front(36.0, 3.0, 7.0), (7.0, front(36.0, 3.0)[1] + 4.0, 31.0), 1.0, 3, STEEL)
    m += skirt(HIP_Z + 3.0, HIP_Z - 3.5, (9.8, 6.9), (10.6, 7.8), LEATHER, n=9, points=1, seed=4)
    return m


def fenwick_gloves():
    m = arm_sleeve(LEATHER, (5.8, 5.2))
    m += forearm(LEATHER_DARK, (5.2, 4.8))
    for z in (-10.0, -14.0):
        m += cuff(z, 5.4, BRASS, 1.8, 0.5)
    m += fist(LEATHER_DARK, 0.8)
    for x in (-2.4, 0.0, 2.4):
        m += sphere((x, 4.6, FIST_Z + 0.6), (1.0, 1.0, 1.0), 4, 2, BRASS)
    return m


def fenwick_overalls(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 7.0, 5.6, LEATHER)
        shin = shin_tube(side, 5.4, 4.4, LEATHER_DARK)
        shin += box((side * HIP_X, 4.6, KNEE_Z - 3.0), (5.0, 1.2, 5.0), BRASS_DARK)
        foot = boot_mesh(LEATHER_DARK, (8.6, 11.6, 6.2), toe=BRASS_DARK)
        return thigh, shin, foot
    hips = H.pelvis(LEATHER, 1.4)
    hips += box((9.5, 3.0, HIP_Z - 4.0), (1.6, 1.6, 12.0), STEEL)
    hips += box((9.5, 3.0, HIP_Z - 11.0), (4.2, 1.8, 3.4), STEEL)
    hips += tatter(0, 8.4, HIP_Z - 1.0, 14.0, 9.0, LEATHER_DARK, seed=6, thick=1.0)
    return legs_piece(frame, per_leg, hips)


# ---------------------------------------------------------------- Gutrot
def gutrot_helmet():
    m = Mesh()
    m += helm_shell(2.2, hz(-0.6), CHAIN, top_extra=1.0)
    m += head_band(4.6, 7.0, 2.6, STEEL_DARK)
    m += box(at_skull(0, 7.6, 2.6), (3.0, 1.6, 6.5), PLANK)
    for side in (-1, 1):
        m += box(at_skull(side * 62, 3.0, 2.6), (1.6, 6.0, 7.0), STEEL_DARK)
    # A cart wheel standing on the crown: a rim, a hub and spokes.
    wc = (0, -1.0, hz(15.0))
    m += tube([(wc[0] + 8.0 * math.cos(math.radians(a)), wc[1], wc[2] + 8.0 * math.sin(math.radians(a))) for a in range(0, 361, 45)],
              [1.4] * 9, 4, PLANK_DARK)
    for a in (0, 45, 90, 135):
        r = math.radians(a)
        m += tube([(wc[0] - 7.0 * math.cos(r), wc[1], wc[2] - 7.0 * math.sin(r)),
                   (wc[0] + 7.0 * math.cos(r), wc[1], wc[2] + 7.0 * math.sin(r))], [0.8, 0.8], 3, PLANK)
    m += sphere(wc, (2.0, 2.0, 2.0), 5, 3, STEEL)
    m += cone(at_skull(0, 8.0, 2.0), (wc[0], wc[1], wc[2] - 8.0), 1.4, 3, PLANK_DARK)
    return m


def gutrot_planks():
    m = Mesh()
    m += torso_band(HIP_Z + 1.2, HIP_Z + 5.0, 2.4, OXHIDE)
    for k in range(4):
        m += box(front(36.0 + k * 4.6, 2.2), (14.0 - k * 0.6, 1.8, 3.8), PLANK if k % 2 else PLANK_DARK)
        for s in (-5.5, 5.5):
            m += sphere(front(36.0 + k * 4.6, 3.4, s), (0.8, 0.5, 0.8), 4, 2, STEEL)
    # An ox yoke over the shoulders, a chain at each end.
    m += tube([(-17.0, 0.0, SHOULDER_Z + 3.0), (-8.0, -0.4, SHOULDER_Z + 4.4), (8.0, -0.4, SHOULDER_Z + 4.4),
               (17.0, 0.0, SHOULDER_Z + 3.0)], [2.2] * 4, 5, PLANK_DARK)
    for sx in (-16.0, 16.0):
        m += tube([(sx, 0.0, SHOULDER_Z + 2.0), (sx * 1.02, 2.0, SHOULDER_Z - 6.0), (sx * 0.9, 4.0, 38.0)],
                  [0.8, 0.8, 0.8], 3, CHAIN)
    m += pauldron(-1, STEEL_DARK, 1.2, PLANK_DARK, layers=2)
    m += pauldron(1, STEEL_DARK, 1.2, PLANK_DARK, layers=2)
    m += skirt(HIP_Z + 3.0, HIP_Z - 4.0, (9.8, 6.9), (11.0, 8.0), OXHIDE, n=9, points=1, seed=7)
    return m


def gutrot_fists():
    m = arm_sleeve(OXHIDE, (6.2, 5.6))
    m += forearm(PLANK_DARK, (5.8, 5.4))
    for z in (-8.0, -12.0, -16.0):
        m += cuff(z, 6.0, STEEL_DARK, 1.2, 0.4)
    m += fist(STEEL_DARK, 1.6)
    for x in (-2.8, -0.9, 0.9, 2.8):
        m += sphere((x, 5.0, FIST_Z + 0.6), (1.2, 1.2, 1.2), 4, 2, STEEL)
    return m


def gutrot_chaps(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 7.0, 5.8, OXHIDE)
        shin = shin_tube(side, 5.6, 4.6, PLANK_DARK)
        shin += box((side * HIP_X, 4.8, KNEE_Z - 5.0), (6.0, 1.6, 9.0), STEEL_DARK)
        foot = boot_mesh(OXHIDE, (9.0, 12.0, 6.4), toe=STEEL_DARK)
        return thigh, shin, foot
    hips = H.pelvis(OXHIDE, 1.6)
    for dx in (-6.0, 0.0, 6.0):
        hips += tube([(dx, 8.4, HIP_Z - 1.0), (dx + 0.6, 9.0, HIP_Z - 8.0), (dx, 9.2, HIP_Z - 14.0)], [0.8] * 3, 3, CHAIN)
        hips += sphere((dx, 9.4, HIP_Z - 14.4), (1.6, 0.8, 1.6), 4, 3, STEEL)
    return legs_piece(frame, per_leg, hips)


# ---------------------------------------------------------------- Mazka
def mazka_headdress():
    m = Mesh()
    m += head_band(4.2, 7.0, 2.0, ASH_DARK)
    for k in range(9):
        a = -80 + k * 20
        b = at_skull(a, 6.6, 2.0)
        ln = 9.0 + 3.0 * (4 - abs(k - 4)) * 0.8
        m += cone(b, (b[0] * 1.3, b[1] * 1.3 - 1.0, b[2] + ln), 1.5, 4, FEATHER_BLACK if k % 2 else FEATHER_SHEEN)
    for dx, h in ((-5.0, 9.0), (0.0, 12.0), (5.0, 9.0)):
        base = at_skull(0, 9.0, 2.2)
        p = (base[0] + dx, base[1] - 1.0, base[2] + 2.0)
        m += tube([p, (p[0], p[1], p[2] + h)], [1.5, 1.5], 5, WAX)
        m += glowing(cone((p[0], p[1], p[2] + h), (p[0], p[1], p[2] + h + 4.4), 1.3, 4, FLAME))
        m += sphere((p[0], p[1], p[2] + h + 1.6), (0.8, 0.8, 1.2), 4, 3, FLAME_LIGHT)
    m += tube([at_skull(-40, 3.0, 2.4), at_skull(0, 1.0, 3.6), at_skull(40, 3.0, 2.4)], [0.5] * 3, 3, EMBER_RED)
    return m


def mazka_robe():
    m = Mesh()
    m += torso_band(HIP_Z + 1.0, HIP_Z + 4.4, 2.2, SOOT_BLACK)
    m += torso_band(HIP_Z + 4.4, SHOULDER_Z - 2.0, 1.4, ASH)
    for side in (-1, 1):
        m += pauldron(side, FEATHER_BLACK, 1.5, ASH_DARK, layers=2)
        for k in range(3):
            x = side * (SHOULDER_X + 2.0 + k * 1.5)
            m += cone((x, 0.4, SHOULDER_Z + 1.0), (x * 1.1, 0.4, SHOULDER_Z + 8.0 - k), 1.4, 4, FEATHER_BLACK)
    # Ember sigils on the chest and bead strings.
    for z, w in ((44.0, 7.0), (38.0, 5.0)):
        m += glowing(box(front(z, 2.2), (w, 0.8, 1.0), EMBER_RED))
    m += glowing(sphere(front(41.0, 2.6), (1.4, 0.6, 2.4), 5, 3, FLAME))
    m += tube([front(52, 1.6, -7.0), front(36, 2.4, 0.0), front(52, 1.6, 7.0)], [0.6] * 3, 3, WAX)
    for z in (46.0, 40.0, 36.0):
        m += sphere(front(z, 3.0, 0.0), (0.9, 0.9, 0.9), 4, 2, EMBER_RED)
    m += skirt(HIP_Z + 3.0, HIP_Z - 9.0, (9.8, 6.9), (11.8, 9.0), ASH, n=10, points=1, seed=9)
    m += cape(FEATHER_BLACK, top=SHOULDER_Z, bottom=18.0, spread=1.0, rows=5, cols=7, back=1.0, seed=8)
    return m


def mazka_gloves():
    m = arm_sleeve(ASH, (6.0, 5.4))
    m += forearm(SOOT_BLACK, (5.4, 5.0))
    for z in (-8.0, -13.0):
        m += cuff(z, 5.8, ASH_DARK, 1.6, 0.6)
    m += fist(SOOT_BLACK, 0.8)
    for x in (-2.4, 0.0, 2.4):
        m += glowing(sphere((x, 4.8, FIST_Z + 0.6), (1.0, 1.0, 1.0), 4, 2, EMBER_RED))
    return m


def mazka_hem(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 6.8, 5.6, ASH_DARK)
        shin = shin_tube(side, 5.4, 4.4, SOOT_BLACK)
        foot = boot_mesh(SOOT_BLACK, (8.6, 11.6, 6.0), toe=ASH_DARK)
        return thigh, shin, foot
    hips = H.pelvis(SOOT_BLACK, 1.2)
    hips += tatter(0, 8.6, HIP_Z - 1.0, 18.0, 10.0, ASH, seed=11, thick=1.0)
    hips += tatter(-7.0, -7.0, HIP_Z + 1.0, 16.0, 7.0, ASH_DARK, seed=12, thick=0.9)
    hips += tatter(7.0, -7.0, HIP_Z + 1.0, 16.0, 7.0, ASH_DARK, seed=13, thick=0.9)
    hips += glowing(tatter(0, 8.8, HIP_Z - 14.0, 4.0, 10.0, EMBER_RED, seed=14, thick=0.5))
    return legs_piece(frame, per_leg, hips)


SETS = {
    "snaggle": {"helm": ("snaggle_crown", snaggle_crown), "chest": ("snaggle_mantle", snaggle_mantle),
                "gloves": ("snaggle_wraps", snaggle_wraps), "pants": ("snaggle_skirt", snaggle_skirt)},
    "fenwick": {"helm": ("fenwick_goggles", fenwick_goggles), "chest": ("fenwick_vest", fenwick_vest),
                "gloves": ("fenwick_gloves", fenwick_gloves), "pants": ("fenwick_overalls", fenwick_overalls)},
    "gutrot": {"helm": ("gutrot_helmet", gutrot_helmet), "chest": ("gutrot_planks", gutrot_planks),
               "gloves": ("gutrot_fists", gutrot_fists), "pants": ("gutrot_chaps", gutrot_chaps)},
    "mazka": {"helm": ("mazka_headdress", mazka_headdress), "chest": ("mazka_robe", mazka_robe),
              "gloves": ("mazka_gloves", mazka_gloves), "pants": ("mazka_hem", mazka_hem)},
}

# Helms that cover the hair.
HIDE_HAIR = ["snaggle_crown", "fenwick_goggles", "gutrot_helmet", "mazka_headdress"]
