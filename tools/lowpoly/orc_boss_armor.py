"""The orcs' field bosses and their god (docs/design/orc-lands.md; models of their own, 2026-11-07): five sets of four
pieces on the humans' sprite contract, drawn on the orc's body and bigger for a boss, plus the helms of the god's
formations. Each reads at a glance from its silhouette, not only its color.

  brakka_*    Brakka Skullbanner, the one-eyed standard bearer: a ram-skull helm and an eye patch, a dead tribe's
              red banner tabard, skulls on a bandolier, one big skull pauldron
  urzha_*     Urzha Warchanter, the drum shaman: a fan of feathers and hanging bone rattles, a fur mantle, a
              painted drum-hide breastplate, a drum at her hip, fringed hide skirts
  gorrek_*    Gorrek Cleaver-Twin and gorrek_twin_* his brother: the same butcher's plate in two colors, split down
              the middle in both, a red cord from the helm to the belt
  hakka_*     Bloodrage Hakka, the berserker: a horned half-helm with ember eyes, a scarred chest crossed by hooked
              chains, iron spikes driven into the shoulders, red war paint, a belt of fangs
  gorthak_*   Gor'Thak, the Red Maw, the Horned Maw: not an orc but the beast they worship and copy. The helm is his
              jawless bull skull and wide bone horns in a black mane, the harness the orc-forged iron on him (a split
              breastplate swung open round the red Maw in his chest, crude horned pauldrons, a back plate, a banner);
              his body, arm and hooved legs (boss_bodies.py) are built from the shapes here
  shieldbearer_, pikeman_, standard_, wolfrider_   the helms of the formations he sends

armor.py merges SETS and HIDE_HAIR from here (the helms that cover the hair go in the rig's hair_hidden_by too).
"""
import math

from late_boss_armor import *  # noqa: F401,F403 (the helpers, shapes, colors and the human's measures)
from late_boss_armor import WAR_BONE, WAR_HIDE, WAR_HIDE_DARK, WAR_IRON, WAR_IRON_LIGHT, WAR_IRON_MID, WAR_RED, WAR_RED_DARK
from late_boss_armor import at_skull, bone_horn, glowing, head_band, scale_rows, spike_ring, tatter

# --- Colors ---
BANNER = "#9a1f26"
BANNER_DARK = "#5e1216"
SOOT = "#1c1a1e"
PATCH = "#2a2024"
FEATHER_RED = "#c0392b"
FEATHER_TEAL = "#2f8f86"
FEATHER_WHITE = "#e9dfc6"
OCHRE = "#c28a3a"
FUR = "#6a5238"
FUR_LIGHT = "#8e7250"
DRUMHIDE = "#d8c49a"
DRUMHIDE_DARK = "#a88c5e"
PAINT_RED = "#b3281e"
BLUE_STEEL = "#4d6680"
BLUE_STEEL_DARK = "#2d3e52"
BLUE_STEEL_LIGHT = "#8aa4be"
CRIMSON_STEEL = "#8a2c30"
CRIMSON_STEEL_DARK = "#52161a"
CRIMSON_STEEL_LIGHT = "#c0585c"
CORD = "#d8402e"
EMBER = "#ff7a2a"
EMBER_LIGHT = "#ffd080"
RED_IRON = "#7a2a22"
RED_IRON_DARK = "#451812"
RED_IRON_LIGHT = "#b04a38"
FANG = "#efe4c8"


def belt(z0, z1, pad, color):
    return torso_band(z0, z1, pad, color)


# =====================================================================
# Brakka Skullbanner
# =====================================================================

def brakka_helm():
    """A bare iron band with a ram's skull worn over the brow: two great curled horns, an eye socket
    showing on the left, a leather patch over his left eye with a strap round the head, bone beads hanging."""
    m = Mesh()
    m += head_band(4.2, 7.6, 2.0, WAR_IRON_MID)
    m += head_band(3.8, 4.6, 2.5, WAR_IRON)
    # The ram's skull on the brow: a bone plate, two sockets, a snout ridge.
    m += box(at_skull(0, 7.4, 2.8), (9.0, 3.4, 6.0), WAR_BONE, top_scale=(0.8, 0.9))
    m += sphere(at_skull(-22, 7.6, 4.2), (1.5, 0.8, 1.7), 5, 3, SOOT)
    m += sphere(at_skull(22, 7.6, 4.2), (1.5, 0.8, 1.7), 5, 3, SOOT)
    m += box(at_skull(0, 9.6, 2.6), (2.0, 2.6, 4.0), WAR_BONE)
    # The horns: out, back, and curling forward and down at the tips.
    for side in (-1, 1):
        b = at_skull(side * 70, 8.0, 2.0)
        m += bone_horn(b, (b[0] + side * 12.0, b[1] - 3.0, b[2] + 3.0), 3.6, WAR_BONE, bend=(side * 3.0, -1.0, 4.0))
        p = (b[0] + side * 12.0, b[1] - 3.0, b[2] + 3.0)
        m += bone_horn(p, (p[0] + side * 4.0, p[1] + 5.0, p[2] - 8.0), 2.6, WAR_BONE, bend=(side * 3.5, 0.0, -2.0))
    # The patch over the left eye and its strap round the head.
    m += box(at_skull(24, 2.2, 2.4), (5.0, 1.2, 4.4), PATCH)
    m += tube([at_skull(24, 3.6, 2.4), at_skull(70, 4.6, 2.2), at_skull(150, 5.0, 2.2), at_skull(-150, 5.0, 2.2),
               at_skull(-70, 4.6, 2.2), at_skull(-24, 3.6, 2.4)], [0.8] * 6, 4, PATCH)
    # Bone beads on cords by the cheeks.
    for side in (-1, 1):
        for k, ln in enumerate((6.0, 8.5, 5.0)):
            p = at_skull(side * (58 + 7 * k), 2.0, 2.0)
            m += tube([p, (p[0], p[1], p[2] - ln)], [0.35, 0.3], 3, WAR_HIDE_DARK)
            m += sphere((p[0], p[1], p[2] - ln), (0.9, 0.9, 0.9), 4, 2, WAR_BONE)
    return m


def brakka_harness():
    """A bare, scarred chest under a bandolier of small skulls, a tabard of the dead tribe's red banner
    hanging to the knee, one huge skull for a left pauldron and iron spikes on the right."""
    m = Mesh()
    m += belt(HIP_Z + 1.2, HIP_Z + 4.6, 2.2, WAR_HIDE_DARK)
    m += box(front(HIP_Z + 2.8, 3.4), (6.0, 1.6, 4.4), WAR_IRON_MID)
    # The bandolier of skulls: a strap from the right shoulder to the left hip, a skull every few units.
    pts = [front(SHOULDER_Z - 2.0, 1.8, 8.5), front(46.0, 2.4, 3.0), front(38.0, 2.4, -3.0), front(HIP_Z + 4.0, 2.0, -9.0)]
    m += tube(pts, [1.3] * 4, 4, WAR_HIDE)
    for t in (0.1, 0.35, 0.6, 0.85):
        i = min(2, int(t * 3))
        f = t * 3 - i
        p = tuple(pts[i][k] + (pts[i + 1][k] - pts[i][k]) * f for k in range(3))
        m += sphere((p[0], p[1] + 1.2, p[2]), (1.9, 1.4, 2.0), 5, 3, WAR_BONE)
        m += sphere((p[0] - 0.6, p[1] + 2.4, p[2] + 0.2), (0.45, 0.3, 0.5), 3, 2, SOOT)
        m += sphere((p[0] + 0.6, p[1] + 2.4, p[2] + 0.2), (0.45, 0.3, 0.5), 3, 2, SOOT)
    # The banner tabard: a red cloth front and back, ragged, with a bone skull mark.
    m += strip(0, front(40.0, 2.6)[1] + 0.6, HIP_Z + 4.0, 8.0, 14.0, BANNER, points=4, thick=0.9, seed=1)
    m += strip(0, front(40.0, 2.6)[1] + 0.2, HIP_Z + 4.0, 16.0, 11.0, BANNER_DARK, points=3, thick=0.8, seed=2)
    m += sphere((0, front(30.0, 3.2)[1] + 1.0, 30.0), (2.6, 0.8, 2.8), 5, 3, WAR_BONE)
    m += box((0, front(30.0, 3.2)[1] + 1.4, 26.6), (1.4, 0.6, 2.0), WAR_BONE)
    # Pauldrons: a great skull on the left, spiked iron on the right.
    x = -(SHOULDER_X + 2.0)
    m += pauldron(-1, WAR_IRON_MID, 1.5, WAR_IRON, layers=2)
    m += sphere((x - 1.0, 1.0, SHOULDER_Z + 5.0), (6.2, 5.6, 6.0), 7, 4, WAR_BONE)
    m += sphere((x - 3.0, 5.4, SHOULDER_Z + 6.0), (1.7, 1.0, 1.9), 5, 3, SOOT)
    m += sphere((x + 1.4, 5.4, SHOULDER_Z + 6.0), (1.7, 1.0, 1.9), 5, 3, SOOT)
    m += box((x - 0.8, 4.8, SHOULDER_Z + 1.6), (4.6, 2.6, 2.6), WAR_BONE)
    m += pauldron(1, WAR_IRON, 1.7, WAR_IRON_MID, layers=3)
    xr = SHOULDER_X + 2.0
    for dx, dz, ln in ((0.0, 5.0, 9.0), (4.0, 3.0, 7.0), (-3.0, 3.0, 6.0)):
        m += cone((xr + dx, 0.4, SHOULDER_Z + dz), (xr + dx + 1.5, 0.4, SHOULDER_Z + dz + ln), 2.1, 4, WAR_IRON_LIGHT)
    m += column([(SHOULDER_Z + 1.5, 10.2, 7.4, 0, 0), (SHOULDER_Z + 3.4, 8.2, 6.0, 0, 0)], 10, WAR_HIDE_DARK)
    # A short red cape.
    m += cape(BANNER, top=SHOULDER_Z, bottom=20.0, spread=0.9, rows=5, cols=7, back=1.0, seed=4)
    return m


def brakka_gauntlets():
    m = arm_sleeve(WAR_HIDE, (6.4, 5.8))
    m += cuff(-4.6, 6.4, WAR_BONE, 1.4, 0.4)
    m += forearm(WAR_HIDE_DARK, (6.2, 5.8), z=(-10.0, -17.4))
    for z in (-11.6, -13.8, -16.0):
        m += cuff(z, 6.0, WAR_IRON_MID, 0.9, 0.4)
    for k in range(5):
        a = math.radians(k * 72 + 18)
        m += sphere((6.4 * math.sin(a), 5.9 * math.cos(a), -12.6), (1.1, 1.1, 1.1), 4, 2, WAR_BONE)
    m += fist(WAR_HIDE_DARK, 1.8)
    for x in (-3.2, -1.1, 1.1, 3.2):
        m += sphere((x, 5.2, FIST_Z + 0.8), (1.2, 1.2, 1.2), 4, 2, WAR_BONE)
    return m


def brakka_greaves(frame):
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 7.4, 6.4, WAR_HIDE)
        knee = sphere((x, 3.6, KNEE_Z + 0.4), (5.0, 3.6, 4.2), 6, 3, WAR_IRON_MID)
        shin = shin_tube(side, 6.2, 5.2, WAR_IRON) + knee
        shin += box((x, 4.4, KNEE_Z - 5.0), (6.4, 2.2, 8.0), WAR_IRON_MID, top_scale=(0.8, 1.0))
        shin += tube([(x - 3.0, 4.0, KNEE_Z - 2.0), (x + 3.0, 4.6, KNEE_Z - 9.0)], [0.7, 0.7], 3, BANNER)
        foot = boot_mesh(WAR_HIDE_DARK, (10.0, 13.4, 7.0), toe=WAR_IRON)
        return thigh, shin, foot
    hips = H.pelvis(WAR_HIDE_DARK, 1.8)
    hips += tatter(0, 8.6, HIP_Z - 1.0, 18.0, 8.0, BANNER, seed=1, thick=1.0)
    hips += tatter(-8.0, -8.0, HIP_Z + 1.0, 15.0, 7.0, BANNER_DARK, seed=2, thick=0.9)
    hips += tatter(8.0, -8.0, HIP_Z + 1.0, 14.0, 7.0, BANNER_DARK, seed=3, thick=0.9)
    return legs_piece(frame, per_leg, hips)


# =====================================================================
# Urzha Warchanter
# =====================================================================

def urzha_helm():
    """A headband of ochre cloth and a great fan of feathers rising behind the head, red, teal and white,
    with strings of bone rattles and bird claws hanging by the cheeks."""
    m = Mesh()
    m += head_band(4.2, 7.4, 2.0, OCHRE)
    m += head_band(3.8, 4.6, 2.5, WAR_HIDE_DARK)
    for k in range(5):
        a = -50 + k * 25
        m += sphere(at_skull(a, 6.0, 2.7), (0.9, 0.9, 0.9), 4, 2, WAR_BONE)
    # The fan: long feathers from the back of the band, fanning up and out.
    cols = (FEATHER_RED, FEATHER_TEAL, FEATHER_WHITE, FEATHER_TEAL, FEATHER_RED, FEATHER_WHITE, FEATHER_TEAL)
    for k, c in enumerate(cols):
        ang = -78 + k * 26
        base = at_skull(180 + (k - 3) * 14, 7.0, 1.8)
        r = math.radians(ang)
        length = 22.0 - abs(k - 3) * 2.4
        tip = (base[0] + math.sin(r) * length * 0.8, base[1] - 5.0, base[2] + math.cos(r) * length)
        mid = ((base[0] + tip[0]) / 2, (base[1] + tip[1]) / 2 - 1.0, (base[2] + tip[2]) / 2)
        m += tube([base, mid, tip], [1.3, 2.1, 0.0], 4, c)
        m += tube([base, mid, tip], [0.4, 0.4, 0.2], 3, WAR_BONE).move(0, -0.5, 0)
    # Rattles: strings of small bones and claws hanging by the cheeks.
    for side in (-1, 1):
        for k, ln in enumerate((7.0, 10.0, 8.0)):
            p = at_skull(side * (62 + 8 * k), 2.6, 2.0)
            m += tube([p, (p[0], p[1], p[2] - ln)], [0.3, 0.25], 3, WAR_HIDE_DARK)
            for j in range(3):
                q = (p[0], p[1], p[2] - ln * (j + 1) / 3.0)
                m += box(q, (0.8, 0.8, 2.2), WAR_BONE)
            m += cone((p[0], p[1], p[2] - ln), (p[0], p[1] + 0.8, p[2] - ln - 3.0), 0.9, 3, WAR_BONE)
    return m


def urzha_harness():
    """A mantle of thick fur over the shoulders, a painted drum-hide breastplate with a red circle and
    spiral, strings of bone rattles, a small war drum slung at the hip and a belt of feathers."""
    m = Mesh()
    m += belt(HIP_Z + 1.2, HIP_Z + 4.4, 2.3, WAR_HIDE_DARK)
    # The mantle: fur lumps round the shoulders and collar.
    for side in (-1, 1):
        for k in range(5):
            m += sphere((side * (SHOULDER_X + 1.0 + k * 1.2 - 2.0), 0.6 + (k % 2) * 1.6, SHOULDER_Z + 2.0 + (k % 3) * 1.4),
                        (4.6, 4.0, 3.8), 6, 3, FUR if (k + side) % 2 else FUR_LIGHT)
    m += column([(SHOULDER_Z + 1.5, 11.6, 8.4, 0, 0), (SHOULDER_Z + 4.0, 9.6, 6.6, 0, 0)], 10, FUR_LIGHT)
    # The drum-hide breastplate with a painted red circle.
    m += box(front(46.0, 1.6), (15.0, 2.2, 14.0), DRUMHIDE, top_scale=(0.9, 0.8))
    m += box(front(46.0, 0.9), (16.4, 1.4, 15.4), DRUMHIDE_DARK, top_scale=(0.9, 0.8))
    m += box(front(46.0, 2.6), (13.4, 0.6, 12.4), DRUMHIDE, top_scale=(0.9, 0.8))
    m += sphere(front(46.0, 3.2), (4.8, 0.5, 4.8), 8, 3, PAINT_RED)
    m += sphere(front(46.0, 3.6), (2.6, 0.4, 2.6), 8, 3, DRUMHIDE)
    m += sphere(front(46.0, 3.9), (1.2, 0.4, 1.2), 6, 3, PAINT_RED)
    # Lacing at the edge of the plate.
    for k in range(5):
        for side in (-1, 1):
            z = 41.0 + k * 2.6
            m += box(front(z, 2.8, side * 7.8), (0.9, 0.6, 1.4), WAR_HIDE_DARK)
    # Bone rattle strings across the belly.
    for x0, ln in ((-8.0, 12.0), (-3.0, 15.0), (3.0, 13.0), (8.0, 10.0)):
        top = front(34.0, 2.2, x0)
        m += tube([top, (top[0], top[1] + 0.4, top[2] - ln)], [0.35, 0.3], 3, WAR_HIDE_DARK)
        for j in range(1, 4):
            m += box((top[0], top[1] + 0.5, top[2] - ln * j / 3.5), (1.0, 0.8, 2.4), WAR_BONE)
    # The drum slung at the right hip: a hide-headed barrel with lacing.
    d = (SHOULDER_X + 5.0, 3.0, HIP_Z - 3.0)
    m += tube([(d[0] - 4.2, d[1], d[2]), (d[0] + 4.2, d[1], d[2])], [5.6, 5.6], 10, WAR_HIDE_DARK, phase=0.5)
    m += tube([(d[0] + 4.2, d[1], d[2]), (d[0] + 4.8, d[1], d[2])], [5.9, 5.9], 10, DRUMHIDE)
    m += sphere((d[0] + 5.0, d[1], d[2]), (0.5, 3.6, 3.6), 8, 3, PAINT_RED)
    for k in range(6):
        a = math.radians(k * 60)
        m += cone((d[0] - 4.0, d[1] + 5.6 * math.sin(a), d[2] + 5.6 * math.cos(a)),
                  (d[0] + 4.2, d[1] + 5.9 * math.sin(a), d[2] + 5.9 * math.cos(a)), 0.4, 3, WAR_BONE)
    m += tube([front(SHOULDER_Z - 1.0, 1.8, -8.0), front(46.0, 2.6, 0.0), (d[0] - 3.0, d[1] + 1.0, d[2] + 4.0)], [0.9] * 3, 4, WAR_HIDE)
    return m


def urzha_gauntlets():
    m = arm_sleeve(WAR_HIDE, (6.3, 5.7))
    m += cuff(-4.6, 6.3, FUR, 2.4, 0.8)
    m += forearm(DRUMHIDE_DARK, (6.0, 5.6), z=(-10.0, -17.4))
    for z in (-11.8, -14.6):
        m += cuff(z, 5.9, WAR_BONE, 1.2, 0.5)
    for k in range(6):
        a = math.radians(k * 60)
        m += sphere((6.1 * math.sin(a), 5.7 * math.cos(a), -17.6), (1.0, 1.0, 1.0), 4, 2, OCHRE)
    m += fist(DRUMHIDE_DARK, 1.8)
    return m


def urzha_greaves(frame):
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 7.2, 6.2, DRUMHIDE_DARK)
        shin = shin_tube(side, 6.0, 5.0, WAR_HIDE_DARK)
        for z in (KNEE_Z - 2.0, KNEE_Z - 5.4, KNEE_Z - 8.8):
            shin += cuff(z, 6.0, DRUMHIDE, 1.4, 0.3)
        foot = boot_mesh(WAR_HIDE_DARK, (9.6, 13.0, 6.6), toe=DRUMHIDE_DARK)
        return thigh, shin, foot
    hips = H.pelvis(DRUMHIDE_DARK, 1.8)
    # A fringed hide skirt, long, with beads and feathers at the hem.
    hips += ragged_skirt(HIP_Z + 2.0, KNEE_Z - 3.0, (13.4, 10.0), (17.0, 13.6), DRUMHIDE_DARK, n=12, depth=5.0, seed=3, rows=3)
    hips += ragged_skirt(HIP_Z + 1.0, KNEE_Z - 7.0, (13.8, 10.4), (16.0, 12.6), FUR, n=10, depth=4.0, seed=5, cy=-1.4, rows=3)
    for k in range(12):
        a = math.radians(k * 30)
        hips += sphere((16.0 * math.sin(a), 0.3 + 13.0 * math.cos(a), KNEE_Z - 3.5 + 2.0 * (k % 2)), (0.9, 0.9, 0.9), 4, 2,
                       FEATHER_TEAL if k % 3 == 0 else (FEATHER_RED if k % 3 == 1 else WAR_BONE))
    return legs_piece(frame, per_leg, hips)


# =====================================================================
# Gorrek Cleaver-Twin and his brother: one plate, two colors, split down the middle
# =====================================================================

def _twin(prefix, a, a_dark, a_light, b, b_dark, b_light):
    """The functions of one brother: his left half is color a, his right half color b (his brother's is the
    other way round), so side by side they mirror each other."""

    def helm():
        m = Mesh()
        # A split brow band: left half a, right half b.
        for side, c in ((-1, a), (1, b)):
            m += box(at_skull(side * 30, 6.0, 2.2), (6.0, 3.4, 4.0), c)
            m += box(at_skull(side * 80, 6.0, 2.2), (4.0, 5.0, 4.0), c)
            m += box(at_skull(side * 130, 6.0, 2.2), (5.0, 3.4, 4.0), c)
            m += box(at_skull(side * 62, 1.6, 1.8), (1.8, 5.6, 9.4), c).rot("z", -side * 62, about=at_skull(side * 62, 1.6, 1.8))
        # A butcher's fin down the middle: a tall ridge, half and half.
        for k in range(6):
            t = k / 5.0
            z = SKULL_TOP + 1.2 + 4.0 * math.sin(t * math.pi)
            y = 5.0 - t * 12.0
            m += box((0.0, y, z), (2.4, 2.6, 3.0 + 3.4 * math.sin(t * math.pi)), a if k % 2 else b)
        # A nose bar and a cheek hook on each side joined by the cord.
        m += box(at_skull(0, 3.4, 2.8), (1.6, 1.2, 5.6), a_dark)
        for side, c in ((-1, a_light), (1, b_light)):
            m += cone(at_skull(side * 56, -1.0, 2.0), (at_skull(side * 56, -1.0, 2.0)[0] + side * 3.0,
                                                       at_skull(side * 56, -1.0, 2.0)[1] + 3.0,
                                                       at_skull(side * 56, -1.0, 2.0)[2] - 5.0), 1.4, 4, c)
        m += tube([at_skull(-60, 5.0, 2.4), at_skull(-100, 1.0, 2.6), at_skull(-150, -4.0, 2.6)], [0.7] * 3, 4, CORD)
        return m

    def harness():
        m = Mesh()
        m += torso(a, pad=1.9)
        # The right half of the cuirass in the other color: a slab over the right of the torso.
        m += box(front(44.0, 2.4, 6.4), (11.6, 2.2, 21.0), b, top_scale=(0.9, 0.9))
        m += box(front(44.0, 2.9, -6.4), (11.6, 1.6, 21.0), a_dark, top_scale=(0.9, 0.9))
        m += box(front(44.0, 3.4, 0.0), (0.9, 0.8, 22.0), SOOT)
        # Butcher's marks: three scores across the chest.
        for k in (-1, 0, 1):
            m += box(front(47.0 + k * 0.4, 3.8, k * 4.6), (0.9, 0.5, 8.0), CORD).rot("y", 16, about=front(47.0, 3.8, k * 4.6))
        m += belt(HIP_Z + 0.8, HIP_Z + 3.6, 3.0, SOOT)
        m += box(front(HIP_Z + 2.2, 3.8), (4.0, 1.4, 3.4), WAR_IRON_LIGHT)
        # A butcher's apron of plates hung with hooks.
        for k, x in enumerate((-9.0, -4.5, 0.0, 4.5, 9.0)):
            m += box(front(HIP_Z - 1.0, 3.0, x), (4.0, 1.2, 8.0), (a_dark if x < 0 else b_dark))
            hook = front(HIP_Z - 5.0, 3.8, x)
            m += tube([hook, (hook[0], hook[1] + 0.8, hook[2] - 1.6), (hook[0] + 1.4, hook[1] + 0.8, hook[2] - 2.4)], [0.5] * 3, 3, WAR_IRON_LIGHT)
        # Pauldrons in the two colors, one cleaver notch each.
        m += pauldron(-1, a, 1.7, a_light, layers=3)
        m += pauldron(1, b, 1.7, b_light, layers=3)
        for side, c in ((-1, a_light), (1, b_light)):
            x = side * (SHOULDER_X + 2.0)
            m += cone((x, 0.4, SHOULDER_Z + 6.0), (x + side * 1.2, 0.4, SHOULDER_Z + 15.0), 2.6, 4, c)
            m += cone((x + side * 5.0, 0.4, SHOULDER_Z + 3.0), (x + side * 11.0, 0.4, SHOULDER_Z + 8.0), 2.2, 4, c)
        # The cord of the bond: from the shoulder across the chest to the belt.
        pts = [front(SHOULDER_Z - 1.0, 2.0, -9.0), front(46.0, 3.6, -2.0), front(36.0, 3.8, 4.0), front(HIP_Z + 4.0, 3.2, 9.0)]
        m += tube(pts, [0.9] * 4, 4, CORD)
        m += sphere(pts[1], (1.5, 1.0, 1.5), 4, 2, CORD)
        m += cape(SOOT, top=SHOULDER_Z, bottom=24.0, spread=0.8, rows=5, cols=6, back=0.9, seed=6)
        return m

    def gauntlets():
        m = arm_sleeve(a_dark, (6.6, 5.8))
        m += cuff(-4.6, 6.6, a, 1.8, 0.5)
        m += forearm(a, (6.2, 5.7), z=(-10.0, -17.4))
        m += box((0, 5.0, -13.4), (7.4, 1.8, 9.0), b_dark)
        for z in (-11.4, -14.0, -16.6):
            m += cuff(z, 6.0, a_light, 0.9, 0.4)
        m += fist(a_dark, 1.8)
        m += box((0, 4.8, FIST_Z + 0.6), (8.6, 2.0, 3.0), b)
        return m

    def greaves(frame):
        def per_leg(side):
            c, cd, cl = (a, a_dark, a_light) if side < 0 else (b, b_dark, b_light)
            x = side * HIP_X
            thigh = thigh_tube(side, 7.4, 6.3, cd) + thigh_tube(side, 7.8, 6.7, c, z0=HIP_Z - 3, z1=HIP_Z - 9)
            knee = sphere((x, 3.6, KNEE_Z + 0.5), (5.2, 3.6, 4.4), 6, 3, cl)
            shin = shin_tube(side, 6.3, 5.2, c) + knee
            shin += box((x, 4.3, KNEE_Z - 5.0), (6.8, 2.2, 8.0), cd, top_scale=(0.8, 1.0))
            foot = boot_mesh(SOOT, (10.0, 13.4, 7.0), toe=cd)
            return thigh, shin, foot
        hips = H.pelvis(SOOT, 1.8)
        hips += box((-6.0, 7.0, HIP_Z - 2.0), (9.0, 2.2, 11.0), a_dark)
        hips += box((6.0, 7.0, HIP_Z - 2.0), (9.0, 2.2, 11.0), b_dark)
        return legs_piece(frame, per_leg, hips)

    return helm, harness, gauntlets, greaves


(gorrek_helm, gorrek_harness, gorrek_gauntlets, gorrek_greaves) = _twin(
    "gorrek", BLUE_STEEL, BLUE_STEEL_DARK, BLUE_STEEL_LIGHT, CRIMSON_STEEL, CRIMSON_STEEL_DARK, CRIMSON_STEEL_LIGHT)
(twin_helm, twin_harness, twin_gauntlets, twin_greaves) = _twin(
    "twin", CRIMSON_STEEL, CRIMSON_STEEL_DARK, CRIMSON_STEEL_LIGHT, BLUE_STEEL, BLUE_STEEL_DARK, BLUE_STEEL_LIGHT)
for _f, _n in ((gorrek_helm, "gorrek_helm"), (gorrek_harness, "gorrek_harness"), (gorrek_gauntlets, "gorrek_gauntlets"),
               (gorrek_greaves, "gorrek_greaves"), (twin_helm, "twin_helm"), (twin_harness, "twin_harness"),
               (twin_gauntlets, "twin_gauntlets"), (twin_greaves, "twin_greaves")):
    _f.__name__ = _n
    globals()[_n] = _f


# =====================================================================
# Bloodrage Hakka
# =====================================================================

def hakka_helm():
    """A half-helm of dented iron over the skull with two jagged bull horns, a brow ridge pressed down over
    the eyes and two ember eyes that glow; the jaw and tusks are bare."""
    m = Mesh()
    m += head_band(3.2, 8.4, 2.1, WAR_IRON)
    m += head_band(3.0, 4.2, 2.6, RED_IRON_DARK)
    m += box(at_skull(0, 4.4, 3.2), (9.0, 2.2, 2.6), WAR_IRON_MID)
    # The glowing eyes under the brow.
    for side in (-1, 1):
        m += glowing(sphere(at_skull(side * 22, 2.6, 3.0), (1.4, 0.8, 0.9), 5, 3, EMBER))
        m += glowing(sphere(at_skull(side * 22, 2.6, 3.5), (0.8, 0.4, 0.5), 4, 2, EMBER_LIGHT))
    # The horns: out, up, then in.
    for side in (-1, 1):
        b = at_skull(side * 80, 7.4, 2.0)
        m += bone_horn(b, (b[0] + side * 9.0, b[1] - 1.0, b[2] + 6.0), 3.4, WAR_BONE, bend=(side * 3.0, 0.0, -1.0))
        p = (b[0] + side * 9.0, b[1] - 1.0, b[2] + 6.0)
        m += bone_horn(p, (p[0] - side * 1.0, p[1], p[2] + 12.0), 2.4, WAR_BONE, bend=(side * 1.5, 0.0, 1.0))
        m += box(at_skull(side * 62, 1.6, 1.8), (1.8, 5.0, 8.0), WAR_IRON).rot("z", -side * 62, about=at_skull(side * 62, 1.6, 1.8))
    # Nails driven in from the top, and a ragged scrap of red hanging behind.
    for k in range(5):
        m += cone(at_skull(180 - 36 * (k - 2), 9.0, 1.6), (at_skull(180 - 36 * (k - 2), 9.0, 1.6)[0],
                                                          at_skull(180 - 36 * (k - 2), 9.0, 1.6)[1] - 1.0,
                                                          SKULL_TOP + 6.0), 1.2, 4, WAR_IRON_LIGHT)
    m += tube([at_skull(180, 6.0, 2.4), (2, -13, hz(2.0)), (3, -15, hz(-3.5))], [2.0, 1.7, 0.6], 4, WAR_RED)
    return m


def hakka_harness():
    """A bare, scarred chest crossed by two hooked chains, iron spikes driven through both shoulders, red
    war paint in claw stripes, a belt of fangs and a spiked iron collar."""
    m = Mesh()
    # Scar and war-paint stripes on the chest.
    for k in range(4):
        x = -6.0 + k * 4.0
        m += box(front(46.0, 2.0, x), (1.3, 0.6, 12.0), PAINT_RED).rot("y", 14 - k * 5, about=front(46.0, 2.0, x))
    m += box(front(50.0, 2.0, 0.0), (14.0, 0.6, 1.4), WAR_RED_DARK)
    # Two crossed chains with a hook at each end.
    for side in (-1, 1):
        pts = [front(SHOULDER_Z - 1.0, 2.0, side * 9.0), front(46.0, 3.0, side * 3.0), front(38.0, 3.2, -side * 3.0),
               front(HIP_Z + 5.0, 2.8, -side * 10.0)]
        m += tube(pts, [1.2] * 4, 4, WAR_IRON_MID)
        for t in (0.15, 0.3, 0.5, 0.7, 0.85):
            i = min(2, int(t * 3))
            f = t * 3 - i
            p = tuple(pts[i][k] + (pts[i + 1][k] - pts[i][k]) * f for k in range(3))
            m += box((p[0], p[1] + 0.9, p[2]), (2.6, 1.0, 1.6), WAR_IRON_LIGHT)
        e = pts[3]
        m += tube([e, (e[0], e[1] + 0.6, e[2] - 2.2), (e[0] - side * 1.4, e[1] + 0.8, e[2] - 3.2)], [0.7] * 3, 3, WAR_IRON_LIGHT)
    # A belt of fangs with an iron buckle.
    m += belt(HIP_Z + 0.8, HIP_Z + 3.8, 2.8, WAR_HIDE_DARK)
    for k in range(9):
        a = math.radians(-100 + k * 25)
        rx, ry = torso_radius(HIP_Z + 2.0, 3.0)
        m += cone((rx * math.sin(a), ry * math.cos(a), HIP_Z + 1.4), ((rx + 0.6) * math.sin(a), (ry + 0.6) * math.cos(a), HIP_Z - 2.6),
                  0.9, 3, FANG)
    m += box(front(HIP_Z + 2.2, 3.6), (5.0, 1.6, 3.6), WAR_IRON)
    # Spikes driven through the shoulders, with a smear of blood at each base.
    for side in (-1, 1):
        m += pauldron(side, RED_IRON_DARK, 1.5, WAR_IRON, layers=2)
        x = side * (SHOULDER_X + 2.0)
        for dx, dz, ln in ((0.0, 5.0, 12.0), (4.0 * side, 3.0, 9.0), (-3.0 * side, 4.0, 8.0)):
            m += cone((x + dx, 0.4, SHOULDER_Z + dz), (x + dx + side * 2.0, 0.4, SHOULDER_Z + dz + ln), 2.2, 4, WAR_IRON_LIGHT)
            m += sphere((x + dx, 0.6, SHOULDER_Z + dz), (2.2, 1.6, 1.4), 4, 2, WAR_RED_DARK)
    m += column([(SHOULDER_Z + 1.5, 11.0, 7.8, 0, 0), (SHOULDER_Z + 4.0, 8.8, 6.2, 0, 0)], 10, WAR_IRON)
    for k in range(8):
        a = math.radians(-135 + k * 38)
        m += cone((9.8 * math.sin(a), 7.2 * math.cos(a), SHOULDER_Z + 4.0), (11.8 * math.sin(a), 8.6 * math.cos(a), SHOULDER_Z + 9.0),
                  1.1, 4, WAR_IRON_LIGHT)
    return m


def hakka_gauntlets():
    m = arm_sleeve(RED_IRON_DARK, (6.6, 5.9))
    m += cuff(-4.6, 6.6, WAR_IRON, 1.8, 0.5)
    m += forearm(WAR_IRON, (6.3, 5.7), z=(-10.0, -17.4))
    for k in range(6):
        a = math.radians(k * 60)
        m += cone((6.2 * math.sin(a), 5.8 * math.cos(a), -12.0), (7.6 * math.sin(a), 7.0 * math.cos(a), -12.0 - 3.6), 1.4, 3, WAR_IRON_LIGHT)
    m += tube([(-6.0, 3.0, -9.0), (-3.0, 6.4, -12.0), (3.0, 6.4, -15.0), (6.0, 3.0, -17.0)], [0.7] * 4, 3, WAR_IRON_MID)
    m += fist(WAR_IRON, 1.8)
    for x in (-3.3, -1.1, 1.1, 3.3):
        m += cone((x, 5.2, FIST_Z + 0.6), (x, 9.0, FIST_Z + 1.2), 1.2, 4, WAR_IRON_LIGHT)
    return m


def hakka_greaves(frame):
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 7.4, 6.3, RED_IRON_DARK)
        knee = sphere((x, 3.8, KNEE_Z + 0.5), (5.2, 3.8, 4.4), 6, 3, WAR_IRON)
        for j in range(3):
            knee += cone((x + (j - 1) * 3.0, 6.2, KNEE_Z + 0.5), (x + (j - 1) * 4.0, 11.0, KNEE_Z + 1.4), 1.6, 4, WAR_IRON_LIGHT)
        shin = shin_tube(side, 6.2, 5.2, WAR_HIDE_DARK) + knee
        shin += box((x, 4.4, KNEE_Z - 5.0), (6.0, 2.0, 7.0), WAR_IRON, top_scale=(0.8, 1.0))
        foot = boot_mesh(WAR_HIDE_DARK, (10.0, 13.4, 7.0), toe=WAR_IRON)
        foot += cone((0, 8.2, -1.0), (0, 12.6, -0.4), 1.8, 4, WAR_IRON_LIGHT)
        return thigh, shin, foot
    hips = H.pelvis(RED_IRON_DARK, 1.8)
    hips += tatter(0, 8.6, HIP_Z - 1.0, 15.0, 8.0, WAR_RED_DARK, seed=2, thick=1.0)
    hips += tatter(-7.0, -8.0, HIP_Z + 1.0, 13.0, 6.0, WAR_RED_DARK, seed=1, thick=0.9)
    hips += tatter(7.0, -8.0, HIP_Z + 1.0, 12.0, 6.0, WAR_HIDE_DARK, seed=3, thick=0.9)
    return legs_piece(frame, per_leg, hips)


# =====================================================================
# Gor'Thak, the Red Maw
# =====================================================================

# Gor'Thak, the Red Maw: the Horned Maw (2026-11-11, Ricardo: "a mix of A and B. Also make pieces of the entity
# orkish. Like the armor. So that it feels like the orcs are imitating this deity", heavy armor). He is not an orc but
# the thing the orcs worship and copy: a black maned war beast on hooves, a jawless bull skull for a head under wide bone
# horns, and for a chest one vertical red mouth of fangs, the Red Maw. Over it hangs red iron his worshippers forged and
# bolted on with smaller hands (rivets, straps, plates that do not quite meet): their horned helms and jaw plates are
# copies of his horns and his maw. Three colors (soot black, bone, blood red) plus the brick red of their iron.
# His body, arm and legs (boss_bodies.py, art/human/orc_gorthak/) are built from the shapes here, so the armor fits them.
# Body pieces are drawn 1.5x wider and deeper than modeled (gen_lowpoly_art.BULK); the helm is not.

GT_SOOT = "#1e1b20"
GT_HIDE = "#2c262c"
GT_HIDE_MID = "#3e353c"
GT_RED = "#d81a2a"
GT_RED_DARK = "#6a1018"
GT_THROAT = "#2a0a0e"
GT_GLOW = "#ff3a2a"
GT_GLOW_HOT = "#ff9a6a"
GT_BONE = "#ece0c4"
GT_BONE_SHADE = "#c4b494"
GT_RIVET = "#c8b89a"
GT_STRAP = "#2a1c18"
GT_HOOF = "#151317"

# The beast's trunk: (z, half width, half depth, x, y) from the hips to the neck, a deep chest and a hump.
GT_SECS = [(HIP_Z - 3, 10.6, 8.0, 0, 0.4), (32, 11.6, 9.0, 0, 0.8), (39, 15.6, 11.2, 0, 1.0), (46, 19.0, 12.6, 0, 0.6),
           (52, 20.0, 13.0, 0, -0.8), (58, 16.4, 12.4, 0, -3.0), (63, 10.0, 9.6, 0, -4.4), (66, 5.0, 5.0, 0, -4.8)]
MAW_Z0, MAW_Z1 = 26.5, 58.0


def _gt_sec(z):
    for a, b in zip(GT_SECS, GT_SECS[1:]):
        if a[0] <= z <= b[0]:
            t = (z - a[0]) / (b[0] - a[0])
            return tuple(a[i] + (b[i] - a[i]) * t for i in range(1, 5))
    return GT_SECS[-1][1:]


def gt_front(z, pad=0.0, x=0.0):
    """A point on the front of the beast's trunk at height z, x across."""
    rx, ry, cx, cy = _gt_sec(z)
    u = max(-0.98, min(0.98, x / rx))
    return (x, cy + ry * math.sqrt(1 - u * u) + pad, z)


def gt_back(z, pad=0.0, x=0.0):
    """A point on the back of the trunk at height z, x across."""
    rx, ry, cx, cy = _gt_sec(z)
    u = max(-0.98, min(0.98, x / rx))
    return (x, cy - ry * math.sqrt(1 - u * u) - pad, z)


def _maw_w(z):
    """Half the mouth's width at height z: a long almond, widest a little above the middle."""
    t = (z - MAW_Z0) / (MAW_Z1 - MAW_Z0)
    if t <= 0 or t >= 1:
        return 0.0
    return 8.2 * math.sin(math.pi * t) ** 0.75


def gt_rivets(pts, r=0.8):
    m = Mesh()
    for p in pts:
        m += sphere(p, (r, r, r), 4, 2, GT_RIVET)
    return m


def _gt_plate(c, size, color, yaw=0.0, top=(1.0, 1.0), roll=0.0):
    """A rough plate turned by yaw (degrees about z) and roll (about y) at c."""
    m = box((0, 0, 0), size, color, top_scale=top)
    if roll:
        m = m.rot("y", roll)
    return m.rot("z", yaw).move(*c)


def gt_maw():
    """The Red Maw: a swollen red mound down the chest, split by a black-red mouth that burns inside, thick lips that
    stand well out of the body and fangs that lean out toward whoever stands before it, so it reads from the
    three-quarter front as well as straight on."""
    m = Mesh()
    secs = []
    for z in (MAW_Z0 - 2, 31, 36, 41, 46, 51, 55, MAW_Z1 + 1):
        w = max(_maw_w(z), 2.0)
        _, y, _ = gt_front(z)
        secs.append((z, w + 4.2, 6.0 + w * 0.7, 0, y - 0.6))
    m += column(secs, 12, GT_RED_DARK)
    # Inside: a black throat and a burning core, wide enough to show past the near lip.
    z = MAW_Z0 + 1.0
    while z < MAW_Z1 - 1.0:
        w = _maw_w(z + 1.0)
        if w > 0.6:
            _, y, _ = gt_front(z + 1.0)
            y += 5.2 + w * 0.7
            m += box((0, y + 0.2, z + 1.0), (w * 2.0, 1.6, 2.6), GT_THROAT)
            m += glowing(box((0, y + 0.7, z + 1.0), (w * 1.1, 1.4, 2.6), GT_GLOW))
            if w > 3.0:
                m += glowing(box((0, y + 1.0, z + 1.0), (w * 0.4, 1.2, 2.6), GT_GLOW_HOT))
        z += 2.0
    # The lips: blood red, thick, standing out of the mound.
    for side in (-1, 1):
        pts, rad = [], []
        for z in (MAW_Z0, 30, 34, 38, 42, 46, 50, 54, 56.5, MAW_Z1):
            w = _maw_w(z)
            _, y, _ = gt_front(z)
            pts.append((side * (w + 1.4), y + 5.6 + w * 0.66, z))
            rad.append(1.2 + w * 0.32)
        m += tube(pts, rad, 6, GT_RED)
    # The burning inner edge of each lip, so the slit glows from the side as well as straight on.
    for side in (-1, 1):
        pts = []
        for z in (MAW_Z0 + 3, 34, 40, 46, 52, MAW_Z1 - 3):
            w = _maw_w(z)
            _, y, _ = gt_front(z)
            pts.append((side * max(w - 0.2, 0.6), y + 5.4 + w * 0.66, z))
        m += glowing(tube(pts, [0.9] * len(pts), 4, GT_GLOW))
    # Tusks at the corners of the mouth, curving out to the sides: they break the outline from three-quarter.
    for z, up in ((MAW_Z0 + 2.5, -1), (MAW_Z1 - 2.5, 1)):
        _, y, _ = gt_front(z)
        for side in (-1, 1):
            m += bone_horn((side * 2.4, y + 6.2, z), (side * 9.0, y + 9.6, z + up * 4.6), 1.9, GT_BONE,
                           bend=(side * 1.0, 1.6, 0.0))
    # The fangs: from each lip, long in the middle, crossing the slit and leaning out toward the viewer.
    for k, z in enumerate((31.0, 35.4, 39.8, 44.2, 48.6, 53.0)):
        w = _maw_w(z)
        _, y, _ = gt_front(z)
        y += 6.4 + w * 0.66
        ln = 0.55 + 0.45 * math.sin(math.pi * (z - MAW_Z0) / (MAW_Z1 - MAW_Z0))
        for side in (-1, 1):
            zz = z + (1.0 if side > 0 else -0.6) + (k % 2) * 0.6
            base = (side * (w + 0.8), y, zz)
            tip = (side * (w - w * 1.05 * ln - 0.6), y + 6.0 * ln + 1.4, zz - 2.4 * ln)
            m += cone(base, tip, 2.0 + 1.2 * ln, 4, GT_BONE, squash=0.7)
    return m


def gorthak_body():
    """The beast's trunk: black hide, a soot hump where the mane grows, heavy slabs of chest beside the Maw."""
    m = column(GT_SECS, 12, GT_HIDE)
    m += sphere((0, -6.0, 56.0), (14.0, 9.0, 8.0), 8, 4, GT_SOOT)
    for side in (-1, 1):
        m += sphere((side * 11.6, 7.4, 47.0), (8.0, 5.0, 6.4), 7, 4, GT_HIDE_MID)
    m += gt_maw()
    return m


def gorthak_arm():
    """A black foreleg of an arm: a shaggy shoulder, a thick forearm and a fist with bone claws (the shoulder starts low so the
    arm canvas's top never cuts it; the pauldron covers the joint)."""
    m = tube([(0, 0, -2.0), (0, 0, -10.5)], [7.6, 6.4], 7, GT_HIDE)
    m += sphere((0, -0.6, -4.4), (8.0, 7.2, 3.0), 7, 4, GT_SOOT)
    m += tube([(0, 0, -10.0), (0, 0.3, -17.5)], [6.4, 5.6], 7, GT_HIDE)
    m += fist(GT_HIDE_MID, grow=1.4)
    for dx in (-2.8, 0.0, 2.8):
        m += cone((dx, 4.8, FIST_Z + 1.6), (dx, 7.6, FIST_Z - 1.6), 1.2, 4, GT_BONE)
    return m


def gorthak_legs(frame):
    """Hind legs of a bull: heavy black thighs, thin shins with fetlock fur, and cloven hooves shod with a band of
    red iron by the orcs, so the hooves show against the ground."""
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 9.0, 7.0, GT_HIDE)
        thigh += sphere((x, -1.6, HIP_Z - 4.0), (8.0, 7.6, 6.6), 6, 3, GT_SOOT)
        shin = shin_tube(side, 6.4, 4.6, GT_HIDE)
        shin += tube([(x, 0.4, ANKLE_Z + 5.4), (x, 0.8, ANKLE_Z + 0.8)], [5.4, 6.4], 6, GT_SOOT)
        foot = Mesh()
        for dx in (-2.1, 2.1):
            foot += column([(-3.6, 3.0, 5.0, dx, 1.4), (0.2, 2.9, 4.6, dx, 1.4), (2.4, 2.2, 3.4, dx, 0.8)], 6, GT_HOOF)
        # The shoe: a riveted band of iron round both toes, bone at the tips.
        foot += column([(-3.4, 6.0, 6.4, 0, 1.2), (-1.6, 6.0, 6.4, 0, 1.2)], 8, RED_IRON_LIGHT)
        foot += gt_rivets([(dx, 7.6, -2.5) for dx in (-2.8, 2.8)], 0.7)
        for dx in (-2.1, 2.1):
            foot += cone((dx, 5.4, -3.0), (dx, 7.8, -3.6), 1.4, 4, GT_BONE)
        return thigh, shin, foot
    hips = column([(HIP_Z - 5, 11.0, 8.0, 0, 0), (HIP_Z + 3, 11.0, 8.4, 0, 0)], 10, GT_HIDE)
    return legs_piece(frame, per_leg, hips)


# --- The helm: the skull and the mane (head units, not bulked; it covers the orc head, about +-15.4 wide, z 56 to 85,
# from every side) ---

def _gt_skull():
    """A long jawless bull skull, its face hanging down in front of the mane like a cow skull on a post: a poll
    between the horns, orbits standing out to the sides under a heavy brow, a long face narrowing to a blunt nose, no
    jaw (the chest is his mouth). Held in the head canvas: nothing lower than z - y / 2 = 48."""
    m = Mesh()
    m += column([(58.8, 3.4, 3.0, 0, 17.6), (61.0, 4.6, 3.6, 0, 18.2), (66.0, 5.8, 4.2, 0, 18.2), (71.0, 7.4, 5.0, 0, 17.2),
                 (76.0, 10.4, 6.2, 0, 15.2), (81.0, 12.0, 7.0, 0, 12.8), (86.0, 10.0, 6.4, 0, 10.4)], 8, GT_BONE)
    m += box((0, 10.6, 87.0), (22.0, 9.0, 4.6), GT_BONE, top_scale=(0.8, 0.7))
    for side in (-1, 1):
        m += box((0, 0, 0), (12.0, 5.4, 3.6), GT_BONE, top_scale=(0.9, 0.6)).rot("y", side * 16.0).move(side * 6.4, 18.8, 80.0)
    m += box((0, 20.6, 77.4), (16.0, 2.0, 1.6), GT_BONE_SHADE)
    for side in (-1, 1):
        # Orbits standing out to the sides, deep and slanted, red coals in them.
        orb = Mesh()
        orb += box((0, 0, 0), (6.8, 4.0, 5.2), GT_BONE, top_scale=(0.9, 1.0))
        orb += box((0, 1.6, 0), (5.4, 1.6, 3.8), GT_SOOT)
        orb += glowing(box((0, 2.3, 0.2), (4.4, 0.8, 2.6), GT_GLOW))
        orb += glowing(box((0, 2.6, 0.3), (2.0, 0.6, 1.4), GT_GLOW_HOT))
        m += orb.rot("y", side * -18.0).rot("z", side * -30.0).move(side * 8.8, 16.6, 75.6)
        # Cheek ridges down the face, and the upper teeth where the jaw is gone.
        m += box((side * 5.8, 18.6, 68.0), (2.0, 3.0, 8.0), GT_BONE_SHADE, top_scale=(1.0, 0.8))
        for k, z in enumerate((64.0, 61.0)):
            m += cone((side * (4.4 - k * 0.6), 19.4, z), (side * (4.2 - k * 0.6), 20.0, z - 3.0), 0.9, 3, GT_BONE)
        m += box((side * 1.8, 21.0, 59.8), (1.6, 1.4, 2.4), GT_SOOT)
    m += box((0, 21.4, 67.0), (2.0, 1.6, 12.0), GT_BONE_SHADE)
    # The horns: out wide from the poll, then up and forward, the real ones the orcs copy.
    for side in (-1, 1):
        b = (side * 10.0, 10.6, 86.0)
        p1 = (side * 26.0, 8.6, 87.0)
        p2 = (side * 37.0, 9.6, 97.0)
        tip = (side * 39.0, 15.6, 115.0)
        m += tube([b, p1, p2, tip], [5.6, 4.6, 3.0, 0.5], 7, GT_BONE)
        # The orcs' iron: a crude collar hammered round each horn's root, riveted, a short spike of their own on it.
        m += tube([(side * 14.0, 10.4, 86.2), (side * 18.4, 10.0, 86.4)], [6.4, 6.0], 7, RED_IRON)
        m += tube([(side * 18.4, 10.0, 86.4), (side * 19.6, 9.9, 86.5)], [6.6, 6.4], 7, RED_IRON_DARK)
        m += gt_rivets([(side * 16.2, 16.2, 86.6), (side * 16.2, 10.2, 92.4), (side * 16.2, 4.4, 86.4)])
        m += cone((side * 16.2, 9.2, 80.2), (side * 17.4, 8.0, 76.0), 1.6, 4, RED_IRON_LIGHT)
    return m


def _gt_mane_head():
    """The mane where a head would be: a black mass behind the skull that covers the orc head, a ruff of locks
    beside the skull and a ridge of raked spikes down the back of the head (the back view's read)."""
    m = Mesh()
    m += sphere((0, -1.6, 71.0), (18.0, 16.4, 17.6), 10, 6, GT_SOOT)
    m += sphere((0, -7.0, 80.0), (15.0, 12.0, 11.0), 8, 4, GT_HIDE)
    for side in (-1, 1):
        m += cone((side * 14.0, 3.0, 76.0), (side * 20.0, 4.0, 62.0), 6.0, 5, GT_SOOT, squash=0.55)
        m += cone((side * 17.0, -4.0, 74.0), (side * 23.0, -4.0, 62.0), 5.6, 5, GT_HIDE, squash=0.55)
    # The ridge: big spikes in a row over the crown and down the nape, raked back, the middle ones longest.
    for k, (x, y, z, ln) in enumerate(((0.0, -6.0, 86.0, 15.0), (-7.0, -9.0, 82.0, 12.0), (7.0, -9.0, 82.0, 12.0),
                                       (0.0, -13.0, 76.0, 14.0), (-11.0, -12.0, 72.0, 10.0), (11.0, -12.0, 72.0, 10.0),
                                       (0.0, -15.0, 66.0, 12.0))):
        tip = (x * 1.4, y - ln * 0.85, z + ln * 0.5)
        m += cone((x, y, z), tip, 4.4 - k * 0.2, 4, GT_SOOT if k % 2 == 0 else GT_HIDE_MID)
    # Locks bristling out to the sides behind the horns, so the head has a spiked outline from behind too.
    for side in (-1, 1):
        for k, (y, z, ln) in enumerate(((-8.0, 80.0, 11.0), (-11.0, 70.0, 10.0))):
            base = (side * 13.0, y, z)
            m += cone(base, (side * (13.0 + ln), y - ln * 0.5, z + 3.0 - k * 4.0), 3.6, 4,
                      GT_HIDE_MID if k == 0 else GT_SOOT)
    return m


def gorthak_helm():
    """The bull skull under its wide bone horns, set low and forward out of a black mane; the orcs' iron only collars
    the horns' roots."""
    return _gt_mane_head() + _gt_skull().move(0, 0, 1.6)


# --- The harness: the mane over the hump, the orc-forged gate round the Maw, pauldrons, back plate, banner ---

def _gt_mane_back():
    """The mane over the hump: a black mass behind the skull above the shoulder line, falling down the back as a
    ridge of spikes (the same god from behind)."""
    m = Mesh()
    m += sphere((0, -7.0, 63.0), (17.0, 11.0, 12.0), 10, 5, GT_SOOT)
    m += sphere((0, -6.0, 68.0), (16.0, 10.0, 11.0), 10, 5, GT_SOOT)
    # A shaggy mantle down the back to the middle of the trunk, its hem a row of locks.
    m += sphere((0, -11.0, 53.0), (17.0, 6.0, 13.0), 10, 5, GT_SOOT)
    for k, x in enumerate((-14.0, -7.0, 0.0, 7.0, 14.0)):
        _, y, _ = gt_back(44.0, 0.0, x)
        m += cone((x, y + 1.0, 47.0), (x * 1.2, y - 6.0, 37.0 - (4.0 if k == 2 else 0.0)), 4.2, 4,
                  GT_HIDE_MID if k % 2 else GT_SOOT, squash=0.6)
    for k, (x, z, ln) in enumerate(((0.0, 67.0, 15.0), (-8.0, 65.0, 13.0), (8.0, 65.0, 13.0), (-15.0, 61.0, 11.0),
                                    (15.0, 61.0, 11.0), (0.0, 59.0, 14.0), (-8.0, 55.0, 10.0), (8.0, 55.0, 10.0),
                                    (0.0, 50.0, 10.0))):
        _, y, _ = gt_back(min(z, 62.0), 0.0, x * 0.8)
        y = min(y, -11.0)
        tip = (x * 1.45, y - ln * 0.85, z + ln * 0.45)
        m += cone((x, y + 2.0, z), tip, 4.0 - k * 0.15, 4, GT_SOOT if k % 3 == 0 else GT_HIDE_MID)
    return m


def _gt_gate():
    """The breastplate split down the middle and swung open on the mouth like a gate: two pairs of red iron doors
    beside the lips, set wide so they never cover the Maw, bolted to the hide by smaller hands; a bar over the top
    whose halves do not meet; a strap from each door over the shoulder; a war belt."""
    m = Mesh()
    for side in (-1, 1):
        for (z, h, xo, w, color) in ((46.0, 13.0, 15.6, 5.0, RED_IRON), (33.5, 8.0, 13.6, 4.4, RED_IRON_DARK)):
            x, y, _ = gt_front(z, 0.0, side * xo)
            yaw = side * -44.0
            m += _gt_plate((x, y + 0.6, z), (w, 1.8, h), color, yaw)
            m += _gt_plate((x - side * 2.0, y + 1.4, z), (1.0, 1.4, h - 1.0), RED_IRON_LIGHT, yaw)
            m += gt_rivets([(x - side * 0.6, y + 2.0, z + h / 2 - 1.8), (x - side * 0.6, y + 2.0, z - h / 2 + 1.8)])
        x, y, _ = gt_front(58.0, 0.0, side * 6.4)
        m += _gt_plate((x, y + 1.6, 58.8), (6.6, 1.6, 2.2), RED_IRON_DARK, side * -12.0, roll=side * 6.0)
        m += gt_rivets([(x + side * 1.6, y + 2.6, 59.0)])
        x, y, _ = gt_front(51.0, 0.0, side * 16.0)
        m += tube([(x, y + 0.4, 50.0), (side * 16.6, 3.0, 59.0), (side * 14.6, -9.0, 59.0)], [1.0] * 3, 4, GT_STRAP)
    m += column([(HIP_Z - 0.5, 11.4, 9.0, 0, 0.4), (HIP_Z + 2.0, 11.8, 9.3, 0, 0.5)], 12, RED_IRON_DARK)
    m += gt_rivets([(11.6 * math.sin(math.radians(a)), 0.45 + 9.4 * math.cos(math.radians(a)), HIP_Z + 0.8)
                    for a in (-130, -70, -30, 30, 70, 130, 180)], 0.7)
    return m


def _gt_pauldron(side):
    """An orc-made pauldron, too small and bolted on: two plates of different iron that do not line up, rivets round
    the rim, a row of iron fangs on the front edge (their copy of the Maw) and a big bone horn curving up and out
    (their copy of his horns), strapped under the arm."""
    m = Mesh()
    c = (side * 19.0, -0.6, 54.8)
    m += sphere(c, (8.2, 9.8, 6.6), 8, 3, RED_IRON)
    m += sphere((c[0] + side * 0.6, c[1] - 0.6, c[2] - 2.4), (9.2, 10.8, 2.8), 8, 2, RED_IRON_DARK)
    # The second lame, set crooked and a little too wide.
    lame = sphere((0, 0, 0), (8.2, 9.6, 3.0), 8, 2, RED_IRON_LIGHT).rot("y", side * 12.0)
    m += lame.move(c[0] + side * 3.4, c[1] + 0.8, c[2] - 6.2)
    m += gt_rivets([(c[0] + side * 8.2 * math.cos(a), c[1] + 9.6 * math.sin(a), c[2] - 1.6) for a in (-1.2, -0.4, 0.4, 1.2)])
    m += gt_rivets([(c[0] + side * 11.6, c[1] + 7.4 * math.sin(a), c[2] - 6.2) for a in (-0.9, 0.0, 0.9)])
    # The fangs along the front rim, pointing down like the Maw's.
    for k in range(4):
        x = c[0] + side * (2.0 + k * 2.4)
        m += cone((x, c[1] + 9.4 - k * 0.6, c[2] - 2.8), (x + side * 0.4, c[1] + 10.6 - k * 0.6, c[2] - 7.8), 1.3, 4, GT_BONE)
    # The horn: a bone horn set in an iron socket, up and out like his own, half his size.
    hb = (c[0] + side * 3.4, c[1] + 0.6, c[2] + 5.4)
    m += tube([hb, (hb[0] + side * 0.4, hb[1], hb[2] + 2.0)], [3.4, 3.2], 6, RED_IRON_DARK)
    m += bone_horn((hb[0], hb[1], hb[2] + 1.0), (hb[0] + side * 12.0, hb[1] + 3.0, hb[2] + 15.0), 3.0, GT_BONE,
                   bend=(side * 3.4, 0, -3.0))
    # The strap that holds it, round under the arm.
    m += tube([(c[0] - side * 3.0, 7.0, 51.0), (c[0] - side * 4.0, 9.0, 44.0), (c[0] - side * 3.0, -7.0, 44.0),
               (c[0] - side * 2.4, -9.0, 51.0)], [0.9] * 4, 4, GT_STRAP)
    return m


def _gt_back_plate():
    """The back's iron, under the mane's mantle: a plate over the small of the back with his mark and a smaller one
    nailed crooked over it, straps crossing from the mantle's hem to the belt, and a flap of the war banner."""
    m = Mesh()
    _, y, _ = gt_back(33.0)
    m += _gt_plate((0, y - 0.8, 33.0), (17.0, 2.0, 9.0), RED_IRON, top=(1.2, 1.0))
    m += _gt_plate((3.0, y - 2.0, 34.6), (8.0, 1.4, 5.0), RED_IRON_LIGHT, roll=8.0)
    m += gt_rivets([(x, y - 2.0, z) for x, z in ((-7.0, 37.0), (7.0, 37.0), (-7.0, 29.6), (7.0, 29.6))])
    m += gt_rivets([(x, y - 3.0, z) for x, z in ((0.2, 36.6), (6.2, 33.0))])
    # The orcs' mark of him hammered into it: the bone almond with its black slit.
    m += slab([(0.0, 3.0), (1.8, 0.0), (0.0, -3.0), (-1.8, 0.0)], 0.6, GT_BONE, axis="y", center=(-3.8, y - 2.2, 32.6))
    for side in (-1, 1):
        pts = []
        for z in (45.0, 40.0, 35.0, 30.0, HIP_Z + 1.0):
            t = (45.0 - z) / (45.0 - HIP_Z - 1.0)
            x = side * (15.0 - 24.0 * t)
            _, yb, _ = gt_back(z, 0.0, x)
            pts.append((x, yb - (2.8 if 29 < z < 38 else 1.0), z))
        m += tube(pts, [1.1] * len(pts), 4, GT_STRAP)
    _, y, _ = gt_back(HIP_Z)
    cloth = [(-5.0, 0.0), (5.0, 0.0), (5.4, -11.0), (2.0, -14.0), (0.0, -11.6), (-2.0, -14.0), (-5.4, -11.0)]
    m += slab(cloth, 1.2, BANNER_DARK, axis="y", center=(0, y - 1.4, HIP_Z - 0.5))
    return m


def _gt_banner():
    """A war banner for a loincloth: red cloth with the maw sewn on it in bone, as the orcs draw him."""
    m = Mesh()
    y = gt_front(HIP_Z, 1.2)[1]
    cloth = [(-4.6, 0.0), (4.6, 0.0), (5.0, -12.0), (1.8, -15.0), (0.0, -12.6), (-1.8, -15.0), (-5.0, -12.0)]
    m += slab(cloth, 1.2, BANNER, axis="y", center=(0, y + 0.4, HIP_Z - 0.5))
    mark = [(0.0, 3.6), (2.2, 0.0), (0.0, -3.6), (-2.2, 0.0)]
    m += slab(mark, 0.6, GT_BONE, axis="y", center=(0, y + 1.2, HIP_Z - 7.5))
    m += slab([(0.0, 2.6), (0.6, 0.0), (0.0, -2.6), (-0.6, 0.0)], 0.4, GT_SOOT, axis="y", center=(0, y + 1.6, HIP_Z - 7.5))
    return m


def gorthak_harness():
    """The mane over his hump, the orcs' split breastplate swung open round the Maw like a gate, their crude horned
    pauldrons, a back plate and straps, and a war banner for a loincloth (a wide canvas: armor.WIDE)."""
    m = _gt_mane_back() + _gt_gate() + _gt_back_plate() + _gt_banner()
    for side in (-1, 1):
        m += _gt_pauldron(side)
    return m


def gorthak_gauntlets():
    """Orc iron on his forelegs: hoops hammered round the upper arm, a forearm guard too small for him, strapped on,
    and a riveted knuckle bar."""
    m = Mesh()
    for z in (-1.6, -5.0, -8.4):
        m += tube([(0, 0, z), (0, 0, z - 1.8)], [8.2 + z * 0.12, 8.0 + z * 0.12], 7, RED_IRON if z != -5.0 else RED_IRON_DARK)
    m += gt_rivets([(5.6, 4.6, -2.4), (-5.6, 4.6, -9.2)], 0.7)
    m += cone((5.0, -1.0, -12.0), (8.4, -1.6, -9.0), 1.5, 4, RED_IRON_LIGHT)
    m += tube([(0, 0.2, -10.4), (0, 0.3, -16.8)], [7.0, 6.4], 7, RED_IRON)
    m += column([(-11.2, 7.4, 7.4), (-10.0, 7.8, 7.8)], 7, RED_IRON_DARK)
    m += tube([(0, 0.2, -14.4), (0, 0.2, -15.4)], [6.8, 6.8], 7, GT_STRAP)
    m += box((0, 5.0, FIST_Z + 1.6), (8.0, 2.6, 3.0), RED_IRON_LIGHT, top_scale=(0.9, 0.8))
    m += gt_rivets([(x, 6.4, FIST_Z + 1.6) for x in (-2.6, 0.0, 2.6)])
    return m


def gorthak_greaves(frame):
    """Orc iron on his hind legs: a riveted plate on each thigh, a shin plate bolted through a strap, a knee boss with
    a bone spike."""
    def per_leg(side):
        x = side * HIP_X
        shin = Mesh()
        shin += box((x, 5.0, KNEE_Z - 3.6), (6.4, 2.4, 9.6), RED_IRON, top_scale=(1.1, 1.0))
        shin += box((x, 6.4, KNEE_Z - 3.6), (1.6, 1.0, 8.6), RED_IRON_LIGHT)
        shin += sphere((x, 4.4, KNEE_Z + 1.0), (4.0, 3.0, 3.0), 6, 3, RED_IRON_DARK)
        shin += cone((x, 6.6, KNEE_Z + 1.6), (x, 10.6, KNEE_Z + 3.0), 1.4, 4, GT_BONE)
        shin += tube([(x, 0, KNEE_Z - 6.4), (x, 0, KNEE_Z - 7.6)], [5.6, 5.4], 6, GT_STRAP)
        thigh = box((x + side * 2.0, 4.4, HIP_Z - 6.0), (8.0, 2.2, 8.0), RED_IRON, top_scale=(1.0, 0.8))
        thigh += gt_rivets([(x + side * 2.0 + dx, 5.8, HIP_Z - 3.4) for dx in (-2.6, 2.6)])
        return thigh, shin, None
    return legs_piece(frame, per_leg, None)


# =====================================================================
# The helms of the formations
# =====================================================================

def shieldbearer_helm():
    """A plain iron barbute with a tall red horsehair crest, a nose guard and cheek plates."""
    m = Mesh()
    m += head_band(2.4, 8.2, 2.2, WAR_IRON)
    m += head_band(2.0, 3.4, 2.7, WAR_IRON_MID)
    m += box(at_skull(0, 4.0, 3.0), (1.8, 1.2, 8.0), WAR_IRON_LIGHT)
    for side in (-1, 1):
        c = at_skull(side * 62, 0.6, 1.8)
        m += box(c, (1.8, 6.0, 12.0), WAR_IRON_MID).rot("z", -side * 62, about=c)
    for k in range(8):
        t = k / 7.0
        m += cone((0, 4.0 - t * 11.0, SKULL_TOP + 1.8 - abs(t - 0.4) * 3.0), (0, 3.0 - t * 12.0, SKULL_TOP + 9.0 + 3.0 * math.sin(t * 3.1)),
                  1.8, 4, WAR_RED if k % 2 else WAR_RED_DARK)
    return m


def pikeman_helm():
    """A kettle hat: a wide iron brim, a low dome and a spike on top."""
    m = Mesh()
    m += head_band(5.0, 8.4, 2.0, WAR_IRON)
    m += head_band(4.6, 5.4, 4.2, WAR_IRON_MID, widen=1.12)
    m += cone((0, 0.5, SKULL_TOP + 2.0), (0, 0.5, SKULL_TOP + 10.0), 1.8, 4, WAR_IRON_LIGHT)
    for k in range(7):
        m += sphere(at_skull(-90 + k * 30, 5.0, 4.6), (0.8, 0.8, 0.8), 4, 2, WAR_IRON_LIGHT)
    return m


def standard_helm():
    """A skull-faced helm of the standard bearer: a bone mask on the brow and two short banner tails."""
    m = Mesh()
    m += head_band(3.4, 8.2, 2.1, WAR_IRON_MID)
    m += box(at_skull(0, 5.6, 2.9), (9.0, 2.6, 8.0), WAR_BONE, top_scale=(0.8, 0.9))
    m += sphere(at_skull(-20, 6.0, 3.8), (1.4, 0.7, 1.6), 5, 3, SOOT)
    m += sphere(at_skull(20, 6.0, 3.8), (1.4, 0.7, 1.6), 5, 3, SOOT)
    m += tatter(-4.0, -12.0, hz(7.0), 12.0, 4.0, BANNER, seed=1)
    m += tatter(4.0, -12.0, hz(7.0), 15.0, 4.0, BANNER_DARK, seed=2)
    return m


def wolfrider_helm():
    """A wolf-hide hood: grey fur over the skull with two pricked ears and a fur ruff."""
    m = Mesh()
    m += head_band(2.8, 8.6, 2.2, "#6a6a66")
    m += head_band(2.6, 4.2, 2.8, "#8a8a84")
    for side in (-1, 1):
        b = at_skull(side * 50, 8.4, 2.0)
        m += cone((b[0], b[1], b[2]), (b[0] + side * 1.5, b[1] - 1.0, b[2] + 8.0), 2.6, 4, "#6a6a66")
        m += cone((b[0], b[1] + 0.4, b[2]), (b[0] + side * 1.3, b[1] - 0.6, b[2] + 6.0), 1.4, 4, "#d8a09a")
    for k in range(7):
        m += sphere(at_skull(-90 + k * 30, 2.6, 2.8), (2.2, 1.6, 1.6), 5, 3, "#8a8a84")
    return m


SETS = {
    "brakka": {"helm": ("brakka_helm", brakka_helm), "chest": ("brakka_harness", brakka_harness),
               "gloves": ("brakka_gauntlets", brakka_gauntlets), "pants": ("brakka_greaves", brakka_greaves)},
    "urzha": {"helm": ("urzha_helm", urzha_helm), "chest": ("urzha_harness", urzha_harness),
              "gloves": ("urzha_gauntlets", urzha_gauntlets), "pants": ("urzha_greaves", urzha_greaves)},
    "gorrek": {"helm": ("gorrek_helm", gorrek_helm), "chest": ("gorrek_harness", gorrek_harness),
               "gloves": ("gorrek_gauntlets", gorrek_gauntlets), "pants": ("gorrek_greaves", gorrek_greaves)},
    "twin": {"helm": ("twin_helm", twin_helm), "chest": ("twin_harness", twin_harness),
             "gloves": ("twin_gauntlets", twin_gauntlets), "pants": ("twin_greaves", twin_greaves)},
    "hakka": {"helm": ("hakka_helm", hakka_helm), "chest": ("hakka_harness", hakka_harness),
              "gloves": ("hakka_gauntlets", hakka_gauntlets), "pants": ("hakka_greaves", hakka_greaves)},
    "gorthak": {"helm": ("gorthak_helm", gorthak_helm), "chest": ("gorthak_harness", gorthak_harness),
                "gloves": ("gorthak_gauntlets", gorthak_gauntlets), "pants": ("gorthak_greaves", gorthak_greaves)},
    "shieldbearer": {"helm": ("shieldbearer_helm", shieldbearer_helm)},
    "pikeman": {"helm": ("pikeman_helm", pikeman_helm)},
    "standard": {"helm": ("standard_helm", standard_helm)},
    "wolfrider": {"helm": ("wolfrider_helm", wolfrider_helm)},
}

# Helms that cover the hair.
HIDE_HAIR = ["brakka_helm", "gorrek_helm", "twin_helm", "hakka_helm", "gorthak_helm", "shieldbearer_helm", "pikeman_helm",
             "standard_helm", "wolfrider_helm"]

DYES = {}
