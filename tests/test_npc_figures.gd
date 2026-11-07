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
	var cast: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(NpcFigures.CAST_PATH))
	for key in cast:
		if String(key).begins_with("_"):
			continue
		var d: Dictionary = cast[key]
		for slot in d.get("armor", {}):
			_check(load(d.armor[slot]) is ArmorData, "%s: %s does not load" % [key, slot])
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
	view.free()
	if _failures.is_empty():
		print("test_npc_figures: all passed")
		quit(0)
	else:
		for f2 in _failures:
			print("FAIL: ", f2)
		quit(1)
