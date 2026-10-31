"""The looks a character can pick in the character creator: per sex
(0 male, 1 female), 10 faces and 10 hair styles; facial hair (men), jewelry
(women) and markings (both). A face is the skull with its features; skin, hair, eyes and
painted markings are tinted in the game (human.TINTS). The names shown in
the game are in scripts/game/appearance.gd, in this order.
"""
import math

import numpy as np

import human as H
from human import HAIR, HEAD_Z, HS, LIP, NECK_Z, SKULL_TOP, hz, on_skull, skull, skull_radius
from mesh import Mesh, box, cone, loft, sphere, tube

LIP_F = "#b0585c"
SCAR = "#e6b4a4"
PAINT = H.MARK
TIE = "#8c3a32"


def _surface(piece, angle, push):
    a = math.radians(angle)
    return piece.move(push * math.sin(a), push * math.cos(a), 0)


# Hair hangs outside the body (and the armor over it): this far from the
# torso's surface, in drawn pixels.
ARMOR_PAD = 2.5


def surface_y(x, z, sex, extra=ARMOR_PAD, front=True):
    """The y of the torso's front (or back) surface plus `extra` at height z
    and sideways position x, for routing a braid over the chest or down the
    back; the torso's axis if there is no torso there."""
    sec = H.torso_section(z, sex)
    if sec is None:
        return 0.0
    rx, ry, cx, cy = sec[0] + extra, sec[1] + extra, sec[2], sec[3]
    t = math.sqrt(max(0.0, 1.0 - ((x - cx) / rx) ** 2))
    return cy + ry * t if front else cy - ry * t


def outside(p, sex, extra=ARMOR_PAD):
    """`p` kept out of the torso grown by `extra`: a vertex behind the
    torso's middle is pushed back out of it (hair lying on the back), any
    other lifts up to where the torso ends (hair that would hang in front of
    the chest or over a shoulder stops above it instead)."""
    sec = H.torso_section(p[2], sex)
    if sec is None:
        return tuple(p)
    rx, ry, cx, cy = sec[0] + extra, sec[1] + extra, sec[2], sec[3]
    dx, dy = p[0] - cx, p[1] - cy
    if (dx / rx) ** 2 + (dy / ry) ** 2 >= 1.0:
        return tuple(p)
    if dy < -0.35 * ry:
        y = cy - ry * math.sqrt(max(0.0, 1.0 - (dx / rx) ** 2))
        return (p[0], y, p[2])
    z = p[2]
    while z < H.NECK_Z + 2:
        z += 0.25
        sec = H.torso_section(z, sex)
        if sec is None:
            break
        rx, ry = sec[0] + extra, sec[1] + extra
        if (dx / rx) ** 2 + ((p[1] - sec[3]) / ry) ** 2 >= 1.0:
            break
    return (p[0], p[1], z)


def clear_torso(mesh, sex):
    """The hair mesh with every vertex that is inside the body pushed out of it."""
    if mesh is None:
        return None
    return mesh.apply(lambda pts: np.array([outside(p, sex) for p in pts]))


def scar(side=-1):
    """A pale scar down across one eye."""
    ang = side * 26
    c = on_skull(ang, hz(-0.8), 0.25)
    m = box((0, 0, 0), (0.9, 0.6, 8.5), SCAR).rot("y", side * 24).rot("z", -ang)
    return _surface(m.move(*c), ang, 0.35)


def beard():
    """A full beard along the jaw, a moustache, and the lips over it."""
    rings = []
    for dz, k in ((-2.5, 0.92), (-5.0, 1.0), (-8.0, 0.98), (-10.5, 0.85), (-12.5, 0.55)):
        z = hz(dz)
        rx, ry = skull_radius(max(z, hz(-10.4)), 0.9)
        n = 10
        rings.append([(rx * k * math.sin(2 * math.pi * j / n), ry * k * math.cos(2 * math.pi * j / n) + 1.4 * HS, z)
                      for j in range(n)])
    rings.append([(0, 3.0 * HS, hz(-14.0))])
    m = loft(rings, HAIR).jitter(0.25, 5)
    m += box(on_skull(0, hz(-5.0), 1.2), (5.0, 1.6, 1.4), HAIR)
    m += box(on_skull(0, hz(-6.8), 1.9), (2.6, 0.6, 0.6), LIP)
    return m


def moustache():
    """A long moustache drooping past the corners of the mouth."""
    m = Mesh()
    for side in (-1, 1):
        base = on_skull(side * 4, hz(-4.8), 0.6)
        tip = on_skull(side * 22, hz(-9.5), 0.8)
        m += cone(base, tip, 1.5, 4, HAIR, squash=0.6)
    m += box(on_skull(0, hz(-4.8), 0.6), (3.6, 1.2, 1.2), HAIR)
    return m


def freckles():
    m = Mesh()
    for side in (-1, 1):
        for ang, dz in ((18, -3.6), (27, -4.4), (34, -3.4), (24, -5.4), (13, -4.8)):
            a = side * ang
            m += _surface(box(on_skull(a, hz(dz), 0.0), (0.7, 0.5, 0.7), H.FRECKLE).rot("z", -a, about=on_skull(a, hz(dz), 0.0)),
                          a, 0.15)
    return m


def war_paint():
    """Two blue stripes under each eye."""
    m = Mesh()
    for side in (-1, 1):
        for k in range(2):
            a = side * (22 + k * 8)
            c = on_skull(a, hz(-4.6 - k * 0.4), 0.0)
            m += _surface(box(c, (1.0, 0.5, 3.6), PAINT, glow=True).rot("z", -a, about=c), a, 0.2)
    return m


def stubble():
    """Short stubble along the jaw and over the lip."""
    m = Mesh()
    for dz in (-5.2, -6.6, -8.0, -9.4, -10.6):
        for ang in range(-84, 85, 14):
            if dz > -6 and abs(ang) > 30 or (dz == -6.6 and abs(ang) < 14):
                continue
            c = on_skull(ang + (dz * 3) % 7, hz(dz), 0.25)
            m += _surface(box(c, (0.9, 0.5, 0.9), HAIR).rot("z", -ang, about=c), ang, 0.1)
    return m.jitter(0.12, 21)


def goatee():
    """A pointed chin beard and a short moustache."""
    m = cone(on_skull(0, hz(-8.4), 0.9), (0, on_skull(0, hz(-12), 0.9)[1] + 0.6, hz(-15.0)), 2.6, 5, HAIR,
             squash=0.7)
    m += box(on_skull(0, hz(-9.5), 0.5), (4.0, 1.6, 3.2), HAIR)
    m += box(on_skull(0, hz(-4.9), 0.6), (4.2, 1.1, 1.1), HAIR)
    return m.jitter(0.15, 22)


def tattoo():
    """Tribal lines: chevrons down one cheek and a mark on the brow."""
    m = Mesh()
    for k in range(3):
        a = -(30 + k * 2)
        c = on_skull(a, hz(-3.2 - k * 2.0), 0.0)
        for lean in (-35, 35):
            m += _surface(box(c, (2.2, 0.5, 0.55), PAINT, glow=True).rot("y", lean, about=c).rot("z", -a, about=c), a,
                          0.25)
    c = on_skull(0, hz(5.2), 0.0)
    m += _surface(box(c, (0.7, 0.5, 2.6), PAINT, glow=True), 0, 0.25)
    m += _surface(box(on_skull(0, hz(4.0), 0.0), (2.8, 0.5, 0.6), PAINT, glow=True), 0, 0.25)
    return m


def long_beard():
    """A full beard that hangs well below the chin."""
    rings = []
    for dz, k, off in ((-2.5, 0.92, 1.4), (-5.0, 1.0, 1.4), (-8.0, 0.98, 1.4), (-10.5, 0.9, 1.6), (-13.0, 0.75, 1.8),
                       (-15.5, 0.5, 2.0)):
        z = hz(dz)
        rx, ry = skull_radius(max(z, hz(-10.4)), 0.9)
        n = 10
        rings.append([(rx * k * math.sin(2 * math.pi * j / n), ry * k * math.cos(2 * math.pi * j / n) + off * HS, z)
                      for j in range(n)])
    rings.append([(0, 3.4 * HS, hz(-18.0))])
    m = loft(rings, HAIR).jitter(0.25, 15)
    m += box(on_skull(0, hz(-5.0), 1.2), (5.0, 1.6, 1.4), HAIR)
    m += box(on_skull(0, hz(-6.8), 1.9), (2.6, 0.6, 0.6), LIP)
    return m


def mutton_chops():
    """Thick whiskers down the cheeks, joined by a moustache."""
    m = Mesh()
    for side in (-1, 1):
        for ang, top, bottom in ((62, -0.5, -7.0), (74, 0.5, -6.0), (84, 1.0, -4.0)):
            c = on_skull(side * ang, hz((top + bottom) / 2), 0.5)
            piece = box(c, (1.8, 1.4, (top - bottom) * HS), HAIR).rot("z", -side * ang, about=c)
            m += _surface(piece, side * ang, 0.2)
        base = on_skull(side * 4, hz(-4.8), 0.6)
        m += cone(base, on_skull(side * 16, hz(-6.6), 0.8), 1.3, 4, HAIR, squash=0.6)
    m += box(on_skull(0, hz(-4.8), 0.6), (3.2, 1.2, 1.2), HAIR)
    return m.jitter(0.15, 16)


def braided_beard():
    """A short beard with a braid tied off below the chin."""
    m = Mesh()
    for dz, w in ((-6.0, 6.0), (-8.0, 5.0), (-10.0, 3.6)):
        m += box(on_skull(0, hz(dz), 1.0), (w, 2.2, 3.0 * HS), HAIR)
    for k, dz in enumerate((-12.5, -14.5, -16.5, -18.5)):
        m += sphere((0.0, on_skull(0, hz(-10), 1.0)[1] + 0.8, hz(dz)), (1.5 - 0.15 * k, 1.3, 1.1 * HS), 5, 3, HAIR)
    m += box((0.0, on_skull(0, hz(-10), 1.0)[1] + 0.8, hz(-20.2)), (2.0, 1.2, 0.8), "#8c3a32")
    m += box(on_skull(0, hz(-4.8), 0.6), (3.8, 1.2, 1.2), HAIR)
    return m.jitter(0.12, 17)


def chin_strap():
    """A thin, even band of beard along the jaw from ear to ear, with a short moustache."""
    pts = [on_skull(ang, hz(-4.2 - 4.8 * math.cos(math.radians(ang))), 0.9) for ang in range(-72, 73, 12)]
    m = tube(pts, [1.0] * len(pts), 4, HAIR, squash=0.8)
    m += box(on_skull(0, hz(-4.9), 0.6), (3.6, 1.1, 1.0), HAIR)
    return m.jitter(0.08, 18)


def pointed_beard():
    """A trimmed beard that narrows to a point below the chin, with an upturned moustache."""
    rings = []
    for dz, k, off in ((-5.5, 1.0, 1.4), (-8.0, 1.0, 1.5), (-10.0, 0.85, 1.7), (-12.0, 0.6, 2.0), (-14.0, 0.35, 2.4)):
        z = hz(dz)
        rx, ry = skull_radius(max(z, hz(-10.4)), 0.9)
        rings.append([(rx * k * 0.5 * math.sin(2 * math.pi * j / 8), ry * k * math.cos(2 * math.pi * j / 8) + off * HS, z)
                      for j in range(8)])
    rings.append([(0, 2.8 * HS, hz(-17.5))])
    m = loft(rings, HAIR).jitter(0.15, 19)
    for side in (-1, 1):
        base = on_skull(side * 3, hz(-4.8), 0.6)
        m += cone(base, on_skull(side * 18, hz(-3.6), 1.0), 1.2, 4, HAIR, squash=0.6)
    m += box(on_skull(0, hz(-4.8), 0.6), (3.0, 1.1, 1.0), HAIR)
    return m


# --- Jewelry (women's; the metal takes the jewelry color) ---
METAL = H.METAL
PEARL = "#f2ece4"
RUBY = "#b8283a"
SAPPHIRE = "#2f5fb8"
EMERALD = "#2f9a62"


def _ear(side, dz=0.0):
    """The ear lobe's place on one side."""
    return (side * 9.3 * HS, -0.8, hz(-1.8 + dz))


def _lobe(side):
    ex, ey, ez = _ear(side)
    return (ex + side * 0.5, ey, ez - 2.2)


def studs():
    m = Mesh()
    for side in (-1, 1):
        m += sphere(_lobe(side), (0.9, 0.9, 0.9), 5, 3, METAL)
    return m


def hoops():
    m = Mesh()
    for side in (-1, 1):
        cx, cy, cz = _lobe(side)
        pts = [(cx + side * 0.6, cy + 2.2 * math.sin(t), cz - 2.4 + 2.2 * math.cos(t) + 0.0)
               for t in [2 * math.pi * k / 9 for k in range(10)]]
        m += tube(pts, [0.5] * len(pts), 4, METAL)
    return m


def drops():
    m = Mesh()
    for side in (-1, 1):
        cx, cy, cz = _lobe(side)
        m += sphere((cx, cy, cz), (0.8, 0.8, 0.8), 5, 3, METAL)
        m += box((cx + side * 0.2, cy, cz - 1.8), (0.5, 0.5, 2.2), METAL)
        m += sphere((cx + side * 0.2, cy, cz - 4.2), (1.5, 1.5, 2.0), 5, 4, RUBY, glow=True)
    return m


def pearls():
    m = Mesh()
    for side in (-1, 1):
        cx, cy, cz = _lobe(side)
        m += sphere((cx, cy, cz), (0.7, 0.7, 0.7), 5, 3, METAL)
        m += sphere((cx + side * 0.2, cy, cz - 2.0), (1.4, 1.4, 1.4), 6, 4, PEARL)
    return m


def chain_earrings():
    m = Mesh()
    for side in (-1, 1):
        cx, cy, cz = _lobe(side)
        m += sphere((cx, cy, cz), (0.7, 0.7, 0.7), 5, 3, METAL)
        for k in range(4):
            m += box((cx + side * 0.3, cy, cz - 1.6 - k * 1.7), (0.7, 0.7, 1.1), METAL)
        m += box((cx + side * 0.3, cy, cz - 8.8), (1.4, 1.0, 2.4), SAPPHIRE, top_scale=(0.4, 0.4))
    return m


def _band(z_dz, thick, deep, start=0, stop=360, step=15, push=0.9):
    """A ring of metal around the skull at height hz(z_dz), from angle `start` to `stop`."""
    m = Mesh()
    for ang in range(start, stop, step):
        c = on_skull(ang, hz(z_dz), push)
        m += _surface(box(c, (3.0, deep, thick), METAL).rot("z", -ang, about=c), ang, 0.0)
    return m


def circlet():
    return _band(7.0, 1.2, 0.8) + sphere(on_skull(0, hz(7.0), 1.9), (1.1, 0.8, 1.1), 5, 4, EMERALD, glow=True)


def tiara():
    m = _band(6.2, 1.0, 0.8)
    for ang, rise in ((0, 4.6), (-24, 3.0), (24, 3.0), (-46, 1.8), (46, 1.8)):
        base = on_skull(ang, hz(6.6), 1.0)
        tip = (base[0], base[1], hz(6.6 + rise))
        m += cone(base, tip, 1.5, 4, METAL, squash=0.5)
    m += sphere(on_skull(0, hz(7.4), 1.8), (1.2, 0.9, 1.2), 5, 4, RUBY, glow=True)
    return m


def forehead_gem():
    m = _band(8.0, 0.5, 0.5, start=-60, stop=61, step=10, push=0.6)
    m += box(on_skull(0, hz(6.4), 1.0), (0.6, 0.6, 2.4), METAL)
    m += sphere(on_skull(0, hz(4.6), 1.3), (1.3, 0.9, 1.7), 5, 4, SAPPHIRE, glow=True)
    return m


def nose_stud():
    base = on_skull(0, hz(-3.0), 0.2)
    m = sphere((1.3, base[1] + 1.6, hz(-3.2)), (0.8, 0.8, 0.8), 5, 3, METAL)
    m += sphere((1.3, base[1] + 2.0, hz(-3.2)), (0.45, 0.4, 0.45), 4, 3, RUBY, glow=True)
    return m


def ear_cuffs():
    m = Mesh()
    for side in (-1, 1):
        ex, ey, ez = _ear(side)
        for dz in (1.6, 0.4, -0.8):
            m += box((ex + side * 0.9, ey, ez + dz), (0.9, 3.2, 0.6), METAL)
        m += box((ex + side * 0.9, ey + 1.8, ez + 0.4), (0.9, 0.5, 2.6), METAL)
        m += sphere((ex + side * 1.3, ey, ez + 0.4), (0.5, 0.5, 0.5), 4, 3, EMERALD, glow=True)
    return m


def face_mesh(sex, index):
    """The face: the skull and its features, shapes only (facial hair and
    markings are separate choices)."""
    if sex == 0:
        return [
            lambda: skull() + H.face(),
            lambda: skull(jaw=1.08) + H.face(brow=(4.6, 1.6, 6)),
            lambda: skull(jaw=0.95) + H.face(brow=(4.6, 1.5, 20)),
            lambda: skull(jaw=0.94) + H.face(eye_size=1.15, round_eyes=True, brow=(3.6, 0.9, 4), mouth=(2.0, 0.5)),
            lambda: skull(jaw=1.02) + H.face(eye_size=0.85, brow=(4.8, 1.4, -4), mouth=(3.0, 0.5)),
            lambda: skull(jaw=1.12) + H.face(brow=(5.0, 1.8, 4), mouth=(3.2, 0.6)),
            lambda: skull(jaw=0.9) + H.face(eye_size=1.05, brow=(4.0, 1.0, 10), mouth=(2.4, 0.5)),
            lambda: skull(jaw=1.0) + H.face(eye_size=0.8, brow=(4.8, 1.6, 26), mouth=(2.8, 0.4)),
            lambda: skull(jaw=0.98) + H.face(eye_size=1.1, round_eyes=True, brow=(3.8, 1.0, -6), mouth=(3.4, 0.7)),
            lambda: skull(jaw=0.92) + H.face(eye_size=0.9, brow=(4.4, 1.1, 18), mouth=(2.2, 0.45)),
        ][index]()
    fierce = dict(lashes=True, brow=(3.8, 0.8, 16), mouth=(2.2, 0.6), lip=LIP_F)
    gentle = dict(eye_size=1.12, round_eyes=True, lashes=True, brow=(3.6, 0.7, -6), mouth=(2.0, 0.75), lip=LIP_F)
    return [
        lambda: skull(jaw=0.9) + H.face(**fierce),
        lambda: skull(jaw=0.9) + H.face(**gentle),
        lambda: skull(jaw=0.86) + H.face(**dict(fierce, brow=(3.8, 0.8, 22), eye_size=0.95)),
        lambda: skull(jaw=0.92) + H.face(**dict(gentle, eye_size=1.2, brow=(3.4, 0.6, -2))),
        lambda: skull(jaw=0.95) + H.face(**dict(fierce, brow=(4.2, 1.1, 8), mouth=(2.4, 0.7))),
        lambda: skull(jaw=0.84) + H.face(**dict(fierce, brow=(3.6, 0.7, 12), eye_size=1.05, mouth=(2.0, 0.55))),
        lambda: skull(jaw=0.9) + H.face(**dict(fierce, brow=(4.0, 0.9, 24), eye_size=0.92, mouth=(2.6, 0.5))),
        lambda: skull(jaw=0.88) + H.face(**dict(gentle, brow=(3.4, 0.6, -10), eye_size=1.25)),
        lambda: skull(jaw=0.93) + H.face(**dict(gentle, mouth=(2.8, 0.8))),
        lambda: skull(jaw=0.97) + H.face(**dict(fierce, brow=(4.4, 1.2, 10), mouth=(2.0, 0.5), eye_size=0.9)),
    ][index]()


def facial_hair_mesh(index):
    """Men's facial hair: None, Stubble, Full beard, Moustache, Goatee, Long
    beard, Mutton chops, Braided beard, Chin strap, Pointed beard."""
    return [lambda: None, stubble, beard, moustache, goatee, long_beard, mutton_chops, braided_beard, chin_strap,
            pointed_beard][index]()


def jewelry_mesh(index):
    """Women's jewelry: None, Studs, Hoops, Drops, Pearls, Chains, Circlet,
    Tiara, Forehead gem, Nose stud, Ear cuffs."""
    return [lambda: None, studs, hoops, drops, pearls, chain_earrings, circlet, tiara, forehead_gem, nose_stud,
            ear_cuffs][index]()


def marking_mesh(index):
    """Markings: None, Scar, Freckles, War paint, Tattoo."""
    return [lambda: None, scar, freckles, war_paint, tattoo][index]()


# --- Hair ---

CROWN_PAD = 1.7
CROWN_FROM = 6.0     # the cap's rows above this (unscaled height above the head's middle) keep CROWN_PAD


def cap(front=6.0, side=None, back=-5.0, pad=2.0, n=14, straight_below=-1.0):
    """A cap of hair whose lower edge is at `front` over the brow, `side` over
    the ears and `back` at the nape (unscaled heights above the head's
    middle). Below `straight_below` it hangs straight down instead of
    following the jaw."""
    side = (front + back) / 2 if side is None else side
    # Rows at the skull's own ring heights (and the edge), so the cap follows
    # its curve all round instead of cutting across it.
    levels = [None] + [hz(dz) for dz in (-10.5, -7.5, -3.5, 0.0, 2.5, 4.5, 6.5, 8.5, 10.0)] + [H.SKULL[-1][0] + 0.6]
    # The crown is never thinner than CROWN_PAD, or the skull shows through
    # the faceted cap (and the jitter).
    rows = []
    for level in levels:
        r = []
        for j in range(n):
            ang = 360.0 * j / n
            off = abs(((ang + 180) % 360) - 180)
            if off <= 60:
                low = front + (side - front) * (off / 60) ** 2
            elif off <= 110:
                low = side
            else:
                low = side + (back - side) * (off - 110) / 70
            z = hz(low) if level is None else max(hz(low), level)
            rx, ry = skull_radius(max(z, hz(straight_below)), max(pad, CROWN_PAD) if z > hz(CROWN_FROM) else pad)
            a = math.radians(ang)
            r.append((rx * math.sin(a), ry * math.cos(a) - 0.3, z))
        rows.append(r)
    rows.append([(0, -0.5, SKULL_TOP + max(pad, CROWN_PAD))])
    return loft(rows, HAIR)


def swoop(left=True):
    """A side swept fringe over the forehead."""
    s = -1 if left else 1
    m = cone(on_skull(s * 30, hz(10.5), 1.4), on_skull(-s * 30, hz(4.5), 1.6), 3.2, 4, HAIR, squash=0.45)
    m += cone(on_skull(s * 60, hz(9.5), 1.4), on_skull(s * 10, hz(5.0), 1.6), 2.6, 4, HAIR, squash=0.45)
    return m


def parted():
    """Hair parted in the middle, falling to each side of the brow."""
    m = Mesh()
    for side in (-1, 1):
        m += cone(on_skull(side * 6, hz(11.5), 1.4), on_skull(side * 55, hz(4.0), 1.8), 3.0, 4, HAIR, squash=0.45)
    return m


def crest():
    """A mohawk: a ridge of spikes from the brow over the top to the nape."""
    m = Mesh()
    ry, rz = 9.2 * HS, 12.0 * HS
    for k in range(9):
        th = math.radians(55 + k * 17)
        base = (0, ry * math.cos(th) * 0.95, HEAD_Z + rz * math.sin(th) * 0.95)
        out = (0, math.cos(th), math.sin(th) * 1.2)
        length = 8.0 - abs(k - 3) * 0.6
        tip = (0, base[1] + out[1] * length - 1.5, base[2] + out[2] * length)
        m += cone(base, tip, 3.0, 4, HAIR, phase=0.5, squash=0.5)
    return m


def braid(side, sex=1):
    """A braid over the shoulder, lying on the chest."""
    m = Mesh()
    start = on_skull(side * 100, hz(-2), 0.8)
    end_z = NECK_Z - 14
    end = (side * 11.5, surface_y(side * 11.5, end_z, sex, ARMOR_PAD + 1.6), end_z)
    for k in range(12):
        t = k / 11
        p = (start[0] + (end[0] - start[0]) * t, start[1] + (end[1] - start[1]) * t,
             start[2] + (end[2] - start[2]) * t)
        if t > 0.5:
            p = (p[0], max(p[1], surface_y(p[0], p[2], sex, ARMOR_PAD + 1.4)), p[2])
        m += sphere(p, (2.3 - t * 0.5, 2.0 - t * 0.4, 2.0), 5, 3, HAIR)
    m += sphere(end, (1.2, 1.2, 1.4), 4, 2, TIE)
    return m


def topknot():
    """Shaved sides, hair only on the crown, gathered in a knot on top."""
    m = cap(front=9.5, side=7.0, back=4.5, pad=0.9)
    top = (0, -2.0 * HS, SKULL_TOP + 1.4)
    m += sphere((top[0], top[1], top[2] + 2.6), (3.0, 3.0, 3.2), 6, 3, HAIR)
    m += sphere(top, (2.0, 2.0, 1.2), 5, 2, TIE)
    m += cone((top[0], top[1] - 0.5, top[2] + 5.0), (0, top[1] - 4.0, top[2] + 8.5), 1.8, 4, HAIR, squash=0.6)
    return m.jitter(0.2, 12)


def dreadlocks():
    """Thick locks hanging from all round the hairline to the neck."""
    m = cap(front=8.5, side=2.0, back=-3.0, pad=1.3)
    for k in range(17):
        ang = -180 + k * (360 / 17)
        if abs(ang) < 45:
            continue
        top = on_skull(ang, hz(6.0 if abs(ang) < 100 else 3.0), 1.3)
        drop = 6.5 + (k * 7 % 5) * 0.8   # ends above the shoulders
        mid = on_skull(ang, hz(-4.0), 3.4)
        end = on_skull(ang, hz(-4.0), 5.0)[:2] + (hz(-4.0 - drop),)
        m += tube([top, mid, end], [2.2, 2.0, 1.4], 4, HAIR, phase=k * 0.3)
    return m.jitter(0.25, 13)


def wild_mane():
    """A big untamed mane: shards of hair bristling out and down to the
    shoulders."""
    m = cap(front=7.5, side=-8.0, back=-16.0, pad=2.6, straight_below=-1.0)
    for k in range(16):
        ang = -170 + k * (340 / 15)
        if abs(ang) < 40:
            continue
        base = on_skull(ang, hz(2.0 + (k % 3) * 3.0), 2.0)
        a = math.radians(ang)
        tip = (base[0] + math.sin(a) * 6.5, base[1] + math.cos(a) * 5.0 - 1.0, base[2] - 11.0 - (k % 4) * 1.5)
        m += cone(base, tip, 3.6, 4, HAIR, phase=0.5, squash=0.6)
    for ang in (-50, -20, 15, 45):
        base = on_skull(ang, hz(11.5), 1.6)
        a = math.radians(ang)
        m += cone(base, (base[0] + math.sin(a) * 4, base[1] + 2.5, base[2] + 3.5), 3.2, 4, HAIR, phase=0.5)
    return m.jitter(0.35, 14)


def balding():
    """A bald crown with a horseshoe of hair round the sides and back."""
    m = Mesh()
    for dz, r, push in ((4.5, 2.0, 0.9), (2.2, 2.4, 1.1), (-0.2, 2.6, 1.2), (-2.6, 2.4, 1.2)):
        pts = [on_skull(ang, hz(dz), push) for ang in range(70, 291, 15)]
        m += tube(pts, [r * 0.6] + [r] * (len(pts) - 2) + [r * 0.6], 5, HAIR, squash=0.8)
    return m.jitter(0.25, 15)


def warrior_braid():
    """Hair combed back from the brow into one long braid down the back."""
    m = cap(front=8.5, side=2.0, back=-3.0, pad=1.1)
    for ang in (-24, 0, 24):
        m += cone(on_skull(ang, hz(9.5), 1.2), on_skull(ang * 1.5 + 180, hz(9.0), 2.2), 2.0, 4, HAIR, squash=0.5)
    start = on_skull(180, hz(-1.0), 1.4)
    end_z = NECK_Z - 17
    end = (0, surface_y(0, end_z, 0, ARMOR_PAD + 2.0, front=False), end_z)
    for k in range(10):
        t = k / 9
        p = (0, start[1] + (end[1] - start[1]) * t - math.sin(t * math.pi) * 1.0,
             start[2] + (end[2] - start[2]) * t)
        p = (0, min(p[1], surface_y(0, p[2], 0, ARMOR_PAD + 1.5, front=False)), p[2])
        m += sphere(p, (3.2 - t * 0.8, 2.6 - t * 0.5, 2.3), 5, 3, HAIR, phase=0.25 * (k % 2))
    m += sphere(end, (1.8, 1.8, 1.6), 4, 2, TIE)
    return m.jitter(0.2, 16)


def pixie():
    """A short tousled crop with a long side fringe."""
    m = cap(front=7.5, side=-0.5, back=-5.5, pad=1.5) + swoop()
    for ang, z in ((-70, 6.0), (70, 6.0), (110, 4.0), (-110, 4.0), (150, 3.0), (-150, 3.0), (180, 4.0)):
        base = on_skull(ang, hz(z), 1.2)
        a = math.radians(ang)
        m += cone(base, (base[0] + math.sin(a) * 2.0, base[1] + math.cos(a) * 2.0 - 0.5, base[2] - 4.0),
                  2.4, 4, HAIR, phase=0.5, squash=0.6)
    return m.jitter(0.25, 17)


def twin_buns():
    """Hair parted in the middle and wound into a bun high on each side."""
    m = cap(front=7.0, back=-4.5, pad=1.6) + parted()
    for side in (-1, 1):
        c = on_skull(side * 70, hz(10.0), 3.4)
        m += sphere(c, (3.6, 3.6, 3.6), 7, 4, HAIR)
        m += sphere(on_skull(side * 70, hz(8.5), 1.6), (1.8, 1.8, 1.0), 5, 2, TIE)
    return m.jitter(0.25, 18)


def curls():
    """A big cloud of curls round the head and down to the shoulders."""
    m = cap(front=7.0, side=-9.0, back=-17.0, pad=2.4, straight_below=-1.0)
    k = 0
    for z in (10.5, 6.5, 2.5, -2.0, -6.5, -10.0, -13.0):
        for ang in range(-180, 180, 30):
            ang += 15 * (k % 2)
            if (z < 6 and abs(ang) < 70) or (z < -11 and abs(ang) < 100):
                continue
            k += 1
            r = 2.7 + (k * 5 % 3) * 0.4
            m += sphere(on_skull(ang, hz(max(z, -9.0)), 2.6 + max(0.0, -z) * 0.12)[:2] + (hz(z),), (r, r, r), 5, 3,
                        HAIR, phase=k * 0.25)
    return m.jitter(0.3, 19)


def side_swept():
    """One side shaved short, the rest swept over to the other and falling
    past the jaw."""
    m = cap(front=8.5, side=3.0, back=-4.0, pad=1.1)
    for k in range(8):
        start = -40 + k * 22
        side = 70 + k * 10
        pts = [on_skull(start, hz(11.5), 1.6), on_skull((start + side) / 2, hz(9.5), 2.4),
               on_skull(side, hz(3.0), 2.8), on_skull(side, hz(-4.0), 3.2)[:2] + (hz(-6.0),),
               on_skull(side + 5, hz(-4.0), 3.6)[:2] + (hz(-12.0 + k * 0.4),)]
        m += tube(pts, [2.0, 2.6, 2.8, 2.6, 1.0], 4, HAIR, phase=k * 0.25, squash=0.6)
    return m.jitter(0.25, 20)


def crown_braid():
    """A braid wound round the head like a crown."""
    m = cap(front=7.0, back=-4.0, pad=1.4)
    n = 16
    for k in range(n):
        ang = 360.0 * k / n
        z = hz(8.0 - 2.5 * (1 - math.cos(math.radians(ang))) / 2)
        r = 2.3 if k % 2 else 2.0
        m += sphere(on_skull(ang, z, 1.9), (r, r, r * 0.9), 5, 3, HAIR, phase=0.25 * (k % 2))
    return m.jitter(0.2, 21)


def hair_mesh(sex, index):
    """The hair style, or None (shaved), kept out of the body."""
    return clear_torso(_hair_mesh(sex, index), sex)


def _hair_mesh(sex, index):
    if sex == 0:
        return [
            lambda: H.hair(),
            lambda: (cap(front=8.5, back=-4.0, pad=0.9) + cone(on_skull(0, hz(9), 1.0), on_skull(15, hz(7.5), 2.0),
                                                                2.6, 4, HAIR, squash=0.5)).jitter(0.35, 3),
            lambda: (cap(front=8.0, side=-6.0, back=-14.0, pad=1.8, straight_below=-2.0) + parted()).jitter(0.3, 4),
            lambda: crest().jitter(0.25, 6),
            lambda: None,
            topknot,
            dreadlocks,
            wild_mane,
            balding,
            warrior_braid,
        ][index]()
    return [
        lambda: (cap(front=6.5, side=-12.0, back=-26.0, pad=2.0, straight_below=-1.0) + swoop()).jitter(0.3, 7),
        lambda: ponytail(),
        lambda: (cap(front=6.0, side=-8.5, back=-9.5, pad=2.2, straight_below=-1.0) + swoop(False)).jitter(0.25, 8),
        lambda: (cap(front=7.0, back=-4.5, pad=1.6) + sphere((0, -7.5 * HS, SKULL_TOP - 2.5), (5.0, 5.0, 4.6), 7, 4,
                                                              HAIR) + swoop()).jitter(0.25, 9),
        lambda: (cap(front=7.0, back=-5.0, pad=1.6) + braid(-1) + braid(1) + swoop(False)).jitter(0.2, 10),
        pixie,
        twin_buns,
        curls,
        side_swept,
        crown_braid,
    ][index]()


def ponytail():
    m = cap(front=7.0, back=-4.0, pad=1.6) + swoop()
    tie = on_skull(180, hz(5), 1.4)
    m += sphere(tie, (2.4, 2.0, 2.4), 5, 3, TIE)
    m += tube([tie, (0, tie[1] - 4, tie[2] - 4), (0, tie[1] - 5, tie[2] - 13), (0, tie[1] - 3.5, tie[2] - 22)],
              [3.4, 4.0, 3.4, 1.4], 6, HAIR)
    return m.jitter(0.25, 11)
