"""Placeholder art for the Crusader preset: the Censer Flail, Dawnbreaker (a
Morning Star) and the Templar armor set. Run through gen_placeholder_art.py
(its main() calls this module's main() at the end)."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from gen_placeholder_art import *  # noqa: E402,F401,F403

TABARD = (238, 232, 216, 255)
TABARD_SHADE = (196, 186, 164, 255)
CROSS = (184, 36, 44, 255)
CROSS_SHADE = (126, 24, 34, 255)
EMBER = (255, 132, 52, 255)
EMBER_LIGHT = (255, 214, 120, 255)


# --- Weapons ---

def draw_censer_flail():
    """A short gilded handle, a chain, and a pierced iron censer full of
    embers swinging at its end."""
    p = Pen((30, 70), WEAPON_SCALE)
    w, h = 30, 70
    c = w / 2
    p.blob([("rect", [c - 2.8, 0.5, c + 2.8, 22], 2)], WOOD_SHADE, STRAP, off=(1.5, 0))
    p.blob([("rect", [c - 5, 19, c + 5, 25], 1.5)], GOLD, GOLD_SHADE)
    # Chain links.
    for k in range(5):
        y = 26 + k * 4.4
        p.ellipse([c - 1.8, y, c + 1.8, y + 4.6], IRON_SHADE if k % 2 else IRON, line=DETAIL)
    # The censer: a round pierced cage with a gold cap and a cross on top.
    p.blob([("ellipse", [c - 12, h - 26, c + 12, h - 2])], IRON, IRON_SHADE, off=(2.5, 2.5))
    p.blob([("chord", [c - 9, h - 31, c + 9, h - 19], 180, 360)], GOLD, GOLD_SHADE)
    for dx, dy in ((-5, -16), (5, -16), (0, -10), (-6, -8), (6, -8)):
        p.ellipse([c + dx - 2, h + dy - 2, c + dx + 2, h + dy + 2], EMBER, line=DETAIL)
        p.ellipse([c + dx - 0.9, h + dy - 0.9, c + dx + 0.9, h + dy + 0.9], EMBER_LIGHT, line=0)
    p.line([(c - 11, h - 14), (c + 11, h - 14)], IRON_SHADE, 0.9)
    return p.finish()


def draw_dawnbreaker():
    """A long two-handed haft wrapped in red cloth, ending in a gilded spiked
    ball like a rising sun."""
    p = Pen((56, 100), WEAPON_SCALE)
    w, h = 56, 100
    c = w / 2
    p.blob([("rect", [c - 3.5, 0.5, c + 3.5, h - 30], 3)], WOOD_SHADE, STRAP, off=(1.6, 0))
    for y in (6, 26, 46):
        p.rect([c - 4.5, y, c + 4.5, y + 7], CROSS, radius=1.5, line=DETAIL)
    p.blob([("rect", [c - 6, h - 36, c + 6, h - 29], 1.5)], GOLD, GOLD_SHADE)
    cx, cy, r = c, h - 17, 14
    spikes = []
    for k in range(10):
        a = math.radians(k * 36 + 18)
        tip = (cx + math.cos(a) * (r + 8), cy + math.sin(a) * (r + 8))
        left = (cx + math.cos(a - 0.3) * (r - 1), cy + math.sin(a - 0.3) * (r - 1))
        right = (cx + math.cos(a + 0.3) * (r - 1), cy + math.sin(a + 0.3) * (r - 1))
        spikes.append(("poly", [left, tip, right]))
    p.blob(spikes, STEEL, STEEL_SHADE, off=(1.5, 1.5))
    p.blob([("ellipse", [cx - r, cy - r, cx + r, cy + r])], GOLD, GOLD_SHADE, off=(3, 3))
    p.ellipse([cx - 5, cy - 5, cx + 5, cy + 5], EMBER_LIGHT, line=DETAIL)
    p.ellipse([cx - 9, cy - 10, cx - 5, cy - 6], SHINE, line=0)
    return p.finish()


# --- Armor ---

def draw_templar_great_helm(d):
    """A flat-topped steel great helm with a cross-shaped visor slit and a
    gold cross down the front: it covers the face."""
    p = Pen(HEAD)
    w, h = HEAD
    x0, y0, x1, y1 = head_box(d, grow=2.5)
    face = FACE[d]
    p.blob([("rect", [x0 + 2, y0 - 4, x1 - 2, y1 - 1], 12)], STEEL, STEEL_SHADE, off=(3, 2.5))
    # Top band and bottom rim.
    p.blob([("rect", [x0 + 2, y0 - 4, x1 - 2, y0 + 4], 6)], STEEL_SHADE, line=DETAIL)
    p.blob([("rect", [x0, y1 - 7, x1, y1 - 1], 3)], IRON_SHADE, line=DETAIL)
    for k in range(-2, 3):
        rx = w / 2 + k * (x1 - x0) / 6
        p.ellipse([rx - 1, y1 - 5, rx + 1, y1 - 3], IRON_LIGHT, line=0)
    if face is not None:
        fx = w / 2 + 14 * face
        eye_y = (y0 + y1) / 2 - 2
        # The visor slit and breaths.
        p.rect([fx - 13 * (1 - 0.4 * face), eye_y - 1.8, fx + 13 * (1 - 0.4 * face), eye_y + 1.8], INK,
               radius=1, line=0)
        p.blob([("rect", [fx - 2, y0 + 2, fx + 2, y1 - 7], 1)], GOLD, GOLD_SHADE, line=DETAIL)
        for k in range(3):
            p.ellipse([fx + 5 - 0.8, eye_y + 6 + k * 3, fx + 5 + 0.8, eye_y + 7.6 + k * 3], INK, line=0)
    else:
        p.line([(x0 + 7, y1 - 12), (x1 - 7, y1 - 12)], STEEL_SHADE, 1.4)
    p.arc([x0 + 6, y0 + 4, x1 - 6, y1 - 8], 200, 245, SHINE, 1.6)
    return p.finish()


def draw_templar_tabard(d):
    """Steel mail under a long white tabard with a red cross, steel
    pauldrons and a sword belt."""
    p = Pen(BODY)
    w, h = BODY
    cx, top, bottom, shapes = torso_shapes(d, pad=1.5)
    face = FACE[d]
    mail = p.blob(shapes, STEEL_SHADE, IRON_SHADE)
    for y in range(8, h - 2, 4):
        p.blob([("rect", [cx - bottom - 2, y, cx + bottom + 2, y + 0.7], 0)], IRON_SHADE, line=0, clip=mail)
    # The tabard panel (front or back).
    fx = cx + (10 * face if face is not None else 0)
    half = 13 if face is None else 13 - 4 * face
    p.blob([("rect", [fx - half, 6, fx + half, h + 2], 3)], TABARD, TABARD_SHADE, clip=mail)
    if face is None or face < 0.9:
        p.blob([("rect", [fx - 2.6, 9, fx + 2.6, h - 4], 0.5),
                ("rect", [fx - half + 3, 15, fx + half - 3, 20], 0.5)], CROSS, CROSS_SHADE, line=DETAIL)
    # A belt over the tabard.
    p.blob([("rect", [cx - bottom - 2, h - 14, cx + bottom + 2, h - 10], 1)], STRAP, line=DETAIL, clip=mail)
    if face is not None:
        p.rect([fx - 3, h - 15, fx + 3, h - 9], GOLD, radius=1, line=DETAIL)
    # Steel pauldrons.
    if d != "E":
        p.blob([("ellipse", [cx - top - 6, 2, cx - top + 9, 16])], STEEL, STEEL_SHADE)
    p.blob([("ellipse", [cx + top - 9, 2, cx + top + 6, 16])], STEEL, STEEL_SHADE)
    return p.finish()


def draw_templar_gauntlets():
    """Steel gauntlets with a flared cuff and a gold rim."""
    p = Pen(ARM)
    w, _ = ARM
    p.blob([("poly", [(w / 2 - 8, 4), (w / 2 + 8, 4), (w / 2 + 6.5, 13), (w / 2 - 6.5, 13)])], STEEL, STEEL_SHADE,
           off=(1.6, 1))
    p.line([(w / 2 - 7.5, 5.2), (w / 2 + 7.5, 5.2)], GOLD, 1.1)
    p.line([(w / 2 + 3.5, 7), (w / 2 + 3, 12)], SHINE, 0.8)
    hand(p, STEEL_SHADE, IRON_SHADE)
    return p.finish()


def draw_templar_greaves(d, frame):
    """Mail chausses with steel knee and shin plates, a white tabard hem
    over the hips."""
    p = Pen(LEGS)
    for hip, foot, dy, i in legs_of(d, frame):
        far = d == "E" and i == 1
        fy = foot_y(dy)
        p.blob([("capsule", (hip, HIP_Y + 2), (foot, fy - 3), 14)], IRON_SHADE if far else STEEL_SHADE, IRON_SHADE)
        p.blob([("rect", [foot - 7, fy - 11, foot + 7, fy - 1], 3)], IRON_SHADE if far else STEEL, STEEL_SHADE)
        p.line([(foot + 3, fy - 9), (foot + 3, fy - 3)], SHINE, 0.8)
    w, _ = LEGS
    hw = 15 * WIDTH[d] + 5
    p.blob([("rect", [w / 2 - hw, 0, w / 2 + hw, 11], 4)], TABARD, TABARD_SHADE)
    p.line([(w / 2 - hw + 1, 9.5), (w / 2 + hw - 1, 9.5)], CROSS, 1.3)
    return p.finish()


def main():
    for d in DIRS:
        save(draw_templar_great_helm(d), "armor", "templar_great_helm", f"head_{d}.png")
        save(draw_templar_tabard(d), "armor", "templar_tabard", f"body_{d}.png")
        for f in range(WALK_FRAMES + 1):
            save(draw_templar_greaves(d, f), "armor", "templar_greaves", f"legs_{d}_{f}.png")
    save(draw_templar_gauntlets(), "armor", "templar_gauntlets", "arm.png")
    save(draw_censer_flail(), "weapons", "censer_flail", "weapon.png")
    save(draw_dawnbreaker(), "weapons", "dawnbreaker", "weapon.png")
