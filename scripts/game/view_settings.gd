class_name ViewSettings
extends RefCounted
## Settings that only change how the game looks (saved to user://view.cfg, read
## by the view, never by the sim): for now the screen shake switch, an
## accessibility option.

const PATH := "user://view.cfg"

## Whether heavy blows shake the screen.
static var screen_shake := true
## The quiet HUD (2026-11-02): Barrier, poise and Delayed damage show only while
## they hold a value. This switch forces their empty slots on all the time.
static var all_gauges := false
## Whether the guide arrow, the one line tips and the first run button legend show
## (2026-11-02, docs/design/guidance.md). On by default; the Display tab switches it.
static var hints := true
## Reduced effects (2026-11-05): fewer things alive in the Open World and no weather. Unset, it is on for touch screens
## (zero configuration: nothing to set), off elsewhere.
static var reduced_effects := -1
## Touch layout options (2026-11-06, create-mobile-controls): how opaque the on-screen
## controls are (0.25 to 1), whether a button press buzzes (phones that can), and the
## mirror that puts the stick on the right and the buttons on the left.
const TOUCH_OPACITY_MIN := 0.25
static var touch_opacity := 1.0
static var touch_haptics := true
static var touch_left_handed := false
## Desktop window (2026-11-12, Steam release): full screen or windowed, and the windowed size.
## Unset (size 0) means "leave the window as the engine opened it". Desktop only: the web
## page's full screen needs a user gesture, so it is never remembered there.
static var window_fullscreen := false
static var window_size := Vector2i.ZERO
static var _loaded := false

## Melee attack timing overlay: the move's hitbox fills during startup, is solid
## during active frames, and the fighter is tinted during recovery.
## Each kind of fighter is a checkbox (a bit of `timing_overlay`): the fighter
## you follow, allies, and the enemy types. Bosses is on by default (2026-11-01);
## saves from before that gain it once (`timing_v2`), a later choice is kept.
enum Timing { MINE = 1, ALLIES = 2, BOSSES = 4, SOLDIERS = 8, FIGHTERS = 16 }
const TIMING_ALL := 31
const TIMING_NAMES := {
	Timing.MINE: "Mine",
	Timing.ALLIES: "Allies",
	Timing.BOSSES: "Bosses",
	Timing.SOLDIERS: "Soldiers",
	Timing.FIGHTERS: "Fighters",
}
static var timing_overlay: int = Timing.BOSSES


static func load_settings(path := PATH) -> void:
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		screen_shake = bool(cfg.get_value("view", "screen_shake", true))
		all_gauges = bool(cfg.get_value("view", "all_gauges", false))
		hints = bool(cfg.get_value("view", "hints", true))
		reduced_effects = int(cfg.get_value("view", "reduced_effects", -1))
		touch_opacity = clampf(float(cfg.get_value("view", "touch_opacity", 1.0)), TOUCH_OPACITY_MIN, 1.0)
		touch_haptics = bool(cfg.get_value("view", "touch_haptics", true))
		touch_left_handed = bool(cfg.get_value("view", "touch_left_handed", false))
		window_fullscreen = bool(cfg.get_value("view", "window_fullscreen", false))
		window_size = Vector2i(int(cfg.get_value("view", "window_width", 0)), int(cfg.get_value("view", "window_height", 0)))
		if cfg.has_section_key("view", "timing_kinds"):
			timing_overlay = int(cfg.get_value("view", "timing_kinds", 0)) & TIMING_ALL
		elif cfg.has_section_key("view", "timing_overlay"):
			# The old three-way setting: 0 Off, 1 Mine only, 2 Everyone.
			var old := int(cfg.get_value("view", "timing_overlay", 0))
			timing_overlay = TIMING_ALL if old == 2 else (Timing.MINE if old == 1 else 0)
		else:
			timing_overlay = Timing.BOSSES
		if not cfg.has_section_key("view", "timing_v2") and cfg.has_section_key("view", "timing_kinds"):
			# A save from when the default was Off: boss timing joins it once.
			timing_overlay |= int(Timing.BOSSES)


## Remembers whether the desktop window is full screen.
static func set_window_fullscreen(on: bool, path := PATH) -> void:
	_loaded = true
	window_fullscreen = on
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("view", "window_fullscreen", on)
	cfg.save(path)


## Remembers the desktop window's windowed size.
static func set_window_size(size: Vector2i, path := PATH) -> void:
	_loaded = true
	window_size = size
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("view", "window_width", size.x)
	cfg.set_value("view", "window_height", size.y)
	cfg.save(path)


static func timing_mode() -> int:
	if not _loaded:
		load_settings()
	return timing_overlay


## Turns the overlay on or off for one kind of fighter (a `Timing` value).
static func set_timing_kind(kind: int, on: bool, path := PATH) -> void:
	set_timing_overlay((timing_mode() | kind) if on else (timing_mode() & ~kind), path)


static func set_timing_overlay(mask: int, path := PATH) -> void:
	_loaded = true
	timing_overlay = mask & TIMING_ALL
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("view", "timing_kinds", timing_overlay)
	cfg.set_value("view", "timing_v2", true)
	cfg.save(path)


static func shake_enabled() -> bool:
	if not _loaded:
		load_settings()
	return screen_shake


static func gauges_forced() -> bool:
	if not _loaded:
		load_settings()
	return all_gauges


static func set_all_gauges(on: bool, path := PATH) -> void:
	_loaded = true
	all_gauges = on
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("view", "all_gauges", on)
	cfg.save(path)


static func set_screen_shake(on: bool, path := PATH) -> void:
	_loaded = true
	screen_shake = on
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("view", "screen_shake", on)
	cfg.save(path)


static func hints_enabled() -> bool:
	if not _loaded:
		load_settings()
	return hints


static func set_hints(on: bool, path := PATH) -> void:
	_loaded = true
	hints = on
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("view", "hints", on)
	cfg.save(path)


## Whether the Open World draws its reduced life: the saved choice, else on for touch screens.
static func reduced_effects_on() -> bool:
	if not _loaded:
		load_settings()
	if reduced_effects >= 0:
		return reduced_effects == 1
	return DisplayServer.is_touchscreen_available()


static func set_reduced_effects(on: bool, path := PATH) -> void:
	_loaded = true
	reduced_effects = 1 if on else 0
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("view", "reduced_effects", reduced_effects)
	cfg.save(path)


static func _ensure_loaded() -> void:
	if not _loaded:
		load_settings()


static func touch_opacity_value() -> float:
	_ensure_loaded()
	return touch_opacity


static func touch_haptics_on() -> bool:
	_ensure_loaded()
	return touch_haptics


static func touch_mirrored() -> bool:
	_ensure_loaded()
	return touch_left_handed


static func set_touch_opacity(value: float, path := PATH) -> void:
	_ensure_loaded()
	touch_opacity = clampf(value, TOUCH_OPACITY_MIN, 1.0)
	_save_key("touch_opacity", touch_opacity, path)


static func set_touch_haptics(on: bool, path := PATH) -> void:
	_ensure_loaded()
	touch_haptics = on
	_save_key("touch_haptics", on, path)


static func set_touch_left_handed(on: bool, path := PATH) -> void:
	_ensure_loaded()
	touch_left_handed = on
	_save_key("touch_left_handed", on, path)


static func _save_key(key: String, value: Variant, path: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("view", key, value)
	cfg.save(path)
