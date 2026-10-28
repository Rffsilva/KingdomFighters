#!/usr/bin/env python3
"""Writes data/gems/gem_table.tres: every gem kind and the gold around them
(docs/design/equipment-and-loot.md, Gems and Crafting). All numbers are
Proposed baselines, tweakable here.

  python3 tools/gen_gems.py
"""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "data", "gems", "gem_table.tres")

W, A = 0, 1                      # GemData.Face
ATK, SKL, BODY = 0, 1, 2         # GemData.Scope
EFFECTS = ["LIFESTEAL", "ADD_POISE", "INCREASE_ATTACK_SPEED", "ADD_HITSTUN", "DECREASE_STAMINA_COST",
           "ADD_SUPER_GAIN", "INCREASE_PROJECTILE_SPEED", "DECREASE_MANA_COST", "DECREASE_SUPER_COST",
           "INCREASE_STATUS_DURATION", "INCREASE_DEFENSES", "ADD_HEALTH", "ADD_MANA_REGEN",
           "ADD_STAMINA_REGEN", "ADD_SUPER_CAPACITY", "INCREASE_BUFF_DURATION", "INCREASE_MOVE_SPEED"]

# id, name, face, scope, effect, small / medium / large, display divisor, description
GEMS = [
    ("lifesteal", "Lifesteal", W, ATK, "LIFESTEAL", (2, 4, 8), 1,
     "Heal {v}% of the damage your attacks deal"),
    ("poise", "Poise", W, ATK, "ADD_POISE", (1, 2, 4), 1,
     "Add {v} poise level(s) to your attacks"),
    ("swiftness", "Swiftness", W, ATK, "INCREASE_ATTACK_SPEED", (3, 6, 12), 1,
     "Increase the attack speed of your attacks by {v}%"),
    ("concussion", "Concussion", W, ATK, "ADD_HITSTUN", (1, 2, 4), 1,
     "Add {v} frame(s) of hitstun to your attacks"),
    ("thrift", "Thrift", W, ATK, "DECREASE_STAMINA_COST", (5, 10, 20), 1,
     "Decrease the Stamina cost of your attacks by {v}%"),
    ("surge", "Surge", W, ATK, "ADD_SUPER_GAIN", (2, 4, 8), 1,
     "Add {v}% of a Super bar every time your attacks hit"),
    ("fleetshot", "Fleetshot", W, ATK, "INCREASE_PROJECTILE_SPEED", (10, 20, 40), 1,
     "Increase the speed of your attacks' projectiles by {v}%"),
    ("focus", "Focus", W, SKL, "DECREASE_MANA_COST", (5, 10, 20), 1,
     "Decrease the Mana cost of your Specials by {v}%"),
    ("reserve", "Reserve", W, SKL, "DECREASE_SUPER_COST", (3, 6, 12), 1,
     "Decrease the Super gauge cost of your Supers and Ultimates by {v}%"),
    ("lingering", "Lingering", W, SKL, "INCREASE_STATUS_DURATION", (10, 20, 40), 1,
     "Increase how long the status effects of your Skills last by {v}%"),
    ("bulwark", "Bulwark", A, BODY, "INCREASE_DEFENSES", (5, 10, 20), 1,
     "Increase this piece's defense, Barrier, Delayed damage, Health and regeneration by {v}%"),
    ("vitality", "Vitality", A, BODY, "ADD_HEALTH", (10, 20, 40), 1,
     "Add {v} max Health"),
    ("wellspring", "Wellspring", A, BODY, "ADD_MANA_REGEN", (500, 1000, 2000), 1000,
     "Add {v} Mana regeneration a second"),
    ("second_wind", "Second Wind", A, BODY, "ADD_STAMINA_REGEN", (500, 1000, 2000), 1000,
     "Add {v} Stamina regeneration a second"),
    ("soul_vessel", "Soul Vessel", A, BODY, "ADD_SUPER_CAPACITY", (5, 10, 20), 1,
     "Add {v}% of a bar to your max Super gauge"),
    ("enduring", "Enduring", A, BODY, "INCREASE_BUFF_DURATION", (10, 20, 40), 1,
     "Increase how long your buffs last by {v}%"),
    ("fleetfoot", "Fleetfoot", A, BODY, "INCREASE_MOVE_SPEED", (3, 6, 12), 1,
     "Increase your movement speed by {v}%"),
]


def main():
    lines = ['[gd_resource type="Resource" script_class="GemTable" format=3]', "",
             '[ext_resource type="Script" path="res://scripts/sim/gem_table.gd" id="1_table"]',
             '[ext_resource type="Script" path="res://scripts/sim/gem_data.gd" id="2_gem"]', ""]
    for i, g in enumerate(GEMS):
        gid, name, face, scope, effect, values, div, desc = g
        lines += [f'[sub_resource type="Resource" id="Resource_{gid}"]',
                  'script = ExtResource("2_gem")',
                  f'id = &"{gid}"',
                  f'display_name = "{name}"',
                  f'face = {face}',
                  f'scope = {scope}',
                  f'effect = {EFFECTS.index(effect)}',
                  f'values = Array[int]([{", ".join(str(v) for v in values)}])',
                  f'description = "{desc}"',
                  f'display_divisor = {div}', ""]
    refs = ", ".join(f'SubResource("Resource_{g[0]}")' for g in GEMS)
    lines += ['[resource]', 'script = ExtResource("1_table")',
              f'gems = Array[ExtResource("2_gem")]([{refs}])', ""]
    with open(OUT, "w") as f:
        f.write("\n".join(lines))
    print("wrote", OUT, len(GEMS), "gems")


if __name__ == "__main__":
    main()
