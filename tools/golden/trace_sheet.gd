extends SceneTree
## Golden trace of CharacterSheet and AccountStore for the TypeScript port (migration, game-logic slice).
##   godot --headless --path . --script res://tools/golden/trace_sheet.gd -- <out.json>
## Sheet scenarios: one per archetype, a list of ops {m: method, a: [args]} (chosen here with a seeded rng, replayed there),
## each op's return value, and a checkpoint every CHECK_EVERY ops: to_dict, to_code, the derived numbers and a summary of
## to_preset's fighter. An argument "skill:<path>" stands for that ActionData, "arch:<id>" for that ArchetypeData, "rules" for
## the stat rules and "xp" for the XpConfig. The script also records saved dictionaries run through AccountStore.from_dict
## and to_dict, and from_code on codes (good and broken).

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const XP_CONFIG: XpConfig = preload("res://data/xp_config.tres")
const OPS := 90
const CHECK_EVERY := 10
const THEMES := ["crypt", "warcamp", "graveyard", "ember_forge", "troll_caverns", "dragons_roost"]

var rng := RandomNumberGenerator.new()
var archetypes: Array[ArchetypeData] = []


func _init() -> void:
	var out_path: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp/golden_sheet.json"
	for f in DirAccess.get_files_at("res://data/archetypes"):
		if f.ends_with(".tres") and f != "all.tres":
			archetypes.append(load("res://data/archetypes/" + f))
	archetypes.sort_custom(func(a, b): return str(a.id) < str(b.id))
	var sheets: Array = []
	for i in archetypes.size():
		sheets.append(_sheet_scenario(2000 + i, archetypes[i]))
	GoldenCodec.write(out_path, {"sheets": sheets, "accounts": _accounts(), "codes": _codes()})
	quit(0)


func _pick(list: Array) -> Variant:
	return list[rng.randi() % list.size()]


func _resolve(args: Array) -> Array:
	var out: Array = []
	for a in args:
		if a is String and a.begins_with("skill:"):
			out.append(load(a.substr(6)))
		elif a is String and a.begins_with("arch:"):
			out.append(_arch(a.substr(5)))
		elif a is String and a == "rules":
			out.append(CharacterSheet._default_rules())
		elif a is String and a == "xp":
			out.append(XP_CONFIG)
		else:
			out.append(a)
	return out


func _arch(id: String) -> ArchetypeData:
	for a in archetypes:
		if str(a.id) == id:
			return a
	return null


func _op(sheet: CharacterSheet) -> Dictionary:
	var known: Array = sheet.specials + sheet.supers
	var all_skills: Array = CATALOG.specials + CATALOG.supers
	var table: Array = [
		["gain_xp", [rng.randi_range(10, 60000), "rules", "xp", _pick([0, 0, 50, 200])]],
		["gain_xp", [rng.randi_range(10, 4000), "rules", "xp"]],
		["learn", ["skill:" + _pick(all_skills).data_path()]],
		["learn", ["skill:" + _pick(all_skills).data_path()]],
		["earn_renown", [rng.randi_range(-5, 400)]],
		["record_clear", [_pick(THEMES), rng.randi_range(1, 3)]],
		["record_deep", [rng.randi_range(1, 10), rng.randi() % 2 == 0, 10]],
		["record_weekly", [rng.randi_range(1, 4), rng.randi_range(0, 90000)]],
		["note_quest", [_pick(["arena_round", "visit_armory", "kills"]), rng.randi_range(0, 30)]],
		["bump_quest", [_pick(["upgrades", "attributes", "visit_armory"])]],
		["spend_stat", [rng.randi() % 6]],
		["spend_stat", [rng.randi() % 6]],
		["pick_level", []],
		["set_field", ["auto_spend", rng.randi() % 2 == 0]],
		["set_field", ["name", _pick(["Ana", "Bo the Brave", "A very long family name that goes past twenty four"])]],
	]
	if not known.is_empty():
		var s: ActionData = _pick(known)
		table.append(["add_skill_xp", [s.data_path(), rng.randi_range(1, 3000)]])
		table.append(["add_skill_xp", [s.data_path(), rng.randi_range(1, 600)]])
		table.append(["add_skill_xp", [s.data_path(), rng.randi_range(1, 600)]])
		var picks := sheet.upgrade_picks(s)
		var choices := SkillUpgrades.choices(s, picks)
		if not choices.is_empty():
			table.append(["pick_upgrade", ["skill:" + s.data_path(), _pick(choices), rng.randi() % 4 == 0]])
			table.append(["pick_upgrade", ["skill:" + s.data_path(), _pick(choices)]])
		table.append(["pick_toward", ["skill:" + s.data_path(), _pick(_node_ids(s))]])
		table.append(["pick_toward", ["skill:" + s.data_path(), _pick(_node_ids(s))]])
		table.append(["reset_tree", ["skill:" + s.data_path()]])
		table.append(["equip_new", ["skill:" + s.data_path(), sheet.kind_of(s)]])
		table.append(["equip_new", ["skill:" + s.data_path(), sheet.kind_of(s)]])
	if rng.randi() % 25 == 0:
		table.append(["reset_tree", []])
	if rng.randi() % 3 == 0:
		table.append(["grant_free_skills", []])
	return _as_op(_pick(table))


func _as_op(t: Array) -> Dictionary:
	return {"m": t[0], "a": t[1]}


func _node_ids(skill: ActionData) -> Array:
	var ids: Array = []
	for n in SkillUpgrades.nodes(skill):
		ids.append(str(n.id))
	if ids.is_empty():
		ids.append("none")
	return ids


## Ops that are not a plain method of the sheet.
func _apply(sheet: CharacterSheet, op: Dictionary) -> Variant:
	var args := _resolve(op.a)
	match op.m:
		"learn":
			var sk: ActionData = args[0]
			var kind := 0 if sk in CATALOG.specials else 1
			if sk not in sheet.learned(kind):
				sheet.learned(kind).append(sk)
				return true
			return false
		"spend_stat":
			if sheet.spent_points() < CharacterSheet.points_at(sheet.level, CharacterSheet._default_rules()):
				sheet.stats[args[0]] += 1
				return true
			return false
		"pick_level":
			sheet.picked_level = sheet.level
			return sheet.has_pending()
		"set_field":
			sheet.set(args[0], args[1])
			return null
	return sheet.callv(op.m, args)


func _preset_summary(sheet: CharacterSheet) -> Dictionary:
	var p := sheet.to_preset(CATALOG.presets)
	return {"fighter": summarize(p), "specials": p.specials.map(summarize), "supers": p.supers.map(summarize),
		"weapon": summarize(p.weapon), "armor": [p.helm, p.gloves, p.chest, p.pants].map(summarize)}


## A Resource as its scalar script variables (a nested Resource is its path, or its class when it has none).
static func summarize(r: Variant) -> Variant:
	if r == null:
		return null
	var out := {}
	for p in r.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not String(p.name).begins_with("_"):
			out[p.name] = _flat(r.get(p.name))
	return out


static func _flat(v: Variant) -> Variant:
	if v is Resource:
		return v.resource_path if v.resource_path != "" else "@anon:" + str(v.get_script().get_global_name() if v.get_script() else v.get_class())
	if v is Array:
		return v.map(_flat)
	if v is Dictionary:
		var d := {}
		for k in v:
			d[k] = _flat(v[k])
		return d
	return v


func _checkpoint(sheet: CharacterSheet, after: int) -> Dictionary:
	return {"after": after, "dict": sheet.to_dict(), "dict_inline": sheet.to_dict(true), "code": sheet.to_code(),
		"spent": sheet.spent_points(), "owed": sheet.stat_points_owed(CharacterSheet._default_rules()), "to_pick": sheet.levels_to_pick(),
		"skill_levels": sheet.skill_levels(), "preset": _preset_summary(sheet),
		"stats_fighter": summarize(sheet.fighter_stats())}


func _sheet_scenario(seed_value: int, arch: ArchetypeData) -> Dictionary:
	rng.seed = seed_value
	var sheet := CharacterSheet.new()
	sheet.name = "Test"
	var ops: Array = [{"m": "start", "a": ["arch:" + str(arch.id)]}]
	var rets: Array = []
	var checks: Array = []
	for i in OPS + 1:
		var op: Dictionary = ops[0] if i == 0 else _op(sheet)
		if i > 0:
			ops.append(op)
		if op.m == "start":
			sheet.start_as(arch)
			sheet.start_fixed_kit(arch)
			rets.append(null)
		else:
			rets.append(_apply(sheet, op))
		if (i + 1) % CHECK_EVERY == 0 or i == OPS:
			checks.append(_checkpoint(sheet, i))
	return {"seed": seed_value, "ops": ops, "rets": rets, "checks": checks}


## Saved account dictionaries: every piece the archetypes own, with rarities, levels and cuts, plus a realm, trades and junk.
func _accounts() -> Array:
	var out: Array = []
	for s in 4:
		rng.seed = 3000 + s
		var pieces: Array = []
		for a in archetypes:
			var sheet := CharacterSheet.new()
			sheet.start_as(a)
			for item in sheet.owned:
				var base := GearInstance.base_of(item)
				pieces.append({"path": GearInstance.source_of(item), "rarity": rng.randi_range(0, 3), "archetype": str(a.id),
					"attributes": [rng.randi_range(0, 40), rng.randi_range(0, 40)], "level": rng.randi_range(0, 14)})
		pieces.shuffle()
		pieces = pieces.slice(0, rng.randi_range(5, 30))
		var d := {"pieces": pieces, "kingdom": pieces.slice(0, 4), "jewels": [rng.randi_range(-2, 9), 1, 2, 3, 4, 5],
			"gold": rng.randi_range(-50, 99999), "unique_misses": {"boss_x": rng.randi_range(0, 6)},
			"trades": {"smith": rng.randi_range(0, 400), "cook": 0, "bogus": 5, "field": rng.randi_range(0, 90)},
			"family_color": _pick(["#aa33cc", "", "nonsense", "#FFF000"]), "saved_at": rng.randi_range(0, 1800000000)}
		if s == 3:
			d["pieces"].append({"path": "res://data/weapons/nonexistent.tres"})
			d["pieces"].append("junk")
			d["realm"] = {"renown": 1234, "treasury": 777}
		var chest := AccountChest.new()
		AccountStore.from_dict(d, chest)
		out.append({"input": d, "output": AccountStore.to_dict(chest), "retired_gold": chest.retired_gold, "retired_count": chest.retired_count})
	return out


func _codes() -> Array:
	var out: Array = []
	var rules: StatRules = CharacterSheet._default_rules()
	for a in archetypes:
		var sheet := CharacterSheet.new()
		sheet.name = "Codey " + str(a.id)
		sheet.start_as(a)
		sheet.start_fixed_kit(a)
		sheet.family_color = "#3366cc"
		sheet.gain_xp(20000, rules, XP_CONFIG)
		var code := sheet.to_code()
		var back := CharacterSheet.from_code(code, rules)
		out.append({"code": code, "back": back.to_dict(true), "family": back.family_color, "remote": back.deep_remote, "again": back.to_code()})
	for bad in ["", "{", "[1,2]", "{\"level\": 999, \"stats\": [999,999,999,999,999,999], \"name\": \"abcdefghijklmnopqrstuvwxyz0123\"}"]:
		var c := CharacterSheet.from_code(bad, rules)
		out.append({"code": bad, "back": c.to_dict(true) if c else null})
	return out
