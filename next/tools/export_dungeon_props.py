#!/usr/bin/env python3
"""Writes src/client/dungeon_props.json: each theme's set dressing (DungeonProp list) from tools/gen_dungeon_looks.py LOOKS,
which also writes art/style/dungeon_looks.tres. Run after a change to LOOKS: python3 tools/export_dungeon_props.py"""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "tools"))
import gen_dungeon_looks as g  # noqa: E402


def rgba(c):
    c = c.lstrip("#")
    return int(c[:6], 16), (int(c[6:8], 16) / 255.0 if len(c) == 8 else 1.0)


out = {}
for tid, look in g.LOOKS.items():
    items = []
    for p in look["props"]:
        col, ca = rgba(p["color"]); col2, c2a = rgba(p["color2"]); lit, la = rgba(p["light"])
        items.append(dict(kind=p["kind"], placement=p["placement"], every=p["every"], rooms=p["rooms"], color=col, colorA=round(ca, 4),
                          color2=col2, color2A=round(c2a, 4), light=lit, lightA=round(la, 4), radius=p["radius"]))
    out[tid] = items
with open(os.path.join(HERE, "..", "src", "client", "dungeon_props.json"), "w") as f:
    json.dump(out, f, indent=0)
print("wrote", sum(len(v) for v in out.values()), "props")
