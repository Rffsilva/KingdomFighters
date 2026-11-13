"""World props as low-poly models (docs/design/art-style.md#the-world): the wood,
cloth and iron of the courtyard's buildings, the doors' portcullis, the torch,
the dungeons' spikes and the set dressing's solid pieces, so they are faceted
and flat shaded like the floors and walls (terrain.py).

Most are grey and white so the game tints them with the ArtStyle's wood, cloth
and iron colors (`TerrainArt.tint`): the wood and cloth textures are reliefs
modeled flat in x and z (y is the relief height), the rest are small 3D models
standing on a footprint center. tools/gen_terrain_art.py renders them to
art/terrain/ as prop_*.png.
"""
import math

from mesh import Mesh, box, cone, column, loft, ring, slab, sphere, tube
from terrain import STONE, _hash, _rand, relief, stone_slab

WHITE = STONE
DARK = "#6a6a70"


def wood_face(seed=1, w=64.0, h=32.0):
    """Four upright planks side by side, each a little proud of the gaps."""
    m = relief(0, 0, w, h, 1, 1, lambda i, j: -1.5, DARK)
    n = 4
    pw = w / n
    for k in range(n):
        s = _hash(seed, k) % 97
        # A plank is a raised slab with a faceted, slightly bowed face.
        m += stone_slab(k * pw + 0.6, 0.6, (k + 1) * pw - 0.6, h - 0.6, 2.0, 1.2, s, WHITE, grid=2, rough=0.5)
    return m


def wood_top(seed=2, w=64.0, h=64.0):
    """Planks running along x, a joint staggered in each row."""
    m = relief(0, 0, w, h, 1, 1, lambda i, j: -1.5, DARK)
    rows = 4
    ph = h / rows
    for r in range(rows):
        cut = w * (0.35 + 0.3 * _rand(seed, r))
        for a, b in ((0.0, cut), (cut, w)):
            s = _hash(seed, r, int(a)) % 97
            m += stone_slab(a + 0.6, r * ph + 0.6, b - 0.6, (r + 1) * ph - 0.6, 2.0, 1.2, s, WHITE, grid=2, rough=0.5)
    return m


def cloth(seed=3, w=32.0, h=64.0):
    """Hanging cloth: vertical folds cut into uneven facets (cloth is never
    crisp, see the art style), a little darker toward the hem."""
    nx, nz = 8, 12

    def heights(i, j):
        fold = 2.6 * math.sin(i * 1.25 + 0.6)
        return fold + (_rand(seed, i, j) - 0.5) * 1.8
    return relief(0, 0, w, h, nx, nz, heights, WHITE, seed)


def portcullis(w=64.0, h=40.0):
    """An iron grille: seven pointed bars and three cross bars, looked at
    straight on (bars are boxes, so each reads as a faceted rod)."""
    m = Mesh()
    bars = 7
    for k in range(bars):
        x = w * (k + 0.5) / bars
        m += box((x, 0, (h + 3.0) / 2), (3.4, 3.4, h - 3.0), WHITE)
        m += cone((x, 0, 3.0), (x, 0, 0.0), 1.9, 4, WHITE)
    for z in (h * 0.2, h * 0.5, h * 0.8):
        m += box((w / 2, 0, z), (w, 2.6, 2.6), DARK)
    return m


def spike():
    """One floor spike: an iron cone on a small collar, height 24."""
    return box((0, 0, 1.0), (7.0, 5.0, 2.0), DARK) + cone((0, 0, 2.0), (0, 0, 26.0), 3.4, 5, WHITE)


def torch():
    """A wall torch: an iron bracket and cup holding a wrapped head, the
    flame is drawn by the painter above it. Fixed colors (iron and wood).
    The flame's base is the origin; the bracket goes down 14."""
    iron, wood, wrap = "#4a4d55", "#8a6440", "#c8a070"
    m = box((0, 0, -7.0), (2.6, 2.6, 14.0), iron)
    m += box((0, 1.0, -12.0), (7.0, 2.0, 2.0), iron)
    cup = column([(-3.0, 2.6, 2.2), (0.0, 3.8, 3.2)], 6, iron)
    m += cup
    m += column([(0.0, 3.0, 2.6), (3.5, 2.4, 2.0)], 6, wrap)
    m += box((0, 0, -1.0), (1.2, 1.2, 4.0), wood)
    return m


def chain(links=5, step=3.6):
    """A hanging chain: links alternate face on and edge on, with a staple."""
    m = Mesh()
    for j in range(links):
        z = -j * step
        if j % 2:
            m += box((0, 0, z), (1.6, 3.4, 3.2), WHITE)
        else:
            m += box((0, 0, z), (3.4, 1.6, 3.2), DARK)
    return m + box((0, 0, 2.6), (6.0, 3.0, 3.0), DARK)


def carving(kind, w=16.0, h=14.0):
    """A carved wall plaque with a raised glyph: 0 a skull, 1 a rune
    triangle, 2 a ringed cross."""
    m = stone_slab(0, 0, w, h, 2.0, 1.2, 5 + kind, WHITE, grid=2, rough=0.3)
    cx, cz = w / 2, h / 2
    if kind == 0:
        m += sphere((cx, 2.4, cz + 1.2), (3.6, 1.4, 3.2), 6, 3, DARK)
        m += box((cx, 2.4, cz - 3.0), (4.4, 1.6, 2.2), DARK)
    elif kind == 1:
        tri = [(cx - 4.5, cz - 4.0), (cx + 4.5, cz - 4.0), (cx, cz + 4.5)]
        m += slab(tri, 1.6, DARK, axis="y", center=(0, 2.6, 0))
    else:
        m += box((cx, 2.4, cz), (1.8, 1.8, 9.0), DARK)
        m += box((cx, 2.4, cz), (9.0, 1.8, 1.8), DARK)
        m += tube([(cx - 4.6, 2.4, cz), (cx, 2.4, cz + 4.6), (cx + 4.6, 2.4, cz), (cx, 2.4, cz - 4.6),
                   (cx - 4.6, 2.4, cz)], [1.0] * 5, 4, DARK)
    return m


def headstone():
    """A grave marker: an upright stone with a pointed top on a low plinth
    (the painter draws the mound around it)."""
    outline = [(-4.5, 0.0), (4.5, 0.0), (4.5, 8.4), (0.0, 12.0), (-4.5, 8.4)]
    return box((0, 0, 0.8), (11.0, 6.0, 1.6), DARK) + slab(outline, 3.4, WHITE, axis="y", inset=0.2, center=(0, 0, 1.0))


def coffin():
    """A six sided coffin lid with a bevel and two raised bands."""
    outline = [(-30.0, 0.0), (-21.0, -9.0), (21.0, -9.0), (30.0, 0.0), (21.0, 9.0), (-21.0, 9.0)]
    m = slab(outline, 7.0, WHITE, axis="z", inset=0.12, center=(0, 0, 3.5))
    m += box((0, 0, 7.4), (36.0, 1.6, 1.2), DARK)
    m += box((-8.0, 0, 7.4), (1.6, 8.0, 1.2), DARK)
    return m


def bone_pile(skull=True):
    """Crossed bones and a skull (`skull` false: only the bones)."""
    m = Mesh()
    for k, (a, off) in enumerate(((0.3, 0.0), (1.4, 2.0), (2.4, -2.0), (0.9, 1.0))):
        dx, dy = math.cos(a) * 7.0, math.sin(a) * 4.0
        m += tube([(-dx, -dy + off, 1.6), (dx, dy + off, 1.6)], [1.5, 1.5], 4, WHITE if k % 2 == 0 else DARK)
        for s in (-1, 1):
            m += sphere((s * dx, s * dy + off, 1.6), 2.2, 5, 2, WHITE)
    if skull:
        m += sphere((1.0, 0.0, 6.0), (4.2, 3.6, 3.6), 6, 3, WHITE)
    return m


def rubble():
    """Three broken stones."""
    m = Mesh()
    for k, (x, y, r) in enumerate(((-7.0, 0.0, 4.4), (3.0, 2.0, 3.4), (8.0, -2.0, 2.6))):
        m += sphere((x, y, r * 0.5), (r * 1.3, r * 0.9, r * 0.8), 5, 3, WHITE if k % 2 == 0 else DARK, phase=k * 0.3)
    return m


def mushrooms():
    """Two toadstools, a short stem and a faceted cap each."""
    m = Mesh()
    for x, y, r, h in ((-4.0, 0.0, 6.0, 7.0), (6.0, 2.0, 4.4, 5.0)):
        m += column([(0.0, 1.6, 1.6, x, y), (h, 1.2, 1.2, x, y)], 5, DARK)
        m += column([(h - 1.0, r, r * 0.8, x, y), (h + 1.0, r * 0.85, r * 0.7, x, y), (h + 3.4, r * 0.4, r * 0.3, x, y),
                     (h + 4.0, 0, 0, x, y)], 6, WHITE)
    return m


def candle():
    """A pillar candle: the painter draws its flame."""
    return column([(0.0, 2.6, 2.2), (9.0, 2.2, 1.9)], 6, WHITE) + box((0, 0, 0.3), (7.0, 6.0, 0.6), DARK)


# --- The last flat shapes (2026-10-31): ground marks, the dressing's webs and
# vines, the courtyard's stone ring, arches, vault door, rack and stand ---

IRON = "#5c606c"
STEEL = "#aeb4c0"
GOLD = "#e0b84c"
WOOD = "#8a6440"


def _rough_ring(cx, cy, z, rx, ry, n, seed, jit=0.25, phase=0.0):
    """A ring of n points whose radii are each pulled in by up to `jit`."""
    pts = []
    for k in range(n):
        a = math.pi / 2 + 2 * math.pi * (k + phase) / n
        r = 1.0 - jit * _rand(seed, k)
        pts.append((cx + rx * r * math.cos(a), cy + ry * r * math.sin(a), z))
    return pts


def _dome(rx, ry, rz, seed, color, n=8, rows=2, cx=0.0, cy=0.0, z=0.0, jit=0.25):
    """A rough, flat mound: `rows` rough rings up to a peak, flat underneath.
    Footprint radii are rx and ry in model units (the view squashes y)."""
    rings = [_rough_ring(cx, cy, z, rx, ry, n, seed, jit)]
    for i in range(1, rows + 1):
        t = i / (rows + 1.0)
        s = math.sqrt(max(0.0, 1.0 - t * t))
        rings.append(_rough_ring(cx, cy, z + rz * t, rx * s, ry * s, n, seed + i * 7, jit * 0.6, 0.5 * (i % 2)))
    rings.append([(cx, cy, z + rz)])
    return loft(rings, color, cap_bottom=False)


def earth_tile(seed, size=64.0):
    """Packed earth seen from above: a grid of chunky clods with uneven tops
    (the pen's floor and the dueling ground's sand, tinted)."""
    n = 8
    return relief(0, 0, size, size, n, n, lambda i, j: (_rand(seed, i, j) - 0.5) * 3.4, WHITE, seed)


def scuff(kind=0):
    """A scuff in the earth: a low rough clod, footprint 9 by 14 model pixels."""
    if kind == 0:
        return _dome(9.0, 14.0, 2.8, 11, WHITE, n=7, rows=2)
    return _dome(7.0, 12.0, 2.2, 23, WHITE, n=6, rows=1) + _dome(4.0, 6.0, 2.0, 31, DARK, n=5, rows=1, cx=6.0, cy=4.0)


def puddle():
    """A shallow puddle: a rough pool with a faceted, rippled surface."""
    return _dome(12.0, 19.0, 1.6, 41, WHITE, n=9, rows=3, jit=0.3)


def blood():
    """A splat and three drops."""
    m = _dome(10.0, 16.0, 1.3, 51, WHITE, n=8, rows=2, jit=0.35)
    for x, y, r in ((13.0, 5.0, 2.4), (-12.0, -6.0, 2.0), (6.0, -16.0, 1.8)):
        m += _dome(r, r * 1.5, 1.0, int(x * 3 + y), DARK, n=5, rows=1, cx=x, cy=y)
    return m


def crack(length=34.0):
    """A crack in the floor: a zigzag groove with a branch."""
    pts = [(-length / 2 + length * k / 6, (-1) ** k * 2.6 + (_rand(61, k) - 0.5) * 3.0, 0.8) for k in range(7)]
    m = tube(pts, [1.1] * 7, 4, DARK, squash=0.6)
    branch = [pts[3], (pts[3][0] + 5.0, pts[3][1] + 7.0, 0.8), (pts[3][0] + 9.0, pts[3][1] + 15.0, 0.8)]
    return m + tube(branch, [0.9, 0.8, 0.5], 4, WHITE, squash=0.6)


def moss():
    """Three tufts of moss."""
    m = Mesh()
    for k, (x, y, rx, ry) in enumerate(((-9.0, 2.0, 8.0, 12.0), (7.0, -4.0, 7.0, 10.0), (4.0, 11.0, 5.0, 7.0))):
        m += _dome(rx, ry, 2.8, 71 + k, WHITE if k % 2 == 0 else DARK, n=7, rows=2, cx=x, cy=y, jit=0.3)
    return m


def weeds():
    """Five blades of grass and weed, leaning apart."""
    m = Mesh()
    for k in range(5):
        x, y = (k - 2) * 4.0, (_rand(81, k) - 0.5) * 8.0
        lean = (k - 2) * 1.8
        m += tube([(x, y, 0.0), (x + lean * 0.5, y, 4.5), (x + lean, y, 9.0 + (k % 2) * 3.0)], [1.3, 1.0, 0.0], 3,
                  WHITE if k % 2 == 0 else DARK)
    return m


def flowers():
    """Three small flowers: a stem and a faceted head each."""
    m = Mesh()
    for x, y, h in ((-7.0, 2.0, 7.0), (2.0, -3.0, 9.0), (9.0, 4.0, 6.0)):
        m += tube([(x, y, 0.0), (x + 0.5, y, h)], [0.8, 0.8], 3, DARK)
        m += sphere((x + 0.5, y, h + 1.0), (2.6, 2.6, 1.8), 5, 3, WHITE)
    return m


def mist():
    """A low drift of mist: a wide rough mound (drawn see through)."""
    return _dome(32.0, 51.0, 3.0, 91, WHITE, n=10, rows=2, jit=0.35)


def lantern():
    """A hanging iron lantern: a cap, four posts, a base and a ring. The glass
    is drawn by the painter behind it (it flickers). Fixed colors; the origin
    is the middle of the glass."""
    m = box((0, 0, -7.0), (11.0, 11.0, 2.0), IRON)
    m += cone((0, 0, 6.0), (0, 0, 11.0), 7.5, 4, IRON, phase=0.5)
    m += box((0, 0, 6.2), (12.0, 12.0, 1.4), IRON)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m += box((sx * 5.2, sy * 5.2, 0.0), (1.4, 1.4, 12.0), IRON)
    m += tube([(-2.2, 0, 11.0), (0, 0, 15.0), (2.2, 0, 11.0)], [0.8, 0.8, 0.8], 4, IRON)
    return m


def vines(kind=0):
    """Vines hanging from the top of a wall: four strands with leaves. The
    origin is the top left; z goes down (negative)."""
    m = Mesh()
    for k in range(4):
        x = 5.0 + k * 11.0 + (k % 2) * 2.0
        length = 10.0 + _rand(101 + kind, k) * 12.0
        m += tube([(x, 0.8, 0.0), (x + 1.2, 0.8, -length * 0.5), (x - 0.6, 0.8, -length)], [0.9, 0.9, 0.7], 3, DARK)
        for j in range(3):
            z = -length * (0.25 + 0.3 * j)
            side = 1 if (j + k) % 2 else -1
            m += sphere((x + side * 2.4, 1.2, z), (2.4, 0.9, 1.6), 5, 2, WHITE)
    return m


def cobweb():
    """A cobweb in a wall corner: spokes and two arcs of thread. The corner
    is the origin; the web hangs down and to the right."""
    m = Mesh()
    spokes = [(20.0, 0.0), (15.0, -12.0), (6.0, -19.0)]
    for dx, dz in spokes:
        m += tube([(0, 0.6, 0.0), (dx, 0.6, dz)], [0.45, 0.45], 3, WHITE)
    for t in (0.5, 0.8):
        pts = [(dx * t, 0.6, dz * t) for dx, dz in spokes]
        m += tube(pts, [0.35] * 3, 3, WHITE)
    return m


def wall_crack():
    """A crack down a wall face, 22 tall, from the top (origin) to the foot."""
    pts = [(0.0, 0.8, 0.0), (-3.0, 0.8, -6.0), (2.0, 0.8, -11.0), (-2.0, 0.8, -17.0), (0.0, 0.8, -22.0)]
    return tube(pts, [1.3] * 5, 4, DARK, squash=0.6) + tube([p for p in pts], [0.7] * 5, 4, WHITE, squash=0.6)


def slate(seed=7, w=96.0, h=24.0):
    """Slate shingles: rows of overlapping slates, each row shifted half a slate."""
    m = relief(0, 0, w, h, 1, 1, lambda i, j: -1.5, DARK)
    rows, per = 3, 6
    rh, sw = h / rows, w / per
    for r in range(rows):
        for k in range(-1, per + 1):
            x0 = k * sw + (sw / 2 if r % 2 else 0.0)
            x1 = x0 + sw
            if x1 <= 0 or x0 >= w:
                continue
            x0, x1 = max(0.0, x0), min(w, x1)
            m += stone_slab(x0 + 0.5, r * rh + 0.4, x1 - 0.5, (r + 1) * rh + 1.2, 1.6, 0.9, _hash(seed, r, k) % 97,
                            WHITE, grid=2, rough=0.4)
    return m


def grille(w=48.0, h=38.0):
    """A teller's grille: round bars and two cross rails, seen straight on."""
    m = Mesh()
    bars = 6
    for k in range(bars):
        x = w * (k + 0.5) / bars
        m += box((x, 0, h / 2), (2.8, 2.8, h), WHITE)
    for z in (h * 0.38, h * 0.92):
        m += box((w / 2, 0.6, z), (w, 2.4, 2.8), DARK)
    return m


def _wedge(cx, cz, r0, r1, a0, a1, y, thick, color, inset=0.18):
    """A block of an arch: the part of a ring between radii r0, r1 and angles
    a0, a1 (degrees, 0 to the right, 90 up), as a slab facing the camera."""
    pts = [(cx + r0 * math.cos(math.radians(a0)), cz + r0 * math.sin(math.radians(a0))),
           (cx + r1 * math.cos(math.radians(a0)), cz + r1 * math.sin(math.radians(a0))),
           (cx + r1 * math.cos(math.radians(a1)), cz + r1 * math.sin(math.radians(a1))),
           (cx + r0 * math.cos(math.radians(a1)), cz + r0 * math.sin(math.radians(a1)))]
    return slab(pts, thick, color, axis="y", inset=inset, center=(0, y, 0))


def gate_arch(half=60.0, spring=24.0, thick=22.0, courses=4):
    """A gate's stone frame seen straight on: the origin is the foot of the
    opening's middle. Two pillars of cut blocks, and an arch of wedges over
    them (every other one a shade lighter), grey so each door tints it."""
    m = Mesh()
    ch = spring / courses
    for side in (-1, 1):
        for c in range(courses):
            x0, x1 = half, half + thick
            if side < 0:
                x0, x1 = -x1, -x0
            m += stone_slab(x0 + 0.4, c * ch + 0.4, x1 - 0.4, (c + 1) * ch - 0.4, 2.0, 0.9, _hash(c, side) % 97, WHITE,
                            grid=2, rough=0.5)
    n = 9
    for k in range(n):
        a0, a1 = 180.0 * k / n, 180.0 * (k + 1) / n
        w = _wedge(0.0, spring, half, half + thick, a0, a1, 1.0, 3.6, WHITE if k % 2 == 0 else "#d8d8dc")
        m += w
    return m


def exit_pillar(w=34.0, h=176.0):
    """One pillar of the dungeon's exit gate, straight on: a broad base, a
    shaft of cut blocks (every other course a shade lighter) and a capital.
    The origin is the foot's middle; grey so each dungeon tints it."""
    m = Mesh()
    base, cap = 16.0, 22.0
    m += stone_slab(-w / 2, 0.4, w / 2, base - 0.4, 3.0, 1.2, 11, DARK, grid=2, rough=0.5)
    courses = 6
    ch = (h - base - cap) / courses
    for c in range(courses):
        color = WHITE if c % 2 == 0 else "#d8d8dc"
        m += stone_slab(-w / 2 + 3.0, base + c * ch + 0.4, w / 2 - 3.0, base + (c + 1) * ch - 0.4, 2.2, 0.9,
                        _hash(c, 5) % 97, color, grid=2, rough=0.5)
    m += stone_slab(-w / 2 - 1.0, h - cap + 0.4, w / 2 + 1.0, h - 0.4, 3.0, 1.2, 23, WHITE, grid=2, rough=0.5)
    return m


def exit_lintel(w=96.0, h=44.0):
    """The exit gate's lintel, straight on, stretched by the game to span the
    pillars: two courses of cut blocks, the upper one shifted, and a keystone
    in the middle that stands proud. The origin is the foot's middle."""
    m = Mesh()
    ch = (h - 4.0) / 2
    for row in range(2):
        n = 5
        shift = 0.0 if row == 0 else w / n / 2
        for k in range(n):
            x0 = -w / 2 + k * w / n + shift
            x1 = x0 + w / n
            if x1 > w / 2 + 0.1:
                x1 = w / 2
            if x0 >= x1 - 1.0:
                continue
            color = WHITE if (k + row) % 2 == 0 else "#d8d8dc"
            m += stone_slab(max(x0, -w / 2) + 0.4, row * ch + 0.4, x1 - 0.4, (row + 1) * ch - 0.4, 2.0, 0.9,
                            _hash(k, row + 3) % 97, color, grid=2, rough=0.5)
    m += stone_slab(-11.0, 2.0, 11.0, h - 2.0, 4.5, 1.4, 31, "#ececf0", grid=2, rough=0.4)
    return m


def vault_door(r=25.0):
    """The bank's round vault door seen straight on: an iron rim, a face,
    a gold ring, three spokes and a gold hub. Fixed colors."""
    def disc(rad, y0, y1, color, n=20):
        a = [(rad * math.cos(2 * math.pi * k / n), y0, rad * math.sin(2 * math.pi * k / n)) for k in range(n)]
        b = [(p[0], y1, p[2]) for p in a]
        return loft([a, b], color)
    m = disc(r, 0.0, 1.5, "#2a2a30") + disc(r - 3.0, 1.0, 3.0, IRON)
    ring_pts = [(14.5 * math.cos(2 * math.pi * k / 18), 3.2, 14.5 * math.sin(2 * math.pi * k / 18)) for k in range(19)]
    m += tube(ring_pts, [1.5] * 19, 4, GOLD)
    for k in range(3):
        a = math.radians(k * 120 - 90)
        m += tube([(0, 3.2, 0), (13.0 * math.cos(a), 3.2, 13.0 * math.sin(a))], [2.0, 2.0], 4, "#3c3f48")
    return m + disc(6.0, 3.0, 5.0, GOLD, 10)


def well_ring(rx=55.0, ry=56.0, height=26.0):
    """The well's stone ring: two courses of rough blocks, a rim and a
    hollow for the water. The origin is the middle of the base; grey."""
    n = 14
    mid = height * 0.5

    def wring(z, k, scale=1.0):
        return _rough_ring(0.0, 0.0, z, rx * scale, ry * scale, n, k, 0.05)

    def inner(z, scale=0.72):
        return [(p[0] * scale / 1.0, p[1] * scale, z) for p in ring(0.0, 0.0, z, rx, ry, n)]

    m = loft([wring(0.0, 1), wring(mid, 2), wring(mid + 0.01, 3, 0.985), wring(height, 4, 0.985)], WHITE,
             cap_bottom=False, cap_top=False)
    top_out, top_in = wring(height, 4, 0.985), inner(height)
    tris = []
    for k in range(n):
        a0, a1 = top_out[k], top_out[(k + 1) % n]
        b0, b1 = top_in[k], top_in[(k + 1) % n]
        tris += [(a0, a1, b1), (a0, b1, b0)]
    m += Mesh.of(tris, "#e8e8ec")
    m += loft([inner(height), inner(height - 6.0)], DARK, cap_bottom=False, cap_top=False)
    return m


def weapon_rack(width=56.0):
    """A wall weapon rack seen from the front: two posts, two rails, three
    swords and a spear. Fixed colors. The origin is the foot, middle."""
    m = Mesh()
    for x in (-width / 2, width / 2):
        m += box((x, 0, 30.0), (4.0, 4.0, 60.0), WOOD)
    for z in (6.0, 24.0):
        m += box((0, 0.5, z), (width + 4.0, 4.0, 4.0), "#a07a50")
    for k in range(3):
        x = -width / 2 + 9.0 + k * 14.0
        m += box((x, 1.5, 33.0), (3.2, 1.6, 44.0), STEEL, top_scale=(0.4, 1.0))
        m += box((x, 2.0, 14.0), (13.0, 2.4, 3.0), IRON)
        m += box((x, 2.0, 7.0), (3.4, 3.0, 10.0), WOOD)
    sx = width / 2 - 7.0
    m += box((sx, 1.5, 28.0), (3.0, 3.0, 62.0), WOOD)
    m += cone((sx, 1.5, 59.0), (sx, 1.5, 68.0), 3.4, 4, STEEL)
    return m


def armor_stand():
    """An armor stand: a post and arm with a breastplate and a helm on it.
    Fixed colors. The origin is the foot of the post."""
    m = box((0, 0, 24.0), (5.0, 5.0, 48.0), WOOD) + box((0, 0, 3.0), (30.0, 10.0, 6.0), "#6a4e30")
    m += box((0, 0, 44.0), (34.0, 4.0, 4.0), WOOD)
    m += column([(18.0, 11.0, 6.0), (30.0, 15.0, 7.0), (46.0, 16.0, 7.0)], 8, "#c9cfda")
    m += box((0, 6.8, 31.0), (2.0, 1.0, 26.0), IRON)
    m += column([(46.0, 8.0, 8.0), (52.0, 9.5, 9.5), (60.0, 8.5, 8.5), (65.0, 3.5, 3.5)], 8, "#d8dde6")
    m += box((0, 8.4, 56.0), (13.0, 1.2, 2.2), "#222228")
    return m


def round_shield(r=13.0):
    """A round shield seen straight on: a wooden face, an iron rim, a gold
    boss. Fixed colors."""
    def disc(rad, y0, y1, color, n=16):
        a = [(rad * math.cos(2 * math.pi * k / n), y0, rad * math.sin(2 * math.pi * k / n)) for k in range(n)]
        return loft([a, [(p[0], y1, p[2]) for p in a]], color)
    return disc(r, 0.0, 2.0, IRON) + disc(r - 2.4, 1.6, 3.0, WOOD) + disc(3.6, 3.0, 5.6, GOLD, 10)


def crossed_swords(w=28.0, h=14.0):
    """Two swords crossed on a plaque, seen straight on (bone colored blades)."""
    m = Mesh()
    for side in (-1, 1):
        a, b = (-w / 2 + 3.0, 1.0), (w / 2 - 3.0, h - 1.0)
        if side < 0:
            a, b = (w / 2 - 3.0, 1.0), (-w / 2 + 3.0, h - 1.0)
        m += tube([(a[0], 0.8, a[1]), (b[0], 0.8, b[1])], [1.3, 1.0], 4, "#ece4d0")
        guard = (a[0] + (b[0] - a[0]) * 0.22, 1.0, a[1] + (b[1] - a[1]) * 0.22)
        m += box(guard, (5.0, 1.6, 1.6), IRON)
    return m


# --- The Scrapmoor's landmark props (art director pass 2026-11-06: the pond was an
# outlined polygon, the Crypt's mouth a grey box, the gate a lone wooden frame) ---

def boulder(seed=3, r=14.0):
    """A big faceted rock, wider than tall, half sunk in the ground: the pond's rim,
    the cave mouth's sides and the midden's edge. Grey, tinted by the painter."""
    m = sphere((0.0, 0.0, r * 0.35), (r * 1.25, r * 0.95, r * 0.8), 6, 3, WHITE, phase=_rand(seed, 1))
    m += sphere((r * 0.7, r * 0.3, r * 0.15), (r * 0.55, r * 0.45, r * 0.4), 5, 2, DARK, phase=_rand(seed, 2))
    return m


def stake_post(h=56.0):
    """A rough timber post with a sharpened top and two rope lashings: a gate's
    post. The origin is its foot."""
    m = column([(0.0, 4.2, 4.2), (h - 8.0, 3.6, 3.6)], 6, WHITE)
    m += cone((0.0, 0.0, h - 8.0), (0.0, 0.0, h), 3.6, 6, WHITE)
    for z in (h * 0.35, h * 0.7):
        m += column([(z - 1.2, 4.6, 4.6), (z + 1.2, 4.6, 4.6)], 7, DARK)
    return m


def junk_heap(seed=5):
    """A heap of midden junk: a low mound of muck with a broken plank, a bone and a
    cart wheel's rim poking out."""
    m = _dome(26.0, 18.0, 15.0, seed, WHITE, n=9, rows=3, jit=0.3)
    m += tube([(-12.0, -2.0, 8.0), (-6.0, 2.0, 26.0)], [1.8, 1.4], 4, DARK)
    m += tube([(8.0, -6.0, 6.0), (16.0, -2.0, 10.0)], [1.4, 1.4], 4, WHITE)
    for s in (-1, 1):
        m += sphere((12.0 + s * 4.0, -4.0 + s * 2.0, 8.0 + s * 2.0), 2.0, 5, 2, WHITE)
    rim = []
    for k in range(9):
        a = 2 * math.pi * k / 8
        rim.append((4.0 + 8.0 * math.cos(a), 4.0, 14.0 + 8.0 * math.sin(a)))
    m += tube(rim, [1.3] * len(rim), 4, DARK)
    return m


def cave_mouth():
    """The Crypt's mouth in the Scrapmoor: a hump of faceted rock with a dark arch in
    its face, seen from the front. The origin is the foot of the opening's middle."""
    m = Mesh()
    for k, (x, y, z, rx, rz) in enumerate(((-34.0, 6.0, 14.0, 22.0, 22.0), (34.0, 6.0, 14.0, 22.0, 22.0),
                                           (-20.0, 8.0, 38.0, 20.0, 16.0), (20.0, 8.0, 38.0, 20.0, 16.0),
                                           (0.0, 10.0, 52.0, 26.0, 14.0), (-50.0, 2.0, 6.0, 14.0, 10.0),
                                           (52.0, 2.0, 6.0, 14.0, 10.0))):
        m += sphere((x, y, z), (rx, 14.0, rz), 6, 3, WHITE if k % 2 == 0 else "#d0d0d4", phase=k * 0.37)
    return m


# --- The orcs' siege and drum models (Gor'Thak's catapults, Urzha's war drums), fixed colors ---

HIDE = "#b9936a"
HIDE_DARK = "#8c6a48"
ROPE = "#c9b48a"
BONE = "#ece4d0"
RUST = "#8a4a2c"
STONE_GREY = "#8d8f98"


def _disc_y(cx, cy, cz, rad, thick, color, n=10):
    """A disc whose axis runs along y (a wheel, seen from the side)."""
    a = [(cx + rad * math.cos(2 * math.pi * k / n), cy, cz + rad * math.sin(2 * math.pi * k / n)) for k in range(n)]
    return loft([a, [(p[0], p[1] + thick, p[2]) for p in a]], color)


def orc_catapult(wind=0.0):
    """A siege arm on a timber frame: two rails on four spoked wheels, an A frame
    holding the arm's pivot, the arm with a bucket and a stone. `wind` 0 to 1 swings
    the arm from upright (loaded and cocked) to thrown forward. The origin is the
    middle of the base on the ground."""
    m = Mesh()
    wood, dark = WOOD, "#6a4e30"
    for y in (-11.0, 11.0):
        m += box((0, y, 15.0), (84.0, 6.0, 6.0), wood)
        m += box((0, y, 10.0), (60.0, 5.0, 3.0), dark)
    for x in (-30.0, 30.0):
        m += box((x, 0, 15.0), (6.0, 30.0, 6.0), dark)
        m += tube([(x, -16.0, 11.0), (x, 16.0, 11.0)], [1.6, 1.6], 4, IRON)
        for y in (-16.0, 16.0):
            m += _disc_y(x, y - 1.5, 11.0, 11.0, 3.0, dark)
            m += _disc_y(x, y - 2.0, 11.0, 3.4, 4.0, IRON, 6)
    # The A frame.
    pivot = (-4.0, 0.0, 44.0)
    for y in (-10.0, 10.0):
        m += tube([(-26.0, y, 17.0), (pivot[0], y, pivot[2]), (22.0, y, 17.0)], [3.0, 2.6, 3.0], 5, wood)
    m += tube([(pivot[0], -14.0, pivot[2]), (pivot[0], 14.0, pivot[2])], [2.2, 2.2], 5, IRON)
    # The arm: from nearly upright to forward and low.
    a = math.radians(104.0 - 84.0 * wind)
    ln = 52.0
    tip = (pivot[0] + ln * math.cos(a), 0.0, pivot[2] + ln * math.sin(a))
    tail = (pivot[0] - 16.0 * math.cos(a), 0.0, pivot[2] - 16.0 * math.sin(a))
    m += tube([tail, pivot, tip], [3.6, 3.8, 3.0], 5, wood)
    m += box((tail[0], 0.0, tail[2] - 4.0), (14.0, 12.0, 12.0), STONE_GREY)
    m += box((tip[0], 0.0, tip[2] + 1.0), (12.0, 12.0, 4.0), dark)
    m += sphere((tip[0], 0.0, tip[2] + 7.0), 6.0, 6, 3, STONE_GREY)
    m += tube([(tail[0], 0.0, tail[2]), (-30.0, 0.0, 22.0)], [0.9, 0.9], 4, ROPE)
    return m


def war_drum(broken=False):
    """Urzha's war drum: a barrel of staves under a stretched hide, bone studs and iron
    bands, on three timber legs; broken, it lies on its side with the hide torn and a
    stick snapped beside it. The origin is the foot, in the middle."""
    m = Mesh()
    wood, dark = WOOD, "#6a4e30"
    if not broken:
        for k in range(3):
            a = 2 * math.pi * k / 3 + 0.5
            m += tube([(24.0 * math.cos(a), 24.0 * math.sin(a) * 0.5, 1.0), (14.0 * math.cos(a), 14.0 * math.sin(a) * 0.5, 14.0)],
                      [2.6, 2.2], 4, dark)
        m += column([(12.0, 22.0, 22.0), (22.0, 27.0, 27.0), (32.0, 22.0, 22.0)], 10, wood)
        for z, r in ((15.0, 24.5), (29.0, 24.5)):
            m += column([(z - 1.2, r, r), (z + 1.2, r, r)], 10, IRON)
        m += column([(32.0, 22.6, 22.6), (33.6, 22.6, 22.6)], 10, HIDE)
        for k in range(10):
            a = 2 * math.pi * k / 10
            m += box((22.0 * math.cos(a), 22.0 * math.sin(a) * 0.9, 34.0), (3.0, 3.0, 3.0), BONE)
        # Two sticks resting on the head.
        m += tube([(-10.0, 4.0, 36.0), (-26.0, 12.0, 44.0)], [1.4, 1.8], 4, BONE)
        m += tube([(6.0, -2.0, 36.0), (20.0, -10.0, 46.0)], [1.4, 1.8], 4, BONE)
    else:
        # Stove in: one leg gone so it leans, the head torn through to a dark hollow, a scrap of hide and the sticks on the ground.
        m += tube([(24.0, 12.0, 1.0), (14.0, 7.0, 12.0)], [2.6, 2.2], 4, dark)
        m += tube([(-22.0, 10.0, 1.0), (-14.0, 6.0, 10.0)], [2.6, 2.2], 4, dark)
        m += column([(6.0, 22.0, 22.0), (16.0, 27.0, 27.0), (24.0, 23.0, 23.0)], 10, wood)
        m += column([(9.0, 24.5, 24.5), (11.0, 24.5, 24.5)], 10, IRON)
        m += column([(24.0, 22.0, 22.0), (20.0, 19.0, 19.0)], 10, "#2a2420")
        m += box((-16.0, 18.0, 25.0), (14.0, 3.0, 6.0), HIDE_DARK, top_scale=(0.6, 1.0))
        m += box((14.0, -20.0, 3.0), (18.0, 12.0, 3.0), HIDE)
        m += tube([(10.0, 24.0, 3.0), (32.0, 30.0, 5.0)], [1.8, 1.4], 4, BONE)
        m += tube([(-30.0, 24.0, 3.0), (-12.0, 30.0, 5.0)], [1.4, 1.2], 4, BONE)
    return m


# --- The camps' props (the Open World, 2026-11-13): own colors, drawn untinted by WorldPainter ---

def camp_anvil():
    """A smith's anvil on a stump: a dark iron body with a horn, a waist and a heel. The origin is the foot."""
    m = column([(0.0, 11.0, 9.0), (3.0, 10.0, 8.5), (14.0, 9.0, 8.0), (15.0, 9.5, 8.5)], 8, "#6a4e30")
    m += box((0, 0, 17.0), (16.0, 10.0, 4.0), "#4a4e58")
    m += box((0, 0, 20.0), (12.0, 7.0, 5.0), IRON, top_scale=(1.6, 1.2))
    m += box((0, 0, 25.0), (30.0, 12.0, 6.0), "#6a6e7a", top_scale=(0.94, 0.9))
    m += cone((14.0, 0, 25.0), (30.0, 0, 24.0), 5.0, 6, "#6a6e7a")
    m += box((-16.0, 0, 24.0), (6.0, 9.0, 4.0), IRON)
    return m


def camp_cauldron():
    """An iron cauldron on three short legs, a thick rim and handles. The brew and fire are the painter's. Origin: the foot."""
    m = Mesh()
    for k in range(3):
        a = 2 * math.pi * k / 3 + 0.6
        m += tube([(14.0 * math.cos(a), 12.0 * math.sin(a) * 0.9, 9.0), (18.0 * math.cos(a), 15.0 * math.sin(a) * 0.9, 0.5)],
                  [2.6, 2.0], 4, "#3a3c44")
    m += column([(6.0, 10.0, 8.0), (13.0, 18.0, 15.0), (21.0, 22.0, 18.0), (28.0, 21.0, 17.5)], 10, "#4c505c")
    m += column([(27.0, 21.5, 18.0), (30.5, 22.5, 18.8)], 10, "#6a6e7a")
    for s in (-1, 1):
        m += tube([(s * 21.0, 0, 26.0), (s * 27.0, 0, 22.0), (s * 24.0, 0, 18.0)], [1.6, 1.6, 1.6], 4, IRON)
    return m


def camp_barrel():
    """A hooped cask (the dice den's table). Origin: the foot."""
    m = column([(0.0, 12.0, 10.0), (9.0, 15.5, 13.0), (18.0, 16.5, 14.0), (27.0, 15.5, 13.0), (36.0, 12.0, 10.0)], 10, WOOD)
    for z, r, ry in ((5.0, 13.8, 11.4), (31.0, 13.8, 11.4)):
        m += column([(z - 1.4, r, ry), (z + 1.4, r, ry)], 10, "#3a3c44")
    m += column([(36.0, 11.5, 9.5), (36.6, 11.5, 9.5)], 10, "#a97c50")
    return m


def camp_bomb_crate():
    """A crate of planks with iron corners and a lid ajar. The bombs on top are the painter's. Origin: the foot."""
    m = box((0, 0, 9.0), (46.0, 30.0, 18.0), WOOD)
    for x in (-15.0, 0.0, 15.0):
        m += box((x, 0, 9.0), (2.4, 30.4, 18.4), "#6a4e30")
    for sx in (-1, 1):
        m += box((sx * 22.0, 0, 9.0), (3.0, 31.0, 18.8), "#3a3c44")
    m += box((0, 0, 19.0), (46.0, 30.0, 2.0), "#a97c50")
    m += box((-6.0, -2.0, 22.0), (30.0, 22.0, 2.0), "#6a4e30")
    return m
