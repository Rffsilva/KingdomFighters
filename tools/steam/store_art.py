#!/usr/bin/env python3
"""The Steam store art kit: capsules, library art, screenshots and the soundtrack cover, made from the game's own art.

  python3 tools/steam/store_art.py [--out DIR] [--work DIR] [--skip-shots] [--only shots|art]
  python3 tools/steam/store_art.py --check [--out DIR]     # every file at its exact size, logo transparent, shots not blank

Steps: (1) shoot (Godot under xvfb): the 10 screenshots at 1920x1080, and two figures on a transparent back, big
(`art_shots.gd moves ... clear=1` four fighters in tier 3 gear (Barbarian, Wizard, Ranger, Crusader), `art_shots.gd bosses ... clear=1` Morwen,
the Hollow Queen); (2) compose every capsule as a poster from those cut-outs (a blurred night scene far behind, Morwen in her cold light, a mist, the party in front) (each format its own layout: ink back,
a gold glow, the god looming behind, the hero in front, a ground shadow), the title in Cinzel (the title font of
art/style/kingdom.tres) in the ArtStyle's gold and ink. Needs Godot 4.7.1 (`godot` on PATH or $GODOT) and `godot --headless --path . --import` run once.
No external art, no AI images, no other fonts. Sizes are from memory of Steam's asset list: check them against the app's
"Graphical Assets" page in Steamworks before uploading.
"""
import argparse
import os
import random
import shutil
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont, ImageOps, ImageStat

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
    ("screenshot_01_dungeon_boss.png", "art_shots", ["bossmove", "out={o}", "race=goblin", "unit=goblin_warlord", "level=20", "size=1920x1080", "zoom=1.5", "tier=4", "gap=-60", "move=res://data/bosses/warlord/warlord_cleaver.tres", "playerpress=light", "playerat=4", "ticks=16"], "A live boss fight: the Goblin Warlord (a Crypt boss) swinging its cleaver as the Barbarian's hammer lands, on the arena floor"),
    ("screenshot_02_gods_arena.png", "world_shots", ["god2", "{o}", "size=1920x1080", "region=1", "level=30", "spot=0,-120", "ticks=60"], "Morwen's arena in the Barrowfields, her second phase, HUD on"),
    ("screenshot_03_courtyard.png", "courtyard_shots", ["at=600,300", "{o}", "size=1920x1080"], "The Kingdom's courtyard with the HUD"),
    ("screenshot_04_open_world_night.png", "world_shots", ["outpost", "{o}", "size=1920x1080", "region=2", "hour=0.97", "level=12"], "The Ember Marches' outpost at night"),
    ("screenshot_05_survivor_horde.png", "survivor_shots", ["archetype=barbarian", "level=10", "out={d}"], "Survivor mode, the run's fight (survivor_shots fight.png)"),
    ("screenshot_06_siege_battle.png", "battle_shots", ["mid", "{o}", "ticks=500"], "A siege mid battle, the camera on the gate and the army"),
    ("screenshot_07_weapon_master.png", "weapon_master_shots", ["out={o}", "weapon=war_hammer", "points=400", "back={w}/shots/screenshot_03_courtyard.png"], "The Weapon Master's window over the dimmed courtyard"),
    ("screenshot_08_armory.png", "dungeon_shots", ["armory_menu", "{o}"], "The Armory's menu in the courtyard"),
    ("screenshot_09_field_boss.png", "world_shots", ["near5", "{o}", "size=1920x1080", "region=0", "level=20", "ticks=300"], "A field boss's yard in the Scrapmoor, the boss near"),
    ("screenshot_10_versus.png", "dungeon_shots", ["versus", "{o}"], "A Versus match"),
]

DESCRIBE = {n: d for n, (_, _, d) in CAPSULES.items()}


# ---------------------------------------------------------------- shooting
def godot_bin() -> str:
    return os.environ.get("GODOT") or shutil.which("godot") or "/root/godot/godot"


def shoot_one(tool: str, args: list, size: tuple, work: Path, out: Path | None) -> None:
    w, h = size
    env = dict(os.environ, KF_W=str(w), KF_H=str(h))
    a = [x.replace("{o}", str(out) if out else "").replace("{d}", str(work / "surv")).replace("{w}", str(work)) for x in args]
    cmd = ["xvfb-run", "-a", "-s", f"-screen 0 {w}x{h}x24", godot_bin(), "--path", str(REPO), "--rendering-driver", "opengl3",
           "--resolution", f"{w}x{h}", "--script", f"res://tools/{tool}.gd", "--"] + a
    r = subprocess.run(cmd, env=env, capture_output=True, text=True, timeout=600)
    log = (r.stdout + r.stderr)
    (work / "logs").mkdir(parents=True, exist_ok=True)
    (work / "logs" / f"{out.stem if out else tool}.log").write_text(log)
    if "Parse Error" in log:
        sys.exit(f"{tool} did not parse, see {work}/logs")
    if "SCRIPT ERROR" in log:
        sys.exit(f"shot {tool} {a} broke, see {work}/logs")


def shoot_all(work: Path) -> None:
    (work / "shots").mkdir(parents=True, exist_ok=True)
    (work / "figs").mkdir(parents=True, exist_ok=True)
    first = [x for x in SHOTS if not x[0].startswith("screenshot_07")]
    with ThreadPoolExecutor(max_workers=3) as ex:
        jobs = [ex.submit(shoot_one, tool, args, SHOT_SIZE, work, work / "shots" / name) for name, tool, args, _ in first]
        # the figures of the poster: four fighters seen from the front, Morwen whole, and a night scene for the back
        for preset, move, ticks in HEROES:
            jobs.append(ex.submit(shoot_one, "art_shots", ["moves", f"preset={preset}", "tier=3", "clear=1", "zoom=12", "cellw=260",
                                                          f"moves={move}", f"ticks={ticks}", "facing=1", "out={o}"], (1280, 720), work, work / "figs" / f"{preset}.png"))
        jobs.append(ex.submit(shoot_one, "art_shots", ["bosses", "ids=skeleton_morwen", "clear=1", "zoom=14", "cell=380,480", "facing=3", "out={o}"],
                              (1280, 720), work, work / "figs" / "god.png"))
        jobs.append(ex.submit(shoot_one, "world_shots", ["outpost", "{o}", "size=1920x1080", "region=1", "hour=0.97", "level=12", "nohud=1"],
                              SHOT_SIZE, work, work / "figs" / "scene.png"))
        for j in jobs:
            j.result()
    surv = work / "surv" / "fight.png"
    shutil.copy(surv, work / "shots" / "screenshot_05_survivor_horde.png")
    name, tool, args, _ = next(x for x in SHOTS if x[0].startswith("screenshot_07"))
    shoot_one(tool, args, SHOT_SIZE, work, work / "shots" / name)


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
def cutout(path: Path) -> Image.Image:
    im = Image.open(path).convert("RGBA")
    return im.crop(im.getchannel("A").point(lambda v: 255 if v > 12 else 0).getbbox())


def tone(fig: Image.Image, color: float, light: float) -> Image.Image:
    rgb = fig.convert("RGB")
    rgb = ImageEnhance.Brightness(ImageEnhance.Color(rgb).enhance(color)).enhance(light)
    out = rgb.convert("RGBA")
    out.putalpha(fig.getchannel("A"))
    return out


def rim(fig: Image.Image, color, strength: float, px: int) -> Image.Image:
    """A thin light along the upper left edge of the cut-out (the game's light comes from the upper left)."""
    a = fig.getchannel("A")
    edge = ImageChops.subtract(a, ImageChops.offset(a, px, px)).filter(ImageFilter.GaussianBlur(px * 0.5))
    edge = ImageChops.multiply(edge, a).point(lambda v: min(255, int(v * strength * 2)))
    lit = Image.new("RGBA", fig.size, color + (255,))
    lit.putalpha(edge)
    return Image.alpha_composite(fig, lit)


def glow(size, cx, cy, radius, color, alpha) -> Image.Image:
    w, h = size
    g = Image.radial_gradient("L").resize((int(radius * 2), int(radius * 2)), Image.BICUBIC)
    g = ImageOps_invert(g).point(lambda v: int(v * v / 255 * alpha))
    layer = Image.new("RGBA", size, (0, 0, 0, 0))
    solid = Image.new("RGBA", g.size, color + (255,))
    solid.putalpha(g)
    layer.paste(solid, (round(cx - radius), round(cy - radius)), solid)
    return layer


def ImageOps_invert(im: Image.Image) -> Image.Image:
    return im.point(lambda v: 255 - v)


def shadow(size, cx, cy, rw, rh, alpha=190) -> Image.Image:
    layer = Image.new("RGBA", size, (0, 0, 0, 0))
    m = Image.new("L", size, 0)
    ImageDraw.Draw(m).ellipse([cx - rw, cy - rh, cx + rw, cy + rh], fill=alpha)
    m = m.filter(ImageFilter.GaussianBlur(max(rh * 0.5, 2)))
    layer.paste(Image.new("RGBA", size, INK + (255,)), (0, 0), m)
    return layer


def place(canvas: Image.Image, fig: Image.Image, cx: float, bottom: float, height: float) -> None:
    s = height / fig.height
    f = fig.resize((max(1, round(fig.width * s)), round(height)), Image.LANCZOS)
    canvas.alpha_composite(f, (round(cx - f.width / 2), round(bottom - f.height)))


# the poster's fighters: preset, the move they are caught in, the tick of it
HEROES = [("barbarian", "heavy", 14), ("wizard", "light", 8), ("ranger", "light", 8), ("crusader", "heavy", 14)]
# the party in units of the god's height: figure, x from the group's center, feet above the ground line, height, mirrored.
# Back row first: the list is the draw order.
PARTY = [("crusader", -0.36, 0.00, 0.40, True), ("ranger", 0.36, 0.00, 0.40, False),
         ("wizard", 0.17, -0.06, 0.40, False), ("barbarian", -0.13, -0.07, 0.56, False)]
COLD = (0x8F, 0xD8, 0xFF)
NIGHT = (0x0B, 0x0E, 0x1C)


def load_figs(work: Path) -> dict:
    figs = {name: cutout(work / "figs" / f"{name}.png") for name in ["god"] + [h[0] for h in HEROES]}
    figs["scene"] = Image.open(work / "figs" / "scene.png").convert("RGB")
    return figs


def embers(size, cx, base, G, seed=7) -> Image.Image:
    r = random.Random(seed)
    layer = Image.new("RGBA", size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for _ in range(70):
        x, y = cx + r.gauss(0, G * 0.45), base + r.uniform(-G * 0.75, G * 0.05)
        rad = max(1, G * r.uniform(0.002, 0.007))
        c = GRACE_PALE if r.random() < 0.6 else COLD
        d.ellipse([x - rad, y - rad, x + rad, y + rad], fill=c + (r.randint(90, 230),))
    return Image.alpha_composite(layer.filter(ImageFilter.GaussianBlur(max(1, G * 0.006))), layer)


def poster(size, figs, cx, base, G, brightness=1.0, party=True) -> Image.Image:
    """The key art: a night scene far behind, Morwen looming in her own cold light, a mist, then the party of four in
    full color in front of her, sparks over all. `cx`, `base`: the group's center and the party's ground line in
    pixels; `G`: the god's height in pixels (she may run off the top)."""
    scene = ImageOps.fit(figs["scene"], size, Image.LANCZOS).filter(ImageFilter.GaussianBlur(max(2, size[1] / 60)))
    scene = ImageEnhance.Brightness(ImageEnhance.Color(scene).enhance(0.75)).enhance(0.55)
    bg = Image.blend(scene, Image.new("RGB", size, NIGHT), 0.35).convert("RGBA")
    bg.alpha_composite(glow(size, cx, base - G * 0.62, G * 0.85, (0x3A, 0x6C, 0xC8), 0.85))
    bg.alpha_composite(glow(size, cx, base - G * 0.62, G * 0.45, COLD, 0.6))
    place(bg, rim(tone(figs["god"], 0.9, 0.80), COLD, 1.0, max(2, round(G / 240))), cx, base + G * 0.03, G)
    mist = Image.new("L", size, 0)
    top = 0.34 if party else 0.10  # with no party in front, only her foot is in the mist
    ImageDraw.Draw(mist).ellipse([cx - G * 0.75, base - G * top, cx + G * 0.75, base + G * 0.30], fill=215)
    bg.paste(Image.new("RGBA", size, NIGHT + (255,)), (0, 0), mist.filter(ImageFilter.GaussianBlur(G * 0.07)))
    bg.alpha_composite(glow(size, cx, base - G * 0.10, G * 0.50, GRACE, 0.30))
    if party:
        for name, dx, dy, h, flip in PARTY:
            f = ImageOps.mirror(figs[name]) if flip else figs[name]
            place(bg, rim(tone(f, 1.08, 1.06), COLD, 0.55, max(2, round(G * h / 260))), cx + dx * G, base - dy * G, G * h)
    bg.alpha_composite(embers(size, cx, base, G))
    foot = Image.linear_gradient("L").resize(size).point(lambda v: max(0, int((v - 175) * 3.0)))
    bg.paste(Image.new("RGBA", size, VOID + (255,)), (0, 0), foot)
    out = bg.convert("RGB")
    return ImageEnhance.Brightness(out).enhance(brightness) if brightness != 1.0 else out


def side_fade(img: Image.Image, upto: float, strength: float = 0.92) -> Image.Image:
    """Darken the left of `img` up to `upto` of its width, for the title."""
    w, h = int(img.width * upto), img.height
    fade = Image.linear_gradient("L").rotate(90, expand=True).resize((w, h))  # black at the left
    fade = ImageOps.mirror(fade).point(lambda v: int(v * strength))
    img.paste(Image.new("RGB", (w, h), VOID), (0, 0), fade)
    return img


def title_block(img: Image.Image, x: float, y: float, width: float, sub: str | None = None, align="center") -> None:
    """KINGDOM over FIGHTERS, (and `sub` under them), the block's center at (x, y)."""
    a, b = title_layer("KINGDOM", int(width)), title_layer("FIGHTERS", int(width))
    gap = a.height * 0.18
    parts = [a, b]
    if sub:
        parts.append(title_layer(sub.upper(), int(width * 0.86), weight=600, tracking=0.14, stroke_ratio=0.06))
    total = sum(p.height for p in parts) + gap * len(parts) - gap + (gap * 0.8 if sub else 0)
    yy = y - total / 2
    for i, p in enumerate(parts):
        put(img, p, x, yy + p.height / 2)
        yy += p.height + gap + (gap * 0.8 if sub and i == 1 else 0)


def build_art(work: Path, out: Path) -> None:
    figs = load_figs(work)

    def save(name, img):
        img.convert("RGB").save(out / name, optimize=True)

    def wide(size, sub=None):
        W, H = size
        img = side_fade(poster(size, figs, W * 0.71, H * 0.90, H * 1.02), 0.46)
        title_block(img, W * 0.215, H * 0.5, W * (0.34 if sub else 0.36), sub)
        return img

    def tall(size, sub=None):
        W, H = size
        img = poster(size, figs, W * 0.5, H * 0.70, min(H * 0.80, W * 1.08))
        title_block(img, W / 2, H * (0.865 if sub is None else 0.86), W * 0.60, sub)
        return img

    # wide capsules: the title block at the left, the group at the right
    for name, size in [("capsule_header_920x430.png", (920, 430)), ("library_header_920x430.png", (920, 430)), ("capsule_main_1232x706.png", (1232, 706))]:
        save(name, wide(size))
    save("soundtrack_capsule_920x430.png", wide((920, 430), "Original Soundtrack"))
    # small: the title in two lines over the left half, the group at the right
    W, H = 462, 174
    img = side_fade(poster((W, H), figs, W * 0.77, H * 0.97, H * 1.25), 0.55)
    title_block(img, W * 0.27, H * 0.5, W * 0.44)
    save("capsule_small_462x174.png", img)
    # tall: the god filling the top, the party at her foot, the title below
    save("capsule_vertical_748x896.png", tall((748, 896)))
    save("library_capsule_600x900.png", tall((600, 900)))
    save("soundtrack_capsule_600x900.png", tall((600, 900), "Original Soundtrack"))
    # hero banner: the group right of center, the left third dark, no title
    W, H = 3840, 1240
    save("library_hero_3840x1240.png", side_fade(poster((W, H), figs, W * 0.64, H * 0.90, H * 1.02), 0.40))
    # page background: the banner's layout, dark and soft
    W, H = 1438, 810
    save("page_background_1438x810.png", poster((W, H), figs, W * 0.66, H * 0.90, H * 1.02, brightness=0.30).filter(ImageFilter.GaussianBlur(2)))
    # logo: the title only, on nothing
    logo = Image.new("RGBA", (1280, 720), (0, 0, 0, 0))
    a, b = title_layer("KINGDOM", 900), title_layer("FIGHTERS", 960)
    gap = 36
    total = a.height + b.height + gap
    put(logo, a, 640, 360 - total / 2 + a.height / 2)
    put(logo, b, 640, 360 + total / 2 - b.height / 2)
    logo.save(out / "library_logo_1280x720.png", optimize=True)
    # soundtrack cover, natively 3000x3000: the title above, Morwen alone in her light, "Original Soundtrack" below
    cover = poster((3000, 3000), figs, 1500, 2640, 2150, party=False)
    put(cover, title_layer("KINGDOM FIGHTERS", 2300), 1500, 330)
    rule(cover, 1500, 2740, 1500, 6)
    put(cover, title_layer("ORIGINAL SOUNDTRACK", 1500, weight=600, tracking=0.14, stroke_ratio=0.06), 1500, 2860)
    save("soundtrack_cover_3000x3000.png", cover)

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
            "library_capsule_600x900.png", "page_background_1438x810.png", "soundtrack_capsule_600x900.png", "soundtrack_capsule_920x430.png",
            "soundtrack_cover_3000x3000.png", "library_hero_3840x1240.png"]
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
            "Made by `python3 tools/steam/store_art.py` from the game's own art: a poster composed from two figure renders (a "
            "Barbarian, Wizard, Ranger and Crusader in front of Morwen, the Hollow Queen), each format with its own layout, the title in Cinzel "
            "in the game's gold and ink. The screenshots are shot from the game (1920x1080).\n\n" + "\n".join(rows) + "\n\n"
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
