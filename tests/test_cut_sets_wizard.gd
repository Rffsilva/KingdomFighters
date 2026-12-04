extends SceneTree
## Headless tests for the wizard set bonuses (docs/content/gear-sets-uniques-spec.md, step 4): each of the six, off at
## the lower piece count and on at 2 or 4 pieces. Run with:
##   godot --headless --path . --script res://tests/test_cut_sets_wizard.gd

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
		test_fire_two_pieces,
		test_fire_four_pieces,
		test_frost_two_pieces,
		test_frost_four_pieces,
		test_summoner_two_pieces,
		test_summoner_four_pieces,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("test_cut_sets_wizard: all %d tests passed." % tests.size())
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


func test_fire_two_pieces() -> void:
	var spell := _raw("fireball")
	var melee := _skill("earthquake")
	var one := _world(_pieces_cut(&"wizard", [0], &"fire"), null)
	var two := _world(_pieces_cut(&"wizard", [0, 1], &"fire"), null)
	_check(CutRulesWizard.more_percent(one, one.fighters[0], spell) == 0, "one Fire piece: no bonus")
	_check(CutRulesWizard.more_percent(two, two.fighters[0], spell) == 8, "two: +8%% on a Spell")
	_check(CutRulesWizard.more_percent(two, two.fighters[0], melee) == 0, "not on a Melee hit")


func test_fire_four_pieces() -> void:
	for pieces in [_full_set(&"wizard", 2, &"fire"), _pieces_cut(&"wizard", [0, 1, 2], &"fire")]:
		var sim := _world(pieces, null, [[_dummy(2), 40, 0], [_dummy(2), 100, 0], [_dummy(2), 900, 0]])
		sim.apply_status(sim.fighters[1], CombatSim.BURNING)
		sim.fighters[1].health_milli = 0
		sim._check_ko(sim.fighters[1], 1)
		var near_burns: bool = sim.fighters[2].status_effect != null and sim.fighters[2].status_effect.id == &"burning"
		var far_burns: bool = sim.fighters[3].status_effect != null and sim.fighters[3].status_ticks > 0
		if pieces[3] != null:
			_check(near_burns and not far_burns, "four: the fire spreads to the near enemy only (%s, %s)" % [near_burns, far_burns])
		else:
			_check(not near_burns, "three: no spread")
	var cold := _world(_full_set(&"wizard", 2, &"fire"), null, [[_dummy(2), 40, 0], [_dummy(2), 100, 0]])
	cold.fighters[1].health_milli = 0
	cold._check_ko(cold.fighters[1], 1)
	_check(cold.fighters[2].status_ticks == 0, "an enemy that was not Burning spreads nothing")


func test_frost_two_pieces() -> void:
	_check(_bonus_line(_pieces_cut(&"wizard", [0], &"frost_force"), GearCuts.CONTROL) == 0, "one Frost force piece: no bonus")
	_check(_bonus_line(_pieces_cut(&"wizard", [0, 1], &"frost_force"), GearCuts.CONTROL) == 1500, "two: +15%% control (Slows and Roots last longer)")


func test_frost_four_pieces() -> void:
	var slowed: BuffData = load("res://data/statuses/slowed.tres")
	var rooted: BuffData = load("res://data/statuses/rooted.tres")
	var hit := _raw("fireball")
	for pieces in [_full_set(&"wizard", 2, &"frost_force"), _pieces_cut(&"wizard", [0, 1, 2], &"frost_force")]:
		var sim := _world(pieces, null, [[_dummy(2), 40, 0]])
		var f := sim.fighters[0]
		var t := sim.fighters[1]
		sim.apply_status(t, slowed)
		var before := f.barrier_milli
		CutRulesWizard.after_hit(sim, f, t, hit)
		var first := f.barrier_milli - before
		if pieces[3] != null:
			_check(first == f.max_health() * 50, "four: a Barrier of 5%% of Health (%d, wanted %d)" % [first, f.max_health() * 50])
			before = f.barrier_milli
			CutRulesWizard.after_hit(sim, f, t, hit)
			_check(f.barrier_milli == before, "a second hit within 4 s gives nothing more")
			sim.tick += 240
			CutRulesWizard.after_hit(sim, f, t, hit)
			_check(f.barrier_milli > before, "after the rest it works again")
			sim.tick += 240
			sim.apply_status(t, rooted)
			before = f.barrier_milli
			CutRulesWizard.after_hit(sim, f, t, hit)
			_check(f.barrier_milli > before, "a Rooted enemy counts too")
		else:
			_check(first == 0, "three: no Barrier (%d)" % first)
	var free := _world(_full_set(&"wizard", 2, &"frost_force"), null, [[_dummy(2), 40, 0]])
	var b0: int = free.fighters[0].barrier_milli
	CutRulesWizard.after_hit(free, free.fighters[0], free.fighters[1], hit)
	_check(free.fighters[0].barrier_milli == b0, "a hit on an enemy that is not Slowed or Rooted gives no Barrier")


func test_summoner_two_pieces() -> void:
	_check(_bonus_line(_pieces_cut(&"wizard", [0], &"summoner"), GearCuts.SUMMONS) == 0, "one Summoner piece: no bonus")
	_check(_bonus_line(_pieces_cut(&"wizard", [0, 1], &"summoner"), GearCuts.SUMMONS) == 1500, "two: summons +15%% (no Health hook: the Summons line)")


func test_summoner_four_pieces() -> void:
	var tome := _skill("familiar_tome")
	for pieces in [_full_set(&"wizard", 2, &"summoner"), _pieces_cut(&"wizard", [0, 1, 2], &"summoner")]:
		var sim := _world(pieces, tome)
		var on: bool = pieces[3] != null
		_check(CutRulesWizard.extra_familiars(sim.fighters[0]) == (1 if on else 0), "extra familiars: %d" % CutRulesWizard.extra_familiars(sim.fighters[0]))
		for k in 5:
			var p := ProjectileState.new()
			p.owner = 0
			p.action = tome
			p.ticks_left = 100
			sim.projectiles.append(p)
		sim._dismiss_old_familiars(0, 0)
		var alive := 0
		for p in sim.projectiles:
			if p.ticks_left > 1:
				alive += 1
		_check(alive == CONFIG.familiars_per_player + (1 if on else 0), "familiars kept: %d" % alive)
