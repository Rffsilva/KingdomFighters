extends SceneTree
## Headless tests for the druid set bonuses (docs/content/gear-sets-uniques-spec.md, bundle S2): each bonus off at
## one piece, on at two or four. Run with:
##   godot --headless --path . --script res://tests/test_cut_sets_druid.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_beast_two_pieces,
		test_beast_four_pieces,
		test_grove_two_pieces,
		test_grove_four_pieces,
		test_wild_two_pieces,
		test_wild_four_pieces,
		test_state_is_copied,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("test_cut_sets_druid: all %d tests passed." % tests.size())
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
	for p in POOL.entry_of(&"druid").armor:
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


func test_beast_two_pieces() -> void:
	var one := _stats(_pieces([0], &"beast"))
	var two := _stats(_two(&"beast"))
	_check(one.cut_line(GearCuts.THREAT) == _own(_pieces([0], &"beast"), GearCuts.THREAT), "one piece: only its own Threat line")
	_check(two.cut_line(GearCuts.THREAT) == _own(_two(&"beast"), GearCuts.THREAT) + 1000, "two: +10%% threat (%d)" % two.cut_line(GearCuts.THREAT))


func test_beast_four_pieces() -> void:
	var shape := BuffData.new()
	shape.id = &"test_shape"
	shape.duration = 1200
	shape.form_moves = load("res://data/weapons/club/club.tres")
	for case in [[_four(&"beast"), true], [_three(&"beast"), false]]:
		var sim := _world(case[0])
		var f := sim.fighters[0]
		f.health_milli = f.max_health() * 500
		var before := f.health_milli
		_step(sim, 10)
		_check(f.health_milli == before, "not shaped: no Health back")
		sim.apply_buff(f, shape)
		before = f.health_milli
		_step(sim, 120)
		var gained := f.health_milli - before
		if case[1]:
			_check(gained == f.max_health() * 10 * 2, "four pieces, shaped: 1%% of max Health a second (%d)" % gained)
		else:
			_check(gained == 0, "three pieces: nothing (%d)" % gained)


func test_grove_two_pieces() -> void:
	var two := _stats(_two(&"grove"))
	_check(two.cut_line(GearCuts.CONTROL) == _own(_two(&"grove"), GearCuts.CONTROL) + 1500, "two: control and zones last 15%% longer (%d)" % two.cut_line(GearCuts.CONTROL))
	var one := _stats(_pieces([0], &"grove"))
	_check(one.cut_line(GearCuts.CONTROL) == _own(_pieces([0], &"grove"), GearCuts.CONTROL), "one piece: no bonus")


func test_grove_four_pieces() -> void:
	var rooted: BuffData = load("res://data/statuses/rooted.tres")
	var hit := ActionData.new()
	hit.hit_status = rooted
	var melee := _action(ActionData.WeaponClass.MELEE)
	for case in [[_four(&"grove"), 10], [_three(&"grove"), 0]]:
		var sim := _world(case[0], [[_dummy(2), 40, 0]])
		sim.add_fighter(_plain(), Vector2i(60, 0), 0)
		var enemy := sim.fighters[1]
		var other := sim.fighters[2]
		_check(DruidRules.cut_more(sim, other, enemy, melee) == 0, "an enemy never Rooted: no bonus")
		sim.apply_status(enemy, rooted)
		DruidRules.cut_after_hit(sim.fighters[0], enemy, hit, {})
		var more := DruidRules.cut_more(sim, other, enemy, melee)
		_check(more == case[1], "an enemy the Grove Rooted takes %d%% more from everyone (%d)" % [case[1], more])
	var sim2 := _world(_four(&"grove"), [[_dummy(2), 40, 0]])
	sim2.apply_status(sim2.fighters[1], rooted)
	DruidRules.cut_after_hit(sim2.fighters[0], sim2.fighters[1], hit, {})
	_check(sim2.fighters[1].druid_root_ticks > 0, "the root is marked")
	_step(sim2, sim2.fighters[1].status_ticks + 5)
	_check(sim2.fighters[1].druid_root_ticks == 0 and sim2.fighters[1].druid_root_percent == 0, "the mark ends with the root")


func test_wild_two_pieces() -> void:
	var melee := _action(ActionData.WeaponClass.MELEE)
	var spell := _action(ActionData.WeaponClass.MAGIC)
	var ranged := _action(ActionData.WeaponClass.RANGED)
	for case in [[_two(&"wild"), 6], [_pieces([0], &"wild"), 0]]:
		var sim := _world(case[0], [[_dummy(2), 40, 0]])
		var f := sim.fighters[0]
		var t := sim.fighters[1]
		_check(DruidRules.cut_more(sim, f, t, melee) == case[1], "Melee: +%d%%" % case[1])
		_check(DruidRules.cut_more(sim, f, t, spell) == case[1], "Spell: +%d%%" % case[1])
		_check(DruidRules.cut_more(sim, f, t, ranged) == 0, "Ranged: nothing")


func test_wild_four_pieces() -> void:
	var melee := _action(ActionData.WeaponClass.MELEE)
	var spell := _action(ActionData.WeaponClass.MAGIC)
	var sim := _world(_four(&"wild"), [[_dummy(2), 40, 0]])
	var f := sim.fighters[0]
	var t := sim.fighters[1]
	f.action_serial = 1
	_check(DruidRules.cut_more(sim, f, t, melee) == 6, "the first hit: the plain 6%")
	f.action_serial = 2
	_check(DruidRules.cut_more(sim, f, t, spell) == 6 + 15, "a Spell after a Melee hit: 15% more")
	_check(DruidRules.cut_more(sim, f, t, spell) == 6 + 15, "a second target of the same Skill gets the same")
	f.action_serial = 3
	_check(DruidRules.cut_more(sim, f, t, spell) == 6, "a Spell after a Spell: nothing more")
	f.action_serial = 4
	_check(DruidRules.cut_more(sim, f, t, melee) == 6 + 15, "a Melee hit after a Spell: 15% more")
	var three := _world(_three(&"wild"), [[_dummy(2), 40, 0]])
	var g := three.fighters[0]
	g.action_serial = 1
	DruidRules.cut_more(three, g, three.fighters[1], melee)
	g.action_serial = 2
	_check(DruidRules.cut_more(three, g, three.fighters[1], spell) == 6, "three pieces: only the plain 6%")
	_check(g.druid_wild_from == 0, "three pieces: nothing remembered")


func test_state_is_copied() -> void:
	var sim := _world(_four(&"wild"), [[_dummy(2), 40, 0]])
	var f := sim.fighters[0]
	_check(_state_round_trip(f, func():
		f.druid_regen_ticks = 7
		f.druid_root_ticks = 9
		f.druid_wild_from = 2
		f.druid_wild_bonus = 15), "the checksum sees the Druid state and StateUtil restores it")
