"""The bodies of the goblins, orcs, trolls, demons and dragonkin (docs/design/races.md): each race has a torso,
an arm and legs of its own, in the humans' sizes and places (every armor piece and weapon still fits) but
with the race's build and features. Skin is drawn in the humans' skin colors and plain cloth in their cloth
color, so the game tints them from the race's look (art/style/races.tres); the fixed colors (leather,
bone, iron, moss, scales' pale bellies) are the same on every skin. The files go in art/human/<race>/
(body_<dir>, arm, legs_<dir>_<frame>), like the skeleton's.

  goblin     wiry and hunched in a patched rag vest, rope belt, long thin arms and big clawed feet
  orc        a broad barrel chest and thick arms, a leather harness with iron studs, knuckle spikes, fur boots
  troll      a huge belly and sagging chest, warts and moss, long heavy arms, bare knobbly feet with thick toes
  demon      a lean, ridged torso with dark belly plates, shoulder spikes, a spiked tail, hooves
  dragonkin  rows of scale plates, a pale belly, a ridge of fins down the back, a thick tail, claws

Each `body()`, `arm()` and `legs(frame)` takes no sex: the races have one build.
"""
import math

import human as H
from human import HIP_X, HIP_Z, KNEE_Z, ANKLE_Z, NECK_Z, SHOULDER_X, SHOULDER_Z
from mesh import Mesh, box, column, cone, sphere, tube

SKIN = H.SKIN
SKIN_DARK = H.SKIN_DARK
CLOTH = H.LINEN
CLOTH_DARK = H.LINEN_DARK
HIDE = "#5a3e28"
HIDE_DARK = "#3a281c"
IRON = "#6a6e68"
IRON_LIGHT = "#a4a89c"
BONE = "#e3d6b8"
BONE_DARK = "#b9ab8c"
MOSS = "#5f8c3a"
MOSS_DARK = "#3e6028"
FUR = "#3a2a24"
FUR_LIGHT = "#5a463a"
BELLY = "#e6d6a4"
BELLY_DARK = "#c0ad78"
CLAW = "#f2ead0"
HOOF = "#1e1418"
SPINE_RED = "#4a1010"
ROPE = H.ROPE


def torso_sections(kx=1.0, ky=1.0, belly=0.0, chest=0.0, lean=0.0):
    """H.TORSO's sections scaled across (kx) and front to back (ky); `belly` pushes the waist out, `chest` the
    chest, and `lean` tilts the top forward (a hunch)."""
    out = []
    for z, rx, ry, cx, cy in H.TORSO:
        t = (z - H.TORSO[0][0]) / (H.TORSO[-1][0] - H.TORSO[0][0])
        bulge = belly * max(0.0, 1.0 - abs(t - 0.2) * 3.5) + chest * max(0.0, 1.0 - abs(t - 0.6) * 3.5)
        out.append((z, rx * kx + bulge * 0.6, ry * ky + bulge, cx, cy + lean * t * t))
    return out


def torso(color, secs, n=8):
    return column(secs, n, color)


def neck(color=SKIN, thick=1.0):
    return column([(53, 3.6 * thick, 3.4 * thick, 0, 0), (NECK_Z + 2, 3.4 * thick, 3.2 * thick, 0, 0)], 6, color)


def belt(z, secs, color=ROPE, rise=2.4):
    sec = [s for s in secs if abs(s[0] - z) <= 5.5]
    rx = max(r[1] for r in sec) if sec else 11.6
    ry = max(r[2] for r in sec) if sec else 8.2
    return column([(z, rx + 0.3, ry + 0.3, 0, 0.1), (z + rise, rx + 0.4, ry + 0.4, 0, 0.2)], 8, color)


def tail(points, radii, color, spine=None, tip=None):
    """A tail: a tube along `points` (behind the hips, -y), with optional spines along it and a tip."""
    m = tube(points, radii, 6, color)
    if spine:
        for p, r in list(zip(points, radii))[1:-1]:
            m += cone((p[0], p[1], p[2] + r * 0.6), (p[0], p[1] - 0.6, p[2] + r * 0.6 + 4.0), 1.2, 3, spine)
    if tip:
        a, b = points[-1], points[-1]
        m += cone((a[0], a[1], a[2]), (a[0], a[1] - 5.0, a[2] - 4.0), radii[-1] + 0.8, 4, tip)
    return m


# =====================================================================
# Goblin
# =====================================================================

def goblin_body():
    secs = torso_sections(kx=0.82, ky=0.9, lean=1.6)
    m = torso(SKIN, secs)
    m += neck()
    # Ribs showing through at the sides.
    for z in (37.0, 40.0, 43.0):
        for side in (-1, 1):
            m += box((side * 10.2, 3.6, z), (1.2, 4.8, 0.9), SKIN_DARK)
    # A patched rag vest, open at the front, and a rope belt with a bag.
    m += column([(HIP_Z + 6, 10.4, 7.6, 0, 0.1), (HIP_Z + 14, 10.0, 7.2, 0, 0.2), (SHOULDER_Z - 2.5, 12.6, 7.8, 0, 0.2)],
                8, CLOTH_DARK)
    m += box((0, 7.6, 40.0), (4.0, 1.0, 14.0), SKIN)
    m += box((-5.5, 7.4, 36.0), (4.4, 1.0, 4.0), CLOTH)
    m += box((4.5, 7.2, 44.0), (4.6, 1.0, 4.4), HIDE)
    m += belt(31.0, secs)
    m += sphere((8.0, 6.5, 30.2), (2.6, 2.2, 3.0), 5, 3, HIDE)
    return m


def goblin_arm():
    m = tube([(0, 0, 1.0), (0, 0, -10.5)], [3.4, 2.8], 6, SKIN)
    m += tube([(0, 0, -10), (0, 0.2, -17.5)], [2.8, 2.4], 6, SKIN)
    m += H.fist(SKIN, grow=1.2)
    for dx in (-2.6, 0.0, 2.6):
        m += cone((dx, 4.6, H.FIST_Z - 2.0), (dx, 7.4, H.FIST_Z - 3.6), 1.0, 3, CLAW)
    m += column([(-3.0, 3.4, 3.0), (-5.0, 3.5, 3.1)], 6, CLOTH_DARK)
    return m


def goblin_legs(frame):
    def per_leg(side):
        thigh = H.thigh_tube(side, 3.8, 3.0, SKIN, n=5)
        shin = H.shin_tube(side, 3.0, 2.5, SKIN, n=5)
        shin += sphere((side * HIP_X, 0.5, KNEE_Z + 0.4), 3.2, 6, 4, SKIN_DARK)
        foot = H.boot_mesh(SKIN, size=(8.6, 13.6, 4.2), toe=SKIN_DARK)
        for dx in (-2.6, 0.0, 2.6):
            foot += cone((dx, 8.4, -1.2), (dx, 13.6, -0.8), 1.4, 3, CLAW)
        return thigh, shin, foot
    hips = H.pelvis(CLOTH_DARK, 0.4)
    hips += column([(HIP_Z + 2, 11.0, 7.4, 0, 0.1), (HIP_Z - 9, 11.4, 7.8, 0, 0.3)], 8, CLOTH)
    for dx in (-5.0, 0.0, 5.0):
        hips += cone((dx, 7.6, HIP_Z - 8), (dx + 0.4, 8.4, HIP_Z - 14.0), 2.2, 3, CLOTH_DARK)
    return H.legs_piece(frame, per_leg, hips)


# =====================================================================
# Orc
# =====================================================================

def orc_body():
    secs = torso_sections(kx=1.07, ky=1.08, belly=0.8, chest=1.6)
    m = torso(SKIN, secs)
    m += neck(thick=1.25)
    # Chest muscle, and a deep line between.
    for side in (-1, 1):
        m += sphere((side * 6.2, 6.4, 45.5), (5.6, 3.8, 4.4), 6, 4, SKIN)
        m += sphere((side * 6.4, 6.2, 40.0), (5.0, 3.2, 3.2), 6, 4, SKIN_DARK)
    # A leather harness: two straps crossing the chest with iron studs, and a heavy belt with a plate.
    for side in (-1, 1):
        m += tube([(side * 9.0, 5.0, 51.6), (side * 3.0, 8.0, 44.0), (-side * 6.0, 7.2, 35.0)], [1.7, 1.7, 1.7], 4, HIDE)
    for p in ((6.5, 7.4, 48.0), (3.2, 8.2, 44.0), (-3.2, 8.4, 41.0), (-6.4, 7.6, 37.0)):
        m += sphere(p, 1.1, 4, 3, IRON_LIGHT)
    m += belt(31.0, secs, HIDE_DARK, 3.2)
    m += box((0, 9.2, 32.4), (6.0, 1.4, 5.0), IRON)
    m += sphere((0, 10.0, 32.4), 1.6, 5, 3, IRON_LIGHT)
    return m


def orc_arm():
    m = tube([(0, 0, 1.5), (0, 0, -10.5)], [6.6, 5.4], 6, SKIN)
    m += sphere((0, 0.4, -2.0), (6.8, 5.8, 5.0), 6, 4, SKIN)
    m += tube([(0, 0, -10), (0, 0.2, -17.5)], [5.0, 4.4], 6, SKIN)
    m += column([(-12.0, 5.2, 5.0, 0, 0.1), (-15.0, 5.3, 5.1, 0, 0.1)], 6, HIDE)
    m += sphere((0, 5.2, -13.5), 1.1, 4, 3, IRON_LIGHT)
    m += H.fist(SKIN, grow=1.0)
    for dx in (-2.4, 0.0, 2.4):
        m += cone((dx, 4.2, H.FIST_Z + 2.8), (dx, 5.8, H.FIST_Z + 4.0), 1.0, 3, IRON_LIGHT)
    return m


def orc_legs(frame):
    def per_leg(side):
        thigh = H.thigh_tube(side, 7.0, 5.6, SKIN)
        shin = H.shin_tube(side, 5.6, 4.4, SKIN)
        foot = H.boot_mesh(HIDE, size=(9.4, 11.6, 6.4), toe=HIDE_DARK)
        foot += column([(2.8, 5.6, 5.2, 0, 0), (7.2, 6.0, 5.6, 0, 0)], 8, FUR_LIGHT)
        foot += cone((0, 8.8, -1.0), (0, 13.4, -0.4), 2.0, 4, IRON_LIGHT)
        return thigh, shin, foot
    hips = H.pelvis(HIDE_DARK, 0.5)
    hips += column([(HIP_Z + 3, 11.8, 8.0, 0, 0.1), (HIP_Z - 10, 12.0, 8.2, 0, 0.3)], 8, CLOTH)
    hips += box((0, 9.0, HIP_Z - 6), (7.0, 1.4, 12.0), CLOTH_DARK)
    for side in (-1, 1):
        hips += sphere((side * 9.0, 4.0, HIP_Z + 2.0), 1.3, 4, 3, IRON_LIGHT)
    return H.legs_piece(frame, per_leg, hips)


# =====================================================================
# Troll
# =====================================================================

def troll_body():
    secs = torso_sections(kx=1.12, ky=1.2, belly=2.6, chest=0.4, lean=2.4)
    m = torso(SKIN, secs)
    m += neck(thick=1.4)
    # A great belly with a dark navel, sagging chest, warts, moss and shaggy hair down the back.
    m += sphere((0, 8.4, 36.0), (9.8, 5.6, 6.6), 6, 4, SKIN)
    m += sphere((0, 12.6, 36.4), (1.0, 0.8, 1.2), 4, 3, SKIN_DARK)
    for side in (-1, 1):
        m += sphere((side * 6.8, 6.8, 43.0), (5.6, 4.4, 4.8), 6, 4, SKIN)
        m += sphere((side * 13.6, 0.6, 50.0), (5.8, 5.4, 4.4), 6, 4, MOSS)
        m += sphere((side * 12.0, 1.6, 52.0), (3.6, 3.0, 2.4), 5, 3, MOSS_DARK)
    for p in ((-8, 7.4, 46), (5, 8.2, 48), (9, 6.6, 38), (-10, 6.0, 38), (2, -8.6, 44), (-6, -8.2, 40)):
        m += sphere(p, 1.2, 4, 3, SKIN_DARK)
    for k in range(9):
        z = 36.0 + k * 2.2
        m += cone((((k % 3) - 1) * 4.0, -9.0, z), ((((k % 3) - 1) * 4.0) * 1.2, -13.0, z - 3.0), 1.5, 3, FUR)
    m += belt(30.0, secs, ROPE, 3.0)
    m += column([(HIP_Z + 4, 12.2, 8.4, 0, 1.0), (HIP_Z - 3, 12.4, 8.6, 0, 1.2)], 8, FUR_LIGHT)
    return m


def troll_arm():
    m = tube([(0, 0, 1.5), (0, 0, -10.5)], [7.0, 6.0], 6, SKIN)
    m += tube([(0, 0, -10), (0, 0.2, -17.5)], [5.6, 5.0], 6, SKIN)
    m += sphere((0, 0.3, 0.6), 6.6, 6, 4, MOSS)
    m += sphere((0.6, 4.0, -8.0), 1.2, 4, 3, SKIN_DARK)
    m += H.fist(SKIN, grow=2.4)
    for dx in (-2.8, 0.0, 2.8):
        m += cone((dx, 5.0, H.FIST_Z + 3.6), (dx, 7.0, H.FIST_Z + 4.4), 1.4, 3, BONE_DARK)
    return m


def troll_legs(frame):
    def per_leg(side):
        thigh = H.thigh_tube(side, 7.6, 6.2, SKIN)
        shin = H.shin_tube(side, 6.2, 5.0, SKIN)
        shin += sphere((side * HIP_X, 0.7, KNEE_Z + 0.4), 5.2, 6, 4, SKIN_DARK)
        foot = H.boot_mesh(SKIN, size=(11.0, 12.6, 5.0), toe=SKIN_DARK)
        for dx in (-3.6, -1.2, 1.2, 3.6):
            foot += sphere((dx, 8.4, -1.4), (1.9, 2.4, 1.6), 4, 3, SKIN)
            foot += cone((dx, 9.4, -1.0), (dx, 11.6, -1.0), 1.3, 3, BONE_DARK)
        return thigh, shin, foot
    hips = H.pelvis(FUR, 0.8)
    hips += column([(HIP_Z + 4, 12.4, 8.6, 0, 0.6), (HIP_Z - 9, 12.8, 9.0, 0, 0.8)], 8, FUR_LIGHT)
    for dx in (-6.0, -2.0, 2.0, 6.0):
        hips += cone((dx, 8.6, HIP_Z - 8), (dx, 9.4, HIP_Z - 14.0), 2.0, 3, FUR)
    return H.legs_piece(frame, per_leg, hips)


# =====================================================================
# Demon
# =====================================================================

def demon_body():
    secs = torso_sections(kx=0.96, ky=0.98, belly=-0.6, chest=0.8)
    m = torso(SKIN, secs)
    m += neck()
    # Chest and belly plates, darker, and a ridged spine; spikes at the shoulders and elbows.
    for k, z in enumerate((34.0, 37.0, 40.0)):
        m += box((0, 8.2, z), (9.0 - k * 0.6, 1.4, 2.4), SKIN_DARK)
    for side in (-1, 1):
        m += sphere((side * 6.0, 6.4, 45.5), (5.0, 3.4, 3.8), 6, 4, SKIN)
        m += cone((side * 15.0, 0.6, 52.0), (side * 19.0, 0.6, 59.0), 2.4, 4, BONE)
    for k in range(7):
        z = 33.0 + k * 3.0
        m += cone((0, -7.8, z), (0, -12.2, z + 2.4), 1.4, 3, SPINE_RED)
    m += belt(31.0, secs, HIDE_DARK, 2.6)
    m += box((0, 9.0, 32.2), (4.4, 1.4, 4.0), IRON)
    # The tail: from the base of the spine, down and out behind, with a spade at the end.
    m += tail([(0, -6.0, HIP_Z + 3), (0, -12.0, HIP_Z - 1), (0, -19.0, HIP_Z - 6), (0, -26.0, HIP_Z - 8),
               (0, -32.0, HIP_Z - 5)], [2.6, 2.2, 1.8, 1.4, 1.0], SKIN)
    m += cone((0, -32.0, HIP_Z - 5), (0, -39.0, HIP_Z - 1), 3.0, 4, SPINE_RED)
    return m


def demon_arm():
    m = tube([(0, 0, 1.5), (0, 0, -10.5)], [4.4, 3.8], 6, SKIN)
    m += tube([(0, 0, -10), (0, 0.2, -17.5)], [3.8, 3.2], 6, SKIN)
    m += cone((3.4, 0.6, -8.0), (6.2, 0.8, -4.0), 1.6, 3, BONE)
    m += H.fist(SKIN, grow=0.4)
    for dx in (-2.4, 0.0, 2.4):
        m += cone((dx, 4.2, H.FIST_Z - 2.0), (dx, 7.6, H.FIST_Z - 3.2), 1.0, 3, HOOF)
    return m


def demon_legs(frame):
    def per_leg(side):
        thigh = H.thigh_tube(side, 5.0, 4.0, FUR)
        shin = H.shin_tube(side, 3.8, 3.0, SKIN)
        shin += sphere((side * HIP_X, 0.4, KNEE_Z + 0.4), 3.6, 6, 4, SKIN_DARK)
        # A cloven hoof.
        foot = H.boot_mesh(HOOF, size=(7.4, 9.4, 5.6), toe=HOOF)
        foot += box((0, 6.6, -1.8), (1.0, 3.2, 3.6), SKIN_DARK)
        return thigh, shin, foot
    hips = H.pelvis(FUR, 0.4)
    hips += column([(HIP_Z + 3, 11.4, 7.8, 0, 0.1), (HIP_Z - 8, 11.6, 8.0, 0, 0.3)], 8, CLOTH_DARK)
    return H.legs_piece(frame, per_leg, hips)


# =====================================================================
# Dragonkin
# =====================================================================

def _scales(secs, z0, z1, rows, color, color_b):
    """Rows of overlapping scale plates around the torso, front and back."""
    m = Mesh()
    for r in range(rows):
        z = z0 + (z1 - z0) * r / max(1, rows - 1)
        sec = min(secs, key=lambda s: abs(s[0] - z))
        rx, ry = sec[1], sec[2]
        for k in range(-3, 4):
            a = math.radians(k * 24 + (12 if r % 2 else 0))
            if abs(math.cos(a)) < 0.15:
                continue
            for face in (1, -1):
                px, py = rx * math.sin(a), face * ry * abs(math.cos(a)) * 1.02
                if face < 0 and r % 2:
                    continue
                m += box((px, py, z), (3.6, 1.0, 3.0), color if (k + r) % 2 else color_b, top_scale=(1.0, 0.6))
    return m


def dragonkin_body():
    secs = torso_sections(kx=1.03, ky=1.05, belly=0.4, chest=1.0)
    m = torso(SKIN, secs)
    m += neck(thick=1.1)
    # A pale belly of broad plates down the front, scales over the shoulders and back, a ridge of fins.
    for k in range(7):
        z = 33.0 + k * 2.6
        sec = min(secs, key=lambda s: abs(s[0] - z))
        m += box((0, sec[2] + 0.6, z), (8.4 - abs(k - 3) * 0.5, 1.2, 2.2), BELLY if k % 2 else BELLY_DARK)
    m += _scales(secs, 36.0, 52.0, 6, SKIN_DARK, SKIN)
    for k in range(8):
        z = 32.0 + k * 3.0
        m += cone((0, -8.0, z), (0, -12.4, z + 3.0), 1.7, 3, SKIN_DARK)
    for side in (-1, 1):
        m += cone((side * 14.0, 0.0, 53.0), (side * 17.0, 0.0, 58.5), 2.2, 4, SKIN_DARK)
    m += belt(31.0, secs, HIDE_DARK, 2.4)
    # A thick tail with a ridge and a finned tip.
    m += tail([(0, -6.0, HIP_Z + 3), (0, -13.0, HIP_Z), (0, -21.0, HIP_Z - 5), (0, -29.0, HIP_Z - 8), (0, -36.0, HIP_Z - 8)],
              [4.4, 3.8, 3.0, 2.2, 1.4], SKIN, spine=SKIN_DARK)
    m += cone((0, -36.0, HIP_Z - 8), (0, -43.0, HIP_Z - 7), 2.6, 4, SKIN_DARK)
    return m


def dragonkin_arm():
    m = tube([(0, 0, 1.5), (0, 0, -10.5)], [5.2, 4.4], 6, SKIN)
    m += tube([(0, 0, -10), (0, 0.2, -17.5)], [4.4, 3.8], 6, SKIN)
    for k in range(4):
        z = 0.0 - k * 3.4
        m += box((0, 4.2 - k * 0.2, z), (5.2, 1.0, 2.8), SKIN_DARK, top_scale=(1.0, 0.6))
    m += cone((0, -4.0, -10.0), (0, -6.4, -15.0), 1.8, 3, SKIN_DARK)
    m += H.fist(SKIN, grow=0.6)
    for dx in (-2.6, 0.0, 2.6):
        m += cone((dx, 4.4, H.FIST_Z - 1.0), (dx, 8.0, H.FIST_Z - 2.4), 1.2, 3, CLAW)
    return m


def dragonkin_legs(frame):
    def per_leg(side):
        thigh = H.thigh_tube(side, 6.0, 4.8, SKIN)
        shin = H.shin_tube(side, 4.6, 3.6, SKIN)
        shin += sphere((side * HIP_X, 0.6, KNEE_Z + 0.4), 4.0, 6, 4, SKIN_DARK)
        shin += box((side * HIP_X, 4.0, KNEE_Z - 4.0), (4.6, 1.0, 6.0), SKIN_DARK, top_scale=(0.8, 0.6))
        foot = H.boot_mesh(SKIN, size=(8.6, 11.0, 4.6), toe=SKIN_DARK)
        for dx in (-2.8, 0.0, 2.8):
            foot += cone((dx, 7.8, -1.2), (dx, 13.0, -0.6), 1.5, 3, CLAW)
        return thigh, shin, foot
    hips = H.pelvis(SKIN_DARK, 0.4)
    hips += column([(HIP_Z + 3, 11.4, 7.8, 0, 0.1), (HIP_Z - 7, 11.6, 8.0, 0, 0.3)], 8, CLOTH_DARK)
    return H.legs_piece(frame, per_leg, hips)


BODIES = {
    "goblin": (goblin_body, goblin_arm, goblin_legs),
    "orc": (orc_body, orc_arm, orc_legs),
    "troll": (troll_body, troll_arm, troll_legs),
    "demon": (demon_body, demon_arm, demon_legs),
    "dragonkin": (dragonkin_body, dragonkin_arm, dragonkin_legs),
}
