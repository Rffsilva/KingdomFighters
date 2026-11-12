#!/usr/bin/env python3
"""Writes the Kingdom's own soldiers' gear for the sieges (Battles, docs/design/battles.md, 2026-11-12):

- armor: a helm, gloves, chest and pants for the Grunt, the Champion and the Elite, in the castle's crimson and gold
  over steel (models in tools/lowpoly/race_soldier_armor.py, race "kingdom"), with exactly the defense and weight of
  the shared soldier pieces they replace, tagged as soldier gear so they stay out of the training catalog:
  data/armor/soldier/kingdom/kingdom_<rank>_<slot>.tres;
- weapons: a Levy's sword, a Sergeant's blade, a Knight's halberd and a longbow, each a twin of the soldier weapon
  the sieges used before (the same numbers, the same moves: the very same ActionData files), only its id, name and
  model are its own (tools/lowpoly/weapons.py): data/weapons/<id>/<id>.tres;
- the sieges' BattleConfig (data/battles/battle_config.tres) pointed at them, and the rig's per weapon tables
  (art/human/rig.tres: how a weapon rests, its grip, a bow in the off hand) copied from each twin.

  python3 tools/gen_kingdom_soldiers.py

Then render the art: python3 tools/gen_lowpoly_art.py kingdom_grunt kingdom_champion kingdom_elite
kingdom_levy_sword kingdom_sergeant_blade kingdom_halberd kingdom_longbow, and the icons:
python3 tools/gen_item_icons.py <the same weapon ids> kingdom_grunt_helm ... (or `weapons armor`).
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, os.path.join(ROOT, "tools", "lowpoly"))
from gen_goblin_bosses import Res, name  # noqa: E402
import race_soldier_armor as R  # noqa: E402

RACE = "kingdom"
ARMOR_DIR = "data/armor/soldier/kingdom"
CONFIG = "data/battles/battle_config.tres"
RIG = "art/human/rig.tres"

# kind in BattleConfig -> (new weapon id, display name, the soldier weapon it is the twin of)
WEAPONS = {
    "elite": ("kingdom_halberd", "Knight's Halberd", "bone_halberd"),
    "champion": ("kingdom_sergeant_blade", "Sergeant's Blade", "grave_blade"),
    "archer": ("kingdom_longbow", "Kingdom Longbow", "bone_bow"),
    "grunt": ("kingdom_levy_sword", "Levy's Sword", "rusted_sword"),
}
# The rig's tables keyed by weapon id (a dictionary of id -> value).
RIG_TABLES = ("rest_hold_of", "grip_behind", "guard_hold_of", "bow_string_of")


def write_armor():
    paths = []
    for pid, (title, slot, defense, weight, race, rank) in R.PIECES.items():
        if race != RACE:
            continue
        path = f"res://{ARMOR_DIR}/{pid}.tres"
        r = Res("ArmorData", "res://scripts/sim/armor_data.gd", path)
        r.set("id", name(pid)).set("display_name", title).set("slot", slot).set("rarity", 0)
        r.set("soldier_gear", True).set("soldier_unit", name(rank)).set("defense", defense).set("weight", weight)
        r.write()
        paths.append(path)
    return paths


def write_weapons():
    """Each weapon is its twin's file with only the id and the name changed: its ext_resources still point at the
    twin's moves, so every frame and number is the twin's."""
    out = {}
    for kind, (wid, title, twin) in WEAPONS.items():
        src = open(os.path.join(ROOT, f"data/weapons/{twin}/{twin}.tres")).read()
        src = re.sub(r'^id = &"[^"]+"', f'id = &"{wid}"', src, count=1, flags=re.M)
        src = re.sub(r'^display_name = "[^"]*"', f'display_name = "{title}"', src, count=1, flags=re.M)
        os.makedirs(os.path.join(ROOT, f"data/weapons/{wid}"), exist_ok=True)
        with open(os.path.join(ROOT, f"data/weapons/{wid}/{wid}.tres"), "w") as f:
            f.write(src)
        out[kind] = f"res://data/weapons/{wid}/{wid}.tres"
    return out


def write_config(weapons, armor):
    full = os.path.join(ROOT, CONFIG)
    text = open(full).read()
    head, _, body = text.partition("\n[resource]\n")
    # Drop the old references to the weapons and the armor, then add them again.
    lines = [ln for ln in head.split("\n") if not re.search(r'id="(\d+_(elite|champion|archer|grunt)|armor_script|\d+_armor)"', ln)]
    body_lines = [ln for ln in body.split("\n") if not re.match(r"(weapon_(elite|champion|archer|grunt)|soldier_armor) = ", ln)]
    ext = ['[ext_resource type="Resource" path="%s" id="%d_%s"]' % (weapons[k], i + 2, k)
           for i, k in enumerate(("elite", "champion", "archer", "grunt"))]
    ext.append('[ext_resource type="Script" path="res://scripts/sim/armor_data.gd" id="20_armor_script"]')
    ids = []
    for k, p in enumerate(armor):
        ext.append(f'[ext_resource type="Resource" path="{p}" id="{30 + k}_armor"]')
        ids.append(f'ExtResource("{30 + k}_armor")')
    head = "\n".join([ln for ln in lines if ln.strip()][:2] + ext + [ln for ln in lines if ln.strip()][2:])
    props = ['weapon_%s = ExtResource("%d_%s")' % (k, i + 2, k) for i, k in enumerate(("elite", "champion", "archer", "grunt"))]
    props.append('soldier_armor = Array[ExtResource("20_armor_script")]([%s])' % ", ".join(ids))
    body_lines = [ln for ln in body_lines if ln.strip()]
    body = "\n".join(body_lines[:1] + props + body_lines[1:])
    header = head.split("\n")
    out = header[0] + "\n\n" + "\n".join(header[1:]) + "\n\n[resource]\n" + body + "\n"
    with open(full, "w") as f:
        f.write(out)


def patch_rig():
    full = os.path.join(ROOT, RIG)
    text = open(full).read()
    for _kind, (wid, _title, twin) in WEAPONS.items():
        for table in RIG_TABLES:
            m = re.search(r"^%s = \{\n(.*?)^\}" % table, text, re.S | re.M)
            if not m:
                continue
            entries = m.group(1)
            twin_line = re.search(r'^&"%s": (.*)$' % twin, entries, re.M)
            entries = re.sub(r'^&"%s": .*\n' % wid, "", entries, flags=re.M)
            if twin_line:
                entries += '&"%s": %s\n' % (wid, twin_line.group(1).rstrip(","))
                entries = _commas(entries)
            text = text[:m.start(1)] + entries + text[m.end(1):]
        held = re.search(r"^off_hand_held = Array\[StringName\]\(\[(.*)\]\)$", text, re.M)
        if held:
            items = [i.strip() for i in held.group(1).split(",") if i.strip()]
            if f'&"{twin}"' in items and f'&"{wid}"' not in items:
                items.append(f'&"{wid}"')
                text = text[:held.start(1)] + ", ".join(items) + text[held.end(1):]
    with open(full, "w") as f:
        f.write(text)


def _commas(entries):
    """A dictionary body with a comma after every entry but the last, as Godot writes it."""
    rows = [r.rstrip(",") for r in entries.strip("\n").split("\n") if r.strip()]
    return "".join(r + (",\n" if i < len(rows) - 1 else "\n") for i, r in enumerate(rows))


def main():
    armor = write_armor()
    weapons = write_weapons()
    write_config(weapons, armor)
    patch_rig()
    print("wrote %d Kingdom soldier pieces, %d weapons, %s and the rig's tables" % (len(armor), len(weapons), CONFIG))


if __name__ == "__main__":
    main()
