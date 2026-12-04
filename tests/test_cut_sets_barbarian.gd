extends SceneTree
## Headless tests for the barbarian set bonuses (docs/content/gear-sets-uniques-spec.md, step 4): each of the six, off at
## the lower piece count and on at 2 or 4 pieces. Run with:
##   godot --headless --path . --script res://tests/test_cut_sets_barbarian.gd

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
		test_wall_two_pieces,
		test_wall_four_pieces,
		test_reaver_two_pieces,
		test_reaver_four_pieces,
		test_quake_two_pieces,
		test_quake_four_pieces,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("test_cut_sets_barbarian: all %d tests passed." % tests.size())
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


func test_wall_two_pieces() -> void:
	_check(_bonus_line(_pieces_cut(&"barbarian", [0], &"wall"), GearCuts.THREAT) == 0, "one Wall piece: no bonus")
	_check(_bonus_line(_pieces_cut(&"barbarian", [0, 1], &"wall"), GearCuts.THREAT) == 1000, "two: +10%% threat (%d)" % _bonus_line(_pieces_cut(&"barbarian", [0, 1], &"wall"), GearCuts.THREAT))


func test_wall_four_pieces() -> void:
	for pieces in [_pieces_cut(&"barbarian", [0, 1, 2], &"wall"), _full_set(&"barbarian", 2, &"wall")]:
		var sim := _world(pieces, null, [[_dummy(2), 40, 0], [_dummy(2), 60, 0], [_dummy(2), 80, 0], [_dummy(2), 100, 0], [_dummy(2), 120, 0], [_dummy(2), 140, 0]])
		var on: bool = pieces.size() == 4 and pieces[3] != null
		var base := 100000
		_check(CutRulesBarbarian.wall_guard(sim, sim.fighters[0], base) == base, "nobody attacks: unchanged")
		for k in range(1, 7):
			sim.fighters[k].status = FighterState.Status.ACTION
			sim.fighters[k].threat_target = 0
			var want := base * (100 - mini(k * 3, 15)) / 100 if on else base
			_check(CutRulesBarbarian.wall_guard(sim, sim.fighters[0], base) == want, "%s, %d attackers: %d" % ["four" if on else "three", k, want])
		sim.fighters[1].threat_target = 3
		_check(on == (CutRulesBarbarian.wall_guard(sim, sim.fighters[0], base) == base * 85 / 100) or not on, "an enemy after someone else is not counted")


func test_reaver_two_pieces() -> void:
	var quake := _skill("earthquake")
	var spell := _raw("fireball")
	var one := _world(_pieces_cut(&"barbarian", [0], &"reaver"), null)
	var two := _world(_pieces_cut(&"barbarian", [0, 1], &"reaver"), null)
	_check(CutRulesBarbarian.more_percent(one, one.fighters[0], quake) == 0, "one Reaver piece: no bonus")
	_check(CutRulesBarbarian.more_percent(two, two.fighters[0], quake) == 8, "two: +8%% on a Melee hit")
	_check(CutRulesBarbarian.more_percent(two, two.fighters[0], spell) == 0, "not on a Spell")


func test_reaver_four_pieces() -> void:
	var bleeding: BuffData = load("res://data/statuses/bleeding.tres")
	for pieces in [_full_set(&"barbarian", 2, &"reaver"), _pieces_cut(&"barbarian", [0, 1, 2], &"reaver")]:
		var sim := _world(pieces, null, [[_dummy(2), 40, 0]])
		sim.fighters[0].health_milli = sim.fighters[0].max_health() * 500
		sim.apply_status(sim.fighters[1], bleeding)
		var before: int = sim.fighters[0].health_milli
		var hp_before: int = sim.fighters[1].health_milli
		_step(sim, 40, false, true)
		var healed: int = sim.fighters[0].health_milli - before
		var dealt: int = hp_before - sim.fighters[1].health_milli
		if pieces[3] != null:
			_check(dealt > 0 and healed > 0, "four: a hit on a Bleeding enemy heals (%d dealt, %d healed)" % [dealt, healed])
		else:
			_check(dealt > 0 and healed == 0, "three: no heal (%d)" % healed)
	var plain := _world(_full_set(&"barbarian", 2, &"reaver"), null, [[_dummy(2), 40, 0]])
	plain.fighters[0].health_milli = plain.fighters[0].max_health() * 500
	var b2: int = plain.fighters[0].health_milli
	_step(plain, 40, false, true)
	_check(plain.fighters[0].health_milli == b2, "a hit on an enemy that is not Bleeding heals nothing")


func test_quake_two_pieces() -> void:
	_check(_bonus_line(_pieces_cut(&"barbarian", [0], &"quake"), GearCuts.CONTROL) == 0, "one Quake piece: no bonus")
	_check(_bonus_line(_pieces_cut(&"barbarian", [0, 1], &"quake"), GearCuts.CONTROL) == 1500, "two: +15%% control")


func test_quake_four_pieces() -> void:
	var quake := _skill("earthquake")
	for pieces in [_full_set(&"barbarian", 2, &"quake"), _pieces_cut(&"barbarian", [0, 1, 2], &"quake")]:
		var sim := _world(pieces, quake, [[_dummy(2), 40, 0]])
		_step(sim, 40, true)
		var cracks := 0
		for p in sim.projectiles:
			if p.action.id == &"quake_crack":
				cracks += 1
				_check(p.ticks_left > 100 and p.ticks_left <= 180, "the crack lasts 3 s (%d)" % p.ticks_left)
		if pieces[3] != null:
			_check(cracks == 1, "four: one crack after the ground Skill (%d)" % cracks)
			_step(sim, 60)
			var slowed: bool = sim.fighters[1].status_effect != null and sim.fighters[1].status_effect.id == &"slowed" and sim.fighters[1].status_ticks > 0
			_check(slowed, "the cracked ground slows the enemy standing in it")
		else:
			_check(cracks == 0, "three: no crack (%d)" % cracks)
