extends RefCounted
## The hunt group of Skill stages (stage every Skill, 2026-11-12): the stages of the Ranger and Assassin Skills.
## Only the agent building this group edits this file; read by SuperStages, the registry. See stages/README.md.
## Every stage here extends HuntStage (hunt_parts.gd), which reads VARIANTS. The plan: PLAN_hunt.md.

## Look name -> stage file, e.g. &"spires": preload("res://scripts/game/stages/spires_stage.gd").
const STAGES := {
	&"hunt_skyfall": preload("res://scripts/game/stages/hunt_skyfall_stage.gd"),
	&"hunt_frost": preload("res://scripts/game/stages/hunt_frost_stage.gd"),
	&"hunt_eclipse": preload("res://scripts/game/stages/hunt_eclipse_stage.gd"),
	&"hunt_ring_rain": preload("res://scripts/game/stages/hunt_ring_rain_stage.gd"),
	&"hunt_aimed": preload("res://scripts/game/stages/hunt_aimed_stage.gd"),
	&"hunt_salvo": preload("res://scripts/game/stages/hunt_salvo_stage.gd"),
	&"hunt_bind": preload("res://scripts/game/stages/hunt_bind_stage.gd"),
}

## Skill id (every follow-up of its chain too) -> look name, e.g. &"stone_spikes": &"spires". Ids are unique
## across every group and EffectLooks.super_stages (tests/test_super_stages.gd fails on a duplicate).
const SKILLS := {
	&"arrow_eclipse": &"hunt_skyfall",
	&"arrow_storm": &"hunt_skyfall",
	&"storm_of_arrows": &"hunt_skyfall",
	&"rain_of_spears": &"hunt_skyfall",
	&"hunt_of_the_beasts": &"hunt_skyfall",
	&"absolute_zero": &"hunt_frost",
	&"eclipse": &"hunt_eclipse",
	&"hunters_moon": &"hunt_ring_rain",
	&"death_from_above": &"hunt_ring_rain",
	&"needle_rain": &"hunt_ring_rain",
	&"deadeye": &"hunt_aimed",
	&"perfect_kill": &"hunt_aimed",
	&"ballista_shot": &"hunt_aimed",
	&"gale_arrow": &"hunt_aimed",
	&"bolt_storm": &"hunt_salvo",
	&"twin_fangs": &"hunt_salvo",
	&"twin_fangs_second": &"hunt_salvo",
	&"hunters_verdict": &"hunt_salvo",
	&"hunters_verdict_kick": &"hunt_salvo",
	&"wolf_pack_volley": &"hunt_salvo",
	&"hail_of_knives": &"hunt_salvo",
	&"chain_of_heaven": &"hunt_bind",
	&"hunting_wires": &"hunt_bind",
	&"lion_tamer": &"hunt_bind",
	&"lion_tamer_slam": &"hunt_bind",
	&"net_and_trident": &"hunt_bind",
	&"net_and_trident_javelin": &"hunt_bind",
	&"rain_of_hooks": &"hunt_bind",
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
	&"hunters_moon": {"kind": &"moon", "per_hit": 6},
	&"death_from_above": {"kind": &"axes", "per_hit": 5},
	&"needle_rain": {"kind": &"needles", "per_hit": 8},
	&"deadeye": {"kind": &"eye"},
	&"perfect_kill": {"kind": &"bullseye"},
	&"ballista_shot": {"kind": &"ballista"},
	&"gale_arrow": {"kind": &"gale"},
	&"bolt_storm": {"kind": &"crossbow"},
	&"twin_fangs": {"kind": &"fangs"},
	&"hunters_verdict": {"kind": &"verdict"},
	&"wolf_pack_volley": {"kind": &"wolves"},
	&"hail_of_knives": {"kind": &"hail"},
	&"chain_of_heaven": {"kind": &"heaven"},
	&"hunting_wires": {"kind": &"wires"},
	&"lion_tamer": {"kind": &"tamer"},
	&"net_and_trident": {"kind": &"trident"},
	&"rain_of_hooks": {"kind": &"hooks"},
}
