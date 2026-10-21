"""Placeholder art for the Ranger preset: the Kestrel Throwing Knives, the
other Throwing Weapons (Ironleaf Shuriken, Moonring Chakram, Nightfang Kunai),
the Wasp Hand Crossbow, the Galewing Recurve and the Duelist set (plumed hat,
fencing gloves, doublet, breeches). Run through tools/gen_placeholder_art.py."""

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from gen_placeholder_art import *  # noqa: E402,F401,F403

# The duelist's colors: a midnight teal doublet with silver trim, a wine-red
# hat and plume, a white ruff, pale ash wood for the bow.
TEAL = (46, 92, 104, 255)
TEAL_SHADE = (28, 60, 72, 255)
TEAL_LIGHT = (86, 140, 150, 255)
WINE = (128, 34, 52, 255)
WINE_SHADE = (84, 20, 36, 255)
WINE_LIGHT = (176, 64, 84, 255)
SILVER = (214, 220, 230, 255)
SILVER_SHADE = (140, 148, 166, 255)
RUFF = (246, 240, 228, 255)
RUFF_SHADE = (204, 196, 182, 255)
FEATHER = (244, 236, 220, 255)
FEATHER_SHADE = (196, 184, 164, 255)
ASH = (216, 190, 146, 255)
ASH_SHADE = (164, 136, 96, 255)
BOLT_RED = (190, 58, 52, 255)
BLACK_LEATHER = (58, 46, 50, 255)
BLACK_LEATHER_SHADE = (36, 28, 32, 255)


# --- Weapons (grip at the top, pointing down the canvas) ---

def draw_kestrel_knives():
    """A throwing knife: a ring pommel, a teal cord-wrapped grip, a leaf-shaped
    steel blade with no guard, so it leaves the hand cleanly."""
    p = Pen((18, 48), WEAPON_SCALE)
    w, h = 18, 48
    c = w / 2
    p.ellipse([c - 3.6, 0.5, c + 3.6, 7.5], SILVER, line=DETAIL)
    p.ellipse([c - 1.8, 2.3, c + 1.8, 5.7], SILVER_SHADE, line=0)
    p.rect([c - 2.2, 6.5, c + 2.2, 18], TEAL, radius=1.2, line=DETAIL)
    for y in (9, 12, 15):
        p.line([(c - 2, y), (c + 2, y + 1.2)], TEAL_LIGHT, 0.7)
    # The blade: a leaf, widest past the middle, to a sharp point.
    p.blob([("poly", [(c - 2.2, 18), (c + 2.2, 18), (c + 4, 32), (c, h - 0.5), (c - 4, 32)])],
           STEEL, STEEL_SHADE, off=(1.0, 0))
    p.line([(c, 20), (c, h - 6)], SHINE, 0.5)
    return p.finish()


def draw_ironleaf_shuriken():
    """A four-pointed throwing star of dark iron, pinched at its top point,
    a teal cord through the center hole."""
    p = Pen((30, 30), WEAPON_SCALE)
    c = 15
    pts = []
    for k in range(8):
        a = math.pi / 4 * k - math.pi / 2
        d = 14 if k % 2 == 0 else 4.5
        pts.append((c + math.cos(a) * d, c + math.sin(a) * d))
    p.blob([("poly", pts)], STEEL, STEEL_SHADE, off=(1.0, 1.0))
    p.ellipse([c - 2.6, c - 2.6, c + 2.6, c + 2.6], TEAL, line=DETAIL)
    p.line([(c - 0.5, 3), (c - 0.5, c - 4)], SHINE, 0.5)
    return p.finish()


def draw_moonring_chakram():
    """A flat steel ring with a sharpened outer edge, held by a leather wrap
    at its top."""
    p = Pen((40, 42), WEAPON_SCALE)
    c, cy = 20, 22
    p.blob([("ellipse", [c - 18, cy - 18, c + 18, cy + 18])], STEEL, STEEL_SHADE, off=(1.2, 1.2))
    p.blob([("ellipse", [c - 12, cy - 12, c + 12, cy + 12])], TEAL_SHADE, line=DETAIL)
    p.arc([c - 16, cy - 16, c + 16, cy + 16], 200, 320, SHINE, 0.8)
    p.rect([c - 5, 1, c + 5, 8], BLACK_LEATHER, radius=1.5, line=DETAIL)
    return p.finish()


def draw_nightfang_kunai():
    """A kunai: a ring pommel, a black cord grip and a broad diamond blade."""
    p = Pen((20, 50), WEAPON_SCALE)
    w, h = 20, 50
    c = w / 2
    p.ellipse([c - 4, 0.5, c + 4, 8.5], STEEL_SHADE, line=DETAIL)
    p.ellipse([c - 2, 2.5, c + 2, 6.5], BLACK_LEATHER_SHADE, line=0)
    p.rect([c - 2, 8, c + 2, 21], BLACK_LEATHER, radius=1, line=DETAIL)
    for y in (11, 14, 17):
        p.line([(c - 1.8, y), (c + 1.8, y + 1.2)], WINE, 0.7)
    p.blob([("poly", [(c - 2, 21), (c + 2, 21), (c + 5.5, 33), (c, h - 0.5), (c - 5.5, 33)])],
           STEEL, STEEL_SHADE, off=(1.0, 0))
    p.line([(c, 23), (c, h - 6)], SHINE, 0.5)
    return p.finish()


def draw_wasp_crossbow():
    """A small hand crossbow: a dark stock, a short steel prod across the
    front, a red-fletched bolt loaded."""
    p = Pen((44, 52), WEAPON_SCALE)
    w, h = 44, 52
    c = w / 2
    p.blob([("rect", [c - 3.2, 0.5, c + 3.2, 16], 2)], BLACK_LEATHER, BLACK_LEATHER_SHADE)
    p.blob([("rect", [c - 4.5, 12, c + 4.5, h - 8], 2.5)], WOOD_SHADE, STRAP, off=(1.5, 0))
    # The prod: a short bow across the front.
    stave = Image.new("L", p.px, 0)
    d = ImageDraw.Draw(stave)
    d.arc(p._box([c - 20, h - 24, c + 20, h - 8]), 0, 180, fill=255, width=p._w(3.2))
    p.img.paste(STEEL, (0, 0, *p.px), stave)
    p.img.paste(STEEL_SHADE, (0, 0, *p.px), ImageChops.subtract(stave, p._shift(stave, 0, -1.4)))
    p.line([(c - 19.5, h - 16), (c, h - 21), (c + 19.5, h - 16)], STRING, 0.8)
    # The loaded bolt.
    p.line([(c, 18), (c, h - 1.5)], WOOD_LIGHT, 1.4)
    p.poly([(c, h - 0.5), (c - 2.2, h - 5), (c + 2.2, h - 5)], STEEL, line=DETAIL)
    p.poly([(c, 20), (c - 2.6, 17), (c - 2.6, 23)], BOLT_RED, line=0)
    p.poly([(c, 20), (c + 2.6, 17), (c + 2.6, 23)], BOLT_RED, line=0)
    p.rect([c - 5, h - 12, c + 5, h - 8], SILVER, radius=1, line=DETAIL)
    return p.finish()


def draw_galewing_recurve():
    """A recurve bow of pale ash, tips curled forward, a teal grip and white
    feathers tied below the grip. Centered on the hand, belly toward +x."""
    p = Pen((34, 82), WEAPON_SCALE)
    w, h = 34, 82
    c = w / 2
    p.line([(c - 7, 5), (c - 7, h - 5)], STRING, 0.9)
    stave = Image.new("L", p.px, 0)
    d = ImageDraw.Draw(stave)
    d.arc(p._box([c - 25, 6, c + 9, h - 6]), 285, 75, fill=255, width=p._w(4.6))
    # The recurved tips, curling back toward the string.
    d.arc(p._box([c - 12, 0, c - 2, 12]), 90, 220, fill=255, width=p._w(3.2))
    d.arc(p._box([c - 12, h - 12, c - 2, h]), 140, 270, fill=255, width=p._w(3.2))
    p.img.paste(ASH, (0, 0, *p.px), stave)
    p.img.paste(ASH_SHADE, (0, 0, *p.px), ImageChops.subtract(stave, p._shift(stave, -1.4, 0)))
    p.blob([("rect", [c + 3.5, h / 2 - 7, c + 10.5, h / 2 + 7], 2)], TEAL, TEAL_SHADE, line=DETAIL)
    p.line([(c + 4, h / 2 - 3), (c + 10, h / 2 - 2)], SILVER, 0.8)
    p.line([(c + 4, h / 2 + 3), (c + 10, h / 2 + 4)], SILVER, 0.8)
    for k, x in enumerate((c + 6, c + 9)):
        y = h / 2 + 9
        p.line([(x, y - 2), (x - 1 + 2 * k, y + 2)], STRAP, 0.6)
        p.blob([("ellipse", [x - 1.8 + 2 * k, y + 1, x + 1.8 + 2 * k, y + 9])], FEATHER, FEATHER_SHADE,
               line=DETAIL, off=(0.6, 0.6))
    return p.finish()


# --- Armor ---

PLUMED = (88, 74)


def draw_duelist_plumed_hat(d):
    """A wide-brimmed wine-red hat, cocked to one side, with a silver band
    and a long white plume sweeping back. The face stays visible. Drawn on a
    wider and taller canvas than the head, with the same bottom and center."""
    p = Pen(PLUMED)
    w, h = PLUMED
    dx, dy = (PLUMED[0] - HEAD[0]) / 2, PLUMED[1] - HEAD[1]
    x0, y0, x1, y1 = head_box(d, grow=2.5)
    x0, x1, y0, y1 = x0 + dx, x1 + dx, y0 + dy, y1 + dy
    face = FACE[d]
    brim = (y0 + y1) / 2 - 3
    lean = -8 * face if face is not None else 0
    if face is None:
        p.blob([("chord", [x0, y0, x1, y1 - 6], 0, 180)], WINE, WINE_SHADE)
    # The plume first, so the crown sits over its quill.
    px = w / 2 + lean - 4
    p.blob([("poly", [(px, brim - 14), (px - 26, y0 - 18), (px - 34, y0 - 8), (px - 22, y0 - 4),
                      (px - 6, brim - 10)])], FEATHER, FEATHER_SHADE, off=(2, 2))
    for k in range(4):
        fx = px - 8 - 6 * k
        p.line([(fx, y0 - 3 - 3 * k), (fx - 3, y0 - 9 - 3 * k)], FEATHER_SHADE, 0.7)
    # The crown: a soft rounded dome.
    p.blob([("chord", [x0 + 8 + lean * 0.3, y0 - 6, x1 - 8 + lean * 0.3, brim + 10], 180, 360),
            ("rect", [x0 + 8 + lean * 0.3, brim - 8, x1 - 8 + lean * 0.3, brim], 2)], WINE, WINE_SHADE,
           off=(3, 2))
    p.blob([("rect", [x0 + 8 + lean * 0.3, brim - 7, x1 - 8 + lean * 0.3, brim - 2.5], 1)], SILVER, SILVER_SHADE,
           line=DETAIL)
    # The wide brim, tilted up on one side.
    tilt = 3 if face is not None else 0
    p.blob([("poly", [(x0 - 10, brim + tilt), (x0 - 4, brim - 6 - tilt), (x1 + 4, brim - 6 + tilt),
                      (x1 + 10, brim + 1 + tilt), (x1 - 4, brim + 5), (x0 + 4, brim + 5)])],
           WINE_LIGHT, WINE)
    if face is not None:
        bx = w / 2 + 10 * face + lean * 0.3
        p.blob([("ellipse", [bx - 3, brim - 8, bx + 3, brim - 2])], GOLD, GOLD_SHADE, line=DETAIL)
    return p.finish()


def draw_duelist_fencing_gloves():
    """Supple black gloves with a flared silver-trimmed cuff."""
    p = Pen(ARM)
    w, _ = ARM
    p.blob([("poly", [(w / 2 - 7.5, 5), (w / 2 + 7.5, 5), (w / 2 + 6, 12.5), (w / 2 - 6, 12.5)])],
           BLACK_LEATHER, BLACK_LEATHER_SHADE, off=(1.6, 1))
    p.line([(w / 2 - 7, 6), (w / 2 + 7, 6.5)], SILVER, 1)
    hand(p, BLACK_LEATHER, BLACK_LEATHER_SHADE)
    p.arc([HAND[0] - 4, HAND[1] - 5, HAND[0] + 2, HAND[1] + 1], 200, 250, SILVER_SHADE, 0.8)
    return p.finish()


def draw_duelist_doublet(d):
    """A fitted teal doublet with a silver button line, a slashed sash, a
    white ruff at the neck and a short wine cape over one shoulder."""
    p = Pen(BODY)
    w, h = BODY
    cx, top, bottom, shapes = torso_shapes(d, pad=0.8)
    face = FACE[d]
    vest = p.blob(shapes, TEAL, TEAL_SHADE)
    # A wine sash, knotted at the hip.
    p.blob([("rect", [cx - bottom - 2, h - 15, cx + bottom + 2, h - 10.5], 1)], WINE, WINE_SHADE, line=DETAIL,
           clip=vest)
    if face is not None:
        bx = cx + 11 * face
        # Silver buttons down the front, and the slashed panels.
        for y in range(13, h - 16, 4):
            p.ellipse([bx - 1.3, y - 1.3, bx + 1.3, y + 1.3], SILVER, line=DETAIL)
        for sx in (bx - 8, bx + 8):
            p.line([(sx, 14), (sx - 1, h - 18)], TEAL_LIGHT, 1.2)
        kx = cx - 16 * face
        p.blob([("poly", [(kx - 2, h - 13), (kx + 2, h - 13), (kx + 4, h - 3), (kx - 1, h - 4)])], WINE, WINE_SHADE)
    # A short cape over the far shoulder.
    if face is None or face > 0.3:
        tail = cx - 8 if face is None else cx - top * face
        p.blob([("poly", [(tail - 6, 6), (tail + 6, 6), (tail + 4, 26), (tail - 9, 24)])], WINE, WINE_SHADE)
    # The white ruff.
    p.blob([("ellipse", [cx - top + 3, 0, cx + top - 3, 11])], RUFF, RUFF_SHADE)
    for k in range(6):
        rx = cx - top + 7 + (2 * top - 14) * k / 5
        p.arc([rx - 3, 2, rx + 3, 9], 30, 150, RUFF_SHADE, 0.7)
    # Slim silver-edged shoulder caps.
    if d != "E":
        p.blob([("ellipse", [cx - top - 3, 5, cx - top + 8, 14])], TEAL_LIGHT, TEAL)
    p.blob([("ellipse", [cx + top - 8, 5, cx + top + 3, 14])], TEAL_LIGHT, TEAL)
    return p.finish()


def draw_duelist_breeches(d, frame):
    """Teal breeches tucked into tall black boots with folded cuffs."""
    p = Pen(LEGS)
    for hip, foot, dy, i in legs_of(d, frame):
        far = d == "E" and i == 1
        fy = foot_y(dy)
        p.blob([("capsule", (hip, HIP_Y + 2), (foot, fy - 3.5), 14)], TEAL_SHADE if far else TEAL, TEAL_SHADE)
        # The tall boot shaft and its folded cuff.
        p.blob([("capsule", (foot, fy - 9), (foot, fy - 3), 13)], BLACK_LEATHER_SHADE if far else BLACK_LEATHER,
               BLACK_LEATHER_SHADE)
        p.blob([("rect", [foot - 7.5, fy - 12, foot + 7.5, fy - 8.5], 1.5)], BLACK_LEATHER, BLACK_LEATHER_SHADE,
               line=DETAIL)
    hip_block(p, d, TEAL, TEAL_SHADE)
    return p.finish()


def main():
    for d in DIRS:
        save(draw_duelist_plumed_hat(d), "armor", "duelist_plumed_hat", f"head_{d}.png")
        save(draw_duelist_doublet(d), "armor", "duelist_doublet", f"body_{d}.png")
        for f in range(WALK_FRAMES + 1):
            save(draw_duelist_breeches(d, f), "armor", "duelist_breeches", f"legs_{d}_{f}.png")
    save(draw_duelist_fencing_gloves(), "armor", "duelist_fencing_gloves", "arm.png")
    save(draw_kestrel_knives(), "weapons", "kestrel_knives", "weapon.png")
    save(draw_ironleaf_shuriken(), "weapons", "ironleaf_shuriken", "weapon.png")
    save(draw_moonring_chakram(), "weapons", "moonring_chakram", "weapon.png")
    save(draw_nightfang_kunai(), "weapons", "nightfang_kunai", "weapon.png")
    save(draw_wasp_crossbow(), "weapons", "wasp_crossbow", "weapon.png")
    save(draw_galewing_recurve(), "weapons", "galewing_recurve", "weapon.png")


if __name__ == "__main__":
    main()
