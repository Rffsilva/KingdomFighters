#!/usr/bin/env python3
"""Art audit: automatic consistency checks for the art revamp (the `art-audit` skill).

    python3 tools/art_audit.py sprites [--check]       # every sprite under art/
    python3 tools/art_audit.py scenes <look book dir> [--json out.json]
    python3 tools/art_audit.py diff <before.json> <after.json>

sprites: per sprite folder (art/human/*, art/armor/*, art/weapons/*), checks that
  every drawn facing (S SE E NE N) exists for each part it has, that no PNG is
  fully transparent, that a part's canvases are one size across facings, and
  the art folder's size against the web budget (ART_BUDGET_MB). --check exits 1
  on any problem.

scenes: numbers for each look book shot that track the "paint drawing" problem
  and readability, so a restyle can be compared by numbers as well as by eye:
  - flat: share of 8x8 blocks with almost no detail (flat fills). High = looks
    painted / empty.
  - grid: how strongly the image repeats on a 16 to 64 px period (tile seams).
    High = looks like a tiled floor.
  - sat / val: mean saturation and value; val_spread: the 5 to 95% value range.
  - colors: distinct colors after quantizing to 32 levels a channel.
  The HUD band (top 90 px, bottom 70 px) is left out.
"""
import json
import sys
from collections import defaultdict
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "art"
FACINGS = ["S", "SE", "E", "NE", "N"]
FRONT_ONLY = {"beard", "jewel", "mark"}
ART_BUDGET_MB = 160  # all of art/ (PNG); the web build carries it


def sprite_problems():
    problems = []
    for group in ["human", "armor", "weapons"]:
        for folder in sorted((ART / group).glob("*")):
            if not folder.is_dir():
                continue
            parts = defaultdict(dict)  # (part, suffix) -> facing -> size
            for png in folder.glob("*.png"):
                bits = png.stem.split("_")
                for i, b in enumerate(bits):
                    if b in FACINGS:
                        key = ("_".join(bits[:i]), "_".join(bits[i + 1:]))
                        try:
                            img = Image.open(png)
                            parts[key][b] = img.size
                            if img.mode == "RGBA" and img.getchannel("A").getbbox() is None:
                                problems.append(f"{png.relative_to(ROOT)}: fully transparent")
                        except Exception as e:  # noqa: BLE001
                            problems.append(f"{png.relative_to(ROOT)}: unreadable ({e})")
                        break
            # A facing counts as drawn when any of its layers exists (a layer with nothing
            # in it is not written: the back of a face has only ink and skin).
            drawn = defaultdict(set)
            for (part, _), facings in parts.items():
                drawn[part] |= set(facings)
            for part, facings in drawn.items():
                # Front-only pieces (beards, jewelry, markings) are hidden from behind.
                if part.split("_")[0] in FRONT_ONLY:
                    continue
                missing = [f for f in FACINGS if f not in facings]
                if missing:
                    problems.append(f"{folder.relative_to(ROOT)}/{part}: missing facings {','.join(missing)}")
            for (part, suffix), facings in parts.items():
                name = f"{folder.relative_to(ROOT)}/{part}_*{('_' + suffix) if suffix else ''}"
                if len(set(facings.values())) > 1:
                    problems.append(f"{name}: canvas sizes differ across facings {sorted(set(facings.values()))}")
    size_mb = sum(p.stat().st_size for p in ART.rglob("*.png")) / 1e6
    if size_mb > ART_BUDGET_MB:
        problems.append(f"art/ PNGs are {size_mb:.0f} MB, over the {ART_BUDGET_MB} MB budget")
    return problems, size_mb


def scene_numbers(path):
    img = np.asarray(Image.open(path).convert("RGB"), dtype=np.float32) / 255.0
    h = img.shape[0]
    img = img[90:h - 70] if h > 300 else img
    gray = img.mean(axis=2)
    bh, bw = gray.shape[0] // 8, gray.shape[1] // 8
    blocks = gray[:bh * 8, :bw * 8].reshape(bh, 8, bw, 8).std(axis=(1, 3))
    flat = float((blocks < 0.012).mean())
    # Tile repetition: autocorrelation of the edge map along x and y at 16..64 px.
    edges = np.abs(np.diff(gray, axis=1))[:-1, :] + np.abs(np.diff(gray, axis=0))[:, :-1]
    e = edges - edges.mean()
    denom = float((e * e).mean()) or 1.0
    best = 0.0
    for p in range(16, 65):
        cx = float((e[:, p:] * e[:, :-p]).mean()) / denom
        cy = float((e[p:, :] * e[:-p, :]).mean()) / denom
        best = max(best, cx, cy)
    mx, mn = img.max(axis=2), img.min(axis=2)
    sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    q = (img * 31).astype(np.int32)
    colors = len(np.unique(q[..., 0] * 1024 + q[..., 1] * 32 + q[..., 2]))
    lo, hi = np.percentile(mx, [5, 95])
    return {"flat": round(flat, 3), "grid": round(best, 3), "sat": round(float(sat.mean()), 3),
            "val": round(float(mx.mean()), 3), "val_spread": round(float(hi - lo), 3), "colors": colors}


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    cmd = sys.argv[1]
    if cmd == "sprites":
        problems, size_mb = sprite_problems()
        for p in problems:
            print(p)
        print(f"{len(problems)} problems; art/ PNGs {size_mb:.0f} MB (budget {ART_BUDGET_MB} MB)")
        return 1 if problems and "--check" in sys.argv else 0
    if cmd == "scenes" and len(sys.argv) >= 3:
        d = Path(sys.argv[2])
        rows = {p.stem: scene_numbers(p) for p in sorted(d.glob("*.png")) if not p.stem.startswith(("sheet", "anim"))}
        print(f"{'scene':24} {'flat':>6} {'grid':>6} {'sat':>6} {'val':>6} {'spread':>7} {'colors':>7}")
        for k, r in rows.items():
            print(f"{k:24} {r['flat']:6.3f} {r['grid']:6.3f} {r['sat']:6.3f} {r['val']:6.3f} {r['val_spread']:7.3f} {r['colors']:7d}")
        if "--json" in sys.argv:
            Path(sys.argv[sys.argv.index("--json") + 1]).write_text(json.dumps(rows, indent=1))
        return 0
    if cmd == "diff" and len(sys.argv) == 4:
        a, b = json.loads(Path(sys.argv[2]).read_text()), json.loads(Path(sys.argv[3]).read_text())
        for k in sorted(set(a) & set(b)):
            print(k + ": " + ", ".join(f"{m} {a[k][m]} -> {b[k][m]}" for m in a[k]))
        return 0
    sys.exit(__doc__)


if __name__ == "__main__":
    sys.exit(main())
