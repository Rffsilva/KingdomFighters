extends RefCounted
## The hit freeze ladder for the Godot generators (impact pass, 2026-11-11,
## Proposed). Use it with `const Ladder := preload("res://tools/hitstop_ladder.gd")`. The numbers live in tools/hitstop_ladder.json, shared with
## tools/hitstop_ladder.py; the rule is the same as `freeze` there.

const PATH := "res://tools/hitstop_ladder.json"
const ENDER_UNIQUE := 2
const SPECIAL := 3
const SUPER := 4
const BIG_SUPER := 5


static func _table() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(PATH))


## Frames of the rung (1 to 5).
static func rung_frames(rung: int) -> int:
	return int(_table()["rungs"][str(rung)])


## Rung of a Skill's root action.
static func rung_of(a: ActionData) -> int:
	if a.is_special:
		return SPECIAL
	return BIG_SUPER if a.super_cost >= 2 else SUPER


## The freeze of action `a` when its Skill sits on `rung`.
static func freeze(a: ActionData, rung: int) -> int:
	if a.hitstop <= 0:
		return 0
	if a.next_action != null:
		return mini(a.hitstop, int(_table()["short"]))
	if a.rehit_interval > 0 and a.projectile == null:
		return a.hitstop
	return rung_frames(rung)
