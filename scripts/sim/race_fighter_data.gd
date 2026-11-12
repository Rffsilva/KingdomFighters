class_name RaceFighterData
extends Resource
## One named Fighter of a race (docs/design/races.md, Race Fighters): an AI
## fighter built like a player, from an archetype, who grows with the monster
## level. Its gear, Skills and upgrades at a level come from RaceFighters.build
## and RaceFighterRules; this is who the Fighter is. Written by
## tools/gen_race_fighters.py (data/race_fighters/<race>/<id>.tres).

@export var id: StringName
## The race id (data/races/<race>.tres).
@export var race: StringName
## The archetype it fights as (data/archetypes/<archetype>.tres): its stat,
## its gear and its Skill pool.
@export var archetype: StringName
@export var display_name := ""
## The epithet shown under the name, "the Ratcatcher".
@export var epithet := ""
## Who they are, in a few lines: shown on the Glossary and in the Gatekeeper.
@export_multiline var bio := ""

@export_group("Look")
## Art only (the sim never reads it). The head and hair pieces it wears are
## the race's head_<face> / hair_<hair> (art/human/<race>/, made by
## tools/lowpoly/fighter_looks.py; 0 is the race's plain one). The colors
## replace the race's (RaceLook) where their alpha is above 0.
@export_range(0, 4) var face := 0
@export_range(0, 4) var hair := 0
@export var skin_color := Color(0, 0, 0, 0)
@export var eye_color := Color(0, 0, 0, 0)
@export var hair_color := Color(0, 0, 0, 0)
@export var clothes_color := Color(0, 0, 0, 0)
## War paint and tattoos on the head (the mark layer).
@export var mark_color := Color(0, 0, 0, 0)
## The armor dye (Appearance.ARMOR_DYE_NAMES; 0 keeps the armor's colors).
@export_range(0, 10) var armor_dye := 0
## A dye color of its own (the creator's Custom color, 2026-11-12): used in place of `armor_dye` when its alpha is
## above 0.
@export var armor_dye_color := Color(0, 0, 0, 0)
## The line it says when it wakes: shown on its name card.
@export var intro := ""

@export_group("Gear")
## The weapon family of the main hand and of the off hand (the tier 2 weapon's
## id, WeaponData.family_id), worn at the tier its level has earned. Empty
## off hand: two hands on one weapon, or nothing.
@export var main_family: StringName
@export var off_family: StringName
## The Combo ender and the Unique it plays out of its family's move set (0 is the family's own;
## docs/design/weapon-customization.md). Fixed here so a Fighter always fights the same way.
@export_range(0, 2) var ender_pick := 0
@export_range(0, 2) var unique_pick := 0
## Where its stat points go, in percent in CharacterSheet.STAT_KEYS order
## (Strength, Intelligence, Dexterity, Spirit, Speed, Carry Weight, Health); they
## add up to 100. A shorter list (the files from before the Health stat) counts 0 for the rest.
@export var stat_weights: Array[int] = [0, 0, 0, 0, 0, 0, 0]
## The gems in its weapon and in each piece of armor, by AttributeData id, filled
## into the slots its rarity has, in order, round again.
@export var weapon_attributes: Array[StringName] = []
@export var armor_attributes: Array[StringName] = []

@export_group("Skills")
## The Skills it learns, in the order it learns them (RaceFighterRules.*_levels
## say at which monster level). It fights with the newest 2 Specials and the
## newest Super. `ultimates` are its 2-bar Supers (the old Ultimates, skill
## rework 2): learned, never equipped.
@export var specials: Array[ActionData] = []
@export var supers: Array[ActionData] = []
@export var ultimates: Array[ActionData] = []
## Its path through every Skill's upgrade tree ("a1m": tier I a, tier II a1,
## Mutation a1m), one node a tier it has reached.
@export var upgrade_path := "a1m"
