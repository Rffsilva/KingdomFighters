#!/usr/bin/env python3
"""Render the Weapon Master's move poses (polish round 7, the pictures sample).

For each Combo ender and Unique of a weapon family's move set
(data/weapon_moves/<family>.tres), the fighter mid-swing, in its active
frames, with the hit area drawn under it, on a see-through back:
art/icons/moves/<action id>.png, found by WeaponMaster.pose_texture. A move
without a pose shows its diagram (MoveDiagram) alone, so a family not rendered
here still works.

  python3 tools/gen_move_poses.py war_hammer greatmaul   (families; none = all)

Needs a display: runs tools/art_shots.gd under xvfb-run, one move a call, in the
family's archetype preset (its armor), then lifts the figure's light and cuts
the file to a palette (Pillow).
Then `godot --headless --path . --import` and commit art/icons/moves/.
"""
import os
import re
import subprocess
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "art", "icons", "moves")
# The cell art_shots draws at zoom 1, cropped to the fighter and its hit area.
ZOOM = "1.0"
CROP = "60,15,190,200"
# The figure is lifted so it reads on the dark menu panel (gamma under 1
# lightens the shadows more than the lights), then the file is cut to a
# palette to keep the 120 poses near 2 MB.
LIFT_GAMMA = 0.62
LIFT_GAIN = 1.12
COLORS = 96


def archetype_of(family):
    """The archetype whose ready-made preset carries the family (its armor dresses the pose)."""
    for f in sorted(os.listdir(os.path.join(ROOT, "data", "presets"))):
        if f.endswith("_" + family + ".tres"):
            return f.split("_", 1)[0]
    return "barbarian"


def lift(path):
    img = Image.open(path).convert("RGBA")
    r, g, b, a = img.split()
    table = [min(255, int(255 * ((v / 255.0) ** LIFT_GAMMA) * LIFT_GAIN)) for v in range(256)]
    img = Image.merge("RGBA", (r.point(table), g.point(table), b.point(table), a))
    img.quantize(COLORS, method=Image.Quantize.FASTOCTREE).save(path, optimize=True)


def moves_of(family):
    text = open(os.path.join(ROOT, "data", "weapon_moves", family + ".tres")).read()
    paths = {k: v for v, k in re.findall(r'path="(res://[^"]+)" id="(\d+_move)"', text)}
    out = []
    for kind in ("enders", "uniques"):
        ids = re.findall(r'ExtResource\("(\d+_move)"\)', re.search(kind + r" = Array\[Resource\]\(\[(.*?)\]\)", text).group(1))
        for i, rid in enumerate(ids):
            path = paths[rid]
            res = open(os.path.join(ROOT, path[len("res://"):])).read()
            fields = dict(re.findall(r"^(\w+) = (.*)$", res, re.M))
            action_id = fields["id"].strip('&"')
            # The weapon's own last hit is its Combo's third hit (heavy.tres is not a unique id).
            button = "hit3" if kind == "enders" and i == 0 else "act:" + os.path.basename(path)[:-5]
            at = int(fields.get("startup", "10")) + int(fields.get("active", "2")) // 2
            out.append((action_id, button, at))
    return out


def render(family, weapon):
    os.makedirs(OUT, exist_ok=True)
    preset = archetype_of(family)
    for action_id, button, at in moves_of(family):
        dest = os.path.join(OUT, action_id + ".png")
        cmd = ["xvfb-run", "-a", "godot", "--path", ROOT, "--rendering-driver", "opengl3",
               "--script", "res://tools/art_shots.gd", "--", "moves", "preset=" + preset, "weapon=" + weapon,
               "moves=" + button, "frames=1", "ticks=%d" % at, "hitboxes=1", "clear=1",
               "facing=0", "cellw=280", "zoom=" + ZOOM, "crop=" + CROP, "out=" + dest]
        subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=300)
        lift(dest)
        print("wrote", os.path.relpath(dest, ROOT))


def main():
    families = sys.argv[1:]
    if not families:
        families = sorted(f[:-5] for f in os.listdir(os.path.join(ROOT, "data", "weapon_moves"))
                          if f.endswith(".tres") and f != "index.tres")
    for family in families:
        text = open(os.path.join(ROOT, "data", "weapon_moves", family + ".tres")).read()
        # The family's weapon: the folder of its first move.
        weapon = re.search(r'path="res://data/weapons/([^/]+)/', text).group(1)
        render(family, weapon)


if __name__ == "__main__":
    main()
