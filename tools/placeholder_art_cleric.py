"""Placeholder art for the Cleric preset: the Penitent's Lash (a Ceremonial
Whip), the Sunward Seal, the Sceptre of the Last Rite and the Dawn Vestments
(Mitre of the Dawn, Votive Gloves, Chasuble of the Dawn, Hallowed Cassock).
Run through tools/gen_placeholder_art.py, which calls main()."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gen_placeholder_art import *  # noqa: E402,F401,F403

# Ivory vestments with gold trim and a crimson stole.
IVORY = (242, 234, 214, 255)
IVORY_SHADE = (196, 184, 160, 255)
IVORY_LIGHT = (255, 251, 240, 255)
STOLE = (168, 36, 52, 255)
STOLE_SHADE = (116, 24, 38, 255)
DAWN = (255, 214, 120, 255)


def sun(p, cx, cy, r, rays=8):
    """A gold sun disc with pointed rays."""
    import math
    pts = []
    for k in range(rays * 2):
        a = math.pi * k / rays
        rr = r * (1.55 if k % 2 == 0 else 1.0)
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    p.blob([("poly", pts)], GOLD, GOLD_SHADE, off=(1.2, 1.2))
    p.blob([("ellipse", [cx - r * 0.75, cy - r * 0.75, cx + r * 0.75, cy + r * 0.75])], DAWN, GOLD, off=(1, 1))


# --- Weapons ---

def draw_penitent_lash():
    """A gold-capped grip and a long braided leather lash curling down to a
    gold barb."""
    p = Pen((26, 92), WEAPON_SCALE)
    w, h = 26, 92
    c = w / 2
    p.blob([("rect", [c - 3, 0.5, c + 3, 16], 2)], STRAP, LEATHER_SHADE, off=(1.2, 0))
    p.blob([("ellipse", [c - 5, 14, c + 5, 20])], GOLD, GOLD_SHADE, off=(1, 1))
    # The lash: a chain of capsules swinging out and back.
    pts = [(c, 19), (c + 5, 34), (c + 7, 50), (c + 2, 64), (c - 6, 76), (c - 4, h - 8)]
    shapes = [("capsule", pts[k], pts[k + 1], 4.2 - 0.5 * k) for k in range(len(pts) - 1)]
    p.blob(shapes, LEATHER, LEATHER_SHADE, off=(1, 0.5))
    for k in range(len(pts) - 1):
        (ax, ay), (bx, by) = pts[k], pts[k + 1]
        for t in (0.3, 0.7):
            x, y = ax + (bx - ax) * t, ay + (by - ay) * t
            p.line([(x - 1.6, y - 1), (x + 1.6, y + 1)], LEATHER_LIGHT, 0.8)
    x, y = pts[-1]
    p.blob([("poly", [(x - 4, y - 2), (x + 4, y - 2), (x, y + 7)])], GOLD, GOLD_SHADE)
    return p.finish()


def draw_sunward_seal():
    """A round gold seal on a short ivory handle, a sun at its heart."""
    p = Pen((36, 46), WEAPON_SCALE)
    w, h = 36, 46
    c = w / 2
    p.rect([c - 2.8, 0.5, c + 2.8, 12], IVORY_SHADE, radius=1.5, line=DETAIL)
    p.blob([("ellipse", [c - 14, 11, c + 14, h - 3])], IVORY, IVORY_SHADE, off=(2.5, 2.5))
    p.arc([c - 11.5, 13.5, c + 11.5, h - 5.5], 0, 360, GOLD_SHADE, 1.6)
    sun(p, c, (11 + h - 3) / 2, 5.5)
    return p.finish()


def draw_last_rite_sceptre():
    """A long gold-banded ivory shaft crowned by a sun in a gold ring."""
    p = Pen((30, 96), WEAPON_SCALE)
    w, h = 30, 96
    c = w / 2
    p.blob([("rect", [c - 2.6, 0.5, c + 2.6, h - 24], 2.2)], IVORY, IVORY_SHADE, off=(1.4, 0))
    for y in (10, 34, h - 42):
        p.rect([c - 4, y, c + 4, y + 4], GOLD, radius=1.2, line=DETAIL)
    p.blob([("ellipse", [c - 13, h - 30, c + 13, h - 4])], GOLD, GOLD_SHADE, off=(2, 2))
    p.ellipse([c - 9.5, h - 26.5, c + 9.5, h - 7.5], (0, 0, 0, 0), line=0)
    sun(p, c, h - 17, 5.8, rays=6)
    p.blob([("poly", [(c - 3, h - 30), (c + 3, h - 30), (c, h - 36)])], GOLD, GOLD_SHADE)
    return p.finish()


# --- Armor ---

MITRE = (72, 84)


def draw_dawn_mitre(d):
    """A tall ivory mitre with a gold band and a sun on the front; the face
    shows. Drawn on a taller canvas than the head, same bottom and center."""
    p = Pen(MITRE)
    w, h = MITRE
    dx, dy = (MITRE[0] - HEAD[0]) / 2, MITRE[1] - HEAD[1]
    x0, y0, x1, y1 = head_box(d, grow=2.5)
    x0, x1, y0, y1 = x0 + dx, x1 + dx, y0 + dy, y1 + dy
    face = FACE[d]
    brim = (y0 + y1) / 2 - 3
    if face is None:
        p.blob([("chord", [x0, y0, x1, y1 - 6], 0, 180)], IVORY_SHADE, IVORY_SHADE)
    # The two-peaked mitre rising from the brow.
    p.blob([("poly", [(x0 + 4, brim), (x1 - 4, brim), (x1 - 8, y0 - 6), (w / 2, y0 - 26),
                      (x0 + 8, y0 - 6)])], IVORY, IVORY_SHADE, off=(3, 2))
    p.line([(w / 2, y0 - 22), (w / 2, brim - 3)], GOLD_SHADE if face is None else GOLD, 1.6)
    p.blob([("rect", [x0 + 3, brim - 7, x1 - 3, brim], 2)], GOLD, GOLD_SHADE)
    if face is not None:
        sun(p, w / 2 + 9 * face, y0 - 4, 3.6)
    # Crimson lappets hanging behind the ears.
    if face is None or face < 0.6:
        for sx in ((x0 + 6, x1 - 6) if face is None else (x1 - 5,) if face > 0.2 else (x0 + 5, x1 - 5)):
            p.blob([("rect", [sx - 2.5, brim - 2, sx + 2.5, brim + 12], 1)], STOLE, STOLE_SHADE)
    return p.finish()


def draw_dawn_chasuble(d):
    """An ivory chasuble over the torso, a crimson stole with gold ends down
    the front and a gold sun on the chest."""
    p = Pen(BODY)
    w, h = BODY
    cx, top, bottom, shapes = torso_shapes(d, pad=1.5)
    face = FACE[d]
    robe = p.blob(shapes, IVORY, IVORY_SHADE)
    p.blob([("rect", [cx - bottom - 2, h - 5, cx + bottom + 2, h], 0)], GOLD_SHADE, line=DETAIL, clip=robe)
    p.blob([("ellipse", [cx - top - 1, 0, cx + top + 1, 13])], IVORY_LIGHT, IVORY)
    if face is not None:
        fx = cx + 10 * face
        for side in (-1, 1):
            sx = fx + side * 6
            p.blob([("rect", [sx - 2.6, 8, sx + 2.6, h - 4], 1)], STOLE, STOLE_SHADE, clip=robe)
            p.rect([sx - 2.6, h - 9, sx + 2.6, h - 5], GOLD, radius=0.8, line=DETAIL)
        sun(p, fx, 19, 3.4)
    else:
        p.blob([("rect", [cx - 4, 6, cx + 4, h - 4], 1)], STOLE, STOLE_SHADE, clip=robe)
    return p.finish()


def draw_votive_gloves():
    """White gloves with a wide gold cuff."""
    p = Pen(ARM)
    w, _ = ARM
    p.blob([("rect", [w / 2 - 6.5, 5, w / 2 + 6.5, 13], 2.5)], IVORY, IVORY_SHADE, off=(1.6, 1))
    p.blob([("rect", [w / 2 - 7, 5, w / 2 + 7, 8.5], 1.5)], GOLD, GOLD_SHADE, line=DETAIL)
    hand(p, IVORY_LIGHT, IVORY_SHADE)
    return p.finish()


def draw_hallowed_cassock(d, frame):
    """An ivory cassock skirt flaring over the legs, a crimson hem band."""
    p = Pen(LEGS)
    for hip, foot, dy, i in legs_of(d, frame):
        far = d == "E" and i == 1
        fy = foot_y(dy)
        p.blob([("capsule", (hip, HIP_Y + 2), (foot, fy - 3.5), 14)], IVORY_SHADE if far else IVORY, IVORY_SHADE)
        p.line([(foot - 6.5, fy - 6), (foot + 6.5, fy - 5.5)], STOLE, 1.4)
    w, _ = LEGS
    hw = 17 * WIDTH[d] + 5
    p.blob([("poly", [(w / 2 - hw + 3, 0), (w / 2 + hw - 3, 0), (w / 2 + hw + 1, 12), (w / 2 - hw - 1, 12)]),
            ("rect", [w / 2 - hw + 3, 0, w / 2 + hw - 3, 6], 3)], IVORY, IVORY_SHADE)
    p.line([(w / 2 - hw, 10.4), (w / 2 + hw, 10.4)], STOLE, 1.4)
    p.line([(w / 2 - hw + 2, 2), (w / 2 + hw - 2, 2)], GOLD_SHADE, 1.1)
    return p.finish()


def main():
    save(draw_penitent_lash(), "weapons", "penitent_lash", "weapon.png")
    save(draw_sunward_seal(), "weapons", "sunward_seal", "weapon.png")
    save(draw_last_rite_sceptre(), "weapons", "last_rite_sceptre", "weapon.png")
    save(draw_votive_gloves(), "armor", "votive_gloves", "arm.png")
    for d in DIRS:
        save(draw_dawn_mitre(d), "armor", "dawn_mitre", f"head_{d}.png")
        save(draw_dawn_chasuble(d), "armor", "dawn_chasuble", f"body_{d}.png")
        for f in range(WALK_FRAMES + 1):
            save(draw_hallowed_cassock(d, f), "armor", "hallowed_cassock", f"legs_{d}_{f}.png")
