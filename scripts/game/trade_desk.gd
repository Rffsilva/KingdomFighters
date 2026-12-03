# STUB, replaced by bundle A. Same API as docs spec trades-step-1.md; fake pay, nothing saved, no server.
class_name TradeDesk
extends RefCounted
## Where the courtyard asks about and reports trade work (Field hand, Builder). The real desk is made like RealmDesk
## (device Kingdom solo, server Online); this stand-in pays fake numbers so the game side can be built and tested.

## One yard's result (goods, seconds, renown, xp, level_up) after a batch of strokes.
signal paid(yard: StringName, result: Dictionary)

const YARDS: Array[StringName] = [&"work_farm", &"work_lumber", &"work_quarry", &"work_build"]
const GOODS := {&"work_farm": &"food", &"work_lumber": &"timber", &"work_quarry": &"stone"}
const XP_PER_LEVEL := 100

var _xp := {&"field_hand": 0, &"builder": 0}
var _pending := {}
var _shift := {"yard": &"", "started": 0, "ends": 0, "waiting": {}}
## Tests and the stub's callers set this to read a fake time.
var clock: Callable = func() -> int: return int(Time.get_unix_time_from_system())


## The desk for the Kingdom the player is in.
static func current() -> TradeDesk:
	return TradeDesk.new()


func yards() -> Array[StringName]:
	return YARDS


func trade_of(yard: StringName) -> StringName:
	return &"builder" if yard == &"work_build" else &"field_hand"


func level(trade: StringName) -> int:
	return mini(20, 1 + int(_xp.get(trade, 0)) / XP_PER_LEVEL)


## XP into the level, XP the level needs.
func level_progress(trade: StringName) -> Vector2i:
	return Vector2i(int(_xp.get(trade, 0)) % XP_PER_LEVEL, XP_PER_LEVEL)


## {good, per_stroke, others, order_name, order_left}
func preview(yard: StringName) -> Dictionary:
	return {"good": GOODS.get(yard, &""), "per_stroke": 2, "others": 0,
		"order_name": "Farm" if yard == &"work_build" else "", "order_left": 3600 if yard == &"work_build" else 0}


func stroke(yard: StringName, clean: bool) -> void:
	var p: Dictionary = _pending.get(yard, {"strokes": 0, "clean": 0})
	p.strokes += 1
	p.clean += int(clean)
	_pending[yard] = p
	if p.strokes >= 5:
		flush()


func flush() -> void:
	for yard in _pending.keys():
		var p: Dictionary = _pending[yard]
		var n: int = p.strokes + p.clean / 2
		var trade := trade_of(yard)
		var before := level(trade)
		_xp[trade] = int(_xp[trade]) + n
		var result := {"goods": n * 2 if yard != &"work_build" else 0, "seconds": n * 4 if yard == &"work_build" else 0,
			"renown": 0, "xp": n, "level_up": level(trade) > before}
		paid.emit(yard, result)
	_pending.clear()


## {yard, started, ends, waiting}: yard is &"" when no shift runs.
func shift() -> Dictionary:
	return _shift


func shift_start(yard: StringName) -> void:
	var now := int(clock.call())
	_shift = {"yard": yard, "started": now, "ends": now + 8 * 3600, "waiting": {"goods": 0, "seconds": 0}}


func shift_stop() -> void:
	_shift = {"yard": &"", "started": 0, "ends": 0, "waiting": {}}


## One row per member: {name, renown, goods, built}.
func week() -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"name": "You", "renown": 0, "goods": 0, "built": 0}]
	return out
