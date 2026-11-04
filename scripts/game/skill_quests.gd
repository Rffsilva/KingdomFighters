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
## A boss trophy's quest before the character has met that boss.
const HIDDEN_BOSS := "Defeat a boss you have yet to meet"
## The quest flag that sends the guide arrow to the Skill book after the first
## Skill a quest teaches (cleared when the book opens).
const BOOK_NEW := "book_new"
const BOOK_SEEN := "book_seen"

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


## The themes `sheet` can see in the Skill book, the quest log and the tracker.
## Weapon and class themes are always there (they are the character's own);
## the rest show once the character has met what they ask for, so a new player
## sees no Skeleton page before a first Skeleton falls:
## - a Race theme after one kill of that race (`kills_<race>`),
## - Boss trophies after meeting a first boss (`seen_<boss>`),
## - a Deed (Ascension, Perfect parries, Survivor minutes, Duel Pit wins) after
##   its counter has moved once.
## Reaching a count still teaches its Skill whether it is shown or not.
static func visible_themes(sheet: CharacterSheet) -> Array:
	var out := []
	for t in themes(sheet.archetype):
		if is_visible(sheet, t):
			out.append(t)
	return out


static func is_visible(sheet: CharacterSheet, t: Dictionary) -> bool:
	match str(t.family):
		"Weapon", "Class":
			return true
		"Boss":
			for key in sheet.quest_flags:
				if str(key).begins_with(PREFIX + "seen_") and int(sheet.quest_flags[key]) > 0:
					return true
			return false
	# Race and Deed themes: their counter has moved, or a Skill is learned.
	if value(sheet, t) > 0:
		return true
	for step in t.steps:
		var a := skill_of(step)
		if a != null and sheet.knows(a):
			return true
	return false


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


## The quest line `sheet` reads: a boss trophy hides the boss's name until the
## character has met it (fought it once, `seen_<unit>`).
static func quest_text_for(sheet: CharacterSheet, t: Dictionary, step: Dictionary) -> String:
	if not met(sheet, step):
		return HIDDEN_BOSS
	return quest_text(t, step)


## Whether `sheet` has met the boss of a trophy step (true for other steps).
static func met(sheet: CharacterSheet, step: Dictionary) -> bool:
	var counter := str(step.get("counter", ""))
	if not counter.begins_with("boss_"):
		return true
	return int(sheet.quest_flags.get(PREFIX + "seen_" + counter.trim_prefix("boss_"), 0)) > 0


## The theme whose next step `sheet` is closest to finishing (by share of its
## count), as {theme, step, have}; {} when every theme is done. Boss trophies
## not met yet are left out.
static func closest(sheet: CharacterSheet) -> Dictionary:
	var best := {}
	var best_share := -1
	for t in visible_themes(sheet):
		for step in t.steps:
			var a := skill_of(step)
			if a == null or sheet.knows(a) or not met(sheet, step):
				continue
			var have := step_value(sheet, t, step)
			var share := mini(have, int(step.count)) * 1000 / maxi(1, int(step.count))
			if share > best_share:
				best_share = share
				best = {"theme": t, "step": step, "have": have}
			if not step.has("counter"):
				break
	return best


## The tracker's line for the closest Skill quest: "Skill quest: Melee, 120 / 200
## hits", "" when none is left.
static func tracker_line(sheet: CharacterSheet) -> String:
	var c := closest(sheet)
	if c.is_empty():
		return ""
	var a := skill_of(c.step)
	return "Skill quest (%s): %s  %d / %d" % [c.theme.name, a.display_name if a else "?",
		mini(int(c.have), int(c.step.count)), int(c.step.count)]


## Equips learned Skill `a` from the book: a Super in the Super slot, a Special
## in an empty Special slot, or else in place of the one equipped longest ago
## (`last` is the Special slot the book filled last, -1 for none). Returns the
## slot it went in, or -1 when it can't be worn (not learned, stats or weapons).
static func equip(sheet: CharacterSheet, a: ActionData, p: FighterStats, last := -1) -> int:
	if a == null or not sheet.knows(a) or not CharacterSheet.meets(a, p) \
			or not CharacterSheet.usable(a, CharacterSheet.hands(p)):
		return -1
	var kind := CharacterSheet.Kind.SPECIAL if a.is_special else CharacterSheet.Kind.SUPER
	var slots: Array[int] = []
	for k in CharacterSheet.SET_SIZE:
		if CharacterSheet.SET_KINDS[k] == kind:
			if sheet.set_skills[k] == a:
				return k
			slots.append(k)
	if slots.is_empty():
		return -1
	var target := slots[0]
	for k in slots:
		if sheet.set_skills[k] == null:
			target = k
			break
	if sheet.set_skills[target] != null and slots.size() > 1 and last == target:
		target = slots[1] if slots[0] == last else slots[0]
	sheet.set_skills[target] = a
	return target


## Learns every Skill whose count `sheet` has reached, equipping it in an
## empty slot of its kind. Returns the Skills learned now.
static func learn_earned(sheet: CharacterSheet) -> Array[ActionData]:
	var out: Array[ActionData] = []
	var earned := false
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
			# A ladder's first Skill (count 0) comes with the stats, not a quest.
			if int(step.count) > 0:
				earned = true
	if earned and int(sheet.quest_flags.get(BOOK_SEEN, 0)) == 0:
		sheet.quest_flags[BOOK_NEW] = 1
	return out


## Adds `percent`% of `n` to a counter of `sheet`, keeping what is short of a
## whole count for next time (`<counter>%`, in hundredths).
static func add_share(sheet: CharacterSheet, counter: String, n: int, percent: int) -> void:
	if percent >= 100:
		add(sheet, counter, n)
		return
	var key := PREFIX + counter + "%"
	var total := int(sheet.quest_flags.get(key, 0)) + n * maxi(percent, 0)
	add(sheet, counter, total / 100)
	if total % 100 > 0:
		sheet.quest_flags[key] = total % 100
	else:
		sheet.quest_flags.erase(key)


## Adds `n` to a counter of `sheet`.
static func add(sheet: CharacterSheet, counter: String, n: int) -> void:
	if n > 0:
		sheet.quest_flags[PREFIX + counter] = int(sheet.quest_flags.get(PREFIX + counter, 0)) + n
