#!/usr/bin/env python3
"""Renders the terrain art (tools/lowpoly/terrain.py) to art/terrain/: paving
stones (floor_0..3), wall faces (wall_face_0..1), wall caps (cap_0..1) and the
chest (chest_closed, chest_open). The game tints the grey stone textures with
each theme's colors.

    python3 tools/gen_terrain_art.py
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "lowpoly"))

import mesh  # noqa: E402
import terrain  # noqa: E402

OUT = os.path.join(HERE, "..", "art", "terrain")


def flat(model, w, h, name):
    mesh.render(model, (w, h), (0, h), flat=True, outline=0).save(os.path.join(OUT, name + ".png"))


def main():
    os.makedirs(OUT, exist_ok=True)
    for s in range(4):
        flat(terrain.floor_tile(s * 7 + 1), 64, 64, "floor_%d" % s)
    for s in range(2):
        flat(terrain.wall_face(s * 5 + 3), 64, 22, "wall_face_%d" % s)
        flat(terrain.cap_tile(s * 5 + 2), 64, 64, "cap_%d" % s)
    for name, op in (("chest_closed", False), ("chest_open", True)):
        mesh.render(terrain.chest(op), (64, 64), (32, 44)).save(os.path.join(OUT, name + ".png"))
    print("wrote", OUT)


if __name__ == "__main__":
    main()
