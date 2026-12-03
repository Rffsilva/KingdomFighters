extends SceneTree
## Headless tests for the Weapon Master's window drawn with pictures (polish
## round 7, 2026-11-12): every move of every family has a job, a picture and a
## plain sentence; the window shows six tiles, the equipped ones checked, all open
## (no mastery); picking one equips it and keeps the focus on it; every family's
## moves have a rendered pose and a diagram.
## Run with: godot --headless --path . --script res://tests/test_weapon_master_window.gd

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")

var _failures: Array[String] = []
var _count := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	test_every_move_has_a_job_and_a_sentence()
	test_every_move_has_a_picture()
	test_same_job_moves_differ_in_marks()
	await test_window_shows_six_tiles()
	await test_level_one_picks_the_third_moves()
	await test_pick_equips_and_keeps_focus()
	test_poses_found_or_fallback()
	await test_no_weapon_line()
	if _failures.is_empty():
		print("All %d tests passed." % _count)
		quit(0)
	else:
		for m in _failures:
			printerr("FAIL: ", m)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)


func _sets() -> Array[WeaponMoveSet]:
	return WeaponChoice.sets()


func _sheet(weapon: String) -> CharacterSheet:
	var c := CharacterSheet.new()
	c.name = "Tester"
	c.start_as(load("res://data/archetypes/barbarian.tres"))
	c.weapons[0] = load("res://data/weapons/%s/%s.tres" % [weapon, weapon])
	return c


func _open(sheet: CharacterSheet) -> WeaponMaster:
	var m := WeaponMaster.new()
	root.add_child(m)
	m.open(sheet)
	for k in 3:
		await process_frame
	return m


func test_every_move_has_a_job_and_a_sentence() -> void:
	_count += 1
	for ms in _sets():
		for kind in [&"ender", &"unique"]:
			var n := ms.enders.size() if kind == &"ender" else ms.uniques.size()
			_check(n == 3, "%s has three of %s" % [ms.family, kind])
			for i in n:
				var job := MoveDiagram.job_of(ms, kind, i)
				var purposes: PackedStringArray = ms.ender_purposes if kind == &"ender" else ms.unique_purposes
				var lead := StringName(purposes[i].get_slice(":", 0).strip_edges()) if ":" in purposes[i] else &""
				_check(lead in MoveDiagram.JOBS, "%s %s %d's purpose opens on its job word (tools/gen_weapon_moves.py)" % [ms.family, kind, i])
				_check(job in MoveDiagram.JOBS, "%s %s %d has a known job (%s)" % [ms.family, kind, i, job])
				_check(MoveDiagram.sentence_of(ms, kind, i).length() > 5, "%s %s %d has a sentence" % [ms.family, kind, i])


func test_every_move_has_a_picture() -> void:
	_count += 1
	for ms in _sets():
		var moves: Array = ms.enders + ms.uniques
		for a in moves:
			var e := MoveDiagram.extent_of(a)
			_check(e[0] > 0 and e[1] > MoveDiagram.BODY and e[2] > 0, "%s has a picture with a size" % a.id)


## Two moves of one job in a set must differ in what the diagram draws beyond the job's ground
## (hits, startup, hyperarmor, reach), so the pictures tell them apart.
func test_same_job_moves_differ_in_marks() -> void:
	_count += 1
	var barrage := ActionData.new()
	barrage.active = 9
	barrage.rehit_interval = 3
	_check(MoveDiagram.marks_of(barrage).hits == 3, "a barrage shows a hit per rehit")
	var armored := ActionData.new()
	armored.hyperarmor_percent = 60
	_check(MoveDiagram.marks_of(armored).armor == 60, "hyperarmor is a mark")
	_check(MoveDiagram.marks_of(null).hits == 1, "no move, one hit")
	for ms in _sets():
		var seen := {}
		var moves: Array = ms.enders + ms.uniques
		for i in moves.size():
			var a: ActionData = moves[i]
			var kind: StringName = &"ender" if i < ms.enders.size() else &"unique"
			var j := MoveDiagram.job_of(ms, kind, i if kind == &"ender" else i - ms.enders.size())
			var m := MoveDiagram.marks_of(a)
			var key := "%s %s %s %s %s %s" % [j, m.hits, m.startup / 3, m.armor > 0, m.reach / 12, m.carry / 25]
			_check(not seen.has(key), "%s and %s share a job and look the same in the diagram" % [seen.get(key, ""), a.id])
			seen[key] = a.id


func test_window_shows_six_tiles() -> void:
	_count += 1
	var sheet := _sheet("war_hammer")
	var ms := WeaponChoice.set_for(sheet.weapons[0])
	WeaponChoice.pick(sheet, ms, &"ender", 1)
	var m: WeaponMaster = await _open(sheet)
	_check(m.tiles.size() == 6, "six move tiles (got %d)" % m.tiles.size())
	var equipped := m.tiles.filter(func(t): return t.equipped)
	_check(equipped.size() == 2, "one ender and one Unique are checked")
	for t in m.tiles:
		_check(t.tile.focus_mode == Control.FOCUS_ALL and not t.tile.disabled, "every tile takes focus")
		_check(t.tile.custom_minimum_size.y >= 44, "a tile is a fingertip tall")
	var focused := m.get_viewport().gui_get_focus_owner()
	_check(focused == m.tiles[1].tile, "the focus opens on the equipped ender")
	m.queue_free()
	await process_frame


func test_level_one_picks_the_third_moves() -> void:
	_count += 1
	var sheet := _sheet("war_hammer")
	sheet.level = 1
	var ms := WeaponChoice.set_for(sheet.weapons[0])
	var m: WeaponMaster = await _open(sheet)
	var third: Dictionary = m.tiles.filter(func(t): return t.kind == &"ender" and t.index == 2)[0]
	third.tile.grab_focus()
	await process_frame
	_check(m._detail_name.text == ms.ender(2).display_name, "the third ender shows in the detail")
	third.tile.pressed.emit()
	for k in 3:
		await process_frame
	var uniq: Dictionary = m.tiles.filter(func(t): return t.kind == &"unique" and t.index == 2)[0]
	uniq.tile.pressed.emit()
	for k in 3:
		await process_frame
	_check(str(WeaponChoice.picks(sheet, ms)) == str([2, 2]), "a level 1 character equips the third ender and Unique")
	m.queue_free()
	await process_frame


func test_pick_equips_and_keeps_focus() -> void:
	_count += 1
	var sheet := _sheet("greatmaul")
	var ms := WeaponChoice.set_for(sheet.weapons[0])
	var m: WeaponMaster = await _open(sheet)
	var target: Dictionary = m.tiles.filter(func(t): return t.kind == &"unique" and t.index == 2)[0]
	target.tile.grab_focus()
	target.tile.pressed.emit()
	for k in 3:
		await process_frame
	_check(WeaponChoice.picks(sheet, ms)[1] == 2, "the third Unique is equipped")
	var now: Dictionary = m.tiles.filter(func(t): return t.kind == &"unique" and t.index == 2)[0]
	_check(now.equipped, "its tile is checked")
	_check(m.get_viewport().gui_get_focus_owner() == now.tile, "the focus stays on the tile picked")
	m.queue_free()
	await process_frame


## Every move of every family has its rendered pose (python3 tools/gen_move_poses.py <family>)
## and its diagram; without the pose the window would fall back to the diagram alone.
func test_poses_found_or_fallback() -> void:
	_count += 1
	for ms in _sets():
		for a in ms.enders + ms.uniques:
			_check(WeaponMaster.pose_texture(a) != null, "%s (%s) has a rendered pose: run tools/gen_move_poses.py %s" % [a.id, ms.family, ms.family])
			_check(MoveDiagram.extent_of(a)[1] > MoveDiagram.BODY, "%s has a diagram" % a.id)
	_check(WeaponMaster.pose_texture(null) == null, "no move, no pose")


func test_no_weapon_line() -> void:
	_count += 1
	var c := CharacterSheet.new()
	c.name = "Tester"
	var m: WeaponMaster = await _open(c)
	_check(m.tiles.is_empty(), "with no weapon there are no tiles")
	m.queue_free()
	await process_frame
