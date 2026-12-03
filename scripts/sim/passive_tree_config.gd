class_name PassiveTreeConfig
extends Resource
## The castle's passive tree (docs/design/castle-management.md, section 5; numbers Proposed): five branches of five or six
## passives of five ranks, one point a rank. Written by tools/gen_passive_tree.py into data/kingdom/passive_tree.tres.
## A passive never adds combat power: it only makes play pay better or cost less. Integer math only.

const MAX_RANK := 5

## Points the Kingdom has for each of its levels past the first (one tree per Kingdom, every member gains).
@export var points_per_kingdom_level := 5
## The level a character must have reached before the Great Tree shows in the throne room (it also shows once the
## Kingdom has a point).
@export var open_level := 30
## Ranks needed in the passive above before the next one opens.
@export var gate_ranks := 3
## The branches in display order: {id, name, color (an ArtStyle property), mode}.
@export var branches: Array = []
## The passives in branch order, top to bottom: {id, branch, name, per_rank, unit ("percent", "seconds" or "slots"), text}.
@export var passives: Array = []


func branch_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for b in branches:
		out.append(StringName(str(b.id)))
	return out


func branch(id: StringName) -> Dictionary:
	for b in branches:
		if str(b.id) == str(id):
			return b
	return {}


## The passive ids of `branch_id`, top to bottom.
func passives_of(branch_id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for p in passives:
		if str(p.branch) == str(branch_id):
			out.append(StringName(str(p.id)))
	return out


func passive(id: StringName) -> Dictionary:
	for p in passives:
		if str(p.id) == str(id):
			return p
	return {}


func has_passive(id: StringName) -> bool:
	return not passive(id).is_empty()


## The value one rank adds (percent, or seconds for a passive whose unit says so).
func per_rank(id: StringName) -> int:
	return int(passive(id).get("per_rank", 0))


## The passive that must hold `gate_ranks` before `id` opens, or &"" for the first of a branch.
func above(id: StringName) -> StringName:
	var p := passive(id)
	if p.is_empty():
		return &""
	var list := passives_of(StringName(str(p.branch)))
	var at := list.find(id)
	return list[at - 1] if at > 0 else &""
