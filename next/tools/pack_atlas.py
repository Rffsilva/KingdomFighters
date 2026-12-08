#!/usr/bin/env python3
"""Packs art/**/*.png into spritesheets per content pack, for the PixiJS client (migration Phase 1).

    python3 next/tools/pack_atlas.py [--art art] [--config data/packs/packs.json] [--out next/build/packs] [--sheet 2048]

Which pack a picture belongs to: data/packs/packs.json, the same file the Godot web build uses (res:// prefixes, the deepest wins,
unlisted pictures and the `core` folders go to the pack "core"). Each pack becomes one or more lossless WebP sheets plus a Pixi
spritesheet JSON; frame names are the path under art/ without the extension ("human/male/body_E"). Transparent margins are trimmed
(Pixi restores them from spriteSourceSize), identical pictures are stored once and every name points at the same frame.
Writes <out>/manifest.json = {"packs": {id: {"sheets": ["packs/<id>-<n>.json"], "names": [...], "prefetch": bool}}, "idle": [ids in order]}.
Deterministic: same pictures and config, same bytes.
"""
import argparse
import hashlib
import json
import multiprocessing
import os
import sys

from PIL import Image

PAD = 2


def load(path):
    im = Image.open(path).convert("RGBA")
    box = im.getbbox()
    if box is None:
        box = (0, 0, 1, 1)
    crop = im.crop(box)
    key = hashlib.sha1(crop.tobytes() + str(crop.size).encode()).hexdigest()
    return path, im.size, box, crop, key


def pack_of(res_path, prefixes):
    best, best_len = "core", -1
    for pack, plist in prefixes:
        for p in plist:
            if res_path.startswith(p) and len(p) > best_len:
                best, best_len = pack, len(p)
    return best


def shelf_pack(items, size):
    """items: [(key, w, h)] -> sheets, each {"w", "h", "used_h", "at": {key: (x, y)}}. Tallest first, shelf by shelf."""
    sheets = []
    for key, w, h in sorted(items, key=lambda i: (-i[2], -i[1], i[0])):
        pw, ph = w + PAD, h + PAD
        for s in sheets:
            for shelf in s["shelves"]:  # [y, height, next x]
                if ph <= shelf[1] and shelf[2] + pw <= s["w"]:
                    s["at"][key] = (shelf[2], shelf[0])
                    shelf[2] += pw
                    break
            else:
                top = s["used_h"]
                if top + ph <= s["h"] and pw <= s["w"]:
                    s["shelves"].append([top, ph, pw])
                    s["at"][key] = (0, top)
                    s["used_h"] = top + ph
                else:
                    continue
            break
        else:
            sw, sh = max(size, pw), max(size, ph)
            sheets.append({"w": sw, "h": sh, "used_h": ph, "shelves": [[0, ph, pw]], "at": {key: (0, 0)}})
    return sheets


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--art", default="art")
    ap.add_argument("--config", default="data/packs/packs.json")
    ap.add_argument("--out", default="next/build/packs")
    ap.add_argument("--sheet", type=int, default=2048)
    a = ap.parse_args()
    cfg = json.load(open(a.config))
    prefixes = [("core", cfg["core"])] + [(k, v["prefixes"]) for k, v in sorted(cfg["packs"].items())]
    files = []
    for root, _, names in os.walk(a.art):
        for n in names:
            if n.endswith(".png"):
                files.append(os.path.join(root, n))
    files.sort()
    with multiprocessing.Pool() as pool:
        loaded = pool.map(load, files, chunksize=64)
    by_pack = {}
    for path, size, box, crop, key in loaded:
        rel = os.path.relpath(path, a.art).replace(os.sep, "/")
        name = rel[:-4]
        pack = pack_of("res://art/" + rel, prefixes)
        by_pack.setdefault(pack, []).append((name, size, box, crop, key))
    os.makedirs(os.path.join(a.out, "packs"), exist_ok=True)
    manifest = {"packs": {}, "idle": cfg.get("idle", [])}
    total = 0
    for pack in sorted(by_pack):
        entries = by_pack[pack]
        uniq = {}
        for name, size, box, crop, key in entries:
            uniq.setdefault(key, crop)
        sheets = shelf_pack([(k, c.size[0], c.size[1]) for k, c in uniq.items()], a.sheet)
        where = {}
        sheet_files = []
        for n, s in enumerate(sheets):
            h = 1
            while h < s["used_h"]:
                h *= 2
            h = min(max(h, 1), s["h"]) if s["h"] <= a.sheet else s["h"]
            img = Image.new("RGBA", (s["w"], h), (0, 0, 0, 0))
            for key, (x, y) in s["at"].items():
                img.paste(uniq[key], (x, y))
                where[key] = (n, x, y)
            fname = f"{pack}-{n}.webp"
            img.save(os.path.join(a.out, "packs", fname), "WEBP", lossless=True, method=4)
            s["file"], s["height"] = fname, h
            sheet_files.append(fname)
        for n, s in enumerate(sheets):
            frames = {}
            for name, size, box, crop, key in sorted(entries, key=lambda e: e[0]):
                if where[key][0] != n:
                    continue
                _, x, y = where[key]
                frames[name] = {
                    "frame": {"x": x, "y": y, "w": crop.size[0], "h": crop.size[1]},
                    "rotated": False,
                    "trimmed": box != (0, 0, size[0], size[1]),
                    "spriteSourceSize": {"x": box[0], "y": box[1], "w": crop.size[0], "h": crop.size[1]},
                    "sourceSize": {"w": size[0], "h": size[1]},
                }
            meta = {"image": s["file"], "format": "RGBA8888", "size": {"w": s["w"], "h": s["height"]}, "scale": "1"}
            json.dump({"frames": frames, "meta": meta}, open(os.path.join(a.out, "packs", f"{pack}-{n}.json"), "w"), separators=(",", ":"))
        manifest["packs"][pack] = {
            "sheets": [f"packs/{pack}-{n}.json" for n in range(len(sheets))],
            "names": sorted(e[0] for e in entries),
            "prefetch": pack in cfg.get("idle", []),
        }
        size = sum(os.path.getsize(os.path.join(a.out, "packs", f)) for f in sheet_files)
        manifest["packs"][pack]["bytes"] = size  # what the loading bar tells the player is coming
        total += size
        print(f"{pack}: {len(entries)} pictures, {len(uniq)} distinct, {len(sheets)} sheets, {size / 1e6:.1f} MB", flush=True)
    json.dump(manifest, open(os.path.join(a.out, "manifest.json"), "w"), indent=1)
    print(f"total {total / 1e6:.1f} MB in {len(manifest['packs'])} packs")


if __name__ == "__main__":
    sys.exit(main())
