"""The tools the Kingdom's NPCs hold (art pass 2026-11-08, Ricardo: "give them their own tools instead of just reusing
the normal assets"): each named NPC carries a tool made for its job, drawn like the other held weapons (grip at the top,
modeled along -z). They play the moves of the weapon family they are held like (data/npc_gear/tools/, written by
tools/gen_npc_gear.py). weapons.py merges WEAPONS from here.

  smith_hammer      the Celestial Blacksmith: a squat sooty forge hammer with a cross peen and a leather loop
  guide_lantern     the Helper: a walking staff with a hooked top and a lit lantern
  trainer_sword     the Trainer: a wooden practice sword, wrapped grip, a leather pad on the tip
  keeper_pike       the Armory keeper: an iron-shod pike with a rack tag and a red pennant
  master_blade      the Weapon Master: a long straight training blade on a wrapped hilt, a tassel
  timekeeper_staff  the Timeline Manager: a staff topped with a clock-face ring, an hourglass and a floating bead
  warden_halberd    the Gatekeeper: a gate-warden's halberd, a portcullis banner and a great key
  pitboss_cleaver   the Arena Master: a notched bone-and-iron cleaver with a skull pommel
  marshal_rapier    the Pit Marshal: a slim rapier with a gold basket hilt
  herald_horn       the Herald: a long brass horn with a banner
  peddler_lantern   the Quartermaster: a hooked pole with a lantern and a cup
  steward_ledger    the Steward: a thick ledger bound in dark leather with iron corners and a strap, held by its spine
  gambler_cup       the Gambler: a leather dice cup with brass bands, two dice jumping out of it
  farmer_pitchfork  an outpost's farmer: a three-tined pitchfork with a wisp of straw
  healer_censer     an outpost's healer: a little brass censer of smoking herbs on a chain
  farrier_hammer    an outpost's farrier: a short shoeing hammer
"""
from goblin_boss_weapons import *  # noqa: F401,F403 (the shapes and the colors)
from goblin_boss_weapons import glowing

SOOT = "#2c2628"
BRASS_T = "#c8923a"
BRASS_TD = "#8a6020"
RED_T = "#a8302a"
BLUE_T = "#243a66"
FLAME_T = "#ffb04a"
GLASS_T = "#9fe0e8"
BONE_T = "#e6dcc0"
PALE_WOOD = "#c9a56a"
GREEN_T = "#4e8a3e"


def smith_hammer():
    L = 70
    m = shaft(1, -L + 14, 3.0, WOOD, r1=3.4)
    m += bands([-6, -9, -46], 3.8, STRAP, 2.2)
    m += box((0, 0, -L + 9), (30.0, 12.0, 14.0), SOOT)
    m += box((-13, 0, -L + 9), (6.0, 12.4, 15.0), STEEL_DARK)
    m += cone((15.0, 0, -L + 9), (26.0, 0, -L + 9), 4.6, 4, STEEL_MID)
    m += tube([(0, 3.4, -4), (6, 3.4, -10), (0, 3.4, -16)], [0.9] * 3, 4, LEATHER)
    return m


def guide_lantern():
    L = 96
    m = shaft(1, -L, 2.2, WOOD_LIGHT, r1=2.6)
    m += bands([-8, -12, -48], 3.0, LEATHER, 2.2)
    m += tube([(0, 0, -L + 14), (5, 0, -L + 6), (10, 0, -L + 6), (11, 0, -L + 16)], [2.0] * 4, 5, IRON)
    lc = (10.0, 0, -L + 28)
    m += box((lc[0], 0, lc[2]), (9.0, 9.0, 12.0), BRASS_TD)
    m += glowing(box((lc[0], 0, lc[2]), (6.4, 6.4, 9.0), FLAME_T))
    m += cone((lc[0], 0, lc[2] + 6.0), (lc[0], 0, lc[2] + 12.0), 5.0, 5, BRASS_TD)
    m += sphere((lc[0], 0, lc[2] + 13.0), 1.6, 4, 3, BRASS_T)
    return m


def trainer_sword():
    m = shaft(1, -14, 2.2, LEATHER, r1=2.4)
    m += bands([-4, -8, -12], 2.9, STRAP, 1.6)
    m += box((0, 0, -16), (18.0, 4.0, 3.2), WOOD_DARK)
    m += blade([(-3.4, -17), (3.4, -17), (3.8, -62), (0, -66), (-3.8, -62)], 3.4, PALE_WOOD, inset=0.25)
    m += box((0, 0, -62), (8.0, 4.4, 5.0), LEATHER)
    return m


def keeper_pike():
    L = 110
    m = shaft(1, -L + 18, 2.4, WOOD_DARK, r1=2.6)
    m += bands([-6, -10], 3.2, STRAP, 2.0)
    m += tube([(0, 0, -L + 24), (0, 0, -L + 6)], [3.0, 3.0], 5, IRON)
    m += cone((0, 0, -L + 8), (0, 0, -L - 2), 3.2, 4, STEEL)
    m += cone((0, 0, -L + 24), (0, 0, -L + 36), 3.2, 4, STEEL_DARK)
    m += tube([(0, 2.4, -26), (8, 3.0, -30), (14, 3.4, -36), (8, 3.0, -42), (0, 2.4, -44)], [1.4, 3.0, 3.0, 3.0, 1.0], 3, RED_T)
    m += box((0, 3.0, -52), (3.0, 1.0, 5.0), BRASS_T)
    return m


def master_blade():
    m = shaft(1, -20, 2.4, LEATHER, r1=2.6)
    m += bands([-5, -9, -13, -17], 3.0, STRAP, 1.6)
    m += box((0, 0, -22), (24.0, 4.4, 4.0), IRON)
    m += sphere((0, 0, 4), 3.0, 5, 3, GOLD)
    m += blade([(-4.0, -24), (4.0, -24), (4.4, -100), (0, -110), (-4.4, -100)], 3.2, STEEL, inset=0.5)
    m += tube([(0, 3.2, 3), (4, 4.0, -4), (3, 4.0, -12)], [0.8] * 3, 3, RED_T)
    return m


def timekeeper_staff():
    L = 100
    m = shaft(1, -L, 2.4, WOOD_DARK, r1=2.8)
    m += bands([-8, -12, -40, -44], 3.2, BRASS_TD, 2.0)
    wc = (0, 0, -L + 16)
    ring = [(wc[0] + 13.0 * math.cos(math.radians(a)), wc[1], wc[2] + 13.0 * math.sin(math.radians(a))) for a in range(0, 361, 30)]
    m += tube(ring, [2.4] * len(ring), 5, BRASS_T)
    m += glowing(column([(wc[2] - 10.0, 10.0, 0.8, wc[0], wc[1]), (wc[2] + 10.0, 10.0, 0.8, wc[0], wc[1])], 12, GLASS_T))
    m += tube([(wc[0], 0, wc[2]), (wc[0], 0, wc[2] + 8.0)], [0.9, 0.9], 3, SOOT)
    m += tube([(wc[0], 0, wc[2]), (wc[0] + 6.0, 0, wc[2] - 3.0)], [0.9, 0.9], 3, SOOT)
    for a in range(0, 360, 90):
        r = math.radians(a)
        m += box((wc[0] + 14.5 * math.cos(r), 0, wc[2] + 14.5 * math.sin(r)), (4.0, 3.0, 4.0), BRASS_T)
    m += glowing(sphere((0, 0, -L + 40), 2.4, 5, 3, GLASS_T))
    return m


def warden_halberd():
    L = 112
    m = shaft(1, -L + 22, 2.6, WOOD_DARK, r1=2.8)
    m += bands([-7, -11, -50], 3.4, IRON, 2.2)
    m += blade([(0, -L + 22), (14, -L + 22), (18, -L + 40), (4, -L + 48), (0, -L + 4)], 3.4, STEEL, inset=0.5)
    m += cone((0, 0, -L + 4), (0, 0, -L - 6), 3.0, 4, STEEL)
    m += tube([(0, 2.6, -30), (9, 3.2, -34), (16, 3.6, -44), (9, 3.2, -54), (0, 2.6, -56)], [1.4, 3.4, 3.4, 3.4, 1.0], 3, BLUE_T)
    for x in (4.0, 9.0, 13.0):
        m += box((x, 3.8, -44), (0.9, 0.8, 14.0), GOLD)
    m += tube([(-3, 3.4, -62), (-3, 3.4, -78)], [1.0, 1.0], 4, BRASS_T)
    m += box((-5, 3.4, -78), (5.0, 1.2, 1.6), BRASS_T)
    m += sphere((-3, 3.4, -61), (3.0, 1.2, 3.0), 6, 3, BRASS_T)
    return m


def pitboss_cleaver():
    m = shaft(1, -22, 2.8, LEATHER, r1=3.0)
    m += bands([-5, -9, -13, -17], 3.4, STRAP, 1.6)
    m += sphere((0, 0, 4), (3.6, 3.0, 3.6), 5, 3, BONE_T)
    m += box((0, 0, -24), (14.0, 5.0, 3.4), IRON)
    pts = [(-4, -24), (22, -30), (27, -48), (23, -62), (26, -76), (12, -86), (-4, -78)]
    m += blade(pts, 4.4, STEEL_MID, inset=0.6)
    for z in (-42, -56, -70):
        m += cone((26.0, 0, z), (31.0, 0, z - 3.0), 1.6, 3, BONE_T)
    m += sphere((-2, 3.4, -50), (2.6, 1.2, 3.0), 5, 3, RED_T)
    return m


def marshal_rapier():
    m = shaft(1, -12, 1.8, LEATHER, r1=2.0)
    m += sphere((0, 0, 3), 2.0, 5, 3, GOLD)
    m += bands([-3, -6, -9], 2.4, GOLD_DARK, 1.2)
    # A basket hilt: a ring either side of the blade and a cross guard.
    m += tube([(-9, 0, -14), (-6, 0, -20), (6, 0, -20), (9, 0, -14)], [1.0] * 4, 4, GOLD)
    m += tube([(0, 7, -14), (0, 6, -20), (0, -6, -20), (0, -7, -14)], [1.0] * 4, 4, GOLD)
    m += box((0, 0, -21), (18.0, 3.0, 1.6), GOLD)
    m += blade([(-1.4, -22), (1.4, -22), (0.8, -96), (0, -100), (-0.8, -96)], 1.8, STEEL, inset=0.3)
    return m


def herald_horn():
    m = shaft(1, -10, 1.8, BRASS_T, r1=2.0)
    m += tube([(0, 0, -10), (3, 0, -22), (14, 0, -34), (24, 0, -34), (30, 0, -26)], [1.6, 1.8, 2.4, 2.6, 2.6], 6, BRASS_T)
    m += tube([(30, 0, -26), (34, 0, -18), (40, 0, -16)], [2.6, 5.0, 8.0], 8, BRASS_T)
    m += tube([(40, 0, -16), (41, 0, -15.6)], [8.0, 7.0], 8, BRASS_TD)
    m += tube([(1, 0, -14), (-6, 0, -26), (-9, 0, -46)], [0.8, 0.8, 0.8], 3, RED_T)
    m += tube([(-9, 0, -34), (-18, 1, -36), (-18, 1, -52), (-9, 0, -50)], [3.0, 5.0, 5.0, 3.0], 3, BLUE_T)
    return m


def peddler_lantern():
    L = 62
    m = shaft(1, -L, 2.0, WOOD_LIGHT, r1=2.4)
    m += bands([-6, -10], 2.8, LEATHER, 2.0)
    m += tube([(0, 0, -L + 8), (6, 0, -L + 2), (12, 0, -L + 2)], [1.8] * 3, 5, IRON)
    m += box((12.0, 0, -L + 12), (7.0, 7.0, 9.0), BRASS_TD)
    m += glowing(box((12.0, 0, -L + 12), (4.6, 4.6, 6.4), FLAME_T))
    m += column([(-L + 14, 5.0, 5.0, -8.0, 0), (-L + 8, 3.6, 3.6, -8.0, 0)], 7, IRON)
    return m


def gambler_cup():
    # Held like a wand: a short handle, the cup at its end with its mouth away from the hand.
    m = shaft(1, -12, 2.0, WOOD, r1=2.2)
    m += column([(-10, 4.4, 4.4, 0, 0), (-13, 6.0, 6.0, 0, 0), (-28, 7.6, 7.6, 0, 0)], 8, LEATHER)
    m += bands([-14, -27], 7.4, BRASS_T, 1.6)
    m += box((2.6, 0, -33), (5.0, 5.0, 5.0), BONE_T)
    m += box((2.6, 2.7, -33), (1.3, 0.3, 1.3), SOOT)
    m += box((-3.4, 1.0, -38), (4.4, 4.4, 4.4), RED_T)
    m += box((-3.4, 3.3, -38), (1.1, 0.3, 1.1), BONE_T)
    return m


def campaign_baton():
    # The war Marshal's baton: a short dark wood rod with gold caps and a red cord, held like a wand.
    m = shaft(1, -34, 1.8, WOOD_DARK, r1=2.0)
    m += column([(-2, 2.6, 2.6, 0, 0), (2, 2.6, 2.6, 0, 0)], 7, BRASS_T)
    m += column([(-32, 2.6, 2.6, 0, 0), (-37, 2.2, 2.2, 0, 0)], 7, BRASS_T)
    m += sphere((0, 0, -38.5), 2.2, 5, 3, BRASS_T)
    m += tube([(0, 2.0, 0), (3, 3.0, -6), (2, 3.0, -12)], [0.6] * 3, 3, RED_T)
    return m


def steward_ledger():
    # Held like a wand by its spine: the book hangs from the hand, its cover to the camera.
    m = shaft(1, -6, 1.6, LEATHER, r1=1.8)
    m += box((0, 0, -20), (14.0, 3.6, 22.0), "#3a2420")
    m += box((0, 0.4, -20), (13.0, 3.4, 20.6), BONE_T)
    m += box((0, 1.9, -20), (14.4, 0.6, 22.4), "#3a2420")
    for x in (-6.4, 6.4):
        for z in (-9.6, -30.4):
            m += box((x, 2.0, z), (1.8, 1.2, 1.8), STEEL_DARK)
    m += box((0, 2.3, -20), (1.6, 0.8, 22.8), LEATHER)
    return m


def farmer_pitchfork():
    L = 104
    m = shaft(1, -L + 16, 2.2, WOOD_LIGHT, r1=2.4)
    m += bands([-6, -10], 2.8, STRAP, 1.6)
    m += box((0, 0, -L + 16), (16.0, 3.0, 3.0), IRON)
    for x in (-7.0, 0.0, 7.0):
        m += tube([(x, 0, -L + 16), (x, 0, -L - 4)], [1.1, 0.5], 4, STEEL)
    m += tube([(0, 2.4, -L + 30), (5, 3.0, -L + 26), (9, 3.4, -L + 30)], [0.6, 2.4, 0.4], 3, PALE_WOOD)
    return m


def healer_censer():
    m = shaft(1, -14, 1.4, WOOD_DARK, r1=1.6)
    m += tube([(0, 0, -14), (0, 0, -30)], [0.5, 0.5], 3, BRASS_TD)
    c = (0, 0, -36)
    m += sphere(c, (5.6, 5.6, 4.4), 8, 4, BRASS_T)
    m += column([(c[2] + 1.0, 5.8, 5.8, 0, 0), (c[2] + 2.4, 5.0, 5.0, 0, 0)], 8, BRASS_TD)
    m += glowing(sphere((c[0], c[1] + 1.0, c[2] + 2.0), (2.6, 1.6, 1.4), 5, 3, FLAME_T))
    m += tube([(0, 0, c[2] - 4.0), (2.0, 0, c[2] - 10.0), (-1.0, 0, c[2] - 15.0)], [1.0, 0.8, 0.3], 3, GREEN_T)
    return m


def farrier_hammer():
    L = 46
    m = shaft(1, -L + 8, 2.0, WOOD, r1=2.4)
    m += bands([-4, -8], 2.8, STRAP, 1.6)
    m += box((0, 0, -L + 6), (18.0, 7.0, 8.0), IRON)
    m += box((-9, 0, -L + 6), (3.0, 7.4, 9.0), STEEL_DARK)
    m += cone((9.0, 0, -L + 6), (15.0, 0, -L + 6), 3.0, 4, STEEL_MID)
    return m


WEAPONS = {
    "campaign_baton": (campaign_baton, (24, 50), False),
    "smith_hammer": (smith_hammer, (36, 80), False),
    "guide_lantern": (guide_lantern, (34, 110), False),
    "trainer_sword": (trainer_sword, (26, 76), False),
    "keeper_pike": (keeper_pike, (30, 124), False),
    "master_blade": (master_blade, (32, 118), False),
    "timekeeper_staff": (timekeeper_staff, (34, 112), False),
    "warden_halberd": (warden_halberd, (40, 126), False),
    "pitboss_cleaver": (pitboss_cleaver, (48, 100), False),
    "marshal_rapier": (marshal_rapier, (30, 108), False),
    "herald_horn": (herald_horn, (50, 62), False),
    "peddler_lantern": (peddler_lantern, (30, 74), False),
    "gambler_cup": (gambler_cup, (26, 50), False),
    "steward_ledger": (steward_ledger, (30, 50), False),


    "farmer_pitchfork": (farmer_pitchfork, (30, 116), False),
    "healer_censer": (healer_censer, (26, 58), False),
    "farrier_hammer": (farrier_hammer, (28, 56), False),
}
