extends RefCounted
## The arcane group of Skill stages (stage every Skill, 2026-11-12): the stages of the Wizard and Scholar Skills.
## Only the agent building this group edits this file; read by SuperStages, the registry. See stages/README.md.
## The plan (every Super, the picture its name promises, its look): docs/content/skill-stages.md. Shared parts:
## stages/arcane_parts.gd (ArcaneStage).

## Look name -> stage file.
const STAGES := {
	&"arcane_summon": preload("res://scripts/game/stages/arcane_summon_stage.gd"),
	&"arcane_orbit": preload("res://scripts/game/stages/arcane_orbit_stage.gd"),
	&"arcane_clock": preload("res://scripts/game/stages/arcane_clock_stage.gd"),
	&"arcane_weather": preload("res://scripts/game/stages/arcane_weather_stage.gd"),
	&"arcane_fire": preload("res://scripts/game/stages/arcane_fire_stage.gd"),
	&"arcane_meteor": preload("res://scripts/game/stages/arcane_meteor_stage.gd"),
	&"arcane_beam": preload("res://scripts/game/stages/arcane_beam_stage.gd"),
	&"arcane_vortex": preload("res://scripts/game/stages/arcane_vortex_stage.gd"),
	&"arcane_ascend": preload("res://scripts/game/stages/arcane_ascend_stage.gd"),
	&"arcane_mirror": preload("res://scripts/game/stages/arcane_mirror_stage.gd"),
	&"arcane_seal": preload("res://scripts/game/stages/arcane_seal_stage.gd"),
	&"arcane_litany": preload("res://scripts/game/stages/arcane_litany_stage.gd"),
}

## Skill id (every follow-up of its chain too) -> look name. Ids are unique across every group and
## EffectLooks.super_stages (tests/test_super_stages.gd fails on a duplicate).
const SKILLS := {
	# Summons: a gate on the floor, beasts leap out.
	&"apocalypse_dragon": &"arcane_summon",
	&"infinite_library": &"arcane_summon",
	&"owl_parliament": &"arcane_summon",
	&"owl_parliament_court": &"arcane_summon",
	&"spirit_menagerie_night": &"arcane_summon",
	&"spirit_menagerie": &"arcane_summon",
	&"call_of_the_pack": &"arcane_summon",
	&"moon_and_claw": &"arcane_summon",
	&"raven_storm": &"arcane_summon",
	&"hydra_venom": &"arcane_summon",
	&"frost_wyrm": &"arcane_summon",
	&"summoning_circle": &"arcane_summon",
	# Wheels round the caster.
	&"star_familiars": &"arcane_orbit",
	&"storm_halo": &"arcane_orbit",
	&"wisp_choir": &"arcane_orbit",
	&"tempest_of_thorns": &"arcane_orbit",
	&"living_library": &"arcane_orbit",
	&"living_library_owl": &"arcane_orbit",
	&"omniscience": &"arcane_orbit",
	&"omniscience_word": &"arcane_orbit",
	# Clocks, weathers, fires, meteors.
	&"frozen_hour": &"arcane_clock",
	&"stop_the_clock": &"arcane_clock",
	&"blizzard": &"arcane_weather",
	&"hurricane": &"arcane_weather",
	&"moonless_night": &"arcane_weather",
	&"sea_of_flames": &"arcane_fire",
	&"fire_carpet": &"arcane_fire",
	&"meteor": &"arcane_meteor",
	&"grand_meteor": &"arcane_meteor",
	# Shots down the line.
	&"hyperbeam": &"arcane_beam",
	&"prismatic_ray": &"arcane_beam",
	&"thousand_verses": &"arcane_beam",
	&"arcane_barrage": &"arcane_beam",
	&"arcane_barrage_second": &"arcane_beam",
	&"arcane_barrage_third": &"arcane_beam",
	# Whirls round the caster.
	&"singularity": &"arcane_vortex",
	&"singularity_burst": &"arcane_vortex",
	&"arcane_tempest": &"arcane_vortex",
	&"arcane_storm": &"arcane_vortex",
	# Buffs and forms.
	&"archon": &"arcane_ascend",
	&"living_grimoire": &"arcane_ascend",
	&"archmage": &"arcane_ascend",
	&"time_slip": &"arcane_ascend",
	&"scripture": &"arcane_ascend",
	&"mirror_step": &"arcane_mirror",
	# Seals at range, and the litany.
	&"forbidden_chapter": &"arcane_seal",
	&"sigil_of_judgment": &"arcane_seal",
	&"apocrypha": &"arcane_seal",
	&"bullet_hell": &"arcane_seal",
	&"binding_litany": &"arcane_litany",
	&"binding_litany_amen": &"arcane_litany",
}

## Skill id (a chain's head) -> its variant: what sets its silhouette apart from the others of its look. Read
## by ArcaneStage.variant_of; the keys each stage reads are listed at the top of its file.
const VARIANTS := {
	&"apocalypse_dragon": {"gate": &"circle", "beasts": [&"dragon"], "size": 1.6},
	&"infinite_library": {"gate": &"book", "beasts": [&"owl", &"owl", &"owl"], "extra": [&"shelves"]},
	&"owl_parliament": {"gate": &"book", "beasts": [&"owl", &"owl"], "extra": [&"perch"]},
	&"owl_parliament_court": {"gate": &"book", "beasts": [&"owl", &"owl"], "extra": [&"bench"]},
	&"spirit_menagerie_night": {"gate": &"night", "beasts": [&"bear", &"cat"], "extra": [&"lanterns"], "size": 1.25},
	&"spirit_menagerie": {"gate": &"grove", "beasts": [&"bear", &"wolf"], "extra": [&"trees"]},
	&"call_of_the_pack": {"gate": &"grove", "beasts": [&"wolf", &"wolf"], "extra": []},
	&"moon_and_claw": {"gate": &"grove", "beasts": [&"cat", &"wolf"], "extra": [&"moon"]},
	&"raven_storm": {"gate": &"night", "beasts": [&"raven", &"raven", &"raven", &"raven"], "size": 0.7},
	&"hydra_venom": {"gate": &"rift", "beasts": [&"serpent", &"serpent", &"serpent"]},
	&"frost_wyrm": {"gate": &"rift", "beasts": [&"serpent"], "size": 1.7},
	&"summoning_circle": {"gate": &"circle", "beasts": [&"phoenix", &"raven"]},
	&"star_familiars": {"motif": &"star", "count": 7},
	&"storm_halo": {"motif": &"storm", "count": 8, "rings": 2},
	&"wisp_choir": {"motif": &"note", "count": 6},
	&"tempest_of_thorns": {"motif": &"thorn", "count": 8},
	&"living_library": {"motif": &"page", "count": 5},
	&"omniscience": {"motif": &"eye", "count": 6},
	&"frozen_hour": {"kind": &"ice"},
	&"stop_the_clock": {"kind": &"page"},
	&"blizzard": {"kind": &"snow"},
	&"hurricane": {"kind": &"funnel"},
	&"moonless_night": {"kind": &"dark"},
	&"sea_of_flames": {"kind": &"sea"},
	&"fire_carpet": {"kind": &"carpet"},
	&"meteor": {"grand": false},
	&"grand_meteor": {"grand": true},
	&"hyperbeam": {"kind": &"hyper"},
	&"prismatic_ray": {"kind": &"prism"},
	&"thousand_verses": {"kind": &"verses"},
	&"arcane_barrage": {"kind": &"barrage"},
	&"singularity": {"kind": &"hole"},
	&"arcane_tempest": {"kind": &"blades"},
	&"arcane_storm": {"kind": &"runes"},
	&"archon": {"kind": &"archon"},
	&"living_grimoire": {"kind": &"grimoire"},
	&"archmage": {"kind": &"archmage"},
	&"time_slip": {"kind": &"slip"},
	&"scripture": {"kind": &"scripture"},
	&"forbidden_chapter": {"kind": &"chains"},
	&"sigil_of_judgment": {"kind": &"sword"},
	&"apocrypha": {"kind": &"wings"},
	&"bullet_hell": {"kind": &"card"},
}
