extends SceneTree
## Headless tests for the ranger set bonuses (docs/content/gear-sets-uniques-spec.md, step 4): each of the six, off at
## the lower piece count and on at 2 or 4 pieces. Run with:
##   godot --headless --path . --script res://tests/test_cut_sets_ranger.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const CHEST: ChestConfig = preload("res://data/loot/chest_config.tres")
const SPECIALS := "res://data/specials/"
const SLOTS := 4

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_hunter_two_pieces,
		test_hunter_four_pieces,
		test_volley_two_pieces,
		test_volley_four_pieces,
		test_trapper_two_pieces,
		test_trapper_four_pieces,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("test_cut_sets_ranger: all %d tests passed." % tests.size())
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

## The pool's armor piece of `archetype` at `tier` and `slot`, as an owned copy with `cut` and upgrade `level`.
func _piece(archetype: StringName, tier: int, slot: int, cut: StringName = &"", level := 0) -> ArmorData:
	for p in POOL.entry_of(archetype).armor:
		if p.tier == tier and p.slot == slot:
			return GearInstance.make(p, 0, [] as Array[int], level, cut)
	return null


## A full set of one tier: every slot with `cut` (the default one when empty).
func _full_set(archetype: StringName, tier: int, cut: StringName = &"", level := 0) -> Array:
	var out := []
	for s in SLOTS:
		out.append(_piece(archetype, tier, s, cut, level))
	return out


## A fighter wearing `pieces` (by slot), every stat high enough for any piece.
func _stats(pieces: Array) -> FighterStats:
	var s: FighterStats = PLAYER.duplicate()
	s.helm = pieces[0]
	s.gloves = pieces[1]
	s.chest = pieces[2]
	s.pants = pieces[3]
	for k in [&"strength", &"intelligence", &"dexterity", &"spirit"]:
		s.set(k, 300)
	s.team = 1
	s.health_regen = false
	s.infinite_specials = true
	s.infinite_dodges = true
	return s


func _pieces_cut(archetype: StringName, slots: Array, cut: StringName, tier := 2) -> Array:
	var out := [null, null, null, null]
	for s in slots:
		out[s] = _piece(archetype, tier, s, cut)
	return out


func _lines(pieces: Array, line: StringName) -> int:
	return GearCuts.line_total(pieces.filter(func(p): return p != null), line)


func _skill(id: String) -> ActionData:
	var a: ActionData = (load(SPECIALS + id + ".tres") as ActionData).duplicate()
	a.required_class = ActionData.WeaponClass.NONE
	a.requires_spirit = 0
	return a


## A sim with fighter 0 wearing `pieces` and the Skill `skill` on Special 1, plus the stats in `others` (team 2
## dummies unless a row says otherwise: [stats, x px, y px]).
func _world(pieces: Array, skill: ActionData, others: Array = []) -> CombatSim:
	var stats := _stats(pieces)
	stats.specials = [skill, null]
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(stats, Vector2i(0, 0), 0)
	sim.fighters[0].mana_milli = sim.fighters[0].max_mana() * 1000
	for row in others:
		sim.add_fighter(row[0], Vector2i(row[1], row[2]), 4)
	return sim


func _step(sim: CombatSim, ticks: int, press_special := false, press_normal := false) -> void:
	for i in ticks:
		var p := SimInput.new()
		p.special_1 = press_special and i == 0
		p.normal = press_normal and i == 0
		var inputs: Array[SimInput] = [p]
		for k in sim.fighters.size() - 1:
			inputs.append(SimInput.new())
		sim.step(inputs)


func _dummy(team: int) -> FighterStats:
	var d: FighterStats = DUMMY.duplicate()
	d.team = team
	d.health_regen = false
	d.ai_attack_interval = 0
	return d




## A Skill as the data has it (its class kept: the school of a Spell is Intelligence).
func _raw(id: String) -> ActionData:
	return load(SPECIALS + id + ".tres") as ActionData


## The line's total with the 2-piece rule or line bonus counted, minus the pieces' own lines.
func _bonus_line(pieces: Array, line: StringName) -> int:
	var own := 0
	for p in pieces:
		if p != null:
			own += GearCuts.piece_line(p, line)
	return _lines(pieces, line) - own


func test_hunter_two_pieces() -> void:
	var shot := _skill("snare_wire")
	var one := _world(_pieces_cut(&"ranger", [0], &"hunter"), null, [[_dummy(2), 40, 0]])
	var two := _world(_pieces_cut(&"ranger", [0, 1], &"hunter"), null, [[_dummy(2), 40, 0]])
	two.mark(two.fighters[1], 20, 300)
	one.mark(one.fighters[1], 20, 300)
	_check(RangerRules.cut_more_percent(one, one.fighters[0], one.fighters[1], shot) == 0, "one Hunter piece: no bonus")
	_check(RangerRules.cut_more_percent(two, two.fighters[0], two.fighters[1], shot) == 8, "two: +8%% on a Marked target")
	two.fighters[1].mark_ticks = 0
	_check(RangerRules.cut_more_percent(two, two.fighters[0], two.fighters[1], shot) == 0, "not on an unmarked one")


func test_hunter_four_pieces() -> void:
	for pieces in [_full_set(&"ranger", 2, &"hunter"), _pieces_cut(&"ranger", [0, 1, 2], &"hunter")]:
		var sim := _world(pieces, null, [[_dummy(2), 40, 0], [_dummy(2), 200, 0], [_dummy(2), 900, 0]])
		sim.fighters[0].mana_milli = 0
		sim.mark(sim.fighters[1], 20, 300)
		sim.fighters[1].health_milli = 0
		sim._check_ko(sim.fighters[1], 1)
		if pieces[3] != null:
			_check(sim.fighters[0].mana_milli == 15000, "four: 15 Mana back (%d)" % sim.fighters[0].mana_milli)
			_check(sim.fighters[2].mark_ticks > 0 and sim.fighters[2].mark_percent == 20, "the Mark passes to the nearest enemy")
			_check(sim.fighters[3].mark_ticks == 0, "not to one out of range")
		else:
			_check(sim.fighters[0].mana_milli == 0 and sim.fighters[2].mark_ticks == 0, "three: nothing")


func test_volley_two_pieces() -> void:
	var shot := _skill("snare_wire")
	var spell := _raw("fireball")
	var one := _world(_pieces_cut(&"ranger", [0], &"volley"), null)
	var two := _world(_pieces_cut(&"ranger", [0, 1], &"volley"), null, [[_dummy(2), 40, 0]])
	_check(RangerRules.cut_more_percent(one, one.fighters[0], one.fighters[0], shot) == 0, "one Volley piece: no bonus")
	_check(RangerRules.cut_more_percent(two, two.fighters[0], two.fighters[1], shot) == 8, "two: +8%% on a Ranged hit")
	_check(RangerRules.cut_more_percent(two, two.fighters[0], two.fighters[1], spell) == 0, "not on a Spell")


func test_volley_four_pieces() -> void:
	var shot := _skill("fireball")
	for pieces in [_full_set(&"ranger", 2, &"volley"), _pieces_cut(&"ranger", [0, 1, 2], &"volley")]:
		var sim := _world(pieces, shot, [[_dummy(2), 900, 0]])
		var counts: Array[int] = []
		var seen := {}
		for k in 3:
			var p := SimInput.new()
			p.special_1 = true
			var made := 0
			for i in 120:
				sim.step([p if i == 0 else SimInput.new(), SimInput.new()] as Array[SimInput])
				for q in sim.projectiles:
					if not seen.has(q.get_instance_id()):
						seen[q.get_instance_id()] = true
						made += 1
			counts.append(made)
		if pieces[3] != null:
			_check(counts == [1, 1, 2], "four: the third shot fires one more (%s)" % [counts])
			var halves := 0
			for q in sim.projectiles:
				halves += 1
			_check(sim.fighters[0].ranger_volley_count == 3, "the shots are counted")
		else:
			_check(counts == [1, 1, 1], "three: no extra shot (%s)" % [counts])


func test_trapper_two_pieces() -> void:
	_check(_bonus_line(_pieces_cut(&"ranger", [0], &"trapper"), GearCuts.CONTROL) == 0, "one Trapper piece: no bonus")
	_check(_bonus_line(_pieces_cut(&"ranger", [0, 1], &"trapper"), GearCuts.CONTROL) == 1500, "two: +15%% control (zones last longer)")


func test_trapper_four_pieces() -> void:
	var zone := _skill("consecrate")
	for pieces in [_full_set(&"ranger", 2, &"trapper"), _pieces_cut(&"ranger", [0, 1, 2], &"trapper")]:
		var sim := _world(pieces, zone, [[_dummy(2), 40, 0], [_dummy(2), 900, 0]])
		_step(sim, 150, true)
		var any := false
		for p in sim.projectiles:
			any = any or p.action.projectile.is_zone()
		_check(any, "the zone is out")
		var near := RangerRules.cut_more_percent(sim, sim.fighters[0], sim.fighters[1], zone)
		var far := RangerRules.cut_more_percent(sim, sim.fighters[0], sim.fighters[2], zone)
		_check(near == (10 if pieces[3] != null else 0), "enemy in the zone: %d" % near)
		_check(far == 0, "enemy outside it: %d" % far)
