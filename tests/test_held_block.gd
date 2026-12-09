extends SceneTree
## Headless tests for the held Block (decided 2026-12-09, Proposed; docs/design/combat.md, "Block"): tap Y strikes,
## hold Y blocks. The guard goes up the tick Y goes down and stays up while it is held; let go within
## `block_tap_ticks` it is a tap (the Unique starts); held longer it is a Block only; it walks at half speed, the bar
## does not refill, each blocked hit takes Stamina, a hit the bar cannot pay drops the guard; auto combat taps the
## Unique, the enemy AI holds a guard for a while. Run with:
##   godot --headless --path . --script res://tests/test_held_block.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const HAMMER: WeaponData = preload("res://data/weapons/war_hammer/war_hammer.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_numbers_are_data()
	_test_tap_strikes()
	_test_hold_blocks()
	_test_a_held_guard_walks_at_half_speed()
	_test_no_refill_while_guarding()
	_test_each_blocked_hit_pays_and_the_guard_stays()
	_test_guard_drops_when_the_bar_cannot_pay()
	_test_auto_combat_taps()
	_test_the_ai_holds_a_guard()
	if _failures.is_empty():
		print("test_held_block: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAIL ", f)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)


func _sim(gap := 40, attacker_interval := 0, auto := 0) -> CombatSim:
	var p: FighterStats = PLAYER.duplicate()
	p.weapon = HAMMER
	var d: FighterStats = DUMMY.duplicate()
	d.ai_attack_interval = attacker_interval
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(p, Vector2i.ZERO, 0)
	sim.add_fighter(d, Vector2i(p.body_radius + d.body_radius + gap, 0), 4)
	sim.fighters[0].auto_flags = auto
	return sim


## One tick: Y pressed this tick (`press`) and held (`held`), the stick toward `dir`.
func _tick(sim: CombatSim, press: bool, held: bool, dir := Facing.NONE, auto := 0) -> void:
	var a := SimInput.new()
	a.unique = press
	a.defense_held = held
	a.move_dir = dir
	a.auto_flags = auto
	var inputs: Array[SimInput] = [a, SimInput.new()]
	sim.step(inputs)


## Y goes down and is held for `ticks` ticks, then let go for `rest` more.
func _press(sim: CombatSim, ticks: int, rest := 1) -> void:
	for k in ticks:
		_tick(sim, k == 0, true)
	for k in rest:
		_tick(sim, false, false)


func _test_numbers_are_data() -> void:
	_check(CONFIG.block_tap_ticks == 10 and CONFIG.block_walk_percent == 50, "10 ticks of tap, half speed")
	_check(HAMMER.defense != null and HAMMER.unique_action() != null, "the War Hammer has a guard and a Unique")


func _test_tap_strikes() -> void:
	var sim := _sim()
	_press(sim, 4, 0)
	var f := sim.fighters[0]
	_check(f.action == HAMMER.defense, "the guard is up while Y is down")
	_tick(sim, false, false)
	_check(f.action == HAMMER.unique_action(), "let go within 10 ticks: the Unique starts (%s)" % [f.action])
	_check(f.stamina_milli < 100 * 1000, "and it paid its Stamina")
	var quick := _sim()
	_tick(quick, true, false)
	_check(quick.fighters[0].action == HAMMER.unique_action(), "a press let go the same tick is a tap at once")


func _test_hold_blocks() -> void:
	var sim := _sim()
	var f := sim.fighters[0]
	_press(sim, 40, 0)
	_check(f.action == HAMMER.defense and f.is_blocking(), "held 40 ticks: still guarding (longer than the 14 active ticks)")
	_tick(sim, false, false)
	_check(f.action == HAMMER.defense, "let go after the tap window: a Block only, in its recovery")
	for k in 12:
		_tick(sim, false, false)
	_check(f.status == FighterState.Status.FREE and f.stamina_milli >= 99 * 1000, "the recovery ends, no Unique was paid")


func _test_a_held_guard_walks_at_half_speed() -> void:
	var free := _sim(400)
	var x0 := free.fighters[0].pos.y
	for k in 30:
		_tick(free, false, false, 6)
	var walked := x0 - free.fighters[0].pos.y
	var guard := _sim(400)
	x0 = guard.fighters[0].pos.y
	for k in 30:
		_tick(guard, k == 0, true, 6)
	var slow := x0 - guard.fighters[0].pos.y
	_check(walked > 0 and slow > 0, "both walk (%d, %d)" % [walked, slow])
	_check(slow * 100 >= walked * 40 and slow * 100 <= walked * 60, "the guard walks at about half speed (%d of %d)" % [slow, walked])


func _test_no_refill_while_guarding() -> void:
	var sim := _sim(400)
	var f := sim.fighters[0]
	f.stamina_milli = 50 * 1000
	_press(sim, 60, 0)
	_check(f.stamina_milli == 50 * 1000, "no refill while the guard is up (%d)" % f.stamina_milli)
	for k in 30:
		_tick(sim, false, false)
	_check(f.stamina_milli > 50 * 1000, "it refills once the guard is down")


func _test_each_blocked_hit_pays_and_the_guard_stays() -> void:
	var sim := _sim(10, 20)
	var f := sim.fighters[0]
	var blocks := 0
	var start := f.health_milli
	for k in 400:
		_tick(sim, k == 0, true)
		for e in sim.events:
			if e.type == "parry" or e.type == "block":
				blocks += 1
		f.stamina_milli = maxi(f.stamina_milli, 30 * 1000)
	_check(blocks >= 2, "a held guard blocks hit after hit (%d)" % blocks)
	_check(f.is_blocking() and f.health_milli == start, "and is still up, unhurt")
	var one := _sim(10, 20)
	var g := one.fighters[0]
	var before := 0
	var lost := 0
	for k in 200:
		before = g.stamina_milli
		_tick(one, k == 0, true)
		var hit := false
		for e in one.events:
			if e.type == "parry" or e.type == "block":
				hit = true
		if hit:
			lost = before - g.stamina_milli
			break
	_check(lost >= 9 * 1000 and lost <= 30 * 1000, "a blocked hit takes Stamina (%d)" % lost)


func _test_guard_drops_when_the_bar_cannot_pay() -> void:
	var sim := _sim(10, 20)
	var f := sim.fighters[0]
	var start := f.health_milli
	var dropped := false
	for k in 400:
		if k > 0:
			f.stamina_milli = mini(f.stamina_milli, 4 * 1000)
		_tick(sim, k == 0, true)
		if k > 5 and f.health_milli < start and not f.is_blocking():
			dropped = true
			break
	_check(dropped, "a hit the bar cannot pay lands and the guard drops")


func _test_auto_combat_taps() -> void:
	var sim := _sim(10, 0, AutoFlags.UNIQUE)
	var f := sim.fighters[0]
	var started := false
	for k in 120:
		_tick(sim, false, false, Facing.NONE, AutoFlags.UNIQUE)
		if f.action == HAMMER.unique_action():
			started = true
			break
	_check(started, "under auto the shield's Unique is pressed as a tap")
	var never := true
	for k in 60:
		if f.action == HAMMER.defense:
			never = false
		_tick(sim, false, false, Facing.NONE, AutoFlags.UNIQUE)
	_check(never, "and auto never raises the Block")


func _test_the_ai_holds_a_guard() -> void:
	var p: FighterStats = DUMMY.duplicate()
	p.weapon = HAMMER
	var ai := AiProfile.new()
	ai.block_percent = 100
	ai.reaction_frames = 0
	p.ai = ai
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(p, Vector2i.ZERO, 0)
	var q: FighterStats = PLAYER.duplicate()
	sim.add_fighter(q, Vector2i(p.body_radius + q.body_radius + 10, 0), 4)
	var held := 0
	for k in 300:
		var a := SimInput.new()
		if k % 90 == 5:
			a.normal = true
		var inputs: Array[SimInput] = [null, a]
		sim.step(inputs)
		if sim.fighters[0].action == HAMMER.defense:
			held += 1
	_check(held >= 10, "an AI with a shield raises its guard and holds it (%d ticks)" % held)
