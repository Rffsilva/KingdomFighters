class_name SkillSwaps
extends RefCounted
## The Skills the trinity step 6a cut (2026-12-02, docs/content/skill-cut.md) and the kept Skill each
## one is swapped for when a saved character is read. The table is data (data/skill_swaps.json, written by
## tools/gen_skill_swaps.py): a cut Skill's id and the id of the closest kept Skill of the same class
## (same kind, school and purpose where possible, the nearest requirement). A save is never written
## with a cut Skill again, so the swap happens once, at load.

const TABLE_PATH := "res://data/skill_swaps.json"
const FOLDERS := ["res://data/specials/", "res://data/supers/"]

static var _table: Dictionary = {}
static var _loaded := false


## The id table (cut id -> kept id).
static func table() -> Dictionary:
	if not _loaded:
		_loaded = true
		var text := FileAccess.get_file_as_string(TABLE_PATH)
		var parsed = JSON.parse_string(text)
		if parsed is Dictionary:
			_table = parsed
	return _table


## Whether `path` is the file of a cut Skill.
static func is_cut(path: String) -> bool:
	return of(path) != path


## Whether `path` is a Skill file that is gone for good (the Skill audit of 2026-12-03 deleted the Skill files
## nothing used, docs/content/skill-cut.md): a save that names one drops it. A cut Skill is swapped instead.
static func is_gone(path: String) -> bool:
	for folder in FOLDERS:
		if path.begins_with(folder) and path.ends_with(".tres"):
			return not ResourceLoader.exists(path)
	return false


## Whether a saved key is swapped or dropped on load (cut or gone): its XP, tree points and quest state are not kept.
static func is_retired(path: String) -> bool:
	return is_cut(path) or is_gone(path)


## The path a saved Skill path is read as: the kept Skill's for a cut one, `path` itself otherwise.
static func of(path: String) -> String:
	for folder in FOLDERS:
		if path.begins_with(folder) and path.ends_with(".tres"):
			var id := path.trim_prefix(folder).trim_suffix(".tres")
			if table().has(id):
				return folder + String(table()[id]) + ".tres"
	return path
