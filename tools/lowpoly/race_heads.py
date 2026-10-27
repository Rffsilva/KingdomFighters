"""The heads of the four races of the Warcamp, the Troll Caverns, the Ember Forge and the
Dragon's Roost (docs/design/races.md): each a low-poly head and a "hair" piece (a
topknot, tufts, horns, a crest) on the humans' body, built like goblin.py. The skin pieces
use H.SKIN and are tinted in the game (art/style/races.tres, RaceLook); horns, tusks, eyes
and teeth use fixed colors.

  orc        a heavy square jaw, two big lower tusks, small red eyes, a flat nose, a topknot
  troll      a huge brow and a lumpy nose, tiny eyes, big ears, a heavy underbite, bristles
  demon      a narrow face, glowing orange eyes, swept-back horns, pointed ears, a fanged grin
  dragonkin  a long snout with nostrils, slit gold eyes, a spined crest and back-swept horns
"""
import math

import human as H
from human import HEAD_Z, HS, hz, on_skull, skull
from mesh import Mesh, box, cone, sphere, tube

TUSK = "#efe6da"
MOUTH = "#3c1c20"
HORN = "#2c2326"
HORN_LIGHT = "#5a4a48"
IRIS_RED = "#d83a2a"
IRIS_GOLD = "#f0c43a"
IRIS_EMBER = "#ff9a2a"
CREST_RED = "#a82a24"
CREST_GOLD = "#c89a30"
BRISTLE = H.HAIR


def _out(piece, angle, push):
    a = math.radians(angle)
    return piece.move(push * math.sin(a), push * math.cos(a), 0)


def _eye_pair(dz, ang, size, iris, slit=False, tilt=0.0, glow=True):
    """A pair of eyes on the skull: `size` wide, round or with a slit pupil."""
    m = Mesh()
    for side in (-1, 1):
        c = on_skull(side * ang, hz(dz), -0.3)
        w, h = size, size * 0.7
        iris_mesh = Mesh.of([((-w, 0, h * 0.4 + tilt), (w, 0, h * 0.8 - tilt), (w * 0.8, 0, -h)),
                             ((-w, 0, h * 0.4 + tilt), (w * 0.8, 0, -h), (-w * 0.8, 0, -h * 0.8))], iris, glow=glow)
        pupil_w = 0.45 if slit else 0.9
        pupil = Mesh.of([((0.0, 0.05, h * 0.9), (pupil_w, 0.05, 0.0), (0.0, 0.05, -h * 0.9)),
                         ((0.0, 0.05, h * 0.9), (0.0, 0.05, -h * 0.9), (-pupil_w, 0.05, 0.0))], H.EYE, glow=True)
        piece = (iris_mesh + pupil).scale(side, 1, 1).rot("z", -side * ang).move(*c)
        m += _out(piece, side * ang, 0.55)
    return m


def _brow(dz, ang, w, h, slant, color=H.SKIN_DARK, push=0.9):
    m = Mesh()
    for side in (-1, 1):
        b = on_skull(side * ang, hz(dz), 0.5)
        brow = box((0, 0, 0), (w, 2.4, h), color).rot("y", -side * -slant).rot("z", -side * ang)
        m += _out(brow.move(*b), side * ang, push)
    return m


def _horn(base, tip, r, color, bend=(0.0, 0.0, 0.0), n=5):
    b = base
    t = tip
    mid = tuple((b[i] + t[i]) / 2 + bend[i] for i in range(3))
    q1 = tuple(b[i] + (mid[i] - b[i]) * 0.9 for i in range(3))
    q3 = tuple(mid[i] + (t[i] - mid[i]) * 0.9 for i in range(3))
    return tube([b, q1, q3, t], [r, r * 0.8, r * 0.45, 0.0], n, color)


def _ears(length, droop, up, r, inner=True):
    m = Mesh()
    for side in (-1, 1):
        base = on_skull(side * 90, hz(-0.8), -0.6)
        tip = (base[0] + side * length, base[1] - droop, base[2] + up)
        m += cone(base, tip, r, 4, H.SKIN, squash=0.3)
        if inner:
            m += cone((base[0] + side * 1.4, base[1] + 0.5, base[2] - 0.2), (tip[0] - side * 1.2, tip[1] + 0.3, tip[2] - 0.8),
                      r * 0.55, 4, H.SKIN_DARK, squash=0.3)
    return m


# --- Orc ---

def orc_head():
    s = skull(jaw=1.12).scale(1.08, 1.0, 0.98, about=(0, 0, HEAD_Z))
    m = s + _eye_pair(0.4, 26, 1.7, IRIS_RED, tilt=0.4) + _brow(2.4, 26, 6.4, 2.6, 14)
    # A flat nose with wide nostrils.
    base = on_skull(0, hz(-0.6), 0.1)
    m += box((base[0], base[1] + 2.2, hz(-2.2)), (4.4, 3.2, 3.4), H.SKIN, top_scale=(0.8, 0.8))
    for side in (-1, 1):
        m += box((side * 1.8, base[1] + 3.6, hz(-3.4)), (1.5, 1.4, 1.2), H.SKIN_DARK)
    # A wide, set mouth with two big tusks coming up from the lower jaw.
    z = hz(-8.0)
    m += _out(box(on_skull(0, z, 0.1), (9.0, 0.9, 1.5), MOUTH), 0, 0.25)
    for side in (-1, 1):
        b = on_skull(side * 15, z - 0.2, 0.6)
        m += cone(b, (b[0] + side * 0.4, b[1] + 1.8, b[2] + 6.6), 1.7, 4, TUSK)
    m += _ears(4.0, 1.0, 3.0, 3.2)
    return m


def orc_hair():
    """A topknot: a tight tail of coarse hair tied up on the crown, and a shaved side."""
    m = Mesh()
    base = on_skull(180, hz(10.0), 0.2)
    m += tube([(0, base[1] + 0.8, hz(10.2)), (0, base[1] - 1.6, hz(14.6)), (0, base[1] - 5.2, hz(15.4)),
               (0, base[1] - 7.6, hz(12.2))], [2.6, 2.4, 2.0, 0.6], 5, BRISTLE)
    m += tube([(-2.2, base[1] + 1.0, hz(10.0)), (-2.2, base[1] + 1.0, hz(10.8))], [3.0, 3.0], 5, "#8a5a34")
    for k, a in enumerate((-70, -35, 35, 70)):
        b = on_skull(a, hz(9.4), 0.3)
        m += cone(b, (b[0] * 1.15, b[1] * 1.1 - 0.8, b[2] + 3.4), 1.4, 4, BRISTLE)
    return m


# --- Troll ---

def troll_head():
    s = skull(jaw=1.0).scale(1.12, 1.06, 0.95, about=(0, 0, HEAD_Z))
    m = s + _eye_pair(0.9, 22, 1.2, "#e6d63a", glow=False)
    # A huge lumpy brow, shadowing the small eyes.
    m += _brow(2.6, 22, 8.4, 3.4, 8, color=H.SKIN_DARK, push=1.3)
    m += _brow(3.6, 6, 7.0, 2.6, 0, color=H.SKIN, push=1.0)
    # A long, big-lumped nose.
    base = on_skull(0, hz(-0.2), 0.2)
    m += tube([base, (base[0], base[1] + 3.6, hz(-2.6)), (base[0], base[1] + 5.4, hz(-6.2))], [2.8, 3.8, 3.2], 5, H.SKIN)
    m += sphere((base[0], base[1] + 5.4, hz(-6.6)), (3.4, 3.0, 3.0), 5, 3, H.SKIN_DARK)
    # A heavy underbite: the lower jaw sticks out, two blunt teeth up from it.
    z = hz(-8.6)
    m += _out(box(on_skull(0, z, 0.1), (8.6, 1.0, 1.7), MOUTH), 0, 0.3)
    m += _out(box(on_skull(0, z - 1.6, 0.1), (9.6, 2.6, 2.6), H.SKIN_DARK), 0, 0.6)
    for side in (-1, 1):
        b = on_skull(side * 11, z - 0.4, 0.6)
        m += cone(b, (b[0], b[1] + 0.8, b[2] + 4.2), 1.7, 4, TUSK)
    m += _ears(9.0, 3.0, 1.0, 5.4)
    # Warts.
    for ang, dz in ((50, 3.0), (-40, 5.0), (30, -3.0)):
        m += sphere(on_skull(ang, hz(dz), 0.3), (1.0, 1.0, 1.0), 4, 2, H.SKIN_DARK)
    return m


def troll_hair():
    """A few coarse bristles and a mossy tuft."""
    m = Mesh()
    for ang, z, ln in ((0, 11.0, 5.0), (40, 10.0, 4.4), (-40, 10.0, 4.4), (150, 9.4, 5.4), (-150, 9.4, 5.4), (180, 10.4, 6.0)):
        b = on_skull(ang, hz(z), 0.3)
        a = math.radians(ang)
        m += cone(b, (b[0] + math.sin(a) * 1.6, b[1] + math.cos(a) * 1.6, b[2] + ln), 1.5, 4, BRISTLE)
    m += sphere(on_skull(180, hz(7.0), 0.8), (5.0, 3.0, 3.2), 5, 3, "#5f8c3a")
    return m


# --- Demon ---

def demon_head():
    s = skull(jaw=0.62).scale(0.98, 0.98, 1.04, about=(0, 0, HEAD_Z))
    m = s + _eye_pair(0.3, 27, 2.0, IRIS_EMBER, slit=True, tilt=0.8) + _brow(2.6, 27, 6.6, 2.0, 24, push=0.8)
    # A thin nose and a wide fanged grin.
    base = on_skull(0, hz(-0.4), 0.2)
    m += tube([base, (base[0], base[1] + 2.4, hz(-3.0)), (base[0], base[1] + 2.6, hz(-5.0))], [1.6, 1.6, 1.2], 4, H.SKIN)
    z = hz(-8.2)
    m += _out(box(on_skull(0, z, 0.1), (8.0, 0.9, 1.4), MOUTH), 0, 0.25)
    for side in (-2, -1, 1, 2):
        b = on_skull(side * 8, z + 0.2, 0.4)
        m += cone((b[0], b[1], b[2] + 0.4), (b[0], b[1] + 0.3, b[2] - 2.4), 0.8, 3, TUSK)
    m += _ears(11.0, 2.6, 8.0, 3.6)
    return m


def demon_hair():
    """Two big swept-back horns and a row of small spines down the crown."""
    m = Mesh()
    for side in (-1, 1):
        b = on_skull(side * 52, hz(8.2), 0.4)
        m += _horn(b, (b[0] + side * 5.0, b[1] - 7.0, b[2] + 16.0), 3.2, HORN, bend=(side * 5.0, -1.0, 1.0))
        m += cone((b[0], b[1], b[2] - 0.4), (b[0] + side * 3.0, b[1] - 2.0, b[2] + 3.0), 4.2, 5, HORN_LIGHT)
    for k in range(4):
        b = on_skull(180, hz(10.2 - k * 1.8), 0.3)
        m += cone(b, (b[0], b[1] - 2.8, b[2] + 4.0 - k * 0.5), 1.3, 4, CREST_RED)
    return m


# --- Dragonkin ---

def dragonkin_head():
    s = skull(jaw=0.7).scale(0.92, 1.0, 0.94, about=(0, 0, HEAD_Z))
    m = s
    # A long snout from the face: a tapering wedge with two nostrils and a toothy lower jaw.
    base = on_skull(0, hz(-1.2), 0.0)
    m += tube([(0, base[1] - 1.0, hz(-1.0)), (0, base[1] + 4.0, hz(-2.2)), (0, base[1] + 8.6, hz(-3.8))],
              [4.4, 3.6, 2.6], 5, H.SKIN)
    m += box((0, base[1] + 5.0, hz(-6.2)), (5.0, 8.0, 2.2), H.SKIN_DARK, top_scale=(0.8, 0.8))
    for side in (-1, 1):
        m += box((side * 1.4, base[1] + 9.6, hz(-3.0)), (1.1, 1.2, 1.0), H.EYE)
        t = (side * 2.2, base[1] + 2.0, hz(-5.2))
        m += cone(t, (t[0], t[1] + 0.4, t[2] + 2.6), 0.8, 3, TUSK)
    # Slit gold eyes, set on the sides, under a ridge.
    m += _eye_pair(1.6, 34, 1.6, IRIS_GOLD, slit=True) + _brow(3.2, 34, 5.4, 2.0, 18, push=1.0)
    # Small ear fins.
    m += _ears(5.0, 1.0, 5.0, 2.6, inner=False)
    return m


def dragonkin_hair():
    """A spined crest from the brow to the nape and two back-swept horns."""
    m = Mesh()
    for k in range(6):
        b = on_skull(0 if k < 2 else 180, hz(9.4 + (0.6 * k if k < 2 else -(k - 2) * 1.4)), 0.3)
        m += cone(b, (b[0], b[1] + (1.4 if k < 2 else -3.4), b[2] + 5.2 - abs(k - 2) * 0.6), 1.7, 4, CREST_GOLD if k % 2 else CREST_RED)
    for side in (-1, 1):
        b = on_skull(side * 42, hz(7.4), 0.4)
        m += _horn(b, (b[0] + side * 3.4, b[1] - 8.0, b[2] + 9.0), 2.5, CREST_GOLD, bend=(side * 2.6, -1.0, 2.0))
    return m


HEADS = {
    "orc": (orc_head, orc_hair),
    "troll": (troll_head, troll_hair),
    "demon": (demon_head, demon_hair),
    "dragonkin": (dragonkin_head, dragonkin_hair),
}
