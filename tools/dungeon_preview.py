#!/usr/bin/env python3
"""Generate a dungeon and draw its preview PNG.

    python3 tools/dungeon_preview.py crypt 2 17 --party 2 --mlevel 10
    python3 tools/dungeon_preview.py crypt 4 5 --out docs/screenshots/dungeons/crypt_4_seed5.png --save

Runs tools/gen_dungeon.gd with Godot (the GODOT environment variable, ~/godot/godot
or `godot` on the PATH), then draws the map: rooms colored by kind, a white
border on rooms that lock, enemies by rank, hazards, switches, gates, chests,
the start, and a legend.
"""
import argparse
import json
import os
import shutil
import subprocess
import tempfile

from PIL import Image, ImageDraw

TILE = 12
WALL = (28, 26, 34)
VOID = (14, 13, 18)
CORRIDOR = (92, 88, 100)
ROOM = {
    "start": (70, 140, 84), "combat": (96, 108, 140), "ambush": (126, 90, 150),
    "trap": (176, 120, 60), "rest": (70, 150, 150), "mini_boss": (150, 70, 80),
    "chest": (190, 160, 70), "boss": (120, 30, 50),
}
RANK = {
    "grunt": (225, 225, 225), "champion": (240, 220, 70), "elite": (240, 140, 40),
    "fighter": (230, 80, 200), "boss": (240, 40, 40),
}
SIZE = {"grunt": 3, "champion": 4, "elite": 5, "fighter": 5, "boss": 6}


def godot() -> str:
    for c in (os.environ.get("GODOT"), os.path.expanduser("~/godot/godot"), shutil.which("godot")):
        if c and os.path.exists(c):
            return c
    raise SystemExit("Godot not found: set GODOT")


def generate(args) -> dict:
    with tempfile.TemporaryDirectory() as tmp:
        out = os.path.join(tmp, "d.json")
        cmd = [godot(), "--headless", "--path", ".", "--script", "res://tools/gen_dungeon.gd", "--",
               f"theme={args.theme}", f"level={args.level}", f"seed={args.seed}", f"party={args.party}",
               f"mlevel={args.mlevel}", f"json={out}"]
        if args.save:
            cmd.append(f"save=res://data/dungeons/samples/{args.theme}_{args.level}_seed{args.seed}.tres")
        print(subprocess.run(cmd, capture_output=True, text=True, check=True).stdout.strip().splitlines()[-1])
        with open(out) as f:
            return json.load(f)


def tile_box(t):
    return [t[0] * TILE, t[1] * TILE, t[0] * TILE + TILE - 1, t[1] * TILE + TILE - 1]


def draw(m: dict, path: str) -> None:
    w, h = m["size"]
    legend_h = 70
    img = Image.new("RGB", (w * TILE, h * TILE + legend_h), VOID)
    d = ImageDraw.Draw(img)
    floor = m["floor"]
    for y, row in enumerate(floor):
        for x, c in enumerate(row):
            if c == "#":
                d.rectangle(tile_box((x, y)), fill=CORRIDOR)
    for r in m["rooms"]:
        x, y, rw, rh = r["rect"]
        d.rectangle([x * TILE, y * TILE, (x + rw) * TILE - 1, (y + rh) * TILE - 1], fill=ROOM[r["kind"]])
        if r["locked"]:
            d.rectangle([x * TILE, y * TILE, (x + rw) * TILE - 1, (y + rh) * TILE - 1], outline=(255, 255, 255), width=2)
        d.text((x * TILE + 4, y * TILE + 3), str(r["id"]), fill=(0, 0, 0))
    for c in m["corridors"]:
        for key in ("door_a", "door_b"):
            x, y, dw, dh = c[key]
            d.rectangle([x * TILE, y * TILE, (x + dw) * TILE - 1, (y + dh) * TILE - 1], fill=(60, 50, 40))
    for f in m["features"]:
        k = f["kind"]
        if k == "gate":
            x, y, gw, gh = f["rect"]
            d.rectangle([x * TILE, y * TILE, (x + gw) * TILE - 1, (y + gh) * TILE - 1], fill=(150, 90, 40), outline=(255, 200, 120))
        elif k == "spikes":
            d.polygon([(f["tile"][0] * TILE + 1, f["tile"][1] * TILE + TILE - 2),
                       (f["tile"][0] * TILE + TILE // 2, f["tile"][1] * TILE + 1),
                       (f["tile"][0] * TILE + TILE - 2, f["tile"][1] * TILE + TILE - 2)], fill=(220, 60, 50))
        elif k == "lever":
            d.rectangle(tile_box(f["tile"]), fill=(60, 120, 230), outline=(255, 255, 255))
        elif k == "plate":
            d.rectangle(tile_box(f["tile"]), fill=(60, 200, 230), outline=(255, 255, 255))
        elif k == "spring":
            d.ellipse(tile_box(f["tile"]), fill=(80, 220, 200))
        elif k == "chest":
            d.rectangle(tile_box(f["tile"]), fill=(255, 215, 0), outline=(90, 60, 0), width=2)
    for t in m["start_tiles"]:
        d.ellipse(tile_box(t), fill=(80, 255, 110), outline=(0, 60, 0))
    for s in m["spawns"]:
        cx = s["tile"][0] * TILE + TILE // 2
        cy = s["tile"][1] * TILE + TILE // 2
        r = SIZE[s["rank"]]
        if "drop" in s:
            d.ellipse([cx - r - 4, cy - r - 4, cx + r + 4, cy + r + 4], outline=(255, 215, 0), width=2)
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=RANK[s["rank"]], outline=(0, 0, 0))
    # Legend.
    ly = h * TILE + 8
    x = 8
    for name, col in list(ROOM.items()):
        d.rectangle([x, ly, x + 12, ly + 12], fill=col)
        d.text((x + 16, ly), name, fill=(220, 220, 220))
        x += 16 + 8 * len(name) + 14
    x = 8
    ly += 20
    for name, col in RANK.items():
        d.ellipse([x, ly, x + 12, ly + 12], fill=col, outline=(0, 0, 0))
        d.text((x + 16, ly), name, fill=(220, 220, 220))
        x += 16 + 8 * len(name) + 14
    for name, col in (("spikes", (220, 60, 50)), ("lever", (60, 120, 230)), ("plate", (60, 200, 230)),
                      ("gate", (150, 90, 40)), ("chest", (255, 215, 0)), ("start", (80, 255, 110))):
        d.rectangle([x, ly, x + 12, ly + 12], fill=col)
        d.text((x + 16, ly), name, fill=(220, 220, 220))
        x += 16 + 8 * len(name) + 14
    ly += 20
    d.text((8, ly), "%s level %d, seed %d, party %d (level %d); white border = doors lock until cleared; gold ring = drops gold; id = room number"
           % (m["theme"], m["level"], m["seed"], m["party_size"], m["monster_level"]), fill=(220, 220, 220))
    os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
    img.save(path)
    print("wrote", path)


def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("theme")
    p.add_argument("level", type=int)
    p.add_argument("seed", type=int)
    p.add_argument("--party", type=int, default=1)
    p.add_argument("--mlevel", type=int, default=1)
    p.add_argument("--out")
    p.add_argument("--save", action="store_true", help="also save the map as data/dungeons/samples/*.tres")
    a = p.parse_args()
    out = a.out or f"docs/screenshots/dungeons/{a.theme}_{a.level}_seed{a.seed}.png"
    draw(generate(a), out)


if __name__ == "__main__":
    main()
