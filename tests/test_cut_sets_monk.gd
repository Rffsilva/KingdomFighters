extends SceneTree
## Headless tests for the six set bonuses of the Monk's cuts (Reaper, Abbot, Wheel; docs/content/gear-sets-uniques-spec.md):
## each one off at 1 piece, on at 2 (a plain number) or 4 (one small rule). Run with:
##   godot --headless --path . --script res://tests/test_cut_sets_monk.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const SCYTHE: WeaponData = preload("res://data/weapons/windreaper/novice_scythe.tres")
const SPECIALS := "res://data/specials/"

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_reaper_two_marked_target,
		test_reaper_four_arc_gives_mana,
		test_abbot_two_heals_cost_less,
		test_abbot_four_heal_wards_the_ally,
		test_wheel_two_damage_and_healing,
		test_wheel_four_mark_of_life_heals_more,
		test_state_is_copied_and_in_the_checksum,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("test_cut_sets_monk: all %d tests passed." % tests.size())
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
	for p in POOL.entry_of(&"monk").armor:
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


## Fighter 0 wearing `pieces` with `skill` on Special 1, then one dummy (team 2) at each [x, y] in `at`.
func _world(pieces: Array, skill: ActionData, at: Array = [[40, 0]]) -> CombatSim:
	var stats := _stats(pieces)
	stats.specials = [skill, null]
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(stats, Vector2i(0, 0), 0)
	sim.fighters[0].mana_milli = sim.fighters[0].max_mana() * 1000
	for row in at:
		sim.add_fighter(_dummy(), Vector2i(row[0], row[1]), 4)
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


func test_reaper_two_marked_target() -> void:
	for count in [1, 2]:
		var sim := _world(_worn(&"reaper", count), null)
		var f := sim.fighters[0]
		var t := sim.fighters[1]
		_check(MonkRules.more_percent(f, t) == 0, "%d piece(s): an unmarked target takes no more" % count)
		sim.mark(t, 10, 600)
		var want := 8 if count == 2 else 0
		_check(MonkRules.more_percent(f, t) == want, "%d piece(s): a Marked target takes %d%% more (%d)" % [count, want, MonkRules.more_percent(f, t)])


func test_reaper_four_arc_gives_mana() -> void:
	var mana := {}
	var targets := {}
	for count in [3, 4]:
		var sim := _world(_worn(&"reaper", count), null, [[30, 0], [30, 20], [30, -20]])
		var f := sim.fighters[0]
		f.stats.weapon = SCYTHE
		f.stats.infinite_specials = false
		f.mana_milli = 0
		_step(sim, 60, false, true)
		mana[count] = f.mana_milli
		targets[count] = f.monk_arc_targets.size()
		var hit := 0
		for k in [1, 2, 3]:
			if sim.fighters[k].health_milli < sim.fighters[k].max_health() * 1000:
				hit += 1
		if count == 4:
			_check(hit >= 3, "the scythe arc hits three dummies (%d)" % hit)
	_check(targets[4] == 3 and targets[3] == 0, "four pieces: the arc counts three enemies, three pieces count none (%s)" % [targets])
	_check(mana[4] - mana[3] >= 9000, "four pieces: the arc gave back about 10 Mana (%d vs %d)" % [mana[4], mana[3]])
	# Fewer than three: nothing.
	var sim := _world(_worn(&"reaper", 4), null, [[30, 0]])
	sim.fighters[0].stats.weapon = SCYTHE
	sim.fighters[0].mana_milli = 0
	_step(sim, 60, false, true)
	_check(sim.fighters[0].monk_arc_targets.size() < 3, "one enemy: no arc bonus")


func test_abbot_two_heals_cost_less() -> void:
	var mend := _skill("mending_light")
	var none := _world(_worn(&"abbot", 1), mend)
	var two := _world(_worn(&"abbot", 2), mend)
	var base := mend.mana_cost * 1000
	_check(none.mana_cost_milli(none.fighters[0], mend) == base, "one piece: full cost")
	_check(two.mana_cost_milli(two.fighters[0], mend) == base * 90 / 100, "two: a healing Special costs 10%% less")


func test_abbot_four_heal_wards_the_ally() -> void:
	var mend := _skill("mending_light")
	for count in [3, 4]:
		var sim := _world(_worn(&"abbot", count), mend, [])
		var f := sim.fighters[0]
		f.health_milli = f.max_health() * 400
		_step(sim, 150, true)
		if count == 4:
			_check(f.monk_ward_percent == 5 and f.monk_ward_ticks > 0, "four pieces: the healed ally is warded (%d%%, %d ticks)" % [f.monk_ward_percent, f.monk_ward_ticks])
			var warded := sim.after_defense_milli(100000, f)
			f.monk_ward_ticks = 0
			var bare := sim.after_defense_milli(100000, f)
			_check(warded == bare * 95 / 100, "5%% less damage taken (%d from %d)" % [warded, bare])
			f.monk_ward_ticks = 240
			_step(sim, 240)
			_check(f.monk_ward_ticks == 0 and f.monk_ward_percent == 0, "the ward runs out")
		else:
			_check(f.monk_ward_ticks == 0, "three pieces: no ward")


func test_wheel_two_damage_and_healing() -> void:
	for count in [1, 2]:
		var sim := _world(_worn(&"wheel", count), null)
		var f := sim.fighters[0]
		var t := sim.fighters[1]
		var want := 6 if count == 2 else 0
		_check(MonkRules.more_percent(f, t) == want, "%d piece(s): +%d%% damage" % [count, want])
		_check(MonkRules.cut_heal(f, 1000000) == 1000000 * (100 + want) / 100, "%d piece(s): +%d%% healing" % [count, want])
	var mend := _skill("mending_light")
	var one := _world(_worn(&"wheel", 1), mend, [])
	var two := _world(_worn(&"wheel", 2), mend, [])
	for sim in [one, two]:
		sim.fighters[0].health_milli = 1000
	var h1 := one._mend(one.fighters[0], one.fighters[0], 50000)
	var h2 := two._mend(two.fighters[0], two.fighters[0], 50000)
	_check(h1 == 50000 and h2 == 53000, "the heal path itself: 50000 and 53000 (%d, %d)" % [h1, h2])


func test_wheel_four_mark_of_life_heals_more() -> void:
	for count in [3, 4]:
		var sim := _world(_worn(&"wheel", count), null)
		var f := sim.fighters[0]
		var t := sim.fighters[1]
		sim.mark(t, 10, 600, 20)
		f.health_milli = f.max_health() * 500
		var before := f.health_milli
		MonkRules.cut_after_hit(sim, f, 1, t, 100000, {"melee": true})
		var want := 100000 * 20 / 100 * 20 / 100 if count == 4 else 0
		_check(f.health_milli - before == want, "%d pieces: the Mark of Life heals %d more (%d)" % [count, want, f.health_milli - before])
	# Through a real hit: four pieces heal more than three.
	var gained := {}
	for count in [3, 4]:
		var sim := _world(_worn(&"wheel", count), null)
		var f := sim.fighters[0]
		sim.mark(sim.fighters[1], 10, 600, 20)
		f.health_milli = f.max_health() * 500
		var before := f.health_milli
		_step(sim, 40, false, true)
		gained[count] = f.health_milli - before
	_check(gained[4] > gained[3] and gained[3] > 0, "a real hit on the Mark: four pieces heal more (%s)" % [gained])


func test_state_is_copied_and_in_the_checksum() -> void:
	var sim := _world(_worn(&"abbot", 4), null)
	var f := sim.fighters[0]
	var before := sim.snapshot()
	var copy := StateUtil.read(f)
	_check(copy.has("monk_arc_serial") and copy.has("monk_arc_targets") and copy.has("monk_ward_percent") and copy.has("monk_ward_ticks"), "StateUtil sees the new fields")
	f.monk_ward_percent = 5
	f.monk_ward_ticks = 60
	var warded := sim.snapshot()
	_check(warded != before, "the ward is in the checksum")
	f.monk_arc_targets.append(2)
	f.monk_arc_serial = 3
	_check(sim.snapshot() != warded, "the arc is in the checksum")
