extends RefCounted
## The might group of Skill stages (stage every Skill, 2026-11-12): the stages of the Barbarian and Gladiator Skills.
## Only the agent building this group edits this file; read by SuperStages, the registry. See stages/README.md
## and the plan, stages/PLAN_might.md. Every might stage extends might_parts.gd.

## Look name -> stage file, e.g. &"spires": preload("res://scripts/game/stages/spires_stage.gd").
const STAGES := {
	&"might_maelstrom": preload("res://scripts/game/stages/might_maelstrom_stage.gd"),
	&"might_grapple": preload("res://scripts/game/stages/might_grapple_stage.gd"),
	&"might_spin": preload("res://scripts/game/stages/might_spin_stage.gd"),
	&"might_imperial": preload("res://scripts/game/stages/might_imperial_stage.gd"),
	&"might_charge": preload("res://scripts/game/stages/might_charge_stage.gd"),
	&"might_march": preload("res://scripts/game/stages/might_march_stage.gd"),
}

## Skill id (every follow-up of its chain too) -> look name, e.g. &"stone_spikes": &"spires". Ids are unique
## across every group and EffectLooks.super_stages (tests/test_super_stages.gd fails on a duplicate).
const SKILLS := {
	&"cataclysm": &"might_maelstrom",
	&"bloodstorm": &"might_maelstrom",
	&"rage_grab": &"might_grapple",
	&"hundred_ton_hold": &"might_grapple",
	&"hundred_ton_hold_slam": &"might_grapple",
	&"hundred_ton_hold_slam_throw": &"might_grapple",
	&"final_atomic_drop": &"might_grapple",
	&"final_atomic_drop_drop": &"might_grapple",
	&"titan_swing": &"might_grapple",
	&"titan_swing_spin": &"might_grapple",
	&"titan_of_the_arena": &"might_spin",
	&"titan_of_the_arena_quake": &"might_spin",
	&"spinning_titan": &"might_spin",
	&"whirlwind": &"might_spin",
	&"ave_imperator": &"might_imperial",
	&"ave_imperator_dash": &"might_imperial",
	&"ave_imperator_dash_cleave": &"might_imperial",
	&"pollice_verso": &"might_imperial",
	&"colosseum_finale": &"might_imperial",
	&"colosseum_finale_cleave": &"might_imperial",
	&"berserker_rush": &"might_charge",
	&"glory_charge": &"might_charge",
	&"raging_bull": &"might_charge",
	&"stampede": &"might_charge",
	&"feral_rampage": &"might_charge",
	&"feral_rampage_leap": &"might_charge",
	&"march_of_the_righteous": &"might_march",
	&"march_of_the_righteous_end": &"might_march",
	&"holy_crusade": &"might_march",
	&"earthquake_rampage": &"might_march",
	&"wrath_of_the_mountain": &"might_march",
	&"wrath_of_the_mountain_eruption": &"might_march",
}

## The chain's first Skill id -> its variant ({"v": name}), read by might_parts.gd: what sets two Supers of
## one stage apart in silhouette.
const VARIANTS := {
	&"cataclysm": {"v": &"rubble"},
	&"bloodstorm": {"v": &"blood"},
	&"rage_grab": {"v": &"rage"},
	&"hundred_ton_hold": {"v": &"ton"},
	&"final_atomic_drop": {"v": &"atomic"},
	&"titan_swing": {"v": &"swing"},
	&"titan_of_the_arena": {"v": &"titan"},
	&"spinning_titan": {"v": &"tornado"},
	&"whirlwind": {"v": &"whirlwind"},
	&"ave_imperator": {"v": &"eagle"},
	&"pollice_verso": {"v": &"thumb"},
	&"colosseum_finale": {"v": &"arches"},
	&"berserker_rush": {"v": &"berserk"},
	&"glory_charge": {"v": &"glory"},
	&"raging_bull": {"v": &"bull"},
	&"stampede": {"v": &"herd"},
	&"feral_rampage": {"v": &"feral"},
	&"march_of_the_righteous": {"v": &"banners"},
	&"holy_crusade": {"v": &"crusade"},
	&"earthquake_rampage": {"v": &"stomps"},
	&"wrath_of_the_mountain": {"v": &"canyon"},
}
