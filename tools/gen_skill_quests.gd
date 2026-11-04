extends SceneTree
## Writes data/skill_quests.json: every archetype's Skill quests (skill rework 2
## step 4, docs/design/skill-rework.md sections 4 and 11; Skill quests v3,
## docs/design/skill-quests.md; numbers Proposed). Each pool Skill
## (data/skill_pools.json) and each Neutral body Skill belongs to one theme:
## its class unique when it carries one (Hyperarmor, Familiar, Mark, Heal),
## else its weapon type (Melee, Ranged, Magic, Holy; Neutral ones are Bare
## hands). A theme's Skills go by their stat requirement into ladders, and each
## step of a ladder gets its kind from its place (SHAPE) and the purpose of its
## Skill (data/skill_purposes.json, PURPOSES): its stats, practice with the
## Skill just learned, the purpose's act, a level, the theme's act, a feat in
## one run. A step only asks for what the universal kit or an earlier step of
## the same ladder gives (SkillQuests.needs_of / features_of; rule 1), and
## falls back to the purpose's universal act when it can't. Counts follow play
## time (skill-rework section 11): the 1st quest about 5 minutes, the 2nd and
## 3rd about 15 more each, later ones about 30 more each, times how often the
## counted thing happens a minute (RATES, measured by tools/skill_quest_rates.gd);
## a counter that needs an earlier Skill counts only the minutes since that
## step. Run with:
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
const PURPOSES := "res://data/skill_purposes.json"
const MINUTES := [5, 15, 15]
const LATER_MINUTES := 30
## A feat (the best of one run) asks for what FEAT_MINUTES of play give: a
## good dungeon floor (they last about 6 minutes, tools/skill_quest_rates.gd).
const FEAT_MINUTES := 8
## Proposed: how often each counter grows, per minute of dungeon play, set
## 2026-11-04 from tools/skill_quest_rates.gd -- mode=dungeon (floor 2 of every
## dungeon for each archetype, 60 floors; docs/content/skill-quest-rates.md):
## the mean over the archetypes that count it. Three corrections:
## - A Skill's own hits and casts (use_*, cast_*, specials_cast, special_hits,
##   supers_used) at half the measure: the bot plays with every attack
##   automatic, firing each Skill the moment it can, and Manual is the default.
## - status is one Skill's statuses, half of what a kit inflicts (and halved
##   again for automation).
## - Guesses, as the bot never presses Defend or Dodge, its automatic Combo
##   rarely reaches the chain's last hit and it fights up close: guards,
##   parries, perfect_parries, chains, chain_kills, far_hits. Holy is set over
##   its mean (7: the hybrids' two-type weapons count only their first type;
##   the Cleric alone lands 26), familiars between the mean (22) and the Druid.
const RATES := {
	"hits_melee": 17.0, "hits_ranged": 25.0, "hits_magic": 34.0, "hits_holy": 15.0, "hits_bare": 35.0,
	"armored_hits": 3.8, "mark_hits": 50.0, "familiar_hits": 30.0, "healed": 110.0,
	"kills": 5.6, "kills_elite": 1.8, "hits_taken": 14.0, "evades": 2.5, "comebacks": 0.3,
	"poise_breaks": 8.4, "multi_hits": 0.5, "status": 8.0,
	"specials_cast": 12.5, "special_hits": 12.5, "supers_used": 4.5,
	"use_special": 6.0, "cast_special": 6.0, "use_super": 16.0, "cast_super": 4.5,
	"guards": 3.0, "parries": 2.0, "perfect_parries": 0.5, "chains": 3.0, "chain_kills": 1.0, "far_hits": 1.0,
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


## The kind of each step of a ladder, by its place (docs/design/skill-quests.md
## section 4): its Skill's stats, practice with the Skill just learned, the
## purpose of its Skill, a level, the theme's own act, a feat in one run of the
## purpose, a level.
const SHAPE := ["stats", "practice", "purpose", "level", "theme", "feat", "level"]
## Purpose -> the counter its quest asks for, and the universal one when that
## needs a feature no earlier step gave (section 5). "prev" is practice with
## the Skill the step before taught; "status" any status an earlier step
## inflicts.
const PURPOSE_COUNTERS := {
	"reversal": ["perfect_parries", "parries"],
	"mobility": ["evades", "evades"],
	"starter": ["chains", "chains"],
	"extender": ["prev", "chains"],
	"finisher": ["chain_kills", "kills"],
	"control": ["status", "poise_breaks"],
	"crowd": ["multi_hits", "kills"],
	"burst": ["kills_elite", "poise_breaks"],
	"displacement": ["multi_hits", "poise_breaks"],
	"zoning": ["far_hits", "kills"],
	"buff": ["specials_cast", "specials_cast"],
	"sustain": ["healed", "comebacks"],
	"poke": ["special_hits", "specials_cast"],
}
## A purpose whose feat would read badly in one run uses this counter instead.
const FEAT_COUNTERS := {"sustain": "healed", "buff": "specials_cast", "mobility": "evades"}
## Theme -> its own act (the ladder's identity).
const THEME_COUNTERS := {"melee": "hits_melee", "ranged": "hits_ranged", "magic": "hits_magic", "holy": "hits_holy",
	"bare": "hits_bare", "hyperarmor": "armored_hits", "familiar": "familiar_hits", "mark": "mark_hits", "heal": "healed"}
## The quest line of each counter (%d is the count).
const TEXTS := {
	"hits_melee": "Land %d hits with Melee weapons and Skills",
	"hits_ranged": "Land %d hits with Ranged weapons and Skills",
	"hits_magic": "Land %d hits with Magic weapons and Skills",
	"hits_holy": "Land %d hits with Holy weapons and Skills",
	"hits_bare": "Land %d hits with bare hands or Neutral Skills",
	"armored_hits": "Take %d hits in Hyperarmor",
	"familiar_hits": "Land %d hits with familiars",
	"mark_hits": "Land %d hits on Marked enemies",
	"healed": "Heal %d Health",
	"kills": "Defeat %d enemies",
	"kills_elite": "Defeat %d Champions or Elites",
	"hits_taken": "Take %d hits from enemies",
	"guards": "Block or parry %d attacks",
	"parries": "Parry %d attacks",
	"perfect_parries": "Land %d Perfect parries",
	"evades": "Dodge through %d attacks",
	"comebacks": "Recover from under 25%% Health %d times",
	"chains": "Finish %d Combo chains",
	"chain_kills": "Defeat %d enemies with a Combo's last hit",
	"poise_breaks": "Break the poise of %d Champions, Elites or Fighters",
	"multi_hits": "Hit 3 or more enemies with one move %d times",
	"far_hits": "Land %d hits from far away",
	"specials_cast": "Cast %d Specials",
	"special_hits": "Land %d hits with Specials",
	"supers_used": "Use your Super %d times",
}
const STATUS_TEXTS := {"burning": "Set %d enemies Burning", "poisoned": "Poison %d enemies",
	"bleeding": "Make %d enemies Bleed", "rooted": "Root %d enemies", "slowed": "Slow %d enemies",
	"staggered": "Leave %d enemies Staggered", "winded": "Leave %d enemies Winded", "dazed": "Daze %d enemies"}
## The rates of counters RATES doesn't name, per minute (Proposed, guesses).
const DEFAULT_RATE := 1.0

## Ladders hold 5 to 7 Skills (MAX_LADDER).
const MAX_LADDER := 7
## A stat mix with fewer Skills than this joins the theme's biggest group.
const MIN_GROUP := 3
## A level step asks for a level of LEVEL_PER_REQ stat points of its Skill's
## requirement per level (at least 3).
const LEVEL_PER_REQ := 4
const STAT_NAMES := {"strength": "Strength", "intelligence": "Intelligence", "dexterity": "Dexterity", "spirit": "Spirit", "speed": "Speed"}


var _purposes := {}


func _init() -> void:
	_purposes = JSON.parse_string(FileAccess.get_file_as_string(PURPOSES)).skills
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
	# Minutes of play since the ladder opened, when each step was learned.
	var minutes := 0
	var learned_at := []
	var quests := 0
	# What the earlier steps' Skills give: feature -> the step that gave it.
	var given := {}
	var last_level := 0
	for i in list.size():
		var a: ActionData = list[i]
		var step := {"skill": a.resource_path}
		var kind: String = SHAPE[mini(i, SHAPE.size() - 1)]
		if kind == "level":
			var lv := maxi(clampi(_total(a) / LEVEL_PER_REQ, 3, 30), last_level + 1)
			if lv > 30:
				kind = "theme"
			else:
				last_level = lv
				step["count"] = 0
				step["level"] = lv
				step["text"] = "Reach level %d" % lv
		if kind == "stats":
			step["count"] = 0
			step["needs_stats"] = true
			step["text"] = ("Reach " + _needs_text(a)) if _total(a) > 0 else "Comes with the page"
		elif kind != "level":
			minutes += MINUTES[quests] if quests < MINUTES.size() else LATER_MINUTES
			quests += 1
			var counter := _counter_for(kind, t, a, list, i, given)
			var from := int(given.get(SkillQuests.needs_of(counter), -1))
			var since: int = minutes - (int(learned_at[from]) if from >= 0 else 0)
			var rate := _rate(counter, list, from)
			var count := 0
			if counter.begins_with("best:"):
				count = _nice(maxi(1, int(round(FEAT_MINUTES * rate))))
			else:
				count = _nice(maxi(1, int(round(since * rate))))
			step["count"] = count
			step["counter"] = counter
			step["kind"] = "feat" if counter.begins_with("best:") else kind
			step["text"] = _text(counter, list)
			if SkillQuests.needs_of(counter) != "":
				step["needs"] = SkillQuests.needs_of(counter)
		if not step.has("kind"):
			step["kind"] = kind
		learned_at.append(minutes)
		steps.append(step)
		for f in SkillQuests.features_of(a):
			if not given.has(f):
				given[f] = i
	return {"id": "%s_%s_%d" % [t.id, "_".join(stats), part], "name": label, "family": t.family,
		"counter": t.counter, "text": t.text, "own": true, "steps": steps}


## The counter step `i` of a ladder asks for: by its kind, its Skill's purpose
## and what the earlier steps gave (`given`), falling back to the purpose's
## universal act (rule 1).
func _counter_for(kind: String, t: Dictionary, a: ActionData, list: Array, i: int, given: Dictionary) -> String:
	var purpose := str(_purposes.get(a.resource_path, "finisher"))
	var row: Array = PURPOSE_COUNTERS.get(purpose, ["kills", "kills"])
	match kind:
		"practice":
			var prev: ActionData = list[i - 1]
			return _practice(prev)
		"theme":
			return str(THEME_COUNTERS[t.id])
		"feat":
			var c := _resolve(str(FEAT_COUNTERS.get(purpose, row[0])), list, i, given)
			if not _ok(c, given):
				c = _resolve(str(row[1]), list, i, given)
			return "best:" + c
	var c := _resolve(str(row[0]), list, i, given)
	# Rule 3: never two practice steps in a row (step 1 is one), and the
	# purpose's step is not the theme's own act (step 4 asks for that).
	if (not _ok(c, given) or ((c.begins_with("use:") or c.begins_with("cast:")) and SHAPE[i - 1] == "practice")
			or c == str(THEME_COUNTERS[t.id])):
		c = str(row[1])
	return c


## A purpose's counter for step `i`: "prev" is practice with the Skill before,
## "status" the first status an earlier step inflicts ("" for none).
func _resolve(c: String, list: Array, i: int, given: Dictionary) -> String:
	if c == "prev":
		return _practice(list[i - 1]) if i > 0 else ""
	if c == "status":
		var found := ""
		for f in given:
			if str(f).begins_with("status_") and (found == "" or int(given[f]) < int(given[found])):
				found = f
		return found
	return c


## Hits with Skill `a`, or its casts when it can't hit (a buff, a self heal).
static func _practice(a: ActionData) -> String:
	var f := SkillQuests.features_of(a)
	return ("use:%s" if f.has("hits") else "cast:%s") % a.id


func _ok(counter: String, given: Dictionary) -> bool:
	if counter == "":
		return false
	var need := SkillQuests.needs_of(counter)
	return need == "" or given.has(need)


## How often `counter` grows a minute. A Skill's own hits or casts by its kind;
## a status from one Skill.
func _rate(counter: String, list: Array, from: int) -> float:
	var c := counter.trim_prefix("best:")
	if c.begins_with("use:") or c.begins_with("cast:"):
		var a: ActionData = list[from] if from >= 0 else null
		var kind := "special" if a == null or a.is_special else "super"
		return float(RATES.get(c.get_slice(":", 0) + "_" + kind, DEFAULT_RATE))
	if c.begins_with("status_"):
		return float(RATES.get("status", DEFAULT_RATE))
	return float(RATES.get(c, DEFAULT_RATE))


## A step's quest line, with %d for its count.
static func _text(counter: String, list: Array) -> String:
	var c := counter.trim_prefix("best:")
	var text := ""
	if c.begins_with("use:") or c.begins_with("cast:"):
		var id := c.get_slice(":", 1)
		var name := id
		for a in list:
			if String(a.id) == id:
				name = a.display_name
		text = ("Land %d hits with " + name) if c.begins_with("use:") else ("Use " + name + " %d times")
	elif c.begins_with("status_"):
		var id := c.trim_prefix("status_")
		text = str(STATUS_TEXTS.get(id, "Inflict " + id.capitalize() + " %d times"))
	else:
		text = str(TEXTS.get(c, c + " %d"))
	if counter.begins_with("best:"):
		text = "In one run: " + text.substr(0, 1).to_lower() + text.substr(1)
	return text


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


## The race's 1-bar Super: this many of its Champions or Elites defeated.
const RACE_ELITES := 25


static func _trophy_themes() -> Array:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TROPHIES))
	var out := []
	for r in data.races:
		# The 1-bar Super (the second step) asks for RACE_ELITES Champions or
		# Elites of the race (Skill quests v3); the others count its kills.
		var steps: Array = r.steps.duplicate(true)
		if steps.size() > 1:
			steps[1]["count"] = RACE_ELITES
			steps[1]["counter"] = "kills_elite_" + str(r.race)
			steps[1]["text"] = "Defeat %d Champions or Elites of the " + str(r.name)
		out.append({"id": "race_" + str(r.race), "name": str(r.name), "family": "Race", "counter": "kills_" + str(r.race),
			"text": "Defeat %d " + str(r.name), "steps": steps})
	var steps := []
	for b in data.bosses:
		steps.append({"skill": b.skill, "count": 1, "counter": "boss_" + str(b.unit), "text": "Defeat " + str(b.name)})
	out.append({"id": "bosses", "name": "Boss trophies", "family": "Boss", "counter": "", "text": "Defeat the boss",
		"steps": steps})
	for d in data.get("deeds", []):
		out.append({"id": str(d.id), "name": str(d.name), "family": "Deed", "counter": str(d.counter),
			"text": str(d.text), "hint": str(d.get("hint", "")), "steps": d.steps})
	return out
