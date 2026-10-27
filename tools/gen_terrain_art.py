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
import props  # noqa: E402
import terrain  # noqa: E402

OUT = os.path.join(HERE, "..", "art", "terrain")


def flat(model, w, h, name):
    mesh.render(model, (w, h), (0, h), flat=True, outline=0).save(os.path.join(OUT, name + ".png"))


# name -> (model, canvas size, anchor): flat ones look straight on, the rest are
# standing models whose anchor is the footprint center.
FLAT_PROPS = {
    "prop_wood_face": (lambda: props.wood_face(), (64, 32)),
    "prop_wood_top": (lambda: props.wood_top(), (64, 64)),
    "prop_cloth": (lambda: props.cloth(), (32, 64)),
    "prop_portcullis": (lambda: props.portcullis(), (64, 40)),
    "prop_carving_0": (lambda: props.carving(0), (16, 14)),
    "prop_carving_1": (lambda: props.carving(1), (16, 14)),
    "prop_carving_2": (lambda: props.carving(2), (16, 14)),
}
MODEL_PROPS = {
    "prop_spike": (lambda: props.spike(), (16, 30), (8, 28)),
    "prop_torch": (lambda: props.torch(), (16, 30), (8, 12)),
    "prop_chain": (lambda: props.chain(), (12, 22), (6, 5)),
    "prop_headstone": (lambda: props.headstone(), (26, 28), (13, 22)),
    "prop_coffin": (lambda: props.coffin(), (72, 34), (36, 22)),
    "prop_bone_pile": (lambda: props.bone_pile(), (32, 24), (16, 16)),
    "prop_rubble": (lambda: props.rubble(), (36, 22), (18, 14)),
    "prop_mushrooms": (lambda: props.mushrooms(), (28, 28), (14, 22)),
    "prop_candle": (lambda: props.candle(), (12, 20), (6, 16)),
}


def props_out():
    for name, (build, size) in FLAT_PROPS.items():
        flat(build(), size[0], size[1], name)
    for name, (build, size, anchor) in MODEL_PROPS.items():
        mesh.render(build(), size, anchor).save(os.path.join(OUT, name + ".png"))


def main():
    os.makedirs(OUT, exist_ok=True)
    for s in range(4):
        flat(terrain.floor_tile(s * 7 + 1), 64, 64, "floor_%d" % s)
    for s in range(2):
        flat(terrain.wall_face(s * 5 + 3), 64, 22, "wall_face_%d" % s)
        flat(terrain.cap_tile(s * 5 + 2), 64, 64, "cap_%d" % s)
    for name, op in (("chest_closed", False), ("chest_open", True)):
        mesh.render(terrain.chest(op), (64, 64), (32, 44)).save(os.path.join(OUT, name + ".png"))
    props_out()
    print("wrote", OUT)


if __name__ == "__main__":
    main()
