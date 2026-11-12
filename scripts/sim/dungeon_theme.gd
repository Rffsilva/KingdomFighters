class_name DungeonTheme
extends Resource
## A dungeon theme: its race, the shape of its maps and its four levels. All
## sizes are in tiles unless stated (data/dungeons/themes/<theme>.tres).

@export var id := &"crypt"
@export var name := "Crypt"
## The race of the enemies: units are `<race>_<rank>` (e.g. goblin_grunt).
@export var race := &"goblin"
## The bosses of the optional boss room: one is picked per dungeon.
@export var bosses: Array[StringName] = []
@export var levels: Array[DungeonLevel] = []
## The floors of the dungeon, first to last: the `DungeonLevel` number each one plays.
## Clearing a floor opens the next; the last floor ends with the boss. Floor 1 ends with an
## Elite, floor 2 with a Fighter (level 1 of the theme, ending in a Champion, is no floor).
@export var floor_levels: Array[int] = [2, 3, 4]
## Champions (Proposed 2026-11-12, Ricardo: QA had 2 to 3 Champions kill a level 1 Barbarian
## twice): on a floor before `champion_from_floor`, at a monster level under
## `champion_min_monster_level`, the Champions of a room are Grunts instead (the Deep is left alone).
@export var champion_from_floor := 2
@export var champion_min_monster_level := 3
## The character levels this dungeon should be cleared within (min, max), shown by the Gatekeeper.
@export var recommended_levels := Vector2i(1, 10)
## What the Gatekeeper says about each level (shown on his menu), level 1 first.
@export var gatekeeper_lines: Array[String] = []

## Pixels per tile in the sim.
@export var tile_size := 64
## The rooms hang on a lattice of cells, one room per cell; the lattice is
## `cells` wide and tall and each cell is `cell_size` tiles. A room is at
## least `room_margin` tiles from its cell's edge, so corridors of other
## rooms never touch it.
@export var cells := Vector2i(4, 3)
@export var cell_size := Vector2i(22, 18)
@export var room_margin := 3
@export var room_size_min := Vector2i(9, 7)
@export var room_size_max := Vector2i(16, 12)
## The chest room and the boss room are bigger.
@export var big_room_size_min := Vector2i(13, 10)
@export var corridor_width := 3
## Floor tiles in the main path from the start to the chest, at least.
@export var min_path_rooms := 5
## How many rooms a dungeon has, start and chest rooms included.
@export var rooms_min := 8
@export var rooms_max := 12
## Chance (percent) of a corridor between two touching rooms that aren't
## linked yet (a loop). The start, chest and boss rooms never take one.
@export var loop_percent := 25
## Walls are drawn this many tiles thick around the floor.
@export var wall_thickness := 2

## Kind of an ordinary room: kind -> weight (combat, ambush, trap, rest).
@export var room_kind_weights := {&"combat": 55, &"ambush": 15, &"trap": 20, &"rest": 10}
@export var max_rest_rooms := 1
## Enemies in a room, before the party bonus: kind -> [min, max].
@export var enemies_per_room := {&"combat": [2, 4], &"ambush": [3, 5], &"trap": [2, 3], &"mini_boss": [2, 3]}
## Extra enemies per extra player, in percent of the room's enemies.
@export var party_extra_percent := 35
## Enemy level relative to the dungeon's monster level: rank -> offset (the fighter matches
## the monster level).
@export var rank_level_offset := {&"grunt": -2, &"champion": 0, &"elite": 2, &"fighter": 0, &"boss": 3}

## A mini-boss drops a burst of gold coins when it dies: how many (min, max),
## and what each is worth: `coin_value_base` plus `coin_value_per_level` per
## level of the mini-boss. Walk over a coin to take it; the gold goes to the
## whole party.
@export var mini_boss_coins := Vector2i(8, 12)
@export var coin_value_base := 5
@export var coin_value_per_level := 1
## Potions a mini-boss always drops as well (docs/design/loot-drops.md).
@export var mini_boss_potions := 2

## The boss room's boss drops a bigger burst the same way: coins (min, max)
## each worth `coin_value_base` plus `coin_value_per_level` per level of the
## boss, and potions that always drop. **Proposed**.
@export var boss_coins := Vector2i(24, 32)
@export var boss_potions := 4

## Spike traps in a trap room: how many rows of them, the frames of a cycle
## and how many of those they are up.
@export var trap_rows := Vector2i(2, 3)
@export var trap_period := 120
@export var trap_up_frames := 40
## What spikes that are up take off a fighter standing on them, in percent of
## its Health, and the frames before the same fighter can be hurt again.
@export var trap_damage_percent := 12
@export var trap_hit_gap_ticks := 45

## How close a player must stand to open their chest.
@export var chest_reach_px := 90

## The enemies' level is kept between 1 and this.
@export var max_enemy_level := 30


## The theme's level with this number, or null.
func level_data(number: int) -> DungeonLevel:
	for l in levels:
		if l.level == number:
			return l
	return null


## 1 when dungeon level `number` ends with a named race Fighter guarding the
## chests (its death opens them), else 0: the chest then adds a Fighter's rolls
## (ChestConfig.fighter_*).
func fighters_guarding(number: int) -> int:
	var l := level_data(number)
	return 1 if l != null and not l.boss_room and l.end_rank == &"fighter" else 0


## The Gatekeeper's line for dungeon level `number`, or "".
func gatekeeper_line(number: int) -> String:
	return gatekeeper_lines[number - 1] if number >= 1 and number <= gatekeeper_lines.size() else ""


## How many floors the dungeon has.
func floor_count() -> int:
	return floor_levels.size()


## The `DungeonLevel` number floor `number` (1 to floor_count) plays, or 0.
func level_of_floor(number: int) -> int:
	return floor_levels[number - 1] if number >= 1 and number <= floor_levels.size() else 0


## Whether a Champion on level `number` at `monster_level` is a Grunt instead.
func champions_held_back(number: int, monster_level: int) -> bool:
	var floor_number := floor_of_level(number)
	return floor_number >= 1 and floor_number < champion_from_floor and monster_level < champion_min_monster_level


## The floor that plays level `number`, or 0 when no floor does.
func floor_of_level(number: int) -> int:
	return floor_levels.find(number) + 1
