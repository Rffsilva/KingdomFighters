"""The goblin bosses' weapons (docs/design/races.md): bigger and cruder than
the soldiers', drawn like the other held weapons (grip at the top, modeled
along -z). weapons.py merges WEAPONS from here.

  warlord_cleaver  Gruk Crown-of-Nails: a gigantic notched slab with red bindings and a nail-studded haft
  hexmaster_staff  Zhog: a gnarled staff topped with a skull holding a glowing purple orb
  bomb_king_maul   Boom: an oversized spiked iron maul with a bomb hanging from it
"""
import math

from weapons import *  # noqa: F401,F403 (the shapes and the colors)

# --- Colors of the three bosses' weapons ---
SLAB = "#34343e"
SLAB_LIGHT = "#4c4c58"
SLAB_EDGE = "#a9a9b6"
NAIL = "#8e8e9c"
WAR_RED = "#9a1f26"
WAR_RED_DARK = "#6a1519"
HEX_WOOD = "#4a3a30"
HEX_WOOD_LIGHT = "#6a5444"
HEX_BONE = "#e8dcc0"
HEX_BONE_DARK = "#bba98a"
HEX_ORB = "#a560ff"
HEX_ORB_LIGHT = "#e4ccff"
HEX_TEAL = "#3aa8a0"
HEX_CRIMSON = "#b02a3c"
HEX_FEATHER = "#e9dfc6"
MAUL_IRON = "#4a4c58"
MAUL_IRON_LIGHT = "#7a7c8a"
MAUL_IRON_DARK = "#2e2f38"
MAUL_BAND = "#9a9cae"
SOOT_BLACK = "#1b1a20"
BOMB_BLACK = "#26242a"
BOMB_SHINE = "#4a4858"
BRASS = "#d3a23a"
BRASS_DARK = "#8f6a26"
FUSE = "#b09a6a"
SPARK = "#ffb23a"


def studs(z, r, color, n=6, length=3.2, base=1.1, phase=0.0):
    """Nails sticking out of a shaft all round at height z."""
    m = Mesh()
    for k in range(n):
        a = 2 * math.pi * (k + phase) / n
        c, s = math.cos(a), math.sin(a)
        m += cone((c * (r - 0.3), s * (r - 0.3), z), (c * (r + length), s * (r + length), z - 0.6), base, 4, color)
    return m


# =====================================================================

def warlord_cleaver():
    """Gruk's cleaver: a gigantic two-handed slab, notched along its edge,
    nails in its spine, red bindings at the neck and a haft studded with
    nails. Bigger and cruder than the Warcleaver."""
    L = 124
    m = shaft(1, -L + 48, 3.4, WOOD_DARK, r1=3.9)
    # The haft, studded with nails, wrapped in red.
    for z in (-14, -22, -34, -64, -72):
        m += studs(z, 3.5, NAIL, n=6, length=2.6, base=1.0, phase=0.5 * ((z // 8) % 2))
    m += bands([-6, -9.5], 4.3, STRAP, 2.6)
    m += bands([-44, -48, -52], 4.4, WAR_RED, 3.0)
    m += bands([-L + 52, -L + 56], 4.6, WAR_RED_DARK, 3.0)
    # A pommel spike.
    m += cone((0, 0, 2.0), (0, 0, 9.0), 3.2, 5, NAIL)
    m += sphere((0, 0, 1.0), (4.2, 4.2, 3.0), 5, 3, MAUL_IRON)
    # The slab: spine along the haft, a hooked top, a notched edge.
    outline = [(-3, -L + 74), (10, -L + 82), (24, -L + 70), (31, -L + 60), (28, -L + 55), (35, -L + 49), (31, -L + 42),
               (36, -L + 35), (31, -L + 29), (35, -L + 22), (30, -L + 15), (31, -L + 8), (20, -L + 1), (5, -L - 2),
               (-3, -L + 6)]
    m += blade(outline, 5.6, SLAB, inset=0.36)
    # A bright worn edge along the notches.
    edge = [(31, -L + 60), (28, -L + 55), (35, -L + 49), (31, -L + 42), (36, -L + 35), (31, -L + 29), (35, -L + 22),
            (30, -L + 15), (31, -L + 8)]
    strip = edge + [(x - 4.4, z) for x, z in reversed(edge)]
    m += blade(strip, 5.7, SLAB_EDGE, inset=0.2)
    # Patched with rust and rivets, a red war mark across the face.
    m += blade([(8, -L + 36), (16, -L + 40), (22, -L + 34), (18, -L + 26), (10, -L + 28)], 5.9, RUST_IRON, inset=0.2)
    for x, z in ((12, -L + 58), (20, -L + 56), (8, -L + 12), (18, -L + 10), (24, -L + 20)):
        m += sphere((x, 2.9, z), (1.3, 0.8, 1.3), 4, 2, SLAB_EDGE)
    for dx in (-5, 3, 11):
        m += blade([(14 + dx, -L + 62), (17 + dx, -L + 62), (11 + dx, -L + 22), (8 + dx, -L + 22)], 5.9, WAR_RED, inset=0.1)
    # Nails driven through the spine, bone teeth on the hook.
    for z in (-L + 66, -L + 54, -L + 42, -L + 30, -L + 18):
        m += cone((-2.0, 0, z), (-11.0, 0, z + 3.0), 2.3, 4, NAIL)
    m += cone((10, 0, -L + 80), (12, 0, -L + 92), 3.0, 4, NAIL)
    # Red bindings and rags at the neck of the blade.
    m += box((0, 0, -L + 55), (10.5, 6.0, 8.0), WAR_RED, top_scale=(0.95, 0.95))
    m += bands([-L + 58, -L + 54, -L + 50], 5.0, WAR_RED_DARK, 1.6)
    for dx, ln in ((-3, 16), (2.5, 12)):
        m += blade([(dx - 2, -L + 51), (dx + 2, -L + 51), (dx + 1.6, -L + 51 - ln), (dx - 1.6, -L + 51 - ln - 2)], 1.0,
                   WAR_RED, inset=0.1).move(0, 3.6, 0)
    return m


def hexmaster_staff():
    """Zhog's staff: a gnarled, twisted shaft, bone and charms hanging from
    it, and at its top a skull holding a glowing purple orb in bone claws."""
    L = 104
    # A gnarled shaft: a wandering path, knots, thicker at the foot.
    path = [(0, 0, 1), (1.4, 0.4, -14), (-1.6, -0.4, -30), (1.8, 0.6, -46), (-1.4, 0, -62), (1.2, 0.4, -78),
            (-0.6, 0, -L + 40)]
    m = tube(path, [2.9, 3.2, 3.4, 3.1, 3.3, 2.9, 2.6], 5, HEX_WOOD).jitter(0.35, 11)
    for x, z, r in ((2.6, -20, 2.2), (-2.8, -38, 2.4), (2.8, -56, 2.0), (-2.4, -70, 2.2), (1.6, -86, 1.8)):
        m += sphere((x, 0.6, z), (r, r * 0.9, r * 1.1), 5, 3, HEX_WOOD_LIGHT).jitter(0.3, int(z))
    # A bent root twisting off the shaft, with a leaf of cord.
    m += tube([(1.4, 0.4, -34), (6.0, 1.0, -38), (7.4, 0.6, -46)], [1.5, 1.2, 0.2], 4, HEX_WOOD)
    # Cord wraps and a bone bead string.
    m += bands([-8, -12], 3.4, STRAP, 2.2)
    m += tube([(-2.9, 1.2, -50), (0, 3.8, -54), (2.9, 1.2, -58)], [0.5, 0.5, 0.5], 4, STRAP)
    for x, y, z in ((-2.4, 2.4, -51.5), (0, 3.9, -54), (2.4, 2.4, -56.5)):
        m += sphere((x, y, z), (1.2, 1.2, 1.2), 4, 2, HEX_BONE)
    # Hanging charms: a feather, a teal stone, a crimson one and a small bone.
    for x, z, ln, color, glow in ((3.4, -60, 9, HEX_TEAL, True), (-3.6, -66, 12, HEX_CRIMSON, False),
                                  (3.6, -74, 8, HEX_BONE, False)):
        m += tube([(x * 0.7, 1.6, z), (x, 2.4, z - ln)], [0.3, 0.3], 3, STRAP)
        m += sphere((x, 2.4, z - ln - 1.0), (1.6, 1.2, 1.9), 4, 3, color, glow=glow)
    m += tube([(-1.6, 2.4, -62), (-3.0, 3.4, -70), (-2.6, 3.0, -79)], [0.9, 2.0, 0.0], 4, HEX_FEATHER, squash=0.35)
    m += tube([(1.8, 2.6, -68), (3.6, 3.6, -76), (3.0, 3.2, -85)], [0.9, 2.0, 0.0], 4, HEX_CRIMSON, squash=0.35)

    # The head, built upright (cranium up, the orb on top) and then turned so
    # that "up" is the tip, down the canvas.
    head = Mesh()
    head += sphere((0, 0, 0), (5.6, 5.0, 5.6), 7, 5, HEX_BONE)
    head += sphere((-1.8, 3.4, 2.4), (1.7, 1.2, 1.5), 4, 2, "#f5ecd4")
    head += box((0, 1.2, -5.4), (5.0, 4.0, 2.8), HEX_BONE_DARK, top_scale=(1.1, 1.0))
    for sx in (-1, 1):
        head += sphere((sx * 2.3, 4.2, 0.6), (1.5, 1.0, 1.7), 4, 2, SOOT_BLACK)
        head += sphere((sx * 2.3, 4.6, 0.6), (0.7, 0.4, 0.8), 3, 2, HEX_ORB_LIGHT, glow=True)
        head += box((sx * 1.4, 3.2, -5.4), (0.9, 0.6, 1.2), "#f5ecd4")
    head += box((0, 4.6, -2.4), (1.0, 0.9, 1.8), SOOT_BLACK)
    head += box((0, 3.2, -5.4), (0.9, 0.6, 1.2), "#f5ecd4")
    # Bone claws rising round the orb.
    for sx in (-1, 1):
        head += tube([(sx * 4.6, 0.6, 2.0), (sx * 7.4, 0.8, 7.0), (sx * 7.0, 0.8, 12.0), (sx * 3.4, 0.6, 15.0)],
                     [1.7, 1.5, 1.2, 0.0], 4, HEX_BONE)
    head += tube([(0, -3.4, 3.0), (0, -6.4, 8.0), (0, -4.6, 14.0), (0, -1.0, 15.4)], [1.7, 1.5, 1.2, 0.0], 4, HEX_BONE)
    # The orb: glowing, with a bright heart and a few sparks.
    head += sphere((0, 0.6, 9.8), (5.0, 5.0, 5.0), 7, 5, HEX_ORB, glow=True)
    head += sphere((-1.4, 3.0, 11.4), (2.0, 1.2, 2.4), 4, 2, HEX_ORB_LIGHT, glow=True)
    for x, y, z in ((6.8, 2.0, 16.0), (-7.0, 1.0, 14.0), (5.6, 3.0, 5.6), (-4.0, 4.0, 17.5)):
        spark = cone((x, y, z - 1.0), (x, y, z + 1.2), 0.8, 4, HEX_ORB_LIGHT, phase=0.3)
        spark.glow[:] = True
        head += spark
    # Hair of cord and feathers hanging from the jaw.
    for x, c in ((-2.4, HEX_TEAL), (0.0, HEX_CRIMSON), (2.4, HEX_FEATHER)):
        head += tube([(x, 1.4, -6.4), (x * 1.3, 2.0, -11.0)], [0.5, 0.2], 3, c, squash=0.5)
    head = head.scale(1.55, 1.55, 1.55).rot("y", 180).move(0, 0, -L + 38)
    return m + head


def bomb_king_maul():
    """Boom's maul: an oversized two-handed iron head studded with spikes on a
    thick banded haft, a big lit bomb dangling from a chain."""
    L = 110
    m = shaft(1, -L + 40, 3.8, WOOD_DARK, r1=4.2)
    m += bands([-6, -10, -34, -38], 4.8, STRAP, 2.4)
    m += bands([-60, -64], 5.0, MAUL_IRON_DARK, 2.6)
    m += sphere((0, 0, 1.0), (4.6, 4.6, 3.2), 5, 3, MAUL_IRON)
    # The head: a huge cylinder across the haft, banded and capped.
    hz0 = -L + 20
    m += tube([(-26, 0, hz0), (26, 0, hz0)], [20.0, 20.0], 8, MAUL_IRON, phase=0.5)
    m += tube([(-31, 0, hz0), (-26, 0, hz0)], [14.0, 20.0], 8, MAUL_IRON_LIGHT, phase=0.5)
    m += tube([(26, 0, hz0), (31, 0, hz0)], [20.0, 14.0], 8, MAUL_IRON_LIGHT, phase=0.5)
    for x in (-18, 0, 18):
        m += tube([(x - 1.6, 0, hz0), (x + 1.6, 0, hz0)], [21.4, 21.4], 8, MAUL_BAND, phase=0.5)
    m += box((0, 0, hz0 + 21.5), (16, 15, 4), MAUL_IRON_DARK)
    # Spikes: all round the end caps and along the top and bottom of the head.
    for sx in (-1, 1):
        m += cone((sx * 31, 0, hz0), (sx * 42, 0, hz0), 6.5, 6, NAIL)
        for a in range(0, 360, 60):
            r = math.radians(a + 30)
            m += cone((sx * 29, 11.5 * math.cos(r), hz0 + 11.5 * math.sin(r)),
                      (sx * 35, 18.0 * math.cos(r), hz0 + 18.0 * math.sin(r)), 2.6, 4, NAIL)
    for x in (-20, -10, 0, 10, 20):
        m += cone((x, 0, hz0 - 19.0), (x + 1.0, 0, hz0 - 28.0), 3.0, 4, NAIL)
        m += cone((x, 9.0, hz0 + 14.0), (x, 17.0, hz0 + 18.0), 2.4, 4, NAIL)
    for x, z in ((-12, hz0 + 6), (12, hz0 - 6), (-6, hz0 - 8), (6, hz0 + 9)):
        m += cone((x, 18.0, z), (x, 24.0, z), 2.4, 4, NAIL)
    # The bomb, hung by a chain from the haft above the head: round, black,
    # with a brass cap and a lit fuse.
    bx, by, bz, r = 14.0, 3.0, -L + 56, 9.0
    m += sphere((4.2, 0, -L + 76), (2.2, 2.2, 2.2), 4, 2, MAUL_BAND)
    m += box((2.0, 0, -L + 76), (5.0, 4.0, 5.0), MAUL_IRON_DARK)
    link_path = [(4.2, 0.6, -L + 76), (8.5, 1.4, -L + 72), (12.0, 2.2, -L + 66), (bx, by, bz + r)]
    m += tube(link_path, [0.9, 0.9, 0.9, 0.9], 4, IRON)
    for k in range(4):
        t = (k + 0.5) / 4
        m += sphere((4.2 + (bx - 4.2) * t, 0.6 + (by - 0.6) * t, -L + 76 + (bz + r - (-L + 76)) * t), (1.6, 1.0, 1.2), 4, 2,
                    MAUL_IRON_LIGHT)
    m += sphere((bx, by, bz), (r, r, r), 8, 5, BOMB_BLACK)
    m += sphere((bx - 2.4, by + 4.4, bz + 3.0), (2.2, 1.6, 2.2), 4, 2, BOMB_SHINE)
    m += column([(bz + r * 0.78, r * 0.34, r * 0.34, bx, by), (bz + r * 1.12, r * 0.44, r * 0.44, bx, by)], 6, BRASS)
    m += column([(bz + r * 1.12, r * 0.44, r * 0.44, bx, by), (bz + r * 1.3, r * 0.38, r * 0.38, bx, by)], 6, BRASS_DARK)
    fuse = [(bx, by, bz + r * 1.25), (bx + 1.2, by, bz + r * 1.8), (bx + 3.8, by, bz + r * 2.0),
            (bx + 6.0, by, bz + r * 1.8)]
    m += tube(fuse, [0.7, 0.7, 0.6, 0.55], 4, FUSE)
    m += sphere((bx + 6.8, by, bz + r * 1.75), (1.9, 1.9, 1.9), 4, 2, SPARK, glow=True)
    m += sphere((bx + 7.4, by, bz + r * 1.9), (1.0, 1.0, 1.0), 4, 2, "#fff0b0", glow=True)
    return m


WEAPONS = {
    "warlord_cleaver": (warlord_cleaver, (80, 130), False),
    "hexmaster_staff": (hexmaster_staff, (40, 112), False),
    "bomb_king_maul": (bomb_king_maul, (86, 124), False),
}
