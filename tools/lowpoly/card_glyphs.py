"""Survivor mode run-level card glyphs (docs/design/survivors.md, item-icons.md).

One glyph per kind of card that has no picture of its own: an Empower card
gets the glyph of its star chart axis (`axis_<axis>`, the axes of
SurvivorCards.EMPOWER), a boon its own (`boon_<id>`, SurvivorCards.BOONS),
plus Magnet and the Health stat. Upgrade and Evolve cards show their Skill's
own icon with a corner mark (`mark_up`, `mark_evolve`) laid on by the game.

Like the Skill and status glyphs they are greys modeled flat in x (right) and
z (up): the game recolors them (CardIcons, art/ui/skill_icon.gdshader's ramp)
so the same file can take any color. One bold idea each, readable at 32 px.
tools/gen_item_icons.py renders them to art/icons/cards/<key>.png.
"""
import math

from mesh import Mesh
from skill_glyphs import CORE, DARK, LIGHT, MID, band, disc, poly, polar, ring_, rod, spike, star, turned


def _chevron(x, z, w, h, thick, color=LIGHT, depth=6.0):
    """A '>' pointing right with its tip at (x + w, z), built of two bars."""
    return rod((x, z + h), (x + w, z), thick, color, depth) + rod((x + w, z), (x, z - h), thick, color, depth) + \
        poly([polar(x + w, z, thick * 0.55, a) for a in range(0, 360, 60)], color, depth, 0.2)


def _up_chevron(x, z, w, h, thick, color=LIGHT, depth=6.0):
    """A '^' with its tip at (x, z + h)."""
    return turned(_chevron(-h, 0, h, w, thick, color, depth), 90).move(x, 0, z)


# --- Empower: one per axis of the Skill star chart ---

def a_damage():
    """Power: a broad blade, point up, striking a burst."""
    m = poly([(-6, -6), (6, -6), (6, 12), (0, 22), (-6, 12)], LIGHT, 5.0, 0.35)
    m += poly([(-1.4, -4), (1.4, -4), (1.4, 14), (0, 18), (-1.4, 14)], CORE, 5.8, 0.2)
    m += rod((-13, -7), (13, -7), 4.6, MID, 5.6)
    m += rod((0, -8), (0, -17), 4.4, DARK, 5.0) + disc(3.8, MID, at=(0, -19), n=6)
    return turned(m, -40) + star(6, 8, 3.2, CORE, at=(16, 16), glow=True, rot=0.0)


def a_cast():
    """Haste: a stopwatch with speed streaks behind it."""
    m = ring_(12, 3.4, LIGHT, n=14).move(5, 0, -2)
    m += rod((5, 10), (5, 15), 4.6, MID, 4.0) + rod((1, 16.5), (9, 16.5), 3.0, MID, 4.0)
    m += rod((5, -2), (5, 6), 2.8, CORE, 4.4) + rod((5, -2), (11, -5), 2.8, CORE, 4.4) + disc(2.4, DARK, at=(5, -2), n=6)
    for z, w in ((6, 9), (-2, 12), (-10, 8)):
        m += rod((-9 - w, z), (-9, z), 2.6, MID, 3.0)
    return m


def a_range():
    """Reach: a long arrow out to a far mark."""
    m = rod((-20, -10), (-20, 10), 5.0, MID, 4.0)
    m += rod((-20, 0), (6, 0), 6.0, LIGHT, 4.0) + spike((4, 0), (18, 0), 17, LIGHT, 5.0)
    return m + rod((22, -12), (22, 12), 4.0, CORE, 4.0)


def a_area():
    """Spread: four arrows pushing out from a center."""
    m = disc(4.4, CORE, n=8, glow=True)
    for k in range(4):
        a = 45 + 90 * k
        m += rod(polar(0, 0, 6, a), polar(0, 0, 13, a), 3.6, MID, 4.0)
        m += spike(polar(0, 0, 11, a), polar(0, 0, 21, a), 10, LIGHT, 5.0)
    return m


def a_hitstun():
    """Stagger: stars circling a dazed head's orbit."""
    m = ring_(16, 2.4, MID, n=16).scale(1.0, 1.0, 0.42).move(0, -2, -2)
    for x, z, r in ((-15, -1, 6.5), (2, -9, 8.5), (15, -1, 6.5)):
        m += star(5, r, r * 0.45, LIGHT, at=(x, z), rot=90.0, thick=5.0)
    return m + star(4, 4, 1.4, CORE, at=(0, 12), glow=True) + star(4, 3, 1.1, CORE, at=(-9, 15), glow=True)


def a_poise():
    """Breaker: a shield split in two, the halves knocked apart."""
    crack = [(1, 14), (-3, 6), (2, 0), (-2, -8), (0, -16)]
    left = poly([(-14, 14)] + crack + [(-14, 0)], LIGHT, 5.0, 0.25)
    right = poly(list(reversed(crack)) + [(14, 0), (14, 14)], MID, 5.0, 0.25)
    m = turned(left, 8).move(-4, 0, 0) + turned(right, -8).move(4, 0, 0)
    return m + star(4, 6, 1.8, CORE, at=(0, 20), glow=True)


def a_duration():
    """Lingering: an hourglass with sand still to fall."""
    m = rod((-12, 18), (12, 18), 3.6, MID, 5.0) + rod((-12, -18), (12, -18), 3.6, MID, 5.0)
    m += poly([(-10, 16), (10, 16), (1.6, 0), (-1.6, 0)], LIGHT, 4.0, 0.25)
    m += poly([(-1.6, 0), (1.6, 0), (10, -16), (-10, -16)], LIGHT, 4.0, 0.25)
    m += poly([(-5, 8), (5, 8), (1, 2), (-1, 2)], CORE, 5.0, 0.2, glow=True)
    return m + poly([(-1, -10), (1, -10), (7, -15), (-7, -15)], CORE, 5.0, 0.2, glow=True)


def a_knock():
    """Impact: a blow's burst and the arc it throws the target along."""
    m = star(7, 10, 4.2, LIGHT, at=(-13, -8), rot=10.0)
    m += disc(3.4, CORE, glow=True, at=(-13, -8), n=6)
    m += band(14, 19, 25, 160, MID, 9, 4.0, at=(2, -10))
    tip = polar(2, -10, 16.5, 25)
    return m + spike((tip[0] - 4.5, tip[1] + 2), (tip[0] + 5, tip[1] - 9), 13, CORE, 5.0)


def a_cost():
    """Efficient: a drop of Mana with a minus cut into it."""
    m = poly([(0, 20), (9, 5), (11, -3), (7, -12), (0, -15), (-7, -12), (-11, -3), (-9, 5)], LIGHT, 5.0, 0.3)
    return m + poly([(-8, -5.5), (8, -5.5), (8, 1.5), (-8, 1.5)], DARK, 2.0, 0.0).move(0, 3.6, 0)


def a_heal():
    """Vital: the cross of healing in a burst of light."""
    m = Mesh()
    for k in range(8):
        a = 22.5 + 45 * k
        m += spike(polar(0, 0, 13, a), polar(0, 0, 21, a), 5.0, MID, 3.0)
    m += poly([(-4, -14), (4, -14), (4, -4), (14, -4), (14, 4), (4, 4), (4, 14), (-4, 14), (-4, 4), (-14, 4), (-14, -4), (-4, -4)],
              LIGHT, 5.0, 0.3)
    return m + disc(3.0, CORE, glow=True, n=6)


# --- Run boons, Magnet, the Health stat ---

def b_speed():
    """Fleet Foot: a winged boot."""
    m = poly([(-8, 16), (3, 16), (4, -4), (-8, -4)], LIGHT, 5.0, 0.25)
    m += poly([(-8, -4), (4, -4), (13, -6), (17, -10), (16, -15), (-8, -15)], LIGHT, 5.0, 0.25)
    m += rod((-9, 13), (4, 13), 3.4, MID, 5.6) + rod((-9, -13), (17, -13), 2.6, DARK, 5.6)
    for k, (z, ln, rise) in enumerate(((10, 17, 9), (4, 15, 5), (-2, 11, 2))):
        m += poly([(-7, z - 2.6), (-7, z + 2.6), (-7 - ln, z + rise + 2), (-7 - ln * 0.8, z + rise - 2.4)],
                  CORE if k == 0 else MID, 4.0, 0.2)
    return m.move(4, 0, 0)


def b_area():
    """Broad Strokes: a wide ring and the radius that grows it."""
    m = Mesh()
    for k in range(10):
        m += band(16, 20, 36 * k + 6, 36 * k + 28, LIGHT, 3, 4.0)
    m += disc(3.6, CORE, glow=True, n=6)
    return m + rod((0, 0), polar(0, 0, 10, 35), 3.4, MID, 4.0) + spike(polar(0, 0, 8, 35), polar(0, 0, 15, 35), 8, CORE, 4.0)


def b_recovery():
    """Quickening: a gauge of rising bars and a spark of power."""
    m = Mesh()
    for k, h in enumerate((10, 18, 26)):
        x = -13 + 10 * k
        m += poly([(x - 3.6, -14), (x + 3.6, -14), (x + 3.6, -14 + h), (x - 3.6, -14 + h)], (MID, LIGHT, CORE)[k], 5.0, 0.25)
    return m + star(4, 8, 2.4, CORE, at=(-11, 10), glow=True, rot=45.0)


def b_magnet():
    """Magnet: a horseshoe magnet pulling shards in."""
    m = band(7, 15, 180, 360, LIGHT, 8, 5.0, at=(0, 2))
    m += poly([(-15, 2), (-7, 2), (-7, 14), (-15, 14)], LIGHT, 5.0, 0.2)
    m += poly([(7, 2), (15, 2), (15, 14), (7, 14)], LIGHT, 5.0, 0.2)
    m += poly([(-15, 14), (-7, 14), (-7, 19), (-15, 19)], CORE, 5.6, 0.2, glow=True)
    m += poly([(7, 14), (15, 14), (15, 19), (7, 19)], CORE, 5.6, 0.2, glow=True)
    return m


def b_health():
    """The Health stat: a heart."""
    return poly([(0, -16), (-15, 0), (-15, 8), (-9, 14), (-3, 13), (0, 8), (3, 13), (9, 14), (15, 8), (15, 0)], LIGHT, 6.0, 0.35) + \
        disc(3.0, CORE, glow=True, n=6, at=(-7, 7))


# --- Corner marks for Skill cards ---

def m_point():
    """A Skill point (a tree node's point): a cut diamond with a bright heart."""
    m = poly([(0, 20), (14, 0), (0, -20), (-14, 0)], LIGHT, 6.0, 0.35)
    m += poly([(0, 11), (7, 0), (0, -11), (-7, 0)], CORE, 7.0, 0.2, glow=True)
    return m + rod((-14, 0), (14, 0), 2.4, MID, 6.4)


def m_up():
    """Upgrade: a bold double chevron up."""
    return _up_chevron(0, 2, 14, 10, 6.0, CORE, 6.0) + _up_chevron(0, -10, 14, 10, 6.0, LIGHT, 6.0)


def m_evolve():
    """Evolve: a crown."""
    m = poly([(-16, -10), (16, -10), (17, 12), (8, 2), (0, 15), (-8, 2), (-17, 12)], LIGHT, 6.0, 0.25)
    m += rod((-16, -12), (16, -12), 4.0, MID, 6.4)
    for x, z in ((-17, 13), (0, 16), (17, 13)):
        m += disc(3.2, CORE, glow=True, at=(x, z), n=6)
    return m


CARD_GLYPHS = {}
CARD_GLYPHS.update({"axis_" + n[2:]: f for n, f in list(globals().items()) if n.startswith("a_") and callable(f)})
CARD_GLYPHS.update({"boon_" + n[2:]: f for n, f in list(globals().items())
                    if n.startswith("b_") and n[2:] in ("speed", "area", "recovery") and callable(f)})
CARD_GLYPHS.update({"skill_point": m_point, "magnet": b_magnet, "stat_health": b_health, "mark_up": m_up, "mark_evolve": m_evolve})
