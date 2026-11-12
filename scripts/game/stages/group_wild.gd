extends RefCounted
## The wild group of Skill stages (stage every Skill, 2026-11-12): the stages of the Druid and Monk Skills, the
## Neutral body Skills and the trophy Skills (race, boss and deed) and transformations without an archetype.
## Only the agent building this group edits this file; read by SuperStages, the registry. See stages/README.md.

## Look name -> stage file, e.g. &"spires": preload("res://scripts/game/stages/spires_stage.gd").
const STAGES := {}

## Skill id (every follow-up of its chain too) -> look name, e.g. &"stone_spikes": &"spires". Ids are unique
## across every group and EffectLooks.super_stages (tests/test_super_stages.gd fails on a duplicate).
const SKILLS := {}
