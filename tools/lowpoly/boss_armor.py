"""The goblin bosses' armor (docs/design/races.md, the goblin look): three
sets of four pieces on the humans' sprite contract (the same canvases and
anchors as the soldier sets in armor.py), drawn on goblins and drawn bigger
for a boss.

  warlord_*   Gruk Crown-of-Nails: black iron war plate, a crown of nails, a red war banner
  hexmaster_* Zhog, the frail shaman: tattered purple robes, bone and charms
  bomb_king_* Boom, the fat bomber: scorched leather, bandoliers and a bomb vat

armor.py merges SETS and HIDE_HAIR from here (the helms that cover the hair
go in the rig's hair_hidden_by too).
"""
import math

import numpy as np

from armor import *  # noqa: F401,F403 (the shapes, the colors and the human's measures)
from armor import _cut_front
from mesh import rgb

# --- Warlord Gruk: black iron, rust, bone and war red ---
NAIL = "#8e8e9c"
NAIL_DARK = "#5a5a68"
BANNER = "#9a1f26"
BANNER_DARK = "#6a1519"
SOOT = "#1b1a20"

# --- Hexmaster Zhog: tattered violet, bone, feathers, teal charms ---
HEX = "#5a3a86"
HEX_DARK = "#3a2460"
HEX_LIGHT = "#8a64bc"
HEX_GLOW = "#c49cff"
HEX_TEAL = "#3aa8a0"
HEX_CRIMSON = "#b02a3c"
HEX_FEATHER = "#e9dfc6"
HEX_BONE = "#e8dcc0"
HEX_BONE_DARK = "#bba98a"
HEX_ROPE = "#7a5a3a"
HEX_WRAP = "#cdbf9c"
HEX_WRAP_DARK = "#a39470"

# --- Bomb King Boom: scorched leather, black bombs, brass and fuse sparks ---
BOMB = "#26242a"
BOMB_LIGHT = "#454350"
BRASS = "#d3a23a"
BRASS_DARK = "#8f6a26"
SCORCH = "#3a2a22"
SCORCH_LIGHT = "#5a4030"
HIDE_BROWN = "#8a5a34"
HIDE_DARK = "#5a3a22"
TROUSER = "#7a6a46"
TROUSER_DARK = "#5a4c32"
PATCH_RED = "#9a3a2c"
PATCH_BLUE = "#3e5a78"
SPARK = "#ffb23a"
LENS = "#8fe0d0"
WOODBAND = "#6a4a2c"


# --- Helpers ---

def gsk(angle, z, out=0.0):
    """on_skull for the goblin's head: its skull is drawn 10% wider."""
    x, y, z = on_skull(angle, z, out)
    return (x * 1.1, y, z)


def wide_ring(z0, z1, pad, color, n=12, cy=-0.4, widen=1.1, taper=None):
    """A band round the goblin's head between two heights."""
    rx0, ry0 = H.skull_radius(z0, pad)
    rx1, ry1 = H.skull_radius(z1, pad)
    return column([(z0, rx0 * widen, ry0, 0, cy), (z1, rx1 * widen, ry1, 0, cy)], n, color)


def ragged_skirt(z_top, z_bottom, r_top, r_bottom, color, n=12, depth=4.5, seed=3, cy=0.3, rows=3, back=1.0):
    """A skirt whose hem is cut in uneven rags: a loft flaring downward."""
    levels = [0.0, 0.7, 0.15, 1.0, 0.35, 0.85, 0.05, 0.6, 0.25, 0.95, 0.5, 0.1]
    rings = []
    for i in range(rows + 1):
        t = i / rows
        z = z_top + (z_bottom - z_top) * t
        rx = r_top[0] + (r_bottom[0] - r_top[0]) * t
        ry = r_top[1] + (r_bottom[1] - r_top[1]) * t
        r = ring(0, cy, z, rx, ry, n)
        if i == rows:
            r = [(p[0], p[1] * (back if p[1] < cy else 1.0), p[2] + depth * levels[(k + seed) % len(levels)])
                 for k, p in enumerate(r)]
        rings.append(r)
    return loft(rings, color, cap_bottom=False, cap_top=False).jitter(0.3, seed)


def strip(x, y, z_top, z_bottom, width, color, points=2, thick=0.9, seed=0, lean=0.0):
    """A hanging strip of cloth in the x-z plane at depth y (a banner tail, a
    rag), its bottom cut in points."""
    hw = width / 2
    outline = [(x - hw, z_top), (x + hw, z_top)]
    step = width / points
    for k in range(points):
        cx = x + hw - step * k
        outline += [(cx, z_bottom + 2.4 * ((k + seed) % 2)), (cx - step / 2, z_bottom - 1.8 - 1.4 * ((k + seed) % 3))]
    m = slab(outline, thick, color, axis="y", center=(0, y, 0))
    return m.rot("x", lean, about=(0, y, z_top)) if lean else m


def bomb(center, r, fuse=True, lit=True, color=BOMB, seed=0):
    """A round black bomb with a cap, and a fuse with a spark."""
    cx, cy, cz = center
    m = sphere(center, (r, r, r), 6, 4, color)
    m += sphere((cx - r * 0.35, cy + r * 0.45, cz + r * 0.35), (r * 0.3, r * 0.25, r * 0.3), 4, 2, BOMB_LIGHT)
    if fuse:
        m += column([(cz + r * 0.8, r * 0.38, r * 0.38, cx, cy), (cz + r * 1.2, r * 0.3, r * 0.3, cx, cy)], 5, BRASS_DARK)
        path = [(cx, cy, cz + r * 1.1), (cx + r * 0.3, cy, cz + r * 1.7), (cx + r * 0.9, cy, cz + r * 1.9)]
        m += tube(path, [r * 0.14, r * 0.14, r * 0.12], 4, ROPE_TAN)
        if lit:
            m += sphere((cx + r * 1.0, cy, cz + r * 2.0), (r * 0.34, r * 0.34, r * 0.34), 4, 2, SPARK, glow=True)
    return m


# =====================================================================
# Warlord Gruk Crown-of-Nails
# =====================================================================

def warlord_crown():
    """A crude iron crown: a riveted brow band, a ring of long nails, a strap
    over the crown with more nails, cheek plates and sheaths over the tusks."""
    m = Mesh()
    # The brow band, above the heavy goblin brow, and a dark band under it.
    m += wide_ring(hz(4.0), hz(7.4), 2.3, WAR_IRON_MID)
    m += wide_ring(hz(3.6), hz(4.4), 2.7, WAR_IRON)
    for k in range(9):
        a = -120 + k * 30
        m += sphere(gsk(a, hz(5.7), 2.9), (0.9, 0.9, 0.9), 4, 2, RIVET)
    # The ring of long nails: a flat head at the base and a long spike up and out.
    n = 10
    for k in range(n):
        a = 360.0 * k / n
        front_side = abs(((a + 180) % 360) - 180)
        length = 7.5 + 6.5 * (front_side / 180.0) + (2.2 if k % 2 else 0.0)
        base = gsk(a, hz(7.0), 1.8)
        d = (math.sin(math.radians(a)) * 0.28, math.cos(math.radians(a)) * 0.28 - 0.04, 1.0)
        tip = (base[0] + d[0] * length, base[1] + d[1] * length, base[2] + length)
        m += box((base[0], base[1], base[2] + 0.4), (3.4, 3.4, 1.2), WAR_IRON_MID)
        m += cone((base[0], base[1], base[2] + 0.8), tip, 1.35, 4, NAIL)
    # A strap over the crown, front to back, with its own nails.
    path = [gsk(0, hz(7.0), 2.0), (0, 0.6, SKULL_TOP + 2.6), (0, -5.0, SKULL_TOP + 1.2), gsk(180, hz(5.5), 2.2)]
    m += tube(path, [1.5, 1.7, 1.7, 1.5], 4, WAR_IRON_MID)
    for y, z, ln in ((0.6, SKULL_TOP + 2.6, 8.0), (-2.6, SKULL_TOP + 2.2, 11.0)):
        m += box((0, y, z), (3.0, 3.0, 1.2), WAR_IRON)
        m += cone((0, y, z + 0.5), (0, y - 0.8, z + ln), 1.5, 4, NAIL)
    # Cheek plates hanging from the band beside the eyes (the ears stay out).
    for side in (-1, 1):
        m += box(gsk(side * 60, hz(1.6), 1.6), (1.8, 5.4, 9.5), WAR_IRON).rot("z", -side * 60,
                                                                           about=gsk(side * 60, hz(1.6), 1.6))
        m += sphere(gsk(side * 60, hz(3.4), 3.0), (0.9, 0.9, 0.9), 4, 2, RIVET)
        # The jaw strap, from the band round the chin.
        pts = [gsk(side * 62, hz(-2.0), 1.4), gsk(side * 52, hz(-7.0), 0.9), gsk(side * 26, hz(-11.0), 0.6)]
        m += tube(pts, [0.9, 0.9, 0.9], 4, STRAP)
        # The tusk guard: an iron sheath over each tusk's base with a spiked cap.
        base = gsk(side * 12, hz(-9.4), 0.7)
        m += column([(base[2], 2.0, 1.8, base[0], base[1]), (base[2] + 3.0, 1.6, 1.5, base[0], base[1])], 5, WAR_IRON_MID)
        m += cone((base[0], base[1] + 0.6, base[2] + 2.8), (base[0] + side * 0.4, base[1] + 1.4, base[2] + 5.6), 1.3, 4,
                  NAIL)
    # A red rag knotted at the back.
    m += tube([gsk(180, hz(5.5), 2.6), (3, -13, hz(3.0)), (4, -15, hz(-2.5))], [2.2, 1.9, 0.6], 4, WAR_RED)
    m += tube([gsk(180, hz(5.5), 2.6), (-3, -13, hz(2.0)), (-5, -14, hz(-3.5))], [2.0, 1.7, 0.6], 4, BANNER_DARK)
    return m


def warlord_plate():
    """Black iron war plate: a layered cuirass with a studded belt, two huge
    spiked pauldrons, a spiked collar and a red war banner on a pole down the
    back."""
    m = torso(WAR_IRON, pad=1.9)
    for k in range(3):
        z = HIP_Z + 3.6 + k * 3.5
        m += torso_band(z, z + 2.7, 2.5 - k * 0.15, WAR_IRON_MID if k % 2 else WAR_IRON)
    m += box(front(46, 1.3), (20.0, 3.2, 10.0), WAR_IRON_MID, top_scale=(0.9, 0.6))
    m += box(front(41, 1.1), (13.0, 2.6, 4.4), WAR_IRON, top_scale=(1.2, 1.0))
    # Claw marks in war red across the breastplate.
    for k in (-1, 0, 1):
        m += box(front(46.0, 3.0, k * 4.2), (1.2, 0.7, 11.0), BANNER).rot("y", 18, about=front(46.0, 3.0, k * 4.2))
    # A studded belt with a bone skull buckle.
    m += torso_band(HIP_Z + 0.4, HIP_Z + 3.4, 3.1, STRAP)
    for k in range(9):
        a = math.radians(-100 + k * 25)
        rx, ry = torso_radius(HIP_Z + 2.0, 3.4)
        m += cone((rx * math.sin(a), ry * math.cos(a), HIP_Z + 2.0),
                  ((rx + 1.8) * math.sin(a), (ry + 1.8) * math.cos(a), HIP_Z + 2.4), 0.9, 4, NAIL)
    m += sphere(front(HIP_Z + 1.9, 3.6), (2.8, 1.8, 3.0), 5, 3, BONE)
    # Plated tassets over the hips.
    for side in (-1, 1):
        m += box(front(HIP_Z - 1.5, 2.6, side * 8.2), (7.0, 1.6, 8.0), WAR_IRON_MID).rot(
            "z", -side * 22, about=front(HIP_Z + 2.0, 2.6, side * 8.2))
    # Huge spiked pauldrons.
    for side in (-1, 1):
        m += pauldron(side, WAR_IRON, 1.8, WAR_IRON_MID, layers=3)
        x = side * (SHOULDER_X + 1.8)
        m += cone((x, 0.4, SHOULDER_Z + 7.0), (x + side * 1.5, 0.4, SHOULDER_Z + 20.0), 3.0, 5, NAIL)
        m += cone((x + side * 6.0, 0.4, SHOULDER_Z + 4.0), (x + side * 13.0, 0.4, SHOULDER_Z + 11.0), 2.5, 5, NAIL)
        m += cone((x + side * 8.0, 0.4, SHOULDER_Z - 1.5), (x + side * 16.0, 0.4, SHOULDER_Z + 0.5), 2.2, 5, NAIL)
        m += cone((x - side * 4.0, 6.0, SHOULDER_Z + 4.0), (x - side * 4.0, 13.0, SHOULDER_Z + 8.0), 2.0, 5, NAIL)
    # A spiked iron collar.
    m += column([(SHOULDER_Z + 2.0, 12.0, 8.4, 0, 0), (SHOULDER_Z + 5.0, 8.0, 6.0, 0, 0)], 8, WAR_IRON_MID)
    for k in range(7):
        a = math.radians(-120 + k * 40)
        m += cone((9.6 * math.sin(a), 7.0 * math.cos(a), SHOULDER_Z + 4.0),
                  (11.4 * math.sin(a), 8.4 * math.cos(a), SHOULDER_Z + 9.0), 1.1, 4, NAIL)
    # The war banner: a pole behind the back, a cross bar and a long red
    # cloth with a ragged hem and a bone emblem.
    m += tube([(0, -10.8, 14.0), (0, -10.8, 80.0)], [1.5, 1.4], 5, WAR_IRON_MID)
    m += cone((0, -10.8, 79.5), (0, -10.8, 87.0), 1.8, 5, NAIL)
    m += tube([(-14.5, -10.8, 76.0), (14.5, -10.8, 76.0)], [1.2, 1.2], 4, WAR_IRON_MID)
    for sx in (-1, 1):
        m += cone((sx * 14.0, -10.8, 76.0), (sx * 18.0, -10.8, 76.0), 1.5, 4, NAIL)
    m += strip(0, -11.4, 75.0, 12.0, 25.0, BANNER, points=6, thick=1.0, seed=1)
    m += strip(0, -11.0, 75.0, 52.0, 25.0, BANNER_DARK, points=1, thick=0.8)
    m += sphere((0, -12.4, 58.0), (4.2, 0.9, 4.6), 5, 3, BONE)
    for sx in (-1, 1):
        m += cone((sx * 1.9, -13.0, 60.0), (sx * 2.6, -13.4, 64.0), 0.9, 4, WAR_IRON)
    # Straps holding the pole across the chest.
    m += tube([front(52, 1.6, -9.5), front(40, 2.1, 0.0), front(30, 1.8, 9.0)], [1.3, 1.3, 1.3], 4, STRAP)
    return m


def warlord_gauntlets():
    """Heavy black gauntlets: a spiked elbow, a ridged forearm and a knuckle
    plate with four spikes."""
    m = arm_sleeve(WAR_IRON, (6.8, 5.8))
    m += sphere((0, 1.8, -10.0), (5.4, 4.2, 4.0), 6, 3, WAR_IRON_MID)
    m += cone((0, 5.0, -10.0), (0, 11.5, -9.4), 2.2, 5, NAIL)
    m += cone((-4.4, 3.0, -9.5), (-8.0, 5.4, -8.0), 1.5, 4, NAIL)
    m += forearm(WAR_IRON, (6.2, 5.6))
    for z in (-12.4, -14.8):
        m += cuff(z, 5.9, WAR_IRON_MID, 1.2, 0.4)
    m += cuff(-17.0, 5.6, WAR_IRON_MID, 2.6, 1.0)
    m += fist(WAR_IRON_MID, 1.6)
    m += box((0, 4.8, FIST_Z + 0.6), (8.8, 2.2, 3.2), WAR_IRON)
    for x in (-3.3, -1.1, 1.1, 3.3):
        m += cone((x, 5.6, FIST_Z + 0.6), (x, 9.0, FIST_Z + 1.2), 1.2, 4, NAIL)
    return m


def warlord_greaves(frame):
    """Heavy war greaves: tassets, thick thigh guards, spiked knee cops, shin
    plates and iron boots with toe spikes."""
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 7.6, 6.2, WAR_IRON) + thigh_tube(side, 8.0, 6.7, WAR_IRON_MID, z0=HIP_Z - 3,
                                                                    z1=HIP_Z - 9)
        knee = sphere((x, 3.6, KNEE_Z + 0.5), (5.4, 3.6, 4.4), 6, 3, WAR_IRON_MID)
        knee += cone((x, 6.6, KNEE_Z + 0.5), (x, 12.4, KNEE_Z + 1.4), 2.0, 5, NAIL)
        knee += cone((x + side * 4.0, 5.0, KNEE_Z + 2.5), (x + side * 8.0, 8.0, KNEE_Z + 5.0), 1.4, 4, NAIL)
        shin = shin_tube(side, 6.4, 5.2, WAR_IRON) + knee
        shin += box((x, 4.2, KNEE_Z - 5), (7.0, 2.4, 8.0), WAR_IRON_MID, top_scale=(0.8, 1.0))
        for z in (KNEE_Z - 3.0, KNEE_Z - 7.5):
            shin += sphere((x, 5.8, z), (0.9, 0.9, 0.9), 4, 2, RIVET)
        foot = boot_mesh(WAR_IRON, (10.0, 13.4, 7.0), toe=WAR_IRON_MID)
        foot += cone((0, 8.4, -1.0), (0, 13.0, -0.4), 1.8, 4, NAIL)
        foot += box((0, 0.6, 2.4), (9.8, 6.0, 1.6), WAR_IRON_MID)
        return thigh, shin, foot
    hips = H.pelvis(WAR_IRON, 1.8)
    for side in (-1, 0, 1):
        hips += box((side * 8.2, 6.8 if side == 0 else 5.0, HIP_Z - 1.5), (8.2, 2.4, 9.4), WAR_IRON_MID).rot(
            "x", 8, about=(0, 4, HIP_Z + 2))
    hips += box((0, 7.6, HIP_Z - 4.5), (6.0, 1.0, 11.0), BANNER_DARK)
    return legs_piece(frame, per_leg, hips)


# =====================================================================
# Hexmaster Zhog
# =====================================================================

def hexmaster_hood():
    """A tall hood bent over like a hooked claw, open at the face: a bone
    skull mask on the brow, feathers, dangling charms and bone beads."""
    rx, ry = H.skull_radius(hz(0), 2.6)
    rings = [ring(0, -1.0, NECK_Z - 2, 12.8, 9.2, 10), ring(0, -1.4, hz(-6), (rx + 0.8) * 1.1, ry + 0.5, 10),
             ring(0, -0.8, hz(3), (rx + 0.5) * 1.1, ry + 0.3, 10), ring(0, -1.6, hz(10), (rx - 1.6) * 1.1, ry - 1.4, 10)]
    m = loft(rings, HEX, cap_bottom=False, cap_top=False)
    m = _cut_front(m, hz(-6.5), hz(5.5), 56).jitter(0.25, 5)
    # The tall bent peak: up, then hooking back and down.
    path = [(0, -1.6, hz(9.0)), (0, -2.2, hz(16.0)), (0, -4.0, hz(23.0)), (0, -9.5, hz(28.5)), (0, -16.5, hz(26.5)),
            (0, -20.0, hz(21.0))]
    m += tube(path, [(rx - 1.4) * 1.0, 5.6, 4.0, 3.0, 1.8, 0.0], 7, HEX).jitter(0.25, 8)
    # A darker rim folded round the face opening.
    for side in (-1, 1):
        m += tube([gsk(side * 58, hz(5.6), 3.0), gsk(side * 62, hz(0.0), 3.0), gsk(side * 66, hz(-6.2), 3.0)],
                  [1.5, 1.6, 1.4], 4, HEX_DARK)
    m += tube([gsk(-56, hz(5.8), 3.0), gsk(-28, hz(6.2), 3.2), gsk(0, hz(6.4), 3.3), gsk(28, hz(6.2), 3.2),
               gsk(56, hz(5.8), 3.0)], [1.4] * 5, 4, HEX_DARK)
    # A bone skull mask resting on the brow of the hood.
    c = gsk(0, hz(9.6), 3.4)
    m += sphere((c[0], c[1], c[2]), (4.6, 2.8, 4.4), 6, 4, HEX_BONE)
    m += box((c[0], c[1] + 1.0, c[2] - 4.4), (4.4, 2.2, 2.6), HEX_BONE_DARK)
    for sx in (-1, 1):
        m += sphere((c[0] + sx * 2.0, c[1] + 2.2, c[2] + 0.3), (1.2, 0.7, 1.4), 4, 2, SOOT)
        m += sphere((c[0] + sx * 2.0, c[1] + 2.5, c[2] + 0.2), (0.5, 0.3, 0.6), 3, 2, HEX_GLOW, glow=True)
    m += box((c[0], c[1] + 2.4, c[2] - 2.1), (0.8, 0.6, 1.4), SOOT)
    # Horns of bone on the mask.
    for sx in (-1, 1):
        m += tube([(c[0] + sx * 3.4, c[1] + 0.4, c[2] + 2.5), (c[0] + sx * 6.4, c[1], c[2] + 5.0),
                   (c[0] + sx * 7.0, c[1] - 0.4, c[2] + 9.0)], [1.4, 1.1, 0.0], 4, HEX_BONE)
    # Feathers at the back and sides of the hood, dyed teal, crimson and white.
    feathers = [(125, 8.5, HEX_FEATHER, 15.0), (155, 11.0, HEX_TEAL, 17.0), (-125, 8.5, HEX_CRIMSON, 15.0),
                (-155, 11.0, HEX_FEATHER, 17.0), (180, 12.5, HEX_CRIMSON, 18.0)]
    for ang, z, color, ln in feathers:
        base = gsk(ang, hz(z), 2.8)
        a = math.radians(ang)
        out = (math.sin(a), math.cos(a))
        tip = (base[0] + out[0] * ln * 0.55, base[1] + out[1] * ln * 0.55 - 2.0, base[2] + ln * 0.75)
        mid = ((base[0] + tip[0]) / 2 + out[0] * 1.2, (base[1] + tip[1]) / 2, (base[2] + tip[2]) / 2 + 1.0)
        m += tube([base, mid, tip], [0.9, 2.6, 0.0], 4, color, squash=0.35)
    # Charms hanging from the rim on cords: bone beads, a teal stone, a crimson one.
    for side in (-1, 1):
        for j, (ang, drop, color) in enumerate(((60, 11.0, HEX_TEAL), (68, 9.0, HEX_BONE), (75, 13.0, HEX_CRIMSON))):
            top = gsk(side * ang, hz(-2.2 - j * 0.6), 3.0)
            bottom = (top[0] + side * 1.0, top[1] + 0.8, top[2] - drop * 0.9)
            m += tube([top, bottom], [0.35, 0.35], 3, STRAP)
            m += sphere(bottom, (1.5, 1.2, 1.7), 4, 3, color, glow=(color == HEX_TEAL))
            m += sphere((top[0] + side * 0.4, top[1] + 0.3, top[2] - 3.6), (1.0, 1.0, 1.0), 4, 2, HEX_BONE)
    return m


def hexmaster_robe():
    """A tattered violet robe: a ragged skirt and rags, a patchwork shawl, a
    rope belt with hanging bone talismans and a necklace of tiny skulls."""
    m = torso(HEX, pad=0.5)
    # Ragged skirt in two layers, the back layer longer.
    m += ragged_skirt(HIP_Z + 4, 15.0, (12.2, 8.6), (14.8, 11.6), HEX, n=12, depth=6.0, seed=1, back=1.1)
    m += ragged_skirt(HIP_Z + 1, 12.0, (12.6, 9.0), (14.0, 13.0), HEX_DARK, n=10, depth=5.0, seed=5, cy=-1.4)
    # Dark patches sewn on.
    m += box(front(38, 1.2, -4.5), (5.0, 0.9, 6.0), HEX_DARK).rot("y", 8, about=front(38, 1.2, -4.5))
    m += box(front(32, 1.4, 5.0), (4.6, 0.9, 5.2), HEX_LIGHT)
    # A shawl of rags over the shoulders.
    m += column([(SHOULDER_Z + 0.5, 14.6, 9.0, 0, 0), (SHOULDER_Z + 3.5, 11.2, 7.6, 0, 0),
                 (SHOULDER_Z + 5.0, 6.0, 4.8, 0, -0.6)], 9, HEX_DARK)
    for k in range(8):
        a = math.radians(-135 + k * 38)
        m += cone((13.4 * math.sin(a), 8.0 * math.cos(a), SHOULDER_Z + 0.8),
                  (14.6 * math.sin(a), 8.6 * math.cos(a), SHOULDER_Z - 5.0 - 2.4 * (k % 3)), 2.6, 3, HEX_DARK, squash=0.5)
    # A rope belt with a skull and hanging charms.
    m += torso_band(HIP_Z + 2.0, HIP_Z + 4.2, 2.1, HEX_ROPE)
    m += sphere(front(HIP_Z + 3.1, 2.8), (2.4, 1.6, 2.6), 5, 3, HEX_BONE)
    for k, (x, ln, color) in enumerate(((-8.0, 9.0, HEX_TEAL), (-4.5, 6.0, HEX_BONE), (4.5, 7.5, HEX_CRIMSON),
                                         (8.0, 10.0, HEX_BONE))):
        top = front(HIP_Z + 2.4, 2.4, x)
        bot = (top[0], top[1] + 0.4, top[2] - ln)
        m += tube([top, bot], [0.4, 0.4], 3, STRAP)
        if color == HEX_BONE:
            m += box(bot, (2.6, 1.0, 3.6), HEX_BONE, top_scale=(0.8, 1.0))
            m += box((bot[0], bot[1] + 0.6, bot[2] + 0.4), (0.7, 0.4, 1.8), HEX_GLOW, glow=True)
        else:
            m += sphere(bot, (1.6, 1.2, 1.8), 4, 3, color, glow=(color == HEX_TEAL))
    # A necklace: a swag of cord over the chest with tiny skulls and a big talisman.
    path = [front(53, 2.0, -8.0), front(46.5, 2.6, -4.0), front(43.0, 2.9, 0.0), front(46.5, 2.6, 4.0),
            front(53, 2.0, 8.0)]
    m += tube(path, [0.7] * 5, 4, HEX_ROPE)
    for x, z in ((-6.5, 49.5), (-3.2, 45.2), (3.2, 45.2), (6.5, 49.5)):
        p = front(z, 3.2, x)
        m += sphere(p, (1.5, 1.1, 1.5), 5, 3, HEX_BONE)
        m += sphere((p[0], p[1] + 0.8, p[2] - 0.2), (0.35, 0.3, 0.4), 3, 2, SOOT)
    p = front(40.5, 3.3, 0.0)
    m += box(p, (4.4, 1.2, 5.4), HEX_BONE, top_scale=(0.9, 1.0))
    m += sun((p[0], p[1] + 0.7, p[2] + 0.2), 1.6, HEX_GLOW, rays=4).recolor(HEX_GLOW)
    # The back: a big bone skull talisman, rag tails and strings of beads.
    m += sphere((0, -9.6, 41.0), (4.6, 1.8, 4.8), 6, 4, HEX_BONE)
    m += box((0, -10.6, 37.0), (4.0, 1.6, 2.4), HEX_BONE_DARK)
    for sx in (-1, 1):
        m += sphere((sx * 2.0, -11.2, 41.8), (1.2, 0.6, 1.4), 4, 2, SOOT)
        m += sphere((sx * 2.0, -11.5, 41.7), (0.5, 0.3, 0.6), 3, 2, HEX_GLOW, glow=True)
    m += tube([(-12.0, -6.0, 47.0), (-9.0, -10.4, 44.0), (0, -11.4, 46.5), (9.0, -10.4, 44.0), (12.0, -6.0, 47.0)],
              [0.7] * 5, 4, HEX_ROPE)
    for x, ln, color in ((-8.0, 12.0, HEX_TEAL), (-3.5, 9.0, HEX_BONE), (3.5, 13.0, HEX_CRIMSON), (8.0, 10.0, HEX_BONE)):
        m += tube([(x, -10.0, 44.0), (x, -10.8, 44.0 - ln)], [0.35, 0.35], 3, STRAP)
        m += sphere((x, -10.8, 44.0 - ln), (1.6, 1.2, 1.8), 4, 3, color, glow=(color == HEX_TEAL))
    m += strip(-5.0, -9.8, 30.0, 16.0, 5.0, HEX_DARK, points=2, thick=0.8, seed=2)
    m += strip(5.0, -9.8, 28.0, 14.0, 5.0, HEX_LIGHT, points=2, thick=0.8, seed=1)
    # Bone talismans on strings from the shawl's edge.
    for side in (-1, 1):
        top = (side * 13.5, 2.0, SHOULDER_Z - 3.0)
        m += tube([top, (side * 14.4, 3.0, SHOULDER_Z - 11.0)], [0.4, 0.4], 3, STRAP)
        m += box((side * 14.4, 3.0, SHOULDER_Z - 12.5), (2.2, 1.0, 3.2), HEX_BONE, top_scale=(0.8, 1.0))
    return m


def hexmaster_wraps():
    """Bandaged hands: a ragged violet sleeve to the elbow, bandages in bands
    down the forearm and fist, bone bead bracelets and a charm on a cord."""
    m = tube([(0, 0, 1.8), (0, 0, -8.5)], [5.9, 6.2], 6, HEX)
    m += column([(-8.6, 6.4, 5.8), (-10.6, 6.6, 6.0)], 6, HEX_DARK)
    for k, a in enumerate(range(0, 360, 60)):
        r = math.radians(a)
        m += cone((6.0 * math.sin(r), 5.6 * math.cos(r), -9.5), (6.2 * math.sin(r), 5.8 * math.cos(r), -12.8 - (k % 2) * 1.4),
                  1.7, 3, HEX_DARK, squash=0.6)
    # Bandages: bands round the forearm with gaps, a diagonal wrap, creases on the fist.
    for z0, z1 in ((-10.6, -12.4), (-13.0, -15.0), (-15.6, -17.4)):
        m += tube([(0, 0, z0), (0, 0.2, z1)], [5.1, 4.95], 6, HEX_WRAP)
    m += tube([(-4.6, 0.6, -10.8), (3.2, 4.0, -13.6), (-3.0, 3.2, -16.4)], [0.8, 0.8, 0.8], 4, HEX_WRAP_DARK)
    m += fist(HEX_WRAP, 0.6)
    for dz in (-1.8, 0.4, 2.6):
        m += box((0, 0.8, FIST_Z + dz), (8.4, 7.6, 0.7), HEX_WRAP_DARK)
    m += box((0, 4.6, FIST_Z + 0.8), (6.4, 0.7, 5.2), HEX_WRAP_DARK)
    # Bone bead bracelet and a charm on a cord.
    for k in range(6):
        a = math.radians(k * 60)
        m += sphere((5.2 * math.sin(a), 4.8 * math.cos(a), -11.4), (1.0, 1.0, 1.0), 4, 2, HEX_BONE)
    m += tube([(4.6, 3.0, -12.0), (5.4, 4.6, -16.0)], [0.4, 0.4], 3, STRAP)
    m += sphere((5.4, 4.8, -17.0), (1.6, 1.2, 1.8), 4, 3, HEX_TEAL, glow=True)
    return m




def hexmaster_skirt(frame):
    """A ragged violet skirt over bare legs, bone anklets, bandaged knees."""
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 6.4, 5.4, HEX_DARK, z0=HIP_Z - 4.0, z1=KNEE_Z + 2.0)
        shin = Mesh()
        # A bandage round each knee, hanging rags below it.
        shin += column([(KNEE_Z + 3.2, 4.9, 4.7, x, 0.3), (KNEE_Z - 0.4, 5.1, 4.9, x, 0.3)], 6, HEX_WRAP)
        shin += column([(KNEE_Z - 0.8, 4.4, 4.2, x, 0.3), (KNEE_Z - 2.4, 4.5, 4.3, x, 0.3)], 6, HEX_WRAP_DARK)
        for k in range(3):
            shin += cone((x + (k - 1) * 2.2, 3.2, KNEE_Z - 2.5), (x + (k - 1) * 2.4, 3.6, KNEE_Z - 8.5 - k % 2 * 2), 1.1, 3,
                         HEX_DARK, squash=0.5)
        # Bone anklets: rings of beads.
        for z in (ANKLE_Z + 3.4, ANKLE_Z + 1.6):
            for j in range(6):
                a = math.radians(j * 60)
                shin += sphere((x + 3.8 * math.sin(a), 3.4 * math.cos(a) + 0.2, z), (1.15, 1.15, 1.15), 4, 2, HEX_BONE)
        shin += sphere((x + 3.6, 2.4, ANKLE_Z + 4.4), (0.9, 0.9, 0.9), 4, 2, HEX_TEAL, glow=True)
        return thigh, shin, None
    hips = H.pelvis(HEX, 1.0)
    hips += ragged_skirt(HIP_Z + 3.0, KNEE_Z - 2.0, (12.6, 9.2), (14.6, 12.0), HEX, n=12, depth=6.0, seed=2, rows=3)
    hips += ragged_skirt(HIP_Z + 1.0, KNEE_Z - 6.0, (13.0, 9.6), (14.0, 13.0), HEX_DARK, n=10, depth=5.0, seed=7,
                         cy=-1.6, rows=3)
    for x in (-5.0, 4.0):
        hips += strip(x, 9.4, HIP_Z - 1.0, KNEE_Z - 7.0, 3.6, HEX_LIGHT, points=1, thick=0.7, seed=int(x))
    hips += box((-8.0, 9.2, HIP_Z - 2.0), (3.6, 0.9, 4.2), HEX_DARK)
    hips += sphere((7.5, 9.6, KNEE_Z + 3.0), (1.5, 1.0, 1.8), 4, 3, HEX_BONE)
    return legs_piece(frame, per_leg, hips)


# =====================================================================
# Bomb King Boom
# =====================================================================

def bomb_king_crown():
    """A small gold crown made of bomb casings: a band with round black bombs
    for its points and one lit fuse, and goggles over the eyes."""
    m = Mesh()
    # The gold band, and a leather strap for the goggles round the back of the head.
    m += wide_ring(hz(6.6), hz(8.4), 1.7, BRASS)
    m += wide_ring(hz(6.4), hz(6.9), 2.0, BRASS_DARK)
    m += tube([gsk(a, hz(0.8), 1.8) for a in (-34, -70, -110, -150, 180, 150, 110, 70, 34)], [1.0] * 9, 4, HIDE_DARK)
    n = 8
    for k in range(n):
        a = 360.0 * k / n
        p = gsk(a, hz(8.4), 1.0)
        r = 1.9 if k % 2 == 0 else 1.6
        c = (p[0], p[1], p[2] + r * 0.7)
        m += sphere(c, (r, r, r), 6, 3, BOMB)
        m += sphere((c[0] - r * 0.3, c[1] + r * 0.4, c[2] + r * 0.4), (r * 0.28, r * 0.25, r * 0.28), 4, 2, BOMB_LIGHT)
        m += column([(c[2] + r * 0.7, r * 0.5, r * 0.5, c[0], c[1]), (c[2] + r * 1.1, r * 0.42, r * 0.42, c[0], c[1])], 5,
                    BRASS)
        if k != 0:
            m += tube([(c[0], c[1], c[2] + r * 1.05), (c[0] + 0.3, c[1], c[2] + r * 1.7)], [0.3, 0.2], 3, ROPE_TAN)
    # The big front bomb with the lit fuse, a spark on its tip.
    c = gsk(0, hz(8.4), 1.2)
    m += sphere((c[0], c[1] + 0.4, c[2] + 3.0), (3.0, 2.8, 3.0), 6, 4, BOMB)
    m += sphere((c[0] - 1.0, c[1] + 2.3, c[2] + 4.2), (0.8, 0.6, 0.9), 4, 2, BOMB_LIGHT)
    m += column([(c[2] + 5.4, 1.2, 1.2, c[0], c[1] + 0.4), (c[2] + 6.4, 1.0, 1.0, c[0], c[1] + 0.4)], 5, BRASS)
    path = [(c[0], c[1] + 0.4, c[2] + 6.2), (c[0] + 1.0, c[1] + 0.4, c[2] + 9.6), (c[0] + 3.4, c[1] + 0.4, c[2] + 11.0),
            (c[0] + 5.0, c[1] + 0.4, c[2] + 10.0)]
    m += tube(path, [0.55, 0.55, 0.5, 0.45], 4, ROPE_TAN)
    m += sphere((c[0] + 5.4, c[1] + 0.4, c[2] + 9.8), (1.5, 1.5, 1.5), 4, 2, SPARK, glow=True)
    m += sphere((c[0] + 5.8, c[1] + 0.4, c[2] + 10.2), (0.8, 0.8, 0.8), 4, 2, "#fff0b0", glow=True)
    # The goggles: brass rims round big lenses over the eyes, joined at the nose.
    for side in (-1, 1):
        p = gsk(side * 27, hz(0.3), 1.4)
        rim = tube([(p[0], p[1] + 0.2, p[2]), (p[0], p[1] + 1.8, p[2])], [4.4, 4.4], 8, BRASS)
        m += rim.rot("z", -side * 27, about=(p[0], p[1], p[2]))
        lens = tube([(p[0], p[1] + 1.3, p[2]), (p[0], p[1] + 2.4, p[2])], [3.4, 3.4], 8, LENS, glow=True)
        m += lens.rot("z", -side * 27, about=(p[0], p[1], p[2]))
        m += sphere((p[0] + side * 0.6, p[1] + 2.7, p[2] + 1.0), (0.9, 0.5, 0.9), 4, 2, "#e8fffa", glow=True)
    m += tube([gsk(-14, hz(0.4), 2.4), (0, 3.6 + 9.0, hz(0.9)), gsk(14, hz(0.4), 2.4)], [0.9, 0.9, 0.9], 4, BRASS_DARK)
    return m


# The Bomb King's torso: wider and deeper than a human's, and a belly that sags
# over the belt: (z, rx, ry, cx, cy).
BELLY = [(HIP_Z + 2, 15.0, 11.4, 0, 1.4), (31.5, 18.2, 14.2, 0, 2.6), (36.0, 18.6, 13.8, 0, 2.4),
         (43.0, 18.0, 11.6, 0, 1.4), (SHOULDER_Z, 16.2, 9.4, 0, 0.4), (53.0, 11.6, 7.2, 0, 0)]


def belly_at(z, pad=0.0):
    for a, b in zip(BELLY, BELLY[1:]):
        if a[0] <= z <= b[0]:
            t = (z - a[0]) / (b[0] - a[0])
            return tuple(a[i] + (b[i] - a[i]) * t for i in range(1, 5))
    s = BELLY[0] if z < BELLY[0][0] else BELLY[-1]
    return s[1:]


def bfront(z, pad=0.0, cx=0.0):
    """A point on the belly's front surface at height z, `cx` along it."""
    rx, ry, ccx, ccy = belly_at(z)
    k = max(0.0, 1.0 - (cx / rx) ** 2) ** 0.5
    return (cx, ccy + (ry + pad) * k, z)


def belly_band(z0, z1, pad, color, n=9):
    rx0, ry0, _, cy0 = belly_at(z0)
    rx1, ry1, _, cy1 = belly_at(z1)
    return column([(z0, rx0 + pad, ry0 + pad, 0, cy0), (z1, rx1 + pad, ry1 + pad, 0, cy1)], n, color)


def bomb_king_vest():
    """A barrel-chested leather vest over a big belly, scorched and patched:
    a bandolier of round black bombs, a studded belt with a bomb buckle and a
    bomb vat strapped to the back with a lit fuse."""
    m = column(BELLY, 9, HIDE_BROWN)
    m += column([(HIP_Z + 2, 15.4, 11.8, 0, 1.4), (30.5, 18.6, 14.6, 0, 2.6)], 9, HIDE_DARK)
    # Scorch marks.
    for x, z, w, h in ((-8.0, 38.0, 6.0, 5.0), (9.0, 33.0, 5.0, 6.0), (3.0, 46.0, 4.0, 3.0)):
        m += box(bfront(z, 0.9, x), (w, 0.8, h), SCORCH).rot("y", 12, about=bfront(z, 0.9, x))
    # A leather front with a seam and lacing.
    m += tube([bfront(53, 1.2), bfront(36, 1.6), bfront(HIP_Z + 3.5, 1.4)], [0.8, 0.8, 0.8], 4, STRAP)
    for k in range(5):
        z = 48.0 - k * 3.4
        m += box(bfront(z, 1.2), (4.4, 0.7, 0.8), LEATHER_LIGHT)
    # Leather pauldrons, one burnt black, with brass studs.
    m += pauldron(-1, HIDE_DARK, 1.2, HIDE_BROWN, layers=2)
    m += pauldron(1, SCORCH, 1.2, SCORCH_LIGHT, layers=2)
    for side in (-1, 1):
        for k in range(3):
            m += sphere((side * (SHOULDER_X + 2.0 + k * 2.4), 0.4, SHOULDER_Z + 6.8 - k * 1.4), (0.9, 0.9, 0.9), 4, 2, BRASS)
    # The bandolier: a strap from the right shoulder down to the left hip,
    # with round bombs in loops.
    pts = [bfront(54, 1.6, -9.5), bfront(46, 2.6, -5.0), bfront(36, 3.4, 4.0), bfront(HIP_Z + 5.0, 2.6, 12.0)]
    m += tube(pts, [1.7, 1.7, 1.7, 1.7], 4, STRAP)
    for k, (z, x) in enumerate(((48.0, -6.0), (42.5, -1.0), (36.5, 4.0), (30.5, 9.0))):
        p = bfront(z, 3.8, x)
        m += bomb((p[0], p[1] + 0.8, p[2] + 0.4), 3.6, fuse=True, lit=(k == 2), seed=k)
    # A belt with a big brass bomb buckle.
    m += belly_band(HIP_Z + 0.4, HIP_Z + 3.6, 1.2, STRAP)
    for k in range(9):
        ang = math.radians(-100 + k * 25)
        rx, ry, _, cy = belly_at(HIP_Z + 2.0)
        m += sphere(((rx + 1.6) * math.sin(ang), cy + (ry + 1.6) * math.cos(ang), HIP_Z + 2.0), (0.9, 0.9, 0.9), 4, 2, BRASS)
    m += sphere(bfront(HIP_Z + 2.0, 2.6), (3.8, 2.2, 3.8), 6, 3, BRASS)
    m += sphere(bfront(HIP_Z + 2.0, 4.0), (2.0, 1.2, 2.0), 5, 3, BOMB)
    # The bomb vat on the back: a barrel with iron hoops, bombs showing at the
    # top, a long fuse out of it and straps round the chest.
    vat = column([(31.0, 7.6, 7.2, 0, -14.5), (34.0, 9.6, 9.0, 0, -14.5), (45.0, 10.2, 9.6, 0, -14.5),
                  (56.0, 9.6, 9.0, 0, -14.5), (59.0, 8.0, 7.6, 0, -14.5)], 9, WOODBAND)
    for z in (33.5, 45.0, 56.5):
        r = (10.4, 9.8) if z == 45.0 else (9.8, 9.2)
        vat += column([(z - 1.1, r[0], r[1], 0, -14.5), (z + 1.1, r[0], r[1], 0, -14.5)], 9, BOMB_LIGHT)
    m += vat
    m += column([(59.0, 7.6, 7.2, 0, -14.5), (59.6, 7.0, 6.6, 0, -14.5)], 9, BOMB)
    for x, y, z, r in ((-3.0, -12.4, 62.0, 3.2), (3.4, -16.0, 62.0, 3.0), (0.4, -19.0, 61.0, 2.8)):
        m += sphere((x, y, z), (r, r, r), 6, 3, BOMB)
    path = [(3.0, -14.5, 64.0), (6.0, -15.0, 70.0), (2.0, -16.0, 75.0), (-3.0, -15.0, 76.0), (-4.0, -14.0, 72.0)]
    m += tube(path, [0.7, 0.7, 0.7, 0.7, 0.6], 4, ROPE_TAN)
    m += sphere((-4.2, -13.8, 71.2), (1.7, 1.7, 1.7), 4, 2, SPARK, glow=True)
    m += sphere((-4.4, -13.6, 71.6), (0.9, 0.9, 0.9), 4, 2, "#fff0b0", glow=True)
    # Straps from the vat round the shoulders and under the arms.
    for side in (-1, 1):
        m += tube([(side * 7.0, -9.0, 53.0), (side * 14.5, 0.0, 49.0), bfront(40, 1.8, side * 9.0)], [1.3, 1.3, 1.3], 4, STRAP)
    m += tube([(-14.0, -6.0, 38.0), (0, -10.5, 38.0), (14.0, -6.0, 38.0)], [1.4, 1.4, 1.4], 4, STRAP)
    return m


def bomb_king_gloves():
    """Heavy scorched leather gloves: a wide cuff to the elbow, a charred
    forearm, brass studs and a bomb charm."""
    m = arm_sleeve(HIDE_BROWN, (6.4, 5.6))
    m += cuff(-4.5, 6.4, HIDE_DARK, 1.6, 0.4)
    m += forearm(SCORCH, (6.0, 5.6))
    m += cuff(-12.4, 6.4, HIDE_DARK, 3.0, 1.4)
    m += cuff(-14.0, 6.9, HIDE_BROWN, 2.0, 0.5)
    for k in range(6):
        a = math.radians(k * 60)
        m += sphere((6.9 * math.sin(a), 6.4 * math.cos(a), -13.2), (0.8, 0.8, 0.8), 4, 2, BRASS)
    m += fist(SCORCH, 1.8)
    m += box((0, 4.4, FIST_Z + 1.4), (9.0, 2.0, 3.0), SCORCH_LIGHT)
    for x in (-3.0, 0.0, 3.0):
        m += sphere((x, 5.4, FIST_Z + 1.4), (0.9, 0.9, 0.9), 4, 2, BRASS)
    m += tube([(-5.0, 3.0, -13.0), (-6.4, 4.4, -17.0)], [0.4, 0.4], 3, STRAP)
    m += bomb((-6.4, 4.6, -18.6), 1.8, fuse=True, lit=False)
    return m


def bomb_king_boots(frame):
    """Baggy patched trousers gathered over big buckled boots."""
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 8.6, 7.4, TROUSER, n=7)
        thigh += box((x + side * 2.0, 6.4, HIP_Z - 4), (4.6, 1.0, 5.2), PATCH_RED).rot("y", 6 * side, about=(x, 6.0, HIP_Z - 4))
        thigh += box((x - side * 1.6, 5.6, KNEE_Z + 4.5), (3.8, 1.0, 4.2), PATCH_BLUE)
        shin = shin_tube(side, 7.4, 6.8, TROUSER, z0=KNEE_Z + 2.0, z1=ANKLE_Z + 5.0, n=7)
        shin += shin_tube(side, 6.6, 6.0, TROUSER_DARK, z0=KNEE_Z - 3.0, z1=ANKLE_Z + 4.0, n=7)
        # The boot's tall cuff folded over, with a brass buckle strap.
        shin += column([(ANKLE_Z + 7.4, 7.0, 6.6, x, 0.2), (ANKLE_Z + 3.0, 6.2, 5.8, x, 0.2)], 7, HIDE_DARK)
        shin += tube([(x - 6.2, 1.0, ANKLE_Z + 5.4), (x, 6.0, ANKLE_Z + 5.4), (x + 6.2, 1.0, ANKLE_Z + 5.4)], [0.9, 0.9, 0.9], 4,
                     STRAP)
        shin += box((x, 6.4, ANKLE_Z + 5.4), (2.4, 0.9, 2.2), BRASS)
        foot = boot_mesh(HIDE_DARK, (11.2, 14.4, 8.0), toe=SCORCH)
        foot += box((0, 0.4, 3.0), (11.0, 7.0, 1.6), HIDE_BROWN)
        foot += box((0, 4.8, -1.4), (7.0, 1.0, 2.2), BRASS_DARK)
        return thigh, shin, foot
    hips = H.pelvis(TROUSER, 2.4)
    hips += ring_band(HIP_Z + 1.4, HIP_Z + 4.0, 14.0, 10.0, STRAP)
    hips += box((-7.0, 9.4, HIP_Z - 1.0), (5.0, 1.0, 5.4), PATCH_BLUE)
    hips += box((8.0, 9.2, HIP_Z - 3.0), (4.0, 1.0, 4.4), PATCH_RED)
    return legs_piece(frame, per_leg, hips)


# --- The sets (armor.py merges these) ---

BOSS_SETS = ["warlord_gruk", "hexmaster", "bomb_king"]

SETS = {
    "warlord_gruk": {"helm": ("warlord_crown", warlord_crown), "chest": ("warlord_plate", warlord_plate),
                     "gloves": ("warlord_gauntlets", warlord_gauntlets), "pants": ("warlord_greaves", warlord_greaves)},
    "hexmaster": {"helm": ("hexmaster_hood", hexmaster_hood), "chest": ("hexmaster_robe", hexmaster_robe),
                  "gloves": ("hexmaster_wraps", hexmaster_wraps), "pants": ("hexmaster_skirt", hexmaster_skirt)},
    "bomb_king": {"helm": ("bomb_king_crown", bomb_king_crown), "chest": ("bomb_king_vest", bomb_king_vest),
                  "gloves": ("bomb_king_gloves", bomb_king_gloves), "pants": ("bomb_king_boots", bomb_king_boots)},
}

# Helms that cover the hair: the hood. The crowns leave the goblin's tuft showing.
HIDE_HAIR = ["hexmaster_hood"]

DYES = {}
