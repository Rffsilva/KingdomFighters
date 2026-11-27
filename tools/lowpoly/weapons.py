"""Every weapon as a low-poly model.

A held weapon hangs down its canvas from the grip at the top center (the
hand closes over the top few pixels), so it is modeled along -z from the
origin, its head spreading along x and its thickness along y. Bows and the
shield are centered on the hand instead (see the rig's off_hand_held and
CharacterPainter), and so are tomes and scrolls, held upright like books
(the rig's `books`). Weapons are about the reach of their moves; with the
longer arms of the low-poly fighters (2026-10-21) the long ones are drawn
5 px shorter, so their tips land where they did before.
"""
import math

from mesh import Mesh, box, column, cone, loft, render, ring, slab, sphere, tube

WOOD = "#8a5a34"
WOOD_DARK = "#5e3c22"
WOOD_LIGHT = "#b07c4c"
STRAP = "#3e2a1e"
LEATHER = "#7a4a2c"
STEEL = "#c4cad4"
STEEL_MID = "#8d939e"
STEEL_DARK = "#5a5f6a"
IRON = "#7c808a"
GOLD = "#d9a83e"
GOLD_DARK = "#9c7330"
BRONZE = "#c08a48"
RED = "#a8242f"
BONE = "#e3d6b8"
IVORY = "#ece4d0"
ARCANE = "#9b5cff"
ARCANE_LIGHT = "#d8c4ff"
FROST = "#8fe0ef"
FROST_LIGHT = "#e8fbff"
TEAL = "#2f6a74"
BARK = "#6a4c36"
BARK_DARK = "#4a3426"
MOSS = "#5f8c3a"
LEAF = "#7fb83a"
EMBER = "#ff8a34"
DAWN = "#ffd47a"
PARCH = "#eedeb4"
PARCH_DARK = "#c6ac7c"
INK = "#4a3226"
TOME = "#8a2c28"
SAFFRON = "#e0802c"
BLACK = "#2e282c"
STRING = "#ece0c4"
CRIMSON = "#a8242f"

# How far each weapon is turned, so its sides catch the light.
TURN = 24


def shaft(z0, z1, r, color, n=6, r1=None):
    return tube([(0, 0, z0), (0, 0, z1)], [r, r if r1 is None else r1], n, color)


def bands(zs, r, color, h=1.6, n=6):
    m = Mesh()
    for z in zs:
        m += shaft(z, z - h, r, color, n)
    return m


def blade(points, thick, color, inset=0.45, glow=False):
    """A flat blade in the x-z plane (points are (x, z)), its edges ground
    to a ridge."""
    return slab(points, thick, color, axis="y", inset=inset, glow=glow)


def spikes_on_ball(center, r, length, color, n=10, base=1.8):
    m = Mesh()
    golden = math.pi * (3 - math.sqrt(5))
    for k in range(n):
        y = 1 - 2 * (k + 0.5) / n
        rr = math.sqrt(1 - y * y)
        a = golden * k
        d = (math.cos(a) * rr, math.sin(a) * rr * 0.6, y)
        b = tuple(center[i] + d[i] * r * 0.9 for i in range(3))
        t = tuple(center[i] + d[i] * (r + length) for i in range(3))
        m += cone(b, t, base, 4, color)
    return m


def chain(z0, z1, link=3.2, color=IRON):
    m = Mesh()
    z = z0
    k = 0
    while z - link > z1:
        l = box((0, 0, z - link / 2), (2.0 if k % 2 else 0.9, 0.9 if k % 2 else 2.0, link + 0.4), color)
        m += l
        z -= link * 0.85
        k += 1
    return m


# --- Melee weapons ---

def club():
    m = shaft(1, -24, 2.8, WOOD, r1=3.4)
    m += bands([-4], 3.4, STRAP, 6)
    head = column([(-20, 4.0, 3.6), (-36, 8.5, 7.0), (-52, 11.0, 9.0), (-60, 10.0, 8.0), (-64, 4.0, 3.0)], 7, WOOD)
    m += head.jitter(0.5, 3)
    for x, z in ((-5, -48), (4, -40), (-1, -58), (7, -52), (2, -30)):
        m += sphere((x, 6.8 + (x % 3) * 0.3, z), 1.4, 4, 2, STEEL)
    return m


LIVING = "#8a6238"
LIVING_DARK = "#5e4226"
LEAF_BRIGHT = "#5fd03a"
LEAF_LIGHT = "#9cec52"
THORN_PALE = "#efe2b4"


def _leaf(base, tip, w, color, sq=0.35, bend=(0, 0, 0)):
    """A bold leaf: a flat spindle from base to tip, `w` wide at its middle."""
    mid = tuple((base[i] + tip[i]) / 2 + bend[i] for i in range(3))
    return tube([base, mid, tip], [0.4, w, 0], 4, color, squash=sq)


def thornroot_cudgel():
    """Living wood: a warm bark head wound with a green vine, bright leaves sprouting from it, big pale thorns."""
    m = shaft(1, -26, 2.8, LIVING_DARK, r1=3.6)
    head = column([(-20, 4.4, 3.8), (-34, 8.0, 7.0), (-50, 11.5, 9.5), (-60, 9.5, 8.0), (-64, 3.0, 3.0)], 7, LIVING)
    m += head.jitter(1.0, 21)
    m += tube([(-3, 6.4, -30), (4, 8.6, -38), (-4, 9.6, -46), (4, 9.2, -54), (-2, 6.8, -60)], [1.3] * 5, 4, MOSS)
    # leaves sprouting from the neck and the head's side
    for (bx, bz, tx, tz, w, col) in ((-3, -22, -11, -28, 3.4, LEAF_BRIGHT), (3, -22, 11, -30, 3.4, LEAF_LIGHT),
                                      (0, -22, -4, -12, 3.0, LEAF_LIGHT), (-6, -40, -12, -50, 3.6, LEAF_BRIGHT),
                                      (6, -46, 12, -56, 3.2, LEAF_BRIGHT)):
        m += _leaf((bx, 4.0, bz), (tx, 7.0, tz), w, col, sq=0.45, bend=(0, 2.0, 0))
    for k in range(7):
        a = k * 2.5
        z = -32 - k * 4.0
        r = 7.5 + k * 0.4
        m += cone((math.cos(a) * r * 0.8, math.sin(a) * r * 0.6, z), (math.cos(a) * (r + 5.5), math.sin(a) * (r + 4), z - 2),
                  2.0, 3, THORN_PALE)
    return m


def spear(length=108):
    m = shaft(1, -length + 24, 2.2, WOOD)
    m += bands([-length + 30], 2.9, STRAP, 5)
    m += blade([(0, -length + 26), (6.5, -length + 15), (0, -length), (-6.5, -length + 15)], 2.8, STEEL)
    return m


def elderthorn_spear():
    """A living-wood spear: a bright vine round the shaft, big green leaves, pale thorns, a bone blade in a leaf collar."""
    L = 108
    m = shaft(1, -L + 24, 2.5, LIVING).jitter(0.3, 5)
    m += tube([(0, 0, -4), (3.0, 1.0, -20), (-2.8, 1.2, -38), (3.0, 0.8, -56), (-2.6, 1.2, -72), (2.0, 1.0, -84)],
              [1.4] * 6, 4, MOSS)
    for k, z in enumerate((-18, -38, -58, -78)):
        sg = 1 if k % 2 == 0 else -1
        m += _leaf((sg * 2.0, 0.8, z), (sg * 10.5, 1.6, z - 8), 3.2, LEAF_BRIGHT if k % 2 == 0 else LEAF_LIGHT, sq=0.5)
    for z, sg in ((-28, -1), (-48, 1), (-68, -1)):
        m += cone((sg * 2.4, 0.6, z), (sg * 9.0, 1.0, z - 3), 1.9, 3, THORN_PALE)
    for sg in (-1, 1):
        m += _leaf((sg * 1.5, 0.5, -L + 28), (sg * 10.5, 1.0, -L + 20), 3.0, LEAF_BRIGHT, sq=0.5)
    m += blade([(0, -L + 26), (5.0, -L + 16), (1.5, -L + 9), (4.0, -L + 6), (0, -L), (-4.0, -L + 7), (-1.5, -L + 10),
                (-5.0, -L + 16)], 3.0, BONE)
    return m


def war_hammer():
    L = 78
    m = shaft(1, -L + 18, 3.0, WOOD)
    m += bands([-6, -9], 3.8, STRAP, 3)
    m += tube([(-17, 0, -L + 11.5), (17, 0, -L + 11.5)], [11.5, 11.5], 8, STEEL_MID, phase=0.5)
    m += tube([(-19.5, 0, -L + 11.5), (-17, 0, -L + 11.5)], [9.0, 11.5], 8, STEEL, phase=0.5)
    m += tube([(17, 0, -L + 11.5), (19.5, 0, -L + 11.5)], [11.5, 9.0], 8, STEEL, phase=0.5)
    m += box((0, 0, -L + 22.5), (11, 11, 4), STEEL_DARK)
    return m


def greatmaul():
    L = 105
    m = shaft(1, -L + 30, 3.6, WOOD_DARK)
    m += bands([-8, -30], 4.4, STRAP, 8)
    m += tube([(-23, 0, -L + 18), (23, 0, -L + 18)], [17.5, 17.5], 8, STEEL_DARK, phase=0.5)
    m += tube([(-27, 0, -L + 18), (-23, 0, -L + 18)], [13.5, 17.5], 8, STEEL_MID, phase=0.5)
    m += tube([(23, 0, -L + 18), (27, 0, -L + 18)], [17.5, 13.5], 8, STEEL_MID, phase=0.5)
    m += tube([(-9, 0, -L + 18), (9, 0, -L + 18)], [18.6, 18.6], 8, STEEL_MID, phase=0.5)
    m += box((0, 0, -L + 36), (14, 14, 4), STEEL_DARK)
    return m


def sacred_mace():
    L = 76
    m = shaft(1, -L + 24, 2.8, WOOD_DARK)
    m += bands([-4], 3.4, STRAP, 8)
    m += shaft(-L + 30, -L + 23, 6.0, GOLD, 8)
    m += column([(-L + 1, 3, 3), (-L + 8, 11, 11), (-L + 22, 12, 12), (-L + 25, 6, 6)], 6, STEEL, phase=0.5)
    for k in range(6):
        a = math.radians(k * 60 + 30)
        m += blade([(0, -L + 23), (5.5, -L + 20), (5.5, -L + 8), (0, -L + 2)], 1.6, STEEL_MID).rot("z", math.degrees(a))
    m += box((0, 12.2, -L + 15), (2.2, 1.0, 11), GOLD) + box((0, 12.2, -L + 17), (7, 1.0, 2.4), GOLD)
    return m


def bloodsand_axe():
    L = 62
    m = shaft(1, -L, 2.4, WOOD)
    m += bands([-3, -7], 3.0, STRAP, 3)
    head_z = -L + 18
    m += box((0, 0, head_z), (8, 6, 14), BRONZE)
    m += blade([(3, head_z + 7), (15, head_z + 11), (18, head_z), (14, head_z - 12), (3, head_z - 6)], 3.0, STEEL)
    m += blade([(16.4, head_z + 10.5), (18.6, head_z), (14.8, head_z - 12), (16.6, head_z - 11)], 3.1, RED, inset=0.2)
    m += blade([(-3, head_z + 4), (-10, head_z), (-3, head_z - 4)], 2.6, STEEL_MID)
    return m


def colosseum_halberd():
    L = 124
    m = shaft(1, -L + 14, 2.4, WOOD)
    m += bands([-8, -30], 3.0, STRAP, 3)
    hz = -L + 36
    m += box((0, 0, hz), (6, 5.5, 12), BRONZE)
    m += blade([(2, hz + 8), (13, hz + 12), (17, hz), (13, hz - 12), (2, hz - 6)], 3.0, STEEL)
    m += blade([(-2, hz + 3), (-10, hz - 3), (-2, hz - 4)], 2.4, STEEL_MID)
    m += blade([(0, hz - 6), (4.5, hz - 14), (0, -L), (-4.5, hz - 14)], 2.6, STEEL)
    m += cone((0, 0, hz + 7), (0, 0, hz + 2), 3.5, 5, RED).jitter(0.4, 3)
    m += tube([(0, 0, hz + 8), (-2, 0, hz + 1), (-3, 0, hz - 6)], [2.6, 3.0, 0.5], 5, RED).jitter(0.4, 5)
    return m


def dawnbreaker():
    L = 110
    m = shaft(1, -L + 36, 3.0, WOOD_DARK)
    m += bands([-6, -26, -46], 3.8, RED, 4)
    m += shaft(-L + 44, -L + 36, 5.0, GOLD, 8)
    c = (0, 0, -L + 19)
    m += sphere(c, 15, 8, 5, GOLD)
    m += spikes_on_ball(c, 15, 9, STEEL, n=14, base=2.8)
    m += sphere((0, 13.5, -L + 19), (5, 2, 5), 6, 2, DAWN, glow=True)
    return m


def gloamfrost_spellblade():
    L = 105
    m = shaft(1, -24, 2.4, BLACK)
    m += bands([-4, -10, -16], 2.9, STEEL_DARK, 1.4)
    m += sphere((0, 0, 2), 2.6, 5, 3, CRIMSON)
    m += box((0, 0, -26), (22, 4, 3), STEEL_DARK, top_scale=(0.8, 1.0))
    m += sphere((0, 2.0, -26), (2.2, 1.2, 2.2), 4, 2, FROST, glow=True)
    m += blade([(-4.2, -28), (4.2, -28), (3.6, -L + 12), (0, -L), (-3.6, -L + 12)], 3.0, FROST)
    m += blade([(-1.2, -30), (1.2, -30), (1.0, -L + 10), (-1.0, -L + 10)], 3.4, FROST_LIGHT, inset=0.2, glow=True)
    return m


def rimeblood_kris():
    m = shaft(1, -14, 2.2, BLACK)
    m += sphere((0, 0, 1.5), 2.6, 5, 3, CRIMSON)
    m += box((0, 0, -15), (11, 3, 2.4), STEEL_DARK)
    pts = []
    for k in range(9):
        z = -16 - k * 3.6
        w = 3.6 - k * 0.32
        x = 1.6 * math.sin(k * 1.4)
        pts.append((x + w, z))
    pts.append((0, -50))
    for k in range(8, -1, -1):
        z = -16 - k * 3.6
        w = 3.6 - k * 0.32
        x = 1.6 * math.sin(k * 1.4)
        pts.append((x - w, z))
    m += slab(pts, 2.4, FROST, axis="y", inset=0.0)
    return m


def kestrel_knives():
    m = column([(2.5, 2.6, 0.8), (-2.5, 2.6, 0.8)], 8, STEEL)  # the ring pommel (a flat ring)
    m = tube([(0, 0, 0), (0, 0, -16)], [2.0, 2.0], 6, TEAL)
    m += tube([(0, 0, 3.5), (2.5, 0, 1.5), (0, 0, -0.5), (-2.5, 0, 1.5), (0, 0, 3.5)], [0.9] * 5, 4, STEEL)
    m += box((0, 0, -17), (7, 2.6, 2), STEEL_DARK)
    m += blade([(-2.8, -18), (2.8, -18), (4.0, -32), (0, -52), (-4.0, -32)], 2.0, STEEL)
    return m


# --- Magic and holy weapons ---

def staff():
    L = 101
    m = shaft(1, -L + 16, 2.5, WOOD)
    m += bands([-L + 44, -L + 62], 3.2, WOOD_DARK, 2)
    for side in (-1, 1):
        m += tube([(0, 0, -L + 18), (side * 5, 0, -L + 14), (side * 6, 0, -L + 6), (side * 3, 0, -L + 1)],
                  [1.6, 1.4, 1.2, 0.4], 4, WOOD)
    m += sphere((0, 0, -L + 9), (5.5, 4.5, 9.5), 4, 3, ARCANE, glow=False)
    m += sphere((-1.5, 2.0, -L + 11), (1.8, 1.0, 3.0), 4, 2, ARCANE_LIGHT, glow=True)
    return m


def wand():
    L = 48
    m = shaft(1, -10, 2.3, STRAP)
    m += shaft(-9.5, -13, 3.4, GOLD, 8)
    m += shaft(-13, -L + 10, 1.9, WOOD, r1=1.2)
    m += sphere((0, 0, -L + 6), 5.0, 6, 4, ARCANE)
    m += sphere((-1.5, 2.6, -L + 7.5), 1.4, 4, 2, ARCANE_LIGHT, glow=True)
    return m


def catalyst():
    m = shaft(1, -8, 2.4, STRAP)
    m += column([(-7, 4, 3), (-12, 10, 6), (-14, 11, 6.5)], 6, GOLD)
    m += sphere((0, 0, -28), (12, 8, 15), 6, 4, ARCANE)
    m += sphere((-3, 5.5, -24), (3, 2, 4.5), 4, 2, ARCANE_LIGHT, glow=True)
    return m


def last_rite_sceptre():
    L = 105
    m = shaft(1, -L + 22, 2.2, IVORY)
    m += bands([-8, -38, -68], 3.0, GOLD, 2.4)
    c = -L + 13
    ring_m = Mesh()
    n = 14
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        q = [(12 * math.cos(a0), c + 12 * math.sin(a0)), (12 * math.cos(a1), c + 12 * math.sin(a1)),
             (9 * math.cos(a1), c + 9 * math.sin(a1)), (9 * math.cos(a0), c + 9 * math.sin(a0))]
        ring_m += slab(q, 3.0, GOLD, axis="y", inset=0.0)
    m += ring_m
    m += _sun((0, 0, c), 7.5, DAWN, glow=True)
    m += cone((0, 0, c + 12), (0, 0, c + 17), 2.4, 4, GOLD)
    return m


def _sun(center, r, color, rays=8, thick=2.0, glow=False):
    pts = []
    for k in range(rays * 2):
        a = math.pi * k / rays
        rr = r if k % 2 == 0 else r * 0.6
        pts.append((rr * math.cos(a), rr * math.sin(a)))
    return slab(pts, thick, color, axis="y", inset=0.3, glow=glow).move(*center)


def sunward_seal():
    """A golden ankh held by its middle (the rig's `books`: upright, the
    crossbar in the hand), a sun gem glowing where the arms cross; centered
    on the crossbar."""
    # The loop: a teardrop from the crossbar, narrow at its foot.
    pts = []
    for k in range(19):
        a = 2 * math.pi * k / 18
        pts.append((7.0 * math.sin(a) * (0.55 + 0.45 * (1 - math.cos(a)) / 2), 0, 2 + 9 * (1 - math.cos(a))))
    m = tube(pts, [2.0] * len(pts), 6, GOLD)
    m += tube([(-13, 0, 0), (13, 0, 0)], [2.6, 2.6], 6, GOLD)
    m += cone((-13, 0, 0), (-16, 0, 0), 3.0, 6, GOLD_DARK) + cone((13, 0, 0), (16, 0, 0), 3.0, 6, GOLD_DARK)
    m += tube([(0, 0, 1), (0, 0, -24)], [2.8, 3.6], 6, GOLD)
    m += cone((0, 0, -24), (0, 0, -27), 4.2, 6, GOLD_DARK)
    m += box((0, 0, -10), (5, 4.6, 1.4), GOLD_DARK) + box((0, 0, -17), (5.8, 5, 1.4), GOLD_DARK)
    m += _sun((0, 2.6, 0), 6.0, DAWN, rays=8, thick=1.2, glow=True)
    m += sphere((0, 3.6, 0), 2.2, 6, 2, IVORY, glow=True)
    return m


def penitent_lash():
    """The whip's gold-capped grip; the lash is a chain of points swung by
    the painter (the rig's `dangling`)."""
    m = shaft(1, -14, 2.4, LEATHER)
    m += shaft(2, -1, 3.2, GOLD, 8) + shaft(-13, -16.5, 3.0, GOLD, 8)
    return m


def censer_flail():
    """The flail's gilded handle; its chain swings in the painter and the
    censer is head.png (censer_head)."""
    m = shaft(1, -12, 2.6, WOOD_DARK)
    m += shaft(2, -1, 3.2, GOLD, 8) + shaft(-11, -14, 3.2, GOLD, 8)
    m += box((0, 0, -15.5), (2.0, 0.9, 3.4), IRON)
    return m


def censer_head():
    """A pierced iron censer full of embers, centered on the chain's end."""
    m = cone((0, 0, 11), (0, 0, 14), 2.4, 6, GOLD)
    m += cone((0, 0, 9), (0, 0, 12.5), 5, 8, GOLD)
    m += sphere((0, 0, 0), (12, 11, 12), 8, 5, IRON)
    m += column([(8.6, 9, 9), (10.4, 10, 10)], 8, GOLD)
    for k in range(5):
        a = k * 1.3
        m += sphere((math.cos(a) * 7, 9.6, math.sin(a) * 6), 1.5, 4, 2, EMBER, glow=True)
    return m


def dawnfist_wraps():
    """Hand wraps, worn like a glove (not held: `GLOVES`, drawn over the arm
    as arm.png): cloth round the forearm and over the whole fist, crossing
    bands, a gold knuckle plate and a small golden button on the back of the
    hand (the face toward the viewer, +y)."""
    import human as H
    cloth, cloth_dark = IVORY, "#d6ccb6"
    z = H.FIST_Z
    m = tube([(0, 0, -9.0), (0, 0.2, -17.6)], [4.9, 4.7], 7, cloth)
    # Bands wound round the forearm, alternate tones.
    for k, zz in enumerate((-10.6, -12.8, -15.0)):
        m += column([(zz + 0.9, 5.3, 5.0), (zz - 0.9, 5.4, 5.1)], 7, cloth_dark if k % 2 == 0 else cloth) \
            .rot("x", 10 if k % 2 == 0 else -10, about=(0, 0, zz))
    # The fist, wrapped whole (a little proud of the bare one).
    m += H.fist(cloth, 1.2)
    # Crossing bands over the back of the fist.
    for k, dz in enumerate((-2.4, 0.4, 2.8)):
        m += box((0, 3.2, z + dz), (8.6, 4.8, 1.3), cloth_dark if k % 2 == 0 else cloth, top_scale=(0.95, 0.9)) \
            .rot("z", 8 if k % 2 == 0 else -8, about=(0, 0, z + dz))
    # A gold plate across the knuckles, and the button on the back of the hand.
    m += box((0, 4.9, z - 3.2), (8.4, 1.6, 2.0), GOLD_DARK)
    m += box((0, 5.4, z - 3.2), (7.4, 1.2, 1.2), GOLD)
    m += sphere((0, 5.4, z + 0.8), (3.0, 1.5, 3.0), 8, 3, GOLD_DARK)
    m += sphere((0, 6.2, z + 0.8), (2.2, 1.2, 2.2), 8, 3, GOLD, glow=True)
    return m


def windreaper():
    L = 110
    m = shaft(1, -L + 8, 2.3, "#d8bf92")
    m += bands([-4, -40, -80], 3.0, SAFFRON, 3)
    m += box((0, 0, -L + 12), (6, 5, 9), GOLD)
    pts = [(2, -L + 15), (14, -L + 22), (27, -L + 36), (33, -L + 52), (30, -L + 40), (20, -L + 24), (6, -L + 9)]
    m += slab(pts, 2.4, STEEL, axis="y", inset=0.0)
    m += sphere((-1, 0, -L + 3), 2.0, 5, 3, "#8fd8c8")
    return m


def litany_scroll():
    """An unrolled scroll held up by its top rod, its verses glowing gold;
    held like a book (the rig's `books`), centered, the rod 14 above center."""
    m = tube([(-11, 0, 14), (11, 0, 14)], [2.2, 2.2], 6, WOOD)
    m += sphere((-12, 0, 14), 2.6, 5, 3, GOLD) + sphere((12, 0, 14), 2.6, 5, 3, GOLD)
    sheet = [(-9, 14), (9, 14), (9.5, 0), (9, -14), (-9, -14), (-9.5, 0)]
    m += slab(sheet, 0.8, PARCH, axis="y", inset=0.0).move(0, 1.2, 0)
    for k in range(4):
        w = 12 - (k % 3) * 3
        m += box((-1.5 + (k % 2), 1.9, 9 - k * 4.6), (w, 0.4, 1.2), DAWN if k % 2 == 0 else INK, glow=k % 2 == 0)
    m += _sun((0, 2.0, -8.5), 3.0, GOLD, rays=6, thick=0.6, glow=True)
    m += tube([(-11, 0.6, -15), (11, 0.6, -15)], [2.4, 2.4], 6, PARCH_DARK)
    m += box((6, 2.0, -18.5), (1.6, 0.8, 4), CRIMSON)
    return m.rot("x", 12)


def codex_of_ages():
    """A great tome held open, pages toward the viewer, a rune glowing over
    them; held like a book (the rig's `books`), centered on its spine."""
    m = Mesh()
    for side in (-1, 1):
        page = [(0, -10), (15 * side, -11), (15 * side, 11), (0, 10)]
        cover = [(0, -11.5), (16.5 * side, -12.5), (16.5 * side, 12.5), (0, 11.5)]
        half = slab(cover, 1.6, TOME, axis="y", inset=0.0).move(0, -1.0, 0)
        half += slab(page, 2.0, PARCH, axis="y", inset=0.0).move(0, 0.6, 0)
        for k in range(5):
            half += box((7.5 * side, 1.8, 6 - k * 3.2), (10 - (k % 2) * 3, 0.3, 0.9), INK)
        for z in (-11, 11):
            half += box((15.5 * side, -0.6, z), (3, 2.4, 3), GOLD)
        m += half.rot("z", -20 * side)
    m += tube([(0, -1.2, -12), (0, -1.2, 12)], [2.0, 2.0], 6, TOME)
    m += _sun((0, 4.5, 2), 5.5, ARCANE, rays=4, thick=0.8, glow=True)
    m += sphere((0, 5.0, 2), 1.8, 5, 2, ARCANE_LIGHT, glow=True)
    m += box((3, 1.8, -14), (1.8, 0.8, 6), CRIMSON)
    return m.rot("x", 22)


# --- Ranged ---

# Set while the game's weapon art is rendered: a bow's weapon.png has no
# string, the painter draws it (straight at rest, pulled back in a draw).
STRINGLESS = False


def _bow(height, depth, color, recurve=0.0, grip=STRAP):
    """A bow centered on the hand (the origin), stave across, belly toward +x.
    The string is part of the model (icons), but not of the game's art."""
    pts = []
    n = 12
    for k in range(n + 1):
        t = k / n
        z = (0.5 - t) * height
        x = depth * math.sin(math.pi * t) - depth * 0.55
        tip = abs(t - 0.5) * 2
        if recurve and tip > 0.75:
            x += recurve * (tip - 0.75) * 4
        pts.append((x, 0, z))
    m = tube(pts, [1.4] + [2.2] * (n - 1) + [1.4], 5, color)
    if not STRINGLESS:
        m += tube([(pts[0][0] - 0.5, 0, pts[0][2]), (pts[-1][0] - 0.5, 0, pts[-1][2])], [0.5, 0.5], 4, STRING, )
    m += shaft(5, -5, 2.8, grip, 6).move(depth * 0.45, 0, 0)
    return m


def hunting_bow():
    return _bow(80, 20, WOOD)


def galewing_recurve():
    m = _bow(86, 18, "#d8bf92", recurve=6.0, grip=TEAL)
    for z in (-6, -3):
        m += cone((14, 0, z), (19, 0, z - 4), 1.6, 3, "#efe6d6")
    return m


def wasp_buckler():
    """A small round buckler, centered on the hand: wasp-striped face, a steel
    rim and a spiked boss."""
    m = Mesh()
    n = 16
    R = 18
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        color = "#2a2420" if k % 2 == 0 else "#e0b43c"
        m += slab([(0, 0), (R * math.cos(a0), R * math.sin(a0)), (R * math.cos(a1), R * math.sin(a1))], 2.6,
                  color, axis="y", inset=0.0)
        rim = [(R * math.cos(a0), R * math.sin(a0)), (19.2 * math.cos(a0), 19.2 * math.sin(a0)),
               (19.2 * math.cos(a1), 19.2 * math.sin(a1)), (R * math.cos(a1), R * math.sin(a1))]
        m += slab(rim, 3.4, STEEL_MID, axis="y", inset=0.0)
    m += sphere((0, 1.8, 0), (5, 3, 5), 7, 3, STEEL)
    m += cone((0, 3.4, 0), (0, 8, 0), 1.8, 4, STEEL)
    return m


def round_shield():
    """A big round shield, centered on the hand: crimson and bone quarters,
    an iron rim and a domed boss."""
    m = Mesh()
    n = 24
    R = 30
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        color = CRIMSON if (k // 3) % 2 == 0 else BONE
        m += slab([(0, 0), (R * math.cos(a0), R * math.sin(a0)), (R * math.cos(a1), R * math.sin(a1))], 3.0,
                  color, axis="y", inset=0.0)
        rim = [(R * math.cos(a0), R * math.sin(a0)), (31.5 * math.cos(a0), 31.5 * math.sin(a0)),
               (31.5 * math.cos(a1), 31.5 * math.sin(a1)), (R * math.cos(a1), R * math.sin(a1))]
        m += slab(rim, 4.0, IRON, axis="y", inset=0.0)
        if k % 2 == 0:
            m += box((28.5 * math.cos(a0), 2.2, 28.5 * math.sin(a0)), (1.4, 1.0, 1.4), STEEL)
    m += sphere((0, 2.0, 0), (9, 5, 9), 8, 3, IRON)
    return m



def holy_shield():
    """A big round shield for the Crusader's weapon, centered on the hand: cream and gilded quarters,
    a gold rim and a domed gilded boss (the Round Shield's build, re-toned holy)."""
    m = Mesh()
    n = 24
    R = 30
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        color = BONE if (k // 3) % 2 == 0 else STEEL
        m += slab([(0, 0), (R * math.cos(a0), R * math.sin(a0)), (R * math.cos(a1), R * math.sin(a1))], 3.0,
                  color, axis="y", inset=0.0)
        rim = [(R * math.cos(a0), R * math.sin(a0)), (31.5 * math.cos(a0), 31.5 * math.sin(a0)),
               (31.5 * math.cos(a1), 31.5 * math.sin(a1)), (R * math.cos(a1), R * math.sin(a1))]
        m += slab(rim, 4.0, GOLD, axis="y", inset=0.0)
        if k % 2 == 0:
            m += box((28.5 * math.cos(a0), 2.2, 28.5 * math.sin(a0)), (1.4, 1.0, 1.4), GOLD_DARK)
    m += sphere((0, 2.0, 0), (9, 5, 9), 8, 3, GOLD)
    return m


def bark_shield():
    """A big round bark shield for the Druid's weapon, centered on the hand: bark planks, a mossy rim
    and a knotted wooden boss (the Round Shield's build, re-toned wild)."""
    m = Mesh()
    n = 24
    R = 30
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        color = BARK if (k // 3) % 2 == 0 else BARK_DARK
        m += slab([(0, 0), (R * math.cos(a0), R * math.sin(a0)), (R * math.cos(a1), R * math.sin(a1))], 3.0,
                  color, axis="y", inset=0.0)
        rim = [(R * math.cos(a0), R * math.sin(a0)), (31.5 * math.cos(a0), 31.5 * math.sin(a0)),
               (31.5 * math.cos(a1), 31.5 * math.sin(a1)), (R * math.cos(a1), R * math.sin(a1))]
        m += slab(rim, 4.0, MOSS if k % 3 else WOOD_DARK, axis="y", inset=0.0)
        if k % 2 == 0:
            m += box((28.5 * math.cos(a0), 2.2, 28.5 * math.sin(a0)), (1.4, 1.0, 1.4), LEAF)
    m += sphere((0, 2.0, 0), (9, 5, 9), 8, 3, WOOD_LIGHT)
    return m


# --- The Barbarian's gear tiers: Tribesman (stone and hide), Warlord (the
# War Hammer, Greatmaul and Round Shield above), Bloodbear (claw-banded iron),
# Jotun King (frost-giant bone and glowing runes) ---

STONE = "#8c8a86"
STONE_DARK = "#64625e"
HIDE = "#9a7650"
HIDE_DARK = "#6c4f33"
SINEW = "#d8c49a"
CLAW = "#ece2cc"
BEAR = "#5a3a26"
BEAR_RED = "#9a1c26"
JOTUN_BONE = "#e6e0d0"
JOTUN_BONE_DARK = "#b4ac98"
JOTUN_IRON = "#3c4250"
RIME = "#8fe0f2"
RIME_LIGHT = "#e4fbff"


def _lashed_stone(z, w, h, d, seed):
    """A rough stone head lashed across a haft at height z."""
    m = sphere((0, 0, z), (w / 2, d / 2, h / 2), 7, 3, STONE).jitter(min(w, h) * 0.12, seed)
    m += sphere((w * 0.18, d * 0.12, z - h * 0.1), (w * 0.26, d * 0.42, h * 0.38), 5, 2, STONE_DARK).jitter(0.8, seed + 1)
    for x in (-3.2, 3.2):
        m += box((x, 0, z), (1.6, d * 1.02, h * 1.02), SINEW)
    return m


def stonehead_hammer():
    L = 74
    m = shaft(1, -L + 14, 2.8, WOOD).jitter(0.3, 3)
    m += bands([-5, -8], 3.5, STRAP, 2)
    m += _lashed_stone(-L + 9.5, 30, 15, 13, 41)
    m += tube([(0, 2.8, -L + 16), (1.5, 3.4, -L + 22), (1.0, 3.8, -L + 26)], [0.4] * 3, 3, STRAP)
    m += cone((1.0, 3.8, -L + 25), (1.2, 4.2, -L + 30), 1.1, 3, BONE)
    return m


def stonehead_maul():
    L = 102
    m = shaft(1, -L + 22, 3.4, WOOD_DARK).jitter(0.3, 5)
    m += bands([-7, -11, -32], 4.0, STRAP, 3)
    m += _lashed_stone(-L + 14, 44, 24, 21, 43)
    for z in (-L + 26, -L + 30):
        m += cone((2.0, 3.4, z), (3.4, 4.4, z + 5), 1.2, 3, BONE)
    return m


def hide_shield():
    """A round wooden frame with hide stretched over it, lashed to the rim,
    bone pegs and an ochre-red stripe."""
    m = Mesh()
    n = 16
    R = 27
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        m += slab([(0, 0), (R * math.cos(a0), R * math.sin(a0)), (R * math.cos(a1), R * math.sin(a1))], 2.4,
                  HIDE if k % 2 else "#a67f56", axis="y", inset=0.0)
        rim = [(R * math.cos(a0), R * math.sin(a0)), (29.0 * math.cos(a0), 29.0 * math.sin(a0)),
               (29.0 * math.cos(a1), 29.0 * math.sin(a1)), (R * math.cos(a1), R * math.sin(a1))]
        m += slab(rim, 3.6, WOOD_DARK, axis="y", inset=0.0)
        if k % 2 == 0:
            m += box((27.6 * math.cos(a0), 1.8, 27.6 * math.sin(a0)), (1.0, 1.4, 1.8), SINEW)
    m += slab([(-24, -3), (24, -3), (24, 3), (-24, 3)], 2.6, "#b0342a", axis="y", inset=0.0)
    m += box((0, 1.0, 0), (3.4, 2.6, 46), WOOD_DARK)
    for x in (-14, 14):
        m += cone((x, 1.6, 9), (x, 4.4, 9), 1.2, 3, BONE)
    m += sphere((0, 2.0, 0), (6, 4, 6), 6, 3, HIDE_DARK)
    return m


def _hook(base, pts, r0, color=None, n=5):
    """A big curved claw: a tapering tube from `base` through offsets `pts` to a point."""
    color = color or CLAW
    path = [base] + [(base[0] + p[0], base[1] + p[1], base[2] + p[2]) for p in pts]
    rad = [r0 * (1 - 0.8 * k / len(pts)) for k in range(len(path) - 1)] + [0]
    return tube(path, rad, n, color)


def _claw_head(L, hz, half, r, s, claw_r):
    """Clawband head: dark horn-iron, a red leather binding at the back, three big curved bear claws
    off its back end. s is the scale (1 hammer, 1.4 maul)."""
    IRONB = "#4c4048"
    m = tube([(-half, 0, hz), (half, 0, hz)], [r, r], 8, IRONB, phase=0.5)
    m += tube([(half, 0, hz), (half + 3, 0, hz)], [r, r * 0.72], 8, STEEL_MID, phase=0.5)
    m += tube([(-half - 2, 0, hz), (-half, 0, hz)], [r * 0.7, r], 8, BEAR_RED, phase=0.5)
    m += tube([(-half + 1, 0, hz), (-half + 5.5 * s, 0, hz)], [r + 1.2, r + 1.2], 8, BEAR_RED, phase=0.5)
    # three big claws fanning off the back end, hooking up
    for dz, hook in ((-0.62, 1.2), (0.0, 0.7), (0.62, 0.2)):
        base = (-half, 0, hz + dz * r)
        pts = [(-5 * s, 0, dz * 4 * s), (-9 * s, 0, dz * 6 * s - 2.5 * hook * s), (-12 * s, 0, dz * 8 * s - 7.0 * hook * s)]
        m += _hook(base, pts, claw_r, n=6)
    return m


def _fur_tuft(z, s):
    m = Mesh()
    for k, (x, y, dz, rr) in enumerate(((-4, 0, 0, 5.5), (4, 1, 0.5, 5.0), (0, -3, 0, 4.8), (0, 4, 1, 4.5), (-1, 0, 4, 5.0))):
        m += sphere((x * s, y * s, z + dz * s), (rr * s, rr * s * 0.9, rr * s * 0.9), 5, 2, BEAR if k % 2 else "#7e5638")
    for x in (-5, -1.5, 2, 5):
        m += cone((x * s, 1, z + 4 * s), (x * s * 1.15, 1, z + 10 * s), 1.8 * s, 3, "#7e5638")
    return m.jitter(0.5, 5)


def clawband_hammer():
    L = 80
    m = shaft(1, -L + 18, 3.0, WOOD_DARK)
    m += bands([-6, -9, -12], 3.8, BEAR_RED, 2.4)
    m += _claw_head(L, -L + 11.5, 9, 11.5, 1.0, 4.0)
    m += _fur_tuft(-L + 25, 1.0)
    return m


def clawband_maul():
    L = 106
    m = shaft(1, -L + 30, 3.6, WOOD_DARK)
    m += bands([-8, -12, -16, -30], 4.4, BEAR_RED, 3.4)
    m += _claw_head(L, -L + 18, 13, 17.5, 1.4, 5.6)
    m += _fur_tuft(-L + 37, 1.4)
    return m


def bloodbear_shield():
    """A dark iron shield with a bear pelt rim and three blood-red claw
    slashes across its face."""
    m = Mesh()
    n = 24
    R = 30
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        m += slab([(0, 0), (R * math.cos(a0), R * math.sin(a0)), (R * math.cos(a1), R * math.sin(a1))], 3.0,
                  STEEL_DARK if k % 2 else "#4a4d55", axis="y", inset=0.0)
    m += _fur_rim(R, 33.0, n)
    for k in (-1, 0, 1):
        m += slab([(-15 + k * 8, 17), (-11 + k * 8, 19), (13 + k * 8, -17), (9 + k * 8, -19)], 3.4, BEAR_RED, axis="y",
                  inset=0.0)
    m += sphere((0, 2.2, 0), (8, 5, 8), 8, 3, STEEL_MID)
    for k in range(5):
        a = 2 * math.pi * k / 5
        m += cone((5 * math.cos(a), 3.2, 5 * math.sin(a)), (8 * math.cos(a), 6.0, 8 * math.sin(a)), 1.0, 3, CLAW)
    return m


def _fur_rim(r0, r1, n):
    m = Mesh()
    for k in range(n):
        a = 2 * math.pi * (k + 0.5) / n
        rr = (r0 + r1) / 2
        m += sphere((rr * math.cos(a), 0.6, rr * math.sin(a)), (2.8, 2.4, 2.8), 5, 2, BEAR if k % 2 else "#7e5638")
    return m.jitter(0.4, 7)


FROSTSTONE = "#d4e8f2"
FROSTSTONE_DARK = "#8fb0c4"
RUNE_BLUE = "#3f9cff"


def _big_rune(x, z, h, y):
    """One large glowing rune on a head face at (x, y): a stem with a chevron."""
    m = Mesh()
    t = max(h * 0.13, 1.2)
    m += box((x, y, z), (t, 0.8, h), RUNE_BLUE, glow=True)
    for sg in (-1, 1):
        m += box((x + sg * h * 0.2, y, z - h * 0.2), (t, 0.8, h * 0.45), RUNE_BLUE, glow=True).rot("y", sg * 35) if False else \
            slab([(x, z - h * 0.05), (x + sg * h * 0.38, z - h * 0.4), (x + sg * h * 0.38, z - h * 0.4 + t * 1.4), (x, z - h * 0.05 + t * 1.4)],
                 0.8, RUNE_BLUE, axis="y", inset=0.0, glow=True, center=(0, y, 0))
    return m


def _ice_horn(base, tip, r, bend):
    mid = tuple((base[i] + tip[i]) / 2 + bend[i] for i in range(3))
    return tube([base, mid, tip], [r, r * 0.65, 0], 5, RIME)


def _jotun_head(hz, half, r, s):
    """Pale frost-stone head, big glowing runes on both faces, ice-blue horn spikes at the ends."""
    m = tube([(-half, 0, hz), (half, 0, hz)], [r, r], 8, FROSTSTONE, phase=0.5)
    for sg in (-1, 1):
        m += tube([(sg * half, 0, hz), (sg * (half + 3 * s), 0, hz)], [r, r * 0.74], 8, FROSTSTONE_DARK, phase=0.5)
        m += tube([(sg * (half * 0.55) - 1.2 * s, 0, hz), (sg * (half * 0.55) + 1.2 * s, 0, hz)], [r + 1.0, r + 1.0], 8,
                  JOTUN_IRON, phase=0.5)
        m += _ice_horn((sg * (half + 2 * s), 0, hz - r * 0.15), (sg * (half + 13 * s), 0, hz - r * 0.55 + 3 * s), 4.0 * s,
                       (0, 0, -2.5 * s))
        m += _ice_horn((sg * (half + 2 * s), 0, hz + r * 0.35), (sg * (half + 11 * s), 0, hz + r * 0.95), 3.4 * s,
                       (0, 0, 1.5 * s))
    # runes on the side the camera sees (front and back faces)
    for y in (r + 0.3,):
        m += _big_rune(-half * 0.1, hz + r * 0.2, r * 1.2, y)
    # and on both end faces' edge
    return m


def jotun_rune_hammer():
    """A frost-giant's hammer: a pale frost-stone head with big glowing runes and two ice-blue horn spikes."""
    L = 82
    m = shaft(1, -L + 18, 3.0, JOTUN_IRON)
    m += bands([-5, -9, -13], 3.8, JOTUN_BONE_DARK, 2)
    m += _jotun_head(-L + 11.5, 9, 11.5, 1.0)
    m += box((0, 0, -L + 23), (11, 11, 4), JOTUN_IRON)
    m += cone((0, 0, -L + 25), (0, 0, -L + 30), 3.2, 4, RIME)
    return m


def jotun_rune_maul():
    """A huge frost-stone maul bound in dark iron, big glowing runes and ice-blue horn spikes."""
    L = 110
    m = shaft(1, -L + 30, 3.8, JOTUN_IRON)
    m += bands([-8, -12, -16, -34], 4.6, JOTUN_BONE_DARK, 3)
    m += _jotun_head(-L + 18, 13, 18.5, 1.4)
    m += box((0, 0, -L + 37), (15, 15, 4), JOTUN_IRON)
    return m


def jotun_bulwark():
    """A tall bone-and-iron shield: a giant's skull as its boss, rime in the
    eyes and runes around the rim."""
    m = Mesh()
    n = 10
    R = 32
    pts = [(R * 0.86 * math.cos(2 * math.pi * k / n), R * math.sin(2 * math.pi * k / n)) for k in range(n)]
    for k in range(n):
        a, b = pts[k], pts[(k + 1) % n]
        m += slab([(0, 0), a, b], 3.4, JOTUN_IRON if k % 2 else "#46506a", axis="y", inset=0.0)
        out_a = (a[0] * 1.08, a[1] * 1.08)
        out_b = (b[0] * 1.08, b[1] * 1.08)
        m += slab([a, out_a, out_b, b], 4.4, JOTUN_BONE, axis="y", inset=0.0)
        mid = ((a[0] + b[0]) * 0.47, (a[1] + b[1]) * 0.47)
        m += box((mid[0], 2.2, mid[1]), (2.0, 0.6, 2.0), RIME, glow=True)
    m += sphere((0, 2.6, 2), (10, 6, 11), 8, 3, JOTUN_BONE)
    m += box((0, 6.0, 5), (14, 2.0, 2.6), JOTUN_BONE_DARK)
    for side in (-1, 1):
        m += sphere((side * 3.6, 7.0, 2.0), (2.2, 1.0, 1.8), 5, 2, "#10141c")
        m += sphere((side * 3.6, 7.6, 2.0), (1.0, 0.6, 0.8), 4, 2, RIME, glow=True)
        m += tube([(side * 8, 4.0, 8), (side * 15, 5.0, 14), (side * 17, 5.4, 22)], [3.0, 2.2, 0.0], 5, JOTUN_BONE_DARK)
    for k in range(-2, 3):
        m += cone((k * 2.4, 6.4, -5.5), (k * 2.4, 6.6, -8.5), 0.9, 3, JOTUN_BONE)
    return m


# --- Soldier weapons (docs/design/races.md): crude, chunky and easy to tell
# from the heroes' ---

RUST_IRON = "#7d6a58"
RUST_EDGE = "#b9b2a4"
RAG = "#8a7650"


def goblin_cleaver():
    """A short grip and a broad slab of rusty iron, its edge ground bright."""
    m = shaft(1, -17, 2.2, WOOD_DARK, r1=2.6)
    m += bands([-3, -7, -11], 2.9, RAG, 2)
    m += blade([(-3.5, -16), (-3.5, -45), (4, -49), (12, -46), (13, -29), (9, -16)], 3.2, RUST_IRON, inset=0.3)
    m += blade([(11.2, -29.5), (13.2, -29), (12.2, -45.6), (10.4, -45)], 3.3, RUST_EDGE, inset=0.15)
    m += box((1.5, 0, -27), (3.0, 3.6, 3.0), BLACK)
    return m


def notched_cleaver():
    """A bigger cleaver: a long notched blade and a bone pommel."""
    m = shaft(1, -19, 2.4, WOOD_DARK, r1=2.8)
    m += bands([-4, -8, -12, -16], 3.1, RAG, 2)
    m += sphere((0, 0, 2), (3.4, 3.4, 3.4), 5, 3, BONE)
    m += blade([(-4, -18), (-4, -54), (4, -60), (14, -57), (15, -34), (11, -18)], 3.4, RUST_IRON, inset=0.3)
    m += blade([(13.2, -34.5), (15.4, -34), (14.4, -56.4), (12.4, -55.6)], 3.5, RUST_EDGE, inset=0.15)
    for z in (-26, -35, -44):
        m += cone((15.6, 0, z + 2.2), (11.6, 0, z), 2.0, 3, BLACK)
    m += box((1.0, 0, -30), (3.4, 4.0, 3.4), BLACK)
    return m


def warcleaver():
    """A two-handed war cleaver: a long haft, a huge black blade with a
    bone-spiked spine."""
    L = 100
    m = shaft(1, -L + 36, 2.8, WOOD_DARK, r1=3.2)
    m += bands([-6, -12, -50], 3.6, STRAP, 3)
    m += blade([(-3, -L + 54), (-3, -L + 4), (8, -L), (21, -L + 4), (23, -L + 30), (17, -L + 54)], 4.0, STEEL_DARK,
               inset=0.4)
    m += blade([(21.2, -L + 30.5), (23.4, -L + 30), (22.4, -L + 4.6), (20.2, -L + 4)], 4.1, STEEL, inset=0.15)
    for z in (-L + 46, -L + 34, -L + 22, -L + 10):
        m += cone((-2.5, 0, z), (-9.0, 0, z + 3.0), 2.4, 4, BONE)
    m += sphere((8, 2.2, -L + 28), (3.4, 1.4, 3.6), 5, 3, BONE)
    return m


def scrap_bow():
    """A crude stave lashed from scrap: knotted wood, rag bindings and a
    plate of rusty iron on the grip."""
    m = _bow(76, 17, WOOD_DARK).jitter(0.7, 5)
    for z in (24, -24):
        m += shaft(z + 1.2, z - 1.2, 2.9, RAG, 5).move(-3.2, 0, 0)
    m += box((7.2, 0, 0), (2.8, 4.8, 9.0), RUST_IRON)
    m += box((7.2, 2.6, 0), (1.4, 1.0, 1.4), BLACK)
    return m


def rusted_sword():
    """A short pitted sword: a bent crossguard, a rag-wrapped grip and a
    blade eaten by rust, its edge nicked."""
    m = shaft(1, -12, 2.0, WOOD_DARK, r1=2.2)
    m += bands([-3, -7], 2.5, RAG, 2)
    m += box((0, 0, -12.5), (13, 3.4, 2.4), RUST_IRON)
    m += blade([(-3.2, -13), (-3.0, -42), (0, -50), (3.4, -42), (3.2, -13)], 2.8, RUST_IRON, inset=0.3)
    m += blade([(3.2, -14), (4.0, -26), (3.2, -30), (3.8, -41)], 2.9, RUST_EDGE, inset=0.15)
    return m


def grave_blade():
    """A long grave-robbed sword: a dark pitted blade, a bone crossguard and
    a skull for a pommel."""
    m = shaft(1, -15, 2.2, WOOD_DARK, r1=2.4)
    m += bands([-4, -8, -12], 2.8, RAG, 2)
    m += sphere((0, 0, 2.5), (3.6, 3.2, 3.4), 6, 3, BONE)
    m += box((0, 0, -15.5), (17, 3.8, 2.6), BONE)
    for sx in (-1, 1):
        m += sphere((sx * 8.8, 0, -15.5), (2.2, 2.2, 2.2), 5, 3, BONE)
    m += blade([(-4, -17), (-3.6, -56), (0, -66), (4.2, -56), (4, -17)], 3.2, STEEL_DARK, inset=0.35)
    m += blade([(4, -18), (5, -36), (4.2, -40), (5, -55)], 3.3, RUST_EDGE, inset=0.15)
    for z in (-28, -44):
        m += cone((-4.2, 0, z + 2), (-7.4, 0, z), 1.8, 3, BLACK)
    return m


def bone_halberd():
    """A two-handed halberd lashed from bones: a long haft, an axe blade of
    a great rib and a spike of thigh bone on top."""
    L = 104
    m = shaft(1, -L + 34, 2.6, WOOD_DARK, r1=3.0)
    m += bands([-6, -12, -48], 3.4, RAG, 3)
    m += box((0, 0, -L + 32), (8, 6, 5), BONE)
    m += blade([(2, -L + 30), (12, -L + 34), (22, -L + 22), (21, -L + 6), (12, -L + 12), (2, -L + 16)], 3.6, BONE,
               inset=0.4)
    m += blade([(20.6, -L + 21), (22.6, -L + 20), (21.8, -L + 7), (19.8, -L + 8)], 3.7, IVORY, inset=0.15)
    m += blade([(-2.5, -L + 14), (-12, -L + 22), (-2.5, -L + 28)], 3.0, BONE, inset=0.3)
    m += cone((0, 0, -L + 36), (0, 0, -L - 6), 3.4, 5, BONE)
    m += sphere((0, 0, -L + 35), (3.6, 3.6, 3.0), 5, 3, IVORY)
    return m


def bone_bow():
    """A bow made of a long curved bone, its tips capped with knuckles, strung
    with sinew and bound with rags."""
    m = _bow(76, 17, BONE).jitter(0.5, 7)
    for z in (38, -38):
        m += sphere((-3.0, 0, z), (2.6, 2.6, 2.6), 5, 3, IVORY)
    for z in (22, -22):
        m += shaft(z + 1.2, z - 1.2, 2.9, RAG, 5).move(-3.2, 0, 0)
    m += box((7.2, 0, 0), (2.8, 4.8, 8.0), RAG)
    return m


# The Kingdom's soldiers (Battles, 2026-11-12): bright steel, crimson grips and gold fittings, each the twin of a
# soldier weapon in its moves and numbers (tools/gen_kingdom_soldiers.py), so the castle's men carry their own.
def kingdom_levy_sword():
    """A Levy's short arming sword: a plain straight blade, a crimson-wrapped grip, an iron cross and a gold pommel."""
    m = shaft(1, -12, 2.0, WOOD_DARK, r1=2.2)
    m += bands([-3, -7], 2.5, CRIMSON, 2)
    m += sphere((0, 0, 2.2), (2.6, 2.4, 2.4), 6, 3, GOLD)
    m += box((0, 0, -12.5), (13, 3.4, 2.4), IRON)
    m += blade([(-3.2, -13), (-3.0, -42), (0, -50), (3.4, -42), (3.2, -13)], 2.8, STEEL, inset=0.3)
    m += blade([(-0.6, -14), (-0.5, -42), (0.6, -42), (0.6, -14)], 2.9, STEEL_MID, inset=0.1)
    return m


def kingdom_sergeant_blade():
    """A Sergeant's longsword: a broad steel blade with a fuller, a gold crossguard with flared ends, a crimson grip."""
    m = shaft(1, -15, 2.2, WOOD_DARK, r1=2.4)
    m += bands([-4, -8, -12], 2.8, CRIMSON, 2)
    m += sphere((0, 0, 2.5), (3.4, 3.0, 3.2), 6, 3, GOLD)
    m += box((0, 0, -15.5), (17, 3.8, 2.6), GOLD)
    for sx in (-1, 1):
        m += box((sx * 9.0, 0, -14.6), (2.6, 3.6, 4.0), GOLD_DARK)
    m += blade([(-4, -17), (-3.6, -56), (0, -66), (4.2, -56), (4, -17)], 3.2, STEEL, inset=0.35)
    m += blade([(-0.8, -19), (-0.7, -54), (0.8, -54), (0.9, -19)], 3.3, STEEL_MID, inset=0.1)
    return m


def kingdom_halberd():
    """A Knight's halberd: a long ash haft with crimson bands, a broad steel axe, a back hook and a spike on top."""
    L = 104
    m = shaft(1, -L + 34, 2.6, WOOD, r1=3.0)
    m += bands([-6, -12, -48], 3.4, CRIMSON, 3)
    m += box((0, 0, -L + 32), (8, 6, 5), GOLD)
    m += blade([(2, -L + 30), (12, -L + 34), (22, -L + 22), (21, -L + 6), (12, -L + 12), (2, -L + 16)], 3.6, STEEL,
               inset=0.4)
    m += blade([(20.6, -L + 21), (22.6, -L + 20), (21.8, -L + 7), (19.8, -L + 8)], 3.7, STEEL_MID, inset=0.15)
    m += blade([(-2.5, -L + 14), (-12, -L + 22), (-2.5, -L + 28)], 3.0, STEEL_DARK, inset=0.3)
    m += cone((0, 0, -L + 36), (0, 0, -L - 6), 3.4, 5, STEEL)
    m += sphere((0, 0, -L + 35), (3.6, 3.6, 3.0), 5, 3, GOLD)
    return m


def kingdom_longbow():
    """A Kingdom archer's longbow: yew limbs with gold tips, a crimson-wrapped grip."""
    m = _bow(76, 17, WOOD_LIGHT).jitter(0.4, 5)
    for z in (38, -38):
        m += sphere((-3.0, 0, z), (2.2, 2.2, 2.2), 5, 3, GOLD)
    for z in (22, -22):
        m += shaft(z + 1.2, z - 1.2, 2.9, CRIMSON, 5).move(-3.2, 0, 0)
    m += box((7.2, 0, 0), (2.8, 4.8, 8.0), CRIMSON)
    return m


def orc_hornbow():
    """An orc bow of two curved horns lashed to a grip, tips spiked, bound
    with hide and red war paint."""
    m = _bow(80, 20, "#cdbb97").jitter(0.6, 11)
    for z in (40, -40):
        m += cone((-3.0, 0, z), (-4.4, 0, z + (6 if z > 0 else -6)), 2.0, 4, BLACK)
    for z in (20, -20):
        m += shaft(z + 1.4, z - 1.4, 3.0, LEATHER, 5).move(-3.2, 0, 0)
    m += box((7.2, 0, 0), (3.2, 5.2, 9.0), HIDE_DARK)
    m += box((7.4, 2.6, 0), (1.2, 1.0, 5.0), RED)
    return m


def troll_stakebow():
    """A troll's bow: a whole bent sapling, knotted and mossy, a rock tied to
    the grip for weight."""
    m = _bow(104, 24, BARK_DARK).jitter(1.0, 13)
    for z in (30, -10, -36):
        m += sphere((-2.5, 0, z), (3.4, 3.4, 3.0), 5, 3, MOSS)
    for z in (18, -18):
        m += shaft(z + 1.6, z - 1.6, 3.6, RAG, 5).move(-3.6, 0, 0)
    m += sphere((8.5, 0, 0), (5.0, 4.6, 6.0), 5, 3, STONE)
    return m


def demon_hellbow():
    """A demon's short bow of black horn with ember-red tips and barbed
    limbs, glowing where the string meets the grip."""
    m = _bow(72, 16, BLACK).jitter(0.4, 17)
    for z in (36, -36):
        m += sphere((-3.0, 0, z), (2.4, 2.4, 2.6), 5, 3, EMBER)
    for z in (22, -22):
        m += cone((-2.6, 0, z), (-8.0, 0, z + (4 if z > 0 else -4)), 1.8, 3, CRIMSON)
    m += box((6.8, 0, 0), (2.8, 4.8, 8.0), CRIMSON)
    m += sphere((7.6, 2.0, 0), (1.6, 1.0, 1.6), 4, 3, EMBER)
    return m


def drake_recurve():
    """A dragonkin's recurve of drake bone: a long swept stave, scale plates
    over the grip and golden caps on the tips."""
    m = _bow(78, 17, "#cfd6c0", recurve=7.0).jitter(0.4, 19)
    for z in (39, -39):
        m += sphere((-3.0, 0, z), (2.4, 2.4, 2.4), 5, 3, GOLD_DARK)
    for k, z in enumerate((6, 0, -6)):
        m += box((7.4, 0, z), (3.4, 5.4, 4.6), TEAL if k % 2 == 0 else GOLD_DARK)
    for z in (24, -24):
        m += shaft(z + 1.2, z - 1.2, 2.9, TEAL, 5).move(-3.2, 0, 0)
    return m


# --- The weapons: id -> (builder, canvas (w, h) in screen px, centered) ---

WEAPONS = {
    "club": (club, (30, 66), False),
    "thornroot_cudgel": (thornroot_cudgel, (32, 66), False),
    "spear": (spear, (23, 110), False),
    "elderthorn_spear": (elderthorn_spear, (24, 110), False),
    "war_hammer": (war_hammer, (44, 80), False),
    "greatmaul": (greatmaul, (62, 107), False),
    "sacred_mace": (sacred_mace, (32, 78), False),
    "bloodsand_axe": (bloodsand_axe, (42, 64), False),
    "colosseum_halberd": (colosseum_halberd, (40, 126), False),
    "dawnbreaker": (dawnbreaker, (64, 112), False),
    "gloamfrost_spellblade": (gloamfrost_spellblade, (30, 107), False),
    "rimeblood_kris": (rimeblood_kris, (20, 52), False),
    "kestrel_knives": (kestrel_knives, (20, 55), False),
    "staff": (staff, (28, 103), False),
    "wand": (wand, (18, 50), False),
    "catalyst": (catalyst, (36, 46), False),
    "last_rite_sceptre": (last_rite_sceptre, (32, 107), False),
    "sunward_seal": (sunward_seal, (44, 68), True),
    "penitent_lash": (penitent_lash, (12, 20), False),
    "censer_flail": (censer_flail, (12, 20), False),
    "windreaper": (windreaper, (68, 112), False),
    "litany_scroll": (litany_scroll, (34, 44), True),
    "codex_of_ages": (codex_of_ages, (44, 40), True),
    "hunting_bow": (hunting_bow, (36, 88), True),
    "galewing_recurve": (galewing_recurve, (40, 94), True),
    "wasp_buckler": (wasp_buckler, (42, 42), True),
    "goblin_cleaver": (goblin_cleaver, (30, 60), False),
    "notched_cleaver": (notched_cleaver, (32, 68), False),
    "warcleaver": (warcleaver, (50, 106), False),
    "scrap_bow": (scrap_bow, (36, 84), True),
    "rusted_sword": (rusted_sword, (30, 56), False),
    "grave_blade": (grave_blade, (32, 72), False),
    "bone_halberd": (bone_halberd, (50, 108), False),
    "bone_bow": (bone_bow, (36, 84), True),
    "kingdom_levy_sword": (kingdom_levy_sword, (30, 56), False),
    "kingdom_sergeant_blade": (kingdom_sergeant_blade, (32, 72), False),
    "kingdom_halberd": (kingdom_halberd, (50, 108), False),
    "kingdom_longbow": (kingdom_longbow, (36, 84), True),
    "orc_hornbow": (orc_hornbow, (38, 88), True),
    "troll_stakebow": (troll_stakebow, (46, 112), True),
    "demon_hellbow": (demon_hellbow, (36, 80), True),
    "drake_recurve": (drake_recurve, (40, 88), True),
    "round_shield": (round_shield, (66, 66), True),
    "holy_shield": (holy_shield, (66, 66), True),
    "bark_shield": (bark_shield, (66, 66), True),
    "stonehead_hammer": (stonehead_hammer, (40, 76), False),
    "stonehead_maul": (stonehead_maul, (56, 104), False),
    "hide_shield": (hide_shield, (62, 62), True),
    "clawband_hammer": (clawband_hammer, (50, 86), False),
    "clawband_maul": (clawband_maul, (66, 114), False),
    "bloodbear_shield": (bloodbear_shield, (72, 72), True),
    "jotun_rune_hammer": (jotun_rune_hammer, (56, 86), False),
    "jotun_rune_maul": (jotun_rune_maul, (78, 112), False),
    "jotun_bulwark": (jotun_bulwark, (68, 76), True),
}

# How much of the fighter's turn (from facing south) held weapons and shields
# take in their weapon_<dir>.png; a full turn would show a blade edge on.
FACING_TURN = 0.7

# Shields, strapped to the forearm: tilted a little, centered.
SHIELDS = ("holy_shield", "bark_shield", "round_shield", "hide_shield", "bloodbear_shield", "jotun_bulwark")


# Held like books (the rig's `books`): centered, upright, facing the viewer.
BOOKS = ("litany_scroll", "codex_of_ages", "sunward_seal")
# Books that turn with the fighter (the rig's books with "turns"): also
# rendered from each direction (weapon_<dir>.png), the open face forward.
TURNING_BOOKS = ("codex_of_ages",)

# Worn like gloves, not held: drawn over the arm (arm.png, like an armor
# piece's gloves), with no weapon.png.
GLOVES = {"dawnfist_wraps": dawnfist_wraps}

# Heads of dangling weapons (head.png, centered on the chain's end).
HEADS = {"censer_flail": (censer_head, (30, 32))}


# The other archetypes' gear tier weapons (tier_weapons.py).
import tier_weapons  # noqa: E402

WEAPONS.update(tier_weapons.WEAPONS)
BOOKS += tier_weapons.BOOKS
TURNING_BOOKS += tier_weapons.TURNING_BOOKS
GLOVES.update(tier_weapons.GLOVES)
HEADS.update(tier_weapons.HEADS)

# The goblin bosses' weapons (boss_weapons.py).
import boss_weapons  # noqa: E402

WEAPONS.update(boss_weapons.WEAPONS)

# The Graveyard (skeleton) bosses' weapons (grave_boss_weapons.py).
import grave_boss_weapons  # noqa: E402

WEAPONS.update(grave_boss_weapons.WEAPONS)

# The new races' soldier weapons (race_weapons.py).
import race_weapons  # noqa: E402

WEAPONS.update(race_weapons.WEAPONS)

# The bosses of the dungeons from level 11 to 30 (late_boss_weapons.py).
import late_boss_weapons  # noqa: E402

WEAPONS.update(late_boss_weapons.WEAPONS)

# The other two bosses of each late dungeon (more_boss_weapons.py).
import more_boss_weapons  # noqa: E402

WEAPONS.update(more_boss_weapons.WEAPONS)


def _job(name):
    import gen_lowpoly_art as G
    global STRINGLESS
    fn, (w, h), centered = WEAPONS[name]
    STRINGLESS = True
    try:
        m = fn()
    finally:
        STRINGLESS = False
    if name in SHIELDS:
        m = m.rot("z", 10)
    elif name in BOOKS:
        m = m.rot("z", 8)
    elif not centered:
        m = m.rot("z", TURN).rot("x", -14)
    anchor = (w / 2, h / 2) if centered else (w / 2, 2)
    G.save(render(m, (w, h), anchor, flat=True), "weapons", name, "weapon.png")
    if name in SHIELDS or not centered:
        # Held gear turns with the fighter: the same model turned about its
        # own vertical axis for each drawn facing (weapon_<dir>.png), mirrored
        # like the body. Only part of the fighter's turn, so a blade seen from
        # the side stays readable instead of a bare edge.
        import human as H
        from mesh import YAW
        for d in H.DIRS:
            turn = YAW[d] * FACING_TURN
            if name in SHIELDS:
                f = fn().rot("z", 10 + turn)
            else:
                f = fn().rot("z", TURN + turn).rot("x", -14)
            G.save(render(f, (w, h), anchor, flat=True), "weapons", name, "weapon_%s.png" % d)
    if name in TURNING_BOOKS:
        import human as H
        from mesh import YAW
        book = fn()
        for d in H.DIRS:
            G.save(render(book, (w, h), anchor, yaw=YAW[d], flat=True), "weapons", name, "weapon_%s.png" % d)
    if name in HEADS:
        fn, (w, h) = HEADS[name]
        G.save(render(fn().rot("z", TURN).rot("x", -14), (w, h), (w / 2, h / 2), flat=True), "weapons", name,
               "head.png")


def _glove_job(name):
    import gen_lowpoly_art as G
    import human as H
    G.save(G.render_arm(GLOVES[name]() + H.base_arm().holdout()), "weapons", name, "arm.png")


def jobs(names):
    return [(_job, (n,)) for n in names if n in WEAPONS] + [(_glove_job, (n,)) for n in names if n in GLOVES]

# The Barrowfields bosses' weapons (barrow_boss_weapons.py).
import barrow_boss_weapons  # noqa: E402

WEAPONS.update(barrow_boss_weapons.WEAPONS)

# The orcs' field bosses' and Gor'Thak's weapons (orc_boss_weapons.py).
import orc_boss_weapons  # noqa: E402

WEAPONS.update(orc_boss_weapons.WEAPONS)

# The Deepmoss field bosses' and Ulgrim's weapons (troll_boss_weapons.py).
import troll_boss_weapons  # noqa: E402

WEAPONS.update(troll_boss_weapons.WEAPONS)

# The Ember Marches' bosses and god (ember_boss_weapons.py).
import ember_boss_weapons  # noqa: E402

WEAPONS.update(ember_boss_weapons.WEAPONS)

# The Cinder Spine's field bosses' and Aurelion's weapons (dragonkin_boss_weapons.py).
import dragonkin_boss_weapons  # noqa: E402

WEAPONS.update(dragonkin_boss_weapons.WEAPONS)

# The Scrapmoor's field bosses' weapons and Gorrek's Twin's (goblin_boss_weapons.py).
import goblin_boss_weapons  # noqa: E402

WEAPONS.update(goblin_boss_weapons.WEAPONS)

# The Kingdom's NPCs' tools (npc_tools.py).
import npc_tools  # noqa: E402

WEAPONS.update(npc_tools.WEAPONS)

# The boss uniques' own weapons (unique_weapons.py).
import unique_weapons  # noqa: E402

WEAPONS.update(unique_weapons.WEAPONS)
SHIELDS += unique_weapons.SHIELDS
BOOKS += unique_weapons.BOOKS
