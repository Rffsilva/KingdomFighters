"""The Graveyard bosses' weapons (docs/design/races.md): grander than the
skeleton soldiers', drawn like the other held weapons (grip at the top, modeled
along -z). weapons.py merges WEAPONS from here.

  bone_king_halberd        the Bone King: a long halberd, a haft of stacked vertebrae, a great
                           serrated bone blade and a crowned skull under it
  lich_staff               the Lich: a gnarled bandaged staff topped by a skull holding green flame
  grave_knight_greatsword  the Grave Knight: a huge two-handed notched greatsword of rusted black steel
"""
import math

from weapons import *  # noqa: F401,F403 (the shapes and the colors)

# --- Colors of the three bosses' weapons ---
OSSEOUS = "#e9e1c9"
OSSEOUS_SHADE = "#bdb292"
OSSEOUS_DARK = "#8c8268"
KING_IRON = "#3a3942"
KING_IRON_LIGHT = "#5e5d6a"
RUSTY = "#70452f"
RUSTY_DARK = "#4a2f24"
RUSTY_LIGHT = "#946046"
ROYAL = "#4d2670"
ROYAL_DARK = "#2f1848"
TRIM_GOLD = "#d6aa42"
TRIM_GOLD_DARK = "#97742a"
VIOLET_COLD = "#9a82ff"
LICH_WOOD = "#3a3040"
LICH_WOOD_LIGHT = "#5a4a62"
LICH_GLOW = "#7dffa0"
LICH_GLOW_DARK = "#3dd86c"
LICH_FLAME = "#c8ffd8"
BANDAGE = "#c4bc98"
BANDAGE_DARK = "#8f8868"
KNIGHT_STEEL = "#2f2e37"
KNIGHT_STEEL_MID = "#484753"
KNIGHT_EDGE = "#8e8d9a"
SOCKET = "#241e22"


def glowing(mesh):
    mesh.glow[:] = True
    return mesh


def bone_curve(points, radii, color=OSSEOUS, n=5):
    return tube(points, radii, n, color)


def crescent(outer, inner, thick, color, inset=0.3):
    """A flat crescent in the x-z plane between two curves (lists of (x, z) of
    the same length that meet at their ends), thick in y, its faces sloping to
    a ridge along the middle of the band."""
    import numpy as np
    layers = []
    for w, k in ((thick / 2, inset), (0.0, 0.0), (-thick / 2, inset)):
        pts = []
        for (ox, oz), (ix, iz) in zip(outer, inner):
            mx, mz = (ox + ix) / 2, (oz + iz) / 2
            pts.append(((ox + (mx - ox) * k, w, oz + (mz - oz) * k), (ix + (mx - ix) * k, w, iz + (mz - iz) * k)))
        layers.append(pts)
    tris = []
    for a, b in zip(layers, layers[1:]):
        for i in range(len(a) - 1):
            for side in (0, 1):
                p0, p1 = a[i][side], a[i + 1][side]
                q0, q1 = b[i][side], b[i + 1][side]
                tris += [(p0, p1, q1), (p0, q1, q0)]
    for layer in (layers[0], layers[-1]):
        for i in range(len(layer) - 1):
            tris += [(layer[i][0], layer[i + 1][0], layer[i + 1][1]), (layer[i][0], layer[i + 1][1], layer[i][1])]
    return Mesh.of(tris, color)


# =====================================================================

def bone_king_halberd():
    """The Bone King's halberd: a haft of stacked vertebrae wrapped in royal
    purple, a long serrated bone axe blade with a gold edge, a reverse hook of
    ribs, a great spike of thigh bone and a little crowned skull under the
    head, its eyes lit cold violet. Longer and grander than the soldiers'."""
    L = 122
    # The haft: an iron core, vertebrae stacked on it, gold collars.
    m = shaft(1, -L + 38, 2.6, KING_IRON, r1=3.0)
    k = 0
    z = -12.0
    while z > -L + 46:
        v = box((0, 0, z), (7.0, 6.2, 4.2), OSSEOUS if k % 2 == 0 else OSSEOUS_SHADE, top_scale=(0.9, 0.9)).rot("z", 18 * (k % 3))
        v += box((0, -3.0, z), (1.6, 2.6, 5.0), OSSEOUS_SHADE)
        m += v
        z -= 5.0
        k += 1
    m += bands([-4, -8], 4.0, ROYAL, 3.0)
    m += bands([-L + 52, -L + 56], 4.2, TRIM_GOLD, 2.4)
    m += bands([-34], 4.6, TRIM_GOLD_DARK, 2.0)
    # A pommel: a bone knob with a gold cap.
    m += sphere((0, 0, 2.0), (4.2, 4.2, 3.6), 5, 3, OSSEOUS)
    m += cone((0, 0, 3.0), (0, 0, 9.0), 2.4, 5, TRIM_GOLD)
    # A ragged royal pennant tied under the head.
    for dx, ln, c in ((2.6, 30, ROYAL), (-1.0, 38, ROYAL_DARK), (-4.2, 24, ROYAL)):
        m += blade([(dx - 2.6, -L + 58), (dx + 2.6, -L + 58), (dx + 2.0, -L + 58 - ln), (dx - 0.6, -L + 58 - ln - 4),
                    (dx - 2.4, -L + 58 - ln + 2)], 1.0, c, inset=0.1).move(0, 4.2, 0)
    # The blade: a great crescent of bone, its horns toward the haft, a serrated
    # edge with a worn gold strip, a pierced eye and a plate over its heart.
    zc = -L + 30
    phis = [math.radians(v) for v in (-80, -60, -40, -20, 0, 20, 40, 60, 80)]
    outer = [(6 + 27.9 * math.cos(f), zc + 33 * math.sin(f)) for f in phis]
    inner = [(6 + 12 * math.cos(f), zc + 33 * math.sin(f) * 0.96) for f in phis]
    m += crescent(outer, inner, 5.0, OSSEOUS, inset=0.35)
    m += crescent([(6 + 28.26 * math.cos(f), zc + 33.4 * math.sin(f)) for f in phis],
                  [(6 + 25.56 * math.cos(f), zc + 32.0 * math.sin(f)) for f in phis], 5.3, OSSEOUS_SHADE, inset=0.2)
    m += crescent([(6 + 28.44 * math.cos(f), zc + 33.0 * math.sin(f)) for f in phis[2:7]],
                  [(6 + 26.64 * math.cos(f), zc + 31.6 * math.sin(f)) for f in phis[2:7]], 5.5, TRIM_GOLD, inset=0.1)
    for deg in (-60, -40, -20, 0, 20, 40, 60):
        f = math.radians(deg)
        bx, bz = 6 + 27.9 * math.cos(f), zc + 33 * math.sin(f)
        nx, nz = math.cos(f), math.sin(f)
        m += cone((bx - nx * 2.0, 0, bz - nz * 2.0), (bx + nx * 5.4, 0, bz + nz * 5.4 - 1.2), 2.3, 4, OSSEOUS)
    # The body of the blade where it meets the haft: a block with a pierced eye and an iron plate.
    m += blade([(1, zc + 16), (20, zc + 20), (25, zc), (20, zc - 20), (1, zc - 16)], 5.2, OSSEOUS, inset=0.3)
    m += blade([(11, zc + 11), (19, zc + 3), (11, zc - 11), (6, zc)], 5.4, SOCKET, inset=0.1)
    m += blade([(18, zc + 6), (24, zc + 4), (25, zc - 6), (19, zc - 8)], 5.5, KING_IRON, inset=0.2)
    for x, zz in ((20, zc + 3), (23, zc + 2), (21.5, zc - 5)):
        m += sphere((x, 2.9, zz), (1.2, 0.8, 1.2), 4, 2, KING_IRON_LIGHT)
    # The great spike on the end of the haft.
    m += box((0, 0, -L + 42), (8.4, 7.2, 5.0), RUSTY, top_scale=(0.8, 0.8))
    m += cone((0, 0, -L + 40), (0, 0, -L - 12), 4.2, 5, OSSEOUS)
    m += cone((0, 0, -L + 36), (0, 0, -L - 12), 2.4, 5, OSSEOUS_SHADE)
    m += sphere((0, 0, -L + 41), (4.8, 4.8, 3.2), 5, 3, TRIM_GOLD)
    # The king's small skull above the blade, wearing a crown, eyes lit.
    head = Mesh()
    head += sphere((0, 0, 0), (4.8, 4.4, 4.8), 6, 4, OSSEOUS)
    head += box((0, 1.0, -4.6), (4.6, 3.6, 2.6), OSSEOUS_SHADE)
    for sx in (-1, 1):
        head += sphere((sx * 2.0, 3.6, 0.4), (1.5, 0.9, 1.6), 4, 2, SOCKET)
        head += glowing(sphere((sx * 2.0, 4.0, 0.4), (0.7, 0.4, 0.8), 3, 2, VIOLET_COLD))
    head += column([(3.2, 4.4, 4.0), (4.4, 4.6, 4.2)], 8, TRIM_GOLD)
    for a in range(0, 360, 60):
        r = math.radians(a)
        head += cone((4.6 * math.sin(r), 4.2 * math.cos(r), 4.2), (4.9 * math.sin(r), 4.5 * math.cos(r), 8.6), 1.4, 4, TRIM_GOLD)
    m += head.scale(1.55).rot("y", 180).move(0, 7.6, -L + 60)
    return m


def lich_staff():
    """The Lich's staff: a gnarled dark shaft wound with bandages and hung with
    bones and charms, and at its top a big skull held in three bone claws, a
    tall green flame burning from its open crown."""
    L = 108
    path = [(0, 0, 1), (1.2, 0.4, -14), (-1.4, -0.4, -30), (1.6, 0.6, -46), (-1.2, 0, -62), (1.0, 0.4, -78),
            (-0.4, 0, -L + 40)]
    m = tube(path, [3.3, 3.7, 3.9, 3.6, 3.8, 3.3, 3.0], 5, LICH_WOOD).jitter(0.35, 13)
    for x, z, r in ((2.6, -22, 2.2), (-2.8, -40, 2.4), (2.8, -58, 2.0), (-2.4, -72, 2.2)):
        m += sphere((x, 0.6, z), (r, r * 0.9, r * 1.1), 5, 3, LICH_WOOD_LIGHT).jitter(0.3, int(z))
    # Bandages wound round the grip and the middle, dangling ends.
    m += bands([-6, -10, -14, -18], 3.6, BANDAGE, 2.4)
    m += bands([-50, -53.5, -57], 3.9, BANDAGE_DARK, 2.4)
    m += tube([(3.4, 1.0, -57), (6.0, 2.4, -66), (5.0, 2.8, -76)], [1.2, 1.1, 0.0], 4, BANDAGE, squash=0.4)
    m += tube([(-3.4, 1.0, -53), (-6.4, 2.2, -62), (-5.6, 2.6, -70)], [1.2, 1.1, 0.0], 4, BANDAGE_DARK, squash=0.4)
    # Hanging bones and a glowing charm.
    for x, z, ln, glow in ((3.6, -66, 10, False), (-3.8, -74, 13, False)):
        m += tube([(x * 0.7, 1.6, z), (x, 2.6, z - ln)], [0.4, 0.4], 3, STRAP)
        if glow:
            m += glowing(sphere((x, 2.6, z - ln - 1.0), (1.8, 1.4, 2.0), 4, 3, LICH_GLOW))
        else:
            m += box((x, 2.6, z - ln - 1.6), (2.2, 1.6, 4.0), OSSEOUS, top_scale=(0.8, 1.0))
    m += glowing(sphere((2.8, 2.8, -84), (1.9, 1.5, 2.2), 4, 3, LICH_GLOW))
    m += tube([(2.8, 2.0, -80), (2.8, 2.6, -83)], [0.4, 0.4], 3, STRAP)
    # The head, built upright (flame up) and turned so "up" is the tip, down the canvas.
    head = Mesh()
    # A ring of gold under the skull, the claws rising from it.
    head += column([(-8.6, 3.4, 3.4), (-6.4, 4.4, 4.4), (-5.0, 3.6, 3.6)], 6, TRIM_GOLD_DARK)
    head += sphere((0, 0, 0), (6.4, 5.8, 6.4), 7, 5, OSSEOUS)
    head += sphere((-2.2, 3.8, 3.0), (2.0, 1.3, 1.7), 4, 2, "#f6efd8")
    head += box((0, 1.4, -6.2), (6.0, 4.6, 3.2), OSSEOUS_SHADE, top_scale=(1.1, 1.0))
    for sx in (-1, 1):
        head += sphere((sx * 2.7, 4.8, 0.8), (1.8, 1.2, 2.0), 4, 2, SOCKET)
        head += glowing(sphere((sx * 2.7, 5.3, 0.8), (0.95, 0.5, 1.1), 3, 2, LICH_GLOW))
        head += box((sx * 1.7, 3.6, -6.2), (1.1, 0.7, 1.5), "#f6efd8")
    head += box((0, 5.2, -2.8), (1.2, 1.0, 2.2), SOCKET)
    head += box((0, 3.6, -6.2), (1.1, 0.7, 1.5), "#f6efd8")
    # The open crown of the skull: a dark hollow with a ring of bone teeth around it.
    head += column([(5.2, 4.0, 3.6), (6.0, 3.4, 3.0)], 7, SOCKET)
    for a in range(0, 360, 45):
        r = math.radians(a)
        head += cone((3.8 * math.sin(r), 3.4 * math.cos(r), 5.0), (4.4 * math.sin(r), 3.9 * math.cos(r), 9.6 + (a % 90) / 45.0), 1.2,
                     4, OSSEOUS)
    # Three claws of bone holding the skull.
    for a in (70, 140, 220, 290):
        r = math.radians(a)
        head += tube([(5.0 * math.sin(r), 4.4 * math.cos(r), -6.0), (8.4 * math.sin(r), 7.6 * math.cos(r), -1.0),
                      (8.2 * math.sin(r), 7.2 * math.cos(r), 5.0), (5.0 * math.sin(r), 4.6 * math.cos(r), 8.8)],
                     [1.6, 1.5, 1.3, 0.0], 4, OSSEOUS)
    # The flame: layered tongues of green glow, a pale core, a few sparks.
    flame = Mesh()
    flame += tube([(0, 0, 4.6), (1.0, 0, 12.0), (-1.4, 0, 20.0), (1.2, 0, 28.0)], [4.6, 4.0, 2.6, 0.0], 6, LICH_GLOW_DARK)
    flame += tube([(-2.6, 0.4, 5.0), (-6.0, 0.2, 10.0), (-5.6, 0.2, 16.0), (-8.4, 0.2, 21.0)], [2.8, 2.6, 1.8, 0.0], 5,
                  LICH_GLOW_DARK)
    flame += tube([(2.8, 0.2, 5.0), (6.6, 0.4, 10.0), (6.0, 0.4, 17.0), (9.0, 0.4, 20.0)], [2.8, 2.6, 1.8, 0.0], 5,
                  LICH_GLOW_DARK)
    flame += tube([(0, 0.8, 5.0), (0.6, 0.8, 11.0), (-0.8, 0.8, 17.0), (0.6, 0.8, 22.0)], [3.2, 2.8, 1.8, 0.0], 5, LICH_GLOW)
    flame += tube([(0, 1.2, 5.2), (0.2, 1.2, 9.0), (-0.4, 1.2, 13.0)], [1.9, 1.6, 0.0], 4, LICH_FLAME)
    head += glowing(flame)
    for x, y, z in ((7.6, 1.6, 16.0), (-8.0, 1.0, 12.0), (3.4, 2.4, 28.0), (-4.4, 2.0, 24.0)):
        head += glowing(cone((x, y, z - 1.0), (x, y, z + 1.4), 1.0, 4, LICH_FLAME, phase=0.3))
    # Rags and a dangling bone from the jaw.
    for x, c in ((-2.4, BANDAGE_DARK), (0.0, BANDAGE), (2.4, BANDAGE_DARK)):
        head += tube([(x, 1.8, -7.8), (x * 1.3, 2.4, -12.4)], [0.8, 0.2], 3, c, squash=0.4)
    head = head.scale(1.6, 1.6, 1.6).rot("y", 180).move(0, 0, -L + 36)
    return m + head


def grave_knight_greatsword():
    """The Grave Knight's greatsword: a huge two-handed blade of rusted black
    steel, its edges notched and chipped, a worn bright edge, a long guard
    bent down at the ends, a black leather grip and a heavy pommel; a cracked
    bone-white mark on the ricasso and a cold violet line down the fuller."""
    L = 126
    m = shaft(1, -23, 2.6, STRAP, r1=2.8)
    m += bands([-4, -8, -12, -16, -20], 3.3, KNIGHT_STEEL_MID, 1.6)
    # The pommel: a heavy rusted disc with a knob.
    m += sphere((0, 0, 2.6), (5.2, 5.2, 4.2), 6, 3, RUSTY_DARK)
    m += sphere((0, 0, 3.2), (3.0, 3.0, 3.0), 5, 3, RUSTY_LIGHT)
    # The guard: a long bar bent down at the ends, with bone-capped tips.
    m += box((0, 0, -25.0), (32.0, 5.0, 4.4), RUSTY_DARK)
    for sx in (-1, 1):
        m += blade([(sx * 15.0, -23.0), (sx * 15.0, -27.0), (sx * 20.0, -34.0), (sx * 22.0, -32.0), (sx * 18.0, -22.5)], 4.6,
                   RUSTY, inset=0.2)
        m += cone((sx * 21.0, 0, -32.5), (sx * 22.6, 0, -39.0), 2.4, 4, OSSEOUS)
    m += box((0, 0, -25.4), (9.0, 6.4, 5.6), KNIGHT_STEEL_MID)
    # The blade: long and broad, tapering to the point; the edges notched.
    half = 9.2
    left = [(-half, -28.0), (-half - 0.2, -42.0), (-half + 1.8, -45.5), (-half, -49.0), (-half, -62.0), (-half + 2.2, -65.5),
            (-half, -69.0), (-half, -84.0), (-half + 2.0, -88.0), (-half, -92.0), (-half, -104.0),
            (-half + 3.0, -112.0), (-1.5, -L + 2.0)]
    right = [(half, -28.0), (half + 0.2, -38.0), (half, -43.0), (half - 2.0, -46.5), (half, -50.0), (half, -66.0),
             (half - 2.4, -70.0), (half, -74.0), (half, -92.0), (half - 2.2, -96.0), (half, -100.0), (half, -106.0),
             (half - 2.6, -113.0), (1.5, -L + 2.0)]
    outline = [(-half, -28.0)] + left[1:] + [(0, -L - 2.0)] + list(reversed(right[1:]))
    m += blade(outline, 4.8, KNIGHT_STEEL, inset=0.3)
    # The worn bright edges, along each side.
    for sx, pts in ((-1, left[1:-1]), (1, right[1:-1])):
        strip_pts = [(x, z) for x, z in pts] + [(x - sx * 2.2, z) for x, z in reversed(pts)]
        m += blade(strip_pts, 4.9, KNIGHT_EDGE, inset=0.15)
    # The fuller: a darker groove with a cold violet light in it.
    m += blade([(-1.8, -34.0), (1.8, -34.0), (1.4, -104.0), (0, -112.0), (-1.4, -104.0)], 5.0, KNIGHT_STEEL_MID, inset=0.3)
    m += glowing(blade([(-0.6, -52.0), (0.6, -52.0), (0.5, -98.0), (-0.5, -98.0)], 5.1, VIOLET_COLD, inset=0.0))
    # Rust patches and rivets.
    for pts in (((-6.0, -52.0), (-1.5, -57.0), (-3.5, -64.0), (-7.0, -60.0)),
                ((2.0, -76.0), (6.4, -80.0), (5.0, -88.0), (1.6, -84.0)),
                ((-6.0, -92.0), (-2.4, -96.0), (-4.2, -102.0))):
        m += blade(list(pts), 5.0, RUSTY, inset=0.1)
    # The ricasso: a plate with the cracked heraldic mark.
    m += blade([(-6.4, -29.0), (6.4, -29.0), (6.8, -38.0), (0, -45.0), (-6.8, -38.0)], 5.1, KNIGHT_STEEL_MID, inset=0.2)
    m += blade([(-4.2, -31.0), (4.2, -31.0), (4.4, -37.0), (0, -42.0), (-4.4, -37.0)], 5.3, OSSEOUS, inset=0.15)
    m += blade([(-0.6, -30.5), (0.8, -34.0), (-0.8, -37.0), (0.6, -40.0), (-0.4, -43.0), (-1.4, -39.6), (-0.2, -37.0),
                (-1.6, -34.0)], 5.5, SOCKET, inset=0.0)
    for x, z in ((-5.0, -31.4), (5.0, -31.4)):
        m += sphere((x, 2.6, z), (0.9, 0.9, 0.9), 4, 2, KNIGHT_EDGE)
    return m


WEAPONS = {
    "bone_king_halberd": (bone_king_halberd, (84, 136), False),
    "lich_staff": (lich_staff, (46, 126), False),
    "grave_knight_greatsword": (grave_knight_greatsword, (58, 132), False),
}
