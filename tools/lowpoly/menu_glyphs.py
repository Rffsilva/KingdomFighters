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


# --- Party roles and the taunt mark (trinity step 5a) ---

def m_role_tank():
    return poly([(-15, 15), (15, 15), (15, -2), (0, -19), (-15, -2)], STONE, 5.0, 0.2) + \
        poly([(-9, 10), (9, 10), (9, -1), (0, -12), (-9, -1)], GOLD, 6.0, 0.2)


def m_role_healer():
    return rod((0, 16), (0, -16), 5.0, GOLD, 5.0) + rod((-16, 0), (16, 0), 5.0, GOLD, 5.0)


def m_role_damage():
    blade = poly([(-3, 20), (3, 20), (3, -6), (0, -12), (-3, -6)], BONE, 4.0, 0.2)
    guard = rod((-11, -9), (11, -9), 2.4, GOLD, 5.0)
    grip = rod((0, -9), (0, -19), 2.0, IRON, 5.0)
    return blade + guard + grip


def m_taunt():
    return poly([(-3, 20), (3, 20), (2, 2), (-2, 2)], GOLD, 4.0, 0.2) + disc(3.4, GOLD, at=(0, -7), n=8)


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


# --- Courtyard stops a quest sends you to (polish round 7: the quest rows) ---
# The Helper, the pen, the Herald, the Duel Pit and the Skill book reuse the
# main menu's tutorial, training, online, versus and info emblems.

def m_stop_armory():
    """The Armory: a cuirass with a gold collar."""
    plate = poly([(-17, 13), (-9, 17), (-5, 12), (5, 12), (9, 17), (17, 13), (13, 2),
                  (12, -12), (6, -18), (-6, -18), (-12, -12), (-13, 2)], STONE, 4.4, 0.18)
    collar = poly([(-6, 13), (6, 13), (4, 8), (-4, 8)], GOLD, 5.0, 0.2)
    keel = rod((0, 7), (0, -15), 2.2, BONE, 5.2)
    belt = poly([(-12, -8), (12, -8), (11, -11), (-11, -11)], GOLD, 5.0, 0.15)
    return plate + collar + keel + belt


def m_stop_school_of_arms():
    """The School of arms: two crossed training swords over a small shield."""
    shield = poly([(-10, 4), (10, 4), (10, -6), (0, -19), (-10, -6)], WOOD_BROWN, 4.4, 0.2)
    boss = disc(3.2, GOLD, at=(0, -4), n=8).move(0, 5.0, 0)
    m = shield + boss
    for sx in (-1, 1):
        m += rod((-sx * 16, 18), (sx * 14, -12), 3.0, STONE, 5.6)
        m += rod((sx * 14, -12), (sx * 17, -16), 3.4, GOLD, 5.8)
        m += rod((-sx * 21, 16), (-sx * 11, 22), 2.6, GOLD, 5.8)
    return m


def m_stop_kingdom_bank():
    """The Kingdom Bank: a tied money sack with a gold coin in front."""
    sack = poly([(-6, 10), (6, 10), (15, 0), (17, -10), (11, -17), (-11, -17), (-17, -10), (-15, 0)], WOOD_BROWN, 4.4, 0.2)
    neck = poly([(-5, 10), (5, 10), (8, 17), (2, 14), (0, 19), (-2, 14), (-8, 17)], WOOD_BROWN, 4.4, 0.15)
    tie = rod((-7, 10), (7, 10), 2.4, GOLD, 5.2)
    coin = disc(8.5, GOLD, at=(7, -9), n=12).move(0, 0, 0) + ring_(8.5, 1.8, DEEP, at=(7, -9), n=12)
    return sack + neck + tie + coin.move(0, 6.0, 0)


def m_stop_blacksmith():
    """The Celestial Blacksmith: a gold hammer under a star."""
    handle = rod((-15, -17), (4, 3), 3.0, WOOD_BROWN, 4.0)
    head = poly([(-4, 12), (12, -3), (19, 4), (3, 19)], GOLD, 5.0, 0.2)
    face = poly([(12, -3), (15, -6), (22, 1), (19, 4)], DEEP, 5.0, 0.15)
    return handle + head + face + star(4, 8, 2.6, BONE, at=(-12, 13), glow=True, thick=4.0)


def m_stop_trainer():
    """The Trainer: three chevrons climbing (a level up)."""
    m = Mesh()
    for k, z in enumerate((-15, -4, 7)):
        col = GOLD if k == 2 else (BONE if k == 1 else STONE)
        m += poly([(-17, z), (0, z + 11), (17, z), (17, z - 6), (0, z + 5), (-17, z - 6)], col, 4.4, 0.2)
    return m


def m_stop_gatekeeper():
    """The Gatekeeper: a portcullis under a stone arch."""
    arch = [(-19, -18), (-19, 4)] + [polar(0, 4, 19, 180 - 15 * k) for k in range(1, 12)] + [(19, 4), (19, -18)]
    inner = [(-13, -18), (-13, 4)] + [polar(0, 4, 13, 180 - 15 * k) for k in range(1, 12)] + [(13, 4), (13, -18)]
    m = poly(arch, STONE, 4.0, 0.15) + poly(inner, DARK, 5.0, 0.1)
    for x in (-8, 0, 8):
        top = 4 + (13 * 13 - x * x) ** 0.5 - 1.5
        m += poly([(x - 1.8, top), (x + 1.8, top), (x + 1.8, -12), (x, -17), (x - 1.8, -12)], IRON, 6.4, 0.1)
    for z in (6, -3):
        m += rod((-12.5, z), (12.5, z), 2.0, IRON, 6.6)
    return m


def m_stop_arena():
    """The Survive door: an hourglass (how long you lasted)."""
    frame = poly([(-15, 20), (15, 20), (15, 15), (-15, 15)], DEEP, 5.0, 0.15) \
        + poly([(-15, -15), (15, -15), (15, -20), (-15, -20)], DEEP, 5.0, 0.15)
    glass = poly([(-11, 15), (11, 15), (2.4, 0), (11, -15), (-11, -15), (-2.4, 0)], BONE, 3.6, 0.15)
    sand_top = poly([(-6, 8), (6, 8), (1.4, 1), (-1.4, 1)], GOLD, 4.6, 0.1)
    sand_low = poly([(-10, -15), (10, -15), (0, -6)], GOLD, 4.6, 0.1)
    return frame + glass + sand_top + sand_low + rod((0, 1), (0, -8), 1.0, GOLD, 4.8)


def m_stop_open_world():
    """The Open World gate (redrawn in the to-do sweep, 2026-11-12: the old two peaks read as a
    triangle): a stone arch standing open, green land and a sun beyond it, the gold road running out."""
    arch = [(-21, -20), (-21, 4)] + [polar(0, 4, 21, 180 - 15 * k) for k in range(1, 12)] + [(21, 4), (21, -20)]
    inner = [(-14, -20), (-14, 4)] + [polar(0, 4, 14, 180 - 15 * k) for k in range(1, 12)] + [(14, 4), (14, -20)]
    m = poly(arch, STONE, 4.0, 0.15) + poly(inner, "#3a5a7a", 4.6, 0.1)
    sun = disc(4.5, GOLD, at=(5, 10), n=10).move(0, 2.0, 0)
    land = poly([(-14, -20), (-14, -2), (-6, 2), (4, -1), (14, 3), (14, -20)], "#4f7a3a", 5.4, 0.12)
    road = poly([(-8, -20), (8, -20), (2, -1), (-1, -1)], GOLD, 6.2, 0.12)
    keystone = poly([(-3, 22), (3, 22), (2.4, 26), (-2.4, 26)], GOLD, 5.0, 0.15)
    return m + sun + land + road + keystone


# --- The Timeline Manager (polish round 7, 2026-11-12) ---

GLASS = "#9fc4d8"
SAND = "#e0b25a"


def m_hourglass():
    """Turn one yard back: an hourglass, wooden caps and posts, sand running down."""
    caps = poly([(-15, 18), (15, 18), (15, 23), (-15, 23)], WOOD_BROWN, 5.0, 0.2) \
        + poly([(-15, -23), (15, -23), (15, -18), (-15, -18)], WOOD_BROWN, 5.0, 0.2)
    # The glass and the sand side by side (no overlap): the top bulb's air, its sand, the
    # falling thread, the bottom bulb's air and the heap.
    top_air = poly([(-11, 18), (11, 18), (7.1, 10), (-7.1, 10)], GLASS, 4.0, 0.2)
    top_sand = poly([(-7.1, 10), (7.1, 10), (2, 0), (-2, 0)], SAND, 4.0, 0.15)
    low_air = poly([(-2, 0), (2, 0), (7, -10), (-7, -10)], GLASS, 4.0, 0.2)
    heap = poly([(-7, -10), (7, -10), (11, -18), (-11, -18)], SAND, 4.0, 0.15)
    fall = rod((0, 0), (0, -10), 1.4, SAND, 5.0)
    glass = top_air + top_sand + low_air + heap + fall
    posts = rod((-14, -18), (-14, 18), 2.2, DEEP, 5.6) + rod((14, -18), (14, 18), 2.2, DEEP, 5.6)
    return glass + caps + posts


def m_great_clock():
    """Turn a whole land back: a great clock face, gold rim, bone face, hands at twelve and four."""
    m = disc(19, GOLD, n=20) + disc(15.5, BONE, n=20).move(0, 1.5, 0)
    for k in range(12):
        a = 90 - 30 * k
        r0, r1 = (10.5, 14.5) if k % 3 == 0 else (12.5, 14.5)
        m += rod(polar(0, 0, r0, a), polar(0, 0, r1, a), 2.2 if k % 3 == 0 else 1.4, DARK, 6.0)
    m += rod((0, 0), (0, 11), 2.6, DARK, 7.0) + rod((0, 0), polar(0, 0, 8, -30), 2.8, DARK, 7.0)
    m += disc(2.4, GOLD, n=6).move(0, 8, 0)
    # A bell-like crown on top makes it a great clock, not a coin.
    m += poly([(-6, 18), (6, 18), (4, 24), (-4, 24)], GOLD, 5.0, 0.2)
    return m


def _bowl(color):
    bowl = poly([(-15, 4), (15, 4), (10, -6), (-10, -6)], color, 5.0, 0.2)
    rim = rod((-16, 4), (16, 4), 2.4, color, 5.6)
    legs = rod((-8, -6), (-13, -21), 2.6, DARK, 5.0) + rod((8, -6), (13, -21), 2.6, DARK, 5.0) \
        + rod((0, -6), (0, -21), 2.6, DARK, 5.0)
    return bowl + rim + legs


def m_brazier_lit():
    """A beaten boss: its brazier at the outpost burns."""
    flame = poly([(0, 27), (-10, 13), (-5, 15), (-12, 3), (0, 8), (12, 3), (5, 15), (10, 13)], FLAME, 6.0, 0.2)
    core = poly([(0, 18), (-4, 8), (0, 5), (4, 8)], SAND, 7.0, 0.1).move(0, 3, 0)
    return _bowl(IRON) + flame + core


def m_brazier_cold():
    """A standing boss: its brazier is cold ash."""
    ash = poly([(-11, 4), (-6, 8), (0, 6), (6, 9), (11, 4)], STONE, 6.0, 0.15)
    return _bowl(IRON) + ash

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


# --- Versus, the Herald, the Warden and the Combat ask card (polish round 7, 2026-11-12) ---

KEY = "#3a3542"
EYE = "#8ee8ff"


def m_ctl_keyboard():
    """Played on the keyboard (or touch): a keyboard, rows of keys and a space bar."""
    m = poly([(-20, -15), (20, -15), (20, 15), (-20, 15)], STONE, 4.0, 0.12)
    for row, z in enumerate((9, 2)):
        for k in range(4):
            x = -12.5 + 8.4 * k + (2.4 if row else 0)
            m += poly([(x - 3.2, z - 2.8), (x + 3.2, z - 2.8), (x + 3.2, z + 2.8), (x - 3.2, z + 2.8)], BONE, 6.0, 0.1)
    m += poly([(-11, -11), (11, -11), (11, -5.5), (-11, -5.5)], GOLD, 6.0, 0.1)
    return m


def m_ctl_gamepad():
    """Played on a gamepad: its body, the cross on the left and four buttons on the right."""
    body = [(-22, 2), (-17, 10), (17, 10), (22, 2), (19, -11), (13, -13), (8, -6), (-8, -6), (-13, -13), (-19, -11)]
    m = poly(body, STONE, 4.0, 0.12)
    m += poly([(-14.5, -1), (-8.5, -1), (-8.5, 5), (-14.5, 5)], KEY, 6.0, 0.05)
    m += rod((-17.5, 2), (-5.5, 2), 3.2, BONE, 6.4) + rod((-11.5, -4), (-11.5, 8), 3.2, BONE, 6.4)
    for x, z, c in ((11.5, 6.5, GOLD), (11.5, -2.5, GOLD), (7, 2, BONE), (16, 2, BONE)):
        m += disc(2.4, c, at=(x, z), n=7).move(0, 3, 0)
    return m


def m_ai():
    """Played by the game: a faceless iron mask with two glowing eye slits."""
    face = [(-14, 14), (-6, 19), (6, 19), (14, 14), (15, 0), (9, -14), (0, -19), (-9, -14), (-15, 0)]
    m = poly(face, IRON, 4.5, 0.2)
    m += poly([(-11, 4), (-3, 3), (-3, 6.5), (-11, 7.5)], EYE, 7.0, 0.05, glow=True)
    m += poly([(3, 3), (11, 4), (11, 7.5), (3, 6.5)], EYE, 7.0, 0.05, glow=True)
    m += rod((0, 16), (0, 10), 2.2, GOLD, 6.4) + rod((-6, -10), (6, -10), 1.8, DARK, 6.4)
    return m


def _palm():
    """An open hand raised, palm out: the player's own hand."""
    m = poly([(-6, -9), (6, -9), (7, 1), (-7, 1)], BONE, 6.0, 0.15)
    for x, top in ((-5.2, 9), (-1.8, 11), (1.8, 11), (5.2, 9)):
        m += rod((x, 0), (x, top), 3.0, BONE, 6.0)
    return m + rod((-6, -4), (-11, 3), 3.0, BONE, 6.0)


def _auto(lit):
    """How much the game does for you: the hand in a ring of three arcs, `lit` of them gold."""
    m = _palm()
    for k in range(3):
        a0 = 90 - 120 * k + 8
        m += band(15, 20, a0 - 104, a0, GOLD if k < lit else IRON, n=8, thick=5.0)
    return m


def m_auto_manual():
    return _auto(0)


def m_auto_survivor():
    return _auto(2)


def m_auto_fully():
    return _auto(3)


def m_take_field():
    """The Warden: take the yard onto the field, a gold arrow out through an open arch."""
    arch = [(-18, -18), (-18, 2)] + [polar(0, 2, 18, 180 - 15 * k) for k in range(1, 12)] + [(18, 2), (18, -18)]
    inner = [(-11, -18), (-11, 2)] + [polar(0, 2, 11, 180 - 15 * k) for k in range(1, 12)] + [(11, 2), (11, -18)]
    m = poly(arch, STONE, 5.0, 0.15) + poly(inner, DARK, 6.0, 0.1)
    return m + poly([(-4, -16), (4, -16), (4, 1), (9, 1), (0, 13), (-9, 1), (-4, 1)], GOLD, 7.4, 0.2)


def m_join_party():
    """Join a party on the field: two helms side by side and a gold plus."""
    m = _helm(STONE).scale(0.62).move(-9, 0, -3) + _helm(IRON).scale(0.62).move(6, 2, -5)
    return m + rod((13, 18), (13, 6), 3.4, GOLD, 9.0) + rod((7, 12), (19, 12), 3.4, GOLD, 9.0)


# --- The lands (to-do sweep, 2026-11-12): each land's own emblem for the Timeline
# Manager's bands and the Glossary's lands, a landscape with the land's sign, never
# its dungeon's door. Keyed land_<region id>. ---

MUD = "#7a5a3a"
RAG = "#b8b04a"
MOSS = "#5f8a3a"
CAP_RED = "#a8442e"
LAVA = "#ff6a2a"
ASH = "#4a4048"
BLOOD = "#8e1f1f"
MOON = "#d8dce8"


def _gear(r, at, color, teeth=8):
    """A cog: a ring with square teeth."""
    m = ring_(r, 3.0, color, at=at, n=12)
    for k in range(teeth):
        a = 360.0 * k / teeth
        m += poly([polar(at[0], at[1], r + 0.8, a - 9), polar(at[0], at[1], r + 4, a - 7),
                   polar(at[0], at[1], r + 4, a + 7), polar(at[0], at[1], r + 0.8, a + 9)], color, THICK_GEAR, 0.1)
    return m


THICK_GEAR = 6.0


def m_land_scrapmoor():
    """The Scrapmoor (goblins): a mud heap, a crooked pole with a rag banner, a scrap cog in front."""
    heap = poly([(-23, -18), (-15, -6), (-6, -2), (6, -4), (16, -10), (23, -18)], MUD, 4.0, 0.2)
    pole = rod((-5, -4), (-9, 22), 2.2, WOOD_BROWN, 5.0)
    rag = poly([(-8, 21), (8, 18), (4, 14), (9, 9), (-7, 11)], RAG, 5.4, 0.2)
    return heap + pole + rag + _gear(5.5, (9, -9), STONE).move(0, 4.0, 0)


def m_land_barrowfields():
    """The Barrowfields (skeletons): two grassed barrow mounds, a standing stone, a pale moon."""
    big = [(-23, -18)] + [polar(-8, -18, 15, 180 - 15 * k) for k in range(1, 12)] + [(7, -18)]
    small = [(2, -18)] + [polar(13, -18, 11, 180 - 15 * k) for k in range(1, 12)] + [(24, -18)]
    stone = poly([(-2, -12), (3, -12), (4, 10), (0, 14), (-3, 9)], STONE, 6.0, 0.15)
    moon = disc(6.5, MOON, at=(14, 15), n=12)
    return poly(big, MOSS, 4.0, 0.2) + poly(small, MOSS, 4.6, 0.2) + stone + moon


def m_land_warcamp():
    """The Bloodfields (orcs): crossed spears over a red field."""
    field = poly([(-23, -18), (-23, -9), (-10, -6), (0, -9), (12, -5), (23, -9), (23, -18)], BLOOD, 4.0, 0.2)
    spears = Mesh()
    for a, b in (((-16, -12), (14, 20)), ((16, -12), (-14, 20))):
        spears += rod(a, b, 2.2, WOOD_BROWN, 5.0)
        d = (b[0] - a[0], b[1] - a[1])
        n = math.hypot(*d)
        tip = (b[0] + d[0] / n * 7, b[1] + d[1] / n * 7)
        spears += spike(b, tip, 6.0, BONE, 5.6)
    return field + spears


def m_land_deepmoss():
    """The Deepmoss (trolls): a great mushroom over a mossy boulder, glowing spores."""
    rock = poly([(-22, -18), (-18, -8), (-8, -3), (6, -5), (18, -9), (22, -18)], STONE, 4.0, 0.2)
    moss = poly([(-18, -8), (-8, -3), (6, -5), (18, -9), (12, -11), (-12, -10)], MOSS, 4.8, 0.15)
    stem = poly([(-3, -6), (3, -6), (2.4, 9), (-2.4, 9)], BONE, 5.6, 0.15)
    cap = [(-18, 8)] + [polar(0, 8, 18, 180 - 15 * k) for k in range(1, 12)] + [(18, 8)]
    m = rock + moss + stem + poly(cap, CAP_RED, 6.0, 0.2)
    for x, z in ((-9, 13), (2, 19), (10, 12)):
        m += disc(2.0, BONE, at=(x, z), n=6).move(0, 4.0, 0)
    for x, z in ((-20, 18), (20, 21), (14, -1)):
        m += disc(1.6, CRYSTAL_GREEN, at=(x, z), n=6, glow=True)
    return m


def m_land_ember_marches():
    """The Ember Marches (demons): a volcano with a lava flow and fire at its mouth."""
    cone = poly([(-23, -18), (-7, 10), (7, 10), (23, -18)], ASH, 4.0, 0.2)
    flow = poly([(-3, 10), (3, 10), (6, -2), (2, -10), (5, -18), (-3, -18), (-1, -9), (-4, 0)], LAVA, 5.0, 0.15)
    fire = poly([(0, 23), (-7, 11), (-3, 14), (-5, 8), (0, 12), (5, 8), (3, 14), (7, 11)], FLAME, 5.6, 0.2)
    return cone + flow + fire


def m_land_cinderspine():
    """The Cinder Spine (dragonkin): a ridge of bone spines like a sleeping dragon's back, smoke rising."""
    ridge = poly([(-24, -18), (-20, -8), (-8, -2), (6, -3), (18, -9), (24, -18)], ASH, 4.0, 0.2)
    m = ridge
    for x, base, h in ((-15, -6, 12), (-5, -3, 18), (6, -3, 22), (16, -7, 13)):
        m += spike((x, base), (x + 3, base + h), 6.5, BONE, 5.0)
    for x, z, r in ((10, 21, 2.6), (13, 17, 2.0)):
        m += disc(r, STONE, at=(x, z), n=8)
    return m + poly([(-24, -18), (24, -18), (20, -14), (-20, -14)], SCALE_GREEN, 5.4, 0.15)


def m_quit():
    """Leave the game (desktop builds, 2026-11-12): a doorway and an arrow going out."""
    frame = poly([(-17, -17), (-3, -17), (-3, -12), (-12, -12), (-12, 12), (-3, 12), (-3, 17), (-17, 17)], GOLD, 4.2, 0.25)
    arrow = poly([(-2, 4), (6, 4), (6, 11), (18, 0), (6, -11), (6, -4), (-2, -4)], BONE, 4.2, 0.25)
    return frame + arrow


MENU_GLYPHS = {name[2:]: fn for name, fn in globals().items() if name.startswith("m_")}
