extends SceneTree
## The one way out of every menu (round 7, rule in the controller-menus skill):
## "Back" inside a flow of pages, "Close" on a window opened over the game, the
## pad button and key in brackets on desktop only, never "Leave" or a hand-made
## "Close (Esc / Menu)". Scans the menu scripts for a leave button built by hand,
## then opens the menus and walks their buttons. Run with:
##   godot --headless --path . --script res://tests/test_menu_leave.gd

## What a leave button may say on a desktop: the word, then its keys in brackets.
const ALLOWED := "^(Back|Close)( {2}\\(Esc / [A-Za-z]+\\)| {2}\\(Tab / B\\))?$"
## Texts that start with a leave word but are not the way out of the menu.
const NOT_LEAVE := ["Back to ", "Close it", "Leave the ", "Leave through", "Leave server", "Leave match"]

var _failures: Array[String] = []


func _init() -> void:
	_test_helpers()
	_test_sources()
	_test_menus.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _test_helpers() -> void:
	var back := UiTheme.back_text()
	var close := UiTheme.close_text()
	var re := RegEx.create_from_string(ALLOWED)
	_check(re.search(back) != null and back.begins_with("Back"), "back_text is Back with its keys: %s" % back)
	_check(re.search(close) != null and close.begins_with("Close"), "close_text is Close with its keys: %s" % close)
	_check(UiTheme.close_text("Tab / B") == "Close  (Tab / B)" or UiTheme.small_screen(), "close_text takes the real binding")


## No leave button is written by hand: every one goes through the helpers.
func _test_sources() -> void:
	var bad := RegEx.create_from_string("UiTheme\\.keyed\\(\\s*\"(Close|Back|Leave)\"|\\.text = \"(Close|Back|Leave)\"|_button\\([^\\n]*\"(Close|Back|Leave)\"[,)]")
	for file in DirAccess.get_files_at("res://scripts/game"):
		if not file.ends_with(".gd") or file in ["ui_theme.gd", "menu_hints.gd"]:
			continue
		var text := FileAccess.get_file_as_string("res://scripts/game/" + file)
		var n := 0
		for line in text.split("\n"):
			n += 1
			if line.strip_edges().begins_with("#") or line.contains("interact_name"):
				continue
			if bad.search(line) != null:
				_failures.append("%s:%d builds a leave button by hand, use UiTheme.back_text() / close_text(): %s" % [file, n, line.strip_edges()])


func _add(n: Node) -> Node:
	root.add_child(n)
	return n


func _walk(label: String, node: Node, expect_leave := true) -> void:
	for k in 4:
		await process_frame
	var re := RegEx.create_from_string(ALLOWED)
	var found := false
	for b in node.find_children("*", "BaseButton", true, false):
		var text := str(b.get("text"))
		var skip := false
		for ok in NOT_LEAVE:
			skip = skip or text.begins_with(ok)
		if skip or not (text.split(" ")[0] in ["Back", "Close", "Leave"]):
			continue
		found = true
		if UiTheme.small_screen():
			_check(text in ["Back", "Close"], "%s: '%s' on a phone is the bare word" % [label, text])
		else:
			_check(re.search(text) != null, "%s: leave button '%s' breaks the rule" % [label, text])
	if expect_leave:
		_check(found, "%s has a Back or Close button" % label)


func _test_menus() -> void:
	var sheet := CharacterSheet.new()
	sheet.name = "Hero"
	sheet.start_as(load("res://data/archetypes/barbarian.tres"))
	var members: Array[Dictionary] = [{"name": "Hero", "level": 12, "archetype": "barbarian"}]
	var m: Node = _add(load("res://scripts/game/herald_menu.gd").new())
	m.open(false)
	await _walk("herald", m)
	m.queue_free()
	m = _add(load("res://scripts/game/warden_desk.gd").new())
	m.open(members)
	await _walk("warden", m)
	m.queue_free()
	m = _add(load("res://scripts/game/weapon_master.gd").new())
	m.open(sheet)
	await _walk("weapon master", m)
	m.queue_free()
	m = _add(load("res://scripts/game/helper.gd").new())
	m.sheet = sheet
	m.open()
	await _walk("helper", m)
	m.queue_free()
	m = _add(load("res://scripts/game/dungeon_gate.gd").new())
	m.sheet = sheet
	m.open(members)
	await _walk("gatekeeper", m)
	m.queue_free()
	m = _add(load("res://scripts/game/quest_log.gd").new())
	m.open(sheet, QuestBook.Context.new())
	await _walk("quest log", m)
	m.queue_free()
	m = _add(load("res://scripts/game/sound_test.gd").new())
	m.open()
	await _walk("sound gallery", m)
	m.queue_free()
	m = _add(load("res://scripts/game/courtyard_menu.gd").new(InputBindings.new()))
	m.open()
	await _walk("pause menu", m, false)
	m.queue_free()
	var main: Control = load("res://scenes/main_menu.tscn").instantiate()
	_add(main)
	main._show_battle()
	await _walk("battle page", main)
	main._show_main()
	main._show_settings()
	await _walk("settings page", main)
	main._show_main()
	main._show_info()
	await _walk("info page", main)
	main.queue_free()
	var screen: Control = load("res://scenes/characters.tscn").instantiate()
	screen.roster = CharacterRoster.new("user://test_menu_leave_roster.json")
	_add(screen)
	# After _ready: it loads the saved roster over whatever was set before.
	screen.roster.slots[0] = sheet
	await _walk("slots", screen)
	screen._show_trainer(0)
	await _walk("trainer", screen)
	screen._show_combat_options()
	await _walk("trainer combat options", screen)
	screen.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_menu_leave_roster.json"))
	_finish()


func _finish() -> void:
	if _failures.is_empty():
		print("test_menu_leave: all passed")
		quit(0)
	else:
		for m in _failures:
			printerr("FAIL: ", m)
		quit(1)
