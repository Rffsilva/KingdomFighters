"""The Graveyard bosses' armor (docs/design/races.md, the skeleton look): three
sets of four pieces on the humans' sprite contract (the same canvases and
anchors as the soldier sets in armor.py), worn on the skeleton's body and drawn
1.5 to 1.9 times bigger for a boss, so the shapes are big and simple and the
details are chunky (nothing thinner than a pixel and a half).

  bone_king_*     the Bone King, a huge skeleton monarch: a crown of bone spikes and rusted
                  iron, a tattered purple mantle with gold trim over rib plates
  lich_*          the Lich, a hovering caster: a hood with a thin spiked crown and a green
                  glow, a violet robe with green runes, bandaged hands, a tattered skirt
  grave_knight_*  the Grave Knight, a tall armored skeleton: a great helm with a slit and a
                  black plume, rusted black plate with a cracked mark, a tower shield
                  strapped to the forearm

armor.py merges SETS from here. Skeletons have no hair, so nothing is added to
the rig's hair_hidden_by.
"""
import math

import numpy as np

from armor import *  # noqa: F401,F403 (the shapes, the colors and the human's measures)
from armor import _cut_front
from boss_armor import ragged_skirt, strip
from mesh import rgb
from skeleton import HOLLOW, _pt

# --- Bone: the bosses' own bone is whiter than the race's, lit by torches ---
OSSEOUS = "#e9e1c9"
OSSEOUS_SHADE = "#bdb292"
OSSEOUS_DARK = "#8c8268"

# --- Rusted iron: black plate eaten by rust ---
BLACKIRON = "#2d2c33"
BLACKIRON_MID = "#46454f"
BLACKIRON_LIGHT = "#64636f"
RUSTY = "#70452f"
RUSTY_DARK = "#4a2f24"
RUSTY_LIGHT = "#946046"
RIVETS = "#9c9aa8"

# --- Cloth: royal purple, cold violet and black ---
ROYAL = "#4d2670"
ROYAL_DARK = "#2f1848"
ROYAL_LIGHT = "#74499e"
TRIM_GOLD = "#d6aa42"
TRIM_GOLD_DARK = "#97742a"
VIOLET_ROBE = "#3c2a66"
VIOLET_ROBE_DARK = "#251a44"
VIOLET_ROBE_LIGHT = "#5f4a92"
VIOLET_COLD = "#9a82ff"
SHROUD = "#18171d"
SHROUD_LIGHT = "#2c2a36"

# --- Glow: sickly green and cold violet ---
LICHGLOW = "#7dffa0"
LICHGLOW_DARK = "#3dd86c"
LICHFLAME = "#c8ffd8"
MOSSY = "#5d7a3a"
MOSSY_DARK = "#3c5226"
BANDAGE = "#c4bc98"
BANDAGE_DARK = "#8f8868"


def glowing(mesh):
    mesh.glow[:] = True
    return mesh


def at_skull(angle, dz, out=0.0):
    """A point on the head's surface at `angle` degrees from the front and `dz`
    (unscaled) above its middle."""
    return on_skull(angle, hz(dz), out)


def head_band(dz0, dz1, pad, color, n=12, cy=-0.4, widen=1.0):
    """A band round the head between two heights."""
    rx0, ry0 = H.skull_radius(hz(dz0), pad)
    rx1, ry1 = H.skull_radius(hz(dz1), pad)
    return column([(hz(dz0), rx0 * widen, ry0, 0, cy), (hz(dz1), rx1 * widen, ry1, 0, cy)], n, color)


def torso_ring(z, pad, rad=0.0):
    """x, y of a point on the torso's front at height z, `rad` degrees round."""
    rx, ry = torso_radius(z, pad)
    a = math.radians(rad)
    return (rx * math.sin(a), ry * math.cos(a), z)


def rib_arc(z, pad, r, color, span=72, n=9, lift=1.2):
    """A rib plate: a bone band across the chest's front, curved round it."""
    pts = []
    for k in range(n + 1):
        a = -span + 2 * span * k / n
        x, y, _ = torso_ring(z, pad, a)
        pts.append((x, y, z - lift * (1 - math.cos(math.radians(a)) ** 2) ** 0.5 * 0.6))
    return tube(pts, [r] * len(pts), 4, color)


def bone_horn(base, tip, r, color=OSSEOUS, bend=(0.0, 0.0, 0.0), n=5):
    """A curved horn or tooth: a tapering tube from base to tip, bowed by `bend`."""
    b = np.array(base, float)
    t = np.array(tip, float)
    mid = (b + t) / 2 + np.array(bend, float)
    q1 = b + (mid - b) * 0.9
    q3 = mid + (t - mid) * 0.9
    return tube([tuple(b), tuple(q1), tuple(q3), tuple(t)], [r, r * 0.8, r * 0.45, 0.0], n, color)


def tatter(x, y, z_top, length, width, color, seed=0, lean=0.0, thick=0.9):
    """A hanging strip of cloth with a pointed, ragged hem."""
    return strip(x, y, z_top, z_top - length, width, color, points=2, thick=thick, seed=seed, lean=lean)


# =====================================================================
# The Bone King
# =====================================================================

def bone_king_crown():
    """A tall open crown: a rusted iron band, a ring of long bone spikes (taller
    at the back), two iron arches over the skull, a violet stone on the brow.
    The skull shows through it."""
    m = Mesh()
    # The band, with a dark rim under it, above the brow.
    m += head_band(5.4, 8.6, 2.0, RUSTY)
    m += head_band(5.0, 5.8, 2.5, RUSTY_DARK)
    m += head_band(8.2, 9.0, 2.4, TRIM_GOLD_DARK)
    for k in range(9):
        a = -125 + k * 31
        m += sphere(at_skull(a, 7.0, 2.5), (0.95, 0.95, 0.95), 4, 2, RIVETS)
    # The bone spikes: 12 round the band, long ones at the back and the sides,
    # short ones across the front so the face stays open.
    n = 10
    for k in range(n):
        a = 360.0 * k / n + 18.0
        away = abs(((a + 180) % 360) - 180)           # 0 at the front, 180 at the back
        length = 11.0 + 13.0 * (away / 180.0) + (3.0 if k % 2 else 0.0)
        base = at_skull(a, 8.0, 1.2)
        out = (math.sin(math.radians(a)), math.cos(math.radians(a)))
        tip = (base[0] + out[0] * (3.0 + length * 0.2), base[1] + out[1] * (3.0 + length * 0.2), base[2] + length)
        m += box((base[0], base[1], base[2] - 0.6), (4.4, 4.4, 1.8), RUSTY_LIGHT)
        m += bone_horn((base[0], base[1], base[2] - 0.2), tip, 2.7, OSSEOUS,
                       bend=(out[0] * 1.5, out[1] * 1.5, 0.0))
    # Two arches of iron over the skull, crossing at the top, each ending in a spike.
    for yaw in (-1, 1):
        pts = [at_skull(yaw * 88, 7.8, 1.6), at_skull(yaw * 62, 11.0, 1.9), (yaw * 2.2, 3.0 * yaw, SKULL_TOP + 3.4),
               at_skull(-yaw * 62, 11.0, 1.9), at_skull(-yaw * 88, 7.8, 1.6)]
        m += tube(pts, [1.5, 1.5, 1.6, 1.5, 1.5], 4, RUSTY)
    m += sphere((0, 0, SKULL_TOP + 4.6), (2.4, 2.4, 2.4), 5, 3, TRIM_GOLD)
    m += cone((0, 0, SKULL_TOP + 5.0), (0, 0, SKULL_TOP + 15.0), 2.2, 5, OSSEOUS)
    # A cold violet stone set in the brow.
    c = at_skull(0, 7.0, 2.9)
    m += box((c[0], c[1] - 0.2, c[2]), (5.2, 1.6, 5.2), TRIM_GOLD).rot("y", 45, about=c)
    m += glowing(sphere((c[0], c[1] + 1.0, c[2]), (1.9, 1.0, 2.4), 4, 3, VIOLET_COLD))
    # A tattered purple tail hanging behind the band.
    for sx, ln in ((-1, 16), (0, 20), (1, 14)):
        m += tatter(sx * 4.2, -11.0, hz(6.0), ln, 4.4, ROYAL, seed=sx + 2, thick=0.8)
    return m


def bone_king_mantle():
    """Rib plates over the chest (bone bars on rusted straps, the ribs between
    them showing), a big bone-spiked collar, spiked pauldrons, a tattered purple
    mantle with gold trim over the shoulders and down the back."""
    m = Mesh()
    # The rib plates: four curved bars and a breastbone, riding on the skeleton's ribs.
    for z in (47.0, 43.5, 40.0, 36.5):
        m += rib_arc(z, 1.6, 1.6, OSSEOUS)
        m += rib_arc(z - 1.4, 1.4, 0.9, OSSEOUS_DARK)
    m += box(front(41.5, 2.2), (3.6, 1.6, 14.0), OSSEOUS_SHADE)
    m += sphere(front(51.0, 1.8), (3.6, 1.8, 2.8), 5, 3, TRIM_GOLD)
    # A rusted iron belt with a bone skull buckle.
    m += torso_band(HIP_Z + 1.2, HIP_Z + 4.4, 2.4, RUSTY_DARK)
    m += torso_band(HIP_Z + 4.4, HIP_Z + 5.2, 2.6, TRIM_GOLD_DARK)
    m += sphere(front(HIP_Z + 2.8, 3.8), (3.2, 1.8, 3.4), 5, 3, OSSEOUS)
    for sx in (-1, 1):
        m += glowing(sphere((sx * 1.2, front(HIP_Z + 2.8, 5.0)[1], HIP_Z + 3.2), (0.7, 0.4, 0.8), 3, 2, VIOLET_COLD))
    # The collar: a ring of bone spikes round the neck, the points up and out.
    m += column([(SHOULDER_Z + 1.5, 10.8, 7.8, 0, 0), (SHOULDER_Z + 4.0, 8.0, 5.8, 0, 0)], 10, RUSTY_DARK)
    for k in range(10):
        a = math.radians(-150 + k * 33)
        sx, sy = math.sin(a), math.cos(a)
        ln = 9.0 + 4.0 * abs(sx)
        base = (9.0 * sx, 6.2 * sy, SHOULDER_Z + 3.4)
        m += bone_horn(base, (base[0] + sx * 3.4, base[1] + sy * 2.4, base[2] + ln), 1.7, OSSEOUS)
    # Big pauldrons of bone and rust, each with a horn rising from it.
    for side in (-1, 1):
        m += pauldron(side, OSSEOUS, 1.45, RUSTY, layers=3)
        x = side * (SHOULDER_X + 2.2)
        m += bone_horn((x, 0.4, SHOULDER_Z + 6.0), (x + side * 3.0, 0.4, SHOULDER_Z + 22.0), 3.0, OSSEOUS,
                       bend=(side * 3.0, 0.0, 0.0))
        m += bone_horn((x + side * 6.0, 0.4, SHOULDER_Z + 3.0), (x + side * 15.0, 0.4, SHOULDER_Z + 9.0), 2.5, OSSEOUS)
        m += glowing(sphere((x + side * 1.0, 6.6, SHOULDER_Z + 1.5), (1.6, 0.9, 1.6), 4, 2, VIOLET_COLD))
    # The mantle: a shawl over the shoulders with a gold hem and ragged tatters.
    m += column([(SHOULDER_Z - 2.0, 18.2, 10.6, 0, 0), (SHOULDER_Z + 1.5, 15.4, 9.4, 0, 0),
                 (SHOULDER_Z + 3.8, 9.4, 6.4, 0, -0.4)], 12, ROYAL_DARK)
    m += column([(SHOULDER_Z - 2.6, 18.8, 11.0, 0, 0), (SHOULDER_Z - 1.0, 18.4, 10.7, 0, 0)], 12, TRIM_GOLD)
    for k in range(12):
        a = math.radians(-160 + k * 29)
        if abs(math.degrees(a)) < 38:
            continue            # the front stays open over the ribs
        sx, sy = math.sin(a), math.cos(a)
        m += cone((18.0 * sx, 10.6 * sy, SHOULDER_Z - 2.4), (19.0 * sx, 11.2 * sy, SHOULDER_Z - 11.0 - 3.0 * (k % 3)), 3.4, 3,
                  ROYAL_DARK, squash=0.5)
    # Two long panels down the front of the chest, trimmed in gold, the middle left open.
    for side in (-1, 1):
        x = side * 10.4
        m += strip(x, 10.6, SHOULDER_Z + 1.0, 22.0, 6.8, ROYAL, points=2, thick=1.1, seed=side + 2)
        m += box((x + side * 3.5, 10.9, 36.0), (1.2, 1.4, 27.0), TRIM_GOLD)
        m += box((x - side * 3.4, 10.9, 36.0), (0.9, 1.4, 27.0), TRIM_GOLD_DARK)
    # The cape down the back: royal purple, gold at the hem, rags cut in points.
    m += cape(ROYAL, top=SHOULDER_Z, bottom=8.0, spread=1.1, rows=6, cols=8, back=1.2, seed=11)
    m += cape(ROYAL_DARK, top=SHOULDER_Z - 4.0, bottom=14.0, spread=0.8, rows=5, cols=6, back=0.9, seed=4).move(0, -1.2, 0)
    m += box((0, -12.4, 31.0), (3.0, 1.0, 34.0), TRIM_GOLD_DARK)
    # A cracked skull at the back, on the cape.
    m += sphere((0, -14.0, 40.0), (4.6, 1.6, 4.8), 6, 4, OSSEOUS)
    m += box((0, -14.8, 36.0), (3.8, 1.4, 2.2), OSSEOUS_SHADE)
    for sx in (-1, 1):
        m += sphere((sx * 1.9, -15.2, 40.6), (1.1, 0.5, 1.3), 4, 2, HOLLOW)
    return m


def bone_king_gauntlets():
    """A tattered purple sleeve, a rusted iron bracer set with bone ridges, a
    bone spike at the elbow and a heavy iron fist with bone knuckle spikes."""
    m = arm_sleeve(ROYAL, (6.2, 5.6))
    m += cuff(-4.4, 6.2, ROYAL_DARK, 1.8, 0.4)
    for k, a in enumerate(range(0, 360, 60)):
        r = math.radians(a)
        m += cone((6.2 * math.sin(r), 5.6 * math.cos(r), -9.0), (6.5 * math.sin(r), 5.9 * math.cos(r), -12.6 - (k % 2) * 1.4),
                  1.9, 3, ROYAL_DARK, squash=0.6)
    m += column([(-9.4, 6.5, 5.9), (-10.6, 6.5, 5.9)], 6, TRIM_GOLD)
    m += bone_horn((0, 4.6, -8.0), (0, 11.4, -4.6), 2.2, OSSEOUS)
    m += forearm(RUSTY, (6.0, 5.6), z=(-10.4, -17.4))
    for z in (-12.4, -14.6):
        m += cuff(z, 5.9, RUSTY_DARK, 1.0, 0.5)
    for dx in (-3.2, 0.0, 3.2):
        m += box((dx, 4.6, -14.0), (1.6, 1.8, 5.6), OSSEOUS)
    m += cuff(-17.0, 5.8, TRIM_GOLD_DARK, 1.0, 0.4)
    m += fist(BLACKIRON_MID, 1.8)
    m += box((0, 4.8, FIST_Z + 0.8), (8.8, 2.4, 3.4), RUSTY)
    for x in (-3.3, -1.1, 1.1, 3.3):
        m += cone((x, 5.6, FIST_Z + 0.8), (x, 9.4, FIST_Z + 1.4), 1.3, 4, OSSEOUS)
    return m


def bone_king_greaves(frame):
    """Rusted greaves with bone plates, a tattered purple tabard with a gold
    hem hanging between the legs, spiked bone knee cops and iron boots."""
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 7.4, 6.2, BLACKIRON_MID)
        thigh += thigh_tube(side, 7.9, 6.7, OSSEOUS, z0=HIP_Z - 3.0, z1=HIP_Z - 9.0)
        thigh += thigh_tube(side, 7.0, 6.2, TRIM_GOLD_DARK, z0=KNEE_Z + 4.0, z1=KNEE_Z + 2.6)
        knee = sphere((x, 3.6, KNEE_Z + 0.5), (5.4, 3.8, 4.6), 6, 3, OSSEOUS)
        knee += bone_horn((x, 5.8, KNEE_Z + 0.8), (x, 12.0, KNEE_Z + 3.0), 2.4, OSSEOUS)
        knee += glowing(sphere((x, 7.0, KNEE_Z + 0.5), (1.5, 0.8, 1.5), 4, 2, VIOLET_COLD))
        shin = shin_tube(side, 6.2, 5.2, RUSTY) + knee
        shin += box((x, 4.4, KNEE_Z - 5.0), (6.6, 2.2, 8.4), OSSEOUS_SHADE, top_scale=(0.8, 1.0))
        shin += box((x, 5.4, KNEE_Z - 5.0), (1.8, 1.4, 8.0), OSSEOUS)
        shin += shin_tube(side, 6.6, 6.0, BLACKIRON_MID, z0=ANKLE_Z + 4.4, z1=ANKLE_Z + 2.4)
        foot = boot_mesh(RUSTY_DARK, (9.8, 13.4, 7.0), toe=BLACKIRON_MID)
        foot += cone((0, 8.6, -1.2), (0, 14.0, -0.2), 2.2, 4, OSSEOUS)
        foot += box((0, 0.6, 2.4), (9.6, 6.0, 1.6), RUSTY)
        return thigh, shin, foot
    hips = H.pelvis(BLACKIRON_MID, 1.8)
    hips += ring_band(HIP_Z + 1.4, HIP_Z + 3.4, 12.8, 9.2, TRIM_GOLD_DARK)
    for side in (-1, 1):
        hips += box((side * 8.4, 6.4, HIP_Z - 1.4), (7.4, 2.4, 9.0), OSSEOUS_SHADE).rot("x", 8, about=(0, 4, HIP_Z + 2))
    # The tabard: front and back, ragged, gold at the hem line above the knees.
    hips += strip(0, 9.6, HIP_Z + 3.0, KNEE_Z - 1.0, 11.0, ROYAL, points=3, thick=1.1, seed=3)
    hips += box((0, 10.0, HIP_Z - 4.0), (1.4, 1.3, 13.0), TRIM_GOLD)
    hips += strip(0, -9.4, HIP_Z + 3.0, KNEE_Z - 4.0, 14.0, ROYAL_DARK, points=3, thick=1.0, seed=1)
    return legs_piece(frame, per_leg, hips)


# =====================================================================
# The Lich
# =====================================================================

def lich_crown():
    """A tall violet hood, open at the front, a thin spiked crown of old gold
    round its brow, each spike tipped with a green flame. The skull shows
    inside the hood, its sockets and brow lit sickly green."""
    rx, ry = H.skull_radius(hz(0), 3.0)
    rings = [ring(0, -1.0, NECK_Z - 2.5, 13.4, 9.8, 10), ring(0, -1.4, hz(-6), rx + 1.0, ry + 0.9, 10),
             ring(0, -0.8, hz(3), rx + 0.8, ry + 0.7, 10), ring(0, -1.4, hz(9), rx - 1.0, ry - 0.9, 10)]
    m = loft(rings, VIOLET_ROBE, cap_bottom=False, cap_top=False)
    m = _cut_front(m, hz(-6.5), hz(5.8), 54).jitter(0.25, 6)
    # The peak: up and a little forward, then bowing back, like a cowl with a point.
    path = [(0, -1.6, hz(8.5)), (0, -2.0, hz(15.0)), (0, -3.4, hz(21.0)), (0, -7.5, hz(25.5)), (0, -12.5, hz(24.0))]
    m += tube(path, [(rx - 1.0), 5.6, 4.0, 2.8, 0.0], 7, VIOLET_ROBE).jitter(0.25, 9)
    # A dark lining and a cold glowing edge round the face opening.
    for side in (-1, 1):
        m += tube([at_skull(side * 56, 6.0, 3.4), at_skull(side * 60, 0.0, 3.5), at_skull(side * 64, -6.4, 3.3)],
                  [1.7, 1.8, 1.6], 4, VIOLET_ROBE_DARK)
        m += glowing(tube([at_skull(side * 52, 5.6, 2.4), at_skull(side * 55, 0.0, 2.5), at_skull(side * 58, -6.0, 2.3)],
                          [0.7, 0.8, 0.7], 3, LICHGLOW_DARK))
    m += tube([at_skull(-55, 6.2, 3.4), at_skull(-28, 6.6, 3.6), at_skull(0, 6.8, 3.7), at_skull(28, 6.6, 3.6),
               at_skull(55, 6.2, 3.4)], [1.6] * 5, 4, VIOLET_ROBE_DARK)
    # The green light of the skull: wisps in front of the sockets and the brow.
    for side in (-1, 1):
        s = _pt(side * 25, 0.4, 0.9)
        m += glowing(box((s[0], s[1], s[2]), (4.2, 0.6, 4.2), LICHGLOW)).rot("z", -side * 25, about=s)
        s2 = _pt(side * 25, 0.4, 1.4)
        m += glowing(sphere(s2, (1.1, 0.4, 1.1), 3, 2, LICHFLAME))
    for side in (-1, 1):
        m += glowing(cone(_pt(side * 34, 2.2, 0.8), (_pt(side * 40, 2.2, 0.8)[0] + side * 1.6, 3.4, hz(8.0)), 1.0, 3, LICHGLOW_DARK))
    # The thin crown: a gold circlet on the hood's brow and tall thin spikes, flame tipped.
    m += head_band(6.4, 7.6, 3.3, TRIM_GOLD)
    m += head_band(6.0, 6.5, 3.6, TRIM_GOLD_DARK)
    n = 9
    for k in range(n):
        a = 360.0 * k / n
        away = abs(((a + 180) % 360) - 180)
        ln = 8.0 + 8.0 * (away / 180.0) + (2.5 if k % 2 else 0.0)
        base = at_skull(a, 7.4, 3.0)
        out = (math.sin(math.radians(a)), math.cos(math.radians(a)))
        tip = (base[0] + out[0] * 2.0, base[1] + out[1] * 2.0, base[2] + ln)
        m += cone(base, tip, 1.5, 4, TRIM_GOLD)
        m += glowing(cone((tip[0], tip[1], tip[2] - 0.4), (tip[0] + out[0] * 0.4, tip[1] + out[1] * 0.4, tip[2] + 4.4), 1.5,
                          4, LICHGLOW))
        m += glowing(sphere((tip[0], tip[1], tip[2] + 0.6), (1.0, 1.0, 1.0), 4, 2, LICHFLAME))
    # Rags of cloth hanging from the hood's back and sides.
    for x, ln in ((-8.0, 14), (0.0, 18), (8.0, 14)):
        m += tatter(x, -10.4, NECK_Z + 2.0, ln, 6.0, VIOLET_ROBE_DARK, seed=int(x) + 3, thick=0.9)
    return m


def lich_runes(x, z0, z1, y, color=LICHGLOW, thick=0.7):
    """A column of simple glowing runes (bars, ticks and diamonds) down a surface
    facing +y, at `x`."""
    m = Mesh()
    z = z0
    k = 0
    while z > z1:
        kind = k % 4
        if kind == 0:
            m += glowing(box((x, y, z), (1.1, thick, 4.6), color))
            m += glowing(box((x, y, z + 1.0), (4.0, thick, 1.1), color))
        elif kind == 1:
            m += glowing(box((x, y, z), (1.1, thick, 4.6), color)).rot("y", 40, about=(x, y, z))
            m += glowing(box((x, y, z), (1.1, thick, 4.6), color)).rot("y", -40, about=(x, y, z))
        elif kind == 2:
            m += glowing(slab([(-2.0, 0), (0, 2.4), (2.0, 0), (0, -2.4)], thick, color, axis="y", center=(x, y, z)))
        else:
            m += glowing(box((x, y, z), (4.4, thick, 1.1), color))
            m += glowing(box((x - 1.6, y, z - 1.0), (1.1, thick, 3.0), color))
            m += glowing(box((x + 1.6, y, z - 1.0), (1.1, thick, 3.0), color))
        z -= 6.2
        k += 1
    return m


def lich_robe():
    """A flowing dark violet robe: a long ragged skirt, a sash of green runes
    down the front, a shawl of tatters over the shoulders, a belt of bones
    with a hanging skull and sharp bone pauldrons."""
    m = torso(VIOLET_ROBE, pad=1.2)
    # The long flowing robe: two ragged layers, the back one longer.
    m += ragged_skirt(HIP_Z + 5, 7.0, (12.8, 9.0), (16.4, 13.6), VIOLET_ROBE, n=12, depth=7.0, seed=2, back=1.15)
    m += ragged_skirt(HIP_Z + 2, 5.0, (13.2, 9.4), (15.4, 14.8), VIOLET_ROBE_DARK, n=10, depth=6.0, seed=6, cy=-1.6)
    # The rune sash: a darker panel down the front with green runes, and the hem band.
    m += box(front(30.0, 1.4), (7.2, 1.0, 40.0), VIOLET_ROBE_DARK, top_scale=(0.9, 1.0))
    m += lich_runes(0.0, 46.0, 14.0, front(36.0, 2.4)[1])
    for sx in (-1, 1):
        m += glowing(box((sx * 3.9, front(30.0, 2.0)[1], 30.0), (0.7, 0.7, 36.0), LICHGLOW_DARK))
    for k in range(7):
        a = math.radians(-125 + k * 42)
        m += glowing(box((15.0 * math.sin(a), 10.8 * math.cos(a), 11.2), (3.2, 0.8, 1.0), LICHGLOW_DARK)).rot(
            "z", -math.degrees(a), about=(15.0 * math.sin(a), 10.8 * math.cos(a), 11.2))
    # A belt of bones, with a small skull buckle.
    m += torso_band(HIP_Z + 2.0, HIP_Z + 4.4, 2.4, SHROUD_LIGHT)
    for k in range(6):
        a = math.radians(-95 + k * 38)
        rx, ry = torso_radius(HIP_Z + 3.2, 3.4)
        m += box((rx * math.sin(a), ry * math.cos(a), HIP_Z + 3.2), (2.2, 1.8, 3.0), OSSEOUS).rot(
            "z", -math.degrees(a), about=(rx * math.sin(a), ry * math.cos(a), HIP_Z + 3.2))
    m += sphere(front(HIP_Z + 3.2, 3.8), (2.8, 1.7, 3.0), 5, 3, OSSEOUS)
    m += glowing(sphere((0, front(HIP_Z + 3.2, 5.0)[1], HIP_Z + 3.6), (0.5, 0.3, 0.6), 3, 2, LICHGLOW))
    # The shawl: ragged tatters over the shoulders, a gold-and-bone clasp on the chest.
    m += column([(SHOULDER_Z + 0.5, 15.4, 9.4, 0, 0), (SHOULDER_Z + 3.6, 11.4, 7.6, 0, 0),
                 (SHOULDER_Z + 5.0, 6.4, 5.0, 0, -0.6)], 10, VIOLET_ROBE_LIGHT)
    for k in range(10):
        a = math.radians(-150 + k * 33)
        m += cone((14.2 * math.sin(a), 8.4 * math.cos(a), SHOULDER_Z + 0.8),
                  (15.6 * math.sin(a), 9.2 * math.cos(a), SHOULDER_Z - 6.0 - 3.0 * (k % 3)), 3.0, 3, VIOLET_ROBE, squash=0.5)
    m += sphere(front(51.4, 2.6), (3.2, 1.7, 2.6), 5, 3, TRIM_GOLD)
    m += glowing(sphere((0, front(51.4, 3.8)[1], 51.6), (1.2, 0.5, 1.2), 4, 2, LICHGLOW))
    # Sharp bone pauldrons, like ribs, with a green glint.
    for side in (-1, 1):
        x = side * (SHOULDER_X + 1.6)
        m += pauldron(side, SHROUD_LIGHT, 1.1, VIOLET_ROBE_DARK, layers=2)
        for k, (dx, dz, ln, out) in enumerate(((1.0, 5.0, 14.0, 5.0), (5.0, 2.0, 9.0, 11.0))):
            m += bone_horn((x + side * dx, 0.6, SHOULDER_Z + dz), (x + side * (dx + out), 0.6, SHOULDER_Z + dz + ln), 2.3,
                           OSSEOUS, bend=(side * 1.6, 0.0, 0.0))
        m += glowing(sphere((x + side * 2.0, 6.4, SHOULDER_Z + 1.8), (1.4, 0.8, 1.4), 4, 2, LICHGLOW))
    # The back: a high ragged collar, a rune circle and long tatters.
    m += column([(SHOULDER_Z + 1.0, 8.0, 5.6, 0, -4.4), (SHOULDER_Z + 17.0, 12.4, 4.0, 0, -9.0)], 8, VIOLET_ROBE_DARK)
    m += glowing(slab([(a * 4.6 * math.cos(math.radians(t)), a * 4.6 * math.sin(math.radians(t)))
                        for t in range(0, 360, 45) for a in (1.0,)], 0.7, LICHGLOW_DARK, axis="y", center=(0, -10.6, 38.0)))
    m += glowing(slab([(2.2 * math.cos(math.radians(t)), 2.2 * math.sin(math.radians(t))) for t in range(0, 360, 90)], 0.7,
                       LICHFLAME, axis="y", center=(0, -10.9, 38.0)))
    for x, ln, seed in ((-7.0, 20, 1), (-2.0, 26, 3), (3.0, 22, 2), (8.0, 18, 4)):
        m += tatter(x, -10.2, 34.0, ln, 5.0, VIOLET_ROBE if seed % 2 else VIOLET_ROBE_DARK, seed=seed, thick=0.9)
    return m


def lich_wraps():
    """Bandaged hands: a ragged violet sleeve to the elbow, dingy bandages
    wound in bands down the forearm and over the fist with a sickly green light
    between them and a glowing charm on the wrist."""
    m = tube([(0, 0, 1.8), (0, 0, -8.8)], [5.9, 6.4], 6, VIOLET_ROBE)
    m += column([(-8.8, 6.6, 6.0), (-10.8, 6.8, 6.2)], 6, VIOLET_ROBE_DARK)
    for k, a in enumerate(range(0, 360, 60)):
        r = math.radians(a)
        m += cone((6.2 * math.sin(r), 5.7 * math.cos(r), -9.8), (6.5 * math.sin(r), 6.0 * math.cos(r), -13.8 - (k % 2) * 1.6),
                  1.8, 3, VIOLET_ROBE_DARK, squash=0.6)
    # The green light under the wrap: a glowing core, bandages in bands over it.
    m += glowing(tube([(0, 0, -10.6), (0, 0.2, -17.6)], [4.5, 4.1], 6, LICHGLOW_DARK))
    for z0, z1 in ((-10.8, -12.6), (-13.5, -15.3), (-16.0, -17.8)):
        m += tube([(0, 0, z0), (0, 0.2, z1)], [5.4, 5.25], 6, BANDAGE)
    m += tube([(-4.8, 0.8, -11.0), (3.4, 4.2, -14.0), (-3.2, 3.4, -16.8)], [0.9, 0.9, 0.9], 4, BANDAGE_DARK)
    m += fist(BANDAGE, 0.8)
    for dz in (-2.0, 0.2, 2.4):
        m += box((0, 0.8, FIST_Z + dz), (8.8, 7.8, 0.8), BANDAGE_DARK)
    m += box((0, 4.8, FIST_Z + 0.8), (6.6, 0.8, 5.4), BANDAGE_DARK)
    # Green light seeping through the knuckles and a loose bandage tail.
    for x in (-2.8, 0.0, 2.8):
        m += glowing(sphere((x, 5.4, FIST_Z + 2.6), (1.0, 0.6, 1.0), 4, 2, LICHGLOW))
    m += tube([(4.4, 2.4, -11.6), (6.6, 3.6, -15.4), (6.0, 4.0, -19.4)], [1.1, 1.0, 0.0], 4, BANDAGE, squash=0.4)
    m += glowing(sphere((5.8, 4.4, -12.6), (1.7, 1.0, 1.7), 4, 3, LICHGLOW))
    return m


def lich_skirt(frame):
    """A long tattered robe skirt: layers of ragged violet cloth hanging nearly
    to the floor, a dark under-skirt, green-lit rags at the hem and a thin
    glowing band round the waist."""
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 6.2, 5.2, VIOLET_ROBE_DARK, z0=HIP_Z - 4.0, z1=KNEE_Z + 2.0)
        shin = Mesh()
        # A rag wound round each shin and a green glint at the ankle.
        shin += column([(KNEE_Z - 2.0, 4.8, 4.6, x, 0.3), (KNEE_Z - 7.0, 4.4, 4.2, x, 0.3)], 6, BANDAGE_DARK)
        shin += glowing(sphere((x + 3.6, 2.6, ANKLE_Z + 4.4), (0.9, 0.9, 0.9), 4, 2, LICHGLOW))
        return thigh, shin, None
    hips = H.pelvis(VIOLET_ROBE_DARK, 1.2)
    hips += ragged_skirt(HIP_Z + 3.0, ANKLE_Z + 1.0, (12.8, 9.4), (16.0, 13.2), VIOLET_ROBE, n=12, depth=7.0, seed=2, rows=3)
    hips += ragged_skirt(HIP_Z + 1.0, ANKLE_Z - 1.0, (13.4, 9.8), (15.2, 14.6), VIOLET_ROBE_DARK, n=10, depth=6.0, seed=5,
                         cy=-1.6, rows=3)
    hips += glowing(ring_band(HIP_Z + 2.6, HIP_Z + 3.6, 13.0, 9.6, LICHGLOW_DARK))
    # Hanging strips in a lighter violet over the front, green rune ticks on them.
    for x, ln, seed in ((-5.4, 18, 1), (0.0, 22, 2), (5.6, 16, 3)):
        hips += strip(x, 10.6, HIP_Z - 1.0, HIP_Z - 1.0 - ln, 4.8, VIOLET_ROBE_LIGHT, points=2, thick=0.8, seed=seed)
        hips += glowing(box((x, 11.2, HIP_Z - 6.0 - seed * 1.5), (1.0, 0.7, 3.6), LICHGLOW))
    # Wisps at the hem: green flames licking up between the rags.
    for k in range(8):
        a = math.radians(-150 + k * 43)
        px, py = 15.0 * math.sin(a), 12.4 * math.cos(a) - 0.4
        hips += glowing(cone((px, py, ANKLE_Z + 0.5), (px + 0.3, py + 0.4, ANKLE_Z + 4.8 + (k % 3) * 1.4), 1.3, 3, LICHGLOW_DARK))
    return legs_piece(frame, per_leg, hips)


# =====================================================================
# The Grave Knight
# =====================================================================

def crack(points, width, color=HOLLOW):
    """A thin dark crack along 3D points."""
    return tube(points, [width] * len(points), 3, color, squash=0.6)


def grave_knight_helm():
    """A closed great helm of rusted black plate: a tall flat-topped drum with a
    dark eye slit lit cold violet, a cross of reinforcing bands, breathing
    holes and rust patches, and a long plume of black cloth streaming back."""
    sk = H.skull_radius
    rings = []
    for dz, kx, ky in ((-10.6, 1.34, 1.38), (-6.0, 1.34, 1.36), (1.5, 1.28, 1.30), (7.5, 1.22, 1.24), (10.4, 1.16, 1.18)):
        rx, ry = sk(hz(dz) if dz > -8 else hz(-7.4))
        rings.append(ring(0, -0.4, hz(dz), rx * kx + 0.6, ry * ky + 0.6, 10))
    rings.append(ring(0, -0.4, hz(11.7), rx * 1.0, ry * 1.0, 10))
    m = loft(rings, BLACKIRON, cap_bottom=False)
    # The front: the flat face of the helm, a vertical ridge and a horizontal band.
    front_y = lambda dz: sk(hz(dz) if dz > -8 else hz(-7.4))[1] * (1.36 if dz < 5 else 1.24) + 0.6 - 0.4
    m += box((0, front_y(0.0) + 0.5, hz(-0.6)), (3.6, 1.8, 21.0), BLACKIRON_LIGHT)
    m += box((0, front_y(1.5) + 0.4, hz(1.4)), (23.0, 1.8, 3.6), BLACKIRON_LIGHT)
    # The eye slit: black, with a cold light in it.
    for side in (-1, 1):
        s = (side * 5.8, front_y(1.5) + 1.2, hz(1.4))
        m += box(s, (8.0, 1.0, 1.8), HOLLOW)
        m += glowing(box((s[0] + side * 0.4, s[1] + 0.5, s[2]), (4.2, 0.5, 0.9), VIOLET_COLD))
    # The breaths: holes down the lower front on one side, rivets on the other.
    for k in range(4):
        m += box((5.6, front_y(-5.0) + 0.7, hz(-3.4 - k * 1.7)), (2.2, 0.8, 0.9), HOLLOW)
    for k in range(4):
        m += sphere((-5.6, front_y(-5.0) + 0.7, hz(-3.4 - k * 1.7)), (0.8, 0.8, 0.8), 4, 2, RIVETS)
    for k in range(7):
        a = -90 + k * 30
        m += sphere(at_skull(a, 10.2, 3.3), (0.9, 0.9, 0.9), 4, 2, RIVETS)
    # The brim ring of the dome and a collar plate round the neck.
    m += head_band(8.6, 9.6, 3.6, BLACKIRON_MID)
    m += head_band(-10.8, -9.2, 4.4, BLACKIRON_MID)
    # Rust and cracks.
    for k, (a, dz, w, h) in enumerate(((-52, 5.0, 5.0, 4.0), (38, -4.0, 4.4, 5.0), (140, 4.0, 6.0, 4.4), (-130, -3.0, 5.0, 5.0))):
        p = at_skull(a, dz, 3.3)
        m += box(p, (w, 1.0, h), RUSTY if k % 2 == 0 else RUSTY_DARK).rot("z", -a, about=p)
    m += crack([at_skull(-14, 10.0, 3.5), at_skull(-8, 6.2, 3.6), at_skull(-17, 3.4, 3.7), at_skull(-10, 0.4, 3.6)], 0.45)
    m += crack([at_skull(130, 9.0, 3.4), at_skull(122, 5.0, 3.5), at_skull(134, 1.0, 3.5)], 0.45)
    # The plume: a socket on the top and a long black plume with a ragged end.
    top = SKULL_TOP + 3.0
    m += box((0, -2.0, top - 0.4), (5.0, 5.0, 3.2), BLACKIRON_MID)
    path = [(0, -2.0, top), (0, -4.0, top + 9.0), (0, -9.0, top + 13.0), (0, -16.0, top + 11.5), (0, -22.0, top + 5.0),
            (0, -25.0, top - 4.0)]
    m += tube(path, [3.4, 5.2, 5.8, 5.0, 3.8, 0.8], 6, SHROUD, squash=0.6).jitter(0.35, 3)
    path2 = [(2.2, -3.0, top + 1.0), (4.0, -7.0, top + 9.0), (4.6, -13.0, top + 11.0), (4.0, -19.0, top + 6.0),
             (3.4, -22.0, top - 2.0)]
    m += tube(path2, [2.0, 3.0, 3.0, 2.6, 0.6], 5, SHROUD_LIGHT, squash=0.6).jitter(0.3, 5)
    for x, ln in ((-3.0, 12), (0.0, 16), (3.0, 11)):
        m += tatter(x, -22.0, top - 3.0, ln, 3.2, SHROUD, seed=int(x) + 2, thick=0.9)
    return m


def tower_plate(color, trim, cx, cy, cz, w, h, thick):
    """A pauldron-like plate."""
    return box((cx, cy, cz), (w, thick, h), color).rot("y", 0)


def grave_knight_plate():
    """Heavy rusted black plate: a layered cuirass with a bone-white cracked
    heraldic mark on the breast, a gorget, huge riveted pauldrons, tassets over
    the hips, a ragged black cloak down the back."""
    m = torso(BLACKIRON, pad=2.0)
    for k in range(3):
        z = HIP_Z + 3.6 + k * 3.4
        m += torso_band(z, z + 2.6, 2.6 - k * 0.2, BLACKIRON_MID if k % 2 else BLACKIRON)
    m += box(front(46.0, 1.4), (21.0, 3.0, 11.0), BLACKIRON_MID, top_scale=(0.92, 0.6))
    m += box(front(40.0, 1.2), (14.0, 2.4, 4.4), BLACKIRON, top_scale=(1.2, 1.0))
    # The heraldic mark: a shield-shaped inlay in bone with a violet chevron, a crack through it.
    y = front(45.0, 3.4)[1]
    shield = [(-5.4, 4.2), (5.4, 4.2), (5.8, -1.2), (0, -6.2), (-5.8, -1.2)]
    m += slab(shield, 0.9, OSSEOUS_SHADE, axis="y", center=(0, y, 45.0))
    m += slab([(-4.2, 3.0), (4.2, 3.0), (4.4, -0.6), (0, -4.6), (-4.4, -0.6)], 1.1, OSSEOUS, axis="y", inset=0.1,
              center=(0, y + 0.2, 45.0))
    m += slab([(-3.6, 0.6), (0, 3.6), (3.6, 0.6), (3.6, -1.0), (0, 1.6), (-3.6, -1.0)], 1.3, ROYAL, axis="y",
              center=(0, y + 0.3, 45.4))
    m += slab([(-0.6, 4.6), (0.9, 2.2), (-0.7, 0.2), (0.8, -2.4), (-0.4, -5.6), (-1.4, -2.4), (-0.2, 0.2), (-1.6, 2.4)],
              1.6, HOLLOW, axis="y", center=(0, y + 0.5, 45.0))
    # A studded belt with a rusted buckle.
    m += torso_band(HIP_Z + 0.4, HIP_Z + 3.4, 3.2, STRAP)
    m += box(front(HIP_Z + 1.9, 3.8), (5.0, 1.6, 4.4), RUSTY)
    m += glowing(box((0, front(HIP_Z + 1.9, 4.8)[1], HIP_Z + 1.9), (1.4, 0.5, 1.4), VIOLET_COLD))
    for side in (-1, 1):
        m += box(front(HIP_Z - 1.6, 2.8, side * 8.6), (7.6, 1.8, 8.4), BLACKIRON_MID).rot(
            "z", -side * 22, about=front(HIP_Z + 2.0, 2.8, side * 8.6))
    # Huge layered pauldrons: rusted and riveted, a spike each.
    for side in (-1, 1):
        m += pauldron(side, BLACKIRON, 1.9, BLACKIRON_MID, layers=3)
        x = side * (SHOULDER_X + 2.0)
        m += cone((x, 0.4, SHOULDER_Z + 7.0), (x + side * 1.5, 0.4, SHOULDER_Z + 17.0), 3.2, 5, RUSTY_LIGHT)
        for k in range(3):
            m += sphere((x + side * (3.0 + k * 3.4), 6.6 - k * 0.8, SHOULDER_Z + 3.2 - k * 3.4), (1.0, 1.0, 1.0), 4, 2, RIVETS)
        m += box((x + side * 4.0, 5.6, SHOULDER_Z + 2.0), (5.4, 1.2, 4.0), RUSTY).rot("z", -side * 20)
    # The gorget: stacked plates round the neck.
    m += column([(SHOULDER_Z + 1.5, 12.8, 9.0, 0, 0), (SHOULDER_Z + 3.4, 11.0, 7.6, 0, 0)], 8, BLACKIRON_MID)
    m += column([(SHOULDER_Z + 3.4, 10.4, 7.2, 0, 0), (SHOULDER_Z + 5.4, 7.4, 5.6, 0, 0)], 8, BLACKIRON)
    # The cloak: ragged black cloth down the back with a cold violet lining.
    m += cape(SHROUD, top=SHOULDER_Z + 0.5, bottom=7.0, spread=1.0, rows=6, cols=8, back=1.2, seed=8)
    m += box((0, -12.8, 36.0), (2.2, 1.0, 36.0), ROYAL_DARK)
    m += box((0, -12.9, 52.0), (14.0, 1.4, 2.4), BLACKIRON_MID)
    return m


def grave_knight_gauntlets():
    """Plated gauntlets with a big tower shield strapped to the forearm: a tall
    iron-rimmed slab of rusted black with a bone-white cracked mark and a boss.
    (The glove art is drawn on both arms, so both carry the shield.)"""
    m = arm_sleeve(BLACKIRON, (6.4, 5.8))
    m += sphere((0, 2.0, -10.0), (5.6, 4.4, 4.2), 6, 3, BLACKIRON_MID)
    m += cone((0, 5.2, -10.0), (0, 11.0, -9.4), 2.2, 5, RUSTY_LIGHT)
    m += forearm(BLACKIRON, (6.2, 5.6))
    for z in (-12.4, -15.0):
        m += cuff(z, 5.9, BLACKIRON_MID, 1.2, 0.4)
    m += fist(BLACKIRON_MID, 1.6)
    m += box((0, 4.8, FIST_Z + 0.6), (8.8, 2.2, 3.2), BLACKIRON)
    for x in (-3.3, -1.1, 1.1, 3.3):
        m += sphere((x, 5.6, FIST_Z + 0.6), (0.9, 0.9, 0.9), 4, 2, RIVETS)
    # The straps round the forearm, behind the shield.
    for z in (-6.4, -14.2):
        m += tube([(-7.6, 1.0, z), (-6.0, 5.6, z), (0, 7.0, z), (6.0, 5.6, z), (7.6, 1.0, z)], [0.9] * 5, 4, STRAP)
    # The tower shield: a tall slab, its top rounded, its foot straight, in front of the arm.
    sy = 7.4
    rim = [(-8.2, -23.6), (-8.4, -5.0), (-6.4, -2.4), (0, -1.4), (6.4, -2.4), (8.4, -5.0), (8.2, -23.6), (0, -25.0)]
    m += slab(rim, 2.6, RUSTY_DARK, axis="y", inset=0.0, center=(0, sy, 0))
    face = [(-6.8, -22.0), (-6.9, -5.8), (-5.2, -3.8), (0, -3.0), (5.2, -3.8), (6.9, -5.8), (6.8, -22.0), (0, -23.2)]
    m += slab(face, 2.2, BLACKIRON_MID, axis="y", inset=0.1, center=(0, sy + 0.9, 0))
    # The cracked heraldic mark, on the face.
    m += slab([(-3.8, -6.4), (3.8, -6.4), (4.0, -12.8), (0, -17.4), (-4.0, -12.8)], 0.8, OSSEOUS_SHADE, axis="y",
              center=(0, sy + 2.2, 0))
    m += slab([(-2.8, -7.4), (2.8, -7.4), (3.0, -12.4), (0, -16.0), (-3.0, -12.4)], 0.9, OSSEOUS, axis="y", center=(0, sy + 2.5, 0))
    m += slab([(-0.5, -5.8), (0.8, -9.2), (-0.7, -12.0), (0.7, -15.0), (-0.3, -18.4), (-1.3, -14.6), (-0.1, -12.0),
               (-1.4, -9.2)], 1.0, HOLLOW, axis="y", center=(0, sy + 2.7, 0))
    # A boss, rivets and rust.
    m += sphere((0, sy + 3.0, -20.6), (2.2, 1.4, 2.2), 5, 3, RIVETS)
    for x, z in ((-5.4, -5.6), (5.4, -5.6), (-5.4, -20.0), (5.4, -20.0)):
        m += sphere((x, sy + 2.2, z), (0.9, 0.9, 0.9), 4, 2, RIVETS)
    m += box((-4.2, sy + 2.2, -20.0), (3.2, 0.9, 3.0), RUSTY)
    m += cone((0, sy + 1.0, -2.6), (0, sy + 1.4, 1.2), 1.8, 4, RUSTY_LIGHT)
    return m


def grave_knight_greaves(frame):
    """Heavy rusted black greaves: tassets, thick thigh plates, riveted knee
    cops with a spike, shin plates and sabatons, black rags at the hip."""
    def per_leg(side):
        x = side * HIP_X
        thigh = thigh_tube(side, 7.6, 6.4, BLACKIRON) + thigh_tube(side, 8.0, 6.8, BLACKIRON_MID, z0=HIP_Z - 3.0,
                                                                    z1=HIP_Z - 9.0)
        thigh += thigh_tube(side, 6.8, 6.0, RUSTY_DARK, z0=KNEE_Z + 4.2, z1=KNEE_Z + 2.6)
        knee = sphere((x, 3.8, KNEE_Z + 0.5), (5.6, 3.8, 4.6), 6, 3, BLACKIRON_MID)
        knee += cone((x, 6.4, KNEE_Z + 0.5), (x, 11.6, KNEE_Z + 1.4), 2.2, 5, RUSTY_LIGHT)
        shin = shin_tube(side, 6.4, 5.2, BLACKIRON) + knee
        shin += box((x, 4.4, KNEE_Z - 5.0), (7.2, 2.4, 8.4), BLACKIRON_MID, top_scale=(0.8, 1.0))
        shin += box((x - side * 1.4, 5.5, KNEE_Z - 5.0), (2.6, 1.0, 7.0), RUSTY)
        for z in (KNEE_Z - 2.6, KNEE_Z - 8.0):
            shin += sphere((x, 5.9, z), (0.9, 0.9, 0.9), 4, 2, RIVETS)
        foot = boot_mesh(BLACKIRON, (10.0, 13.4, 7.0), toe=BLACKIRON_MID)
        foot += box((0, 0.6, 2.4), (9.8, 6.0, 1.6), BLACKIRON_MID)
        foot += cone((0, 8.4, -1.0), (0, 13.0, -0.4), 1.8, 4, RUSTY_LIGHT)
        return thigh, shin, foot
    hips = H.pelvis(BLACKIRON, 1.8)
    for side in (-1, 0, 1):
        hips += box((side * 8.4, 6.8 if side == 0 else 5.2, HIP_Z - 1.5), (8.4, 2.4, 9.8), BLACKIRON_MID).rot(
            "x", 8, about=(0, 4, HIP_Z + 2))
    hips += tatter(0, 8.8, HIP_Z - 2.0, 13.0, 6.0, SHROUD, seed=2, thick=1.0)
    hips += tatter(-8.0, -8.0, HIP_Z + 1.0, 14.0, 7.0, SHROUD, seed=1, thick=0.9)
    hips += tatter(8.0, -8.0, HIP_Z + 1.0, 12.0, 7.0, ROYAL_DARK, seed=3, thick=0.9)
    return legs_piece(frame, per_leg, hips)


# --- The sets (armor.py merges these) ---

GRAVE_BOSS_SETS = ["bone_king", "lich", "grave_knight"]

SETS = {
    "bone_king": {"helm": ("bone_king_crown", bone_king_crown), "chest": ("bone_king_mantle", bone_king_mantle),
                  "gloves": ("bone_king_gauntlets", bone_king_gauntlets), "pants": ("bone_king_greaves", bone_king_greaves)},
    "lich": {"helm": ("lich_crown", lich_crown), "chest": ("lich_robe", lich_robe),
             "gloves": ("lich_wraps", lich_wraps), "pants": ("lich_skirt", lich_skirt)},
    "grave_knight": {"helm": ("grave_knight_helm", grave_knight_helm), "chest": ("grave_knight_plate", grave_knight_plate),
                     "gloves": ("grave_knight_gauntlets", grave_knight_gauntlets),
                     "pants": ("grave_knight_greaves", grave_knight_greaves)},
}

DYES = {}
