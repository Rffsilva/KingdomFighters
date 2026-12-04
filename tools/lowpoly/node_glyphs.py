"""Skill tree node glyphs (docs/design/skill-upgrades.md, item-icons.md).

A tree node has no art of its own: it shows the glyph of what it does. Most
nodes reuse a glyph that exists (a Skill effect shape, a status, a star chart
axis from the Survivor cards); the ones here are the capstone mechanics that
had no picture yet (cast at once, a second cast, a trap, a guard, a summon...).

Greys modeled flat in x (right) and z (up) like the other glyphs: the game
recolors them (TreeIcons: a capstone in its play style's color, a plain node
in its Skill's element). One bold idea each, readable at 32 px.
tools/gen_item_icons.py renders them to art/icons/nodes/<key>.png.
"""
from skill_glyphs import CORE, DARK, LIGHT, MID, band, disc, poly, polar, ring_, rod, spike, star, turned


def _arrow(p0, p1, w=5.0, head=13, color=LIGHT, thick=4.0):
    """A straight arrow from p0 to p1."""
    dx, dz = p1[0] - p0[0], p1[1] - p0[1]
    length = max((dx * dx + dz * dz) ** 0.5, 0.001)
    ux, uz = dx / length, dz / length
    neck = (p1[0] - ux * head * 0.8, p1[1] - uz * head * 0.8)
    return rod(p0, neck, w, color, thick) + spike(neck, p1, head, color, thick + 0.6)


def n_instant():
    """No cast bar: a lightning bolt."""
    m = poly([(4, 23), (-11, 1), (-2, 1), (-7, -23), (12, 4), (2, 4), (9, 23)], LIGHT, 5.0, 0.2)
    return m + poly([(3, 16), (-5, 3), (1, 3), (-2, -11), (7, 5), (1, 6), (5, 16)], CORE, 5.8, 0.15)


def n_slow():
    """A longer cast that hits harder: an hourglass."""
    m = rod((-13, 21), (13, 21), 5.0, MID, 4.0) + rod((-13, -21), (13, -21), 5.0, MID, 4.0)
    m += poly([(-11, 18), (11, 18), (2, 0), (-2, 0)], LIGHT, 4.6, 0.25)
    m += poly([(-2, 0), (2, 0), (11, -18), (-11, -18)], LIGHT, 4.6, 0.25)
    return m + poly([(-7, -17), (7, -17), (0, -6)], CORE, 5.4, 0.2)


def n_echo():
    """A second cast: the same shape twice, the later one fainter."""
    m = star(4, 15, 6, DARK, at=(-9, 6), rot=45.0)
    return m + star(4, 17, 7, LIGHT, at=(7, -5), rot=45.0) + disc(3.6, CORE, at=(7, -5), n=6, glow=True)


def n_pierce():
    """Goes through: an arrow passing a bar."""
    m = rod((0, -21), (0, 21), 6.5, MID, 3.4)
    return m + _arrow((-23, 0), (23, 0), 5.4, 15, LIGHT, 4.8) + disc(3.0, CORE, at=(0, 0), n=6, glow=True)


def n_trap():
    """A trap on the ground: open jaws."""
    m = band(13, 19, 200, 340, MID, 8, 4.0)
    for a in (35, 65, 90, 115, 145):
        base = polar(0, -4, 15, a)
        m += spike((base[0], base[1] - 2), polar(0, -4, 25, a), 7.5, LIGHT, 4.6)
    return m + rod((-19, -6), (19, -6), 5.0, LIGHT, 4.4) + disc(4.0, CORE, at=(0, -6), n=6)


def n_guard():
    """Takes less: a shield."""
    m = poly([(-17, 19), (17, 19), (17, 0), (0, -23), (-17, 0)], LIGHT, 4.6, 0.25)
    m += poly([(-10, 13), (10, 13), (10, 1), (0, -13), (-10, 1)], DARK, 5.2, 0.2)
    return m + rod((0, 11), (0, -8), 3.6, CORE, 5.8) + rod((-7, 5), (7, 5), 3.6, CORE, 5.8)


def n_summon():
    """Something fights beside you: a hooded shade."""
    m = poly([(-13, -21), (-15, 2), (-9, 16), (0, 22), (9, 16), (15, 2), (13, -21), (6, -15), (0, -21), (-6, -15)],
             LIGHT, 4.6, 0.25)
    return m + rod((-7, 6), (-3, 6), 5.0, DARK, 6.0) + rod((3, 6), (7, 6), 5.0, DARK, 6.0)


def n_blink():
    """Appears at the target: a broken path to a mark."""
    m = disc(4.2, MID, at=(-19, -13), n=6)
    for k in range(3):
        x = -13 + k * 8
        m += rod((x, -9 + k * 5.5), (x + 4, -6.5 + k * 5.5), 4.0, MID, 3.4)
    return m + star(4, 13, 4.5, LIGHT, at=(13, 10), rot=0.0) + disc(3.4, CORE, at=(13, 10), n=6, glow=True)


def n_pull():
    """Drags the enemy in: a hook on a line."""
    m = rod((-21, 19), (4, -4), 4.4, MID, 3.6)
    m += band(7, 12.5, 150, 395, LIGHT, 10, 4.6, at=(10, -9))
    return m + spike((20, -3), (15, 9), 8, CORE, 5.2)


def n_ally():
    """Helps a friend: two figures side by side."""
    m = disc(6.0, LIGHT, at=(-9, 12), n=8) + poly([(-17, -20), (-17, 0), (-13, 5), (-5, 5), (-1, 0), (-1, -20)], LIGHT, 4.4, 0.25)
    m += disc(5.0, MID, at=(10, 9), n=8) + poly([(3, -20), (3, -2), (6, 2), (14, 2), (17, -2), (17, -20)], MID, 3.8, 0.25)
    return m + rod((8, 21), (8, 15), 2.6, CORE, 5.0) + rod((5, 18), (11, 18), 2.6, CORE, 5.0)


def n_burst():
    """Bursts at the end: a ragged blast."""
    return star(8, 23, 10, LIGHT, rot=22.5) + star(8, 12, 5, CORE, rot=0.0, glow=True)


def n_ramp():
    """Grows as it goes: rising bars."""
    m = Mesh_empty()
    for k, h in enumerate((8, 16, 26, 38)):
        x = -18 + k * 12
        m += poly([(x - 4, -20), (x + 4, -20), (x + 4, -20 + h), (x - 4, -20 + h)], MID if k < 2 else LIGHT, 4.0 + k * 0.4, 0.15)
    return m + spike((14, 20), (22, 24), 6, CORE, 5.0)


def n_mark():
    """Marks its target: a crosshair."""
    m = ring_(15, 4.0, LIGHT, n=14)
    for a in (0, 90, 180, 270):
        m += rod(polar(0, 0, 9, a), polar(0, 0, 23, a), 4.0, LIGHT, 4.4)
    return m + disc(3.6, CORE, n=6, glow=True)


def n_mana():
    """Costs or gives Mana: a drop."""
    m = poly([(0, 23), (11, 4), (14, -7), (9, -18), (0, -22), (-9, -18), (-14, -7), (-11, 4)], LIGHT, 4.8, 0.3)
    return m + band(5, 9, 200, 290, CORE, 5, 5.6, at=(0, -7))


def n_cooldown():
    """Waits before it can be used again: a clock with a quarter cut."""
    m = ring_(18, 4.0, LIGHT, n=16)
    m += band(0, 14, 0, 90, DARK, 6, 4.4)
    return m + rod((0, 0), (0, 13), 3.4, CORE, 5.4) + rod((0, 0), (10, 0), 3.4, CORE, 5.4) + disc(2.8, CORE, n=6)


def n_form():
    """Changes what the Skill is: two halves swapping."""
    m = band(11, 18, 20, 160, LIGHT, 8, 4.6) + spike(polar(0, 0, 14.5, 20), (19, -6), 13, LIGHT, 5.0)
    m += band(11, 18, 200, 340, MID, 8, 4.6) + spike(polar(0, 0, 14.5, 200), (-19, 6), 13, MID, 5.0)
    return m + star(4, 7, 2.6, CORE, rot=0.0, glow=True)


def n_split():
    """Splits in two: one path forking."""
    m = rod((-22, 0), (-4, 0), 5.4, MID, 4.0)
    return m + _arrow((-4, 0), (20, 15), 5.0, 12, LIGHT, 4.6) + _arrow((-4, 0), (20, -15), 5.0, 12, LIGHT, 4.6)


def n_wall():
    """A row across the way: three standing stones."""
    m = rod((-23, -19), (23, -19), 4.4, DARK, 3.4)
    for x, h in ((-15, 28), (0, 36), (15, 28)):
        m += poly([(x - 5, -18), (x + 5, -18), (x + 5, -18 + h - 5), (x, -18 + h), (x - 5, -18 + h - 5)],
                  LIGHT if x == 0 else MID, 4.6, 0.2)
    return m


def n_zone():
    """Leaves ground behind: a ring on the floor with a flame of light."""
    m = band(15, 22, 0, 360, MID, 16, 3.4)
    m += band(6, 11, 0, 360, DARK, 12, 3.0)
    return m + star(4, 9, 3, CORE, rot=0.0, glow=True)


def n_pulse():
    """Beats again and again: rings going out."""
    m = disc(5.0, CORE, n=8, glow=True)
    return m + ring_(12, 3.4, LIGHT, n=14) + ring_(21, 3.0, MID, n=18)


def n_taunt():
    """Calls the enemy onto you: a war horn."""
    m = poly([(-21, -3), (-21, 3), (2, 10), (14, 17), (14, -17), (2, -10)], LIGHT, 4.8, 0.25)
    m += rod((-22, 0), (-17, 0), 7.5, MID, 5.2)
    for a, r in ((0, 21), (28, 20), (-28, 20)):
        m += rod(polar(0, 0, r - 3, a), polar(0, 0, r + 3, a), 3.4, CORE, 4.0)
    return m


def n_carry():
    """Moves the caster: a boot mid-stride with a streak."""
    m = poly([(-6, 20), (4, 20), (5, -4), (19, -10), (19, -18), (-8, -18)], LIGHT, 4.8, 0.25)
    for z, w in ((10, 9), (0, 12), (-10, 8)):
        m += rod((-13 - w, z), (-13, z), 3.0, MID, 3.0)
    return m


def n_many():
    """More of them: three bolts side by side."""
    m = Mesh_empty()
    for z, c in ((14, MID), (0, LIGHT), (-14, MID)):
        m += _arrow((-20, z), (20, z), 4.6, 12, c, 4.4)
    return m


def n_thorns():
    """Hurts who hits you: a spiked ring."""
    m = ring_(11, 4.4, LIGHT, n=12)
    for a in range(0, 360, 45):
        m += spike(polar(0, 0, 12, a), polar(0, 0, 24, a), 8, MID, 4.6)
    return m + disc(3.6, CORE, n=6)


def Mesh_empty():
    from mesh import Mesh
    return Mesh()


NODE_GLYPHS = {
    "instant": n_instant, "slow": n_slow, "echo": n_echo, "pierce": n_pierce, "trap": n_trap, "guard": n_guard,
    "summon": n_summon, "blink": n_blink, "pull": n_pull, "ally": n_ally, "burst": n_burst, "ramp": n_ramp,
    "mark": n_mark, "mana": n_mana, "cooldown": n_cooldown, "form": n_form, "split": n_split, "wall": n_wall,
    "zone": n_zone, "pulse": n_pulse, "taunt": n_taunt, "carry": n_carry, "many": n_many, "thorns": n_thorns,
}
