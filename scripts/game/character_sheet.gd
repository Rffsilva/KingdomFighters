class_name CharacterSheet
extends RefCounted
## One character made on the Characters screen: a name, a level, the 7 stats
## and the Skills learned on the way, one level at a time (see
## docs/design/progression.md). Saved by CharacterRoster.

enum Kind { SPECIAL, SUPER, ULTIMATE }

const STAT_NAMES := ["Strength", "Intelligence", "Precision", "Spirit", "Dexterity", "Endurance", "Carry Weight"]
const STAT_KEYS := [&"strength", &"intelligence", &"precision", &"spirit", &"dexterity", &"endurance",
	&"carry_weight"]
const KIND_NAMES := ["Special", "Super", "Ultimate"]

var name := ""
var level := 1
## Points in each stat, in STAT_KEYS order.
var stats: Array[int] = [0, 0, 0, 0, 0, 0, 0]
## Learned Skills, in the order they were picked.
var specials: Array[ActionData] = []
var supers: Array[ActionData] = []
var ultimates: Array[ActionData] = []


func stat(key: StringName) -> int:
	return stats[STAT_KEYS.find(key)]


func spent_points() -> int:
	var total := 0
	for v in stats:
		total += v
	return total


## Stat points the character has had by its level (none at level 1).
static func points_at(lvl: int, rules: StatRules) -> int:
	return (clampi(lvl, 1, rules.max_level) - 1) * rules.stat_points_per_level


## The Skill offers a character gets on reaching `lvl`, in the order they
## are made: a Special, then a Super, then an Ultimate.
static func unlocks_at(lvl: int, rules: StatRules) -> Array[Kind]:
	var out: Array[Kind] = []
	for pair in [[Kind.SPECIAL, rules.special_every_levels], [Kind.SUPER, rules.super_every_levels],
			[Kind.ULTIMATE, rules.ultimate_every_levels]]:
		if pair[1] > 0 and lvl % pair[1] == 0:
			out.append(pair[0])
	return out


func learned(kind: Kind) -> Array[ActionData]:
	return [specials, supers, ultimates][kind]


func knows(skill: ActionData) -> bool:
	return skill in specials or skill in supers or skill in ultimates


## A FighterStats with this character's level and stats, for StatRules
## totals and Skill requirements: a copy of `base` (its base numbers) when
## given.
func fighter_stats(base: FighterStats = null) -> FighterStats:
	var s: FighterStats = base.duplicate() if base else FighterStats.new()
	s.display_name = name
	s.level = level
	for k in STAT_KEYS.size():
		s.set(STAT_KEYS[k], stats[k])
	s.learned_specials = specials.duplicate()
	s.learned_supers = supers.duplicate()
	s.learned_ultimates = ultimates.duplicate()
	return s


func to_dict() -> Dictionary:
	return {
		"name": name,
		"level": level,
		"stats": stats.duplicate(),
		"specials": _paths(specials),
		"supers": _paths(supers),
		"ultimates": _paths(ultimates),
	}


static func from_dict(d: Dictionary) -> CharacterSheet:
	var c := CharacterSheet.new()
	c.name = str(d.get("name", ""))
	c.level = int(d.get("level", 1))
	var saved: Array = d.get("stats", [])
	for k in mini(saved.size(), c.stats.size()):
		c.stats[k] = int(saved[k])
	c.specials = _skills(d.get("specials", []))
	c.supers = _skills(d.get("supers", []))
	c.ultimates = _skills(d.get("ultimates", []))
	return c


static func _paths(skills: Array[ActionData]) -> Array:
	return skills.map(func(a: ActionData): return a.resource_path)


## Skills from their paths; a path that no longer exists is skipped.
static func _skills(paths: Array) -> Array[ActionData]:
	var out: Array[ActionData] = []
	for p in paths:
		if ResourceLoader.exists(str(p)):
			var a := load(str(p)) as ActionData
			if a:
				out.append(a)
	return out
