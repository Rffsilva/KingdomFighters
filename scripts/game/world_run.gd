class_name WorldRun
extends RefCounted
## One outing into the Open World, as the courtyard's gate sets it up (docs/design/open-world.md): the region,
## the seed that makes its map and the monsters' level. One button, "Go": the region that suits the character
## (the Scrapmoor for levels 1 to 5), a new seed, the monster level the character's own level clamped into the
## region's band. The scene (world.gd) plays `current`.

const REGIONS: Array[WorldRegion] = [preload("res://data/world/regions/scrapmoor.tres")]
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


func make_map(party_size := 1) -> WorldMap:
	return WorldGenerator.generate(region, seed_value, party_size, monster_level)
