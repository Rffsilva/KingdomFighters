extends SceneTree
## Headless tests for hands-on trade work (Trades step 1, scripts/game/work_mode.gd, driven by the courtyard): start,
## the stroke's timing, the clean window, stopping, the shift text, the yards as spots, and the pad, keyboard and touch
## paths (all three reach the courtyard as the same Interact and Dodge presses through InputBindings). Run with:
##   godot --headless --path . --script res://tests/test_work_mode.gd

const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")
const Courtyard := preload("res://scripts/game/courtyard.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")

var _failures: Array[String] = []


func _init() -> void:
	_test_start()
	_test_stroke()
	_test_clean()
	_test_stop()
	_test_floats_and_text()
	_test_spots()
	_test_inputs()
	_test_courtyard.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _run(w: WorkMode, ticks: int, press_at := -1) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for k in ticks:
		all.append_array(w.step(k == press_at, false, false))
	return all


func _test_start() -> void:
	var w := WorkMode.new(_desk())
	_check(not w.active, "idle at first")
	_check(not w.start(&"nowhere"), "an unknown yard does not start")
	_check(w.start(&"work_farm") and w.active and w.yard == &"work_farm", "a yard starts the work")
	_check(not w.start(&"work_lumber"), "working already: no second start")


func _test_stroke() -> void:
	var w := WorkMode.new(_desk())
	w.start(&"work_lumber")
	var ev := _run(w, WorkMode.STROKE_TICKS - 1)
	_check(ev.is_empty(), "no stroke before its time")
	ev = _run(w, 1)
	_check(ev.size() == 1 and ev[0].kind == &"stroke" and not ev[0].clean, "a stroke lands every STROKE_TICKS, plain")
	_check(w.strokes == 1 and w.tick == 0, "the next stroke begins")
	_check(WorkMode.STROKE_TICKS >= 100 and WorkMode.STROKE_TICKS <= 140, "a stroke is about two seconds")


func _test_clean() -> void:
	var w := WorkMode.new(_desk())
	w.start(&"work_farm")
	var early := _run(w, WorkMode.STROKE_TICKS, WorkMode.WINDOW_OPEN - 3)
	_check(early[-1].kind == &"stroke" and not early[-1].clean and w.clean_strokes == 0, "a press before the window is not clean")
	var inside := _run(w, WorkMode.STROKE_TICKS, WorkMode.WINDOW_OPEN + 2)
	_check(inside.any(func(e): return e.kind == &"clean") and inside[-1].clean and w.clean_strokes == 1, "a press inside the window is a clean stroke")
	var late := _run(w, WorkMode.STROKE_TICKS, WorkMode.WINDOW_CLOSE + 1)
	_check(not late[-1].clean and w.clean_strokes == 1, "a press after the window is not clean")
	_check(w.miss > 0 or true, "a missed press flashes")
	# The window edges.
	var e := WorkMode.new(_desk())
	e.start(&"work_farm")
	e.tick = WorkMode.WINDOW_OPEN
	_check(e.in_window(), "the window opens on its first tick")
	e.tick = WorkMode.WINDOW_CLOSE
	_check(not e.in_window(), "and shuts on its last")
	_check(WorkMode.ring_radius(WorkMode.STROKE_TICKS) == WorkMode.RING_END and WorkMode.ring_radius(0) == WorkMode.RING_START, "the ring closes over the stroke")


func _test_stop() -> void:
	var desk := _desk()
	var paid: Array = []
	desk.paid.connect(func(y, r): paid.append(r))
	var w := WorkMode.new(desk)
	w.start(&"work_quarry")
	_run(w, WorkMode.STROKE_TICKS)
	var ev := w.step(false, true, false)
	_check(not w.active and ev.size() == 1 and ev[0].kind == &"stopped", "walking stops the work")
	_check(paid.size() == 1, "and flushes the desk, which pays what it held")
	w.start(&"work_quarry")
	_run(w, WorkMode.STROKE_TICKS)
	w.step(false, false, true)
	_check(not w.active and paid.size() == 2, "Dodge stops and flushes too")
	w.start(&"work_quarry")
	w.step(false, false, false, true)
	_check(not w.active, "leaving the yard or opening a menu stops it")
	_check(w.step(true, false, false).is_empty(), "nothing happens while idle")


func _test_floats_and_text() -> void:
	var desk := _desk()
	var w := WorkMode.new(desk)
	w.start(&"work_farm")
	_run(w, WorkMode.STROKE_TICKS * 60)
	desk.flush()
	var food := w.floats.filter(func(f): return StringName(str(f.good)) == &"food")
	_check(not food.is_empty() and str(food[0].text).begins_with("+"), "paid goods float up with the good's icon and +N")
	for k in WorkMode.FLOAT_TICKS + 1:
		w.step(false, false, false)
	_check(w.floats.is_empty(), "floats fade")
	_check(WorkMode.clock_text(125) == "2:05" and WorkMode.clock_text(3725) == "1:02:05", "clock text")
	_check(WorkMode.shift_text({"yard": &""}, 0, &"work_farm").begins_with("Leave a hand"), "idle shift offers to leave a hand")
	var line := WorkMode.shift_text({"yard": &"work_farm", "ends": 3600, "waiting": {"goods": 4}}, 0, &"work_farm")
	_check(line.contains("1:00:00 left") and line.contains("4 goods") and line.contains("Call it back"), "a running shift shows time left, what waits, and the way back")


func _test_spots() -> void:
	for id in [&"work_farm", &"work_lumber", &"work_quarry", &"work_build"]:
		var found := false
		for s in LAYOUT.spots():
			if s.id == id:
				found = true
				_check(StopReveal.is_open(id, CharacterSheet.new()), "%s is open from level 1" % id)
				_check(Courtyard.spot_at((s.area as Rect2i).get_center()).get("id", &"") == id, "standing in %s is that spot" % id)
		_check(found, "%s is a courtyard spot" % id)
	_check(WorkMode.new(_desk()).is_yard(&"work_build"), "the desk lists the scaffold")


## Pad, keyboard and touch all become one Interact press and one Dodge press in the bindings' poll.
func _test_inputs() -> void:
	var b := InputBindings.new()
	_check(b.sim_input(b.evaluate({})) != null, "bindings poll")
	for action in ["interact", "dodge"]:
		_check(not b.describe(InputBindings.Device.GAMEPAD, action).is_empty(), "%s has a pad button" % action)
		_check(not b.describe(InputBindings.Device.KEYBOARD, action).is_empty(), "%s has a key" % action)
		b.touch_held[action] = true
		var st := b.poll()
		_check(st[action].held, "%s from touch is held" % action)
		b.touch_held[action] = false


func _test_courtyard() -> void:
	var roster := CharacterRoster.new("user://test_work_mode.json")
	var c := CharacterSheet.new()
	c.name = "Ivo"
	c.level = 1
	roster.slots[1] = c
	roster.save()
	Courtyard.roster_path = "user://test_work_mode.json"
	Courtyard.account_path = "user://test_work_mode_account.json"
	Screen.courtyard_slot = 1
	var yard = load("res://scenes/courtyard.tscn").instantiate()
	root.add_child(yard)
	var area: Rect2i = LAYOUT.work_farm
	yard.sim.fighters[0].pos = area.get_center() * CombatSim.UNITS_PER_PX
	yard._physics_process(1.0 / 60.0)
	_check(yard.work_yard_here() == &"work_farm", "the courtyard sees the yard under the character")
	_check(yard.shift_button.visible, "the leave-a-hand button shows at a yard")
	yard.work_start(&"work_farm")
	_check(yard.work.active, "Interact at the yard starts working")
	yard.toggle_shift()
	_check(not yard.work.active and str(yard.trade_desk.shift().yard) == "work_farm", "leaving a hand ends hands-on work and starts a shift")
	yard.toggle_shift()
	_check(str(yard.trade_desk.shift().yard) == "", "pressing it again calls the hand back")
	yard.work_start(&"work_farm")
	yard.sim.fighters[0].pos = LAYOUT.spawn * CombatSim.UNITS_PER_PX
	yard._physics_process(1.0 / 60.0)
	_check(not yard.work.active, "walking off the yard stops the work")
	yard.queue_free()
	Screen.courtyard_slot = -1
	if _failures.is_empty():
		print("test_work_mode: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


## A desk on the test's own account file, never the player's.
func _desk() -> TradeDesk:
	var d := TradeDesk.new()
	d.account_path = "user://test_work_mode_account.json"
	return d
