extends SceneTree
## The menu sounds' hooks (2026-11-12, numbers Proposed, docs/design/audio.md "Menu sounds from
## recordings"): the rate limit of ui_move, the slider's own tick, one sound a press when a window
## closes, ui_open / ui_close on every shop and NPC window, and menus staying dry in SoundSpace.
## Run with: godot --headless --path . --script res://tests/test_menu_sounds.gd

## Window scripts that must call SoundPlayer.window_opened() in open() and window_closed() in close().
const WINDOWS := ["gear_chest", "skill_stand", "gear_menu", "helper", "weapon_master", "timeline_manager", "dungeon_gate",
	"gambler", "herald_menu", "warden_desk", "marshal", "world_gate", "courtyard_menu", "settings_overlay",
	"quest_log", "world_desk"]
## Scripts with a `closed` signal that stay quiet on purpose (popups, reveals, overlays over a fight,
## a screen that is a flow of pages, the sound test).
const QUIET := ["character_overlay", "chest_reveal", "duel_challenge_card", "help_popup", "kingdoms_screen", "realm_map", "skill_tree_screen", "sound_test"]  # realm_map plays its own realm_open

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _run() -> void:
	_test_bank()
	_test_rate_limit()
	_test_one_sound_a_press()
	_test_window_scripts()
	_test_dry()
	await _test_slider_and_windows()
	if _failures.is_empty():
		print("All menu sound tests passed.")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		quit(1)


## The sounds of the revamp are in the bank (pending until the sound design's bank lands).
func _test_bank() -> void:
	var bank := SoundBank.load_file()
	for n in [&"ui_open", &"ui_close", &"ui_slider"]:
		_check(bank.has(n), "the bank has %s" % n)
	_check(bank.takes(&"ui_move") == 4, "ui_move has 4 takes (%d)" % bank.takes(&"ui_move"))
	# A sound that is not in the bank is harmless.
	var p := SoundPlayer.new()
	p.bank = bank
	p.play(&"no_such_menu_sound")
	p.free()


func _test_rate_limit() -> void:
	var p := SoundPlayer.new()
	_check(p.ui_allowed(&"ui_move", 1000, 100), "a first move plays")
	_check(not p.ui_allowed(&"ui_move", 1000 + SoundPlayer.MOVE_GAP_MSEC - 1, 101), "a second move inside the window is dropped")
	_check(p.ui_allowed(&"ui_move", 1000 + SoundPlayer.MOVE_GAP_MSEC, 102), "a move after the window plays")
	# A press wins: a move in its frame or just after is dropped, a later one plays.
	_check(p.ui_allowed(&"ui_select", 5000, 200), "a select plays")
	_check(not p.ui_allowed(&"ui_move", 5000, 200), "a move in the frame of a select is dropped")
	_check(not p.ui_allowed(&"ui_move", 5100, 200 + SoundPlayer.PRESS_QUIET_FRAMES), "and a few frames after it")
	_check(p.ui_allowed(&"ui_move", 5200, 201 + SoundPlayer.PRESS_QUIET_FRAMES), "then moves play again")
	for press in SoundPlayer.PRESS_SOUNDS:
		var q := SoundPlayer.new()
		_check(q.ui_allowed(press, 100, 50), "%s plays" % press)
		_check(not q.ui_allowed(&"ui_move", 9000, 50), "a move right after %s is dropped" % press)
		q.free()
	_check(SoundPlayer.PRESS_SOUNDS.size() == 5 and &"ui_open" in SoundPlayer.PRESS_SOUNDS and &"ui_close" in SoundPlayer.PRESS_SOUNDS
		and &"ui_tab" in SoundPlayer.PRESS_SOUNDS, "the presses are select, back, open, close and tab")
	# The slider has its own, shorter window and does not touch the move's.
	var s := SoundPlayer.new()
	_check(s.ui_allowed(&"ui_slider", 0, 10), "a slider tick plays")
	_check(not s.ui_allowed(&"ui_slider", SoundPlayer.SLIDER_GAP_MSEC - 1, 11), "a second tick inside its window is dropped")
	_check(s.ui_allowed(&"ui_slider", SoundPlayer.SLIDER_GAP_MSEC, 12), "a tick after it plays")
	_check(s.ui_allowed(&"ui_move", 10, 500), "a slider tick leaves the move alone")
	_check(SoundPlayer.SLIDER_GAP_MSEC < SoundPlayer.MOVE_GAP_MSEC, "the slider ticks faster than the menu steps")
	# Other sounds are never limited.
	_check(s.ui_allowed(&"hit_blunt_h", 0, 0) and s.ui_allowed(&"hit_blunt_h", 0, 0), "other sounds are not limited")
	p.free()
	s.free()


func _test_one_sound_a_press() -> void:
	var p := SoundPlayer.new()
	p.mark_closed(300)
	_check(not p.ui_allowed(&"ui_back", 1000, 300), "closing a window drops the ui_back of the same press")
	_check(p.ui_allowed(&"ui_back", 2000, 300 + SoundPlayer.CLOSE_QUIET_FRAMES + 1), "a back later plays (a level inside a window)")
	var q := SoundPlayer.new()
	_check(q.ui_allowed(&"ui_back", 0, 5), "going back one level inside a window plays ui_back")
	p.free()
	q.free()
	var source := FileAccess.get_file_as_string("res://scripts/game/sound_player.gd")
	_check(source.contains("sfx(&\"ui_close\")") and source.contains("sfx(&\"ui_open\")"), "the helpers play ui_open and ui_close")


## Every window calls the helper in open() and close(), and a new one without it fails here.
func _test_window_scripts() -> void:
	for name: String in WINDOWS:
		var text := FileAccess.get_file_as_string("res://scripts/game/%s.gd" % name)
		_check(_func_body(text, "open").contains("SoundPlayer.window_opened()"), "%s.open plays the window's open sound" % name)
		_check(_func_body(text, "close").contains("SoundPlayer.window_closed()"), "%s.close plays the window's close sound" % name)
	var dir := DirAccess.open("res://scripts/game")
	for file in dir.get_files():
		if not file.ends_with(".gd"):
			continue
		var name := file.get_basename()
		var text := FileAccess.get_file_as_string("res://scripts/game/" + file)
		if not text.contains("signal closed") or name in WINDOWS or name in QUIET:
			continue
		_check(false, "%s is a window (signal closed) that neither calls SoundPlayer.window_opened / window_closed (add it to WINDOWS) nor is listed as quiet (QUIET)" % name)


## The text of `func <name>(` up to the next top level func.
func _func_body(text: String, name: String) -> String:
	var at := text.find("\nfunc %s(" % name)
	if at < 0:
		return ""
	var end := text.find("\nfunc ", at + 5)
	return text.substr(at, end - at if end > 0 else -1)


func _test_dry() -> void:
	for id in [&"ui_open", &"ui_close", &"ui_slider", &"ui_move", &"ui_move_2", &"ui_move_3", &"ui_move_4", &"ui_select",
			&"ui_back", &"ui_tab", &"ui_error", &"ui_start"]:
		_check(SoundSpace.carry_of(id) == 0.0, "%s stays dry in SoundSpace" % id)
		_check(not SoundSpace.rings(id), "%s does not ring" % id)
		var plan := SoundSpace.plan(&"cave", id, 1.0)
		_check(plan.echoes.is_empty() and plan.tail == &"", "%s has no echoes or tail even in a cavern" % id)


func _test_slider_and_windows() -> void:
	var player := SoundPlayer.instance()
	var own := false
	if player == null:
		player = SoundPlayer.new()
		player.name = "GameSound"
		root.add_child(player)
		own = true
	# The slider ticks with ui_slider, not ui_move.
	var slider := HSlider.new()
	root.add_child(slider)
	for i in SoundPlayer.NEW_NODE_FRAMES + 2:
		await process_frame
	var before_move: int = player._last_move_msec
	var before_slider: int = player._last_slider_msec
	slider.value = 40.0
	_check(player._last_slider_msec != before_slider, "a slider change asks for ui_slider")
	_check(player._last_move_msec == before_move, "and not for ui_move")
	slider.free()
	# A real window: opening marks a press, closing marks the close, and only one sound is left for the press.
	var herald := HeraldMenu.new()
	root.add_child(herald)
	await process_frame
	herald.open(false)
	var frame := Engine.get_process_frames()
	_check(player._press_frame == frame, "opening a window is a press (ui_open)")
	await process_frame
	herald.close()
	frame = Engine.get_process_frames()
	_check(player._close_frame == frame and player._press_frame == frame, "closing a window plays ui_close")
	_check(not player.ui_allowed(&"ui_back", 1_000_000, frame), "and drops the ui_back of that press")
	herald.free()
	if own:
		player.free()
