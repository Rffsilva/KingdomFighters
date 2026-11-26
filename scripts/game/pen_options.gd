class_name PenOptions
extends RefCounted
## The Kingdom courtyard's training pen settings (the courtyard menu's Training
## pen page): what the dummy is (how it fights, its race, unit type and level),
## the character's infinite Stamina and ready Specials, the Super gauge, and whether the
## attacks' hitboxes are drawn. The same limit tests as the Training Room, with
## the character's own build. Applied when the courtyard builds its sim.

const TrainingRoom := preload("res://scripts/game/training_room.gd")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const BRIGAND: FighterStats = preload("res://data/fighters/brigand.tres")

enum Behavior { STANDING, INTERVAL, FULL_AI }
const BEHAVIOR_NAMES := ["Standing", "Attacks every 2 s", "Full AI (Brigand)"]
## The unit types the pen offers: all of TrainingRoom.UNITS (a Fighter, Grunt, Champion, Elite, then the bosses
## and what they call).
const UNIT_COUNT := 16
const DROP_NAMES := ["Off", "By unit", "Mini-boss"]
## Ticks between the interval dummy's attacks.
const INTERVAL_TICKS := 120
enum SuperMode { EMPTY, FULL, INFINITE }
const SUPER_MODE_NAMES := ["Empty", "Full", "Infinite"]

var behavior := Behavior.STANDING
## Indexes into TrainingRoom.RACES and TrainingRoom.UNITS.
var race := 0
var unit := 0
var level := 1
## 0 the unit's own weapon, then an index into TrainingRoom.SOLDIER_WEAPONS plus 1.
var weapon := 0
## What the dummy drops (TrainingRoom.DropMode): nothing, what its unit type drops, or a mini-boss's burst.
var drops := TrainingRoom.DropMode.OFF
## Step the pen one frame at a time with the Step one frame control (Period on the keyboard).
var frame_by_frame := false
var infinite_stamina := false
var infinite_specials := false
var super_mode := SuperMode.FULL
var show_hitboxes := false


func race_name() -> String:
	return TrainingRoom.RACES[race].display_name


func unit_name() -> String:
	return TrainingRoom.UNIT_NAMES[unit]


func weapon_name() -> String:
	return "Unit's own" if weapon == 0 else TrainingRoom.SOLDIER_WEAPONS[weapon - 1].display_name


## Whether the dummy is a boss (it calls soldiers: TrainingRoom.reinforce).
func is_boss() -> bool:
	var u: UnitData = TrainingRoom.UNITS[unit]
	return u != null and u.category == UnitData.Category.BOSS


## The pen's sim config: the courtyard's, with no drops on the floor unless the pen asks for them.
func config_for(config: SimConfig) -> SimConfig:
	if drops == TrainingRoom.DropMode.OFF:
		config.loot = null
	return config


## The dummy: a plain one by default, else the chosen race and unit type
## (soldiers wear their own gear).
func make_dummy() -> FighterStats:
	var stats: FighterStats = (BRIGAND if behavior == Behavior.FULL_AI else DUMMY).with_race(
		TrainingRoom.RACES[race], TrainingRoom.UNITS[unit]).equipped_as_soldier()
	stats.level = level
	if is_boss():
		stats.team = TrainingRoom.BOSS_TEAM
	if weapon > 0:
		stats.weapon = TrainingRoom.SOLDIER_WEAPONS[weapon - 1]
		stats.off_hand = null
	if drops == TrainingRoom.DropMode.MINI_BOSS:
		stats.drop_coins = TrainingRoom.MINI_BOSS_COINS
		stats.coin_value = TrainingRoom.MINI_BOSS_COIN_VALUE
		stats.drop_potions = TrainingRoom.MINI_BOSS_POTIONS
	if behavior != Behavior.FULL_AI:
		stats.ai_attack_interval = INTERVAL_TICKS if behavior == Behavior.INTERVAL else 0
	return stats


## Puts the character's options on the player (fighter 0) and fills the
## Super gauges.
func apply(sim: CombatSim) -> void:
	var player := sim.fighters[0].stats
	player.infinite_stamina = infinite_stamina
	player.infinite_specials = infinite_specials
	player.infinite_super = super_mode == SuperMode.INFINITE
	for f in sim.fighters:
		f.super_milli = 0 if super_mode == SuperMode.EMPTY else sim.super_max_milli(f)


## Steps an option by `step` through `count` values, wrapping around.
static func cycle(value: int, step: int, count: int) -> int:
	return posmod(value + step, count)
