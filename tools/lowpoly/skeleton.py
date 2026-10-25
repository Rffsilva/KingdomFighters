"""The skeleton's body, as low-poly models (docs/design/races.md): a skull
with dark sockets and a row of teeth, a spine and a ribcage with a dark
hollow behind the ribs, thin arm and leg bones with knobbed joints, and a
bare hip bone under a tattered cloth. The parts are the human ones' size and
place (armor fits both): bone is drawn in the humans' skin colors and the rags
in their cloth color, so the game tints them from the race's look
(art/style/races.tres), and the files go in art/human/skeleton/.

Also the pile of bones a skeleton leaves when it is defeated (`pile_mesh`),
which rises again after 5 seconds unless it is hit.
"""
import math

import human as H
from human import (ANKLE_Z, HEAD_Z, HIP_X, HIP_Z, KNEE_Z, NECK_Z, SHOULDER_X, SHOULDER_Z, hz, on_skull, skull)
from mesh import Mesh, box, column, cone, sphere, tube

BONE = H.SKIN            # tinted: the race's bone color
BONE_DARK = H.SKIN_DARK  # tinted too, a shade darker
RAGS = H.LINEN           # tinted with the race's clothes color
RAGS_DARK = H.LINEN_DARK
HOLLOW = "#241e22"       # the dark inside the ribs and the sockets (fixed)
TEETH = "#f1ead8"       # fixed: teeth stay the bright white
GLOW = "#8fd8f2"         # the cold light in the eye sockets (fixed)
ROPE = H.ROPE


def _out(piece, angle, push):
    a = math.radians(angle)
    return piece.move(push * math.sin(a), push * math.cos(a), 0)


# --- Head ---

JAW = 0.7  # how much narrower the skull's jaw is than a human's


def _pt(angle, dz, out=0.0):
    """A point on the skull's surface (the narrowed jaw included) at `angle`
    degrees from the front and `dz` (unscaled) above the head's middle."""
    z = hz(dz)
    rx, ry = H.skull_radius(z)
    k = JAW if z < HEAD_Z - 3 * H.HS else 1.0
    a = math.radians(angle)
    return ((rx * k + out) * math.sin(a), (ry * k + out) * math.cos(a), z)


def _sockets():
    """Two deep eye sockets with a cold light in them, and a nose hole."""
    m = Mesh()
    for side in (-1, 1):
        ang = side * 25
        hole = box((0, 0, 0), (4.6, 1.0, 4.6), HOLLOW).rot("z", -ang).move(*_pt(ang, 0.4, -0.1))
        m += hole
        spark = box((0, 0, 0), (1.8, 0.4, 1.8), GLOW, glow=True).rot("z", -ang).move(*_pt(ang, 0.4, 0.5))
        m += spark
    nose = Mesh.of([((-1.6, 0, -1.7), (1.6, 0, -1.7), (0, 0, 1.9))], HOLLOW)
    p = _pt(0, -3.4, 0.5)
    m += nose.move(*p)
    return m


def _teeth():
    """A row of teeth across the upper jaw, a gap and the lower jaw's."""
    m = Mesh()
    for k in range(-3, 4):
        ang = k * 13
        m += box((0, 0, 0), (1.7, 1.3, 2.4), TEETH).rot("z", -ang).move(*_pt(ang, -6.6, 0.4))
    for k in range(-3, 4):
        ang = k * 14
        m += box((0, 0, 0), (1.6, 1.2, 2.0), TEETH).rot("z", -ang).move(*_pt(ang, -9.0, 0.3))
    m += box((0, 0, 0), (8.4, 0.8, 1.0), HOLLOW).move(*_pt(0, -7.8, 0.35))
    return m


def _cheeks():
    """Cheekbones, and a crack across the crown."""
    m = Mesh()
    for side in (-1, 1):
        ang = side * 52
        m += box((0, 0, 0), (2.6, 2.2, 2.0), BONE_DARK).rot("z", -ang).move(*_pt(ang, -3.4, 0.5))
    m += box((0, 0, 0), (0.7, 0.4, 4.4), HOLLOW).rot("y", 18).move(*_pt(14, 8.4, 0.05))
    return m


def head_mesh():
    """The skull: bone, with a narrower jaw."""
    return skull(color=BONE, jaw=JAW) + _sockets() + _teeth() + _cheeks()


def hair_mesh():
    """Skeletons have no hair: a bare skull (an empty mesh is not drawn)."""
    return None


# --- Body ---

def _rib(z, rx, ry, front_ang=152, n=9, r=1.15):
    """One pair of ribs at height z: a band around from the spine to the
    breastbone, wider than it is deep, leaving a gap at the back."""
    pts = []
    for k in range(n + 1):
        a = math.radians(-front_ang + 2 * front_ang * k / n)
        pts.append((rx * math.sin(a), ry * math.cos(a), z - 1.2 * (1 - abs(math.cos(a)))))
    return tube(pts, [r] * len(pts), 4, BONE)


def _spine(z0, z1):
    m = Mesh()
    z = z0
    while z < z1:
        m += box((0, -4.2, z + 1.1), (3.4, 3.0, 2.0), BONE_DARK)
        z += 2.7
    return m


def base_body():
    """Spine, ribs, breastbone and collar bones, with a ragged cloth at the
    waist. The torso's own size and place (human.TORSO)."""
    m = Mesh()
    # The dark hollow behind the ribs (so the gaps between them read).
    m += column([(35.5, 8.4, 5.6, 0, 0), (43, 10.8, 6.8, 0, 0.4), (SHOULDER_Z, 11.4, 6.6, 0, 0.2),
                 (53, 7.0, 4.6, 0, 0)], 8, HOLLOW)
    m += _spine(HIP_Z + 2, NECK_Z + 2)
    # The ribs, longer toward the middle, short at the top and bottom.
    for z, k in ((36.5, 0.78), (39.5, 0.92), (42.5, 1.0), (45.5, 1.0), (48.5, 0.9)):
        sec = H.torso_section(z)
        rx, ry = sec[0] / H.BODY_BULK * k, sec[1] / H.BODY_BULK * k
        m += _rib(z, rx + 0.2, ry + 0.2)
    # The breastbone down the front and the collar bones out to the shoulders.
    m += box((0, 7.2, 42.5), (2.4, 1.6, 12.0), BONE_DARK)
    for side in (-1, 1):
        m += tube([(side * 1.5, 6.4, 52.2), (side * 8.0, 4.8, 52.6), (side * (SHOULDER_X - 1.5), 1.0, 51.4)],
                  [1.2, 1.2, 1.4], 4, BONE)
        m += sphere((side * (SHOULDER_X - 1.0), 0.8, 50.8), 2.2, 6, 4, BONE_DARK)
    # A ragged cloth sash at the waist, with a rope.
    m += column([(30.5, 11.9, 8.4, 0, 0.1), (34.6, 12.0, 8.5, 0, 0.2)], 8, RAGS_DARK)
    m += column([(31.2, 12.2, 8.7, 0, 0.1), (32.4, 12.3, 8.8, 0, 0.1)], 8, ROPE)
    # The neck: three bones.
    for z in (53.4, 55.4, 57.0):
        m += box((0, -0.4, z), (3.0, 2.8, 1.8), BONE_DARK)
    return m


# --- Arm ---

def base_arm():
    """Upper arm, forearm (two bones) and a bony fist, hanging from the shoulder."""
    m = tube([(0, 0, 1.0), (0, 0, -10.5)], [2.0, 1.7], 5, BONE)
    m += sphere((0, 0, 0.6), 2.9, 6, 4, BONE_DARK)
    m += sphere((0, 0.2, -10.6), 2.5, 6, 4, BONE_DARK)
    m += tube([(-0.9, 0, -10.5), (-0.9, 0.1, -17.2)], [1.5, 1.2], 4, BONE)
    m += tube([(0.9, 0.1, -10.5), (0.9, 0.2, -17.4)], [1.3, 1.1], 4, BONE)
    # A rag wound round the upper arm.
    m += column([(-3.2, 2.9, 2.9), (-5.4, 3.0, 3.0)], 6, RAGS_DARK)
    m += H.fist(BONE, grow=-1.2)
    # Knuckles.
    m += box((0, 3.4, H.FIST_Z + 1.4), (5.4, 1.2, 1.4), BONE_DARK)
    return m


# --- Legs ---

def _pelvis():
    m = Mesh()
    for side in (-1, 1):
        m += box((side * 6.2, -0.4, HIP_Z + 2.4), (6.4, 5.0, 6.4), BONE, top_scale=(1.2, 1.0))
    m += box((0, -2.4, HIP_Z + 1.0), (6.2, 3.0, 5.0), BONE_DARK)
    # A tattered loincloth hanging over the front.
    m += column([(HIP_Z + 5, 11.2, 7.6), (HIP_Z - 3.5, 10.8, 7.2)], 8, RAGS)
    for side in (-1, 1):
        m += cone((side * 5.0, 6.8, HIP_Z - 2.5), (side * 5.5, 7.4, HIP_Z - 8.5), 2.3, 3, RAGS_DARK)
    return m


def _per_leg(side):
    x = side * HIP_X
    thigh = H.thigh_tube(side, 2.5, 2.0, BONE, n=5)
    # A knee: a knob where the thigh meets the shin; it turns with the shin.
    shin = H.shin_tube(side, 2.0, 1.6, BONE, n=5)
    shin += sphere((x, 0.3, KNEE_Z + 0.4), 2.7, 6, 4, BONE_DARK)
    shin += tube([(x + 0.9, 0.5, KNEE_Z - 1), (x + 0.9, 0.2, ANKLE_Z + 0.5)], [1.0, 0.9], 4, BONE_DARK)
    foot = H.boot_mesh(BONE, size=(5.8, 9.6, 3.4), toe=BONE_DARK)
    foot += sphere((0, 0, 0.6), 2.2, 6, 4, BONE_DARK)
    return thigh, shin, foot


def base_legs(frame):
    return H.legs_piece(frame, _per_leg, hips=_pelvis())


# --- The pile of bones a defeated skeleton leaves ---

def _bone_at(a, b, r=1.1):
    return tube([a, b], [r, r], 4, BONE) + sphere(a, r * 1.7, 5, 3, BONE_DARK) + sphere(b, r * 1.7, 5, 3, BONE_DARK)


def pile_mesh():
    """A heap of bones lying on the ground around the origin: a skull, a
    ribcage fallen on its side and some long bones across it."""
    m = Mesh()
    # The ribs, flat on the ground.
    for k, y in enumerate((-2.0, 0.5, 3.0)):
        pts = [(-8.0 + 1.0 * k, y + (j - 3) * 0.2, 1.6 + 2.6 * math.sin(math.pi * j / 6)) for j in range(7)]
        pts = [(-7.0 + 14.0 * j / 6 + k * 0.6, y - 1.8 * math.sin(math.pi * j / 6), 1.3 + 3.0 * math.sin(math.pi * j / 6))
               for j in range(7)]
        m += tube(pts, [1.0] * 7, 4, BONE)
    m += box((0, -3.4, 1.2), (14.0, 1.6, 1.6), BONE_DARK)
    # Long bones.
    m += _bone_at((-11.0, 6.0, 1.4), (-1.0, 5.0, 2.6), 1.15)
    m += _bone_at((3.0, -6.0, 1.3), (12.0, -3.5, 1.6), 1.1)
    m += _bone_at((5.0, 5.0, 1.6), (13.0, 6.5, 1.5), 1.0)
    m += _bone_at((-3.0, -7.0, 1.2), (-12.0, -5.0, 1.3), 1.0)
    # The skull, tipped back so it looks up from the heap.
    m += head_mesh().move(0, 0, -HEAD_Z).scale(0.45).rot("x", 55).move(-7.0, 6.5, 3.4)
    return m
