extends RefCounted
## The core group of Skill stages (stage every Skill, 2026-11-12): the five Supers restaged in the skill look
## pass V6, the guideline for every other stage. Their Skill ids stay in EffectLooks.super_stages
## (art/style/effects.tres); SKILLS here is empty. Read by SuperStages, the registry; see stages/README.md.

## Look name -> stage file.
const STAGES := {
	&"hourglass": preload("res://scripts/game/stages/hourglass_stage.gd"),
	&"constellation": preload("res://scripts/game/stages/constellation_stage.gd"),
	&"tempest": preload("res://scripts/game/stages/tempest_stage.gd"),
	&"quarry": preload("res://scripts/game/stages/quarry_stage.gd"),
	&"new_moon": preload("res://scripts/game/stages/new_moon_stage.gd"),
}

## Skill id (follow-ups included) -> look name. The core five are in EffectLooks.super_stages.
const SKILLS := {}
