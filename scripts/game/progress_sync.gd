class_name ProgressSync
extends RefCounted
## What a player has already been taught, as a plain dictionary for the account's
## vault (docs/design/server.md, the account's vault): the finished Tutorial
## lessons, the Kingdom tour (offered, stops done), the tips already told and the
## Gatekeeper's last dungeon. On a device these live in `tutorial.cfg`,
## `tips.cfg` and `gate.cfg`; `VaultSync` sends them with the Combat options so a
## new device does not teach a known player again. Taking the account's copy
## only ever adds (a lesson done anywhere is done), apart from the gate's choice,
## which is replaced.

## Where the Tutorial's lessons are kept (tests use their own file); the tour
## and the tips have a `save_path` of their own.
static var tutorial_path := "user://tutorial.cfg"


## {} when nothing was ever saved.
static func export() -> Dictionary:
	var out := {}
	var cfg := ConfigFile.new()
	if cfg.load(tutorial_path) == OK:
		var lessons := _names(cfg.get_value("tutorial", "completed", []))
		if not lessons.is_empty():
			out["lessons"] = lessons
	var tour := ConfigFile.new()
	if tour.load(KingdomTour.save_path) == OK:
		if bool(tour.get_value(KingdomTour.SECTION, "offered", false)):
			out["tour_offered"] = true
		var done := _names(tour.get_value(KingdomTour.SECTION, "done", []))
		if not done.is_empty():
			out["tour_done"] = done
	var tips := ConfigFile.new()
	if tips.load(Tips.save_path) == OK:
		var shown := _names(tips.get_value(Tips.SECTION, "shown", []))
		if not shown.is_empty():
			out["tips"] = shown
	var gate := ConfigFile.new()
	if gate.load(_gate_path()) == OK and int(gate.get_value("gate", "theme", -1)) >= 0:
		out["gate"] = [int(gate.get_value("gate", "theme", -1)), int(gate.get_value("gate", "level", 0))]
	return out


## The account's copy joins this device's.
static func import_progress(d: Dictionary) -> void:
	if d.is_empty():
		return
	_join(tutorial_path, "tutorial", "completed", d.get("lessons"))
	_join(KingdomTour.save_path, KingdomTour.SECTION, "done", d.get("tour_done"))
	if d.get("tour_offered") is bool and d.tour_offered:
		var tour := ConfigFile.new()
		tour.load(KingdomTour.save_path)
		tour.set_value(KingdomTour.SECTION, "offered", true)
		tour.save(KingdomTour.save_path)
	if _join(Tips.save_path, Tips.SECTION, "shown", d.get("tips")):
		Tips.load_again()
	var gate: Variant = d.get("gate")
	if gate is Array and gate.size() == 2:
		var cfg := ConfigFile.new()
		cfg.set_value("gate", "theme", int(gate[0]))
		cfg.set_value("gate", "level", int(gate[1]))
		cfg.save(_gate_path())


## The Gatekeeper's memory (`dungeon_gate.gd`, `_memory_path`).
static func _gate_path() -> String:
	return (SavePaths.folder if SavePaths.folder != "" else "user:/") + "/gate.cfg"


## "16_specials" -> "specials", as the Tutorial saves a lesson (`tutorial.gd`, `_strip_number`).
static func _strip_number(key: String) -> String:
	var cut := key.find("_")
	if cut > 0 and key.left(cut).is_valid_int():
		return key.substr(cut + 1)
	return key


## Adds `more` to the list saved under section / key; true when it grew.
static func _join(path: String, section: String, key: String, more: Variant) -> bool:
	if not more is Array or more.is_empty():
		return false
	var cfg := ConfigFile.new()
	cfg.load(path)
	# The Tutorial saves lessons by name; an older file may hold numbered ones.
	var lessons := section == "tutorial"
	var names := []
	for n in _names(cfg.get_value(section, key, [])):
		names.append(_strip_number(n) if lessons else n)
	var grew := false
	for n in more:
		var name: String = _strip_number(str(n)) if lessons else str(n)
		if not names.has(name):
			names.append(name)
			grew = true
	if grew:
		cfg.set_value(section, key, names)
		cfg.save(path)
	return grew


static func _names(list: Variant) -> Array:
	var out := []
	if list is Array:
		for n in list:
			out.append(str(n))
	out.sort()
	return out
