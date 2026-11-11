"""The base human, as low-poly models: legs (standing and a 4-frame walk),
body, head (with hair, and bald for helms that cover it) and the arm.

Every armor piece is built around these shapes (see armor.py), with the base
part as a holdout so it hides what is behind the body. Heights are in screen
pixels from the floor (see mesh.py); the rig (art/human/rig.tres) matches
them: hip_height = HIP_Z, neck_height = NECK_Z, shoulder_height = SHOULDER_Z,
shoulder_half_width = SHOULDER_X, arm_length = ARM_LENGTH.
"""
import math

from mesh import Mesh, box, column, cone, loft, ring, sphere, tube

# --- Proportions (the reference: about 4 heads tall, sturdy, big hands) ---
HIP_Z = 26          # hip joints; the body's anchor
HIP_X = 6.2         # hip joints left and right of the middle
KNEE_Z = 14.0
ANKLE_Z = 4.2
NECK_Z = 55         # the head's anchor
SHOULDER_Z = 50
SHOULDER_X = 15.5
BODY_BULK = 1.5    # how much wider and deeper the body is drawn than modeled (gen_lowpoly_art.BULK)
HS = 1.3           # the head's size (1 = a quarter of the height)
HEAD_Z = NECK_Z + 11 * HS  # the middle of the skull
ARM_LENGTH = 24     # shoulder to the end of the fist
FIST_Z = -20.5      # the fist's center, down the arm from the shoulder

# Canvases, in screen pixels: (width, height, drop), where `drop` is how far
# the canvas reaches below its anchor (legs: the floor, body: the hips,
# head: the neck, arm: none, its shoulder is at the top).
LEGS = (70, 44, 6)
BODY = (116, 84, 26)
HEAD = (84, 72, 8)
HAIR_CANVAS = (100, 100, 34)
ARM = (32, 30, 0)

# Directions drawn; W, SW and NW mirror E, SE and NE.
DIRS = ["S", "SE", "E", "NE", "N"]
WALK_FRAMES = 4

# --- Palette (the reference: tan skin, black hair, dark steel, deep red) ---
SKIN = "#d9a77c"
SKIN_DARK = "#b98460"
HAIR = "#36323a"
EYE = "#1c1618"
LASH = "#1a1517"
EYE_WHITE = "#efe6da"
LIP = "#a8665a"
LINEN = "#cbbd9c"
LINEN_DARK = "#a3946f"
HOSE = "#4f4547"
BOOT = "#3a2c26"
ROPE = "#a88554"
FRECKLE = "#a87c5c"

# Skin is drawn on a layer of its own in these greys and tinted in the game
# with the character's skin color (the rig's skin_tones over skin_key: SKIN's
# grey, 235, is 0.9216 of white).
SKIN_KEYS = {SKIN: "#ebebeb", SKIN_DARK: "#c8c8c8", FRECKLE: "#b0b0b0"}
# Hair (and brows, beards) the same way, tinted with the hair color (the
# rig's hair_tones over the same key); the plain shirt with the clothes
# color, the eyes with the eye color and painted markings with theirs.
HAIR_KEYS = {HAIR: "#ebebeb"}
CLOTH_KEYS = {LINEN: "#ebebeb", LINEN_DARK: "#bdbdbd"}
EYE_KEYS = {EYE: "#ebebeb"}
MARK = "#3f6fae"
MARK_KEYS = {MARK: "#ebebeb"}
# Jewelry's metal, tinted with the jewelry color (its stones keep their own).
METAL = "#d8b24c"
METAL_KEYS = {METAL: "#ebebeb"}
TINTS = [("_skin", SKIN_KEYS), ("_cloth", CLOTH_KEYS), ("_hair", HAIR_KEYS), ("_eyes", EYE_KEYS),
         ("_mark", MARK_KEYS), ("_metal", METAL_KEYS)]


# --- Legs ---

def leg_pose(frame, i):
    """(swing, knee bend) in degrees for leg i (0 = the fighter's right) in a
    legs frame: 0 standing, 1 to 4 the walk cycle (a stride, a passing step
    with the trailing leg lifted, the other stride, the other passing step)."""
    if frame == 0:
        return 0.0, 0.0
    stride = [1, 0, -1, 0][frame - 1]
    s = stride if i == 0 else -stride
    swing = 24.0 * s
    bend = 0.0
    lifted = {2: 1, 4: 0}.get(frame)
    if lifted == i:
        swing, bend = 8.0, 42.0
    elif s < 0:
        bend = 12.0
    return swing, bend


def leg(side, swing=0.0, bend=0.0, thigh_r=(6.0, 4.6), shin_r=(4.5, 3.4), color=HOSE):
    """One leg from its hip joint down to the ankle; `side` -1 is the
    fighter's right (screen left when facing the camera)."""
    x = side * HIP_X
    thigh = tube([(x, 0, HIP_Z + 1), (x, 0.3, KNEE_Z)], [thigh_r[0], thigh_r[1]], 6, color)
    shin = tube([(x, 0.3, KNEE_Z + 1), (x, 0, ANKLE_Z)], [shin_r[0], shin_r[1]], 6, color)
    shin = shin.rot("x", -bend, about=(x, 0.3, KNEE_Z))
    return (thigh + shin).rot("x", swing, about=(x, 0, HIP_Z))


def foot_frame(side, swing, bend):
    """Where the ankle ends up, and the foot's pitch, for posed legs."""
    import numpy as np
    x = side * HIP_X
    ankle = np.array([x, 0.0, ANKLE_Z])
    knee = np.array([x, 0.3, KNEE_Z])

    def rx(p, deg, about):
        c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
        q = p - about
        return np.array([q[0], c * q[1] - s * q[2], s * q[1] + c * q[2]]) + about
    ankle = rx(ankle, -bend, knee)
    hip = np.array([x, 0.0, HIP_Z])
    ankle = rx(ankle, swing, hip)
    return ankle, swing - bend


def boot(side, swing, bend, color=BOOT, size=(7.6, 10.5, 5.6), cuff=None):
    """A chunky boot under the ankle, toe forward."""
    ankle, pitch = foot_frame(side, swing, bend)
    w, length, h = size
    m = box((0, 1.6, -h / 2 + 1.2), (w, length, h), color, top_scale=(0.85, 0.6))
    m += box((0, 5.2, -h / 2 + 0.2), (w * 0.9, 2.6, h * 0.62), color, top_scale=(0.8, 0.6))
    if cuff:
        m += column([(0.2, 3.9, 3.6), (2.6, 4.1, 3.8)], 6, cuff)
    # Keep the sole flat when the leg is planted; tip it in the air.
    tilt = pitch * 0.6 if bend > 20 else 0.0
    return m.rot("x", tilt).move(*ankle)


def pose_thigh(m, side, swing):
    return m.rot("x", swing, about=(side * HIP_X, 0, HIP_Z))


def pose_shin(m, side, swing, bend):
    x = side * HIP_X
    return m.rot("x", -bend, about=(x, 0.3, KNEE_Z)).rot("x", swing, about=(x, 0, HIP_Z))


def pose_foot(m, side, swing, bend):
    """`m` is built around the ankle (the origin), toe toward +y."""
    ankle, pitch = foot_frame(side, swing, bend)
    tilt = pitch * 0.6 if bend > 20 else 0.0
    return m.rot("x", tilt).move(*ankle)


def thigh_tube(side, r0, r1, color, z0=None, z1=None, n=6):
    x = side * HIP_X
    return tube([(x, 0, HIP_Z + 1 if z0 is None else z0), (x, 0.3, KNEE_Z if z1 is None else z1)], [r0, r1], n, color)


def shin_tube(side, r0, r1, color, z0=None, z1=None, n=6):
    x = side * HIP_X
    return tube([(x, 0.3, KNEE_Z + 1 if z0 is None else z0), (x, 0, ANKLE_Z if z1 is None else z1)], [r0, r1], n,
                color)


def boot_mesh(color=BOOT, size=(7.6, 10.5, 5.6), toe=None):
    """A chunky boot around the ankle (origin), toe toward +y."""
    w, length, h = size
    m = box((0, 1.6, -h / 2 + 1.2), (w, length, h), color, top_scale=(0.85, 0.6))
    m += box((0, 5.2, -h / 2 + 0.2), (w * 0.9, 2.6, h * 0.62), toe or color, top_scale=(0.8, 0.6))
    return m


def legs_piece(frame, per_leg, hips=None):
    """Pants: `per_leg(side)` gives (thigh, shin, foot) meshes at rest (foot
    around the ankle; any may be None), posed here for the frame."""
    m = hips if hips is not None else Mesh()
    for i, side in enumerate((-1, 1)):
        sw, bd = leg_pose(frame, i)
        thigh, shin, foot = per_leg(side)
        if thigh is not None:
            m += pose_thigh(thigh, side, sw)
        if shin is not None:
            m += pose_shin(shin, side, sw, bd)
        if foot is not None:
            m += pose_foot(foot, side, sw, bd)
    return m


def pelvis(color=HOSE, pad=0.0):
    return column([(HIP_Z - 4, 10.0 + pad, 6.6 + pad), (HIP_Z + 1, 11.2 + pad, 7.2 + pad),
                   (HIP_Z + 5, 11.0 + pad, 7.4 + pad)], 8, color)


def base_legs(frame):
    m = pelvis()
    for i, side in enumerate((-1, 1)):
        sw, bd = leg_pose(frame, i)
        m += leg(side, sw, bd)
        m += boot(side, sw, bd)
    return m


# --- Body ---

TORSO = [  # (z, rx, ry, cx, cy)
    (HIP_Z + 2, 11.2, 7.6, 0, 0),
    (35, 11.6, 8.2, 0, 0.2),
    (43, 14.4, 9.2, 0, 0.7),
    (SHOULDER_Z, 15.6, 8.8, 0, 0.2),
    (53.0, 11.6, 7.0, 0, 0),
    (54.5, 4.8, 4.2, 0, 0),
]


def torso_section(z, sex=0):
    """The torso's (rx, ry, cx, cy) at height z as drawn (bulked), or None
    outside it: for keeping hair and the like out of the body."""
    secs = TORSO if sex == 0 else TORSO_FEMALE
    for a, b in zip(secs, secs[1:]):
        if a[0] <= z <= b[0]:
            t = (z - a[0]) / (b[0] - a[0])
            return tuple((a[i] + (b[i] - a[i]) * t) * BODY_BULK for i in range(1, 5))
    return None


def torso(color, pad=0.0, top=None, bottom=None, n=8):
    secs = [s for s in TORSO if (top is None or s[0] <= top) and (bottom is None or s[0] >= bottom)]
    return column([(z, rx + pad, ry + pad, cx, cy) for z, rx, ry, cx, cy in secs], n, color)


# A woman's torso: the same shoulders (the armor and arms fit both), a
# narrower waist, rounder hips and a chest.
TORSO_FEMALE = [
    (HIP_Z + 2, 11.8, 7.8, 0, 0),
    (35, 10.4, 7.4, 0, 0.2),
    (40, 12.6, 8.6, 0, 0.8),
    (44, 13.8, 9.6, 0, 1.3),
    (SHOULDER_Z, 15.0, 8.6, 0, 0.2),
    (53.0, 11.0, 6.8, 0, 0),
    (54.5, 4.4, 4.0, 0, 0),
]


def base_body(sex=0):
    m = torso(LINEN) if sex == 0 else column([(z, rx, ry, cx, cy) for z, rx, ry, cx, cy in TORSO_FEMALE], 8, LINEN)
    # A rope belt, and the neck.
    m += column([(31.5, 11.7, 8.2, 0, 0.1), (34, 11.9, 8.4, 0, 0.2)], 8, ROPE)
    m += column([(53, 3.6, 3.4, 0, 0), (NECK_Z + 2, 3.4, 3.2, 0, 0)], 6, SKIN)
    # A V of skin at the collar.
    m += Mesh.of([((-3.0, 7.8, 53.2), (3.0, 7.8, 53.2), (0, 9.4, 48.0))], SKIN)
    return m


# --- Head ---

# The skull, around its middle (HEAD_Z): (dz, rx, ry, cx, cy), scaled by HS.
_SKULL = [
    (-10.5, 3.4, 3.0, 0, 1.6),
    (-7.5, 7.0, 7.0, 0, 1.0),
    (-3.5, 8.8, 8.6, 0, 0.4),
    (0.0, 9.4, 9.2, 0, 0),
    (4.5, 9.1, 9.0, 0, -0.3),
    (8.5, 7.4, 7.6, 0, -0.4),
    (11.0, 4.0, 4.2, 0, -0.3),
]
SKULL = [(HEAD_Z + dz * HS, rx * HS, ry * HS, cx * HS, cy * HS) for dz, rx, ry, cx, cy in _SKULL]
SKULL_TOP = HEAD_Z + 12 * HS


def hz(dz):
    """A height on the head, `dz` (unscaled) above its middle."""
    return HEAD_Z + dz * HS


def skull(color=SKIN, pad=0.0, jaw=1.0):
    """The skull; `jaw` narrows (below 1) or widens the jaw and chin."""
    rings = [ring(cx, cy, z, (rx + pad) * (jaw if z < HEAD_Z - 3 * HS else 1.0),
                  (ry + pad) * (jaw if z < HEAD_Z - 3 * HS else 1.0), 10) for z, rx, ry, cx, cy in SKULL]
    rings.append([(0, -0.3, SKULL_TOP + pad)])
    return loft(rings, color)


def skull_radius(z, pad=0.0):
    """The skull's half width at height z (for placing things on it)."""
    for a, b in zip(SKULL, SKULL[1:]):
        if a[0] <= z <= b[0]:
            t = (z - a[0]) / (b[0] - a[0])
            return a[1] + (b[1] - a[1]) * t + pad, a[2] + (b[2] - a[2]) * t + pad
    if z > SKULL[-1][0]:
        t = min(1.0, (z - SKULL[-1][0]) / (SKULL_TOP - SKULL[-1][0]))
        return SKULL[-1][1] * (1 - t) + pad, SKULL[-1][2] * (1 - t) + pad
    return SKULL[0][1] + pad, SKULL[0][2] + pad


def on_skull(angle, z, out=0.0):
    """A point on the skull's surface at `angle` degrees around from the
    front (positive toward the fighter's left, +x) and height z."""
    rx, ry = skull_radius(z)
    a = math.radians(angle)
    return ((rx + out) * math.sin(a), (ry + out) * math.cos(a), z)


def face(eye_size=1.0, round_eyes=False, lashes=False, brow=(4.2, 1.2, 14), mouth=(2.6, 0.55), lip=LIP):
    """Eyes, brows, mouth and ears: thin pieces set into the skull's front.
    The defaults are the stern male face; `brow` is (width, height, slant in
    degrees), `mouth` (width, height)."""
    m = Mesh()
    for side in (-1, 1):
        ang = side * 26
        # The eye: a slanted dark almond (or a rounder one) with a white edge
        # and a glint.
        c = on_skull(ang, hz(-1.2), -0.35)
        if round_eyes:
            eye = Mesh.of([((-1.8, 0, 1.4), (1.9, 0, 1.4), (1.9, 0, -1.4)), ((-1.8, 0, 1.4), (1.9, 0, -1.4),
                                                                                  (-1.8, 0, -1.4))], EYE, glow=True)
        else:
            eye = Mesh.of([((-2.0, 0, 1.2), (2.1, 0, 1.5), (1.6, 0, -1.5)), ((-2.0, 0, 1.2), (1.6, 0, -1.5),
                                                                                  (-1.6, 0, -1.3))], EYE, glow=True)
        white = Mesh.of([((2.1, -0.05, 1.5), (2.9, -0.05, 0.6), (1.6, -0.05, -1.5))], EYE_WHITE, glow=True)
        glint = Mesh.of([((0.3, 0.05, 1.0), (1.1, 0.05, 1.0), (0.6, 0.05, 0.1))], "#f4efe8", glow=True)
        piece = eye + white + glint
        if lashes:
            # A flick of lashes off the outer corner.
            piece += Mesh.of([((1.6, 0.02, 1.6), (3.6, 0.02, 2.4), (2.4, 0.02, 0.8))], LASH, glow=True)
        piece = piece.scale(eye_size, 1, eye_size).scale(side, 1, 1).rot("z", -ang).move(*c)
        # Pushed out so it sits on the surface.
        m += _on_surface(piece, ang, 0.55)
        # The brow.
        b = on_skull(ang, hz(2.0 + (eye_size - 1) * 1.5), 0.1)
        bw, bh, slant = brow
        bm = box((0, 0, 0), (bw, bh, 0.9), HAIR).rot("y", -side * slant).rot("z", -ang)
        m += _on_surface(bm.move(*b), ang, 0.2)
        # The ear.
        ex = side * 9.3 * HS
        m += box((ex, -0.8, hz(-1.8)), (1.6, 3.0, 4.2), SKIN, top_scale=(1.0, 0.7))
    mouth = box((0, 0, 0), (mouth[0], 0.6, mouth[1]), lip)
    m += _on_surface(mouth.move(*on_skull(0, hz(-6.4), 0.05)), 0, 0.15)
    nose = Mesh.of([((0, 0, 0), (-0.9, -0.4, -2.2), (0.9, -0.4, -2.2)), ((0, 0, 0), (0, 0.9, -2.0),
                                                                           (-0.9, -0.4, -2.2)),
                    ((0, 0, 0), (0.9, -0.4, -2.2), (0, 0.9, -2.0))], SKIN_DARK)
    m += nose.move(*on_skull(0, hz(-2.4), 0.1))
    return m


def _on_surface(piece, angle, push):
    a = math.radians(angle)
    return piece.move(push * math.sin(a), push * math.cos(a), 0)


def hair_cap(color=HAIR, front=6.0, back=-5.0, pad=2.0, n=12):
    """A cap of hair over the skull: its lower edge at `front` (unscaled,
    above the head's middle) over the brow, down to `back` at the nape."""
    rows = []
    for t in (0.0, 0.2, 0.4, 0.6, 0.8, 1.0):
        r = []
        for j in range(n):
            ang = 360.0 * j / n
            behind = (1 - math.cos(math.radians(ang))) / 2
            z_low = hz(front) + (hz(back) - hz(front)) * behind
            z = z_low + (SKULL[-1][0] + 0.6 - z_low) * t
            rx, ry = skull_radius(z, pad)
            a = math.radians(ang)
            r.append((rx * math.sin(a), ry * math.cos(a) - 0.3, z))
        rows.append(r)
    rows.append([(0, -0.5, SKULL_TOP + pad)])
    return loft(rows, color)


def hair(color=HAIR, seed=1):
    """Spiky black hair (the reference): a cap over the skull, higher at the
    front, big shards up and back, and a fringe of points over the forehead."""
    m = hair_cap(color)
    # Shards: (angle around from the front, height, how much out vs up, length, base radius).
    spikes = [
        (0, 10.5, 0.45, 7.5, 3.6), (40, 10, 0.5, 8.5, 3.8), (-40, 10, 0.5, 8.5, 3.8),
        (85, 7, 0.75, 7.5, 3.4), (-85, 7, 0.75, 7.5, 3.4), (130, 8, 0.75, 9.0, 3.8),
        (-130, 8, 0.75, 9.0, 3.8), (180, 7, 0.8, 9.0, 4.0), (160, 2, 1.0, 7.0, 3.4),
        (-160, 2, 1.0, 7.0, 3.4), (110, 2, 1.0, 6.0, 3.0), (-110, 2, 1.0, 6.0, 3.0),
        (180, 11, 0.55, 8.0, 3.6), (120, 11, 0.5, 7.0, 3.4), (-120, 11, 0.5, 7.0, 3.4),
    ]
    for ang, z, out, length, r in spikes:
        base = on_skull(ang, hz(z), 0.4)
        a = math.radians(ang)
        d = (math.sin(a) * out, math.cos(a) * out - 0.25, 1.0 - out * 0.6)
        norm = math.sqrt(sum(v * v for v in d))
        tip = tuple(base[k] + d[k] / norm * length for k in range(3))
        m += cone(base, tip, r, 4, color, phase=0.5)
    # The fringe: strands hanging over the forehead, splayed.
    for k, (ang, length, lean) in enumerate([(-36, 5.5, -1.6), (-17, 7.0, -0.8), (2, 6.0, 0.6), (20, 7.0, 1.0),
                                             (38, 5.0, 1.8)]):
        base = on_skull(ang, hz(7.0), 0.9)
        a = math.radians(ang)
        tip = (base[0] + lean, base[1] + math.cos(a) * 1.6, base[2] - length)
        m += cone(base, tip, 3.0, 4, color, phase=0.25, squash=0.6)
    # Side locks in front of the ears.
    for side in (-1, 1):
        base = on_skull(side * 78, hz(3), 0.8)
        m += cone(base, (base[0] + side * 0.8, base[1] + 0.8, base[2] - 8), 2.6, 4, color, squash=0.7)
    return m.jitter(0.3, seed)


def base_head(bald=False):
    """The default head: the stern male face, with the spiky hair unless
    `bald` (the looks a character can pick are in looks.py)."""
    m = skull() + face()
    if not bald:
        m += hair()
    return m


# --- Arm (hangs down from the shoulder at the origin) ---

def base_arm():
    m = tube([(0, 0, 1.5), (0, 0, -10.5)], [5.4, 4.5], 6, LINEN)
    m += tube([(0, 0, -10), (0, 0.2, -17.5)], [4.3, 3.8], 6, SKIN)
    m += fist(SKIN)
    return m


def fist(color, grow=0.0):
    """A big blocky fist around FIST_Z, knuckles forward."""
    g = grow
    # Tapered to the wrist (art review 2026-11-10: the fists were plain blocks).
    m = box((0, 0.6, FIST_Z), (7.6 + g, 7.0 + g, 7.2 + g), color, top_scale=(0.72, 0.78))
    m += box((0, 3.9 + g / 2, FIST_Z - 0.6), (6.6 + g, 2.0, 5.4 + g), color, top_scale=(0.9, 0.8))
    m += box((-4.2 - g / 2, 1.2, FIST_Z + 0.8), (1.8, 3.4, 4.4), color)
    return m
