"""Placeholder art for the Druid preset: the Thornroot Cudgel, the Elderthorn
Spear and the Barkhide set (Antler Crown, Rootbound Gloves, Barkhide Hauberk,
Mossweave Leggings). Same style and helpers as gen_placeholder_art.py, which
runs main() at the end of its own.

Run from the project root:  python3 tools/gen_placeholder_art.py
"""
from gen_placeholder_art import *

BARK = (104, 76, 54, 255)
BARK_SHADE = (70, 50, 38, 255)
BARK_LIGHT = (146, 112, 80, 255)
MOSS = (96, 140, 58, 255)
MOSS_SHADE = (62, 96, 40, 255)
MOSS_LIGHT = (150, 190, 92, 255)
LEAF = (127, 184, 58, 255)
THORN = (232, 220, 188, 255)


def leaf(p, x, y, size=3.0, tilt=1):
    p.blob([("ellipse", [x - size, y - size * 0.55, x + size, y + size * 0.55])], LEAF, MOSS_SHADE, line=DETAIL,
           off=(0.8, 0.8))
    p.line([(x - size * 0.8, y + 0.3 * tilt), (x + size * 0.8, y - 0.3 * tilt)], MOSS_SHADE, 0.5)


# --- Weapons ---

def draw_thornroot_cudgel():
    """A gnarled root cudgel: dark bark, a mossy knot of a head studded with
    pale thorns, a vine wrapped round the grip and a few leaves."""
    p = Pen((26, 60), WEAPON_SCALE)
    w, h = 26, 60
    c = w / 2
    p.blob([("rect", [c - 3, 0.5, c + 3, 26], 2.5),
            ("poly", [(c - 4, 20), (c + 4, 20), (c + 10, h - 13), (c - 9, h - 12)]),
            ("ellipse", [c - 11, h - 25, c + 10, h - 2]),
            ("ellipse", [c - 3, h - 30, c + 12, h - 14])], BARK, BARK_SHADE)
    # Moss over the head.
    p.blob([("ellipse", [c - 9, h - 23, c + 3, h - 12]), ("ellipse", [c - 2, h - 27, c + 9, h - 18])],
           MOSS, MOSS_SHADE, line=DETAIL)
    # Thorns jutting out of the knot.
    for x, y, dx, dy in ((c - 9, h - 13, -2.5, 1), (c + 8, h - 9, 2.5, 2), (c - 4, h - 4, -1, 3),
                         (c + 10, h - 21, 2, -1), (c + 3, h - 3, 1.5, 2.5)):
        p.poly([(x - 1.6, y - 1.2), (x + 1.6, y + 1.2), (x + dx, y + dy)], THORN, line=DETAIL)
    # A vine wrapped round the grip.
    for y in range(4, 22, 4):
        p.line([(c - 3.2, y), (c + 3.2, y + 2.2)], MOSS_SHADE, 1.2)
    leaf(p, c + 6, 14, 3.2)
    leaf(p, c - 6, 19, 2.6, -1)
    p.arc([c - 8, h - 22, c + 4, h - 5], 140, 220, BARK_LIGHT, 1.2)
    return p.finish()


def draw_elderthorn_spear():
    """A long bark-wrapped shaft with a vine coiling up it, a pale thorn of a
    head and a tuft of leaves where the head is bound on."""
    p = Pen((20, 98), WEAPON_SCALE)
    w, h = 20, 98
    c = w / 2
    p.blob([("rect", [c - 2.5, 0.5, c + 2.5, h - 22], 2)], BARK, BARK_SHADE, off=(1.4, 0))
    for y in range(6, h - 30, 9):
        p.line([(c - 2.6, y), (c + 2.6, y + 4)], MOSS_SHADE, 1.1)
    p.rect([c - 3.5, h - 29, c + 3.5, h - 21], MOSS, radius=1, line=DETAIL)
    # The head: a long, slightly curved thorn.
    p.blob([("poly", [(c + 0.5, h - 1), (c - 6, h - 14), (c - 3, h - 26), (c + 3, h - 26), (c + 6.5, h - 12)])],
           THORN, BONE_SHADE, off=(2, 0))
    p.line([(c, h - 24), (c + 0.5, h - 5)], BONE_SHADE, 0.8)
    for x, y, dx in ((c - 3, h - 18, -4), (c + 3, h - 15, 4)):
        p.poly([(x, y - 1.5), (x, y + 1.5), (x + dx, y + 2.5)], THORN, line=DETAIL)
    leaf(p, c - 5, h - 26, 3.4, -1)
    leaf(p, c + 5, h - 27, 3.4)
    return p.finish()


# --- Armor ---

def draw_antler_crown(d):
    """An open circlet of woven bark and moss with two big branching antlers:
    the face shows. Drawn on the horned helm's canvas (wider and taller than
    the head, same bottom and center)."""
    p = Pen(HORNED)
    w, h = HORNED
    dx, dy = (HORNED[0] - HEAD[0]) / 2, HORNED[1] - HEAD[1]
    x0, y0, x1, y1 = head_box(d, grow=2.5)
    x0, x1, y0, y1 = x0 + dx, x1 + dx, y0 + dy, y1 + dy
    cy = (y0 + y1) / 2
    face = FACE[d]
    band = cy - 6
    sides = [-1, 1] if d != "E" else [-1]
    # Antlers first, so the circlet sits over their bases.
    for side in sides:
        base = x0 + 9 if side < 0 else x1 - 9
        beam = [(base, band), (base + side * 4, band - 10), (base + side * 10, band - 18),
                (base + side * 15, y0 - 14)]
        for a, b in zip(beam, beam[1:]):
            p.blob([("capsule", a, b, 4.2)], BONE, BONE_SHADE, off=(1, 1.4))
        for k, (tx, ty) in enumerate(beam[1:3]):
            tip = (tx - side * (3 + 2 * k), ty - 9 - 2 * k)
            p.blob([("capsule", (tx, ty), tip, 3.4)], BONE, BONE_SHADE, off=(1, 1.4))
        tx, ty = beam[-1]
        p.blob([("capsule", (tx, ty), (tx + side * 6, ty - 3), 3.2)], BONE, BONE_SHADE, off=(1, 1.4))
    # The woven circlet round the brow (and the back of the head from behind).
    ring = [("ellipse", [x0 - 1, band - 4, x1 + 1, band + 4])]
    p.blob(ring, BARK, BARK_SHADE)
    for k in range(9):
        fx = x0 + 2 + (x1 - x0 - 4) * k / 8
        p.line([(fx - 2, band - 2.5), (fx + 2, band + 2.5)], BARK_LIGHT, 0.8)
    for k in range(5):
        fx = x0 + 6 + (x1 - x0 - 12) * k / 4
        p.blob([("ellipse", [fx - 3.5, band - 5.5, fx + 3.5, band - 0.5])], MOSS, MOSS_SHADE, line=DETAIL)
    if face is not None:
        lx = w / 2 + 12 * face
        leaf(p, lx - 3, band - 6, 3.4, -1)
        leaf(p, lx + 3, band - 6, 3.4)
    return p.finish()


def draw_barkhide_hauberk(d):
    """Overlapping plates of bark over a moss-green tunic, a mossy collar,
    a root belt with a wooden toggle and bark shoulder plates."""
    p = Pen(BODY)
    w, h = BODY
    cx, top, bottom, shapes = torso_shapes(d, pad=1.5)
    face = FACE[d]
    tunic = p.blob(shapes, MOSS_SHADE, BARK_SHADE)
    # Rows of bark plates, clipped to the torso.
    for row, y in enumerate((9, 16, 23)):
        n = 5
        for k in range(n):
            x = cx - bottom + (2 * bottom) * (k + 0.5 * (row % 2)) / n
            p.blob([("rect", [x - 5, y, x + 4, y + 8], 2.5)], BARK, BARK_SHADE, line=DETAIL, clip=tunic,
                   off=(1.4, 1.2))
            if abs(x - 2 - cx) < bottom - 5:
                p.line([(x - 2, y + 2), (x - 2.5, y + 6)], BARK_LIGHT, 0.7)
    # A root belt and a wooden toggle.
    p.blob([("rect", [cx - bottom - 2, h - 13, cx + bottom + 2, h - 9], 1.5)], BARK_SHADE, line=DETAIL, clip=tunic)
    if face is not None:
        bx = cx + 12 * face
        p.rect([bx - 4, h - 14.5, bx + 4, h - 7.5], BARK_LIGHT, radius=2, line=DETAIL)
    # A thick collar of moss.
    p.blob([("ellipse", [cx - top, 0, cx + top, 13])], MOSS, MOSS_SHADE)
    for k in range(4):
        mx = cx - top + 6 + (2 * top - 12) * k / 3
        p.ellipse([mx - 1.2, 4, mx + 1.2, 6.4], MOSS_LIGHT, line=0)
    # Bark shoulder plates.
    if d != "E":
        p.blob([("ellipse", [cx - top - 6, 3, cx - top + 9, 16])], BARK, BARK_SHADE)
    p.blob([("ellipse", [cx + top - 9, 3, cx + top + 6, 16])], BARK, BARK_SHADE)
    if face is not None:
        leaf(p, cx + top * 0.6, 7, 3)
    return p.finish()


def draw_rootbound_gloves():
    """Moss-green wraps bound with roots on the forearm, a bark mitten and
    a leaf at the cuff."""
    p = Pen(ARM)
    w, _ = ARM
    p.blob([("rect", [w / 2 - 6.5, 4, w / 2 + 6.5, 13], 2.5)], MOSS, MOSS_SHADE, off=(1.6, 1))
    for y in (6, 9.5):
        p.line([(w / 2 - 6, y), (w / 2 + 6, y + 1.6)], BARK_SHADE, 1.1)
    hand(p, BARK, BARK_SHADE)
    p.line([(w / 2 - 3, 15), (w / 2 + 2, 17)], BARK_LIGHT, 0.8)
    leaf(p, w / 2 + 4, 4.5, 2.6)
    return p.finish()


def draw_mossweave_leggings(d, frame):
    """Moss-green woven leggings with roots wound round the shins and a
    bark-plated belt."""
    p = Pen(LEGS)
    for hip, foot, dy, i in legs_of(d, frame):
        far = d == "E" and i == 1
        fy = foot_y(dy)
        p.blob([("capsule", (hip, HIP_Y + 2), (foot, fy - 3.5), 14)], MOSS_SHADE if far else MOSS, MOSS_SHADE)
        for k in range(2):
            y = fy - 6 - 3.2 * k
            p.line([(foot - 6, y), (foot + 6, y - 1.6)], BARK_SHADE, 1.1)
    hw = hip_block(p, d, BARK, BARK_SHADE)
    for k in range(4):
        x = LEGS[0] / 2 - hw + 4 + (2 * hw - 8) * k / 3
        p.line([(x, 2), (x, 8)], BARK_SHADE, 0.8)
    return p.finish()


def main():
    for d in DIRS:
        save(draw_antler_crown(d), "armor", "antler_crown", f"head_{d}.png")
        save(draw_barkhide_hauberk(d), "armor", "barkhide_hauberk", f"body_{d}.png")
        for f in range(WALK_FRAMES + 1):
            save(draw_mossweave_leggings(d, f), "armor", "mossweave_leggings", f"legs_{d}_{f}.png")
    save(draw_rootbound_gloves(), "armor", "rootbound_gloves", "arm.png")
    save(draw_thornroot_cudgel(), "weapons", "thornroot_cudgel", "weapon.png")
    save(draw_elderthorn_spear(), "weapons", "elderthorn_spear", "weapon.png")
