#!/usr/bin/env python3
"""Renders the terrain art (tools/lowpoly/terrain.py) to art/terrain/: paving
stones (floor_0..7), wall faces (wall_face_0..1), wall caps (cap_0..1) and the
chest (chest_closed, chest_open). The game tints the grey stone textures with
each theme's colors.

    python3 tools/gen_terrain_art.py
    python3 tools/gen_terrain_art.py shrines   # only the gods' shrines (lowpoly/god_shrines.py)
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "lowpoly"))

import numpy as np  # noqa: E402

import mesh  # noqa: E402
import props  # noqa: E402
import god_shrines  # noqa: E402
import terrain  # noqa: E402

OUT = os.path.join(HERE, "..", "art", "terrain")


def flat(model, w, h, name):
    mesh.render(model, (w, h), (0, h), flat=True, outline=0).save(os.path.join(OUT, name + ".png"))


# Ground depth (2026-11-10): the floor and ground tiles were looked at straight
# down while everything standing on them is seen at 3/4. Each tile's relief now
# leans up the screen by TILT pixels per pixel of height, as the game's camera
# would show it: a raised stone shows a front face along its near edge and hides
# its far one. The lean fades out within TILT_EDGE of the tile's border, so any
# two tiles still meet without a seam.
TILT = 1.0
TILT_EDGE = 2.5


def tilted(model, size=64.0):
    def lean(p):
        q = p.copy()
        rim = np.minimum(np.minimum(p[:, 0], size - p[:, 0]), np.minimum(p[:, 2], size - p[:, 2]))
        q[:, 2] += p[:, 1] * TILT * np.clip(rim / TILT_EDGE, 0.0, 1.0)
        return q
    return model.apply(lean)


def ground(model, name):
    flat(tilted(model), 64, 64, name)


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
    "prop_slate": (lambda: props.slate(), (96, 24)),
    "prop_grille": (lambda: props.grille(), (48, 38)),
    "earth_0": (lambda: props.earth_tile(3), (64, 64)),
    "earth_1": (lambda: props.earth_tile(8), (64, 64)),
}
# Flat (straight on) standing models: name -> (model, canvas size, anchor).
FRONT_PROPS = {
    "prop_gate_arch": (lambda: props.gate_arch(), (168, 110), (84, 108)),
    "prop_exit_pillar": (lambda: props.exit_pillar(), (36, 180), (18, 178)),
    "prop_exit_lintel": (lambda: props.exit_lintel(), (100, 48), (50, 46)),
    "prop_vault_door": (lambda: props.vault_door(), (52, 52), (26, 26)),
    "prop_round_shield": (lambda: props.round_shield(), (30, 30), (15, 15)),
    "prop_crossed_swords": (lambda: props.crossed_swords(), (32, 18), (16, 16)),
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
    "prop_bones": (lambda: props.bone_pile(skull=False), (32, 24), (16, 16)),
    "prop_scuff_0": (lambda: props.scuff(0), (20, 16), (10, 11)),
    "prop_scuff_1": (lambda: props.scuff(1), (24, 16), (12, 11)),
    "prop_puddle": (lambda: props.puddle(), (26, 22), (13, 12)),
    "prop_blood": (lambda: props.blood(), (34, 24), (17, 13)),
    "prop_crack": (lambda: props.crack(), (40, 18), (20, 7)),
    "prop_moss": (lambda: props.moss(), (36, 24), (18, 12)),
    "prop_weeds": (lambda: props.weeds(), (24, 22), (12, 16)),
    "prop_flowers": (lambda: props.flowers(), (26, 24), (13, 18)),
    "prop_mist": (lambda: props.mist(), (68, 58), (34, 31)),
    "prop_lantern": (lambda: props.lantern(), (18, 30), (9, 20)),
    "prop_vines_0": (lambda: props.vines(0), (52, 30), (0, 3)),
    "prop_vines_1": (lambda: props.vines(1), (52, 30), (0, 3)),
    "prop_cobweb": (lambda: props.cobweb(), (24, 24), (1, 2)),
    "prop_wall_crack": (lambda: props.wall_crack(), (10, 28), (5, 3)),
    "prop_well_ring": (lambda: props.well_ring(), (114, 88), (57, 58)),
    "prop_weapon_rack": (lambda: props.weapon_rack(), (64, 76), (32, 70)),
    "prop_armor_stand": (lambda: props.armor_stand(), (38, 76), (19, 70)),
    "prop_boulder_0": (lambda: props.boulder(3), (44, 34), (22, 24)),
    "prop_boulder_1": (lambda: props.boulder(8, 11.0), (36, 28), (18, 20)),
    "prop_stake_post": (lambda: props.stake_post(), (16, 66), (8, 62)),
    "prop_junk_heap": (lambda: props.junk_heap(), (64, 56), (32, 38)),
    "prop_cave_mouth": (lambda: props.cave_mouth(), (150, 100), (75, 70)),
    # The orcs' siege and drum (Gor'Thak's catapults, Urzha's war drums): four poses of the arm, a drum up and broken.
    "prop_catapult_0": (lambda: props.orc_catapult(0.0), (120, 150), (60, 112)),
    "prop_catapult_1": (lambda: props.orc_catapult(0.34), (120, 150), (60, 112)),
    "prop_catapult_2": (lambda: props.orc_catapult(0.67), (120, 150), (60, 112)),
    "prop_catapult_3": (lambda: props.orc_catapult(1.0), (120, 150), (60, 112)),
    "prop_war_drum": (lambda: props.war_drum(), (78, 72), (39, 54)),
    "prop_war_drum_broken": (lambda: props.war_drum(True), (90, 80), (45, 54)),
}


def props_out():
    for name, (build, size) in FLAT_PROPS.items():
        flat(build(), size[0], size[1], name)
    for name, (build, size, anchor) in MODEL_PROPS.items():
        mesh.render(build(), size, anchor).save(os.path.join(OUT, name + ".png"))
    for name, (build, size, anchor) in FRONT_PROPS.items():
        mesh.render(build(), size, anchor, flat=True).save(os.path.join(OUT, name + ".png"))


def shrines_out():
    """The gods' shrines (lowpoly/god_shrines.py): `python3 tools/gen_terrain_art.py shrines` renders only them."""
    for name, (build, size, anchor) in god_shrines.SHRINES.items():
        mesh.render(build(), size, anchor).save(os.path.join(OUT, name + ".png"))


def main():
    if sys.argv[1:] == ["shrines"]:
        shrines_out()
        print("wrote", OUT)
        return
    if sys.argv[1:] == ["ground"]:
        ground_out()
        print("wrote", OUT)
        return
    os.makedirs(OUT, exist_ok=True)
    for s in range(8):
        ground(terrain.floor_tile(s * 7 + 1), "floor_%d" % s)
    for style, build in (("plank", terrain.floor_plank), ("cobble", terrain.floor_cobble), ("slab", terrain.floor_slab),
                         ("plate", terrain.floor_plate), ("scale", terrain.floor_scale), ("cave", terrain.floor_cave)):
        for s in range(4):
            ground(build(s * 11 + 5), "floor_%s_%d" % (style, s))
    for s in range(2):
        flat(terrain.wall_face(s * 5 + 3), 64, 22, "wall_face_%d" % s)
        flat(terrain.cap_tile(s * 5 + 2), 64, 64, "cap_%d" % s)
    for name, op in (("chest_closed", False), ("chest_open", True)):
        mesh.render(terrain.chest(op), (64, 64), (32, 44)).save(os.path.join(OUT, name + ".png"))
    ground_out()
    props_out()
    shrines_out()
    print("wrote", OUT)


def ground_out():
    """The open world's ground tiles (ground_<kind>_<n>), grey reliefs tinted by the region."""
    for kind, (build, count) in terrain.GROUND_TILES.items():
        for n in range(count):
            ground(build(n * 11 + 5), "ground_%s_%d" % (kind, n))


if __name__ == "__main__":
    main()
