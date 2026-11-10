"""Terrain art as low-poly models (docs/design/art-style.md#the-world): the
floor tiles, the wall faces and caps, and the chest that the dungeons and the
courtyard draw, so the world is faceted and flat shaded like the fighters.

The floor, wall and cap textures are grey reliefs modeled flat in the x (right)
and z (up) plane, with the third axis (y, toward the camera) as relief height,
rendered looking straight on; the game tints them with each theme's stone
colors. tools/gen_terrain_art.py renders them to art/terrain/.
"""
import math

from mesh import Mesh, box

STONE = "#ffffff"


def _hash(*v):
    h = 2166136261
    for x in v:
        h = ((h ^ int(x)) * 16777619) & 0xFFFFFFFF
    return h


def _rand(seed, *v):
    return (_hash(seed, *v) % 10007) / 10007.0


def relief(x0, z0, x1, z1, nx, nz, heights, color, seed=0):
    """A grid of nx by nz quads over [x0, x1] x [z0, z1], each split into two
    triangles. `heights(i, j)` is the y (toward the camera) of vertex (i, j)."""
    v = [[(x0 + (x1 - x0) * i / nx, heights(i, j), z0 + (z1 - z0) * j / nz) for i in range(nx + 1)]
         for j in range(nz + 1)]
    tris = []
    for j in range(nz):
        for i in range(nx):
            a, b, c, d = v[j][i], v[j][i + 1], v[j + 1][i + 1], v[j + 1][i]
            # Flip the diagonal on alternate cells so the facets don't all lean one way.
            if (i + j + seed) % 2:
                tris += [(a, b, c), (a, c, d)]
            else:
                tris += [(a, b, d), (b, c, d)]
    return Mesh.of(tris, color)


def stone_slab(x0, z0, x1, z1, rise, bevel, seed, color=STONE, grid=3, rough=1.4):
    """A paving stone: a raised, rough top ringed by a sloped edge."""
    def top(i, j):
        return rise + (_rand(seed, i, j) - 0.5) * 2 * rough
    m = relief(x0 + bevel, z0 + bevel, x1 - bevel, z1 - bevel, grid, grid, top, color, seed)
    # The sloped edge, mitred at the corners (ground depth 2026-11-10: with the
    # tiles leaned to the 3/4 view, open corners showed as ticks in the joints).
    lo, hi = 0.0, rise * 0.55
    a, b, c, d = (x0, lo, z0), (x1, lo, z0), (x1, lo, z1), (x0, lo, z1)
    e, f, g, h = (x0 + bevel, hi, z0 + bevel), (x1 - bevel, hi, z0 + bevel), (x1 - bevel, hi, z1 - bevel), (x0 + bevel, hi, z1 - bevel)
    for p, q, r, s in ((a, b, f, e), (b, c, g, f), (c, d, h, g), (d, a, e, h)):
        m += Mesh.of([(p, q, r), (p, r, s)], color)
    return m


def floor_tile(seed, size=64.0):
    """Flagstones on a dark mortar bed, looked at from above (art revamp,
    2026-11-05): one to three stones of uneven size per tile, each its own
    height, bevel and roughness, so the joints inside a tile look like the
    joints between tiles and the floor stops reading as a grid."""
    m = relief(0, 0, size, size, 1, 1, lambda i, j: -3.5, "#4a4a4e")
    shape = _hash(seed, 1) % 4
    if shape == 0:  # one big slab
        rects = [(0.0, 0.0, size, size)]
    else:
        cut = size * (0.38 + 0.24 * _rand(seed, 2))
        lower = size * (0.36 + 0.28 * _rand(seed, 3))
        upper = size * (0.36 + 0.28 * _rand(seed, 4))
        if shape == 1:  # two courses, the lower one split
            rects = [(0.0, cut, size, size), (0.0, 0.0, lower, cut), (lower, 0.0, size, cut)]
        elif shape == 2:  # two courses, both split, joints staggered
            rects = [(0.0, 0.0, lower, cut), (lower, 0.0, size, cut), (0.0, cut, upper, size), (upper, cut, size, size)]
        else:  # two columns, one split
            rects = [(0.0, 0.0, cut, size), (cut, 0.0, size, lower), (cut, lower, size, size)]
    for k, (x0, z0, x1, z1) in enumerate(rects):
        s = _hash(seed, k) % 997
        # Tall enough that the sloped edges catch the light and the shadow
        # (art revamp 2026-11-06, Ricardo: "a bit more 3D").
        rise = 3.0 + 2.0 * _rand(s, 5)
        bevel = 3.5 + 2.0 * _rand(s, 6)
        m += stone_slab(x0 + 1.0, z0 + 1.0, x1 - 1.0, z1 - 1.0, rise, bevel, s,
                        grid=3, rough=0.6 + 0.7 * _rand(s, 7))
    return m


def floor_plank(seed, size=64.0):
    """Wooden boards (the Warcamp's floor): four courses, each board its own
    length, height and grain, joints staggered, a dark gap between them."""
    m = relief(0, 0, size, size, 1, 1, lambda i, j: -3.5, "#3e3e42")
    rows = 4
    h = size / rows
    for r in range(rows):
        cut = size * (0.25 + 0.5 * _rand(seed, r, 1))
        for k, (x0, x1) in enumerate(((0.0, cut), (cut, size))):
            s = _hash(seed, r, k) % 997
            m += stone_slab(x0 + 0.8, r * h + 0.8, x1 - 0.8, (r + 1) * h - 0.8, 2.0 + 1.5 * _rand(s, 2), 1.6, s,
                            grid=2, rough=0.35)
    return m


def floor_cobble(seed, size=64.0):
    """Small rough cobbles (caverns and graveyard): a 3 by 3 of stones with
    jittered edges, each its own size and height."""
    m = relief(0, 0, size, size, 1, 1, lambda i, j: -3.5, "#3a3a3e")
    n = 3
    xs = [0.0] + [size * (i + (_rand(seed, i, 7) - 0.5) * 0.5) / n for i in range(1, n)] + [size]
    for j in range(n):
        zs = [0.0] + [size * (k + (_rand(seed, k, j, 8) - 0.5) * 0.5) / n for k in range(1, n)] + [size]
        for i in range(n):
            s = _hash(seed, i, j) % 997
            m += stone_slab(xs[i] + 1.0, zs[j] + 1.0, xs[i + 1] - 1.0, zs[j + 1] - 1.0, 2.5 + 2.5 * _rand(s, 5), 3.0, s,
                            grid=2, rough=1.0)
    return m


def floor_slab(seed, size=64.0):
    """One huge tilted plate (the Forge's basalt), a deep seam round it and a
    crack through it."""
    m = relief(0, 0, size, size, 1, 1, lambda i, j: -4.5, "#303034")
    m += stone_slab(1.5, 1.5, size - 1.5, size - 1.5, 4.5 + 1.5 * _rand(seed, 1), 4.0, seed, grid=4, rough=1.6)
    return m


def floor_plate(seed, size=64.0):
    """Riveted iron plates (the Ember Forge): a 2 by 2 of flat plates with a
    deep seam between them and a rivet at each corner."""
    m = relief(0, 0, size, size, 1, 1, lambda i, j: -5.0, "#1e1e22")
    n = 2
    step = size / n
    for j in range(n):
        for i in range(n):
            s = _hash(seed, i, j) % 997
            x0, z0 = i * step, j * step
            m += stone_slab(x0 + 1.2, z0 + 1.2, x1 := x0 + step - 1.2, z1 := z0 + step - 1.2,
                            3.0 + 1.0 * _rand(s, 1), 1.8, s, grid=2, rough=0.25)
            for rx, rz in ((x0 + 5.0, z0 + 5.0), (x1 - 5.0, z0 + 5.0), (x0 + 5.0, z1 - 5.0), (x1 - 5.0, z1 - 5.0)):
                m += stone_slab(rx - 1.6, rz - 1.6, rx + 1.6, rz + 1.6, 5.8, 0.9, s, grid=1, rough=0.0)
    return m


def floor_scale(seed, size=64.0):
    """Overlapping scales (the Dragon's Roost): rows of rounded plates, every
    other row shifted half a scale, each row lying over the one above."""
    m = relief(0, 0, size, size, 1, 1, lambda i, j: -4.0, "#2a2a2e")
    rows, cols = 4, 4
    h, w = size / rows, size / cols
    for r in range(rows):
        shift = (w / 2) if (r + seed) % 2 else 0.0
        for c in range(-1, cols + 1):
            s = _hash(seed, r, c) % 997
            x0 = c * w + shift
            lo, hi = max(x0, 0.0), min(x0 + w, size)
            if hi - lo < 2.0:
                continue
            rise = 1.5 + r * 0.9 + 0.6 * _rand(s, 3)
            m += stone_slab(lo + 0.8, r * h + 0.8, hi - 0.8, (r + 1) * h + h * 0.35 - 0.8 if r < rows - 1 else size - 0.8,
                            rise, 2.2, s, grid=2, rough=0.3)
    return m


def floor_cave(seed, size=64.0):
    """Rough cave rock (the Troll Caverns): a 2 by 2 of big uneven lumps, much
    more relief than the paved floors, joined by deep cracks."""
    m = relief(0, 0, size, size, 1, 1, lambda i, j: -5.0, "#34343a")
    n = 2
    xs = [0.0, size * (0.5 + (_rand(seed, 1) - 0.5) * 0.35), size]
    for j in range(n):
        zs = [0.0, size * (0.5 + (_rand(seed, 2, j) - 0.5) * 0.35), size]
        for i in range(n):
            s = _hash(seed, i, j) % 997
            m += stone_slab(xs[i] + 1.5, zs[j] + 1.5, xs[i + 1] - 1.5, zs[j + 1] - 1.5,
                            3.5 + 3.0 * _rand(s, 5), 5.0, s, grid=3, rough=2.2)
    return m


def cap_tile(seed, size=64.0):
    """The top of a wall: bigger facets, no mortar bed (the wall is one slab)."""
    return stone_slab(0.0, 0.0, size, size, 2.5, 3.0, seed + 40, grid=4, rough=1.1)


def wall_face(seed, w=64.0, h=22.0):
    """Two courses of cut stone, the upper course shifted half a block, tiling
    sideways and up (a block that crosses the edge is cut in two)."""
    m = relief(0, 0, w, h, 1, 1, lambda i, j: -2.0, "#4e4e52")
    rows = 2
    bh = h / rows
    block = w / 2
    for r in range(rows):
        shift = (block / 2) * (r % 2)
        for k in range(-1, 3):
            x0, x1 = k * block + shift, (k + 1) * block + shift
            if x1 <= 0 or x0 >= w:
                continue
            x0, x1 = max(0.0, x0), min(w, x1)
            s = _hash(seed, r, k % 2) % 97
            m += stone_slab(x0 + 1.0, r * bh + 1.0, x1 - 1.0, (r + 1) * bh - 1.0, 2.0, 2.0, s, grid=2, rough=0.7)
    return m


def chest(open_=False):
    """A wooden chest with iron bands and a gold clasp, footprint centered on
    the origin (44 wide, 28 deep, 26 tall with the lid)."""
    wood, dark, band, gold = "#c8a070", "#8a6440", "#8a8e98", "#e8b84a"
    w, d, h = 44.0, 28.0, 17.0
    body = box((0, 0, h / 2), (w, d, h), wood)
    for x in (-w * 0.33, w * 0.33):
        body += box((x, 0, h / 2), (5.0, d + 1.2, h + 0.6), band)
    body += box((0, 0, 1.0), (w + 1.2, d + 1.2, 2.0), dark)
    if open_:
        # The dark inside with a glint of gold, the lid propped behind.
        inside = box((0, 0, h + 0.4), (w - 6.0, d - 6.0, 0.8), "#1c1418")
        glint = Mesh.of([((-8, -2, h + 1.0), (-2, 2, h + 1.2), (0, -3, h + 1.0)),
                         ((2, 0, h + 1.0), (10, 2, h + 1.2), (7, -4, h + 1.0))], gold, glow=True)
        lid = box((0, -d / 2 - 1.5, h + 7.0), (w, 3.0, 14.0), dark)
        for x in (-w * 0.33, w * 0.33):
            lid += box((x, -d / 2 - 1.5, h + 7.0), (5.4, 3.6, 14.4), band)
        return body + inside + glint + lid
    # A half cylinder lid along x.
    lid_r = d / 2
    steps = 6
    pts = [(lid_r * math.cos(math.pi * s / steps), h + lid_r * 0.62 * math.sin(math.pi * s / steps))
           for s in range(steps + 1)]
    tris = []
    for (y0, z0), (y1, z1) in zip(pts, pts[1:]):
        a0, a1, b0, b1 = (-w / 2, y0, z0), (w / 2, y0, z0), (-w / 2, y1, z1), (w / 2, y1, z1)
        tris += [(a0, a1, b1), (a0, b1, b0)]
    lid = Mesh.of(tris, wood)
    for sign in (-1, 1):
        c = (sign * w / 2, 0, h)
        cap = [(c, (sign * w / 2, p[0], p[1]), (sign * w / 2, q[0], q[1])) for p, q in zip(pts, pts[1:])]
        lid += Mesh.of(cap, dark)
    for x in (-w * 0.33, w * 0.33):
        lid += box((x, 0, h + lid_r * 0.31), (5.4, d * 0.97, lid_r * 0.62 + 0.4), band)
    return body + lid + box((0, d / 2 + 0.6, h - 1.5), (7.0, 2.0, 9.0), gold)


# --- Open ground (art revamp 2026-11-06): the Scrapmoor's turf, mud, reeds, rocks,
# midden and water as grey reliefs the game tints with the region's ground colors, so
# the open world has the same lit relief as the dungeon floors instead of flat fills.
# Every tile's border vertices sit at height 0, so any two variants (and any two
# kinds) meet without a step.

def _smooth(seed, i, j, cells, n):
    """Value noise in [-1, 1] at vertex (i, j) of an n grid, `cells` coarse cells
    across, bilinear between coarse random values (wrapping, so it tiles)."""
    fx = i * cells / n
    fz = j * cells / n
    x0, z0 = int(fx), int(fz)
    tx, tz = fx - x0, fz - z0
    tx = tx * tx * (3 - 2 * tx)
    tz = tz * tz * (3 - 2 * tz)
    def r(a, b):
        return _rand(seed, a % cells, b % cells) * 2 - 1
    top = r(x0, z0) * (1 - tx) + r(x0 + 1, z0) * tx
    bot = r(x0, z0 + 1) * (1 - tx) + r(x0 + 1, z0 + 1) * tx
    return top * (1 - tz) + bot * tz


def _ground(seed, n, height, size=64.0, color=STONE, edge=0.7):
    """A relief over the tile: one rolling swell shared by every tile (wrapping,
    `edge` high) plus the tile's own detail `height(i, j)`, which fades out at the
    border, so any two tiles meet seamlessly and no seam or band shows the grid."""
    def h(i, j):
        shared = _smooth(999, i, j, 2, n) * edge
        fade = min(i, j, n - i, n - j) / 2.0
        return shared + (height(i, j) * min(fade, 1.0) if fade > 0 else 0.0)
    return relief(0, 0, size, size, n, n, h, color, seed)


def turf_tile(seed, tufts=0.05, tall=3.0, size=64.0):
    """Moss and grass: a gently rolling sod with a few faceted tufts poking up
    (`tufts` the share of vertices that are a tuft, `tall` their height)."""
    n = 12
    def height(i, j):
        h = _smooth(seed, i, j, 3, n) * 1.3 + (_rand(seed, i, j, 3) - 0.5) * 0.25
        if _rand(seed, i, j, 7) < tufts:
            h += tall * (0.6 + 0.6 * _rand(seed, i, j, 9))
        return h
    return _ground(seed, n, height, size)


def mud_tile(seed, size=64.0):
    """Mud: soft heaves and hollows, a hoof print pressed in here and there.
    Director pass 2026-11-06: big mud patches showed horizontal stripes like
    corrugated iron (every tile's strong middle swell against its flat border
    made a groove along each row of tiles). The swell is low now and the detail
    is fine and uneven, so tiles blend; MUD_VARIANTS tiles break the repeat."""
    n = 12
    def height(i, j):
        h = _smooth(seed, i, j, 4, n) * 0.9 + (_rand(seed, i, j, 4) - 0.5) * 0.6
        # A hoof print or a puddle hollow here and there.
        if _rand(seed, i, j, 8) < 0.05:
            h -= 1.4
        return h
    return _ground(seed, n, height, size, edge=0.35)


def water_tile(seed, size=64.0):
    """Shallow water: a few long low ripples."""
    n = 8
    return _ground(seed, n, lambda i, j: math.sin(j * 1.3 + _rand(seed, j) * 2.0 + i * 0.3) * 0.7, size, edge=0.5)


def rocks_tile(seed, size=64.0):
    """Stony ground: gravel with a few half-buried stones."""
    m = turf_tile(seed, tufts=0.0, size=size)
    for k in range(3 + _hash(seed, 31) % 3):
        s = _hash(seed, k, 33) % 997
        w = 8.0 + 10.0 * _rand(s, 1)
        d = 6.0 + 8.0 * _rand(s, 2)
        x = 4.0 + (size - w - 8.0) * _rand(s, 3)
        z = 4.0 + (size - d - 8.0) * _rand(s, 4)
        # Low stones (director pass 2026-11-06: tall slabs read as a honeycomb of tiles).
        m += stone_slab(x, z, x + w, z + d, 1.2 + 1.4 * _rand(s, 5), 2.0 + 1.5 * _rand(s, 6), s, grid=2, rough=0.9)
    return m


def midden_tile(seed, size=64.0):
    """The goblins' midden: lumpy heaped muck with bits of junk sticking out."""
    # Low relief (director pass 2026-11-06): a strong heap in every tile made the
    # Great Midden a grid of domes; the junk sticking out carries the look.
    m = _ground(seed, 12, lambda i, j: _smooth(seed, i, j, 4, 12) * 1.1 + (_rand(seed, i, j, 5) - 0.5) * 0.9, size,
        edge=0.35)
    for k in range(2 + _hash(seed, 41) % 3):
        s = _hash(seed, k, 43) % 997
        w = 5.0 + 7.0 * _rand(s, 1)
        d = 3.0 + 4.0 * _rand(s, 2)
        x = 6.0 + (size - w - 12.0) * _rand(s, 3)
        z = 6.0 + (size - d - 12.0) * _rand(s, 4)
        m += stone_slab(x, z, x + w, z + d, 2.0 + 2.0 * _rand(s, 5), 1.0, s, grid=1, rough=0.6)
    return m


# kind -> (builder(seed), variants): the order the game reads (art/terrain/ground_<kind>_<n>.png).
GROUND_TILES = {
    "moss": (lambda s: turf_tile(s), 8),
    "reeds": (lambda s: turf_tile(s, tufts=0.2, tall=5.5), 2),
    "mud": (lambda s: mud_tile(s), 8),
    "water": (lambda s: water_tile(s), 2),
    "rocks": (lambda s: rocks_tile(s), 6),
    "midden": (lambda s: midden_tile(s), 6),
}
