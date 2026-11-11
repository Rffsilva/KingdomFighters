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
  gorthak_*   Gor'Thak, the Red Maw: a crown that is an iron jaw, a breastplate with a mouth for a gate and a furnace
              behind its teeth, fists cracked with fire, an iron skirt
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
FURNACE = "#ff5a1e"
FURNACE_LIGHT = "#ffc060"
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

def gorthak_helm():
    """A crown that is an iron jaw: a heavy brow with a row of long teeth hanging over the face, a furnace
    glow behind them, two enormous curved horns and cheek plates like jawbones."""
    m = Mesh()
    m += head_band(3.6, 8.8, 2.4, RED_IRON)
    m += head_band(3.4, 4.8, 2.9, RED_IRON_DARK)
    # The furnace glow behind the teeth.
    m += glowing(head_band(4.8, 6.0, 2.6, FURNACE))
    # The upper teeth of the jaw: long fangs hanging over the brow.
    for k in range(11):
        a = -100 + k * 20
        big = 1.0 + 0.4 * (1.0 - abs(k - 5) / 5.0)
        p = at_skull(a, 6.0, 2.8)
        m += cone((p[0], p[1], p[2]), (p[0], p[1] + 0.6, p[2] - 5.4 * big), 1.5, 4, FANG)
    # Horns like a bull's, huge.
    for side in (-1, 1):
        b = at_skull(side * 82, 8.0, 2.0)
        m += bone_horn(b, (b[0] + side * 13.0, b[1] - 2.0, b[2] + 4.0), 4.4, RED_IRON_LIGHT, bend=(side * 3.0, 0.0, -3.0))
        p = (b[0] + side * 13.0, b[1] - 2.0, b[2] + 4.0)
        m += bone_horn(p, (p[0] - side * 1.0, p[1], p[2] + 18.0), 3.0, RED_IRON_LIGHT, bend=(side * 1.0, 0.0, 2.0))
        # Cheek plates: jawbones.
        c = at_skull(side * 60, 1.2, 1.8)
        m += box(c, (2.2, 6.4, 11.0), RED_IRON).rot("z", -side * 60, about=c)
        m += cone((c[0], c[1] + 2.0, c[2] - 5.0), (c[0] + side * 0.6, c[1] + 4.0, c[2] - 10.0), 1.6, 4, FANG)
    # Rivets.
    for k in range(9):
        m += sphere(at_skull(-120 + k * 30, 8.2, 2.9), (0.9, 0.9, 0.9), 4, 2, RED_IRON_LIGHT)
    return m


def gorthak_harness():
    """A breastplate of red iron with a mouth for a gate: a great dark arch on the belly lined with teeth and
    a furnace glowing deep inside, rivets, enormous pauldrons that are skulls of beasts, hanging chains and a
    ragged banner cape."""
    m = torso(RED_IRON, pad=2.0)
    for k in range(3):
        z = HIP_Z + 3.4 + k * 3.8
        m += torso_band(z, z + 2.8, 2.7 - k * 0.12, RED_IRON_LIGHT if k % 2 else RED_IRON_DARK)
    m += box(front(48.0, 1.6), (22.0, 3.2, 12.0), RED_IRON_LIGHT, top_scale=(0.9, 0.6))
    # The mouth: a dark arch on the belly with a glow inside and teeth round it.
    mouth = front(31.0, 3.0)
    m += box((0, mouth[1] + 0.2, 31.0), (14.0, 1.4, 14.0), SOOT, top_scale=(0.7, 1.0))
    m += glowing(box((0, mouth[1] + 0.8, 30.0), (10.0, 0.8, 10.0), FURNACE, top_scale=(0.6, 1.0)))
    m += glowing(box((0, mouth[1] + 1.1, 29.0), (5.6, 0.6, 5.6), FURNACE_LIGHT, top_scale=(0.5, 1.0)))
    for k in range(9):
        a = math.radians(-70 + k * 17.5)
        px, pz = 7.2 * math.sin(a), 31.0 + 7.4 * math.cos(a)
        m += cone((px, mouth[1] + 1.8, pz), (px * 0.7, mouth[1] + 2.0, 31.0 + (pz - 31.0) * 0.45), 1.5, 4, FANG)
    m += torso_band(HIP_Z + 0.4, HIP_Z + 3.4, 3.2, SOOT)
    m += sphere(front(HIP_Z + 1.9, 3.8), (3.2, 1.8, 3.2), 6, 4, RED_IRON_LIGHT)
    # Rivets in two lines and spikes along the collarbone.
    for k in range(7):
        m += sphere(front(55.0, 2.2, -9.0 + k * 3.0), (0.9, 0.9, 0.9), 4, 2, RED_IRON_LIGHT)
    # Beast-skull pauldrons: a big horned skull on each shoulder.
    for side in (-1, 1):
        m += pauldron(side, RED_IRON, 1.8, RED_IRON_LIGHT, layers=3)
        x = side * (SHOULDER_X + 2.0)
        m += sphere((x, 1.0, SHOULDER_Z + 6.0), (6.0, 5.4, 5.6), 7, 4, FANG)
        m += sphere((x - 2.4, 5.0, SHOULDER_Z + 7.0), (1.6, 1.0, 1.8), 5, 3, SOOT)
        m += sphere((x + 2.4, 5.0, SHOULDER_Z + 7.0), (1.6, 1.0, 1.8), 5, 3, SOOT)
        m += bone_horn((x + side * 4.0, 1.0, SHOULDER_Z + 8.0), (x + side * 14.0, 1.0, SHOULDER_Z + 16.0), 2.4, FANG, bend=(side * 2.0, 0.0, -3.0))
        m += cone((x + side * 8.0, 0.4, SHOULDER_Z + 2.0), (x + side * 16.0, 0.4, SHOULDER_Z + 4.0), 2.4, 4, RED_IRON_LIGHT)
    m += column([(SHOULDER_Z + 1.5, 13.0, 9.0, 0, 0), (SHOULDER_Z + 4.2, 10.0, 7.0, 0, 0)], 10, RED_IRON_DARK)
    # Hanging chains and a banner cape of the war camps.
    for x in (-12.0, 12.0):
        pts = [front(SHOULDER_Z - 2.0, 2.0, x * 0.8), front(40.0, 3.0, x * 0.9), front(HIP_Z + 6.0, 3.4, x * 0.7)]
        m += tube(pts, [1.0] * 3, 4, WAR_IRON_MID)
    m += cape(BANNER, top=SHOULDER_Z, bottom=8.0, spread=1.1, rows=6, cols=8, back=1.1, seed=5)
    m += cape(BANNER_DARK, top=SHOULDER_Z - 4.0, bottom=14.0, spread=0.8, rows=5, cols=6, back=0.9, seed=3).move(0, -1.2, 0)
    m += glowing(sphere((0, -13.4, 40.0), (3.0, 0.7, 3.4), 5, 3, FURNACE))
    # The Red Maw's standard (art review 2026-11-11, second pass after Ricardo's "ok, not as fire"): one great war
    # standard towers behind him, a horned beast skull on its head and a torn black banner with the white Maw on it,
    # and a brazier burns on a pole at each side. One big shape instead of a rack of small ones.
    foot = (0.0, -12.0, SHOULDER_Z - 10.0)
    top = (0.0, -13.0, SHOULDER_Z + 88.0)
    m += tube([foot, top], [2.2, 1.8], 5, SOOT)
    m += tube([(-29.0, -13.0, top[2] - 5.0), (29.0, -13.0, top[2] - 5.0)], [1.5, 1.5], 5, SOOT)
    m += sphere((0, -12.6, top[2] + 3.0), (8.6, 6.6, 7.6), 7, 4, FANG)
    for side in (-1, 1):
        m += sphere((side * 2.8, -8.0, top[2] + 4.0), (1.8, 1.0, 2.0), 5, 3, SOOT)
        m += bone_horn((side * 5.0, -13.0, top[2] + 5.0), (side * 31.0, -13.0, top[2] + 17.0), 3.6, FANG, bend=(side * 6.0, 0.0, -8.0))
    for k in range(5):  # the banner, in torn strips that shorten to the sides
        x = -22.0 + k * 11.0
        ln = (34.0, 46.0, 56.0, 44.0, 30.0)[k]
        m += box((x, -13.8, top[2] - 6.0 - ln / 2.0), (10.6, 1.0, ln), SOOT if k % 2 == 0 else PATCH)
        m += box((x, -13.5, top[2] - 6.0 - ln + 1.2), (10.6, 1.2, 2.4), BANNER)
    for k in range(7):  # the Maw: a row of white fangs down from the bar, and a row up
        x = -18.0 + k * 6.0
        m += cone((x, -12.9, top[2] - 9.0), (x, -12.9, top[2] - 21.0 - 3.0 * (k % 2)), 2.8, 4, FANG, squash=0.4)
    for k in range(5):
        x = -12.0 + k * 6.0
        m += cone((x, -12.9, top[2] - 40.0), (x, -12.9, top[2] - 30.0), 2.6, 4, FANG, squash=0.4)
    m += glowing(sphere((0, -12.9, top[2] - 27.5), (7.0, 0.6, 2.6), 6, 3, FURNACE))
    for side in (-1, 1):
        bfoot = (side * 12.0, -11.0, SHOULDER_Z - 8.0)
        btop = (side * 41.0, -12.0, SHOULDER_Z + 40.0)
        m += tube([bfoot, btop], [1.5, 1.2], 5, WAR_IRON_MID)
        m += box((btop[0], btop[1], btop[2] + 2.0), (10.0, 7.0, 4.6), RED_IRON_DARK, top_scale=(1.3, 1.3))
        m += glowing(cone((btop[0], btop[1], btop[2] + 3.0), (btop[0] + side * 1.5, btop[1], btop[2] + 19.0), 4.6, 5, FURNACE))
        m += glowing(cone((btop[0], btop[1] + 0.6, btop[2] + 3.0), (btop[0], btop[1] + 0.6, btop[2] + 11.0), 2.6, 4, FURNACE_LIGHT))
    return m


def gorthak_gauntlets():
    """Huge fists of red iron, cracks of fire in the knuckles, a spiked elbow."""
    m = arm_sleeve(RED_IRON, (7.0, 6.2))
    m += cuff(-4.6, 7.0, RED_IRON_DARK, 1.8, 0.5)
    m += sphere((0, 2.0, -10.0), (5.8, 4.4, 4.2), 6, 3, RED_IRON_LIGHT)
    m += cone((0, 5.4, -10.0), (0, 12.6, -9.2), 2.4, 5, FANG)
    m += forearm(RED_IRON, (6.6, 5.9), z=(-10.0, -17.4))
    for z in (-12.6, -15.0):
        m += cuff(z, 6.3, RED_IRON_DARK, 1.2, 0.5)
    m += glowing(box((0, 6.0, -14.0), (1.2, 0.6, 6.0), FURNACE))
    m += fist(RED_IRON, 1.9)
    m += box((0, 5.0, FIST_Z + 0.6), (9.4, 2.4, 3.4), RED_IRON_DARK)
    for x in (-3.5, -1.2, 1.2, 3.5):
        m += cone((x, 5.8, FIST_Z + 0.6), (x, 9.4, FIST_Z + 1.2), 1.3, 4, FANG)
        m += glowing(box((x, 5.9, FIST_Z - 0.6), (0.6, 0.4, 1.8), FURNACE_LIGHT))
    return m


def gorthak_greaves(frame):
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 7.8, 6.6, RED_IRON) + thigh_tube(side, 8.2, 7.0, RED_IRON_DARK, z0=HIP_Z - 3, z1=HIP_Z - 9)
        knee = sphere((x, 3.8, KNEE_Z + 0.5), (5.8, 3.8, 4.8), 6, 3, RED_IRON_LIGHT)
        knee += cone((x, 6.6, KNEE_Z + 0.5), (x, 13.0, KNEE_Z + 1.4), 2.2, 5, FANG)
        shin = shin_tube(side, 6.6, 5.4, RED_IRON) + knee
        shin += box((x, 4.4, KNEE_Z - 5.0), (7.4, 2.4, 8.4), RED_IRON_DARK, top_scale=(0.8, 1.0))
        shin += glowing(box((x, 5.4, KNEE_Z - 6.0), (0.9, 0.5, 5.0), FURNACE))
        foot = boot_mesh(RED_IRON_DARK, (10.6, 14.0, 7.4), toe=RED_IRON_LIGHT)
        foot += cone((0, 8.6, -1.0), (0, 13.6, -0.4), 1.9, 4, FANG)
        return thigh, shin, foot
    hips = H.pelvis(RED_IRON_DARK, 1.9)
    # An iron skirt of overlapping plates round the hips, a glow in the seam.
    for k in range(9):
        a = math.radians(-160 + k * 40)
        hips += box((13.0 * math.sin(a), 0.3 + 11.0 * math.cos(a), HIP_Z - 3.0), (6.4, 1.6, 12.0),
                    RED_IRON if k % 2 else RED_IRON_LIGHT).rot("z", -(-160 + k * 40), about=(13.0 * math.sin(a), 0.3 + 11.0 * math.cos(a), HIP_Z + 2.0))
    hips += glowing(column([(HIP_Z + 1.4, 14.2, 11.8, 0, 0.3), (HIP_Z + 2.2, 14.4, 12.0, 0, 0.3)], 12, FURNACE))
    return legs_piece(frame, per_leg, hips)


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
