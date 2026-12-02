extends SceneTree
## Headless tests for Stunned (Proposed numbers, 2026-11-12): a poise break
## holds the fighter in a hard stop, capped, with immunity after, never on a
## boss, and the state copies for rollback. Run with:
##   godot --headless --path . --script res://tests/test_stun.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_a_break_stuns_for_at_least_the_floor,
		test_the_stun_is_capped,
		test_damage_does_not_end_it_and_it_cannot_act,
		test_immunity_after_a_stun,
		test_a_boss_is_never_stunned,
		test_the_state_copies,
		test_a_light_that_does_not_break_does_not_stun,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("All %d tests passed." % tests.size())
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		print("%d checks failed." % _failures.size())
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


func _sim(hitstun := -1) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(player.body_radius + dummy.body_radius + 10, 0), 4)
	return sim


## Fills the dummy's bar to just under full, so the next hit breaks it.
func _almost_full(sim: CombatSim) -> void:
	var d := sim.fighters[1]
	d.poise_milli = sim.poise_max_of(d) * 1000 - 1


## One light hit on the dummy.
func _hit(sim: CombatSim) -> void:
	var light := sim.weapon_of(sim.fighters[0]).light_attack
	for i in light.startup + light.active + 2:
		var input := SimInput.new()
		input.normal = i == 0
		sim.step([input, SimInput.new()])


func test_a_break_stuns_for_at_least_the_floor() -> void:
	var sim := _sim()
	_almost_full(sim)
	_hit(sim)
	var d := sim.fighters[1]
	_check(d.stunned and sim.is_stunned(d), "the break stunned")
	_check(d.status == FighterState.Status.HITSTUN, "held in hitstun")
	# Stun ticks at the stun, before the frames that passed since.
	var light := sim.weapon_of(sim.fighters[0]).light_attack
	_check(d.stun_ticks <= CONFIG.player_stun_frames, "within the stun length")
	var saw := false
	for e in sim.events:
		saw = saw or e.get("status", &"") == &"stunned"
	_check(saw or d.stun_ticks > 0, "a status event or a running stun")
	_check(d.stun_ticks >= CONFIG.player_stun_frames - light.startup - light.active - 4, "about the full stun (%d)" % d.stun_ticks)


func test_the_stun_is_capped() -> void:
	var sim := _sim()
	_almost_full(sim)
	var d := sim.fighters[1]
	var light := sim.weapon_of(sim.fighters[0]).light_attack
	var orig := light.hitstun
	light.hitstun = 500
	var original_cap := CONFIG.player_stun_frames
	for i in light.startup + 1:
		var input := SimInput.new()
		input.normal = i == 0
		sim.step([input, SimInput.new()])
	light.hitstun = orig
	_check(d.stunned, "stunned")
	_check(d.stun_ticks <= original_cap, "the hit's own hitstun does not lengthen it: %d (%d)" % [original_cap, d.stun_ticks])
	_check(d.stun_ticks >= original_cap - 2, "and it is the whole stun")


func test_damage_does_not_end_it_and_it_cannot_act() -> void:
	var sim := _sim()
	var d := sim.fighters[1]
	d.stunned = true
	d.status = FighterState.Status.HITSTUN
	d.stun_ticks = 50
	var before := d.pos
	for i in 10:
		var input := SimInput.new()
		input.normal = true
		input.move_dir = 4
		sim.step([SimInput.new(), input])
	_check(d.status == FighterState.Status.HITSTUN and d.pos == before, "cannot move or act while stunned")
	# A hit on a stunned fighter does not shorten it.
	d.stun_ticks = 50
	var hp := d.health_milli
	_hit(sim)
	_check(d.health_milli < hp, "damaged")
	_check(d.stunned and d.stun_ticks > 0 and d.stun_ticks >= 50 - 14, "damage did not break or reset it (%d)" % d.stun_ticks)


func test_immunity_after_a_stun() -> void:
	var sim := _sim()
	var d := sim.fighters[1]
	d.stunned = true
	d.status = FighterState.Status.HITSTUN
	d.stun_ticks = 2
	for i in 4:
		sim.step([SimInput.new(), SimInput.new()])
	_check(not d.stunned and d.status == FighterState.Status.FREE, "free after the stun")
	_check(d.stun_immunity_ticks > 0 and d.stun_immunity_ticks <= CONFIG.player_stun_immunity_frames, "immune for a while")
	_almost_full(sim)
	_hit(sim)
	_check(not d.stunned, "no second stun while immune")
	d.poise_milli = 0
	_hit(sim)
	_check(d.poise_milli == 0 and d.status != FighterState.Status.HITSTUN, "and the bar does not fill while immune")
	# After the immunity runs out it stuns again.
	for i in CONFIG.player_stun_immunity_frames + 120:
		sim.step([SimInput.new(), SimInput.new()])
	_check(d.stun_immunity_ticks == 0, "immunity ran out")
	_almost_full(sim)
	_hit(sim)
	_check(d.stunned, "stunned again")


func test_a_boss_is_never_stunned() -> void:
	var sim := _sim()
	var d := sim.fighters[1]
	sim._stun(d, 1)
	_check(d.stunned, "a plain fighter takes a direct stun")
	d.stunned = false
	d.stun_immunity_ticks = 0
	var unit := UnitData.new()
	unit.category = UnitData.Category.BOSS
	d.stats = d.stats.duplicate()
	d.stats.unit = unit
	_check(BossRules.is_boss(d), "now a boss")
	sim._stun(d, 1)
	_check(not d.stunned, "a boss is not stunned")


func test_the_state_copies() -> void:
	var sim := _sim()
	var d := sim.fighters[1]
	d.stunned = true
	d.stun_immunity_ticks = 77
	var saved := sim.save_state()
	d.stunned = false
	d.stun_immunity_ticks = 0
	sim.load_state(saved)
	_check(d.stunned and d.stun_immunity_ticks == 77, "the saved state keeps the stun and its immunity")
	_check(d.snapshot().ends_with("|1|77"), "the snapshot holds it")


func test_a_light_that_does_not_break_does_not_stun() -> void:
	var sim := _sim()
	_hit(sim)
	_check(not sim.fighters[1].stunned, "a fresh bar does not break on a light")
