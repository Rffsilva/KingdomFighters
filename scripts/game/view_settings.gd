class_name ViewSettings
extends RefCounted
## Settings that only change how the game looks (saved to user://view.cfg, read
## by the view, never by the sim): for now the screen shake switch, an
## accessibility option.

const PATH := "user://view.cfg"

## Whether heavy blows shake the screen.
static var screen_shake := true
static var _loaded := false


static func load_settings(path := PATH) -> void:
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		screen_shake = bool(cfg.get_value("view", "screen_shake", true))


static func shake_enabled() -> bool:
	if not _loaded:
		load_settings()
	return screen_shake


static func set_screen_shake(on: bool, path := PATH) -> void:
	_loaded = true
	screen_shake = on
	var cfg := ConfigFile.new()
	cfg.set_value("view", "screen_shake", on)
	cfg.save(path)
