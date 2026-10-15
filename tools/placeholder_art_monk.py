"""Placeholder art for the Monk preset (see tools/gen_placeholder_art.py for
the style and the canvas contract): the Dawnfist Wraps (Spirit Fists), the
Windreaper (Scythe) and the Pilgrim set (a saffron headwrap, prayer-bead hand
wraps, pilgrim's wraps over one shoulder with a big string of prayer beads,
and baggy trousers with wrapped shins).

Run through gen_placeholder_art.py (its main() calls this module's main()).
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from gen_placeholder_art import *  # noqa: E402,F401,F403

SAFFRON = (226, 128, 44, 255)
SAFFRON_SHADE = (168, 84, 30, 255)
SAFFRON_LIGHT = (246, 172, 86, 255)
WRAP = (238, 230, 212, 255)
WRAP_SHADE = (190, 178, 154, 255)
BEAD = (104, 60, 42, 255)
BEAD_LIGHT = (156, 104, 70, 255)
DAWN = (255, 226, 130, 255)
DAWN_SHADE = (232, 170, 60, 255)
WIND = (200, 236, 228, 255)
WIND_SHADE = (120, 176, 170, 255)


# --- Weapons ---

def draw_dawnfist_wraps():
    """Cloth hand wraps around a gold knuckle plate holding a glowing sun
    stone: the hand closes over the top of the canvas."""
    p = Pen((24, 26), WEAPON_SCALE)
    w, h = 24, 26
    c = w / 2
    p.blob([("rect", [c - 7, 0.5, c + 7, 13], 3)], WRAP, WRAP_SHADE, off=(1.4, 1))
    for y in (3.5, 7, 10.5):
        p.line([(c - 6.5, y), (c + 6.5, y + 1.4)], WRAP_SHADE, 0.8)
    p.blob([("rect", [c - 9, 11, c + 9, 17], 2.5)], GOLD, GOLD_SHADE, off=(1.4, 1.4))
    p.blob([("ellipse", [c - 6.5, h - 13, c + 6.5, h - 0.5])], DAWN, DAWN_SHADE, off=(2, 2))
    p.ellipse([c - 3.5, h - 10.5, c - 0.5, h - 7.5], SHINE, line=0)
    return p.finish()


def draw_windreaper():
    """A long pale-ash shaft wrapped in saffron cloth, a curved steel blade
    sweeping out to the side at the end, wind charms knotted below it."""
    p = Pen((48, 100), WEAPON_SCALE)
    w, h = 48, 100
    c = 14
    p.blob([("rect", [c - 2.6, 0.5, c + 2.6, h - 6], 2.2)], WOOD_LIGHT, WOOD, off=(1.4, 0))
    for y in (10, 40):
        p.rect([c - 3.6, y, c + 3.6, y + 7], SAFFRON, radius=1.2, line=DETAIL)
    # The blade: a long crescent curving out from the head of the shaft.
    blade = [(c + 1, h - 14), (c + 14, h - 18), (c + 26, h - 26), (c + 32, h - 38), (c + 33, h - 50),
             (c + 27, h - 38), (c + 18, h - 30), (c + 6, h - 24), (c - 1, h - 21)]
    p.blob([("poly", blade)], STEEL, STEEL_SHADE, off=(1.6, 1.6))
    p.line([(c + 6, h - 20), (c + 20, h - 25), (c + 28, h - 35)], IRON_LIGHT, 0.9)
    p.blob([("rect", [c - 4.5, h - 23, c + 4.5, h - 11], 2)], GOLD, GOLD_SHADE)
    # Wind charms on a cord.
    p.line([(c, h - 11), (c - 6, h - 4)], STRING, 0.8)
    p.blob([("ellipse", [c - 9.5, h - 6, c - 3.5, h - 0.5])], WIND, WIND_SHADE)
    return p.finish()


# --- Pilgrim set ---

def draw_pilgrim_headwrap(d):
    """A saffron cloth band tied around the forehead, its two tails
    fluttering behind. The face and hair stay visible."""
    p = Pen(HEAD)
    x0, y0, x1, y1 = head_box(d, grow=1.5)
    cy = (y0 + y1) / 2
    face = FACE[d]
    band_top, band_bottom = cy - 9, cy - 3
    # The knot and its tails, behind the head (away from the face).
    if face is None:
        kx = (x0 + x1) / 2
    elif face < 0.3:
        kx = None
    else:
        kx = x0 + 6
    if kx is not None:
        p.blob([("poly", [(kx - 2, band_top + 2), (kx + 3, band_top + 3), (kx - 4, band_bottom + 14),
                          (kx - 9, band_bottom + 11)]),
                ("poly", [(kx, band_top + 2), (kx + 4, band_top + 4), (kx + 5, band_bottom + 13),
                          (kx + 0.5, band_bottom + 12)])], SAFFRON, SAFFRON_SHADE)
    band = p.mask([("ellipse", [x0, y0, x1, y1])])
    p.blob([("rect", [x0 - 2, band_top, x1 + 2, band_bottom], 1)], SAFFRON, SAFFRON_SHADE, clip=band)
    p.line([(x0 + 4, band_top + 1.6), (x1 - 4, band_top + 1.6)], SAFFRON_LIGHT, 0.9)
    if kx is not None:
        p.blob([("ellipse", [kx - 4, band_top - 1, kx + 4, band_bottom + 1])], SAFFRON_LIGHT, SAFFRON)
    if face is not None:
        # A gold sun mark over the brow.
        sx = (x0 + x1) / 2 + 15 * face
        p.ellipse([sx - 2.3, (band_top + band_bottom) / 2 - 2.3, sx + 2.3, (band_top + band_bottom) / 2 + 2.3],
                  GOLD, line=DETAIL)
    return p.finish()


def draw_prayer_bead_wraps():
    """White cloth wrapped over the forearm and hand, a loop of dark prayer
    beads around the wrist."""
    p = Pen(ARM)
    w, _ = ARM
    p.blob([("rect", [w / 2 - 6.5, 4, w / 2 + 6.5, 13], 2.5)], WRAP, WRAP_SHADE, off=(1.6, 1))
    for y in (6, 9):
        p.line([(w / 2 - 6, y), (w / 2 + 6, y + 1.5)], WRAP_SHADE, 0.8)
    hand(p, WRAP, WRAP_SHADE)
    for k in range(5):
        bx = w / 2 - 6 + k * 3
        p.ellipse([bx - 1.5, 10.5, bx + 1.5, 13.5], BEAD, line=DETAIL)
    return p.finish()


def draw_pilgrim_wraps(d):
    """A saffron robe draped over one shoulder across a pale under-wrap,
    a cloth sash, and a big string of prayer beads around the neck."""
    p = Pen(BODY)
    w, h = BODY
    cx, top, bottom, shapes = torso_shapes(d, pad=1.0)
    face = FACE[d]
    under = p.blob(shapes, WRAP, WRAP_SHADE)
    # The robe: everything but a wedge over the near shoulder.
    lean = 8 * face if face is not None else 0
    drape = [("poly", [(cx - bottom - 3, h), (cx + bottom + 3, h), (cx + bottom + 3, 3),
                       (cx + 2 + lean, 3), (cx - bottom - 3, h - 18)])]
    if face is None:
        drape = [("rect", [cx - bottom - 3, 0, cx + bottom + 3, h], 0)]
    p.blob(drape, SAFFRON, SAFFRON_SHADE, clip=under)
    if face is not None:
        p.line([(cx + 2 + lean, 4), (cx - bottom + 2, h - 17)], SAFFRON_SHADE, 1.2)
    # A cloth sash at the waist.
    p.blob([("rect", [cx - bottom - 2, h - 15, cx + bottom + 2, h - 10.5], 1)], SAFFRON_SHADE, line=DETAIL,
           clip=under)
    # Prayer beads hanging around the neck, a big round bead at the front.
    if face is not None:
        n = 9
        for k in range(n):
            t = k / (n - 1)
            bx = cx - top + 4 + (2 * top - 8) * t + lean * 0.5
            by = 6 + 10 * (1 - (2 * t - 1) ** 2)
            p.ellipse([bx - 1.9, by - 1.9, bx + 1.9, by + 1.9], BEAD, line=DETAIL)
        mx = cx + lean * 0.5
        p.blob([("ellipse", [mx - 3.4, 15, mx + 3.4, 21.8])], BEAD_LIGHT, BEAD)
    else:
        p.arc([cx - top + 2, -6, cx + top - 2, 10], 20, 160, BEAD, 1.8)
    return p.finish()


def draw_pilgrim_trousers(d, frame):
    """Baggy saffron trousers, gathered at the shin by white wraps."""
    p = Pen(LEGS)
    for hip, foot, dy, i in legs_of(d, frame):
        far = d == "E" and i == 1
        fy = foot_y(dy)
        p.blob([("capsule", (hip, HIP_Y + 2), (foot, fy - 6), 16)], SAFFRON_SHADE if far else SAFFRON,
               SAFFRON_SHADE)
        p.blob([("rect", [foot - 6, fy - 9, foot + 6, fy - 2], 2.5)], WRAP_SHADE if far else WRAP, WRAP_SHADE)
        p.line([(foot - 5.5, fy - 6.5), (foot + 5.5, fy - 5)], WRAP_SHADE, 0.8)
    hip_block(p, d, SAFFRON, SAFFRON_SHADE)
    return p.finish()


def main():
    for d in DIRS:
        save(draw_pilgrim_headwrap(d), "armor", "pilgrim_headwrap", f"head_{d}.png")
        save(draw_pilgrim_wraps(d), "armor", "pilgrim_wraps", f"body_{d}.png")
        for f in range(WALK_FRAMES + 1):
            save(draw_pilgrim_trousers(d, f), "armor", "pilgrim_trousers", f"legs_{d}_{f}.png")
    save(draw_prayer_bead_wraps(), "armor", "prayer_bead_wraps", "arm.png")
    save(draw_dawnfist_wraps(), "weapons", "dawnfist_wraps", "weapon.png")
    save(draw_windreaper(), "weapons", "windreaper", "weapon.png")


if __name__ == "__main__":
    main()
