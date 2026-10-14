"""Generates the placeholder sprite art in the game's art style (see
docs/design/art-style.md): Cult of the Lamb proportions and ink outlines on
Elden Ring gear. A base human in 4 parts (head, body, arms, legs), a Normal
leather armor set and the Brigand Chief's Iron Helm drawn on top of those
parts, a club, a spear, an arming sword, a round shield, a staff, a sacred
mace, a hunting bow, a war hammer, a greatmaul, a wand and a catalyst, and the presets'
archetype gear: the Wizard's hat and robe and the Barbarian's fur mantle. Real hand-drawn art replaces these files later; the
file names and canvas sizes are the contract with the game (see
art/human/rig.tres).

Run from the project root:  python3 tools/gen_placeholder_art.py
Everything is drawn at 2x (shown at the rig's art_scale in game). Shapes are drawn
at SS times that and scaled down, so edges come out smooth.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent / "art"

# The 5 drawn directions. W, SW and NW are mirrors of E, SE and NE.
DIRS = ["S", "SE", "E", "NE", "N"]
# How wide the figure looks from each direction (1 = facing the camera).
WIDTH = {"S": 1.0, "SE": 0.88, "E": 0.7, "NE": 0.88, "N": 1.0}
# Where the face points, from -1 (left) to 1 (right). None = seen from behind.
FACE = {"S": 0.0, "SE": 0.45, "E": 0.85, "NE": None, "N": None}
# Walk frames 1 to 4; frame 0 is standing.
WALK_FRAMES = 4

# Canvas sizes (2x). Anchors: legs/body/head at bottom center, arm at top center.
LEGS = (48, 44)
BODY = (56, 48)
HEAD = (56, 52)
ARM = (16, 44)
WEAPON = (16, 64)
SHIELD = (36, 36)

# Supersampling: shapes are drawn this many times larger, then scaled down.
SS = 4
# Outer ink outline around each layer, and inner detail lines (2x px).
OUTER = 2.5
INNER = 1.0

# The palette follows docs/design/art-style.md: warm ink, cream skin, muted
# earthy cloth and leather, worn iron, gold for trim, one crimson accent.
INK = (26, 20, 24, 255)
SKIN = (238, 208, 174, 255)
SKIN_SHADE = (206, 166, 134, 255)
BLUSH = (226, 140, 132, 255)
SHINE = (255, 250, 238, 255)
HAIR = (66, 42, 34, 255)
HAIR_LIGHT = (104, 70, 52, 255)
LINEN = (222, 210, 182, 255)
LINEN_SHADE = (180, 164, 138, 255)
HOSE = (92, 78, 74, 255)
HOSE_SHADE = (66, 56, 56, 255)
SHOE = (56, 40, 34, 255)
ROPE = (176, 140, 90, 255)
LEATHER = (156, 92, 52, 255)
LEATHER_SHADE = (112, 64, 38, 255)
LEATHER_LIGHT = (196, 132, 82, 255)
STRAP = (66, 42, 30, 255)
SCARF = (150, 40, 48, 255)
SCARF_SHADE = (106, 28, 38, 255)
GOLD = (232, 184, 74, 255)
GOLD_SHADE = (156, 116, 46, 255)
IRON = (128, 130, 140, 255)
IRON_SHADE = (82, 82, 96, 255)
IRON_LIGHT = (196, 198, 206, 255)
PLUME = (184, 50, 58, 255)
WOOD = (146, 96, 54, 255)
WOOD_SHADE = (98, 62, 34, 255)
STEEL = (204, 208, 216, 255)
STEEL_SHADE = (120, 124, 138, 255)
ARCANE = (155, 92, 255, 255)
ARCANE_LIGHT = (234, 220, 255, 255)
STRING = (236, 223, 196, 255)
# Archetype gear (docs/design/art-style.md, Archetypes): the Wizard's deep
# violet robes with blue-white crystal, the Barbarian's fur, ochre and bone.
VIOLET = (92, 58, 142, 255)
VIOLET_SHADE = (62, 38, 102, 255)
VIOLET_LIGHT = (128, 92, 182, 255)
CRYSTAL = (196, 222, 255, 255)
FUR = (124, 94, 70, 255)
FUR_SHADE = (88, 64, 48, 255)
FUR_LIGHT = (168, 138, 104, 255)
OCHRE = (184, 132, 62, 255)
OCHRE_SHADE = (132, 92, 42, 255)
BONE = (236, 223, 196, 255)


class Pen:
    """Draws in 2x canvas units on a supersampled image. finish() adds the
    outer ink outline around everything drawn and scales the image down."""

    def __init__(self, size):
        self.size = size
        self.img = Image.new("RGBA", (size[0] * SS, size[1] * SS), (0, 0, 0, 0))
        self.g = ImageDraw.Draw(self.img)

    @staticmethod
    def _xy(points):
        return [(x * SS, y * SS) for x, y in points]

    def _box(self, box):
        x0, y0, x1, y1 = box
        return [min(x0, x1) * SS, min(y0, y1) * SS, max(x0, x1) * SS, max(y0, y1) * SS]

    def ellipse(self, box, fill, line=INNER):
        self.g.ellipse(self._box(box), fill=fill, outline=INK if line else None, width=max(1, round(line * SS)))

    def rect(self, box, fill, radius=0.0, line=INNER):
        self.g.rounded_rectangle(self._box(box), radius=radius * SS, fill=fill,
                                 outline=INK if line else None, width=max(1, round(line * SS)))

    def poly(self, points, fill, line=INNER):
        self.g.polygon(self._xy(points), fill=fill, outline=INK if line else None,
                       width=max(1, round(line * SS)) if line else 0)

    def chord(self, box, start, end, fill, line=INNER):
        self.g.chord(self._box(box), start, end, fill=fill, outline=INK if line else None,
                     width=max(1, round(line * SS)))

    def pie(self, box, start, end, fill, line=INNER):
        self.g.pieslice(self._box(box), start, end, fill=fill, outline=INK if line else None,
                        width=max(1, round(line * SS)))

    def line(self, points, fill, width=INNER):
        self.g.line(self._xy(points), fill=fill, width=max(1, round(width * SS)), joint="curve")

    def arc(self, box, start, end, fill, width=INNER):
        self.g.arc(self._box(box), start, end, fill=fill, width=max(1, round(width * SS)))

    def finish(self, outline=OUTER):
        img = self.img
        if outline:
            # Dilate the silhouette and put it in ink behind the drawing.
            alpha = img.getchannel("A").point(lambda a: 255 if a > 40 else 0)
            grow = alpha.filter(ImageFilter.MaxFilter(int(outline * SS) * 2 + 1))
            back = Image.new("RGBA", img.size, INK)
            back.putalpha(grow)
            back.alpha_composite(img)
            img = back
        return img.resize(self.size, Image.LANCZOS)


def save(img, *parts):
    path = ROOT.joinpath(*parts)
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path)


def leg_offsets(d, frame):
    """Per-leg (dx, dy) for a legs frame: 0 is standing, 1 to 4 the walk
    cycle (a step with each leg, each followed by a passing frame where the
    trailing leg lifts as it swings through). Side views stride forward and
    back; front and back views put the forward leg nearer the camera."""
    if frame == 0:
        return [(0, 0), (0, 0)]
    swing = [1, 0, -1, 0][frame - 1]
    # On passing frames, the leg that was behind lifts as it comes through.
    lift = {2: 1, 4: 0}.get(frame)
    out = []
    for i in range(2):
        s = swing if i == 0 else -swing
        if d == "E":
            dx, dy = 9 * s, 0
        elif d in ("SE", "NE"):
            dx, dy = 4 * s, 3 * s * (1 if d == "SE" else -1)
        else:
            dx, dy = 0, 2 * s * (1 if d == "S" else -1)
        if lift == i:
            dy -= 5
        out.append((dx, dy))
    return out


def legs_of(d, frame):
    """(hip x, foot x, foot dy, leg index) per leg, far leg first so the
    near one is drawn over it."""
    w, _ = LEGS
    spread = 7 * WIDTH[d]
    out = []
    for i, (dx, dy) in enumerate(leg_offsets(d, frame)):
        side = -1 if i == 0 else 1
        hip = w / 2 + (0 if d == "E" else side * spread)
        out.append((hip, hip + dx, dy, i))
    if d == "E":
        out.reverse()
    return out


def limb(p, a, b, width, fill):
    """A rounded limb from point a to point b, outlined."""
    (ax, ay), (bx, by) = a, b
    length = max(((bx - ax) ** 2 + (by - ay) ** 2) ** 0.5, 0.01)
    nx, ny = -(by - ay) / length * width / 2, (bx - ax) / length * width / 2
    r = width / 2
    p.ellipse([ax - r, ay - r, ax + r, ay + r], fill)
    p.ellipse([bx - r, by - r, bx + r, by + r], fill)
    p.poly([(ax + nx, ay + ny), (bx + nx, by + ny), (bx - nx, by - ny), (ax - nx, ay - ny)], fill)
    p.ellipse([ax - r + 1, ay - r + 1, ax + r - 1, ay + r - 1], fill, line=0)
    p.ellipse([bx - r + 1, by - r + 1, bx + r - 1, by + r - 1], fill, line=0)


# --- Legs: short and stubby, round shoes, swinging from the hip ---

def draw_base_legs(d, frame):
    p = Pen(LEGS)
    _, h = LEGS
    toe = {"E": 4, "SE": 2, "NE": 2}.get(d, 0)
    for hip, foot, dy, i in legs_of(d, frame):
        far = d == "E" and i == 1
        bottom = h - 6 + dy
        limb(p, (hip, 6), (foot, bottom - 2), 10, HOSE_SHADE if far else HOSE)
        p.ellipse([foot - 6, bottom - 4, foot + 6 + toe, bottom + 4], SHOE)
        p.line([(foot - 3 + toe, bottom - 2), (foot + 1 + toe, bottom - 2)], SHINE[:3] + (90,), 1)
    return p.finish()


def draw_trousers(d, frame):
    p = Pen(LEGS)
    w, h = LEGS
    for hip, foot, dy, i in legs_of(d, frame):
        far = d == "E" and i == 1
        bottom = h - 10 + dy
        limb(p, (hip, 5), (foot, bottom - 1), 12, LEATHER_SHADE if far else LEATHER)
        # Wrapped straps below the knee.
        for k in (0.55, 0.8):
            y = 5 + (bottom - 6) * k
            x = hip + (foot - hip) * k
            p.line([(x - 6, y), (x + 6, y + 1)], STRAP, 1.5)
    hip_w = 12 * WIDTH[d] + 4
    p.rect([w / 2 - hip_w, 0, w / 2 + hip_w, 10], LEATHER, radius=4)
    return p.finish()


# --- Body: a small bell-shaped tunic under the big head ---

def torso(p, d, fill, shade, pad=0.0):
    w, h = BODY
    top = 12 * WIDTH[d] + 6 + pad
    bottom = 14 * WIDTH[d] + 7 + pad
    cx = w / 2
    pts = [(cx - top, 8 - pad), (cx + top, 8 - pad), (cx + bottom, h - 3), (cx - bottom, h - 3)]
    p.poly(pts, fill)
    p.ellipse([cx - top, 4 - pad, cx + top, 16 - pad], fill, line=0)
    # Shadow on the side away from the light (lower right).
    if d != "N":
        p.poly([(cx + top * 0.35, 9 - pad), (cx + top - 1, 9 - pad), (cx + bottom - 1, h - 4),
                (cx + bottom * 0.45, h - 4)], shade, line=0)
    return cx, top, bottom


def draw_base_body(d):
    p = Pen(BODY)
    w, h = BODY
    cx, top, bottom = torso(p, d, LINEN, LINEN_SHADE)
    # Rope belt and a neckline.
    p.line([(cx - bottom + 2, h - 12), (cx + bottom - 2, h - 12)], ROPE, 2.5)
    if FACE[d] is not None:
        nx = cx + 6 * FACE[d]
        p.chord([nx - 6, 2, nx + 6, 14], 0, 180, SKIN)
        knot = cx + 8 * FACE[d]
        p.line([(knot, h - 12), (knot - 2, h - 5)], ROPE, 2)
    return p.finish()


def draw_jerkin(d):
    p = Pen(BODY)
    w, h = BODY
    cx, top, bottom = torso(p, d, LEATHER, LEATHER_SHADE, pad=1.0)
    face = FACE[d]
    # Belt with a gold buckle.
    p.rect([cx - bottom + 1, h - 15, cx + bottom - 1, h - 10], STRAP, radius=1)
    if face is not None:
        bx = cx + 10 * face
        p.rect([bx - 3, h - 16, bx + 3, h - 9], GOLD, radius=1)
        # Lacing down the front.
        for y in range(14, h - 18, 5):
            p.line([(bx - 2.5, y), (bx + 2.5, y + 2)], LEATHER_LIGHT, 1.2)
    # A crimson scarf around the neck, trailing behind.
    p.ellipse([cx - top + 1, 2, cx + top - 1, 14], SCARF)
    p.chord([cx - top + 1, 2, cx + top - 1, 14], 0, 180, SCARF_SHADE, line=0)
    if face is None or face > 0.3:
        tail = cx - 8 if face is None else cx - top * face
        p.poly([(tail - 3, 10), (tail + 3, 10), (tail + 1, 26), (tail - 5, 24)], SCARF)
    # Rounded shoulder pads.
    if d != "E":
        p.ellipse([cx - top - 3, 6, cx - top + 9, 16], LEATHER_LIGHT)
    p.ellipse([cx + top - 9, 6, cx + top + 3, 16], LEATHER_LIGHT)
    return p.finish()


# --- Head: big and round, the family's face ---

def head_box(d, grow=0.0):
    w, h = HEAD
    rx = 21 * (0.9 + 0.1 * WIDTH[d]) + grow
    ry = 20 + grow
    cy = h - 3 - 20
    return [w / 2 - rx, cy - ry, w / 2 + rx, cy + ry]


def draw_base_head(d):
    p = Pen(HEAD)
    box = head_box(d)
    x0, y0, x1, y1 = box
    face = FACE[d]
    if face is None:
        p.ellipse(box, HAIR)
        p.arc([x0 + 6, y0 + 4, x1 - 6, y1 - 10], 200, 250, HAIR_LIGHT, 2)
        if d == "NE":
            # An ear peeking out on the right.
            ey = (y0 + y1) / 2 + 4
            p.ellipse([x1 - 5, ey - 4, x1 + 1, ey + 4], SKIN)
        return p.finish()
    p.ellipse(box, SKIN)
    # Shade under the jaw, away from the light.
    p.chord([x0 + 2, y0 + 6, x1 - 2, y1 - 1], 20, 120, SKIN_SHADE, line=0)
    cx = (x0 + x1) / 2 + 13 * face
    # Hair: a round cap with a fringe, more of it at the back of the head.
    p.chord([x0, y0, x1, y1], 180, 360, HAIR, line=0)
    fringe_y = (y0 + y1) / 2 - 2
    for k in range(-2, 3):
        fx = cx + k * 6
        if x0 + 4 < fx < x1 - 4:
            p.ellipse([fx - 4, fringe_y - 5, fx + 4, fringe_y + 3], HAIR, line=0)
    if face > 0.3:
        p.pie(box, 100, 260 if face > 0.6 else 220, HAIR, line=0)
    p.arc([x0 + 6, y0 + 3, x1 - 6, y1 - 8], 200, 240, HAIR_LIGHT, 2)
    # Big round ink eyes with a glint, and blush under them.
    eye_y = (y0 + y1) / 2 + 6
    eyes = [cx - 7, cx + 7] if face < 0.6 else [cx + 3]
    for ex in eyes:
        p.ellipse([ex - 3, eye_y - 4.5, ex + 3, eye_y + 4.5], INK, line=0)
        p.ellipse([ex - 2, eye_y - 3.5, ex, eye_y - 1], SHINE, line=0)
        p.ellipse([ex - 3.5, eye_y + 5, ex + 2.5, eye_y + 8], BLUSH, line=0)
    return p.finish()


def draw_cap(d):
    """A rounded leather cap with a stitched seam: the face stays visible."""
    p = Pen(HEAD)
    x0, y0, x1, y1 = head_box(d, grow=2)
    face = FACE[d]
    mid = (y0 + y1) / 2 - 2
    p.chord([x0, y0, x1, y1], 180, 360, LEATHER)
    if face is None:
        # From behind the cap covers the back of the head too.
        p.chord([x0, y0, x1, y1 - 4], 0, 180, LEATHER)
    p.rect([x0, mid - 2, x1, mid + 3], LEATHER_SHADE, radius=2)
    cx = (x0 + x1) / 2 + (8 * face if face is not None else 0)
    for k in range(5):
        y = y0 + 4 + k * 3.2
        p.line([(cx - 1.5, y), (cx + 1.5, y + 1.5)], LEATHER_LIGHT, 1.2)
    p.arc([x0 + 5, y0 + 3, x1 - 5, y1 - 6], 200, 240, LEATHER_LIGHT, 2)
    return p.finish()


def draw_iron_helm(d):
    """The Brigand Chief's Iron Helm: an open kettle helm (the face shows)
    with a nasal bar, cheek guards, rivets and a red plume."""
    p = Pen(HEAD)
    w, h = HEAD
    x0, y0, x1, y1 = head_box(d, grow=2)
    face = FACE[d]
    mid = (y0 + y1) / 2 - 1
    # Plume on the crest, trailing away from the face.
    trail = -6 * face if face is not None else 0
    p.poly([(w / 2 - 3, y0 + 4), (w / 2 + 3, y0 + 4), (w / 2 + 4 + trail, y0 - 3),
            (w / 2 - 2 + trail, y0 - 3)], PLUME)
    p.chord([x0, y0, x1, y1], 180, 360, IRON)
    if face is None:
        # From behind: the helm and a neck guard cover the back of the head.
        p.chord([x0, y0, x1, y1 - 1], 0, 180, IRON)
        p.line([(x0 + 6, y1 - 8), (x1 - 6, y1 - 8)], IRON_SHADE, 2)
    p.rect([x0 - 1, mid - 3, x1 + 1, mid + 3], IRON_SHADE, radius=2)
    for k in range(-2, 3):
        rx = w / 2 + k * (x1 - x0) / 6
        p.ellipse([rx - 1, mid - 1, rx + 1, mid + 1], IRON_LIGHT, line=0)
    if face is not None:
        cx = w / 2 + 13 * face
        p.rect([cx - 1.5, mid, cx + 1.5, mid + 6], IRON, radius=1)
        if face < 0.6:
            p.rect([x0, mid, x0 + 4, mid + 12], IRON_SHADE, radius=2)
        p.rect([x1 - 4, mid, x1, mid + 12], IRON_SHADE, radius=2)
    p.arc([x0 + 5, y0 + 3, x1 - 5, y1 - 6], 200, 245, IRON_LIGHT, 2.5)
    return p.finish()


HAT = (56, 80)


def draw_wizard_hat(d):
    """The Wizard's tall pointed hat, its tip bent back, a gold band and a
    star. Drawn on a taller canvas than the head, with the same bottom."""
    p = Pen(HAT)
    w, h = HAT
    dy = HAT[1] - HEAD[1]
    x0, y0, x1, y1 = head_box(d, grow=2)
    y0, y1 = y0 + dy, y1 + dy
    face = FACE[d]
    mid = (y0 + y1) / 2 - 3
    lean = -10 * face if face is not None else 0
    # The cone, bent back at the tip.
    cone = [(x0 + 7, mid), (x1 - 7, mid), (w / 2 + 6 + lean * 0.4, y0 - 12),
            (w / 2 + lean * 1.4, 2), (w / 2 - 6 + lean * 0.4, y0 - 12)]
    p.poly(cone, VIOLET)
    p.poly([(w / 2 + 2, mid), (x1 - 7, mid), (w / 2 + 6 + lean * 0.4, y0 - 12),
            (w / 2 + lean * 1.4, 3)], VIOLET_SHADE, line=0)
    if face is None:
        # From behind the hat covers the back of the head.
        p.chord([x0, y0, x1, y1 - 6], 0, 180, VIOLET)
    # A wide floppy brim and a gold band.
    p.ellipse([x0 - 5, mid - 5, x1 + 5, mid + 6], VIOLET_LIGHT)
    p.rect([x0 + 7, mid - 9, x1 - 7, mid - 4], GOLD, radius=1.5)
    sx = w / 2 + (8 * face if face is not None else 0)
    if face is not None:
        p.poly([(sx, y0 - 10), (sx + 2, y0 - 5), (sx + 6, y0 - 4), (sx + 2.5, y0 - 1), (sx + 3.5, y0 + 4),
                (sx, y0 + 1.5), (sx - 3.5, y0 + 4), (sx - 2.5, y0 - 1), (sx - 6, y0 - 4), (sx - 2, y0 - 5)],
               CRYSTAL)
    return p.finish()


def draw_arcane_robe(d):
    """A deep violet robe with gold trim down the front, a crystal brooch and
    a hood resting on the shoulders."""
    p = Pen(BODY)
    w, h = BODY
    cx, top, bottom = torso(p, d, VIOLET, VIOLET_SHADE, pad=1.5)
    face = FACE[d]
    # The hood, folded behind the neck.
    p.ellipse([cx - top, 1, cx + top, 15], VIOLET_LIGHT)
    p.chord([cx - top, 1, cx + top, 15], 0, 180, VIOLET_SHADE, line=0)
    if face is not None:
        fx = cx + 8 * face
        # Gold trim down the front, opening at the hem.
        p.line([(fx - 2, 13), (fx - 4, h - 3)], GOLD, 2)
        p.line([(fx + 2, 13), (fx + 4, h - 3)], GOLD, 2)
        p.poly([(fx, 9), (fx + 3, 12.5), (fx, 16), (fx - 3, 12.5)], CRYSTAL)
    # A gold hem.
    p.line([(cx - bottom + 2, h - 4), (cx + bottom - 2, h - 4)], GOLD_SHADE, 2)
    p.rect([cx - bottom + 2, h - 17, cx + bottom - 2, h - 13], VIOLET_SHADE, radius=1, line=0)
    return p.finish()


def draw_fur_mantle(d):
    """The Barbarian's ochre hide vest under a thick fur mantle, with bone
    toggles and a wide belt."""
    p = Pen(BODY)
    w, h = BODY
    cx, top, bottom = torso(p, d, OCHRE, OCHRE_SHADE, pad=1.5)
    face = FACE[d]
    p.rect([cx - bottom + 1, h - 16, cx + bottom - 1, h - 9], FUR_SHADE, radius=1.5)
    if face is not None:
        bx = cx + 10 * face
        p.rect([bx - 3.5, h - 17, bx + 3.5, h - 8], BONE, radius=1.5)
    # The fur mantle: tufts piled over the shoulders, wider than the body.
    tufts = 7
    for k in range(tufts):
        x = cx - top - 4 + (2 * top + 8) * k / (tufts - 1)
        y = 8 + 3 * abs(k - (tufts - 1) / 2) / ((tufts - 1) / 2)
        p.ellipse([x - 6, y - 6, x + 6, y + 6], FUR if k % 2 else FUR_LIGHT)
    if face is not None:
        tx = cx + 7 * face
        for y in (16, 22):
            p.rect([tx - 4, y, tx + 4, y + 2.5], BONE, radius=1)
    return p.finish()


HORNED = (80, 64)


def draw_horned_helm(d):
    """The Barbarian's horned iron helm: a riveted iron cap with a fur trim
    and two bone horns curling out to the sides. Drawn on a wider and taller
    canvas than the head, with the same bottom and center."""
    p = Pen(HORNED)
    w, h = HORNED
    dx, dy = (HORNED[0] - HEAD[0]) / 2, HORNED[1] - HEAD[1]
    x0, y0, x1, y1 = head_box(d, grow=2)
    x0, x1, y0, y1 = x0 + dx, x1 + dx, y0 + dy, y1 + dy
    face = FACE[d]
    mid = (y0 + y1) / 2 - 1
    # Horns: one each side, curving out and up from the rim (only the near
    # one from the side), drawn over the helm's edge.
    sides = [-1, 1] if d != "E" else [-1]
    horns = []
    for side in sides:
        base = x0 + 3 if side < 0 else x1 - 3
        horns.append([(base - side * 2, mid - 2), (base + side * 10, mid - 6), (base + side * 17, y0 + 2),
                      (base + side * 19, y0 - 12), (base + side * 9, y0 + 4), (base - side * 4, mid - 12)])
    p.chord([x0, y0, x1, y1], 180, 360, IRON)
    if face is None:
        p.chord([x0, y0, x1, y1 - 1], 0, 180, IRON)
    # A fur trim around the rim, and rivets.
    for k in range(7):
        fx = x0 + (x1 - x0) * k / 6
        p.ellipse([fx - 4, mid - 4, fx + 4, mid + 4], FUR if k % 2 else FUR_LIGHT)
    for k in range(-1, 2):
        rx = w / 2 + k * (x1 - x0) / 5
        p.ellipse([rx - 1.2, y0 + 8, rx + 1.2, y0 + 10.4], IRON_LIGHT, line=0)
    p.arc([x0 + 5, y0 + 3, x1 - 5, y1 - 6], 200, 245, IRON_LIGHT, 2.5)
    for horn in horns:
        p.poly(horn, BONE)
        p.line([horn[1], horn[3]], STRING[:3] + (140,), 1.2)
    return p.finish()


def draw_iron_greaves(d, frame):
    """Hide trousers with iron shin plates and fur at the top of the boots."""
    p = Pen(LEGS)
    w, h = LEGS
    for hip, foot, dy, i in legs_of(d, frame):
        far = d == "E" and i == 1
        bottom = h - 10 + dy
        limb(p, (hip, 5), (foot, bottom - 1), 12, FUR_SHADE if far else OCHRE_SHADE)
        # The iron plate over the shin, with a fur cuff above it.
        kx = hip + (foot - hip) * 0.5
        ky = 5 + (bottom - 6) * 0.5
        limb(p, (kx, ky), (foot, bottom - 2), 9, IRON_SHADE if far else IRON)
        p.ellipse([kx - 6, ky - 4, kx + 6, ky + 3], FUR if not far else FUR_SHADE)
    hip_w = 12 * WIDTH[d] + 4
    p.rect([w / 2 - hip_w, 0, w / 2 + hip_w, 10], OCHRE_SHADE, radius=4)
    p.line([(w / 2 - hip_w + 2, 5), (w / 2 + hip_w - 2, 5)], STRAP, 2)
    return p.finish()


def draw_arcane_leggings(d, frame):
    """Violet cloth leggings with gold bands below the knee."""
    p = Pen(LEGS)
    w, h = LEGS
    for hip, foot, dy, i in legs_of(d, frame):
        far = d == "E" and i == 1
        bottom = h - 10 + dy
        limb(p, (hip, 5), (foot, bottom - 1), 12, VIOLET_SHADE if far else VIOLET)
        y = 5 + (bottom - 6) * 0.7
        x = hip + (foot - hip) * 0.7
        p.line([(x - 6, y), (x + 6, y + 1)], GOLD, 1.5)
    hip_w = 12 * WIDTH[d] + 4
    p.rect([w / 2 - hip_w, 0, w / 2 + hip_w, 10], VIOLET_SHADE, radius=4)
    return p.finish()


# --- Arms: a sleeve and a round mitten hand ---

def draw_base_arm():
    p = Pen(ARM)
    w, h = ARM
    p.rect([w / 2 - 5, 1, w / 2 + 5, h - 12], LINEN, radius=5)
    p.line([(w / 2 + 3, 4), (w / 2 + 3, h - 15)], LINEN_SHADE, 2)
    p.ellipse([w / 2 - 6, h - 15, w / 2 + 6, h - 3], SKIN)
    return p.finish()


def draw_gloves():
    p = Pen(ARM)
    w, h = ARM
    p.rect([w / 2 - 6, h - 24, w / 2 + 6, h - 12], LEATHER_SHADE, radius=3)
    p.line([(w / 2 - 6, h - 20), (w / 2 + 6, h - 19)], STRAP, 1.5)
    p.ellipse([w / 2 - 7, h - 16, w / 2 + 7, h - 2], LEATHER)
    return p.finish()


def draw_iron_bracers():
    """An iron bracer on the forearm with a fur cuff, over a hide mitten."""
    p = Pen(ARM)
    w, h = ARM
    p.rect([w / 2 - 6.5, h - 26, w / 2 + 6.5, h - 12], IRON, radius=3)
    p.line([(w / 2 + 3, h - 24), (w / 2 + 3, h - 14)], IRON_LIGHT, 1.5)
    p.ellipse([w / 2 - 7, h - 30, w / 2 + 7, h - 22], FUR_LIGHT)
    p.ellipse([w / 2 - 7, h - 16, w / 2 + 7, h - 2], OCHRE_SHADE)
    return p.finish()


def draw_spellweave_gloves():
    """Long violet gloves with a gold band and a crystal at the wrist."""
    p = Pen(ARM)
    w, h = ARM
    p.rect([w / 2 - 6, h - 26, w / 2 + 6, h - 12], VIOLET, radius=3)
    p.line([(w / 2 - 6, h - 22), (w / 2 + 6, h - 21)], GOLD, 1.5)
    p.ellipse([w / 2 - 7, h - 16, w / 2 + 7, h - 2], VIOLET_LIGHT)
    p.ellipse([w / 2 - 2, h - 20, w / 2 + 2, h - 16], CRYSTAL, line=0)
    return p.finish()


# --- Weapons: chunky, slightly oversized, grip at the top ---

def draw_club():
    p = Pen(WEAPON)
    w, h = WEAPON
    p.rect([w / 2 - 2.5, 1, w / 2 + 2.5, h - 22], WOOD_SHADE, radius=2)
    p.rect([w / 2 - 6.5, h - 28, w / 2 + 6.5, h - 2], WOOD, radius=6)
    p.line([(w / 2 + 3, h - 24), (w / 2 + 3, h - 6)], WOOD_SHADE, 2)
    for y in (h - 21, h - 12):
        p.ellipse([w / 2 - 4, y, w / 2 - 1, y + 3], WOOD_SHADE, line=0)
    return p.finish()


def draw_spear():
    p = Pen(WEAPON)
    w, h = WEAPON
    p.rect([w / 2 - 2, 1, w / 2 + 2, h - 16], WOOD, radius=1.5)
    p.rect([w / 2 - 3, h - 20, w / 2 + 3, h - 15], STRAP, radius=1)
    p.poly([(w / 2, h - 1), (w / 2 - 5, h - 9), (w / 2, h - 17), (w / 2 + 5, h - 9)], STEEL)
    p.line([(w / 2, h - 15), (w / 2, h - 4)], STEEL_SHADE, 1)
    return p.finish()


def draw_sword():
    p = Pen(WEAPON)
    w, h = WEAPON
    p.ellipse([w / 2 - 3, 0.5, w / 2 + 3, 6], GOLD)
    p.rect([w / 2 - 2, 5, w / 2 + 2, 13], STRAP, radius=1)
    p.rect([w / 2 - 7, 13, w / 2 + 7, 17], GOLD_SHADE, radius=2)
    p.poly([(w / 2 - 3.5, 17), (w / 2 + 3.5, 17), (w / 2 + 3.5, h - 9), (w / 2, h - 1),
            (w / 2 - 3.5, h - 9)], STEEL)
    p.line([(w / 2, 19), (w / 2, h - 8)], STEEL_SHADE, 1)
    return p.finish()


def draw_round_shield():
    p = Pen(SHIELD)
    w, h = SHIELD
    p.ellipse([2, 2, w - 2, h - 2], IRON_SHADE)
    p.ellipse([5, 5, w - 5, h - 5], WOOD)
    for x in (w / 2 - 7, w / 2, w / 2 + 7):
        p.line([(x, 7), (x, h - 7)], WOOD_SHADE, 1)
    p.ellipse([w / 2 - 5, h / 2 - 5, w / 2 + 5, h / 2 + 5], IRON)
    p.ellipse([w / 2 - 3, h / 2 - 3, w / 2 - 0.5, h / 2 - 0.5], IRON_LIGHT, line=0)
    return p.finish()


def draw_staff():
    p = Pen(WEAPON)
    w, h = WEAPON
    p.rect([w / 2 - 2, 1, w / 2 + 2, h - 14], WOOD, radius=1.5)
    p.line([(w / 2 - 5, h - 19), (w / 2 - 2, h - 12)], WOOD_SHADE, 2)
    p.line([(w / 2 + 5, h - 19), (w / 2 + 2, h - 12)], WOOD_SHADE, 2)
    p.poly([(w / 2, h - 1), (w / 2 - 5.5, h - 8), (w / 2, h - 17), (w / 2 + 5.5, h - 8)], ARCANE)
    p.poly([(w / 2 - 1, h - 9), (w / 2 - 3, h - 8), (w / 2 - 1, h - 13)], ARCANE_LIGHT, line=0)
    return p.finish()


def draw_sacred_mace():
    p = Pen(WEAPON)
    w, h = WEAPON
    p.rect([w / 2 - 2, 1, w / 2 + 2, h - 20], WOOD_SHADE, radius=1.5)
    p.rect([w / 2 - 4.5, h - 25, w / 2 + 4.5, h - 20], GOLD, radius=1)
    p.poly([(w / 2 - 7, h - 19), (w / 2 + 7, h - 19), (w / 2 + 7, h - 6), (w / 2, h - 1),
            (w / 2 - 7, h - 6)], STEEL)
    for x in (w / 2 - 3, w / 2 + 3):
        p.line([(x, h - 17), (x, h - 5)], STEEL_SHADE, 1)
    p.ellipse([w / 2 - 1.5, h - 13.5, w / 2 + 1.5, h - 10.5], GOLD, line=0)
    return p.finish()


def draw_hunting_bow():
    p = Pen(WEAPON)
    w, h = WEAPON
    p.line([(w / 2 - 4, 3), (w / 2 - 4, h - 4)], STRING, 1)
    p.arc([w / 2 - 14, 2, w / 2 + 6, h - 3], 272, 88, WOOD, 3.5)
    p.rect([w / 2 + 1.5, h / 2 - 5, w / 2 + 7, h / 2 + 5], STRAP, radius=1.5)
    return p.finish()


def draw_war_hammer():
    p = Pen(WEAPON)
    w, h = WEAPON
    p.rect([w / 2 - 2, 1, w / 2 + 2, h - 18], WOOD, radius=1.5)
    p.rect([w / 2 - 3, 8, w / 2 + 3, 16], STRAP, radius=1)
    p.rect([w / 2 - 7.5, h - 22, w / 2 + 7.5, h - 3], IRON, radius=2.5)
    p.rect([w / 2 - 7.5, h - 22, w / 2 + 7.5, h - 17], IRON_SHADE, radius=2)
    p.line([(w / 2 - 4, h - 14), (w / 2 + 4, h - 14)], IRON_SHADE, 1)
    p.ellipse([w / 2 - 5, h - 12, w / 2 - 2, h - 9], IRON_LIGHT, line=0)
    return p.finish()


GREATMAUL = (28, 92)


def draw_greatmaul():
    p = Pen(GREATMAUL)
    w, h = GREATMAUL
    p.rect([w / 2 - 2.5, 1, w / 2 + 2.5, h - 26], WOOD_SHADE, radius=2)
    for y in (10, 30):
        p.rect([w / 2 - 3.5, y, w / 2 + 3.5, y + 7], STRAP, radius=1)
    p.rect([w / 2 - 13, h - 32, w / 2 + 13, h - 3], IRON, radius=4)
    p.rect([w / 2 - 13, h - 32, w / 2 + 13, h - 25], IRON_SHADE, radius=3)
    p.rect([w / 2 - 4, h - 25, w / 2 + 4, h - 3], IRON_SHADE, radius=1, line=0)
    p.ellipse([w / 2 - 10, h - 20, w / 2 - 6, h - 16], IRON_LIGHT, line=0)
    p.ellipse([w / 2 + 6, h - 20, w / 2 + 10, h - 16], IRON_LIGHT, line=0)
    return p.finish()


def draw_wand():
    p = Pen(WEAPON)
    w, h = WEAPON
    p.rect([w / 2 - 2.5, 1, w / 2 + 2.5, 14], STRAP, radius=1.5)
    p.ellipse([w / 2 - 3.5, 12, w / 2 + 3.5, 18], GOLD)
    p.poly([(w / 2 - 2, 17), (w / 2 + 2, 17), (w / 2 + 1, h - 14), (w / 2 - 1, h - 14)], WOOD)
    p.ellipse([w / 2 - 4.5, h - 17, w / 2 + 4.5, h - 8], ARCANE)
    p.ellipse([w / 2 - 2.5, h - 15, w / 2, h - 12.5], ARCANE_LIGHT, line=0)
    return p.finish()


CATALYST = (24, 40)


def draw_catalyst():
    p = Pen(CATALYST)
    w, h = CATALYST
    p.rect([w / 2 - 2.5, 1, w / 2 + 2.5, 12], STRAP, radius=1.5)
    p.chord([w / 2 - 8, 8, w / 2 + 8, 22], 0, 180, GOLD)
    p.ellipse([w / 2 - 9, 14, w / 2 + 9, h - 4], ARCANE)
    p.poly([(w / 2, 17), (w / 2 + 5, h / 2 + 5), (w / 2, h - 7), (w / 2 - 5, h / 2 + 5)], ARCANE_LIGHT)
    p.ellipse([w / 2 - 6, 18, w / 2 - 3, 21], SHINE, line=0)
    return p.finish()


def main():
    for d in DIRS:
        save(draw_base_head(d), "human", "base", f"head_{d}.png")
        save(draw_base_body(d), "human", "base", f"body_{d}.png")
        save(draw_cap(d), "armor", "leather_cap", f"head_{d}.png")
        save(draw_jerkin(d), "armor", "leather_jerkin", f"body_{d}.png")
        save(draw_iron_helm(d), "armor", "brigand_chief_iron_helm", f"head_{d}.png")
        save(draw_wizard_hat(d), "armor", "wizard_hat", f"head_{d}.png")
        save(draw_arcane_robe(d), "armor", "arcane_robe", f"body_{d}.png")
        save(draw_fur_mantle(d), "armor", "fur_mantle", f"body_{d}.png")
        save(draw_horned_helm(d), "armor", "horned_helm", f"head_{d}.png")
        for f in range(WALK_FRAMES + 1):
            save(draw_base_legs(d, f), "human", "base", f"legs_{d}_{f}.png")
            save(draw_trousers(d, f), "armor", "leather_trousers", f"legs_{d}_{f}.png")
            save(draw_iron_greaves(d, f), "armor", "iron_greaves", f"legs_{d}_{f}.png")
            save(draw_arcane_leggings(d, f), "armor", "arcane_leggings", f"legs_{d}_{f}.png")
    save(draw_base_arm(), "human", "base", "arm.png")
    save(draw_gloves(), "armor", "leather_gloves", "arm.png")
    save(draw_iron_bracers(), "armor", "iron_bracers", "arm.png")
    save(draw_spellweave_gloves(), "armor", "spellweave_gloves", "arm.png")
    save(draw_club(), "weapons", "club", "weapon.png")
    save(draw_spear(), "weapons", "spear", "weapon.png")
    save(draw_sword(), "weapons", "arming_sword", "weapon.png")
    save(draw_round_shield(), "weapons", "round_shield", "weapon.png")
    save(draw_staff(), "weapons", "staff", "weapon.png")
    save(draw_sacred_mace(), "weapons", "sacred_mace", "weapon.png")
    save(draw_hunting_bow(), "weapons", "hunting_bow", "weapon.png")
    save(draw_war_hammer(), "weapons", "war_hammer", "weapon.png")
    save(draw_greatmaul(), "weapons", "greatmaul", "weapon.png")
    save(draw_wand(), "weapons", "wand", "weapon.png")
    save(draw_catalyst(), "weapons", "catalyst", "weapon.png")


if __name__ == "__main__":
    main()
