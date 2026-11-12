extends RefCounted
## The faith group of Skill stages (stage every Skill, 2026-11-12): the stages of the Cleric and Crusader Skills.
## Only the agent building this group edits this file; read by SuperStages, the registry. See stages/README.md
## and the group's plan, stages/PLAN_faith.md. Every faith stage extends stages/faith_parts.gd.

## Look name -> stage file.
const STAGES := {
	&"faith_pillar": preload("res://scripts/game/stages/faith_pillar_stage.gd"),
	&"faith_sanctum": preload("res://scripts/game/stages/faith_sanctum_stage.gd"),
	&"faith_blaze": preload("res://scripts/game/stages/faith_blaze_stage.gd"),
	&"faith_descend": preload("res://scripts/game/stages/faith_descend_stage.gd"),
	&"faith_heavens": preload("res://scripts/game/stages/faith_heavens_stage.gd"),
	&"faith_wings": preload("res://scripts/game/stages/faith_wings_stage.gd"),
	&"faith_wheel": preload("res://scripts/game/stages/faith_wheel_stage.gd"),
	&"faith_nova": preload("res://scripts/game/stages/faith_nova_stage.gd"),
	&"faith_divine": preload("res://scripts/game/stages/faith_divine_stage.gd"),
}

## Skill id (every follow-up of its chain too) -> look name.
const SKILLS := {
	&"heavens_verdict": &"faith_pillar",
	&"last_rites": &"faith_pillar",
	&"sunfall": &"faith_pillar",
	&"seraphs_wrath": &"faith_pillar",
	&"judgment_day": &"faith_pillar",
	&"judgment_day_second": &"faith_pillar",
	&"judgment_day_second_last": &"faith_pillar",
	&"triune_pillars": &"faith_pillar",
	&"triune_pillars_second": &"faith_pillar",
	&"triune_pillars_third": &"faith_pillar",
	&"sanctuary": &"faith_sanctum",
	&"hallowed_circle": &"faith_sanctum",
	&"sanctum_circle": &"faith_sanctum",
	&"temple_of_dawn": &"faith_sanctum",
	&"rapture": &"faith_sanctum",
	&"sacred_flames": &"faith_blaze",
	&"holy_inferno": &"faith_blaze",
	&"pyre": &"faith_blaze",
	&"hammer_of_dawn": &"faith_descend",
	&"buddhas_palm": &"faith_descend",
	&"heavens_gate": &"faith_heavens",
	&"heavens_thunder": &"faith_heavens",
	&"rain_of_light": &"faith_heavens",
	&"angelic_descent": &"faith_wings",
	&"seraphs_descent": &"faith_wings",
	&"host_of_angels": &"faith_wheel",
	&"choir_of_halos": &"faith_wheel",
	&"nirvana_wheel": &"faith_wheel",
	&"exorcism": &"faith_nova",
	&"hymn_of_dawn": &"faith_nova",
	&"sanctuary_of_light": &"faith_nova",
	&"last_crusade": &"faith_nova",
	&"divine_intervention": &"faith_divine",
	&"divine_resurrection": &"faith_divine",
	&"requiem_of_light": &"faith_divine",
	&"revelation": &"faith_divine",
}
