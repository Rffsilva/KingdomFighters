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


def bone_pile():
    """Crossed bones and a skull."""
    m = Mesh()
    for k, (a, off) in enumerate(((0.3, 0.0), (1.4, 2.0), (2.4, -2.0), (0.9, 1.0))):
        dx, dy = math.cos(a) * 7.0, math.sin(a) * 4.0
        m += tube([(-dx, -dy + off, 1.6), (dx, dy + off, 1.6)], [1.5, 1.5], 4, WHITE if k % 2 == 0 else DARK)
        for s in (-1, 1):
            m += sphere((s * dx, s * dy + off, 1.6), 2.2, 5, 2, WHITE)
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
