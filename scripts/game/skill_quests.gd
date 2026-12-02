class_name SkillQuests
extends RefCounted
## Skill quests (skill rework 2 step 4, docs/design/skill-rework.md sections 4
## and 11; reworded and recounted by Skill quests v3, docs/design/skill-quests.md;
## numbers Proposed): every Skill past the starting kit is learned by a theme's
## quest. A theme (Melee, Ranged, Magic, Holy, Bare hands, or a class unique:
## Hyperarmor, Familiars, Mark, Healing) is a ladder of Skills in order of their
## stat requirement. Each step has its own kind (data/skill_quests.json,
## written by tools/gen_skill_quests.gd): its stats, a level, a count of
## something the player does (its `counter`: hits with the Skill just learned,
## Perfect parries, Combo chains, Health healed...) or a feat, the best of one
## run (`best:<counter>`). A step only asks for what the character can already
## do: the universal kit or what an earlier step of the ladder taught
## (`needs`, checked by `needs_of` and tests/test_skill_quests.gd). The
## counters live in the character's quest_flags as "skillq:<counter>", fed by
## SuperTally in dungeons, Survivor runs and the Duel Pit; a ladder's own steps
## count in "skillq:<counter>@<ladder>" from the moment it is shown. They run
## on their own: no need to take them at the Helper.

const PATH := "res://data/skill_quests.json"
const PREFIX := "skillq:"
## A boss trophy's quest before the character has met that boss.
const HIDDEN_BOSS := "Defeat a boss you have yet to meet"
## A deed shows its hint, not its count, until this share of the step is done.
const DEED_REVEAL_PERCENT := 20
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
	var out: Array = data().get("all", []).duplicate()
	out.append_array(data().get(String(archetype), []))
	return out


## The themes `sheet` can see in the Skill book, the quest log and the tracker.
## Weapon and class themes are always there (they are the character's own);
## the rest show once the character has met what they ask for, so a new player
## sees no Skeleton page before a first Skeleton falls:
## - a Race theme after one kill of that race (`kills_<race>`),
## - Boss trophies after meeting a first boss (`seen_<boss>`),
## - a Deed (Perfect parries, Survivor minutes, Duel Pit wins) after its
##   counter has moved once; the Ascension (no counter: it needs stats only)
##   always shows.
## Reaching a count still teaches its Skill whether it is shown or not.
static func visible_themes(sheet: CharacterSheet) -> Array:
	var out := []
	var p := sheet.fighter_stats()
	for t in themes(sheet.archetype):
		if is_visible(sheet, t, p):
			out.append(t)
	return out


## Whether `t` is shown to `sheet`. A weapon or class ladder shows once the
## character's stats meet its first Skill (you see no quests for stats you do
## not have; quests are not locked by archetype), and a ladder that asks for no
## stats once the one before it is learned.
static func is_visible(sheet: CharacterSheet, t: Dictionary, p: FighterStats = null) -> bool:
	match str(t.family):
		"Weapon", "Class":
			var a := skill_of(t.steps[0])
			if a != null and sheet.knows(a):
				return true
			if t.has("after"):
				var before := theme(sheet.archetype, str(t.after))
				return not before.is_empty() and next_step(sheet, before).is_empty()
			return a != null and CharacterSheet.meets(a, p if p != null else sheet.fighter_stats())
		"Boss":
			for key in sheet.quest_flags:
				if str(key).begins_with(PREFIX + "seen_") and int(sheet.quest_flags[key]) > 0:
					return true
			return false
	# The Ascension has no counter: its page is always there.
	if str(t.get("counter", "")) == "":
		return true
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
	return int(sheet.quest_flags.get(counter_key(t), 0))


## The flag a ladder counts in: its own for a weapon or class ladder (it counts
## only while it is shown), else the shared counter.
static func counter_key(t: Dictionary) -> String:
	if t.get("own", false):
		return "%s%s@%s" % [PREFIX, t.counter, t.id]
	return PREFIX + str(t.counter)


## How far `sheet` is on a step: its own counter when it has one (a ladder's
## step counts in the ladder's own key, a feat or a boss trophy in the shared
## one), else its theme's.
static func step_value(sheet: CharacterSheet, t: Dictionary, step: Dictionary) -> int:
	if step.has("counter"):
		return int(sheet.quest_flags.get(step_key(t, step), 0))
	return value(sheet, t)


## The flag a step counts in.
static func step_key(t: Dictionary, step: Dictionary) -> String:
	var c := str(step.counter)
	if t.get("own", false) and not c.begins_with("best:"):
		return "%s%s@%s" % [PREFIX, c, t.id]
	return PREFIX + c


## Whether a theme's steps are learned in order (every ladder; the Boss
## trophies are learned in any order, each by its own boss).
static func in_order(t: Dictionary) -> bool:
	return str(t.get("family", "")) != "Boss"


## How far `sheet` is on a step, as Vector2i(have, need): its count, its level
## (a level step) or its stats (a stats step: the points it has, each stat
## capped at its requirement, over the requirements). (0, 0) for nothing.
static func goal(sheet: CharacterSheet, t: Dictionary, step: Dictionary, p: FighterStats = null) -> Vector2i:
	if step.has("level"):
		return Vector2i(mini(sheet.level, int(step.level)), int(step.level))
	if step.get("needs_stats", false):
		var a := skill_of(step)
		if a == null:
			return Vector2i.ZERO
		if p == null:
			p = sheet.fighter_stats()
		var have := 0
		var need := 0
		for pair in stat_needs(a, p):
			have += mini(pair[1], pair[2])
			need += pair[2]
		return Vector2i(have, need)
	return Vector2i(mini(step_value(sheet, t, step), int(step.count)), int(step.count))


## The stats Skill `a` asks for, as [name, have, need] for each.
static func stat_needs(a: ActionData, p: FighterStats) -> Array:
	var out := []
	for row in [["Strength", p.strength, a.requires_strength], ["Intelligence", p.intelligence, a.requires_intelligence],
			["Precision", p.dexterity, a.requires_dexterity], ["Spirit", p.spirit, a.requires_spirit]]:
		if int(row[2]) > 0:
			out.append([row[0], row[1], a.base_requirement(int(row[2]))])
	return out


# --- What a step may ask for (rule 1: always achievable) ---

## What Skill `a` gives a ladder once learned (its stages and trails too):
## "heal", "mark", "familiar", "hyperarmor", "projectile", "status_<id>" for
## each status it inflicts, "hits" when it can hit, and "skill:<id>".
static func features_of(a: ActionData) -> Dictionary:
	var out := {"skill:%s" % a.id: true}
	var todo: Array[ActionData] = [a]
	var seen := 0
	while not todo.is_empty() and seen < 12:
		var stage: ActionData = todo.pop_back()
		seen += 1
		if stage == null:
			continue
		if stage.hyperarmor_percent > 0:
			out["hyperarmor"] = true
		if stage.mark_percent > 0:
			out["mark"] = true
		if stage.heal > 0:
			out["heal"] = true
		if stage.hit_status != null:
			out["status_%s" % stage.hit_status.id] = true
		if stage.has_melee_hitbox():
			out["hits"] = true
		if stage.projectile != null:
			out["projectile"] = true
			if stage.projectile.familiar:
				out["familiar"] = true
			if stage.projectile.heal_pulse > 0:
				out["heal"] = true
			else:
				out["hits"] = true
		todo.append(stage.next_action)
		todo.append(stage.trail_action)
	return out


## The feature a counter needs ("" for the universal kit: Combo, Unique,
## Defend, Dodge, the Super gauge and the starting kit's Specials and Super).
static func needs_of(counter: String) -> String:
	var c := counter.trim_prefix("best:")
	if c.begins_with("use:") or c.begins_with("cast:"):
		return "skill:" + c.get_slice(":", 1)
	if c.begins_with("status_"):
		return c
	match c:
		"healed": return "heal"
		"mark_hits": return "mark"
		"familiar_hits": return "familiar"
		"armored_hits": return "hyperarmor"
		"far_hits": return "projectile"
	return ""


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
	if deed_hidden(sheet, t, step):
		return str(t.hint)
	return quest_text(t, step)


## Whether a deed's exact count is still a secret: its theme gives a hint, and
## the character is not yet DEED_REVEAL_PERCENT of the way to the step's count
## (a Skill already learned has nothing left to hide).
static func deed_hidden(sheet: CharacterSheet, t: Dictionary, step: Dictionary) -> bool:
	if str(t.get("family", "")) != "Deed" or str(t.get("hint", "")) == "" or int(step.count) <= 0:
		return false
	var a := skill_of(step)
	if a != null and sheet.knows(a):
		return false
	return step_value(sheet, t, step) * 100 < int(step.count) * DEED_REVEAL_PERCENT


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
			if int(step.count) == 0:
				break # a stats or level lock: nothing to count
			var have := step_value(sheet, t, step)
			var share := mini(have, int(step.count)) * 1000 / maxi(1, int(step.count))
			if share > best_share:
				best_share = share
				best = {"theme": t, "step": step, "have": have}
			if in_order(t):
				break
	return best


## The tracker's line for the closest Skill quest: "Skill quest: Melee, 120 / 200
## hits", "" when none is left.
static func tracker_line(sheet: CharacterSheet) -> String:
	var c := closest(sheet)
	if c.is_empty():
		return ""
	var a := skill_of(c.step)
	if deed_hidden(sheet, c.theme, c.step):
		return "Skill quest (%s): %s" % [c.theme.name, c.theme.hint]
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
	var p := sheet.fighter_stats()
	for t in themes(sheet.archetype):
		if t.family in ["Weapon", "Class"] and not is_visible(sheet, t, p):
			continue
		for step in t.steps:
			if step.has("level") and sheet.level < int(step.level):
				break
			if step_value(sheet, t, step) < int(step.count):
				if not in_order(t):
					continue
				break
			var a := skill_of(step)
			if a == null or sheet.knows(a):
				continue
			# A stats step (the Ascension) waits for the stats.
			if step.get("needs_stats", false) and not CharacterSheet.meets(a, p):
				break
			var kind := CharacterSheet.Kind.SPECIAL if a.is_special else CharacterSheet.Kind.SUPER
			sheet.learned(kind).append(a)
			sheet.equip_new(a, kind)
			out.append(a)
			# A ladder's first Skill (count 0) comes with the stats, not a quest;
			# the Ascension's stats are a quest.
			if int(step.count) > 0 or (step.get("needs_stats", false) and not t.family in ["Weapon", "Class"]):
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
	if n <= 0:
		return
	# The Library: a share more progress, the part short of a whole count kept for next time.
	n = YardPerks.boosted(n, YardPerks.library_percent, sheet.quest_flags, PREFIX + counter + "+%")
	sheet.quest_flags[PREFIX + counter] = int(sheet.quest_flags.get(PREFIX + counter, 0)) + n
	# The shown ladders with a step on this counter count it too.
	var p: FighterStats = null
	for t in ladders_on(sheet.archetype, counter):
		if p == null:
			p = sheet.fighter_stats()
		if is_visible(sheet, t, p):
			var key := "%s%s@%s" % [PREFIX, counter, t.id]
			sheet.quest_flags[key] = int(sheet.quest_flags.get(key, 0)) + n


static var _on := {}


## The ladders of `archetype` (own counters) with a step counting `counter`.
static func ladders_on(archetype: StringName, counter: String) -> Array:
	if not _on.has(archetype):
		var index := {}
		for t in themes(archetype):
			if not t.get("own", false):
				continue
			var counters := {}
			for step in t.steps:
				if step.has("counter"):
					counters[str(step.counter)] = true
			for c in counters:
				if not index.has(c):
					index[c] = []
				index[c].append(t)
		_on[archetype] = index
	return _on[archetype].get(counter, [])


## "120 / 200" for a counted step, "Level 8 / 12" for a level step, "Strength
## 84 / 122" for a stats step (the Ascension), "" for a step with nothing to
## show (a ladder's first Skill, a deed still hidden).
static func progress_text(sheet: CharacterSheet, t: Dictionary, step: Dictionary) -> String:
	if step.has("level"):
		return "Level %d / %d" % [sheet.level, int(step.level)]
	if step.get("needs_stats", false):
		var a := skill_of(step)
		if a == null:
			return ""
		var parts := []
		for row in stat_needs(a, sheet.fighter_stats()):
			parts.append("%s %d / %d" % row)
		return ", ".join(parts)
	if int(step.count) == 0 or deed_hidden(sheet, t, step):
		return ""
	return "%d / %d" % [mini(step_value(sheet, t, step), int(step.count)), int(step.count)]
