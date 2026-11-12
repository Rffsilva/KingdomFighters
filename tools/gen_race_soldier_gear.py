#!/usr/bin/env python3
"""Writes the soldier armor of the orcs, trolls, demons and dragonkin (docs/design/races.md): 4 pieces for each
of the Grunt, the Champion and the Elite of each race, as many defense and weight points as the shared soldier
pieces, with the race's own names and looks (tools/lowpoly/race_soldier_armor.py). Run after
tools/gen_new_races.py (which calls it):

  python3 tools/gen_race_soldier_gear.py

Writes data/armor/soldier/races/<race>_<rank>_<slot>.tres and adds them to data/races/<race>.tres
(`soldier_armor`), the way FighterStats.equipped_as_soldier reads them.
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, os.path.join(ROOT, "tools", "lowpoly"))
from gen_goblin_bosses import Res, name  # noqa: E402
import race_soldier_armor as R  # noqa: E402

# The Kingdom's soldiers have no race file: tools/gen_kingdom_soldiers.py writes theirs.
SKIP = ("kingdom",)


def write_pieces():
    paths = {}
    for pid, (title, slot, defense, weight, race, rank) in R.PIECES.items():
        if race in SKIP:
            continue
        path = f"res://data/armor/soldier/races/{pid}.tres"
        r = Res("ArmorData", "res://scripts/sim/armor_data.gd", path)
        r.set("id", name(pid)).set("display_name", title).set("slot", slot).set("rarity", 0)
        r.set("soldier_gear", True).set("soldier_unit", name(rank)).set("defense", defense).set("weight", weight)
        r.write()
        paths.setdefault(race, []).append(path)
    return paths


def patch_race(race, paths):
    full = os.path.join(ROOT, "data/races", race + ".tres")
    with open(full) as f:
        text = f.read()
    text = re.sub(r'\[ext_resource type="Resource" path="res://data/armor/soldier/races/[^\n]*\n', "", text)
    text = re.sub(r'soldier_armor = [^\n]*\n', "", text)
    text = re.sub(r'\[ext_resource type="Script" path="res://scripts/sim/armor_data.gd"[^\n]*\n', "", text)
    ext = ['[ext_resource type="Script" path="res://scripts/sim/armor_data.gd" id="20_armor_script"]']
    ids = []
    for k, p in enumerate(paths):
        ext.append(f'[ext_resource type="Resource" path="{p}" id="{30 + k}_armor"]')
        ids.append(f'ExtResource("{30 + k}_armor")')
    text = text.replace("\n[resource]", "\n".join(ext) + "\n\n[resource]", 1)
    text = text.rstrip("\n") + '\nsoldier_armor = Array[ExtResource("20_armor_script")]([%s])\n' % ", ".join(ids)
    with open(full, "w") as f:
        f.write(text)


def main():
    for race, paths in write_pieces().items():
        patch_race(race, paths)
    print("wrote data/armor/soldier/races/ (%d pieces)" % len(R.PIECES))


if __name__ == "__main__":
    main()
