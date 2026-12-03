class_name FeastEffects
extends RefCounted
## What a feast does (docs/design/trades.md, Trades step 2): a member who ate at the long table is fed with one dish, and
## their next run pays a little more gold (Stew), goods in carts (Pie), XP (Roast) or Renown (Honey cake). It rides in the
## ranks dictionary the pay points already read for the passive tree, under `KEY` (the dish id), so a pay point that reads
## the ranks gets it without another argument. Read-only, integer math, never a number of the combat sim, and never a
## random call: it adds to the perks sums like the tree does, so later chest rolls do not shift.

const TRADE: TradeConfig = preload("res://data/kingdom/trade_config.tres")
## The key of the dish in a ranks dictionary (the tree's ids never start with an underscore).
const KEY := "_fed"


## The dish in `ranks` (&"" when none).
static func dish(ranks: Dictionary) -> StringName:
	return StringName(str(ranks.get(KEY, "")))


## The percent the fed dish adds to pay of `kind` ("gold", "cart", "xp" or "renown"), 0 for any other.
static func percent(ranks: Dictionary, kind: String) -> int:
	var d := dish(ranks)
	return TRADE.dish_percent(d) if d != &"" and TRADE.dish_kind(d) == kind else 0


## Adds the dish's gold and cart percent to a perks dictionary ({gold, cart, ...}) and returns it.
static func add_perks(perks: Dictionary, ranks: Dictionary) -> Dictionary:
	for kind in ["gold", "cart"]:
		var more := percent(ranks, kind)
		if more > 0:
			perks[kind] = int(perks.get(kind, 0)) + more
	return perks


## Tenths of a percent more XP (Roast).
static func xp_tenths(ranks: Dictionary) -> int:
	return percent(ranks, "xp") * 10


## `base` gold raised by the dish (Stew), for the pay that is not a chest (Survivor's coins).
static func more_gold(ranks: Dictionary, base: int) -> int:
	return base * (100 + percent(ranks, "gold")) / 100


## `amount` Renown raised by the dish (Honey cake).
static func more_renown(ranks: Dictionary, amount: int) -> int:
	return amount * (100 + percent(ranks, "renown")) / 100
