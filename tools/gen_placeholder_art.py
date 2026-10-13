"""Generates the placeholder sprite art: a base human in 4 parts (head, body,
arms, legs), a Normal leather armor set and the Brigand Chief's Iron Helm drawn on top of those parts, a club,
a spear, an arming sword, a round shield, a staff, a sacred mace and a hunting bow. Real hand-drawn art replaces these files later; the file names and
canvas sizes are the contract with the game (see art/human/rig.tres).

Run from the project root:  python3 tools/gen_placeholder_art.py
Everything is drawn at 2x and shown at half size in game.
"""
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent / "art"

# The 5 drawn directions. W, SW and NW are mirrors of E, SE and NE.
DIRS = ["S", "SE", "E", "NE", "N"]
# How wide the figure looks from each direction (1 = facing the camera).
WIDTH = {"S": 1.0, "SE": 0.85, "E": 0.6, "NE": 0.85, "N": 1.0}
# Where the face points, from -1 (left) to 1 (right). None = seen from behind.
FACE = {"S": 0.0, "SE": 0.45, "E": 0.85, "NE": None, "N": None}
WALK_FRAMES = 4

# Canvas sizes (2x). Anchors: legs/body/head at bottom center, arm at top center.
LEGS = (48, 44)
BODY = (56, 48)
HEAD = (40, 40)
ARM = (16, 44)
WEAPON = (16, 64)

# The palette follows docs/design/art-style.md: a warm ink outline, cream
# skin, muted earthy cloth and leather, worn iron, and gold for trim.
OUTLINE = (26, 20, 24, 255)
# Outline width at 2x: thick ink lines, as in a hand-inked cutout.
LINE = 2
SKIN = (238, 208, 174, 255)
SKIN_DARK = (200, 160, 128, 255)
BLUSH = (222, 150, 140, 255)
EYE_SHINE = (250, 244, 230, 255)
HAIR = (70, 44, 34, 255)
SHIRT = (222, 210, 182, 255)
SHIRT_DARK = (176, 160, 134, 255)
SHORTS = (110, 92, 82, 255)
FEET = (62, 46, 40, 255)
LEATHER = (156, 92, 52, 255)
LEATHER_DARK = (106, 60, 36, 255)
LEATHER_LIGHT = (192, 128, 78, 255)
BELT = (56, 36, 26, 255)
BUCKLE = (232, 184, 74, 255)
IRON = (122, 124, 132, 255)
IRON_DARK = (74, 74, 86, 255)
IRON_LIGHT = (186, 188, 196, 255)
PLUME = (184, 50, 58, 255)
WOOD = (140, 92, 50, 255)
WOOD_DARK = (92, 58, 32, 255)
STEEL = (196, 200, 208, 255)
STEEL_DARK = (110, 114, 126, 255)
ARCANE = (155, 92, 255, 255)
ARCANE_LIGHT = (234, 220, 255, 255)
GOLD = (232, 184, 74, 255)
GOLD_DARK = (140, 106, 44, 255)
STRING = (236, 223, 196, 255)


def canvas(size):
    img = Image.new("RGBA", size, (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def save(img, *parts):
    path = ROOT.joinpath(*parts)
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path)


# --- Legs (base: shorts and bare legs; leather trousers on top) ---

def leg_offsets(d, frame):
    """Per-leg (dx, dy) for a walk frame. Side views swing the legs forward
    and back; front and back views lift them in turn."""
    swing = [0, 1, 0, -1][frame]
    if d == "E":
        return [(5 * swing, 0), (-5 * swing, 0)]
    if d in ("SE", "NE"):
        return [(3 * swing, -2 * max(swing, 0)), (-3 * swing, -2 * max(-swing, 0))]
    return [(0, -4 * max(swing, 0)), (0, -4 * max(-swing, 0))]


def draw_legs(d, frame, color, dark, with_feet):
    img, g = canvas(LEGS)
    w, h = LEGS
    half = int(9 * WIDTH[d])
    leg_w = 9
    for i, (dx, dy) in enumerate(leg_offsets(d, frame)):
        side = -1 if i == 0 else 1
        cx = w // 2 + side * half // 2 + dx
        if d == "E":
            cx = w // 2 + dx
        top = 2
        bottom = h - 4 + dy
        fill = color if i == 0 or d != "E" else dark
        g.rectangle([cx - leg_w // 2, top, cx + leg_w // 2, bottom], fill=fill, outline=OUTLINE, width=LINE)
        if with_feet:
            toe = 4 if d in ("E", "SE", "NE") else 0
            g.rectangle([cx - leg_w // 2, bottom - 4, cx + leg_w // 2 + toe, bottom + 3], fill=FEET, outline=OUTLINE, width=LINE)
    return img


def draw_base_legs(d, frame):
    img = draw_legs(d, frame, SKIN, SKIN_DARK, True)
    g = ImageDraw.Draw(img)
    w, _ = LEGS
    half = int(13 * WIDTH[d]) + 2
    g.rectangle([w // 2 - half, 0, w // 2 + half, 14], fill=SHORTS, outline=OUTLINE, width=LINE)
    return img


def draw_trousers(d, frame):
    # Same leg shapes, stopping above the feet.
    img, g = canvas(LEGS)
    w, h = LEGS
    half = int(9 * WIDTH[d])
    for i, (dx, dy) in enumerate(leg_offsets(d, frame)):
        side = -1 if i == 0 else 1
        cx = w // 2 + side * half // 2 + dx if d != "E" else w // 2 + dx
        bottom = h - 8 + dy
        fill = LEATHER if i == 0 or d != "E" else LEATHER_DARK
        g.rectangle([cx - 5, 0, cx + 5, bottom], fill=fill, outline=OUTLINE, width=LINE)
        g.line([cx - 5, bottom - 3, cx + 5, bottom - 3], fill=LEATHER_DARK, width=2)
    hip = int(13 * WIDTH[d]) + 3
    g.rectangle([w // 2 - hip, 0, w // 2 + hip, 12], fill=LEATHER, outline=OUTLINE, width=LINE)
    return img


# --- Body (base: plain shirt; leather jerkin on top) ---

def torso_box(d, pad=0):
    w, h = BODY
    half = int(20 * WIDTH[d]) + pad
    return [w // 2 - half, 6 - pad, w // 2 + half, h - 1]


def draw_base_body(d):
    img, g = canvas(BODY)
    box = torso_box(d)
    g.rounded_rectangle(box, radius=8, fill=SHIRT, outline=OUTLINE, width=LINE)
    x0, y0, x1, y1 = box
    # Shade the far side.
    if d in ("SE", "E", "NE"):
        g.rounded_rectangle([x0 + 2, y0 + 2, x0 + (x1 - x0) // 3, y1 - 2], radius=6, fill=SHIRT_DARK)
    # Neck.
    if FACE[d] is not None:
        nx = BODY[0] // 2 + int(4 * FACE[d])
        g.rectangle([nx - 5, 2, nx + 5, 8], fill=SKIN, outline=OUTLINE, width=LINE)
    return img


def draw_jerkin(d):
    img, g = canvas(BODY)
    box = torso_box(d, pad=1)
    g.rounded_rectangle(box, radius=8, fill=LEATHER, outline=OUTLINE, width=LINE)
    x0, y0, x1, y1 = box
    if d in ("SE", "E", "NE"):
        g.rounded_rectangle([x0 + 2, y0 + 2, x0 + (x1 - x0) // 3, y1 - 2], radius=6, fill=LEATHER_DARK)
    # Shoulder pads.
    g.ellipse([x0 - 2, y0 - 1, x0 + 12, y0 + 10], fill=LEATHER_LIGHT, outline=OUTLINE, width=LINE)
    g.ellipse([x1 - 12, y0 - 1, x1 + 2, y0 + 10], fill=LEATHER_LIGHT, outline=OUTLINE, width=LINE)
    # Belt.
    g.rectangle([x0, y1 - 10, x1, y1 - 5], fill=BELT)
    if FACE[d] is not None:
        bx = BODY[0] // 2 + int(10 * FACE[d])
        g.rectangle([bx - 3, y1 - 11, bx + 3, y1 - 4], fill=BUCKLE, outline=OUTLINE, width=LINE)
        # Lacing down the front.
        for y in range(y0 + 8, y1 - 12, 6):
            g.line([bx - 3, y, bx + 3, y + 3], fill=LEATHER_DARK, width=2)
    return img


# --- Head (base: face and hair; leather cap on top) ---

def draw_base_head(d):
    img, g = canvas(HEAD)
    w, h = HEAD
    rx = int(16 * (0.85 + 0.15 * WIDTH[d]))
    box = [w // 2 - rx, 4, w // 2 + rx, h - 2]
    face = FACE[d]
    g.ellipse(box, fill=SKIN if face is not None else HAIR, outline=OUTLINE, width=LINE)
    if face is None:
        if d == "NE":
            # A sliver of cheek and an ear on the right.
            g.chord(box, 300, 60, fill=SKIN, outline=OUTLINE, width=LINE)
        return img
    # Hair on top and at the back.
    g.chord(box, 180, 360, fill=HAIR, outline=OUTLINE, width=LINE)
    if face > 0.6:
        g.pieslice(box, 90, 270, fill=HAIR, outline=OUTLINE, width=LINE)
    elif face > 0.3:
        g.pieslice(box, 135, 225, fill=HAIR, outline=OUTLINE, width=LINE)
    cx = w // 2 + int(10 * face)
    eye_y = h // 2 + 4
    # Big round ink eyes with a glint, and a touch of blush under them.
    if face < 0.6:
        for ex in (cx - 6, cx + 6):
            g.ellipse([ex - 2, eye_y - 3, ex + 2, eye_y + 3], fill=OUTLINE)
            g.point([(ex - 1, eye_y - 2)], fill=EYE_SHINE)
            g.rectangle([ex - 2, eye_y + 5, ex + 1, eye_y + 6], fill=BLUSH)
    else:
        g.ellipse([cx + 1, eye_y - 3, cx + 5, eye_y + 3], fill=OUTLINE)
        g.point([(cx + 2, eye_y - 2)], fill=EYE_SHINE)
        g.rectangle([cx - 1, eye_y + 5, cx + 2, eye_y + 6], fill=BLUSH)
        g.polygon([(box[2] - 1, eye_y + 2), (box[2] + 3, eye_y + 6), (box[2] - 1, eye_y + 8)], fill=SKIN, outline=OUTLINE, width=LINE)
    return img


def draw_cap(d):
    img, g = canvas(HEAD)
    w, h = HEAD
    rx = int(16 * (0.85 + 0.15 * WIDTH[d])) + 2
    box = [w // 2 - rx, 2, w // 2 + rx, h - 4]
    # Dome over the top of the head: the face stays visible.
    g.chord(box, 180, 360, fill=LEATHER, outline=OUTLINE, width=LINE)
    mid = (box[1] + box[3]) // 2
    g.rectangle([box[0], mid - 3, box[2], mid + 2], fill=LEATHER_DARK, outline=OUTLINE, width=LINE)
    if FACE[d] is None:
        # Seen from behind the cap covers the back of the head too.
        g.chord([box[0], mid - 10, box[2], box[3] + 2], 0, 180, fill=LEATHER, outline=OUTLINE, width=LINE)
    g.line([w // 2, box[1] + 2, w // 2, mid - 4], fill=LEATHER_LIGHT, width=2)
    return img


def draw_iron_helm(d):
    """The Brigand Chief's Iron Helm: an open iron helm (the face shows) with
    a nasal bar, cheek guards, rivets and a red plume."""
    img, g = canvas(HEAD)
    w, h = HEAD
    rx = int(16 * (0.85 + 0.15 * WIDTH[d])) + 2
    box = [w // 2 - rx, 3, w // 2 + rx, h - 3]
    face = FACE[d]
    mid = (box[1] + box[3]) // 2
    # Plume on the crest, trailing away from the face.
    trail = -int(6 * face) if face is not None else 0
    g.polygon([(w // 2 - 2, box[1] + 3), (w // 2 + 2, box[1] + 3),
               (w // 2 + 3 + trail, 0), (w // 2 - 3 + trail, 0)], fill=PLUME, outline=OUTLINE, width=LINE)
    # Iron dome with a riveted band.
    g.chord(box, 180, 360, fill=IRON, outline=OUTLINE, width=LINE)
    g.rectangle([box[0], mid - 3, box[2], mid + 2], fill=IRON_DARK, outline=OUTLINE, width=LINE)
    for i in range(-2, 3):
        g.point([(w // 2 + i * rx // 3, mid - 1)], fill=IRON_LIGHT)
    if face is None:
        # From behind: the helm and a neck guard cover the back of the head.
        g.chord([box[0], mid - 10, box[2], box[3] + 1], 0, 180, fill=IRON, outline=OUTLINE, width=LINE)
        g.line([box[0] + 4, box[3] - 6, box[2] - 4, box[3] - 6], fill=IRON_DARK, width=2)
    else:
        cx = w // 2 + int(10 * face)
        # Nasal bar down the middle of the face.
        g.rectangle([cx - 1, mid, cx + 2, mid + 9], fill=IRON, outline=OUTLINE, width=LINE)
        # Cheek guards (only the near one in profile).
        if face < 0.6:
            g.rectangle([box[0], mid, box[0] + 4, mid + 11], fill=IRON_DARK, outline=OUTLINE, width=LINE)
        g.rectangle([box[2] - 4, mid, box[2], mid + 11], fill=IRON_DARK, outline=OUTLINE, width=LINE)
    g.line([w // 2 - 4, box[1] + 4, w // 2 - 8, mid - 5], fill=IRON_LIGHT, width=2)
    return img


# --- Arms (base: bare arm; leather gloves on top) and the club ---

def draw_base_arm():
    img, g = canvas(ARM)
    w, h = ARM
    g.rounded_rectangle([w // 2 - 5, 0, w // 2 + 5, h - 10], radius=4, fill=SHIRT, outline=OUTLINE, width=LINE)
    g.rounded_rectangle([w // 2 - 4, h - 22, w // 2 + 4, h - 8], radius=3, fill=SKIN, outline=OUTLINE, width=LINE)
    g.ellipse([w // 2 - 6, h - 13, w // 2 + 6, h - 1], fill=SKIN, outline=OUTLINE, width=LINE)
    return img


def draw_gloves():
    img, g = canvas(ARM)
    w, h = ARM
    g.rounded_rectangle([w // 2 - 6, h - 20, w // 2 + 6, h - 10], radius=3, fill=LEATHER_DARK, outline=OUTLINE, width=LINE)
    g.ellipse([w // 2 - 7, h - 14, w // 2 + 7, h], fill=LEATHER, outline=OUTLINE, width=LINE)
    return img


def draw_club():
    # Grip at the top (held in the hand), head at the bottom.
    img, g = canvas(WEAPON)
    w, h = WEAPON
    g.rectangle([w // 2 - 3, 0, w // 2 + 3, h - 22], fill=WOOD_DARK, outline=OUTLINE, width=LINE)
    g.rounded_rectangle([w // 2 - 7, h - 26, w // 2 + 7, h - 1], radius=5, fill=WOOD, outline=OUTLINE, width=LINE)
    for y in (h - 20, h - 12):
        g.point([(w // 2 - 3, y), (w // 2 + 3, y + 3)], fill=WOOD_DARK)
    return img


def draw_spear():
    # Grip at the top (held in the hand), a long shaft, the steel head at the bottom.
    img, g = canvas(WEAPON)
    w, h = WEAPON
    g.rectangle([w // 2 - 2, 0, w // 2 + 2, h - 16], fill=WOOD, outline=OUTLINE, width=LINE)
    g.rectangle([w // 2 - 3, h - 20, w // 2 + 3, h - 15], fill=STEEL_DARK, outline=OUTLINE, width=LINE)
    g.polygon([(w // 2, h - 1), (w // 2 - 5, h - 9), (w // 2, h - 16), (w // 2 + 5, h - 9)],
              fill=STEEL, outline=OUTLINE, width=LINE)
    g.line([(w // 2, h - 14), (w // 2, h - 4)], fill=STEEL_DARK)
    return img


def draw_sword():
    # Grip and pommel at the top (held in the hand), crossguard, then the blade.
    img, g = canvas(WEAPON)
    w, h = WEAPON
    g.ellipse([w // 2 - 3, 0, w // 2 + 3, 5], fill=BUCKLE, outline=OUTLINE, width=LINE)
    g.rectangle([w // 2 - 2, 4, w // 2 + 2, 13], fill=LEATHER_DARK, outline=OUTLINE, width=LINE)
    g.rectangle([w // 2 - 7, 13, w // 2 + 7, 17], fill=STEEL_DARK, outline=OUTLINE, width=LINE)
    g.polygon([(w // 2 - 3, 17), (w // 2 + 3, 17), (w // 2 + 3, h - 8), (w // 2, h - 1), (w // 2 - 3, h - 8)],
              fill=STEEL, outline=OUTLINE, width=LINE)
    g.line([(w // 2, 19), (w // 2, h - 8)], fill=STEEL_DARK)
    return img


SHIELD = (36, 36)


def draw_round_shield():
    # Seen face-on, centered on the hand: wooden boards, an iron rim and boss.
    img, g = canvas(SHIELD)
    w, h = SHIELD
    g.ellipse([1, 1, w - 2, h - 2], fill=IRON_DARK, outline=OUTLINE, width=LINE)
    g.ellipse([4, 4, w - 5, h - 5], fill=WOOD, outline=OUTLINE, width=LINE)
    for x in (w // 2 - 7, w // 2, w // 2 + 7):
        g.line([(x, 6), (x, h - 7)], fill=WOOD_DARK)
    g.ellipse([w // 2 - 5, h // 2 - 5, w // 2 + 5, h // 2 + 5], fill=IRON, outline=OUTLINE, width=LINE)
    g.point([(w // 2 - 2, h // 2 - 2)], fill=IRON_LIGHT)
    return img


def draw_staff():
    # A long wooden shaft, grip at the top; an arcane crystal held in a fork at the bottom.
    img, g = canvas(WEAPON)
    w, h = WEAPON
    g.rectangle([w // 2 - 2, 0, w // 2 + 2, h - 14], fill=WOOD, outline=OUTLINE, width=LINE)
    g.line([(w // 2 - 4, h - 18), (w // 2 - 2, h - 12)], fill=WOOD_DARK, width=2)
    g.line([(w // 2 + 4, h - 18), (w // 2 + 2, h - 12)], fill=WOOD_DARK, width=2)
    g.polygon([(w // 2, h - 1), (w // 2 - 5, h - 8), (w // 2, h - 16), (w // 2 + 5, h - 8)],
              fill=ARCANE, outline=OUTLINE, width=LINE)
    g.point([(w // 2 - 1, h - 10), (w // 2, h - 11)], fill=ARCANE_LIGHT)
    return img


def draw_sacred_mace():
    # A short wooden haft, grip at the top; a flanged steel head with a gold band.
    img, g = canvas(WEAPON)
    w, h = WEAPON
    g.rectangle([w // 2 - 2, 0, w // 2 + 2, h - 20], fill=WOOD_DARK, outline=OUTLINE, width=LINE)
    g.rectangle([w // 2 - 4, h - 24, w // 2 + 4, h - 20], fill=GOLD, outline=OUTLINE, width=LINE)
    g.polygon([(w // 2 - 7, h - 18), (w // 2 + 7, h - 18), (w // 2 + 7, h - 6), (w // 2, h - 1),
               (w // 2 - 7, h - 6)], fill=STEEL, outline=OUTLINE, width=LINE)
    for x in (w // 2 - 3, w // 2 + 3):
        g.line([(x, h - 17), (x, h - 5)], fill=STEEL_DARK)
    g.point([(w // 2, h - 12)], fill=GOLD)
    return img


def draw_hunting_bow():
    # A bent wooden stave with its string, grip at the top (held in the hand).
    img, g = canvas(WEAPON)
    w, h = WEAPON
    g.arc([w // 2 - 14, 2, w // 2 + 6, h - 3], start=270, end=90, fill=OUTLINE, width=5)
    g.arc([w // 2 - 13, 3, w // 2 + 5, h - 4], start=272, end=88, fill=WOOD, width=3)
    g.line([(w // 2 - 4, 3), (w // 2 - 4, h - 4)], fill=STRING)
    g.rectangle([w // 2 + 2, h // 2 - 4, w // 2 + 7, h // 2 + 4], fill=LEATHER_DARK, outline=OUTLINE, width=LINE)
    return img


def main():
    for d in DIRS:
        save(draw_base_head(d), "human", "base", f"head_{d}.png")
        save(draw_base_body(d), "human", "base", f"body_{d}.png")
        save(draw_cap(d), "armor", "leather_cap", f"head_{d}.png")
        save(draw_jerkin(d), "armor", "leather_jerkin", f"body_{d}.png")
        save(draw_iron_helm(d), "armor", "brigand_chief_iron_helm", f"head_{d}.png")
        for f in range(WALK_FRAMES):
            save(draw_base_legs(d, f), "human", "base", f"legs_{d}_{f}.png")
            save(draw_trousers(d, f), "armor", "leather_trousers", f"legs_{d}_{f}.png")
    save(draw_base_arm(), "human", "base", "arm.png")
    save(draw_gloves(), "armor", "leather_gloves", "arm.png")
    save(draw_club(), "weapons", "club", "weapon.png")
    save(draw_spear(), "weapons", "spear", "weapon.png")
    save(draw_sword(), "weapons", "arming_sword", "weapon.png")
    save(draw_round_shield(), "weapons", "round_shield", "weapon.png")
    save(draw_staff(), "weapons", "staff", "weapon.png")
    save(draw_sacred_mace(), "weapons", "sacred_mace", "weapon.png")
    save(draw_hunting_bow(), "weapons", "hunting_bow", "weapon.png")


if __name__ == "__main__":
    main()
