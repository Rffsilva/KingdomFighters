extends SceneTree
## Headless tests for the rebindable controls. Run with:
##   godot --headless --path . --script res://tests/test_input_bindings.gd

const K := InputBindings.Device.KEYBOARD
const G := InputBindings.Device.GAMEPAD
const TouchControls := preload("res://scripts/game/touch_controls.gd")

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_single_key_pressed_once,
		test_gamepad_and_keyboard_both_work,
		test_chord_fires_and_swallows_its_second_input,
		test_chord_first_input_still_fires_alone,
		test_rebind_to_single_key,
		test_keyboard_chord_rebind,
		test_touch_buttons,
		test_every_action_has_defaults,
		test_triggers_together_switch_weapons,
		test_dpad_moves,
		test_touch_has_every_action,
		test_touch_layouts_dont_overlap,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("All %d tests passed." % tests.size())
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		print("%d checks failed." % _failures.size())
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


func _held(codes: Array) -> Dictionary:
	var d := {}
	for c in codes:
		d[c] = true
	return d


func _k(key: Key) -> String:
	return "k:%d" % key


func _b(button: JoyButton) -> String:
	return "b:%d" % button


func test_single_key_pressed_once() -> void:
	var b := InputBindings.new()
	var s := b.evaluate(_held([_k(KEY_J)]))
	_check(s.light_attack.pressed and s.light_attack.held, "J presses light")
	s = b.evaluate(_held([_k(KEY_J)]))
	_check(not s.light_attack.pressed and s.light_attack.held, "holding J doesn't press again")
	s = b.evaluate({})
	s = b.evaluate(_held([_k(KEY_J)]))
	_check(s.light_attack.pressed, "pressed again after release")


func test_gamepad_and_keyboard_both_work() -> void:
	var b := InputBindings.new()
	var s := b.evaluate(_held([_b(JOY_BUTTON_RIGHT_SHOULDER)]))
	_check(s.light_attack.pressed, "RB presses light")
	s = b.evaluate(_held(["a:%d:+" % JOY_AXIS_TRIGGER_RIGHT]))
	_check(s.heavy_attack.pressed, "RT presses heavy")


func test_chord_fires_and_swallows_its_second_input() -> void:
	var b := InputBindings.new()
	var s := b.evaluate(_held([_b(JOY_BUTTON_A)]))
	_check(s.dodge.pressed, "A alone is a dodge")
	s = b.evaluate(_held([_b(JOY_BUTTON_A), _b(JOY_BUTTON_X)]))
	_check(s.super_1.pressed, "A + X is Super 1")
	_check(not s.special_x.pressed, "X doesn't also start Special 1")
	# Both pressed on the same frame.
	var b2 := InputBindings.new()
	s = b2.evaluate(_held([_b(JOY_BUTTON_B), _b(JOY_BUTTON_Y)]))
	_check(s.super_2.pressed, "B + Y together is Super 2")
	_check(not s.special_b.pressed and not s.special_y.pressed, "neither special fires")


func test_chord_first_input_still_fires_alone() -> void:
	var b := InputBindings.new()
	var s := b.evaluate(_held([_b(JOY_BUTTON_X)]))
	_check(s.special_x.pressed and not s.super_1.pressed, "X alone is Special 1")


func test_rebind_to_single_key() -> void:
	var b := InputBindings.new()
	b.set_binding(K, "super_1", [_k(KEY_Q)])
	var s := b.evaluate(_held([_k(KEY_Q)]))
	_check(s.super_1.pressed, "Super 1 on Q")
	_check(b.describe(K, "super_1") == "Q", "described as Q (got %s)" % b.describe(K, "super_1"))


func test_keyboard_chord_rebind() -> void:
	var b := InputBindings.new()
	b.set_binding(K, "ultimate", [_k(KEY_SHIFT), _k(KEY_U)])
	var s := b.evaluate(_held([_k(KEY_SHIFT), _k(KEY_U)]))
	_check(s.ultimate.pressed, "Shift + U is the Ultimate")
	_check(b.describe(K, "ultimate") == "Shift + U", "described (got %s)" % b.describe(K, "ultimate"))


func test_touch_buttons() -> void:
	var b := InputBindings.new()
	b.touch_held["super_2"] = true
	var s := b.evaluate({})
	_check(s.super_2.pressed, "the touch Super 2 button")
	s = b.evaluate({})
	_check(not s.super_2.pressed and s.super_2.held, "held, not pressed again")


## Every action but moving and frame stepping has an on-screen button.
func test_touch_has_every_action() -> void:
	var actions := TouchControls.BUTTONS.map(func(b): return b.action)
	for entry in InputBindings.ACTIONS:
		if entry[0].begins_with("move_") or entry[0] == "step_frame":
			continue
		_check(actions.has(entry[0]), "touch button for %s" % entry[0])


## In both layouts the buttons don't overlap and stay on screen.
func test_touch_layouts_dont_overlap() -> void:
	for layout in [["land", TouchControls.VIEW], ["port", TouchControls.PORT_BOX]]:
		var buttons := TouchControls.BUTTONS
		for i in buttons.size():
			var a: Array = buttons[i][layout[0]]
			var area: Vector2 = layout[1]
			_check(a[0].x - a[1] >= 0 and a[0].x + a[1] <= area.x and a[0].y - a[1] >= 0
				and a[0].y + a[1] <= area.y, "%s %s on screen" % [layout[0], buttons[i].action])
			for j in range(i + 1, buttons.size()):
				var c: Array = buttons[j][layout[0]]
				_check(a[0].distance_to(c[0]) >= a[1] + c[1], "%s %s and %s apart" % [layout[0],
					buttons[i].action, buttons[j].action])


func test_every_action_has_defaults() -> void:
	var b := InputBindings.new()
	for entry in InputBindings.ACTIONS:
		_check(b.bindings[K].has(entry[0]), "keyboard default for %s" % entry[0])
		_check(b.bindings[G].has(entry[0]), "gamepad default for %s" % entry[0])


func test_triggers_together_switch_weapons() -> void:
	var b := InputBindings.new()
	var rt := "a:%d:+" % JOY_AXIS_TRIGGER_RIGHT
	var lt := "a:%d:+" % JOY_AXIS_TRIGGER_LEFT
	var s := b.evaluate(_held([rt, lt]))
	_check(s.weapon_swap.pressed, "RT + LT switches weapon set")
	_check(not s.heavy_attack.pressed and not s.defense.pressed, "the chord swallows RT and LT")
	b = InputBindings.new()
	s = b.evaluate(_held([_k(KEY_I), _k(KEY_K)]))
	_check(s.weapon_swap.pressed, "I + K on the keyboard")


func test_dpad_moves() -> void:
	var b := InputBindings.new()
	var s := b.evaluate(_held([_b(JOY_BUTTON_DPAD_LEFT), _b(JOY_BUTTON_DPAD_UP)]))
	_check(s.move_left.held and s.move_up.held, "the D-pad moves, as an alternative to the stick")
