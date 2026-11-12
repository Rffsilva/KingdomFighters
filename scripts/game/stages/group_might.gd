extends RefCounted
## The might group of Skill stages (stage every Skill, 2026-11-12): the stages of the Barbarian and Gladiator Skills.
## Only the agent building this group edits this file; read by SuperStages, the registry. See stages/README.md
## and the plan, stages/PLAN_might.md. Every might stage extends might_parts.gd.

## Look name -> stage file, e.g. &"spires": preload("res://scripts/game/stages/spires_stage.gd").
const STAGES := {
	&"might_maelstrom": preload("res://scripts/game/stages/might_maelstrom_stage.gd"),
	&"might_grapple": preload("res://scripts/game/stages/might_grapple_stage.gd"),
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
}
