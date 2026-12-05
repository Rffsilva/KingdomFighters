extends SceneTree
## Golden trace of QuestBook (the quest chain, side quests and rewards) for the TypeScript port.
##   godot --headless --path . --script res://tools/golden/trace_quests.gd -- <out.json>
## A list of calls {c: class, m: static function, a: args, w: sheets the call may change} on a pool of characters and gear.
## An argument "sheet:N" is pool character N, "stats:N" its fighter_stats(), "item:<path>" a WeaponData or ArmorData, "skill:<path>"
## an ActionData, "rules" and "cfg" the stat rules and SimConfig, "vault:N" vault N (a roster of the pool and a chest); the
## call's return value is recorded (a Resource as its path or its scalar variables) with the state of every sheet or vault it
## may have changed.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const XP_CONFIG: XpConfig = preload("res://data/xp_config.tres")
const CALLS := 900

var rng := RandomNumberGenerator.new()
var archetypes: Array[ArchetypeData] = []
var pool: Array[CharacterSheet] = []
var vaults: Array = []
var ctxs: Array = []
var weapons: Array[String] = []
var armors: Array = [[], [], [], []]
var skills: Array[String] = []
var scripts := {}


func _init() -> void:
	var out_path: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp/golden_quests.json"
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
	var ctx_dicts: Array = []
	for i in pool.size():
		ctx_dicts.append(_new_ctx(i))
	var calls: Array = []
	var rets: Array = []
	var states: Array = []
	for i in CALLS:
		var call := _call(i)
		calls.append(call)
		var args := _resolve(call.a)
		var ret: Variant
		if call.c == "@sheet":
			ret = args[0].callv(call.m, args.slice(1))
		else:
			var script: GDScript = load(scripts[call.c])
			ret = script.callv(call.m, args)
		rets.append(_enc(ret))
		var st := {}
		for w in call.w:
			st[w] = pool[int(w.substr(6))].to_dict(true) if w.begins_with("sheet:") else AccountStore.to_dict(ctxs[int(w.substr(4))].chest)
		states.append(st)
	GoldenCodec.write(out_path, {"ctx": ctx_dicts, "pool": pool_dicts, "vaults": vault_dicts, "calls": calls, "rets": rets, "states": states})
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
	for v in 0:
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
			if a == "xp":
				out.append(XP_CONFIG)
				continue
			if a == "cfg":
				out.append(CONFIG)
				continue
			if a.begins_with("ctx:"):
				out.append(ctxs[int(a.substr(4))])
				continue
			if a.begins_with("quest:"):
				out.append(QuestBook.find(a.substr(6)))
				continue
			if a.begins_with("chest:"):
				out.append(ctxs[int(a.substr(6))].chest)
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
	if v is QuestBook.Quest:
		return "quest:" + v.id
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


func _new_ctx(i: int) -> Dictionary:
	var ctx := QuestBook.Context.new()
	var chest := AccountChest.new()
	chest.gold = rng.randi_range(0, 2000)
	for item in pool[i].owned:
		if rng.randi() % 2 == 0:
			chest.pieces.append(LootItem.from_instance(item, pool[i].archetype))
	ctx.chest = chest
	for level in 3:
		ctx.tutorial[level] = Vector2i(rng.randi_range(0, 4), 4)
	ctx.tour = Vector2i(rng.randi_range(0, 3), 3)
	ctxs.append(ctx)
	return {"chest": AccountStore.to_dict(chest), "tutorial": ctx.tutorial, "tour": ctx.tour}


func _call(i: int) -> Dictionary:
	var n := rng.randi() % pool.size()
	var s := "sheet:%d" % n
	var ctx := "ctx:%d" % n
	var ids: Array = QuestBook.all().map(func(q): return q.id)
	var q: String = "quest:" + _pick(ids)
	var table: Array = [
		{"c": "QuestBook", "m": "is_done", "a": [s, q], "w": []},
		{"c": "QuestBook", "m": "current", "a": [s], "w": []},
		{"c": "QuestBook", "m": "is_accepted", "a": [s, q], "w": []},
		{"c": "QuestBook", "m": "offered", "a": [s], "w": []},
		{"c": "QuestBook", "m": "taken", "a": [s], "w": []},
		{"c": "QuestBook", "m": "active", "a": [s], "w": []},
		{"c": "QuestBook", "m": "accept", "a": [s, q], "w": [s]},
		{"c": "QuestBook", "m": "accept", "a": [s, q], "w": [s]},
		{"c": "QuestBook", "m": "track", "a": [s, q], "w": [s]},
		{"c": "QuestBook", "m": "untrack", "a": [s], "w": [s]},
		{"c": "QuestBook", "m": "chain_progress", "a": [s], "w": []},
		{"c": "QuestBook", "m": "value", "a": [s, q, ctx], "w": []},
		{"c": "QuestBook", "m": "value", "a": [s, q, ctx], "w": []},
		{"c": "QuestBook", "m": "met", "a": [s, q, ctx], "w": []},
		{"c": "QuestBook", "m": "progress_text", "a": [s, q, ctx], "w": []},
		{"c": "QuestBook", "m": "tracker_lines", "a": [s, ctx], "w": []},
		{"c": "QuestBook", "m": "refresh", "a": [s, ctx], "w": [s, ctx]},
		{"c": "QuestBook", "m": "refresh", "a": [s, ctx], "w": [s, ctx]},
		{"c": "QuestBook", "m": "refresh", "a": [s, ctx], "w": [s, ctx]},
		{"c": "QuestBook", "m": "chapter_name", "a": [_pick(["tutorial", "first_steps", "dungeons", "nope"])], "w": []},
		{"c": "@sheet", "m": "gain_xp", "a": [s, rng.randi_range(100, 90000), "rules", "xp"], "w": [s]},
		{"c": "@sheet", "m": "gain_xp", "a": [s, rng.randi_range(100, 20000), "rules", "xp"], "w": [s]},
		{"c": "@sheet", "m": "record_clear", "a": [s, _pick(["crypt", "warcamp", "graveyard", "ember_forge"]), rng.randi_range(1, 3)], "w": [s]},
		{"c": "@sheet", "m": "note_quest", "a": [s, _pick(["arena_round", "visit_armory", "kills", "world_bosses", "visit_trainer", "visit_bank"]), rng.randi_range(0, 12)], "w": [s]},
		{"c": "@sheet", "m": "bump_quest", "a": [s, _pick(["upgrades", "attributes", "visit_armory", "visit_weapon_master"])], "w": [s]},
		{"c": "@sheet", "m": "add_skill_xp", "a": [s, _pick(skills), rng.randi_range(100, 5000)], "w": [s]},
	]
	var call: Dictionary = _pick(table)
	return call
