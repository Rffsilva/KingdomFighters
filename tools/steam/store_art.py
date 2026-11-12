#!/usr/bin/env python3
"""The Steam store art kit: capsules, library art, screenshots and the soundtrack cover, made from the game's own art.

  python3 tools/steam/store_art.py [--out DIR] [--work DIR] [--skip-shots] [--only shots|art]
  python3 tools/steam/store_art.py --check [--out DIR]     # every file at its exact size, logo transparent, shots not blank

Steps: (1) shoot (Godot under xvfb, 1920x1080): the 10 screenshots and one key art frame, a Barbarian with a hammer
facing Morwen in the Barrowfields' arena at 3840x2160, HUD off (`world_shots.gd nohud=1`); (2) compose every asset
with Pillow from that frame, the title in Cinzel (the title font of art/style/kingdom.tres) in the ArtStyle's gold
and ink. Needs Godot 4.7.1 (`godot` on PATH or $GODOT) and `godot --headless --path . --import` run once.
No external art, no AI images, no other fonts. Sizes are from memory of Steam's asset list: check them against the app's
"Graphical Assets" page in Steamworks before uploading.
"""
import argparse
import os
import shutil
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont, ImageStat

REPO = Path(__file__).resolve().parents[2]
OUT = Path("/mnt/project-files/steam/store/")
WORK = Path("/tmp/kf_store_work")
FONT = REPO / "art/fonts/Cinzel.ttf"

# ArtStyle (art/style/kingdom.tres, scripts/game/art_style.gd)
INK = (0x1A, 0x14, 0x18)
VOID = (0x12, 0x0F, 0x16)
GRACE = (0xE8, 0xB8, 0x4A)
GRACE_DARK = (0x8C, 0x6A, 0x2C)
GRACE_PALE = (0xF6, 0xE3, 0xA8)
BONE = (0xEC, 0xDF, 0xC4)

# name -> (width, height, what it is for)
CAPSULES = {
    "capsule_header_920x430.png": (920, 430, "Store capsule: header (store page top, and the library when the game is new)"),
    "capsule_small_462x174.png": (462, 174, "Store capsule: small (search, lists, recommendations)"),
    "capsule_main_1232x706.png": (1232, 706, "Store capsule: main (the front page's big slot)"),
    "capsule_vertical_748x896.png": (748, 896, "Store capsule: vertical (the Steam client's tall slot)"),
    "page_background_1438x810.png": (1438, 810, "Store page background (dark, low contrast, no title)"),
    "library_capsule_600x900.png": (600, 900, "Library: capsule (the tall tile in a player's library)"),
    "library_header_920x430.png": (920, 430, "Library: header (recent games, the library's wide tile)"),
    "library_hero_3840x1240.png": (3840, 1240, "Library: hero (the wide banner over the game's page; no title, the logo goes over it)"),
    "library_logo_1280x720.png": (1280, 720, "Library: logo (title only, transparent background)"),
    "soundtrack_cover_3000x3000.png": (3000, 3000, "Soundtrack: cover (square, the album art)"),
    "soundtrack_capsule_600x900.png": (600, 900, "Soundtrack app: capsule 600x900"),
    "soundtrack_capsule_920x430.png": (920, 430, "Soundtrack app: capsule 920x430"),
}

# the ten screenshots: file, shot tool, arguments, what it shows, scene used
SHOT_SIZE = (1920, 1080)
SHOTS = [
    ("screenshot_01_dungeon_boss.png", "dungeon_shots", ["dungeon", "{o}", "level=3", "theme=crypt", "room=boss", "hero=20"], "A dungeon boss room (the Crypt), the boss asleep (the shot tool's room mode)"),
    ("screenshot_02_gods_arena.png", "world_shots", ["god2", "{o}", "size=1920x1080", "region=1", "level=30", "spot=0,-120", "ticks=60"], "Morwen's arena in the Barrowfields, her second phase, HUD on"),
    ("screenshot_03_courtyard.png", "courtyard_shots", ["at=600,300", "{o}", "size=1920x1080"], "The Kingdom's courtyard with the HUD"),
    ("screenshot_04_open_world_night.png", "world_shots", ["outpost", "{o}", "size=1920x1080", "region=1", "hour=0.97", "level=12"], "The Barrowfields' outpost at night"),
    ("screenshot_05_survivor_horde.png", "survivor_shots", ["archetype=barbarian", "level=10", "out={d}"], "Survivor mode, the run's fight (survivor_shots fight.png)"),
    ("screenshot_06_siege_battle.png", "battle_shots", ["mid", "{o}", "ticks=500"], "A siege mid battle, the camera on the gate and the army"),
    ("screenshot_07_weapon_master.png", "weapon_master_shots", ["out={o}", "weapon=war_hammer", "points=400"], "The Weapon Master's window (on the shot tool's plain backdrop)"),
    ("screenshot_08_armory.png", "dungeon_shots", ["armory_menu", "{o}"], "The Armory's menu in the courtyard"),
    ("screenshot_09_field_boss.png", "world_shots", ["near5", "{o}", "size=1920x1080", "region=1", "level=20", "ticks=300"], "A field boss's yard in the Barrowfields, the boss near"),
    ("screenshot_10_versus.png", "dungeon_shots", ["versus", "{o}"], "A Versus match"),
]
KEY_ARGS = ["god2", "{o}", "size=3840x2160", "region=1", "level=30", "nohud=1", "zoom=1.4", "spot=-300,-380", "ticks=80"]

DESCRIBE = {n: d for n, (_, _, d) in CAPSULES.items()}


# ---------------------------------------------------------------- shooting
def godot_bin() -> str:
    return os.environ.get("GODOT") or shutil.which("godot") or "/root/godot/godot"


def shoot_one(tool: str, args: list, size: tuple, work: Path, out: Path | None) -> None:
    w, h = size
    env = dict(os.environ, KF_W=str(w), KF_H=str(h))
    a = [x.replace("{o}", str(out) if out else "").replace("{d}", str(work / "surv")) for x in args]
    cmd = ["xvfb-run", "-a", "-s", f"-screen 0 {w}x{h}x24", godot_bin(), "--path", str(REPO), "--rendering-driver", "opengl3",
           "--resolution", f"{w}x{h}", "--script", f"res://tools/{tool}.gd", "--"] + a
    r = subprocess.run(cmd, env=env, capture_output=True, text=True, timeout=600)
    log = (r.stdout + r.stderr)
    (work / "logs").mkdir(parents=True, exist_ok=True)
    (work / "logs" / f"{out.stem if out else tool}.log").write_text(log)
    if "SCRIPT ERROR" in log:
        sys.exit(f"shot {tool} {a} broke, see {work}/logs")


def shoot_all(work: Path) -> None:
    (work / "shots").mkdir(parents=True, exist_ok=True)
    jobs = []
    with ThreadPoolExecutor(max_workers=3) as ex:
        for name, tool, args, _ in SHOTS:
            out = work / "shots" / name
            jobs.append(ex.submit(shoot_one, tool, args, SHOT_SIZE, work, out))
        for j in jobs:
            j.result()
    surv = work / "surv" / "fight.png"
    shutil.copy(surv, work / "shots" / "screenshot_05_survivor_horde.png")
    shoot_one("world_shots", KEY_ARGS, (3840, 2160), work, work / "key_raw.png")


# ---------------------------------------------------------------- art helpers
def font(size: int, weight: int = 800) -> ImageFont.FreeTypeFont:
    f = ImageFont.truetype(str(FONT), size)
    try:
        f.set_variation_by_axes([weight])
    except Exception:
        pass
    return f


def grade(img: Image.Image) -> Image.Image:
    """Dark and dangerous: less light, less color, a vignette, the ink at the corners."""
    img = img.convert("RGB")
    img = ImageEnhance.Color(img).enhance(0.8)
    img = ImageEnhance.Contrast(img).enhance(1.12)
    img = ImageEnhance.Brightness(img).enhance(0.78)
    w, h = img.size
    mask = Image.new("L", (w // 8, h // 8), 0)
    d = ImageDraw.Draw(mask)
    d.ellipse([-w // 20, -h // 14, w // 8 + w // 20, h // 8 + h // 14], fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(w // 40)).resize((w, h), Image.BILINEAR)
    dark = Image.new("RGB", (w, h), VOID)
    return Image.composite(img, dark, mask.point(lambda v: int(90 + v * 165 / 255)))


def narrow(img: Image.Image, cut_from: int, cut_to: int, feather: int = 160) -> Image.Image:
    """Take the columns cut_from..cut_to out of the picture and blend the seam: the hero and the god stand closer."""
    w, h = img.size
    gap = cut_to - cut_from
    out = Image.new("RGB", (w - gap, h))
    out.paste(img.crop((0, 0, cut_from, h)), (0, 0))
    out.paste(img.crop((cut_to, 0, w, h)), (cut_from, 0))
    # blend: left side's continuation over the seam, fading out
    left_cont = img.crop((cut_from, 0, cut_from + feather, h))
    ramp = Image.linear_gradient("L").rotate(90).resize((feather, h))  # 255 at left -> 0 at right
    ramp = ramp.transpose(Image.FLIP_LEFT_RIGHT) if ramp.getpixel((0, 0)) < ramp.getpixel((feather - 1, 0)) else ramp
    seam = out.crop((cut_from, 0, cut_from + feather, h))
    out.paste(Image.composite(left_cont, seam, ramp), (cut_from, 0))
    return out


def crop_fill(img: Image.Image, cx: float, cy: float, w: float, size: tuple) -> Image.Image:
    """Crop a box of width w around (cx, cy) in the aspect of `size` (kept inside the picture) and scale it."""
    tw, th = size
    h = w * th / tw
    iw, ih = img.size
    if h > ih:
        h = ih
        w = h * tw / th
    if w > iw:
        w = iw
        h = w * th / tw
    x0 = min(max(cx - w / 2, 0), iw - w)
    y0 = min(max(cy - h / 2, 0), ih - h)
    return img.crop((round(x0), round(y0), round(x0 + w), round(y0 + h))).resize(size, Image.LANCZOS)


def scrim(img: Image.Image, y0: float, y1: float, strength: int = 215, top: bool = False) -> Image.Image:
    """An ink gradient behind the title: strongest at the edge, fading toward the picture."""
    w, h = img.size
    g = Image.linear_gradient("L").resize((w, h))  # black at top, white at bottom
    a = g if not top else g.transpose(Image.FLIP_TOP_BOTTOM)
    lo, hi = int(h * y0), int(h * y1)
    a = a.point(lambda v: 0)
    band = Image.linear_gradient("L").resize((w, max(hi - lo, 1)))
    if top:
        band = band.transpose(Image.FLIP_TOP_BOTTOM)
    a.paste(band.point(lambda v: int(v * strength / 255)), (0, lo))
    if not top:
        a.paste(Image.new("L", (w, h - hi), strength), (0, hi))
    else:
        a.paste(Image.new("L", (w, lo), strength), (0, 0))
    return Image.composite(Image.new("RGB", (w, h), INK), img, a)


def title_layer(text: str, width: int, weight: int = 800, tracking: float = 0.06, stroke_ratio: float = 0.07) -> Image.Image:
    """The text as an RGBA layer, `width` wide: a gold gradient, an ink outline and a soft shadow."""
    size = 200
    f = font(size, weight)
    ls = int(size * tracking)

    def run_width(fnt, s):
        return sum(fnt.getlength(c) for c in s) + ls * (len(s) - 1)

    size = max(8, int(size * width / run_width(f, text)))
    f = font(size, weight)
    ls = int(size * tracking)
    total = run_width(f, text)
    stroke = max(2, int(size * stroke_ratio))
    pad = stroke * 3 + size // 6
    asc, desc = f.getmetrics()
    W, H = int(total) + pad * 2, asc + desc + pad * 2
    mask = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(mask)
    x = pad
    for c in text:
        d.text((x, pad), c, font=f, fill=255)
        x += f.getlength(c) + ls
    grad = Image.new("RGB", (W, H))
    gd = ImageDraw.Draw(grad)
    top, bot = pad + asc * 0.25, pad + asc + desc * 0.1
    for y in range(H):
        t = min(max((y - top) / (bot - top), 0), 1)
        # pale gold at the cap line, gold mid, dark gold at the baseline
        c = tuple(int(a + (b - a) * (t / 0.5)) for a, b in zip(GRACE_PALE, GRACE)) if t < 0.5 else \
            tuple(int(a + (b - a) * ((t - 0.5) / 0.5)) for a, b in zip(GRACE, GRACE_DARK))
        gd.line([(0, y), (W, y)], fill=c)
    outline = mask.filter(ImageFilter.MaxFilter(stroke * 2 + 1))
    shadow = outline.filter(ImageFilter.GaussianBlur(stroke * 1.6)).point(lambda v: int(v * 0.85))
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    layer.paste(Image.new("RGBA", (W, H), INK + (255,)), (stroke // 2, stroke), shadow)
    layer.paste(Image.new("RGBA", (W, H), INK + (255,)), (0, 0), outline)
    layer.paste(grad, (0, 0), mask)
    return layer.crop(layer.getbbox())


def put(img: Image.Image, layer: Image.Image, cx: float, cy: float) -> None:
    img.paste(layer, (round(cx - layer.width / 2), round(cy - layer.height / 2)), layer)


def two_lines(w: int, cx: float, cy: float, img: Image.Image, text_w: float, gap: float) -> None:
    a = title_layer("KINGDOM", int(text_w))
    b = title_layer("FIGHTERS", int(text_w * 1.0))
    total = a.height + b.height + gap
    put(img, a, cx, cy - total / 2 + a.height / 2)
    put(img, b, cx, cy + total / 2 - b.height / 2)


def rule(img: Image.Image, cx: float, y: float, w: float, th: int = 3) -> None:
    d = ImageDraw.Draw(img)
    d.line([(cx - w / 2, y), (cx + w / 2, y)], fill=GRACE_DARK, width=th)
    d.regular_polygon((cx, y, th * 3), 4, rotation=0, fill=GRACE)


# ---------------------------------------------------------------- composing
def build_art(work: Path, out: Path) -> None:
    key = grade(Image.open(work / "key_raw.png"))
    # hero at the left, the god at the right of the shot; the narrow one brings them together for tall formats
    tight = narrow(key, 1420, 2200)

    def wide(size, cx=1950, cy=1330, w=2300):
        return crop_fill(key, cx, cy, w, size)

    def tall(size, cx=1480, cy=1080, w=1440):
        return crop_fill(tight, cx, cy, w, size)

    def save(name, img):
        img.convert("RGB").save(out / name, optimize=True)

    # --- wide capsules: the pair above, the title on an ink scrim at the foot
    for name, size, kw, tw, ty in [
        ("capsule_header_920x430.png", (920, 430), dict(cy=1330, w=2300), 0.66, 0.80),
        ("library_header_920x430.png", (920, 430), dict(cy=1330, w=2300), 0.66, 0.80),
        ("capsule_main_1232x706.png", (1232, 706), dict(cy=1300, w=2300), 0.62, 0.82),
    ]:
        img = wide(size, **kw)
        img = scrim(img, 0.50, 1.0, 235)
        put(img, title_layer("KINGDOM FIGHTERS", int(size[0] * tw)), size[0] / 2, size[1] * ty)
        save(name, img)
    # small: the narrow picture, the title big across the foot
    img = crop_fill(tight, 1480, 1230, 2000, (462, 174))
    img = scrim(img, 0.30, 1.0, 245)
    put(img, title_layer("KINGDOM FIGHTERS", int(462 * 0.84), stroke_ratio=0.09), 231, 174 * 0.70)
    save("capsule_small_462x174.png", img)
    # vertical: the pair, the title in two lines at the foot
    for name, size in [("capsule_vertical_748x896.png", (748, 896)), ("library_capsule_600x900.png", (600, 900))]:
        img = tall(size, cy=1080)
        img = scrim(img, 0.60, 1.0, 240)
        two_lines(size[0], size[0] / 2, size[1] * 0.855, img, size[0] * 0.74, size[1] * 0.012)
        save(name, img)
    # page background: dark, low contrast, no title
    bg = crop_fill(key, 1950, 1250, 3000, (1438, 810)).filter(ImageFilter.GaussianBlur(2.5))
    bg = ImageEnhance.Color(bg).enhance(0.6)
    bg = ImageEnhance.Brightness(bg).enhance(0.38)
    bg = Image.blend(bg, Image.new("RGB", bg.size, VOID), 0.35)
    save("page_background_1438x810.png", bg)
    # library hero: the whole width of the frame, no title
    save("library_hero_3840x1240.png", key.crop((0, 700, 3840, 1940)))
    # library logo: the title only, on nothing
    logo = Image.new("RGBA", (1280, 720), (0, 0, 0, 0))
    a, b = title_layer("KINGDOM", 900), title_layer("FIGHTERS", 960)
    gap = 36
    total = a.height + b.height + gap
    put(logo, a, 640, 360 - total / 2 + a.height / 2)
    put(logo, b, 640, 360 + total / 2 - b.height / 2)
    logo.save(out / "library_logo_1280x720.png", optimize=True)
    # soundtrack: a square of the pair, the title above, "Original Soundtrack" below
    cover = crop_fill(tight, 1480, 1080, 2160, (3000, 3000))
    cover = scrim(cover, 0.0, 0.30, 235, top=True)
    cover = scrim(cover, 0.74, 1.0, 235)
    put(cover, title_layer("KINGDOM FIGHTERS", 2100), 1500, 330)
    rule(cover, 1500, 2640, 1500, 6)
    put(cover, title_layer("ORIGINAL SOUNDTRACK", 1500, weight=600, tracking=0.14, stroke_ratio=0.06), 1500, 2780)
    save("soundtrack_cover_3000x3000.png", cover)
    for name, size in [("soundtrack_capsule_600x900.png", (600, 900)), ("soundtrack_capsule_920x430.png", (920, 430))]:
        img = tall(size, cy=1080) if size[1] > size[0] else wide(size, cy=1330, w=2300)
        img = scrim(img, 0.52, 1.0, 235)
        if size[1] > size[0]:
            two_lines(size[0], size[0] / 2, size[1] * 0.80, img, size[0] * 0.70, size[1] * 0.012)
            put(img, title_layer("ORIGINAL SOUNDTRACK", int(size[0] * 0.64), weight=600, tracking=0.12), size[0] / 2, size[1] * 0.925)
        else:
            put(img, title_layer("KINGDOM FIGHTERS", int(size[0] * 0.62)), size[0] / 2, size[1] * 0.74)
            put(img, title_layer("ORIGINAL SOUNDTRACK", int(size[0] * 0.42), weight=600, tracking=0.12), size[0] / 2, size[1] * 0.91)
        save(name, img)

    # screenshots
    for name, _, _, _ in SHOTS:
        shutil.copy(work / "shots" / name, out / name)


# ---------------------------------------------------------------- sheets, readme, check
def contact_sheets(out: Path) -> None:
    def sheet(files, name, h, native=()):
        W, x, y, rowh = 1280, 8, 8, 0
        items = []
        for f in files:
            im = Image.open(out / f).convert("RGB")
            if f not in native:
                s = h / im.height
                im = im.resize((max(1, round(im.width * s)), h), Image.LANCZOS)
            items.append(im)
        pos = []
        for im in items:
            if x + im.width + 8 > W:
                x, y, rowh = 8, y + rowh + 8, 0
            pos.append((x, y))
            x += im.width + 8
            rowh = max(rowh, im.height)
        canvas = Image.new("RGB", (W, y + rowh + 8), (40, 36, 44))
        for im, p in zip(items, pos):
            canvas.paste(im, p)
        canvas.save(out / name)

    caps = ["capsule_small_462x174.png", "capsule_header_920x430.png", "capsule_main_1232x706.png", "capsule_vertical_748x896.png",
            "library_capsule_600x900.png", "page_background_1438x810.png", "soundtrack_capsule_600x900.png", "soundtrack_capsule_920x430.png"]
    sheet(caps, "contact_capsules.png", 250, native=("capsule_small_462x174.png",))
    shots = [s[0] for s in SHOTS]
    sheet(shots, "contact_screenshots.png", 180)


def write_readme(out: Path) -> None:
    rows = ["| File | Size | What it is for |", "|---|---|---|"]
    for n, (w, h, d) in CAPSULES.items():
        rows.append(f"| `{n}` | {w}x{h} | {d} |")
    for n, _, _, d in SHOTS:
        rows.append(f"| `{n}` | 1920x1080 | Screenshot: {d} |")
    rows.append("| `contact_capsules.png`, `contact_screenshots.png` | 1280 wide | Contact sheets for a quick look |")
    text = ("# Kingdom Fighters, Steam store art kit\n\n"
            "Made by `python3 tools/steam/store_art.py` from the game's own art (a Barbarian with a hammer facing Morwen, the Hollow Queen, "
            "in the Barrowfields' arena), the title in Cinzel in the game's gold and ink. The screenshots are shot from the game "
            "(1920x1080).\n\n" + "\n".join(rows) + "\n\n"
            "**The pixel sizes are from memory of Steam's asset list (Steam's docs were not reachable) and must be checked against "
            "the app's \"Graphical Assets\" page in Steamworks before upload.**\n\n"
            "Rerun the size check: `python3 tools/steam/store_art.py --check`.\n")
    (out / "README.md").write_text(text)


def check(out: Path) -> int:
    bad = 0
    want = {n: (w, h) for n, (w, h, _) in CAPSULES.items()}
    want.update({s[0]: SHOT_SIZE for s in SHOTS})
    for n, size in want.items():
        p = out / n
        if not p.exists():
            print(f"MISSING {n}")
            bad += 1
            continue
        im = Image.open(p)
        ok = im.size == size
        note = ""
        if n.startswith("screenshot_"):
            st = ImageStat.Stat(im.convert("L"))
            mean, sd = st.mean[0], st.stddev[0]
            note = f" mean {mean:.0f} sd {sd:.0f}"
            if mean < 12 or sd < 8:
                ok = False
                note += " BLANK"
        if n == "library_logo_1280x720.png":
            a = im.convert("RGBA").getchannel("A")
            lo, hi = a.getextrema()
            note = f" alpha {lo}..{hi}"
            if lo != 0 or hi < 200:
                ok = False
                note += " NOT TRANSPARENT"
        print(f"{'ok  ' if ok else 'BAD '} {n} {im.size[0]}x{im.size[1]}{note}")
        bad += 0 if ok else 1
    for n in ("README.md", "contact_capsules.png", "contact_screenshots.png"):
        if not (out / n).exists():
            print(f"MISSING {n}")
            bad += 1
        elif n.startswith("contact"):
            w = Image.open(out / n).width
            print(f"{'ok  ' if w <= 1280 else 'BAD '} {n} width {w}")
            bad += 0 if w <= 1280 else 1
    print("all good" if not bad else f"{bad} problem(s)")
    return 1 if bad else 0


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=str(OUT))
    ap.add_argument("--work", default=str(WORK))
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--skip-shots", action="store_true", help="reuse the frames already in --work")
    a = ap.parse_args()
    out, work = Path(a.out), Path(a.work)
    if a.check:
        sys.exit(check(out))
    out.mkdir(parents=True, exist_ok=True)
    work.mkdir(parents=True, exist_ok=True)
    if not a.skip_shots:
        shoot_all(work)
    build_art(work, out)
    contact_sheets(out)
    write_readme(out)
    time.sleep(1)
    sys.exit(check(out))


if __name__ == "__main__":
    main()
