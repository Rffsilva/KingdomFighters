extends RefCounted
## The hunt group of Skill stages (stage every Skill, 2026-11-12): the stages of the Ranger and Assassin Skills.
## Only the agent building this group edits this file; read by SuperStages, the registry. See stages/README.md.
## Every stage here extends HuntStage (hunt_parts.gd), which reads VARIANTS. The plan: PLAN_hunt.md.

## Look name -> stage file, e.g. &"spires": preload("res://scripts/game/stages/spires_stage.gd").
const STAGES := {
	&"hunt_skyfall": preload("res://scripts/game/stages/hunt_skyfall_stage.gd"),
}

## Skill id (every follow-up of its chain too) -> look name, e.g. &"stone_spikes": &"spires". Ids are unique
## across every group and EffectLooks.super_stages (tests/test_super_stages.gd fails on a duplicate).
const SKILLS := {
	&"arrow_eclipse": &"hunt_skyfall",
	&"arrow_storm": &"hunt_skyfall",
	&"storm_of_arrows": &"hunt_skyfall",
	&"rain_of_spears": &"hunt_skyfall",
	&"hunt_of_the_beasts": &"hunt_skyfall",
}

## Skill id (the chain's head) -> what sets it apart from the other Skills of its stage (read by HuntStage):
## `kind` the emblem or arrangement, and the stage's own keys (counts, missile). Two Supers of one archetype
## on one stage always differ in silhouette here, never only in colour.
const VARIANTS := {
	&"arrow_eclipse": {"kind": &"eclipse", "drops": 48},
	&"arrow_storm": {"kind": &"arc", "drops": 22},
	&"storm_of_arrows": {"kind": &"cloud", "drops": 30},
	&"rain_of_spears": {"kind": &"hang", "drops": 6, "missile": &"javelin"},
	&"hunt_of_the_beasts": {"kind": &"net", "drops": 8, "missile": &"javelin"},
}
