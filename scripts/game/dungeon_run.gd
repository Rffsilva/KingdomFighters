class_name DungeonRun
extends RefCounted
## One descent, as the Gatekeeper sets it up: the dungeon, its level (the
## layout and which monsters appear), the monsters' level, the seed that makes
## its map and who goes. The courtyard hands it to the dungeon
## scene through `current`.

## The dungeons the Gatekeeper offers.
const THEMES: Array[DungeonTheme] = [preload("res://data/dungeons/themes/crypt.tres"),
	preload("res://data/dungeons/themes/graveyard.tres"),
	preload("res://data/dungeons/themes/warcamp.tres"), preload("res://data/dungeons/themes/troll_caverns.tres"),
	preload("res://data/dungeons/themes/ember_forge.tres"), preload("res://data/dungeons/themes/dragons_roost.tres")]
## A dungeon takes at most this many players.
const MAX_PARTY := DungeonGenerator.MAX_PLAYERS

## The difficulties a run can be played on: only Easy for now (Medium and
## Hardcore are designed, see experience.md; the user said Easy only, 2026-10-25).
const OPEN_MODES: Array[int] = [ChestConfig.Difficulty.EASY]
const MODE_NAMES := ["Easy", "Medium", "Hardcore"]

## The run the dungeon scene plays next, set by whoever starts it.
static var current: DungeonRun

## The land of the Open World this dungeon was entered from (its mouth): leaving a solo run goes back out there.
var return_zone: WorldRegion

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


## Whether dungeon `index` (in THEMES) is open to `sheet`: the first always, each next one once
## the previous dungeon's last floor (its boss) is cleared. No sheet: everything is open.
static func dungeon_open(sheet: CharacterSheet, index: int) -> bool:
	if sheet == null or index <= 0:
		return true
	var before := THEMES[index - 1]
	return sheet.floors_cleared(before.id) >= before.floor_count()


## Whether floor `number` of dungeon `index` is open to `sheet`: the dungeon is, and every
## floor before it is cleared.
static func floor_open(sheet: CharacterSheet, index: int, number: int) -> bool:
	if number < 1 or number > THEMES[index].floor_count() or not dungeon_open(sheet, index):
		return false
	return sheet == null or number <= sheet.floors_cleared(THEMES[index].id) + 1


## The highest floor of dungeon `index` open to `sheet` (what the Gatekeeper preselects); 1 with no sheet.
static func highest_open_floor(sheet: CharacterSheet, index: int) -> int:
	if sheet == null or not dungeon_open(sheet, index):
		return 1
	return clampi(sheet.floors_cleared(THEMES[index].id) + 1, 1, THEMES[index].floor_count())


## The floor this run plays (1 to the dungeon's floor count; 0 for a level no floor plays).
func floor_number() -> int:
	return theme.floor_of_level(level)


## Writes the clear of this run's floor on `sheet`. Returns whether it opened something new.
func record_clear(sheet: CharacterSheet) -> bool:
	return floor_number() > 0 and sheet.record_clear(theme.id, floor_number())


## The dungeon's map for this run.
func make_map() -> DungeonMap:
	return DungeonGenerator.generate(theme, level, seed_value, made_for if made_for > 0 else party.size(),
		monster_level, seats)


## The highest level a monster (or a player) can have.
static func max_level() -> int:
	return StatRules.new().max_level
