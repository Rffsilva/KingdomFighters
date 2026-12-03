extends SceneTree
## Headless tests for Mana (mana-returns, 2026-12-03, numbers Proposed): a Special costs Mana and is refused when the
## bar is short, Combo and Unique damage refills it (Special damage does not), time refills a share of the bar a
## second, Intelligence makes the bar bigger and does nothing else (not the refill speed, not the gain from hits),
## control Specials also keep a cooldown, others have none, the AI picks Specials by Mana, the state is saved. Run with:
##   godot --headless --path . --script res://tests/test_mana.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const FIREBALL: ActionData = preload("res://data/specials/fireball.tres")
const GROUND_SLAM: ActionData = preload("res://data/specials/ground_slam.tres")
const FISTS: WeaponData = preload("res://data/weapons/fists/fists.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_numbers()
	_test_cost_and_refusal()
	_test_refill_by_combo_and_unique_only()
	_test_time_refill()
	_test_intelligence_only_bar()
	_test_control_special_has_both()
	_test_ai_uses_mana()
	_test_state()
	if _failures.is_empty():
		print("test_mana: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAIL ", f)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)


func _fists_both() -> WeaponData:
	var w: WeaponData = FISTS.duplicate()
	w.melee = true
	w.magic = true
	return w


## A player (Fireball on LB, Ground Slam on RB) at `gap` px from a dummy that never acts.
func _sim(gap := 400, intelligence := 0, level := 1) -> CombatSim:
	var p: FighterStats = PLAYER.duplicate()
	p.specials = [FIREBALL, GROUND_SLAM] as Array[ActionData]
	p.weapon = _fists_both()
	p.intelligence = intelligence
	p.level = level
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
		input.unique = button == "unique"
		sim.step([input, SimInput.new()] as Array[SimInput])


func _test_numbers() -> void:
	var sim := _sim()
	var f := sim.fighters[0]
	var rules: StatRules = sim.rules
	_check(rules.mana_regen_seconds == 30 and rules.mana_per_level == 1 and rules.mana_per_point == 4,
		"the old numbers are back: empty to full in 30 s, 1 a level, 4 an Intelligence point")
	_check(CONFIG.mana_gain_percent == 100, "Combo and Unique damage refills its own amount (100%)")
	_check(f.max_mana() == f.stats.max_mana + rules.eff(f.stats.intelligence) * rules.mana_per_point / 1000, "max Mana is the base plus Intelligence")
	_check(f.mana_milli == f.max_mana() * 1000, "a fighter starts with a full bar")
	_check(FIREBALL.mana_cost == 25 and GROUND_SLAM.mana_cost == 35, "the old costs are back (Fireball 25, Ground Slam 35)")
	_check(FIREBALL.cooldown_ticks == 0, "no cooldown on a plain Special")


func _test_cost_and_refusal() -> void:
	var sim := _sim()
	var f := sim.fighters[0]
	var full := f.mana_milli
	_step(sim, 1, "x")
	_check(f.action == FIREBALL, "LB starts the Fireball")
	_check(f.mana_milli <= full - FIREBALL.mana_cost * 1000 + 200 and f.mana_milli >= full - FIREBALL.mana_cost * 1000,
		"it paid 25 Mana (%d to %d)" % [full, f.mana_milli])
	var short := _sim()
	var g := short.fighters[0]
	g.mana_milli = FIREBALL.mana_cost * 1000 - 2000
	_step(short, 1, "x")
	_check(g.action != FIREBALL and g.mana_milli >= FIREBALL.mana_cost * 1000 - 2000, "a Special is refused when Mana is short")
	_check(not short.can_start(g, FIREBALL) and short.special_unready(g, FIREBALL), "can_start says no")
	g.mana_milli = FIREBALL.mana_cost * 1000
	_check(short.can_start(g, FIREBALL), "and yes when the bar holds the cost")
	_step(short, 1, "x")
	_check(g.action == FIREBALL, "it starts on exactly the cost")
	# Plain Special: pressed again as soon as it ends, with Mana, it starts again at once (no cooldown).
	var again := _sim()
	var h := again.fighters[0]
	_step(again, 1, "x")
	_step(again, FIREBALL.total_frames() + 5)
	_step(again, 1, "x")
	_check(h.action == FIREBALL, "a plain Special has no cooldown: Mana alone gates it")


func _test_refill_by_combo_and_unique_only() -> void:
	# Time alone, nobody near.
	var far := _sim(400)
	var plain := far.fighters[0]
	plain.mana_milli = 0
	_step(far, 40, "light")
	var time_only := plain.mana_milli
	# Combo hits on a dummy within reach.
	var near := _sim(40)
	var f := near.fighters[0]
	f.mana_milli = 0
	_step(near, 40, "light")
	_check(f.mana_milli > time_only + 1000, "a Combo hit refills Mana (%d vs %d from time)" % [f.mana_milli, time_only])
	# A Unique hit does too.
	var uq := _sim(40)
	var u := uq.fighters[0]
	u.mana_milli = 0
	_step(uq, 60, "unique")
	var uq_far := _sim(400)
	var uf := uq_far.fighters[0]
	uf.mana_milli = 0
	_step(uq_far, 60, "unique")
	_check(u.mana_milli > uf.mana_milli + 500, "a Unique hit refills Mana (%d vs %d)" % [u.mana_milli, uf.mana_milli])
	# A Special's damage does not.
	var sp := _sim(40)
	var s := sp.fighters[0]
	s.mana_milli = GROUND_SLAM.mana_cost * 1000
	var hit_taken := false
	for _i in 120:
		_step(sp, 1, "b" if _i == 0 else "")
		for e in sp.events:
			if e.type == "hit" and e.attacker == 0:
				hit_taken = true
	_check(hit_taken, "the Ground Slam hit the dummy")
	_check(s.mana_milli <= 120 * (s.max_mana() * 1000 / sp.rules.mana_regen_seconds / 60) + 100, "Special damage refilled no Mana, only time did (%d)" % s.mana_milli)


func _test_time_refill() -> void:
	var sim := _sim()
	var f := sim.fighters[0]
	f.mana_milli = 0
	_step(sim, 60)
	var per_second := f.mana_milli
	var expect := f.max_mana() * 1000 / sim.rules.mana_regen_seconds
	_check(abs(per_second - expect) < expect / 10, "a second of time refills 1/30 of the bar (%d, expected about %d)" % [per_second, expect])
	_step(sim, 60 * 31)
	_check(f.mana_milli == f.max_mana() * 1000, "empty to full in about 30 s, and it stops at the bar")
	# A bigger bar refills more points a second: a share of the bar, not a fixed number.
	var small := _sim(400, 0)
	var big := _sim(400, 100)
	small.fighters[0].mana_milli = 0
	big.fighters[0].mana_milli = 0
	_step(small, 60)
	_step(big, 60)
	_check(big.fighters[0].mana_milli > small.fighters[0].mana_milli, "a bigger bar refills more points a second")
	var share_small := small.fighters[0].mana_milli * 1000 / small.fighters[0].max_mana()
	var share_big := big.fighters[0].mana_milli * 1000 / big.fighters[0].max_mana()
	_check(abs(share_small - share_big) < 400, "but the same share of the bar (%d, %d per mille)" % [share_small, share_big])


func _test_intelligence_only_bar() -> void:
	var plain := _sim(40, 0)
	var smart := _sim(40, 60)
	var a := plain.fighters[0]
	var b := smart.fighters[0]
	_check(b.max_mana() > a.max_mana(), "Intelligence makes the bar bigger (%d vs %d)" % [b.max_mana(), a.max_mana()])
	_check(b.max_mana() - a.max_mana() == plain.rules.eff(60) * plain.rules.mana_per_point / 1000, "by the points times mana_per_point")
	# The refill speed is a share of the bar, whatever the Intelligence.
	a.mana_milli = 0
	b.mana_milli = 0
	_step(plain, 1)
	_step(smart, 1)
	var rate_a := a.mana_milli * 1000 / a.max_mana()
	var rate_b := b.mana_milli * 1000 / b.max_mana()
	_check(abs(rate_a - rate_b) <= 3, "Intelligence adds no refill speed (%d, %d per mille a tick)" % [rate_a, rate_b])
	_check(plain.rules.mana_regen_milli_per_second(b.stats) == b.max_mana() * 1000 / plain.rules.mana_regen_seconds,
		"the regen rule has no Intelligence term")
	# Mana from a hit is the same whatever the Intelligence: take the time refill (bigger on a bigger bar) off both.
	var gained_a := _hit_gain(0)
	var gained_b := _hit_gain(60)
	_check(gained_a > 10000 and abs(gained_a - gained_b) <= 600, "Mana from hits does not grow with Intelligence (%d, %d)" % [gained_a, gained_b])
	# A plain Special costs the same for everyone.
	_check(plain.mana_cost_milli(a, FIREBALL) == smart.mana_cost_milli(b, FIREBALL), "the cost does not depend on Intelligence")


func _test_control_special_has_both() -> void:
	var sim := _sim()
	var f := sim.fighters[0]
	var full := f.mana_milli
	_step(sim, 1, "b")
	_check(f.action == GROUND_SLAM, "the Knockback Special starts")
	_check(f.mana_milli < full - 34000, "it paid Mana")
	_check(f.special_cd.size() > 1 and f.special_cd[1] > 300, "and sets its flat cooldown (%s)" % [f.special_cd])
	_step(sim, GROUND_SLAM.total_frames() + 5)
	f.mana_milli = f.max_mana() * 1000
	_step(sim, 1, "b")
	_check(f.action != GROUND_SLAM, "full Mana does not skip the cooldown")
	# Every Special in the data that Interrupts has both.
	var skull: ActionData = load("res://data/specials/skull_cracker.tres")
	_check(skull.interrupts and skull.mana_cost > 0 and skull.cooldown_ticks == 360, "an Interrupt Special costs Mana and waits 6 s")
	# A Special with no control has no cooldown and a cost.
	_check(FIREBALL.cooldown_ticks == 0 and FIREBALL.mana_cost > 0, "a plain Special has a cost and no cooldown")
	# Supers never cost Mana.
	for s in PLAYER.supers:
		if s != null:
			_check(s.mana_cost == 0, "a Super costs no Mana")


func _test_ai_uses_mana() -> void:
	var p: FighterStats = PLAYER.duplicate()
	p.specials = [FIREBALL] as Array[ActionData]
	p.weapon = _fists_both()
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(p, Vector2i.ZERO, 0)
	sim.add_fighter(DUMMY.duplicate(), Vector2i(150, 0), 4)
	var f := sim.fighters[0]
	f.mana_milli = 0
	_check(sim.special_unready(f, FIREBALL), "with no Mana the AI's check says the Special is not ready")
	_check(AutoCombat._wants(sim, f, FIREBALL, 150) == false, "auto combat does not want a Special it cannot pay")
	f.mana_milli = f.max_mana() * 1000
	_check(not sim.special_unready(f, FIREBALL), "with Mana it is ready")


func _test_state() -> void:
	var sim := _sim()
	var f := sim.fighters[0]
	_step(sim, 1, "x")
	var saved := StateUtil.read(f)
	_check(saved.has("mana_milli") and saved.has("paid_mana_milli"), "Mana is in the copied state")
	var snap := f.snapshot()
	_step(sim, 20)
	_check(f.snapshot() != snap, "Mana changes the checksum text")
	StateUtil.write(f, saved)
	_check(f.snapshot() == snap, "restoring brings it back")
	# Same inputs, same Mana.
	var a := _sim()
	var b := _sim()
	_step(a, 200, "x")
	_step(b, 200, "x")
	_check(a.fighters[0].snapshot() == b.fighters[0].snapshot(), "deterministic")


## Mana a run of Combo hits adds above what time alone refills, for a fighter with `intelligence` (the hits land harder
## with it; the refill must not).
func _hit_gain(intelligence: int) -> int:
	var near := _sim(40, intelligence)
	var far := _sim(400, intelligence)
	near.fighters[0].mana_milli = 0
	far.fighters[0].mana_milli = 0
	_step(near, 40, "light")
	_step(far, 40, "light")
	return near.fighters[0].mana_milli - far.fighters[0].mana_milli
