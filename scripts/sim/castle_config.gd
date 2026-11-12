class_name CastleConfig
extends Resource
## The castle's numbers (docs/design/castle.md, The castle step 1; all Proposed): the three goods, the eight buildings
## with their costs and effects by level, production, storage, and the rules that cap them. Written by
## tools/gen_castle_config.py into data/kingdom/castle_config.tres. Level arrays are indexed by level (0 = not built)
## except the costs, whose index 0 is the price of reaching level 1.

## The Kingdom's goods besides gold, in display order.
const GOODS: Array[StringName] = [&"food", &"timber", &"stone"]
const KEEP := &"keep"
## The buildings in display order.
const BUILDINGS: Array[StringName] = [&"keep", &"farm", &"lumber_camp", &"quarry", &"storehouse", &"barracks", &"walls", &"watchtower"]
const MAX_LEVEL := 10

## building id -> {name, timber: [10], stone: [10], gold: [10]}: the price of reaching level 1 to 10.
@export var buildings: Dictionary = {}
## Keep level L needs Kingdom level this (index L; index 0 unused).
@export var keep_kingdom_level: Array = []
## good -> production an hour by the level of the building that makes it (farm: food, lumber camp: timber, quarry: stone).
@export var production: Dictionary = {}
## What each good holds by Storehouse level (index 0 is a new Kingdom's).
@export var storage: Array = []
## What a Kingdom has the first time its production settles.
@export var starting_goods: Dictionary = {}
## Walls: gate strength percent added per level.
@export var gate_percent_per_level := 8
## Barracks: one soldier level per this many building levels, and gold price percent taken off per level.
@export var barracks_levels_per_soldier_level := 2
@export var barracks_gold_percent_per_level := 3
## Watchtower: wall archers by level.
@export var watchtower_archers: Array = []
## Food a soldier of each kind costs to hire.
@export var food_to_hire: Dictionary = {}
## Goods carts (a chest brings one home): per good, units per monster level at depth 100%, the percent of that by the
## chest's depth (index 1 to 4, index 0 unused), and the most one report may add (a server clamps a client's claim).
@export var cart_per_level: Dictionary = {}
@export var cart_depth_percent: Array = []
@export var cart_cap: Dictionary = {}
## Sworn fighters per member and the level a character needs to be sworn.
@export var sworn_limit := 2
@export var sworn_min_level := 10


## The building that makes `good` (&"" for none).
static func producer_of(good: StringName) -> StringName:
	match good:
		&"food": return &"farm"
		&"timber": return &"lumber_camp"
		&"stone": return &"quarry"
	return &""


func has_building(id: StringName) -> bool:
	return buildings.has(str(id))


func name_of(id: StringName) -> String:
	return str(Dictionary(buildings.get(str(id), {})).get("name", str(id)))


## What reaching `level` (1 to 10) of building `id` costs in `good` (&"timber", &"stone" or &"gold").
func cost_of(id: StringName, level: int, good: StringName) -> int:
	if level < 1 or level > MAX_LEVEL or not has_building(id):
		return 0
	var costs: Array = Dictionary(buildings[str(id)]).get(str(good), [])
	return int(costs[level - 1]) if level - 1 < costs.size() else 0


## The Kingdom level the Keep needs to reach `level`.
func keep_needs(level: int) -> int:
	return int(keep_kingdom_level[clampi(level, 0, keep_kingdom_level.size() - 1)]) if not keep_kingdom_level.is_empty() else 1


## Units of `good` made an hour with its producer at `level`.
func production_at(good: StringName, level: int) -> int:
	var by_level: Array = production.get(str(good), [])
	return int(by_level[clampi(level, 0, by_level.size() - 1)]) if not by_level.is_empty() else 0


## What each good holds with the Storehouse at `level`.
func storage_at(level: int) -> int:
	return int(storage[clampi(level, 0, storage.size() - 1)]) if not storage.is_empty() else 0


func archers_at(level: int) -> int:
	return int(watchtower_archers[clampi(level, 0, watchtower_archers.size() - 1)]) if not watchtower_archers.is_empty() else 0


func food_of(kind: StringName) -> int:
	return int(food_to_hire.get(str(kind), 0))


## The cart a chest of `depth` (1 to 4) at monster level `monster_level` brings home: {good: amount}.
func cart_for(monster_level: int, depth: int) -> Dictionary:
	var pct := int(cart_depth_percent[clampi(depth, 0, cart_depth_percent.size() - 1)]) if not cart_depth_percent.is_empty() else 100
	var out := {}
	for good in GOODS:
		var n: int = int(cart_per_level.get(str(good), 0)) * maxi(monster_level, 1) * pct / 100
		if n > 0:
			out[str(good)] = n
	return out


## `cart` with every good clamped to the cap (what a report may add).
func clamp_cart(cart: Dictionary) -> Dictionary:
	var out := {}
	for good in GOODS:
		var n := clampi(int(cart.get(str(good), 0)), 0, int(cart_cap.get(str(good), 0)))
		if n > 0:
			out[str(good)] = n
	return out
