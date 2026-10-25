class_name DungeonRun
extends RefCounted
## One descent, as the Gatekeeper sets it up: the dungeon, its level (the
## layout and which monsters appear), the monsters' level, the seed that makes
## its map and who goes. The courtyard hands it to the dungeon
## scene through `current`.

## The dungeons the Gatekeeper offers.
const THEMES: Array[DungeonTheme] = [preload("res://data/dungeons/themes/crypt.tres"),
	preload("res://data/dungeons/themes/graveyard.tres")]
## A dungeon takes at most this many players.
const MAX_PARTY := DungeonGenerator.MAX_PLAYERS

## The difficulties a run can be played on: only Easy for now (Medium and
## Hardcore are designed, see experience.md; the user said Easy only, 2026-10-25).
const OPEN_MODES: Array[int] = [ChestConfig.Difficulty.EASY]
const MODE_NAMES := ["Easy", "Medium", "Hardcore"]

## The run the dungeon scene plays next, set by whoever starts it.
static var current: DungeonRun

var theme: DungeonTheme
var level := 1
## How strong the monsters are (the party's average level unless the players
## changed it).
var monster_level := 1
var seed_value := 1
## A ChestConfig.Difficulty, one of OPEN_MODES: it multiplies the XP and sets the chest's rolls.
var mode := ChestConfig.Difficulty.EASY
## Who goes: {name, level}, the first being this player.
var party: Array[Dictionary] = []
## A co-op descent of the Online room: its game and session (null alone).
var online: OnlineDescent
## An online descent has this many seats (chests) whoever is in them; 0 for
## one per player.
var seats := 0
## The size of the party the dungeon was made for (how many monsters), when it
## isn't the party now: a player who joins a run in progress.
var made_for := 0


func _init(dungeon: DungeonTheme, dungeon_level: int, dungeon_seed: int, members: Array[Dictionary],
		monsters_level := 0) -> void:
	theme = dungeon
	level = dungeon_level
	seed_value = dungeon_seed
	party = members
	monster_level = monsters_level if monsters_level > 0 else party_level()


## A new seed for every descent (1 to 999999, easy to read out).
static func random_seed() -> int:
	return randi() % 999999 + 1


## The seed everyone gets on day `day` (days since 1970, UTC): 1 to 999999,
## the same for every player that day, so friends can compare the same dungeon.
static func daily_seed(day: int) -> int:
	return (day * 7919 + 104729) * 2654435 % 999983 + 1


## Today's daily seed.
static func todays_seed() -> int:
	return daily_seed(int(Time.get_unix_time_from_system()) / 86400)


## The party's average level: what the Gatekeeper suggests for the monsters.
func party_level() -> int:
	return average_level(party)


static func average_level(members: Array[Dictionary]) -> int:
	var levels := []
	for m in members:
		levels.append(m.level)
	return XpRules.suggested_monster_level(levels, max_level())


## The dungeon's map for this run.
func make_map() -> DungeonMap:
	return DungeonGenerator.generate(theme, level, seed_value, made_for if made_for > 0 else party.size(),
		monster_level, seats)


## The highest level a monster (or a player) can have.
static func max_level() -> int:
	return StatRules.new().max_level
