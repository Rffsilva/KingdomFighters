extends SceneTree
## Golden trace of the game-side gear, loadout, build, quest, stats and reward helpers for the TypeScript port.
##   godot --headless --path . --script res://tools/golden/trace_gear.gd -- <out.json>
## A list of calls {c: class, m: static function, a: args, w: sheets the call may change} on a pool of characters and gear.
## An argument "sheet:N" is pool character N, "stats:N" its fighter_stats(), "item:<path>" a WeaponData or ArmorData, "skill:<path>"
## an ActionData, "rules" and "cfg" the stat rules and SimConfig, "vault:N" vault N (a roster of the pool and a chest); the
## call's return value is recorded (a Resource as its path or its scalar variables) with the state of every sheet or vault it
## may have changed.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const XP_CONFIG: XpConfig = preload("res://data/xp_config.tres")
const CALLS := 700

var rng := RandomNumberGenerator.new()
var archetypes: Array[ArchetypeData] = []
var pool: Array[CharacterSheet] = []
var vaults: Array = []
var weapons: Array[String] = []
var armors: Array = [[], [], [], []]
var skills: Array[String] = []
var scripts := {}


func _init() -> void:
	var out_path: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp/golden_gear.json"
	for g in ProjectSettings.get_global_class_list():
		scripts[str(g.class)] = str(g.path)
	for f in DirAccess.get_files_at("res://data/archetypes"):
		if f.ends_with(".tres") and f != "all.tres":
			archetypes.append(load("res://data/archetypes/" + f))
	archetypes.sort_custom(func(a, b): return str(a.id) < str(b.id))
	rng.seed = 6000
	_pool()
	# From here on the pool is what a save gives back, which the TypeScript side rebuilds from the same dictionaries.
	var pool_dicts: Array = []
	for i in pool.size():
		pool_dicts.append(pool[i].to_dict(true))
		pool[i] = CharacterSheet.from_dict(pool_dicts[i])
	var vault_dicts: Array = vaults.duplicate(true)
	var calls: Array = []
	var rets: Array = []
	var states: Array = []
	for i in CALLS:
		var call := _call(i)
		calls.append(call)
		var args := _resolve(call.a)
		var script: GDScript = load(scripts[call.c])
		var ret: Variant = script.callv(call.m, args)
		rets.append(_enc(ret))
		var st := {}
		for w in call.w:
			st[w] = pool[int(w.substr(6))].to_dict(true) if w.begins_with("sheet:") else vaults[int(w.substr(6))].duplicate(true)
		states.append(st)
	GoldenCodec.write(out_path, {"pool": pool_dicts, "vaults": vault_dicts, "calls": calls, "rets": rets, "states": states})
	quit(0)


func _pick(list: Array) -> Variant:
	return list[rng.randi() % list.size()]


func _pool() -> void:
	for d in ["res://data/weapons", "res://data/armor"]:
		for sub in DirAccess.get_directories_at(d):
			for f in DirAccess.get_files_at(d + "/" + sub):
				if f.ends_with(".tres"):
					var r := load(d + "/" + sub + "/" + f)
					if r is WeaponData:
						weapons.append(d + "/" + sub + "/" + f)
					elif r is ArmorData:
						armors[r.slot].append(d + "/" + sub + "/" + f)
	weapons.sort()
	for a in armors:
		a.sort()
	for a in CATALOG.specials + CATALOG.supers:
		skills.append(a.data_path())
	for i in 14:
		var arch: ArchetypeData = archetypes[i % archetypes.size()]
		var sheet := CharacterSheet.new()
		sheet.name = "P%d" % i
		sheet.start_as(arch)
		sheet.start_fixed_kit(arch)
		if i >= 10:
			sheet.skills_chosen = false
			sheet.set_skills = [null, null, null, null]
		sheet.gain_xp(_pick([0, 500, 4000, 30000, 90000, 400000]), CharacterSheet._default_rules(), XP_CONFIG)
		var pts := CharacterSheet.points_at(sheet.level, CharacterSheet._default_rules())
		for p in pts - sheet.spent_points():
			sheet.stats[rng.randi() % 6] += 1
		for k in 4:
			var s: ActionData = load(_pick(skills))
			var kind := 0 if s in CATALOG.specials else 1
			if s not in sheet.learned(kind):
				sheet.learned(kind).append(s)
			sheet.add_skill_xp(s.data_path(), rng.randi_range(0, 3000))
		pool.append(sheet)
	for v in 3:
		var slots: Array = []
		for k in 3:
			slots.append(pool[(v * 3 + k) % pool.size()].to_dict())
		var chest := AccountChest.new()
		chest.gold = 500
		vaults.append({"rev": 1, "roster": {"slots": slots}, "chest": AccountStore.to_dict(chest)})


func _resolve(args: Array) -> Array:
	var out: Array = []
	for a in args:
		if a is String:
			if a.begins_with("sheet:"):
				out.append(pool[int(a.substr(6))])
				continue
			if a.begins_with("stats:"):
				out.append(pool[int(a.substr(6))].fighter_stats())
				continue
			if a.begins_with("item:") or a.begins_with("skill:"):
				out.append(load(a.substr(a.find(":") + 1)))
				continue
			if a == "rules":
				out.append(CharacterSheet._default_rules())
				continue
			if a == "cfg":
				out.append(CONFIG)
				continue
			if a.begins_with("vault:"):
				out.append(vaults[int(a.substr(6))])
				continue
		if a is Dictionary and a.has("ints"):
			var typed: Array[int] = []
			typed.assign(a.ints)
			out.append(typed)
			continue
		out.append(a)
	return out


func _enc(v: Variant) -> Variant:
	if v is Resource:
		return v.resource_path if v.resource_path != "" else "@anon"
	if v is RefCounted:
		return "@obj"
	if v is Array:
		return v.map(_enc)
	if v is Dictionary:
		var d := {}
		for k in v:
			d[str(k)] = _enc(v[k])
		return d
	return v


func _call(i: int) -> Dictionary:
	var s := "sheet:%d" % (rng.randi() % pool.size())
	var s2 := "sheet:%d" % (rng.randi() % pool.size())
	var k := rng.randi() % 5
	var slot_list: Array = weapons if k == 0 else armors[k - 1]
	var item: String = "item:" + _pick(slot_list)
	var item2: String = "item:" + _pick(slot_list)
	var weapon: String = "item:" + _pick(weapons)
	var armor_k := 1 + rng.randi() % 4
	var armor: String = "item:" + _pick(armors[armor_k - 1])
	var skill: String = "skill:" + _pick(skills)
	var cut: String = _pick(["", "", "guardian", "bulwark"])
	var table: Array = [
		{"c": "GearBest", "m": "score", "a": [item, cut], "w": []},
		{"c": "GearBest", "m": "is_better", "a": [item, item2, cut], "w": []},
		{"c": "GearBest", "m": "slot_of", "a": [item], "w": []},
		{"c": "GearBest", "m": "weight_with", "a": [s, armor, armor_k - 1], "w": []},
		{"c": "GearBest", "m": "fits", "a": [s, "rules", armor, armor_k - 1], "w": []},
		{"c": "GearBest", "m": "weight_with_weapon", "a": [s, weapon], "w": []},
		{"c": "GearBest", "m": "fits_weapon", "a": [s, "rules", weapon], "w": []},
		{"c": "GearBest", "m": "preferred_cut", "a": [s], "w": []},
		{"c": "GearBest", "m": "meets", "a": [s, item], "w": []},
		{"c": "GearBest", "m": "carried", "a": [s], "w": []},
		{"c": "GearBest", "m": "weight_with_item", "a": [s, k, item], "w": []},
		{"c": "GearBest", "m": "wearable", "a": [s, "rules", k, item], "w": []},
		{"c": "GearBest", "m": "carryable_weapon", "a": [s, "rules", weapon], "w": []},
		{"c": "GearBest", "m": "upgrades", "a": [s, "rules", item], "w": []},
		{"c": "LoadoutCheck", "m": "report", "a": [s, rng.randi() % 3], "w": []},
		{"c": "LoadoutCheck", "m": "summary", "a": [s, rng.randi() % 3], "w": []},
		{"c": "LoadoutCheck", "m": "has_problem", "a": [s], "w": []},
		{"c": "LoadoutCheck", "m": "fixable", "a": [s], "w": []},
		{"c": "LoadoutCheck", "m": "empty_slots", "a": [s], "w": []},
		{"c": "LoadoutCheck", "m": "fix", "a": [s], "w": [s]},
		{"c": "RecommendedBuild", "m": "weights", "a": [str(_pick(archetypes).id)], "w": []},
		{"c": "RecommendedBuild", "m": "spread", "a": [{"ints": [rng.randi_range(0, 9), rng.randi_range(0, 9), 0, 3, 1, 0]}, rng.randi_range(0, 30), {"ints": [rng.randi_range(0, 9), 3, 3, 1, 0, 2]}], "w": []},
		{"c": "RecommendedBuild", "m": "skill_fit", "a": [skill, {"ints": [rng.randi_range(0, 9), 3, 3, 1, 0, 2]}], "w": []},
		{"c": "PartyRole", "m": "role_of", "a": ["stats:" + s.substr(6)], "w": []},
		{"c": "CharacterStats", "m": "rows", "a": ["stats:" + s.substr(6), "rules", "cfg"], "w": []},
		{"c": "CharacterStats", "m": "format", "a": [rng.randi_range(-500, 99999), rng.randi() % 5], "w": []},
		{"c": "CharacterStats", "m": "delta_text", "a": [rng.randi_range(0, 9999), rng.randi_range(0, 9999), rng.randi() % 5], "w": []},
		{"c": "SkillQuests", "m": "themes", "a": [str(_pick(archetypes).id)], "w": []},
		{"c": "SkillQuests", "m": "visible_themes", "a": [s], "w": []},
		{"c": "SkillQuests", "m": "closest", "a": [s], "w": []},
		{"c": "SkillQuests", "m": "tracker_line", "a": [s], "w": []},
		{"c": "SkillQuests", "m": "learn_earned", "a": [s], "w": [s]},
		{"c": "SkillQuests", "m": "add", "a": [s, _pick(["kills", "boss_kills", "dungeon_clears", "damage", "heal", "visit_armory"]), rng.randi_range(1, 400)], "w": [s]},
		{"c": "SkillQuests", "m": "add_share", "a": [s, _pick(["kills", "damage", "heal"]), rng.randi_range(1, 400), rng.randi_range(10, 100)], "w": [s]},
		{"c": "SkillQuests", "m": "features_of", "a": [skill], "w": []},
		{"c": "SkillQuests", "m": "stat_needs", "a": [skill, "stats:" + s.substr(6)], "w": []},
		{"c": "SkillQuests", "m": "ladders_on", "a": [str(_pick(archetypes).id), _pick(["kills", "damage", "heal"])], "w": []},
		{"c": "DungeonRewards", "m": "gold_share", "a": [rng.randi_range(0, 9999), rng.randi_range(0, 5), rng.randi() % 2 == 0], "w": []},
		{"c": "DungeonRewards", "m": "grant", "a": ["vault:%d" % (rng.randi() % 3), rng.randi() % 3, rng.randi_range(0, 90000), rng.randi_range(0, 4000), _pick([0, 50, 200]), _pick([0, 20])], "w": []},
		{"c": "DungeonRewards", "m": "record_clear", "a": ["vault:%d" % (rng.randi() % 3), rng.randi() % 3, _pick(["crypt", "warcamp", "graveyard"]), rng.randi_range(1, 30)], "w": []},
		{"c": "DungeonRewards", "m": "deep_clear", "a": ["vault:%d" % (rng.randi() % 3), rng.randi() % 3, rng.randi_range(1, 10), rng.randi() % 2 == 0, rng.randi(), rng.randi_range(0, 4), rng.randi_range(0, 90000)], "w": []},
		{"c": "DungeonRewards", "m": "fighters_guarding", "a": [_pick(["crypt", "warcamp", "graveyard"]), rng.randi_range(1, 30)], "w": []},
		{"c": "DungeonRewards", "m": "level_of", "a": ["vault:%d" % (rng.randi() % 3), rng.randi() % 3], "w": []},
	]
	var call: Dictionary = _pick(table)
	if call.c == "DungeonRewards" and call.a[0] is String and call.a[0].begins_with("vault:"):
		call.w = [call.a[0]]
	return call
