class_name SkillQuests
extends RefCounted
## Skill quests (skill rework 2 step 4, docs/design/skill-rework.md sections 4
## and 11; numbers Proposed): every Skill past the starting kit is learned by
## a theme's quest. A theme (Melee, Ranged, Magic, Holy, Bare hands, or a class
## unique: Hyperarmor, Familiars, Mark, Healing) is a chain of the archetype's
## Skills in order of their stat requirement, each learned when the theme's
## counter reaches its count (data/skill_quests.json, written by
## tools/gen_skill_quests.gd). The counters live in the character's
## quest_flags as "skillq:<counter>", fed by SuperTally in dungeons and
## Survivor runs. They run on their own: no need to take them at the Helper.

const PATH := "res://data/skill_quests.json"
const PREFIX := "skillq:"

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty() and FileAccess.file_exists(PATH):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			_data = parsed
	return _data


## The themes of `archetype` (dictionaries: id, name, family, counter, text, steps).
static func themes(archetype: StringName) -> Array:
	return data().get(String(archetype), [])


static func theme(archetype: StringName, id: String) -> Dictionary:
	for t in themes(archetype):
		if t.id == id:
			return t
	return {}


## How far `sheet` is on a theme's counter.
static func value(sheet: CharacterSheet, t: Dictionary) -> int:
	return int(sheet.quest_flags.get(PREFIX + str(t.counter), 0))


## How far `sheet` is on a step: its own counter when it has one (a boss
## trophy), else its theme's.
static func step_value(sheet: CharacterSheet, t: Dictionary, step: Dictionary) -> int:
	if step.has("counter"):
		return int(sheet.quest_flags.get(PREFIX + str(step.counter), 0))
	return value(sheet, t)


static func skill_of(step: Dictionary) -> ActionData:
	return load(str(step.skill)) as ActionData if ResourceLoader.exists(str(step.skill)) else null


## The first step of theme `t` whose Skill `sheet` doesn't know yet, {} when
## the theme is done.
static func next_step(sheet: CharacterSheet, t: Dictionary) -> Dictionary:
	for step in t.steps:
		var a := skill_of(step)
		if a != null and not sheet.knows(a):
			return step
	return {}


## The quest line of a step: "Land 200 hits with Melee weapons and Skills".
static func quest_text(t: Dictionary, step: Dictionary) -> String:
	var text := str(step.get("text", t.text))
	return text % int(step.count) if text.contains("%d") else text


## Learns every Skill whose count `sheet` has reached, equipping it in an
## empty slot of its kind. Returns the Skills learned now.
static func learn_earned(sheet: CharacterSheet) -> Array[ActionData]:
	var out: Array[ActionData] = []
	for t in themes(sheet.archetype):
		for step in t.steps:
			if step_value(sheet, t, step) < int(step.count):
				if step.has("counter"):
					continue
				break
			var a := skill_of(step)
			if a == null or sheet.knows(a):
				continue
			var kind := CharacterSheet.Kind.SPECIAL if a.is_special else CharacterSheet.Kind.SUPER
			sheet.learned(kind).append(a)
			sheet.equip_new(a, kind)
			out.append(a)
	return out


## Adds `n` to a counter of `sheet`.
static func add(sheet: CharacterSheet, counter: String, n: int) -> void:
	if n > 0:
		sheet.quest_flags[PREFIX + counter] = int(sheet.quest_flags.get(PREFIX + counter, 0)) + n
