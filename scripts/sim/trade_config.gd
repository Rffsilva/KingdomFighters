class_name TradeConfig
extends Resource
## The trades' numbers (docs/design/trades.md, Trades step 1; all Proposed): the yards, the stroke cycle, what a stroke
## pays and how the pay grows with the trade's level, a work party and a clean stroke, the timer shift, trade XP and the
## server's clamp. Written by tools/gen_trade_config.py into data/kingdom/trade_config.tres. Integer math only: pay is
## counted in thousandths (millionths) so a small stroke still adds up (KingdomState keeps the remainder).

const FIELD_HAND := &"field_hand"
const BUILDER := &"builder"
const COOK := &"cook"
const ANGLER := &"angler"
const MERCHANT := &"merchant"
const ARMOURER := &"armourer"
const SMITH := &"smith"
const TRADES: Array[StringName] = [FIELD_HAND, BUILDER, COOK, ANGLER, MERCHANT, ARMOURER, SMITH]
## Trades step 3: the pond (Food at the Farm's level 1 rate), the market stall (gold into the treasury) and the armourer's bench
## (siege kits); they are in `extra_yards`, not `yards` (the four field and build yards stay four).
const POND := &"work_pond"
const STALL := &"work_stall"
## Trades step 4: the forge (tempered steel for the Celestial Blacksmith's free Recut).
const BENCH := &"work_bench"
const FORGE := &"work_forge"
const EXTRA_YARDS: Array[StringName] = [&"work_pond", &"work_stall", &"work_bench", &"work_forge"]
## Trades step 2: the hearth in the great hall (a yard of the cook, not in `yards`: the four field and build yards stay
## four), the long table's spot, and the dishes in the order the cook picks them.
const HEARTH := &"hearth"
const FEAST := &"feast"
const DISHES: Array[StringName] = [&"stew", &"pie", &"roast", &"honey_cake"]
## The work yards in display order: the spots of the courtyard.
const YARDS: Array[StringName] = [&"work_farm", &"work_lumber", &"work_quarry", &"work_build"]
const BUILD_YARD := &"work_build"

## yard id -> {name, trade, good ("" for the builder's)}.
@export var yards: Dictionary = {}
## Trades step 3: yard id -> {name, trade, good} for the pond, the stall and the bench.
@export var extra_yards: Dictionary = {}
## Seconds one stroke cycle takes, and the window (milliseconds) a second press counts as clean in.
@export var stroke_seconds := 2
@export var clean_window_ms := 500
## A clean stroke pays this percent; each trade level above 1 adds `level_percent`, each other member at the yard in the
## last `party_window_seconds` adds `party_percent` (all linear, added together).
@export var clean_percent := 150
@export var level_percent := 5
@export var party_percent := 20
@export var party_window_seconds := 60
## Field work: ten minutes of clean-free strokes pay one chest's cart of the good, of depth `field_cart_depth`, at the yard's
## building level (a building at level 0 pays as level 1).
@export var field_minutes := 10
@export var field_cart_depth := 2
## Hammering takes this percent of the time worked off the running order (200: 10 minutes of hammering, 20 off).
@export var build_percent := 200
## Renown an hour of work pays (about an hour of level 30 dungeon play: tools/pacing_sim.gd, the Deep's Depth 1 pays
## 47,628 a clear and a 12 minute clock allows five, taken a little under).
@export var renown_per_hour := 200000
## Trade XP a stroke gives, the XP step (level L needs step x L x (L - 1) / 2 in all), the highest level.
@export var xp_per_stroke := 1
@export var level_xp_step := 150
@export var max_level := 20
## The timer shift ("leave a hand"): the percent of the hands-on rate it pays and the most seconds it runs.
@export var shift_percent := 10
@export var shift_max_seconds := 28800
## Reports and the server's clamp: the game sends a batch every `report_seconds`; the server lets a member claim at most
## `max_strokes_per_second` for the seconds since the last report (never more than `max_report_seconds` of them).
@export var report_seconds := 20
@export var max_strokes_per_second := 1
@export var max_report_seconds := 120
## Reports closer together than this many seconds are one work session (one ledger line).
@export var session_gap_seconds := 120
## The week of the "This week" page, in seconds.
@export var week_seconds := 604800
## The Cook (Trades step 2): a pot is `pot_strokes` plain strokes and takes the Food `pot_food_minutes` of field work at the
## Farm gather; a feast is `servings` servings, at most `table_max` wait on the table; a dish's effect is `dish_percent`.
@export var pot_strokes := 60
@export var pot_food_minutes := 4
@export var servings := 4
@export var table_max := 3
## Dish id -> {name, level (the cook's level that opens it), kind ("gold", "cart", "xp", "renown"), percent}.
@export var dishes: Dictionary = {}
## The Merchant: gold an hour of hands-on work, and more for each market town the Kingdom holds (a capital counts as two).
@export var merchant_base_per_hour := 600
@export var merchant_per_town_per_hour := 600
## The Armourer: a kit is `kit_minutes` of plain strokes and costs what `kit_cost_minutes` of Lumber and Quarry work gather;
## at most `siege_kit_cap` wait; the next siege uses them all, each adding `kit_gate_percent` to a defence's gate and
## `kit_archer_percent` to the Kingdom's archers' damage.
@export var kit_minutes := 10
@export var kit_cost_minutes := 5
@export var siege_kit_cap := 3
@export var kit_gate_percent := 10
@export var kit_archer_percent := 10
## The Smith (step 4): a tempered steel is `temper_minutes` of plain strokes and costs what `temper_cost_minutes` of Lumber and
## Quarry work gather; at most `tempered_cap` wait; the Celestial Blacksmith spends one on a free Recut.
@export var temper_minutes := 10
@export var temper_cost_minutes := 5
@export var tempered_cap := 5


func has_yard(yard: StringName) -> bool:
	return yards.has(str(yard)) or extra_yards.has(str(yard)) or yard == HEARTH


func trade_of(yard: StringName) -> StringName:
	if yard == HEARTH:
		return COOK
	if extra_yards.has(str(yard)):
		return StringName(str(Dictionary(extra_yards[str(yard)]).get("trade", "")))
	return StringName(str(Dictionary(yards.get(str(yard), {})).get("trade", "")))


## The good a field yard brings (&"" for the builder's).
func good_of(yard: StringName) -> StringName:
	if yard == POND:
		return &"food"
	return StringName(str(Dictionary(yards.get(str(yard), {})).get("good", "")))


func name_of(yard: StringName) -> String:
	if yard == HEARTH:
		return "The hearth"
	if extra_yards.has(str(yard)):
		return str(Dictionary(extra_yards[str(yard)]).get("name", str(yard)))
	return str(Dictionary(yards.get(str(yard), {})).get("name", str(yard)))


## Strokes in an hour of hands-on work.
func strokes_per_hour() -> int:
	return 3600 / maxi(stroke_seconds, 1)


## Units of `good` one chest's cart holds for a yard whose building is at `building_level` (0 pays as level 1).
func field_cart(good: StringName, building_level: int, castle: CastleConfig) -> int:
	var depth_pct := int(castle.cart_depth_percent[clampi(field_cart_depth, 0, castle.cart_depth_percent.size() - 1)]) if not castle.cart_depth_percent.is_empty() else 100
	return int(castle.cart_per_level.get(str(good), 0)) * maxi(building_level, 1) * depth_pct / 100


## Plain strokes that pay one cart.
func strokes_per_cart() -> int:
	return maxi(field_minutes * 60 / maxi(stroke_seconds, 1), 1)


## Millionths of `good` one plain stroke pays (for a preview; the pay itself divides last, see KingdomState.work_stroke).
func good_micro(good: StringName, building_level: int, castle: CastleConfig) -> int:
	return field_cart(good, building_level, castle) * 1000000 / strokes_per_cart()


## Millionths of a second one plain stroke of hammering takes off the order.
func seconds_micro() -> int:
	return stroke_seconds * build_percent * 10000


## Millionths of Renown a plain stroke pays.
func renown_micro() -> int:
	return renown_per_hour * 1000000 / maxi(strokes_per_hour(), 1)


## The percent every pay is multiplied by: trade level `level` (1 to max) and `others` friends at the yard.
func multiplier(level: int, others: int) -> int:
	return 100 + level_percent * (clampi(level, 1, max_level) - 1) + party_percent * maxi(others, 0)


## XP a trade needs in all to be at `level`.
func xp_for(level: int) -> int:
	var l := clampi(level, 1, max_level)
	return level_xp_step * l * (l - 1) / 2


func level_of(xp: int) -> int:
	var level := 1
	while level < max_level and xp >= xp_for(level + 1):
		level += 1
	return level


## (XP into the level, XP the level needs); at the highest level both are the last step.
func progress(xp: int) -> Vector2i:
	var level := level_of(xp)
	if level >= max_level:
		return Vector2i(level_xp_step * (max_level - 1), level_xp_step * (max_level - 1))
	return Vector2i(xp - xp_for(level), xp_for(level + 1) - xp_for(level))


# --- The Cook (Trades step 2) ---

## Millionths of Food one pot takes at a Farm of `farm_level`: what `pot_food_minutes` of field work gathers.
func pot_food_micro(farm_level: int, castle: CastleConfig) -> int:
	return field_cart(&"food", farm_level, castle) * pot_food_minutes * 1000000 / maxi(field_minutes, 1)


## The fill a full pot holds, in the units work_stroke's scale counts (a plain stroke at level 1 is 1,000,000).
func pot_full() -> int:
	return pot_strokes * 1000000


func dish_known(dish: StringName) -> bool:
	return dishes.has(str(dish))


## The cook's level that opens `dish` (99 for an unknown one).
func dish_level(dish: StringName) -> int:
	return int(Dictionary(dishes.get(str(dish), {})).get("level", 99))


func dish_name(dish: StringName) -> String:
	return str(Dictionary(dishes.get(str(dish), {})).get("name", str(dish)))


## What the dish adds: "gold", "cart", "xp" or "renown" ("" for an unknown one).
func dish_kind(dish: StringName) -> String:
	return str(Dictionary(dishes.get(str(dish), {})).get("kind", ""))


func dish_percent(dish: StringName) -> int:
	return int(Dictionary(dishes.get(str(dish), {})).get("percent", 0))


## The dishes a cook of `level` may pick, in order.
func dishes_open(level: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for d in DISHES:
		if dish_level(d) <= level:
			out.append(d)
	return out


# --- Trades step 3: the Angler, the Merchant and the Armourer ---

## Millionths of gold a plain stroke of the Merchant pays with `towns` market towns held (a capital counts as 2 of them).
func gold_micro(towns: int) -> int:
	return (merchant_base_per_hour + merchant_per_town_per_hour * maxi(towns, 0)) * 1000000 / maxi(strokes_per_hour(), 1)


## Millionths of `good` (timber or stone) one siege kit costs at a camp of `level` (0 pays as 1): what `kit_cost_minutes` of
## field work gathers.
func kit_cost_micro(good: StringName, level: int, castle: CastleConfig) -> int:
	return field_cart(good, level, castle) * kit_cost_minutes * 1000000 / maxi(field_minutes, 1)


## The fill a kit holds in work_stroke's scale (a plain stroke at level 1 is 1,000,000).
func kit_full() -> int:
	return kit_minutes * 60 / maxi(stroke_seconds, 1) * 1000000


## The percent more a defence's gate holds with `kits` waiting, and the percent more the Kingdom's archers hit.
func kits_gate(kits: int) -> int:
	return kit_gate_percent * clampi(kits, 0, siege_kit_cap)


func kits_archers(kits: int) -> int:
	return kit_archer_percent * clampi(kits, 0, siege_kit_cap)


# --- Trades step 4: the Smith ---

## Millionths of `good` one tempered steel costs at a camp of `level` (0 pays as 1).
func temper_cost_micro(good: StringName, level: int, castle: CastleConfig) -> int:
	return field_cart(good, level, castle) * temper_cost_minutes * 1000000 / maxi(field_minutes, 1)


## The fill a steel holds in work_stroke's scale (a plain stroke at level 1 is 1,000,000).
func temper_full() -> int:
	return temper_minutes * 60 / maxi(stroke_seconds, 1) * 1000000
