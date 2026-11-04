extends SceneTree
## Writes data/skill_quests.json: every archetype's Skill quests (skill rework 2
## step 4, docs/design/skill-rework.md sections 4 and 11; numbers Proposed).
## Each pool Skill (data/skill_pools.json) and each Neutral body Skill belongs to
## one theme: its class unique when it carries one (Hyperarmor, Familiar, Mark,
## Heal), else its weapon type (Melee, Ranged, Magic, Holy; Neutral ones are
## Bare hands). A theme's Skills go by their stat requirement, and each is
## learned when the theme's counter reaches its count. Counts follow play time
## (section 11): the 1st Skill about 5 minutes, the 2nd and 3rd about 15 more
## each, later ones about 30 more each, times how often the counted thing
## happens (RATES, guesses until measured). Run with:
##   godot --headless --path . --script res://tools/gen_skill_quests.gd

const POOLS := "res://data/skill_pools.json"
const CATALOG := "res://data/training_catalog.tres"
const ARCHETYPES := "res://data/archetypes/all.tres"
const OUT := "res://data/skill_quests.json"

## Minutes of play each step adds: the 1st, 2nd and 3rd, then every later one.
## The archetypes' transformations (3-bar Supers, tools/gen_transformations.gd):
## the Ascension theme, learned once the character's stats meet the form's
## requirement (122 in the archetype's stat, 61 and 61 for a hybrid); no count
## (Ricardo, 2026-11-04: the Super use count is gone).
const TRANSFORMATIONS := "res://tools/gen_transformations.gd"
## The race and boss Skills (tools/gen_trophy_skills.gd): a theme per race
## (kills of that race), and one Boss trophies theme whose steps each have
## their own counter (that boss defeated) and line. The same for everyone.
const TROPHIES := "res://data/trophy_skills.json"
const MINUTES := [5, 15, 15]
const LATER_MINUTES := 30
## Proposed: how often each counter grows, per minute of dungeon play. Set
## 2026-11-04 from tools/skill_quest_rates.gd (docs/content/skill-quest-rates.md):
## the mean over the archetypes that count it, divided by 3 because a Survivor
## horde gives 2 to 4 times a dungeon floor's hits.
const RATES := {
	"hits_melee": 20, "hits_ranged": 25, "hits_magic": 30, "hits_holy": 20,
	"hits_bare": 25,
	"armored_hits": 4, "mark_hits": 13, "familiar_hits": 35, "healed": 40,
}
## Theme order, names and what their quest asks.
const THEMES := [
	{"id": "melee", "name": "Melee", "family": "Weapon", "counter": "hits_melee", "text": "Land %d hits with Melee weapons and Skills"},
	{"id": "ranged", "name": "Ranged", "family": "Weapon", "counter": "hits_ranged", "text": "Land %d hits with Ranged weapons and Skills"},
	{"id": "magic", "name": "Magic", "family": "Weapon", "counter": "hits_magic", "text": "Land %d hits with Magic weapons and Skills"},
	{"id": "holy", "name": "Holy", "family": "Weapon", "counter": "hits_holy", "text": "Land %d hits with Holy weapons and Skills"},
	{"id": "hyperarmor", "name": "Hyperarmor", "family": "Class", "counter": "armored_hits", "text": "Take %d hits in Hyperarmor"},
	{"id": "familiar", "name": "Familiars", "family": "Class", "counter": "familiar_hits", "text": "Land %d hits with familiars"},
	{"id": "mark", "name": "Mark", "family": "Class", "counter": "mark_hits", "text": "Land %d hits on Marked enemies"},
	{"id": "heal", "name": "Healing", "family": "Class", "counter": "healed", "text": "Heal %d Health"},
	{"id": "form", "name": "Ascension", "family": "Deed", "counter": "", "text": "Reach %s"},
	{"id": "bare", "name": "Bare hands", "family": "Weapon", "counter": "hits_bare", "text": "Land %d hits with bare hands or Neutral Skills"},
]


## Ladders hold 5 to 7 Skills (MAX_LADDER).
const MAX_LADDER := 7
## A stat mix with fewer Skills than this joins the theme's biggest group.
const MIN_GROUP := 3
## Position in a ladder (from 0) of the steps that are not quests: the 1st only
## needs its stats, the 4th and 7th a level too (LEVEL_PER_REQ stat points of
## requirement per level).
const LEVEL_STEPS := [3, 6]
const LEVEL_PER_REQ := 4
const STAT_NAMES := {"strength": "Strength", "intelligence": "Intelligence", "dexterity": "Dexterity", "spirit": "Spirit", "speed": "Speed"}


func _init() -> void:
	var pools: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(POOLS))
	var catalog: TrainingCatalog = load(CATALOG)
	var archetypes: ArchetypeList = load(ARCHETYPES)
	# Quests are not locked by archetype: every pool Skill and Neutral body Skill
	# is in one shared set of ladders; a ladder shows when a character's stats
	# meet its first Skill (SkillQuests.visible_themes), a Skill the character's
	# kit already holds simply counts as learned.
	var skills: Array[ActionData] = []
	for arch in archetypes.archetypes:
		if not pools.has(String(arch.id)):
			continue
		for kind in ["special", "super", "ultimate"]:
			for path in pools[String(arch.id)].get(kind, []):
				var a: ActionData = load(path)
				if a != null and a not in skills:
					skills.append(a)
	for a in catalog.specials + catalog.supers:
		# The race and boss Skills have themes of their own (TROPHIES).
		if a != null and a.is_body_skill() and a not in skills:
			skills.append(a)
	var out := {"all": _ladders(skills)}
	out["all"].append_array(_trophy_themes())
	for arch in archetypes.archetypes:
		if not pools.has(String(arch.id)):
			continue
		var form := _form_of(String(arch.id))
		if form != "":
			var t: Dictionary = THEMES[8]
			out[String(arch.id)] = [{"id": "form", "name": t.name, "family": t.family, "counter": t.counter,
				"text": t.text % _needs_text(load(form)), "steps": [{"skill": form, "count": 0, "needs_stats": true}]}]
		else:
			out[String(arch.id)] = []
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t", false) + "\n")
	f.close()
	var n := 0
	for l in out["all"]:
		if l.family in ["Weapon", "Class"]:
			n += 1
	print("Wrote %d Skill ladders (%d Skills) to %s" % [n, skills.size(), OUT])
	quit()


## The Skills grouped into ladders: by theme (class unique, else weapon type)
## and the stats they ask for, in order of their total requirement, cut into
## the fewest equal ladders of at most MAX_LADDER Skills.
func _ladders(skills: Array) -> Array:
	var groups := {}
	for a in skills:
		var theme := theme_of(a)
		var key := "%s|%s" % [theme, ",".join(_stats_of(a))]
		if not groups.has(key):
			groups[key] = {"theme": theme, "stats": _stats_of(a), "skills": []}
		groups[key].skills.append(a)
	var out := []
	for t in THEMES:
		if t.id == "form":
			continue
		var keys := groups.keys().filter(func(k): return groups[k].theme == t.id)
		keys.sort_custom(func(x, y):
			var gx: Dictionary = groups[x]
			var gy: Dictionary = groups[y]
			if gx.stats.size() != gy.stats.size():
				return gx.stats.size() < gy.stats.size()
			return str(gx.stats) < str(gy.stats))
		# A group of fewer than MIN_GROUP Skills (a hybrid stat mix) joins the
		# theme's biggest group instead of a ladder of its own.
		var biggest := ""
		for k in keys:
			if biggest == "" or groups[k].skills.size() > groups[biggest].skills.size():
				biggest = k
		for k in keys.duplicate():
			if k != biggest and groups[k].skills.size() < MIN_GROUP:
				groups[biggest].skills.append_array(groups[k].skills)
				keys.erase(k)
		for k in keys:
			var g: Dictionary = groups[k]
			var list: Array = g.skills
			list.sort_custom(func(x: ActionData, y: ActionData):
				var tx := _total(x)
				var ty := _total(y)
				return tx < ty if tx != ty else x.resource_path < y.resource_path)
			var parts := (list.size() + MAX_LADDER - 1) / MAX_LADDER
			var start := 0
			for i in parts:
				var size := (list.size() - start + (parts - i) - 1) / (parts - i)
				var ladder := _ladder(t, g.stats, list.slice(start, start + size), i, parts)
				# A ladder that asks for no stats opens when the one before it is done.
				if i > 0 and _total(list[start]) == 0:
					ladder["after"] = out[-1].id
				out.append(ladder)
				start += size
	return out


func _ladder(t: Dictionary, stats: Array, list: Array, part: int, parts: int) -> Dictionary:
	var label: String = t.name
	if not stats.is_empty():
		label += " (%s)" % "/".join(stats.map(func(s): return STAT_NAMES[s]))
	if parts > 1:
		label += " " + ["I", "II", "III", "IV", "V", "VI", "VII", "VIII"][part]
	var steps := []
	var minutes := 0
	var quests := 0
	for i in list.size():
		var a: ActionData = list[i]
		var step := {"skill": a.resource_path}
		if i == 0:
			step["count"] = 0
			step["text"] = "Needs only its stats"
		elif i in LEVEL_STEPS:
			var lv := clampi(_total(a) / LEVEL_PER_REQ, 3, 30)
			step["count"] = 0
			step["level"] = lv
			step["text"] = "Reach level %d" % lv
		else:
			minutes += MINUTES[quests] if quests < MINUTES.size() else LATER_MINUTES
			quests += 1
			step["count"] = _nice(minutes * int(RATES[t.counter]))
		steps.append(step)
	return {"id": "%s_%s_%d" % [t.id, "_".join(stats), part], "name": label, "family": t.family,
		"counter": t.counter, "text": t.text, "own": true, "steps": steps}


## What a Skill asks for, in words: "122 Strength", "61 Strength and 61 Spirit".
static func _needs_text(a: ActionData) -> String:
	var parts := []
	for stat in _stats_of(a):
		parts.append("%d %s" % [int(a.get("requires_" + stat)), STAT_NAMES[stat]])
	return " and ".join(parts)


## The stats a Skill asks for, in a fixed order.
static func _stats_of(a: ActionData) -> Array:
	var out := []
	for pair in [["strength", a.requires_strength], ["intelligence", a.requires_intelligence],
			["dexterity", a.requires_dexterity], ["spirit", a.requires_spirit], ["speed", a.requires_speed]]:
		if int(pair[1]) > 0:
			out.append(pair[0])
	return out


## The theme a Skill belongs to: the class unique it carries (Familiars, Mark
## and Healing before the common Hyperarmor), else its weapon type.
static func theme_of(a: ActionData) -> String:
	var found: Array[String] = []
	var stage := a
	for n in 6:
		if stage == null:
			break
		if stage.hyperarmor_percent > 0:
			found.append("hyperarmor")
		if stage.projectile != null and stage.projectile.familiar:
			found.append("familiar")
		if stage.mark_percent > 0:
			found.append("mark")
		if stage.heal > 0 or (stage.projectile != null and stage.projectile.heal_pulse > 0):
			found.append("heal")
		stage = stage.next_action
	for t in ["familiar", "mark", "heal", "hyperarmor"]:
		if t in found:
			return t
	match a.required_class:
		ActionData.WeaponClass.MELEE:
			return "melee"
		ActionData.WeaponClass.RANGED:
			return "ranged"
		ActionData.WeaponClass.MAGIC:
			return "magic"
		ActionData.WeaponClass.HOLY:
			return "holy"
	return "bare"


static func _total(a: ActionData) -> int:
	return a.requires_strength + a.requires_intelligence + a.requires_dexterity + a.requires_spirit + a.requires_speed


## `n` rounded to a round number: 5s under 100, 10s under 1000, 50s above.
static func _nice(n: int) -> int:
	var step := 5 if n < 100 else (10 if n < 1000 else 50)
	return maxi(step, (n + step / 2) / step * step)


## The transformation of `archetype`'s file, "" for none.
static func _form_of(archetype: String) -> String:
	for row in load(TRANSFORMATIONS).FORMS:
		if row[1] == archetype:
			return "res://data/supers/forms/%s.tres" % row[0]
	return ""


static func _trophy_themes() -> Array:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TROPHIES))
	var out := []
	for r in data.races:
		out.append({"id": "race_" + str(r.race), "name": str(r.name), "family": "Race", "counter": "kills_" + str(r.race),
			"text": "Defeat %d " + str(r.name), "steps": r.steps})
	var steps := []
	for b in data.bosses:
		steps.append({"skill": b.skill, "count": 1, "counter": "boss_" + str(b.unit), "text": "Defeat " + str(b.name)})
	out.append({"id": "bosses", "name": "Boss trophies", "family": "Boss", "counter": "", "text": "Defeat the boss",
		"steps": steps})
	for d in data.get("deeds", []):
		out.append({"id": str(d.id), "name": str(d.name), "family": "Deed", "counter": str(d.counter),
			"text": str(d.text), "hint": str(d.get("hint", "")), "steps": d.steps})
	return out
