extends SceneTree
## Headless tests for enemy attacks you can read (online combat, step 4, 2026-12-02): a fighter whose unit
## `telegraphs` winds up its heavy, Unique and Skills for at least SimConfig.telegraph_min_frames (its light does
## not change), an unflagged fighter and a boss are untouched, the AI interrupts a cast by its chance and steps out
## of a painted zone, and two runs agree.
##   godot --headless --path . --script res://tests/test_telegraphs.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const AXE: WeaponData = preload("res://data/weapons/bloodsand_axe/bloodsand_axe.tres")
const SHARD: ActionData = preload("res://data/specials/lumen_shard.tres")
const CLERIC: FighterStats = preload("res://data/presets/cleric_penitent_lash.tres")

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_the_numbers,
		test_a_flagged_heavy_is_wound_up_and_its_light_is_not,
		test_an_unflagged_fighter_is_unchanged,
		test_a_boss_is_untouched,
		test_ai_interrupts_a_cast_at_100_and_never_at_0,
		test_a_sworn_fighter_steps_out_of_a_zone,
		test_a_sworn_fighter_steps_out_of_a_projectile_lane,
		test_race_fighters_have_ai_numbers,
		test_two_runs_agree,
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


func _unit(telegraphs: bool, category := UnitData.Category.SOLDIER) -> UnitData:
	var u := UnitData.new()
	u.telegraphs = telegraphs
	u.category = category
	return u


func _stats(u: UnitData) -> FighterStats:
	var s: FighterStats = PLAYER.duplicate()
	s.weapon = AXE
	s.unit = u
	s.health_regen = false
	return s


func _duel(a: FighterStats, b: FighterStats) -> CombatSim:
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(a, Vector2i(0, 0), 0)
	sim.add_fighter(b, Vector2i(a.body_radius + b.body_radius + 10, 0), 4)
	return sim


func _step(sim: CombatSim, a: SimInput = null, b: SimInput = null) -> void:
	sim.step([a if a else SimInput.new(), b if b else SimInput.new()])


func test_the_numbers() -> void:
	_check(CONFIG.telegraph_min_frames == 36, "0.6 s")
	_check(AXE.heavy_attack.startup < 36, "the axe's heavy is quicker than the floor (%d)" % AXE.heavy_attack.startup)


## Ticks from the first step of `a` by fighter 0 until its active frames start.
func _windup(sim: CombatSim, a: ActionData) -> int:
	var f := sim.fighters[0]
	f.clear_action()
	f.status = FighterState.Status.FREE
	sim._start_action(f, a, 0)
	var n := 0
	while f.phase() == FighterState.Phase.STARTUP and n < 400:
		_step(sim)
		n += 1
	return n


func test_a_flagged_heavy_is_wound_up_and_its_light_is_not() -> void:
	var sim := _duel(_stats(_unit(true)), _stats(null))
	var f := sim.fighters[0]
	var light := AXE.light_attack
	sim._start_action(f, light, 0)
	_check(not f.painted and not sim.is_telegraphing(f), "the light is not painted")
	var quick := _windup(sim, light)
	_check(quick <= light.startup + 1, "the light's wind-up is as it was (%d, SF %d)" % [quick, light.startup])
	f.clear_action()
	f.status = FighterState.Status.FREE
	sim._start_action(f, AXE.heavy_attack, 0)
	_check(sim.is_telegraphing(f), "the heavy is painted while it winds up")
	f.clear_action()
	f.status = FighterState.Status.FREE
	var slow := _windup(sim, AXE.heavy_attack)
	_check(slow >= 36, "the heavy winds up at least 36 frames (%d)" % slow)
	_check(AXE.heavy_attack.startup < 36, "the data is not edited")
	_check(not sim.is_telegraphing(f), "painted no more once it lands")


func test_an_unflagged_fighter_is_unchanged() -> void:
	var sim := _duel(_stats(_unit(false)), _stats(null))
	var n := _windup(sim, AXE.heavy_attack)
	_check(n <= AXE.heavy_attack.startup + 1 and not sim.fighters[0].painted, "same wind-up, not painted (%d)" % n)


func test_a_boss_is_untouched() -> void:
	var sim := _duel(_stats(_unit(true, UnitData.Category.BOSS)), _stats(null))
	var move: ActionData = AXE.heavy_attack.duplicate()
	move.telegraphed = true
	move.startup = 20
	var n := _windup(sim, move)
	_check(n <= 21 and not sim.fighters[0].painted, "a boss's own move keeps its wind-up (%d)" % n)


## Fighter 0 (an AI with an Interrupt Skill) beside fighter 1 casting a spell.
func _interrupt_sim(chance: int) -> CombatSim:
	var prof := AiProfile.new()
	prof.interrupt_chance_percent = chance
	var hunter: FighterStats = CLERIC.duplicate()
	hunter.health_regen = false
	var kick := ActionData.new()
	kick.id = &"test_interrupt"
	kick.is_special = true
	kick.startup = 2
	kick.active = 3
	kick.recovery = 10
	kick.damage = 5
	kick.area_radius = 400
	kick.interrupts = true
	var mine: Array[ActionData] = [kick]
	hunter.specials = mine
	hunter.ai = prof
	var caster: FighterStats = CLERIC.duplicate()
	caster.health_regen = false
	var spell: ActionData = SHARD.duplicate()
	spell.cast_shape = ActionData.CastShape.CAST
	spell.startup = 60
	var theirs: Array[ActionData] = [spell]
	caster.specials = theirs
	var sim := _duel(hunter, caster)
	sim.fighters[0].ai_cooldown = 1000  # it only waits, so any action it takes is the answer to the cast
	return sim


func _cast_press() -> SimInput:
	var press := SimInput.new()
	press.special_1 = true
	return press


func _interrupted(sim: CombatSim) -> bool:
	for i in 20:
		_step(sim, null, _cast_press() if i == 0 else null)
		for e in sim.events:
			if e.type == "interrupted":
				return true
	return false


func test_ai_interrupts_a_cast_at_100_and_never_at_0() -> void:
	var on := _interrupt_sim(100)
	_step(on, null, _cast_press())
	_check(on.is_casting(on.fighters[1]), "the foe is casting")
	_check(_interrupted(on), "at 100 the cast is interrupted")
	_check(not _interrupted(_interrupt_sim(0)), "at 0 it never is")


func test_a_sworn_fighter_steps_out_of_a_zone() -> void:
	var prof := AiProfile.new()
	prof.avoid_telegraph_percent = 100
	var sworn := _stats(null)
	sworn.ai = prof
	var monster := _stats(_unit(true))
	var sim := _duel(sworn, monster)
	sim._start_action(sim.fighters[1], AXE.heavy_attack, 4)
	_check(sim.is_telegraphing(sim.fighters[1]), "the monster paints its heavy")
	_check(sim.hitbox_contains(sim.fighters[1], sim.fighters[0]), "the sworn fighter stands in it")
	var input := EnemyAi.think(sim, 0)
	_check(input.move_dir != Facing.NONE and input.move_dir in [3, 4, 5], "it steps away (%d)" % input.move_dir)


func test_a_sworn_fighter_steps_out_of_a_projectile_lane() -> void:
	var prof := AiProfile.new()
	prof.avoid_telegraph_percent = 100
	var sworn := _stats(null)
	sworn.ai = prof
	var monster := _stats(_unit(true))
	var sim := _duel(monster, sworn)
	sim.fighters[1].pos = Vector2i(200, 12) * CombatSim.UNITS_PER_PX
	sim._start_action(sim.fighters[0], SHARD, 0)
	_check(sim.is_telegraphing(sim.fighters[0]), "the monster paints its shot")
	_check(not sim.hitbox_contains(sim.fighters[0], sim.fighters[1]), "not in a melee box")
	_check(EnemyAi._in_painted_lane(sim, sim.fighters[0], sim.fighters[1], 360), "the sworn fighter stands in the lane")
	var input := EnemyAi.think(sim, 1)
	_check(input.move_dir == Facing.from_offset(0, 1), "it steps sideways, to its own side (%d)" % input.move_dir)
	sim.fighters[1].pos = Vector2i(200, 200) * CombatSim.UNITS_PER_PX
	_check(not EnemyAi._in_painted_lane(sim, sim.fighters[0], sim.fighters[1], 360), "off to the side is out of the lane")


func test_race_fighters_have_ai_numbers() -> void:
	var ai: AiProfile = load("res://data/ai/brigand.tres")
	_check(ai.interrupt_chance_percent == 60 and ai.avoid_telegraph_percent == 70, "Race Fighters answer casts and avoid zones")


func _run() -> String:
	var sim := _interrupt_sim(50)
	var seen := ""
	for i in 120:
		_step(sim, null, _cast_press() if i == 0 else null)
		seen += sim.fighters[0].snapshot() + sim.fighters[1].snapshot()
	return str(seen.hash())


func test_two_runs_agree() -> void:
	_check(_run() == _run(), "same run twice")
