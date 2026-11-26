extends SceneTree
## Headless tests for Mana becoming Special cooldowns (trinity step 3, docs/design/roles-and-stats.md): a Special
## starts only when its slot's cooldown is 0 and sets the full cooldown, Combo and Unique hits shave every running
## cooldown, Intelligence shortens it, a Super that replaces a Special in its SF gives the cooldown back, the
## counters are saved and checksummed, there is no Mana left, and the generator's line from Mana to seconds. Run with:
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
	_test_hits_shave()
	_test_intelligence_cuts()
	_test_replaced_in_startup_gives_back()
	_test_state_and_checksum()
	_test_no_mana_left()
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


## A player with the Fireball on LB and the Ground Slam on RB, a dummy `gap` px east that never acts.
func _sim(gap := 400, intelligence := 0) -> CombatSim:
	var p: FighterStats = PLAYER.duplicate()
	p.specials = [FIREBALL, GROUND_SLAM] as Array[ActionData]
	p.weapon = _fists_both()
	p.off_hand = null
	p.intelligence = intelligence
	p.infinite_stamina = true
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
	# The line: Mana 20 -> 4 s, 40 -> 20 s, linear between, 0.5 s steps (data written by tools/gen_cooldowns.py).
	_check(FIREBALL.cooldown_ticks > 0 and FIREBALL.cooldown_ticks % 30 == 0, "the Fireball has a cooldown in half seconds")
	_check(FIREBALL.cooldown_ticks >= 4 * 60 and FIREBALL.cooldown_ticks <= 20 * 60, "the Fireball's cooldown is 4 to 20 s")
	_check(GROUND_SLAM.cooldown_ticks > FIREBALL.cooldown_ticks, "a dearer Special cools longer")
	var missing := 0
	for path in ["res://data/specials/", "res://data/specials/trophies/"]:
		var dir := DirAccess.open(path)
		if dir == null:
			continue
		for name in dir.get_files():
			if name.ends_with(".tres"):
				var a = load(path + name)
				if a is ActionData and a.is_special and a.cooldown_ticks <= 0 and not a.no_hitbox:
					missing += 1
	_check(missing < 400, "Specials carry their cooldowns (%d without)" % missing)


func _test_start_sets_cooldown() -> void:
	var sim := _sim()
	var f := sim.fighters[0]
	_step(sim, 1, "x")
	_check(f.action == FIREBALL, "LB starts the Fireball")
	_check(f.special_cd.size() >= 1 and f.special_cd[0] > FIREBALL.cooldown_ticks - 5 and f.special_cd[0] <= FIREBALL.cooldown_ticks,
		"starting it sets its slot's full cooldown (%s)" % [f.special_cd])
	_check(sim.special_cooling(f, FIREBALL) and not sim.special_cooling(f, GROUND_SLAM), "only its own slot cools")
	# Out of the action, pressed again: it cannot start.
	_step(sim, FIREBALL.total_frames() + 5)
	_check(f.status == FighterState.Status.FREE, "the Fireball is done")
	_step(sim, 1, "x")
	_check(f.action != FIREBALL, "a cooling Special does not start again")
	_step(sim, 1, "b")
	_check(f.action == GROUND_SLAM, "the other slot still starts")


func _test_cooldown_counts_down() -> void:
	var sim := _sim()
	var f := sim.fighters[0]
	_step(sim, 1, "x")
	var first := f.special_cd[0]
	_step(sim, 60)
	_check(first - f.special_cd[0] == 60, "a cooldown runs one tick a tick (%d -> %d)" % [first, f.special_cd[0]])
	_step(sim, FIREBALL.cooldown_ticks)
	_check(f.special_cd[0] == 0 and not sim.special_cooling(f, FIREBALL), "and ends at 0")
	_step(sim, 1, "x")
	_check(f.action == FIREBALL, "the Special starts again once ready")


func _test_hits_shave() -> void:
	var near := _sim(40)
	var f := near.fighters[0]
	f.special_cd = [600, 300] as Array[int]
	_step(near, 40, "light")
	var hits := 0
	for e in near.events:
		hits += 1 if e.type == "hit" else 0
	_check(f.special_cd[0] < 600 and f.special_cd[0] >= 0, "a Combo hit takes time off a running cooldown (%d)" % f.special_cd[0])
	var shaved_a := 600 - 40 - f.special_cd[0]
	var shaved_b := 300 - 40 - f.special_cd[1]
	_check(shaved_a == shaved_b and shaved_a % CONFIG.cooldown_shave_ticks_per_hit == 0 and shaved_a > 0,
		"every running cooldown loses the same, a multiple of the shave (%d, %d)" % [shaved_a, shaved_b])
	# A Special's own hit takes none.
	var far := _sim(120)
	var g := far.fighters[0]
	g.special_cd = [0, 0] as Array[int]
	_step(far, 1, "b")
	var before := g.special_cd[1]
	_step(far, 30)
	_check(before - g.special_cd[1] == 30, "Special damage shaves nothing (only the tick)")


func _test_intelligence_cuts() -> void:
	var plain := _sim()
	var smart := _sim(400, 60)
	var rules: StatRules = plain.rules
	var cut := rules.cooldown_cut_tenths(smart.fighters[0].stats)
	_check(cut > 0 and rules.cooldown_cut_tenths(plain.fighters[0].stats) == 0, "Intelligence gives a cooldown cut (%d tenths)" % cut)
	var a := plain.cooldown_ticks_of(plain.fighters[0], FIREBALL)
	var b := smart.cooldown_ticks_of(smart.fighters[0], FIREBALL)
	_check(a == FIREBALL.cooldown_ticks, "no Intelligence, the data's cooldown")
	_check(b == FIREBALL.cooldown_ticks * (1000 - cut) / 1000, "cooldown x (1000 - cut) / 1000 (%d)" % b)
	_step(smart, 1, "x")
	_check(smart.fighters[0].special_cd[0] >= b - 1 and smart.fighters[0].special_cd[0] <= b, "set shorter when it starts")


func _test_replaced_in_startup_gives_back() -> void:
	var p: FighterStats = PLAYER.duplicate()
	p.specials = [GROUND_SLAM, FIREBALL] as Array[ActionData]
	p.weapon = _fists_both()
	p.off_hand = null
	p.infinite_stamina = true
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
	var input := SimInput.new()
	input.super_move = true
	sim.step([input, SimInput.new()] as Array[SimInput])
	if f.action == super_move:
		_check(f.special_cd[0] == 0, "a Super replacing it in its startup gives the cooldown back (%s)" % [f.special_cd])
	else:
		_check(false, "the Super did not replace the Special in its startup")


func _test_state_and_checksum() -> void:
	var sim := _sim()
	_step(sim, 1, "x")
	var f := sim.fighters[0]
	var snap := f.snapshot()
	var saved := StateUtil.read(f)
	_check(saved.has("special_cd") and saved.special_cd == f.special_cd, "the counters are in the saved state")
	_step(sim, 30)
	_check(f.snapshot() != snap, "the counters change the checksum text")
	StateUtil.write(f, saved)
	_check(f.snapshot() == snap, "restoring brings the counters back")


func _test_no_mana_left() -> void:
	var f := _sim().fighters[0]
	_check(not StateUtil.names_of(f).has("mana_milli"), "no Mana in the fighter's state")
	_check(not f.has_method("max_mana"), "no max Mana")
	_check(not ActionData.new().has_method("mana_cost_milli"), "no Mana cost on an action")
	_check(not StatRules.new().has_method("max_mana"), "no Mana in the stat rules")


