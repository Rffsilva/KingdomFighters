"""Placeholder art for the Assassin preset: the Rimeblood Kris (Ritual
Dagger), the Gloamfrost Spellblade and the Shadowweave set (a hooded cowl,
wraps, a long coat and leggings in shadowy leathers with frost trim).
Called from the end of gen_placeholder_art.main(); run that file."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from gen_placeholder_art import *  # noqa: E402,F401,F403

SHADOW = (58, 62, 82, 255)
SHADOW_SHADE = (36, 38, 56, 255)
SHADOW_LIGHT = (92, 98, 126, 255)
FROST = (127, 216, 232, 255)
FROST_SHADE = (78, 156, 184, 255)
FROST_LIGHT = (240, 253, 255, 255)
BLOOD = (150, 32, 48, 255)


# --- Weapons ---

def draw_rimeblood_kris():
    """A short wavy ritual dagger: a dark wrapped grip, a blood-red pommel
    stone, a frost-steel kris blade."""
    p = Pen((18, 44), WEAPON_SCALE)
    w, h = 18, 44
    c = w / 2
    p.rect([c - 2.8, 0.5, c + 2.8, 13], SHADOW, radius=1.5, line=DETAIL)
    for y in (3, 6.5, 10):
        p.line([(c - 2.5, y), (c + 2.5, y + 1.4)], SHADOW_LIGHT, 0.8)
    p.blob([("rect", [c - 7.5, 12, c + 7.5, 16], 2)], SHADOW_SHADE, line=INNER)
    p.ellipse([c - 2.2, 11.8, c + 2.2, 16.2], BLOOD, line=DETAIL)
    blade = [(c - 3.6, 16), (c + 3.6, 16)]
    left, right = [], []
    for k in range(6):
        y = 18 + k * 4.4
        wave = 1.6 if k % 2 == 0 else -1.6
        right.append((c + 3.4 - k * 0.35 + wave, y))
        left.append((c - 3.4 + k * 0.35 + wave, y))
    p.blob([("poly", blade + right + [(c, h - 1)] + list(reversed(left)))], FROST, FROST_SHADE, off=(1.4, 0))
    p.line([(c, 18), (c + 0.8, h - 7)], FROST_LIGHT, 0.8)
    return p.finish()


def draw_gloamfrost_spellblade():
    """A long two-handed spellblade: a long dark grip, a swept crossguard
    with a frost gem, a pale steel blade with a glowing rune channel."""
    p = Pen((26, 96), WEAPON_SCALE)
    w, h = 26, 96
    c = w / 2
    p.rect([c - 3, 0.5, c + 3, 20], SHADOW, radius=2, line=DETAIL)
    for y in (4, 9, 14):
        p.line([(c - 2.8, y), (c + 2.8, y + 1.6)], SHADOW_LIGHT, 0.8)
    p.blob([("poly", [(c - 12, 18), (c + 12, 18), (c + 9, 24), (c - 9, 24)])], SHADOW_SHADE, line=INNER)
    p.poly([(c, 18.5), (c + 3, 21.5), (c, 24.5), (c - 3, 21.5)], FROST, line=DETAIL)
    p.blob([("poly", [(c - 4.5, 24), (c + 4.5, 24), (c + 4, h - 10), (c, h - 1), (c - 4, h - 10)])],
           STEEL, STEEL_SHADE, off=(1.8, 0))
    p.line([(c, 27), (c, h - 9)], FROST, 1.4)
    for y in range(32, h - 14, 12):
        p.line([(c - 1.6, y), (c + 1.6, y + 2)], FROST_LIGHT, 0.7)
    return p.finish()


# --- Shadowweave armor ---

def draw_shadowweave_cowl(d):
    """A deep hood pulled over the head, its rim shading the face, a frost
    clasp under the chin."""
    p = Pen(HEAD)
    w, h = HEAD
    x0, y0, x1, y1 = head_box(d, grow=3.0)
    cy = (y0 + y1) / 2
    face = FACE[d]
    # The hood: a dome with a pointed top, hanging past the sides.
    shapes = [("chord", [x0, y0, x1, y1 + 4], 180, 360), ("rect", [x0, cy - 6, x1, cy + 8], 4),
              ("poly", [(w / 2 - 8, y0 + 3), (w / 2 + 8, y0 + 3), (w / 2 - (6 * face if face else 0), y0 - 6)])]
    if face is None:
        shapes.append(("chord", [x0, y0, x1, y1 + 2], 0, 180))
    clip = None
    if face is not None:
        # The opening: cut out of the hood so the base face shows through.
        fx = w / 2 + 14 * face
        rx = 17 - 4 * face
        opening = [fx - rx, cy - 10, fx + rx, y1 + 10]
        clip = ImageChops.invert(p.mask([("ellipse", opening)]))
    p.blob(shapes, SHADOW, SHADOW_SHADE, clip=clip)
    if face is not None:
        p.arc([opening[0] - 1, opening[1] - 1, opening[2] + 1, opening[3] + 1], 180, 360, SHADOW_SHADE, 3.2)
        p.ellipse([fx - 2.2, y1 - 3, fx + 2.2, y1 + 1.4], FROST, line=DETAIL)
    p.arc([x0 + 6, y0 + 3, x1 - 6, y1 - 8], 205, 245, SHADOW_LIGHT, 1.6)
    return p.finish()


def draw_shadowweave_coat(d):
    """A long dark leather coat, crossed straps with a frost buckle, a
    mantle of shadow over the shoulders."""
    p = Pen(BODY)
    w, h = BODY
    cx, top, bottom, shapes = torso_shapes(d, pad=1.5)
    face = FACE[d]
    coat = p.blob(shapes, SHADOW, SHADOW_SHADE)
    p.blob([("rect", [cx - bottom - 2, h - 15, cx + bottom + 2, h - 11], 1)], SHADOW_SHADE, line=DETAIL, clip=coat)
    p.blob([("rect", [cx - bottom - 2, h - 4, cx + bottom + 2, h], 0)], FROST_SHADE, line=DETAIL, clip=coat)
    if face is not None:
        fx = cx + 10 * face
        p.line([(fx - 12, 9), (fx + 8, h - 15)], STRAP, 1.6)
        p.line([(fx + 12, 9), (fx - 8, h - 15)], STRAP, 1.6)
        p.poly([(fx, 16), (fx + 3.5, 19.5), (fx, 23), (fx - 3.5, 19.5)], FROST, line=DETAIL)
    p.blob([("ellipse", [cx - top - 3, 0, cx + top + 3, 14])], SHADOW_LIGHT, SHADOW)
    return p.finish()


def draw_shadowweave_wraps():
    """Dark cloth wraps up the forearm, a frost band at the wrist."""
    p = Pen(ARM)
    w, _ = ARM
    p.blob([("rect", [w / 2 - 6.5, 4, w / 2 + 6.5, 13], 2.5)], SHADOW, SHADOW_SHADE, off=(1.6, 1))
    for y in (6, 9):
        p.line([(w / 2 - 6, y), (w / 2 + 6, y + 1.2)], SHADOW_LIGHT, 0.9)
    hand(p, SHADOW_LIGHT, SHADOW)
    p.line([(w / 2 - 6, 12), (w / 2 + 6, 12.6)], FROST, 1.1)
    return p.finish()


def draw_shadowweave_leggings(d, frame):
    """Close dark leggings wrapped at the shin, the coat's tails at the hip."""
    p = Pen(LEGS)
    for hip, foot, dy, i in legs_of(d, frame):
        far = d == "E" and i == 1
        fy = foot_y(dy)
        p.blob([("capsule", (hip, HIP_Y + 2), (foot, fy - 3.5), 13)], SHADOW_SHADE if far else SHADOW, SHADOW_SHADE)
        for y in (fy - 9, fy - 6):
            p.line([(foot - 6, y), (foot + 6, y + 1)], STRAP, 1.0)
    w, _ = LEGS
    hw = 16 * WIDTH[d] + 5
    p.blob([("poly", [(w / 2 - hw + 2, 0), (w / 2 + hw - 2, 0), (w / 2 + hw, 10), (w / 2 - hw, 10)])],
           SHADOW, SHADOW_SHADE)
    p.line([(w / 2 - hw + 1, 8.6), (w / 2 + hw - 1, 8.6)], FROST_SHADE, 1.1)
    return p.finish()


def main():
    for d in DIRS:
        save(draw_shadowweave_cowl(d), "armor", "shadowweave_cowl", f"head_{d}.png")
        save(draw_shadowweave_coat(d), "armor", "shadowweave_coat", f"body_{d}.png")
        for f in range(WALK_FRAMES + 1):
            save(draw_shadowweave_leggings(d, f), "armor", "shadowweave_leggings", f"legs_{d}_{f}.png")
    save(draw_shadowweave_wraps(), "armor", "shadowweave_wraps", "arm.png")
    save(draw_rimeblood_kris(), "weapons", "rimeblood_kris", "weapon.png")
    save(draw_gloamfrost_spellblade(), "weapons", "gloamfrost_spellblade", "weapon.png")
