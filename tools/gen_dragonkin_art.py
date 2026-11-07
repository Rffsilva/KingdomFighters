#!/usr/bin/env python3
"""Recolors the dungeon dragonkin bosses' armor and weapon art into the Cinder Spine's field bosses and Aurelion
(docs/design/dragonkin-lands.md): same silhouettes, a color of their own each, until models of their own are made.

  python3 tools/gen_dragonkin_art.py

Writes art/armor/<boss>_{crown,gauntlets,scales,greaves}/ and art/weapons/<weapon>/ (then run
`godot --headless --path . --import` and commit the .import files). tools/gen_dragonkin_bosses.py writes the data.
"""
import colorsys
import os
import shutil

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# boss -> (armor set it recolors, hue shift in degrees, saturation x, value x)
ARMOR = {
    "skaldrake": ("wyrm", 215, 0.9, 0.85),     # storm blue-violet
    "emberquill": ("skarn", 25, 1.25, 1.15),   # blazing orange
    "ossuun": ("skarn", 85, 0.7, 0.95),        # bone and sickly venom green
    "vael": ("nyssara", 0, 0.45, 1.3),         # glacial white-blue
    "aurelion": ("skarn", 18, 0.85, 1.4),      # radiant gold-white
}
PIECES = {"crown": "crown", "gauntlets": "gauntlets", "scales": "scales", "greaves": "greaves"}
# weapon id -> (art folder it recolors, hue shift, saturation x, value x)
WEAPONS = {
    "skaldrake_spear": ("drake_wyrmspear", 200, 0.9, 0.9),
    "emberquill_axe": ("skarn_axe", 20, 1.3, 1.2),
    "ossuun_staff": ("acolyte_staff", 60, 0.8, 1.1),
    "vael_glaive": ("nyssara_glaive", 0, 0.4, 1.35),
    "aurelion_glaive": ("wyrm_glaive", 235, 1.0, 1.4),
}


def recolor(src, dst, hue, sat, val):
    img = Image.open(src).convert("RGBA")
    a = np.asarray(img).astype(np.float32) / 255.0
    rgb, alpha = a[..., :3], a[..., 3:]
    mx, mn = rgb.max(-1), rgb.min(-1)
    v = mx
    s = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    d = np.maximum(mx - mn, 1e-6)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) / 6.0
    # grey pixels (no saturation) take the new hue lightly so steel plates still read
    h = (h + hue / 360.0) % 1.0
    s = np.clip(s * sat + (0.12 if sat < 0.6 else 0.0) * (1 - s), 0, 1)
    v = np.clip(v * val, 0, 1)
    i = np.floor(h * 6).astype(int) % 6
    f = h * 6 - np.floor(h * 6)
    p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
    out = np.stack([np.choose(i, [v, q, p, p, t, v]), np.choose(i, [t, v, v, q, p, p]), np.choose(i, [p, p, t, v, v, q])], -1)
    res = np.concatenate([out, alpha], -1)
    Image.fromarray((np.clip(res, 0, 1) * 255).astype(np.uint8), "RGBA").save(dst)


def folder(src_dir, dst_dir, hue, sat, val):
    os.makedirs(dst_dir, exist_ok=True)
    for name in sorted(os.listdir(src_dir)):
        if name.endswith(".png"):
            recolor(os.path.join(src_dir, name), os.path.join(dst_dir, name), hue, sat, val)


def main():
    for boss, (base, hue, sat, val) in ARMOR.items():
        for piece in PIECES:
            folder(f"{ROOT}/art/armor/{base}_{piece}", f"{ROOT}/art/armor/{boss}_{piece}", hue, sat, val)
            icon = f"{ROOT}/art/icons/armor/{base}_{piece}.png"
            if os.path.exists(icon):
                recolor(icon, f"{ROOT}/art/icons/armor/{boss}_{piece}.png", hue, sat, val)
    for wid, (base, hue, sat, val) in WEAPONS.items():
        folder(f"{ROOT}/art/weapons/{base}", f"{ROOT}/art/weapons/{wid}", hue, sat, val)
        icon = f"{ROOT}/art/icons/weapons/{base}.png"
        if os.path.exists(icon):
            recolor(icon, f"{ROOT}/art/icons/weapons/{wid}.png", hue, sat, val)
    print("wrote %d armor sets and %d weapons" % (len(ARMOR), len(WEAPONS)))


if __name__ == "__main__":
    main()
