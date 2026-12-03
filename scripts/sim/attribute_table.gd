class_name AttributeTable
extends Resource
## Every attribute kind a piece of gear can roll (data/attributes/attribute_table.tres,
## written by tools/gen_attributes.py). The file and class keep their old name, from
## the attributes they began as (2026-11-05: attributes are gone, the same effects are now
## attributes rolled on the piece). An attribute is an int code,
## `kind index * 3 + size` (a small, medium or large roll).

const SIZES := 3
const SIZE_NAMES := ["Small", "Medium", "Large"]

@export var attributes: Array[AttributeData] = []
## A attribute in a two-handed weapon is worth this percent (one-handed: 100).
@export var two_handed_percent := 120
## Attributes by rarity: Normal 0, Uncommon 1, Rare 2. A drop rolls them (see
## ChestRoller); nothing sets or removes one afterwards.
## Normal 0, Uncommon 1, Rare 2, Unique (boss uniques) 1.
@export var slots_by_rarity: Array[int] = [0, 1, 2, 1]


func code(kind: int, size: int) -> int:
	return kind * SIZES + size


func kind_of(code_: int) -> int:
	return code_ / SIZES


func size_of(code_: int) -> int:
	return code_ % SIZES


func attribute_of(code_: int) -> AttributeData:
	return attributes[canonical(code_) / SIZES] if code_ >= 0 and kind_of(code_) < attributes.size() else null


## A retired kind's code as the code of the kind it became (same size); any other code as it is.
func canonical(code_: int) -> int:
	var k := kind_of(code_)
	if code_ < 0 or k >= attributes.size() or attributes[k].retired_into == &"":
		return code_
	for target in attributes.size():
		if attributes[target].id == attributes[k].retired_into:
			return code(target, size_of(code_))
	return code_


## True for a kind that no longer exists as its own attribute (never rolled, never listed).
func is_retired(code_: int) -> bool:
	return canonical(code_) != code_


func code_count() -> int:
	return attributes.size() * SIZES


func effect_of(code_: int) -> int:
	return attribute_of(code_).effect


func value_of(code_: int) -> int:
	return attribute_of(code_).values[size_of(code_)]


## "Small Lifesteal".
func name_of(code_: int) -> String:
	return "%s %s" % [SIZE_NAMES[size_of(code_)], attribute_of(code_).display_name]


## "Small Lifesteal: Heal 2% of ..." for menus.
func text_of(code_: int) -> String:
	return "%s: %s" % [name_of(code_), attribute_of(code_).describe(size_of(code_))]


func slots(rarity: int) -> int:
	return slots_by_rarity[clampi(rarity, 0, slots_by_rarity.size() - 1)]


## The kind indexes of one face, in table order.
func kinds_of_face(face: int) -> Array[int]:
	var out: Array[int] = []
	for k in attributes.size():
		if attributes[k].face == face and attributes[k].retired_into == &"":
			out.append(k)
	return out
