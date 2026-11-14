#!/usr/bin/env python3
"""The look book: the same fixed scenes of the game, shot the same way every time,
so an art change can be judged before and after (the `look-book` skill).

    python3 tools/look_book.py shoot <out dir> [--group areas|animation] [--only a,b] [--jobs 3]
    python3 tools/look_book.py sheet <dir>                 # contact sheet of a shot dir
    python3 tools/look_book.py compare <before> <after> <out dir>
    python3 tools/look_book.py list

`shoot` runs the existing shot scripts (tools/*_shots.gd) once per scene, under
xvfb-run when there is no display (the cloud), straight in a window on a Mac or
Windows. Set GODOT to the Godot binary when it isn't `godot` on the PATH (a Mac:
/Applications/Godot.app/Contents/MacOS/Godot). It writes <out>/<scene>.png, a
sheet per group (<out>/sheet_<group>.png) and <out>/index.md (the commit, the
scenes, what failed). `compare` puts each scene's before and after side by side
(<out>/<scene>.png) and makes the sheets of those.

Scenes are listed in SCENES below: add one when a new area or kind of motion
matters to the look; never change an existing one's settings (old look books
would stop being comparable), add a new name instead.
"""
import os
import shutil
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent

# name: (group, script, args, caption). "{out}" is replaced by the PNG path.
SCENES = {
    # Areas: where the game is played.
    "courtyard_well": ("areas", "courtyard_shots", ["at=0,200", "{out}"], "Courtyard, the well square"),
    "courtyard_yard": ("areas", "courtyard_shots", ["at=700,-250", "{out}"], "Courtyard, the training yard"),
    # The castle courtyard as one place (2026-11-14): the old two above are stale (their points moved with the new layout).
    "castle_overview": ("areas", "courtyard_shots", ["overview", "{out}", "scale=0.5", "level=30"], "Castle, the whole place from above"),
    "castle_keep": ("areas", "courtyard_shots", ["at=0,-440", "{out}", "level=30"], "Castle, the keep's great arch and steps"),
    "castle_market": ("areas", "courtyard_shots", ["at=0,540", "{out}", "level=30"], "Castle, the market street and the gatehouse"),
    "castle_tiltyard": ("areas", "courtyard_shots", ["at=-700,80", "{out}", "level=30"], "Castle, the tiltyard and the middle ward"),
    "gate_hall": ("areas", "dungeon_shots", ["hall", "{out}"], "Gate hall"),
    "crypt_start": ("areas", "dungeon_shots", ["dungeon", "{out}", "theme=crypt"], "Crypt, start room"),
    "crypt_combat": ("areas", "dungeon_shots", ["dungeon", "{out}", "theme=crypt", "room=combat"], "Crypt, a fight room"),
    "graveyard_combat": ("areas", "dungeon_shots", ["dungeon", "{out}", "theme=graveyard", "room=combat"], "Graveyard, a fight room"),
    "warcamp_combat": ("areas", "dungeon_shots", ["dungeon", "{out}", "theme=warcamp", "room=combat"], "Warcamp, a fight room"),
    "troll_caverns_combat": ("areas", "dungeon_shots", ["dungeon", "{out}", "theme=troll_caverns", "room=combat"], "Troll Caverns, a fight room"),
    "ember_forge_combat": ("areas", "dungeon_shots", ["dungeon", "{out}", "theme=ember_forge", "room=combat"], "Ember Forge, a fight room"),
    "dragons_roost_combat": ("areas", "dungeon_shots", ["dungeon", "{out}", "theme=dragons_roost", "room=combat"], "Dragon's Roost, a fight room"),
    "scrapmoor_outpost": ("areas", "world_shots", ["outpost", "{out}"], "Scrapmoor, the outpost"),
    "scrapmoor_camp": ("areas", "world_shots", ["camp0", "{out}"], "Scrapmoor, a goblin camp"),
    "scrapmoor_mast": ("areas", "world_shots", ["mast", "{out}"], "Scrapmoor, the Beacon Mast"),
    "scrapmoor_open": ("areas", "world_shots", ["2400,3000", "{out}"], "Scrapmoor, open ground"),
    "versus": ("areas", "dungeon_shots", ["versus", "{out}"], "Versus arena"),
    # Animation: how fighters move. Strips of frames from the press to the end of a move.
    "anim_hammer": ("animation", "art_shots", ["moves", "preset=barbarian", "moves=hit1,hit2,hit3,heavy,dodge", "facing=1", "frames=8", "out={out}"], "Hammer: Combo, Unique, dodge (SE)"),
    "anim_hammer_side": ("animation", "art_shots", ["moves", "preset=barbarian", "moves=hit1,hit2,hit3,heavy", "facing=2", "frames=8", "out={out}"], "Hammer from the side (E)"),
    "anim_wizard": ("animation", "art_shots", ["moves", "preset=wizard", "moves=hit1,hit2,hit3,heavy,special_x", "facing=1", "frames=8", "out={out}"], "Wizard: Combo, Unique, a Special"),
    "anim_ranger": ("animation", "art_shots", ["moves", "preset=ranger", "moves=hit1,hit2,hit3,heavy,dodge", "facing=1", "frames=8", "out={out}"], "Ranger: Combo, Unique, dodge"),
    "anim_poses": ("animation", "art_shots", ["poses", "out={out}"], "Idle, walk, parry, dodge, block hit, hit, KO per weapon"),
    "anim_holds": ("animation", "art_shots", ["holds", "out={out}"], "How each weapon sits in the hands, 8 facings"),
    "anim_arena_hit": ("animation", "art_shots", ["arena", "preset=barbarian", "opponent=brigand", "press=heavy", "ticks=14", "out={out}"], "A heavy hit landing, in the arena"),
    # Monsters: each race's Grunt, Champion and Elite beside the player (art-bible "Monsters").
    "monsters_goblin": ("monsters", "art_shots", ["lineup", "races=goblin", "facing=2", "out={out}"], "Goblin: Grunt, Champion, Elite (rank marks, motion)"),
    "monsters_skeleton": ("monsters", "art_shots", ["lineup", "races=skeleton", "facing=2", "out={out}"], "Skeleton: Grunt, Champion, Elite (rank marks, motion)"),
    "monsters_orc": ("monsters", "art_shots", ["lineup", "races=orc", "facing=2", "out={out}"], "Orc: Grunt, Champion, Elite (rank marks, motion)"),
    "monsters_troll": ("monsters", "art_shots", ["lineup", "races=troll", "facing=2", "out={out}"], "Troll: Grunt, Champion, Elite (rank marks, motion)"),
    "monsters_demon": ("monsters", "art_shots", ["lineup", "races=demon", "facing=2", "out={out}"], "Demon: Grunt, Champion, Elite (rank marks, motion)"),
    "monsters_dragonkin": ("monsters", "art_shots", ["lineup", "races=dragonkin", "facing=2", "out={out}"], "Dragonkin: Grunt, Champion, Elite (rank marks, motion)"),
}

THUMB_W = 640
LABEL_H = 28
TIMEOUT = 240


def godot_cmd(script, args):
    godot = os.environ.get("GODOT", "godot")
    cmd = [godot, "--path", str(ROOT), "--rendering-driver", "opengl3", "--script", f"res://tools/{script}.gd", "--", *args]
    if not os.environ.get("DISPLAY") and sys.platform.startswith("linux") and shutil.which("xvfb-run"):
        cmd = ["xvfb-run", "-a", "-s", "-screen 0 1280x720x24"] + cmd
    return cmd


def shoot_one(name, out_dir):
    group, script, args, _ = SCENES[name]
    png = out_dir / f"{name}.png"
    if png.exists():
        png.unlink()
    cmd = godot_cmd(script, [a.replace("{out}", str(png)) for a in args])
    t = time.time()
    try:
        r = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, timeout=TIMEOUT)
        log = r.stdout + r.stderr
    except subprocess.TimeoutExpired:
        log = "timed out"
    ok = png.exists()
    (out_dir / "logs").mkdir(exist_ok=True)
    (out_dir / "logs" / f"{name}.log").write_text(" ".join(cmd) + "\n\n" + log)
    print(f"{'ok  ' if ok else 'FAIL'} {name} ({time.time() - t:.0f} s)", flush=True)
    return name, ok


def font(size):
    for p in [ROOT / "art/fonts/NotoSans-Regular.ttf", Path("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf")]:
        if p.exists():
            return ImageFont.truetype(str(p), size)
    return ImageFont.load_default()


def thumb(img, w):
    h = round(img.height * w / img.width)
    return img.convert("RGB").resize((w, h), Image.LANCZOS)


def labelled(img, text):
    out = Image.new("RGB", (img.width, img.height + LABEL_H), (18, 15, 22))
    out.paste(img, (0, LABEL_H))
    ImageDraw.Draw(out).text((8, 4), text, fill=(236, 223, 196), font=font(18))
    return out


def grid(tiles, cols, title):
    if not tiles:
        return None
    w = max(t.width for t in tiles)
    rows = [tiles[i:i + cols] for i in range(0, len(tiles), cols)]
    heights = [max(t.height for t in r) for r in rows]
    sheet = Image.new("RGB", (w * cols + 8 * (cols + 1), sum(heights) + 8 * (len(rows) + 1) + 44), (10, 8, 12))
    ImageDraw.Draw(sheet).text((10, 8), title, fill=(232, 184, 74), font=font(26))
    y = 44 + 8
    for r, h in zip(rows, heights):
        x = 8
        for t in r:
            sheet.paste(t, (x, y))
            x += w + 8
        y += h + 8
    return sheet


def make_sheets(d, title_prefix=""):
    d = Path(d)
    made = []
    for group in ("areas", "animation"):
        tiles = []
        for name, (g, _, _, caption) in SCENES.items():
            p = d / f"{name}.png"
            if g == group and p.exists():
                w = THUMB_W * 2 if group == "animation" else THUMB_W
                tiles.append(labelled(thumb(Image.open(p), w), f"{name}: {caption}"))
        cols = 1 if group == "animation" else 2
        sheet = grid(tiles, cols, f"{title_prefix}{group}")
        if sheet:
            out = d / f"sheet_{group}.png"
            sheet.save(out, optimize=True)
            made.append(out)
    return made


def git_sha():
    try:
        return subprocess.check_output(["git", "rev-parse", "--short", "HEAD"], cwd=ROOT, text=True).strip()
    except Exception:
        return "?"


def cmd_shoot(argv):
    out = Path(argv[0])
    names = list(SCENES)
    jobs = 3
    i = 1
    while i < len(argv):
        if argv[i] == "--group":
            names = [n for n in names if SCENES[n][0] == argv[i + 1]]
            i += 2
        elif argv[i] == "--only":
            names = argv[i + 1].split(",")
            i += 2
        elif argv[i] == "--jobs":
            jobs = int(argv[i + 1])
            i += 2
        else:
            sys.exit(f"unknown option {argv[i]}")
    unknown = [n for n in names if n not in SCENES]
    if unknown:
        sys.exit("unknown scenes: " + ", ".join(unknown))
    out.mkdir(parents=True, exist_ok=True)
    with ThreadPoolExecutor(jobs) as pool:
        results = list(pool.map(lambda n: shoot_one(n, out), names))
    failed = [n for n, ok in results if not ok]
    sheets = make_sheets(out, f"Look book {git_sha()}: ")
    lines = [f"# Look book, commit {git_sha()}, {time.strftime('%Y-%m-%d %H:%M')}", ""]
    for n in names:
        lines.append(f"- `{n}`: {SCENES[n][3]}{'  **FAILED** (see logs/)' if n in failed else ''}")
    lines += ["", "Sheets: " + ", ".join(s.name for s in sheets)]
    (out / "index.md").write_text("\n".join(lines) + "\n")
    print(f"{len(names) - len(failed)} of {len(names)} scenes shot into {out}")
    return 1 if failed else 0


def cmd_compare(before, after, out):
    before, after, out = Path(before), Path(after), Path(out)
    out.mkdir(parents=True, exist_ok=True)
    for name, (group, _, _, caption) in SCENES.items():
        a, b = before / f"{name}.png", after / f"{name}.png"
        if not (a.exists() and b.exists()):
            continue
        w = THUMB_W * 2 if group == "animation" else THUMB_W
        ta, tb = labelled(thumb(Image.open(a), w), "before"), labelled(thumb(Image.open(b), w), "after")
        if group == "animation":  # strips are wide: stack them
            pair = Image.new("RGB", (w, ta.height + tb.height + 8), (10, 8, 12))
            pair.paste(ta, (0, 0))
            pair.paste(tb, (0, ta.height + 8))
        else:
            pair = Image.new("RGB", (w * 2 + 8, max(ta.height, tb.height)), (10, 8, 12))
            pair.paste(ta, (0, 0))
            pair.paste(tb, (w + 8, 0))
        labelled(pair, f"{name}: {caption}").save(out / f"{name}.png", optimize=True)
    for group in ("areas", "animation"):
        tiles = [Image.open(out / f"{n}.png") for n, s in SCENES.items() if s[0] == group and (out / f"{n}.png").exists()]
        sheet = grid(tiles, 1, f"Before and after: {group}")
        if sheet:
            sheet.save(out / f"sheet_{group}.png", optimize=True)
    print(f"compared into {out}")
    return 0


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    cmd, argv = sys.argv[1], sys.argv[2:]
    if cmd == "shoot" and argv:
        return cmd_shoot(argv)
    if cmd == "sheet" and argv:
        print("\n".join(str(p) for p in make_sheets(argv[0])))
        return 0
    if cmd == "compare" and len(argv) == 3:
        return cmd_compare(*argv)
    if cmd == "list":
        for n, (g, s, a, c) in SCENES.items():
            print(f"{g:10} {n:22} {c}")
        return 0
    sys.exit(__doc__)


if __name__ == "__main__":
    sys.exit(main())
