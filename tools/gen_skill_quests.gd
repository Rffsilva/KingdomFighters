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
## the Ascension theme, learned by using your Super FORM_USES times: about 17
## hours of dungeon play at 0.5 a minute, what reaching 122 in a stat takes
## (a level 30 character), so the quest and the stats arrive together; Survivor
## runs count a quarter.
const TRANSFORMATIONS := "res://tools/gen_transformations.gd"
## The race and boss Skills (tools/gen_trophy_skills.gd): a theme per race
## (kills of that race), and one Boss trophies theme whose steps each have
## their own counter (that boss defeated) and line. The same for everyone.
const TROPHIES := "res://data/trophy_skills.json"
const FORM_USES := 500
const MINUTES := [5, 15, 15]
const LATER_MINUTES := 30
## Proposed: how often each counter grows, per minute of dungeon play.
const RATES := {
	"hits_melee": 40, "hits_ranged": 40, "hits_magic": 40, "hits_holy": 40,
	"hits_bare": 6,
	"supers_used": 1, ## about 0.5 a minute: FORM_MINUTES gives the count
	"armored_hits": 5, "mark_hits": 15, "familiar_hits": 15, "healed": 100,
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
	{"id": "form", "name": "Ascension", "family": "Deed", "counter": "supers_used", "text": "Use your Super %d times"},
	{"id": "bare", "name": "Bare hands", "family": "Weapon", "counter": "hits_bare", "text": "Land %d hits with bare hands or Neutral Skills"},
]


func _init() -> void:
	var pools: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(POOLS))
	var catalog: TrainingCatalog = load(CATALOG)
	var archetypes: ArchetypeList = load(ARCHETYPES)
	var neutral: Array[ActionData] = []
	for a in catalog.specials + catalog.supers:
		# The race and boss Skills have themes of their own (TROPHIES).
		if a != null and a.is_body_skill():
			neutral.append(a)
	var out := {}
	for arch in archetypes.archetypes:
		if not pools.has(String(arch.id)):
			continue
		var kit: Array = arch.fixed_kit([arch.weapons[0], arch.weapons[1]] if arch.weapons.size() >= 2 else [])
		var skills: Array[ActionData] = []
		for kind in ["special", "super", "ultimate"]:
			for path in pools[String(arch.id)].get(kind, []):
				var a: ActionData = load(path)
				if a != null and a not in skills:
					skills.append(a)
		for a in neutral:
			if a not in skills:
				skills.append(a)
		var by_theme := {}
		for a in skills:
			if a in kit:
				continue
			var t := theme_of(a)
			if not by_theme.has(t):
				by_theme[t] = []
			by_theme[t].append(a)
		var form := _form_of(String(arch.id))
		if form != "":
			by_theme["form"] = [load(form)]
		var themes := []
		for t in THEMES:
			if not by_theme.has(t.id):
				continue
			var list: Array = by_theme[t.id]
			list.sort_custom(func(x: ActionData, y: ActionData):
				var tx := _total(x)
				var ty := _total(y)
				return tx < ty if tx != ty else x.resource_path < y.resource_path)
			var steps := []
			var minutes := 0
			for i in list.size():
				minutes += MINUTES[i] if i < MINUTES.size() else LATER_MINUTES
				var count := FORM_USES if t.id == "form" else _nice(minutes * int(RATES[t.counter]))
				steps.append({"skill": list[i].resource_path, "count": count})
			themes.append({"id": t.id, "name": t.name, "family": t.family, "counter": t.counter,
				"text": t.text, "steps": steps})
		themes.append_array(_trophy_themes())
		out[String(arch.id)] = themes
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t", false) + "\n")
	f.close()
	print("Wrote the Skill quests of %d archetypes to %s" % [out.size(), OUT])
	quit()


## The theme a Skill belongs to: its class unique, else its weapon type.
static func theme_of(a: ActionData) -> String:
	var stage := a
	for n in 6:
		if stage == null:
			break
		if stage.hyperarmor_percent > 0:
			return "hyperarmor"
		if stage.projectile != null and stage.projectile.familiar:
			return "familiar"
		if stage.mark_percent > 0:
			return "mark"
		if stage.heal > 0 or (stage.projectile != null and stage.projectile.heal_pulse > 0):
			return "heal"
		stage = stage.next_action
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
			"text": str(d.text), "steps": d.steps})
	return out
