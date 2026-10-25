"""Menu glyphs as low-poly models (docs/design/item-icons.md, stage 4): one
small emblem per main menu entry (crossed swords for Battle, a castle for the
Kingdom, a globe for Online, a cog for Settings, a book for Info, ...), in the
menu's gold and bone. Modeled flat in the x (right) and z (up) plane like the
Skill glyphs, rendered by tools/gen_item_icons.py to art/icons/menu/<key>.png.
"""
import math

from mesh import Mesh
from skill_glyphs import band, disc, polar, poly, ring_, rod, spike, star

BONE = "#f1e6c8"
GOLD = "#d9b04c"
DEEP = "#8a6a2c"
STONE = "#a79c88"


def _crossed(angle):
    """A sword pointing up, tilted by `angle` degrees."""
    blade = poly([(-2.6, -2), (2.6, -2), (2.6, 17), (0, 22), (-2.6, 17)], BONE, 3.0, 0.3)
    guard = poly([(-7, -3.5), (7, -3.5), (7, -0.5), (-7, -0.5)], GOLD, 3.4, 0.2)
    grip = poly([(-1.6, -3.5), (1.6, -3.5), (1.6, -11), (-1.6, -11)], DEEP, 3.0, 0.1)
    pommel = disc(2.6, GOLD, at=(0, -12.5), n=6)
    return (blade + guard + grip + pommel).rot("y", -angle)


def m_battle():
    return _crossed(38) + _crossed(-38)


def m_kingdom():
    wall = poly([(-17, -15), (17, -15), (17, 5), (-17, 5)], STONE, 4.0, 0.15)
    for x in (-17, -8, 1, 10):
        wall += poly([(x, 5), (x + 7, 5), (x + 7, 11), (x, 11)], STONE, 4.0, 0.15)
    tower = poly([(-5, 5), (5, 5), (5, 17), (-5, 17)], BONE, 4.5, 0.15)
    top = poly([(-7, 17), (0, 24), (7, 17)], GOLD, 4.5, 0.2)
    door = poly([(-4, -15), (4, -15), (4, -3), (0, 0), (-4, -3)], DEEP, 5.0, 0.2)
    return wall + tower + top + door


def m_online():
    m = disc(17, "#5c6f8c", n=16) + ring_(17, 3.4, BONE, n=14)
    m += ring_(16.5, 2.4, GOLD, n=12).scale(0.45, 1.0, 1.0).move(0, 3, 0)
    m += rod((-17, 0), (17, 0), 2.4, GOLD, 4.4)
    for dz, w in ((-9, 14.2), (9, 14.2)):
        m += rod((-w, dz), (w, dz), 2.0, GOLD, 4.4)
    return m


def m_settings():
    teeth = []
    for k in range(16):
        r = 19 if k % 2 == 0 else 14
        teeth.append(polar(0, 0, r, 360 * k / 16 - 11))
        teeth.append(polar(0, 0, r, 360 * k / 16 + 11))
    # A cog: toothed rim, then a dark hole.
    pts = []
    for k in range(8):
        a = 45 * k
        pts += [polar(0, 0, 14, a - 9), polar(0, 0, 19, a - 6), polar(0, 0, 19, a + 6), polar(0, 0, 14, a + 9)]
    return poly(pts, GOLD, 5.0, 0.2) + disc(6, DEEP, n=8).move(0, 3, 0) + disc(2.6, BONE, n=6).move(0, 5, 0)


def m_info():
    left = poly([(-18, 12), (-1, 15), (-1, -13), (-18, -10)], BONE, 3.4, 0.15)
    right = poly([(1, 15), (18, 12), (18, -10), (1, -13)], BONE, 3.4, 0.15)
    spine = rod((0, 15), (0, -13), 2.4, DEEP, 4.0)
    m = left + right + spine
    for z in (7, 2, -3):
        m += rod((-15, z + 1), (-4, z + 2.4), 1.6, STONE, 4.4) + rod((4, z + 2.4), (15, z + 1), 1.6, STONE, 4.4)
    return m


def m_tutorial():
    page = poly([(-12, -16), (12, -16), (12, 14), (-12, 14)], BONE, 3.4, 0.15)
    roll_top = disc(5, GOLD, at=(0, 15), n=8) if False else poly([(-14, 13), (14, 13), (14, 19), (-14, 19)], GOLD, 4.2, 0.2)
    roll_bottom = poly([(-14, -19), (14, -19), (14, -13), (-14, -13)], GOLD, 4.2, 0.2)
    m = page + roll_top + roll_bottom
    for z in (8, 2, -4):
        m += rod((-8, z), (8, z), 1.8, DEEP, 4.4)
    return m


def m_training():
    m = ring_(17, 3.2, BONE, n=14) + ring_(10, 3.0, GOLD, n=12) + disc(4, BONE, n=7)
    return m + spike((15, 15), (2, 2), 4.0, STONE)


def m_versus():
    left = poly([(-19, 0), (-9, 10), (-3, 10), (-8, 0), (-3, -10), (-9, -10)], BONE, 4.0, 0.25)
    right = poly([(19, 0), (9, 10), (3, 10), (8, 0), (3, -10), (9, -10)], GOLD, 4.0, 0.25)
    return left + right + star(4, 7, 2.6, BONE, glow=True, thick=4.0)


def m_online_versus():
    return m_online() + star(4, 8, 3, BONE, at=(11, 11), glow=True, thick=4.0)


def m_back():
    return poly([(-17, 0), (-3, 13), (-3, 5), (17, 5), (17, -5), (-3, -5), (-3, -13)], GOLD, 4.2, 0.25)


MENU_GLYPHS = {name[2:]: fn for name, fn in globals().items() if name.startswith("m_")}
