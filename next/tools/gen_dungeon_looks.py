#!/usr/bin/env python3
"""Reads art/style/dungeon_looks.tres and writes src/client/dungeon_looks.json: per theme the void color, floor colors and style,
wall colors and ambient light (0xRRGGBB). Run from next/: python3 tools/gen_dungeon_looks.py"""
import json, re, pathlib
root = pathlib.Path(__file__).resolve().parents[2]
text = (root / "art/style/dungeon_looks.tres").read_text()
def col(m):
    r, g, b = (round(float(x) * 255) for x in m[:3]); return (r << 16) | (g << 8) | b
out = {}
for block in re.split(r"\n\[sub_resource", text):
    t = re.search(r'theme_id = &"(\w+)"', block)
    if not t: continue
    d = {}
    for key in ("void_color", "wall_face", "wall_top", "wall_line", "ambient"):
        m = re.search(key + r" = Color\(([\d., ]+)\)", block)
        if m: d[key] = col(m.group(1).split(","))
    m = re.search(r"floor_colors = Array\[Color\]\(\[(.*?)\]\)", block)
    if m: d["floor_colors"] = [col(c.split(",")) for c in re.findall(r"Color\(([\d., ]+)\)", m.group(1))]
    for key in ("floor_style", "wall_style"):
        m = re.search(key + r' = &"(\w*)"', block)
        if m: d[key] = m.group(1)
    out[t.group(1)] = d
(root / "next/src/client/dungeon_looks.json").write_text(json.dumps(out, indent=1))
print(len(out), "themes:", ", ".join(out))
