extends SceneTree
## Headless tests for the control cooldown (mana-returns, 2026-12-03; the cooldown of trinity step 3 now stays only on
## Specials that Stun, Root, Knock back or Interrupt): such a Special costs Mana and also sets its slot's flat cooldown,
## Combo and Unique hits shave nothing and Intelligence cuts nothing, a Super that replaces a Special in its SF gives
## the Mana and the cooldown back, the counters are saved and checksummed, and every other Special has no cooldown.
## Run with:
##   godot --headless --path . --script res://tests/test_cooldowns.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const FIREBALL: ActionData = preload("res://data/specials/fireball.tres")
const GROUND_SLAM: ActionData = preload("res://data/specials/ground_slam.tres")
const FISTS: WeaponData = preload("res://data/weapons/fists/fists.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_generated_cooldowns()
	_test_start_sets_cooldown()
	_test_cooldown_counts_down()
	_test_hits_shave_nothing()
	_test_intelligence_cuts_nothing()
	_test_replaced_in_startup_gives_back()
	_test_state_and_checksum()
	if _failures.is_empty():
		print("test_cooldowns: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAIL ", f)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)


## Fists that count as a magic and a melee weapon, so the Fireball and the Ground Slam can both be used.
func _fists_both() -> WeaponData:
	var w: WeaponData = FISTS.duplicate()
	w.melee = true
	w.magic = true
	return w


## A player with the Fireball on LB and the Ground Slam (a Knockback Special) on RB, a dummy `gap` px east that never acts.
func _sim(gap := 400, intelligence := 0) -> CombatSim:
	var p: FighterStats = PLAYER.duplicate()
	p.specials = [FIREBALL, GROUND_SLAM] as Array[ActionData]
	p.weapon = _fists_both()
	p.intelligence = intelligence
	p.infinite_dodges = true
	var d: FighterStats = DUMMY.duplicate()
	d.ai_attack_interval = 0
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(p, Vector2i.ZERO, 0)
	sim.add_fighter(d, Vector2i(gap, 0), 4)
	return sim


func _step(sim: CombatSim, ticks: int, button := "") -> void:
	for _i in ticks:
		var input := SimInput.new()
		input.special_1 = button == "x"
		input.special_2 = button == "b"
		input.normal = button == "light"
		sim.step([input, SimInput.new()] as Array[SimInput])


func _test_generated_cooldowns() -> void:
	# Written by tools/gen_mana_costs.py: only control Specials keep a cooldown, flat 6 s (8 s for a Stun).
	_check(FIREBALL.cooldown_ticks == 0 and FIREBALL.mana_cost > 0, "the Fireball costs Mana and has no cooldown")
	_check(GROUND_SLAM.mana_cost > 0 and GROUND_SLAM.cooldown_ticks == 360, "the Ground Slam (Knockback) costs Mana and waits 6 s")
	var with_cd := 0
	var bad := 0
	var no_cost := 0
	for path in ["res://data/specials/", "res://data/specials/trophies/"]:
		var dir := DirAccess.open(path)
		if dir == null:
			continue
		for name in dir.get_files():
			if name.ends_with(".tres"):
				var a = load(path + name)
				if a is ActionData and a.is_special:
					if a.cooldown_ticks > 0:
						with_cd += 1
						if a.cooldown_ticks != 360 and a.cooldown_ticks != 480:
							bad += 1
					if a.mana_cost > 0 and (a.mana_cost < 20 or a.mana_cost > 40):
						no_cost += 1
	_check(with_cd > 0 and with_cd < 100, "only the control Specials keep a cooldown (%d)" % with_cd)
	_check(bad == 0, "a cooldown is 6 s or 8 s flat (%d odd)" % bad)
	_check(no_cost == 0, "Mana costs run from 20 to 40 (%d outside)" % no_cost)


func _test_start_sets_cooldown() -> void:
	var sim := _sim()
	var f := sim.fighters[0]
	_step(sim, 1, "b")
	_check(f.action == GROUND_SLAM, "RB starts the Ground Slam")
	_check(f.special_cd.size() >= 2 and f.special_cd[1] > GROUND_SLAM.cooldown_ticks - 5 and f.special_cd[1] <= GROUND_SLAM.cooldown_ticks,
		"starting it sets its slot's full cooldown (%s)" % [f.special_cd])
	_check(f.mana_milli < f.max_mana() * 1000 - GROUND_SLAM.mana_cost * 1000 + 500, "and it paid its Mana too")
	_check(sim.special_cooling(f, GROUND_SLAM) and not sim.special_cooling(f, FIREBALL), "only its own slot cools")
	# Out of the action, pressed again, with plenty of Mana: it cannot start.
	_step(sim, GROUND_SLAM.total_frames() + 5)
	_check(f.status == FighterState.Status.FREE, "the Ground Slam is done")
	f.mana_milli = f.max_mana() * 1000
	_step(sim, 1, "b")
	_check(f.action != GROUND_SLAM, "a cooling Special does not start again, whatever the Mana")
	_step(sim, 1, "x")
	_check(f.action == FIREBALL, "the other slot still starts")
	_check(f.special_cd.size() < 1 or f.special_cd[0] == 0, "and sets no cooldown")


func _test_cooldown_counts_down() -> void:
	var sim := _sim()
	var f := sim.fighters[0]
	_step(sim, 1, "b")
	var first := f.special_cd[1]
	_step(sim, 60)
	_check(first - f.special_cd[1] == 60, "a cooldown runs one tick a tick (%d -> %d)" % [first, f.special_cd[1]])
	_step(sim, GROUND_SLAM.cooldown_ticks)
	_check(f.special_cd[1] == 0 and not sim.special_cooling(f, GROUND_SLAM), "and ends at 0")
	f.mana_milli = f.max_mana() * 1000
	_step(sim, 1, "b")
	_check(f.action == GROUND_SLAM, "the Special starts again once ready")


func _test_hits_shave_nothing() -> void:
	var near := _sim(40)
	var f := near.fighters[0]
	f.special_cd = [600, 300] as Array[int]
	_step(near, 40, "light")
	var hits := 0
	for e in near.events:
		hits += 1 if e.type == "hit" else 0
	_check(f.special_cd[0] == 560 and f.special_cd[1] == 260, "a Combo hit shaves no cooldown, only time passes (%s)" % [f.special_cd])


func _test_intelligence_cuts_nothing() -> void:
	var plain := _sim()
	var smart := _sim(400, 60)
	var a := plain.cooldown_ticks_of(plain.fighters[0], GROUND_SLAM)
	var b := smart.cooldown_ticks_of(smart.fighters[0], GROUND_SLAM)
	_check(a == GROUND_SLAM.cooldown_ticks and b == a, "Intelligence leaves the flat cooldown alone (%d, %d)" % [a, b])
	_check(plain.cooldown_ticks_of(plain.fighters[0], FIREBALL) == 0, "a plain Special has no cooldown")


func _test_replaced_in_startup_gives_back() -> void:
	var p: FighterStats = PLAYER.duplicate()
	p.specials = [GROUND_SLAM, FIREBALL] as Array[ActionData]
	p.weapon = _fists_both()
	p.infinite_dodges = true
	var super_move: ActionData = null
	for s in p.supers:
		if s != null:
			super_move = s
			break
	if super_move == null:
		_check(false, "the player has a Super")
		return
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(p, Vector2i.ZERO, 0)
	var d: FighterStats = DUMMY.duplicate()
	d.ai_attack_interval = 0
	sim.add_fighter(d, Vector2i(400, 0), 4)
	var f := sim.fighters[0]
	f.super_milli = sim.super_max_milli(f)
	_step(sim, 1, "x")
	_check(f.action == GROUND_SLAM and f.special_cd[0] > 0, "the Ground Slam started and is cooling")
	var after_cast := f.mana_milli
	var input := SimInput.new()
	input.super_move = true
	sim.step([input, SimInput.new()] as Array[SimInput])
	if f.action == super_move:
		_check(f.special_cd[0] == 0, "a Super replacing it in its startup gives the cooldown back (%s)" % [f.special_cd])
		_check(f.mana_milli >= after_cast + GROUND_SLAM.mana_cost * 1000 - 100, "and the Mana")
	else:
		_check(false, "the Super did not replace the Special in its startup")


func _test_state_and_checksum() -> void:
	var sim := _sim()
	_step(sim, 1, "b")
	var f := sim.fighters[0]
	var snap := f.snapshot()
	var saved := StateUtil.read(f)
	_check(saved.has("special_cd") and saved.special_cd == f.special_cd, "the counters are in the saved state")
	_check(saved.has("mana_milli") and saved.mana_milli == f.mana_milli, "and so is the Mana")
	_step(sim, 30)
	_check(f.snapshot() != snap, "the counters change the checksum text")
	StateUtil.write(f, saved)
	_check(f.snapshot() == snap, "restoring brings the counters back")
