class_name WorldRun
extends RefCounted
## One outing into the Open World, as the courtyard's gate sets it up (docs/design/open-world.md): the region,
## the seed that makes its map and the monsters' level. One button, "Go": the region that suits the character
## (the Scrapmoor for levels 1 to 5), a new seed, the monster level the character's own level clamped into the
## region's band. The scene (world.gd) plays `current`.

## Every region of the Open World, zones and god arenas, in the order of the Online setup's region number
## (WorldGame.REGION_*): a zone's `arena` is the region its braziers' gate opens. A new region goes at the end.
const ALL: Array[WorldRegion] = [
	preload("res://data/world/regions/scrapmoor.tres"),
	preload("res://data/world/regions/hoard_arena.tres"),
	preload("res://data/world/regions/barrowfields.tres"),
	preload("res://data/world/regions/hollow_arena.tres"),
	preload("res://data/world/regions/ember_marches.tres"),
	preload("res://data/world/regions/ember_arena.tres"),
	preload("res://data/world/regions/warcamp.tres"),
	preload("res://data/world/regions/warcamp_arena.tres"),
	preload("res://data/world/regions/cinderspine.tres"),
	preload("res://data/world/regions/sky_roost.tres"),
	preload("res://data/world/regions/deepmoss.tres"),
	preload("res://data/world/regions/ulgrim_arena.tres"),
]
## The zones in ALL (the regions without a god): the first is the Scrapmoor.
static var REGIONS: Array[WorldRegion] = _zones()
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


static func _zones() -> Array[WorldRegion]:
	var out: Array[WorldRegion] = []
	for r in ALL:
		if r.god == null:
			out.append(r)
	return out


## The zone that suits a character of `level`: the last whose band begins at or below it.
static func zone_for(level: int) -> WorldRegion:
	var pick: WorldRegion = REGIONS[0]
	for r in REGIONS:
		if r.levels.x <= level and r.levels.x >= pick.levels.x:
			pick = r
	return pick


## The zones in the order of their levels (the gate's land picker shows them so).
static func zones_by_level() -> Array[WorldRegion]:
	var out: Array[WorldRegion] = REGIONS.duplicate()
	out.sort_custom(func(a: WorldRegion, b: WorldRegion): return a.levels.x < b.levels.x)
	return out


## Whether a character of `level` may walk out to `zone`: from the first level of its band, so the monsters
## (their level is the character's, clamped into the band) are never above the character.
static func is_open(zone: WorldRegion, level: int) -> bool:
	return zone != null and zone.god == null and zone.levels.x <= level


## The zones open to `sheet`, in the order of their levels. Never empty: the first land is always open.
static func open_zones(sheet: CharacterSheet) -> Array[WorldRegion]:
	var level := sheet.level if sheet != null else 1
	var out: Array[WorldRegion] = []
	for zone in zones_by_level():
		if is_open(zone, level) or out.is_empty():
			out.append(zone)
	return out


## The zone with `id`, null when there is none.
static func zone_by_id(id: StringName) -> WorldRegion:
	for zone in REGIONS:
		if zone.id == id:
			return zone
	return null


## Whether the character has beaten the god of `zone`.
static func god_beaten(sheet: CharacterSheet, zone: WorldRegion) -> bool:
	if sheet == null or zone == null or zone.arena == null or zone.arena.god == null:
		return false
	return int(sheet.quest_flags.get(boss_flag(zone.arena.god.id), 0)) > 0


## The place of `world_region` in ALL: the region number the Online setup carries.
static func index_of(world_region: WorldRegion) -> int:
	return ALL.find(world_region)


## How many field bosses (every land) the character has beaten.
static func bosses_beaten(sheet: CharacterSheet) -> int:
	var n := 0
	for r in REGIONS:
		n += beaten_of(sheet, r).size()
	return n


## How many gods the character has beaten.
static func gods_beaten(sheet: CharacterSheet) -> int:
	var n := 0
	if sheet == null:
		return n
	for r in ALL:
		if r.god != null and int(sheet.quest_flags.get(boss_flag(r.god.id), 0)) > 0:
			n += 1
	return n


## The outing "Go" starts for `sheet`: into `zone` when the gate's picker (WorldGate) named one that is open to
## the character, else into the zone that suits its level.
static func go(sheet: CharacterSheet, zone: WorldRegion = null) -> WorldRun:
	var level := sheet.level if sheet != null else 1
	var to := zone if is_open(zone, level) else zone_for(level)
	return WorldRun.new(to, DungeonRun.random_seed(), level)


## The Race Fighter `id`'s name for a line.
static func fighter_name(id: StringName) -> String:
	var data := RaceFighters.find(id)
	return data.display_name if data != null and data.display_name != "" else String(id).capitalize()


## Waypoints (open-world.md section 3.3): walking out into a land writes its outpost's waypoint on the sheet
## (`world_seen_<land>`) and the land as the last one used (`world_last`, the zone's place in REGIONS plus one), so
## the gate's picker opens on it again in the next session. Two plain quest flags: no new sheet field.
static func note_visit(sheet: CharacterSheet, zone: WorldRegion) -> void:
	if sheet == null or zone == null or zone.god != null:
		return
	sheet.quest_flags["world_seen_%s" % zone.id] = 1
	sheet.quest_flags["world_last"] = REGIONS.find(zone) + 1


## Whether the character has been to `zone` (its waypoint is on the sheet).
static func seen(sheet: CharacterSheet, zone: WorldRegion) -> bool:
	return sheet != null and zone != null and int(sheet.quest_flags.get("world_seen_%s" % zone.id, 0)) > 0


## The land the character walked out into last, null if none.
static func last_zone(sheet: CharacterSheet) -> WorldRegion:
	var n := int(sheet.quest_flags.get("world_last", 0)) if sheet != null else 0
	return REGIONS[n - 1] if n >= 1 and n <= REGIONS.size() else null


## The sheet flag that says boss `id` of the region was beaten (set once, kept on the character).
static func boss_flag(id: StringName) -> String:
	return "world_boss_%s" % id


## What a field boss is called in lines: its unit's name, or a shorter one.
const SHORT_NAMES := {&"fenwick": "Old Fenwick", &"gutrot": "Gutrot the Cart Baron"}


static func boss_name(world_region: WorldRegion, id: StringName) -> String:
	if SHORT_NAMES.has(id):
		return SHORT_NAMES[id]
	var path := "res://data/units/%s%s.tres" % [world_region.unit_prefix, id]
	var unit = load(path) if ResourceLoader.exists(path) else null
	return unit.display_name if unit != null else String(id).capitalize()


## The title a character carries: that of the last god (in the order of ALL) they have beaten, "" if none or no
## title is set. A god's flag is `boss_flag(god.id)`, set when it falls.
static func title_of(sheet: CharacterSheet) -> String:
	if sheet == null:
		return ""
	var out := ""
	for r in ALL:
		if r.god != null and r.god.title != "" and int(sheet.quest_flags.get(boss_flag(r.god.id), 0)) > 0:
			out = r.god.title
	return out


## The field bosses of `world_region` the character has beaten.
static func beaten_of(sheet: CharacterSheet, world_region: WorldRegion) -> Array[StringName]:
	var out: Array[StringName] = []
	if sheet == null:
		return out
	for id in world_region.boss_camps:
		if int(sheet.quest_flags.get(boss_flag(id), 0)) > 0:
			out.append(id)
	return out


## The outing into the god's arena of `zone` (the gate of the braziers, once all four burn); the character's zone
## when none is named.
static func god_run(sheet: CharacterSheet, zone: WorldRegion = null) -> WorldRun:
	var level := sheet.level if sheet != null else 1
	var from := zone if zone != null else zone_for(level)
	return WorldRun.new(from.arena, DungeonRun.random_seed(), level)


func make_map(party_size := 1, sheet: CharacterSheet = null) -> WorldMap:
	if region.god != null:
		return WorldGenerator.generate_arena(region, seed_value, party_size, monster_level)
	var map := WorldGenerator.generate(region, seed_value, party_size, monster_level)
	map.beaten = beaten_of(sheet, region)
	return map
