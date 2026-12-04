#!/usr/bin/env python3
"""Writes data/attributes/attribute_table.tres: every gem kind and the gold around them
(docs/design/equipment-and-loot.md, Gems and Crafting). All numbers are
Proposed baselines, tweakable here.

  python3 tools/gen_attributes.py
"""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "data", "attributes", "attribute_table.tres")

W, A = 0, 1                      # AttributeData.Face
ATK, SKL, BODY = 0, 1, 2         # AttributeData.Scope
EFFECTS = ["LIFESTEAL", "ADD_POISE", "INCREASE_ATTACK_SPEED", "RETIRED_HITSTUN", "RETIRED_THRIFT",
           "ADD_SUPER_GAIN", "INCREASE_PROJECTILE_SPEED", "DECREASE_MANA_COST", "DECREASE_SUPER_COST",
           "INCREASE_STATUS_DURATION", "INCREASE_DEFENSES", "ADD_HEALTH", "ADD_MANA_REGEN",
           "RETIRED_SECOND_WIND", "ADD_SUPER_CAPACITY", "ADD_BUFF_SECONDS", "ADD_MOVE_SPEED",
           "BARBS", "CHANCE_BLEEDING", "CHANCE_POISONED", "CHANCE_BURNING", "CHANCE_SLOWED",
           "INCREASE_FINISHER_DAMAGE", "INCREASE_MOMENTUM_SPEED", "INCREASE_POISE_DAMAGE", "ADD_REACH",
           "INCREASE_RIPOSTE_DAMAGE", "RETIRED_BASTION",
           "CHANCE_FREE_CAST", "DECREASE_SPECIAL_STARTUP", "SKILL_LIFESTEAL", "ADD_MANA_ON_SKILL_HIT",
           "ADD_SUPER_ON_SKILL_HIT", "INCREASE_SKILL_AREA", "INCREASE_SKILL_HEALING", "ADD_BARRIER_ON_CAST",
           "ADD_THORNS", "RETIRED_NIMBLE", "RETIRED_RESERVOIR", "ADD_MAX_MANA", "ADD_HEALTH_REGEN",
           "ADD_BARRIER", "ADD_BARRIER_REFILL", "ADD_SUPER_WHEN_HIT", "REDUCE_STATUS_TIME", "ADD_MAX_POISE",
           "ADD_POTION_HEALING", "INCREASE_DAMAGE", "INCREASE_MANA_REFILL"]

# Twelve attributes (2026-12-04, docs/content/gear-cuts-spec.md): weapon Power, Mending, Haste (id swiftness), Leech
# (id lifesteal), Menace (id breaker), Surge; armor Vitality, Regrowth, Mana Font (id recall), Bulwark, Fleetfoot,
# Wellspring. Every other kind is a tombstone that keeps its place in the table (an attribute is saved as its kind's
# index) and counts as its heir, at the same size, always the FINAL heir (canonical() makes one step) and of its own
# face: a weapon kind into a weapon heir, an armor kind into an armor heir.
LIVE = ["power", "mending", "swiftness", "lifesteal", "breaker", "surge",
        "vitality", "regrowth", "recall", "bulwark", "fleetfoot", "wellspring"]
RETIRED = {
    # weapon kinds
    "executioner": "power", "riposte": "power", "barbs": "power", "reach": "power", "fleetshot": "power",
    "rending": "power", "venom": "power", "cinder": "power", "frost": "power",
    "warding_cast": "mending",
    "thrift": "swiftness", "quickcast": "swiftness", "momentum": "swiftness", "lingering": "swiftness",
    "wide_cast": "swiftness",
    "siphon_soul": "lifesteal",
    "concussion": "breaker", "poise": "breaker", "bastion": "breaker",
    "resonance": "surge", "reserve": "surge", "soul_tap": "surge",
    # Focus and Echo are weapon kinds and Mana Font is armor: they go to the weapon kind about resources.
    "focus": "surge", "echo": "surge",
    # armor kinds
    "thorns": "vitality", "medic": "vitality", "stamina_reservoir": "vitality",
    "second_wind": "regrowth",
    "steadfast": "bulwark", "reprisal": "bulwark", "soul_vessel": "bulwark", "ward": "bulwark",
    "quickmend": "bulwark", "stoic": "bulwark",
    "enduring": "fleetfoot", "nimble": "fleetfoot",
}
# The gear cut lines (GearCuts) a kind leans toward: a roll weighs it `attribute_lean_percent` when the piece's cut
# has one of them. Control and Summons lean toward nothing.
LEAN = {"power": ["damage"], "mending": ["healing"], "swiftness": ["haste"], "breaker": ["threat"],
        "bulwark": ["guard"], "vitality": ["health"], "regrowth": ["health"], "recall": ["mana"],
        "wellspring": ["mana"]}

# id, name, face, scope, effect, small / medium / large, display divisor, description
# Armor gems Add (flat) what a build lacks; weapon gems Decrease (a percent of) costs or change what
# a hit does. The table keeps the first 17 in place: a gem is saved as its kind's index.
ATTRIBUTES = [
    ("lifesteal", "Leech", W, ATK, "LIFESTEAL", (2, 4, 8), 1,
     "Heal {v}% of all the damage your attacks and Skills deal"),
    ("poise", "Poise", W, ATK, "ADD_POISE", (1, 2, 4), 1,
     "Add {v} poise level(s) to your attacks"),
    ("swiftness", "Haste", W, ATK, "INCREASE_ATTACK_SPEED", (3, 6, 12), 1,
     "Increase the speed of your attacks and Skills, and of your cast bars, by {v}%"),
    ("concussion", "Concussion", W, ATK, "RETIRED_HITSTUN", (1, 2, 4), 1,
     "Retired: does nothing"),
    ("thrift", "Thrift", W, ATK, "RETIRED_THRIFT", (5, 10, 20), 1,
     "Retired: counts as Haste"),
    ("surge", "Surge", W, ATK, "ADD_SUPER_GAIN", (2, 4, 8), 1,
     "Add {v}% of a Super bar every time your attacks or Skills hit"),
    ("fleetshot", "Fleetshot", W, ATK, "INCREASE_PROJECTILE_SPEED", (10, 20, 40), 1,
     "Increase the speed of your attacks' projectiles by {v}%"),
    ("focus", "Focus", W, SKL, "DECREASE_MANA_COST", (5, 10, 20), 1,
     "Decrease the Mana cost of your Specials by {v}%"),
    ("reserve", "Reserve", W, SKL, "DECREASE_SUPER_COST", (3, 6, 12), 1,
     "Decrease the Super gauge cost of your Supers and Ultimates by {v}%"),
    ("lingering", "Lingering", W, SKL, "INCREASE_STATUS_DURATION", (10, 20, 40), 1,
     "Increase how long the status effects of your Skills last by {v}%"),
    ("bulwark", "Bulwark", A, BODY, "INCREASE_DEFENSES", (5, 10, 20), 1,
     "Increase this piece's defense, Barrier, Delayed damage and Health by {v}%"),
    ("vitality", "Vitality", A, BODY, "ADD_HEALTH", (10, 20, 40), 1,
     "Add {v} max Health"),
    ("wellspring", "Wellspring", A, BODY, "INCREASE_MANA_REFILL", (5, 10, 20), 1,
     "Increase how fast your Mana refills by {v}%"),
    ("second_wind", "Second Wind", A, BODY, "RETIRED_SECOND_WIND", (500, 1000, 2000), 1000,
     "Retired: counts as Regrowth"),
    ("soul_vessel", "Soul Vessel", A, BODY, "ADD_SUPER_CAPACITY", (5, 10, 20), 1,
     "Add {v}% of a bar to your max Super gauge"),
    ("enduring", "Enduring", A, BODY, "ADD_BUFF_SECONDS", (1, 2, 4), 1,
     "Add {v} second(s) to how long your buffs last"),
    ("fleetfoot", "Fleetfoot", A, BODY, "ADD_MOVE_SPEED", (3, 6, 12), 1,
     "Add {v} to your movement speed"),
    # Attack gems.
    ("barbs", "Barbs", W, ATK, "BARBS", (25, 50, 100), 1,
     "Your hits also deal {v}% of your Thorns damage"),
    ("rending", "Rending", W, ATK, "CHANCE_BLEEDING", (8, 16, 32), 1,
     "{v}% chance for your hits to cause Bleeding"),
    ("venom", "Venom", W, ATK, "CHANCE_POISONED", (8, 16, 32), 1,
     "{v}% chance for your hits to cause Poisoned"),
    ("cinder", "Cinder", W, ATK, "CHANCE_BURNING", (8, 16, 32), 1,
     "{v}% chance for your hits to cause Burning"),
    ("frost", "Frost", W, ATK, "CHANCE_SLOWED", (10, 20, 40), 1,
     "{v}% chance for your hits to cause Slow"),
    ("executioner", "Executioner", W, ATK, "INCREASE_FINISHER_DAMAGE", (6, 12, 24), 1,
     "Increase your attacks' damage by {v}% to targets under 30% Health"),
    ("momentum", "Momentum", W, ATK, "INCREASE_MOMENTUM_SPEED", (6, 12, 24), 1,
     "Increase your movement speed by {v}% for 2 seconds after a hit"),
    ("breaker", "Menace", W, ATK, "INCREASE_POISE_DAMAGE", (10, 20, 40), 1,
     "Increase the threat you make and the poise damage of your hits by {v}%"),
    ("reach", "Reach", W, ATK, "ADD_REACH", (4, 8, 16), 1,
     "Add {v} pixels of reach to your attacks"),
    ("riposte", "Riposte", W, ATK, "INCREASE_RIPOSTE_DAMAGE", (8, 16, 32), 1,
     "Increase your attacks' damage by {v}% for 3 seconds after a Block"),
    ("bastion", "Bastion", W, ATK, "RETIRED_BASTION", (5, 10, 20), 1,
     "Retired: counts as Poise"),
    # Skill gems.
    ("echo", "Echo", W, SKL, "CHANCE_FREE_CAST", (5, 10, 20), 1,
     "{v}% chance for a Special to cost no Mana"),
    ("quickcast", "Quickcast", W, SKL, "DECREASE_SPECIAL_STARTUP", (5, 10, 20), 1,
     "Decrease the startup and recovery of your Specials by {v}%"),
    ("siphon_soul", "Siphon Soul", W, SKL, "SKILL_LIFESTEAL", (3, 6, 12), 1,
     "Heal {v}% of the damage your Skills deal"),
    ("soul_tap", "Soul Tap", W, SKL, "ADD_MANA_ON_SKILL_HIT", (2, 4, 8), 1,
     "Add {v} Mana every time a Skill hits"),
    ("resonance", "Resonance", W, SKL, "ADD_SUPER_ON_SKILL_HIT", (2, 4, 8), 1,
     "Add {v}% of a Super bar every time a Special hits"),
    ("wide_cast", "Wide Cast", W, SKL, "INCREASE_SKILL_AREA", (6, 12, 24), 1,
     "Increase the area of your Skills by {v}%"),
    ("mending", "Mending", W, ATK, "INCREASE_SKILL_HEALING", (5, 10, 20), 1,
     "Increase the healing you do by {v}%"),
    ("warding_cast", "Warding Cast", W, SKL, "ADD_BARRIER_ON_CAST", (5, 10, 20), 1,
     "Add {v} Barrier every time you cast a Special"),
    # Armor gems.
    ("thorns", "Thorns", A, BODY, "ADD_THORNS", (3, 6, 12), 1,
     "Add {v} Thorns damage: whoever hits you in melee takes it"),
    ("nimble", "Nimble", A, BODY, "RETIRED_NIMBLE", (1, 2, 4), 1,
     "Retired: counts as Fleetfoot"),
    ("stamina_reservoir", "Stamina Reservoir", A, BODY, "RETIRED_RESERVOIR", (10, 20, 40), 1,
     "Retired: counts as Vitality"),
    ("recall", "Mana Font", A, BODY, "ADD_MAX_MANA", (10, 20, 40), 1,
     "Add {v} max Mana"),
    ("regrowth", "Regrowth", A, BODY, "ADD_HEALTH_REGEN", (500, 1000, 2000), 1000,
     "Add {v} Health regeneration a second"),
    ("ward", "Ward", A, BODY, "ADD_BARRIER", (8, 16, 32), 1,
     "Add {v} max Barrier"),
    ("quickmend", "Quickmend", A, BODY, "ADD_BARRIER_REFILL", (1, 2, 4), 1,
     "Add {v} to how much Barrier refills a second"),
    ("reprisal", "Reprisal", A, BODY, "ADD_SUPER_WHEN_HIT", (1, 2, 4), 1,
     "Add {v}% of a Super bar every time you are hit"),
    ("steadfast", "Steadfast", A, BODY, "REDUCE_STATUS_TIME", (6, 12, 24), 60,
     "Reduce how long status effects last on you by {v} seconds"),
    ("stoic", "Stoic", A, BODY, "ADD_MAX_POISE", (5, 10, 20), 1,
     "Add {v} to your poise bar"),
    ("medic", "Medic", A, BODY, "ADD_POTION_HEALING", (10, 20, 40), 1,
     "Add {v} Health to what a Health potion restores"),
    # New kinds go at the end: the table keeps every earlier kind in place.
    ("power", "Power", W, ATK, "INCREASE_DAMAGE", (3, 6, 12), 1,
     "Increase all the damage your attacks and Skills deal by {v}%"),
]


def main():
    lines = ['[gd_resource type="Resource" script_class="AttributeTable" format=3]', "",
             '[ext_resource type="Script" path="res://scripts/sim/attribute_table.gd" id="1_table"]',
             '[ext_resource type="Script" path="res://scripts/sim/attribute_data.gd" id="2_gem"]', ""]
    for i, g in enumerate(ATTRIBUTES):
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
                  f'display_divisor = {div}'] + ([f'retired_into = &"{RETIRED[gid]}"'] if gid in RETIRED else []) \
            + ([f'lean_lines = Array[StringName]([{", ".join("&" + chr(34) + l + chr(34) for l in LEAN[gid])}])'] if gid in LEAN else []) + [""]
    refs = ", ".join(f'SubResource("Resource_{g[0]}")' for g in ATTRIBUTES)
    lines += ['[resource]', 'script = ExtResource("1_table")',
              f'attributes = Array[ExtResource("2_gem")]([{refs}])', ""]
    with open(OUT, "w") as f:
        f.write("\n".join(lines))
    live = [g[0] for g in ATTRIBUTES if g[0] not in RETIRED]
    assert sorted(live) == sorted(LIVE), live
    faces = {g[0]: g[2] for g in ATTRIBUTES}
    for k, heir in RETIRED.items():
        assert heir in LIVE and faces[k] == faces[heir], (k, heir)
    print("wrote", OUT, len(ATTRIBUTES), "attributes")


if __name__ == "__main__":
    main()
