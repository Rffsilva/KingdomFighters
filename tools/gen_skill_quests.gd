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
## 2026-11-05 from tools/skill_quest_rates.gd -- mode=dungeon (all 180 floors,
## the Player bot: Combo, Unique and Super automatic, Specials by hand, chains
## finished, Defend at 30% and Dodge at 15% of the melee attacks that start
## near it; docs/content/skill-quest-rates.md): the mean over the archetypes
## that count it, per 10 minutes there, a tenth here. Two corrections:
## - status is one Skill's statuses, about half of what a kit inflicts.
## - armored_hits at 1 (measured 0.2): the bot's sample kits barely hold a
##   Hyperarmor Skill, while a Hyperarmor ladder's player carries its Skills
##   (Fully automatic Specials gave 0.5).
const RATES := {
	"hits_melee": 27.6, "hits_ranged": 31.4, "hits_magic": 34.9, "hits_holy": 27.3, "hits_bare": 20.0,
	"armored_hits": 1.0, "mark_hits": 15.5, "familiar_hits": 9.7, "healed": 43.7,
	"kills": 4.8, "kills_elite": 1.5, "hits_taken": 11.8, "evades": 2.3, "comebacks": 0.2,
	"poise_breaks": 6.9, "multi_hits": 0.4, "status": 8.9,
	"specials_cast": 4.8, "special_hits": 5.8, "supers_used": 7.3,
	"use_special": 2.8, "cast_special": 2.3, "use_super": 19.9, "cast_super": 7.3,
	"guards": 1.4, "parries": 1.0, "perfect_parries": 0.2, "chains": 1.7, "chain_kills": 0.2, "far_hits": 1.2,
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
const FEAT_COUNTERS := {"sustain": "floors_clean", "buff": "specials_cast", "mobility": "evades"}
## A crowd clear or burst Super's feat: the most enemies one cast of your Super
## defeated (the fixed kit always holds a Super).
const SUPER_FEAT_PURPOSES := ["crowd", "burst"]
## Feats with a count of their own (not minutes times a rate): the enemies one
## Super cast defeats (measured: best_cast_kills in skill-quest-rates.md), and
## the floors cleared without falling since the ladder opened.
const FEAT_COUNTS := {"best:super_cast_kills": 4, "floors_clean": 2}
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
	"super_cast_kills": "Defeat %d enemies with one use of your Super",
	"floors_clean": "Clear %d dungeon floors without falling",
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
## A level step is a milestone (Ricardo, 2026-11-04: "Reach level 3" came for
## free): the level of LEVEL_PER_REQ stat points of its Skill's requirement per
## level (a character putting 4 points a level in its stats meets the Skill
## near total / 4, so this asks for a third more play), at least the floor
## of its place in the ladder (LEVEL_FLOORS, by step index; each later part of
## a theme, II, III, adds LEVEL_PART_STEP) and LEVEL_GAP over the ladder's
## level step before it; at most 30. The floors follow the play time: step 4
## comes about 35 minutes after the ladder opens, step 7 about 95, and a
## dungeon covers 5 levels in about half an hour of floors.
const LEVEL_PER_REQ := 3
const LEVEL_FLOORS := [0, 0, 0, 6, 0, 0, 12]
## Early levels (Ricardo, 2026-11-07: "reshuffle skills to have more 2-4 level
## skills"): the first level step of a theme's first ladder (step 4, part I)
## has the floor LEVEL_EARLY_FLOOR instead of 6 and its push is cut by
## LEVEL_EARLY_CUT, so the cheap Skills open at levels 2 to 5 and the dear ones
## stay where their stat requirement puts them (step 4 comes about 35 minutes
## after the ladder opens, which is level 2 to 3 of play).
const LEVEL_EARLY_FLOOR := 2
const LEVEL_EARLY_CUT := 4
const LEVEL_MIN := 2
const LEVEL_PART_STEP := 5
const LEVEL_GAP := 3
## Continuous pacing (Ricardo, 2026-11-06: "make the progression more
## continuous"): the level gates used to clump at 6, 11, 17, 21 and 30, so
## levels 7, 13 to 15, 19 to 20 and 23 to 25 gave nothing new. Each level step
## is pushed later by its LEVEL_OFFSETS so the ladders land on different
## levels, never past LEVEL_SPREAD_TOP (the capstones that need 87+ stat points keep level 30).
const LEVEL_SPREAD_TOP := 29
## Levels each level step is pushed later, by "ladder id:step index" (0 when
## absent). Found by a search that gives every archetype's pool plus the Neutral
## body Skills a Skill about every level (fewest levels with nothing new, 0 to
## 8 levels of push; the Bare hands ladders chain, so a later one opens when the
## one before it ends); redo it when ladders change (a simulated annealing over the
## ladders' earliest-level map, 2026-11-06).
const LEVEL_OFFSETS := {
	"melee_strength_0:6": 7,
	"melee_strength_2:6": 5,
	"melee_strength_3:3": 4,
	"melee_strength_4:3": 6,
	"ranged_dexterity_0:3": 4,
	"ranged_dexterity_0:6": 3,
	"ranged_dexterity_1:3": 8,
	"ranged_dexterity_2:3": 1,
	"ranged_dexterity_2:6": 3,
	"magic_intelligence_0:3": 8,
	"magic_intelligence_0:6": 3,
	"magic_intelligence_1:3": 8,
	"magic_intelligence_1:6": 1,
	"magic_intelligence_2:3": 4,
	"magic_intelligence_3:3": 6,
	"magic_intelligence_4:3": 1,
	"magic_intelligence_5:3": 7,
	"magic_intelligence_6:3": 1,
	"holy_spirit_0:3": 8,
	"holy_spirit_1:3": 1,
	"holy_spirit_2:3": 3,
	"holy_spirit_3:3": 3,
	"holy_spirit_4:3": 5,
	"hyperarmor_strength_0:3": 6,
	"hyperarmor_strength_0:6": 8,
	"hyperarmor_strength_1:3": 4,
	"hyperarmor_strength_1:6": 8,
	"hyperarmor_strength_2:3": 6,
	"hyperarmor_strength_3:3": 2,
	"familiar_intelligence_0:6": 5,
	"familiar_intelligence_1:3": 4,
	"familiar_intelligence_2:3": 8,
	"familiar_intelligence_3:3": 1,
	"familiar_intelligence_4:3": 5,
	"familiar_intelligence_spirit_0:3": 3,
	"mark_dexterity_0:3": 6,
	"mark_dexterity_0:6": 1,
	"mark_dexterity_1:3": 6,
	"mark_dexterity_1:6": 1,
	"mark_dexterity_2:6": 3,
	"mark_dexterity_3:3": 3,
	"mark_dexterity_4:3": 1,
	"mark_dexterity_5:3": 5,
	"mark_dexterity_6:3": 4,
	"mark_dexterity_spirit_0:3": 1,
	"mark_intelligence_dexterity_0:3": 2,
	"mark_strength_dexterity_0:3": 7,
	"heal_spirit_0:6": 4,
	"heal_spirit_1:3": 5,
	"heal_spirit_1:6": 7,
	"heal_spirit_2:3": 3,
	"heal_spirit_3:3": 1,
	"heal_spirit_4:3": 2,
	"heal_spirit_5:3": 5,
	"heal_strength_spirit_0:3": 7,
	"bare__0:3": 1,
	"bare__0:6": 1,
	"bare__1:3": 7,
	"bare__1:6": 1,
	"bare__2:3": 7,
	"bare__3:3": 8,
	"bare__4:3": 3,
	"bare_strength_0:3": 5
}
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
	var id_of := "%s_%s_%d" % [t.id, "_".join(stats), part]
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
			var early := i == 3 and part == 0
			var floor_lv: int = LEVEL_FLOORS[mini(i, LEVEL_FLOORS.size() - 1)] + part * LEVEL_PART_STEP
			if early:
				floor_lv = LEVEL_EARLY_FLOOR
			var lv := maxi(clampi(maxi((_total(a) + LEVEL_PER_REQ - 1) / LEVEL_PER_REQ, floor_lv), LEVEL_MIN, 30), last_level + LEVEL_GAP)
			if lv <= LEVEL_SPREAD_TOP - 2:
				var push := int(LEVEL_OFFSETS.get("%s:%d" % [id_of, i], 0))
				if early:
					push = maxi(0, push - LEVEL_EARLY_CUT)
				lv = mini(lv + push, LEVEL_SPREAD_TOP)
			lv = maxi(lv, last_level + LEVEL_GAP)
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
			if FEAT_COUNTS.has(counter):
				count = int(FEAT_COUNTS[counter])
			elif counter.begins_with("best:"):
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
	return {"id": id_of, "name": label, "family": t.family,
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
			if purpose in SUPER_FEAT_PURPOSES and not a.is_special:
				return "best:super_cast_kills"
			if FEAT_COUNTERS.get(purpose, "") == "floors_clean":
				return "floors_clean"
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
	if counter.begins_with("best:") and c != "super_cast_kills":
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


## `n` rounded to a round number: itself under 10 (at least 1), 5s under 100,
## 10s under 1000, 50s above.
static func _nice(n: int) -> int:
	if n < 10:
		return maxi(1, n)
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
