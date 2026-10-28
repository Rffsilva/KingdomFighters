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
@export var slots_by_rarity: Array[int] = [0, 1, 3]
## From this upgrade level the item's gems are locked: Enchant and Prime refuse.
@export var lock_level := 10
@export var tier_cost_percent: Array[int] = [100, 100, 150, 200, 300]
@export_group("Gold")
## Enchant: by gem size. Prime: a base plus this per gem destroyed. Salvage: flat.
## All times the item's tier percent. Combining: by the size made, usually free.
@export var enchant_cost: Array[int] = [25, 75, 225]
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
	var k := kind_of(code_)
	return gems[k] if code_ >= 0 and k < gems.size() else null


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
		if gems[k].face == face:
			out.append(k)
	return out


func tier_percent(tier: int) -> int:
	return tier_cost_percent[clampi(tier, 0, tier_cost_percent.size() - 1)]


## Gold to put a gem of `size` into an item of `tier`.
func enchant_price(tier: int, size: int) -> int:
	return enchant_cost[size] * tier_percent(tier) / 100


## Gold to Prime an item of `tier` holding `held` gems.
func prime_price(tier: int, held: int) -> int:
	return (prime_base_cost + prime_cost_per_gem * held) * tier_percent(tier) / 100


func salvage_price(tier: int) -> int:
	return salvage_cost * tier_percent(tier) / 100


## Gold to combine 3 gems into one of `size` (1 medium, 2 large).
func combine_price(size: int) -> int:
	return combine_cost[clampi(size - 1, 0, combine_cost.size() - 1)]
