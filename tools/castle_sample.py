"""The castle's sample sheet (the castle, step 1, C4): one picture for Ricardo to pick the throne room's look.

    python3 tools/castle_sample.py <steward dir> <out.png>

<steward dir> holds the Steward drawn by the game's own figure painter (tools/npc_sheet.gd ids=steward bg=none):
steward_f2_z1.png, steward_f1_z1.png (in the room) and steward_f2_z4.png, steward_f1_z4.png (the close panel).
Icons come from art/icons/castle/ (python3 tools/gen_item_icons.py castle). The room is a mock up rendered from the
props' models in tools/lowpoly/throne_room.py with the game's camera (world y on screen 1:1, models squashed by
mesh.DEPTH), the light laid on as a light map the way SceneLight does it (ambient times base, plus pools).
"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools" / "lowpoly"))

import numpy as np  # noqa: E402
from PIL import Image, ImageDraw, ImageFilter, ImageFont  # noqa: E402

import castle_table as CT  # noqa: E402
import mesh as M  # noqa: E402
import throne_room as TR  # noqa: E402

# ArtStyle (art/style/kingdom.tres) values the sheet uses for its frame and text.
INK = (26, 20, 24)
BONE = (236, 223, 196)
GRACE = (232, 184, 74)
SHADOW_DIR = (0.7, 0.2)
SHADOW_ALPHA = 0.6

W, D, H = 760.0, 520.0, 128.0
ROOM_SIZE = (860, 735)
ROOM_ANCHOR = (430, 182)

# The two light choices: A, the windows are the key light (day) and the braziers answer; B, dusk, the braziers are
# the key and the windows only a cold edge.
LIGHTS = {
    "A": {"ambient": (0.50, 0.52, 0.62), "shaft": (1.05, 1.02, 0.98), "shaft_k": 0.85, "fire": (1.0, 0.58, 0.28),
          "fire_k": 0.38, "fire_r": 80},
    "B": {"ambient": (0.34, 0.36, 0.50), "shaft": (0.42, 0.52, 0.78), "shaft_k": 0.45, "fire": (1.1, 0.6, 0.28),
          "fire_k": 0.95, "fire_r": 150},
}
WINDOWS = (110, 250, 390)
BRAZIERS = [(-140, 52), (140, 52), (-190, 330)]
TABLE_AT = (-30, 280)
TABLE_SCALE = 0.8
LECTERN_AT = (318, 230)
STEWARD_AT = (82, 318)


def at(m, wx, wy, z=0.0):
    return m.move(wx, 2 * wy, z)


def props(banner):
    m = TR.dais().move(0, 36, 0)
    m += TR.throne().move(0, 40, 20)
    m += (TR.banner_long() if banner == "long" else TR.banners_pair()).move(0, 4, 0)
    for x, y in BRAZIERS:
        m += at(TR.brazier(True), x, y)
    m += at(TR.lectern().scale(1.3).rot("z", 30), *LECTERN_AT)
    m += at(CT.castle(CT.GROWN).scale(TABLE_SCALE), *TABLE_AT, 41 * TABLE_SCALE)
    return m


def shadow_of(m):
    """Every triangle laid flat on the floor along the one light (ArtStyle.shadow_dir; world y doubled)."""
    def fn(p):
        z = np.clip(p[:, 2], 0, None)
        return np.stack([p[:, 0] + SHADOW_DIR[0] * z, p[:, 1] + 2 * SHADOW_DIR[1] * z, np.full(len(p), 0.4)], 1)
    return m.apply(fn)


def screen(wx, wy, z=0.0):
    return (wx + ROOM_ANCHOR[0], wy - z + ROOM_ANCHOR[1])


def light_map(kind, size):
    cfg = LIGHTS[kind]
    w, h = size
    lm = np.ones((h, w, 3)) * np.array(cfg["ambient"])
    # Window shafts: from each bay in the west wall across the floor, to the right and a little toward the door.
    shafts = Image.new("L", size, 0)
    d = ImageDraw.Draw(shafts)
    reach = 620
    for c in WINDOWS:
        y0, y1 = c - 26, c + 26
        x0 = -W / 2
        pts = [screen(x0, y0), screen(x0, y1), screen(x0 + reach, y1 + reach * 0.28), screen(x0 + reach, y0 + reach * 0.28)]
        d.polygon(pts, fill=255)
        # The bay itself, bright on the wall top.
        d.rectangle([screen(x0 - 30, y0, H)[0], screen(x0, y0, H)[1] - 2, screen(x0, y1, H)[0] + 2, screen(x0, y1, H)[1] + 2],
                    fill=255)
    shafts = shafts.filter(ImageFilter.GaussianBlur(14))
    fade = np.linspace(1.0, 0.25, w)[None, :]
    s = np.asarray(shafts, float) / 255.0 * fade
    lm += s[:, :, None] * np.array(cfg["shaft"]) * cfg["shaft_k"]
    # Brazier pools, centered a little above the floor so the walls behind them catch it.
    yy, xx = np.mgrid[0:h, 0:w]
    for x, y in BRAZIERS:
        sx, sy = screen(x, y, 20)
        r = cfg["fire_r"]
        g = np.exp(-(((xx - sx) ** 2) + ((yy - sy) * 1.3) ** 2) / (2 * r * r))
        lm += g[:, :, None] * np.array(cfg["fire"]) * cfg["fire_k"]
    return lm


def room(kind, banner):
    M.RES, M.SS = 1, 2
    hall, floor_n = TR.hall(W, D, H, windows=WINDOWS)
    rug = M.box((0, 590, 0.4), (70, 1000, 0.8), TR.RUNNER)
    ground = hall + rug
    ground_ids = list(range(floor_n)) + [len(hall.tris) + i for i in range(len(rug.tris))]
    stuff = props(banner)
    scene = ground + stuff
    m, (w, h), ids, shown = M._rasterize(scene, ROOM_SIZE, ROOM_ANCHOR, 0.0, False)
    img = M._image(M._shade(m), ids, shown, w, h)
    back = M._ink(shown, M.OUTLINE, M.INK)
    back.alpha_composite(img)
    full = np.asarray(back, float)
    # Shadows on the ground only.
    sm, _, sids, sshown = M._rasterize(shadow_of(stuff), ROOM_SIZE, ROOM_ANCHOR, 0.0, False)
    mask = Image.fromarray((sshown * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3 * M.SS))
    mask = np.asarray(mask, float) / 255.0
    is_ground = np.isin(ids, ground_ids)
    k = 1 - SHADOW_ALPHA * mask * is_ground
    full[:, :, :3] *= k[:, :, None]
    out = Image.fromarray(full.astype(np.uint8), "RGBA").resize(ROOM_SIZE, Image.LANCZOS)
    # The Steward, drawn by the game's figure painter, at his spot by the table.
    st = Image.open(STEWARD / "steward_f1_z1.png").convert("RGBA")
    sx, sy = screen(*STEWARD_AT)
    feet = (37.5, 101.0)
    shadow = Image.new("RGBA", out.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).ellipse([sx - 12, sy - 4, sx + 30, sy + 6], fill=(0, 0, 0, 110))
    out.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(3)))
    out.alpha_composite(st, (int(sx - feet[0]), int(sy - feet[1])))
    # The light map: base times light, clipped; the flames stay bright.
    arr = np.asarray(out, float)
    lm = light_map(kind, ROOM_SIZE)
    arr[:, :, :3] = np.clip(arr[:, :, :3] * lm, 0, 255)
    res = Image.fromarray(arr.astype(np.uint8), "RGBA")
    flames = Image.new("RGBA", ROOM_SIZE, (0, 0, 0, 0))
    fd = ImageDraw.Draw(flames)
    for x, y in BRAZIERS:
        fx, fy = screen(x, y, 44)
        rr = 10 if kind == "A" else 16
        fd.ellipse([fx - rr, fy - rr, fx + rr, fy + rr], fill=(255, 190, 90, 120 if kind == "A" else 170))
    res.alpha_composite(flames.filter(ImageFilter.GaussianBlur(6)))
    bg = Image.new("RGBA", ROOM_SIZE, INK + (255,))
    bg.alpha_composite(res)
    return bg


def castle_panel(stages):
    M.RES, M.SS = 2, 2
    m = CT.castle(stages)
    t = m.tris.reshape(-1, 3)
    sx, sy = t[:, 0], t[:, 1] * M.DEPTH - t[:, 2]
    size = (sx.max() - sx.min() + 8, sy.max() - sy.min() + 8)
    img = M.render(m, size, (-sx.min() + 4, -sy.min() + 4))
    return img


def font(name, size):
    try:
        return ImageFont.truetype(str(name), size)
    except OSError:
        return ImageFont.load_default()


def fit_w(img, w):
    k = w / img.width
    return img.resize((int(img.width * k), int(img.height * k)), Image.LANCZOS)


STEWARD = Path(".")


def main(steward_dir, out):
    global STEWARD
    STEWARD = Path(steward_dir)
    title = font(ROOT / "art/fonts/Cinzel.ttf", 26)
    head = font(ROOT / "art/fonts/Cinzel.ttf", 17)
    small = font("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 12)
    SW = 1600
    room_a = fit_w(room("A", "long"), 780)
    room_b = fit_w(room("B", "long"), 780)
    pair = room("A", "pair")
    crop_box = (230, 0, 630, 300)
    long_crop = room("A", "long").crop(crop_box)
    pair_crop = pair.crop(crop_box)
    young = castle_panel(CT.YOUNG)
    grown = castle_panel(CT.GROWN)
    sheet_h = 1600
    sheet = Image.new("RGBA", (SW, sheet_h), INK + (255,))
    d = ImageDraw.Draw(sheet)
    d.text((20, 14), "The castle, step 1: sample sheet", font=title, fill=GRACE)
    d.text((20, 48), "Rendered from the game's own low-poly models; the room is a mock up at the game's camera. "
           "Pick one light (1A or 1B) and one banner (1C or 1D).", font=small, fill=BONE)

    def label(x, y, text, sub=""):
        d.text((x, y), text, font=head, fill=GRACE)
        if sub:
            d.text((x, y + 22), sub, font=small, fill=BONE)

    y = 76
    label(20, y, "1A  Throne room from the door: window light (recommended)",
          "One light: tall west windows, braziers answering. Throne, table and roll read from the door.")
    label(810, y, "1B  The same room at dusk: brazier light",
          "The braziers are the key light, the windows only a cold edge. Warmer, darker, moodier.")
    sheet.alpha_composite(room_a, (10, y + 44))
    sheet.alpha_composite(room_b, (810, y + 44))
    y2 = y + 44 + room_a.height + 14
    label(20, y2, "1C  Banner: one long drop (recommended)", "Reads as one mark from the door.")
    label(420, y2, "1D  Banner: a pair and a carved crest", "Frames the throne; busier.")
    sheet.alpha_composite(fit_w(long_crop, 390), (20, y2 + 44))
    sheet.alpha_composite(fit_w(pair_crop, 390), (420, y2 + 44))
    # The Steward.
    label(830, y2, "4  The Steward", "Lean, slate coat, iron keys, the ledger. Front and three-quarter.")
    for i, f in enumerate(("steward_f2_z4.png", "steward_f1_z4.png")):
        s = Image.open(STEWARD / f).convert("RGBA")
        s = s.crop(s.getbbox())
        s = s.resize((int(s.width * 0.72), int(s.height * 0.72)), Image.LANCZOS)
        sheet.alpha_composite(s, (850 + i * 220, y2 + 50))
    y3 = y2 + 44 + 300 + 20
    label(20, y3, "2  The castle table: young (levels 1 to 3) and grown (levels 8 to 10)",
          "Eight pieces on a hill; a plot not built yet is four stakes and a string.")
    yg = fit_w(young, 500)
    gg = fit_w(grown, 500)
    sheet.alpha_composite(yg, (20, y3 + 44))
    sheet.alpha_composite(gg, (540, y3 + 44))
    # Icons.
    ix = 1060
    label(ix, y3, "3  Icons", "Goods, the eight buildings, the oath.")
    keys = ["food", "timber", "stone", "oath"] + CT.IDS
    names = {"food": "Food", "timber": "Timber", "stone": "Stone", "oath": "Oath", "keep": "Keep", "farm": "Farm",
             "lumber_camp": "Lumber camp", "quarry": "Quarry", "storehouse": "Storehouse", "barracks": "Barracks",
             "walls": "Walls and gate", "watchtower": "Watchtower"}
    for i, k in enumerate(keys):
        ic = Image.open(ROOT / "art/icons/castle" / (k + ".png")).convert("RGBA")
        cx, cy = ix + (i % 4) * 130, y3 + 50 + (i // 4) * 120
        d.rounded_rectangle([cx, cy, cx + 112, cy + 112], 10, fill=(44, 36, 46), outline=(90, 74, 60))
        sheet.alpha_composite(ic, (cx + 8, cy + 4))
        d.text((cx + 56, cy + 104), names[k], font=small, fill=BONE, anchor="ms")
    bottom = max(y3 + 44 + max(yg.height, gg.height), y3 + 50 + 3 * 120) + 16
    sheet = sheet.crop((0, 0, SW, bottom))
    Path(out).parent.mkdir(parents=True, exist_ok=True)
    sheet.convert("RGB").save(out)
    print("wrote", out, sheet.size)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
