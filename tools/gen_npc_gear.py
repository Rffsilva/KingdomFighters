#!/usr/bin/env python3
"""Writes the Kingdom NPCs' outfits (data/npc_gear/<id>.tres, ArmorData) for the models of
tools/lowpoly/npc_armor.py. They are view-only clothes for `NpcFigures` (data/kingdom/npc_cast.json), outside
data/armor so no catalog, loot table or icon check ever sees them.

  python3 tools/gen_npc_gear.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "lowpoly"))
from gen_goblin_bosses import Res, name  # noqa: E402
import armor  # noqa: E402,F401 (loads the sets in the right order)
import npc_armor  # noqa: E402

SLOTS = {"helm": 0, "gloves": 1, "chest": 2, "pants": 3}


def main():
    n = 0
    for slots in npc_armor.SETS.values():
        for slot, (folder, _fn) in slots.items():
            path = f"res://data/npc_gear/{folder}.tres"
            r = Res("ArmorData", "res://scripts/sim/armor_data.gd", path)
            r.set("id", name(folder)).set("display_name", folder.replace("npc_", "").replace("_", " ").title())
            r.set("slot", SLOTS[slot]).set("rarity", 0).set("soldier_gear", True).set("defense", 0).set("weight", 0)
            r.write()
            n += 1
    print("wrote", n, "pieces")


if __name__ == "__main__":
    main()
