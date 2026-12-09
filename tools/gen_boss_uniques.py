#!/usr/bin/env python3
"""Writes the boss uniques (docs/design/boss-uniques.md): their pieces in data/uniques/, the table
data/loot/uniques.tres, and the data their effects use (the Rally buff, the Bombardment bomb). Every
number is a Proposed baseline, tweakable here (then rerun this).

  python3 tools/gen_boss_uniques.py

A unique's piece is a copy of a base piece of the archetype it is built for (same values, its own name, id
and the `unique_id`); its art is its own, found by its id (art/armor/<id>/, art/weapons/<id>/, art/icons/), from
the models in tools/lowpoly/unique_armor.py and unique_weapons.py; the effect is the sim's (scripts/sim/uniques.gd). To add a boss's
unique, add a row to UNIQUES (build for the archetype with the fewest, see the ledger in the doc).
"""
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
F, T = False, True

# id, name, boss unit id, archetype, base piece file, kind, effect, values, grows, text
UNIQUES = [
    ("crown_of_nails", "Crown of Nails", "goblin_warlord", "gladiator", "data/armor/pit_fighter/pit_fighter_helm.tres",
     "armor", "rally", [5, 10, 400], [F, F, T],
     "Rally: %d kills within %d seconds Rally you and allies within %d px for 15 seconds (faster to move and attack)."),
    ("hexmasters_focus", "Hexmaster's Focus", "goblin_hexmaster", "wizard", "data/weapons/wand/birch_wand.tres",
     "weapon", "hex_siphon", [500, 20, 10], [F, T, T],
     "Hex Siphon: while an enemy within %d px carries a status, your Barrier recovers %d a second and your Specials cost %d%% less Mana."),
    ("helm_of_bombardment", "Helm of Bombardment", "goblin_bomb_king", "ranger", "data/armor/poacher/poacher_helm.tres",
     "armor", "bombardment", [60, 3, 72], [T, F, F],
     "Bombardment: an enemy you defeat drops a bomb that bursts after a moment for %d%% of your Combo hit around it, hitting enemies only. A bomb's kill drops another, up to %d in a row."),
    ("ribcage_of_the_bone_king", "Ribcage of the Bone King", "skeleton_bone_king", "barbarian", "data/armor/warlord/fur_mantle.tres",
     "armor", "rise_again", [4, 50], [F, T],
     "Rise Again: once a run, a killing blow leaves you as a pile of bones for %d seconds that nothing hostile can break, then you rise with %d%% Health. Teammates breaking the pile (4 hits) get you up at once."),
    ("gloves_of_the_grasping_dead", "Gloves of the Grasping Dead", "skeleton_lich", "scholar", "data/armor/runescribe/gloves.tres",
     "armor", "grasping_hands", [140, 8], [T, F],
     "Grasping Hands: a Special that hits raises a Grave Circle of %d px round the target that roots everyone in it for a second (a boss is slowed instead). It rests %d seconds."),
    ("aegis_of_the_grave_knight", "Aegis of the Grave Knight", "skeleton_grave_knight", "crusader", "data/weapons/censer_flail/censer_flail.tres",
     "weapon", "mirror_wall", [100], [T],
     "Mirror Wall: a projectile your shield blocks is thrown back at whoever fired it for %d%% of its damage."),
    ("throks_bloodmaul", "Throk's Bloodmaul", "orc_warchief", "barbarian", "data/weapons/greatmaul/clawband_maul.tres",
     "weapon", "bloodrage", [4, 3, 2], [T, T, F],
     "Bloodrage: for every 10%% Health you lack, +%d%% damage and +%d%% attack speed. Under 30%% Health your Combo hits heal %d%%."),
    ("bonecallers_skullmask", "Bonecaller's Skullmask", "orc_bonecaller", "scholar", "data/armor/runescribe/helm.tres",
     "armor", "raise_fallen", [20, 3, 20], [F, F, F],
     "Raise the Fallen: a kill has a %d%% chance to raise the dead as a bone thrall that fights beside you (up to %d at once, %d seconds)."),
    ("siegebreaker_greaves", "Siegebreaker Greaves", "orc_siegebreaker", "crusader", "data/armor/templar/templar_greaves.tres",
     "armor", "ram", [200, 100, 2, 10], [F, T, F, F],
     "Ram: a Dodge into an enemy rams it: it is knocked back %d px and takes %d%% of your Combo damage, and stuns for %d seconds if it crashes into the wall. It turns on you: its threat on you rises %d%% above its top. A boss takes the damage but is not moved."),
    ("stoneskin_slab", "Stoneskin Slab", "troll_mountain", "cleric", "data/armor/hierophant/hierophant_chest.tres",
     "armor", "stand_ground", [1, 30], [F, T],
     "Stand Your Ground: after standing still for %d seconds (no move, no attack) you cannot be knocked back or stunned by hits and take %d%% less damage until you move."),
    ("bogrot_gauntlets", "Bogrot Gauntlets", "troll_bog", "assassin", "data/armor/frostfang/frostfang_gloves.tres",
     "armor", "plague", [150], [T],
     "Plague: when a poisoned enemy you defeat dies, it bursts into a cloud (%d px) that poisons everyone near it for the time it had left."),
    ("bracers_of_the_ice_troll", "Bracers of the Ice Troll", "troll_frost", "assassin", "data/armor/frostfang/frostfang_gloves.tres",
     "armor", "freeze", [6, 2, 25, 100], [F, F, T, F],
     "Freeze: your third chill on an enemy within %d seconds freezes it solid for %d seconds; the next hit shatters the ice for %d%% more damage and a %d px ring of chill. A boss is not frozen: the third chill shatters on the spot."),
    ("forgelords_hammer", "Forgelord's Hammer", "demon_forgelord", "druid", "data/weapons/thornroot_cudgel/worldroot_club.tres",
     "weapon", "heat", [5, 150, 130, 50], [F, T, F, F],
     "Heat: each Combo hit you land without being hit adds Heat (%d at most). Past that, the next hit vents a Molten Slam for %d%% of your hit in a %d px ring, burning, and starts again. Getting hit loses %d%% of the Heat."),
    ("ashen_step_boots", "Ashen Step Boots", "demon_ashwitch", "wizard", "data/armor/starweaver/starweaver_pants.tres",
     "armor", "ash_step", [220, 3], [F, F],
     "Ash Step: your Dodge blinks %d px (same cost, and you are safe while you blink) and leaves an ash cloud for %d seconds that burns whoever stands in it."),
    ("wardens_chainhook", "Warden's Chainhook", "demon_pitwarden", "gladiator", "data/weapons/bloodsand_axe/imperator_axe.tres",
     "weapon", "hook", [120, 15, 10], [F, T, F],
     "Hook: your Unique pulls the first enemy it hits %d px toward you. A boss cannot be pulled: the hook bites for %d%% more damage instead. The hooked enemy turns on you: its threat on you rises %d%% above its top."),
    ("wyrmwing_mantle", "Wyrmwing Mantle", "dragonkin_wyrm", "ranger", "data/armor/stormfeather/stormfeather_chest.tres",
     "armor", "wings", [50, 4], [F, F],
     "Wings: your Dodge goes %d%% farther, and you drop a snare where you took off: for %d seconds it slows the enemies that walk into it."),
    ("drakeheel_greaves", "Drakeheel Greaves", "dragonkin_ember", "monk", "data/armor/ascended/ascended_pants.tres",
     "armor", "ember_trail", [3, 6], [F, F],
     "Ember Trail: moving fast (a dash, a charge) leaves burning ground for %d seconds that burns enemies, not you or your allies. Walking is slower than %d px a tick, so it leaves none."),
    ("seal_of_winter", "Seal of Winter", "dragonkin_frost", "cleric", "data/weapons/penitent_lash/pontiff_sunlash.tres",
     "weapon", "whiteout", [250, 50, 15], [F, F, F],
     "Whiteout: a cold field of %d px round you: the projectiles enemies fire into it fly %d%% slower, and the enemies in it are %d%% slower. Allies are unaffected."),
    ("skyfathers_crown", "Sky-Father's Crown", "dragonkin_aurelion", "druid", "data/armor/worldroot/worldroot_helm.tres",
     "armor", "skyfall", [2, 120, 180, 6], [F, T, F, F],
     "Skyfall: your Dodge opens a dive for %d seconds: the next Combo or Unique hit lands as a dive, a ring round the target for %d%% of that hit in %d px that also hurts everything in it. It rests %d seconds. A boss in the ring takes the damage but is never moved."),
    ("stormcallers_wraps", "Stormcaller's Wraps", "dragonkin_skaldrake", "monk", "data/armor/ascended/ascended_gloves.tres",
     "armor", "storm_arc", [4, 200, 60, 2], [F, F, T, F],
     "Storm Arc: every %d Combo hits arc lightning from the target to the nearest enemies within %d px for %d%% of that hit, up to %d of them."),
    ("cinder_quill_gloves", "Cinder Quill Gloves", "dragonkin_emberquill", "ranger", "data/armor/stormfeather/stormfeather_gloves.tres",
     "armor", "quill_burn", [], [],
     "Cinder Quills: your hits on your Marked target lodge a burning quill that sets it alight."),
    ("priests_venom_vestment", "Wyrm-Priest's Venom Vestment", "dragonkin_ossuun", "scholar", "data/armor/runescribe/chest.tres",
     "armor", "venom_hex", [6, 4], [T, F],
     "Venom Hex: a heal you give also lifts one status from the ally and gives back %d%% of your Mana. It rests %d seconds."),
    ("glacial_grasp", "Glacial Grasp", "dragonkin_vael", "cleric", "data/armor/hierophant/hierophant_gloves.tres",
     "armor", "rime", [25], [T],
     "Rime: your Combo hits slow the target; a hit on a slowed enemy deals %d%% more damage."),
    ("ash_contract_gloves", "Gloves of the Ash Contract", "demon_zulvahar", "monk", "data/armor/ascended/ascended_gloves.tres",
     "armor", "collect", [6, 60, 3, 300], [F, T, F, F],
     "Contract of Ash: every %d-th Combo or Unique hit you land falls due: it lands again on the target for %d%% as ash and you mend %d%% of your Health, and the ally within %d px with the lowest Health mends the same. A boss takes the damage and is never moved."),
    ("veil_of_the_hollow_queen", "Veil of the Hollow Queen", "skeleton_morwen", "assassin", "data/armor/frostfang/frostfang_chest.tres",
     "armor", "black_veil", [100], [F],
     "Black Veil: a Shade you have out takes the hit for you (%d%% of its damage) and fades. Only damage: nobody is moved or stunned by it."),
    ("choirmasters_mantle", "Choirmaster's Mantle", "skeleton_choir", "wizard", "data/armor/archmage/archmage_helm.tres",
     "armor", "dirge", [8, 4], [T, F],
     "Dirge: your Specials hit %d%% harder for each familiar you have out (up to %d)."),
    ("knells_tolling_gauntlets", "Knell's Tolling Gauntlets", "skeleton_knell", "crusader", "data/armor/templar/templar_gauntlets.tres",
     "armor", "death_knell", [260, 30, 4], [T, F, F],
     "Passing Bell: when you heal an ally, the enemies within %d px of them are slowed if they are under %d%% Health. It rests %d seconds."),
    ("marrows_plume", "Marrow's Plume", "skeleton_marrow", "gladiator", "data/armor/gladiator/crested_galea.tres",
     "armor", "plume", [4, 5], [T, F],
     "Plume: each Combo or Unique hit on a different enemy than your last adds a plume worth %d%% more damage (%d at most); hitting the same enemy twice drops them."),
    ("cartographers_inked_vestments", "Cartographer's Inked Vestments", "skeleton_cartographer", "druid", "data/armor/worldroot/worldroot_chest.tres",
     "armor", "ink_burn", [160], [T],
     "Ink Burn: your Unique sets every enemy within %d px of the target burning, as the Cartographer's ink does."),
    ("red_maw_gauntlets", "Red Maw Gauntlets", "orc_gorthak", "monk", "data/armor/ascended/ascended_gloves.tres",
     "armor", "line_break", [60, 8, 5], [T, F, F],
     "Line Breaker: your melee hit on a guard breaks it: a block lets %d%% of the hit through, cannot be raised again for %d tenths of a second; a shield wall takes the hit whole. It rests %d seconds."),
    ("cinderwicks_ledger", "Cinderwick's Ledger", "demon_cinderwick", "wizard", "data/armor/starweaver/starweaver_gloves.tres",
     "armor", "brand", [60], [T],
     "Brand: your Combo hits sear the target with a contract's brand (burning); a Special that hits a burning enemy deals %d%% more."),
    ("brimstone_veil", "Lady Brimstone's Veil", "demon_brimstone", "cleric", "data/armor/hierophant/hierophant_chest.tres",
     "armor", "molten", [20], [T],
     "Molten Skin: whoever hits you in melee catches fire and takes %d%% of their own hit back as scalding lava."),
    ("magistrates_gavel_helm", "Magistrate's Ashen Helm", "demon_magistrate", "crusader", "data/armor/templar/templar_great_helm.tres",
     "armor", "verdict", [30, 60], [F, T],
     "Verdict: your Combo and Unique hits on an enemy under %d%% Health pass sentence and deal %d%% more."),
    ("axels_reforged_greaves", "Axel's Reforged Greaves", "demon_axel", "gladiator", "data/armor/imperator/imperator_pants.tres",
     "armor", "reforge", [5, 6, 50], [F, T, F],
     "Reforge: every Combo or Unique hit you land hardens your arm (%d stacks at most), each stack adding %d%% of the hit as extra damage. A hit you take cuts the stacks by %d%%; a thrown weapon that hits adds a stack and keeps them alive."),
    ("mossback_bark_greaves", "Mossback Bark Greaves", "troll_mossback", "druid", "data/armor/worldroot/worldroot_pants.tres",
     "armor", "regrowth", [40, 6], [T, F],
     "Regrowth: when you are hit, %d%% of the damage comes back as Health over the next %d seconds (every new hit adds to what is mending)."),
    ("boulderchin_rockhide_greaves", "Boulderchin's Rockhide Greaves", "troll_boulderchin", "barbarian", "data/armor/warlord/iron_greaves.tres",
     "armor", "rockhide", [20, 4], [T, F],
     "Rockhide: a control Skill (a Stun, Root, Slow, Knockback or Interrupt) that hits gives you Rockhide: %d%% less damage taken for %d seconds."),
    ("greasetooth_slick_apron", "Greasetooth's Slick Apron", "troll_greasetooth", "assassin", "data/armor/frostfang/frostfang_pants.tres",
     "armor", "slick", [20, 6], [F, F],
     "Slick: the first enemy to hit you in melee slips on the grease and is slowed, and your next hit on it deals %d%% more. It rests %d seconds."),
    ("stalagmaw_cave_in_greaves", "Stalagmaw's Cave-In Greaves", "troll_stalagmaw", "scholar", "data/armor/runescribe/pants.tres",
     "armor", "cave_in", [200, 25], [F, T],
     "Cave-In: a kill by you brings down stalactites: every enemy within %d px of the fallen takes %d%% of the fallen's Health. A boss takes the damage but is never moved."),
    ("cairn_gauntlets", "Ulgrim's Cairn Gauntlets", "troll_ulgrim", "monk", "data/armor/ascended/ascended_gloves.tres",
     "armor", "cairn", [5, 6, 4], [F, F, T],
     "Cairn: each heal you give stacks a stone on that ally (up to %d, they crumble after %d seconds without a heal): each stone takes %d%% off the damage the ally takes."),
    ("skullbanner_helm", "Skullbanner Helm", "orc_brakka", "barbarian", "data/armor/warlord/horned_helm.tres",
     "armor", "hold_line", [220, 4, 6], [F, F, T],
     "Hold the Line: every enemy close round you (within %d px, %d at most) each cuts %d%% of the damage you take. Stand in the crowd."),
    ("warchanters_greaves", "Warchanter's Greaves", "orc_urzha", "cleric", "data/armor/hierophant/hierophant_pants.tres",
     "armor", "drumbeat", [5, 250, 40], [F, F, T],
     "Drumbeat: with an enemy near, the chant beats every %d seconds: you and your allies within %d px gain a dodge's Stamina."),
    ("cleaver_twins_gauntlets", "Cleaver-Twin's Gauntlets", "orc_gorrek", "gladiator", "data/armor/gladiator/gladiator_manica.tres",
     "armor", "blood_bond", [30], [T],
     "Blood Bond: %d%% of the damage you take is dealt, too, to the enemy you last hit. A boss takes it but is never moved."),
    ("hakkas_feast_plate", "Hakka's Feast Plate", "orc_hakka", "ranger", "data/armor/poacher/poacher_chest.tres",
     "armor", "feast", [25, 40], [T, F],
     "Feast: an enemy you defeat feeds your Barrier with %d%% of its Health, up to %d%% of yours."),
]


def res_path(p):
    return "res://" + p


def write(path, text):
    full = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    with open(full, "w") as f:
        f.write(text)


# A unique's requirement follows its dungeon's gear tier (6 / 30 / 60 / 90 points of the archetype's stat,
# half of each for a hybrid), not the piece it was copied from.
TIER_OF = {"goblin": 0, "skeleton": 1, "orc": 2, "troll": 2, "demon": 3, "dragonkin": 3}
TIER_POINTS = [6, 30, 60, 90]
PURE = {"barbarian", "wizard", "ranger", "cleric"}


def requirement_of(boss, archetype, base_file):
    points = TIER_POINTS[TIER_OF[boss.split("_")[0]]]
    return points if archetype in PURE else points // 2


# Gear cuts (docs/content/gear-cuts-spec.md): the Cleric's armor uniques carry one; a weapon carries none.
UNIQUE_CUTS = {"warchanters_greaves": "shepherd", "brimstone_veil": "shepherd", "glacial_grasp": "battle_priest",
               "stoneskin_slab": "warden",
               "ribcage_of_the_bone_king": "wall", "skullbanner_helm": "wall", "boulderchin_rockhide_greaves": "quake",
               "cinder_quill_gloves": "hunter", "helm_of_bombardment": "volley", "hakkas_feast_plate": "volley",
               "wyrmwing_mantle": "trapper",
               "cinderwicks_ledger": "fire", "ashen_step_boots": "fire", "choirmasters_mantle": "summoner",
               "mossback_bark_greaves": "beast", "cartographers_inked_vestments": "grove", "skyfathers_crown": "wild",
               "aegis_of_the_grave_knight": "templar", "siegebreaker_greaves": "templar",
               "knells_tolling_gauntlets": "chaplain", "magistrates_gavel_helm": "zeal",
               "cleaver_twins_gauntlets": "champion", "marrows_plume": "skirmisher", "crown_of_nails": "showman",
               "axels_reforged_greaves": "showman",
               "bogrot_gauntlets": "blade", "greasetooth_slick_apron": "blade", "bracers_of_the_ice_troll": "shadow",
               "veil_of_the_hollow_queen": "phantom",
               "gloves_of_the_grasping_dead": "sage", "stalagmaw_cave_in_greaves": "sage",
               "priests_venom_vestment": "cantor", "bonecallers_skullmask": "illuminator",
               "drakeheel_greaves": "reaper", "stormcallers_wraps": "reaper", "red_maw_gauntlets": "reaper",
               "cairn_gauntlets": "abbot", "ash_contract_gloves": "wheel"}


def piece(uid, name, base_file, kind, requirement):
    text = open(os.path.join(ROOT, base_file)).read()
    base_id = re.search(r'^id = &"([^"]+)"', text, re.M).group(1)
    text = re.sub(r'^id = &"[^"]+"', f'id = &"{uid}"', text, count=1, flags=re.M)
    text = re.sub(r'^display_name = "[^"]*"', f'display_name = "{name}"', text, count=1, flags=re.M)
    text = re.sub(r'^rarity = \d+\n', '', text, flags=re.M)
    text = re.sub(r'^requirement = \d+', f'requirement = {requirement}', text, count=1, flags=re.M)
    text = re.sub(r'^cut = &"[^"]*"\n', '', text, flags=re.M)
    extra = f'unique_id = &"{uid}"\nrarity = 3\n'
    if uid in UNIQUE_CUTS and kind == "armor":
        extra += f'cut = &"{UNIQUE_CUTS[uid]}"\n'
    text = text.replace(f'id = &"{uid}"\n', f'id = &"{uid}"\n{extra}', 1)
    del base_id
    write(f"data/uniques/{uid}.tres", text)


def statics():
    write("data/uniques/ember_patch_projectile.tres", """[gd_resource type="Resource" script_class="ProjectileData" format=3]

[ext_resource type="Script" path="res://scripts/sim/projectile_data.gd" id="1_script"]

[resource]
script = ExtResource("1_script")
speed = 0
lifetime = 180
radius = 40
spawn_distance = 0
max_hits = 6
hit_interval = 30
""")
    write("data/uniques/ember_patch.tres", """[gd_resource type="Resource" script_class="ActionData" format=3]

[ext_resource type="Script" path="res://scripts/sim/action_data.gd" id="1_script"]
[ext_resource type="Resource" path="res://data/uniques/ember_patch_projectile.tres" id="2_r"]
[ext_resource type="Resource" path="res://data/statuses/burning.tres" id="3_s"]

[resource]
script = ExtResource("1_script")
id = &"ember_patch"
display_name = "Ember Patch"
description = "The burning ground Drakeheel Greaves leave behind."
kind = 0
startup = 1
active = 1
recovery = 1
damage = 0
poise = 0
hitstop = 4
is_special = true
projectile = ExtResource("2_r")
hit_status = ExtResource("3_s")
""")
    write("data/uniques/ash_cloud_projectile.tres", """[gd_resource type="Resource" script_class="ProjectileData" format=3]

[ext_resource type="Script" path="res://scripts/sim/projectile_data.gd" id="1_script"]

[resource]
script = ExtResource("1_script")
speed = 0
lifetime = 180
radius = 70
spawn_distance = 0
max_hits = 6
hit_interval = 30
""")
    write("data/uniques/ash_cloud.tres", """[gd_resource type="Resource" script_class="ActionData" format=3]

[ext_resource type="Script" path="res://scripts/sim/action_data.gd" id="1_script"]
[ext_resource type="Resource" path="res://data/uniques/ash_cloud_projectile.tres" id="2_r"]
[ext_resource type="Resource" path="res://data/statuses/burning.tres" id="3_s"]

[resource]
script = ExtResource("1_script")
id = &"ash_cloud"
display_name = "Ash Cloud"
description = "The ash Ashen Step Boots leave behind."
kind = 0
startup = 1
active = 1
recovery = 1
damage = 0
poise = 0
hitstop = 4
is_special = true
projectile = ExtResource("2_r")
hit_status = ExtResource("3_s")
""")
    write("data/uniques/snare_projectile.tres", """[gd_resource type="Resource" script_class="ProjectileData" format=3]

[ext_resource type="Script" path="res://scripts/sim/projectile_data.gd" id="1_script"]

[resource]
script = ExtResource("1_script")
speed = 0
lifetime = 180
radius = 60
spawn_distance = 0
max_hits = 6
hit_interval = 30
""")
    write("data/uniques/snare.tres", """[gd_resource type="Resource" script_class="ActionData" format=3]

[ext_resource type="Script" path="res://scripts/sim/action_data.gd" id="1_script"]
[ext_resource type="Resource" path="res://data/uniques/snare_projectile.tres" id="2_r"]
[ext_resource type="Resource" path="res://data/statuses/slowed.tres" id="3_s"]

[resource]
script = ExtResource("1_script")
id = &"snare"
display_name = "Snare"
description = "The snare Wyrmwing Mantle leaves where the Dodge began."
kind = 0
startup = 1
active = 1
recovery = 1
damage = 0
poise = 0
hitstop = 4
is_special = true
projectile = ExtResource("2_r")
hit_status = ExtResource("3_s")
""")
    write("data/uniques/freeze_root.tres", """[gd_resource type="Resource" script_class="BuffData" format=3]

[ext_resource type="Script" path="res://scripts/sim/buff_data.gd" id="1_script"]

[resource]
script = ExtResource("1_script")
id = &"frozen"
display_name = "Frozen"
duration = 120
rooted = true
""")
    write("data/uniques/ram.tres", """[gd_resource type="Resource" script_class="ActionData" format=3]

[ext_resource type="Script" path="res://scripts/sim/action_data.gd" id="1_script"]

[resource]
script = ExtResource("1_script")
id = &"ram"
display_name = "Ram"
description = "The knock back of Siegebreaker Greaves."
startup = 1
active = 1
recovery = 1
push_distance = 200
push_frames = 12
""")
    write("data/uniques/grave_root.tres", """[gd_resource type="Resource" script_class="BuffData" format=3]

[ext_resource type="Script" path="res://scripts/sim/buff_data.gd" id="1_script"]

[resource]
script = ExtResource("1_script")
id = &"grave_root"
display_name = "Grasped"
duration = 60
rooted = true
""")
    write("data/uniques/grave_slow.tres", """[gd_resource type="Resource" script_class="BuffData" format=3]

[ext_resource type="Script" path="res://scripts/sim/buff_data.gd" id="1_script"]

[resource]
script = ExtResource("1_script")
id = &"grave_slow"
display_name = "Grasped"
duration = 90
move_speed_percent = 60
action_speed_percent = 60
""")
    write("data/uniques/rally_buff.tres", """[gd_resource type="Resource" script_class="BuffData" format=3]

[ext_resource type="Script" path="res://scripts/sim/buff_data.gd" id="1_script"]

[resource]
script = ExtResource("1_script")
id = &"unique_rally"
display_name = "Rallied"
duration = 900
move_speed_percent = 110
action_speed_percent = 110
""")
    write("data/uniques/bombardment_bomb_projectile.tres", """[gd_resource type="Resource" script_class="ProjectileData" format=3]

[ext_resource type="Script" path="res://scripts/sim/projectile_data.gd" id="1_script"]

[resource]
script = ExtResource("1_script")
speed = 0
lifetime = 72
radius = 14
spawn_distance = 0
burst_radius = 110
""")
    write("data/uniques/bombardment_bomb.tres", """[gd_resource type="Resource" script_class="ActionData" format=3]

[ext_resource type="Script" path="res://scripts/sim/action_data.gd" id="1_script"]
[ext_resource type="Resource" path="res://data/uniques/bombardment_bomb_projectile.tres" id="2_r"]

[resource]
script = ExtResource("1_script")
id = &"bombardment_bomb"
display_name = "Bomb"
description = "A bomb left by the Helm of Bombardment."
kind = 0
startup = 1
active = 1
recovery = 1
damage = 0
poise = 1
hitstop = 8
is_special = true
projectile = ExtResource("2_r")
""")


def table():
    out = ['[gd_resource type="Resource" script_class="UniqueTable" format=3]', "",
           '[ext_resource type="Script" path="res://scripts/sim/unique_table.gd" id="1_table"]',
           '[ext_resource type="Script" path="res://scripts/sim/unique_data.gd" id="2_data"]']
    for i, u in enumerate(UNIQUES):
        out.append(f'[ext_resource type="Resource" path="res://data/uniques/{u[0]}.tres" id="p{i}"]')
    out.append("")
    for i, u in enumerate(UNIQUES):
        uid, name, boss, arch, _, _, effect, values, grows, text = u
        out += [f'[sub_resource type="Resource" id="Unique_{i}"]', 'script = ExtResource("2_data")',
                f'id = &"{uid}"', f'display_name = "{name}"', f'boss = &"{boss}"', f'archetype = &"{arch}"',
                f'piece = ExtResource("p{i}")', f'effect = &"{effect}"',
                "values = Array[int]([%s])" % ", ".join(str(v) for v in values),
                "grows = Array[bool]([%s])" % ", ".join("true" if g else "false" for g in grows),
                'text = "%s"' % text.replace('"', '\\"'), ""]
    out += ["[resource]", 'script = ExtResource("1_table")',
            "uniques = Array[ExtResource(\"2_data\")]([%s])" % ", ".join(f'SubResource("Unique_{i}")' for i in range(len(UNIQUES))),
            "base_percent = 10", "miss_percent = 5", "max_percent = 50", "survivors_percent = 50", ""]
    write("data/loot/uniques.tres", "\n".join(out))


if __name__ == "__main__":
    statics()
    for u in UNIQUES:
        piece(u[0], u[1], u[4], u[5], requirement_of(u[2], u[3], u[4]))
    table()
    print("wrote", len(UNIQUES), "uniques")
