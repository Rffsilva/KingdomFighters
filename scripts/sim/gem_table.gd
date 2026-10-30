class_name GemTable
extends Resource
## Every gem kind and the numbers around them (data/gems/gem_table.tres,
## written by tools/gen_gems.py). A gem is an int code, `kind index * 3 + size`.

const SIZES := 3
const SIZE_NAMES := ["Small", "Medium", "Large"]

@export var gems: Array[GemData] = []
## A gem in a two-handed weapon is worth this percent (one-handed: 100).
@export var two_handed_percent := 120
## Gem slots by rarity: Normal, Uncommon, Rare.
@export var slots_by_rarity: Array[int] = [1, 2, 3]
## From this upgrade level the item's gems are locked: Enchant and Prime refuse.
@export var lock_level := 10
@export var tier_cost_percent: Array[int] = [100, 100, 150, 200, 300]
@export_group("Gold")
## Enchant: by gem size. Prime: a base plus this per gem destroyed. Salvage: flat.
## All times the item's tier percent. Combining: by the size made, usually free.
@export var enchant_cost: Array[int] = [25, 75, 225]
## The chance, by gem size, that a gem is lost when it is set in a piece (the
## piece and its other gems are never touched). Steady Hands costs this percent
## of the gold and cuts the chance by `steady_hands_cut_percent`.
@export var break_percent: Array[int] = [0, 5, 10]
@export var steady_hands_cost_percent := 200
@export var steady_hands_cut_percent := 50
@export var prime_base_cost := 20
@export var prime_cost_per_gem := 20
@export var salvage_cost := 30
@export var combine_cost: Array[int] = [0, 0]
@export_group("Chest")
## Of the gems a chest drops, this percent are weapon gems; the rest armor.
@export var weapon_gem_percent := 50


func code(kind: int, size: int) -> int:
	return kind * SIZES + size


func kind_of(code_: int) -> int:
	return code_ / SIZES


func size_of(code_: int) -> int:
	return code_ % SIZES


func gem_of(code_: int) -> GemData:
	return gems[canonical(code_) / SIZES] if code_ >= 0 and kind_of(code_) < gems.size() else null


## A retired kind's code as the code of the kind it became (same size); any other code as it is.
func canonical(code_: int) -> int:
	var k := kind_of(code_)
	if code_ < 0 or k >= gems.size() or gems[k].retired_into == &"":
		return code_
	for target in gems.size():
		if gems[target].id == gems[k].retired_into:
			return code(target, size_of(code_))
	return code_


## True for a kind that no longer exists as its own gem (never rolled, never listed).
func is_retired(code_: int) -> bool:
	return canonical(code_) != code_


func code_count() -> int:
	return gems.size() * SIZES


func effect_of(code_: int) -> int:
	return gem_of(code_).effect


func value_of(code_: int) -> int:
	return gem_of(code_).values[size_of(code_)]


## "Small Lifesteal".
func name_of(code_: int) -> String:
	return "%s %s" % [SIZE_NAMES[size_of(code_)], gem_of(code_).display_name]


## "Small Lifesteal: Heal 2% of ..." for menus.
func text_of(code_: int) -> String:
	return "%s: %s" % [name_of(code_), gem_of(code_).describe(size_of(code_))]


func slots(rarity: int) -> int:
	return slots_by_rarity[clampi(rarity, 0, slots_by_rarity.size() - 1)]


## The kind indexes of one face, in table order.
func kinds_of_face(face: int) -> Array[int]:
	var out: Array[int] = []
	for k in gems.size():
		if gems[k].face == face and gems[k].retired_into == &"":
			out.append(k)
	return out


func tier_percent(tier: int) -> int:
	return tier_cost_percent[clampi(tier, 0, tier_cost_percent.size() - 1)]


## Gold to put a gem of `size` into an item of `tier`.
func enchant_price(tier: int, size: int, steady := false) -> int:
	var price := enchant_cost[size] * tier_percent(tier) / 100
	return price * steady_hands_cost_percent / 100 if steady else price


## The percent chance a gem of `size` is lost when set in a piece.
func break_chance(size: int, steady := false) -> int:
	var chance := break_percent[clampi(size, 0, break_percent.size() - 1)]
	return chance * (100 - steady_hands_cut_percent) / 100 if steady else chance


## Gold to Prime an item of `tier` holding `held` gems.
func prime_price(tier: int, held: int) -> int:
	return (prime_base_cost + prime_cost_per_gem * held) * tier_percent(tier) / 100


func salvage_price(tier: int) -> int:
	return salvage_cost * tier_percent(tier) / 100


## Gold to combine 3 gems into one of `size` (1 medium, 2 large).
func combine_price(size: int) -> int:
	return combine_cost[clampi(size - 1, 0, combine_cost.size() - 1)]
