extends SceneTree
## Headless test: coming back to the main menu from a mode reopens Battle with
## nothing else (Info, Settings) on screen. Run with:
##   godot --headless --path . --script res://tests/test_main_menu_return.gd

const MainMenu := preload("res://scripts/game/main_menu.gd")

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _run() -> void:
	for open_battle in [true, false]:
		MainMenu._open_battle = open_battle
		var menu: Control = load("res://scenes/main_menu.tscn").instantiate()
		root.add_child(menu)
		await process_frame
		var pages := {"battle": menu._battle.visible, "main": menu._main.visible,
			"info": menu._info.visible, "settings": menu._settings.visible}
		var shown := pages.keys().filter(func(k): return pages[k])
		var want := "battle" if open_battle else "main"
		_check(shown == [want], "returning with open_battle=%s shows only %s, got %s" % [open_battle, want, shown])
		if open_battle:
			var names: Array = menu._battle.find_children("*", "Button", true, false).map(func(b: Button): return b.text)
			_check(not names.any(func(t): return t.begins_with("Online")), "Battle holds no Online entry any more: %s" % str(names))
		menu.queue_free()
		await process_frame
	MainMenu._open_battle = false
	# Online Versus is a button of the Online lobby (2026-11-02).
	# The PeerJS rooms are the browser's: a desktop build hides the button (DesktopShell).
	DesktopShell.forced_web = 1
	var lobby: Node = load("res://scenes/online.tscn").instantiate()
	lobby.server_url = "none"
	root.add_child(lobby)
	await process_frame
	var lobby_buttons: Array = lobby.find_children("*", "Button", true, false).map(func(b: Button): return b.text)
	_check("Online Versus" in lobby_buttons or lobby_buttons.any(func(t): return t.begins_with("Online Versus")), "the lobby has an Online Versus button: %s" % str(lobby_buttons))
	lobby.queue_free()
	DesktopShell.forced_web = -1
	if _failures.is_empty():
		print("test_main_menu_return: all passed")
	else:
		for f in _failures:
			printerr("FAIL: ", f)
	quit(1 if not _failures.is_empty() else 0)
