"""Low-poly familiars: the spirit animals the Wizard's unique (and its
hybrids') Skills call (docs/design/class-identity.md). Each is a light,
pale model the game tints with the Skill's glow, with white glowing eyes.

Models face +y (the "S" facing), centered on their body: the game draws the
sprite where the familiar flies (at shoulder height) or walks. Each look has
FRAMES poses (a wing beat, a stride, a coil) that the game loops.
"""
import math

from mesh import Mesh, box, cone, column, sphere, slab, tube  # noqa: F401

FRAMES = 4

# The pale spirit palette: the game multiplies it by the Skill's glow color.
BODY = "#eef2f6"
SHADE = "#c3ccd8"
DARK = "#8a95a6"
EYE = "#ffffff"
FLAME = "#fff4c8"


def _phase(frame):
    """-1..1 around the loop: 0 at frame 0, 1 at frame 1, 0 at 2, -1 at 3."""
    return math.sin(2 * math.pi * frame / FRAMES)


def _eyes(x, y, z, r=1.8, n=5):
    return sphere((x, y, z), r, n, 3, EYE, glow=True) + sphere((-x, y, z), r, n, 3, EYE, glow=True)


def _wing(shape, root, flap, color=BODY):
    """A pair of wings: `shape` is the right wing's outline (u outward, v up)
    hinged at `root` (x, y, z); `flap` turns them up (degrees)."""
    rx, ry, rz = root
    right = slab(shape, 1.6, color, axis="z", inset=0.3).move(rx, ry, rz).rot("y", -flap, about=root)
    left = right.scale(-1, 1, 1)
    return right + left


def owl(frame):
    flap = 38 * _phase(frame)
    m = sphere((0, 0, 0), (8, 10, 8), 8, 5, BODY)
    m += sphere((0, 8, 4), (8, 7, 7), 8, 5, BODY)
    # The facial disc and its glowing eyes, the hooked beak.
    m += sphere((0, 13, 4.5), (6.5, 2.2, 5.5), 8, 3, SHADE)
    m += _eyes(2.8, 14.6, 5.5, 1.9)
    m += cone((0, 14.5, 3), (0, 17, 0.5), 1.4, 4, DARK)
    for s in (1, -1):
        m += cone((s * 4.5, 8, 9.5), (s * 6.5, 7, 15), 2, 4, SHADE)
    m += _wing([(0, 2), (9, 6), (19, 3), (23, -3), (14, -5), (3, -4)], (6, 0, 2), flap)
    m += slab([(-4, 0), (4, 0), (6, -9), (0, -12), (-6, -9)], 1.4, SHADE, axis="z").move(0, -8, -1)
    return m


def raven(frame):
    flap = 42 * _phase(frame)
    m = tube([(0, -9, 0), (0, 0, 0.5), (0, 7, 1.5)], [3.5, 6, 4.5], 7, DARK)
    m += sphere((0, 9, 3), (4.5, 5, 4.5), 7, 4, DARK)
    m += cone((0, 12.5, 3), (0, 19, 1.5), 1.8, 4, SHADE)
    m += _eyes(2.4, 11.5, 4.5, 1.4)
    m += _wing([(0, 2), (10, 4), (22, 2), (28, -2), (17, -4), (4, -3)], (4, 1, 1.5), flap, DARK)
    m += slab([(-3, 0), (3, 0), (7, -11), (0, -9), (-7, -11)], 1.2, DARK, axis="z").move(0, -9, 0)
    return m


def phoenix(frame):
    flap = 40 * _phase(frame)
    m = tube([(0, -8, 0), (0, 0, 0.5), (0, 7, 2)], [4, 6.5, 4.5], 7, BODY)
    m += sphere((0, 9, 4), (4.5, 5, 4.5), 7, 4, BODY)
    m += cone((0, 12.5, 3.5), (0, 17, 1.5), 1.6, 4, SHADE)
    m += _eyes(2.4, 11.8, 5.2, 1.4)
    # A crest of flame and wings tipped with fire.
    for k, (x, z) in enumerate(((0, 13), (-2.5, 11.5), (2.5, 11.5))):
        m += cone((x, 7.5 + k * 0.5, 6), (x * 1.6, 3 - k, z), 1.6, 4, FLAME).recolor(FLAME)
    m.glow[-12:] = True
    m += _wing([(0, 2), (11, 6), (24, 5), (30, 0), (20, -4), (5, -3)], (4.5, 1, 2), flap)
    m += _wing([(18, 4), (30, 1), (34, -2), (24, -2)], (4.5, 1, 2), flap, FLAME)
    # Three long tail streamers of flame that wave.
    sway = 3 * _phase(frame + 1)
    for s in (-1, 0, 1):
        pts = [(s * 1.5, -8, 0), (s * 5 + sway, -17, -2), (s * 8 - sway, -26, -1), (s * 10, -33, 1)]
        t = tube(pts, [2.2, 1.8, 1.2, 0], 4, FLAME)
        t.glow[:] = True
        m += t
    return m


def wisp(frame):
    sway = 3 * _phase(frame)
    flick = 1.5 * _phase(frame + 1)
    sections = [(-8, 0, 0), (-7, 5, 5), (-3, 7.5, 7.5), (2, 7, 7), (6, 5, 5, sway * 0.4, 0),
                (10, 3, 3, sway * 0.8, 0), (14 + flick, 1.5, 1.5, sway * 1.2, 0), (18 + flick, 0, 0, sway * 1.6, 0)]
    m = column(sections, 7, BODY).jitter(0.6, seed=frame)
    # Two flames licking off the sides, and a glowing heart.
    for s in (1, -1):
        m += cone((s * 5, 0, 2), (s * 9 - sway * 0.5, -1, 11 + flick), 2.2, 4, SHADE)
    m += _eyes(2.4, 6.6, 1.5, 1.6)
    core = sphere((0, 0, -1), 3.5, 6, 4, FLAME, glow=True)
    return m + core


def serpent(frame, length=44, thick=4.5, color=BODY):
    """A floating snake: a body that waves along its length."""
    shift = 2 * math.pi * frame / FRAMES
    pts, radii = [], []
    n = 9
    for k in range(n):
        t = k / (n - 1)
        y = 10 - t * length
        x = math.sin(t * 2.6 * math.pi - shift) * 6 * t
        z = math.cos(t * 2.6 * math.pi - shift) * 2.5 * t
        pts.append((x, y, z))
        radii.append(thick * (1.05 - 0.85 * t) if k else thick * 0.9)
    radii[-1] = 0
    m = tube(pts, radii, 7, color)
    # A broad diamond head, a hood and glowing eyes.
    m += sphere((0, 13, 1), (5, 6, 3.5), 7, 4, color)
    m += slab([(-8, 0), (8, 0), (4, 7), (-4, 7)], 1.2, SHADE, axis="z").move(0, 6, 0.5)
    m += _eyes(2.8, 16.5, 2.5, 1.5)
    m += tube([(0, 18.5, 0), (0, 22, 0), (1.5, 24, 0)], [0.5, 0.4, 0], 3, DARK)
    return m


def dragon(frame):
    flap = 36 * _phase(frame)
    m = serpent(frame, length=52, thick=6, color=BODY)
    # Horns, a jaw, a spine of fins and two great wings.
    for s in (1, -1):
        m += tube([(s * 3, 11, 3.5), (s * 5, 7, 8), (s * 6, 3, 11)], [1.6, 1.0, 0], 4, SHADE)
        m += tube([(s * 3.5, 17, 0), (s * 6, 19, -1), (s * 8, 18, -3)], [0.8, 0.5, 0], 3, DARK)
    m += box((0, 17, -1.5), (5, 6, 2), SHADE)
    for k in range(4):
        y = 4 - k * 9
        m += cone((0, y, 4.5), (0, y - 3, 10 - k), 2, 4, SHADE)
    m += _wing([(0, 2), (10, 9), (22, 12), (30, 6), (24, 0), (16, -2), (6, -4)], (4, 2, 3), flap)
    return m


def tome(frame):
    """A flying book: covers beating like wings, pages fluttering, an eye."""
    flap = 20 + 30 * (0.5 + 0.5 * _phase(frame))
    m = column([(-1.5, 1.8, 9), (1.5, 1.8, 9)], 4, DARK, phase=0.5)
    cover = [(0, -9), (13, -9), (13, 9), (0, 9)]
    pages = [(0.5, -8), (12, -8), (12, 8), (0.5, 8)]
    half = slab(cover, 1.6, DARK, axis="z").rot("y", -flap)
    half += slab(pages, 3, BODY, axis="z").move(0, 0, 2.2).rot("y", -flap + 6)
    m += half + half.scale(-1, 1, 1)
    # A fluttering loose page and a rune eye floating over the spine.
    lift = 4 + 2 * _phase(frame)
    m += slab([(0, -6), (9, -5), (9, 5), (0, 6)], 0.6, BODY, axis="z").rot("y", -70 + 25 * _phase(frame + 1)).move(0, 0, 1)
    m += sphere((0, 0, lift + 4), (2.6, 2.6, 2.6), 6, 4, EYE, glow=True)
    m += slab([(-5, 0), (0, 2.2), (5, 0), (0, -2.2)], 0.5, FLAME, axis="y", glow=True).move(0, 1.2, lift + 4)
    return m.scale(1.4)


# --- Walkers: a body on four legs that stride ---

def _legs(hips, length, radius, stride, color):
    """Four legs from `hips` [(x, y)] at height 0 down to the ground, swung
    in opposite pairs by `stride` degrees."""
    m = Mesh()
    for k, (x, y) in enumerate(hips):
        swing = stride if k in (0, 3) else -stride
        leg = tube([(x, y, 0), (x, y + 0.5, -length * 0.55), (x, y + 1.2, -length)],
                   [radius, radius * 0.8, radius * 0.9], 5, color)
        m += leg.rot("x", swing, about=(x, y, 0))
    return m


def bear(frame):
    stride = 22 * _phase(frame)
    m = sphere((0, 0, 1), (10, 14, 9), 8, 5, BODY).jitter(0.7, seed=3)
    m += sphere((0, 4, 5), (10, 7, 8), 8, 4, BODY).jitter(0.6, seed=4)  # the shoulder hump
    m += sphere((0, 15, 4), (7, 7, 6.5), 8, 4, BODY)
    m += sphere((0, 20.5, 2.5), (3.6, 4, 3), 6, 3, SHADE)
    m += sphere((0, 24, 3), 1.4, 4, 3, DARK)
    for s in (1, -1):
        m += sphere((s * 5, 14, 10), (2.4, 1.4, 2.4), 6, 3, BODY)
    m += _eyes(2.8, 19.5, 6.5, 1.5)
    m += _legs([(6, 9), (-6, 9), (6, -9), (-6, -9)], 13, 3.6, stride, SHADE).move(0, 0, -2)
    return m.move(0, 0, 3)


def cat(frame):
    stride = 26 * _phase(frame)
    m = tube([(0, -9, 0), (0, 0, 0.8), (0, 8, 1.5)], [4, 5, 4.4], 7, BODY)
    m += sphere((0, 12, 5), (4.6, 4.4, 4.2), 7, 4, BODY)
    m += sphere((0, 15.5, 4), (2.4, 2, 1.8), 5, 3, SHADE)
    for s in (1, -1):
        m += cone((s * 2.6, 11.5, 7.5), (s * 3.6, 11, 12), 1.6, 3, BODY)
    m += _eyes(1.9, 15.6, 5.5, 1.3)
    # A tail that curls up and sways.
    sway = 3 * _phase(frame + 1)
    m += tube([(0, -9, 1), (sway, -14, 4), (sway * 1.5, -16, 10), (sway * 2.2, -14, 14)], [1.6, 1.4, 1.2, 0.4], 5, SHADE)
    m += _legs([(3, 6), (-3, 6), (3, -7), (-3, -7)], 10, 1.7, stride, SHADE)
    return m.move(0, 0, 1)


def fox(frame):
    """A spirit fox with a fan of glowing-tipped tails (Nine Tails)."""
    stride = 24 * _phase(frame)
    m = tube([(0, -9, 0), (0, 0, 0.8), (0, 8, 1.6)], [4, 5.2, 4.6], 7, BODY)
    m += sphere((0, 12, 5), (4.6, 4.6, 4.2), 7, 4, BODY)
    m += cone((0, 14, 4.2), (0, 20, 3), 2.6, 5, BODY)
    for s in (1, -1):
        m += cone((s * 2.6, 11.5, 7.5), (s * 4.2, 10.5, 14), 2.2, 3, BODY)
    m += _eyes(2.0, 15.4, 5.8, 1.3)
    sway = 4 * _phase(frame + 1)
    for k in range(5):
        a = math.radians(-60 + k * 30)
        dx, dz = math.sin(a), math.cos(a)
        w = sway * (1 if k % 2 else -1)
        tail = tube([(0, -9, 1), (dx * 6 + w * 0.5, -15, 3 + dz * 5), (dx * 12 + w, -17, 6 + dz * 10)],
                    [1.8, 2.6, 0], 5, SHADE)
        m += tail
        tip = sphere((dx * 12 + w, -17, 6 + dz * 10), 1.8, 5, 3, FLAME, glow=True)
        m += tip
    m += _legs([(3, 6), (-3, 6), (3, -7), (-3, -7)], 10, 1.8, stride, SHADE)
    return m.move(0, 0, 1)


def wolf(frame):
    stride = 26 * _phase(frame)
    m = tube([(0, -11, 0), (0, 0, 1), (0, 9, 2.5)], [4.2, 5.6, 5.4], 7, BODY).jitter(0.5, seed=7)
    m += sphere((0, 7, 4), (6.5, 5, 6.5), 7, 4, BODY).jitter(0.7, seed=8)  # the mane
    m += sphere((0, 13, 6), (4.2, 4.6, 4), 7, 4, BODY)
    m += box((0, 18, 5), (3.6, 7, 3.2), SHADE, top_scale=(0.8, 0.9))
    m += sphere((0, 21.6, 5.6), 1.1, 4, 3, DARK)
    for s in (1, -1):
        m += cone((s * 2.4, 12, 9), (s * 3.2, 11, 15), 1.8, 3, BODY)
    m += _eyes(1.9, 16.2, 7.6, 1.3)
    sway = 3 * _phase(frame + 1)
    m += tube([(0, -11, 1), (sway, -17, 2), (sway * 1.5, -22, 0)], [2.4, 3, 0.5], 6, SHADE).jitter(0.4, seed=9)
    m += _legs([(3.5, 7), (-3.5, 7), (3.5, -8), (-3.5, -8)], 12, 1.9, stride, SHADE)
    return m.move(0, 0, 1)


def salamander(frame):
    """A fire lizard: a low, wriggling body with a frill of flame."""
    stride = 30 * _phase(frame)
    wig = 3 * _phase(frame)
    m = tube([(wig * 0.3, 12, 1.5), (-wig * 0.3, 4, 1), (wig * 0.4, -5, 0.5), (-wig, -13, 0), (wig * 1.5, -21, 0)],
             [3.6, 4.4, 4, 2.4, 0], 6, BODY)
    m += sphere((wig * 0.3, 15, 2), (3.6, 4.2, 2.6), 6, 3, BODY)
    m += _eyes(2.2, 16.5, 3.6, 1.2)
    for k in range(4):
        y = 8 - k * 6
        f = cone((0, y, 3.5), (0, y - 2, 9 - k), 1.8, 4, FLAME)
        f.glow[:] = True
        m += f
    m += _legs([(4, 7), (-4, 7), (4, -6), (-4, -6)], 5, 1.4, stride, SHADE).rot("y", 0)
    return m.move(0, 0, 4)


LOOKS = {
    "owl": owl, "raven": raven, "phoenix": phoenix, "wisp": wisp, "serpent": serpent,
    "dragon": dragon, "tome": tome, "bear": bear, "cat": cat, "fox": fox, "wolf": wolf,
    "salamander": salamander,
}

# The radius a look's model is built for (the game scales it by the
# projectile's radius over this).
BUILT_RADIUS = {
    "owl": 14, "raven": 14, "phoenix": 18, "wisp": 12, "serpent": 14, "dragon": 26, "tome": 16,
    "bear": 24, "cat": 12, "fox": 22, "wolf": 14, "salamander": 14,
}
