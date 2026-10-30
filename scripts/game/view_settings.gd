class_name ViewSettings
extends RefCounted
## Settings that only change how the game looks (saved to user://view.cfg, read
## by the view, never by the sim): for now the screen shake switch, an
## accessibility option.

const PATH := "user://view.cfg"

## Whether heavy blows shake the screen.
static var screen_shake := true
static var _loaded := false

## Melee attack timing overlay: the move's hitbox fills during startup, is solid
## during active frames, and the fighter is tinted during recovery.
enum Timing { OFF, MINE, EVERYONE }
const TIMING_NAMES := ["Off", "Mine only", "Everyone"]
static var timing_overlay := Timing.MINE


static func load_settings(path := PATH) -> void:
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		screen_shake = bool(cfg.get_value("view", "screen_shake", true))
		timing_overlay = clampi(int(cfg.get_value("view", "timing_overlay", Timing.MINE)), Timing.OFF, Timing.EVERYONE)


static func timing_mode() -> int:
	if not _loaded:
		load_settings()
	return timing_overlay


static func set_timing_overlay(mode: int, path := PATH) -> void:
	_loaded = true
	timing_overlay = clampi(mode, Timing.OFF, Timing.EVERYONE)
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("view", "timing_overlay", timing_overlay)
	cfg.save(path)


static func shake_enabled() -> bool:
	if not _loaded:
		load_settings()
	return screen_shake


static func set_screen_shake(on: bool, path := PATH) -> void:
	_loaded = true
	screen_shake = on
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("view", "screen_shake", on)
	cfg.save(path)
