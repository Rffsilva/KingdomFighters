extends SceneTree
## Headless tests for auto combat (Survivor mode, docs/design/survivors.md):
## the Combo, Unique and Specials fire by themselves at the nearest opponent in
## range, the Unique waits out its cooldown, the stick still walks during an
## attack, the dash and the parry stay manual, attacks cost no Stamina, and it
## is all deterministic. Run with:
##   godot --headless --path . --script res://tests/test_auto_combat.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const HAMMER: FighterStats = preload("res://data/presets/barbarian_war_hammer.tres")
const WAND: FighterStats = preload("res://data/presets/wizard_wand.tres")
const DUMMY: FighterStats = preload("res://data/fighters/brigand.tres")

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _config() -> SimConfig:
	var c: SimConfig = CONFIG.duplicate()
	c.free_attack_stamina = true
	c.arena_half_width = 2000
	c.arena_half_height = 2000
	return c


## A sim with `player` at the center and a target that only stands there
## (no AI) `gap_px` to the right of it.
func _duel(player: FighterStats, gap_px: int, seed_value := 3, with_specials := true) -> CombatSim:
	var sim := CombatSim.new(_config(), seed_value)
	var p: FighterStats = player.duplicate()
	if not with_specials:
		p.specials = []
	p.team = 1
	sim.add_fighter(p, Vector2i.ZERO, 2)
	var t: FighterStats = DUMMY.duplicate()
	t.ai = null
	t.ai_attack_interval = 1000000
	t.team = 2
	t.max_health = 100000
	t.refill_on_ko = true
	var radii := p.radius() + t.radius()
	sim.add_fighter(t, Vector2i(gap_px + radii, 0), 6)
	return sim


func _step(sim: CombatSim, ticks: int, input := _in()) -> Array[Dictionary]:
	var seen: Array[Dictionary] = []
	for k in ticks:
		sim.step([input] as Array[SimInput])
		seen.append_array(sim.events)
	return seen


func _run() -> void:
	# Nothing in range: nothing goes off, and the player just stands.
	var far := _duel(HAMMER, 900)
	_step(far, 30)
	_check(far.fighters[0].status == FighterState.Status.FREE, "no target in range: no attack")

	# A target in reach: the kit goes off by itself and lands.
	var near := _duel(HAMMER, 20, 3, false)
	var events := _step(near, 240)
	var hits := events.filter(func(e): return e.type == "hit" and e.attacker == 0)
	_check(hits.size() >= 3, "auto combat hits a target in reach (%d hits)" % hits.size())
	var w := near.weapon_of(near.fighters[0])
	var uniques := events.filter(func(e): return e.type == "hit" and e.attacker == 0 and e.get("action", &"") == w.unique.id)
	_check(not uniques.is_empty(), "the Unique goes off")
	# Free attacks: the Stamina bar never drops from attacking.
	_check(near.fighters[0].stamina_milli == near.fighters[0].max_stamina() * 1000, "attacks cost no Stamina")

	# The Unique waits out its cooldown: its Stamina cost x 6 frames.
	var cd := _duel(HAMMER, 20, 3, false)
	var starts: Array[int] = []
	var unique: ActionData = cd.weapon_of(cd.fighters[0]).unique
	var last_serial := -1
	for k in 900:
		cd.step([_in()] as Array[SimInput])
		var f := cd.fighters[0]
		if f.action == unique and f.action_serial != last_serial:
			last_serial = f.action_serial
			starts.append(cd.tick)
	_check(starts.size() >= 2, "the Unique goes off more than once (%d)" % starts.size())
	if starts.size() >= 2:
		_check(starts[1] - starts[0] >= unique.stamina_cost * CONFIG.auto_unique_frames_per_stamina,
			"the Unique waits its cooldown (%d frames between)" % (starts[1] - starts[0]))

	# The stick walks during an attack, at the walking share of the speed.
	var walk := _duel(HAMMER, 20, 3, false)
	var down := _in()
	down.move_dir = 2
	var moved := false
	for k in 120:
		var before := walk.fighters[0].pos
		walk.step([down] as Array[SimInput])
		var f := walk.fighters[0]
		if f.status == FighterState.Status.ACTION and f.pos.y > before.y:
			moved = true
	_check(moved, "the stick walks while an attack plays")

	# The dash stays manual: pressing it dashes, and costs Stamina.
	var dash := _duel(HAMMER, 300)
	var press := _in()
	press.dodge = true
	dash.step([press] as Array[SimInput])
	var after := dash.fighters[0]
	_check(after.status == FighterState.Status.ACTION and after.action.kind == ActionData.Kind.DODGE, "the dash is manual")
	_check(after.stamina_milli < after.max_stamina() * 1000, "the dash still costs Stamina")

	# The parry cancels an attack that is already playing, and a Super can be
	# fired mid attack and walked through.
	var busy := _duel(HAMMER, 20, 3, false)
	_step(busy, 40)
	_check(busy.fighters[0].status == FighterState.Status.ACTION and busy.fighters[0].action.kind == ActionData.Kind.ATTACK,
		"mid attack before the parry")
	var par := _in()
	par.defense = true
	busy.step([par] as Array[SimInput])
	var pf := busy.fighters[0]
	_check(pf.action != null and pf.action.kind != ActionData.Kind.ATTACK, "the parry cancels the auto attack")
	var supered := _duel(HAMMER, 20, 3, true)
	_step(supered, 40)
	supered.fighters[0].super_milli = 10000000
	var sup := _in()
	sup.super_move = true
	sup.move_dir = 2
	var started := false
	var walked := false
	for k in 40:
		var before := supered.fighters[0].pos
		supered.step([sup] as Array[SimInput])
		var sf := supered.fighters[0]
		if sf.action != null and sf.action.super_cost > 0:
			started = true
			if sf.pos.y > before.y:
				walked = true
		sup.super_move = false
	_check(started, "a Super comes out in the middle of the auto attacks")
	_check(walked, "the stick walks during a Super")

	# With Stamina on (the Survivors run) the Unique costs Stamina and leaves a reserve.
	var paid_cfg := _duel(HAMMER, 20, 3, false)
	paid_cfg.config.free_attack_stamina = false
	_step(paid_cfg, 600)
	var pu: ActionData = paid_cfg.weapon_of(paid_cfg.fighters[0]).unique
	var floor_milli: int = paid_cfg.fighters[0].max_stamina() * 1000 * paid_cfg.config.auto_unique_reserve_percent / 100
	var low := true
	var paid_ctl := _duel(HAMMER, 20, 3, false)
	paid_ctl.config.free_attack_stamina = false
	for k in 600:
		paid_ctl.step([_in()] as Array[SimInput])
		var pf2 := paid_ctl.fighters[0]
		if pf2.action == pu and pf2.action_tick == 0 and pf2.stamina_milli + 0 < floor_milli - paid_ctl.stamina_cost_milli(pf2, pu):
			low = false
	_check(low, "the Unique keeps the Stamina reserve")

	# A ranged kit fires from far away.
	var ranged := _duel(WAND, 300)
	var shots := _step(ranged, 240).filter(func(e): return e.type == "hit" and e.attacker == 0)
	_check(not shots.is_empty(), "a Wand hits a target 300 px away")

	# Off: nothing fires (Versus, dungeons).
	var plain := CombatSim.new(CONFIG, 3)
	var p: FighterStats = HAMMER.duplicate()
	p.team = 1
	plain.add_fighter(p, Vector2i.ZERO, 2)
	var t: FighterStats = DUMMY.duplicate()
	t.ai = null
	t.ai_attack_interval = 1000000
	t.team = 2
	plain.add_fighter(t, Vector2i(60, 0), 6)
	_step(plain, 60, SimInput.new())
	_check(plain.fighters[0].status == FighterState.Status.FREE, "off: no auto attacks")

	# Deterministic: the same start gives the same fight.
	var a := _duel(WAND, 120, 9)
	var b := _duel(WAND, 120, 9)
	_step(a, 300, down)
	_step(b, 300, down)
	_check(a.fighters[0].snapshot() == b.fighters[0].snapshot() and a.fighters[1].snapshot() == b.fighters[1].snapshot(),
		"deterministic")

	if _failures.is_empty():
		print("test_auto_combat: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


## An input that plays the Survivor preset (Combo, Unique and Specials by themselves).
func _in() -> SimInput:
	var i := SimInput.new()
	i.auto_flags = AutoFlags.SURVIVOR
	return i
