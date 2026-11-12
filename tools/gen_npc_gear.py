#!/usr/bin/env python3
"""Writes the Kingdom NPCs' outfits (data/npc_gear/<id>.tres, ArmorData) for the models of
tools/lowpoly/npc_armor.py. They are view-only clothes for `NpcFigures` (data/kingdom/npc_cast.json), outside
data/armor so no catalog, loot table or icon check ever sees them. Also the transformations' crowns
(tools/lowpoly/form_armor.py) into data/form_gear/.

  python3 tools/gen_npc_gear.py
"""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "lowpoly"))
from gen_goblin_bosses import ROOT, Res, name  # noqa: E402
import armor  # noqa: E402,F401 (loads the sets in the right order)
import npc_armor  # noqa: E402
import form_armor  # noqa: E402

SLOTS = {"helm": 0, "gloves": 1, "chest": 2, "pants": 3}


# NPC id in the cast -> (tool id, display name, the weapon whose moves and hold it shares, a base of res:// path).
TOOLS = {
    "blacksmith": ("smith_hammer", "Forge Hammer", "war_hammer/war_hammer"),
    "helper": ("guide_lantern", "Guide's Lantern Staff", "staff/staff"),
    "trainer": ("trainer_sword", "Practice Sword", "rusted_sword/rusted_sword"),
    "armory": ("keeper_pike", "Keeper's Pike", "spear/spear"),
    "weapon_master": ("master_blade", "Master's Training Blade", "greatmaul/greatmaul"),
    "timeline": ("timekeeper_staff", "Timekeeper's Staff", "staff/archmage_staff"),
    "gatekeeper": ("warden_halberd", "Warden's Halberd", "spear/spear"),
    "arena": ("pitboss_cleaver", "Pit Boss's Cleaver", "warcleaver/warcleaver"),
    "duel_pit": ("marshal_rapier", "Marshal's Rapier", "rusted_sword/rusted_sword"),
    "online": ("herald_horn", "Herald's Horn", "wand/archmage_wand"),
    "quartermaster": ("peddler_lantern", "Peddler's Lantern", "wand/archmage_wand"),
    "war_marshal": ("campaign_baton", "Campaign Baton", "wand/archmage_wand"),
    "gambler": ("gambler_cup", "Dice Cup", "wand/archmage_wand"),
    "steward": ("steward_ledger", "Steward's Ledger", "wand/archmage_wand"),
    "folk_farmer": ("farmer_pitchfork", "Pitchfork", "spear/spear"),
    "folk_healer": ("healer_censer", "Herb Censer", "wand/archmage_wand"),
    "folk_farrier": ("farrier_hammer", "Shoeing Hammer", "war_hammer/war_hammer"),
}


def write_tools():
    """A WeaponData per NPC tool: a copy of the base weapon (its moves and its hold) under the tool's own id, so the
    tool's own model (tools/lowpoly/npc_tools.py, art/weapons/<id>/) is drawn."""
    os.makedirs(os.path.join(ROOT, "data/npc_gear/tools"), exist_ok=True)
    for _npc, (tool, title, base) in TOOLS.items():
        src = open(os.path.join(ROOT, f"data/weapons/{base}.tres")).read()
        family = base.split("/")[-1]
        m = re.search(r'^family = &"([^"]+)"', src, re.M)
        if m:
            family = m.group(1)
        src = re.sub(r'^id = &"[^"]+"', f'id = &"{tool}"', src, count=1, flags=re.M)
        src = re.sub(r'^display_name = "[^"]*"', f'display_name = "{title}"', src, count=1, flags=re.M)
        src = re.sub(r'^family = &"[^"]*"\n', "", src, flags=re.M)
        src = src.replace("\n[resource]\nscript = ExtResource(\"1_script\")\n",
                          f'\n[resource]\nscript = ExtResource("1_script")\nfamily = &"{family}"\n', 1)
        open(os.path.join(ROOT, f"data/npc_gear/tools/{tool}.tres"), "w").write(src)
    print("wrote", len(TOOLS), "tools")


def main():
    write_tools()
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
    # The transformations' crowns (form_armor.py): data/form_gear/<form>_crown.tres, drawn by CharacterPainter in place of
    # the helm while the form's buff is on.
    os.makedirs(os.path.join(ROOT, "data/form_gear"), exist_ok=True)
    for form in form_armor.FORMS:
        folder = f"form_{form}_crown"
        r = Res("ArmorData", "res://scripts/sim/armor_data.gd", f"res://data/form_gear/{form}_crown.tres")
        r.set("id", name(folder)).set("display_name", form.replace("_", " ").title() + " Crown")
        r.set("slot", 0).set("rarity", 0).set("soldier_gear", True).set("defense", 0).set("weight", 0)
        r.write()
    print("wrote", len(form_armor.FORMS), "form crowns")


if __name__ == "__main__":
    main()
