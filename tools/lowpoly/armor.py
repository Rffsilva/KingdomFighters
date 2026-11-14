"""Every armor set as low-poly models built around the base human (human.py).

Each set maps slots to (art folder, builder): helm and chest builders give a
mesh in the fighter's space, pants builders take the walk frame, gloves give
the arm (hanging down from the shoulder at the origin). The archetype looks
follow docs/design/art-style.md (Archetypes): the reference's dark steel and
deep red for the Barbarian's Warlord set, violet and crystal for the Wizard,
and so on.
"""
import math

import human as H
from human import (ANKLE_Z, FIST_Z, HEAD_Z, HIP_X, HIP_Z, KNEE_Z, NECK_Z, SHOULDER_X, SHOULDER_Z, SKULL,
                   SKULL_TOP, boot_mesh, fist, hz, legs_piece, on_skull, shin_tube, thigh_tube, torso)
from mesh import Mesh, box, column, cone, loft, ring, slab, sphere, tube

# --- Materials ---
STEEL_DARK = "#4a4d55"      # the reference's armor
STEEL_MID = "#6b6f78"
STEEL = "#9aa0aa"
STEEL_LIGHT = "#c9ced6"
IRON = "#7c7f88"
GOLD = "#d9a83e"
GOLD_DARK = "#9c7330"
CAPE_RED = "#8e1f24"
CRIMSON = "#a8242f"
LEATHER = "#8a5634"
LEATHER_DARK = "#5e3a24"
LEATHER_LIGHT = "#b07a4c"
STRAP = "#3e2a1e"
FUR = "#7a5c44"
FUR_LIGHT = "#a3825f"
BONE = "#e3d6b8"
OCHRE = "#b0813e"
VIOLET = "#5e3b8f"
VIOLET_DARK = "#3f2766"
VIOLET_LIGHT = "#8462b8"
CRYSTAL = "#bfe0ff"
TEAL = "#2f5c68"
TEAL_DARK = "#1d3c48"
WINE = "#7f2236"
SILVER = "#d4d9e2"
RUFF = "#efe8da"
BLACK_LEATHER = "#3a2e32"
FEATHER = "#efe6d6"
IVORY = "#ece4d0"
IVORY_DARK = "#c9bea4"
STOLE = "#a3243a"
DAWN = "#ffd47a"
BRONZE = "#c08a48"
BRONZE_DARK = "#8a5c2e"
CREST = "#b0242e"
TABARD = "#ebe5d6"
CROSS = "#b3242c"
MAIL = "#8d929c"
BARK = "#6a4c36"
BARK_DARK = "#4a3426"
MOSS = "#5f8c3a"
MOSS_DARK = "#3e6028"
LEAF = "#7fb83a"
ANTLER = "#e6dcc0"
SHADOW = "#3a3e52"
SHADOW_DARK = "#262838"
SHADOW_LIGHT = "#5c6280"
FROST = "#7fd8e8"
BLOOD = "#962030"
INKBLUE = "#344670"
INKBLUE_DARK = "#222e50"
PARCH = "#eedeb4"
PARCH_DARK = "#c6ac7c"
SAFFRON = "#e0802c"
SAFFRON_DARK = "#a8541e"
WRAP = "#eee6d4"
BEAD = "#68402a"
LINEN = H.LINEN
SKIN = H.SKIN


# --- Shared shapes ---

def ring_band(z0, z1, rx, ry, color, n=8, cy=0.0):
    return column([(z0, rx, ry, 0, cy), (z1, rx, ry, 0, cy)], n, color)


def torso_band(z0, z1, pad, color, n=8):
    """A band hugging the torso between two heights (a belt, a sash)."""
    def at(z):
        for a, b in zip(H.TORSO, H.TORSO[1:]):
            if a[0] <= z <= b[0]:
                t = (z - a[0]) / (b[0] - a[0])
                return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[4] + (b[4] - a[4]) * t
        return H.TORSO[0][1], H.TORSO[0][2], 0
    rx0, ry0, cy0 = at(z0)
    rx1, ry1, cy1 = at(z1)
    return column([(z0, rx0 + pad, ry0 + pad, 0, cy0), (z1, rx1 + pad, ry1 + pad, 0, cy1)], n, color)


def pauldron(side, color, size=1.0, trim=None, layers=2):
    """A layered shoulder plate over the shoulder joint."""
    x = side * (SHOULDER_X - 1.0)
    m = Mesh()
    for k in range(layers):
        s = size * (1.0 - 0.14 * k)
        z = SHOULDER_Z + 2.5 - k * 3.6 * size
        dome = sphere((0, 0, 0), (7.4 * s, 7.0 * s, 4.6 * s), 6, 3, color if k == 0 else trim or color)
        dome = dome.rot("y", side * 24).move(x + side * (1.6 + k * 0.8) * size, 0.4, z)
        m += dome
    return m


def cape(color, top=SHOULDER_Z + 1.5, bottom=10.0, spread=1.0, rows=6, cols=7, back=1.0, seed=3):
    """A cloth cape from the shoulders down the back, flaring and folded,
    its hem cut in points. One color (capes are dyed by their color), so its
    detail is all shape (art review 2026-11-10: the backs were flat sheets):
    deep folds that the flat shading picks out, a rolled hem and a collar roll."""
    pts = []
    rx_top, ry_top = 13.5, 8.8
    long = rows >= 4
    for i in range(rows + 1):
        t = i / rows
        z = top + (bottom - top) * t
        rx = rx_top + 5.5 * t * spread
        ry = ry_top + 4.0 * t * back + 1.2
        row = []
        for j in range(cols + 1):
            u = j / cols
            a = math.radians(95 + 170 * u)
            fold = (2.4 if long else 1.2) * math.sin(u * math.pi * 4) * t
            z_j = z
            if i == rows:
                z_j += 2.6 * (j % 2)
            row.append(((rx + fold) * math.sin(a), (ry + fold) * math.cos(a) - 0.5, z_j))
        pts.append(row)
    tris = []
    for i in range(rows):
        for j in range(cols):
            a, b, c, d = pts[i][j], pts[i][j + 1], pts[i + 1][j + 1], pts[i + 1][j]
            tris += [(a, b, c), (a, c, d)]
    m = Mesh.of(tris, color).jitter(0.35, seed)
    if long:
        # The rolled hem: a lip turned out along the bottom edge.
        hem = [(p[0] * 1.06, p[1] * 1.06 - 0.6, p[2] + 1.6) for p in pts[rows]]
        lip = []
        for j in range(cols):
            a, b, c, d = pts[rows][j], pts[rows][j + 1], hem[j + 1], hem[j]
            lip += [(a, b, c), (a, c, d)]
        m += Mesh.of(lip, color)
        # The collar roll across the shoulders.
        m += tube([pts[0][j] for j in range(0, cols + 1)], [1.5] * (cols + 1), 4, color)
    return m


def skirt(z_top, z_bottom, r_top, r_bottom, color, n=10, points=0, seed=5, cy=0.3, flare_back=1.0):
    """A skirt (robe, tabard tail, coat): a loft flaring downward, the hem
    cut in `points` (0 = straight)."""
    rings = []
    rows = 3
    for i in range(rows + 1):
        t = i / rows
        z = z_top + (z_bottom - z_top) * t
        rx = r_top[0] + (r_bottom[0] - r_top[0]) * t
        ry = r_top[1] + (r_bottom[1] - r_top[1]) * t
        r = ring(0, cy, z, rx, ry, n)
        if i == rows and points:
            r = [(p[0], p[1], p[2] + (1.8 if k % 2 else 0.0)) for k, p in enumerate(r)]
        rings.append(r)
    return loft(rings, color, cap_bottom=False, cap_top=False).jitter(0.25, seed)


def fur_ring(z, rx, ry, color, light, n=9, size=3.6, seed=7):
    """Tufts of fur around a ring: jittered low-poly blobs."""
    m = Mesh()
    for k in range(n):
        a = 2 * math.pi * k / n
        c = (rx * math.sin(a), ry * math.cos(a), z + (0.8 if k % 2 else 0.0))
        m += sphere(c, (size, size * 0.9, size * 0.8), 5, 3, light if k % 2 else color)
    return m.jitter(0.5, seed)


def emblem_cross(center, size, color, thick=0.8, axis="y"):
    """A flat cross set on a surface facing +y."""
    cx, cy, cz = center
    s = size
    m = box((cx, cy, cz), (s * 0.32, thick, s), color)
    m += box((cx, cy, cz + s * 0.12), (s * 0.75, thick, s * 0.3), color)
    return m


def sun(center, r, color, rays=8, thick=0.8):
    """A sun: a disc with pointed rays, flat on a surface facing +y."""
    pts = []
    for k in range(rays * 2):
        a = math.pi * k / rays
        rr = r if k % 2 == 0 else r * 0.62
        pts.append((rr * math.cos(a), rr * math.sin(a)))
    m = slab(pts, thick, color, axis="y")
    return m.move(*center)


def torso_radius(z, pad=0.0):
    """The torso's half width and depth at height z."""
    for a, b in zip(H.TORSO, H.TORSO[1:]):
        if a[0] <= z <= b[0]:
            t = (z - a[0]) / (b[0] - a[0])
            return a[1] + (b[1] - a[1]) * t + pad, a[2] + (b[2] - a[2]) * t + pad
    s = H.TORSO[0] if z < H.TORSO[0][0] else H.TORSO[-1]
    return s[1] + pad, s[2] + pad


def front(z, pad=0.0, cx=0.0):
    """The front surface of the torso at height z: (x, y, z)."""
    for a, b in zip(H.TORSO, H.TORSO[1:]):
        if a[0] <= z <= b[0]:
            t = (z - a[0]) / (b[0] - a[0])
            ry = a[2] + (b[2] - a[2]) * t + pad
            cy = a[4] + (b[4] - a[4]) * t
            return (cx, cy + ry, z)
    return (cx, H.TORSO[0][2] + pad, z)


def back(z, pad=0.0, cx=0.0):
    """The back surface of the torso at height z: (x, y, z)."""
    f = front(z, 0.0, cx)
    for a_, b_ in zip(H.TORSO, H.TORSO[1:]):
        if a_[0] <= z <= b_[0]:
            t = (z - a_[0]) / (b_[0] - a_[0])
            cy = a_[4] + (b_[4] - a_[4]) * t
            return (cx, 2 * cy - f[1] - pad, z)
    return (cx, -f[1] - pad, z)


# What a set carries on its back (gear review 2026-11-11: many backs were a plain sheet, and the back is what
# the player sees most). Each lies outside a cape's reach (`out`), in its own colors so a set's dye leaves it.

def quiver(leather=LEATHER_DARK, trim=LEATHER, shaft=PARCH_DARK, fletch=FEATHER, out=3.0, arrows=4):
    """A quiver slung across the back from the right hip to over the left shoulder, arrows' fletchings showing."""
    lo = back(HIP_Z + 4.0, out, 8.0)
    hi = back(SHOULDER_Z + 1.0, out + 0.6, -6.0)
    m = tube([lo, hi], [3.0, 3.4], 6, leather)
    m += tube([(lo[0] + (hi[0] - lo[0]) * 0.86, hi[1], lo[2] + (hi[2] - lo[2]) * 0.86), hi], [3.7, 3.7], 6, trim)
    dx, dz = hi[0] - lo[0], hi[2] - lo[2]
    ln = math.hypot(dx, dz)
    ux, uz = dx / ln, dz / ln
    for k in range(arrows):
        off = (k - (arrows - 1) / 2.0) * 1.3
        b0 = (hi[0] + off * uz, hi[1] - 0.4 * (k % 2), hi[2] - off * ux)
        b1 = (b0[0] + ux * (5.0 + k % 2), b0[1], b0[2] + uz * (5.0 + k % 2))
        m += tube([b0, b1], [0.45, 0.45], 3, shaft)
        m += cone((b1[0] - ux * 2.6, b1[1], b1[2] - uz * 2.6), (b1[0] + ux * 0.6, b1[1], b1[2] + uz * 0.6), 1.3, 3, fletch, squash=0.4)
    # The strap across the chest.
    m += tube([front(SHOULDER_Z + 1.0, 1.4, -6.0), front(40.0, 1.6, 1.0), front(HIP_Z + 4.0, 1.5, 8.0)], [0.9] * 3, 4, trim)
    return m


def back_sheaths(leather=BLACK_LEATHER, hilt=STEEL_DARK, pommel=SILVER, out=2.4, crossed=True, glow=None):
    """Two short blades sheathed on the back, crossed, hilts over the shoulders (one, low and level, when not)."""
    m = Mesh()
    if not crossed:
        a_, b_ = back(HIP_Z + 5.0, out, -7.0), back(HIP_Z + 6.0, out, 6.0)
        m += tube([a_, b_], [1.5, 1.2], 4, leather)
        m += tube([b_, (b_[0] + 3.6, b_[1], b_[2] + 0.3)], [0.9, 0.9], 4, hilt)
        return m
    for side in (-1, 1):
        lo = back(HIP_Z + 5.0, out + (0.9 if side > 0 else 0.0), -side * 7.5)
        hi = back(SHOULDER_Z + 2.0, out + (0.9 if side > 0 else 0.0), side * 8.5)
        m += tube([lo, hi], [1.2, 1.7], 4, leather)
        ux, uz = hi[0] - lo[0], hi[2] - lo[2]
        ln = math.hypot(ux, uz)
        ux, uz = ux / ln, uz / ln
        m += box((hi[0] + ux * 0.6, hi[1], hi[2] + uz * 0.6), (4.6, 1.0, 1.0), pommel).rot("y", -side * 30, about=hi)
        tip = (hi[0] + ux * 5.0, hi[1], hi[2] + uz * 5.0)
        m += tube([hi, tip], [0.9, 0.9], 4, hilt)
        g = sphere(tip, (1.2, 1.2, 1.2), 4, 2, glow if glow else pommel)
        if glow:
            g.glow[:] = True
        m += g
    return m


def scroll_case(case=LEATHER_DARK, cap=GOLD, out=2.6):
    """A scroll case slung level across the small of the back, a rolled sheet showing at one end."""
    a_, b_ = back(HIP_Z + 9.0, out, -9.0), back(HIP_Z + 11.0, out, 9.0)
    m = tube([a_, b_], [2.4, 2.4], 6, case)
    for p_ in (a_, b_):
        m += sphere(p_, (2.8, 2.8, 2.8), 6, 3, cap)
    m += tube([b_, (b_[0] + 3.0, b_[1], b_[2] + 0.4)], [1.6, 1.6], 5, PARCH)
    m += tube([back(SHOULDER_Z, 1.6, 7.0), back(42.0, 1.8, 0.0), a_], [0.8] * 3, 4, case)
    return m


def helm_shell(pad, z_cut, color, n=10, top_extra=0.0, flat_top=False):
    """A shell over the skull from z_cut up (a helm, a cap)."""
    rings = []
    for z, rx, ry, cx, cy in SKULL:
        if z >= z_cut:
            rings.append(ring(cx, cy - 0.4, z, rx + pad, ry + pad, n))
    if not rings or SKULL[0][0] < z_cut:
        rx, ry = H.skull_radius(z_cut, pad)
        rings.insert(0, ring(0, -0.4, z_cut, rx, ry, n))
    if flat_top:
        return loft(rings, color)
    rings.append([(0, -0.6, SKULL_TOP + pad + top_extra)])
    return loft(rings, color)


def arm_sleeve(color, r=(5.9, 5.0), z=(1.8, -10.8)):
    return tube([(0, 0, z[0]), (0, 0, z[1])], list(r), 6, color)


def forearm(color, r=(4.9, 4.4), z=(-9.6, -17.2)):
    return tube([(0, 0, z[0]), (0, 0.2, z[1])], list(r), 6, color)


def cuff(z, r, color, depth=2.2, flare=1.0):
    return column([(z - depth, r, r), (z, r + flare, r + flare)], 6, color)


# --- Leather (the Brigand and the Normal set) ---

def leather_cap():
    m = helm_shell(1.6, hz(1.5), LEATHER)
    m += ring_band(hz(1.0), hz(3.0), *H.skull_radius(hz(2.0), 2.2), LEATHER_DARK, n=10)
    # Ear flaps.
    for side in (-1, 1):
        m += box((side * 12.6, -1.0, hz(-2.5)), (2.2, 6.5, 8.0), LEATHER, top_scale=(1.0, 0.8))
    # A stitched seam over the crown.
    m += tube([on_skull(0, hz(4), 2.0), on_skull(0, hz(11), 1.9), (0, -2, SKULL_TOP + 1.8)], [0.7, 0.7, 0.7], 4,
              LEATHER_LIGHT)
    return m


def leather_jerkin():
    m = torso(LEATHER, pad=1.0)
    m += torso_band(HIP_Z + 3, HIP_Z + 6.5, 1.6, STRAP)
    m += box(front(HIP_Z + 4.7, 1.9), (3.6, 1.2, 4.2), GOLD)
    # Lacing down the front.
    for k in range(4):
        z = 37 + k * 3.5
        m += box(front(z, 1.3), (3.0, 0.6, 0.8), LEATHER_LIGHT)
    for side in (-1, 1):
        m += pauldron(side, LEATHER_LIGHT, 0.85, LEATHER, layers=1)
    # A crimson scarf, its tail down the back.
    m += column([(51.5, 10.0, 7.2, 0, 0), (55.5, 7.4, 5.8, 0, 0)], 8, CRIMSON)
    m += box((-4.0, -8.0, 47), (3.4, 1.4, 9.0), CRIMSON).rot("z", 8, about=(-4, -8, 47))
    return m


def leather_gloves():
    m = arm_sleeve(LEATHER)
    m += forearm(LEATHER_DARK, (5.0, 4.6))
    m += cuff(-9.0, 5.2, LEATHER, 2.5, 0.6)
    m += fist(LEATHER, 0.6)
    return m


def leather_trousers(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 6.8, 5.4, LEATHER)
        shin = shin_tube(side, 5.2, 4.2, LEATHER) + shin_tube(side, 5.0, 5.0, STRAP, z0=ANKLE_Z + 5.0,
                                                                 z1=ANKLE_Z + 3.4)
        foot = boot_mesh(LEATHER_DARK, (8.4, 11.2, 6.0))
        return thigh, shin, foot
    hips = H.pelvis(LEATHER, 1.0) + ring_band(HIP_Z + 2, HIP_Z + 5, 12.4, 8.6, STRAP)
    return legs_piece(frame, per_leg, hips)


def brigand_chief_iron_helm():
    """A kettle helm: a dome, a wide brim, a nasal bar and a red plume."""
    m = helm_shell(2.0, hz(2.0), IRON)
    rx, ry = H.skull_radius(hz(2.0), 2.0)
    m += column([(hz(1.0), rx + 6.0, ry + 6.0, 0, -0.4), (hz(2.4), rx + 1.0, ry + 1.0, 0, -0.4)], 12, STEEL_MID)
    m += box(on_skull(0, hz(1.5), 2.6), (1.6, 1.2, 7.0), STEEL)
    for k in range(-2, 3):
        m += box(on_skull(k * 28, hz(6.0), 2.3), (1.1, 1.1, 1.1), STEEL_LIGHT)
    plume = tube([(0, -2, SKULL_TOP + 2), (0, -6, SKULL_TOP + 7), (0, -12, SKULL_TOP + 5), (0, -15, SKULL_TOP)],
                 [2.4, 3.2, 2.6, 0.6], 5, CRIMSON).jitter(0.3, 4)
    return m + plume


# --- Warlord (the Barbarian): the reference's dark steel and red cape ---

def horned_helm():
    m = helm_shell(2.2, hz(3.0), STEEL_DARK)
    rx, ry = H.skull_radius(hz(3.0), 2.2)
    m += fur_ring(hz(3.0), rx + 0.3, ry + 0.3, FUR, FUR_LIGHT, n=10, size=2.6)
    # A ridge over the crown and a red gem on the brow (the reference's crown).
    m += tube([on_skull(0, hz(2), 2.6), on_skull(0, hz(8), 2.4), (0, 0, SKULL_TOP + 2.6),
               (0, -8, hz(9)), on_skull(180, hz(4), 2.4)], [1.2, 1.4, 1.4, 1.4, 1.2], 4, STEEL_MID)
    gem = sphere((0, 0, 0), (1.8, 1.0, 2.4), 4, 2, "#c4232f", glow=False)
    m += gem.move(*on_skull(0, hz(6.5), 2.9))
    # Big horns curving out and up.
    for side in (-1, 1):
        base = on_skull(side * 92, hz(4.0), 1.5)
        path = [base, (base[0] + side * 6, base[1] + 0.5, base[2] + 1.5),
                (base[0] + side * 11, base[1] + 1.5, base[2] + 5.5), (base[0] + side * 13, base[1] + 2.5, base[2] + 12),
                (base[0] + side * 11.5, base[1] + 3.5, base[2] + 17)]
        m += tube(path, [3.4, 3.0, 2.4, 1.6, 0.0], 5, BONE)
    return m


def fur_mantle():
    """A dark steel cuirass in layered plates (the reference's armor), a fur
    mantle over the shoulders and a deep red cape down the back."""
    m = torso(STEEL_DARK, pad=1.2)
    # Layered plates down the belly and a raised chest plate.
    for k in range(3):
        z = HIP_Z + 3.5 + k * 3.4
        m += torso_band(z, z + 2.6, 1.9 - k * 0.1, STEEL_MID if k % 2 else STEEL_DARK)
    m += box(front(46, 0.8), (17.0, 2.4, 9.0), STEEL_MID, top_scale=(0.9, 0.6)).move(0, 0, 0)
    m += box(front(41.5, 0.7), (11.0, 2.0, 4.0), STEEL_DARK, top_scale=(1.2, 1.0))
    # A wide belt with a bone buckle.
    m += torso_band(HIP_Z + 1.0, HIP_Z + 3.6, 2.2, STRAP)
    m += box(front(HIP_Z + 2.3, 2.5), (4.0, 1.4, 3.6), BONE)
    for side in (-1, 1):
        m += pauldron(side, STEEL_DARK, 1.1, STEEL_MID, layers=3)
    m += fur_ring(SHOULDER_Z + 1.5, 12.5, 8.2, FUR, FUR_LIGHT, n=11, size=4.0)
    # A golden clasp holding the cape (the reference's pendant).
    m += sphere(front(51.0, 1.5), (1.6, 1.2, 2.0), 4, 2, GOLD)
    m += cape(CAPE_RED, bottom=10.0, spread=1.1)
    return m


def iron_bracers():
    m = arm_sleeve(STEEL_DARK, (6.2, 5.3))
    m += sphere((0, 1.5, -10.0), (4.4, 3.6, 3.4), 6, 3, STEEL_MID)
    m += forearm(STEEL_DARK, (5.6, 5.0))
    m += cuff(-17.0, 5.0, STEEL_MID, 2.0, 0.6)
    m += fur_ring(-9.0, 4.6, 4.6, FUR, FUR_LIGHT, n=6, size=2.6)
    m += fist(STEEL_MID, 0.8)
    return m


def iron_greaves(frame):
    """The reference's plate legs: thigh plates, knee cops, shin plates and
    sabatons, over dark hide."""
    def per_leg(side):
        thigh = thigh_tube(side, 7.0, 5.6, STEEL_DARK) + thigh_tube(side, 7.4, 6.2, STEEL_MID, z0=HIP_Z - 3,
                                                                       z1=HIP_Z - 8)
        x = side * HIP_X
        knee = sphere((x, 3.2, KNEE_Z + 0.5), (4.6, 3.0, 3.8), 6, 3, STEEL_MID)
        shin = shin_tube(side, 5.8, 4.8, STEEL_DARK) + knee
        shin += box((x, 3.6, KNEE_Z - 5), (6.0, 2.0, 7.0), STEEL_MID, top_scale=(0.8, 1.0))
        foot = boot_mesh(STEEL_DARK, (8.8, 12.0, 6.2), toe=STEEL_MID)
        return thigh, shin, foot
    hips = H.pelvis(STEEL_DARK, 1.4)
    # Tassets: plates hanging over the hips.
    for side in (-1, 0, 1):
        hips += box((side * 7.5, 6.4 if side == 0 else 4.5, HIP_Z - 1.5), (7.4, 2.0, 8.0), STEEL_MID,
                    top_scale=(1.0, 1.0)).rot("x", 8, about=(0, 4, HIP_Z + 2))
    return legs_piece(frame, per_leg, hips)


# --- Arcane (the Wizard) ---

def wizard_hat():
    rx, ry = H.skull_radius(hz(2.0), 2.4)
    m = column([(hz(1.0), rx + 9.0, ry + 9.0, 0, -0.4), (hz(2.2), rx + 6.0, ry + 6.0, 0, -0.4),
                (hz(3.0), rx, ry, 0, -0.4)], 10, VIOLET)
    m += helm_shell(2.4, hz(2.0), VIOLET)
    m += ring_band(hz(3.0), hz(5.4), rx - 0.4, ry - 0.4, GOLD, n=10, cy=-0.4)
    # The cone, bent back near the tip.
    path = [(0, -0.6, hz(4)), (0, -1.5, hz(12)), (0, -3.5, hz(19)), (0, -9.0, hz(24)), (0, -15, hz(23))]
    m += tube(path, [rx - 0.5, 7.4, 4.8, 2.4, 0.0], 8, VIOLET)
    m += sun(on_skull(0, hz(9), 2.0), 2.4, CRYSTAL, rays=4).move(0, 2.4, 0)
    return m


def arcane_robe():
    m = torso(VIOLET, pad=1.3)
    m += skirt(HIP_Z + 4, 12.0, (12.8, 9.0), (16.0, 12.0), VIOLET, points=0)
    m += torso_band(HIP_Z + 2.5, HIP_Z + 5.0, 1.9, VIOLET_DARK)
    # Gold trim down the front, opening at the hem.
    for side in (-1, 1):
        m += tube([front(52, 1.4, side * 2.6), front(40, 1.6, side * 3.2), (side * 4.5, 12.4, HIP_Z),
                   (side * 6.5, 15.0, 13.0)], [0.9, 0.9, 0.9, 0.9], 4, GOLD)
    m += skirt(12.8, 12.0, (16.1, 12.1), (16.2, 12.2), GOLD, points=0)
    # The hood, folded behind the neck, and a crystal brooch.
    m += column([(SHOULDER_Z + 0.5, 12.0, 8.0, 0, -1.6), (SHOULDER_Z + 4.0, 10.0, 7.0, 0, -2.6),
                 (SHOULDER_Z + 5.5, 6.0, 4.0, 0, -4.0)], 8, VIOLET_LIGHT)
    m += sphere(front(50.5, 1.8), (1.8, 1.2, 2.6), 4, 2, CRYSTAL, glow=True)
    # A gold star on the back, under the hood.
    m += sun(back(40, 1.6), 5.0, GOLD, rays=5)
    m += sphere(back(40, 2.2), (1.4, 0.8, 1.4), 4, 2, CRYSTAL, glow=True)
    return m


def spellweave_gloves():
    m = arm_sleeve(VIOLET, (5.8, 5.0))
    m += forearm(VIOLET, (5.0, 4.6))
    m += cuff(-14.0, 4.7, GOLD, 1.4, 0.3)
    m += fist(VIOLET_LIGHT, 0.5)
    m += sphere((0, 4.6, -15.6), (1.4, 1.0, 1.9), 4, 2, CRYSTAL, glow=True)
    return m


def arcane_leggings(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 7.2, 6.0, VIOLET)
        shin = shin_tube(side, 5.6, 4.8, VIOLET) + shin_tube(side, 5.2, 5.2, GOLD, z0=ANKLE_Z + 5.4,
                                                               z1=ANKLE_Z + 4.0)
        foot = boot_mesh(VIOLET_DARK, (8.0, 11.5, 5.8))
        return thigh, shin, foot
    hips = H.pelvis(VIOLET, 1.2)
    return legs_piece(frame, per_leg, hips)


# --- Duelist (the Ranger) ---

def duelist_plumed_hat():
    rx, ry = H.skull_radius(hz(2.0), 2.2)
    brim = column([(hz(1.6), rx + 8.5, ry + 8.0, 0, -0.4), (hz(2.6), rx + 7.0, ry + 6.5, 0, -0.4)], 12, WINE)
    brim = brim.rot("x", -8, about=(0, 0, hz(2)))
    m = brim + helm_shell(2.2, hz(1.8), WINE, top_extra=1.5)
    m += ring_band(hz(2.4), hz(4.2), rx + 0.2, ry + 0.2, SILVER, n=10, cy=-0.4)
    # A white plume sweeping back.
    m += tube([on_skull(110, hz(5), 2.6), on_skull(140, hz(10), 4.0), on_skull(165, hz(13), 9.0),
               on_skull(180, hz(10), 14.0)], [2.0, 3.0, 2.4, 0.4], 5, FEATHER).jitter(0.3, 9)
    return m.rot("y", -6, about=(0, 0, hz(0)))


def duelist_doublet():
    m = torso(TEAL, pad=1.1)
    for k in range(5):
        m += box(front(34 + k * 3.6, 1.3), (1.4, 0.9, 1.4), SILVER)
    m += torso_band(HIP_Z + 2.5, HIP_Z + 5.5, 1.7, WINE)
    m += box((-6, 7.2, HIP_Z - 0.5), (3.0, 1.0, 6.5), WINE).rot("z", -10, about=(-6, 7, HIP_Z))
    # A white ruff collar and a short wine half-cape over one shoulder.
    m += fur_ring(SHOULDER_Z + 3.0, 7.0, 5.4, RUFF, RUFF, n=10, size=2.4, seed=11)
    m += cape(WINE, top=SHOULDER_Z + 1.5, bottom=30.0, spread=0.6, rows=3, cols=5, seed=12).move(2.5, 0, 0)
    for side in (-1, 1):
        m += pauldron(side, TEAL_DARK, 0.75, TEAL, layers=1)
    m += quiver()
    return m


def duelist_fencing_gloves():
    m = arm_sleeve(TEAL)
    m += forearm(BLACK_LEATHER, (5.0, 4.5))
    m += cuff(-9.0, 5.4, BLACK_LEATHER, 3.2, 1.4) + cuff(-8.6, 6.6, SILVER, 0.6, 0.2)
    m += fist(BLACK_LEATHER, 0.5)
    return m


def duelist_breeches(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 7.2, 5.8, TEAL)
        shin = shin_tube(side, 5.6, 4.6, BLACK_LEATHER, z0=KNEE_Z + 2.0)
        shin += shin_tube(side, 6.4, 6.2, BLACK_LEATHER, z0=KNEE_Z + 3.0, z1=KNEE_Z - 0.5)
        foot = boot_mesh(BLACK_LEATHER, (8.2, 11.5, 5.8))
        return thigh, shin, foot
    return legs_piece(frame, per_leg, H.pelvis(TEAL, 1.2))


# --- Dawn vestments (the Cleric) ---

def dawn_mitre():
    """A round priest's hat (a saturno): a domed crown and a wide round brim
    in crimson, a gold cord round the crown."""
    rx, ry = H.skull_radius(hz(1.0), 2.6)
    m = helm_shell(2.8, hz(0.0), STOLE, n=12)
    m += column([(hz(-0.2), rx + 9.5, ry + 9.5, 0, -0.4), (hz(0.8), rx + 9.2, ry + 9.2, 0, -0.4),
                 (hz(1.6), rx + 1.0, ry + 1.0, 0, -0.4)], 14, STOLE)
    m += ring_band(hz(1.2), hz(2.8), rx + 0.4, ry + 0.4, GOLD, n=12, cy=-0.4)
    # The cord's two tassels over the brim at the back.
    for side in (-1, 1):
        p = (side * 3.0, -ry - 4.0, hz(1.4))
        m += sphere(p, (1.2, 1.2, 1.6), 5, 2, GOLD)
    return m


def dawn_chasuble():
    """An ivory cassock buttoned down the front, a short crimson shoulder
    cape (a mozzetta), a crimson sash and a gold sun on a chain."""
    m = torso(IVORY, pad=1.2)
    m += skirt(HIP_Z + 4, 12.0, (12.6, 8.8), (14.6, 10.8), IVORY)
    for z in range(HIP_Z + 7, 44, 3):
        m += box(front(z, 1.6), (1.2, 0.8, 1.2), STOLE)
    for z in (22, 18, 14):
        m += box((0, 9.4 + (HIP_Z + 4 - z) * 0.11, z), (1.2, 0.8, 1.2), STOLE)
    m += column([(SHOULDER_Z + 3.6, 12.2, 8.4, 0, 0), (SHOULDER_Z + 0.5, 17.4, 11.0, 0, 0.3),
                 (43.0, 19.0, 12.4, 0, 0.4), (40.5, 19.4, 12.8, 0, 0.4)], 12, STOLE, cap_bottom=False)
    m += column([(SHOULDER_Z + 3.4, 9.6, 7.4, 0, 0), (SHOULDER_Z + 5.4, 7.8, 6.2, 0, 0)], 10, IVORY_DARK)
    for z in (49.0, 45.5, 42.0):
        m += box((0, 9.6 + (SHOULDER_Z + 0.5 - z) * 0.35, z), (1.2, 0.9, 1.2), GOLD)
    m += torso_band(HIP_Z + 2.5, HIP_Z + 5.0, 2.0, STOLE)
    m += box((-7.0, 8.0, HIP_Z - 2.0), (3.0, 1.0, 9.0), STOLE).rot("y", -6, about=(-7.0, 8.0, HIP_Z))
    m += box((-9.0, 7.0, HIP_Z - 3.0), (2.6, 1.0, 8.0), STOLE).rot("y", 6, about=(-9.0, 7.0, HIP_Z))
    # The pectoral sun on its chain, over the cape.
    m += tube([(-6.5, 10.8, 50.5), (-3.0, 13.4, 43.0), (0, 13.8, 41.0), (3.0, 13.4, 43.0), (6.5, 10.8, 50.5)],
              [0.4] * 5, 3, GOLD)
    m += sun((0, 14.2, 38.5), 3.0, DAWN, rays=8)
    m += sphere((0, 14.6, 38.5), 1.2, 5, 2, GOLD)
    # The dawn sun on the back.
    m += sun(back(41, 1.9), 6.0, GOLD, rays=8)
    return m


def votive_gloves():
    m = arm_sleeve(IVORY, (6.2, 5.6))
    m += forearm(IVORY, (5.0, 4.6))
    m += cuff(-10.6, 5.2, STOLE, 2.6, 1.0)
    m += column([(-11.0, 6.3, 6.3), (-10.4, 6.4, 6.4)], 6, GOLD)
    m += fist("#f4efe4", 0.4)
    m += box((-2.2, 4.4, FIST_Z - 1.5), (1.4, 0.8, 1.2), GOLD)
    return m


def hallowed_cassock(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 6.6, 5.4, IVORY_DARK)
        shin = shin_tube(side, 5.0, 4.2, IVORY_DARK)
        foot = boot_mesh(STOLE, (7.6, 10.5, 4.6))
        return thigh, shin, foot
    hips = H.pelvis(IVORY, 1.2)
    hips += skirt(HIP_Z + 4, 6.0, (12.6, 8.8), (15.0, 11.6), IVORY, n=12)
    hips += skirt(8.0, 6.0, (14.8, 11.4), (15.2, 11.8), STOLE, n=12)
    return legs_piece(frame, per_leg, hips)


# --- Gladiator ---

def crested_galea():
    m = helm_shell(2.0, hz(1.5), BRONZE)
    rx, ry = H.skull_radius(hz(1.0), 2.0)
    m += ring_band(hz(0.5), hz(2.0), rx + 0.6, ry + 0.6, BRONZE_DARK, n=10, cy=-0.4)
    # Cheek guards and a neck guard.
    for side in (-1, 1):
        m += box(on_skull(side * 62, hz(-3.5), 1.6), (3.0, 4.6, 8.0), BRONZE, top_scale=(1.0, 1.2)).rot(
            "z", side * -25, about=on_skull(side * 62, hz(-3.5), 1.6))
    m += column([(hz(-3.5), rx + 2.5, ry + 2.0, 0, -3.0), (hz(1.0), rx + 1.4, ry + 1.0, 0, -1.6)], 10,
                 BRONZE_DARK).scale(1, 1, 1)
    # The transverse red crest, ear to ear.
    crest = []
    for k in range(9):
        a = math.radians(-90 + 180 * k / 8)
        crest.append((math.sin(a) * (rx + 2) * 0.95, 0, (math.cos(a) * 9 + SKULL_TOP - 1)))
    m += tube(crest, [2.0] + [3.2] * 7 + [2.0], 5, CREST, squash=0.7).jitter(0.3, 13)
    return m


def gladiator_half_plate():
    """A bare-chested arena harness: skin, crossed straps, a bronze chest
    plate, one big pauldron on the left and a red belt with leather strips."""
    m = torso(SKIN, pad=0.3)
    for side in (-1, 1):
        m += tube([front(53, 0.9, side * 9), front(44, 1.0, 0), front(HIP_Z + 5, 0.9, -side * 9)],
                  [1.1, 1.1, 1.1], 4, STRAP)
    m += box(front(45, 1.0, 4), (9.0, 1.8, 8.0), BRONZE, top_scale=(0.9, 0.8))
    m += pauldron(1, BRONZE, 1.25, BRONZE_DARK, layers=3)
    m += torso_band(HIP_Z + 1, HIP_Z + 4.5, 1.6, CREST)
    for k in range(7):
        a = math.radians(-70 + k * 23)
        m += box((math.sin(a) * 12.0, math.cos(a) * 8.6, HIP_Z - 4.0), (3.6, 1.0, 7.5), LEATHER).rot(
            "z", -math.degrees(a), about=(math.sin(a) * 12.0, math.cos(a) * 8.6, HIP_Z - 4.0))
    return m


def gladiator_manica():
    m = arm_sleeve(SKIN, (5.6, 4.7))
    for k in range(4):
        z = 1.5 - k * 4.4
        m += column([(z - 4.0, 5.2 - k * 0.15, 5.0), (z, 6.0 - k * 0.15, 5.8)], 6, STEEL if k % 2 else STEEL_MID)
    m += forearm(STEEL, (5.0, 4.5))
    m += fist(LEATHER, 0.4)
    return m


def gladiator_greaves(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 6.4, 5.0, LEATHER_DARK)
        shin = shin_tube(side, 5.6, 4.4, BRONZE)
        x = side * HIP_X
        shin += box((x, 3.4, KNEE_Z - 4), (5.4, 2.2, 8.0), BRONZE, top_scale=(0.8, 1.0))
        shin += shin_tube(side, 5.0, 5.0, CREST, z0=KNEE_Z + 2.0, z1=KNEE_Z + 0.6)
        foot = boot_mesh(LEATHER, (8.0, 11.0, 4.6))
        return thigh, shin, foot
    hips = H.pelvis(LEATHER_DARK, 1.0)
    return legs_piece(frame, per_leg, hips)


# --- Templar (the Crusader) ---

def templar_great_helm():
    rx, ry = H.skull_radius(hz(0), 2.6)
    m = column([(hz(-9.5), rx - 0.4, ry - 0.4, 0, -0.2), (hz(0), rx + 0.4, ry + 0.4, 0, -0.2),
                (hz(11.0), rx, ry, 0, -0.2), (hz(13.5), rx - 2.0, ry - 2.0, 0, -0.2)], 10, STEEL)
    # The cross-shaped visor slit and a gold cross down the front.
    m += box((0, ry + 0.2, hz(1.2)), (rx * 1.5, 1.0, 1.6), "#1b1a20", glow=True)
    m += box((0, ry + 0.2, hz(-2.5)), (1.6, 1.0, 6.0), "#1b1a20", glow=True)
    m += box((0, ry + 0.5, hz(6.5)), (1.8, 0.8, 7.5), GOLD)
    for k in range(4):
        m += box(on_skull(-20 + k * 40 if k < 2 else 160 + (k - 2) * 40, hz(-6.5), 2.8), (1.0, 1.0, 1.0),
                 STEEL_LIGHT)
    return m


def templar_tabard():
    m = torso(MAIL, pad=1.0)
    # The white tabard front and back with a red cross, down to the knees.
    for sgn in (1, -1):
        y = 9.0 * sgn
        panel = slab([(-9.0, 52), (9.0, 52), (10.0, 34), (9.0, 13), (-9.0, 13), (-10.0, 34)], 1.2, TABARD,
                     axis="y").move(0, y, 0)
        m += panel
    m += emblem_cross(front(42, 1.7), 13.0, CROSS)
    m += torso_band(HIP_Z + 2.5, HIP_Z + 5.0, 2.1, LEATHER_DARK)
    m += box(front(HIP_Z + 3.7, 2.5), (3.2, 1.2, 3.2), GOLD)
    for side in (-1, 1):
        m += pauldron(side, STEEL, 1.05, STEEL_MID, layers=2)
    m += emblem_cross(back(42, 1.7), 13.0, CROSS)
    return m


def templar_gauntlets():
    m = arm_sleeve(MAIL)
    m += sphere((0, 1.5, -10.0), (4.2, 3.4, 3.2), 6, 3, STEEL)
    m += forearm(STEEL, (5.2, 4.6))
    m += cuff(-9.0, 5.4, STEEL_MID, 3.4, 1.6) + cuff(-8.6, 7.0, GOLD, 0.6, 0.2)
    m += fist(STEEL, 0.8)
    return m


def templar_greaves(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 7.0, 5.6, MAIL)
        x = side * HIP_X
        shin = shin_tube(side, 5.6, 4.6, MAIL)
        shin += sphere((x, 3.0, KNEE_Z + 0.5), (4.2, 3.0, 3.6), 6, 3, STEEL)
        shin += box((x, 3.6, KNEE_Z - 5), (5.6, 2.0, 7.5), STEEL, top_scale=(0.8, 1.0))
        foot = boot_mesh(STEEL_MID, (8.6, 11.8, 6.0), toe=STEEL)
        return thigh, shin, foot
    return legs_piece(frame, per_leg, H.pelvis(MAIL, 1.2))


# --- Barkhide (the Druid) ---

def antler_crown():
    rx, ry = H.skull_radius(hz(4), 1.6)
    m = column([(hz(3.0), rx + 0.8, ry + 0.8, 0, -0.4), (hz(5.4), rx + 0.4, ry + 0.4, 0, -0.4)], 10, BARK)
    m += fur_ring(hz(5.0), rx + 0.6, ry + 0.6, MOSS, LEAF, n=8, size=2.0, seed=17)
    for side in (-1, 1):
        base = on_skull(side * 70, hz(6), 1.2)
        trunk = [base, (base[0] + side * 4, base[1] - 1, base[2] + 6), (base[0] + side * 7, base[1] - 2, base[2] + 13),
                 (base[0] + side * 8, base[1] - 3, base[2] + 21)]
        m += tube(trunk, [1.8, 1.5, 1.1, 0.0], 4, ANTLER)
        for t, (dx, dz) in ((1, (side * 6, 4)), (2, (side * -3, 6)), (2, (side * 7, 3))):
            p = trunk[t]
            m += tube([p, (p[0] + dx, p[1] + 0.5, p[2] + dz)], [1.0, 0.0], 4, ANTLER)
    return m


def barkhide_hauberk():
    m = torso(MOSS, pad=1.0)
    # Overlapping bark plates.
    for row in range(3):
        z = HIP_Z + 5 + row * 6.0
        for k in range(-2, 3):
            a = math.radians(k * 34)
            p = front(z, 1.4)
            rx = 12.0 + row
            c = (math.sin(a) * rx, math.cos(a) * (p[1]), z)
            m += box(c, (6.4, 1.6, 6.4), BARK if (k + row) % 2 else BARK_DARK, top_scale=(1.1, 1.0)).rot(
                "z", -math.degrees(a), about=c)
    m += fur_ring(SHOULDER_Z + 1.5, 11.0, 7.6, MOSS_DARK, MOSS, n=10, size=3.4, seed=19)
    for side in (-1, 1):
        m += pauldron(side, BARK, 0.9, BARK_DARK, layers=1)
    m += torso_band(HIP_Z + 1.5, HIP_Z + 4, 1.6, BARK_DARK)
    # Leaves sprouting at the shoulder.
    for k in range(4):
        m += cone((SHOULDER_X - 2 + k * 1.5, -1 - k, SHOULDER_Z + 4), (SHOULDER_X + k * 2.5, -3 - k, SHOULDER_Z + 9),
                  1.6, 3, LEAF)
    return m


def rootbound_gloves():
    m = arm_sleeve(MOSS)
    m += forearm(MOSS, (5.0, 4.6))
    for k in range(3):
        z = -10.5 - k * 2.4
        m += column([(z - 0.9, 5.1, 4.9), (z, 5.3, 5.1)], 6, BARK_DARK).rot("x", 14 * (1 if k % 2 else -1),
                                                                              about=(0, 0, z))
    m += fist(BARK, 0.6)
    m += cone((2.5, 1, FIST_Z + 3), (5.5, 2.5, FIST_Z + 7), 1.0, 3, LEAF)
    return m


def mossweave_leggings(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 7.0, 5.6, MOSS)
        shin = shin_tube(side, 5.4, 4.4, MOSS)
        x = side * HIP_X
        for k in range(3):
            z = KNEE_Z - 2 - k * 3
            shin += column([(z - 1.0, 5.2, 5.0, x, 0.2), (z, 5.4, 5.2, x, 0.2)], 6, BARK_DARK).rot(
                "x", 16 * (1 if k % 2 else -1), about=(x, 0.2, z))
        foot = boot_mesh(BARK, (8.2, 11.0, 5.8))
        return thigh, shin, foot
    return legs_piece(frame, per_leg, H.pelvis(MOSS, 1.2))


# --- Shadowweave (the Assassin) ---

def shadowweave_cowl():
    rx, ry = H.skull_radius(hz(0), 3.4)
    rings = [ring(0, -1.0, NECK_Z - 2, 13.5, 9.5, 10), ring(0, -1.4, hz(-6), rx + 0.6, ry + 0.4, 10),
             ring(0, -1.0, hz(2), rx + 0.4, ry + 0.2, 10), ring(0, -1.2, hz(9), rx - 1.4, ry - 1.6, 10),
             ring(0, -2.0, hz(14.5), 4.0, 4.0, 10), [(0, -4.5, hz(17))]]
    m = loft(rings, SHADOW, cap_bottom=False)
    # Open in front: the face shows in the hood's shade; a frost clasp.
    m = _cut_front(m, hz(-6.5), hz(5.5), 52)
    m += column([(NECK_Z - 2.2, 13.6, 9.6, 0, -1.0), (NECK_Z - 0.6, 13.0, 9.2, 0, -1.0)], 10, SHADOW_DARK)
    m += sphere((0, 9.6, NECK_Z - 1.0), (1.6, 1.0, 1.6), 4, 2, FROST, glow=True)
    return m


def _cut_front(m, z0, z1, half_angle):
    """Drops triangles in front between two heights (an open hood)."""
    import numpy as np
    c = m.tris.mean(axis=1)
    ang = np.degrees(np.arctan2(c[:, 0], c[:, 1]))
    keep = ~((np.abs(ang) < half_angle) & (c[:, 2] > z0) & (c[:, 2] < z1))
    return Mesh(m.tris[keep], m.cols[keep], m.glow[keep], m.hold[keep])


def shadowweave_coat():
    m = torso(SHADOW, pad=1.1)
    m += skirt(HIP_Z + 4, 11.0, (12.8, 8.8), (14.5, 11.0), SHADOW, points=1)
    m = _cut_front(m, 10, HIP_Z - 1, 24)
    for side in (-1, 1):
        m += tube([front(53, 1.2, side * 10), front(42, 1.6, 0), front(HIP_Z + 4, 1.5, -side * 10)],
                  [0.9, 0.9, 0.9], 4, SHADOW_DARK)
    m += box(front(42, 2.2), (2.6, 1.0, 2.6), FROST, glow=True)
    m += torso_band(HIP_Z + 2.5, HIP_Z + 4.5, 1.8, BLOOD)
    m += column([(SHOULDER_Z + 1.0, 9.0, 7.0, 0, -0.6), (SHOULDER_Z + 4.0, 6.0, 5.0, 0, -0.6)], 8, SHADOW_DARK)
    for side in (-1, 1):
        m += pauldron(side, SHADOW_LIGHT, 0.7, SHADOW, layers=1)
    m += back_sheaths(glow=FROST)
    return m


def shadowweave_wraps():
    m = arm_sleeve(SHADOW)
    m += forearm(SHADOW, (5.0, 4.5))
    for k in range(3):
        z = -10.5 - k * 2.4
        m += column([(z - 0.8, 5.0, 4.8), (z, 5.2, 5.0)], 6, SHADOW_DARK).rot("x", 12, about=(0, 0, z))
    m += cuff(-16.0, 4.9, FROST, 1.0, 0.1)
    m += fist(SHADOW_DARK, 0.5)
    return m


def shadowweave_leggings(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 6.6, 5.2, SHADOW_DARK)
        shin = shin_tube(side, 5.0, 4.0, SHADOW_DARK)
        x = side * HIP_X
        for k in range(3):
            z = KNEE_Z - 2 - k * 3
            shin += column([(z - 1.0, 4.8, 4.6, x, 0.2), (z, 5.0, 4.8, x, 0.2)], 6, SHADOW).rot(
                "x", 14, about=(x, 0.2, z))
        foot = boot_mesh(SHADOW_DARK, (7.8, 11.0, 5.0))
        return thigh, shin, foot
    return legs_piece(frame, per_leg, H.pelvis(SHADOW_DARK, 1.0))


# --- Runescribe (the Scholar) ---

def runescribe_cowl():
    """An academic cap: a square board over a skull cap, a gold tassel
    hanging from its button over the side."""
    m = helm_shell(2.2, hz(1.5), INKBLUE_DARK, n=12)
    rx, ry = H.skull_radius(hz(2.0), 2.4)
    m += ring_band(hz(1.2), hz(2.8), rx, ry, INKBLUE, n=12, cy=-0.4)
    top = SKULL_TOP + 2.8
    m += box((0, -0.6, top), (25.0, 25.0, 1.4), INKBLUE_DARK)
    m += sphere((0, -0.6, top + 0.9), (1.4, 1.4, 0.7), 6, 2, GOLD)
    m += tube([(0, -0.6, top + 0.9), (6.0, 2.0, top + 1.0), (12.2, 4.0, top + 0.6), (12.8, 4.2, hz(6.0))],
              [0.4, 0.4, 0.4, 0.4], 3, GOLD)
    m += cone((12.8, 4.2, hz(6.5)), (12.8, 4.2, hz(2.0)), 1.3, 5, GOLD)
    return m


def runescribe_robe():
    """An academic gown open over a wine waistcoat, its front edges faced in
    velvet, and the academic hood hanging down the back."""
    m = torso(WINE, pad=1.0)
    for z in range(HIP_Z + 6, 46, 4):
        m += box(front(z, 1.4), (1.0, 0.8, 1.0), GOLD)
    m += torso(INKBLUE, pad=1.8, n=16)
    m += skirt(HIP_Z + 4, 10.0, (13.4, 9.6), (16.6, 12.6), INKBLUE, n=16)
    m = _cut_front(m, 9.0, SHOULDER_Z - 3, 24)
    for side in (-1, 1):
        a = math.radians(side * 26)
        edge = [front(SHOULDER_Z - 3, 2.2, side * 6.0)]
        for z in (44, 38, HIP_Z + 4):
            rx, ry = torso_radius(z, 2.0)
            edge.append((rx * math.sin(a), ry * math.cos(a) + 0.5, z))
        edge += [(side * 6.4, 12.6, 18.0), (side * 7.4, 13.8, 10.2)]
        m += tube(edge, [1.3] * len(edge), 4, INKBLUE_DARK, squash=0.5)
    m += column([(SHOULDER_Z + 0.5, 11.6, 8.0, 0, 0), (SHOULDER_Z + 3.5, 8.4, 6.2, 0, 0)], 10, PARCH)
    # The academic hood: a V of parchment silk lined in wine, down the back.
    v = [(-9.5, 0), (9.5, 0), (0, -19)]
    m += slab(v, 1.0, PARCH, axis="y").move(0, -10.6, SHOULDER_Z + 1.5)
    m += slab([(-6.5, -1.5), (6.5, -1.5), (0, -14)], 1.0, WINE, axis="y").move(0, -11.3, SHOULDER_Z + 1.5)
    m += scroll_case()
    return m


def inkbound_gloves():
    m = arm_sleeve(INKBLUE, (6.2, 5.6))
    m += tube([(0, 0, -7.0), (0, 0.4, -13.5)], [5.6, 8.4], 8, INKBLUE, cap_bottom=False, cap_top=False)
    m += tube([(0, 0, -7.5), (0, 0.4, -13.3)], [5.0, 7.8], 8, PARCH, cap_bottom=False, cap_top=False)
    m += forearm(WINE, (4.6, 4.2))
    m += fist(SKIN, 0.0)
    return m


def runescribe_breeches(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 7.0, 6.0, INKBLUE_DARK)
        shin = shin_tube(side, 5.6, 4.8, INKBLUE_DARK)
        foot = boot_mesh("#24242c", (7.8, 11.0, 5.0)) + box((0, 4.4, 0.4), (3.0, 1.0, 1.6), GOLD)
        return thigh, shin, foot
    hips = H.pelvis(INKBLUE_DARK, 1.2)
    hips += skirt(HIP_Z + 4, 9.0, (13.0, 9.2), (16.2, 12.2), INKBLUE, n=12)
    return legs_piece(frame, per_leg, _cut_front(hips, 8.0, HIP_Z + 5, 30))


# --- Pilgrim (the Monk) ---

STRAW = "#c8a860"
STRAW_DARK = "#9a7c40"
MAROON = "#7a2430"


def pilgrim_headwrap():
    """A wandering monk's straw hat (a kasa): a wide shallow cone of woven
    straw, a dark band, a cord under the chin."""
    rx, ry = H.skull_radius(hz(2.5), 2.4)
    m = helm_shell(2.4, hz(1.5), STRAW_DARK)
    rings = [ring(0, -0.4, hz(0.0), rx + 12.5, ry + 12.5, 14), ring(0, -0.4, hz(4.0), rx + 6.0, ry + 6.0, 14),
             ring(0, -0.4, hz(8.5), rx - 1.0, ry - 1.0, 14), [(0, -0.4, hz(13.5))]]
    m += loft(rings, STRAW).jitter(0.25, 9)
    # The weave: darker rings round the cone.
    for t, z in ((0.25, hz(1.0)), (0.6, hz(5.5))):
        r = rx + 12.5 - (6.5 + 7.0 * (t > 0.5)) * 1.0
        m += ring_band(z - 0.2, z + 0.5, r + 0.3 if t < 0.5 else rx + 4.3, (r + 0.3 if t < 0.5 else ry + 4.3), STRAW_DARK,
                       n=14, cy=-0.4)
    for side in (-1, 1):
        m += tube([(side * (rx - 0.6), -0.6, hz(1.0)), (side * 8.0, 2.4, hz(-7.0)), (side * 3.0, 6.0, hz(-11.0)),
                   (0, 7.2, hz(-11.8))], [0.35] * 4, 3, STRAP)
    return m


def pilgrim_wraps():
    """A maroon under-robe, the saffron robe draped over the left shoulder
    and across the chest, and a mala of big wooden beads."""
    m = torso(MAROON, pad=0.9)
    m += skirt(HIP_Z + 4, 15.0, (12.6, 8.8), (14.6, 10.8), SAFFRON, points=1)
    # The saffron robe: wrapped round the body below the chest and over the
    # left shoulder, its folds diagonal.
    m += torso(SAFFRON, pad=1.6, top=40)
    m += tube([(-10, 7, SHOULDER_Z + 2.5), front(46, 2.2, -2), front(40, 2.4, 6), (13, 6, 36)], [4.4, 4.6, 4.4, 4.0],
              6, SAFFRON)
    m += tube([(-10, -6, SHOULDER_Z + 2.5), (-2, -10.6, 45), (6, -10.4, 40), (13, -6, 36)], [4.4, 4.6, 4.4, 4.0], 6,
              SAFFRON)
    for k in range(3):
        z = 44 - k * 3.6
        m += tube([front(z + 2.4, 2.6, -7 + k), front(z - 1.0, 2.8, 2 + k), (12, 7.0, z - 4.0)], [0.6] * 3, 3,
                  SAFFRON_DARK)
    m += pauldron(-1, SAFFRON, 0.8, SAFFRON_DARK, layers=1)
    m += torso_band(HIP_Z + 2.0, HIP_Z + 4.5, 2.4, SAFFRON_DARK)
    # The mala: big beads round the neck down to the chest, and a tassel.
    for k in range(13):
        a = math.radians(-108 + k * 18)
        p = (math.sin(a) * 9.6, math.cos(a) * 8.0 + 2.6, 51.5 - 9.0 * math.cos(a) ** 3)
        m += sphere(p, 1.4, 5, 3, BEAD)
    m += sphere((0, 13.4, 41.2), 1.8, 5, 3, DAWN)
    m += cone((0, 13.6, 39.6), (0, 13.6, 35.0), 1.2, 4, CRIMSON)
    return m


def prayer_bead_wraps():
    m = arm_sleeve(MAROON, (5.8, 5.0), z=(1.8, -6.0))
    m += tube([(0, 0, -5.5), (0, 0, -10.5)], [5.0, 4.6], 6, SKIN)
    m += forearm(WRAP, (4.9, 4.4))
    for k in range(3):
        z = -10.5 - k * 2.4
        m += column([(z - 0.8, 4.9, 4.7), (z, 5.1, 4.9)], 6, "#d6ccb6").rot("x", 12, about=(0, 0, z))
    for k in range(7):
        a = math.radians(k * 51)
        m += sphere((math.sin(a) * 5.2, math.cos(a) * 5.2, -16.0), 1.0, 4, 2, BEAD)
    m += fist(WRAP, 0.4)
    return m


def pilgrim_trousers(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 7.8, 6.8, MAROON)
        shin = shin_tube(side, 7.0, 5.0, MAROON, z1=ANKLE_Z + 4)
        x = side * HIP_X
        for k in range(3):
            z = ANKLE_Z + 5.0 - k * 1.8
            shin += column([(z - 0.6, 4.6, 4.4, x, 0.2), (z, 4.8, 4.6, x, 0.2)], 6, WRAP).rot(
                "x", 12, about=(x, 0.2, z))
        foot = boot_mesh(STRAW, (7.6, 10.5, 3.2))
        return thigh, shin, foot
    return legs_piece(frame, per_leg, H.pelvis(MAROON, 1.4))


# --- Soldier gear (docs/design/races.md): one look per unit type, so the rank
# shows at a glance whatever the race. Grunts wear rags, Champions scrap iron,
# Elites black war plate with bone. Never dyed. ---

RAG = "#8a7650"
RAG_DARK = "#5c4e34"
RAG_PATCH = "#5f6a3c"
ROPE_TAN = "#b09a6a"
RUST = "#7a5238"
RUST_DARK = "#523626"
SCRAP = "#6e7078"
SCRAP_DARK = "#4a4c54"
RIVET = "#b8b2a0"
WAR_IRON = "#34343c"
WAR_IRON_MID = "#4a4a54"
WAR_IRON_LIGHT = "#6a6a76"
WAR_RED = "#7a1f24"


def grunt_cap():
    """A rag tied around the head, knotted at the back."""
    m = helm_shell(1.5, hz(1.0), RAG)
    m += ring_band(hz(0.6), hz(2.6), *H.skull_radius(hz(1.6), 2.0), RAG_DARK, n=10)
    m += box(on_skull(40, hz(7.5), 1.8), (4.6, 1.2, 4.0), RAG_PATCH)
    m += tube([on_skull(180, hz(2.0), 1.5), (3, -13, hz(0.5)), (6, -16, hz(-3.5))], [2.4, 2.0, 0.6], 4, RAG)
    m += tube([on_skull(180, hz(2.0), 1.5), (-3, -13, hz(0.5)), (-5, -15, hz(-2.5))], [2.2, 1.8, 0.6], 4, RAG_DARK)
    return m


def grunt_vest():
    """A patched vest held by a rope belt and a strap across the chest."""
    m = torso(RAG, pad=1.0)
    m += torso_band(HIP_Z + 2.5, HIP_Z + 5.0, 1.5, ROPE_TAN)
    m += box(front(HIP_Z + 3.8, 1.8), (3.4, 1.2, 3.0), RAG_DARK)
    m += box(front(44, 1.2, -4.5), (6.0, 1.0, 6.0), RAG_PATCH)
    m += box(front(35, 1.2, 4.5), (5.0, 1.0, 5.0), RAG_DARK)
    m += tube([front(52, 1.4, -9.0), front(41, 1.6, 0.0), front(32, 1.4, 8.0)], [1.4, 1.4, 1.4], 4, ROPE_TAN)
    for side in (-1, 1):
        m += pauldron(side, RAG_DARK, 0.8, RAG, layers=1)
    # A ragged hem.
    m += skirt(HIP_Z + 3.0, HIP_Z - 3.5, (9.8, 6.9), (10.6, 7.8), RAG, n=9, points=1, seed=2)
    return m


def grunt_wraps():
    m = arm_sleeve(RAG)
    m += forearm(RAG_DARK, (5.0, 4.6))
    for z in (-11.0, -14.0):
        m += cuff(z, 5.0, RAG, 1.6, 0.4)
    m += fist(RAG_DARK, 0.4)
    return m


def grunt_trousers(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 6.8, 5.4, RAG)
        shin = shin_tube(side, 5.2, 4.2, RAG_DARK) + shin_tube(side, 5.1, 5.1, ROPE_TAN, z0=ANKLE_Z + 8.0,
                                                                 z1=ANKLE_Z + 6.4)
        foot = boot_mesh(RAG_DARK, (8.2, 11.0, 5.8))
        return thigh, shin, foot
    hips = H.pelvis(RAG, 1.0) + ring_band(HIP_Z + 2, HIP_Z + 4.4, 12.2, 8.5, ROPE_TAN)
    return legs_piece(frame, per_leg, hips)


def champion_half_helm():
    """A scrap-iron half helm: riveted dome, a nasal bar and cheek plates."""
    m = helm_shell(2.0, hz(0.0), RUST)
    rx, ry = H.skull_radius(hz(0.0), 2.0)
    m += ring_band(hz(-0.6), hz(2.2), rx + 0.5, ry + 0.5, SCRAP_DARK, n=10)
    m += box(on_skull(0, hz(-1.5), 2.6), (1.8, 1.2, 9.0), SCRAP)
    for side in (-1, 1):
        m += box(on_skull(side * 82, hz(-3.0), 2.2), (2.2, 6.5, 8.0), SCRAP_DARK)
    for k in range(-2, 3):
        m += box(on_skull(k * 30, hz(2.0), 2.7), (1.2, 1.2, 1.2), RIVET)
    m += tube([on_skull(0, hz(3), 2.6), (0, -1, SKULL_TOP + 3.4), on_skull(180, hz(4), 2.6)], [1.4, 1.6, 1.4], 4,
              SCRAP)
    return m


def champion_mail():
    """Scavenged mail with a scrap plate on the chest, one huge pauldron and a
    leather bandolier."""
    m = torso(MAIL, pad=1.2)
    for k in range(3):
        m += torso_band(HIP_Z + 3.0 + k * 3.6, HIP_Z + 5.6 + k * 3.6, 1.7, SCRAP_DARK if k % 2 else RUST_DARK)
    m += box(front(46, 0.9), (13.0, 2.4, 9.0), RUST, top_scale=(0.9, 0.7))
    m += box(front(42, 1.0), (7.0, 2.0, 4.0), SCRAP, top_scale=(1.1, 1.0))
    for x in (-4.5, 4.5):
        m += sphere(front(47.5, 2.3, x), (0.9, 0.9, 0.9), 4, 2, RIVET)
    m += torso_band(HIP_Z + 1.0, HIP_Z + 3.4, 2.2, STRAP)
    m += box(front(HIP_Z + 2.2, 2.5), (4.0, 1.4, 3.4), RIVET)
    m += tube([front(53, 1.8, 9.0), front(42, 2.2, 0.0), front(32, 1.8, -8.0)], [1.5, 1.5, 1.5], 4, LEATHER_DARK)
    m += pauldron(-1, SCRAP, 1.35, RUST, layers=3)
    m += pauldron(1, LEATHER, 0.85, LEATHER_DARK, layers=1)
    m += cone((-SHOULDER_X - 4.0, 0.4, SHOULDER_Z + 6.5), (-SHOULDER_X - 5.0, 0.4, SHOULDER_Z + 13.0), 1.8, 4, RIVET)
    return m


def champion_bracers():
    m = arm_sleeve(LEATHER_DARK, (6.0, 5.2))
    m += forearm(RUST, (5.5, 4.9))
    m += cuff(-17.0, 5.0, SCRAP, 2.0, 0.6)
    for z in (-12.0, -14.5):
        m += sphere((0, 4.6, z), (1.0, 1.0, 1.0), 4, 2, RIVET)
    m += fist(SCRAP_DARK, 0.6)
    return m


def champion_greaves(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 6.9, 5.5, LEATHER_DARK)
        x = side * HIP_X
        knee = sphere((x, 3.0, KNEE_Z + 0.5), (4.4, 2.8, 3.6), 6, 3, SCRAP)
        shin = shin_tube(side, 5.6, 4.6, RUST) + knee
        shin += box((x, 3.4, KNEE_Z - 5), (5.4, 1.8, 6.6), SCRAP_DARK, top_scale=(0.8, 1.0))
        foot = boot_mesh(SCRAP_DARK, (8.6, 11.6, 6.0), toe=SCRAP)
        return thigh, shin, foot
    hips = H.pelvis(LEATHER_DARK, 1.2)
    for side in (-1, 1):
        hips += box((side * 7.5, 4.8, HIP_Z - 1.5), (6.8, 1.8, 7.0), RUST, top_scale=(1.0, 1.0)).rot(
            "x", 8, about=(0, 4, HIP_Z + 2))
    return legs_piece(frame, per_leg, hips)


def elite_warhelm():
    """A black iron war helm closed over the face but for a slit, a spiked
    crest and two bone tusks curving up."""
    m = helm_shell(2.4, hz(-6.0), WAR_IRON)
    rx, ry = H.skull_radius(hz(1.0), 2.4)
    m += ring_band(hz(-0.2), hz(1.8), rx + 0.7, ry + 0.7, WAR_IRON_MID, n=10)
    m += box(on_skull(0, hz(-0.8), 3.0), (11.0, 1.2, 1.6), "#0b0a0c")
    m += box(on_skull(0, hz(-4.0), 3.0), (1.6, 1.2, 4.0), WAR_IRON_MID)
    m += tube([on_skull(0, hz(3), 2.8), (0, -1, SKULL_TOP + 3.6), on_skull(180, hz(3), 2.8)], [1.6, 2.2, 1.6], 4,
              WAR_IRON_MID)
    for k in range(4):
        z = SKULL_TOP + 2.4 - k * 0.1
        y = -1.0 - 3.6 * (k - 1.5)
        m += cone((0, y, z + 1.2), (0, y - 0.6, z + 6.0), 1.5, 4, WAR_IRON_LIGHT)
    for side in (-1, 1):
        base = on_skull(side * 90, hz(-2.0), 1.8)
        path = [base, (base[0] + side * 4, base[1] + 1.6, base[2] - 1.5),
                (base[0] + side * 7.5, base[1] + 3.6, base[2] + 2.5), (base[0] + side * 7.5, base[1] + 4.6, base[2] + 8)]
        m += tube(path, [3.0, 2.6, 1.8, 0.0], 5, BONE)
    return m


def elite_plate():
    """Black war plate: layered cuirass, huge spiked pauldrons, a bone skull
    buckle and a red tabard."""
    m = torso(WAR_IRON, pad=1.5)
    for k in range(3):
        m += torso_band(HIP_Z + 3.2 + k * 3.4, HIP_Z + 5.8 + k * 3.4, 2.0 - k * 0.1,
                        WAR_IRON_MID if k % 2 else WAR_IRON)
    m += box(front(46, 1.0), (18.0, 2.8, 9.5), WAR_IRON_MID, top_scale=(0.9, 0.6))
    m += box(front(41, 0.9), (12.0, 2.2, 4.2), WAR_IRON, top_scale=(1.2, 1.0))
    m += torso_band(HIP_Z + 1.0, HIP_Z + 3.7, 2.5, STRAP)
    m += sphere(front(HIP_Z + 2.4, 3.0), (2.4, 1.6, 2.6), 5, 3, BONE)
    m += box(front(HIP_Z - 1.5, 2.2), (7.0, 1.0, 11.0), WAR_RED)
    for side in (-1, 1):
        m += pauldron(side, WAR_IRON, 1.45, WAR_IRON_MID, layers=3)
        x = side * (SHOULDER_X + 1.0)
        m += cone((x, 0.4, SHOULDER_Z + 6.0), (x + side * 1.5, 0.4, SHOULDER_Z + 15.0), 2.4, 5, WAR_IRON_LIGHT)
        m += cone((x + side * 5.0, 0.4, SHOULDER_Z + 3.5), (x + side * 11.0, 0.4, SHOULDER_Z + 8.0), 2.0, 5, WAR_IRON_LIGHT)
    m += cape(WAR_RED, bottom=14.0, spread=0.8, rows=5, cols=6)
    return m


def elite_gauntlets():
    m = arm_sleeve(WAR_IRON, (6.4, 5.5))
    m += sphere((0, 1.6, -10.0), (4.8, 3.8, 3.6), 6, 3, WAR_IRON_MID)
    m += cone((0, 4.6, -10.0), (0, 9.5, -9.6), 1.8, 4, WAR_IRON_LIGHT)
    m += forearm(WAR_IRON, (5.8, 5.2))
    m += cuff(-17.0, 5.2, WAR_IRON_MID, 2.4, 0.7)
    m += fist(WAR_IRON_MID, 1.0)
    return m


def elite_greaves(frame):
    def per_leg(side):
        thigh = thigh_tube(side, 7.1, 5.8, WAR_IRON) + thigh_tube(side, 7.5, 6.3, WAR_IRON_MID, z0=HIP_Z - 3,
                                                                    z1=HIP_Z - 8)
        x = side * HIP_X
        knee = sphere((x, 3.4, KNEE_Z + 0.5), (4.9, 3.2, 4.0), 6, 3, WAR_IRON_MID)
        knee += cone((x, 6.2, KNEE_Z + 0.5), (x, 10.5, KNEE_Z + 1.0), 1.6, 4, WAR_IRON_LIGHT)
        shin = shin_tube(side, 6.0, 4.9, WAR_IRON) + knee
        shin += box((x, 3.8, KNEE_Z - 5), (6.4, 2.2, 7.4), WAR_IRON_MID, top_scale=(0.8, 1.0))
        foot = boot_mesh(WAR_IRON, (9.0, 12.4, 6.4), toe=WAR_IRON_MID)
        return thigh, shin, foot
    hips = H.pelvis(WAR_IRON, 1.5)
    for side in (-1, 0, 1):
        hips += box((side * 7.8, 6.6 if side == 0 else 4.7, HIP_Z - 1.5), (7.6, 2.2, 8.4), WAR_IRON_MID).rot(
            "x", 8, about=(0, 4, HIP_Z + 2))
    return legs_piece(frame, per_leg, hips)


# --- The Barbarian's gear tiers (docs/design/equipment-and-loot.md, Gear
# tiers): Tribesman (1), Warlord (2, above), Bloodbear (3), Jotun King (4),
# each more elaborate ---

HIDE = "#9a7650"
HIDE_DARK = "#6c4f33"
HIDE_LIGHT = "#c09a6c"
SINEW = "#d8c49a"
TRIBE_PAINT = "#b0342a"     # the ochre-red stripes (the dye)
BEAR = "#5a3a26"
BEAR_DARK = "#3c2618"
BEAR_LIGHT = "#7e5638"
CLAW = "#ece2cc"
BEAR_RED = "#9a1c26"        # the blood-red sash and paint (the dye)
JOTUN_BONE = "#e6e0d0"
JOTUN_BONE_DARK = "#b4ac98"
JOTUN_IRON = "#3c4250"
JOTUN_IRON_MID = "#56607a"
RIME = "#8fe0f2"
RIME_LIGHT = "#e4fbff"
JOTUN_CAPE = "#2c4c86"      # the deep blue cape (the dye)


def bone_charms(z, rx, ry, n, color=BONE, seed=11):
    """A cord of bone charms and teeth hanging around a ring."""
    m = Mesh()
    for k in range(n):
        a = math.radians(-60 + 120 * k / max(n - 1, 1))
        x, y = rx * math.sin(a), ry * math.cos(a)
        m += cone((x, y, z), (x * 1.04, y * 1.05 + 0.3, z - 2.6 - 0.8 * (k % 2)), 0.9, 3, color)
    m += tube([(rx * math.sin(math.radians(a)), ry * math.cos(math.radians(a)), z + 0.4)
               for a in range(-70, 71, 20)], [0.4] * 8, 3, STRAP)
    return m.jitter(0.15, seed)


def claws(at, out, n, color=CLAW, spread=1.8, length=3.4, r=0.8):
    """`n` curved claws in a row at `at`, pointing along `out` (a unit-ish vector)."""
    m = Mesh()
    for k in range(n):
        dx = (k - (n - 1) / 2) * spread
        b = (at[0] + dx, at[1], at[2])
        t = (b[0] + out[0] * length, b[1] + out[1] * length, b[2] + out[2] * length)
        m += cone(b, t, r, 3, color)
    return m


def tribesman_hood():
    """A hide hood with a fur rim, a bone charm on the brow and two feathers."""
    m = helm_shell(1.8, hz(0.5), HIDE)
    rx, ry = H.skull_radius(hz(1.0), 2.0)
    m += fur_ring(hz(1.0), rx + 0.2, ry + 0.2, HIDE_DARK, HIDE_LIGHT, n=9, size=2.2, seed=13)
    m += tube([on_skull(-40, hz(5), 2.0), on_skull(0, hz(6), 2.1), on_skull(40, hz(5), 2.0)], [0.6] * 3, 3,
              TRIBE_PAINT)
    m += cone(on_skull(0, hz(4.5), 2.4), on_skull(0, hz(1.0), 3.4), 1.3, 3, BONE)
    for side in (-1, 1):
        base = on_skull(side * 120, hz(4), 2.0)
        m += tube([base, (base[0] + side * 2, base[1] - 3, base[2] + 6), (base[0] + side * 3, base[1] - 6, base[2] + 9)],
                  [1.2, 1.4, 0.0], 3, FEATHER if side < 0 else TRIBE_PAINT)
    return m


def tribesman_vest():
    """A hide vest laced at the front, a fur pad on one shoulder, a sinew
    cord of bone charms and an ochre-red stripe."""
    m = torso(HIDE, pad=0.9)
    m += torso_band(HIP_Z + 2.0, HIP_Z + 4.6, 1.5, STRAP)
    m += box(front(HIP_Z + 3.3, 1.8), (3.0, 1.0, 3.0), BONE)
    for k in range(4):
        m += box(front(37 + k * 3.4, 1.1), (3.2, 0.6, 0.7), SINEW)
    m += torso_band(43.0, 44.6, 1.3, TRIBE_PAINT)
    m += pauldron(1, HIDE_LIGHT, 0.8, HIDE, layers=1)
    m += fur_ring(SHOULDER_Z + 1.0, 4.5, 4.0, HIDE_DARK, HIDE_LIGHT, n=4, size=3.0, seed=17).move(-SHOULDER_X + 2, 0, 0)
    m += bone_charms(51.0, 9.0, 6.8, 5)
    return m


def tribesman_wraps():
    """Hide wraps on the forearm, bound with sinew."""
    m = forearm(HIDE, (5.0, 4.6))
    for z in (-11.0, -14.0, -16.6):
        m += cuff(z, 4.9, SINEW, 0.9, 0.2)
    m += cuff(-9.6, 5.0, HIDE_DARK, 1.6, 0.5)
    m += fist(HIDE_LIGHT, 0.4)
    return m


def tribesman_leggings(frame):
    """Hide leggings, fur-wrapped boots and a hide flap at the front."""
    def per_leg(side):
        thigh = thigh_tube(side, 6.7, 5.3, HIDE)
        shin = shin_tube(side, 5.1, 4.2, HIDE)
        shin += shin_tube(side, 5.8, 5.4, HIDE_LIGHT, z0=ANKLE_Z + 7.0, z1=ANKLE_Z + 3.0).jitter(0.4, 3 + side)
        foot = boot_mesh(HIDE_DARK, (8.4, 11.2, 6.0))
        return thigh, shin, foot
    hips = H.pelvis(HIDE, 1.0) + ring_band(HIP_Z + 2, HIP_Z + 4.5, 12.2, 8.4, STRAP)
    hips += box((0, 8.0, HIP_Z - 4.0), (8.0, 1.4, 10.0), HIDE_DARK, top_scale=(1.1, 1.0))
    hips += box((0, 8.6, HIP_Z - 1.0), (6.0, 1.0, 1.2), TRIBE_PAINT)
    return legs_piece(frame, per_leg, hips)


def bloodbear_hood():
    """A bear's head worn as a hood: the bear's broad skull sits wide over
    the wearer's crown, its muzzle jutting over the brow with fangs down both
    sides, amber eyes, round ears set wide, the pelt down the neck."""
    m = helm_shell(3.0, hz(2.5), BEAR).scale(1.2, 1.05, 1.0, about=(0, 0, HEAD_Z))
    rx, ry = H.skull_radius(hz(2.5), 3.0)
    rx *= 1.2
    m += fur_ring(hz(2.6), rx + 0.4, ry + 0.8, BEAR, BEAR_LIGHT, n=12, size=3.0, seed=19)
    # The bear's own head, wide and low over the crown.
    top = SKULL_TOP + 2.0
    m += sphere((0, 1.0, top - 2.0), (rx + 1.0, ry - 1.0, 5.4), 10, 3, BEAR)
    m += column([(top - 4.5, rx + 1.6, ry + 0.6, 0, 0.6), (top - 2.2, rx + 0.6, ry, 0, 0.4)], 10, BEAR_DARK)
    # The muzzle, over the brow, and its nose.
    muzzle = (0, ry + 2.0, top - 4.0)
    m += tube([(0, ry - 3.0, top - 2.6), muzzle, (0, ry + 7.5, top - 6.6)], [5.6, 5.0, 3.4], 8, BEAR_LIGHT,
              squash=0.75)
    m += sphere((0, ry + 8.0, top - 6.4), (2.4, 1.6, 1.6), 5, 2, "#1a1414")
    for side in (-1, 1):
        # Fangs down both sides of the muzzle, the outer ones longest.
        m += cone((side * 4.4, ry + 5.0, top - 6.6), (side * 4.8, ry + 6.4, top - 13.6), 1.5, 4, CLAW)
        m += cone((side * 2.0, ry + 6.8, top - 7.4), (side * 2.0, ry + 7.6, top - 11.0), 0.9, 3, CLAW)
        m += sphere((side * 5.8, ry - 0.2, top - 1.8), (1.4, 1.0, 1.1), 4, 2, "#e8b24a")
        ear = (side * (rx + 0.4), -1.0, top + 1.6)
        m += sphere(ear, (4.2, 2.0, 3.8), 6, 2, BEAR_DARK)
        m += sphere((ear[0] * 0.97, 0.6, ear[2]), (2.4, 0.9, 2.2), 4, 2, BEAR_LIGHT)
    m += box((0, -ry - 0.5, hz(-4.0)), (rx * 1.5, 3.4, 13.0), BEAR, top_scale=(1.1, 1.0)).jitter(0.4, 23)
    return m


def bloodbear_pelt():
    """A whole bear pelt as a cloak over dark plate: the paws over the
    chest, a claw necklace and a blood-red sash."""
    m = torso(STEEL_DARK, pad=1.3)
    for k in range(3):
        z = HIP_Z + 3.5 + k * 3.4
        m += torso_band(z, z + 2.6, 2.0 - k * 0.1, STEEL_MID if k % 2 else STEEL_DARK)
    m += box(front(46, 0.9), (17.0, 2.4, 9.0), STEEL_MID, top_scale=(0.9, 0.6))
    m += torso_band(HIP_Z + 1.0, HIP_Z + 3.8, 2.3, BEAR_RED)
    m += box(front(HIP_Z + 1.0, 2.6), (3.0, 1.2, 8.0), BEAR_RED).rot("y", 12, about=front(HIP_Z + 2.4, 2.6))
    for side in (-1, 1):
        m += pauldron(side, BEAR, 1.25, BEAR_LIGHT, layers=2)
        # The front paws, hanging over the chest, claws down.
        paw = (side * 7.5, 9.6, 44.0)
        m += tube([(side * 12, 6.0, SHOULDER_Z + 1.0), (side * 9.5, 9.0, 48.0), paw], [3.4, 3.0, 2.6], 5, BEAR)
        m += claws((paw[0], paw[1] + 0.8, paw[2] - 1.6), (0, 0.2, -1), 3, spread=1.4, length=3.0, r=0.6)
    m += fur_ring(SHOULDER_Z + 1.8, 13.0, 8.6, BEAR, BEAR_LIGHT, n=12, size=4.4, seed=23)
    m += claws((0, 9.4, 49.5), (0, 0.3, -1), 5, spread=1.7, length=2.8, r=0.6)
    m += cape(BEAR, bottom=8.0, spread=1.3, back=1.2, seed=7)
    m += cape(BEAR_DARK, top=14.0, bottom=8.5, spread=1.4, rows=1, back=1.25, seed=9)
    return m


def bloodbear_claws():
    """Dark iron bracers under fur, with bear claws over the knuckles."""
    m = arm_sleeve(STEEL_DARK, (6.3, 5.4))
    m += fur_ring(-6.0, 5.6, 5.4, BEAR, BEAR_LIGHT, n=7, size=2.8, seed=29)
    m += forearm(STEEL_DARK, (5.7, 5.1))
    m += cuff(-17.0, 5.1, BEAR_RED, 1.8, 0.5)
    m += fist(BEAR_DARK, 0.9)
    m += claws((0, 4.6, FIST_Z + 1.0), (0, 0.9, -0.45), 3, spread=1.9, length=4.2, r=0.8)
    return m


def bloodbear_greaves(frame):
    """Plate legs with fur over the thighs and claws on the knees."""
    def per_leg(side):
        thigh = thigh_tube(side, 7.2, 5.7, STEEL_DARK)
        thigh += thigh_tube(side, 7.8, 6.6, BEAR, z0=HIP_Z - 2, z1=HIP_Z - 8).jitter(0.5, 31 + side)
        x = side * HIP_X
        knee = sphere((x, 3.3, KNEE_Z + 0.5), (4.8, 3.1, 3.9), 6, 3, STEEL_MID)
        knee += claws((x, 6.0, KNEE_Z + 1.6), (0, 0.6, -0.8), 2, spread=2.0, length=3.0, r=0.7)
        shin = shin_tube(side, 5.9, 4.8, STEEL_DARK) + knee
        shin += box((x, 3.7, KNEE_Z - 5), (6.2, 2.0, 7.2), STEEL_MID, top_scale=(0.8, 1.0))
        foot = boot_mesh(BEAR_DARK, (8.9, 12.2, 6.3), toe=STEEL_MID)
        return thigh, shin, foot
    hips = H.pelvis(STEEL_DARK, 1.4)
    for side in (-1, 0, 1):
        hips += box((side * 7.6, 6.5 if side == 0 else 4.6, HIP_Z - 1.5), (7.4, 2.0, 8.0),
                    BEAR_RED if side == 0 else STEEL_MID).rot("x", 8, about=(0, 4, HIP_Z + 2))
    return legs_piece(frame, per_leg, hips)


def jotun_skull_crown():
    """A frost giant's skull as a helm: bone brow ridges over dark eye
    holes, a crown of horns and rime glowing in the sockets."""
    m = helm_shell(2.8, hz(-3.5), JOTUN_BONE)
    rx, ry = H.skull_radius(hz(1.0), 2.8)
    m += ring_band(hz(2.6), hz(4.4), rx + 0.8, ry + 0.8, JOTUN_BONE_DARK, n=10)
    for side in (-1, 1):
        m += sphere(on_skull(side * 26, hz(1.6), 3.0), (2.4, 1.0, 1.8), 5, 2, "#10141c")
        m += sphere(on_skull(side * 26, hz(1.6), 3.4), (1.0, 0.6, 0.8), 4, 2, RIME, glow=True)
        base = on_skull(side * 80, hz(6.0), 1.6)
        path = [base, (base[0] + side * 7, base[1] + 0.5, base[2] + 2.5),
                (base[0] + side * 12, base[1] + 1.0, base[2] + 8.5), (base[0] + side * 12.5, base[1] + 0.5, base[2] + 15),
                (base[0] + side * 9.5, base[1] - 0.5, base[2] + 20)]
        m += tube(path, [3.8, 3.3, 2.6, 1.7, 0.0], 5, JOTUN_BONE)
    # Nasal ridge and teeth along the lower rim.
    m += box(on_skull(0, hz(1.0), 3.4), (1.8, 1.4, 6.0), JOTUN_BONE_DARK)
    for k in range(-3, 4):
        m += cone(on_skull(k * 13, hz(-3.0), 3.0), on_skull(k * 13, hz(-5.4), 3.2), 0.9, 3, JOTUN_BONE)
    # The crown: short horn tines and a rime gem.
    for k in range(-2, 3):
        b = on_skull(k * 24, hz(8.5), 1.8)
        m += cone(b, (b[0] * 1.05, b[1] * 1.05, b[2] + 5.0 - abs(k)), 1.3, 4, JOTUN_BONE_DARK)
    m += sphere(on_skull(0, hz(6.5), 3.4), (1.6, 1.0, 2.2), 4, 2, RIME, glow=True)
    return m


def jotun_bone_plate():
    """Frost-giant bone plate: rib bands over dark iron, skull pauldrons
    crusted with rime and a deep blue cape."""
    m = torso(JOTUN_IRON, pad=1.6)
    for k in range(4):
        z = HIP_Z + 4.0 + k * 3.6
        m += torso_band(z, z + 2.0, 2.2, JOTUN_BONE if k % 2 == 0 else JOTUN_BONE_DARK)
    m += box(front(46.5, 1.2), (18.5, 2.8, 9.0), JOTUN_BONE, top_scale=(0.9, 0.6))
    m += sphere(front(45.5, 3.0), (2.4, 1.2, 2.8), 5, 2, RIME, glow=True)
    m += torso_band(HIP_Z + 1.0, HIP_Z + 3.8, 2.6, JOTUN_IRON_MID)
    m += sphere(front(HIP_Z + 2.4, 3.2), (2.6, 1.6, 2.6), 5, 3, JOTUN_BONE)
    for side in (-1, 1):
        x = side * (SHOULDER_X + 1.5)
        m += pauldron(side, JOTUN_BONE, 1.55, JOTUN_BONE_DARK, layers=2)
        m += sphere((x + side * 1.0, 3.6, SHOULDER_Z + 1.5), (1.4, 0.8, 1.2), 4, 2, "#10141c")
        m += cone((x, 0.0, SHOULDER_Z + 6.5), (x + side * 2.0, -0.5, SHOULDER_Z + 15.0), 2.4, 5, JOTUN_BONE_DARK)
        for k in range(3):
            m += cone((x + side * (2 + k * 2.2), 1.0 - k, SHOULDER_Z + 4.0), (x + side * (3 + k * 2.6), 1.6 - k,
                      SHOULDER_Z + 8.5 - k), 1.0, 3, RIME_LIGHT)
    m += fur_ring(SHOULDER_Z + 1.5, 12.8, 8.4, RIME_LIGHT, "#c8e8f0", n=11, size=3.4, seed=37)
    m += cape(JOTUN_CAPE, bottom=8.0, spread=1.3, back=1.1, seed=5)
    return m


def jotun_gauntlets():
    """Bone gauntlets over dark iron, spiked, rime on the knuckles."""
    m = arm_sleeve(JOTUN_IRON, (6.5, 5.6))
    m += sphere((0, 1.6, -10.0), (5.0, 4.0, 3.8), 6, 3, JOTUN_BONE)
    m += cone((0, 4.8, -10.0), (0, 10.0, -9.0), 1.9, 4, JOTUN_BONE_DARK)
    m += forearm(JOTUN_BONE, (6.0, 5.4))
    m += cuff(-17.0, 5.4, JOTUN_IRON_MID, 2.4, 0.8)
    m += fist(JOTUN_BONE_DARK, 1.1)
    m += box((0, 4.8, FIST_Z - 0.6), (5.8, 1.0, 1.6), RIME, glow=True)
    return m


def jotun_greaves(frame):
    """Bone greaves over dark iron, spiked knees, rime at the shins."""
    def per_leg(side):
        thigh = thigh_tube(side, 7.3, 6.0, JOTUN_IRON) + thigh_tube(side, 7.7, 6.5, JOTUN_BONE, z0=HIP_Z - 3,
                                                                      z1=HIP_Z - 8)
        x = side * HIP_X
        knee = sphere((x, 3.5, KNEE_Z + 0.5), (5.0, 3.3, 4.1), 6, 3, JOTUN_BONE)
        knee += cone((x, 6.4, KNEE_Z + 0.5), (x, 11.0, KNEE_Z + 1.5), 1.7, 4, JOTUN_BONE_DARK)
        shin = shin_tube(side, 6.1, 5.0, JOTUN_BONE) + knee
        shin += box((x, 4.0, KNEE_Z - 5), (6.6, 2.2, 7.6), JOTUN_BONE_DARK, top_scale=(0.8, 1.0))
        shin += box((x, 4.9, KNEE_Z - 6), (1.4, 0.8, 5.0), RIME, glow=True)
        foot = boot_mesh(JOTUN_IRON, (9.2, 12.6, 6.5), toe=JOTUN_BONE)
        return thigh, shin, foot
    hips = H.pelvis(JOTUN_IRON, 1.6)
    for side in (-1, 0, 1):
        hips += box((side * 7.9, 6.7 if side == 0 else 4.8, HIP_Z - 1.5), (7.6, 2.2, 8.6),
                    JOTUN_CAPE if side == 0 else JOTUN_BONE).rot("x", 8, about=(0, 4, HIP_Z + 2))
    return legs_piece(frame, per_leg, hips)


# --- The sets: slot -> (art folder, builder) ---

SETS = {
    "leather": {"helm": ("leather_cap", leather_cap), "chest": ("leather_jerkin", leather_jerkin),
                "gloves": ("leather_gloves", leather_gloves), "pants": ("leather_trousers", leather_trousers)},
    "standalone": {"helm": ("brigand_chief_iron_helm", brigand_chief_iron_helm)},
    "warlord": {"helm": ("horned_helm", horned_helm), "chest": ("fur_mantle", fur_mantle),
                "gloves": ("iron_bracers", iron_bracers), "pants": ("iron_greaves", iron_greaves)},
    "arcane": {"helm": ("wizard_hat", wizard_hat), "chest": ("arcane_robe", arcane_robe),
               "gloves": ("spellweave_gloves", spellweave_gloves), "pants": ("arcane_leggings", arcane_leggings)},
    "duelist": {"helm": ("duelist_plumed_hat", duelist_plumed_hat), "chest": ("duelist_doublet", duelist_doublet),
                "gloves": ("duelist_fencing_gloves", duelist_fencing_gloves),
                "pants": ("duelist_breeches", duelist_breeches)},
    "dawn_vestments": {"helm": ("dawn_mitre", dawn_mitre), "chest": ("dawn_chasuble", dawn_chasuble),
                       "gloves": ("votive_gloves", votive_gloves), "pants": ("hallowed_cassock", hallowed_cassock)},
    "gladiator": {"helm": ("crested_galea", crested_galea), "chest": ("gladiator_half_plate", gladiator_half_plate),
                  "gloves": ("gladiator_manica", gladiator_manica), "pants": ("gladiator_greaves", gladiator_greaves)},
    "templar": {"helm": ("templar_great_helm", templar_great_helm), "chest": ("templar_tabard", templar_tabard),
                "gloves": ("templar_gauntlets", templar_gauntlets), "pants": ("templar_greaves", templar_greaves)},
    "barkhide": {"helm": ("antler_crown", antler_crown), "chest": ("barkhide_hauberk", barkhide_hauberk),
                 "gloves": ("rootbound_gloves", rootbound_gloves), "pants": ("mossweave_leggings", mossweave_leggings)},
    "shadowweave": {"helm": ("shadowweave_cowl", shadowweave_cowl), "chest": ("shadowweave_coat", shadowweave_coat),
                    "gloves": ("shadowweave_wraps", shadowweave_wraps),
                    "pants": ("shadowweave_leggings", shadowweave_leggings)},
    "runescribe": {"helm": ("runescribe_cowl", runescribe_cowl), "chest": ("runescribe_robe", runescribe_robe),
                   "gloves": ("inkbound_gloves", inkbound_gloves), "pants": ("runescribe_breeches", runescribe_breeches)},
    "grunt": {"helm": ("grunt_cap", grunt_cap), "chest": ("grunt_vest", grunt_vest),
              "gloves": ("grunt_wraps", grunt_wraps), "pants": ("grunt_trousers", grunt_trousers)},
    "champion": {"helm": ("champion_half_helm", champion_half_helm), "chest": ("champion_mail", champion_mail),
                 "gloves": ("champion_bracers", champion_bracers), "pants": ("champion_greaves", champion_greaves)},
    "elite": {"helm": ("elite_warhelm", elite_warhelm), "chest": ("elite_plate", elite_plate),
              "gloves": ("elite_gauntlets", elite_gauntlets), "pants": ("elite_greaves", elite_greaves)},
    "tribesman": {"helm": ("tribesman_hood", tribesman_hood), "chest": ("tribesman_vest", tribesman_vest),
                  "gloves": ("tribesman_wraps", tribesman_wraps), "pants": ("tribesman_leggings", tribesman_leggings)},
    "bloodbear": {"helm": ("bloodbear_hood", bloodbear_hood), "chest": ("bloodbear_pelt", bloodbear_pelt),
                  "gloves": ("bloodbear_claws", bloodbear_claws), "pants": ("bloodbear_greaves", bloodbear_greaves)},
    "jotun_king": {"helm": ("jotun_skull_crown", jotun_skull_crown), "chest": ("jotun_bone_plate", jotun_bone_plate),
                   "gloves": ("jotun_gauntlets", jotun_gauntlets), "pants": ("jotun_greaves", jotun_greaves)},
    "pilgrim": {"helm": ("pilgrim_headwrap", pilgrim_headwrap), "chest": ("pilgrim_wraps", pilgrim_wraps),
                "gloves": ("prayer_bead_wraps", prayer_bead_wraps), "pants": ("pilgrim_trousers", pilgrim_trousers)},
}

# Helms that cover the hair (the rig's hair_hidden_by): the hair isn't drawn
# under them. Open ones (a crown, a headwrap) let it show.
HIDE_HAIR = ["leather_cap", "brigand_chief_iron_helm", "horned_helm", "wizard_hat", "duelist_plumed_hat",
             "grunt_cap", "champion_half_helm", "elite_warhelm", "dawn_mitre", "crested_galea", "templar_great_helm", "shadowweave_cowl", "runescribe_cowl",
             "pilgrim_headwrap", "tribesman_hood", "bloodbear_hood", "jotun_skull_crown"]


# --- Dye ---

# The colors of each set a character's armor dye recolors (the cloth, the
# cape, the paint), the main one first. Each goes on <file>_dye.png in a
# grey as light, next to the main one's DYE_KEY, as it is next to the main
# color, so shades stay shades.
DYES = {
    "leather": [LEATHER, LEATHER_DARK, LEATHER_LIGHT],
    "warlord": [CAPE_RED, CRIMSON],
    "arcane": [VIOLET, VIOLET_DARK, VIOLET_LIGHT],
    "duelist": [TEAL, TEAL_DARK],
    "dawn_vestments": [STOLE],
    "gladiator": [CREST],
    "templar": [CROSS],
    "barkhide": [MOSS, MOSS_DARK],
    "shadowweave": [SHADOW, SHADOW_DARK, SHADOW_LIGHT],
    "runescribe": [INKBLUE, INKBLUE_DARK],
    "pilgrim": [SAFFRON, SAFFRON_DARK],
    "tribesman": [TRIBE_PAINT],
    "bloodbear": [BEAR_RED],
    "jotun_king": [JOTUN_CAPE],
}
# The main dye color's grey (the game divides the dye by it, the rig's
# dye_key): below white, so lighter shades have room.
DYE_KEY = 170

# The other archetypes' gear tier sets (tier_armor.py).
import tier_armor  # noqa: E402

SETS.update(tier_armor.SETS)
tier_armor.accent_set(SETS, "tribesman", globals())
DYES.update(tier_armor.DYES)
HIDE_HAIR += tier_armor.HIDE_HAIR

# The goblin bosses' sets (boss_armor.py).
import boss_armor  # noqa: E402

SETS.update(boss_armor.SETS)
DYES.update(boss_armor.DYES)
HIDE_HAIR += boss_armor.HIDE_HAIR

# The Graveyard (skeleton) bosses' sets (grave_boss_armor.py).
import grave_boss_armor  # noqa: E402

SETS.update(grave_boss_armor.SETS)
DYES.update(grave_boss_armor.DYES)

# The bosses of the dungeons from level 11 to 30 (late_boss_armor.py).
import late_boss_armor  # noqa: E402

SETS.update(late_boss_armor.SETS)

# The other two bosses of each late dungeon (more_boss_armor.py).
import more_boss_armor  # noqa: E402

SETS.update(more_boss_armor.SETS)

# The gods' armor (god_armor.py).
import god_armor  # noqa: E402

SETS.update(god_armor.SETS)

# The Barrowfields bosses' sets (barrow_boss_armor.py).
import barrow_boss_armor  # noqa: E402

SETS.update(barrow_boss_armor.SETS)

# The Ember Marches' bosses and god (ember_boss_armor.py).
import ember_boss_armor  # noqa: E402

SETS.update(ember_boss_armor.SETS)

# The orcs' field bosses, Gor'Thak and his formations (orc_boss_armor.py).
import orc_boss_armor  # noqa: E402

SETS.update(orc_boss_armor.SETS)
HIDE_HAIR += orc_boss_armor.HIDE_HAIR

# The Deepmoss trolls' armor (troll_boss_armor.py).
import troll_boss_armor  # noqa: E402

SETS.update(troll_boss_armor.SETS)

# The Cinder Spine's bosses and Aurelion (dragonkin_boss_armor.py).
import dragonkin_boss_armor  # noqa: E402

SETS.update(dragonkin_boss_armor.SETS)

# The Scrapmoor's field bosses (goblin_boss_armor.py).
import goblin_boss_armor  # noqa: E402

SETS.update(goblin_boss_armor.SETS)
HIDE_HAIR += goblin_boss_armor.HIDE_HAIR

# The Kingdom's NPCs (npc_armor.py).
import npc_armor  # noqa: E402

# The NPC set "acolyte" shared its key with the Cleric's tier 1 set and replaced it (the tier 1 art was never
# re-rendered by name); the NPC's pieces keep their folders, only the group name changes.
SETS.update({("npc_" + k if k in SETS else k): v for k, v in npc_armor.SETS.items()})
HIDE_HAIR += npc_armor.HIDE_HAIR

# The boss uniques' own pieces (unique_armor.py).
import unique_armor  # noqa: E402

SETS.update(unique_armor.SETS)
HIDE_HAIR += unique_armor.HIDE_HAIR

# The transformations' crowns (form_armor.py, 2026-11-12).
import form_armor  # noqa: E402

SETS.update(form_armor.SETS)
HIDE_HAIR += form_armor.HIDE_HAIR

# The races' soldier armor (race_soldier_armor.py).
import race_soldier_armor  # noqa: E402

SETS.update(race_soldier_armor.SETS)

# The gods' tokens on Race Fighters and camp civilians (god_tokens.py, specs/god-echoes.md step 2).
import god_tokens  # noqa: E402

SETS.update(god_tokens.SETS)
DYES.update(late_boss_armor.DYES)


def _lum(color):
    r, g, b = (int(color.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4))
    return 0.299 * r + 0.587 * g + 0.114 * b


def dye_keys(folder):
    for name, slots in SETS.items():
        if any(f == folder for f, _ in slots.values()) and name in DYES:
            colors = DYES[name]
            main = _lum(colors[0])
            return {c: "#%02x%02x%02x" % ((min(255, round(DYE_KEY * _lum(c) / main)),) * 3) for c in colors}
    return None


# --- Jobs ---

def ground_drop(unit):
    """How far below the feet a god's legs canvases reach past the rig's legs_drop, in px (data/boss_builds.json
    "ground_drop", read by CharacterPainter too): for a god that sits wide on the ground (Ulgrim's toad), whose
    hands and haunches lie nearer the camera than a standing figure's feet."""
    import json
    from pathlib import Path
    path = Path(__file__).resolve().parents[2] / "data" / "boss_builds.json"
    return float(json.loads(path.read_text()).get("builds", {}).get(unit, {}).get("ground_drop", 0.0))


# Pieces that reach past their part's canvas (a god's wings, horns and hoard): piece folder -> (extra width,
# extra height[, extra depth below]) in px, grown about the part's anchor (gen_lowpoly_art._canvas); the depth below
# must match the unit's ground_drop, which the game adds to the part's drop. Keep it to gods: a bigger canvas is a
# bigger file.
WIDE = {
    "aurelion_scales": (84, 30),
    "zul_robe": (60, 120),
    "skrabba_skirt": (40, 0),
    "skrabba_gown": (90, 100),
    "morwen_gown": (64, 54),
    "gorthak_harness": (8, 26),
    "gorthak_helm": (8, 26),
    "ulgrim_peak": (70, 90),
    "ulgrim_cliff": (70, 110),
    "ulgrim_foothills": (80, 30, ground_drop("troll_ulgrim")),
}
WIDE.update(form_armor.WIDE)


def _job_head(folder, fn_name, d):
    import gen_lowpoly_art as G
    # Over the bald head: the hair (whichever style) is drawn under the helm,
    # and left out under the ones in HIDE_HAIR.
    s = G.standing()
    layers = G.render_part("head", _fn(fn_name)(), d, s, grow=WIDE.get(folder))
    keys = dye_keys(folder)
    if keys:
        layers["_dye"] = G.render_dye("head", _fn(fn_name)(), d, keys, s, grow=WIDE.get(folder))
    G.save(layers, "armor", folder, "head_%s.png" % d)


def _job_body(folder, fn_name, d):
    import gen_lowpoly_art as G
    layers = G.render_part("body", _fn(fn_name)(), d, grow=WIDE.get(folder))
    keys = dye_keys(folder)
    if keys:
        layers["_dye"] = G.render_dye("body", _fn(fn_name)(), d, keys, grow=WIDE.get(folder))
    G.save(layers, "armor", folder, "body_%s.png" % d)


def _job_legs(folder, fn_name, d, frame):
    import gen_lowpoly_art as G
    s = G.standing()
    s["legs"] = H.base_legs(frame)
    layers = G.render_part("legs", _fn(fn_name)(frame), d, s, grow=WIDE.get(folder))
    keys = dye_keys(folder)
    if keys:
        layers["_dye"] = G.render_dye("legs", _fn(fn_name)(frame), d, keys, s, grow=WIDE.get(folder))
    G.save(layers, "armor", folder, "legs_%s_%d.png" % (d, frame))


def _job_arm(folder, fn_name):
    import gen_lowpoly_art as G
    mesh = _fn(fn_name)() + H.base_arm().holdout()
    layers = G.render_arm(mesh)
    keys = dye_keys(folder)
    if keys:
        layers["_dye"] = G.render_arm_dye(mesh, keys)
    G.save(layers, "armor", folder, "arm.png")


def _fn(name):
    if name.startswith("unique__"):
        return getattr(unique_armor, name)
    if name in globals():
        return globals()[name]
    for module in (tier_armor, boss_armor, late_boss_armor, more_boss_armor, race_soldier_armor, god_armor, ember_boss_armor, barrow_boss_armor, orc_boss_armor, troll_boss_armor, dragonkin_boss_armor, goblin_boss_armor, npc_armor, god_tokens, unique_armor, form_armor):
        if hasattr(module, name):
            return getattr(module, name)
    return getattr(grave_boss_armor, name)


def jobs(sets):
    out = []
    for name in sets:
        for slot, (folder, fn) in SETS[name].items():
            if slot == "helm":
                out += [(_job_head, (folder, fn.__name__, d)) for d in H.DIRS]
            elif slot == "chest":
                out += [(_job_body, (folder, fn.__name__, d)) for d in H.DIRS]
            elif slot == "pants":
                out += [(_job_legs, (folder, fn.__name__, d, f)) for d in H.DIRS for f in range(H.WALK_FRAMES + 1)]
            else:
                out.append((_job_arm, (folder, fn.__name__)))
    return out
