extends SceneTree
## Headless test for the NPCs as low-poly figures (depth pass 2026-11-07):
## every person in the courtyard (but the bank, a strongroom) has an entry in
## data/kingdom/npc_cast.json, every entry builds a fighter whose armor,
## weapon and race load, its act plays a real move of its weapon, and an NPC
## turns toward the character one step at a time. Run with:
##   godot --headless --path . --script res://tests/test_npc_figures.gd

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _init() -> void:
	var figures := NpcFigures.new()
	for id in NpcMotion.ids():
		if id == &"kingdom_bank":
			continue
		_check(figures.has(id), "%s has no figure in npc_cast.json" % id)
	for id in [&"quartermaster", &"goblin", &"goblin_kid"]:
		_check(figures.has(id), "%s has no figure" % id)
	# The Kingdom's folk at every outpost (to-do sweep 2026-11-12): a figure, a motion row and a look list each.
	for f in WorldAlive.FOLK:
		_check(figures.has(f[0]), "outpost folk %s has no figure" % f[0])
		_check(NpcMotion.has(f[0]) and NpcMotion.LOOKS.has(f[0]), "outpost folk %s has no motion or looks" % f[0])
	var cast: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(NpcFigures.CAST_PATH))
	var chests := {}
	for key in cast:
		if String(key).begins_with("_"):
			continue
		var d: Dictionary = cast[key]
		# Every human NPC wears an outfit of its own (tools/lowpoly/npc_armor.py), no two the same.
		if d.get("race", "") == "":
			var chest: String = d.armor.get("chest", "")
			_check(chest.begins_with("res://data/npc_gear/"), "%s does not wear an outfit of its own" % key)
			_check(not chests.has(chest), "%s and %s share a chest piece" % [key, chests.get(chest, "")])
			chests[chest] = key
			for slot in d.armor:
				var piece: ArmorData = load(d.armor[slot])
				_check(DirAccess.dir_exists_absolute("res://art/armor/%s" % piece.id), "%s: no art folder for %s" % [key, piece.id])
		for slot in d.get("armor", {}):
			_check(load(d.armor[slot]) is ArmorData, "%s: %s does not load" % [key, slot])
		if d.get("race", "") == "" and d.get("weapon", "") != "":
			_check(String(d.weapon).begins_with("res://data/npc_gear/tools/"), "%s holds a weapon that is not a tool of its own" % key)
			var tool: WeaponData = load(d.weapon)
			_check(DirAccess.dir_exists_absolute("res://art/weapons/%s" % tool.id), "%s: no art for tool %s" % [key, tool.id])
		for slot in ["weapon", "off_hand"]:
			if d.get(slot, "") != "":
				_check(load(d[slot]) is WeaponData, "%s: %s does not load" % [key, slot])
		if d.get("race", "") != "":
			_check(load(d.race) is RaceData, "%s: race does not load" % key)
		var f := figures.fighter(StringName(key))
		_check(f != null and f.stats.appearance is Appearance, "%s builds no fighter" % key)
		var act: String = d.get("act", "")
		if act != "":
			_check(NpcFigures.MOVES.has(act), "%s: unknown act %s" % [key, act])
			var move: ActionData = f.stats.weapon.get(NpcFigures.MOVES[act]) if f.stats.weapon else null
			_check(move != null, "%s: its weapon has no %s move" % [key, act])
	# Turning: from resting south to east, one step every TURN_TICKS ticks.
	var view := Node2D.new()
	root.add_child(view)
	var f := figures.fighter(&"helper")
	f.facing = NpcFigures.REST_FACING
	figures.draw(view, &"helper", Vector2(100, 100), 0, 0.0, 0)
	_check(f.facing == 1, "the Helper turns one step toward the character, got %d" % f.facing)
	figures.draw(view, &"helper", Vector2(100, 100), 0, 0.0, NpcFigures.TURN_TICKS)
	_check(f.facing == 0, "the Helper ends facing the character, got %d" % f.facing)
	# Its act poses the move, and outside it the figure stands free.
	figures.draw(view, &"trainer", Vector2(100, 100), -1, 0.5, 1)
	_check(figures.fighter(&"trainer").status == FighterState.Status.ACTION, "the Trainer's act plays his move")
	figures.draw(view, &"trainer", Vector2(100, 100), -1, 0.0, 2)
	_check(figures.fighter(&"trainer").status == FighterState.Status.FREE, "the Trainer stands free outside his act")
	# The camps' folk wear work gear by job over their race's body.
	var cook := figures.fighter(&"goblin/stir")
	_check(cook.stats.helm != null and cook.stats.helm.id == &"npc_cook_toque", "a stirring goblin wears a cook's toque")
	_check(figures.fighter(&"goblin").stats.helm == null, "a goblin with no job wears no helm")
	for job in figures._jobs:
		for slot in figures._jobs[job]:
			_check(load(figures._jobs[job][slot]) is ArmorData, "job %s: %s does not load" % [job, slot])
	# A crowd's figures differ (art review 2026-11-10): by variant a build of its own, some bare headed; a child has a big head.
	_check(figures.has(&"goblin/stir~1"), "a variant of a figure is still that figure")
	_check(figures.fighter(&"goblin/stir~1").stats.helm == null, "variant 1 goes bare headed")
	_check(figures.fighter(&"goblin/stir~2").stats.helm != null, "variant 2 keeps its job's helm")
	_check(figures.height(&"goblin~4") > figures.height(&"goblin~1"), "variants differ in height")
	_check(figures._painter(&"goblin_kid").head_grow > 1.0, "a child's head is big for its body")
	# Life (2026-11-08): it looks about on its own rhythm and glances only when the character is near.
	var far := figures.live(&"gatekeeper", Vector2.ZERO, Vector2(NpcMotion.GLANCE_RANGE + 300.0, 0), true, false, 0)
	_check(far.toward == NpcMotion.idle_facing(&"gatekeeper", 0), "a far character is not looked at")
	var used := figures.live(&"armory", Vector2.ZERO, Vector2(0, -50), true, true, 0)
	_check(used.toward == 6, "a NPC in use faces the character, got %d" % used.toward)
	var stares := 0
	for tick in range(0, 2400, 6):
		var life := figures.live(&"armory", Vector2.ZERO, Vector2(150, 0), true, false, tick)
		if life.toward == 0:
			stares += 1
	_check(stares > 0 and stares < 2400 / 6 * 0.4, "an NPC glances at a near character now and then, not all the time (%d of %d)" % [stares, 2400 / 6])
	view.free()
	if _failures.is_empty():
		print("test_npc_figures: all passed")
		quit(0)
	else:
		for f2 in _failures:
			print("FAIL: ", f2)
		quit(1)
