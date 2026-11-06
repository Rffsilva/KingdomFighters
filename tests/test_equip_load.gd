extends SceneTree
## Headless test for the equip load rule (2026-11-06): the armor's weight near
## the carry capacity shortens the dodge; off by default. Run with:
##   godot --headless --path . --script res://tests/test_equip_load.gd

var _failures: Array[String] = []


func _init() -> void:
	var r := StatRules.new()
	var s := FighterStats.new()
	_check(r.equip_load_dodge_slow_percent == 0, "the penalty starts at 0")
	_check(r.equip_load_dodge_loss_percent(s) == 0, "no loss while the penalty is 0")
	var cap := r.carry_capacity(s)
	var piece := ArmorData.new()
	piece.weight = cap
	s.chest = piece
	_check(s.equip_weight() == cap, "the armor weighs the capacity")
	_check(r.equip_load_dodge_loss_percent(s) == 0, "still no loss at 0")
	r.equip_load_dodge_slow_percent = 30
	_check(r.equip_load_dodge_loss_percent(s) == 30, "full load loses the whole slowdown")
	piece.weight = cap * r.equip_load_start_percent / 100
	_check(r.equip_load_dodge_loss_percent(s) == 0, "at the start share nothing is lost")
	piece.weight = cap * 85 / 100
	var mid := r.equip_load_dodge_loss_percent(s)
	_check(mid > 0 and mid < 30, "between the start and full load the loss is partial (%d)" % mid)
	if _failures.is_empty():
		print("test_equip_load: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, msg: String) -> void:
	if not ok:
		_failures.append(msg)
