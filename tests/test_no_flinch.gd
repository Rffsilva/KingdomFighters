extends SceneTree
## Headless tests for "no flinch" (online combat, step 2, 2026-12-02): a hit deals
## damage and poise damage and never interrupts by itself; the only stop is a
## full poise bar (Stunned, then immune by rank); no hitstop in the sim, the
## event carries it; Skills pressed in an action are queued; the Combo chain
## continues whether or not the last hit landed; a dodge cancels any recovery.
##   godot --headless --path . --script res://tests/test_no_flinch.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const CLERIC: FighterStats = preload("res://data/presets/cleric_penitent_lash.tres")
const SHARD: ActionData = preload("res://data/specials/lumen_shard.tres")

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_the_numbers,
		test_a_player_hit_five_times_keeps_acting,
		test_a_hit_does_not_push_or_freeze,
		test_a_grunt_staggers_on_a_medium,
		test_a_champion_is_stunned_then_immune,
		test_a_boss_is_never_stunned,
		test_the_skill_queue_fires_after_the_swing,
		test_the_chain_continues_on_a_whiff,
		test_a_dodge_cancels_a_recovery,
		test_a_block_stun_has_immunity,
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


## `victim` (fighter 1, no AI attacks) next to `attacker` (fighter 0).
func _duel(victim_unit: UnitData = null) -> CombatSim:
	var a: FighterStats = PLAYER.duplicate()
	var v: FighterStats = DUMMY.duplicate()
	v.ai_attack_interval = 0
	v.unit = victim_unit
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(a, Vector2i(0, 0), 0)
	sim.add_fighter(v, Vector2i(a.body_radius + v.body_radius + 10, 0), 4)
	return sim


func _step(sim: CombatSim, input: SimInput = null) -> void:
	sim.step([input if input else SimInput.new(), SimInput.new()])


func _unit(rank: int, category: int = UnitData.Category.SOLDIER) -> UnitData:
	var u := UnitData.new()
	u.rank = rank
	u.category = category
	return u


## One light (or medium) by fighter 0, run through its recovery.
func _swing(sim: CombatSim, medium := false) -> void:
	var a := sim.weapon_of(sim.fighters[0]).medium_attack if medium else sim.weapon_of(sim.fighters[0]).light_attack
	for i in a.total_frames() + 2:
		var input := SimInput.new()
		input.normal = i == 0 and not medium
		input.medium_attack = i == 0 and medium
		_step(sim, input)


func test_the_numbers() -> void:
	_check(CONFIG.rank_stun_frames == [30, 120, 150, 0], "stun frames by rank")
	_check(CONFIG.rank_stun_immunity_frames == [0, 240, 360, 0], "immunity by rank")
	_check(CONFIG.player_stun_frames == 90 and CONFIG.player_stun_immunity_frames == 360, "player stun")
	_check(CONFIG.rank_poise_max == [70, 200, 400, 300] and CONFIG.player_poise_max == 300, "bars")
	_check(not CONFIG.sim_hitstop and CONFIG.skill_queue_frames == 24, "no sim hitstop, queue 24")


func test_a_player_hit_five_times_keeps_acting() -> void:
	# Fighter 1 hits fighter 0 five times with the Combo; fighter 0 never stops.
	var sim := _duel()
	sim.fighters[1].stats = PLAYER.duplicate()
	var victim := sim.fighters[0]
	var start := victim.pos
	var hits := 0
	var stopped := false
	var acted := false
	for t in 600:
		var input := SimInput.new()
		var mine := SimInput.new()
		input.normal = t % 50 == 0
		mine.move_dir = Facing.NONE
		mine.normal = t == 120
		sim.step([mine, input])
		for e in sim.events:
			if e.type == "hit" and e.target == 0:
				hits += 1
		if victim.status == FighterState.Status.HITSTUN:
			stopped = true
		if t > 120 and victim.status == FighterState.Status.ACTION:
			acted = true
		if hits >= 5 and t > 140:
			break
	_check(hits >= 5, "five hits landed (%d)" % hits)
	_check(not stopped, "never in hitstun")
	_check(acted, "and its own swing started in the middle of it")
	_check(victim.pos == start, "never pushed")
	_check(victim.health_milli < victim.max_health() * 1000, "damage still dealt")


func test_a_hit_does_not_push_or_freeze() -> void:
	var sim := _duel()
	var v := sim.fighters[1]
	var before := v.pos
	var hit := {}
	for i in 40:
		var input := SimInput.new()
		input.normal = i == 0
		_step(sim, input)
		for e in sim.events:
			if e.type == "hit":
				hit = e
		_check(sim.fighters[0].hitstop_ticks == 0 and v.hitstop_ticks == 0, "no hitstop in the sim")
	_check(not hit.is_empty(), "the light hit")
	_check(int(hit.get("hitstop", 0)) > 0, "the event carries the hitstop frames")
	_check(v.status != FighterState.Status.HITSTUN and v.pos == before, "no flinch, no push")
	_check(v.poise_milli > 0 or v.poise_delay_ticks > 0, "the poise bar took it")


func test_a_grunt_staggers_on_a_medium() -> void:
	var sim := _duel(_unit(FighterStats.Rank.NORMAL))
	var d := sim.fighters[1]
	_check(sim.poise_max_of(d) == 70, "a Grunt's bar is 70")
	_swing(sim)
	_check(d.status != FighterState.Status.HITSTUN, "one light does not stagger a Grunt")
	var stunned := false
	var frames := 0
	for i in 60:
		var input := SimInput.new()
		input.medium_attack = i == 0
		_step(sim, input)
		if sim.is_stunned(d):
			stunned = true
			frames += 1
	_check(stunned, "a medium staggers it")
	_check(frames > 0 and frames <= CONFIG.rank_stun_frames[0], "for at most 30 frames (%d)" % frames)
	_check(d.stun_immunity_ticks == 0 and not sim.is_stunned(d), "and no immunity, Grunts stay fodder")


func test_a_champion_is_stunned_then_immune() -> void:
	var sim := _duel(_unit(FighterStats.Rank.CHAMPION))
	var d := sim.fighters[1]
	_check(sim.poise_max_of(d) == 200, "a Champion's bar is 200")
	d.poise_milli = 200 * 1000 - 1
	_swing(sim)
	_check(d.stunned or d.stun_immunity_ticks > 0, "the full bar stunned it")
	_check(d.poise_milli < 1000 * 200, "the bar emptied")
	for i in 130:
		_step(sim)
	_check(not sim.is_stunned(d), "the stun ended")
	_check(d.stun_immunity_ticks > 0 and d.stun_immunity_ticks <= 240, "now immune (%d)" % d.stun_immunity_ticks)
	d.poise_milli = 0
	_swing(sim)
	_swing(sim)
	_check(d.poise_milli == 0 and not sim.is_stunned(d), "while immune the bar does not fill")


func test_a_boss_is_never_stunned() -> void:
	var sim := _duel(_unit(FighterStats.Rank.BOSS, UnitData.Category.BOSS))
	var d := sim.fighters[1]
	d.poise_milli = sim.poise_max_of(d) * 1000 - 1
	var before := d.pos
	_swing(sim)
	_swing(sim, true)
	_check(not d.stunned and d.status != FighterState.Status.HITSTUN, "a boss is never stunned")
	_check(d.pos == before, "nor moved")


func _cleric() -> CombatSim:
	var caster: FighterStats = CLERIC.duplicate()
	var only: Array[ActionData] = [SHARD]
	caster.specials = only
	caster.health_regen = false
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(caster, Vector2i(0, 0), 0)
	var foe: FighterStats = DUMMY.duplicate()
	foe.ai_attack_interval = 0
	sim.add_fighter(foe, Vector2i(500, 0), 4)
	return sim


func test_the_skill_queue_fires_after_the_swing() -> void:
	var sim := _cleric()
	var f := sim.fighters[0]
	var light := sim.weapon_of(f).light_attack
	var started := -1
	for t in 80:
		var input := SimInput.new()
		input.normal = t == 0
		input.special_1 = t == 4
		_step(sim, input)
		if f.action == SHARD and started < 0:
			started = t
		if t == 6:
			_check(f.action == light, "the Skill pressed in the swing waits (%s)" % f.action.id)
	_check(started >= light.total_frames() - 2, "it starts when the swing ends (tick %d, swing %d)" % [started, light.total_frames()])
	_check(started >= 0 and started <= light.total_frames() + 4, "and does start")


func test_the_chain_continues_on_a_whiff() -> void:
	var sim := _cleric()
	var f := sim.fighters[0]
	var w := sim.weapon_of(f)
	var light := w.light_attack
	_step(sim, _press_normal())
	for i in light.startup + 1:
		_step(sim)
	_step(sim, _press_normal())
	_check(not f.contact and not f.hit_landed, "the first swing hit nothing")
	_check(f.action == w.medium_attack, "the second press chains to the medium (%s)" % f.action.id)


func _press_normal() -> SimInput:
	var input := SimInput.new()
	input.normal = true
	return input


func test_a_dodge_cancels_a_recovery() -> void:
	var sim := _cleric()
	var f := sim.fighters[0]
	var light := sim.weapon_of(f).light_attack
	_step(sim, _press_normal())
	for i in light.startup + light.active + 1:
		_step(sim)
	_check(f.phase() == FighterState.Phase.RECOVERY, "in recovery")
	var stamina := f.stamina_milli
	var input := SimInput.new()
	input.dodge = true
	input.move_dir = 0
	_step(sim, input)
	_check(f.action != null and f.action.kind == ActionData.Kind.DODGE, "the dodge cancelled it")
	_check(f.stamina_milli == stamina - sim.dodge_cost_milli(f), "and cost its Stamina")


func test_a_block_stun_has_immunity() -> void:
	var sim := _duel(_unit(FighterStats.Rank.CHAMPION))
	var d := sim.fighters[1]
	d.stun_immunity_ticks = 100
	d.poise_milli = sim.poise_max_of(d) * 1000
	sim._punish_blocked(d, ActionData.Poise.HEAVY)
	_check(not d.stunned, "an immune fighter is not block-stunned")
	d.stun_immunity_ticks = 0
	sim._punish_blocked(d, ActionData.Poise.HEAVY)
	_check(d.stunned and d.stun_ticks == CONFIG.rank_stun_frames[1], "a full bar from a Block stuns through the one function")
