class_name AutoSettings
extends RefCounted
## The account's Combat options (docs/design/combat-options.md): the mask of
## attack kinds the player's fighters fire by themselves (`AutoFlags`). One
## setting for every character and every game mode, saved in the account's
## folder (`SavePaths`) as `combat.cfg`, read by the game when it builds a
## tick's input (`InputBindings.sim_input`), never by the sim. The default is
## Manual: nothing automated.

const FILE := "combat.cfg"

## Set by a screen that needs a fixed mask whatever was saved (the Tutorial's
## lessons are played by hand): -1 follows the saved setting.
static var forced := -1
static var _mask := 0
static var _loaded_from := "?"


static func _path() -> String:
	return (SavePaths.folder if SavePaths.folder != "" else "user:/") + "/" + FILE


## The mask in force.
static func flags() -> int:
	if forced >= 0:
		return forced
	var path := _path()
	if _loaded_from != path:
		_load(path)
	return _mask


static func _load(path: String) -> void:
	_loaded_from = path
	_mask = 0
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		_mask = int(cfg.get_value("combat", "auto_flags", 0)) & AutoFlags.ALL


static func set_flags(mask: int) -> void:
	var path := _path()
	_loaded_from = path
	_mask = mask & AutoFlags.ALL
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("combat", "auto_flags", _mask)
	cfg.save(path)


## Whether the first-fight card (CombatAskCard) has been answered or dismissed on
## this account: it is asked once.
static func asked() -> bool:
	var cfg := ConfigFile.new()
	return cfg.load(_path()) == OK and bool(cfg.get_value("combat", "asked", false))


static func mark_asked() -> void:
	var cfg := ConfigFile.new()
	cfg.load(_path())
	cfg.set_value("combat", "asked", true)
	cfg.save(_path())


## The saved setting as a plain dictionary for the account's vault ({} when
## nothing was ever saved), and the other way round: the vault's copy replaces
## the file (VaultSync).
static func export() -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(_path()) != OK:
		return {}
	return {"auto_flags": int(cfg.get_value("combat", "auto_flags", 0)) & AutoFlags.ALL,
			"asked": bool(cfg.get_value("combat", "asked", false))}


static func import_settings(d: Dictionary) -> void:
	if d.is_empty():
		return
	var cfg := ConfigFile.new()
	cfg.load(_path())
	if d.has("auto_flags"):
		cfg.set_value("combat", "auto_flags", int(d.auto_flags) & AutoFlags.ALL)
	if d.has("asked"):
		cfg.set_value("combat", "asked", bool(d.asked) or bool(cfg.get_value("combat", "asked", false)))
	cfg.save(_path())
	_loaded_from = "?"


static func set_kind(kind: int, on: bool) -> void:
	set_flags((flags() | kind) if on else (flags() & ~kind))


## The preset's name ("Manual", "Survivor", "Fully") or "Custom".
static func preset_name() -> String:
	return AutoFlags.preset_name(flags())
