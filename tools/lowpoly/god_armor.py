"""The gods' armor (art pass 2026-11-07, Ricardo: gods "more epic"): four pieces on the humans' sprite contract,
drawn on the god's body and bigger for a god (the unit's size).

  skrabba_*  Skrabba, the Hoard Mother: a crown of gold cart-wheel spokes over a cracked porcelain brow, a gown
             of mauve rags plated with gold and pots on a belly of a body, gold-ringed gauntlets, a heaped
             skirt hemmed with coins

armor.py merges SETS from here.
"""
import math

from boss_armor import *  # noqa: F401,F403 (the helpers, the shapes and the colors)
from boss_armor import BELLY, belly_at, bfront, belly_band, gsk, wide_ring, ragged_skirt, strip

GOLD = "#e3b44c"
GOLD_DARK = "#9b7428"
GOLD_LIGHT = "#f6d97a"
PORCELAIN = "#efe6d2"
PORCELAIN_DARK = "#c9bca2"
CRACK = "#6e5a44"
RAG = "#8a5a74"
RAG_DARK = "#5e3a52"
RAG_LIGHT = "#b07a96"
POT = "#5a5660"
POT_LIGHT = "#85808f"
STEEL_HOARD = "#a9b4c2"
STEEL_HOARD_LIGHT = "#dfe6ee"


def skrabba_crown():
    """A band of gold with tall spokes like a cart wheel's, a pearl on each tip, a cracked porcelain brow plate
    with a gold seam and a big gem set in it."""
    m = Mesh()
    m += wide_ring(hz(6.6), hz(8.4), 1.8, GOLD)
    m += wide_ring(hz(6.4), hz(6.9), 2.1, GOLD_DARK)
    n = 9
    for k in range(n):
        a = 360.0 * k / n
        p = gsk(a, hz(8.4), 1.0)
        tall = 7.0 if k % 3 == 0 else 4.6
        m += cone((p[0], p[1], p[2]), (p[0] * 1.05, p[1] * 1.05, p[2] + tall), 1.1, 4, GOLD_LIGHT if k % 3 == 0 else GOLD)
        m += sphere((p[0] * 1.05, p[1] * 1.05, p[2] + tall + 0.6), (0.9, 0.9, 0.9), 5, 3, PORCELAIN)
    # The porcelain brow plate above the eyes, cracked, with a gold seam of repair.
    m += wide_ring(hz(3.6), hz(5.6), 1.5, PORCELAIN, widen=1.12)
    m += wide_ring(hz(3.4), hz(3.9), 1.7, PORCELAIN_DARK, widen=1.12)
    for a, z in ((-20, 4.6), (12, 4.2), (30, 5.0)):
        p = gsk(a, hz(z), 1.9)
        m += tube([p, (p[0] + 0.8, p[1], p[2] - 1.4), (p[0] - 0.4, p[1], p[2] - 2.4)], [0.28, 0.28, 0.2], 3, GOLD)
    c = gsk(0, hz(4.6), 2.0)
    m += sphere((c[0], c[1] + 0.6, c[2]), (1.8, 1.0, 1.8), 6, 4, "#c4402e", glow=True)
    m += sphere((c[0], c[1] + 0.6, c[2]), (2.3, 0.8, 2.3), 6, 4, GOLD_DARK)
    return m


def skrabba_gown():
    """A broad gown of mauve rags over a heavy body, plated with gold scales and old pots, big pauldrons of
    cart-wheel gold, loops of chain and a great coin for a brooch."""
    m = column(BELLY, 9, RAG)
    m += column([(HIP_Z + 2, 15.4, 11.8, 0, 1.4), (30.5, 18.6, 14.6, 0, 2.6)], 9, RAG_DARK)
    # Gold scale plates down the front.
    for row, z in enumerate((49.0, 44.0, 39.0, 34.0)):
        for x in range(-2 - row % 2, 3 + row % 2):
            xx = x * 4.2 + (2.1 if row % 2 else 0.0)
            if abs(xx) < 14:
                p = bfront(z, 1.3, xx)
                m += box(p, (3.8, 0.8, 3.4), GOLD if (x + row) % 2 == 0 else GOLD_DARK)
    # A pot or two for armor on the belly, and a patch of rag.
    for x, z in ((-9.0, 36.0), (10.0, 42.0)):
        p = bfront(z, 2.6, x)
        m += sphere((p[0], p[1], p[2]), (3.2, 1.8, 3.0), 6, 4, POT)
        m += sphere((p[0] - 0.6, p[1] + 1.2, p[2] + 0.8), (1.0, 0.5, 0.8), 4, 2, POT_LIGHT)
    # Pauldrons: gold plates stacked, wheel-spoked.
    m += pauldron(-1, GOLD_DARK, 1.5, GOLD, layers=3)
    m += pauldron(1, GOLD_DARK, 1.5, GOLD, layers=3)
    for side in (-1, 1):
        for k in range(3):
            m += sphere((side * (SHOULDER_X + 2.0 + k * 2.4), 0.6, SHOULDER_Z + 8.0 - k * 1.5), (1.0, 1.0, 1.0), 4, 2, GOLD_LIGHT)
    # Chains of coins across the chest.
    pts = [bfront(54, 1.8, -10.0), bfront(46, 2.8, -3.0), bfront(38, 3.2, 5.0), bfront(HIP_Z + 5.0, 2.8, 11.0)]
    m += tube(pts, [0.7, 0.7, 0.7, 0.7], 4, GOLD)
    for p in pts[1:]:
        m += sphere((p[0], p[1] + 0.4, p[2]), (1.6, 0.6, 1.6), 5, 3, GOLD_LIGHT)
    m += belly_band(HIP_Z + 0.4, HIP_Z + 3.4, 1.2, GOLD_DARK)
    m += sphere(bfront(HIP_Z + 2.0, 2.8), (4.4, 1.6, 4.4), 7, 4, GOLD)
    m += sphere(bfront(HIP_Z + 2.0, 3.8), (2.2, 0.8, 2.2), 6, 3, "#c4402e", glow=True)
    # A ragged cape of rags down the back.
    for x in (-10.0, -3.0, 4.0, 11.0):
        m += strip(x, -13.5, 56.0, 28.0 - 3.0 * (abs(x) < 5), 6.0, RAG_LIGHT if x > 0 else RAG_DARK, points=2, thick=0.8, seed=int(x))
    # The hoard at her back (art review 2026-11-11, Ricardo: "ok, not as fire"): everything she ever took fans out
    # behind her like a tail, stolen swords and sceptres with a crown hung on the tallest, so her outline is a
    # sunburst of loot before it is a goblin.
    hub = (0.0, -15.0, 40.0)
    for k in range(9):
        a = math.radians(-76.0 + k * 19.0)
        ln = (44.0, 60.0, 52.0, 70.0, 80.0, 64.0, 54.0, 62.0, 42.0)[k]
        ux, uz = math.sin(a), math.cos(a)
        foot = (hub[0] + ux * 8.0, hub[1] - 0.3 * (k % 2), hub[2] + uz * 8.0)
        guard = (hub[0] + ux * 19.0, foot[1], hub[2] + uz * 19.0)
        tip = (hub[0] + ux * ln, foot[1], hub[2] + uz * ln)
        m += tube([foot, guard], [1.3, 1.3], 4, GOLD_DARK)
        m += box(guard, (2.4 + 5.0 * abs(uz), 1.6, 2.4 + 5.0 * abs(ux)), GOLD)
        if k % 4 == 1:  # a sceptre: a gold rod with a red stone
            m += tube([guard, tip], [1.4, 1.4], 4, GOLD)
            m += sphere(tip, (4.2, 2.4, 4.2), 6, 3, "#c4402e", glow=True)
        else:
            m += tube([guard, tip], [3.6, 0.3], 4, STEEL_HOARD if k % 2 == 0 else STEEL_HOARD_LIGHT, squash=0.35)
    top = (hub[0] + math.sin(math.radians(0.0)) * 62.0, hub[1] + 1.0, hub[2] + 64.0)
    m += column([(top[2] - 2.6, 7.0, 3.4, 0, hub[1] + 1.0), (top[2] + 2.6, 7.8, 3.8, 0, hub[1] + 1.0)], 8, GOLD_LIGHT)
    for k in range(5):
        x = -6.4 + k * 3.2
        m += cone((x, hub[1] + 1.0, top[2] + 2.6), (x * 1.15, hub[1] + 1.0, top[2] + 8.5), 1.6, 4, GOLD)
    m += sphere(hub, (10.0, 2.0, 10.0), 9, 3, GOLD_DARK)
    m += sphere((hub[0], hub[1] - 0.2, hub[2]), (6.0, 2.6, 6.0), 8, 3, GOLD)
    return m


def skrabba_gloves():
    """Huge gauntlets of dark mud-rag with gold cuffs and a gold ring on every knuckle."""
    m = arm_sleeve(RAG, (6.6, 5.8))
    m += cuff(-4.5, 6.6, GOLD_DARK, 1.8, 0.5)
    m += forearm(RAG_DARK, (6.2, 5.8))
    m += cuff(-12.4, 6.6, GOLD, 3.0, 1.6)
    m += cuff(-14.0, 7.2, GOLD_DARK, 2.0, 0.6)
    for k in range(6):
        a = math.radians(k * 60)
        m += sphere((7.0 * math.sin(a), 6.6 * math.cos(a), -13.2), (0.9, 0.9, 0.9), 4, 2, GOLD_LIGHT)
    m += fist(RAG_DARK, 1.9)
    for x in (-3.4, -1.1, 1.1, 3.4):
        m += tube([(x, 4.6, FIST_Z + 1.6), (x, 5.6, FIST_Z + 1.6)], [1.0, 1.0], 6, GOLD)
    return m


def skrabba_skirt(frame):
    """A great skirt of mauve rags in layers over the heap of her body, hemmed with a ring of gold coins."""
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 7.2, 6.2, RAG_DARK, z0=HIP_Z - 4.0, z1=KNEE_Z + 2.0)
        shin = Mesh()
        shin += column([(KNEE_Z + 3.2, 5.2, 5.0, x, 0.3), (KNEE_Z - 0.4, 5.4, 5.2, x, 0.3)], 6, GOLD_DARK)
        for j in range(6):
            a = math.radians(j * 60)
            shin += sphere((x + 4.4 * math.sin(a), 3.8 * math.cos(a) + 0.2, ANKLE_Z + 3.0), (1.3, 1.3, 1.3), 4, 2, GOLD)
        return thigh, shin, None
    hips = H.pelvis(RAG, 1.4)
    hips += ragged_skirt(HIP_Z + 3.0, KNEE_Z - 4.0, (13.6, 10.2), (19.0, 15.0), RAG, n=12, depth=6.0, seed=2, rows=3)
    hips += ragged_skirt(HIP_Z + 1.0, KNEE_Z - 8.0, (14.0, 10.6), (18.0, 16.0), RAG_DARK, n=10, depth=5.0, seed=7, cy=-1.6, rows=3)
    # The coin hem: gold discs round the bottom.
    for k in range(14):
        a = math.radians(k * 360.0 / 14)
        hips += sphere((17.8 * math.sin(a), 0.3 + 14.8 * math.cos(a), KNEE_Z - 6.5 + 2.0 * (k % 2)), (1.5, 0.5, 1.5), 5, 3,
                       GOLD if k % 3 else GOLD_LIGHT)
    # The hoard she sits on (art review 2026-11-10): a heap of gold round her feet, pots and a chest corner in it.
    for k in range(22):
        a = math.radians(k * 360.0 / 22 + (k % 3) * 5.0)
        rad = 17.0 + (k * 7 % 5) * 3.2
        hips += sphere((rad * math.sin(a), 0.3 + rad * 0.82 * math.cos(a), 2.0 + (k * 5 % 4) * 1.5), (3.6, 3.4, 2.6), 5, 3,
                       (GOLD, GOLD_DARK, GOLD_LIGHT)[k % 3])
    for a_deg, col in ((35, POT), (200, POT_LIGHT), (290, POT)):
        a = math.radians(a_deg)
        hips += sphere((28.0 * math.sin(a), 0.3 + 22.0 * math.cos(a), 5.0), (4.0, 4.0, 5.0), 6, 3, col)
        hips += sphere((28.0 * math.sin(a), 0.3 + 22.0 * math.cos(a), 10.0), (2.4, 2.4, 1.0), 6, 2, GOLD_LIGHT)
    return legs_piece(frame, per_leg, hips)


SETS = {
    "skrabba": {"helm": ("skrabba_crown", skrabba_crown), "chest": ("skrabba_gown", skrabba_gown),
                "gloves": ("skrabba_gloves", skrabba_gloves), "pants": ("skrabba_skirt", skrabba_skirt)},
}

DYES = {}
HIDE_HAIR = []
