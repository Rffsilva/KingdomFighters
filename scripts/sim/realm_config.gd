class_name RealmConfig
extends Resource
## The realm map's numbers (docs/specs realm-map-step-1; all Proposed): 36 territories in six lands, the home site on
## the rim, pay, chests and the land limit. Written by tools/gen_realm_map.py into
## data/kingdom/realm_config.tres.

const CAPITAL := "capital"
const TERRITORIES_PER_LAND := 6

## The six lands in the order of the Open World lands, and each land's race.
@export var lands: Array = []
@export var land_races: Array = []
@export var map_size := Vector2i(1600, 900)
## One per territory, index = id: {id, land, kind, pos: Vector2i, neighbours: [ids], threat: 1 to 5}.
@export var territories: Array = []
## The Kingdom's castle on the rim, and the territories it touches.
@export var home_pos := Vector2i.ZERO
@export var home_touches: Array = []
## Gold an hour of a plain territory, and the percent of it by kind (default 100).
@export var pay_per_hour := 25
@export var pay_percent: Dictionary = {}
## Hours of pay a territory's chest holds.
@export var chest_hours := 24
## A Kingdom may hold this plus its Keep level.
@export var land_limit_base := 2
## The news log keeps this many entries.
@export var news_lines := 30


func territory_count() -> int:
	return territories.size()


func territory(id: int) -> Dictionary:
	if id < 0 or id >= territories.size():
		return {}
	return territories[id]


func kind_of(id: int) -> String:
	return str(territory(id).get("kind", ""))


func land_of(id: int) -> String:
	return str(territory(id).get("land", ""))


## The race that holds `id` until a Kingdom takes it.
func race_of(id: int) -> String:
	var i := lands.find(land_of(id))
	return "" if i < 0 else str(land_races[i])


func neighbours_of(id: int) -> Array:
	return territory(id).get("neighbours", [])


func threat_of(id: int) -> int:
	return int(territory(id).get("threat", 1))


func is_capital(id: int) -> bool:
	return kind_of(id) == CAPITAL


## Gold an hour the territory `id` pays.
func pay_of(id: int) -> int:
	return pay_per_hour * int(pay_percent.get(kind_of(id), 100)) / 100


func chest_cap(id: int) -> int:
	return pay_of(id) * chest_hours


func land_limit(keep_level: int) -> int:
	return land_limit_base + maxi(keep_level, 0)

@export_group("Attack")
## An attack not settled within this many seconds ends as lost.
@export var attack_timeout := 1800
## The defenders of a territory by its threat (index = threat - 1): their level, soldiers, wall and watchtower levels.
@export var defender_level: Array[int] = [4, 9, 15, 22, 30]
@export var defender_soldiers: Array[int] = [8, 12, 18, 24, 32]
@export var defender_walls: Array[int] = [0, 1, 1, 2, 3]
@export var defender_watchtower: Array[int] = [0, 0, 1, 1, 2]


func _by_threat(list: Array[int], id: int) -> int:
	if list.is_empty():
		return 0
	return list[clampi(threat_of(id) - 1, 0, list.size() - 1)]


## What the race defends `id` with: {race, threat, level, soldiers, leaders: [], walls, watchtower}.
func defender_kit(id: int) -> Dictionary:
	return {"race": race_of(id), "threat": threat_of(id), "level": _by_threat(defender_level, id),
		"soldiers": _by_threat(defender_soldiers, id), "leaders": [], "walls": _by_threat(defender_walls, id),
		"watchtower": _by_threat(defender_watchtower, id)}
