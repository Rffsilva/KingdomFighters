"""The gods' armor (art pass 2026-11-07, Ricardo: gods "more epic"): four pieces on the humans' sprite contract,
drawn on the god's body and bigger for a god (the unit's size).

  skrabba_*  Skrabba, the Hoard Mother, a being from outside her race: a porcelain egg for a face with one gold
             eye, a plain bell of void cloth, and the Vault, a gold stone of eight faces hanging over her head

armor.py merges SETS from here.
"""
import math

from boss_armor import *  # noqa: F401,F403 (the helpers, the shapes and the colors)
from boss_armor import BELLY, belly_at, bfront, belly_band, gsk, wide_ring, ragged_skirt, strip


def glowing(mesh):
    mesh.glow[:] = True
    return mesh


GOLD = "#e3b44c"
GOLD_DARK = "#9b7428"
GOLD_LIGHT = "#f6d97a"
PORCELAIN = "#efe6d2"
PORCELAIN_DARK = "#c9bca2"
VOID = "#2a2140"
VOID_MID = "#3d3160"
VOID_LIGHT = "#5b4c86"


def _head_box():
    """The goblin head's middle, half depth and brow height, for a shape that covers all of it."""
    f, b = gsk(0, hz(4.6), 0.0), gsk(180, hz(4.6), 0.0)
    return (f[1] + b[1]) / 2.0, abs(f[1] - b[1]) / 2.0, f[2]


def _stone(c, rad, up, down, color, light):
    """A stone of eight faces, point up and point down."""
    m = column([(c[2], rad, rad, c[0], c[1]), (c[2] + up, 0.2, 0.2, c[0], c[1])], 4, light)
    m += column([(c[2] - down, 0.2, 0.2, c[0], c[1]), (c[2], rad, rad, c[0], c[1])], 4, color)
    return m


def skrabba_crown():
    """A being from outside her race (Ricardo, 2026-11-11): no crown, a smooth porcelain egg where a face should
    be, one gold eye in it."""
    cy, half, cz = _head_box()
    m = sphere((0, cy + 0.6, cz - 5.0), (half * 1.1 + 5.4, half + 4.6, 19.0), 10, 6, PORCELAIN)
    m += sphere((0, cy + half + 4.2, cz - 5.0), (3.6, 1.2, 3.6), 8, 3, GOLD_DARK)
    m += glowing(sphere((0, cy + half + 4.9, cz - 5.0), (2.3, 1.0, 2.3), 8, 3, GOLD_LIGHT))
    return m


def skrabba_gown():
    """A plain bell of void cloth with a gold collar, and the Vault: a gold stone of eight faces hanging over her
    head, with the last things she took still drifting up into it."""
    m = column(BELLY, 9, VOID)
    m += column([(HIP_Z + 2, 15.4, 11.8, 0, 1.4), (30.5, 18.6, 14.6, 0, 2.6)], 9, VOID_MID)
    m += belly_band(HIP_Z + 0.4, HIP_Z + 2.6, 1.0, GOLD_DARK)
    m += column([(SHOULDER_Z - 0.5, 17.4, 10.4, 0, 0.3), (SHOULDER_Z + 4.0, 12.6, 8.2, 0, 0)], 10, GOLD)
    m += glowing(box(bfront(40.0, 1.0), (1.6, 0.8, 20.0), GOLD_LIGHT))
    cy, _half, cz = _head_box()
    m += _stone((0, cy, cz + 76.0), 21.0, 34.0, 52.0, GOLD, GOLD_LIGHT)
    m += glowing(_stone((0, cy, cz + 20.0), 2.6, 4.0, 6.0, GOLD_LIGHT, GOLD_LIGHT))
    m += _stone((-31.0, -6.0, SHOULDER_Z + 10.0), 5.0, 8.0, 12.0, GOLD, GOLD_LIGHT)
    m += _stone((29.0, -8.0, SHOULDER_Z + 28.0), 3.8, 6.0, 9.0, GOLD, GOLD_LIGHT)
    m += _stone((37.0, -4.0, SHOULDER_Z - 8.0), 2.8, 4.5, 7.0, GOLD_DARK, GOLD)
    return m


def skrabba_gloves():
    m = arm_sleeve(VOID, (6.6, 5.8))
    m += forearm(VOID_MID, (6.2, 5.8))
    m += cuff(-12.4, 6.6, GOLD, 3.0, 1.2)
    m += fist(PORCELAIN_DARK, 1.9)
    return m


def skrabba_skirt(frame):
    """The bell goes on to the ground: void cloth with a gold hem, nothing else."""
    def per_leg(side):
        thigh = thigh_tube(side, 7.2, 6.2, VOID, z0=HIP_Z - 4.0, z1=KNEE_Z + 2.0)
        shin = shin_tube(side, 5.6, 5.0, VOID_MID)
        return thigh, shin, None
    hips = H.pelvis(VOID, 1.4)
    hips += column([(KNEE_Z - 9.0, 20.0, 16.0, 0, 0.3), (KNEE_Z - 6.5, 19.4, 15.5, 0, 0.3)], 12, GOLD)
    hips += column([(KNEE_Z - 6.5, 19.2, 15.4, 0, 0.3), (HIP_Z + 3.0, 13.8, 10.4, 0, 0.3)], 12, VOID_MID)
    return legs_piece(frame, per_leg, hips)


SETS = {
    "skrabba": {"helm": ("skrabba_crown", skrabba_crown), "chest": ("skrabba_gown", skrabba_gown),
                "gloves": ("skrabba_gloves", skrabba_gloves), "pants": ("skrabba_skirt", skrabba_skirt)},
}

DYES = {}
HIDE_HAIR = []
