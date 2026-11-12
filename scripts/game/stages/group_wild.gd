extends RefCounted
## The wild group of Skill stages (stage every Skill, 2026-11-12): the stages of the Druid and Monk Skills, the
## Neutral body Skills and the trophy Skills (race, boss and deed) and transformations without an archetype.
## Only the agent building this group edits this file; read by SuperStages, the registry. See stages/README.md
## and PLAN_wild.md (each Skill's picture). The wild stages share wild_parts.gd.

## Look name -> stage file, e.g. &"spires": preload("res://scripts/game/stages/spires_stage.gd").
const STAGES := {
	&"wild_flurry": preload("res://scripts/game/stages/wild_flurry_stage.gd"),
	&"wild_beam": preload("res://scripts/game/stages/wild_beam_stage.gd"),
	&"wild_roar": preload("res://scripts/game/stages/wild_roar_stage.gd"),
	&"wild_ascent": preload("res://scripts/game/stages/wild_ascent_stage.gd"),
	&"wild_grab": preload("res://scripts/game/stages/wild_grab_stage.gd"),
	&"wild_aura": preload("res://scripts/game/stages/wild_aura_stage.gd"),
	&"wild_rush": preload("res://scripts/game/stages/wild_rush_stage.gd"),
	&"wild_thunder": preload("res://scripts/game/stages/wild_thunder_stage.gd"),
	&"wild_grove": preload("res://scripts/game/stages/wild_grove_stage.gd"),
	&"wild_thorn": preload("res://scripts/game/stages/wild_thorn_stage.gd"),
	&"wild_beast": preload("res://scripts/game/stages/wild_beast_stage.gd"),
}

## Skill id (every follow-up of its chain too) -> look name, e.g. &"stone_spikes": &"spires". Ids are unique
## across every group and EffectLooks.super_stages (tests/test_super_stages.gd fails on a duplicate).
const SKILLS := {
	&"barrage": &"wild_flurry", &"barrage_finisher": &"wild_flurry",
	&"hundred_hands": &"wild_flurry", &"hundred_hands_finisher": &"wild_flurry",
	&"hundred_hand_prayer": &"wild_flurry", &"hundred_hand_prayer_seal": &"wild_flurry",
	&"hundred_hand_slap": &"wild_flurry", &"hundred_hand_slap_finisher": &"wild_flurry",
	&"pressure_points": &"wild_flurry", &"pressure_points_finisher": &"wild_flurry",
	&"lightning_legs": &"wild_flurry", &"lightning_legs_finisher": &"wild_flurry",
	&"spirit_cannon": &"wild_beam", &"sunfall_palm": &"wild_beam", &"ninth_heaven_gale": &"wild_beam",
	&"lions_roar": &"wild_roar", &"heaven_splitting_roar": &"wild_roar", &"ghost_wail_skill": &"wild_roar",
	&"skyward_dragon": &"wild_ascent", &"phoenix_dive": &"wild_ascent", &"phoenix_dive_crash": &"wild_ascent",
	&"cyclone_ascension": &"wild_ascent", &"cyclone_ascension_finisher": &"wild_ascent",
	&"spinning_bird_kick": &"wild_ascent",
	&"raging_demon": &"wild_grab", &"raging_demon_flurry": &"wild_grab", &"raging_demon_finisher": &"wild_grab",
	&"giant_swing": &"wild_grab", &"giant_swing_spin": &"wild_grab", &"one_inch_finale": &"wild_grab",
	&"iron_body": &"wild_aura", &"inner_awakening": &"wild_aura", &"thousand_palms": &"wild_aura",
	&"samsara": &"wild_aura",
	&"nirvana_rush": &"wild_rush", &"reapers_tempest": &"wild_rush", &"harvest_of_souls": &"wild_rush",
	&"grave_charge_skill": &"wild_rush", &"meteor_drop_kick": &"wild_rush",
	&"thunder_god": &"wild_thunder", &"thunder_mantra": &"wild_thunder",
	&"world_tree": &"wild_grove", &"world_tree_roots": &"wild_grove",
	&"gaias_wrath": &"wild_grove", &"gaias_wrath_roots": &"wild_grove",
	&"rebirth_of_the_grove": &"wild_grove", &"wrath_of_the_wild": &"wild_grove",
	&"heartwood_impaler": &"wild_thorn", &"heartwood_impaler_thornburst": &"wild_thorn",
	&"strangling_briars": &"wild_thorn",
	&"bear_form": &"wild_beast", &"grizzly_rampage": &"wild_beast", &"grizzly_rampage_maul": &"wild_beast",
	&"primal_hunt": &"wild_beast", &"spirit_stampede": &"wild_beast", &"primal_ascension": &"wild_beast",
}

## The head of a chain -> its variant, read by the wild stages (wild_parts.gd `variant`): `mode` picks the
## picture's silhouette within a stage, so two Skills of one archetype on one stage never look the same.
const VARIANTS := {
	&"barrage": {"mode": &"fists"},
	&"hundred_hands": {"mode": &"palms"},
	&"hundred_hand_prayer": {"mode": &"halo"},
	&"hundred_hand_slap": {"mode": &"slaps"},
	&"pressure_points": {"mode": &"points"},
	&"lightning_legs": {"mode": &"legs"},
	&"spirit_cannon": {"mode": &"cannon"},
	&"sunfall_palm": {"mode": &"sun"},
	&"ninth_heaven_gale": {"mode": &"gale"},
	&"lions_roar": {"mode": &"lion"},
	&"heaven_splitting_roar": {"mode": &"heaven"},
	&"ghost_wail_skill": {"mode": &"banshee"},
	&"skyward_dragon": {"mode": &"dragon"},
	&"phoenix_dive": {"mode": &"phoenix"},
	&"cyclone_ascension": {"mode": &"cyclone"},
	&"spinning_bird_kick": {"mode": &"bird"},
	&"raging_demon": {"mode": &"demon"},
	&"giant_swing": {"mode": &"swing"},
	&"one_inch_finale": {"mode": &"finale"},
	&"iron_body": {"mode": &"bell"},
	&"inner_awakening": {"mode": &"eye"},
	&"thousand_palms": {"mode": &"arms"},
	&"samsara": {"mode": &"wheel"},
	&"nirvana_rush": {"mode": &"lotus"},
	&"reapers_tempest": {"mode": &"reaper"},
	&"harvest_of_souls": {"mode": &"souls"},
	&"grave_charge_skill": {"mode": &"knight"},
	&"meteor_drop_kick": {"mode": &"meteor"},
	&"thunder_god": {"mode": &"god"},
	&"thunder_mantra": {"mode": &"mantra"},
	&"world_tree": {"mode": &"tree"},
	&"gaias_wrath": {"mode": &"spikes"},
	&"rebirth_of_the_grove": {"mode": &"bloom"},
	&"wrath_of_the_wild": {"mode": &"maelstrom"},
	&"heartwood_impaler": {"mode": &"lance"},
	&"strangling_briars": {"mode": &"thicket"},
	&"bear_form": {"mode": &"bear"},
	&"grizzly_rampage": {"mode": &"grizzly"},
	&"primal_hunt": {"mode": &"wolf"},
	&"spirit_stampede": {"mode": &"herd"},
	&"primal_ascension": {"mode": &"antlers"},
}
