extends SceneTree
## Headless tests for the gladiator set bonuses (docs/content/gear-sets-uniques-spec.md, bundle S2): each bonus off at
## one piece, on at two or four. Run with:
##   godot --headless --path . --script res://tests/test_cut_sets_gladiator.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_champion_two_pieces,
		test_champion_four_pieces,
		test_skirmisher_two_pieces,
		test_skirmisher_four_pieces,
		test_showman_two_pieces,
		test_showman_four_pieces,
		test_state_is_copied,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("test_cut_sets_gladiator: all %d tests passed." % tests.size())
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
	for p in POOL.entry_of(&"gladiator").armor:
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


const D := 10000


func _hit(sim: CombatSim, f: FighterState, t: FighterState, kind: ActionData.WeaponClass) -> int:
	return GladiatorRules.cut_damage(sim, f, 0, t, 1, _action(kind), D)


func test_champion_two_pieces() -> void:
	var two := _stats(_two(&"champion"))
	_check(two.cut_line(GearCuts.THREAT) == _own(_two(&"champion"), GearCuts.THREAT) + 1000, "two: +10%% threat (%d)" % two.cut_line(GearCuts.THREAT))
	var one := _stats(_pieces([0], &"champion"))
	_check(one.cut_line(GearCuts.THREAT) == _own(_pieces([0], &"champion"), GearCuts.THREAT), "one piece: no bonus")


func test_champion_four_pieces() -> void:
	var melee := _action(ActionData.WeaponClass.MELEE)
	for case in [[_four(&"champion"), 9000], [_three(&"champion"), D]]:
		var sim := _world(case[0], [[_dummy(2), 40, 0]])
		var champion := sim.fighters[0]
		var enemy := sim.fighters[1]
		# The enemy hits the Champion (fighter 0).
		_check(GladiatorRules.cut_damage(sim, enemy, 1, champion, 0, melee, D) == D, "an enemy that was not taunted: full damage")
		enemy.taunt_ticks = 100
		enemy.taunt_by = 0
		var taunted := GladiatorRules.cut_damage(sim, enemy, 1, champion, 0, melee, D)
		_check(taunted == case[1], "a taunted enemy deals %d (%d)" % [case[1], taunted])
		enemy.taunt_ticks = 0
		enemy.glad_soft_ticks = 100
		enemy.glad_soft_by = 0
		_check(GladiatorRules.cut_damage(sim, enemy, 1, champion, 0, melee, D) == case[1], "a challenged enemy too")


func test_skirmisher_two_pieces() -> void:
	for case in [[_two(&"skirmisher"), 10800], [_pieces([0], &"skirmisher"), D]]:
		var sim := _world(case[0], [[_dummy(2), 40, 0]])
		_check(_hit(sim, sim.fighters[0], sim.fighters[1], ActionData.WeaponClass.RANGED) == case[1], "Ranged damage %d" % case[1])
		_check(_hit(sim, sim.fighters[0], sim.fighters[1], ActionData.WeaponClass.MELEE) == D, "Melee: unchanged")


func test_skirmisher_four_pieces() -> void:
	var throw := {"projectile": true, "melee": false}
	for case in [[_four(&"skirmisher"), 1], [_three(&"skirmisher"), 0]]:
		var sim := _world(case[0], [[_dummy(2), 40, 0]])
		var f := sim.fighters[0]
		var t := sim.fighters[1]
		f.stamina_milli = 0
		GladiatorRules.cut_after_hit(sim, f, 0, t, throw)
		_check(f.stamina_milli == 0, "a thrown hit on an enemy that is not Marked: nothing")
		sim.mark(t, 10, 600)
		GladiatorRules.cut_after_hit(sim, f, 0, t, {"melee": true})
		_check(f.stamina_milli == 0, "a Melee hit: nothing")
		GladiatorRules.cut_after_hit(sim, f, 0, t, throw)
		_check(f.stamina_milli == case[1] * sim.dodge_cost_milli(f), "a thrown hit on a Marked enemy: %d dodge's Stamina back (%d)" % [case[1], f.stamina_milli])
		GladiatorRules.cut_after_hit(sim, f, 0, t, throw)
		_check(f.stamina_milli == case[1] * sim.dodge_cost_milli(f), "once every 8 s")
		if case[1] > 0:
			_step(sim, 8 * 60 + 1)
			_check(f.gladiator_dodge_rest == 0, "the rest is over")
			f.stamina_milli = 0
			sim.mark(t, 10, 600)
			GladiatorRules.cut_after_hit(sim, f, 0, t, throw)
			_check(f.stamina_milli == sim.dodge_cost_milli(f), "and it works again")


func test_showman_two_pieces() -> void:
	for case in [[_two(&"showman"), 10600], [_pieces([0], &"showman"), D]]:
		var sim := _world(case[0], [[_dummy(2), 40, 0]])
		_check(_hit(sim, sim.fighters[0], sim.fighters[1], ActionData.WeaponClass.MELEE) == case[1], "Melee damage %d" % case[1])
		_check(_hit(sim, sim.fighters[0], sim.fighters[1], ActionData.WeaponClass.RANGED) == case[1], "Ranged damage %d" % case[1])
		_check(_hit(sim, sim.fighters[0], sim.fighters[1], ActionData.WeaponClass.MAGIC) == D, "Spell: unchanged")


func test_showman_four_pieces() -> void:
	var throw := {"projectile": true, "melee": false}
	for case in [[_four(&"showman"), 12100], [_three(&"showman"), 10600]]:
		var sim := _world(case[0], [[_dummy(2), 40, 0], [_dummy(2), 80, 0]])
		var f := sim.fighters[0]
		var t := sim.fighters[1]
		GladiatorRules.cut_after_hit(sim, f, 0, t, throw)
		var other := sim.fighters[2]
		var melee := _hit(sim, f, t, ActionData.WeaponClass.MELEE)
		_check(melee == case[1], "a Melee hit on an enemy a throw hit: %d (%d)" % [case[1], melee])
		_check(GladiatorRules.cut_damage(sim, f, 0, other, 2, _action(ActionData.WeaponClass.MELEE), D) == 10600, "another enemy: no follow-up")
		if case[1] > 10600:
			_step(sim, 4 * 60 + 1)
			_check(_hit(sim, f, t, ActionData.WeaponClass.MELEE) == 10600, "after 4 s: only the plain 6%")


func test_state_is_copied() -> void:
	var sim := _world(_four(&"showman"), [[_dummy(2), 40, 0]])
	var f := sim.fighters[0]
	_check(_state_round_trip(f, func():
		f.gladiator_dodge_rest = 100
		f.gladiator_throw_ticks = 50
		f.gladiator_throw_by = 0), "the checksum sees the Gladiator state and StateUtil restores it")
