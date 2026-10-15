"""Generates the placeholder sprite art in the game's art style (see
docs/design/art-style.md): Cult of the Lamb's chunky cartoon bodies, as
humans, in Elden Ring gear. Short and wide: a big round head, a wide potato
body, stubby legs with round shoes, short arms with big mitten hands, and
oversized weapons. Thick ink outlines, flat color and one shadow tone.

A base human in 4 parts (head, body, arms, legs), the Normal leather armor
set, the Brigand Chief's Iron Helm, the presets' archetype sets (the
Barbarian's Warlord set and the Wizard's Arcane set) drawn on top of those
parts, and every weapon: a club, a spear, an arming sword, a round shield, a
staff, a sacred mace, a hunting bow, a war hammer, a greatmaul, a wand and a
catalyst. Real hand-drawn art replaces these files later; the file names,
canvas sizes and anchors are the contract with the game (see
art/human/rig.tres).

Run from the project root:  python3 tools/gen_placeholder_art.py
Coordinates below are in screen pixels. The files are drawn at RES times
that (shown at the rig's art_scale, 1 / RES, in game), and shapes at SS
times that again and scaled down, so edges come out smooth.
"""
import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent / "art"

# File pixels per screen pixel (the rig's art_scale is 1 / RES).
RES = 3
# Supersampling: shapes are drawn this many times larger, then scaled down.
SS = 3

# The 5 drawn directions. W, SW and NW are mirrors of E, SE and NE.
DIRS = ["S", "SE", "E", "NE", "N"]
# How wide the figure looks from each direction (1 = facing the camera).
# Even from the side the fighters stay chunky.
WIDTH = {"S": 1.0, "SE": 0.93, "E": 0.82, "NE": 0.93, "N": 1.0}
# Where the face points, from -1 (left) to 1 (right). None = seen from behind.
FACE = {"S": 0.0, "SE": 0.45, "E": 0.85, "NE": None, "N": None}
# Walk frames 1 to 4; frame 0 is standing.
WALK_FRAMES = 4

# Canvas sizes, in screen pixels. Anchors: legs, body and head at the bottom
# center, the arm at the top center (the shoulder), weapons at the top center
# (the grip), the shield and the bow at their center.
LEGS = (56, 24)
BODY = (76, 42)
HEAD = (68, 56)
ARM = (18, 23)
SHIELD = (64, 64)
# Weapons are drawn this much bigger than their shapes below: they are where
# the danger comes from, so they should catch the eye.
WEAPON_SCALE = 1.15

# Ink: the outline around each layer's silhouette, inner lines between
# shapes of one layer, and detail lines (screen px).
OUTER = 1.7
INNER = 0.75
DETAIL = 0.6
# The shadow tone: a crescent on the side away from the light (top left).
SHADE_OFF = (2.6, 2.2)

# The palette follows docs/design/art-style.md: warm ink, cream skin, muted
# earthy cloth and leather, worn iron, gold for trim, one crimson accent.
INK = (26, 20, 24, 255)
SKIN = (240, 206, 170, 255)
SKIN_SHADE = (212, 164, 132, 255)
BLUSH = (232, 132, 124, 200)
SHINE = (255, 250, 238, 255)
HAIR = (78, 48, 38, 255)
HAIR_SHADE = (54, 32, 28, 255)
HAIR_LIGHT = (122, 80, 58, 255)
LINEN = (226, 212, 182, 255)
LINEN_SHADE = (184, 164, 136, 255)
HOSE = (96, 80, 76, 255)
HOSE_SHADE = (68, 56, 56, 255)
SHOE = (60, 42, 36, 255)
SHOE_SHADE = (40, 28, 26, 255)
ROPE = (176, 140, 90, 255)
LEATHER = (160, 94, 52, 255)
LEATHER_SHADE = (114, 64, 38, 255)
LEATHER_LIGHT = (200, 136, 84, 255)
STRAP = (70, 44, 32, 255)
SCARF = (160, 42, 50, 255)
SCARF_SHADE = (110, 28, 38, 255)
GOLD = (236, 188, 76, 255)
GOLD_SHADE = (164, 120, 46, 255)
IRON = (132, 134, 146, 255)
IRON_SHADE = (84, 84, 100, 255)
IRON_LIGHT = (200, 202, 212, 255)
PLUME = (190, 50, 60, 255)
PLUME_SHADE = (128, 30, 42, 255)
WOOD = (150, 98, 56, 255)
WOOD_SHADE = (100, 62, 36, 255)
WOOD_LIGHT = (186, 132, 82, 255)
STEEL = (210, 214, 222, 255)
STEEL_SHADE = (128, 132, 148, 255)
ARCANE = (155, 92, 255, 255)
ARCANE_SHADE = (104, 58, 196, 255)
ARCANE_LIGHT = (234, 220, 255, 255)
STRING = (236, 223, 196, 255)
# Archetype gear (docs/design/art-style.md, Archetypes): the Wizard's deep
# violet robes with blue-white crystal, the Barbarian's fur, ochre and bone.
VIOLET = (96, 60, 148, 255)
VIOLET_SHADE = (64, 38, 106, 255)
VIOLET_LIGHT = (134, 96, 190, 255)
CRYSTAL = (196, 222, 255, 255)
FUR = (128, 96, 70, 255)
FUR_SHADE = (88, 64, 48, 255)
FUR_LIGHT = (172, 140, 104, 255)
OCHRE = (188, 134, 62, 255)
OCHRE_SHADE = (134, 92, 42, 255)
BONE = (238, 225, 198, 255)
BONE_SHADE = (196, 178, 146, 255)


class Pen:
    """Draws in screen pixels on a supersampled image. Shapes are either
    plain (ellipse, rect, poly, line...) or blobs: a union of shapes filled
    as one, with a shadow crescent and an ink edge. finish() adds the outer
    ink outline around everything drawn and scales the image down."""

    def __init__(self, size, scale=1.0):
        # `scale` draws the same shapes bigger (the whole canvas grows).
        self.size = (size[0] * scale, size[1] * scale)
        self.scale = scale
        self.k = RES * SS * scale
        self.px = (round(size[0] * self.k), round(size[1] * self.k))
        self.img = Image.new("RGBA", self.px, (0, 0, 0, 0))
        self.g = ImageDraw.Draw(self.img)

    def _xy(self, points):
        return [(x * self.k, y * self.k) for x, y in points]

    def _box(self, box):
        x0, y0, x1, y1 = box
        k = self.k
        return [min(x0, x1) * k, min(y0, y1) * k, max(x0, x1) * k, max(y0, y1) * k]

    def _w(self, width):
        return max(1, round(width * self.k))

    # --- Plain shapes, each with its own thin ink line ---

    def ellipse(self, box, fill, line=INNER):
        self.g.ellipse(self._box(box), fill=fill, outline=INK if line else None, width=self._w(line))

    def rect(self, box, fill, radius=0.0, line=INNER):
        self.g.rounded_rectangle(self._box(box), radius=radius * self.k, fill=fill,
                                 outline=INK if line else None, width=self._w(line))

    def poly(self, points, fill, line=INNER):
        self.g.polygon(self._xy(points), fill=fill, outline=INK if line else None,
                       width=self._w(line) if line else 0)

    def chord(self, box, start, end, fill, line=INNER):
        self.g.chord(self._box(box), start, end, fill=fill, outline=INK if line else None,
                     width=self._w(line))

    def line(self, points, fill, width=DETAIL):
        self.g.line(self._xy(points), fill=fill, width=self._w(width), joint="curve")
        r = width * self.k / 2
        for x, y in self._xy([points[0], points[-1]]):
            self.g.ellipse([x - r, y - r, x + r, y + r], fill=fill)

    def arc(self, box, start, end, fill, width=DETAIL):
        self.g.arc(self._box(box), start, end, fill=fill, width=self._w(width))

    # --- Blobs ---

    def mask(self, shapes):
        """A mask of the union of `shapes`: ("ellipse", box), ("rect", box,
        radius), ("poly", points), ("chord", box, start, end), ("pie", box,
        start, end) or ("capsule", a, b, width)."""
        m = Image.new("L", self.px, 0)
        d = ImageDraw.Draw(m)
        for s in shapes:
            kind = s[0]
            if kind == "ellipse":
                d.ellipse(self._box(s[1]), fill=255)
            elif kind == "rect":
                d.rounded_rectangle(self._box(s[1]), radius=s[2] * self.k, fill=255)
            elif kind == "poly":
                d.polygon(self._xy(s[1]), fill=255)
            elif kind == "chord":
                d.chord(self._box(s[1]), s[2], s[3], fill=255)
            elif kind == "pie":
                d.pieslice(self._box(s[1]), s[2], s[3], fill=255)
            elif kind == "capsule":
                (ax, ay), (bx, by), w = s[1], s[2], s[3]
                r = w / 2
                d.line(self._xy([(ax, ay), (bx, by)]), fill=255, width=self._w(w))
                d.ellipse(self._box([ax - r, ay - r, ax + r, ay + r]), fill=255)
                d.ellipse(self._box([bx - r, by - r, bx + r, by + r]), fill=255)
        return m

    def _shift(self, m, dx, dy):
        return ImageChops.offset(m, round(dx * self.k), round(dy * self.k))

    def _erode(self, m, width):
        blur = m.filter(ImageFilter.GaussianBlur(width * self.k / 1.88))
        return blur.point(lambda v: 255 if v > 247 else 0)

    def blob(self, shapes, fill, shade=None, line=INNER, off=SHADE_OFF, clip=None):
        """Fills the union of `shapes` as one shape: flat `fill`, a `shade`
        crescent on its lower right and an ink edge `line` wide. `clip` (a
        mask) limits it to the part inside that mask."""
        m = self.mask(shapes)
        if clip is not None:
            m = ImageChops.multiply(m, clip)
        self.img.paste(fill, (0, 0, *self.px), m)
        if shade:
            self.img.paste(shade, (0, 0, *self.px), ImageChops.subtract(m, self._shift(m, -off[0], -off[1])))
        if line:
            self.img.paste(INK, (0, 0, *self.px), ImageChops.subtract(m, self._erode(m, line)))
        return m

    def finish(self, outline=OUTER):
        img = self.img
        if outline:
            # Grow the silhouette and put it in ink behind the drawing.
            alpha = img.getchannel("A").point(lambda a: 255 if a > 40 else 0)
            grow = alpha.filter(ImageFilter.GaussianBlur(outline * self.k / self.scale / 1.88)).point(
                lambda v: 255 if v > 8 else 0)
            back = Image.new("RGBA", img.size, INK)
            back.putalpha(grow)
            back.alpha_composite(img)
            img = back
        return img.resize((round(self.size[0] * RES), round(self.size[1] * RES)), Image.LANCZOS)


def save(img, *parts):
    path = ROOT.joinpath(*parts)
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path)


# --- Legs: stubby, with big round shoes ---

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
            dx, dy = 6 * s, 0
        elif d in ("SE", "NE"):
            dx, dy = 3 * s, 1.5 * s * (1 if d == "SE" else -1)
        else:
            dx, dy = 0, 1.5 * s * (1 if d == "S" else -1)
        if lift == i:
            dy -= 3.5
        out.append((dx, dy))
    return out


def legs_of(d, frame):
    """(hip x, foot x, foot dy, leg index) per leg, far leg first so the
    near one is drawn over it."""
    w, _ = LEGS
    spread = 9 * WIDTH[d]
    out = []
    for i, (dx, dy) in enumerate(leg_offsets(d, frame)):
        side = -1 if i == 0 else 1
        hip = w / 2 + (side * 2 if d == "E" else side * spread)
        out.append((hip, hip + dx, dy, i))
    if d == "E":
        out.reverse()
    return out


HIP_Y = 3


def foot_y(dy):
    """The shoe's center, from the top of the legs canvas."""
    return LEGS[1] - 5 + dy


def shoe(p, d, foot, fy, far):
    toe = {"E": 4, "SE": 2, "NE": 2}.get(d, 0)
    p.blob([("ellipse", [foot - 8, fy - 4.5, foot + 8 + toe, fy + 4])], SHOE_SHADE if far else SHOE, SHOE_SHADE)
    p.line([(foot - 3 + toe, fy - 2.2), (foot + 2 + toe, fy - 2.6)], SHINE[:3] + (110,), 0.9)


def draw_base_legs(d, frame):
    p = Pen(LEGS)
    for hip, foot, dy, i in legs_of(d, frame):
        far = d == "E" and i == 1
        fy = foot_y(dy)
        p.blob([("capsule", (hip, HIP_Y + 2), (foot, fy - 2), 12)], HOSE_SHADE if far else HOSE, HOSE_SHADE)
        shoe(p, d, foot, fy, far)
    return p.finish()


def hip_block(p, d, fill, shade):
    w, _ = LEGS
    hw = 15 * WIDTH[d] + 5
    p.blob([("rect", [w / 2 - hw, 0, w / 2 + hw, 10], 5)], fill, shade)
    return hw


def draw_trousers(d, frame):
    p = Pen(LEGS)
    for hip, foot, dy, i in legs_of(d, frame):
        far = d == "E" and i == 1
        fy = foot_y(dy)
        p.blob([("capsule", (hip, HIP_Y + 2), (foot, fy - 3.5), 14)], LEATHER_SHADE if far else LEATHER, LEATHER_SHADE)
        # A wrapped strap above the shoe.
        y = fy - 6
        p.line([(foot - 6, y), (foot + 6, y + 1)], STRAP, 1.2)
    hip_block(p, d, LEATHER, LEATHER_SHADE)
    return p.finish()


def draw_iron_greaves(d, frame):
    """Hide trousers with iron shin plates and fur at the top of the boots."""
    p = Pen(LEGS)
    for hip, foot, dy, i in legs_of(d, frame):
        far = d == "E" and i == 1
        fy = foot_y(dy)
        p.blob([("capsule", (hip, HIP_Y + 2), (foot, fy - 3), 14)], FUR_SHADE if far else OCHRE_SHADE, FUR_SHADE)
        p.blob([("rect", [foot - 7, fy - 9, foot + 7, fy - 1], 3)], IRON_SHADE if far else IRON, IRON_SHADE)
        p.line([(foot - 3, fy - 7.5), (foot - 3, fy - 2.5)], IRON_LIGHT, 0.9)
        p.blob([("ellipse", [foot - 8, fy - 12, foot + 8, fy - 7])], FUR_SHADE if far else FUR_LIGHT, FUR)
    hw = hip_block(p, d, OCHRE_SHADE, FUR_SHADE)
    p.line([(LEGS[0] / 2 - hw + 2, 5), (LEGS[0] / 2 + hw - 2, 5)], STRAP, 1.6)
    return p.finish()


def draw_arcane_leggings(d, frame):
    """Violet cloth leggings that flare like a robe's skirt, a gold band
    above the shoe."""
    p = Pen(LEGS)
    for hip, foot, dy, i in legs_of(d, frame):
        far = d == "E" and i == 1
        fy = foot_y(dy)
        p.blob([("capsule", (hip, HIP_Y + 2), (foot, fy - 3.5), 14)], VIOLET_SHADE if far else VIOLET, VIOLET_SHADE)
        p.line([(foot - 6.5, fy - 6), (foot + 6.5, fy - 5.5)], GOLD, 1.3)
    w, _ = LEGS
    hw = 17 * WIDTH[d] + 5
    p.blob([("poly", [(w / 2 - hw + 3, 0), (w / 2 + hw - 3, 0), (w / 2 + hw + 1, 11), (w / 2 - hw - 1, 11)]),
            ("rect", [w / 2 - hw + 3, 0, w / 2 + hw - 3, 6], 3)], VIOLET, VIOLET_SHADE)
    p.line([(w / 2 - hw, 9.6), (w / 2 + hw, 9.6)], GOLD_SHADE, 1.2)
    return p.finish()


# --- Body: a wide, round potato of a torso under the big head ---

def torso_shapes(d, pad=0.0):
    w, h = BODY
    cx = w / 2
    top = 18 * WIDTH[d] + 1 + pad
    bottom = 25 * WIDTH[d] + 1 + pad
    return cx, top, bottom, [
        ("rect", [cx - top, 5 - pad, cx + top, h - 12], 10),
        ("ellipse", [cx - bottom, 11 - pad, cx + bottom, h - 0.5]),
    ]


def draw_base_body(d):
    p = Pen(BODY)
    w, h = BODY
    cx, top, bottom, shapes = torso_shapes(d)
    body = p.blob(shapes, LINEN, LINEN_SHADE)
    # Rope belt across the belly, with a knot in front.
    p.blob([("rect", [cx - bottom - 1, h - 14, cx + bottom + 1, h - 10.5], 1.5)], ROPE, line=DETAIL, clip=body)
    if FACE[d] is not None:
        knot = cx + 11 * FACE[d]
        p.line([(knot, h - 12), (knot - 1.5, h - 6)], ROPE, 1.4)
        # A V neckline.
        nx = cx + 9 * FACE[d]
        p.poly([(nx - 5, 4), (nx + 5, 4), (nx, 11)], SKIN, line=DETAIL)
    return p.finish()


def draw_jerkin(d):
    p = Pen(BODY)
    w, h = BODY
    cx, top, bottom, shapes = torso_shapes(d, pad=1.0)
    face = FACE[d]
    vest = p.blob(shapes, LEATHER, LEATHER_SHADE)
    # Belt with a gold buckle.
    p.blob([("rect", [cx - bottom - 2, h - 15, cx + bottom + 2, h - 10], 1)], STRAP, line=DETAIL, clip=vest)
    if face is not None:
        bx = cx + 12 * face
        p.rect([bx - 3, h - 16, bx + 3, h - 9], GOLD, radius=1, line=DETAIL)
        # Lacing down the front.
        for y in range(13, h - 17, 4):
            p.line([(bx - 2.5, y), (bx + 2.5, y + 1.5)], LEATHER_LIGHT, 0.9)
    # A crimson scarf around the neck, a tail trailing behind.
    if face is None or face > 0.3:
        tail = cx - 10 if face is None else cx - top * face
        p.blob([("poly", [(tail - 4, 8), (tail + 3, 8), (tail + 1, 24), (tail - 6, 22)])], SCARF, SCARF_SHADE)
    p.blob([("ellipse", [cx - top + 1, 1, cx + top - 1, 13])], SCARF, SCARF_SHADE)
    # Big round shoulder pads.
    if d != "E":
        p.blob([("ellipse", [cx - top - 5, 4, cx - top + 9, 16])], LEATHER_LIGHT, LEATHER)
    p.blob([("ellipse", [cx + top - 9, 4, cx + top + 5, 16])], LEATHER_LIGHT, LEATHER)
    return p.finish()


def draw_arcane_robe(d):
    """A deep violet robe with gold trim down the front, a crystal brooch and
    a hood resting on the shoulders."""
    p = Pen(BODY)
    w, h = BODY
    cx, top, bottom, shapes = torso_shapes(d, pad=1.5)
    face = FACE[d]
    robe = p.blob(shapes, VIOLET, VIOLET_SHADE)
    # A sash and a gold hem.
    p.blob([("rect", [cx - bottom - 2, h - 15, cx + bottom + 2, h - 11], 1)], VIOLET_SHADE, line=DETAIL, clip=robe)
    p.blob([("rect", [cx - bottom - 2, h - 4, cx + bottom + 2, h], 0)], GOLD_SHADE, line=DETAIL, clip=robe)
    if face is not None:
        fx = cx + 10 * face
        # Gold trim down the front, opening at the hem.
        p.line([(fx - 2.5, 12), (fx - 5, h - 3)], GOLD, 1.6)
        p.line([(fx + 2.5, 12), (fx + 5, h - 3)], GOLD, 1.6)
    # The hood, folded behind the neck.
    p.blob([("ellipse", [cx - top - 1, 0, cx + top + 1, 14])], VIOLET_LIGHT, VIOLET)
    if face is not None:
        fx = cx + 10 * face
        p.poly([(fx, 8), (fx + 4, 12), (fx, 16), (fx - 4, 12)], CRYSTAL, line=DETAIL)
    return p.finish()


def draw_fur_mantle(d):
    """The Barbarian's ochre hide vest under a thick fur mantle, wider than
    the body, with bone toggles and a wide belt."""
    p = Pen(BODY)
    w, h = BODY
    cx, top, bottom, shapes = torso_shapes(d, pad=1.5)
    face = FACE[d]
    vest = p.blob(shapes, OCHRE, OCHRE_SHADE)
    p.blob([("rect", [cx - bottom - 2, h - 16, cx + bottom + 2, h - 9], 1.5)], FUR_SHADE, line=DETAIL, clip=vest)
    if face is not None:
        bx = cx + 12 * face
        p.rect([bx - 4, h - 17, bx + 4, h - 8], BONE, radius=1.5, line=DETAIL)
    # The fur mantle: tufts piled over the shoulders, past the body's sides.
    tufts = 7
    span = top + 9
    shapes = []
    for k in range(tufts):
        x = cx - span + 2 * span * k / (tufts - 1)
        y = 8 + 3.5 * abs(k - (tufts - 1) / 2) / ((tufts - 1) / 2)
        shapes.append(("ellipse", [x - 7, y - 7, x + 7, y + 7]))
    p.blob(shapes, FUR_LIGHT, FUR)
    for k in range(tufts):
        x = cx - span + 2 * span * k / (tufts - 1)
        y = 8 + 3.5 * abs(k - (tufts - 1) / 2) / ((tufts - 1) / 2)
        p.arc([x - 4, y - 3, x + 3, y + 4], 200, 300, FUR_SHADE, 0.8)
    if face is not None:
        tx = cx + 8 * face
        for y in (17, 22):
            p.rect([tx - 4.5, y, tx + 4.5, y + 2.6], BONE, radius=1, line=DETAIL)
    return p.finish()


# --- Head: big and round, the family's face ---

def head_box(d, grow=0.0):
    w, h = HEAD
    rx = 27 * (0.92 + 0.08 * WIDTH[d]) + grow
    ry = 23 + grow
    cy = h - 2 - 23
    return [w / 2 - rx, cy - ry, w / 2 + rx, cy + ry]


def draw_base_head(d):
    p = Pen(HEAD)
    box = head_box(d)
    x0, y0, x1, y1 = box
    cy = (y0 + y1) / 2
    face = FACE[d]
    if face is None:
        # Seen from behind: hair all over, an ear peeking out (NE).
        if d == "NE":
            p.blob([("ellipse", [x1 - 7, cy - 1, x1 + 2, cy + 9])], SKIN, SKIN_SHADE)
        p.blob([("ellipse", box), ("ellipse", [x0 + 2, cy, x1 - 2, y1 + 1.5])], HAIR, HAIR_SHADE)
        p.arc([x0 + 7, y0 + 5, x1 - 7, y1 - 9], 200, 250, HAIR_LIGHT, 1.6)
        for k in (-1, 1):
            sx = (x0 + x1) / 2 + k * 9
            p.arc([sx - 6, cy + 4, sx + 6, y1 - 1], 60, 120, HAIR_SHADE, 0.9)
        return p.finish()
    cx = (x0 + x1) / 2 + 15 * face
    # Ears on the sides, behind the head.
    ears = []
    if face < 0.3:
        ears.append(x0 + 1)
        ears.append(x1 - 1)
    else:
        ears.append(x0 + 13 - 10 * face)
    for ex in ears:
        p.blob([("ellipse", [ex - 5, cy - 1, ex + 5, cy + 10])], SKIN, SKIN_SHADE)
    p.blob([("ellipse", box)], SKIN, SKIN_SHADE)
    # Hair: a round mop over the top half with a fringe, side locks, more of
    # it at the back of the head when turned, and a tuft on the crown.
    hair = [("chord", [x0 - 1, y0 - 1.5, x1 + 1, y1], 180, 360),
            ("poly", [(cx - 4, y0 + 1), (cx + 1, y0 - 6), (cx + 6, y0 - 4), (cx + 3, y0 + 2)])]
    fringe_y = cy - 3
    for k in range(-3, 4):
        fx = cx + k * 6
        if x0 + 3 < fx < x1 - 3:
            hair.append(("ellipse", [fx - 4.5, fringe_y - 6, fx + 4.5, fringe_y + 3]))
    if face < 0.3:
        hair.append(("ellipse", [x0 - 1.5, cy - 8, x0 + 7, cy + 7]))
        hair.append(("ellipse", [x1 - 7, cy - 8, x1 + 1.5, cy + 7]))
    else:
        # The back of the head, away from the face.
        back = x0 + (x1 - x0) * (0.62 - 0.22 * face)
        hair.append(("ellipse", [x0 - 1.5, y0 - 1, back, y1 - 3]))
    p.blob(hair, HAIR, HAIR_SHADE)
    p.arc([x0 + 7, y0 + 3, x1 - 7, y1 - 10], 205, 245, HAIR_LIGHT, 1.6)
    # Big round ink eyes with a glint, blush under them, a small smile.
    eye_y = cy + 5
    eyes = [cx - 9, cx + 9] if face < 0.6 else [cx + 4]
    for ex in eyes:
        p.ellipse([ex - 3.3, eye_y - 5, ex + 3.3, eye_y + 5], INK, line=0)
        p.ellipse([ex - 2.2, eye_y - 3.8, ex + 0.2, eye_y - 1.2], SHINE, line=0)
        p.ellipse([ex - 4.5, eye_y + 5.5, ex + 2.5, eye_y + 8.5], BLUSH, line=0)
    mx = cx + (0 if face < 0.6 else 9)
    p.arc([mx - 2.5, eye_y + 3.5, mx + 2.5, eye_y + 8], 20, 160, INK, 0.9)
    return p.finish()


def draw_cap(d):
    """A rounded leather cap with ear flaps and a stitched seam: the face
    stays visible."""
    p = Pen(HEAD)
    x0, y0, x1, y1 = head_box(d, grow=2.5)
    cy = (y0 + y1) / 2
    face = FACE[d]
    shapes = [("chord", [x0, y0, x1, y1], 180, 360), ("rect", [x0, cy - 6, x1, cy + 1], 3)]
    if face is None:
        shapes.append(("chord", [x0, y0, x1, y1 - 5], 0, 180))
    elif face < 0.3:
        shapes += [("rect", [x0 - 1, cy - 4, x0 + 7, cy + 10], 3), ("rect", [x1 - 7, cy - 4, x1 + 1, cy + 10], 3)]
    else:
        shapes.append(("pie", [x0, y0, x1, y1 - 2], 120, 270))
    p.blob(shapes, LEATHER, LEATHER_SHADE)
    p.blob([("rect", [x0 - 1, cy - 4, x1 + 1, cy + 1.5], 2)], LEATHER_SHADE)
    sx = (x0 + x1) / 2 + (10 * face if face is not None else 0)
    for k in range(5):
        y = y0 + 4 + k * 3.6
        p.line([(sx - 1.6, y), (sx + 1.6, y + 1.6)], LEATHER_LIGHT, 0.9)
    p.arc([x0 + 6, y0 + 3, x1 - 6, y1 - 8], 205, 245, LEATHER_LIGHT, 1.6)
    return p.finish()


def draw_iron_helm(d):
    """The Brigand Chief's Iron Helm: an open kettle helm with a wide brim
    (the face shows), a nasal bar, rivets and a red plume."""
    p = Pen(HEAD)
    w, h = HEAD
    x0, y0, x1, y1 = head_box(d, grow=2.5)
    cy = (y0 + y1) / 2
    face = FACE[d]
    brim = cy - 3
    # Plume on the crest, trailing away from the face.
    trail = -7 * face if face is not None else 0
    p.blob([("poly", [(w / 2 - 4, y0 + 5), (w / 2 + 4, y0 + 5), (w / 2 + 6 + trail, y0 - 4),
                      (w / 2 - 2 + trail, y0 - 5)])], PLUME, PLUME_SHADE)
    dome = [("chord", [x0 + 1, y0, x1 - 1, y1], 180, 360), ("rect", [x0 + 1, cy - 6, x1 - 1, brim], 2)]
    if face is None:
        dome.append(("chord", [x0 + 1, y0, x1 - 1, y1 - 1], 0, 180))
    p.blob(dome, IRON, IRON_SHADE)
    if face is None:
        p.line([(x0 + 7, y1 - 8), (x1 - 7, y1 - 8)], IRON_SHADE, 1.4)
    p.blob([("ellipse", [x0 - 5, brim - 3.5, x1 + 5, brim + 3.5])], IRON_SHADE)
    for k in range(-2, 3):
        rx = w / 2 + k * (x1 - x0) / 6
        p.ellipse([rx - 1, brim - 1, rx + 1, brim + 1], IRON_LIGHT, line=0)
    if face is not None:
        nx = w / 2 + 15 * face
        p.blob([("rect", [nx - 1.8, brim, nx + 1.8, brim + 8], 1)], IRON, IRON_SHADE)
    p.arc([x0 + 6, y0 + 3, x1 - 6, y1 - 8], 205, 250, IRON_LIGHT, 2)
    return p.finish()


HAT = (80, 92)


def draw_wizard_hat(d):
    """The Wizard's big floppy pointed hat, its tip bent back, a gold band and
    a star. Drawn on a taller and wider canvas than the head, with the same
    bottom and center."""
    p = Pen(HAT)
    w, h = HAT
    dx, dy = (HAT[0] - HEAD[0]) / 2, HAT[1] - HEAD[1]
    x0, y0, x1, y1 = head_box(d, grow=2.5)
    x0, x1, y0, y1 = x0 + dx, x1 + dx, y0 + dy, y1 + dy
    face = FACE[d]
    brim = (y0 + y1) / 2 - 4
    lean = -12 * face if face is not None else 0
    if face is None:
        # From behind the hat covers the back of the head.
        p.blob([("chord", [x0, y0, x1, y1 - 6], 0, 180)], VIOLET, VIOLET_SHADE)
    # The cone, bent back at the tip.
    p.blob([("poly", [(x0 + 6, brim), (x1 - 6, brim), (w / 2 + 9 + lean * 0.4, y0 - 12),
                      (w / 2 + 3 + lean * 1.6, 3), (w / 2 + lean * 1.8, 1),
                      (w / 2 - 9 + lean * 0.4, y0 - 12)])], VIOLET, VIOLET_SHADE, off=(4, 2))
    # A gold band, and a wide floppy brim.
    p.blob([("rect", [x0 + 6, brim - 8, x1 - 6, brim - 2], 1.5)], GOLD, GOLD_SHADE)
    p.blob([("ellipse", [x0 - 8, brim - 6, x1 + 8, brim + 6])], VIOLET_LIGHT, VIOLET)
    if face is not None:
        sx = w / 2 + 9 * face
        sy = y0 - 6
        p.poly([(sx, sy - 6), (sx + 2, sy - 2), (sx + 6.5, sy - 1.5), (sx + 3, sy + 1.5), (sx + 4, sy + 6),
                (sx, sy + 3.5), (sx - 4, sy + 6), (sx - 3, sy + 1.5), (sx - 6.5, sy - 1.5), (sx - 2, sy - 2)],
               CRYSTAL, line=DETAIL)
    return p.finish()


HORNED = (108, 70)


def draw_horned_helm(d):
    """The Barbarian's horned iron helm: a riveted iron cap with a fur trim
    and two big bone horns curling out and up. Drawn on a wider and taller
    canvas than the head, with the same bottom and center."""
    p = Pen(HORNED)
    w, h = HORNED
    dx, dy = (HORNED[0] - HEAD[0]) / 2, HORNED[1] - HEAD[1]
    x0, y0, x1, y1 = head_box(d, grow=2.5)
    x0, x1, y0, y1 = x0 + dx, x1 + dx, y0 + dy, y1 + dy
    cy = (y0 + y1) / 2
    face = FACE[d]
    rim = cy - 3
    sides = [-1, 1] if d != "E" else [-1]
    dome = [("chord", [x0 + 1, y0, x1 - 1, y1], 180, 360), ("rect", [x0 + 1, cy - 6, x1 - 1, rim], 2)]
    if face is None:
        dome.append(("chord", [x0 + 1, y0, x1 - 1, y1 - 1], 0, 180))
    p.blob(dome, IRON, IRON_SHADE)
    for k in range(-1, 2):
        rx = w / 2 + k * (x1 - x0) / 5
        p.ellipse([rx - 1.3, y0 + 8, rx + 1.3, y0 + 10.6], IRON_LIGHT, line=0)
    p.arc([x0 + 6, y0 + 3, x1 - 6, y1 - 8], 205, 250, IRON_LIGHT, 2)
    # A fur trim around the rim.
    trim = []
    for k in range(8):
        fx = x0 + (x1 - x0) * k / 7
        trim.append(("ellipse", [fx - 5, rim - 5, fx + 5, rim + 4]))
    p.blob(trim, FUR_LIGHT, FUR)
    # Horns: out from the sides and curling up, drawn over the rim.
    for side in sides:
        base = x0 + 3 if side < 0 else x1 - 3
        horn = [(base - side * 3, rim - 3), (base + side * 10, rim - 6), (base + side * 19, rim - 13),
                (base + side * 23, y0 - 12), (base + side * 15, rim - 17), (base + side * 6, rim - 13),
                (base - side * 3, rim - 11)]
        p.blob([("poly", horn)], BONE, BONE_SHADE, off=(1.5, 2.5))
        for t in (0.35, 0.6):
            hx = base + side * (6 + 13 * t)
            hy = rim - 8 - 8 * t
            p.line([(hx - 2.5, hy - 2.5), (hx + 2.5, hy + 2.5)], BONE_SHADE, 0.8)
    return p.finish()


# --- Arms: a short puffy sleeve and a big round mitten hand ---

HAND = (9, 16.5)
HAND_R = 6.8


def hand(p, fill, shade):
    x, y = HAND
    p.blob([("ellipse", [x - HAND_R, y - HAND_R, x + HAND_R, y + HAND_R])], fill, shade, off=(1.6, 1.6))


def draw_base_arm():
    p = Pen(ARM)
    w, _ = ARM
    p.blob([("capsule", (w / 2, 5), (w / 2, 11), 12)], LINEN, LINEN_SHADE, off=(1.8, 1))
    hand(p, SKIN, SKIN_SHADE)
    return p.finish()


def draw_gloves():
    p = Pen(ARM)
    w, _ = ARM
    p.blob([("rect", [w / 2 - 6.5, 6, w / 2 + 6.5, 13], 2.5)], LEATHER_SHADE, STRAP, off=(1.6, 1))
    p.line([(w / 2 - 6, 8.5), (w / 2 + 6, 9.2)], STRAP, 1)
    hand(p, LEATHER, LEATHER_SHADE)
    return p.finish()


def draw_iron_bracers():
    """An iron bracer on the forearm with a fur cuff, over a hide mitten."""
    p = Pen(ARM)
    w, _ = ARM
    p.blob([("rect", [w / 2 - 7, 5, w / 2 + 7, 13], 2.5)], IRON, IRON_SHADE, off=(1.6, 1))
    p.line([(w / 2 + 3.5, 6.5), (w / 2 + 3.5, 11.5)], IRON_LIGHT, 0.9)
    p.blob([("ellipse", [w / 2 - 8, 1.5, w / 2 + 8, 7.5])], FUR_LIGHT, FUR, off=(1.4, 1))
    hand(p, OCHRE_SHADE, FUR_SHADE)
    return p.finish()


def draw_spellweave_gloves():
    """Long violet gloves with a gold band and a crystal at the wrist."""
    p = Pen(ARM)
    w, _ = ARM
    p.blob([("rect", [w / 2 - 6.5, 4, w / 2 + 6.5, 13], 2.5)], VIOLET, VIOLET_SHADE, off=(1.6, 1))
    p.line([(w / 2 - 6, 7), (w / 2 + 6, 7.6)], GOLD, 1.1)
    hand(p, VIOLET_LIGHT, VIOLET)
    p.poly([(w / 2, 9.2), (w / 2 + 2, 11.2), (w / 2, 13.2), (w / 2 - 2, 11.2)], CRYSTAL, line=DETAIL)
    return p.finish()


# --- Weapons: oversized and chunky, grip at the top ---
# Each is drawn pointing down its canvas, the grip at the top center, so the
# hand closes over it. Lengths roughly follow the moves' reach in the sim.

def draw_club():
    p = Pen((26, 60), WEAPON_SCALE)
    w, h = 26, 60
    c = w / 2
    p.blob([("rect", [c - 3.2, 0.5, c + 3.2, 26], 2.5),
            ("poly", [(c - 4, 20), (c + 4, 20), (c + 11, h - 12), (c - 11, h - 12)]),
            ("ellipse", [c - 11.5, h - 24, c + 11.5, h - 1])], WOOD, WOOD_SHADE)
    p.rect([c - 4, 4, c + 4, 12], STRAP, radius=1.5, line=DETAIL)
    for x, y in ((c - 5, h - 16), (c + 3, h - 26), (c - 2, h - 8), (c + 6, h - 12)):
        p.ellipse([x - 1.6, y - 1.6, x + 1.6, y + 1.6], IRON_LIGHT, line=DETAIL)
    p.arc([c - 8, h - 22, c + 4, h - 5], 140, 220, WOOD_LIGHT, 1.4)
    return p.finish()


def draw_spear():
    p = Pen((20, 98), WEAPON_SCALE)
    w, h = 20, 98
    c = w / 2
    p.blob([("rect", [c - 2.5, 0.5, c + 2.5, h - 22], 2)], WOOD, WOOD_SHADE, off=(1.4, 0))
    p.rect([c - 3.5, h - 28, c + 3.5, h - 21], STRAP, radius=1, line=DETAIL)
    p.blob([("poly", [(c, h - 1), (c - 7.5, h - 13), (c - 3, h - 26), (c + 3, h - 26), (c + 7.5, h - 13)])],
           STEEL, STEEL_SHADE, off=(2, 0))
    p.line([(c, h - 24), (c, h - 5)], STEEL_SHADE, 0.8)
    return p.finish()


def draw_sword():
    p = Pen((30, 76), WEAPON_SCALE)
    w, h = 30, 76
    c = w / 2
    p.blob([("ellipse", [c - 4, 0.5, c + 4, 7])], GOLD, GOLD_SHADE, off=(1, 1))
    p.rect([c - 2.8, 5.5, c + 2.8, 14], STRAP, radius=1, line=DETAIL)
    p.blob([("poly", [(c - 6, 17), (c + 6, 17), (c + 5.5, h - 13), (c, h - 1), (c - 5.5, h - 13)])],
           STEEL, STEEL_SHADE, off=(2.2, 0))
    p.line([(c, 20), (c, h - 12)], STEEL_SHADE, 0.9)
    p.blob([("rect", [c - 13, 13, c + 13, 18.5], 2.5)], GOLD, GOLD_SHADE, off=(0.8, 1.5))
    return p.finish()


def draw_round_shield():
    """A big Viking round shield: painted planks in crimson and bone
    quarters, an iron rim with rivets and a domed iron boss."""
    p = Pen(SHIELD)
    w, h = SHIELD
    c = w / 2
    p.blob([("ellipse", [1, 1, w - 1, h - 1])], IRON, IRON_SHADE)
    face = p.mask([("ellipse", [5, 5, w - 5, h - 5])])
    p.img.paste(BONE, (0, 0, *p.px), face)
    # Painted quarters: crimson wedges twisting round the boss.
    for k in range(4):
        a = math.radians(90 * k - 15)
        b = math.radians(90 * k + 30)
        pts = [(c, c)]
        for t in range(9):
            ang = a + (b - a) * t / 8
            pts.append((c + math.cos(ang) * c, c + math.sin(ang) * c))
        pts.append((c + math.cos(b + 0.6) * 9, c + math.sin(b + 0.6) * 9))
        p.blob([("poly", pts)], SCARF, line=0, clip=face)
    # Planks, and the shadow tone on the lower right.
    p.blob([("rect", [c + x * 8.5 - 0.4, 0, c + x * 8.5 + 0.4, h], 0) for x in range(-3, 4)],
           (60, 40, 30, 110), line=0, clip=face)
    shade = ImageChops.subtract(face, p._shift(face, -3, -3))
    p.img.paste((40, 24, 24, 70), (0, 0, *p.px), shade)
    for a in range(0, 360, 30):
        rx = c + math.cos(math.radians(a)) * (c - 3)
        ry = c + math.sin(math.radians(a)) * (c - 3)
        p.ellipse([rx - 1.2, ry - 1.2, rx + 1.2, ry + 1.2], IRON_LIGHT, line=DETAIL)
    p.blob([("ellipse", [c - 11, c - 11, c + 11, c + 11])], IRON_SHADE)
    p.blob([("ellipse", [c - 8.5, c - 8.5, c + 8.5, c + 8.5])], IRON, IRON_SHADE, off=(2, 2))
    p.ellipse([c - 5, c - 5.5, c - 1, c - 1.5], IRON_LIGHT, line=0)
    return p.finish()


def draw_staff():
    p = Pen((24, 92), WEAPON_SCALE)
    w, h = 24, 92
    c = w / 2
    p.blob([("rect", [c - 2.8, 0.5, c + 2.8, h - 18], 2.5)], WOOD, WOOD_SHADE, off=(1.5, 0))
    for y in (h - 46, h - 64):
        p.ellipse([c - 4, y - 2, c + 4, y + 2], WOOD_SHADE, line=DETAIL)
    # Claws holding the crystal.
    p.blob([("capsule", (c - 7, h - 26), (c - 2.5, h - 16), 3), ("capsule", (c + 7, h - 26), (c + 2.5, h - 16), 3)],
           WOOD, WOOD_SHADE)
    p.blob([("poly", [(c, h - 1), (c - 8.5, h - 12), (c, h - 27), (c + 8.5, h - 12)])], ARCANE, ARCANE_SHADE,
           off=(2.5, 0))
    p.poly([(c - 1.5, h - 13), (c - 4.5, h - 12), (c - 1.5, h - 20)], ARCANE_LIGHT, line=0)
    return p.finish()


def draw_sacred_mace():
    p = Pen((30, 70), WEAPON_SCALE)
    w, h = 30, 70
    c = w / 2
    p.blob([("rect", [c - 2.8, 0.5, c + 2.8, h - 24], 2)], WOOD_SHADE, STRAP, off=(1.5, 0))
    p.blob([("rect", [c - 6, h - 32, c + 6, h - 25], 1.5)], GOLD, GOLD_SHADE)
    p.blob([("poly", [(c - 12, h - 25), (c + 12, h - 25), (c + 12, h - 9), (c, h - 1), (c - 12, h - 9)])],
           STEEL, STEEL_SHADE, off=(2.5, 0))
    for x in (c - 6, c + 6):
        p.line([(x, h - 23), (x, h - 7)], STEEL_SHADE, 0.9)
    p.poly([(c - 1.3, h - 21), (c + 1.3, h - 21), (c + 1.3, h - 17.5), (c + 4, h - 17.5), (c + 4, h - 14.8),
            (c + 1.3, h - 14.8), (c + 1.3, h - 9), (c - 1.3, h - 9), (c - 1.3, h - 14.8), (c - 4, h - 14.8),
            (c - 4, h - 17.5), (c - 1.3, h - 17.5)], GOLD, line=DETAIL)
    return p.finish()


def draw_hunting_bow():
    # Centered on the hand, its belly toward +x (the aim).
    p = Pen((30, 78), WEAPON_SCALE)
    w, h = 30, 78
    c = w / 2
    p.line([(c - 6, 4), (c - 6, h - 4)], STRING, 0.9)
    stave = Image.new("L", p.px, 0)
    d = ImageDraw.Draw(stave)
    d.arc(p._box([c - 24, 2, c + 10, h - 2]), 270, 90, fill=255, width=p._w(5))
    for x, y in ((c - 6, 4), (c - 6, h - 4)):
        r = 2.5 * p.k
        d.ellipse([x * p.k - r, y * p.k - r, x * p.k + r, y * p.k + r], fill=255)
    p.img.paste(WOOD, (0, 0, *p.px), stave)
    p.img.paste(WOOD_SHADE, (0, 0, *p.px), ImageChops.subtract(stave, p._shift(stave, -1.6, 0)))
    p.blob([("rect", [c + 4.5, h / 2 - 7, c + 11.5, h / 2 + 7], 2)], STRAP, line=DETAIL)
    return p.finish()


def draw_war_hammer():
    p = Pen((38, 72), WEAPON_SCALE)
    w, h = 38, 72
    c = w / 2
    p.blob([("rect", [c - 3, 0.5, c + 3, h - 22], 2.5)], WOOD, WOOD_SHADE, off=(1.5, 0))
    p.rect([c - 4, 6, c + 4, 16], STRAP, radius=1.5, line=DETAIL)
    p.blob([("rect", [c - 17, h - 27, c + 17, h - 2], 4)], IRON, IRON_SHADE, off=(2.5, 2.5))
    p.blob([("rect", [c - 17, h - 27, c + 17, h - 20], 3)], IRON_SHADE, line=DETAIL)
    p.blob([("rect", [c - 5, h - 29, c + 5, h - 24], 1.5)], IRON_SHADE)
    for x in (c - 11, c + 11):
        p.ellipse([x - 1.6, h - 12, x + 1.6, h - 8.8], IRON_LIGHT, line=0)
    p.line([(c - 13, h - 17), (c - 13, h - 6)], IRON_LIGHT, 1.2)
    return p.finish()


def draw_greatmaul():
    p = Pen((54, 96), WEAPON_SCALE)
    w, h = 54, 96
    c = w / 2
    p.blob([("rect", [c - 3.5, 0.5, c + 3.5, h - 30], 3)], WOOD_SHADE, STRAP, off=(1.6, 0))
    for y in (8, 30):
        p.rect([c - 4.5, y, c + 4.5, y + 8], STRAP, radius=1.5, line=DETAIL)
    p.blob([("rect", [c - 24, h - 38, c + 24, h - 2], 6)], IRON, IRON_SHADE, off=(3.5, 3))
    p.blob([("rect", [c - 24, h - 38, c + 24, h - 29], 5)], IRON_SHADE, line=DETAIL)
    p.blob([("rect", [c - 6, h - 29, c + 6, h - 2], 1.5)], IRON_SHADE, line=DETAIL)
    for x in (c - 16, c + 16):
        p.ellipse([x - 2.3, h - 19, x + 2.3, h - 14.4], IRON_LIGHT, line=DETAIL)
    p.line([(c - 20, h - 25), (c - 20, h - 7)], IRON_LIGHT, 1.4)
    return p.finish()


def draw_wand():
    p = Pen((16, 44), WEAPON_SCALE)
    w, h = 16, 44
    c = w / 2
    p.rect([c - 2.8, 0.5, c + 2.8, 12], STRAP, radius=1.5, line=DETAIL)
    p.blob([("ellipse", [c - 4, 10, c + 4, 16])], GOLD, GOLD_SHADE, off=(1, 1))
    p.blob([("poly", [(c - 2.3, 15), (c + 2.3, 15), (c + 1.3, h - 13), (c - 1.3, h - 13)])], WOOD, WOOD_SHADE, off=(1, 0))
    p.blob([("ellipse", [c - 6, h - 16, c + 6, h - 3])], ARCANE, ARCANE_SHADE, off=(2, 2))
    p.ellipse([c - 3.5, h - 13.5, c - 0.5, h - 10.5], ARCANE_LIGHT, line=0)
    return p.finish()


def draw_catalyst():
    p = Pen((34, 44), WEAPON_SCALE)
    w, h = 34, 44
    c = w / 2
    p.rect([c - 2.8, 0.5, c + 2.8, 12], STRAP, radius=1.5, line=DETAIL)
    p.blob([("chord", [c - 11, 8, c + 11, 24], 0, 180)], GOLD, GOLD_SHADE, off=(1.5, 1.5))
    p.blob([("ellipse", [c - 12.5, 13, c + 12.5, h - 2])], ARCANE, ARCANE_SHADE, off=(3, 3))
    p.poly([(c, 17), (c + 6.5, (13 + h) / 2 + 1), (c, h - 7), (c - 6.5, (13 + h) / 2 + 1)], ARCANE_LIGHT, line=DETAIL)
    p.ellipse([c - 8, 18, c - 4, 22], SHINE, line=0)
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
