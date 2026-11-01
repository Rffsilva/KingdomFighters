#!/usr/bin/env python3
"""One Combo hitbox per weapon (2026-11-01, Ricardo): the light, medium and
heavy hits of a family all use the same reach and half width, sized by the
weapon's length class (the class table of gen_combo_reach.py: the middle hit's
total reach, 75% of it as the hitbox and the rest as a step-in at most). A hit
that was an area (all around) becomes the same box; its effect and flavour
(element, damage, speed, hitstun, sound) stay. Safe to run twice.

    python3 tools/gen_combo_hitboxes.py
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gen_combo_reach as g

BOX_PERCENT = 75
TOTAL = {"short": 66, "medium": 84, "long": 105}
# Bare hands punch from the body edge; the step-in does the reaching.
BARE = {"fists": (20, 18), "dawnfist_wraps": (20, 18)}
# Whips reach farther than their length class.
# The Wand's and Staff's heavy are long blasts (the audit's BLASTS): they keep their reach.
KEEP = {("wand", "heavy"), ("staff", "heavy")}
OVERRIDE = {"penitent_lash": (110, 20)}
WIDTH = {"short": 18, "medium": 22, "long": 26}


def edit(path, box, width, total):
    text = path.read_text()
    head, body = text.split("[resource]\n", 1)
    f = dict(l.split(" = ", 1) for l in body.rstrip("\n").split("\n"))
    if "projectile" in f:  # a bolt or arrow stays what it is
        return
    was_area = f.pop("area_radius", None) is not None
    gi = lambda k: int(f.get(k, "0"))
    if gi("move_distance") > 0 and gi("move_start") < gi("startup"):
        f["move_distance"] = str(min(gi("move_distance"), 150 - box))  # total reach stays within 150
    if gi("move_distance") == 0:  # a hit with no step-in gets a short one, so the chain keeps its target
        f.update(move_distance=str(total - box), move_start="0", move_frames=str(gi("startup")), stop_in_range="true")
    f["reach"] = str(box)
    f["half_width"] = str(width)
    f.pop("cone_percent", None)
    path.write_text(head + "[resource]\n" + "\n".join("%s = %s" % kv for kv in f.items()) + "\n")


for cls, names in g.FAMILIES.items():
    total = TOTAL[cls]
    box = total * BOX_PERCENT // 100
    for fam in names.split():
        for slot in g.SLOTS:
            p = g.W / fam / (slot + ".tres")
            b, w = BARE.get(fam) or OVERRIDE.get(fam) or (box, WIDTH[cls])
            if p.exists() and not (fam, slot) in KEEP:
                edit(p, b, w, total if fam not in BARE else b + 60)
        print(fam, cls, box, WIDTH[cls])
