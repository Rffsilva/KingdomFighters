extends SceneTree
## Headless test for the desktop shell (2026-11-12, the Steam release): the Quit entry shows
## on desktop and never on the web, the window mode and size are saved and loaded, the
## version comes from the project setting, and the browser-only Online buttons are hidden
## on desktop. Run with:
##   godot --headless --path . --script res://tests/test_desktop_shell.gd

const MainMenu := preload("res://scripts/game/main_menu.gd")
const CFG := "user://test_desktop_view.cfg"

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _quit_buttons(menu: Control) -> Array:
	return menu.find_children("*", "Button", true, false).filter(func(b: Button): return b.text == "Quit")


func _run() -> void:
	# The version is one project setting.
	var version := DesktopShell.version()
	_check(version == str(ProjectSettings.get_setting("application/config/version")) and version.count(".") == 2,
			"version from the project setting: %s" % version)
	_check(DesktopShell.version_line() == "Version " + version, "version line")

	# Quit: on desktop, never on the web.
	for web in [0, 1]:
		DesktopShell.forced_web = web
		MainMenu._open_battle = false
		var menu: Control = load("res://scenes/main_menu.tscn").instantiate()
		root.add_child(menu)
		await process_frame
		var quits := _quit_buttons(menu)
		if web == 0:
			_check(quits.size() == 1, "desktop main menu has one Quit entry, got %d" % quits.size())
			_check(menu._quit_button != null and menu._quit_button.focus_mode != Control.FOCUS_NONE, "Quit takes focus (pad, keyboard)")
			var labels: Array = menu._main.find_children("*", "Label", true, false).map(func(l: Label): return l.text)
			_check(labels.any(func(t: String): return t.begins_with("Version " + version)), "title shows the version: %s" % str(labels))
		else:
			_check(quits.is_empty(), "web main menu has no Quit entry")
			_check(menu._quit_button == null, "no Quit button object on the web")
		menu.queue_free()
		await process_frame
	DesktopShell.forced_web = 0
	_check(DesktopShell.has_quit() and DesktopShell.has_window_options() and not DesktopShell.has_peerjs_rooms(),
			"desktop: quit and window options, no PeerJS rooms")
	DesktopShell.forced_web = 1
	_check(not DesktopShell.has_quit() and not DesktopShell.has_window_options() and DesktopShell.has_peerjs_rooms(),
			"web: no quit, no window options, PeerJS rooms")

	# The Online lobby's PeerJS-only buttons are hidden on desktop and shown on the web.
	for web in [0, 1]:
		DesktopShell.forced_web = web
		ServerEndpoint.forced_off = true
		var lobby: Node = load("res://scenes/online.tscn").instantiate()
		lobby.server_url = "none"
		root.add_child(lobby)
		await process_frame
		var versus := lobby.find_children("*", "Button", true, false).filter(func(b: Button): return b.text.begins_with("Online Versus"))
		_check((versus.size() == 0) == (web == 0), "Online Versus button with web=%d: %d" % [web, versus.size()])
		lobby.queue_free()
		await process_frame
		ServerEndpoint.forced_off = false

	# The Display tab: the window size picker exists on desktop only.
	for web in [0, 1]:
		DesktopShell.forced_web = web
		var display := DisplaySettings.new()
		root.add_child(display)
		await process_frame
		_check((display.resolution_pick != null) == (web == 0), "resolution picker with web=%d" % web)
		display.queue_free()
		await process_frame

	# Window mode and size are saved and loaded.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))
	ViewSettings.set_window_fullscreen(true, CFG)
	ViewSettings.set_window_size(Vector2i(1600, 900), CFG)
	ViewSettings.window_fullscreen = false
	ViewSettings.window_size = Vector2i.ZERO
	ViewSettings.load_settings(CFG)
	_check(ViewSettings.window_fullscreen, "full screen loaded")
	_check(ViewSettings.window_size == Vector2i(1600, 900), "size loaded: %s" % str(ViewSettings.window_size))
	ViewSettings.set_window_fullscreen(false, CFG)
	ViewSettings.load_settings(CFG)
	_check(not ViewSettings.window_fullscreen and ViewSettings.window_size == Vector2i(1600, 900), "mode off keeps the size")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))
	ViewSettings.window_fullscreen = false
	ViewSettings.window_size = Vector2i.ZERO

	# The sizes offered fit the screen.
	var small := DesktopShell.resolutions(Vector2i(1366, 768))
	_check(small == [Vector2i(1280, 720)], "a 1366x768 screen offers 1280x720 only: %s" % str(small))
	var big := DesktopShell.resolutions(Vector2i(2560, 1440))
	_check(Vector2i(2560, 1440) not in big and Vector2i(1920, 1080) in big, "a 1440p screen offers up to 1920x1080: %s" % str(big))
	_check(DesktopShell.resolutions(Vector2i(100, 100)).size() == 1, "a tiny screen still offers one size")

	DesktopShell.forced_web = -1
	for f in _failures:
		print("FAIL: ", f)
	print("test_desktop_shell: %s" % ("PASS" if _failures.is_empty() else "FAILED (%d)" % _failures.size()))
	quit(0 if _failures.is_empty() else 1)
