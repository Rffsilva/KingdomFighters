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
## The estate's outbuildings in display order (docs/design/castle-management.md, section 3).
const OUTBUILDINGS: Array[StringName] = [&"mill", &"sawmill", &"stonemason", &"granary", &"market", &"stables", &"workshop", &"infirmary"]
const MAX_OUT_LEVEL := 5
## The courtyard's stops as buildings (section 4), in display order, five levels each.
const YARD: Array[StringName] = [&"forge", &"vault", &"training_yard", &"school_of_arms", &"library", &"dice_table"]
const MAX_YARD_LEVEL := 5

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
## Build time (castle management, section 1), in seconds: a castle building by the level reached (index L, 0 to 10), an
## outbuilding by its level (index L, 0 to 5). 0 is at once.
@export var castle_seconds: Array = []
@export var outbuilding_seconds: Array = []
## Orders waiting behind the crew's, the Keep level of the second crew, the seconds a chest takes off the running order for
## each point of its depth, and the most depth one report may claim (a server clamps a client's claim).
@export var queue_size := 3
@export var second_crew_keep := 8
@export var chest_seconds_per_depth := 600
@export var chest_depth_cap := 40
## Calling an order off: the percent of its price that returns once it has started (before, all of it).
@export var cancel_running_refund_percent := 50
## Ages (section 2): each Age's name and the Keep level it begins at; the Keep level each estate plot opens at; an
## outbuilding of level L needs Keep `keep_per_out_level` x L.
@export var age_names: Array = []
@export var age_keep: Array = []
@export var plot_keep: Array = []
@export var keep_per_out_level := 2
## The estate (section 3): outbuilding id -> {name, percent: the percent each level gives}; the price of reaching level
## 1 to 5 ({timber, stone, gold}: index 0 is level 1); the share of its goods a cleared plot returns.
@export var outbuildings: Dictionary = {}
@export var outbuilding_cost: Dictionary = {}
@export var clear_refund_percent := 50
## The Market: by Market level (index 0 unused) the units given and the units got of another good, and the units one swap
## moves at a time (rates multiply by it).
@export var market_give: Array = []
@export var market_get: Array = []
@export var market_batch := 10
## The most the Infirmary and the passive tree's field surgeons bring back of the fallen of a won siege, in percent.
@export var fallen_cap_percent := 50
## The courtyard buildings (section 4): id -> {name, stop (the NPC it upgrades), perk: tenths of a percent each level above 1
## gives, or Bank slots for the Vault}; the price of reaching level 2 to 5 ({timber, stone, gold}: index 0 is level 2); the
## most a building and a passive tree rank may take off or add to one thing together, in percent.
@export var yard_buildings: Dictionary = {}
@export var yard_cost: Dictionary = {}
@export var perk_cap_percent := 50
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


# --- Build time, Ages and the estate (docs/design/castle-management.md) ---

## Seconds building castle level `level` takes before the Workshop (0: at once).
func castle_build_seconds(level: int) -> int:
	return int(castle_seconds[clampi(level, 0, castle_seconds.size() - 1)]) if not castle_seconds.is_empty() else 0


## Seconds an outbuilding's level `level` takes before the Workshop (0: at once).
func out_build_seconds(level: int) -> int:
	return int(outbuilding_seconds[clampi(level, 0, outbuilding_seconds.size() - 1)]) if not outbuilding_seconds.is_empty() else 0


## The crews a Keep of `keep` level has.
func crews_at(keep: int) -> int:
	return 2 if keep >= second_crew_keep else 1


## The Age (1 to 3) a Keep of `keep` level is in.
func age_of(keep: int) -> int:
	var age := 1
	for k in age_keep.size():
		if keep >= int(age_keep[k]):
			age = k + 1
	return age


func age_name(age: int) -> String:
	return str(age_names[clampi(age - 1, 0, age_names.size() - 1)]) if not age_names.is_empty() else ""


func plots() -> int:
	return plot_keep.size()


## The Keep level estate plot `plot` (0 to 5) opens at.
func plot_needs(plot: int) -> int:
	return int(plot_keep[plot]) if plot >= 0 and plot < plot_keep.size() else 1 << 20


## The Keep level an outbuilding of level `level` needs.
func out_needs(level: int) -> int:
	return keep_per_out_level * level


func has_outbuilding(id: StringName) -> bool:
	return outbuildings.has(str(id))


func out_name(id: StringName) -> String:
	return str(Dictionary(outbuildings.get(str(id), {})).get("name", str(id)))


## The percent each level of outbuilding `id` gives.
func out_percent_per_level(id: StringName) -> int:
	return int(Dictionary(outbuildings.get(str(id), {})).get("percent", 0))


## What reaching outbuilding level `level` (1 to 5) costs in `good` (&"timber", &"stone" or &"gold").
func out_cost(level: int, good: StringName) -> int:
	if level < 1 or level > MAX_OUT_LEVEL:
		return 0
	var costs: Array = outbuilding_cost.get(str(good), [])
	return int(costs[level - 1]) if level - 1 < costs.size() else 0


## The Market's rate at `level` (1 to 5): {give, get} units, {0, 0} with no Market.
func swap_rate(level: int) -> Dictionary:
	if level < 1 or market_give.is_empty():
		return {"give": 0, "get": 0}
	var k := clampi(level, 1, market_give.size() - 1)
	return {"give": int(market_give[k]), "get": int(market_get[k])}


# --- The courtyard's buildings (docs/design/castle-management.md, section 4) ---

func has_yard(id: StringName) -> bool:
	return yard_buildings.has(str(id))


func yard_name(id: StringName) -> String:
	return str(Dictionary(yard_buildings.get(str(id), {})).get("name", str(id)))


## The NPC the building upgrades.
func yard_stop(id: StringName) -> String:
	return str(Dictionary(yard_buildings.get(str(id), {})).get("stop", ""))


## What each level above 1 gives: tenths of a percent (Bank slots for the Vault).
func yard_perk_per_level(id: StringName) -> int:
	return int(Dictionary(yard_buildings.get(str(id), {})).get("perk", 0))


## What reaching yard level `level` (2 to 5) costs in `good` (&"timber", &"stone" or &"gold").
func yard_level_cost(level: int, good: StringName) -> int:
	if level < 2 or level > MAX_YARD_LEVEL:
		return 0
	var costs: Array = yard_cost.get(str(good), [])
	return int(costs[level - 2]) if level - 2 < costs.size() else 0


## Seconds yard level `level` takes before the Workshop: an outbuilding's times.
func yard_build_seconds(level: int) -> int:
	return out_build_seconds(level)


## The Keep level yard level `level` needs.
func yard_needs(level: int) -> int:
	return keep_per_out_level * level
