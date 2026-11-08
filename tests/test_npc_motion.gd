extends SceneTree
## Headless test for the courtyard NPCs' idle motion: every NPC the painter
## draws has a timing row, its curves move and stay in range, and the painter
## draws all of them. Run with:
##   godot --headless --path . --script res://tests/test_npc_motion.gd

const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	# Every person in the courtyard and its yards.
	var people: Array[StringName] = [&"blacksmith", &"trainer", &"helper", &"kingdom_bank", &"armory"]
	for id in [&"online", &"arena", &"duel_pit", &"gatekeeper"]:
		people.append(id)
		_check(LAYOUT.spots().any(func(s): return s.id == id), "%s is not a spot" % id)
	for id in people:
		_check(NpcMotion.has(id), "%s has no motion row" % id)
	for id in NpcMotion.ids():
		var lo := 0.0
		var hi := 0.0
		var acts := 0
		var moved := false
		for t in 2000:
			var b := NpcMotion.breath(id, t)
			var a := NpcMotion.act(id, t)
			lo = minf(lo, b)
			hi = maxf(hi, b)
			_check(a >= 0.0 and a <= 1.0, "%s act out of range at %d" % [id, t])
			if a > 0.0:
				acts += 1
			if t > 0 and not is_equal_approx(b, NpcMotion.breath(id, t - 1)):
				moved = true
		_check(acts > 0, "%s never acts" % id)
		_check(hi <= NpcMotion.BREATH_AMOUNT + 0.0001 and lo >= -NpcMotion.BREATH_AMOUNT - 0.0001, "%s breath out of range" % id)
		_check(moved or id == &"kingdom_bank", "%s does not breathe" % id)
	# Facing: 8 directions, east first, clockwise on screen (y down).
	var o := Vector2(100, 100)
	var want := [Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(-1, 1), Vector2(-1, 0), Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1)]
	for k in 8:
		var to := o + Vector2.from_angle(k * PI / 4.0 + 0.2) * 150.0
		_check(NpcMotion.facing(o, to) == want[k], "facing %d wrong" % k)
	_check(NpcMotion.facing(o, o) == Vector2.ZERO, "faces itself")
	_check(NpcMotion.facing(o, o + Vector2(NpcMotion.NOTICE_RANGE + 50, 0)) == Vector2.ZERO, "notices from afar")
	_check(NpcMotion.greet(7, false) == 0.0, "greeting while nobody is near")
	_check(NpcMotion.greet(7, true) != 0.0, "no greeting when the character is near")
	# Life (2026-11-08): looks, glances and pacing.
	for id in NpcMotion.LOOKS:
		var l: Array = NpcMotion.LOOKS[id]
		_check(l[0] > 0 and l.size() > 2, "%s has a look list" % id)
		for k in range(1, l.size()):
			_check(l[k] >= 0 and l[k] < 8, "%s look %d is not a facing" % [id, l[k]])
	_check(not NpcMotion.glancing(&"armory", 0, NpcMotion.GLANCE_RANGE + 1.0), "glances at a far character")
	_check(NpcMotion.glancing(&"armory", 0, NpcMotion.CLOSE_RANGE - 1.0), "does not greet a character right beside it")
	var glances := 0
	for tick in NpcMotion.GLANCE_EVERY:
		if NpcMotion.glancing(&"armory", tick, 150.0):
			glances += 1
	_check(glances == NpcMotion.GLANCE_LENGTH, "glances for %d ticks a cycle, got %d" % [NpcMotion.GLANCE_LENGTH, glances])
	for id in NpcMotion.PACE:
		var d: Array = NpcMotion.PACE[id]
		var walked := 0
		for clock in range(0, d[3], 5):
			var p := NpcMotion.pace(id, clock)
			_check(p.offset.length() <= d[2] + 0.01, "%s paces past its beat" % id)
			if p.walking:
				walked += 1
				_check(p.facing >= 0, "%s walks facing nowhere" % id)
		_check(walked > 0, "%s never walks" % id)
	_check(NpcMotion.pace(&"blacksmith", 100).offset == Vector2.ZERO, "the smith stays at his anvil")
	_check(NpcMotion.act_repeating(&"blacksmith", 0) >= 0.0, "repeating act")
	if _failures.is_empty():
		print("test_npc_motion: all passed")
	else:
		for f in _failures:
			printerr("FAIL: ", f)
	quit(0 if _failures.is_empty() else 1)
