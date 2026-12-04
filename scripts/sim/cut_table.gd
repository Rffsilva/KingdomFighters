class_name CutTable
extends Resource
## Every cut and the numbers around them (data/loot/cut_table.tres, written by tools/gen_cuts.py from
## tools/data/cuts.json). See GearCuts for how they are read.

@export var cuts: Array[CutData] = []
## The main line's percent for four pieces of one tier, tier 1 to 4.
@export var full_set_percent_by_tier: Array[int] = [8, 10, 12, 15]
## The small line, as a percent of the main one.
@export var small_line_percent := 50
## Each slot's share of a full set's line, in percent: helm, gloves, chest, pants.
@export var slot_share: Array[int] = [20, 10, 40, 30]
## What a recut costs at the Celestial Blacksmith, gold per tier of the piece.
@export var recut_gold_per_tier := 200

var _by_id := {}


func of(id: StringName) -> CutData:
	if id == &"":
		return null
	if _by_id.is_empty():
		for c in cuts:
			_by_id[c.id] = c
	return _by_id.get(id)


## The cuts of `archetype`, in table order.
func of_archetype(archetype: StringName) -> Array[CutData]:
	var out: Array[CutData] = []
	for c in cuts:
		if c.archetype == archetype:
			out.append(c)
	return out


## The default cut of `archetype` (null when it has none).
func default_of(archetype: StringName) -> CutData:
	for c in cuts:
		if c.archetype == archetype and c.is_default:
			return c
	return null
