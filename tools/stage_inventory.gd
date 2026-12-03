extends SceneTree
## The Skill stage inventory (stage every Skill, 2026-11-12, project files specs/skill-stages-all.md): every
## Super and Special a player can carry (the archetypes' pools and starter shelves, the Skill quests, the
## trophy Skills, the transformations), with its archetype, element, rung, bars, what draws it today and its
## stage, grouped by the five stage groups (SuperStages.GROUP_NAMES). Follow-up actions are listed under
## their parent. Writes docs/content/skill-stages.md and tools/data/skill_stages_inventory.json and prints the
## counts. Run with:
##   godot --headless --path . --script res://tools/stage_inventory.gd
## tests/test_super_stages.gd calls `collect()` to count the Supers still without a stage.

const LOOKS: EffectLooks = preload("res://art/style/effects.tres")
const MD := "res://docs/content/skill-stages.md"
const JSON_PATH := "res://tools/data/skill_stages_inventory.json"

## The archetype's group (SuperStages' group files: stages/group_<group>.gd).
const GROUP_OF := {
	&"barbarian": &"might", &"gladiator": &"might", &"wizard": &"arcane", &"scholar": &"arcane",
	&"ranger": &"hunt", &"assassin": &"hunt", &"cleric": &"faith", &"crusader": &"faith",
	&"druid": &"wild", &"monk": &"wild", &"neutral": &"wild", &"trophy": &"wild",
}
const GROUPS := [&"might", &"arcane", &"hunt", &"faith", &"wild"]
const GROUP_TITLES := {&"might": "Might: Barbarian and Gladiator", &"arcane": "Arcane: Wizard and Scholar",
	&"hunt": "Hunt: Ranger and Assassin", &"faith": "Faith: Cleric and Crusader",
	&"wild": "Wild: Druid, Monk, Neutral body Skills and trophies"}
const ARCHETYPE_ORDER := [&"barbarian", &"gladiator", &"wizard", &"scholar", &"ranger", &"assassin", &"cleric",
	&"crusader", &"druid", &"monk", &"neutral", &"trophy"]


func _init() -> void:
	var rows := collect()
	_write_json(rows)
	_write_md(rows)
	var c := counts(rows)
	print("stage inventory: %d Skills (%d Supers, %d Specials), %d follow-ups" % [rows.size(), c.supers, c.specials,
		c.follow_ups])
	for g in GROUPS:
		var gc: Dictionary = c.groups[g]
		print("  %-7s Supers %3d (staged %d)   Specials %3d (staged %d)" % [g, gc.supers, gc.supers_staged,
			gc.specials, gc.specials_staged])
	print("wrote %s and %s" % [MD, JSON_PATH])
	quit(0)


# --- Collecting ---

## Every Super and Special a player can carry, one row each (follow-ups inside their parent's row).
static func collect() -> Array:
	var sources := {}  # path -> [sources]
	var order: Array[String] = []
	var add := func(path: String, source: String) -> void:
		if path == "":
			return
		if not sources.has(path):
			sources[path] = []
			order.append(path)
		if not (source in sources[path]):
			sources[path].append(source)
	# The archetypes' pools.
	var pools: Dictionary = _json("res://data/skill_pools.json")
	for arch in pools:
		for kind in pools[arch]:
			for path in pools[arch][kind]:
				add.call(path, "pool:%s" % arch)
	# The starter shelves.
	var list = load("res://data/archetypes/all.tres")
	for arch in list.archetypes:
		for a in arch.starter_specials + arch.starter_supers:
			if a != null:
				add.call(a.resource_path, "starter:%s" % arch.id)
	# The Skill quests.
	var quests: Dictionary = _json("res://data/skill_quests.json")
	for key in quests:
		for ql in quests[key]:
			for st in ql.get("steps", []):
				add.call(String(st.get("skill", "")), "quest")
	# The trophies.
	var trophies: Dictionary = _json("res://data/trophy_skills.json")
	for key in trophies:
		for entry in trophies[key]:
			add.call(String(entry.get("skill", "")), "trophy")
			for st in entry.get("steps", []):
				add.call(String(st.get("skill", "")), "trophy")
	# The transformations: the form Supers in data/supers/forms/ (their buffs and move sets are not Skills).
	for file in DirAccess.get_files_at("res://data/supers/forms/"):
		if file.ends_with(".tres"):
			var path := "res://data/supers/forms/" + file
			var a = load(path)
			if a is ActionData and a.is_gauge_move:
				add.call(path, "form")
	# The Training Room's catalog and its ready-made presets (the core five Supers live only there).
	var catalog = load("res://data/training_catalog.tres")
	for a in catalog.specials + catalog.supers:
		if a != null:
			add.call(a.resource_path, "catalog")
	for p in catalog.presets:
		for a in p.specials + p.supers + p.learned_specials + p.learned_supers:
			if a != null:
				add.call(a.resource_path, "preset")
	# Load, drop anything that is not a Skill, and fold follow-ups into their parent.
	var actions := {}
	var follow_ids := {}
	for path in order:
		var a = load(path)
		if not (a is ActionData) or not (a.is_special or a.is_gauge_move):
			continue
		actions[path] = a
		var next: ActionData = a.next_action
		while next != null and not follow_ids.has(next.id):
			follow_ids[next.id] = true
			next = next.next_action
	var rows := []
	for path in order:
		if not actions.has(path):
			continue
		var a: ActionData = actions[path]
		if follow_ids.has(a.id):
			continue
		var row := _row(a, path, sources[path])
		var follow := []
		var next: ActionData = a.next_action
		var seen := [a.id]
		while next != null and not (next.id in seen):
			seen.append(next.id)
			follow.append(_row(next, next.resource_path, []))
			next = next.next_action
		row.follow_ups = follow
		rows.append(row)
	rows.sort_custom(_before)
	return rows


static func _row(a: ActionData, path: String, srcs: Array) -> Dictionary:
	var arch := SkillShapes.archetype_of(a)
	if arch == &"":
		arch = &"trophy" if path.contains("/trophies/") else &"neutral"
	var kind := "super" if a.is_gauge_move else "special"
	var desc := a.description.strip_edges()
	if desc == "":
		desc = PlainText.skill(a)
	var pools := []
	for s in srcs:
		if String(s).begins_with("pool:"):
			pools.append(String(s).substr(5))
	return {"id": String(a.id), "path": path, "name": a.display_name, "kind": kind, "archetype": String(arch),
		"group": String(GROUP_OF[arch]), "element": String(LOOKS.element(a.id)), "rung": ImpactWeight.rung(a),
		"bars": a.super_cost if a.is_gauge_move else 0, "drawn": _drawn(a), "stage": _stage(a),
		"description": desc.replace("\n", " "), "sources": srcs, "pools": pools, "follow_ups": []}


## What draws a Skill today besides its cast mark (SkillStaging.look_kind).
static func _drawn(a: ActionData) -> String:
	var kind := SkillStaging.look_kind(a, LOOKS)
	match kind:
		&"projectile":
			return "projectile (%s)" % LOOKS.projectile_shape(a.id, a.projectile.speed)
		&"area":
			return "area (%s)" % LOOKS.area_shape(a.id)
		&"melee":
			return "melee shape (%s)" % LOOKS.melee_shape(a.id)
		&"cast":
			return "cast only"
		&"":
			return "nothing"
	return "strike shape (%s)" % kind


static func _stage(a: ActionData) -> String:
	var look := SuperStages.look_of(a)
	return String(look) if look != &"" else "none"


static func _before(x: Dictionary, y: Dictionary) -> bool:
	var ox := ARCHETYPE_ORDER.find(StringName(x.archetype))
	var oy := ARCHETYPE_ORDER.find(StringName(y.archetype))
	if ox != oy:
		return ox < oy
	if x.kind != y.kind:
		return x.kind == "super"
	if int(x.rung) != int(y.rung):
		return int(x.rung) > int(y.rung)
	return String(x.name) < String(y.name)


## {supers, specials, follow_ups, groups: {group: {supers, supers_staged, specials, specials_staged}}}.
static func counts(rows: Array) -> Dictionary:
	var c := {"supers": 0, "specials": 0, "follow_ups": 0, "groups": {}}
	for g in GROUPS:
		c.groups[g] = {"supers": 0, "supers_staged": 0, "specials": 0, "specials_staged": 0}
	for r in rows:
		var gc: Dictionary = c.groups[StringName(r.group)]
		var staged: bool = r.stage != "none"
		c.follow_ups += r.follow_ups.size()
		if r.kind == "super":
			c.supers += 1
			gc.supers += 1
			gc.supers_staged += 1 if staged else 0
		else:
			c.specials += 1
			gc.specials += 1
			gc.specials_staged += 1 if staged else 0
	return c


static func _json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}


# --- Writing ---

func _write_json(rows: Array) -> void:
	var f := FileAccess.open(JSON_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify({"generated_by": "tools/stage_inventory.gd", "skills": rows}, "\t") + "\n")


func _write_md(rows: Array) -> void:
	var c := counts(rows)
	var lines: Array[String] = [
		"# Skill stages: the inventory",
		"",
		"Every Super and Special a player can carry, with what draws it today and its stage (stage every Skill,",
		"2026-11-12, project files `specs/skill-stages-all.md`; the stages are in `scripts/game/stages/`, guide",
		"`scripts/game/stages/README.md`). Written by `godot --headless --path . --script res://tools/stage_inventory.gd`",
		"(also `tools/data/skill_stages_inventory.json`); do not edit by hand, rerun it after adding a stage.",
		"",
		"- **Archetype**: `SkillShapes.archetype_of` (the Skill's stat requirements); none is *neutral* (Neutral body",
		"  Skills) or *trophy* (race, boss and deed trophies). A Skill several archetypes carry is listed once.",
		"- **Rung**: `ImpactWeight.rung` (3 Special, 4 Super, 5 big Super of 2 or 3 bars). **Bars**: Super gauge bars.",
		"- **Drawn today**: what shows it besides the shared cast mark (`SkillStaging.look_kind`). **Stage**: its look",
		"  in `SuperStages` (none yet for most).",
		"- Follow-ups (the actions a Skill chains into) are listed under their parent, indented.",
		"",
		"| Group | Supers | staged | Specials | staged |",
		"|---|---|---|---|---|",
	]
	for g in GROUPS:
		var gc: Dictionary = c.groups[g]
		lines.append("| %s | %d | %d | %d | %d |" % [g, gc.supers, gc.supers_staged, gc.specials, gc.specials_staged])
	lines.append("| **all** | **%d** | | **%d** | |" % [c.supers, c.specials])
	lines.append("")
	lines.append("Follow-ups: %d." % c.follow_ups)
	for g in GROUPS:
		lines.append("")
		lines.append("## %s (`stages/group_%s.gd`)" % [GROUP_TITLES[g], g])
		for kind in ["super", "special"]:
			lines.append("")
			lines.append("### %s" % ("Supers" if kind == "super" else "Specials"))
			lines.append("")
			lines.append("| Skill | Archetype | Element | Rung | Bars | Drawn today | Stage | What it does |")
			lines.append("|---|---|---|---|---|---|---|---|")
			for r in rows:
				if r.group != String(g) or r.kind != kind:
					continue
				lines.append(_md_row(r, false))
				for fr in r.follow_ups:
					lines.append(_md_row(fr, true))
	lines.append("")
	var f := FileAccess.open(MD, FileAccess.WRITE)
	f.store_string("\n".join(lines))


func _md_row(r: Dictionary, follow: bool) -> String:
	var name := "%s (`%s`)" % [r.name, r.id]
	if follow:
		name = "&nbsp;&nbsp;then " + name
	var arch: String = r.archetype
	if r.pools.size() > 1:
		arch += " (also %s)" % ", ".join(r.pools.filter(func(p): return p != r.archetype))
	return "| %s | %s | %s | %d | %s | %s | %s | %s |" % [name, arch if not follow else "", r.element, int(r.rung),
		str(r.bars) if int(r.bars) > 0 else "", r.drawn, r.stage, String(r.description).replace("|", "/")]
