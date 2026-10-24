"""The goblin's head and hair, as low-poly models (docs/design/races.md): a
bigger, flatter skull with a pointed chin, long pointed ears, a hooked nose,
heavy brows, big yellow eyes and a wide mouth with two tusks. The body, arms
and legs are the human ones (armor fits both): the skin layers are tinted green
in the game (art/style/races.tres) and the goblin's head is drawn a little
bigger than a human's (RaceLook.head_scale).
"""
import math

import human as H
from human import HEAD_Z, HS, hz, on_skull, skull
from mesh import Mesh, box, cone, tube

IRIS = "#e6cf3a"      # fixed colors (not tinted): yellow eyes, ivory tusks, a dark red mouth
TUSK = "#efe6da"
MOUTH = "#4a2226"
TUFT = H.HAIR


def _out(piece, angle, push):
    a = math.radians(angle)
    return piece.move(push * math.sin(a), push * math.cos(a), 0)


def _eyes():
    """Big slanted yellow eyes with a slit pupil, set in under the brows."""
    m = Mesh()
    for side in (-1, 1):
        ang = side * 27
        c = on_skull(ang, hz(0.2), -0.35)
        iris = Mesh.of([((-2.6, 0, 1.0), (2.8, 0, 2.0), (2.2, 0, -1.8)),
                        ((-2.6, 0, 1.0), (2.2, 0, -1.8), (-2.0, 0, -1.7))], IRIS, glow=True)
        pupil = Mesh.of([((0.0, 0.05, 1.8), (0.9, 0.05, 0.0), (0.0, 0.05, -1.6)),
                         ((0.0, 0.05, 1.8), (0.0, 0.05, -1.6), (-0.9, 0.05, 0.0))], H.EYE, glow=True)
        glint = Mesh.of([((-1.6, 0.1, 0.9), (-0.8, 0.1, 0.9), (-1.2, 0.1, 0.2))], "#fbf6e8", glow=True)
        piece = (iris + pupil + glint).scale(side, 1, 1).rot("z", -ang).move(*c)
        m += _out(piece, ang, 0.55)
        # A heavy brow ridge sloping in toward the nose: an angry look.
        b = on_skull(ang, hz(2.9), 0.5)
        brow = box((0, 0, 0), (6.6, 2.4, 2.2), H.SKIN_DARK).rot("y", -side * -22).rot("z", -ang)
        m += _out(brow.move(*b), ang, 0.9)
    return m


def _nose():
    """A big hooked nose: a bridge out and down to a drooping tip, with nostrils."""
    base = on_skull(0, hz(-0.4), 0.2)
    mid = (base[0], base[1] + 3.6, hz(-3.2))
    tip = (base[0], base[1] + 4.6, hz(-5.6))
    m = tube([base, mid, tip], [2.3, 3.0, 2.3], 5, H.SKIN)
    for side in (-1, 1):
        m += box((side * 1.7, tip[1] - 0.3, tip[2] - 0.6), (1.3, 1.4, 1.2), H.SKIN_DARK)
    return m


def _mouth():
    """A wide grim mouth with two tusks up from the jaw."""
    z = hz(-8.4)
    m = _out(box(on_skull(0, z, 0.1), (8.6, 0.9, 1.5), MOUTH), 0, 0.25)
    for side in (-1, 1):
        base = on_skull(side * 12, z - 0.4, 0.5)
        tip = (base[0] + side * 0.2, base[1] + 0.9, base[2] + 5.2)
        m += cone(base, tip, 1.25, 4, TUSK)
    return m


def _ears():
    """Long pointed ears, swept out and up from the sides of the head."""
    m = Mesh()
    for side in (-1, 1):
        base = on_skull(side * 90, hz(-0.8), -0.6)
        tip = (base[0] + side * 15.0, base[1] - 3.5, base[2] + 7.5)
        outer = cone(base, tip, 4.2, 4, H.SKIN, squash=0.3)
        inner_base = (base[0] + side * 1.6, base[1] + 0.5, base[2] - 0.2)
        inner_tip = (tip[0] - side * 1.4, tip[1] + 0.3, tip[2] - 0.8)
        m += outer + cone(inner_base, inner_tip, 2.4, 4, H.SKIN_DARK, squash=0.3)
    return m


def head_mesh():
    """The goblin's head: a bald one is drawn with the tuft (hair_mesh) over it."""
    s = skull(jaw=0.68).scale(1.1, 1.0, 1.0, about=(0, 0, HEAD_Z))
    return s + _eyes() + _nose() + _mouth() + _ears()


def hair_mesh():
    """A sparse tuft of coarse bristles along the crown."""
    m = Mesh()
    spikes = [(0, 11.0, 0.35, 7.0, 2.4), (22, 10.4, 0.5, 6.2, 2.2), (-22, 10.4, 0.5, 6.2, 2.2),
              (160, 9.5, 0.7, 6.8, 2.4), (-160, 9.5, 0.7, 6.8, 2.4), (180, 10.5, 0.55, 7.4, 2.6),
              (55, 8.8, 0.8, 5.0, 2.0), (-55, 8.8, 0.8, 5.0, 2.0), (130, 9.0, 0.8, 5.8, 2.2),
              (-130, 9.0, 0.8, 5.8, 2.2)]
    for ang, z, out, length, r in spikes:
        base = on_skull(ang, hz(z), 0.3)
        a = math.radians(ang)
        d = (math.sin(a) * out, math.cos(a) * out - 0.2, 1.0 - out * 0.5)
        norm = math.sqrt(sum(v * v for v in d))
        tip = tuple(base[k] + d[k] / norm * length for k in range(3))
        m += cone(base, tip, r, 4, TUFT, phase=0.5)
    return m.jitter(0.3, 4)
