extends SceneTree
## Headless tests for the crusader set bonuses (docs/content/gear-sets-uniques-spec.md, bundle S2): each bonus off at
## one piece, on at two or four. Run with:
##   godot --headless --path . --script res://tests/test_cut_sets_crusader.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_templar_two_pieces,
		test_templar_four_pieces,
		test_chaplain_two_pieces,
		test_chaplain_four_pieces,
		test_zeal_two_pieces,
		test_zeal_four_pieces,
		test_state_is_copied,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("test_cut_sets_crusader: all %d tests passed." % tests.size())
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		print("%d checks failed." % _failures.size())
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


# --- Helpers ---

func _piece(slot: int, cut: StringName, tier := 2) -> ArmorData:
	for p in POOL.entry_of(&"crusader").armor:
		if p.tier == tier and p.slot == slot:
			return GearInstance.make(p, 0, [] as Array[int], 0, cut)
	return null


## Pieces of `cut` on the given slots (the others empty).
func _pieces(slots: Array, cut: StringName) -> Array:
	var out := [null, null, null, null]
	for s in slots:
		out[s] = _piece(s, cut)
	return out


func _two(cut: StringName) -> Array:
	return _pieces([0, 1], cut)


func _four(cut: StringName) -> Array:
	return _pieces([0, 1, 2, 3], cut)


func _three(cut: StringName) -> Array:
	return _pieces([0, 1, 2], cut)


## What the pieces' own lines add to `line` (no set bonus).
func _own(pieces: Array, line: StringName) -> int:
	var own := 0
	for p in pieces:
		if p != null:
			own += GearCuts.piece_line(p, line)
	return own


func _stats(pieces: Array, team := 1) -> FighterStats:
	var s: FighterStats = PLAYER.duplicate()
	s.helm = pieces[0]
	s.gloves = pieces[1]
	s.chest = pieces[2]
	s.pants = pieces[3]
	for k in [&"strength", &"intelligence", &"dexterity", &"spirit"]:
		s.set(k, 300)
	s.team = team
	s.health_regen = false
	s.infinite_specials = true
	return s


func _plain() -> FighterStats:
	return _stats([null, null, null, null])


func _dummy(team: int) -> FighterStats:
	var d: FighterStats = DUMMY.duplicate()
	d.team = team
	d.health_regen = false
	d.ai_attack_interval = 0
	return d


## Fighter 0 wears `pieces`; the rest are `others` ([stats, x px, y px]).
func _world(pieces: Array, others: Array = []) -> CombatSim:
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(_stats(pieces), Vector2i(0, 0), 0)
	for row in others:
		sim.add_fighter(row[0], Vector2i(row[1], row[2]), 4)
	return sim


func _step(sim: CombatSim, ticks: int) -> void:
	for i in ticks:
		var inputs: Array[SimInput] = []
		for k in sim.fighters.size():
			inputs.append(SimInput.new())
		sim.step(inputs)


func _action(kind: ActionData.WeaponClass) -> ActionData:
	var a := ActionData.new()
	a.required_class = kind
	return a


func _state_round_trip(f: FighterState, change: Callable) -> bool:
	var before := f.snapshot()
	var saved := StateUtil.read(f)
	change.call()
	var differs := f.snapshot() != before
	StateUtil.write(f, saved)
	return differs and f.snapshot() == before


func test_templar_two_pieces() -> void:
	var two := _stats(_two(&"templar"))
	_check(two.cut_line(GearCuts.THREAT) == _own(_two(&"templar"), GearCuts.THREAT) + 1000, "two: +10%% threat (%d)" % two.cut_line(GearCuts.THREAT))
	var one := _stats(_pieces([0], &"templar"))
	_check(one.cut_line(GearCuts.THREAT) == _own(_pieces([0], &"templar"), GearCuts.THREAT), "one piece: no bonus")


func test_templar_four_pieces() -> void:
	for case in [[_four(&"templar"), true], [_three(&"templar"), false]]:
		var sim := _world(case[0], [[_dummy(2), 40, 0]])
		sim.add_fighter(_plain(), Vector2i(100, 0), 0)
		sim.add_fighter(_plain(), Vector2i(900, 0), 0)
		CrusaderRules.on_block(sim, sim.fighters[0], 0)
		var near := sim.fighters[2]
		var far := sim.fighters[3]
		var plain := sim.after_defense_milli(100000, far)
		var warded := sim.after_defense_milli(100000, near)
		if case[1]:
			_check(near.crusader_ward_ticks == 240, "an ally near the Block is warded for 4 s (%d)" % near.crusader_ward_ticks)
			_check(warded == plain * 95 / 100, "5%% less damage taken (%d vs %d)" % [warded, plain])
			_check(far.crusader_ward_ticks == 0, "an ally far away is not")
			_check(sim.fighters[1].crusader_ward_ticks == 0 and sim.fighters[0].crusader_ward_ticks == 0, "not the enemy, not the Templar")
			_step(sim, 241)
			_check(near.crusader_ward_ticks == 0 and near.crusader_ward_percent == 0, "it wears off")
		else:
			_check(near.crusader_ward_ticks == 0 and warded == plain, "three pieces: no ward")


func test_chaplain_two_pieces() -> void:
	var mend := (load("res://data/specials/mending_light.tres") as ActionData).duplicate()
	var none := _world(_pieces([0], &"chaplain"))
	var two := _world(_two(&"chaplain"))
	var base: int = mend.mana_cost * 1000
	_check(none.mana_cost_milli(none.fighters[0], mend) == base, "one piece: full cost")
	_check(two.mana_cost_milli(two.fighters[0], mend) == base * 90 / 100, "two: a healing Special costs 10%% less (%d)" % two.mana_cost_milli(two.fighters[0], mend))


func test_chaplain_four_pieces() -> void:
	for case in [[_four(&"chaplain"), true], [_three(&"chaplain"), false]]:
		var sim := _world(case[0])
		sim.add_fighter(_plain(), Vector2i(60, 0), 0)
		var me := sim.fighters[0]
		var ally := sim.fighters[1]
		me.health_milli = me.max_health() * 500
		ally.health_milli = 1000
		var mine := me.health_milli
		var healed := sim._mend(me, ally, 40000)
		_check(healed == 40000, "the ally is healed")
		if case[1]:
			_check(me.health_milli - mine == 10000, "four pieces: you heal for a quarter of it (%d)" % (me.health_milli - mine))
		else:
			_check(me.health_milli == mine, "three pieces: nothing")
		mine = me.health_milli
		sim._mend(me, me, 40000)
		_check(me.health_milli - mine == 40000, "healing yourself is not echoed")


func test_zeal_two_pieces() -> void:
	var melee := _action(ActionData.WeaponClass.MELEE)
	var holy := _action(ActionData.WeaponClass.HOLY)
	var spell := _action(ActionData.WeaponClass.MAGIC)
	for case in [[_two(&"zeal"), 6], [_pieces([0], &"zeal"), 0]]:
		var sim := _world(case[0], [[_dummy(2), 40, 0]])
		var f := sim.fighters[0]
		_check(CrusaderRules.cut_more(sim, f, melee) == case[1], "Melee: +%d%%" % case[1])
		_check(CrusaderRules.cut_more(sim, f, holy) == case[1], "Incantation: +%d%%" % case[1])
		_check(CrusaderRules.cut_more(sim, f, spell) == 0, "Spell: nothing")


func test_zeal_four_pieces() -> void:
	var melee := _action(ActionData.WeaponClass.MELEE)
	var sim := _world(_four(&"zeal"), [[_dummy(2), 40, 0]])
	sim.add_fighter(_plain(), Vector2i(60, 0), 0)
	var f := sim.fighters[0]
	var ally := sim.fighters[2]
	ally.health_milli = 1000
	f.action_serial = 1
	_check(CrusaderRules.cut_more(sim, f, melee) == 6, "a Melee hit with nothing primed: the plain 6%")
	f.action_serial = 2
	var healed := sim._mend(f, ally, 40000)
	_check(healed == 46000, "the next heal after a Melee hit is 15%% stronger (%d)" % healed)
	healed = sim._mend(f, ally, 40000)
	_check(healed == 46000, "a second target of the same heal gets it too (%d)" % healed)
	f.action_serial = 3
	healed = sim._mend(f, ally, 40000)
	_check(healed == 40000, "the heal after that: plain (%d)" % healed)
	f.action_serial = 4
	_check(CrusaderRules.cut_more(sim, f, melee) == 6 + 15, "a Melee hit after a heal: 15% more")
	f.action_serial = 5
	_check(CrusaderRules.cut_more(sim, f, melee) == 6, "and only that one")
	var three := _world(_three(&"zeal"), [[_dummy(2), 40, 0]])
	three.add_fighter(_plain(), Vector2i(60, 0), 0)
	three.fighters[2].health_milli = 1000
	three._mend(three.fighters[0], three.fighters[2], 40000)
	_check(not three.fighters[0].crusader_zeal_melee, "three pieces: a heal primes nothing")


func test_state_is_copied() -> void:
	var sim := _world(_four(&"zeal"), [[_dummy(2), 40, 0]])
	var f := sim.fighters[0]
	_check(_state_round_trip(f, func():
		f.crusader_ward_ticks = 30
		f.crusader_ward_percent = 5
		f.crusader_zeal_melee = true
		f.crusader_zeal_serial = 4), "the checksum sees the Crusader state and StateUtil restores it")
