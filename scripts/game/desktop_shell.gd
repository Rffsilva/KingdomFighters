class_name DesktopShell
extends RefCounted
## What makes the game a desktop program (Windows, Linux, macOS, run from the editor;
## docs/tech.md#desktop-builds): a Quit entry on the main menu, the window's mode and size
## remembered in `ViewSettings` (user://view.cfg), the version on the title, and the
## browser-only Online paths (the PeerJS rooms) left out. View side only; the web build is
## never changed by any of it: every function answers "web" before it does anything.

## The project's version (Project Settings > Application > Config > Version): the one place
## the number is written, shown on the desktop title.
const VERSION_SETTING := "application/config/version"
## Windowed sizes offered in Settings > Display (the game is 16:9), smallest first. A size
## larger than the screen is not offered.
const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160),
]
## How much of the screen a windowed size may fill (percent), leaving room for title bars.
const SCREEN_FIT_PERCENT := 95

## Tests set this to 1 (act as the web build) or 0 (act as a desktop build); -1 reads the
## real platform.
static var forced_web := -1
static var _applied := false


static func is_web() -> bool:
	if forced_web >= 0:
		return forced_web == 1
	return OS.has_feature("web")


## Windows, Linux or macOS, played in a window (not the browser, a phone or the server).
static func is_desktop() -> bool:
	if forced_web >= 0:
		return forced_web == 0
	return OS.has_feature("pc") and not OS.has_feature("web") and not OS.has_feature("dedicated_server")


## The main menu's Quit entry: a browser tab has nothing to quit.
static func has_quit() -> bool:
	return is_desktop()


## Window mode and size are options on desktop only.
static func has_window_options() -> bool:
	return is_desktop()


## The PeerJS rooms (Online Versus without an account) need the browser: the Online lobby
## hides their buttons on desktop. Online with the hosted server works everywhere.
static func has_peerjs_rooms() -> bool:
	return is_web()


static func version() -> String:
	return str(ProjectSettings.get_setting(VERSION_SETTING, "0.0.0"))


## "Version 0.1.0", the line on the desktop title.
static func version_line() -> String:
	return "Version %s" % version()


## The windowed sizes this screen can hold.
static func resolutions(screen: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r in RESOLUTIONS:
		if screen == Vector2i.ZERO or (r.x * 100 <= screen.x * SCREEN_FIT_PERCENT and r.y * 100 <= screen.y * SCREEN_FIT_PERCENT):
			out.append(r)
	if out.is_empty():
		out.append(RESOLUTIONS[0])
	return out


## Puts the saved window mode and size on the window, once per run (the first main menu).
static func apply_saved() -> void:
	if _applied or not is_desktop() or DisplayServer.get_name() == "headless":
		return
	_applied = true
	ViewSettings.shake_enabled()  # loads view.cfg
	var size := ViewSettings.window_size
	if size != Vector2i.ZERO:
		apply_size(size)
	if ViewSettings.window_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


## Sets the windowed size and centers the window on its screen (nothing while full screen:
## the size is kept for when the window comes back).
static func apply_size(size: Vector2i) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		return
	DisplayServer.window_set_size(size)
	var screen := DisplayServer.window_get_current_screen()
	var area := DisplayServer.screen_get_usable_rect(screen)
	DisplayServer.window_set_position(area.position + (area.size - size) / 2)


## Leaves the game.
static func quit(tree: SceneTree) -> void:
	tree.quit()
