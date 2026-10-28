#!/usr/bin/env python3
"""Makes every weapon family's Combo chain melee and sizes it by weapon length
(2026-10-28, Ricardo: the first hit about 1.5 body widths, 72 px, longer
weapons a bit bigger and slower; small ones are already the fastest, so only
their size changes). The soldiers'
Bone Bow and Scrap Bow keep their arrows, so enemy archers still shoot, and so
do the Shuriken, Chakram and Kunai, which have no Unique to carry a throw.

The chain is the family's light, medium and heavy moves (data/weapons/<family>/).
For each: no projectile, a total reach (the hitbox plus the step-in) from
CLASSES, a half width of at least 16 so diagonals stay reliable, and a shift in
speed by class. Areas (a hit all around) and the off hands keep their moves.
Ranged and area attacks live in the Uniques now (gen_uniques.py wrote them from
the old heavies; their files are standalone and are not rewritten here).

    python3 tools/gen_combo_reach.py

Run it once on the committed moves (the speed shift adds up if run twice);
then fix any weapon the animation audit flags (tests/test_animation_hitbox.gd).
"""
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
W = ROOT / "data" / "weapons"

# class: (total reach of hit 1, 2, 3 in px, startup shift, recovery shift)
CLASSES = {
    "short": ((60, 85, 110), 0, 0),
    "medium": ((72, 100, 130), 0, 0),
    "long": ((85, 115, 150), 0, 1),
}
FAMILIES = {
    "short": "fists dawnfist_wraps rimeblood_kris wand kestrel_knives litany_scroll",
    "medium": "bloodsand_axe club sacred_mace codex_of_ages dawnbreaker gloamfrost_spellblade last_rite_sceptre rusted_sword "
              "goblin_cleaver notched_cleaver orc_hatchet orc_waraxe demon_cinderblade demon_hellblade drake_fang drake_saber "
              "grave_blade troll_club troll_maul hunting_bow war_hammer",
    "long": "spear bone_halberd colosseum_halberd demon_glaive drake_wyrmspear greatmaul staff windreaper orc_greataxe "
            "troll_treetrunk warcleaver penitent_lash",
}
SLOTS = ["light", "medium", "heavy"]


def edit(path, reach, startup_shift, recovery_shift):
    text = path.read_text()
    head, body = text.split("[resource]\n", 1)
    lines = body.rstrip("\n").split("\n")
    f = dict(l.split(" = ", 1) for l in lines)
    if int(f.get("area_radius", "0")) > 0:
        return False
    g = lambda k: int(f.get(k, "0"))
    move = g("move_distance")
    if move > 0 and g("move_start") < g("startup"):
        move = min(move, reach * 25 // 100)
        f["move_distance"] = str(move)
    else:
        move = 0
    f["reach"] = str(reach - move)
    f["half_width"] = str(max(g("half_width"), 16))
    f["startup"] = str(max(3, g("startup") + startup_shift))
    f["recovery"] = str(max(4, g("recovery") + recovery_shift))
    # A step-in during the startup still ends within it.
    if move > 0 and g("move_start") + g("move_frames") > g("startup"):
        f["move_frames"] = str(max(1, g("startup") - g("move_start")))
    if "projectile" in f:
        rid = re.search(r'ExtResource\("([^"]+)"\)', f.pop("projectile")).group(1)
        head = re.sub(r'\[ext_resource [^\n]*id="%s"\]\n' % re.escape(rid), "", head)
    path.write_text(head + "[resource]\n" + "\n".join("%s = %s" % kv for kv in f.items()) + "\n")
    return True


def main():
    for cls, names in FAMILIES.items():
        reaches, ss, rs = CLASSES[cls]
        for fam in names.split():
            for slot, reach in zip(SLOTS, reaches):
                p = W / fam / (slot + ".tres")
                print(fam, slot, edit(p, reach, ss, rs))


if __name__ == "__main__":
    main()
