extends SceneTree
## Headless test that a scene's objects are freed with it (2026-11-13: Ricardo's browser crashed after 15
## minutes of play and again going down into the Crypt from the Scrapmoor). Counted objects that hold each
## other are never freed, and every Open World outing left its map, sim, painter and their cached art in
## memory through such rings (a prop's draw lambda holds its painter; OrcYards held the painter that owns
## it). Each scene is opened, played for a moment and left; no counted object its nodes held may outlive
## it, and SceneRelease.drop breaks a ring. Run with:
##   godot --headless --path . --script res://tests/test_scene_release.gd

const SCENES := ["courtyard", "world", "dungeon", "survivors", "throne_room", "training_room", "versus", "duel_pit",
	"tutorial", "characters"]
const TEST_SAVE := "user://test_scene_release.json"
const TEST_ACCOUNT := "user://test_scene_release_account.json"
const WorldScene := preload("res://scripts/game/world.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")

var _failures: Array[String] = []


class Ring:
	extends RefCounted
	var other: RefCounted
	var list: Array[Dictionary] = []
	var act := Callable()


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _run() -> void:
	_drop()
	await _scenes()
	if _failures.is_empty():
		print("test_scene_release: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


## SceneRelease.drop breaks a ring of two objects and a ring through a lambda in a list.
func _drop() -> void:
	var a := Ring.new()
	var b := Ring.new()
	a.other = b
	b.other = a
	var seen_a: WeakRef = weakref(a)
	var seen_b: WeakRef = weakref(b)
	var shared: Array[Dictionary] = [{"kept": true}]
	a.list = shared
	a = null
	b = null
	_check(seen_a.get_ref() != null, "two objects that hold each other stay (the ring the test is about)")
	SceneRelease.drop(seen_a.get_ref())
	_check(seen_a.get_ref() == null and seen_b.get_ref() == null, "drop frees both")
	_check(shared.size() == 1, "drop leaves a shared list as it was")
	var seen_c := _lambda_ring()
	_check(seen_c.get_ref() != null, "an object held by its own lambda stays")
	SceneRelease.drop(seen_c.get_ref())
	_check(seen_c.get_ref() == null, "drop frees an object held by its own lambdas")
	SceneRelease.drop(null)


## An object whose list and callable hold lambdas that hold it (made here, so no temporary of the caller's
## keeps it alive).
func _lambda_ring() -> WeakRef:
	var c := Ring.new()
	c.list.append({"draw": func(): return c.list.size()})
	c.act = func(): return c
	return weakref(c)


## The counted objects (not resources) in the script variables of `node` and its children, by where they are.
func _held(node: Node, out: Dictionary, path: String, depth := 0) -> void:
	for prop in node.get_property_list():
		if prop.type == TYPE_OBJECT and (prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE):
			var v: Variant = node.get(prop.name)
			if is_instance_valid(v) and v is RefCounted and not v is Resource and not v is DungeonRun and not v is WorldRun:
				out["%s.%s" % [path, prop.name]] = weakref(v)
	if depth < 3:
		for child in node.get_children():
			_held(child, out, "%s/%s" % [path, child.name], depth + 1)


func _scenes() -> void:
	var roster := CharacterRoster.new(TEST_SAVE)
	var hero := SurvivorCards.sample_character(&"barbarian", 5)
	roster.slots[0] = hero
	roster.save()
	WorldScene.roster_path = TEST_SAVE
	WorldScene.account_path = TEST_ACCOUNT
	Screen.courtyard_slot = 0
	for name in SCENES:
		if name == "dungeon":
			var theme: DungeonTheme = load("res://data/dungeons/themes/crypt.tres")
			var party: Array[Dictionary] = [{"name": hero.name, "level": hero.level}]
			DungeonRun.current = DungeonRun.new(theme, theme.level_of_floor(1), 7, party)
		change_scene_to_file("res://scenes/%s.tscn" % name)
		for k in 40:
			await process_frame
		_check(current_scene != null, "%s opens" % name)
		if current_scene == null:
			continue
		var held := {}
		_held(current_scene, held, name)
		_check(not held.is_empty() or name == "characters", "%s holds objects to watch" % name)
		change_scene_to_file("res://scenes/main_menu.tscn")
		for k in 10:
			await process_frame
		DungeonRun.current = null
		WorldRun.current = null
		for key in held:
			_check(held[key].get_ref() == null, "%s outlives its scene: something it holds holds it back (SceneRelease)" % key)
	RunLoot.pending.clear()
	for p in [TEST_SAVE, TEST_ACCOUNT]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	WorldScene.roster_path = ""
	WorldScene.account_path = ""
	Screen.courtyard_slot = -1
