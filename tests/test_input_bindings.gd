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
		test_keyboard_default_layout,
		test_no_input_does_two_things,
		test_rebinding_onto_a_used_input_swaps,
		test_old_keyboard_defaults_migrate,
		test_wasd_steers_menus,
		test_touch_buttons,
		test_every_action_has_defaults,
		test_there_is_no_weapon_swap_button,
		test_dpad_moves,
		test_touch_has_every_action,
		test_touch_layout_dont_overlap,
		test_touch_layout_options,
		test_stick_follows_the_thumb,
		test_web_shell_turns_phones_sideways,
		test_controller_reads_only_its_device,
		test_versus_sides,
		test_versus_main_picks_for_ai,
		test_versus_two_players_pick_their_own,
		test_versus_back,
		test_versus_rounds,
		test_playstation_layouts_are_known,
		test_hat_axis_dpad,
		test_menu_stick_direction,
		test_gamepad_setup_learns_a_layout,
		test_gamepad_setup_standard_triggers,
		test_every_gamepad_confirms_menus,
		test_arcade_is_the_default_gamepad_preset,
		test_soulslike_is_retired,
		test_triggers_press_lightly,
		test_custom_preset_starts_as_arcade_and_is_the_only_editable_one,
		test_presets_save_and_load,
		test_old_saves_keep_changed_gamepad_bindings,
		test_versus_players_pick_their_gamepad_preset,
		test_gamepad_hides_touch_buttons,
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
	_check(s.normal.pressed and s.normal.held, "J presses the Normal")
	s = b.evaluate(_held([_k(KEY_J)]))
	_check(not s.normal.pressed and s.normal.held, "holding J doesn't press again")
	s = b.evaluate({})
	s = b.evaluate(_held([_k(KEY_J)]))
	_check(s.normal.pressed, "pressed again after release")


func test_gamepad_and_keyboard_both_work() -> void:
	var b := InputBindings.new()
	var s := b.evaluate(_held([_b(JOY_BUTTON_X)]))
	_check(s.normal.pressed, "X presses the Normal")
	s = b.evaluate(_held([_k(KEY_K)]))
	_check(s.unique.pressed, "K presses the Unique")


## No default uses a chord now, but the Custom preset can bind one.
func test_chord_fires_and_swallows_its_second_input() -> void:
	var b := InputBindings.new()
	b.set_gamepad_preset("custom")
	b.set_binding(G, "super", [_b(JOY_BUTTON_A), _b(JOY_BUTTON_X)])
	var s := b.evaluate(_held([_b(JOY_BUTTON_A)]))
	_check(s.interact.pressed, "A alone interacts")
	s = b.evaluate(_held([_b(JOY_BUTTON_A), _b(JOY_BUTTON_X)]))
	_check(s.super.pressed, "A + X is the Super")
	_check(not s.normal.pressed, "X doesn't also start a Normal")
	# Both pressed on the same frame.
	var b2 := InputBindings.new()
	b2.set_gamepad_preset("custom")
	b2.set_binding(G, "super", [_b(JOY_BUTTON_A), _b(JOY_BUTTON_X)])
	s = b2.evaluate(_held([_b(JOY_BUTTON_A), _b(JOY_BUTTON_X)]))
	_check(s.super.pressed and not s.normal.pressed and not s.interact.pressed, "together, only the chord fires")


func test_chord_first_input_still_fires_alone() -> void:
	var b := InputBindings.new()
	b.set_gamepad_preset("custom")
	b.set_binding(G, "super", [_b(JOY_BUTTON_A), _b(JOY_BUTTON_X)])
	var s := b.evaluate(_held([_b(JOY_BUTTON_X)]))
	_check(s.normal.pressed and not s.super.pressed, "X alone is a Normal")


func test_rebind_to_single_key() -> void:
	var b := InputBindings.new()
	b.set_binding(K, "super", [_k(KEY_F)])
	var s := b.evaluate(_held([_k(KEY_F)]))
	_check(s.super.pressed, "the Super on F")
	_check(b.describe(K, "super") == "F", "described as F (got %s)" % b.describe(K, "super"))


func test_keyboard_chord_rebind() -> void:
	var b := InputBindings.new()
	b.set_binding(K, "super", [_k(KEY_SHIFT), _k(KEY_U)])
	var s := b.evaluate(_held([_k(KEY_SHIFT), _k(KEY_U)]))
	_check(s.super.pressed, "Shift + U is the Super")
	_check(b.describe(K, "super") == "Shift + U", "described (got %s)" % b.describe(K, "super"))


## Every default and preset binds each input to one action only (QA: Block and
## Super both on LT).
func test_no_input_does_two_things() -> void:
	var b := InputBindings.new()
	for preset in ["arcade"]:
		b.set_gamepad_preset(preset)
		for device in [K, G]:
			var seen := {}
			for entry in InputBindings.ACTIONS:
				var codes := b.binding(device, entry[0])
				if codes.is_empty():
					continue
				_check(not seen.has(codes), "%s %s: %s shares %s with %s" % [preset, device, entry[0], codes, seen.get(codes, "")])
				seen[codes] = entry[0]


func test_rebinding_onto_a_used_input_swaps() -> void:
	var b := InputBindings.new()
	var block_key := b.binding(K, "defense").duplicate()
	var other := b.set_binding(K, "special_1", block_key)
	_check(other == "defense", "the action that held the input is named (got %s)" % other)
	_check(b.binding(K, "special_1") == block_key, "Special 1 has the input")
	_check(b.binding(K, "defense") == [_k(KEY_Q)], "Block took Special 1's old key (got %s)" % [b.binding(K, "defense")])
	_check(b.set_binding(K, "dodge", [_k(KEY_F)]) == "", "a free key swaps nothing")


func test_keyboard_default_layout() -> void:
	var b := InputBindings.new()
	var expected := {
		"move_up": [KEY_W], "move_left": [KEY_A], "move_down": [KEY_S], "move_right": [KEY_D],
		"normal": [KEY_J], "unique": [KEY_K],
		"defense": [KEY_L], "dodge": [KEY_SPACE],
		"special_1": [KEY_Q], "special_2": [KEY_E],
		"super": [KEY_I], "interact": [KEY_P],
	}
	for action in expected:
		var codes: Array = expected[action].map(func(key: Key) -> String: return _k(key))
		_check(b.binding(K, action) == codes, "%s on %s (got %s)" % [action, codes, b.binding(K, action)])
	var s := b.evaluate(_held([_k(KEY_I)]))
	_check(s.super.pressed and not s.dodge.held, "I alone is the Super")
	s = b.evaluate(_held([_k(KEY_Q)]))
	_check(s.special_1.pressed and not s.super.held, "Q is Special 1")
	b = InputBindings.new()
	s = b.evaluate(_held([_k(KEY_E)]))
	_check(s.special_2.pressed and not s.interact.held, "E is Special 2")
	b = InputBindings.new()
	s = b.evaluate(_held([_k(KEY_P)]))
	_check(s.interact.pressed and not s.super.held, "P interacts")
	_check(not s.has("ultimate") and InputBindings.ACTIONS.all(func(a): return a[0] != "ultimate"),
		"no Ultimate action (retired into the Supers 2026-11-03)")


func test_old_keyboard_defaults_migrate() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("KEYBOARD", "defense", PackedStringArray([_k(KEY_I)]))
	cfg.set_value("KEYBOARD", "special_1", PackedStringArray([_k(KEY_1)]))
	cfg.set_value("KEYBOARD", "ultimate", PackedStringArray([_k(KEY_R)]))
	cfg.set_value("KEYBOARD", "special_2", PackedStringArray([_k(KEY_U)]))
	var b := InputBindings.new()
	b.from_config(cfg)
	_check(b.binding(K, "defense") == [_k(KEY_L)], "untouched Block moves to L")
	_check(b.binding(K, "special_1") == [_k(KEY_Q)], "untouched Special 1 moves to Q")
	_check(b.binding(K, "special_2") == [_k(KEY_U)], "a rebound Special 2 is kept")
	# Saved between 2026-10-28 and 2026-11-03: the Ultimate on E, which is Interact now.
	cfg = ConfigFile.new()
	cfg.set_value("KEYBOARD", "ultimate", PackedStringArray([_k(KEY_E)]))
	b = InputBindings.new()
	b.from_config(cfg)
	_check(b.binding(K, "ultimate").is_empty(), "a saved Ultimate binding is ignored")
	_check(b.binding(K, "interact") == [_k(KEY_P)], "P is Interact")


func test_wasd_steers_menus() -> void:
	InputBindings.add_gamepad_ui_buttons()
	for pair in [["ui_up", KEY_W], ["ui_down", KEY_S], ["ui_left", KEY_A], ["ui_right", KEY_D]]:
		var event := InputEventKey.new()
		event.physical_keycode = pair[1]
		event.pressed = true
		_check(event.is_action_pressed(pair[0]), "%s is %s" % [OS.get_keycode_string(pair[1]), pair[0]])


func test_touch_buttons() -> void:
	var b := InputBindings.new()
	b.touch_held["special_2"] = true
	var s := b.evaluate({})
	_check(s.special_2.pressed, "the touch Special 2 button")
	s = b.evaluate({})
	_check(not s.special_2.pressed and s.special_2.held, "held, not pressed again")


## Every action but moving and frame stepping has an on-screen button.
func test_touch_has_every_action() -> void:
	var actions := TouchControls.BUTTONS.map(func(b): return b.action)
	for entry in InputBindings.ACTIONS:
		if entry[0].begins_with("move_") or entry[0] == "step_frame":
			continue
		# The battle orders' touch side is three buttons (order_push, order_hold, order_fall_back), no wheel.
		var covered: bool = actions.has(entry[0]) or actions.any(func(a): return str(a).begins_with(entry[0] + "_"))
		_check(covered, "touch button for %s" % entry[0])


## The buttons don't overlap, stay on screen and are big enough for a thumb.
func test_touch_layout_dont_overlap() -> void:
	var buttons := TouchControls.BUTTONS
	var area := TouchControls.VIEW
	for i in buttons.size():
		var a: Array = buttons[i].at
		_check(a[0].x - a[1] >= 0 and a[0].x + a[1] <= area.x and a[0].y - a[1] >= 0
			and a[0].y + a[1] <= area.y, "%s on screen" % buttons[i].action)
		_check(a[1] * 2.0 >= 52.0 and a[0].x + a[1] <= area.x - 40.0,
			"%s big enough and clear of the edge" % buttons[i].action)
		for j in range(i + 1, buttons.size()):
			var c: Array = buttons[j].at
			_check(a[0].distance_to(c[0]) >= a[1] + c[1], "%s and %s apart" % [
				buttons[i].action, buttons[j].action])


## Touch layout options: opacity clamps, the mirror flips every button and the stick.
func test_touch_layout_options() -> void:
	var path := "user://test_touch_view.cfg"
	DirAccess.remove_absolute(path)
	ViewSettings.set_touch_opacity(0.0, path)
	_check(is_equal_approx(ViewSettings.touch_opacity, ViewSettings.TOUCH_OPACITY_MIN), "opacity never goes invisible")
	ViewSettings.set_touch_haptics(false, path)
	ViewSettings.set_touch_left_handed(true, path)
	ViewSettings.touch_opacity = 1.0
	ViewSettings.touch_haptics = true
	ViewSettings.touch_left_handed = false
	ViewSettings.load_settings(path)
	_check(is_equal_approx(ViewSettings.touch_opacity, ViewSettings.TOUCH_OPACITY_MIN)
		and not ViewSettings.touch_haptics and ViewSettings.touch_left_handed, "the touch options are saved")
	var c := TouchControls.new()
	c.bindings = InputBindings.new()
	c._layout()
	_check(c._stick_home.x > TouchControls.VIEW.x * 0.5, "left handed: the stick is on the right")
	_check(c._centers[0].x == TouchControls.VIEW.x - TouchControls.BUTTONS[0].at[0].x, "left handed: buttons flip")
	_check(c._stick_zone.position.x > 0.0, "left handed: the stick zone is on the right")
	_check(c.button_at(c._centers[0]) == 0, "the flipped button still takes touches")
	_check(is_equal_approx(c.modulate.a, ViewSettings.TOUCH_OPACITY_MIN), "opacity applies")
	c.free()
	ViewSettings.touch_opacity = 1.0
	ViewSettings.touch_haptics = true
	ViewSettings.touch_left_handed = false
	DirAccess.remove_absolute(path)


## A thumb dragged past the rim pulls the stick along, full tilt toward it.
func test_stick_follows_the_thumb() -> void:
	var c := TouchControls.new()
	c.bindings = InputBindings.new()
	c._layout()
	c._stick_center = Vector2(300, 400)
	c.drag_stick(Vector2(300 + TouchControls.STICK_RADIUS * 3.0, 400))
	_check(c.bindings.touch_stick.is_equal_approx(Vector2.RIGHT), "full tilt right")
	_check(c._stick_center.x > 300.0 + TouchControls.STICK_RADIUS, "the stick moved with the thumb")
	c.drag_stick(c._stick_center + Vector2(0, TouchControls.STICK_RADIUS * 0.5))
	_check(absf(c.bindings.touch_stick.y - 0.5) < 0.01, "inside the rim it steers as before")
	c.free()


## Using a gamepad hides the touch buttons; stick drift doesn't.
func test_gamepad_hides_touch_buttons() -> void:
	var c := TouchControls.new()
	c.bindings = InputBindings.new()
	c._layout()
	c.visible = true
	var press := InputEventJoypadButton.new()
	press.pressed = true
	c._input(press)
	_check(not c.visible, "a pad button hides the touch buttons")
	var drift := InputEventJoypadMotion.new()
	drift.axis_value = 0.1
	c.visible = true
	c._input(drift)
	_check(c.visible, "stick drift doesn't hide them")
	# A touch showing them again needs a viewport (it maps the touch to the
	# canvas), which this headless SceneTree test doesn't give a loose node.
	c.free()


## The web export carries the rotate card and the landscape lock
## (`tools/web/head_include.html` is the source of the preset's head include).
func test_web_shell_turns_phones_sideways() -> void:
	var cfg := ConfigFile.new()
	_check(cfg.load("res://export_presets.cfg") == OK, "export presets load")
	var head: String = cfg.get_value("preset.0.options", "html/head_include", "")
	var source := FileAccess.get_file_as_string("res://tools/web/head_include.html")
	_check(head == source, "the Web preset's head include is tools/web/head_include.html")
	_check(head.contains("kf-rot") and head.contains("orientation.lock"), "landscape turn and lock")
	_check(int(ProjectSettings.get_setting("display/window/handheld/orientation", 0)) == 4,
		"phones app is sensor landscape")


func test_every_action_has_defaults() -> void:
	var b := InputBindings.new()
	for entry in InputBindings.ACTIONS:
		_check(b.bindings[K].has(entry[0]), "keyboard default for %s" % entry[0])
		_check(b.bindings[G].has(entry[0]), "gamepad default for %s" % entry[0])


func test_there_is_no_weapon_swap_button() -> void:
	var b := InputBindings.new()
	for entry in InputBindings.ACTIONS:
		_check(entry[0] != "weapon_swap", "no %s action" % entry[0])
	var rt := "a:%d:+" % JOY_AXIS_TRIGGER_RIGHT
	var lt := "a:%d:+" % JOY_AXIS_TRIGGER_LEFT
	var s := b.evaluate(_held([rt, lt]))
	_check(s.super.pressed and s.defense.pressed, "both triggers: the Super and Defend, no swap")
	b = InputBindings.new()
	s = b.evaluate(_held([_k(KEY_TAB)]))
	_check(not s.normal.held and not s.unique.held, "Tab does nothing")


func test_dpad_moves() -> void:
	var b := InputBindings.new()
	var s := b.evaluate(_held([_b(JOY_BUTTON_DPAD_LEFT), _b(JOY_BUTTON_DPAD_UP)]))
	_check(s.move_left.held and s.move_up.held, "the D-pad moves, as an alternative to the stick")


func test_controller_reads_only_its_device() -> void:
	var keyboard := InputBindings.new()
	keyboard.controller = InputBindings.KEYBOARD_CONTROLLER
	var pad := InputBindings.new()
	pad.controller = 0
	var both := _held([_k(KEY_J), _b(JOY_BUTTON_Y)])
	var s := keyboard.evaluate(both)
	_check(s.normal.pressed and not s.unique.held, "the keyboard ignores the gamepad")
	s = pad.evaluate(both)
	_check(s.unique.pressed and not s.normal.held, "a gamepad ignores the keyboard")
	keyboard.touch_held["dodge"] = true
	pad.touch_held["dodge"] = true
	_check(keyboard.evaluate({}).dodge.pressed, "touch plays with the keyboard")
	_check(not pad.evaluate({}).dodge.held, "touch doesn't play with a gamepad")


const KB := InputBindings.KEYBOARD_CONTROLLER


func test_versus_sides() -> void:
	var v := VersusSetup.new(KB, 2)
	v.set_controllers([KB, 0])
	_check(v.side_of[KB] == 0 and v.side_of[0] == VersusSetup.NO_SIDE, "the main controller starts on P1")
	_check(v.is_ai(1), "an empty side is played by the AI")
	v.move(0, -1)
	_check(v.side_of[0] == VersusSetup.NO_SIDE, "a taken side stays closed")
	v.move(0, 1)
	_check(v.controller_on(1) == 0 and not v.is_ai(1), "the gamepad moves right to P2")
	v.move(KB, 1)
	_check(v.side_of[KB] == VersusSetup.NO_SIDE and v.is_ai(0), "back to the middle: P1 is the AI's")
	v.set_controllers([KB])
	_check(v.is_ai(1) and not v.side_of.has(0), "an unplugged gamepad leaves its side")


func test_versus_main_picks_for_ai() -> void:
	var v := VersusSetup.new(KB, 2)
	_check(v.active_side(KB) == 0, "the main controller picks its own side first")
	v.move_cursor(KB, 1)
	v.confirm(KB)
	_check(v.pick[0] == 1 and v.locked[0], "P1 picked the second preset")
	_check(v.active_side(KB) == 1 and not v.all_locked(), "then the AI side")
	v.move_cursor(KB, 1)
	v.confirm(KB)
	_check(v.pick[1] == 0 and v.all_locked(), "the cursor wraps; both picked")


func test_versus_two_players_pick_their_own() -> void:
	var v := VersusSetup.new(KB, 2)
	v.set_controllers([KB, 0])
	v.place(0, 1)
	v.confirm(KB)
	_check(v.active_side(KB) == VersusSetup.NO_SIDE, "with no AI side, the main controller picks only its own")
	v.move_cursor(KB, 1)
	_check(v.pick[1] == 1, "P2's cursor is untouched by P1")
	v.move_cursor(0, 1)
	v.confirm(0)
	_check(v.pick[1] == 0 and v.all_locked(), "the gamepad picks for P2")


func test_versus_back() -> void:
	var v := VersusSetup.new(KB, 2)
	v.set_controllers([KB, 0])
	v.place(0, 1)
	v.confirm(KB)
	v.confirm(0)
	_check(not v.back(0) and not v.locked[1] and v.locked[0], "back takes back the gamepad's own pick")
	_check(not v.back(0), "a player who isn't the main controller can't leave")
	_check(not v.back(KB) and not v.locked[0], "the main controller takes back its pick")
	_check(v.back(KB), "then goes back to side select")
	v.place(KB, VersusSetup.NO_SIDE)
	v.place(0, VersusSetup.NO_SIDE)
	v.confirm(0)
	_check(not v.locked.has(true), "a controller with no side picks nothing")
	v.confirm(KB)
	v.confirm(KB)
	_check(v.all_locked(), "the main controller picks for two AI sides")


func test_playstation_layouts_are_known() -> void:
	# Every layout maps the face buttons, shoulders, triggers, sticks and
	# menu buttons, each from its own input.
	var outputs := ["a", "b", "x", "y", "leftshoulder", "rightshoulder", "lefttrigger",
		"righttrigger", "leftx", "lefty", "rightx", "righty", "start", "back"]
	for os in Gamepads.LAYOUTS:
		var found := {}
		var inputs := {}
		for entry in Gamepads.LAYOUTS[os].split(",", false):
			var parts: PackedStringArray = entry.split(":")
			found[parts[0]] = true
			if parts[0] != "platform":
				_check(not inputs.has(parts[1]), "%s maps %s once" % [os, parts[1]])
				inputs[parts[1]] = true
		for o in outputs:
			_check(found.has(o), "%s layout maps %s" % [os, o])
	# Browser ids name the pad even when Godot names it after a mapping.
	_check(Gamepads.is_playstation_id("wireless controller (standard gamepad vendor: 054c product: 09cc)"),
		"a DualShock 4 is a PlayStation pad")
	_check(Gamepads.is_playstation_id("054c-0ce6-dualsense wireless controller"), "so is a DualSense")
	_check(not Gamepads.is_playstation_id("xbox wireless controller (standard gamepad vendor: 045e product: 0b13)"),
		"an Xbox pad isn't a PlayStation pad")


func test_hat_axis_dpad() -> void:
	var step := Gamepads.HAT_STEP
	_check(Gamepads.hat_buttons(-1.0) == [JOY_BUTTON_DPAD_UP], "-1 is up")
	_check(Gamepads.hat_buttons(-1.0 + 2 * step) == [JOY_BUTTON_DPAD_RIGHT], "right")
	_check(Gamepads.hat_buttons(-1.0 + 4 * step) == [JOY_BUTTON_DPAD_DOWN], "down")
	_check(Gamepads.hat_buttons(-1.0 + 6 * step) == [JOY_BUTTON_DPAD_LEFT], "left")
	_check(Gamepads.hat_buttons(1.0).size() == 2, "1 is up-left")
	_check(Gamepads.hat_buttons(-1.0 + 8 * step).is_empty(), "past up-left is centered")
	_check(Gamepads.hat_buttons(0.0).is_empty(), "between steps is centered")


func test_menu_stick_direction() -> void:
	_check(Gamepads.menu_direction(0.1, -0.2) == "", "near the center")
	_check(Gamepads.menu_direction(0.0, -0.9) == "ui_up", "up")
	_check(Gamepads.menu_direction(0.8, 0.3) == "ui_right", "mostly right")
	_check(Gamepads.menu_direction(-0.4, 0.7) == "ui_down", "mostly down")


## Raw DualShock 4 snapshots, the way some browsers report it: Square,
## Cross, Circle, Triangle on buttons 0 to 3, triggers on axes 3 and 4
## (resting at -1), the D-pad on a hat axis (9, resting at 1.29).
func _ds4(pressed := -1, axis := -1, value := 0.0) -> Array:
	var buttons := []
	buttons.resize(14)
	buttons.fill(0.0)
	if pressed >= 0:
		buttons[pressed] = 1.0
	var axes := [0.0, 0.0, 0.0, -1.0, -1.0, 0.0, 0.0, 0.0, 0.0, 1.2857]
	if axis >= 0:
		axes[axis] = value
	return [buttons, axes]


func _feed(setup: GamepadSetup, snapshot: Array) -> void:
	setup.update(snapshot[0], snapshot[1])
	var rest := _ds4()
	setup.update(rest[0], rest[1])


func test_gamepad_setup_learns_a_layout() -> void:
	var setup := GamepadSetup.new()
	var rest := _ds4()
	setup.update(rest[0], rest[1])
	_check(setup.prompt(true).contains("Cross"), "asks for Cross first")
	_feed(setup, _ds4(1))  # Cross
	_feed(setup, _ds4(1))  # Cross again: already used, ignored
	_check(setup.step == 1, "an input already used doesn't count")
	_feed(setup, _ds4(2))  # Circle
	_feed(setup, _ds4(0))  # Square
	_feed(setup, _ds4(3))  # Triangle
	_feed(setup, _ds4(4))
	_feed(setup, _ds4(5))
	_feed(setup, _ds4(-1, 3, 1.0))  # L2 as an axis
	_feed(setup, _ds4(-1, 4, 1.0))
	_feed(setup, _ds4(8))
	_feed(setup, _ds4(9))
	_feed(setup, _ds4(10))
	setup.skip()  # R3
	setup.update(rest[0], rest[1])
	_feed(setup, _ds4(-1, 9, -1.0))  # D-pad on the hat
	_feed(setup, _ds4(-1, 9, 0.142857))
	_feed(setup, _ds4(-1, 9, 0.714286))
	_feed(setup, _ds4(-1, 9, -0.428571))
	_feed(setup, _ds4(-1, 0, 1.0))
	_feed(setup, _ds4(-1, 1, 1.0))
	_feed(setup, _ds4(-1, 2, -1.0))  # right stick x reported inverted
	_feed(setup, _ds4(-1, 5, 1.0))
	_check(setup.is_done(), "every step done")
	_check(setup.entries.a == "b1" and setup.entries.b == "b2" and setup.entries.x == "b0", "face buttons")
	_check(setup.entries.lefttrigger == "a3", "a trigger axis uses the full axis")
	_check(not setup.entries.has("rightstick"), "a skipped step isn't mapped")
	_check(setup.hat_axis == 9 and not setup.entries.has("dpup"), "the D-pad is the hat axis")
	_check(setup.entries.rightx == "a2~", "an axis pushed the wrong way is inverted")
	var m := setup.mapping("Windows054c09cc")
	_check(m.begins_with("Windows054c09cc,") and m.contains("a:b1,") and m.ends_with("platform:Web,"),
		"builds an SDL mapping")


func test_gamepad_setup_standard_triggers() -> void:
	var setup := GamepadSetup.new()
	setup.standard = true
	var buttons := []
	buttons.resize(17)
	buttons.fill(0.0)
	var axes := [0.0, 0.0, 0.0, 0.0]
	setup.update(buttons, axes)
	for i in [0, 1, 2, 3, 4, 5, 6]:
		var b := buttons.duplicate()
		b[i] = 1.0
		setup.update(b, axes)
		setup.update(buttons, axes)
	_check(setup.entries.lefttrigger == "+a4", "the web build turns button 6 into axis 4")


func test_every_gamepad_confirms_menus() -> void:
	InputBindings.add_gamepad_ui_buttons()
	for pad in [0, 1, 3]:
		for pair in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
			var event := InputEventJoypadButton.new()
			event.device = pad
			event.button_index = pair[1]
			event.pressed = true
			_check(event.is_action_pressed(pair[0]), "gamepad %d's %s is %s" % [pad, pair[1], pair[0]])


func test_arcade_is_the_default_gamepad_preset() -> void:
	var b := InputBindings.new()
	_check(b.gamepad_preset == "arcade", "Default by default")
	_check(InputBindings.preset_label("arcade") == "Default", "named Default")
	var expect := {
		"interact": _b(JOY_BUTTON_A), "dodge": _b(JOY_BUTTON_B),
		"normal": _b(JOY_BUTTON_X), "unique": _b(JOY_BUTTON_Y),
		"defense": "a:%d:+" % JOY_AXIS_TRIGGER_LEFT, "special_1": _b(JOY_BUTTON_LEFT_SHOULDER),
		"special_2": _b(JOY_BUTTON_RIGHT_SHOULDER), "super": "a:%d:+" % JOY_AXIS_TRIGGER_RIGHT,
	}
	for action in expect:
		_check(b.binding(G, action) == [expect[action]], "Default %s" % action)
	_check(b.binding(G, "reset") == [_b(JOY_BUTTON_BACK)], "View resets")
	var s := b.evaluate(_held([_b(JOY_BUTTON_B)]))
	_check(s.dodge.pressed, "B dodges")
	s = b.evaluate(_held(["a:%d:+" % JOY_AXIS_TRIGGER_LEFT]))
	_check(s.defense.pressed, "LT blocks or parries")


## Soulslike was retired (2026-11-03): only Default and Custom, and a saved
## Soulslike moves to Default.
func test_soulslike_is_retired() -> void:
	_check(InputBindings.GAMEPAD_PRESETS.map(func(p): return p[0]) == ["arcade", "custom"], "Default and Custom only")
	var b := InputBindings.new()
	b.set_gamepad_preset("soulslike")
	_check(b.gamepad_preset == "arcade", "a saved Soulslike plays on Default")


## The triggers count from a light press, so Defend on LT answers fast.
func test_triggers_press_lightly() -> void:
	_check(InputBindings.axis_threshold(JOY_AXIS_TRIGGER_LEFT) < InputBindings.AXIS_THRESHOLD, "LT counts before a stick would")
	_check(InputBindings.axis_threshold(JOY_AXIS_TRIGGER_LEFT) <= 0.25, "a light LT press defends")
	_check(InputBindings.axis_threshold(JOY_AXIS_LEFT_X) == InputBindings.AXIS_THRESHOLD, "sticks keep theirs")


func test_custom_preset_starts_as_arcade_and_is_the_only_editable_one() -> void:
	var b := InputBindings.new()
	b.set_binding(G, "dodge", [_b(JOY_BUTTON_Y)])
	_check(b.binding(G, "dodge") == [_b(JOY_BUTTON_B)], "Default can't be rebound")
	b.set_gamepad_preset("custom")
	_check(b.binding(G, "normal") == [_b(JOY_BUTTON_X)], "Custom starts as Arcade")
	b.set_binding(G, "dodge", [_b(JOY_BUTTON_Y)])
	_check(b.binding(G, "dodge") == [_b(JOY_BUTTON_Y)], "Custom can be rebound")
	b.set_gamepad_preset("arcade")
	_check(b.binding(G, "dodge") == [_b(JOY_BUTTON_B)], "Default is unchanged")
	b.set_gamepad_preset("custom")
	_check(b.binding(G, "dodge") == [_b(JOY_BUTTON_Y)], "Custom keeps its change")
	b.reset_to_defaults(G)
	_check(b.binding(G, "dodge") == [_b(JOY_BUTTON_B)], "resetting Custom brings back Default")


func test_presets_save_and_load() -> void:
	var b := InputBindings.new()
	b.set_gamepad_preset("custom")
	b.set_binding(G, "dodge", [_b(JOY_BUTTON_Y)])
	b.set_binding(K, "dodge", [_k(KEY_Q)])
	var loaded := InputBindings.new()
	loaded.from_config(b.to_config())
	_check(loaded.gamepad_preset == "custom", "the preset is saved")
	_check(loaded.binding(G, "dodge") == [_b(JOY_BUTTON_Y)], "Custom is saved")
	_check(loaded.binding(K, "dodge") == [_k(KEY_Q)], "the keyboard is saved")
	b.set_gamepad_preset("arcade")
	loaded = InputBindings.new()
	loaded.from_config(b.to_config())
	_check(loaded.gamepad_preset == "arcade", "Default is saved")
	loaded.set_gamepad_preset("custom")
	_check(loaded.binding(G, "dodge") == [_b(JOY_BUTTON_Y)], "Custom is kept while on Default")


func test_old_saves_keep_changed_gamepad_bindings() -> void:
	# Saved before the presets, with the old (Soulslike) gamepad bindings.
	var cfg := ConfigFile.new()
	for action in InputBindings.LEGACY_SOULSLIKE:
		cfg.set_value("GAMEPAD", action, PackedStringArray(InputBindings.LEGACY_SOULSLIKE[action]))
	var b := InputBindings.new()
	b.from_config(cfg)
	_check(b.gamepad_preset == "arcade", "untouched old bindings move to Arcade")
	cfg.set_value("GAMEPAD", "dodge", PackedStringArray([_b(JOY_BUTTON_Y)]))
	b = InputBindings.new()
	b.from_config(cfg)
	_check(b.gamepad_preset == "custom", "changed old bindings become Custom")
	_check(b.binding(G, "dodge") == [_b(JOY_BUTTON_Y)] and b.binding(G, "normal") ==
		InputBindings.LEGACY_SOULSLIKE.normal, "with every old binding")


func test_versus_players_pick_their_gamepad_preset() -> void:
	var v := VersusSetup.new(0, 2, "custom")
	v.set_controllers([KB, 0, 1])
	v.place(1, 1)
	_check(v.controls == ["custom", "custom"], "both sides start on the saved preset")
	v.cycle_controls(0, 1)
	_check(v.controls[0] == "arcade" and v.controls[1] == "custom", "a pad changes only its own side")
	v.cycle_controls(1, -1)
	_check(v.controls[1] == "arcade", "LB goes back")
	v.cycle_controls(KB, 1)
	_check(v.controls == ["arcade", "arcade"], "the keyboard has no presets")
	v.confirm(1)
	v.cycle_controls(1, 1)
	_check(v.controls[1] == "arcade", "a picked side keeps its preset")


func test_versus_rounds() -> void:
	var v := VersusSetup.new(KB, 2)
	v.set_controllers([KB, 0])
	_check(v.rounds_to_win == 2, "a match is first to 2 round wins by default")
	v.cycle_rounds(0, 1)
	_check(v.rounds_to_win == 2, "only the main controller sets the rounds")
	v.cycle_rounds(KB, 1)
	_check(v.rounds_to_win == 3, "up: first to 3")
	v.cycle_rounds(KB, 1)
	v.cycle_rounds(KB, 1)
	_check(v.rounds_to_win == 1, "the choices wrap: 5, then 1")

