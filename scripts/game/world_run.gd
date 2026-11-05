class_name WorldRun
extends RefCounted
## One outing into the Open World, as the courtyard's gate sets it up (docs/design/open-world.md): the region,
## the seed that makes its map and the monsters' level. One button, "Go": the region that suits the character
## (the Scrapmoor for levels 1 to 5), a new seed, the monster level the character's own level clamped into the
## region's band. The scene (world.gd) plays `current`.

const REGIONS: Array[WorldRegion] = [preload("res://data/world/regions/scrapmoor.tres")]
const ARENA: WorldRegion = preload("res://data/world/regions/hoard_arena.tres")
const SCENE := "res://scenes/world.tscn"

static var current: WorldRun

var region: WorldRegion
var seed_value := 1
var monster_level := 1


func _init(world_region: WorldRegion, map_seed: int, level: int) -> void:
	region = world_region
	seed_value = map_seed
	monster_level = clampi(level, world_region.levels.x, world_region.levels.y)


## The outing "Go" starts for `sheet`.
static func go(sheet: CharacterSheet) -> WorldRun:
	return WorldRun.new(REGIONS[0], DungeonRun.random_seed(), sheet.level if sheet != null else 1)


## The sheet flag that says boss `id` of the region was beaten (set once, kept on the character).
static func boss_flag(id: StringName) -> String:
	return "world_boss_%s" % id


## The field bosses of `world_region` the character has beaten.
static func beaten_of(sheet: CharacterSheet, world_region: WorldRegion) -> Array[StringName]:
	var out: Array[StringName] = []
	if sheet == null:
		return out
	for id in world_region.boss_camps:
		if int(sheet.quest_flags.get(boss_flag(id), 0)) > 0:
			out.append(id)
	return out


## The outing into the god's arena (the Hoard Gate, once all four braziers burn).
static func god_run(sheet: CharacterSheet) -> WorldRun:
	return WorldRun.new(ARENA, DungeonRun.random_seed(), sheet.level if sheet != null else 1)


func make_map(party_size := 1, sheet: CharacterSheet = null) -> WorldMap:
	if region.god != null:
		return WorldGenerator.generate_arena(region, seed_value, party_size, monster_level)
	var map := WorldGenerator.generate(region, seed_value, party_size, monster_level)
	map.beaten = beaten_of(sheet, region)
	return map
