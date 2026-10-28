extends SceneTree
## Headless test for the view fading an enemy's body after it has lain dead a
## while. View side only: the sim is never touched. Run with:
##   godot --headless --path . --script res://tests/test_corpse_fade.gd

const ArenaView := preload("res://scripts/game/arena_view.gd")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const GRUNT: UnitData = preload("res://data/units/grunt.tres")

var _failures: Array[String] = []


func _init() -> void:
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(PLAYER.duplicate(), Vector2i(0, 0), 0)
	var enemy := PLAYER.duplicate()
	enemy.unit = GRUNT
	sim.add_fighter(enemy, Vector2i(500, 0), 4)
	var view := ArenaView.new()
	view.sim = sim
	view.play_sounds = false
	view.on_step([] as Array[Dictionary])
	_check(view.corpse_opacity(1, sim.fighters[1]) == 1.0, "a living enemy is fully drawn")
	for f in sim.fighters:
		f.status = FighterState.Status.KO
	for i in ArenaView.CORPSE_LINGER_TICKS:
		view.on_step([] as Array[Dictionary])
	_check(view.corpse_opacity(1, sim.fighters[1]) == 1.0, "the body lies a while first")
	for i in ArenaView.CORPSE_FADE_TICKS / 2:
		view.on_step([] as Array[Dictionary])
	var half := view.corpse_opacity(1, sim.fighters[1])
	_check(half > 0.0 and half < 1.0, "then it fades: %s" % half)
	for i in ArenaView.CORPSE_FADE_TICKS:
		view.on_step([] as Array[Dictionary])
	_check(view.corpse_opacity(1, sim.fighters[1]) == 0.0, "then it is gone")
	_check(view.corpse_opacity(0, sim.fighters[0]) == 1.0, "a player's body stays")
	if _failures.is_empty():
		print("test_corpse_fade: all passed")
		quit(0)
	else:
		for m in _failures:
			print("FAILED: ", m)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
