#!/usr/bin/env python3
"""Makes the web build installable and usable offline (docs/tech.md, "Installable and offline").

Run after the export, the split (tools/split_web_packs.py) and the stamp (the deploy workflow's kf-build meta):
    python3 tools/web/make_pwa.py [--dir build/web] [--build-id <id>]
Writes into the build directory: `sw.js` (tools/web/sw.js with the build id and the core file list),
`manifest.webmanifest` and the icons `icon-192.png`, `icon-512.png` (from `index.icon.png`). The core is
what the service worker keeps: index.html, index.js, index.wasm, index.pck (the split core), the worklets, the
icons and the manifest. Packs are not in it. Without --build-id the id is the first 7 hex digits of the
core pck's sha1 (deterministic), so a build that changed always gets a new cache."""
import argparse
import hashlib
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
CORE = ["index.html", "index.js", "index.wasm", "index.pck", "index.audio.worklet.js",
        "index.audio.position.worklet.js", "index.icon.png", "index.apple-touch-icon.png",
        "icon-192.png", "icon-512.png", "manifest.webmanifest"]


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--dir", default="build/web")
    ap.add_argument("--build-id", default="")
    a = ap.parse_args()
    out = Path(a.dir)
    pck = out / "index.pck"
    if not pck.exists() or not (out / "index.html").exists():
        print("make_pwa: export first (no %s)" % pck, file=sys.stderr)
        return 1
    build = a.build_id
    if not build:
        h = hashlib.sha1()
        with pck.open("rb") as f:
            for chunk in iter(lambda: f.read(1 << 20), b""):
                h.update(chunk)
        build = h.hexdigest()[:7]
    # Icons for the manifest (Pillow; the export's own icon is the source).
    src = out / "index.icon.png"
    if src.exists():
        from PIL import Image
        im = Image.open(src).convert("RGBA")
        for size in (192, 512):
            im.resize((size, size), Image.LANCZOS).save(out / ("icon-%d.png" % size))
    manifest = {
        "name": "Kingdom Fighters", "short_name": "Kingdom Fighters",
        "description": "An online Kingdom you build with your friends.",
        "start_url": "./index.html", "scope": "./", "display": "standalone", "orientation": "landscape",
        "background_color": "#0b0908", "theme_color": "#0b0908",
        "icons": [{"src": "icon-192.png", "sizes": "192x192", "type": "image/png"},
                  {"src": "icon-512.png", "sizes": "512x512", "type": "image/png"}],
    }
    (out / "manifest.webmanifest").write_text(json.dumps(manifest, indent=1))
    files = [f for f in CORE if (out / f).exists()]
    sw = (ROOT / "sw.js").read_text().replace("__BUILD__", build).replace("__FILES__", json.dumps(files))
    (out / "sw.js").write_text(sw)
    mb = sum((out / f).stat().st_size for f in files) / 1048576
    print("make_pwa: build %s, %d core files (%.1f MiB) in sw.js" % (build, len(files), mb))
    return 0


if __name__ == "__main__":
    sys.exit(main())
