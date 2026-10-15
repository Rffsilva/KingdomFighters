"""Placeholder art for the Scholar preset (see tools/gen_placeholder_art.py,
which runs main() at its end): the Litany Scroll, the Codex of Ages and the
Runescribe set (cowl, inkbound gloves, robe, breeches), in the same style.

Run from the project root:  python3 tools/gen_placeholder_art.py
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from gen_placeholder_art import *  # noqa: E402,F401,F403

# The Scholar's colors: ink-blue cloth, old parchment, gold runes.
INKBLUE = (52, 70, 112, 255)
INKBLUE_SHADE = (34, 46, 80, 255)
INKBLUE_LIGHT = (86, 110, 160, 255)
PARCH = (238, 222, 180, 255)
PARCH_SHADE = (198, 172, 124, 255)
SCRIPT = (90, 62, 46, 255)
TOME = (128, 44, 40, 255)
TOME_SHADE = (88, 28, 28, 255)


def _rune(p, x, y, s=1.0, color=GOLD):
    """A tiny glowing glyph: a diamond with a cross."""
    p.line([(x, y - 2.6 * s), (x + 2 * s, y), (x, y + 2.6 * s), (x - 2 * s, y), (x, y - 2.6 * s)], color, 0.8)
    p.line([(x - 1.2 * s, y), (x + 1.2 * s, y)], color, 0.6)


# --- Weapons ---

def draw_litany_scroll():
    """A wooden roller held at the top, a long parchment hanging from it with
    lines of script and a gold rune, a second roller weighing it down."""
    p = Pen((22, 50), WEAPON_SCALE)
    w, h = 22, 50
    c = w / 2
    p.rect([c - 2.6, 0.5, c + 2.6, 9], WOOD, radius=1.4, line=DETAIL)
    p.blob([("capsule", (c - 9, 10), (c + 9, 10), 4.5)], WOOD_LIGHT, WOOD_SHADE, off=(1, 1))
    sheet = p.blob([("rect", [c - 7.5, 11, c + 7.5, h - 7], 1)], PARCH, PARCH_SHADE, off=(1.6, 0))
    for y in range(15, int(h - 12), 4):
        p.line([(c - 5, y), (c + (3 if y % 8 else 5), y)], SCRIPT, 0.7)
    _rune(p, c, h - 15, 1.4, GOLD_SHADE)
    p.blob([("capsule", (c - 9, h - 6), (c + 9, h - 6), 4.5)], WOOD_LIGHT, WOOD_SHADE, off=(1, 1))
    p.blob([("ellipse", [c + 6.5, h - 5, c + 10.5, h - 1])], SCARF, SCARF_SHADE, off=(0.8, 0.8))
    return p.finish()


def draw_codex_of_ages():
    """A heavy red-bound tome hanging from a short iron chain, gold corners
    and a glowing rune on its cover."""
    p = Pen((34, 64), WEAPON_SCALE)
    w, h = 34, 64
    c = w / 2
    p.rect([c - 2.6, 0.5, c + 2.6, 10], STRAP, radius=1.4, line=DETAIL)
    for y in (12, 17, 22):
        p.ellipse([c - 2.2, y - 2.5, c + 2.2, y + 2.5], IRON, line=DETAIL)
    # Pages peeking out, then the cover.
    p.blob([("rect", [c - 12, 25, c + 14, h - 2], 2)], PARCH, PARCH_SHADE)
    p.blob([("rect", [c - 14, 24, c + 12, h - 3], 2.5)], TOME, TOME_SHADE, off=(2.5, 2))
    p.blob([("rect", [c - 14, 24, c - 10, h - 3], 1.5)], TOME_SHADE, line=DETAIL)
    for x, y in ((c - 14, 24), (c + 12, 24), (c - 14, h - 3), (c + 12, h - 3)):
        p.blob([("ellipse", [x - 2.6, y - 2.6, x + 2.6, y + 2.6])], GOLD, GOLD_SHADE, off=(0.8, 0.8))
    cy = (24 + h - 3) / 2
    p.ellipse([c - 6, cy - 7, c + 8, cy + 7], GOLD_SHADE, line=DETAIL)
    _rune(p, c + 1, cy, 2.0, PARCH)
    return p.finish()


# --- Armor ---

def draw_runescribe_cowl(d):
    """An ink-blue hood over the head and down to the shoulders, the face
    showing, a gold rune stitched over the brow."""
    p = Pen(HEAD)
    w, h = HEAD
    x0, y0, x1, y1 = head_box(d, grow=3)
    cy = (y0 + y1) / 2
    face = FACE[d]
    shapes = [("chord", [x0, y0 - 2, x1, y1], 180, 360), ("rect", [x0, cy - 6, x1, cy - 2], 4)]
    if face is None:
        shapes.append(("chord", [x0, y0, x1, y1 + 2], 0, 180))
    elif face < 0.3:
        shapes += [("rect", [x0 - 1, cy - 4, x0 + 8, y1 - 2], 4), ("rect", [x1 - 8, cy - 4, x1 + 1, y1 - 2], 4)]
    else:
        shapes += [("pie", [x0, y0, x1, y1 + 2], 110, 270), ("rect", [x0 - 1, cy - 4, x0 + 9, y1 - 1], 4)]
    p.blob(shapes, INKBLUE, INKBLUE_SHADE)
    # The hood's rim around the face.
    if face is not None:
        fx = w / 2 + 12 * face
        p.arc([fx - 20, y0 + 6, fx + 20, y1 + 10], 190, 350, INKBLUE_LIGHT, 2.2)
        _rune(p, fx, y0 + 6, 1.4)
    else:
        # A peaked point at the back.
        p.blob([("poly", [(w / 2 - 6, y0 + 2), (w / 2 + 6, y0 + 2), (w / 2 + 2, y0 - 5)])], INKBLUE, INKBLUE_SHADE)
    p.arc([x0 + 6, y0 + 2, x1 - 6, y1 - 8], 205, 245, INKBLUE_LIGHT, 1.6)
    return p.finish()


def draw_inkbound_gloves():
    """Ink-blue wraps on the forearm bound with a parchment strip; the
    fingers stay bare and ink-stained."""
    p = Pen(ARM)
    w, _ = ARM
    p.blob([("rect", [w / 2 - 6.5, 4, w / 2 + 6.5, 13], 2.5)], INKBLUE, INKBLUE_SHADE, off=(1.6, 1))
    p.line([(w / 2 - 6, 7.5), (w / 2 + 6, 9.5)], PARCH, 1.3)
    hand(p, SKIN, SKIN_SHADE)
    p.ellipse([w / 2 - 3, 16, w / 2 - 0.5, 18.5], SCRIPT, line=0)
    return p.finish()


def draw_runescribe_robe(d):
    """A long ink-blue robe with a parchment-lined collar, a sash of scrolls
    across the chest and gold runes along the hem."""
    p = Pen(BODY)
    w, h = BODY
    cx, top, bottom, shapes = torso_shapes(d, pad=1.5)
    face = FACE[d]
    robe = p.blob(shapes, INKBLUE, INKBLUE_SHADE)
    p.blob([("rect", [cx - bottom - 2, h - 5, cx + bottom + 2, h], 0)], INKBLUE_SHADE, line=DETAIL, clip=robe)
    for k in range(-2, 3):
        _rune(p, cx + k * bottom / 2.6, h - 9, 0.9)
    if face is not None:
        fx = cx + 10 * face
        # A strap of parchment across the chest, with rolled scrolls on it.
        p.blob([("poly", [(fx - 16, 8), (fx - 11, 6), (fx + 15, h - 14), (fx + 10, h - 11)])], PARCH, PARCH_SHADE,
               clip=robe)
        for t in (0.35, 0.65):
            sx = fx - 13 + 26 * t
            sy = 7 + (h - 20) * t
            p.blob([("capsule", (sx - 3, sy - 3), (sx + 3, sy + 3), 4)], PARCH, PARCH_SHADE, off=(0.8, 0.8))
    # The collar, lined with parchment.
    p.blob([("ellipse", [cx - top - 2, 0, cx + top + 2, 14])], INKBLUE_LIGHT, INKBLUE)
    p.arc([cx - top + 2, 2, cx + top - 2, 13], 20, 160, PARCH, 1.6)
    return p.finish()


def draw_runescribe_breeches(d, frame):
    """Loose ink-blue breeches under the robe's skirt, a parchment wrap above
    the shoe."""
    p = Pen(LEGS)
    for hip, foot, dy, i in legs_of(d, frame):
        far = d == "E" and i == 1
        fy = foot_y(dy)
        p.blob([("capsule", (hip, HIP_Y + 2), (foot, fy - 3.5), 14)], INKBLUE_SHADE if far else INKBLUE,
               INKBLUE_SHADE)
        p.line([(foot - 6.5, fy - 6.5), (foot + 6.5, fy - 5)], PARCH, 1.4)
    w, _ = LEGS
    hw = 17 * WIDTH[d] + 5
    p.blob([("poly", [(w / 2 - hw + 3, 0), (w / 2 + hw - 3, 0), (w / 2 + hw + 1, 11), (w / 2 - hw - 1, 11)]),
            ("rect", [w / 2 - hw + 3, 0, w / 2 + hw - 3, 6], 3)], INKBLUE, INKBLUE_SHADE)
    p.line([(w / 2 - hw, 9.6), (w / 2 + hw, 9.6)], GOLD_SHADE, 1.2)
    return p.finish()


def main():
    for d in DIRS:
        save(draw_runescribe_cowl(d), "armor", "runescribe_cowl", f"head_{d}.png")
        save(draw_runescribe_robe(d), "armor", "runescribe_robe", f"body_{d}.png")
        for f in range(WALK_FRAMES + 1):
            save(draw_runescribe_breeches(d, f), "armor", "runescribe_breeches", f"legs_{d}_{f}.png")
    save(draw_inkbound_gloves(), "armor", "inkbound_gloves", "arm.png")
    save(draw_litany_scroll(), "weapons", "litany_scroll", "weapon.png")
    save(draw_codex_of_ages(), "weapons", "codex_of_ages", "weapon.png")


if __name__ == "__main__":
    main()
