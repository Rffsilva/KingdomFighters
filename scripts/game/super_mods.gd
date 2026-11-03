class_name SuperMods
extends RefCounted
## Super modifiers (skill rework 2, step 2b, docs/design/skill-rework.md
## section 10; numbers Proposed): every Super has 6 modifiers of its own
## (data/super_modifiers.json, written by tools/gen_super_modifiers.gd). The
## first one carried is free; each further one costs a bar more and adds
## DAMAGE_PER_BAR percent damage, up to the gauge's MAX_BARS. 3 come with the
## Super, the other 3 unlock through that Super's quests (counted in the
## character's quest_flags as "<key>:<Super id>", see SuperTally). The picks
## are baked into the Super with the Skill upgrades (SkillUpgrades.bake_kit),
## so the sim and Online never see them. A Super with no picks saved carries
## its first modifier (a new player needs no setup).

const PATH := "res://data/super_modifiers.json"
## The most bars a Super can cost: the gauge's size.
const MAX_BARS := 3
## Proposed: each paid bar (a modifier past the free one) adds this much damage.
const DAMAGE_PER_BAR := 35

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty() and FileAccess.file_exists(PATH):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			_data = parsed
	return _data


## The 6 modifiers of `skill` (dictionaries: id, name, text, fx, unlock), [] for a Special.
static func of(skill: ActionData) -> Array:
	if skill == null or skill.is_special:
		return []
	return data().get(skill.data_path(), [])


static func find(skill: ActionData, id: String) -> Dictionary:
	for m in of(skill):
		if m.id == id:
			return m
	return {}


## How many modifiers `skill` can carry: one free, then a bar each up to MAX_BARS.
static func max_picks(skill: ActionData) -> int:
	if skill == null:
		return 0
	return maxi(1, MAX_BARS - maxi(1, skill.super_cost) + 1)


## The bars `skill` costs carrying `picks`.
static func cost(skill: ActionData, picks: Array) -> int:
	return maxi(1, skill.super_cost) + maxi(0, picks.size() - 1)


## The quest progress of a locked modifier `m` for `flags` (a character's quest_flags): [have, need].
static func progress(skill: ActionData, m: Dictionary, flags: Dictionary) -> Array:
	var u: Dictionary = m.get("unlock", {})
	if u.is_empty():
		return [0, 0]
	return [int(flags.get(counter(u.key, skill), 0)), int(u.count)]


static func counter(key: String, skill: ActionData) -> String:
	return "%s:%s" % [key, skill.id]


static func unlocked(skill: ActionData, m: Dictionary, flags: Dictionary) -> bool:
	if not m.has("unlock"):
		return true
	var p := progress(skill, m, flags)
	return p[0] >= p[1]


## `picks` kept to modifiers `skill` has, are unlocked (when `flags` is given),
## each once, and fit the gauge.
static func cleaned(skill: ActionData, picks: Array, flags = null) -> Array:
	var out: Array = []
	for id in picks:
		var m := find(skill, str(id))
		if m.is_empty() or str(id) in out:
			continue
		if flags is Dictionary and not unlocked(skill, m, flags):
			continue
		if out.size() < max_picks(skill):
			out.append(str(id))
	return out


## What `skill` carries for a character whose saved picks are `saved`
## (Super file -> ids): the saved ones, or its first modifier when none are saved.
static func picks_for(skill: ActionData, saved: Dictionary, flags = null) -> Array:
	if skill == null or skill.is_special:
		return []
	var path := skill.data_path()
	if saved.has(path):
		return cleaned(skill, saved[path], flags)
	var all := of(skill)
	return [str(all[0].id)] if not all.is_empty() else []


## The effects of carrying `picks` on `skill`, added up, with the bars they cost.
static func fx_of(skill: ActionData, picks: Array) -> Dictionary:
	var out := {}
	for id in picks:
		SkillUpgrades.add_fx(out, find(skill, str(id)).get("fx", {}))
	var paid := maxi(0, picks.size() - 1)
	if paid > 0:
		SkillUpgrades.add_fx(out, {"bars": paid, "damage": DAMAGE_PER_BAR * paid})
	return out
