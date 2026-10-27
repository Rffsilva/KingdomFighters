class_name SkillPurposes
extends RefCounted
## A Skill's primary purpose (docs/design/skill-purposes.md), read from
## data/skill_purposes.json, written by tools/skill_purposes.py.

const PATH := "res://data/skill_purposes.json"

static var _data := {}


static func _load() -> Dictionary:
	if _data.is_empty() and FileAccess.file_exists(PATH):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			_data = parsed
	return _data


## The purpose id of a Skill ("" if it has none).
static func id_for(skill: ActionData) -> String:
	if skill == null:
		return ""
	return _load().get("skills", {}).get(skill.resource_path, "")


## The purpose's name ("Combo starter"), "" if the Skill has none.
static func name_for(skill: ActionData) -> String:
	return _load().get("purposes", {}).get(id_for(skill), {}).get("name", "")


## Every purpose id in display order.
static func ids() -> Array:
	return _load().get("order", [])


static func name_of(id: String) -> String:
	return _load().get("purposes", {}).get(id, {}).get("name", "")


static func text_of(id: String) -> String:
	return _load().get("purposes", {}).get(id, {}).get("text", "")
