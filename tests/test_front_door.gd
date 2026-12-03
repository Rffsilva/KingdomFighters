extends SceneTree
## Headless test for the one front door (2026-12-03): the main menu has no Online button; Play with a
## saved sign-in opens the Online flow (one Kingdom skips the list); signed out it shows With friends and
## Solo, With friends focused first; no server address goes solo. Run with:
##   godot --headless --path . --script res://tests/test_front_door.gd

const MainMenu := preload("res://scripts/game/main_menu.gd")
const DOOR := "user://test_front_door.cfg"

var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _texts(node: Node) -> Array:
	return node.find_children("*", "Button", true, false).map(func(b: Button): return b.text)


func _run() -> void:
	# Which door.
	_check(MainMenu.door_for("", "") == MainMenu.Door.SOLO, "no server address goes solo")
	_check(MainMenu.door_for("", "tok") == MainMenu.Door.SOLO, "no server address goes solo even with a token")
	_check(MainMenu.door_for("wss://x", "") == MainMenu.Door.CHOICE, "signed out shows the choice")
	_check(MainMenu.door_for("wss://x", "tok") == MainMenu.Door.ONLINE, "a saved sign-in goes online")

	# The remembered choice.
	DirAccess.remove_absolute(DOOR)
	_check(MainMenu.last_door(DOOR) == "", "nothing remembered at first")
	MainMenu.remember_door(MainMenu.DOOR_SOLO, DOOR)
	_check(MainMenu.last_door(DOOR) == MainMenu.DOOR_SOLO, "the last door is remembered")
	DirAccess.remove_absolute(DOOR)
	DirAccess.remove_absolute(MainMenu.DOOR_PATH)

	var url := ServerEndpoint.url()
	var had := AccountSession.saved_token(url)
	AccountSession.save_token(url, "")
	var menu: Control = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	_check(not _texts(menu._main).any(func(t): return t.begins_with("Online")), "the main menu has no Online button: %s" % str(_texts(menu._main)))
	_check("Play" in _texts(menu._main), "Play is there")

	# Signed out: the two tiles, With friends focused.
	menu._play()
	await process_frame
	_check(menu._choice.visible and not menu._main.visible, "signed out Play shows the choice page")
	_check(menu.get_viewport().gui_get_focus_owner() == menu._friends_button, "With friends is focused first")
	_check(menu._solo_button != null and menu._friends_button != menu._solo_button, "Solo is the other tile")
	menu._show_main()
	_check(not menu._choice.visible and menu._main.visible, "Back returns to the title")
	# The last choice only moves the focus.
	MainMenu.remember_door(MainMenu.DOOR_SOLO)
	menu._play()
	await process_frame
	_check(menu.get_viewport().gui_get_focus_owner() == menu._solo_button, "after Solo, Solo is focused")
	DirAccess.remove_absolute(MainMenu.DOOR_PATH)
	menu.queue_free()
	await process_frame

	# A saved sign-in opens the Online flow with the one-Kingdom skip.
	OnlineMode.skip_single = false
	AccountSession.save_token(url, "saved-token")
	menu = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu._play()
	_check(OnlineMode.skip_single, "a saved sign-in opens Online, skipping a single Kingdom's list")
	OnlineMode.skip_single = false
	AccountSession.save_token(url, had)
	if _failures.is_empty():
		print("test_front_door: all passed")
	else:
		for f in _failures:
			printerr("FAIL: ", f)
	quit(1 if not _failures.is_empty() else 0)
