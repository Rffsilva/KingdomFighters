"""Placeholder art for the Gladiator preset: the Bloodsand Axe, the Colosseum
Halberd and the Gladiator's arena set (Crested Galea, Gladiator's Manica,
Gladiator's Half-Plate, Gladiator's Greaves). Same style and helpers as
gen_placeholder_art.py, which calls main() at the end of its own.

Run from the project root:  python3 tools/gen_placeholder_art.py
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from gen_placeholder_art import *  # noqa: E402,F401,F403

# Arena bronze, oiled steel and a blood-red crest.
BRONZE = (198, 142, 70, 255)
BRONZE_SHADE = (138, 92, 44, 255)
BRONZE_LIGHT = (240, 196, 120, 255)
CREST = (178, 36, 44, 255)
CREST_SHADE = (116, 22, 32, 255)
BLOOD = (150, 28, 36, 255)


# --- Weapons ---

def draw_bloodsand_axe():
    """A one-handed arena axe: a wrapped haft and a bearded bronze-backed
    steel blade, a red-stained edge."""
    w, h = 34, 58
    p = Pen((w, h), WEAPON_SCALE)
    c = w / 2 - 3
    p.blob([("rect", [c - 2.6, 0.5, c + 2.6, h - 4], 2)], WOOD, WOOD_SHADE, off=(1.4, 0))
    for y in (5, 10):
        p.line([(c - 2.5, y), (c + 2.5, y + 2)], STRAP, 1.1)
    # The blade on the +x side: a bearded crescent.
    blade = [(c + 2, h - 26), (c + 10, h - 30), (c + 16, h - 26), (c + 17, h - 14), (c + 13, h - 3),
             (c + 7, h - 7), (c + 2, h - 12)]
    p.blob([("poly", blade)], STEEL, STEEL_SHADE, off=(2, 1.5))
    p.line([(c + 15.5, h - 25), (c + 16, h - 14), (c + 12.5, h - 4.5)], BLOOD, 1.3)
    p.blob([("rect", [c - 3.6, h - 30, c + 4, h - 10], 1.5)], BRONZE, BRONZE_SHADE)
    p.ellipse([c - 1, h - 22, c + 1.6, h - 19.4], BRONZE_LIGHT, line=0)
    # A short back spike.
    p.blob([("poly", [(c - 3.5, h - 24), (c - 9, h - 20), (c - 3.5, h - 16)])], STEEL, STEEL_SHADE)
    return p.finish()


def draw_colosseum_halberd():
    """A long two-handed halberd: an ash shaft, a broad axe blade, a top
    spike and a back hook, a red tassel under the head."""
    w, h = 34, 112
    p = Pen((w, h), WEAPON_SCALE)
    c = w / 2 - 2
    p.blob([("rect", [c - 2.4, 0.5, c + 2.4, h - 18], 2)], WOOD, WOOD_SHADE, off=(1.3, 0))
    for y in (10, 40):
        p.rect([c - 3.4, y, c + 3.4, y + 6], STRAP, radius=1, line=DETAIL)
    # The tip spike.
    p.blob([("poly", [(c, h - 1), (c - 4, h - 14), (c + 4, h - 14)])], STEEL, STEEL_SHADE, off=(1.5, 0))
    # The axe blade (+x) and the back hook (-x).
    p.blob([("poly", [(c + 2, h - 36), (c + 11, h - 40), (c + 15, h - 32), (c + 15, h - 20), (c + 10, h - 13),
                      (c + 2, h - 17)])], STEEL, STEEL_SHADE, off=(2, 1.5))
    p.line([(c + 14.5, h - 32), (c + 14.5, h - 20), (c + 10, h - 14)], BLOOD, 1.2)
    p.blob([("poly", [(c - 2, h - 32), (c - 10, h - 30), (c - 13, h - 22), (c - 8, h - 25), (c - 2, h - 22)])],
           STEEL, STEEL_SHADE)
    p.blob([("rect", [c - 3.5, h - 38, c + 3.5, h - 14], 1.5)], BRONZE, BRONZE_SHADE)
    # A red tassel.
    p.blob([("poly", [(c - 3, h - 42), (c + 3, h - 42), (c + 5, h - 52), (c - 5, h - 52)])], CREST, CREST_SHADE)
    return p.finish()


# --- Armor ---

GALEA = (84, 74)


def draw_crested_galea(d):
    """An open bronze galea with cheek guards and a big transverse red
    horsehair crest. Drawn on a taller and wider canvas than the head, with
    the same bottom and center."""
    p = Pen(GALEA)
    w, h = GALEA
    dx, dy = (GALEA[0] - HEAD[0]) / 2, GALEA[1] - HEAD[1]
    x0, y0, x1, y1 = head_box(d, grow=2.5)
    x0, x1, y0, y1 = x0 + dx, x1 + dx, y0 + dy, y1 + dy
    cy = (y0 + y1) / 2
    face = FACE[d]
    rim = cy - 2
    # The crest: a fan across the top, seen edge-on from the side.
    if d == "E":
        crest = [("ellipse", [w / 2 - 6, y0 - 16, w / 2 + 6, y0 + 8])]
    else:
        span = (x1 - x0) / 2 * (0.95 if d in ("S", "N") else 0.75)
        crest = [("chord", [w / 2 - span - 3, y0 - 17, w / 2 + span + 3, y0 + 14], 180, 360)]
    p.blob(crest, CREST, CREST_SHADE, off=(2, 2))
    if d != "E":
        for k in range(-3, 4):
            p.line([(w / 2 + k * 5, y0 - 1), (w / 2 + k * 6.5, y0 - 11 + abs(k))], CREST_SHADE, 0.8)
    dome = [("chord", [x0 + 1, y0, x1 - 1, y1], 180, 360), ("rect", [x0 + 1, cy - 6, x1 - 1, rim], 2)]
    if face is None:
        dome.append(("chord", [x0 + 1, y0, x1 - 1, y1 - 1], 0, 180))
    p.blob(dome, BRONZE, BRONZE_SHADE)
    p.arc([x0 + 6, y0 + 3, x1 - 6, y1 - 8], 205, 250, BRONZE_LIGHT, 2)
    p.blob([("rect", [x0 - 1, rim - 3, x1 + 1, rim + 2], 2)], BRONZE_SHADE)
    # Cheek guards hanging down by the face.
    if face is not None:
        guards = [x0 + 3, x1 - 3] if face < 0.3 else [x0 + 6 + 8 * face]
        for gx in guards:
            p.blob([("rect", [gx - 4, rim, gx + 4, rim + 14], 3)], BRONZE, BRONZE_SHADE)
            p.ellipse([gx - 1, rim + 4, gx + 1, rim + 6], BRONZE_LIGHT, line=0)
    else:
        p.blob([("rect", [x0 + 2, rim, x1 - 2, rim + 8], 3)], BRONZE, BRONZE_SHADE)
    return p.finish()


def draw_gladiator_manica():
    """A segmented steel manica down the forearm over a leather mitten."""
    p = Pen(ARM)
    w, _ = ARM
    p.blob([("rect", [w / 2 - 7, 1.5, w / 2 + 7, 13], 2.5)], STEEL, STEEL_SHADE, off=(1.6, 1))
    for y in (4.5, 7.5, 10.5):
        p.line([(w / 2 - 6.5, y), (w / 2 + 6.5, y + 0.6)], STEEL_SHADE, 0.9)
    p.line([(w / 2 - 7, 2.5), (w / 2 + 7, 3)], BRONZE, 1.2)
    hand(p, LEATHER, LEATHER_SHADE)
    return p.finish()


def draw_gladiator_half_plate(d):
    """A bare-chested arena harness: a bronze plate on the chest, one big
    layered steel pauldron on the weapon shoulder, a red sash and a wide belt."""
    p = Pen(BODY)
    w, h = BODY
    cx, top, bottom, shapes = torso_shapes(d, pad=1.0)
    face = FACE[d]
    body = p.blob(shapes, LEATHER_SHADE, STRAP)
    # The bronze chest plate.
    if face is not None:
        px = cx + 6 * face
        p.blob([("rect", [px - top + 5, 6, px + top - 5, h - 15], 7)], BRONZE, BRONZE_SHADE, clip=body)
        p.arc([px - 8, 8, px + 0, 22], 200, 330, BRONZE_LIGHT, 1.4)
        p.arc([px + 0, 8, px + 8, 22], 210, 340, BRONZE_LIGHT, 1.4)
    else:
        # From behind: crossed straps.
        p.line([(cx - top + 4, 6), (cx + top - 4, h - 16)], STRAP, 2)
        p.line([(cx + top - 4, 6), (cx - top + 4, h - 16)], STRAP, 2)
    # A red sash and a wide studded belt.
    p.blob([("rect", [cx - bottom - 2, h - 16, cx + bottom + 2, h - 9], 1.5)], STRAP, line=DETAIL, clip=body)
    for k in range(-3, 4):
        p.ellipse([cx + k * 7 - 1, h - 13.5, cx + k * 7 + 1, h - 11.5], BRONZE_LIGHT, line=0)
    p.blob([("rect", [cx - bottom - 2, h - 9, cx + bottom + 2, h - 5], 1)], CREST, CREST_SHADE, clip=body)
    # One layered pauldron (the left shoulder, the far side when facing east).
    sx = cx - top + 2 if d != "E" else cx - top * 0.3
    for k, r in enumerate((10, 8, 6)):
        p.blob([("ellipse", [sx - r, 1 + k * 3.5, sx + r, 1 + k * 3.5 + r * 1.2])], STEEL, STEEL_SHADE)
    return p.finish()


def draw_gladiator_greaves(d, frame):
    """Leather wraps with bronze greaves over the shins and red ties."""
    p = Pen(LEGS)
    for hip, foot, dy, i in legs_of(d, frame):
        far = d == "E" and i == 1
        fy = foot_y(dy)
        p.blob([("capsule", (hip, HIP_Y + 2), (foot, fy - 3.5), 14)], LEATHER_SHADE if far else LEATHER,
               LEATHER_SHADE)
        p.blob([("rect", [foot - 6.5, fy - 12, foot + 6.5, fy - 2], 3)], BRONZE_SHADE if far else BRONZE,
               BRONZE_SHADE)
        p.line([(foot - 2.5, fy - 10), (foot - 2.5, fy - 4)], BRONZE_LIGHT, 0.9)
        p.line([(foot - 6, fy - 7), (foot + 6, fy - 6.5)], CREST, 1.1)
    hw = hip_block(p, d, LEATHER_SHADE, STRAP)
    # Pteruges: leather strips hanging from the belt.
    for k in range(-2, 3):
        x = LEGS[0] / 2 + k * hw * 0.38
        p.blob([("rect", [x - 2.6, 2, x + 2.6, 11], 1.2)], LEATHER, LEATHER_SHADE, line=DETAIL)
    return p.finish()


def main():
    for d in DIRS:
        save(draw_crested_galea(d), "armor", "crested_galea", f"head_{d}.png")
        save(draw_gladiator_half_plate(d), "armor", "gladiator_half_plate", f"body_{d}.png")
        for f in range(WALK_FRAMES + 1):
            save(draw_gladiator_greaves(d, f), "armor", "gladiator_greaves", f"legs_{d}_{f}.png")
    save(draw_gladiator_manica(), "armor", "gladiator_manica", "arm.png")
    save(draw_bloodsand_axe(), "weapons", "bloodsand_axe", "weapon.png")
    save(draw_colosseum_halberd(), "weapons", "colosseum_halberd", "weapon.png")


if __name__ == "__main__":
    main()
