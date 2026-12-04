extends SceneTree
## Headless tests for the six set bonuses of the Scholar's cuts (Sage, Cantor, Illuminator; docs/content/gear-sets-uniques-spec.md):
## each one off at 1 piece, on at 2 (a plain number) or 4 (one small rule). Run with:
##   godot --headless --path . --script res://tests/test_cut_sets_scholar.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const SPECIALS := "res://data/specials/"

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_sage_two_spell_damage,
		test_sage_four_glyph_spell_damage,
		test_cantor_two_heals_cost_less,
		test_cantor_four_mend_trail,
		test_illuminator_two_summons_line,
		test_illuminator_four_familiar_heal_burns,
		test_state_is_copied_and_in_the_checksum,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("test_cut_sets_scholar: all %d tests passed." % tests.size())
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		print("%d checks failed." % _failures.size())
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


func _piece(tier: int, slot: int, cut: StringName) -> ArmorData:
	for p in POOL.entry_of(&"scholar").armor:
		if p.tier == tier and p.slot == slot:
			return GearInstance.make(p, 0, [] as Array[int], 0, cut)
	return null


## `count` pieces (slots in order) of `cut`.
func _worn(cut: StringName, count: int) -> Array:
	var out := [null, null, null, null]
	for s in count:
		out[s] = _piece(2, s, cut)
	return out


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


func _skill(id: String) -> ActionData:
	var a: ActionData = (load(SPECIALS + id + ".tres") as ActionData).duplicate()
	a.required_class = ActionData.WeaponClass.NONE
	a.requires_spirit = 0
	return a


func _dummy() -> FighterStats:
	var d: FighterStats = DUMMY.duplicate()
	d.team = 2
	d.health_regen = false
	d.ai_attack_interval = 0
	d.max_health = 20000
	return d


## Fighter 0 wearing `pieces` with `skill` on Special 1, then one dummy (team 2) at each x in `xs`.
func _world(pieces: Array, skill: ActionData, xs: Array = [40]) -> CombatSim:
	var stats := _stats(pieces)
	stats.specials = [skill, null]
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(stats, Vector2i(0, 0), 0)
	sim.fighters[0].mana_milli = sim.fighters[0].max_mana() * 1000
	for x in xs:
		sim.add_fighter(_dummy(), Vector2i(x, 0), 4)
	return sim


func _step(sim: CombatSim, ticks: int, press_special := false) -> void:
	for i in ticks:
		var p := SimInput.new()
		p.special_1 = press_special and i == 0
		var inputs: Array[SimInput] = [p]
		for k in sim.fighters.size() - 1:
			inputs.append(SimInput.new())
		sim.step(inputs)


func _spell() -> ActionData:
	var a := _skill("ink_bolt")
	a.required_class = ActionData.WeaponClass.MAGIC
	return a


func test_sage_two_spell_damage() -> void:
	var spell := _spell()
	var plain := _skill("ink_bolt")
	for count in [1, 2]:
		var sim := _world(_worn(&"sage", count), null)
		var f := sim.fighters[0]
		var t := sim.fighters[1]
		var want := 8 if count == 2 else 0
		_check(ScholarRules.more_percent(sim, f, t, spell) == want, "%d piece(s): a Spell does %d%% more" % [count, want])
		_check(ScholarRules.more_percent(sim, f, t, plain) == 0, "%d piece(s): a Skill that is no Spell does not" % count)


func test_sage_four_glyph_spell_damage() -> void:
	var zone := _skill("consecrate")
	var spell := _spell()
	for count in [2, 4]:
		var sim := _world(_worn(&"sage", count), zone, [30, 400])
		_step(sim, 150, true)
		var zones := sim.projectiles.filter(func(p): return p.action.projectile != null and p.action.projectile.is_zone())
		_check(not zones.is_empty(), "%d pieces: the zone is planted" % count)
		var f := sim.fighters[0]
		var inside := ScholarRules.more_percent(sim, f, sim.fighters[1], spell)
		var outside := ScholarRules.more_percent(sim, f, sim.fighters[2], spell)
		_check(outside == 8, "%d pieces: outside the glyph only the 8%% (%d)" % [count, outside])
		_check(inside == (18 if count == 4 else 8), "%d pieces: inside the glyph %d%% (%d)" % [count, 18 if count == 4 else 8, inside])


func test_cantor_two_heals_cost_less() -> void:
	var mend := _skill("mending_light")
	var none := _world(_worn(&"cantor", 1), mend)
	var two := _world(_worn(&"cantor", 2), mend)
	var base := mend.mana_cost * 1000
	_check(none.mana_cost_milli(none.fighters[0], mend) == base, "one piece: full cost")
	_check(two.mana_cost_milli(two.fighters[0], mend) == base * 90 / 100, "two: a healing Special costs 10%% less")
	var other := _skill("ink_bolt")
	var control := _world(_worn(&"cantor", 2), other)
	_check(control.mana_cost_milli(control.fighters[0], other) == other.mana_cost * 1000, "a Special that does not heal costs the same")


func test_cantor_four_mend_trail() -> void:
	var mend := _skill("mending_light")
	for count in [3, 4]:
		var sim := _world(_worn(&"cantor", count), mend, [])
		var f := sim.fighters[0]
		f.health_milli = f.max_health() * 400
		_step(sim, 150, true)
		f.health_milli = f.max_health() * 500
		var after_cast := f.health_milli
		if count == 4:
			_check(f.scholar_mend_ticks > 0 and f.scholar_mend_milli > 0, "four pieces: the heal left a mend (%d milli, %d ticks)" % [f.scholar_mend_milli, f.scholar_mend_ticks])
			_check(f.scholar_mend_ticks <= 180, "the mend lasts 3 s")
			_step(sim, 200)
			_check(f.scholar_mend_ticks == 0 and f.scholar_mend_milli == 0, "the mend runs out")
			_check(f.health_milli > after_cast, "and it healed (%d to %d)" % [after_cast, f.health_milli])
		else:
			_check(f.scholar_mend_ticks == 0, "three pieces: no mend")
			_step(sim, 200)
			_check(f.health_milli == after_cast, "three pieces: Health stays where the heal left it")


func test_illuminator_two_summons_line() -> void:
	var one := _worn(&"illuminator", 1).filter(func(p): return p != null)
	var two := _worn(&"illuminator", 2).filter(func(p): return p != null)
	var own := 0
	for p in two:
		own += GearCuts.piece_line(p, GearCuts.SUMMONS)
	_check(GearCuts.line_total(one, GearCuts.SUMMONS) == GearCuts.piece_line(one[0], GearCuts.SUMMONS), "one piece: only its own Summons line")
	_check(GearCuts.line_total(two, GearCuts.SUMMONS) == own + 1500, "two pieces: +15%% to the Summons line (%d from %d)" % [GearCuts.line_total(two, GearCuts.SUMMONS), own])
	var cut := GearCuts.TABLE.of(&"illuminator")
	_check(cut.two_text().contains("Summons line"), "the text says it is the Summons line")


## An owl that mends the most wounded ally every 30 ticks, near an enemy (the nurse capstone's shape).
func _nurse_world(count: int) -> CombatSim:
	var skill := _skill("hunting_owl")
	var shot: ProjectileData = skill.projectile.duplicate()
	shot.follows_ally = true
	shot.follow_range = 300
	shot.heal_pulse = 20
	shot.heal_interval = 30
	skill.projectile = shot
	skill.damage = 0
	return _world(_worn(&"illuminator", count), skill, [60])


func test_illuminator_four_familiar_heal_burns() -> void:
	for count in [3, 4]:
		var sim := _nurse_world(count)
		sim.fighters[0].health_milli = sim.fighters[0].max_health() * 500
		var before: int = sim.fighters[1].health_milli
		_step(sim, 200, true)
		var burned: int = before - sim.fighters[1].health_milli
		if count == 4:
			_check(burned > 0, "four pieces: the familiar's heal burns the enemy (%d)" % burned)
		else:
			_check(burned == 0, "three pieces: the enemy is left alone (%d)" % burned)


func test_state_is_copied_and_in_the_checksum() -> void:
	var sim := _world(_worn(&"cantor", 4), null, [])
	var f := sim.fighters[0]
	var before := sim.snapshot()
	var copy := StateUtil.read(f)
	_check(copy.has("scholar_mend_milli") and copy.has("scholar_mend_ticks"), "StateUtil sees the new fields")
	f.scholar_mend_milli = 5000
	f.scholar_mend_ticks = 60
	_check(sim.snapshot() != before, "the mend is in the checksum")
