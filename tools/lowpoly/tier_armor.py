"""The gear tiers' armor sets (docs/design/equipment-and-loot.md, Gear tiers):
tiers 1, 3 and 4 of every archetype but the Barbarian (whose sets are in
armor.py), built on the tier 2 sets' shapes with their own colors and
add-ons. Tier 1 is plain and worn, tier 3 grand, tier 4 legendary (glowing).
armor.py merges SETS, DYES and HIDE_HAIR from here.
"""
import math

import numpy as np

from armor import *  # noqa: F401,F403 (the shapes, the tier 2 builders and their colors)
from armor import _cut_front
from mesh import rgb


# --- Helpers ---

def swap(m, mapping):
    """The mesh with its colors swapped: {old: new}, new a color, (color,
    glow) or None to drop those triangles."""
    m = m.copy()
    src = m.cols[:, :3].copy()
    keep = np.ones(len(src), bool)
    for old, new in mapping.items():
        mask = np.all(np.abs(src - np.array(rgb(old)[:3], float)) < 0.5, axis=1)
        glow = None
        if isinstance(new, tuple):
            new, glow = new
        if new is None:
            keep &= ~mask
            continue
        m.cols[mask] = rgb(new)
        if glow is not None:
            m.glow[mask] = glow
    return Mesh(m.tris[keep], m.cols[keep], m.glow[keep], m.hold[keep])


def lit(m):
    """The mesh, glowing (unshaded)."""
    m = m.copy()
    m.glow[:] = True
    return m


def dots(points, r, color, glow=True):
    """Small gems or stars at each point."""
    m = Mesh()
    for p in points:
        m += sphere(p, r, 4, 2, color, glow=glow)
    return m


def around(z, rx, ry, n, phase=0.0, cy=0.0):
    """n points around a ring at height z."""
    return [(rx * math.sin(phase + 2 * math.pi * k / n), cy + ry * math.cos(phase + 2 * math.pi * k / n), z)
            for k in range(n)]


def feathers(base, direction, n, color, length=6.0, spread=14.0, r=1.4, tip=None, seed=0):
    """A fan of feathers (flat cones) from `base` along `direction` (a
    (dx, dz) in the x-z plane), spread over `spread` degrees."""
    m = Mesh()
    a0 = math.atan2(direction[1], direction[0])
    for k in range(n):
        a = a0 + math.radians(spread * (k / max(n - 1, 1) - 0.5))
        end = (base[0] + math.cos(a) * length, base[1] - 0.4 * k, base[2] + math.sin(a) * length)
        m += cone(base, end, r, 3, tip if tip and k % 2 else color, squash=0.35)
    return m.jitter(0.15, seed)


def wing(base, side, color, covert, size=1.0, n=5, seed=0, sweep=15.0):
    """A feathered wing on the `side` (-1 left, 1 right) from `base`: a fan
    of broad flight feathers rising up and out, the outer ones longest (the
    wing's tip at the top outside), and a fan of coverts over their roots,
    swept `sweep` degrees back."""
    def blade(length, w):
        return [(0, -w / 2), (length * 0.75, -w / 2), (length * 0.93, -w * 0.32), (length, 0),
                (length * 0.93, w * 0.32), (length * 0.75, w / 2), (0, w / 2)]

    def turn(m, deg):
        # Points the blade (built along +x) `deg` above the horizontal, outward.
        return m.rot("y", -deg if side > 0 else deg - 180)

    m = Mesh()
    lengths = [11.0, 13.5, 16.0, 17.5, 15.5, 12.0]
    for k in range(n):
        deg = 80 - k * 40 / (n - 1)
        length = size * lengths[k]
        f = slab(blade(length, size * 4.6), 0.9, color if k % 2 == 0 else covert, axis="y", inset=0.0)
        m += turn(f, deg).move(side * k * 1.1 * size, -0.35 * k, -k * 0.7 * size)
    arc = [(0.0, 0.0)] + [(size * 8.5 * math.cos(math.radians(d)), size * 8.5 * math.sin(math.radians(d)))
                          for d in (100, 80, 60, 40, 22)]
    if side < 0:
        arc = [(-u, v) for u, v in arc]
    m += slab(arc, 1.2, covert, axis="y", inset=0.0).move(0, 1.0, 0)
    return m.rot("z", -side * sweep).jitter(0.1, seed).move(*base)


def halo(z, r, color, cy=-6.0, n=14, thick=0.9):
    """A glowing ring behind and above the head."""
    m = Mesh()
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        m += tube([(r * math.cos(a0), cy, z + r * math.sin(a0)), (r * math.cos(a1), cy, z + r * math.sin(a1))],
                  [thick, thick], 4, color)
    m.glow[:] = True
    return m


def page(center, w, h, color, tilt=0.0, turn=0.0):
    """A loose page floating at `center`."""
    p = slab([(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)], 0.5, color, axis="y", inset=0.0)
    return p.rot("x", tilt).rot("z", turn).move(*center)


def sheet(rows, color, seed=0, jitter=0.2):
    """A cloth surface through a grid of points (rows of equal length)."""
    tris = []
    for r0, r1 in zip(rows, rows[1:]):
        for j in range(len(r0) - 1):
            a, b, c, d = r0[j], r0[j + 1], r1[j + 1], r1[j]
            tris += [(a, b, c), (a, c, d)]
    return Mesh.of(tris, color).jitter(jitter, seed)


def loop(r, color, n=16, thick=0.8, glow=False):
    """A thin ring of radius r flat round the z axis at the origin (turn it
    and move it into place)."""
    m = Mesh()
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        m += tube([(r * math.cos(a0), r * math.sin(a0), 0), (r * math.cos(a1), r * math.sin(a1), 0)],
                  [thick, thick], 4, color)
    if glow:
        m.glow[:] = True
    return m


def crescent(r, color, thick=1.7, n=8, span=250, glow=True):
    """A crescent moon in the x-z plane, its horns up, centered on the
    origin."""
    pts, radii = [], []
    for k in range(n + 1):
        t = k / n
        a = math.radians(-90 - span / 2 + span * t)
        pts.append((r * math.cos(a), 0.0, r * math.sin(a)))
        radii.append(max(0.25, thick * math.sin(math.pi * t)))
    m = tube(pts, radii, 5, color, squash=0.6)
    if glow:
        m.glow[:] = True
    return m


def torso_at(z, pad=0.0):
    """The torso's (rx, ry, cy) at height z."""
    for a, b in zip(H.TORSO, H.TORSO[1:]):
        if a[0] <= z <= b[0]:
            t = (z - a[0]) / (b[0] - a[0])
            return a[1] + (b[1] - a[1]) * t + pad, a[2] + (b[2] - a[2]) * t + pad, a[4] + (b[4] - a[4]) * t
    s = H.TORSO[0] if z < H.TORSO[0][0] else H.TORSO[-1]
    return s[1] + pad, s[2] + pad, s[4]


def on_torso(angle, z, pad=0.0):
    """A point on the torso's surface `angle` degrees round from the front
    (toward +x), at height z."""
    rx, ry, cy = torso_at(z, pad)
    a = math.radians(angle)
    return (rx * math.sin(a), cy + ry * math.cos(a), z)


# --- Wizard: Apprentice (grey patched wool, a floppy hat), Archmage (midnight
# blue, a starred hat, rune bands floating round the robe), Starweaver (a
# night sky of constellations, crystal shards orbiting the shoulders) ---

APP_GREY = "#7c7870"
APP_GREY_DARK = "#5a5650"
APP_GREY_LIGHT = "#9c978c"
APP_PATCH = "#6e5a44"
APP_PATCH_2 = "#5c6a5a"
MIDNIGHT = "#28307a"
MIDNIGHT_DARK = "#1a1f52"
MIDNIGHT_LIGHT = "#4450a8"
RUNE_GLOW = "#9fd8ff"
NIGHT = "#262a58"
NIGHT_DARK = "#181a3c"
NIGHT_LIGHT = "#3c4488"
STAR = "#fff2c0"
SHARD = "#b8e8ff"
COSMOS = "#3a2a7a"
COSMOS_DARK = "#241a50"
COSMOS_LIGHT = "#5a48aa"
STARCLOTH = "#e4e8f4"
MOON = "#fff4c8"


def _collar(color, z0, z1, r0, r1, back_only=True, rows=3, cols=8, trim=None):
    """A tall stand-up collar behind and beside the neck (open at the front)."""
    rws = []
    for i in range(rows + 1):
        t = i / rows
        z = z0 + (z1 - z0) * t
        rx, ry = r0[0] + (r1[0] - r0[0]) * t, r0[1] + (r1[1] - r0[1]) * t
        row = []
        for j in range(cols + 1):
            a = math.radians(70 + 220 * j / cols)
            row.append((rx * math.sin(a), ry * math.cos(a) - 1.0, z + (1.8 if (i == rows and j % 2) else 0.0)))
        rws.append(row)
    m = sheet(rws, color, seed=3, jitter=0.2)
    if trim:
        m += tube(rws[-1], [0.6] * (cols + 1), 3, trim)
    return m


def apprentice_helm():
    """A student's cap: a small soft cap, no brim, a short tip drooping back."""
    rx, ry = H.skull_radius(hz(2.0), 2.4)
    m = helm_shell(2.2, hz(1.0), APP_GREY)
    m += ring_band(hz(1.0), hz(2.4), rx - 0.2, ry - 0.2, APP_GREY_DARK, n=10, cy=-0.4)
    top = SKULL_TOP + 1.5
    m += tube([(0, 0.0, top - 2.0), (2.0, 0.0, top + 5.5), (9.0, -1.0, top + 5.0), (14.0, -2.0, top - 3.0)],
              [4.6, 3.4, 2.4, 0.0], 6, APP_GREY)
    m += sphere((14.0, -2.0, top - 3.8), 2.0, 5, 2, APP_PATCH)
    m += box(on_skull(35, hz(6), 2.6), (3.6, 1.0, 3.2), APP_PATCH).rot("z", -35, about=on_skull(35, hz(6), 2.6))
    return m


def apprentice_chest():
    m = torso(APP_GREY, pad=1.2)
    m += skirt(HIP_Z + 4, 15.0, (12.6, 8.8), (15.2, 11.4), APP_GREY, points=0)
    m += torso_band(HIP_Z + 2.0, HIP_Z + 4.5, 1.9, ROPE_TAN)       # the rope belt
    m += tube([front(HIP_Z + 3.3, 2.6, 4.0), (5.0, 12.0, HIP_Z - 3.0), (4.4, 12.4, HIP_Z - 9.0)], [0.7] * 3, 4, ROPE_TAN)
    m += column([(SHOULDER_Z + 0.5, 11.5, 7.8, 0, -1.4), (SHOULDER_Z + 3.0, 9.2, 6.6, 0, -1.8)], 8, APP_GREY_LIGHT)
    m += box(front(40, 1.6, -5), (4.6, 1.0, 4.0), APP_PATCH).rot("y", 8, about=front(40, 1.6, -5))
    # A satchel on the back and a rolled scroll tied across it.
    m += box(back(30, 3.4, 3.0), (11.0, 4.0, 9.0), LEATHER, top_scale=(0.9, 0.8))
    m += box(back(34.5, 3.4, 3.0), (11.6, 4.4, 2.6), LEATHER_DARK)
    m += tube([back(37, 1.8, -9.0), back(HIP_Z + 5, 3.8, 9.0)], [1.0] * 2, 4, LEATHER_DARK)
    m += tube([back(40, 4.2, -8.0), back(HIP_Z + 11, 4.2, 9.0)], [2.2, 2.2], 6, PARCH)
    for p in (back(40, 4.2, -8.0), back(HIP_Z + 11, 4.2, 9.0)):
        m += sphere(p, 2.4, 5, 2, ROPE_TAN)
    return m



def apprentice_gloves():
    return swap(spellweave_gloves(), {VIOLET: APP_GREY, VIOLET_LIGHT: APP_GREY_LIGHT, GOLD: ROPE_TAN, CRYSTAL: None})


def apprentice_pants(frame):
    return swap(arcane_leggings(frame), {VIOLET: APP_GREY, VIOLET_DARK: APP_GREY_DARK, GOLD: APP_PATCH})


TURBAN = "#d8a838"
TURBAN_DARK = "#a87a24"


def archmage_helm():
    """A sage's great turban in cloth of gold (tier 2 owns the pointed hat, tier 4 the star halo): three fat
    wraps, a midnight band, a glowing star jewel, a tall plume and a tail down the back."""
    rx, ry = H.skull_radius(hz(2.0), 2.4)
    m = helm_shell(2.4, hz(1.0), TURBAN_DARK)
    for k, (z, grow, zr) in enumerate(((3.4, 5.0, 3.4), (7.0, 6.0, 3.6), (10.6, 4.2, 3.2))):
        wrap = sphere((0, -0.4, hz(z)), (rx + grow, ry + grow, zr), 10, 3, TURBAN_DARK if k % 2 else TURBAN)
        m += wrap.rot("y", 9 * (1 if k % 2 else -1), about=(0, -0.4, hz(z)))
    m += sphere((0, -0.4, hz(13.2)), (rx + 0.6, ry + 0.6, 3.0), 8, 3, TURBAN)
    m += ring_band(hz(0.8), hz(2.4), rx + 3.6, ry + 3.6, MIDNIGHT, n=12, cy=-0.4)
    jewel = on_skull(0, hz(7.0), 7.4)
    m += sun(jewel, 3.4, MIDNIGHT, rays=6)
    m += lit(sphere((jewel[0], jewel[1] + 0.8, jewel[2]), (1.6, 1.0, 2.0), 4, 2, RUNE_GLOW))
    m += tube([(0, jewel[1] - 1.0, hz(9.5)), (0, jewel[1] - 2.0, hz(17.0)), (0, jewel[1] - 6.0, hz(22.0))],
              [1.8, 3.0, 0.3], 5, "#6aa8ff", squash=0.6)
    m += tube([(0, -ry - 3.0, hz(4.0)), (1.0, -ry - 5.0, hz(-3.0)), (2.0, -ry - 5.5, hz(-10.0))], [2.8, 2.3, 1.4], 5,
              TURBAN_DARK, squash=0.5)
    return m


def archmage_chest():
    m = torso(MIDNIGHT, pad=1.3)
    m += skirt(HIP_Z + 4, 11.0, (12.8, 9.0), (16.0, 12.0), MIDNIGHT)
    m += skirt(11.8, 11.0, (16.1, 12.1), (16.2, 12.2), GOLD)
    m += torso_band(HIP_Z + 2.5, HIP_Z + 5.0, 1.9, MIDNIGHT_DARK)
    for side in (-1, 1):
        m += tube([front(50, 1.5, side * 2.8), front(40, 1.7, side * 3.4), (side * 4.5, 12.4, HIP_Z),
                   (side * 6.5, 15.0, 13.0)], [0.9] * 4, 4, GOLD)
    # The shoulder mantle with a gold hem, and a tall stand-up collar.
    m += skirt(SHOULDER_Z + 2.5, SHOULDER_Z - 6.5, (14.6, 10.0), (19.8, 13.6), MIDNIGHT_LIGHT, n=14)
    m += skirt(SHOULDER_Z - 5.8, SHOULDER_Z - 6.5, (19.6, 13.5), (19.9, 13.7), GOLD, n=14)
    m += _collar(MIDNIGHT_DARK, SHOULDER_Z + 1.0, SHOULDER_Z + 11.0, (10.8, 7.6), (13.6, 9.6), trim=GOLD)
    for side in (-1, 1):
        m += pauldron(side, MIDNIGHT_LIGHT, 0.8, GOLD, layers=2)
    m += sun(front(45, 2.0), 2.4, GOLD, rays=4)
    m += sun(back(38, 1.8), 5.0, GOLD, rays=5)
    # Three small crystals orbiting the shoulders.
    for p in ((-22.0, 3.0, 56.0), (23.0, -3.0, 61.0), (-6.0, -17.0, 66.0)):
        m += lit(sphere(p, (1.5, 1.5, 2.6), 4, 2, RUNE_GLOW))
    return m


def archmage_gloves():
    m = swap(spellweave_gloves(), {VIOLET: MIDNIGHT, VIOLET_LIGHT: MIDNIGHT_LIGHT, CRYSTAL: (RUNE_GLOW, True)})
    return m



def archmage_pants(frame):
    return swap(arcane_leggings(frame), {VIOLET: MIDNIGHT, VIOLET_DARK: MIDNIGHT_DARK})


NIGHT_CAPE = "#161838"


def starweaver_helm():
    """An open-faced cowl with a tall collar and a floating astrolabe: crossed thin rings behind
    and above the head, one bright star above the brow."""
    rx, ry = H.skull_radius(hz(2.0), 2.6)
    cowl = helm_shell(2.6, hz(-3.0), COSMOS_DARK, n=12)
    m = _cut_front(cowl, hz(-3.5), hz(6.0), 38)
    m += _collar(COSMOS_DARK, hz(-4.0), hz(5.0), (rx + 3.0, ry + 3.0), (rx + 6.5, ry + 5.0), rows=3, cols=10, trim=GOLD)
    for side in (-1, 1):
        m += tube([on_skull(side * 40, hz(6.5), 3.0), on_skull(side * 14, hz(7.8), 3.2)], [1.2, 1.2], 4, GOLD)
    # The astrolabe: two thin rings (few plain shapes: three crossed ones read as a tangle) floating behind the head, with stars on them.
    cz = hz(8.0)
    rings = Mesh()
    for tilt, turn, r in ((90, 0, 19.0), (62, 0, 13.0)):
        rg = loop(r, GOLD, n=18, thick=1.0, glow=True)
        rg += dots([(r * math.cos(a), r * math.sin(a), 0) for a in (0.6, 2.7, 4.5)], 1.0, STAR)
        rings += rg.rot("x", tilt).rot("z", turn)
    m += rings.move(0, -12.0, cz + 4)
    # The bright star above the brow.
    m += lit(sun((0, ry + 0.8, hz(7.2)), 4.2, STAR, rays=4))
    m += sphere((0, ry + 1.6, hz(7.2)), 1.5, 4, 2, "#ffffff", glow=True)
    return m


def starweaver_chest():
    m = torso(STARCLOTH, pad=1.1)
    m += skirt(HIP_Z + 4, 11.0, (12.7, 8.9), (15.4, 11.4), STARCLOTH)
    m += _open_coat(COSMOS, 1.9, 9.0, (17.6, 13.6), 26)
    for side in (-1, 1):
        edge = [on_torso(side * 27, z, 2.0) for z in (SHOULDER_Z - 4, 44, 38, HIP_Z + 4)]
        edge += [(side * 7.6, 13.4, 18.0), (side * 9.0, 15.6, 9.5)]
        m += tube(edge, [0.8] * len(edge), 4, GOLD)
    m += torso_band(HIP_Z + 2.5, HIP_Z + 4.5, 2.2, COSMOS_DARK)
    m += box(front(HIP_Z + 3.5, 2.6), (3.0, 1.0, 3.0), GOLD)
    m += lit(sun(front(47, 2.2), 2.6, STAR, rays=4)).move(0, 0.4, 0)
    # The long near-black indigo cape, strewn with stars, a glowing hem line.
    rows, bottom, spread = 7, 6.0, 1.3
    m += cape(NIGHT_CAPE, bottom=bottom, spread=spread, rows=rows, back=1.4, seed=12)
    rnd = np.random.default_rng(5)
    stars = []
    for _ in range(22):
        t, u = rnd.uniform(0.08, 0.92), rnd.uniform(0.08, 0.92)
        z = SHOULDER_Z + 1.5 + (bottom - SHOULDER_Z - 1.5) * t
        a = math.radians(95 + 170 * u)
        rx, ry = 13.5 + 5.5 * t * spread + 1.2, 8.8 + 4.0 * t * 1.4 + 1.2 + 1.2
        stars.append((rx * math.sin(a), ry * math.cos(a) - 0.5, z))
    m += dots(stars, 0.85, STAR)
    hem = []
    for j in range(15):
        a = math.radians(95 + 170 * j / 14)
        rx, ry = 13.5 + 5.5 * spread + 2.3, 8.8 + 4.0 * 1.4 + 2.3
        hem.append((rx * math.sin(a), ry * math.cos(a) - 0.5, bottom + 1.8))
    m += lit(tube(hem, [0.7] * 15, 4, "#a8b8ff"))
    for side in (-1, 1):
        m += pauldron(side, COSMOS_LIGHT, 0.85, COSMOS, layers=2)
        m += crescent(5.6, GOLD, thick=1.6, glow=False).rot("z", 90).move(side * (SHOULDER_X + 1.5), 0.4,
                                                                            SHOULDER_Z + 1.5)
    return m



def _open_coat(color, pad, bottom, r_bottom, half_angle):
    """A long coat over the torso, open down the front (half_angle each side)."""
    m = torso(color, pad=pad, n=16)
    m += skirt(HIP_Z + 4, bottom, (12.8 + pad - 1.2, 9.0 + pad - 1.2), r_bottom, color, n=16)
    return _cut_front(m, bottom - 1, SHOULDER_Z - 4, half_angle)


def starweaver_gloves():
    m = arm_sleeve(COSMOS, (6.2, 5.6))
    # A bell sleeve flaring from the elbow, lined in silver, with a gold rim.
    m += tube([(0, 0, -7.5), (0, 0.4, -13.5)], [5.6, 8.6], 8, COSMOS, cap_bottom=False, cap_top=False)
    m += tube([(0, 0, -8.0), (0, 0.4, -13.3)], [5.0, 8.0], 8, STARCLOTH, cap_bottom=False, cap_top=False)
    m += column([(-14.3, 8.9, 8.9, 0, 0.4), (-13.3, 8.8, 8.8, 0, 0.4)], 8, GOLD)
    m += forearm(STARCLOTH, (4.6, 4.2))
    m += fist(STARCLOTH, 0.4)
    m += sphere((0, 4.6, -19.5), (1.3, 0.9, 1.3), 4, 2, STAR, glow=True)
    m += dots([(3.4, 3.4, -16.0), (-3.4, 3.4, -17.5), (0, -4.8, -15.5)], 0.9, STAR)
    return m


def starweaver_pants(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 6.8, 5.8, COSMOS_DARK)
        shin = shin_tube(side, 5.4, 4.6, COSMOS_DARK)
        foot = boot_mesh(COSMOS, (7.6, 12.0, 5.2), toe=GOLD)
        return thigh, shin, foot
    hips = H.pelvis(COSMOS, 1.4)
    # The silver underrobe, down to the ankles under the open coat.
    hips += skirt(HIP_Z + 4, 7.0, (12.6, 8.8), (15.8, 12.2), STARCLOTH, n=12)
    hips += skirt(8.2, 6.8, (15.6, 12.0), (16.0, 12.4), GOLD, n=12)
    return legs_piece(frame, per_leg, hips)


# --- Cleric: Acolyte (undyed wool, a soft hood and capelet, a wooden sun),
# Dawn (tier 2, armor.py: a crimson saturno and shoulder cape), Hierophant (a
# tall mitre, a lapis cope with gold orphreys), Sun Pontiff (a sunburst crown
# before a blazing sun disc, a collar of gold rays) ---

ACOLYTE = "#d4c8aa"
ACOLYTE_DARK = "#b0a284"
ACOLYTE_ROPE = "#9a7a4a"
WOOD_SUN = "#8a5a34"
NEMES = "#efe9da"
LAPIS = "#2c4c9a"
LAPIS_DARK = "#1e3470"
PONTIFF = "#f4efe2"
PONTIFF_GOLD = "#f0c254"
PONTIFF_RED = "#b0202e"
SUNFIRE = "#ffe08a"


def hood(color, peak=(0, -5.0, 13.0), pad=3.0, open_angle=56, seed=0):
    """A soft hood over the head, open in front, its peak `peak` (x, y, hz)
    slumping back."""
    rx, ry = H.skull_radius(hz(0), pad)
    rings = [ring(0, -0.8, NECK_Z - 2, 13.0, 9.6, 10), ring(0, -1.2, hz(-6), rx + 0.8, ry + 0.4, 10),
             ring(0, -0.8, hz(3), rx + 0.4, ry + 0.2, 10), ring(0, -1.6, hz(10), rx - 1.6, ry - 1.4, 10),
             [(peak[0], peak[1], hz(peak[2]))]]
    return _cut_front(loft(rings, color, cap_bottom=False), hz(-6.5), hz(5.5), open_angle).jitter(0.2, seed)


def cloak(angles, rows, color, seed=0):
    """A cloak hung round the body: `rows` of (z, rx, ry), from the top down,
    across `angles` (degrees from the front, through the back)."""
    grid = []
    for z, rx, ry in rows:
        grid.append([(rx * math.sin(math.radians(a)), ry * math.cos(math.radians(a)), z) for a in angles])
    return sheet(grid, color, seed=seed)


def acolyte_helm():
    """A linen coif and veil round the head, falling rounded onto the shoulders,
    with a thin gold circlet across the brow."""
    rx, ry = H.skull_radius(hz(0), 2.6)
    rings = [ring(0, -0.8, NECK_Z - 7.0, 18.0, 12.4, 12), ring(0, -0.8, NECK_Z - 2.5, 15.0, 11.0, 12),
             ring(0, -1.0, hz(-6), rx + 0.8, ry + 0.6, 12), ring(0, -0.8, hz(3), rx + 0.6, ry + 0.4, 12),
             ring(0, -1.0, hz(8), rx - 0.2, ry - 0.2, 12), ring(0, -1.2, hz(11.5), rx - 3.4, ry - 3.4, 12), [(0, -1.4, hz(13.2))]]
    m = _cut_front(loft(rings, ACOLYTE, cap_bottom=False), hz(-6.5), hz(7.5), 46).jitter(0.2, 2)
    m += column([(NECK_Z - 2.7, 15.2, 11.2, 0, -0.8), (NECK_Z - 1.0, 14.0, 10.4, 0, -0.8)], 12, ACOLYTE_DARK)
    c = H.skull_radius(hz(5.0), 3.2)
    m += column([(hz(4.2), c[0], c[1], 0, -0.4), (hz(5.4), c[0], c[1], 0, -0.4)], 12, PONTIFF_GOLD)
    m += sphere((0, c[1] - 0.4, hz(4.8)), 1.1, 4, 2, PONTIFF_GOLD)
    return m


def acolyte_chest():
    m = torso(ACOLYTE, pad=1.1)
    m += skirt(HIP_Z + 4, 15.0, (12.6, 8.8), (14.2, 10.4), ACOLYTE, points=1)
    # A short capelet round the shoulders.
    m += column([(SHOULDER_Z + 3.4, 12.0, 8.2, 0, 0), (SHOULDER_Z + 0.5, 17.0, 10.6, 0, 0.3),
                 (44.0, 18.0, 11.6, 0, 0.4)], 10, ACOLYTE_DARK, cap_bottom=False).jitter(0.3, 4)
    # A rope belt, its knotted end hanging, and a wooden sun on a cord.
    m += torso_band(HIP_Z + 3.0, HIP_Z + 4.6, 2.1, ACOLYTE_ROPE)
    m += tube([(5.0, 10.4, HIP_Z + 3.6), (6.0, 11.0, HIP_Z - 3), (6.4, 11.4, HIP_Z - 9)], [0.8, 0.7, 0.7], 4,
              ACOLYTE_ROPE)
    m += sphere((6.4, 11.4, HIP_Z - 9.5), 1.2, 5, 2, ACOLYTE_ROPE)
    m += tube([(-5.5, 10.0, 51.0), (0, 13.0, 43.5), (5.5, 10.0, 51.0)], [0.35] * 3, 3, ACOLYTE_ROPE)
    m += sun((0, 13.4, 41.5), 2.6, PONTIFF_GOLD, rays=6)
    # A gold stole over the shoulders, hanging front and back, a sun mark on the back.
    for side in (-1, 1):
        m += tube([front(SHOULDER_Z + 3.0, 7.0, side * 8.0), front(40.0, 3.4, side * 7.5), front(HIP_Z - 4.0, 3.0, side * 7.0)],
                  [2.6, 2.4, 2.6], 4, PONTIFF_GOLD, squash=0.35)
        m += tube([back(SHOULDER_Z + 3.0, 7.0, side * 8.0), back(40.0, 8.0, side * 8.0), back(HIP_Z + 2.0, 8.5, side * 7.5)],
                  [2.6, 2.4, 2.6], 4, PONTIFF_GOLD, squash=0.35)
    m += box(back(HIP_Z + 8.0, 8.6), (13.0, 1.0, 16.0), PONTIFF_GOLD)
    m += sun(back(HIP_Z + 8.0, 9.4), 5.0, ACOLYTE_ROPE, rays=8)
    return m


def acolyte_gloves():
    m = arm_sleeve(ACOLYTE, (6.0, 5.4))
    m += forearm(ACOLYTE, (4.8, 4.4))
    for k in range(3):
        z = -12.0 - k * 1.8
        m += column([(z - 0.6, 4.6, 4.4), (z, 4.8, 4.6)], 6, LINEN).rot("x", 10, about=(0, 0, z))
    m += fist(SKIN, 0.0)
    return m


def acolyte_pants(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 7.0, 6.0, ACOLYTE_DARK)
        shin = shin_tube(side, 5.6, 4.6, ACOLYTE_DARK)
        x = side * HIP_X
        for k in range(4):
            z = KNEE_Z - 1.5 - k * 2.4
            shin += column([(z - 0.7, 5.0, 4.8, x, 0.2), (z, 5.2, 5.0, x, 0.2)], 6, LINEN).rot(
                "x", 12, about=(x, 0.2, z))
        foot = boot_mesh(ACOLYTE_ROPE, (7.4, 10.5, 3.6))
        return thigh, shin, foot
    return legs_piece(frame, per_leg, H.pelvis(ACOLYTE_DARK, 1.2))


def hierophant_helm():
    """A tall mitre, peaked front and back, gold-banded, a sun on its front
    and lapis lappets hanging behind."""
    m = helm_shell(1.8, hz(1.0), NEMES)
    rx, ry = H.skull_radius(hz(2), 1.9)
    rings = [ring(0, -0.4, hz(1.0), rx, ry * 0.9, 8), ring(0, -0.4, hz(10), rx * 0.98, ry * 0.75, 8),
             ring(0, -0.4, hz(19), rx * 0.6, ry * 0.4, 8), [(0, -0.4, hz(26))]]
    m += loft(rings, NEMES)
    m += ring_band(hz(1.0), hz(3.6), rx + 0.3, ry * 0.9 + 0.3, GOLD, n=8, cy=-0.4)
    for y in (1, -1):
        m += tube([(0, y * ry * 0.82, hz(3.6)), (0, y * ry * 0.7, hz(12)), (0, y * (ry * 0.42 + 0.4), hz(21)),
                   (0, y * 0.4, hz(25.5))], [1.0, 1.0, 0.8, 0.5], 4, GOLD)
    m += sun((0, ry * 0.86 + 0.5, hz(10.5)), 3.2, DAWN, rays=8)
    m += sphere((0, ry * 0.86 + 1.0, hz(10.5)), 1.1, 5, 2, LAPIS)
    m += dots([(x, ry * 0.9 + 0.5, hz(2.3)) for x in (-7.0, -3.5, 3.5, 7.0)], 0.7, LAPIS, glow=False)
    for side in (-1, 1):
        m += box((side * 3.6, -ry - 0.8, hz(-6)), (2.8, 0.8, 12), LAPIS)
        m += box((side * 3.6, -ry - 0.9, hz(-11.5)), (3.0, 0.9, 1.4), GOLD)
    return m


def hierophant_chest():
    """A white alb under a lapis cope, the cope's front edges in gold
    embroidery, a gold morse clasping it and a shield hanging on the back."""
    m = torso(NEMES, pad=1.1)
    m += skirt(HIP_Z + 4, 10.0, (12.6, 8.8), (15.0, 11.2), NEMES)
    angles = [40 + k * 280 / 14 for k in range(15)]
    rows = [(SHOULDER_Z + 3.6, 12.6, 8.6), (SHOULDER_Z + 0.5, 18.0, 11.0), (44, 18.8, 11.8), (34, 19.6, 12.8),
            (22, 20.6, 14.0), (9, 21.8, 15.4)]
    m += cloak(angles, rows, LAPIS, seed=8)
    for side in (-1, 1):
        a = math.radians(side * 40)
        edge = [(rx * math.sin(a), ry * math.cos(a) + 0.4, z) for z, rx, ry in rows]
        m += tube(edge, [1.5] * len(edge), 4, GOLD, squash=0.45)
    hem = [(21.9 * math.sin(math.radians(a)), 15.5 * math.cos(math.radians(a)), 9.2) for a in angles]
    m += tube(hem, [0.7] * len(hem), 4, GOLD)
    m += box((0, 10.6, 47.5), (11.0, 1.4, 4.4), GOLD)
    m += sphere((0, 11.5, 47.5), (1.6, 0.8, 1.6), 5, 2, LAPIS)
    # The hood's shield on the back.
    shield = [(-6, 4), (6, 4), (6, -3), (0, -8), (-6, -3)]
    m += slab(shield, 1.0, GOLD, axis="y").move(0, -13.2, 42)
    m += slab([(p[0] * 0.75, p[1] * 0.75) for p in shield], 1.0, LAPIS_DARK, axis="y").move(0, -13.6, 42.3)
    m += sun((0, -14.2, 42.0), 2.4, DAWN, rays=8)
    return m


def hierophant_gloves():
    m = arm_sleeve(NEMES, (6.2, 5.6))
    m += forearm(NEMES, (5.0, 4.6))
    m += cuff(-11.0, 5.2, GOLD, 2.0, 0.8)
    m += cuff(-13.0, 5.0, LAPIS, 2.0, 0.4)
    m += fist(NEMES, 0.4)
    m += box((-2.2, 4.4, FIST_Z - 1.5), (1.4, 0.8, 1.2), LAPIS)
    return m


def hierophant_pants(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 6.6, 5.4, NEMES)
        shin = shin_tube(side, 5.0, 4.2, NEMES)
        foot = boot_mesh(GOLD, (7.6, 10.5, 4.4))
        return thigh, shin, foot
    hips = H.pelvis(NEMES, 1.2)
    hips += skirt(HIP_Z + 4, 5.5, (12.6, 8.8), (15.4, 12.0), NEMES, n=12)
    hips += skirt(8.6, 5.5, (15.0, 11.6), (15.6, 12.2), GOLD, n=12)
    return legs_piece(frame, per_leg, hips)


def sun_pontiff_helm():
    """A white veil under a crown of tall gold rays, and a blazing sun disc
    behind the head."""
    m = helm_shell(1.8, hz(1.5), PONTIFF)
    rows = []
    for z, grow in ((hz(1.5), 0.0), (hz(-4.0), 0.8), (hz(-9.0), 1.8), (NECK_Z - 3.0, 3.0)):
        r0, r1 = H.skull_radius(max(z, hz(-6.0)), 2.0)
        rows.append([((r0 + grow) * math.sin(math.radians(a)), (r1 + grow) * math.cos(math.radians(a)) - 0.6, z)
                     for a in range(70, 291, 20)])
    m += sheet(rows, PONTIFF, seed=3)
    crx, cry = H.skull_radius(hz(3.0), 2.4)
    m += ring_band(hz(1.8), hz(4.4), crx, cry, PONTIFF_GOLD, n=12, cy=-0.4)
    for k, a in enumerate(range(-120, 121, 30)):
        base = on_skull(a, hz(4.0), 2.2)
        length = 10.0 if k % 2 == 0 else 6.5
        out = 0.35
        tip = (base[0] * (1 + out * 0.3), base[1] * (1 + out * 0.3) - 0.5, base[2] + length)
        m += cone(base, tip, 1.7, 4, PONTIFF_GOLD, squash=0.5)
    m += sphere(on_skull(0, hz(3.1), 2.8), (1.6, 1.0, 1.6), 5, 2, PONTIFF_RED)
    disc = sun((0, 0, 0), 21.0, SUNFIRE, rays=16, thick=0.8) + sun((0, 0.6, 0), 14.0, PONTIFF_GOLD, rays=8, thick=0.8)
    m += lit(disc).move(0, -12.0, hz(8.0))
    return m


def sun_pontiff_chest():
    m = torso(PONTIFF, pad=1.1)
    m += skirt(HIP_Z + 4, 10.0, (12.6, 8.8), (15.0, 11.2), PONTIFF)
    # A gold breastplate with a glowing sun, over the crimson stole.
    for side in (-1, 1):
        m += tube([front(53, 1.3, side * 4), front(44, 2.4, side * 4.6), front(HIP_Z + 4, 1.8, side * 4.8),
                   (side * 4.8, 11.0, 13)], [1.5] * 4, 4, PONTIFF_RED)
        m += box((side * 4.8, 11.2, 12.0), (3.6, 1.0, 2.6), PONTIFF_GOLD)
    m += torso(PONTIFF_GOLD, pad=1.9, top=46, bottom=34)
    m += lit(sun(front(41, 2.8), 3.6, SUNFIRE, rays=8))
    m += torso_band(HIP_Z + 2.5, HIP_Z + 5.0, 2.1, PONTIFF_RED)
    # A collar of gold rays fanning over the shoulders.
    for k in range(14):
        a = math.radians(360 * k / 14)
        r0x, r0y = 9.0, 6.6
        long_ray = k % 2 == 0
        r1 = 21.0 if long_ray else 17.0
        base = (r0x * math.sin(a), r0y * math.cos(a), SHOULDER_Z + 3.0)
        tip = (r1 * math.sin(a), r1 * 0.72 * math.cos(a), SHOULDER_Z - (2.5 if long_ray else 0.5))
        m += cone(base, tip, 2.6, 4, PONTIFF_GOLD if long_ray else SUNFIRE, squash=0.3)
    return m


def sun_pontiff_gloves():
    m = arm_sleeve(PONTIFF, (6.2, 5.6))
    m += column([(-8.5, 5.4, 5.4), (-15.5, 5.0, 5.0)], 6, PONTIFF_GOLD)
    m += cuff(-15.5, 5.0, PONTIFF_GOLD, 1.4, 0.8)
    m += fist(PONTIFF, 0.4)
    m += lit(sun((0, 4.8, FIST_Z), 2.0, SUNFIRE, rays=6, thick=0.5))
    return m


def sun_pontiff_pants(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 6.6, 5.4, PONTIFF)
        shin = shin_tube(side, 5.0, 4.2, PONTIFF)
        foot = boot_mesh(PONTIFF_GOLD, (7.6, 10.5, 4.4))
        return thigh, shin, foot
    hips = H.pelvis(PONTIFF, 1.2)
    hips += skirt(HIP_Z + 4, 6.0, (12.6, 8.8), (15.4, 12.0), PONTIFF, n=14)
    for k in range(14):
        a = math.radians(360 * k / 14 + 12)
        p = (15.6 * math.sin(a), 12.2 * math.cos(a), 9.0)
        hips += cone(p, (p[0] * 1.02, p[1] * 1.02, 4.8), 1.6, 3, PONTIFF_GOLD, squash=0.4)
    return legs_piece(frame, per_leg, hips)


# --- Ranger: Poacher (drab hood and patched leather), Falconer (a hooded
# falconer's helm with a beak, a feathered mantle, one great gauntlet),
# Stormfeather (an eagle's head helm, a feather cloak, lightning) ---

POACH = "#5c5a3a"
POACH_DARK = "#403e28"
POACH_LIGHT = "#7a7652"
POACH_LEATHER = "#6a4a30"
FALCON = "#7a5534"
FALCON_DARK = "#54391f"
FALCON_CREAM = "#e8dcc0"
BEAK = "#d8b048"
STORM = "#2c3e6a"
STORM_DARK = "#1c2848"
STORM_LIGHT = "#4a62a0"
EAGLE_WHITE = "#f2eee4"
LIGHTNING = "#bfe8ff"


def poacher_helm():
    """A hunter's bycocket: a soft cap with a brim pointed in front and turned
    up behind, one long feather, a scarf round the neck; the hair shows."""
    m = helm_shell(2.2, hz(-0.5), POACH, top_extra=-0.3)
    rx, ry = H.skull_radius(hz(-1.0), 2.2)
    # The brim: a wide ring, pointing forward into a beak, upturned at the back.
    m += column([(hz(-1.6), rx + 4.0, ry + 3.6, 0, -0.4), (hz(-0.6), rx + 2.4, ry + 2.2, 0, -0.4)], 10, POACH_DARK)
    m += cone((0, ry + 0.5, hz(-0.5)), (0, ry + 12.0, hz(2.5)), rx * 1.0, 4, POACH_DARK, squash=0.25)
    m += cone((0, -ry - 0.5, hz(-0.5)), (0, -ry - 4.0, hz(3.5)), rx * 0.6, 4, POACH_DARK, squash=0.3)
    # One long feather swept back from the side.
    m += tube([(rx * 0.8, 3.0, hz(3.0)), (rx + 3.5, -2.0, hz(13.0)), (rx + 4.5, -10.0, hz(19.0)), (rx + 3.5, -18.0, hz(17.0))],
              [1.2, 2.4, 2.2, 0.2], 4, FEATHER, squash=0.4)
    # The scarf.
    m += column([(NECK_Z - 4.0, 13.2, 9.8, 0, -0.6), (NECK_Z - 0.4, 12.4, 9.4, 0, -0.6)], 10, POACH_LEATHER)
    m += tube([(-6.0, 9.0, NECK_Z - 2.0), (-8.0, 8.5, NECK_Z - 8.0), (-7.0, 8.0, NECK_Z - 13.0)], [1.8, 1.6, 0.4], 4, POACH_LEATHER)
    return m


def poacher_chest():
    m = swap(leather_jerkin(), {LEATHER: POACH_LEATHER, LEATHER_DARK: POACH_DARK, LEATHER_LIGHT: POACH_LIGHT})
    # A short drab cape and a rabbit pelt at the belt.
    m += cape(POACH, top=SHOULDER_Z + 1.5, bottom=34.0, spread=0.5, rows=3, cols=5, seed=21)
    m += sphere((-9.0, 7.0, HIP_Z - 2.0), (2.4, 2.0, 4.0), 5, 3, "#9a8a70").jitter(0.4, 3)
    m += quiver(POACH_LEATHER, "#dcd0a4", out=4.2, arrows=3)
    # A strap across the chest with a brass buckle.
    m += tube([front(50, 1.6, -9.0), front(47, 2.0, 0.0), front(44, 1.6, 9.0)], [1.2] * 3, 4, POACH_DARK, squash=0.5)
    m += box(front(47, 2.6), (2.6, 1.0, 2.6), "#c9a23a")
    return m


def poacher_gloves():
    return swap(leather_gloves(), {LEATHER: POACH_LEATHER, LEATHER_DARK: POACH_DARK, LEATHER_LIGHT: POACH_LIGHT})


def poacher_pants(frame):
    return swap(leather_trousers(frame), {LEATHER: POACH, LEATHER_DARK: POACH_DARK, LEATHER_LIGHT: POACH_LIGHT})


def falconer_helm():
    """A falconer's hood made a helm: leather over the crown, a hooked beak
    over the brow, cream feathers at the cheeks and a plume on top."""
    m = helm_shell(2.0, hz(-1.5), FALCON)
    rx, ry = H.skull_radius(hz(1.0), 2.2)
    m += ring_band(hz(-1.5), hz(0.5), rx + 0.4, ry + 0.4, FALCON_DARK, n=10, cy=-0.4)
    brow = on_skull(0, hz(5.5), 2.0)
    m += tube([brow, (0, brow[1] + 3.0, brow[2] - 1.0), (0, brow[1] + 3.8, brow[2] - 4.4)], [2.6, 1.8, 0.0], 5, BEAK)
    for side in (-1, 1):
        m += feathers(on_skull(side * 70, hz(0), 2.0), (side * 0.3, -1), 4, FALCON_CREAM, length=7, spread=30,
                      r=1.6, tip=FALCON, seed=4 + side)
        m += sphere(on_skull(side * 22, hz(4.5), 2.4), (1.0, 0.6, 0.8), 4, 2, "#e8b24a", glow=True)
    m += tube([(0, -1.0, SKULL_TOP + 1.5), (0, -4.0, SKULL_TOP + 6.0), (0, -9.0, SKULL_TOP + 7.0)], [1.6, 2.0, 0.2],
              4, FALCON_CREAM)
    return m


def falconer_chest():
    m = swap(duelist_doublet(), {TEAL: FALCON, TEAL_DARK: FALCON_DARK, WINE: FALCON_DARK, RUFF: FALCON_CREAM,
                                 SILVER: BEAK})
    # A mantle of feathers over the shoulders, in rows.
    for row in range(3):
        z = SHOULDER_Z + 2.5 - row * 3.2
        for k in range(14):
            a = math.radians(-120 + k * (240 / 13))
            r = 13.0 + row * 1.2
            base = (math.sin(a) * r, math.cos(a) * r * 0.66, z)
            tip = (math.sin(a) * (r + 1.5), math.cos(a) * (r * 0.66 + 1.0), z - 5.5)
            m += cone(base, tip, 1.8, 3, FALCON_CREAM if (k + row) % 2 else FALCON, squash=0.4)
    return m


def falconer_gloves():
    """The falconer's great gauntlet, flared to the elbow."""
    m = arm_sleeve(FALCON)
    m += forearm(FALCON_DARK, (5.6, 5.0))
    m += cuff(-6.5, 6.8, FALCON_DARK, 4.0, 2.0) + cuff(-6.0, 8.2, FALCON_CREAM, 0.6, 0.2)
    m += fist(FALCON_DARK, 0.9)
    m += feathers((4.0, 1.0, -8.0), (1, -0.6), 3, FALCON_CREAM, length=5, spread=24, r=1.1, seed=5)
    return m


def falconer_pants(frame):
    return swap(duelist_breeches(frame), {TEAL: FALCON, BLACK_LEATHER: FALCON_DARK})


def stormfeather_helm():
    """An eagle's head helm: white feathers over the crown, a gold beak over
    the brow, glowing eyes and a crest sweeping back."""
    m = helm_shell(2.4, hz(-2.5), EAGLE_WHITE)
    rx, ry = H.skull_radius(hz(1.0), 2.6)
    m += ring_band(hz(-2.5), hz(-0.5), rx + 0.6, ry + 0.6, STORM, n=10, cy=-0.4)
    brow = on_skull(0, hz(6.0), 2.4)
    m += tube([brow, (0, brow[1] + 4.0, brow[2] - 0.6), (0, brow[1] + 5.4, brow[2] - 5.6)], [3.0, 2.2, 0.0], 6,
              PONTIFF_GOLD)
    for side in (-1, 1):
        m += sphere(on_skull(side * 26, hz(5.0), 2.6), (1.2, 0.7, 0.9), 4, 2, LIGHTNING, glow=True)
        m += feathers(on_skull(side * 80, hz(2), 2.4), (side * 0.2, -1), 5, EAGLE_WHITE, length=8, spread=34,
                      r=1.8, tip=STORM_LIGHT, seed=8 + side)
    for k in range(5):
        a = math.radians(170 + (k - 2) * 12)
        base = on_skull(math.degrees(a) % 360 if k else 180, hz(9 - k), 2.2)
        m += cone(base, (base[0] * 1.3, base[1] - 10 - k, base[2] + 6 - k * 1.5), 2.0, 3, STORM_LIGHT if k % 2 else
                  EAGLE_WHITE, squash=0.4)
    return m


def stormfeather_chest():
    m = torso(STORM, pad=1.1)
    m += torso_band(HIP_Z + 2.5, HIP_Z + 5.0, 1.9, PONTIFF_GOLD)
    for k in range(4):
        m += box(front(36 + k * 4, 1.4), (1.6, 1.0, 1.6), PONTIFF_GOLD)
    # A lightning bolt down the front.
    bolt = [front(48, 1.8, -3), front(43, 1.8, 2), front(41, 1.8, -2), front(35, 1.8, 3)]
    m += lit(tube(bolt, [0.8] * 4, 3, LIGHTNING))
    # The feather cloak, white over blue, and feathered pauldrons.
    m += cape(STORM_DARK, bottom=10.0, spread=1.2, back=1.1, seed=13)
    for row in range(2):
        z = SHOULDER_Z + 1.5 - row * 4
        for k in range(12):
            a = math.radians(95 + k * (170 / 11))
            r = 13.6 + row
            base = (math.sin(a) * r, math.cos(a) * 9.2 - 0.5, z)
            m += cone(base, (math.sin(a) * (r + 3), math.cos(a) * 11 - 0.5, z - 12), 2.2, 3,
                      EAGLE_WHITE if (k + row) % 2 else STORM_LIGHT, squash=0.35)
    for side in (-1, 1):
        m += feathers((side * (SHOULDER_X + 1), 0, SHOULDER_Z + 3), (side, -0.4), 4, EAGLE_WHITE, length=8,
                      spread=50, r=2.0, tip=STORM_LIGHT, seed=2 + side)
    m += quiver(EAGLE_WHITE, PONTIFF_GOLD, fletch=EAGLE_WHITE, out=7.0, arrows=5)
    return m


def stormfeather_gloves():
    m = arm_sleeve(STORM)
    m += forearm(STORM_DARK, (5.2, 4.7))
    m += cuff(-9.0, 5.8, PONTIFF_GOLD, 2.6, 1.2)
    m += lit(tube([(1.0, 5.4, -10.5), (-1.0, 5.6, -13.0), (1.0, 5.4, -15.5)], [0.5] * 3, 3, LIGHTNING))
    m += fist(STORM_DARK, 0.6)
    return m


def stormfeather_pants(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 7.0, 5.6, STORM)
        x = side * HIP_X
        shin = shin_tube(side, 5.6, 4.6, STORM_DARK)
        shin += box((x, 3.6, KNEE_Z - 5), (5.4, 2.0, 8.0), PONTIFF_GOLD, top_scale=(0.8, 1.0))
        foot = boot_mesh(STORM_DARK, (8.2, 11.5, 5.8), toe=PONTIFF_GOLD)
        return thigh, shin, foot
    return legs_piece(frame, per_leg, H.pelvis(STORM, 1.2))


# --- Crusader: Squire (a quilted gambeson, a kettle hat), Lionheart (gilded
# plate, a lion's mane round the helm, crimson), Seraph (white and gold plate,
# wings on the helm, feathered pauldrons, a burning halo) ---

GAMBESON = "#b8a888"
GAMBESON_DARK = "#958868"
GILT = "#d8a43c"
GILT_DARK = "#a07428"
MANE = "#c87a2c"
MANE_LIGHT = "#e8a84a"
SERAPH = "#ecebe6"
SERAPH_MID = "#c8c8cc"
HALO_FIRE = "#ffc860"


def squire_helm():
    """A kettle hat: an iron cap with a wide brim, over a padded coif."""
    rx, ry = H.skull_radius(hz(0), 2.4)
    m = helm_shell(2.6, hz(2.5), STEEL_MID, top_extra=1.0)
    m += column([(hz(1.6), rx + 7.5, ry + 7.5, 0, -0.4), (hz(3.0), rx + 1.4, ry + 1.4, 0, -0.4)], 12, STEEL_MID)
    m += tube([on_skull(180, hz(3), 2.6), (0, -0.6, SKULL_TOP + 3.6), on_skull(0, hz(3), 2.6)], [0.8] * 3, 4, STEEL)
    m += column([(NECK_Z - 2, 13.0, 9.0, 0, -1.0), (hz(-6), rx + 0.8, ry + 0.4, 0, -1.4), (hz(2), rx + 0.6, ry + 0.3, 0, -1.0)],
                10, GAMBESON)
    return _cut_front(m, hz(-6.5), hz(1.5), 55)


def squire_chest():
    m = torso(GAMBESON, pad=1.5)
    for k in range(6):
        z = HIP_Z + 4 + k * 3.6
        m += torso_band(z, z + 0.7, 1.7, GAMBESON_DARK)
    m += skirt(HIP_Z + 4, 16.0, (13.2, 9.2), (14.4, 10.4), GAMBESON)
    m += torso_band(HIP_Z + 2.5, HIP_Z + 4.5, 2.1, LEATHER_DARK)
    m += box(front(HIP_Z + 3.5, 2.6), (2.6, 1.0, 2.6), STEEL)
    return m


def squire_gloves():
    return swap(leather_gloves(), {LEATHER: GAMBESON, LEATHER_DARK: LEATHER_DARK, LEATHER_LIGHT: LEATHER})


def squire_pants(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 6.8, 5.4, MAIL)
        shin = shin_tube(side, 5.4, 4.4, MAIL)
        foot = boot_mesh(LEATHER_DARK, (8.2, 11.4, 6.0))
        return thigh, shin, foot
    return legs_piece(frame, per_leg, H.pelvis(GAMBESON, 1.2))


def lionheart_helm():
    m = swap(templar_great_helm(), {STEEL: GILT, STEEL_LIGHT: GILT_DARK, GOLD: CRIMSON})
    rx, ry = H.skull_radius(hz(0), 2.6)
    # A lion's mane framing the helm: big tufts round the sides and the back,
    # from the crown down to the shoulders, and the lion's ears on top.
    mane = Mesh()
    for row, (z, grow, n) in enumerate(((hz(9), 1.0, 9), (hz(2), 2.8, 11), (hz(-5), 3.6, 12))):
        for k in range(n):
            a = math.radians(65 + k * 230 / (n - 1))
            p = ((rx + grow) * math.sin(a), (ry + grow) * math.cos(a) - 0.4, z)
            mane += sphere(p, (3.8, 3.4, 4.6), 5, 3, MANE if (k + row) % 2 else MANE_LIGHT)
    m += mane.jitter(0.5, 43)
    for side in (-1, 1):
        m += sphere((side * 7.0, -1.0, hz(13.0)), (2.6, 1.6, 2.6), 5, 2, GILT)
    return m


def lionheart_chest():
    m = swap(templar_tabard(), {TABARD: CRIMSON, CROSS: GILT, MAIL: GILT_DARK, STEEL: GILT, STEEL_MID: GILT_DARK,
                                GOLD: GILT})
    m += fur_ring(SHOULDER_Z + 2.4, 9.6, 7.2, MANE, MANE_LIGHT, n=12, size=2.8, seed=31)
    return m


def lionheart_gloves():
    return swap(templar_gauntlets(), {STEEL: GILT, STEEL_MID: GILT_DARK, MAIL: GILT_DARK, GOLD: CRIMSON})


def lionheart_pants(frame):
    m = swap(templar_greaves(frame), {STEEL: GILT, STEEL_MID: GILT_DARK, MAIL: CRIMSON})
    return m


def seraph_helm():
    m = swap(templar_great_helm(), {STEEL: SERAPH, STEEL_LIGHT: GILT})
    rx, ry = H.skull_radius(hz(4), 2.6)
    # A wing on each side of the helm.
    for side in (-1, 1):
        m += wing((side * (rx + 0.8), -1.0, hz(3)), side, SERAPH, SERAPH_MID, size=1.25, seed=6 + side, sweep=22)
    return m


def seraph_chest():
    m = swap(templar_tabard(), {TABARD: SERAPH, CROSS: (HALO_FIRE, True), MAIL: SERAPH_MID, STEEL: SERAPH,
                                STEEL_MID: GILT, GOLD: GILT})
    for side in (-1, 1):
        # One tier of feathers (three, and a halo on the helm, until the art review of 2026-11-10: too busy).
        for k in range(1):
            m += feathers((side * (SHOULDER_X - 1), 0.5 - k, SHOULDER_Z + 4 - k * 2.6), (side, -0.7 - k * 0.3), 4,
                          SERAPH, length=8 - k, spread=40, r=2.0, tip=GILT, seed=3 * k + side)
    m += sun(front(42, 2.6), 3.4, GILT, rays=8)
    return m


def seraph_gloves():
    return swap(templar_gauntlets(), {STEEL: SERAPH, STEEL_MID: GILT, MAIL: SERAPH_MID, GOLD: (HALO_FIRE, True)})


def seraph_pants(frame):
    return swap(templar_greaves(frame), {STEEL: SERAPH, STEEL_MID: GILT, MAIL: SERAPH_MID})


# --- Gladiator: Pit Fighter (rags and one bronze shoulder guard), Myrmidon
# (blackened bronze, a front-to-back horsehair crest), Imperator (a gold
# galea with a laurel wreath, a purple cape, a lion on the breastplate) ---

PIT_RAG = "#8a7a5a"
PIT_RAG_DARK = "#64583e"
BLACK_BRONZE = "#3e3632"
BLACK_BRONZE_MID = "#5a4e44"
HORSEHAIR = "#1e1a1a"
IMP_GOLD = "#e0b24a"
IMP_GOLD_DARK = "#a87c2e"
PURPLE = "#5a2470"
PURPLE_DARK = "#3c1650"
LAUREL = "#8aa040"


def pit_fighter_helm():
    return swap(leather_cap(), {LEATHER: PIT_RAG, LEATHER_DARK: PIT_RAG_DARK, LEATHER_LIGHT: ROPE_TAN})


def pit_fighter_chest():
    m = torso(SKIN, pad=0.3)
    for side in (-1, 1):
        m += tube([front(53, 0.9, side * 9), front(44, 1.0, 0), front(HIP_Z + 5, 0.9, -side * 9)], [1.6, 1.6, 1.6],
                  4, PIT_RAG).jitter(0.3, 2 + side)
    m += pauldron(1, BRONZE, 1.0, BRONZE_DARK, layers=2)
    m += torso_band(HIP_Z + 1, HIP_Z + 4.0, 1.6, PIT_RAG_DARK)
    m += torso_band(HIP_Z + 2.0, HIP_Z + 3.0, 2.0, ROPE_TAN)
    return m


def pit_fighter_gloves():
    m = arm_sleeve(SKIN, (5.6, 4.7))
    m += forearm(SKIN, (4.9, 4.4))
    for z in (-10.5, -13.0, -15.5):
        m += cuff(z, 4.9, PIT_RAG, 1.6, 0.3).jitter(0.2, int(-z))
    m += fist(PIT_RAG_DARK, 0.4)
    return m


def pit_fighter_pants(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 6.6, 5.4, PIT_RAG).jitter(0.3, 4 + side)
        shin = shin_tube(side, 4.8, 4.0, SKIN)
        shin += shin_tube(side, 5.0, 4.6, PIT_RAG_DARK, z0=ANKLE_Z + 4, z1=ANKLE_Z + 1)
        foot = boot_mesh(LEATHER, (7.8, 10.6, 3.8))
        return thigh, shin, foot
    hips = H.pelvis(PIT_RAG_DARK, 1.0) + ring_band(HIP_Z + 2, HIP_Z + 4, 12.0, 8.2, ROPE_TAN)
    return legs_piece(frame, per_leg, hips)


def myrmidon_helm():
    """A murmillo helm: polished steel, a broad brim, a tall fin crest front to back, a grille visor."""
    rx, ry = H.skull_radius(hz(1.0), 2.0)
    m = helm_shell(2.2, hz(-1.5), STEEL)
    m += column([(hz(-0.6), rx + 6.5, ry + 6.0, 0, -0.4), (hz(0.8), rx + 3.6, ry + 3.4, 0, -0.4),
                 (hz(1.6), rx + 1.0, ry + 1.0, 0, -0.4)], 10, STEEL_MID)
    m += ring_band(hz(-0.9), hz(-0.1), rx + 6.6, ry + 6.1, BRONZE, n=10, cy=-0.4)
    m += ring_band(hz(2.6), hz(4.0), rx + 0.4, ry + 0.4, BRONZE, n=10, cy=-0.4)
    # The fin crest, a tall blade of crimson from brow to nape, bronze along its edge.
    top = SKULL_TOP + 1.5
    fin = [(ry + 2.0, top - 6.0), (ry - 1.0, top + 4.0), (ry - 7.0, top + 10.0), (-ry + 3.0, top + 8.0),
           (-ry - 3.0, top - 1.0), (-ry - 3.0, top - 6.0)]
    m += slab(fin, 2.4, CREST, axis="x", inset=0.3)
    m += tube([(0.0, y, z) for y, z in fin[:5]], [0.7] * 5, 4, BRONZE)
    # The grille visor over the face, and cheek plates.
    for a in (-24, -8, 8, 24):
        p = on_skull(a, hz(-1.8), 1.6)
        m += box(p, (0.9, 1.0, 7.4), STEEL_DARK)
    for z in (hz(-3.8), hz(-0.4)):
        m += ring_band(z, z + 0.9, rx + 1.6, ry + 1.6, BRONZE, n=10, cy=-0.4).scale(1.0, 1.0, 1.0)
    for side in (-1, 1):
        c = on_skull(side * 66, hz(-3.5), 1.6)
        m += box(c, (3.0, 4.6, 8.0), STEEL, top_scale=(1.0, 1.2)).rot("z", side * -25, about=c)
    m += column([(hz(-3.5), rx + 2.5, ry + 2.0, 0, -3.0), (hz(0.0), rx + 1.4, ry + 1.0, 0, -1.6)], 10, STEEL_MID)
    return m


def myrmidon_chest():
    m = torso(STEEL, pad=1.0)
    m += torso_band(HIP_Z + 1, HIP_Z + 4.5, 1.7, BRONZE)
    m += torso_band(SHOULDER_Z - 1.5, SHOULDER_Z - 0.3, 1.5, BRONZE)
    # Muscle lines and a bronze boss on the chest, a crimson sash across it.
    m += box(front(44, 1.6, 0), (6.0, 1.4, 5.0), BRONZE, top_scale=(0.9, 0.8))
    m += tube([front(53, 1.6, 8.5), front(46, 2.0, 3.0), front(38, 2.0, -3.0), front(HIP_Z + 4, 2.0, -8.5)],
              [2.2] * 4, 4, CREST, squash=0.5)
    # Crimson pteruges strips at the hips, bronze studs on them.
    for k in range(9):
        a = math.radians(-96 + k * 24)
        p = (math.sin(a) * 12.2, math.cos(a) * 8.8, HIP_Z - 3.5)
        m += box(p, (3.8, 1.0, 8.0), CREST if k % 2 else BRONZE_DARK).rot("z", -math.degrees(a), about=p)
        m += sphere((p[0] * 1.02, p[1] * 1.02 + 0.7, p[2] + 2.0), 0.7, 4, 2, BRONZE)
    # The one big shoulder: four overlapping steel and bronze plates on the weapon side.
    m += pauldron(1, STEEL_LIGHT, 1.55, STEEL, layers=4)
    m += pauldron(1, BRONZE, 1.62, BRONZE, layers=1).move(0.5, 0, 0.8)
    m += (tube([(SHOULDER_X + 5, 0.4, SHOULDER_Z + 4), (SHOULDER_X + 10, 0.4, SHOULDER_Z - 1)], [0.8, 0.8], 4, CREST))
    # A bare-ish left side: a leather strap and a bronze disc.
    m += pauldron(-1, LEATHER_DARK, 0.7, STRAP, layers=1)
    # The back: a crimson half cloak and a bronze disc.
    m += cape(CREST, bottom=26.0, spread=0.7, rows=3, back=0.8, seed=9)
    m += sphere(back(40, 3.0), (4.2, 1.0, 4.2), 8, 3, BRONZE)
    m += sphere(back(40, 3.6), (2.0, 0.8, 2.0), 6, 2, CREST)
    return m


def myrmidon_gloves():
    m = arm_sleeve(CREST, (5.6, 4.7))
    for k in range(4):
        z = 1.5 - k * 4.4
        m += column([(z - 4.0, 5.2 - k * 0.15, 5.0), (z, 6.0 - k * 0.15, 5.8)], 6, STEEL_LIGHT if k % 2 else STEEL)
    m += forearm(STEEL, (5.0, 4.5))
    m += cuff(-14.5, 4.9, BRONZE, 1.4, 0.4)
    m += fist(LEATHER_DARK, 0.4)
    return m


def myrmidon_pants(frame):
    return swap(gladiator_greaves(frame), {BRONZE: STEEL, LEATHER_DARK: "#6a1a22", CREST: BRONZE, LEATHER: LEATHER_DARK})


def imperator_helm():
    m = swap(crested_galea(), {BRONZE: IMP_GOLD, BRONZE_DARK: IMP_GOLD_DARK, CREST: PURPLE})
    rx, ry = H.skull_radius(hz(3.0), 2.6)
    for k in range(18):
        a = math.radians(-160 + k * 320 / 17)
        p = (rx * math.sin(a), ry * math.cos(a) - 0.4, hz(3.0) + 0.8 * (k % 2))
        m += cone(p, (p[0] + 2.4 * math.cos(a), p[1] - 2.4 * math.sin(a), p[2] + 1.6), 1.2, 3, LAUREL, squash=0.4)
    return m


def imperator_chest():
    m = torso(IMP_GOLD, pad=1.0)
    # The muscle cuirass's lines and a lion's head on the chest.
    m += torso_band(HIP_Z + 1, HIP_Z + 4.5, 1.6, PURPLE)
    c = front(44, 2.0)
    m += sphere(c, (3.4, 1.6, 3.6), 6, 3, IMP_GOLD_DARK)
    m += fur_ring(c[2], 4.6, 1.0, IMP_GOLD_DARK, IMP_GOLD, n=10, size=1.6, seed=5).move(0, c[1], 0)
    m += sphere((0, c[1] + 1.4, c[2] - 1.0), (1.4, 1.0, 1.2), 4, 2, IMP_GOLD)
    for k in range(7):
        a = math.radians(-70 + k * 23)
        p = (math.sin(a) * 12.0, math.cos(a) * 8.6, HIP_Z - 4.0)
        m += box(p, (3.6, 1.0, 7.5), PURPLE if k % 2 else IMP_GOLD_DARK).rot("z", -math.degrees(a), about=p)
    for side in (-1, 1):
        m += pauldron(side, IMP_GOLD, 1.1, IMP_GOLD_DARK, layers=2)
    m += cape(PURPLE, bottom=10.0, spread=1.1, seed=17)
    return m


def imperator_gloves():
    return swap(gladiator_manica(), {SKIN: PURPLE, STEEL: IMP_GOLD, STEEL_MID: IMP_GOLD_DARK, LEATHER: IMP_GOLD_DARK})


def imperator_pants(frame):
    return swap(gladiator_greaves(frame), {BRONZE: IMP_GOLD, LEATHER_DARK: PURPLE_DARK, CREST: PURPLE,
                                           LEATHER: IMP_GOLD_DARK})


# --- Monk: Novice (a sleeveless hemp gi, bare arms, a rope belt, a
# headband), Pilgrim (tier 2, armor.py: a straw kasa, the saffron robe, a
# mala), Iron Lotus (lacquered iron lamellar, lotus-petal shoulders, a lotus
# crown), Ascended (white and gold silk, a floating ribbon and a wheel of
# light behind the back, a third eye) ---

NOVICE = "#8c8478"
NOVICE_DARK = "#6a6458"
HEMP = "#b0a68e"
LOTUS = "#d06a88"
LOTUS_DARK = "#9a4462"
LOTUS_LIGHT = "#f0a8bc"
LACQUER = "#2e2a30"
LACQUER_MID = "#4a4450"
ASCEND = "#f4f0e6"
ASCEND_GOLD = "#ecc35a"
SILK = "#f2d88c"
LIGHT = "#fff0b0"


def novice_helm():
    rx, ry = H.skull_radius(hz(4), 1.4)
    m = column([(hz(3.0), rx + 0.3, ry + 0.3, 0, -0.3), (hz(5.0), rx, ry, 0, -0.3)], 10, NOVICE)
    knot = on_skull(-100, hz(4), 1.6)
    m += box(knot, (2.4, 3.0, 2.6), NOVICE_DARK)
    for k in (0, 1):
        m += tube([knot, (knot[0] - 1.5, knot[1] - 1 - k * 2, knot[2] - 4), (knot[0] - 2.0, knot[1] - 2 - k * 3,
                                                                               knot[2] - 9 + k)],
                  [1.2, 1.0, 0.5], 4, NOVICE, squash=0.4)
    return m


def novice_chest():
    """A sleeveless hemp gi, its collar crossed, a rope belt."""
    m = torso(HEMP, pad=1.0)
    m += column([(SHOULDER_Z + 1, 14.6, 8.4, 0, 0.2), (SHOULDER_Z - 4, 15.8, 9.4, 0, 0.4)], 8, SKIN)
    m += skirt(HIP_Z + 4, 18.0, (12.4, 8.6), (13.6, 9.8), HEMP, points=1)
    for side in (-1, 1):
        m += tube([(side * 7.5, 6.0, 53.5), front(46, 1.6, side * 3), front(38, 1.8, -side * 5),
                   front(HIP_Z + 5, 1.8, -side * 8)], [1.0] * 4, 4, NOVICE_DARK, squash=0.5)
    m += torso_band(HIP_Z + 3.0, HIP_Z + 4.6, 2.0, ROPE_TAN)
    m += box(front(HIP_Z + 3.8, 2.6, 3), (2.4, 1.4, 2.0), ROPE_TAN)
    for k in (0, 1):
        m += tube([front(HIP_Z + 3, 2.6, 3 + k), (4 + k * 1.6, 11.2, HIP_Z - 3), (4.4 + k * 2, 11.6, HIP_Z - 8)],
                  [0.7, 0.6, 0.5], 4, ROPE_TAN)
    m += box(front(41, 1.6, 6), (3.6, 0.8, 3.0), NOVICE).rot("y", 10, about=front(41, 1.6, 6))
    return m


def novice_gloves():
    """Bare arms, the forearms and fists bound in cloth."""
    m = tube([(0, 0, 1.6), (0, 0, -10.5)], [5.6, 4.8], 6, SKIN)
    m += forearm(WRAP, (4.6, 4.2), z=(-10.0, -17.0))
    for k in range(4):
        z = -10.5 - k * 1.8
        m += column([(z - 0.6, 4.7, 4.5), (z, 4.9, 4.7)], 6, "#d6ccb6").rot("x", 14, about=(0, 0, z))
    m += fist(WRAP, 0.3)
    return m


def novice_pants(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 8.4, 7.4, NOVICE)
        shin = shin_tube(side, 7.4, 5.0, NOVICE, z1=ANKLE_Z + 6)
        x = side * HIP_X
        for k in range(4):
            z = ANKLE_Z + 7.5 - k * 1.8
            shin += column([(z - 0.6, 4.6, 4.4, x, 0.2), (z, 4.8, 4.6, x, 0.2)], 6, WRAP).rot(
                "x", 12, about=(x, 0.2, z))
        foot = boot_mesh(STRAW, (7.4, 10.5, 3.0))
        return thigh, shin, foot
    return legs_piece(frame, per_leg, H.pelvis(NOVICE, 1.4))


def _petal(length, width, color, tip=None):
    """A lotus petal: a pointed oval slab along +z."""
    pts = [(0, 0), (width * 0.5, length * 0.3), (width * 0.42, length * 0.7), (0, length),
           (-width * 0.42, length * 0.7), (-width * 0.5, length * 0.3)]
    m = slab(pts, 0.9, color, axis="y")
    if tip:
        m += slab([(0, length * 0.62), (width * 0.24, length * 0.8), (0, length * 1.01), (-width * 0.24, length * 0.8)],
                  1.0, tip, axis="y").move(0, 0.3, 0)
    return m


def iron_lotus_helm():
    """An iron crown on a shaven head, a lotus opening on the brow."""
    rx, ry = H.skull_radius(hz(3.5), 2.0)
    m = ring_band(hz(2.2), hz(5.0), rx, ry, LACQUER, n=12, cy=-0.4)
    m += ring_band(hz(2.0), hz(2.6), rx + 0.3, ry + 0.3, LOTUS, n=12, cy=-0.4)
    for k, (a, l) in enumerate(((0, 17.0), (-24, 14.0), (24, 14.0), (-48, 10.0), (48, 10.0))):
        base = on_skull(a, hz(2.6), 3.0)
        p = _petal(l, 6.4 if k == 0 else 5.4, LOTUS if k % 2 == 0 else LOTUS_DARK, LOTUS_LIGHT)
        p = p.rot("x", -22).rot("y", a * 0.6).rot("z", -a)
        m += p.move(*base)
    m += sphere(on_skull(0, hz(4.0), 3.2), (1.2, 0.9, 1.2), 5, 2, LIGHT, glow=True)
    return m


def iron_lotus_chest():
    """Lacquered iron lamellar laced in pink, lotus-petal shoulders, a high
    collar and a sash with long tails."""
    m = torso(LACQUER, pad=1.2)
    for k, z in enumerate((HIP_Z + 5.5, 34.5, 38.5, 42.5, 46.5)):
        m += torso_band(z, z + 2.8, 1.9, LACQUER_MID if k % 2 else LACQUER)
        m += torso_band(z + 2.8, z + 3.4, 2.0, LOTUS)
    m += skirt(HIP_Z + 4, 15.0, (13.0, 9.2), (15.0, 11.0), LACQUER, points=1)
    m += skirt(17.2, 15.0, (14.6, 10.6), (15.1, 11.1), LOTUS, n=10)
    m += column([(SHOULDER_Z + 1.5, 10.6, 7.6, 0, 0), (SHOULDER_Z + 5.8, 9.4, 7.0, 0, 0)], 10, LACQUER_MID)
    m += torso_band(HIP_Z + 1.5, HIP_Z + 5.0, 2.6, LOTUS_DARK)
    for side in (-1, 1):
        m += tube([front(HIP_Z + 3, 3.0, side * 5), (side * 5.5, 11.6, HIP_Z - 6), (side * 6.2, 12.4, HIP_Z - 14)],
                  [1.6, 1.4, 1.2], 4, LOTUS_DARK, squash=0.4)
        # Three petals fanning over each shoulder.
        for k, a in enumerate((-35, 0, 35)):
            p = _petal(13.0 - abs(a) / 12, 8.0, LOTUS if k == 1 else LOTUS_DARK, LOTUS_LIGHT)
            p = p.rot("y", side * 115).rot("z", -side * a)
            m += p.move(side * (SHOULDER_X - 2.0), a * 0.1, SHOULDER_Z + 4.0)
    return m


def iron_lotus_gloves():
    m = arm_sleeve(LACQUER_MID, (6.0, 5.4))
    m += column([(-8.5, 5.6, 5.6), (-15.5, 5.2, 5.2)], 8, LACQUER)
    for z in (-10.0, -12.5, -15.0):
        m += column([(z - 0.5, 5.5, 5.5), (z, 5.6, 5.6)], 8, LOTUS)
    m += fist(LACQUER_MID, 0.4)
    m += dots([(x, 4.6, FIST_Z + 1.2) for x in (-2.4, 0, 2.4)], 0.8, STEEL_LIGHT, glow=False)
    return m


def iron_lotus_pants(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 8.8, 7.8, LACQUER_MID)
        shin = shin_tube(side, 7.6, 5.4, LACQUER_MID, z1=ANKLE_Z + 5)
        x = side * HIP_X
        shin += box((x, 4.8, (KNEE_Z + ANKLE_Z) / 2 + 1), (5.4, 1.6, 9.0), LACQUER)
        shin += box((x, 5.6, KNEE_Z), (4.2, 1.4, 2.4), LOTUS)
        foot = boot_mesh(LACQUER, (7.8, 10.8, 5.0))
        return thigh, shin, foot
    return legs_piece(frame, per_leg, H.pelvis(LACQUER_MID, 1.4))


def ascended_helm():
    """A thin gold diadem with a glowing third eye, a ring of light above."""
    rx, ry = H.skull_radius(hz(3.0), 1.6)
    m = ring_band(hz(2.4), hz(3.6), rx, ry, ASCEND_GOLD, n=12, cy=-0.4)
    eye = on_skull(0, hz(3.0), 2.2)
    m += slab([(-2.6, 0), (0, 1.8), (2.6, 0), (0, -1.8)], 0.8, ASCEND_GOLD, axis="y").move(*eye)
    m += sphere((eye[0], eye[1] + 0.6, eye[2]), (1.2, 0.7, 1.4), 5, 2, LIGHT, glow=True)
    m += loop(9.5, LIGHT, n=16, thick=0.7, glow=True).rot("x", 12).move(0, -2.0, SKULL_TOP + 6.0)
    return m


def ascended_chest():
    """A white silk wrap robe trimmed in gold and a wheel of light behind the back (the floating ribbon and the
    motes went 2026-11-10, art review: one accessory, the wheel)."""
    m = torso(ASCEND, pad=1.0)
    m += skirt(HIP_Z + 4, 17.0, (12.6, 8.8), (14.0, 10.2), ASCEND, points=1)
    for side in (-1, 1):
        m += tube([(side * 7.5, 6.0, 53.5), front(46, 1.6, side * 3), front(38, 1.7, -side * 5),
                   front(HIP_Z + 5, 1.7, -side * 8)], [0.9] * 4, 4, ASCEND_GOLD, squash=0.5)
    m += torso_band(HIP_Z + 2.0, HIP_Z + 5.0, 2.2, ASCEND_GOLD)
    # The wheel of light: a rim, eight spokes and a hub, upright behind the back.
    wheel = loop(12.0, LIGHT, n=16, thick=0.8) + loop(8.0, ASCEND_GOLD, n=12, thick=0.5)
    for k in range(8):
        a = math.pi * k / 4
        wheel += tube([(0, 0, 0), (12.0 * math.cos(a), 12.0 * math.sin(a), 0)], [0.5, 0.5], 3, ASCEND_GOLD)
    wheel += sphere((0, 0, 0), 2.0, 6, 3, LIGHT)
    m += lit(wheel.rot("x", 90)).move(0, -14.5, 42)
    return m


def ascended_gloves():
    m = arm_sleeve(ASCEND, (5.8, 5.0), z=(1.8, -7.0))
    m += tube([(0, 0, -6.5), (0, 0, -10.5)], [5.0, 4.6], 6, SKIN)
    m += forearm(ASCEND, (4.8, 4.3), z=(-10.0, -17.0))
    for z in (-11.0, -13.5, -16.0):
        m += column([(z - 0.6, 5.0, 4.8), (z, 5.1, 4.9)], 6, ASCEND_GOLD)
    m += fist(ASCEND, 0.3)
    m += sphere((0, 4.4, FIST_Z + 1.0), (2.6, 0.6, 1.0), 5, 2, LIGHT, glow=True)
    return m


def ascended_pants(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 8.4, 7.4, ASCEND)
        shin = shin_tube(side, 7.4, 5.2, ASCEND, z1=ANKLE_Z + 3.5)
        x = side * HIP_X
        shin += column([(ANKLE_Z + 3.0, 5.2, 5.0, x, 0.2), (ANKLE_Z + 4.0, 5.4, 5.2, x, 0.2)], 6, ASCEND_GOLD)
        foot = boot_mesh(SKIN, (6.8, 9.6, 3.2))
        return thigh, shin, foot
    return legs_piece(frame, per_leg, H.pelvis(ASCEND, 1.4))


# --- Scholar: Scribe (an eyeshade and spectacles, an ink-stained leather
# apron, a scroll case on the back), Runescribe (tier 2, armor.py: an academic
# cap and gown), Loremaster (a burgundy chaperon, a fur-trimmed houppelande,
# a chain of office), Archivist of Ages (a deep teal cowl under rings of
# glowing glyphs, open books on the shoulders, pages orbiting) ---

SCRIBE = "#8a6e4e"
SCRIBE_DARK = "#64503a"
SMOCK = "#e0d6c0"
APRON = "#7a5838"
VISOR = "#3e7a4a"
VISOR_LIGHT = "#6aa874"
INK_STAIN = "#2a2a3a"
QUILL = "#f0ece0"
BURGUNDY = "#6a2438"
BURGUNDY_DARK = "#481828"
ERMINE = "#e8e0cc"
SEAL = "#b8202a"
ARCHIVE = "#1e4a50"
ARCHIVE_DARK = "#123236"
SCRIPT = "#9ef0e0"


def spectacles(color=GOLD):
    """Round wire spectacles over the eyes."""
    m = Mesh()
    for side in (-1, 1):
        ang = side * 25
        c = on_skull(ang, hz(-1.0), 1.0)
        lens = loop(2.4, color, n=10, thick=0.32).rot("x", 90).rot("z", -ang)
        m += lens.move(*c)
        m += tube([on_skull(side * 40, hz(-0.6), 1.0), on_skull(side * 80, hz(-0.2), 1.2)], [0.3, 0.3], 3, color)
    m += tube([on_skull(-12, hz(-0.4), 1.4), on_skull(0, hz(-0.2), 1.8), on_skull(12, hz(-0.4), 1.4)], [0.3] * 3, 3,
              color)
    return m


def scribe_helm():
    """A green eyeshade, round spectacles and a quill over the ear."""
    rx, ry = H.skull_radius(hz(3.6), 1.4)
    m = column([(hz(2.6), rx + 0.2, ry + 0.2, 0, -0.3), (hz(4.6), rx, ry, 0, -0.3)], 12, VISOR, cap_top=False,
               cap_bottom=False)
    brim = slab([(-8.5, -1.0), (8.5, -1.0), (7.0, 6.5), (-7.0, 6.5)], 0.8, VISOR_LIGHT, axis="z")
    m += brim.rot("x", -16).move(0, ry - 0.6, hz(4.2))
    m += spectacles()
    ear = on_skull(85, hz(0.5), 1.6)
    m += tube([(ear[0], ear[1] + 4.0, ear[2] - 2.0), (ear[0] + 0.4, ear[1] - 2.0, ear[2] + 3.0),
               (ear[0] + 0.8, ear[1] - 5.0, ear[2] + 8.0)], [0.4, 1.2, 0.2], 4, QUILL)
    return m


def scribe_chest():
    """A linen shirt under an ink-stained leather apron with a pocket of
    quills, a satchel strap and a scroll case across the back."""
    m = torso(SMOCK, pad=1.0)
    m += skirt(HIP_Z + 4, 19.0, (12.4, 8.6), (13.2, 9.4), SMOCK)

    def apron_y(z):
        return front(z, 2.0)[1] if z >= HIP_Z + 2 else 10.0 + (HIP_Z + 2 - z) * 0.12

    rows = [[(x * (0.85 if z > 42 else 1.0), apron_y(z) + (0.0 if abs(x) < 8 else -1.2), z) for x in (-9, -4.5, 0, 4.5, 9)]
            for z in (46, 40, 34, HIP_Z + 2, 20, 13)]
    m += sheet(rows, APRON, seed=5, jitter=0.1)
    for side in (-1, 1):
        m += tube([(side * 7.6, apron_y(46), 46), (side * 5.0, 5.0, 54.0)], [0.5, 0.5], 3, SCRIBE_DARK)
    m += box((4.0, apron_y(30) + 0.7, 30.0), (6.0, 0.8, 5.0), SCRIBE_DARK)
    for k, x in enumerate((2.6, 4.4, 5.8)):
        m += tube([(x, apron_y(30) + 1.0, 31.0), (x - 0.6 + k * 0.4, apron_y(30) + 1.6, 38.5 - k)], [0.3, 1.0], 4,
                  QUILL)
    for x, z, sz in ((-4, 40, 1.8), (-6, 22, 1.4), (5, 17, 2.0)):
        m += sphere((x, apron_y(z) + 0.6, z), (sz, 0.4, sz * 0.8), 5, 2, INK_STAIN)
    # The satchel strap, and the scroll case across the back.
    m += tube([(-12, 3, SHOULDER_Z + 1), front(44, 2.4, -4), front(36, 2.4, 6), (13, 2, HIP_Z + 2)], [0.8] * 4, 4,
              SCRIBE_DARK, squash=0.5)
    case = [(-11.0, -11.0, 53.0), (9.0, -12.0, 30.0)]
    m += tube(case, [2.6, 2.6], 8, SCRIBE)
    for p in case:
        m += sphere(p, (2.9, 2.9, 2.9), 6, 2, BRONZE)
    return m


def scribe_gloves():
    m = arm_sleeve(SMOCK, (6.0, 5.4), z=(1.8, -8.5))
    m += column([(-9.5, 5.6, 5.6), (-7.0, 6.0, 6.0)], 6, SMOCK)
    m += column([(-3.0, 6.0, 6.0), (-1.8, 6.1, 6.1)], 6, CRIMSON)
    m += tube([(0, 0, -9.0), (0, 0.2, -17.5)], [4.4, 3.9], 6, SKIN)
    m += fist(SKIN, 0.0)
    m += sphere((1.0, 4.0, FIST_Z - 2.0), (1.6, 0.6, 1.3), 4, 2, INK_STAIN)
    return m


def scribe_pants(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 7.2, 6.2, SCRIBE)
        shin = shin_tube(side, 5.6, 4.6, SMOCK)
        shin += shin_tube(side, 6.0, 5.6, SCRIBE, z0=KNEE_Z + 2.0, z1=KNEE_Z - 1.5)
        foot = boot_mesh(SCRIBE_DARK, (7.6, 10.8, 4.6)) + box((0, 4.6, 0.6), (2.6, 1.0, 1.6), BRONZE)
        return thigh, shin, foot
    return legs_piece(frame, per_leg, H.pelvis(SCRIBE, 1.2))


def loremaster_helm():
    """A burgundy chaperon: a padded roll round the head, a puffed crown and a
    long tail of cloth down to the shoulder; round spectacles."""
    rx, ry = H.skull_radius(hz(4.0), 3.2)
    m = helm_shell(2.4, hz(2.5), BURGUNDY_DARK, n=12)
    m += sphere((1.0, -1.0, hz(9.0)), (rx - 1.0, ry - 1.0, 7.0), 8, 3, BURGUNDY).jitter(0.4, 3)
    m += loop((rx + ry) / 2 + 0.6, BURGUNDY, n=14, thick=3.0).move(0, -0.4, hz(3.6))
    m += tube([(-6, -2, hz(10)), (-13, -4, hz(6)), (-15.5, -3, hz(-3)), (-15, -1, NECK_Z - 1), (-14, 1, NECK_Z - 6)],
              [3.0, 2.8, 2.4, 2.0, 1.4], 6, BURGUNDY, squash=0.55)
    m += spectacles()
    return m


def loremaster_chest():
    """A long burgundy houppelande with a standing fur collar and fur hem, a
    gold chain of office and a book hung from the girdle."""
    m = torso(BURGUNDY, pad=1.4, n=12)
    m += skirt(HIP_Z + 4, 9.0, (12.8, 9.0), (17.6, 13.6), BURGUNDY, n=16).jitter(0.4, 6)
    m += skirt(10.6, 9.0, (17.4, 13.4), (18.0, 14.0), ERMINE, n=16)
    m += column([(SHOULDER_Z + 0.5, 12.6, 8.6, 0, 0), (SHOULDER_Z + 5.0, 10.4, 7.6, 0, -0.4)], 12, ERMINE)
    # The chain of office over the shoulders, a medallion with a red seal.
    chain = []
    for k in range(17):
        a = math.radians(-120 + k * 15)
        chain.append((13.0 * math.sin(a), 10.0 * math.cos(a) + 0.8, 50.5 - 7.0 * max(0.0, math.cos(a)) ** 2))
    m += dots(chain, 0.9, GOLD, glow=False)
    m += sphere((0, 12.4, 41.0), (3.0, 1.0, 3.0), 8, 2, GOLD)
    m += sphere((0, 13.2, 41.0), (1.5, 0.6, 1.5), 6, 2, SEAL)
    m += torso_band(HIP_Z + 3.0, HIP_Z + 4.8, 2.2, SCRIBE_DARK)
    m += box(front(HIP_Z + 3.9, 2.8), (2.6, 1.0, 2.2), GOLD)
    book = (-10.0, 8.6, HIP_Z - 5.0)
    m += box(book, (6.0, 2.6, 7.6), "#5a2a22") + box((book[0], book[1] + 0.3, book[2]), (5.4, 2.4, 7.0), PARCH)
    m += box((book[0], book[1] + 1.4, book[2]), (1.4, 0.4, 7.8), GOLD)
    m += tube([(-8.6, 9.6, HIP_Z + 3.0), (-9.4, 9.6, HIP_Z), (-10.0, 9.4, book[2] + 3.8)], [0.5] * 3, 3, GOLD)
    for p in (front(46, 2.2, -6), (5, 14.4, 17)):
        m += sphere(p, (1.6, 0.7, 1.6), 6, 2, SEAL)
        m += box((p[0], p[1] - 0.2, p[2] - 2.4), (1.0, 0.4, 2.8), PARCH)
    return m


def loremaster_gloves():
    m = tube([(0, 0, 1.8), (0, 0, -8.0), (0, 1.0, -15.0)], [6.2, 7.4, 9.0], 8, BURGUNDY, cap_bottom=False)
    m += column([(-15.6, 9.4, 9.4, 0, 1.0), (-13.8, 9.2, 9.2, 0, 1.0)], 8, ERMINE)
    m += forearm(BURGUNDY_DARK, (4.6, 4.2))
    m += fist(SKIN, 0.0)
    m += box((-2.2, 3.6, FIST_Z - 1.5), (1.4, 0.8, 1.2), GOLD)
    return m


def loremaster_pants(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 6.8, 5.8, BURGUNDY_DARK)
        shin = shin_tube(side, 5.2, 4.4, BURGUNDY_DARK)
        foot = boot_mesh(BURGUNDY_DARK, (7.0, 11.0, 4.4)) + cone((0, 6.0, -1.8), (0, 12.5, -0.6), 1.9, 5,
                                                                 BURGUNDY_DARK)
        return thigh, shin, foot
    hips = H.pelvis(BURGUNDY, 1.4)
    hips += skirt(HIP_Z + 4, 6.5, (12.8, 9.0), (17.0, 13.0), BURGUNDY, n=14)
    hips += skirt(8.4, 6.5, (16.8, 12.8), (17.3, 13.3), ERMINE, n=14)
    return legs_piece(frame, per_leg, hips)


def _open_book(cover, page_color=PARCH, w=6.0, h=8.0):
    """An open book, its spine on the origin along z, the pages facing +y."""
    m = Mesh()
    for side in (-1, 1):
        half = slab([(0, -h / 2 - 0.4), (side * (w + 0.5), -h / 2 - 0.4), (side * (w + 0.5), h / 2 + 0.4),
                     (0, h / 2 + 0.4)], 0.9, cover, axis="y").move(0, -0.5, 0)
        half += slab([(0, -h / 2), (side * w, -h / 2), (side * w, h / 2), (0, h / 2)], 1.1, page_color,
                      axis="y").move(0, 0.4, 0)
        m += half.rot("z", -side * 22)
    return m


def archivist_helm():
    """A deep teal cowl, glowing script round its opening, two rings of
    glyphs turning above the head."""
    m = hood(ARCHIVE, peak=(0, -4.0, 18.0), pad=3.2, open_angle=54, seed=7)
    m += column([(NECK_Z - 2.2, 13.1, 9.7, 0, -0.8), (NECK_Z - 0.6, 12.6, 9.3, 0, -0.8)], 10, ARCHIVE_DARK)
    for z in (hz(-5.0), hz(-1.0), hz(3.0)):
        for side in (-1, 1):
            p = on_skull(side * 52, z, 3.6)
            m += box(p, (1.2, 1.2, 1.2), SCRIPT, glow=True)
    for k, (r, tilt, z) in enumerate(((13.0, 14, SKULL_TOP + 5.5), (10.0, -18, SKULL_TOP + 9.5))):
        rng = loop(r, SCRIPT, n=18, thick=0.45, glow=True)
        for j in range(6):
            a = 2 * math.pi * j / 6 + k * 0.5
            rng += box((r * math.cos(a), r * math.sin(a), 0), (1.4, 1.4, 1.4), SCRIPT, glow=True)
        m += rng.rot("x", tilt).move(0, -2.0, z)
    return m


def archivist_chest():
    m = torso(ARCHIVE, pad=1.3)
    m += skirt(HIP_Z + 4, 9.0, (12.8, 9.0), (16.4, 12.4), ARCHIVE, n=12)
    for z in range(HIP_Z + 6, 48, 3):
        w = 3.0 + (z % 2) * 2.0
        m += box(front(z, 2.2, -1.0 + (z % 3)), (w, 0.5, 0.8), SCRIPT, glow=True)
    for z in (22, 18, 14):
        m += box(((z % 3) - 1.0, 13.0 + (HIP_Z - z) * 0.1, z), (3.6, 0.5, 0.8), SCRIPT, glow=True)
    m += torso_band(HIP_Z + 2.5, HIP_Z + 4.8, 2.2, GOLD)
    # Open books on the shoulders.
    for side in (-1, 1):
        m += pauldron(side, ARCHIVE_DARK, 0.75, ARCHIVE, layers=1)
        bk = _open_book(ARCHIVE_DARK, w=5.5, h=7.5).rot("x", -60).rot("z", -side * 70)
        m += bk.move(side * (SHOULDER_X + 1.0), 0.0, SHOULDER_Z + 4.5)
        m += box((side * (SHOULDER_X + 1.0), 1.0, SHOULDER_Z + 5.5), (1.6, 1.6, 1.0), SCRIPT, glow=True)
    # Pages orbiting the robe.
    for k, (a, z) in enumerate(((40, 44), (110, 34), (200, 40), (260, 30), (320, 24), (150, 22))):
        r = math.radians(a)
        m += page((20 * math.sin(r), 15 * math.cos(r), z), 4.6, 6.0, PARCH, tilt=12 * (k % 3 - 1), turn=-a + 90)
    # A book chained at the hip.
    book = (11.0, 5.0, HIP_Z - 4.0)
    m += box(book, (2.6, 6.0, 7.6), ARCHIVE_DARK) + box((book[0] + 0.3, book[1], book[2]), (2.4, 5.4, 7.0), PARCH)
    m += tube([(11.6, 6.0, HIP_Z + 3.0), (12.2, 6.4, HIP_Z), (11.6, 5.0, book[2] + 3.8)], [0.5] * 3, 3, IRON)
    return m


def archivist_gloves():
    m = arm_sleeve(ARCHIVE, (6.2, 5.6))
    m += forearm(ARCHIVE_DARK, (5.0, 4.5))
    for z in (-10.5, -13.0):
        m += column([(z - 0.5, 5.1, 4.6), (z, 5.2, 4.7)], 6, SCRIPT)
    m.glow[-12:] = True
    m += cuff(-15.6, 5.0, PARCH, 1.6, 0.8)
    m += fist(ARCHIVE_DARK, 0.4)
    m += box((0, 4.5, FIST_Z + 0.5), (1.8, 0.5, 1.8), SCRIPT, glow=True)
    return m


def archivist_pants(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 6.8, 5.8, ARCHIVE_DARK)
        shin = shin_tube(side, 5.4, 4.6, ARCHIVE_DARK)
        foot = boot_mesh(ARCHIVE_DARK, (7.8, 11.0, 5.0))
        return thigh, shin, foot
    hips = H.pelvis(ARCHIVE, 1.2)
    hips += skirt(HIP_Z + 4, 6.0, (12.8, 9.0), (16.0, 12.2), ARCHIVE, n=12)
    hips += dots(around(7.2, 16.2, 12.4, 14), 0.6, SCRIPT)
    return legs_piece(frame, per_leg, hips)


# --- Druid: Grove Tender (woven grass, a grass circlet), Thornwarden (thorny
# bark, a wolf's head hood and pelt), Worldroot (blossoming antlers, sap
# glowing in the bark) ---

GRASS = "#9aa04a"
GRASS_DARK = "#727a34"
GRASS_LIGHT = "#bcc068"
WOLF = "#7a7c80"
WOLF_DARK = "#54565c"
WOLF_LIGHT = "#a8aab0"
THORN = "#d8ccb0"
ELDER_BARK = "#4a3a2e"
ELDER_BARK_DARK = "#33281f"
SAP = "#b8f060"
BLOSSOM = "#f0a8c8"
BLOSSOM_LIGHT = "#fde0ee"


def grove_tender_helm():
    rx, ry = H.skull_radius(hz(4), 1.6)
    m = fur_ring(hz(4.5), rx + 0.6, ry + 0.6, GRASS, GRASS_LIGHT, n=12, size=1.8, seed=3)
    for k in range(5):
        a = math.radians(-60 + k * 30)
        p = on_skull(math.degrees(a), hz(6), 1.8)
        m += cone(p, (p[0] * 1.05, p[1] + 0.6, p[2] + 4.0 + (k % 2) * 2), 0.9, 3, GRASS_DARK)
    return m


def grove_tender_chest():
    m = torso(GRASS, pad=1.0)
    for k in range(7):
        z = HIP_Z + 3 + k * 3.2
        m += torso_band(z, z + 1.2, 1.3 + 0.1 * (k % 2), GRASS_DARK if k % 2 else GRASS_LIGHT)
    m += skirt(HIP_Z + 4, 16.0, (12.6, 8.8), (14.6, 10.8), GRASS, points=1)
    m += torso_band(HIP_Z + 2.5, HIP_Z + 4.0, 1.7, BARK)
    return m


def grove_tender_gloves():
    m = forearm(GRASS, (5.0, 4.6))
    for z in (-10.5, -13.0, -15.5):
        m += cuff(z, 4.9, GRASS_DARK, 1.0, 0.2)
    m += fist(SKIN, 0.0)
    return m


def grove_tender_pants(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 6.8, 5.4, GRASS)
        shin = shin_tube(side, 5.0, 4.1, GRASS_DARK)
        foot = boot_mesh(BARK, (7.8, 10.6, 4.4))
        return thigh, shin, foot
    hips = H.pelvis(GRASS, 1.0)
    hips += skirt(HIP_Z + 3, KNEE_Z + 6, (12.0, 8.0), (13.6, 9.6), GRASS_LIGHT, n=12, points=1)
    return legs_piece(frame, per_leg, hips)


def thornwarden_helm():
    """A wolf's head worn as a hood: the narrow muzzle over the brow, its
    teeth showing, pointed ears and the pelt down the neck."""
    m = helm_shell(2.6, hz(2.0), WOLF_DARK).scale(1.1, 1.05, 1.0, about=(0, 0, HEAD_Z))
    rx, ry = H.skull_radius(hz(2.0), 2.6)
    m += fur_ring(hz(2.2), rx + 0.6, ry + 0.6, WOLF_DARK, WOLF_LIGHT, n=11, size=2.8, seed=37)
    top = SKULL_TOP + 1.5
    m += sphere((0, 0.6, top - 1.6), (rx - 0.4, ry - 1.2, 4.6), 8, 3, WOLF)
    m += tube([(0, ry - 3.0, top - 1.6), (0, ry + 3.0, top - 3.4), (0, ry + 9.5, top - 5.8)], [5.0, 4.0, 2.4], 8,
              WOLF_LIGHT, squash=0.7)
    m += sphere((0, ry + 9.8, top - 5.6), (1.8, 1.3, 1.3), 4, 2, "#1a1414")
    for side in (-1, 1):
        m += cone((side * 2.6, ry + 6.4, top - 6.6), (side * 2.8, ry + 7.0, top - 10.6), 1.0, 3, THORN)
        m += box((side * 3.6, ry - 0.4, top - 0.6), (3.0, 1.0, 1.4), WOLF_DARK)
        m += sphere((side * 4.2, ry - 0.2, top - 1.8), (1.3, 0.9, 1.0), 4, 2, "#e8d04a", glow=True)
        m += cone((side * (rx - 2.2), -0.5, top + 1.0), (side * (rx - 0.6), -1.0, top + 9.0), 3.0, 4, WOLF)
    # Thorns along the brow, and the pelt down the back.
    for k in range(5):
        p = on_skull(-60 + k * 30, hz(1.5), 3.0)
        m += cone(p, (p[0] * 1.15, p[1] * 1.15, p[2] + 2.0), 0.8, 3, THORN)
    m += box((0, -ry + 0.5, hz(-3.0)), (rx * 1.2, 2.4, 10.0), WOLF_DARK, top_scale=(1.1, 1.0)).jitter(0.4, 41)
    return m


def thornwarden_chest():
    m = swap(barkhide_hauberk(), {MOSS: WOLF_DARK, MOSS_DARK: WOLF, LEAF: THORN, BARK: ELDER_BARK,
                                  BARK_DARK: ELDER_BARK_DARK})
    for k in range(12):
        a = math.radians(-70 + k * 13)
        p = (math.sin(a) * 13.4, math.cos(a) * 9.4, HIP_Z + 8 + (k % 3) * 5)
        m += cone(p, (p[0] * 1.2, p[1] * 1.2, p[2] + 1.5), 0.9, 3, THORN)
    m += cape(WOLF_DARK, bottom=14.0, spread=0.9, back=1.0, rows=4, seed=27).jitter(0.4, 5)
    return m


def thornwarden_gloves():
    m = swap(rootbound_gloves(), {MOSS: WOLF_DARK, BARK_DARK: ELDER_BARK_DARK, BARK: ELDER_BARK, LEAF: THORN})
    for z in (-11.0, -14.0):
        m += cone((4.6, 1.0, z), (7.0, 1.4, z + 1.2), 0.8, 3, THORN)
    return m


def thornwarden_pants(frame):
    return swap(mossweave_leggings(frame), {MOSS: WOLF_DARK, BARK_DARK: ELDER_BARK_DARK, BARK: ELDER_BARK})


def _leaf(length, width, color, glow=False):
    """A leaf hanging tip-down from the origin, in the x-z plane."""
    o = [(0, 0), (width / 2, -length * 0.35), (0, -length), (-width / 2, -length * 0.35)]
    m = slab(o, 0.7, color, axis="y", inset=0.0, glow=glow)
    m += tube([(0, 0.4, 0), (0, 0.4, -length * 0.85)], [0.35, 0.1], 3, MOSS_DARK)
    return m


def _great_antler(side, base, seed):
    """One great branching antler: a long beam sweeping up and out, three tines, a brow tine."""
    bx, by, bz = base
    beam = [(bx, by, bz), (bx + side * 6, by - 1, bz + 6), (bx + side * 14, by - 2, bz + 10),
            (bx + side * 21, by - 3, bz + 18), (bx + side * 24, by - 4, bz + 28)]
    m = tube(beam, [2.2, 1.9, 1.6, 1.2, 0.0], 5, ANTLER)
    tines = [(1, (side * 2, 1.0, 9)), (2, (side * 8, 0.5, 8)), (2, (side * -2, 0.0, 12)),
             (3, (side * 9, 0.5, 6)), (3, (side * -4, 0.0, 11)), (4, (side * 5, 0.0, 8))]
    ends = []
    for i, (t, (dx, dy, dz)) in enumerate(tines):
        p = beam[t]
        e = (p[0] + dx, p[1] + dy, p[2] + dz)
        m += tube([p, e], [1.2, 0.0], 4, ANTLER)
        ends.append(e)
        if i in (2, 4):                 # a second fork off the longer tines
            q = ((p[0] + e[0]) / 2, (p[1] + e[1]) / 2, (p[2] + e[2]) / 2)
            m += tube([q, (q[0] + side * 5, q[1], q[2] + 4)], [0.8, 0.0], 4, ANTLER)
    return m, ends + [beam[-1]], beam


BIRCH = "#e8e1d2"
BIRCH_SHADE = "#cdc4b0"
BIRCH_DARK = "#4a4038"
PETAL = "#e87aa6"


def _worldroot_band():
    rx, ry = H.skull_radius(hz(4), 1.6)
    m = helm_shell(1.2, hz(5.0), BIRCH_DARK)
    m += column([(hz(3.0), rx + 0.8, ry + 0.8, 0, -0.4), (hz(5.4), rx + 0.4, ry + 0.4, 0, -0.4)], 10, BIRCH)
    for a in (-55, 55, 125, 180, 235):
        m += box(on_skull(a, hz(4.2), 2.2), (2.4, 2.4, 0.8), BIRCH_DARK)
    m += sphere(on_skull(0, hz(5), 2.0), (1.4, 1.0, 1.8), 4, 2, SAP, glow=True)
    return m


def worldroot_helm():
    """The elder's face: a carved white-bark mask with glowing sap eyes, and a mane of long green leaves
    swept back over the head."""
    rx, ry = H.skull_radius(hz(0), 1.6)
    m = _worldroot_band()
    pts = [(-rx * 0.9, hz(7)), (rx * 0.9, hz(7)), (rx * 0.85, hz(-1)), (rx * 0.45, hz(-6.5)), (0, hz(-8.5)),
           (-rx * 0.45, hz(-6.5)), (-rx * 0.85, hz(-1))]
    face = slab(pts, 1.6, BIRCH, axis="y", inset=0.4).move(0, ry + 0.8, 0)
    m += face.apply(lambda p: p + np.stack([np.zeros(len(p)), -np.abs(p[:, 0]) * 0.35, np.zeros(len(p))], axis=1))
    for side in (-1, 1):
        m += lit(box((side * 4.2, ry + 1.6, hz(1.6)), (3.2, 0.8, 1.5), SAP))
        m += box((side * 2.4, ry + 1.5, hz(-4.5)), (0.8, 0.8, 5.0), BIRCH_DARK)
    m += box((0, ry + 1.7, hz(4.6)), (1.4, 0.8, 4.0), BIRCH_DARK)
    for row, (n, ln, z, tilt) in enumerate(((7, 13.0, 9.0, 150), (5, 15.0, 11.0, 128), (3, 16.0, 12.0, 108))):
        for k in range(n):
            x = (k - (n - 1) / 2) * 4.2
            c = (LEAF, MOSS, "#a8d860")[(k + row) % 3]
            lf = _leaf(ln, 6.0, c, glow=(row == 2 and k == 1)).rot("x", tilt).rot("z", -x * 2.2)
            m += lf.move(x, 1.5 - row * 3.5, hz(z))
    return m


def _mushroom(p, s, cap=BLOSSOM_LIGHT):
    m = tube([p, (p[0], p[1], p[2] + 1.6 * s)], [0.5 * s, 0.4 * s], 4, THORN)
    m += sphere((p[0], p[1], p[2] + 2.0 * s), (1.7 * s, 1.7 * s, 1.0 * s), 6, 2, cap, glow=True)
    return m


def worldroot_chest():
    """White bark over deep moss, a mantle of blossom petals down the back (tier 2 is green leaves on brown bark)."""
    m = swap(barkhide_hauberk(), {BARK: BIRCH, BARK_DARK: BIRCH_SHADE, MOSS: MOSS_DARK, LEAF: BLOSSOM})
    m += torso_band(HIP_Z + 1.5, HIP_Z + 4, 1.7, BIRCH_DARK)
    for k in range(-2, 3):
        a = math.radians(k * 34 + 17)
        pts = [(math.sin(a) * (13.0 + r), math.cos(a) * 10.4, z) for r, z in ((0, HIP_Z + 3), (0.5, HIP_Z + 10),
                                                                               (1, HIP_Z + 17))]
        m += lit(tube(pts, [0.5] * 3, 3, SAP))
    # A mantle of big petals over the shoulders and down the back, in three rows.
    for z, r, n, ln, a0, a1, tilt in ((SHOULDER_Z - 0.5, 15.0, 11, 10.0, -115, 115, 24),
                                       (SHOULDER_Z - 8.0, 16.0, 7, 11.5, -165, 165, 20),
                                       (SHOULDER_Z - 17.0, 16.0, 5, 12.0, -170, 170, 16)):
        for k in range(n):
            a = math.radians(a0 + (a1 - a0) * k / max(n - 1, 1) + 180)
            c = (BLOSSOM, PETAL, BLOSSOM_LIGHT)[(k + int(z)) % 3]
            lf = _leaf(ln, 7.0, c).rot("x", tilt).rot("z", -math.degrees(a))
            m += lf.move(math.sin(a) * r * 0.9, math.cos(a) * r * 0.66 - 0.5, z)
    # White bark shoulder plates with glowing mushrooms and sap.
    for side in (-1, 1):
        m += pauldron(side, BIRCH, 1.35, BIRCH_SHADE, layers=2)
        x = side * (SHOULDER_X + 1.5)
        m += _mushroom((x - side * 2, 0.0, SHOULDER_Z + 6.6), 1.3)
        m += lit(tube([(x, 3.0, SHOULDER_Z + 4.0), (x + side * 2, 4.2, SHOULDER_Z - 0.5),
                       (x + side * 3, 4.0, SHOULDER_Z - 4.0)], [0.6] * 3, 3, SAP))
    m += _mushroom((SHOULDER_X + 5.0, -2.0, SHOULDER_Z + 4.0), 0.9, SAP)
    return m


def worldroot_gloves():
    m = swap(rootbound_gloves(), {BARK: BIRCH, BARK_DARK: BIRCH_SHADE, MOSS: MOSS_DARK, LEAF: BLOSSOM})
    m += lit(cuff(-16.6, 5.0, SAP, 0.6, 0.1))
    return m


def worldroot_pants(frame):
    m = swap(mossweave_leggings(frame), {BARK: BIRCH, BARK_DARK: (SAP, True), MOSS: MOSS_DARK})
    return m


# --- Kept for the boss uniques built on them (unique_armor.py): the looks these sets had before 2026-11-14 ---

def archmage_hat_legacy():
    """A tall pointed hat, grander than tier 2: a wide brim, a bent tip, a jewelled band."""
    rx, ry = H.skull_radius(hz(2.0), 2.4)
    m = column([(hz(0.4), rx + 11.5, ry + 11.5, 0, -0.4), (hz(1.8), rx + 8.0, ry + 8.0, 0, -0.4),
                (hz(3.0), rx, ry, 0, -0.4)], 12, MIDNIGHT)
    m += ring_band(hz(-0.1), hz(0.7), rx + 11.6, ry + 11.6, GOLD, n=12, cy=-0.4)
    m += helm_shell(2.4, hz(2.0), MIDNIGHT)
    m += ring_band(hz(3.0), hz(5.6), rx - 0.2, ry - 0.2, GOLD, n=12, cy=-0.4)
    for p in around(hz(4.3), rx + 0.4, ry + 0.4, 6, cy=-0.4)[::1]:
        m += sphere(p, (1.1, 1.1, 1.0), 4, 2, RUNE_GLOW, glow=True)
    path = [(0, -0.6, hz(4)), (0, -1.0, hz(12)), (0, -2.0, hz(19)), (0, -5.0, hz(25)), (0, -11.0, hz(27.5)),
            (0, -16.0, hz(25.5))]
    m += tube(path, [rx - 0.5, 7.2, 5.0, 3.0, 1.8, 0.0], 8, MIDNIGHT)
    m += ring_band(hz(11), hz(12.2), 6.9, 6.0, GOLD, n=8, cy=-1.4)
    for k, (dy, z) in enumerate(((0.8, hz(14)), (-0.6, hz(18)), (-2.6, hz(22)))):
        m += sun((1.5, 5.0 + dy - k * 0.8, z), 1.5, GOLD, rays=4)
    m += sphere((0, -16.0, hz(25.1)), 1.3, 4, 2, RUNE_GLOW, glow=True)
    return m


ANTLER_FIT = 0.64


def worldroot_antlers_legacy():
    """Great branching antlers about twice tier 2's spread, hung with glowing leaves and blossoms."""
    rx, ry = H.skull_radius(hz(4), 1.6)
    m = column([(hz(3.0), rx + 0.8, ry + 0.8, 0, -0.4), (hz(5.4), rx + 0.4, ry + 0.4, 0, -0.4)], 10, ELDER_BARK)
    m += fur_ring(hz(5.0), rx + 0.6, ry + 0.6, MOSS_DARK, MOSS, n=8, size=2.0, seed=17)
    top = None
    for side in (-1, 1):
        base = on_skull(side * 70, hz(6), 1.0)
        ant, ends, beam = _great_antler(side, base, 3)
        top = ant if top is None else top + ant
        for k, e in enumerate(ends):
            if k % 2 == 0:
                top += lit(sphere(e, 1.7, 5, 2, BLOSSOM)) + sphere((e[0], e[1] + 1.0, e[2]), 0.8, 4, 2, BLOSSOM_LIGHT, glow=True)
            else:
                lf = _leaf(5.5, 3.4, SAP, glow=True).rot("z", side * 20).move(e[0], e[1], e[2] + 1.0)
                top += lf
        for t in (1, 2, 3):
            p = beam[t]
            top += _leaf(5.0, 3.2, SAP, glow=True).rot("z", side * -25).move(p[0], p[1] + 0.8, p[2] - 0.5)
    # Scaled to stay inside the head canvas (252 x 216 px).
    m += top.scale(ANTLER_FIT, about=(0, 0, hz(6)))
    m += sphere(on_skull(0, hz(5), 2.0), (1.4, 1.0, 1.8), 4, 2, SAP, glow=True)
    return m


def worldroot_hauberk_legacy():
    m = swap(barkhide_hauberk(), {BARK: ELDER_BARK, BARK_DARK: ELDER_BARK_DARK, MOSS: MOSS_DARK, LEAF: BLOSSOM})
    for k in range(-2, 3):
        a = math.radians(k * 34 + 17)
        pts = [(math.sin(a) * (13.0 + r), math.cos(a) * 10.4, z) for r, z in ((0, HIP_Z + 3), (0.5, HIP_Z + 10),
                                                                               (1, HIP_Z + 17))]
        m += lit(tube(pts, [0.5] * 3, 3, SAP))
    # A mantle of big leaves over the shoulders and down the back, in three rows.
    for z, r, n, ln, a0, a1, tilt in ((SHOULDER_Z - 0.5, 15.0, 11, 10.0, -115, 115, 24),
                                       (SHOULDER_Z - 8.0, 16.0, 7, 11.5, -165, 165, 20),
                                       (SHOULDER_Z - 17.0, 16.0, 5, 12.0, -170, 170, 16)):
        for k in range(n):
            a = math.radians(a0 + (a1 - a0) * k / max(n - 1, 1) + 180)
            if z < SHOULDER_Z - 1 and abs(math.degrees(a) % 360 - 180) < 70 and z > 40 and False:
                continue
            c = (LEAF, "#a8d860", MOSS)[(k + int(z)) % 3]
            lf = _leaf(ln, 7.0, c).rot("x", tilt).rot("z", -math.degrees(a))
            m += lf.move(math.sin(a) * r * 0.9, math.cos(a) * r * 0.66 - 0.5, z)
    # Living-bark shoulder plates with glowing mushrooms and sap.
    for side in (-1, 1):
        m += pauldron(side, ELDER_BARK, 1.35, ELDER_BARK_DARK, layers=2)
        x = side * (SHOULDER_X + 1.5)
        m += _mushroom((x - side * 2, 0.0, SHOULDER_Z + 6.6), 1.3)
        m += lit(tube([(x, 3.0, SHOULDER_Z + 4.0), (x + side * 2, 4.2, SHOULDER_Z - 0.5),
                       (x + side * 3, 4.0, SHOULDER_Z - 4.0)], [0.6] * 3, 3, SAP))
    m += _mushroom((SHOULDER_X + 5.0, -2.0, SHOULDER_Z + 4.0), 0.9, SAP)
    return m



def worldroot_leggings_legacy(frame):
    return swap(mossweave_leggings(frame), {BARK: ELDER_BARK, BARK_DARK: (SAP, True), MOSS: MOSS_DARK})


# --- Assassin: Cutpurse (a dark hood, a scarf over the face), Frostfang (a
# bone mask with frost runes, a blood-red sash), Gloam Wraith (a smoke-ragged
# shadow cloak, an ice-crystal mask) ---

CUT = "#48423e"
CUT_DARK = "#2e2a28"
CUT_LIGHT = "#625a54"
MASK_BONE = "#e6dcc4"
WRAITH = "#22202e"
WRAITH_DARK = "#14121c"
SMOKE = "#3e3a52"
ICE = "#c8f4ff"
FUR_WHITE = "#f2f0ea"
FUR_SHADE = "#cfd4dc"


def cutpurse_helm():
    """No hood up: a cloth scarf over nose and mouth, the hood bunched down
    round the neck and shoulders, the hair showing."""
    rx, ry = H.skull_radius(hz(-6), 1.5)
    m = column([(hz(-10.0), rx - 0.4, ry - 0.4, 0, -0.4), (hz(-7.0), rx + 0.2, ry + 0.2, 0, -0.4),
                (hz(-3.0), rx, ry, 0, -0.4)], 10, CUT_DARK)
    # The hood lying down: a thick roll round the neck, folds, a tail on the back.
    m += column([(NECK_Z - 3.5, 14.8, 10.8, 0, -0.8), (NECK_Z - 0.5, 15.6, 11.4, 0, -0.8),
                 (NECK_Z + 2.2, 12.6, 9.6, 0, -0.8)], 10, CUT)
    for k in range(7):
        a = math.radians(-150 + k * 50)
        m += sphere((14.8 * math.sin(a), -0.8 + 10.8 * math.cos(a), NECK_Z - 1.0), (3.6, 3.2, 2.6), 4, 2,
                    CUT_LIGHT if k % 2 else CUT).jitter(0.4, k)
    m += cone((0, -9.5, NECK_Z + 1.0), (0, -12.5, NECK_Z - 11.0), 6.0, 4, CUT, squash=0.4).jitter(0.3, 2)
    # The scarf's knot and a loose end.
    m += sphere((-7.5, ry - 1.0, hz(-6.5)), 2.2, 4, 2, CUT_DARK)
    m += tube([(-7.5, ry - 1.0, hz(-7)), (-9.5, ry - 3.0, hz(-12)), (-8.5, ry - 4.0, hz(-17))], [1.6, 1.4, 0.3], 4, CUT_DARK)
    return m


def cutpurse_chest():
    m = swap(leather_jerkin(), {LEATHER: CUT, LEATHER_DARK: CUT_DARK, LEATHER_LIGHT: CUT_LIGHT})
    # A diagonal bandolier of small knives (left shoulder to right hip) and a coin pouch.
    pts = [front(54, 1.9, -8.0), front(46, 2.2, -2.0), front(38, 2.2, 4.0), front(HIP_Z + 4, 2.1, 9.0)]
    m += tube(pts, [1.3] * 4, 4, LEATHER_DARK, squash=0.5)
    for k in range(5):
        t = (k + 0.5) / 5.0
        x = -8.0 + 17.0 * t
        z = 53.0 - (53.0 - HIP_Z - 4) * t
        f = front(z, 3.0, x)
        m += cone((f[0], f[1], f[2] + 2.2), (f[0] + 0.4, f[1], f[2] - 2.6), 0.9, 3, CUT_LIGHT, squash=0.4)
    m += box((-9.0, 7.4, HIP_Z - 1.0), (3.4, 2.6, 4.0), LEATHER_DARK)
    m += sphere((-9.0, 7.6, HIP_Z + 1.4), (1.6, 1.2, 0.8), 4, 2, "#c9a23a")
    m += back_sheaths(CUT_DARK, crossed=False)
    return m


def cutpurse_gloves():
    return swap(leather_gloves(), {LEATHER: CUT, LEATHER_DARK: CUT_DARK, LEATHER_LIGHT: CUT_LIGHT})


def cutpurse_pants(frame):
    return swap(leather_trousers(frame), {LEATHER: CUT, LEATHER_DARK: CUT_DARK, LEATHER_LIGHT: CUT_LIGHT})


def _mask(color, glow_color, fangs):
    """A face mask in front of the face (in the hood's opening)."""
    rx, ry = H.skull_radius(hz(0), 1.4)
    pts = [(-rx * 0.85, hz(6)), (rx * 0.85, hz(6)), (rx * 0.8, hz(-2)), (rx * 0.4, hz(-7)), (0, hz(-8.5)),
           (-rx * 0.4, hz(-7)), (-rx * 0.8, hz(-2))]
    m = slab(pts, 1.4, color, axis="y", inset=0.4).move(0, ry + 0.6, 0)
    m = m.apply(lambda p: p + np.stack([np.zeros(len(p)), -np.abs(p[:, 0]) * 0.35, np.zeros(len(p))], axis=1))
    for side in (-1, 1):
        m += box((side * 4.4, ry + 1.2, hz(1.5)), (3.4, 0.8, 1.6), "#101014", glow=True)
        m += box((side * 4.4, ry + 1.4, hz(1.5)), (1.0, 0.6, 1.0), glow_color, glow=True)
        if fangs:
            m += cone((side * 2.6, ry + 1.2, hz(-5.0)), (side * 2.2, ry + 1.4, hz(-9.5)), 0.8, 3, color)
    return m


def frostfang_helm():
    """The winter wolf: the cowl with two upright wolf ears, a bone fanged
    mask and a thick white fur ruff."""
    m = swap(shadowweave_cowl(), {SHADOW: SHADOW_DARK, SHADOW_DARK: BLOOD})
    m += _mask(MASK_BONE, FROST, True)
    rx, ry = H.skull_radius(hz(0), 1.4)
    m += lit(tube([(-1.5, ry + 1.6, hz(5)), (1.0, ry + 1.6, hz(3.0)), (-0.5, ry + 1.6, hz(-1.0))], [0.35] * 3, 3,
                  FROST))
    # Wolf ears: tall upright points with a pale inner.
    for side in (-1, 1):
        m += cone((side * 7.0, -3.0, hz(9.0)), (side * 10.0, -4.0, hz(29.0)), 5.4, 4, SHADOW_DARK, squash=0.55)
        m += cone((side * 7.2, -2.0, hz(9.5)), (side * 9.6, -3.2, hz(25.0)), 3.2, 4, FUR_WHITE, squash=0.4)
    # The ruff of white fur round the collar and shoulders.
    m += fur_ring(NECK_Z - 2.0, 14.0, 10.5, FUR_WHITE, FUR_SHADE, n=12, size=4.4, seed=11)
    m += fur_ring(NECK_Z - 5.0, 17.0, 12.0, FUR_WHITE, FUR_SHADE, n=12, size=4.6, seed=12)
    return m


def frostfang_chest():
    m = swap(shadowweave_coat(), {SHADOW: SHADOW_DARK, SHADOW_LIGHT: SHADOW})
    m += torso_band(HIP_Z + 1.5, HIP_Z + 5.0, 2.0, BLOOD)
    m += box((-6, 9.6, HIP_Z - 2.0), (3.0, 1.2, 9.0), BLOOD).rot("z", -10, about=(-6, 9, HIP_Z))
    # Ice fangs on the shoulders, tall and curved outward.
    for side in (-1, 1):
        for k in range(3):
            p = (side * (SHOULDER_X - 1 + k * 2.4), 0, SHOULDER_Z + 3.0 - k * 1.2)
            m += lit(cone(p, (p[0] + side * (2.5 + k), p[1], p[2] + 8.5 - 1.5 * k), 1.7, 4, FROST))
    # Split coat tails at the back, hems in points.
    for side in (-1, 1):
        a_ = back(HIP_Z + 5.0, 1.5, side * 6.0)
        m += cone(a_, (a_[0] + side * 2.0, a_[1] - 3.0, 2.0), 6.0, 4, SHADOW_DARK, squash=0.35)
        m += cone((a_[0], a_[1] - 0.5, a_[2] - 2), (a_[0] + side * 2.5, a_[1] - 3.5, 0.0), 2.6, 4, BLOOD, squash=0.35)
    return m


def frostfang_gloves():
    return swap(shadowweave_wraps(), {SHADOW: SHADOW_DARK, SHADOW_DARK: BLOOD})


def frostfang_pants(frame):
    return swap(shadowweave_leggings(frame), {SHADOW: BLOOD})


def gloam_wraith_helm():
    m = swap(shadowweave_cowl(), {SHADOW: WRAITH, SHADOW_DARK: WRAITH_DARK, FROST: (ICE, True)})
    m += lit(_mask(ICE, "#ffffff", False))
    # A jagged crown of tall ice shards rising behind and above the cowl.
    shards = [(-12, -8, 26, -16, -13, 31), (-7, -9, 30, -8, -12, 39), (-2, -9, 31, -1, -13, 44),
              (3, -9, 30, 7, -12, 38), (8, -8, 27, 15, -12, 33), (12, -6, 22, 20, -8, 27)]
    for k, (x0, y0, z0, x1, y1, z1) in enumerate(shards):
        m += lit(cone((x0, y0, hz(z0 - 17)), (x1, y1, hz(z1 - 17)), 2.8 + (k % 2) * 0.8, 4, ICE if k % 2 else "#8fdcf4",
                      squash=0.6))
    return m


def gloam_wraith_chest():
    m = swap(shadowweave_coat(), {SHADOW: WRAITH, SHADOW_DARK: WRAITH_DARK, SHADOW_LIGHT: SMOKE, BLOOD: SMOKE,
                                  FROST: (ICE, True)})
    # A long tattered cape, its hem torn into points glowing faintly along the edge.
    m += cape(WRAITH_DARK, bottom=3.0, spread=1.4, back=1.3, rows=7, cols=10, seed=33).jitter(1.2, 3)
    for k in range(9):
        a = math.radians(105 + k * 18.5)
        x, y = 21.2 * math.sin(a), 15.2 * math.cos(a) - 0.5
        m += cone((x, y, 5.0), (x * 1.04, y * 1.04 - 0.5, -3.0 - (k % 3) * 2.0), 2.4, 3, WRAITH_DARK, squash=0.4)
        m += lit(cone((x, y - 0.3, 3.0), (x * 1.04, y * 1.04 - 0.8, -3.2 - (k % 3) * 2.0), 0.7, 3, "#5aa0c0", squash=0.4))
    # A few big smoke wisps.
    for p, r in (((-14, -19, 8), 4.6), ((13, -20, 12), 4.2), ((0, -22, 3), 5.0)):
        m += sphere(p, (r, r * 0.8, r * 1.2), 5, 3, SMOKE).jitter(0.6, int(r))
    # Ice crystals on the shoulders and floating near them.
    for side in (-1, 1):
        for k in range(3):
            p = (side * (SHOULDER_X - 1 + k * 1.6), -0.5, SHOULDER_Z + 3.0)
            m += lit(cone(p, (p[0] + side * 2.5, p[1], p[2] + 7.0 - 1.5 * k), 1.6, 4, ICE))
        for dx, dz, r in ((6.0, 12.0, 2.0), (10.0, 4.0, 1.5)):
            c = (side * (SHOULDER_X + dx), -1.0, SHOULDER_Z + dz)
            m += lit(cone((c[0], c[1], c[2] - r * 2.0), (c[0], c[1], c[2] + r * 2.0), r, 4, ICE, squash=0.7))
    return m


def gloam_wraith_gloves():
    return swap(shadowweave_wraps(), {SHADOW: WRAITH, SHADOW_DARK: WRAITH_DARK, FROST: (ICE, True)})


def gloam_wraith_pants(frame):
    return swap(shadowweave_leggings(frame), {SHADOW: SMOKE, SHADOW_DARK: WRAITH})


# --- The sets ---

TIER_SETS = ["apprentice", "archmage", "starweaver", "acolyte", "hierophant", "sun_pontiff", "poacher", "falconer",
             "stormfeather", "squire", "lionheart", "seraph", "pit_fighter", "myrmidon", "imperator", "novice",
             "iron_lotus", "ascended", "scribe", "loremaster", "archivist", "grove_tender", "thornwarden", "worldroot",
             "cutpurse", "frostfang", "gloam_wraith"]
# --- Tier 1 accents (decided 2026-10-31, Ricardo; built 2026-11-06) ---
# Tier 1 is the starting gear and the first thing the creator shows, so it
# gets what the dull cloth lacks: one ACCENT color (a diagonal sash, a band
# round the head, cuffs at the wrists) and one TRIM detail (a row of studs
# or stitches on the belt and along the collar). The tier 4 sets stay the
# richest. name: (accent, trim, helm band pad, helm band height).
TIER1_ACCENTS = {
    "tribesman": ("#3a7ab0", "#ece0c4", 2.6, 4.0),      # woad blue, bone studs
    "apprentice": ("#7a50c8", "#e0b858", 2.6, 2.4),     # violet, gold stitches
    "acolyte": ("#e0a41e", "#a8502e", 2.6, 4.8),       # sun gold, terracotta
    "poacher": ("#b8502e", "#dcd0a4", 2.6, -0.2),        # rust red, cream
    "squire": ("#2f62b0", "#d4aa48", 3.6, 3.0),         # heraldic blue, brass
    "pit_fighter": ("#b02a2e", "#ecdcb8", 2.6, 3.0),    # crimson, ivory
    "novice": ("#dc7a24", "#f4e8c4", 2.2, 3.2),         # saffron, cream
    "scribe": ("#2c4c94", "#d8b048", 2.6, 3.0),         # ink blue, gold
    "grove_tender": ("#c43e56", "#f0e8d0", 2.4, 3.0),   # berry red, cream
    "cutpurse": ("#b02c40", "#a4a4ae", 2.4, -5.0),       # crimson scarf, steel
}


def _accent_helm(fn, accent, pad, z):
    def build():
        m = fn()
        rx, ry = H.skull_radius(hz(z), pad)
        m += column([(hz(z - 0.9), rx, ry, 0, -0.4), (hz(z + 0.9), rx, ry, 0, -0.4)], 10, accent)
        return m
    return build


def _accent_chest(fn, accent, trim):
    def build():
        m = fn()
        # The sash, from the right shoulder down to the left hip, over the front.
        pts = [front(54, 1.7, 8.5), front(46, 2.0, 3.0), front(38, 2.0, -3.0), front(HIP_Z + 4, 2.0, -8.5)]
        m += tube(pts, [1.9] * 4, 4, accent, squash=0.5)
        # The trim: studs along the belt, and a thin line round the collar.
        m += dots([front(HIP_Z + 3.4, 2.6, cx) for cx in (-9, -4.5, 0, 4.5, 9)], 0.65, trim, glow=False)
        m += torso_band(SHOULDER_Z + 0.6, SHOULDER_Z + 1.5, 1.7, trim)
        return m
    return build


def _accent_gloves(fn, accent):
    def build():
        m = fn()
        m += cuff(-9.0, 5.0, accent, 1.8, 0.4)
        return m
    return build


def accent_set(sets, name, namespace):
    """`sets[name]`'s helm, chest and gloves with the tier 1 accent and trim.
    The wrapper replaces the function in `namespace` (a module's globals) under
    its own name, because the render jobs find a piece by that name."""
    accent, trim, pad, z = TIER1_ACCENTS[name]
    old = sets[name]
    new = dict(old)
    for slot, wrap in (("helm", lambda f: _accent_helm(f, accent, pad, z)),
                       ("chest", lambda f: _accent_chest(f, accent, trim)),
                       ("gloves", lambda f: _accent_gloves(f, accent))):
        file, fn = old[slot]
        wrapped = wrap(fn)
        wrapped.__name__ = fn.__name__
        namespace[fn.__name__] = wrapped
        new[slot] = (file, wrapped)
    sets[name] = new


SETS = {name: {slot: ("%s_%s" % (name, slot), globals()["%s_%s" % (name, slot)])
               for slot in ("helm", "chest", "gloves", "pants")} for name in TIER_SETS}

for _name in TIER1_ACCENTS:
    if _name in SETS:
        accent_set(SETS, _name, globals())

# Helms that leave the hair showing (circlets, headbands); the rest cover it.
_OPEN = ["novice", "ascended", "scribe", "grove_tender", "cutpurse", "poacher"]
HIDE_HAIR = ["%s_helm" % name for name in TIER_SETS if name not in _OPEN]

DYES = {
    "apprentice": [APP_GREY, APP_GREY_DARK, APP_GREY_LIGHT],
    "archmage": [MIDNIGHT, MIDNIGHT_DARK, MIDNIGHT_LIGHT],
    "starweaver": [COSMOS, COSMOS_DARK, COSMOS_LIGHT],
    "acolyte": [ACOLYTE_DARK],
    "hierophant": [LAPIS],
    "sun_pontiff": [PONTIFF_RED],
    "poacher": [POACH, POACH_DARK, POACH_LIGHT],
    "falconer": [FALCON, FALCON_DARK],
    "stormfeather": [STORM, STORM_DARK, STORM_LIGHT],
    "squire": [GAMBESON, GAMBESON_DARK],
    "lionheart": [CRIMSON],
    "seraph": [SERAPH_MID],
    "pit_fighter": [PIT_RAG, PIT_RAG_DARK],
    "myrmidon": [HORSEHAIR],
    "imperator": [PURPLE, PURPLE_DARK],
    "novice": [NOVICE, NOVICE_DARK],
    "iron_lotus": [LOTUS, LOTUS_DARK],
    "ascended": [ASCEND_GOLD],
    "scribe": [APRON],
    "loremaster": [BURGUNDY, BURGUNDY_DARK],
    "archivist": [ARCHIVE, ARCHIVE_DARK],
    "grove_tender": [GRASS, GRASS_DARK, GRASS_LIGHT],
    "thornwarden": [WOLF, WOLF_DARK],
    "worldroot": [MOSS_DARK],
    "cutpurse": [CUT, CUT_DARK],
    "frostfang": [BLOOD],
    "gloam_wraith": [SMOKE],
}
