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
WOOD_BROWN = "#8a5a34"
RED_BANNER = "#b02a24"
CRYSTAL_GREEN = "#7dffa0"
FLAME = "#ff8a34"
SCALE_GREEN = "#2f9a80"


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


def m_continue():
    """Pick up where you left off: a play arrow in a ring (Play is the castle)."""
    m = ring_(17, 3.2, BONE, n=16)
    m += poly([(-6, -10), (11, 0), (-6, 10)], GOLD, 4.4, 0.25)
    return m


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


# --- The Gatekeeper's dungeon and monster ranks (stage 5) ---

IRON = "#6d6a78"
DARK = "#2a2530"


def _helm(color):
    dome = disc(15, color, at=(0, 3), n=12)
    jaw = poly([(-15, 3), (15, 3), (12, -15), (-12, -15)], color, 5.0, 0.15)
    visor = poly([(-10, 0), (10, 0), (10, -5), (-10, -5)], DARK, 6.0, 0.1)
    return dome + jaw + visor


def m_rank_grunt():
    return _helm(IRON)


def m_rank_champion():
    plume = poly([(0, 17), (-3, 24), (7, 24), (12, 14), (4, 12)], GOLD, 4.0, 0.2)
    return _helm(STONE) + plume + rod((-14, 3), (14, 3), 2.0, GOLD, 6.4)


def m_rank_elite():
    horn_l = spike((-12, 12), (-22, 24), 6.0, BONE, 4.0)
    horn_r = spike((12, 12), (22, 24), 6.0, BONE, 4.0)
    crest = poly([(-2, 18), (2, 18), (3, 26), (-3, 26)], GOLD, 4.0, 0.2)
    return _helm(GOLD) + horn_l + horn_r + crest


def m_rank_fighter():
    shield = poly([(-14, 14), (14, 14), (14, -2), (0, -18), (-14, -2)], STONE, 4.5, 0.2)
    cross = rod((0, 11), (0, -9), 2.6, GOLD, 6.4) + rod((-8, 3), (8, 3), 2.6, GOLD, 6.4)
    sword = poly([(14, -14), (18, -14), (18, 14), (16, 20), (14, 14)], BONE, 3.0, 0.2)
    return shield + cross + sword


def m_rank_boss():
    skull = disc(12, BONE, at=(0, 0), n=12) + poly([(-7, -6), (7, -6), (6, -15), (-6, -15)], BONE, 6.0, 0.15)
    eyes = disc(3.4, DARK, at=(-5, 0), n=6).move(0, 7, 0) + disc(3.4, DARK, at=(5, 0), n=6).move(0, 7, 0)
    nose = poly([(-1.6, -5), (1.6, -5), (0, -1)], DARK, 7.0, 0.1)
    crown = poly([(-11, 12), (-11, 21), (-5.5, 16), (0, 24), (5.5, 16), (11, 21), (11, 12)], GOLD, 5.0, 0.2)
    return skull + eyes + nose + crown


def m_dungeon_crypt():
    arch = [(-16, -17), (-16, 4)] + [polar(0, 4, 16, 180 - 15 * k) for k in range(1, 12)] + [(16, 4), (16, -17)]
    inner = [(-9, -17), (-9, 4)] + [polar(0, 4, 9, 180 - 15 * k) for k in range(1, 12)] + [(9, 4), (9, -17)]
    steps = poly([(-7, -17), (7, -17), (7, -13), (-7, -13)], BONE, 7.0, 0.1) \
        + poly([(-5, -13), (5, -13), (5, -9), (-5, -9)], BONE, 7.0, 0.1) \
        + poly([(-3, -9), (3, -9), (3, -5), (-3, -5)], BONE, 7.0, 0.1)
    return poly(arch, STONE, 5.0, 0.15) + poly(inner, DARK, 6.0, 0.1) + steps


def m_dungeon_graveyard():
    stone = [(-11, -16), (-11, 6)] + [polar(0, 6, 11, 180 - 15 * k) for k in range(1, 12)] + [(11, 6), (11, -16)]
    cross = rod((0, 11), (0, -3), 2.6, BONE, 6.4) + rod((-6, 6), (6, 6), 2.6, BONE, 6.4)
    mound = poly([(-19, -17), (-13, -12), (13, -12), (19, -17)], DARK, 4.0, 0.2)
    m = poly(stone, STONE, 5.0, 0.15) + cross + mound
    for x in (-17, 17):  # two fence pickets
        m += poly([(x - 1.8, -17), (x + 1.8, -17), (x + 1.8, -5), (x, -1), (x - 1.8, -5)], BONE, 8.0, 0.1)
    return m


def m_dungeon_warcamp():
    """A palisade of sharpened stakes with a red banner on a pole."""
    m = Mesh()
    for i, x in enumerate((-18, -9, 0, 9, 18)):
        h = 14 + (4 if i % 2 else 0)
        m += poly([(x - 3.4, -17), (x + 3.4, -17), (x + 3.4, h - 6), (x, h + 4), (x - 3.4, h - 6)], WOOD_BROWN, 8.0, 0.15)
    pole = rod((0, -4), (0, 22), 2.0, BONE, 6.4)
    banner = poly([(1, 21), (15, 18), (11, 13), (15, 8), (1, 10)], RED_BANNER, 4.0, 0.2)
    return m + pole + banner


def m_dungeon_troll_caverns():
    """A cave mouth with stalactites and a glowing green crystal."""
    arch = [(-18, -17), (-18, 2)] + [polar(0, 2, 18, 180 - 15 * k) for k in range(1, 12)] + [(18, 2), (18, -17)]
    inner = [(-11, -17), (-11, 2)] + [polar(0, 2, 11, 180 - 15 * k) for k in range(1, 12)] + [(11, 2), (11, -17)]
    m = poly(arch, STONE, 5.0, 0.15) + poly(inner, DARK, 6.0, 0.1)
    for x, h in ((-7, 8), (0, 10), (7, 8)):
        m += poly([(x - 2.6, 12), (x + 2.6, 12), (x, 12 - h)], STONE, 7.0, 0.1)
    return m + poly([(-3, -17), (3, -17), (4, -9), (0, -3), (-4, -9)], CRYSTAL_GREEN, 7.0, 0.1)


def m_dungeon_ember_forge():
    """An anvil with a spark and a flame over it."""
    anvil = poly([(-17, -4), (17, -4), (13, -9), (5, -9), (7, -17), (-7, -17), (-5, -9), (-13, -9)], DARK, 6.0, 0.15)
    horn = poly([(17, -4), (24, -6), (17, -9)], DARK, 6.0, 0.15)
    flame = poly([(0, 23), (-7, 11), (-3, 13), (-6, 3), (0, 9), (6, 3), (3, 13), (7, 11)], FLAME, 6.0, 0.2)
    return anvil + horn + flame


def m_dungeon_dragons_roost():
    """A dragon's head in profile with a horn, an eye and a gold crest."""
    head = poly([(-18, -10), (-4, 6), (6, 12), (20, 8), (24, 2), (12, 0), (4, -6), (-2, -16)], SCALE_GREEN, 7.0, 0.15)
    horn = poly([(-6, 8), (-16, 20), (-1, 14)], BONE, 6.0, 0.2)
    crest = poly([(-4, -2), (-12, 4), (-8, -4), (-14, -4)], GOLD, 5.0, 0.2)
    eye = disc(2.2, GOLD, at=(8, 6), n=6).move(0, 0, 8)
    return head + horn + crest + eye


# --- The sieges (Battles, 2026-11-12): the gate, the Kingdom's soldier kinds and the three orders ---

STEEL = "#c4cad4"
CRIMSON = "#a8242f"


def _diamond(x, z, r, color=GOLD):
    return poly([(x, z + r), (x + r * 0.8, z), (x, z - r), (x - r * 0.8, z)], color, 6.4, 0.15)


def m_siege_gate():
    """The castle's gate: a gatehouse between two towers, its portcullis down, a gold diamond over the arch."""
    m = Mesh()
    for x in (-19, 11):
        m += poly([(x, -18), (x + 8, -18), (x + 8, 14), (x, 14)], STONE, 4.0, 0.15)
        for k in range(2):
            m += poly([(x + k * 4.4, 14), (x + k * 4.4 + 3.4, 14), (x + k * 4.4 + 3.4, 19), (x + k * 4.4, 19)], STONE, 4.0, 0.15)
    m += poly([(-11, -18), (11, -18), (11, 8), (-11, 8)], BONE, 4.4, 0.15)
    arch = [(-7, -18), (-7, -4)] + [polar(0, -4, 7, 180 - 18 * k) for k in range(1, 10)] + [(7, -4), (7, -18)]
    m += poly(arch, DARK, 5.4, 0.1)
    for x in (-4.6, -1.6, 1.6, 4.6):
        m += rod((x, -18), (x, 1.5), 1.2, IRON, 6.2)
    for z in (-13, -7):
        m += rod((-6.6, z), (6.6, z), 1.2, IRON, 6.2)
    return m + _diamond(0, 9, 3.2)


def _kingdom_helm(color, plume=False, crest=False):
    m = _helm(color) + rod((-14, 3), (14, 3), 2.0, GOLD, 6.4)
    if plume:
        m += poly([(0, 17), (-4, 25), (8, 25), (13, 15), (4, 12)], CRIMSON, 4.0, 0.2)
    if crest:
        m += poly([(-2.4, 17), (2.4, 17), (3.4, 27), (-3.4, 27)], GOLD, 4.0, 0.2)
    return m


def m_soldier_grunt():
    """A Levy: an iron cap with the Kingdom's gold band and a short sword at its side."""
    sword = poly([(17, -18), (20, -18), (20, 10), (18.5, 14), (17, 10)], STEEL, 3.0, 0.2)
    return _kingdom_helm(IRON).move(-3, 0, 0) + sword + rod((14, -10), (23, -10), 1.6, GOLD, 4.0)


def m_soldier_archer():
    """An archer: the Levy's cap behind a drawn longbow."""
    bow = band(19, 22, -70, 70, WOOD_BROWN, n=10, thick=4.0, at=(-6, 0))
    string = rod((-6 + 19 * math.cos(math.radians(70)), 19 * math.sin(math.radians(70))),
                 (-6 + 19 * math.cos(math.radians(70)), -19 * math.sin(math.radians(70))), 0.8, BONE, 4.6)
    arrow = rod((-4, 0), (22, 0), 1.2, BONE, 4.8) + poly([(22, 3), (27, 0), (22, -3)], STEEL, 4.8, 0.1)
    return _kingdom_helm(IRON).scale(0.8, 1.0, 0.8).move(-6, -2, 0) + bow + string + arrow


def m_soldier_champion():
    """A Sergeant: a steel helm with a crimson plume and a broad sword."""
    sword = poly([(17, -19), (21, -19), (21, 12), (19, 17), (17, 12)], STEEL, 3.0, 0.2)
    return _kingdom_helm(STEEL, plume=True).move(-3, 0, 0) + sword + rod((13, -11), (25, -11), 2.0, GOLD, 4.0)


def m_soldier_elite():
    """A Knight: a bright helm with a gold crest and plume, a halberd at its side."""
    haft = rod((20, -22), (20, 24), 1.6, WOOD_BROWN, 4.0)
    axe = poly([(20, 22), (27, 20), (28, 10), (20, 12)], STEEL, 4.4, 0.15)
    return _kingdom_helm(BONE, plume=True, crest=True).move(-4, 0, 0) + haft + axe


def _chevron(x, z, w, h, color, left=False):
    s = -1 if left else 1
    return poly([(x - s * w, z + h), (x, z + h), (x + s * w, z), (x, z - h), (x - s * w, z - h), (x, z)], color, 5.0, 0.15)


def m_order_push():
    """Push: two gold chevrons forward."""
    return _chevron(-6, 0, 8, 14, GOLD) + _chevron(8, 0, 8, 14, BONE)


def m_order_hold():
    """Hold: the Kingdom's shield, its gold diamond, planted."""
    shield = poly([(-15, 16), (15, 16), (15, 0), (0, -19), (-15, 0)], CRIMSON, 4.5, 0.2)
    return shield + rod((-15, 16), (15, 16), 2.4, GOLD, 5.4) + _diamond(0, 2, 6.0)


def m_order_fall_back():
    """Fall back to me: two chevrons back toward a gold rallying pennant."""
    pole = rod((-17, -18), (-17, 20), 1.8, BONE, 5.4)
    flag = poly([(-16, 20), (-3, 17), (-7, 13), (-3, 9), (-16, 9)], CRIMSON, 4.4, 0.2)
    return pole + flag + _chevron(2, -4, 7, 12, GOLD, left=True) + _chevron(15, -4, 7, 12, BONE, left=True)


MENU_GLYPHS = {name[2:]: fn for name, fn in globals().items() if name.startswith("m_")}
