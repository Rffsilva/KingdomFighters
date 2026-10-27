class_name PenOptions
extends RefCounted
## The Kingdom courtyard's training pen settings (the courtyard menu's Training
## pen page): what the dummy is (how it fights, its race, unit type and level),
## the character's infinite Stamina and Mana, the Super gauge, and whether the
## attacks' hitboxes are drawn. The same limit tests as the Training Room, with
## the character's own build. Applied when the courtyard builds its sim.

const TrainingRoom := preload("res://scripts/game/training_room.gd")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const BRIGAND: FighterStats = preload("res://data/fighters/brigand.tres")

enum Behavior { STANDING, INTERVAL, FULL_AI }
const BEHAVIOR_NAMES := ["Standing", "Attacks every 2 s", "Full AI (Brigand)"]
## The unit types the pen offers: a plain Fighter, Grunt, Champion, Elite.
const UNIT_COUNT := 4
## Ticks between the interval dummy's attacks.
const INTERVAL_TICKS := 120
enum SuperMode { EMPTY, FULL, INFINITE }
const SUPER_MODE_NAMES := ["Empty", "Full", "Infinite"]

var behavior := Behavior.STANDING
## Indexes into TrainingRoom.RACES and TrainingRoom.UNITS.
var race := 0
var unit := 0
var level := 1
var infinite_stamina := false
var infinite_mana := false
var super_mode := SuperMode.FULL
var show_hitboxes := false


func race_name() -> String:
	return TrainingRoom.RACES[race].display_name


func unit_name() -> String:
	return TrainingRoom.UNIT_NAMES[unit]


## The dummy: a plain one by default, else the chosen race and unit type
## (soldiers wear their own gear).
func make_dummy() -> FighterStats:
	var stats: FighterStats = (BRIGAND if behavior == Behavior.FULL_AI else DUMMY).with_race(
		TrainingRoom.RACES[race], TrainingRoom.UNITS[unit]).equipped_as_soldier()
	stats.level = level
	if behavior != Behavior.FULL_AI:
		stats.ai_attack_interval = INTERVAL_TICKS if behavior == Behavior.INTERVAL else 0
	return stats


## Puts the character's options on the player (fighter 0) and fills the
## Super gauges.
func apply(sim: CombatSim) -> void:
	var player := sim.fighters[0].stats
	player.infinite_stamina = infinite_stamina
	player.infinite_mana = infinite_mana
	player.infinite_super = super_mode == SuperMode.INFINITE
	for f in sim.fighters:
		f.super_milli = 0 if super_mode == SuperMode.EMPTY else sim.super_max_milli(f)


## Steps an option by `step` through `count` values, wrapping around.
static func cycle(value: int, step: int, count: int) -> int:
	return posmod(value + step, count)
