"""Skill icon glyphs as low-poly models (docs/design/item-icons.md).

Each glyph is the shape of a Skill's effect (a fireball, a column of light, a
quake) modeled flat in the x (right) and z (up) plane, in greys: the game
recolors them by the Skill's element (the darkest grey becomes the type's
shade, mid greys its glow, white its core), so one glyph serves every type.
The keys are the names of EffectLooks' shapes (art/style/effects.tres), plus
a few for Skills that have no shape of their own (heal, dash, and the
fallbacks by motion). tools/gen_item_icons.py renders them to
art/icons/skills/<key>.png.
"""
import math

import numpy as np

from mesh import Mesh, box, column, cone, slab, sphere, tube

CORE = "#ffffff"
LIGHT = "#dedede"
MID = "#a6a6a6"
DARK = "#6e6e6e"
THICK = 4.0


# --- Helpers ---

def poly(points, color=LIGHT, thick=THICK, inset=0.28, glow=False):
    """A flat faceted shape (star-shaped outline of (x, z) points)."""
    return slab(points, thick, color, inset=inset, glow=glow)


def polar(cx, cz, r, deg):
    a = math.radians(deg)
    return (cx + r * math.cos(a), cz + r * math.sin(a))


def disc(r, color=LIGHT, at=(0, 0), n=9, glow=False):
    return poly([polar(at[0], at[1], r, 360.0 * k / n) for k in range(n)], color, glow=glow)


def band(r0, r1, a0, a1, color=LIGHT, n=10, thick=THICK, at=(0, 0)):
    """An arc band between radii r0 and r1 from angle a0 to a1 (degrees)."""
    m = Mesh()
    for k in range(n):
        s, e = a0 + (a1 - a0) * k / n, a0 + (a1 - a0) * (k + 1) / n
        quad = [polar(at[0], at[1], r0, s), polar(at[0], at[1], r1, s), polar(at[0], at[1], r1, e),
                polar(at[0], at[1], r0, e)]
        m += poly(quad, color if k % 2 == 0 else MID if color == LIGHT else color, thick, 0.2)
    return m


def ring_(r, w=2.6, color=LIGHT, at=(0, 0), n=12):
    return band(r - w / 2, r + w / 2, 0, 360, color, n, THICK, at)


def star(points, r_out, r_in, color=LIGHT, at=(0, 0), rot=90.0, glow=False, thick=THICK):
    pts = []
    for k in range(points * 2):
        pts.append(polar(at[0], at[1], r_out if k % 2 == 0 else r_in, rot + 180.0 * k / points))
    return poly(pts, color, thick, glow=glow)


def rod(p0, p1, w=2.4, color=MID, thick=3.0, glow=False):
    """A straight bar from p0 to p1 ((x, z) points)."""
    p0, p1 = np.array(p0, float), np.array(p1, float)
    d = p1 - p0
    d /= np.linalg.norm(d)
    n = np.array([-d[1], d[0]]) * w / 2
    return poly([p0 + n, p1 + n, p1 - n, p0 - n], color, thick, 0.2, glow)


def spike(base, tip, w, color=LIGHT, thick=THICK):
    """A triangle from a base center to a tip."""
    base, tip = np.array(base, float), np.array(tip, float)
    d = tip - base
    d /= np.linalg.norm(d)
    n = np.array([-d[1], d[0]]) * w / 2
    return poly([base + n, tip, base - n], color, thick, 0.2)


def turned(m, deg):
    """`m` (built pointing right) turned counterclockwise by `deg` degrees."""
    return m.rot("y", -deg)


def flame(x, z, h, w, color=LIGHT):
    """A teardrop flame with its base at (x, z)."""
    return poly([(x - w / 2, z + h * 0.2), (x - w * 0.15, z + h * 0.65), (x + w * 0.05, z + h), (x + w * 0.35, z + h * 0.6),
                 (x + w / 2, z + h * 0.2), (x, z)], color, THICK, 0.3)


def orb(r=11, at=(0, 0), color=LIGHT):
    return sphere((at[0], 0, at[1]), r, 8, 5, color) + sphere((at[0] - r * 0.3, 3, at[1] + r * 0.35), r * 0.32, 5, 3, CORE, glow=True)


# --- Projectiles that fly ---

def g_orb():
    return orb(12)


def g_fireball():
    m = orb(9, (5, 0))
    m += spike((0, 0), (-21, 7), 10, MID) + spike((0, 0), (-23, -2), 9, LIGHT) + spike((0, 0), (-18, -9), 8, MID)
    return m


def g_beam():
    m = poly([(-20, 0), (-14, 6), (14, 6), (20, 0), (14, -6), (-14, -6)], MID)
    return m + poly([(-17, 0), (-12, 3), (13, 3), (17, 0), (13, -3), (-12, -3)], CORE, glow=True)


def g_arrow():
    m = rod((-19, 0), (11, 0), 2.2, DARK, 3.0)
    m += spike((10, 0), (21, 0), 8, LIGHT)
    m += poly([(-19, 0), (-14, 5), (-11, 5), (-14, 0), (-11, -5), (-14, -5)], MID, 3.0, 0.2)
    return turned(m, 35)


def g_knife():
    m = poly([(-4, -3), (14, -3), (21, 0), (14, 3), (-4, 3)], LIGHT, 3.0)
    m += rod((-4, 0), (-13, 0), 4.4, DARK, 4.0) + rod((-3, -7), (-3, 7), 3.0, MID, 4.0)
    return turned(m, 40)


def g_twin_knife():
    a = g_knife().scale(0.8).move(0, 0, 8)
    b = g_knife().scale(0.8).move(0, 0, -8)
    return a + b


def g_axe():
    m = rod((-15, -13), (9, 9), 3.2, DARK, 4.0)
    m += poly([(4, 5), (9, 20), (20, 14), (19, 2), (12, -3)], LIGHT, 5.0, 0.3)
    return m + poly([(10, 14), (18, 12), (17, 5)], CORE, 3.0, 0.2, glow=True)


def g_boulder():
    return (sphere((0, 0, 0), (14, 9, 12), 7, 5, MID).jitter(1.6, 4) + sphere((-4, 8, 5), (5, 3, 4), 5, 3, LIGHT).jitter(0.8, 2))


def g_shard():
    m = poly([(-3, -17), (-9, 0), (-3, 15), (4, 8), (8, -3)], LIGHT, 6.0, 0.4)
    return turned(m, 20) + turned(poly([(7, -9), (4, 2), (9, 9), (13, 0)], MID, 4.0, 0.3), 20)


def g_missile():
    m = cone((-8, 0, 0), (18, 0, 0), 5, 6, LIGHT).rot("z", 0)
    m = tube([(-12, 0, 0), (10, 0, 0)], [4, 5], 7, LIGHT) + tube([(10, 0, 0), (19, 0, 0)], [5, 0], 7, MID)
    m += poly([(-12, 0), (-17, 7), (-9, 3)], DARK, 3.0, 0.2) + poly([(-12, 0), (-17, -7), (-9, -3)], DARK, 3.0, 0.2)
    m += spike((-12, 0), (-21, 0), 6, CORE, 3.0)
    return turned(m, 30)


def g_spark():
    return star(4, 14, 4, CORE, glow=True, rot=45) + star(4, 8, 2.6, LIGHT, rot=0)


def g_crescent():
    m = Mesh()
    for k in range(10):
        a0 = 100 + k * 16.0
        a1 = a0 + 16.0
        thick = 2.0 + 9.0 * math.sin(math.pi * (k + 0.5) / 10)
        m += poly([polar(0, 0, 16 - thick * 0.0, a0), polar(0, 0, 16 + thick * 0.55, a0), polar(0, 0, 16 + thick * 0.55, a1),
                   polar(0, 0, 16, a1)], LIGHT if k % 2 else MID, 4.0, 0.2)
    return m.move(-4, 0, 0)


def g_cloud():
    m = Mesh()
    for x, z, r, c in ((-9, -3, 7, MID), (0, 3, 9, LIGHT), (9, -2, 7, MID), (-1, -6, 7, LIGHT)):
        m += sphere((x, 0, z), r, 7, 4, c)
    return m


def g_vine():
    pts = [(-16, 0, -10), (-8, 0, -4), (-2, 0, 6), (6, 0, 10), (14, 0, 6)]
    m = tube(pts, [2.4, 2.4, 2.2, 2.0, 1.2], 5, MID)
    for x, z, a in ((-8, -4, 120), (-2, 6, 60), (6, 10, 100)):
        m += turned(poly([(0, 0), (3, 3), (9, 0), (3, -3)], LIGHT, 2.5, 0.2), a).move(x, 0, z)
    return m


def g_chain():
    m = Mesh()
    for k, (x, z) in enumerate(((-12, -8), (0, 0), (12, 8))):
        link = band(4.4, 8.4, 0, 360, LIGHT if k % 2 == 0 else MID, 8, 3.4)
        m += link.scale(1.0, 1.0, 0.7 if k % 2 else 1.0).move(x, 0, z)
    return m


def g_spear():
    m = rod((-19, 0), (8, 0), 2.2, DARK, 3.0) + poly([(7, 0), (12, 5), (22, 0), (12, -5)], LIGHT, 3.0, 0.3)
    return turned(m, 35)


def g_glyph():
    return ring_(15) + star(5, 11, 4.6, CORE, glow=True, rot=90, thick=3.0)


def g_tornado():
    m = Mesh()
    for k, (z, r, dx) in enumerate(((13, 14, 0), (6, 11, 2), (-1, 8, -2), (-8, 5, 1), (-15, 2.4, 0))):
        m += sphere((dx, 0, z), (r, 4, 3.6), 8, 3, LIGHT if k % 2 == 0 else MID)
    return m


def g_palm():
    m = poly([(-9, -8), (-9, 3), (9, 3), (9, -8), (3, -14), (-3, -14)], LIGHT, 5.0, 0.3)
    for k, (x, h) in enumerate(((-8, 10), (-3, 14), (3, 14), (8, 10))):
        m += poly([(x - 2.2, 3), (x - 2, 3 + h), (x + 2, 3 + h), (x + 2.2, 3)], MID, 4.0, 0.2)
    return m + poly([(-9, -5), (-16, 2), (-14, 6), (-9, 1)], MID, 4.0, 0.2)


def g_ki():
    m = orb(8, (0, 0), LIGHT)
    for k in range(8):
        m += spike(polar(0, 0, 9, 45 * k + 20), polar(0, 0, 19, 45 * k + 20), 3.4, MID if k % 2 else LIGHT, 3.0)
    return m


def g_roar():
    m = Mesh()
    for k, r in enumerate((7, 12, 17)):
        m += band(r - 1.4, r + 1.4, -50, 50, LIGHT if k % 2 == 0 else MID, 6, 3.0, at=(-9, 0))
    return m + poly([(-14, -3), (-14, 3), (-6, 7), (-6, -7)], MID, 4.0, 0.2)


def g_shuriken():
    m = star(4, 19, 5, LIGHT, rot=45)
    return m + disc(2.6, DARK, n=6)


def g_chakram():
    return ring_(14, 5.0, LIGHT, n=14) + ring_(9.5, 1.4, CORE, n=10)


# --- Projectiles on the ground and strikes from the sky ---

def g_roots():
    m = Mesh()
    for x, h, lean in ((-12, 14, -8), (-2, 20, 4), (9, 16, 10)):
        pts = [(x, 0, -16), (x + lean * 0.3, 0, -16 + h * 0.4), (x + lean * 0.8, 0, -16 + h * 0.75), (x + lean, 0, -16 + h)]
        m += tube(pts, [3.2, 2.6, 1.8, 0.4], 5, MID if x < 0 else LIGHT)
    return m + poly([(-18, -17), (-12, -13), (0, -14), (12, -13), (18, -17), (0, -19)], DARK, 3.0, 0.2)


def g_fissure():
    m = poly([(-20, -3), (-12, 6), (-5, 0), (3, 9), (12, 1), (20, 5), (20, -6), (10, -9), (2, -14), (-8, -8)], DARK, 4.0, 0.2)
    return m + poly([(-16, -1), (-8, 3), (0, 3), (8, 1), (15, 2), (8, -3), (0, -6), (-8, -4)], CORE, 3.0, 0.2, glow=True)


def g_stampede():
    m = sphere((0, 0, -2), (11, 7, 9), 7, 4, MID)
    for s in (-1, 1):
        m += tube([(s * 8, 0, 4), (s * 15, 0, 9), (s * 14, 0, 17)], [3.2, 2.4, 0.4], 5, LIGHT)
    return m + sphere((0, 5, -7), (5, 3, 3.4), 5, 3, DARK)


def g_pillar():
    m = column([(-18, 9, 3.6), (-12, 7, 3.2), (14, 7, 3.2), (20, 10, 3.6)], 7, LIGHT)
    return m + column([(-18, 4, 1.6), (20, 4, 1.6)], 6, CORE, glow=True)


def g_rune():
    m = ring_(14) + poly([(0, 12), (12, 0), (0, -12), (-12, 0)], MID, 3.0, 0.2).scale(0.85)
    return m + rod((0, 13), (0, -13), 2.2, CORE, 3.4) + rod((-13, 0), (13, 0), 2.2, CORE, 3.4)


def g_arrow_rain():
    m = Mesh()
    for x, z in ((-11, 2), (0, 8), (11, 0)):
        m += turned(g_arrow().scale(0.62), 0).rot("y", 55 + 0).move(x, 0, z) if False else \
            (rod((x, z + 12), (x, z - 8), 1.8, DARK, 3.0) + spike((x, z - 7), (x, z - 17), 6.5, LIGHT, 3.0)
             + poly([(x, z + 12), (x - 3.4, z + 17), (x + 3.4, z + 17)], MID, 3.0, 0.2))
    return m


def g_meteor():
    m = sphere((6, 0, -2), (11, 8, 10), 7, 4, MID).jitter(1.4, 3)
    m += spike((0, 0), (-21, 15), 14, LIGHT, 5.0) + spike((0, -3), (-19, 4), 10, MID, 4.0) + spike((2, 4), (-14, 15), 8, CORE, 3.0)
    return m


def g_lightning():
    pts = [(6, 20), (-5, 3), (5, 0), (-6, -20)]
    m = Mesh()
    for a, b in zip(pts, pts[1:]):
        m += rod(a, b, 6.0, LIGHT, 4.0)
    for a, b in zip(pts, pts[1:]):
        m += rod(a, b, 2.2, CORE, 4.6, glow=True)
    return m + spike((-6, -20), (-8, -23), 3, MID, 3.0)


def g_clap():
    m = poly([(-17, -6), (-17, 6), (-5, 5), (-4, -5)], LIGHT, 5.0, 0.3) + poly([(17, -6), (17, 6), (5, 5), (4, -5)], MID, 5.0, 0.3)
    for k in range(5):
        m += spike(polar(0, 0, 3, 40 + 25 * k), polar(0, 0, 13, 40 + 25 * k), 3.0, CORE, 3.0)
    return m


# --- Areas ---

def g_bloom():
    m = Mesh()
    for k in range(6):
        m += spike(polar(0, 0, 3, 60 * k + 15), polar(0, 0, 18, 60 * k + 15), 11, LIGHT if k % 2 else MID, 4.0)
    return m + disc(5.4, CORE, glow=True, n=8)


def g_chi():
    m = orb(6.4, (0, 0), CORE)
    m += ring_(13, 2.0, LIGHT) + ring_(19, 1.4, MID, n=14)
    for k in range(5):
        m += sphere((polar(0, 0, 16, 72 * k)[0], 0, polar(0, 0, 16, 72 * k)[1]), 2.0, 5, 3, CORE, glow=True)
    return m


def g_clock():
    m = ring_(17, 3.0, LIGHT, n=14)
    return m + rod((0, 0), (0, 12), 2.6, CORE, 3.4) + rod((0, 0), (8, -4), 2.6, MID, 3.4) + disc(2.6, DARK, n=6)


def g_flames():
    m = Mesh()
    for x, h, w, c in ((-11, 20, 11, MID), (0, 27, 13, LIGHT), (11, 18, 10, MID)):
        m += flame(x, -15, h, w, c)
    return m + flame(0, -15, 14, 7, CORE)


def g_frost():
    m = Mesh()
    for k in range(6):
        a = 60 * k
        m += rod((0, 0), polar(0, 0, 18, a), 3.0, LIGHT)
        for t in (9, 13):
            m += rod(polar(0, 0, t, a), polar(0, 0, t + 4.6, a + 40), 1.8, CORE, 3.0)
            m += rod(polar(0, 0, t, a), polar(0, 0, t + 4.6, a - 40), 1.8, CORE, 3.0)
    return m + disc(3.4, CORE, glow=True, n=6)


def g_gale():
    m = Mesh()
    for k, (r, a0) in enumerate(((17, 20), (11, 90), (6, 160))):
        m += band(r - 1.8, r + 1.8, a0, a0 + 230, LIGHT if k != 1 else MID, 9, 3.4)
    return m


def g_holy_light():
    m = Mesh()
    for x, w, c in ((-12, 6, MID), (0, 9, LIGHT), (12, 6, MID)):
        m += poly([(x - w, -17), (x - w * 0.5, 20), (x + w * 0.5, 20), (x + w, -17)], c, 3.0, 0.25)
    return m + poly([(-3, -17), (-2, 20), (2, 20), (3, -17)], CORE, 3.0, 0.2, glow=True)


def g_meteor_shower():
    m = Mesh()
    for x, z, s in ((-9, 8, 0.7), (8, 10, 0.6), (2, -6, 0.9)):
        m += g_meteor().scale(s * 0.65, 1.0, s * 0.65).move(x, 0, z)
    return m


def g_nova():
    m = Mesh()
    for k in range(10):
        m += spike(polar(0, 0, 4, 36 * k), polar(0, 0, 21 if k % 2 == 0 else 14, 36 * k), 5.2, LIGHT if k % 2 == 0 else MID, 4.0)
    return m + disc(7, CORE, glow=True, n=8)


def g_quake():
    m = poly([(-20, -4), (-10, 2), (-4, -3), (4, 3), (12, -2), (20, 2), (20, -9), (-20, -9)], DARK, 4.0, 0.2)
    m += poly([(-12, 0), (-4, -1), (4, 2), (10, 0), (3, -2), (-5, -4)], CORE, 3.0, 0.2, glow=True)
    for x, z, s in ((-10, 9, 4.6), (2, 14, 5.4), (12, 8, 4.0)):
        m += sphere((x, 0, z), s, 5, 3, LIGHT).jitter(0.8, 5)
    return m


def g_rune_ring():
    m = ring_(16, 2.2, MID, n=14) + ring_(8, 1.8, LIGHT)
    for k in range(8):
        m += disc(2.2, CORE, at=polar(0, 0, 16, 45 * k), n=5, glow=True)
    return m


def g_shockwave():
    m = Mesh()
    for k, r in enumerate((6, 12, 18)):
        m += band(r - 1.5, r + 1.5, 0, 360, LIGHT if k != 1 else MID, 14, 3.0)
    return m


def g_sky_bolts():
    m = Mesh()
    for x, z, s in ((-11, 3, 0.7), (11, 3, 0.7), (0, 0, 1.0)):
        m += g_lightning().scale(s, 1.0, s).move(x, 0, z)
    return m


def g_sky_lightning():
    m = g_cloud().scale(1.1, 1.0, 0.8).move(0, 0, 13)
    return m + g_lightning().scale(0.75, 1.0, 0.8).move(2, 4, -6)


def g_spin():
    m = Mesh()
    for k in range(3):
        a = 120 * k
        m += band(9, 17, a + 10, a + 100, LIGHT, 6, 3.4)
        m += spike(polar(0, 0, 13, a + 100), polar(0, 0, 13, a + 128), 8, CORE, 3.4)
    return m + disc(3.4, MID, n=6)


def g_sweep():
    m = band(8, 18, 190, 350, LIGHT, 10, 4.0)
    return m + band(5, 8, 215, 335, MID, 8, 3.0)


def g_thorns():
    m = Mesh()
    for x, h, lean in ((-14, 14, -4), (-7, 22, -2), (0, 28, 0), (7, 21, 3), (14, 13, 5)):
        m += spike((x, -17), (x + lean, -17 + h), 7.2, LIGHT if x % 2 else MID, 4.0)
    return m


def g_vortex():
    m = Mesh()
    pts = [polar(0, 0, 3 + 15 * k / 20.0, 40 + 36 * k) for k in range(20)]
    pts3 = [(x, 0, z) for x, z in pts]
    return m + tube(pts3, [1.4 + 2.6 * k / 20 for k in range(20)], 5, LIGHT) + disc(3.2, CORE, glow=True, n=6)


# --- Blows on the target ---

def g_fist():
    m = poly([(-10, -9), (-10, 8), (9, 9), (13, 0), (9, -9)], LIGHT, 7.0, 0.3)
    for k, z in enumerate((6, 1.5, -3, -7.5)):
        m += poly([(5, z - 2), (5, z + 2), (14, z + 2.2), (14, z - 2.2)], MID if k % 2 else LIGHT, 5.0, 0.2)
    m += poly([(-6, -9), (4, -9), (3, -16), (-5, -14)], DARK, 5.0, 0.2)
    return m


def g_kick():
    m = tube([(-14, 0, -10), (0, 0, 2), (10, 0, 8)], [4.4, 3.8, 3.2], 6, LIGHT)
    m += poly([(9, 3), (21, 6), (22, 12), (9, 14)], MID, 5.0, 0.2)
    return m + band(10, 16, 220, 320, CORE, 6, 3.0, at=(-2, 2))


def g_knee():
    m = tube([(-14, 0, -14), (-2, 0, -2), (8, 0, 12)], [3.8, 4.4, 3.4], 6, LIGHT)
    m += tube([(-2, 0, -2), (-6, 0, 12), (-4, 0, 20)], [4.4, 3.4, 3.2], 6, MID)
    return m + star(5, 7, 3, CORE, at=(8, 12), glow=True)


def g_crash():
    m = star(8, 20, 9, MID, rot=22)
    return m + star(8, 12, 5.6, LIGHT, rot=0) + disc(4.6, CORE, glow=True, n=6)


def g_sigil():
    return ring_(15) + star(6, 11, 6, CORE, glow=True, rot=90, thick=3.0)


def g_verse():
    m = poly([(-13, -17), (13, -17), (13, 17), (-13, 17)], LIGHT, 4.0, 0.2)
    for z in (9, 3, -3, -9):
        m += rod((-8, z), (8 if z != -9 else 2, z), 1.8, DARK, 4.6)
    return m


def g_frost_stab():
    pts = [(-18 + 4 * k, 0, 4 * math.sin(k * 0.9)) for k in range(10)]
    m = tube(pts, [1.0, 2.0, 2.8, 3.4, 3.6, 3.4, 2.8, 2.0, 1.0, 0.2], 5, LIGHT)
    return m


# --- Others ---

def g_heal():
    m = poly([(-5, -16), (5, -16), (5, -5), (16, -5), (16, 5), (5, 5), (5, 16), (-5, 16), (-5, 5), (-16, 5), (-16, -5), (-5, -5)],
             LIGHT, 5.0, 0.3)
    return m + disc(3.4, CORE, glow=True, n=6)


def g_dash():
    m = Mesh()
    for k, (z, w) in enumerate(((7, 12), (0, 18), (-7, 12))):
        m += poly([(-20, z - 1.6), (-20 + w, z - 1.6), (-20 + w, z + 1.6), (-20, z + 1.6)], MID, 3.0, 0.2)
    return m + poly([(0, 14), (16, 0), (0, -14), (3, 0)], LIGHT, 4.0, 0.3)


def g_smash():
    m = rod((-14, -12), (8, 10), 3.2, DARK, 4.0)
    m += poly([(2, 4), (10, 16), (20, 8), (12, -2)], LIGHT, 7.0, 0.3)
    return m + star(7, 7, 3, CORE, at=(-14, -15), glow=True, rot=0)


def g_thrust():
    m = poly([(-18, -3), (6, -3), (20, 0), (6, 3), (-18, 3)], LIGHT, 3.0, 0.3)
    m += rod((-20, 8), (-8, 8), 1.8, MID, 3.0) + rod((-20, -8), (-8, -8), 1.8, MID, 3.0)
    return turned(m, 15)


def g_slash():
    m = band(11, 19, 120, 260, LIGHT, 10, 4.0, at=(2, 0))
    return m + spike(polar(2, 0, 15, 262), polar(2, 0, 15, 300), 8, CORE, 3.4)


def g_volley():
    m = band(14, 16.4, -80, 80, DARK, 9, 3.0, at=(-6, 0))
    m += rod(polar(-6, 0, 15, -80), polar(-6, 0, 15, 80), 1.0, CORE, 2.0)
    return m + rod((-10, 0), (14, 0), 2.0, MID, 3.0) + spike((13, 0), (21, 0), 7, LIGHT, 3.0)


def g_magic():
    m = star(4, 19, 4.6, LIGHT, rot=90)
    return m + star(4, 7, 2, CORE, at=(11, 11), rot=90, glow=True) + star(4, 5, 1.6, CORE, at=(-12, -11), rot=90, glow=True)


def g_holy():
    m = Mesh()
    for k in range(8):
        m += spike(polar(0, 0, 8, 45 * k), polar(0, 0, 20 if k % 2 == 0 else 14, 45 * k), 5.0, LIGHT if k % 2 == 0 else MID, 3.4)
    return m + disc(7, CORE, glow=True, n=8)


def g_throw():
    m = band(14, 17, 130, 30, MID, 8, 3.0, at=(0, -6))
    return m + turned(poly([(-4, -2), (8, -2), (14, 0), (8, 2), (-4, 2)], LIGHT, 3.0, 0.2), 45).move(10, 0, 11)


# Keys of the shapes' glyphs. Shapes that look alike share one.
def g_heal_wave():
    """A party heal: the cross of light inside a ring that spreads to allies."""
    m = g_heal().scale(0.62)
    for k in range(12):
        a0, a1 = 360.0 * k / 12, 360.0 * (k + 0.6) / 12
        p0, p1 = polar(0, 0, 18, a0), polar(0, 0, 18, a1)
        q0, q1 = polar(0, 0, 21.5, a0), polar(0, 0, 21.5, a1)
        m += poly([p0, p1, q1, q0], MID, 3.0, 0.15)
    for deg in (45, 135, 225, 315):
        x, z = polar(0, 0, 25.5, deg)
        m += poly([(x - 1.4, z - 4), (x + 1.4, z - 4), (x + 1.4, z + 4), (x - 1.4, z + 4)], CORE, 2.5, 0.2, glow=True)
        m += poly([(x - 4, z - 1.4), (x + 4, z - 1.4), (x + 4, z + 1.4), (x - 4, z + 1.4)], CORE, 2.5, 0.2, glow=True)
    return m


# Familiars (the Wizard's unique): the familiar's own model seen from the
# side, its pale colors mapped to the glyph greys.
_FAMILIAR_GREYS = {"#eef2f6": LIGHT, "#c3ccd8": MID, "#8a95a6": DARK, "#ffffff": CORE, "#fff4c8": CORE}


def _familiar_glyph(look):
    import familiars
    from mesh import rgb
    m = familiars.LOOKS[look](1).rot("z", -70).rot("x", -12)
    for src, dst in _FAMILIAR_GREYS.items():
        hit = np.all(np.abs(m.cols[:, :3] - np.array(rgb(src)[:3])) < 1, axis=1)
        m.cols[hit] = rgb(dst)
    return m


def _familiar_glyphs():
    import familiars
    return {"familiar_" + look: (lambda look=look: _familiar_glyph(look)) for look in familiars.LOOKS}


GLYPHS = {name[2:]: fn for name, fn in globals().items() if name.startswith("g_")}
GLYPHS.update(_familiar_glyphs())
ALIASES = {"crawl_rune": "glyph", "sigil": "glyph", "charge": "dash", "neutral": "fist"}
GLYPHS.update({alias: GLYPHS[target] for alias, target in ALIASES.items() if alias not in GLYPHS})


# --- Marks (art/icons/skills/marks/): small shapes the game puts in a corner of
# a Skill's glyph, so two Skills with one glyph and element still differ:
# the stat a Skill needs most (the stat_* ones; docs/design/item-icons.md).

def k_stat_str():
    """Strength: a block."""
    return poly([(-12, -12), (12, -12), (12, 12), (-12, 12)], LIGHT, 5.0, 0.3) + poly([(-6, -6), (6, -6), (6, 6), (-6, 6)], MID, 5.4, 0.2)


def k_stat_int():
    """Intelligence: a four-pointed star."""
    return star(4, 16, 5, LIGHT, rot=90, thick=5.0) + disc(3.4, CORE, glow=True, n=6)


def k_stat_pre():
    """Precision: a target."""
    return ring_(15, 4.2, LIGHT, n=12) + disc(4.5, CORE, glow=True, n=8)


def k_stat_spi():
    """Spirit: a flame."""
    return flame(0, -14, 28, 18, LIGHT) + flame(0, -14, 14, 9, CORE)


def k_stat_dex():
    """Dexterity: a pair of chevrons."""
    m = Mesh()
    for dx in (-7, 5):
        m += poly([(dx - 6, 14), (dx, 14), (dx + 8, 0), (dx, -14), (dx - 6, -14), (dx + 2, 0)], LIGHT, 5.0, 0.25)
    return m


MARKS = {name[2:]: fn for name, fn in globals().items() if name.startswith("k_")}
