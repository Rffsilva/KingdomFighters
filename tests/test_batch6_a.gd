extends SceneTree
## Bug batch 6, bundle A: a familiar's extra shots are more familiars, a projectile with `shoves` knocks back,
## and a hit that pushes nothing leaves a pull already under way alone. Run with:
##   godot --headless --path . --script res://tests/test_batch6_a.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_familiar_shots_are_more_familiars()
	_test_shoving_projectile_knocks_back()
	_test_a_zero_push_keeps_a_slide()
	if _failures.is_empty():
		print("test_batch6_a: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAIL ", f)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)


func _sim(dummy_y: int) -> CombatSim:
	var me: FighterStats = PLAYER.duplicate()
	me.team = 1
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.team = 2
	dummy.max_health = 100000
	var sim := CombatSim.new(CONFIG, 3)
	sim.add_fighter(me, Vector2i(0, 0), 4)
	sim.add_fighter(dummy, Vector2i(0, dummy_y), 0)
	return sim


func _test_familiar_shots_are_more_familiars() -> void:
	var baked := SkillUpgrades.bake(load("res://data/specials/wolf_companion.tres"), [&"pack_of_two"])
	_check(baked.projectile.orbit_count >= 2, "Pack of Two calls two wolves, got %d" % baked.projectile.orbit_count)
	var cubs := SkillUpgrades.bake(load("res://data/specials/grizzly_familiar.tres"), [&"twin_cubs"])
	_check(cubs.projectile.orbit_count >= 2, "Twin Cubs calls two cubs, got %d" % cubs.projectile.orbit_count)
	var plain := SkillUpgrades.bake(load("res://data/specials/wolf_companion.tres"), [])
	_check(plain.projectile.orbit_count == 1, "one wolf without the capstone")


func _test_shoving_projectile_knocks_back() -> void:
	for path in ["res://data/specials/force_push.tres", "res://data/specials/warding_word.tres", "res://data/specials/temple_bell.tres"]:
		var a: ActionData = load(path)
		_check(a.shoves, "%s shoves" % path)


func _test_a_zero_push_keeps_a_slide() -> void:
	var sim := _sim(100)
	var t := sim.fighters[1]
	t.push_total = Vector2i(0, -2200)
	t.push_frames = 10
	t.push_done = 2
	sim._push_by(t, 0, 0, 8)
	_check(t.push_frames == 10 and t.push_total.y == -2200, "a zero push leaves a pull under way")
	t.push_done = 10
	sim._push_by(t, 0, 0, 8)
	_check(t.push_frames == 8, "a zero push on a finished slide is the plain push")
