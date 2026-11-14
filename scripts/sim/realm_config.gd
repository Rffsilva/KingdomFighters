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


@export_group("Step 2")
## Upgrade tracks (docs/specs realm-map-step-2): levels 0 to max_track_level per held territory, capped by the Keep.
@export var max_track_level := 5
## Cost of reaching level 1 of each track by good ("gold", "timber", "stone", "food"), and the percent each next
## level costs of the one before (like the castle's growth).
@export var track_base: Dictionary = {
	"yield": {"gold": 500, "timber": 40},
	"fort": {"gold": 400, "timber": 60, "stone": 40},
	"garrison": {"gold": 300, "food": 30}}
@export var track_growth_percent: Dictionary = {"yield": 115, "fort": 140, "garrison": 140}
## Yield: percent of the base pay added per level, a governor's percent of the base, extra gold an hour per level by
## kind, and the goods (and "renown") an hour per level by kind.
@export var yield_percent_per_level := 40
@export var governor_percent := 10
@export var yield_extra_gold: Dictionary = {"market_town": 10, "capital": 25}
@export var yield_goods_per_level: Dictionary = {
	"farmland": {"food": 3}, "forest": {"timber": 3}, "hills": {"stone": 3}, "shrine": {"renown": 1}}
## Garrison: soldiers living in the territory by level (index = level).
@export var garrison_soldiers: Array[int] = [0, 4, 8, 12, 16, 20]
## Hold: start, daily gain, gain for a beaten raid, loss for a lost raid, the most.
@export var hold_start := 60
@export var hold_per_day := 10
@export var hold_beaten := 25
@export var hold_lost := 34
@export var hold_max := 100
## Raids: announced this many hours ahead, one a day announced in the first raid_window_hours of a day, none on land
## taken within raid_grace_hours; a played defence not settled within defence_timeout seconds counts as lost; a long
## absence replays at most replay_days days.
@export var raid_notice_hours := 8
@export var raid_window_hours := 16
@export var raid_grace_hours := 24
@export var defence_timeout := 1800
@export var replay_days := 60
## A raid's strength by threat (index = threat - 1), and the raiders of a played defence: level and soldiers by threat.
@export var raid_strength: Array[int] = [8, 16, 24, 32, 40]
@export var raid_level: Array[int] = [4, 9, 15, 22, 30]
@export var raid_soldiers: Array[int] = [8, 12, 18, 24, 32]
## Defence points: per Fort level, per Garrison level, a governor. Fort N and Garrison N must always beat threat N.
@export var defence_per_fort := 8
@export var defence_per_garrison := 6
@export var defence_governor := 10


func _at(list: Array[int], index: int) -> int:
	return 0 if list.is_empty() else list[clampi(index, 0, list.size() - 1)]


## What reaching `level` of `track` costs: {good: amount} (only goods above 0), {} outside 1 to max_track_level.
func track_cost(track: String, level: int) -> Dictionary:
	var out := {}
	if level < 1 or level > max_track_level or not track_base.has(track):
		return out
	var pct := int(track_growth_percent.get(track, 100))
	var base: Dictionary = track_base[track]
	for good in base:
		var v := int(base[good])
		for i in level - 1:
			v = v * pct / 100
		if v > 0:
			out[str(good)] = v
	return out


## Gold an hour territory `id` pays with its Yield at `yield_level` and a governor or not.
func pay_with(id: int, yield_level: int, governed: bool) -> int:
	var lv := clampi(yield_level, 0, max_track_level)
	var percent := 100 + yield_percent_per_level * lv + (governor_percent if governed else 0)
	return pay_of(id) * percent / 100 + int(yield_extra_gold.get(kind_of(id), 0)) * lv


## Goods an hour ({food|timber|stone|renown: n}) territory `id` makes at Yield `yield_level`.
func yield_goods(id: int, yield_level: int) -> Dictionary:
	var out := {}
	var per: Dictionary = yield_goods_per_level.get(kind_of(id), {})
	if yield_level < 1:
		return out
	for good in per:
		out[str(good)] = int(per[good]) * yield_level
	return out


func garrison_of(level: int) -> int:
	return _at(garrison_soldiers, level)


func strength_of(threat: int) -> int:
	return _at(raid_strength, threat - 1)


## The defence points of a territory with these levels.
func defence_of(fort: int, garrison: int, governed: bool) -> int:
	return defence_per_fort * fort + defence_per_garrison * garrison + (defence_governor if governed else 0)


## The raiders of a played defence at `threat` from `race`: {race, threat, level, soldiers}.
func raid_kit(threat: int, race: String) -> Dictionary:
	return {"race": race, "threat": threat, "level": _at(raid_level, threat - 1), "soldiers": _at(raid_soldiers, threat - 1)}
