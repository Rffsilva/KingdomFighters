extends SceneTree
## Headless tests for the six set bonuses of the Assassin's cuts (Blade, Shadow, Phantom; docs/content/gear-sets-uniques-spec.md):
## each one off at 1 piece, on at 2 (a plain number) or 4 (one small rule). Run with:
##   godot --headless --path . --script res://tests/test_cut_sets_assassin.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const SLOWED: BuffData = preload("res://data/statuses/slowed.tres")
const SPECIALS := "res://data/specials/"
var _ACT: ActionData = load("res://data/specials/shove_of_faith.tres")

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_blade_two_marked_target,
		test_blade_four_first_hit_on_a_new_target,
		test_shadow_two_slows_last_longer,
		test_shadow_four_slowed_enemies_deal_less,
		test_phantom_two_shades_deal_more,
		test_phantom_four_shades_stay_longer,
		test_state_is_copied_and_in_the_checksum,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("test_cut_sets_assassin: all %d tests passed." % tests.size())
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
	for p in POOL.entry_of(&"assassin").armor:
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


func _step(sim: CombatSim, ticks: int, press_special := false, press_normal := false) -> void:
	for i in ticks:
		var p := SimInput.new()
		p.special_1 = press_special and i == 0
		p.normal = press_normal and i == 0
		var inputs: Array[SimInput] = [p]
		for k in sim.fighters.size() - 1:
			inputs.append(SimInput.new())
		sim.step(inputs)


func test_blade_two_marked_target() -> void:
	for count in [1, 2]:
		var sim := _world(_worn(&"blade", count), null)
		var f := sim.fighters[0]
		var t := sim.fighters[1]
		_check(AssassinRules.more_percent(sim, f, 0, t, _ACT) == 0, "%d piece(s): an unmarked target takes no more" % count)
		sim.mark(t, 10, 600)
		var more := AssassinRules.more_percent(sim, f, 0, t, _ACT)
		_check(more == (8 if count == 2 else 0), "%d piece(s): a Marked target takes %d%% more (%d)" % [count, 8 if count == 2 else 0, more])


func test_blade_four_first_hit_on_a_new_target() -> void:
	for count in [3, 4]:
		var sim := _world(_worn(&"blade", count), null, [40, 80])
		var f := sim.fighters[0]
		var a := _ACT
		var fresh := AssassinRules.more_percent(sim, f, 0, sim.fighters[1], a)
		_check(fresh == (20 if count == 4 else 0), "%d pieces: a hit on a new target does %d%% more (%d)" % [count, 20 if count == 4 else 0, fresh])
		_step(sim, 45, false, true)
		if count == 4:
			_check(f.assassin_last_target == 1, "the hit target is remembered (%d)" % f.assassin_last_target)
			_check(AssassinRules.more_percent(sim, f, 0, sim.fighters[1], a) == 0, "the same target again: no bonus")
			_check(AssassinRules.more_percent(sim, f, 0, sim.fighters[2], a) == 20, "another target: the bonus again")
		else:
			_check(f.assassin_last_target == -1, "three pieces: nothing is remembered")


## A Special that Slows (the Skill's own status set to Slowed), cast at a dummy 40 px away.
func _slow_world(count: int) -> CombatSim:
	var skill := _skill("shove_of_faith")
	skill.hit_status = SLOWED
	var sim := _world(_worn(&"shadow", count), skill, [20])
	return sim


func _slowed_after(sim: CombatSim) -> int:
	var t := sim.fighters[1]
	for i in 240:
		_step(sim, 1, i == 0)
		if t.status_effect == SLOWED:
			return t.status_ticks
	return 0


func test_shadow_two_slows_last_longer() -> void:
	var ref := _slow_world(1)
	var base_ticks := _slowed_after(ref)
	_check(base_ticks > 0, "the test Skill puts Slowed on the dummy (%d)" % base_ticks)
	var line_ref: int = ref.fighters[0].stats.cut_line(GearCuts.CONTROL)
	for count in [1, 2]:
		var sim := _slow_world(count)
		var ticks := _slowed_after(sim)
		var line: int = sim.fighters[0].stats.cut_line(GearCuts.CONTROL)
		var base := SLOWED.duration * maxi(0, 100 - sim.fighters[1].stats.effective_rank() * CONFIG.status_rank_cut_percent) / 100
		var expected := GearCuts.more(base, line)
		if count == 2:
			expected = expected * 115 / 100
		_check(absi(ticks - expected) <= 2, "%d piece(s): Slowed lasts %d ticks, expected %d (line %d vs %d)" % [count, ticks, expected, line, line_ref])


func test_shadow_four_slowed_enemies_deal_less() -> void:
	for count in [3, 4]:
		var sim := _slow_world(count)
		_slowed_after(sim)
		var t := sim.fighters[1]
		var cut := 8 if count == 4 else 0
		_check(t.assassin_slow_cut == cut, "%d pieces: the Slow carries %d%% less damage (%d)" % [count, cut, t.assassin_slow_cut])
		_check(sim._softened_percent(t) == 100 - cut, "%d pieces: the slowed enemy deals %d%% of its damage (%d)" % [count, 100 - cut, sim._softened_percent(t)])
		t.status_ticks = 0
		_step(sim, 1)
		_check(sim._softened_percent(t) == 100 and t.assassin_slow_cut == 0, "%d pieces: once the Slow ends the damage is back" % count)


## Shadow Clones cast, stepped until its Shade exists; returns the Shade.
func _shade(count: int) -> ProjectileState:
	var skill := _skill("shadow_clones")
	var sim := _world(_worn(&"phantom", count), skill)
	_step(sim, 1, true)
	for i in 40:
		for p in sim.projectiles:
			if p.action.projectile != null and p.action.projectile.shade:
				return p
		_step(sim, 1)
	return null


func test_phantom_two_shades_deal_more() -> void:
	var one := _shade(1)
	var two := _shade(2)
	_check(one != null and two != null, "the Skill makes a Shade")
	if one == null or two == null:
		return
	var skill := _skill("shadow_clones")
	var world := _world(_worn(&"phantom", 2), skill)
	var base := world.hit_damage_milli(world.fighters[0], skill, false)
	_check(two.damage_milli == base * 115 / 100, "two pieces: the Shade hits for 115%% (%d from %d)" % [two.damage_milli, base])
	var world_one := _world(_worn(&"phantom", 1), skill)
	_check(one.damage_milli == world_one.hit_damage_milli(world_one.fighters[0], skill, false), "one piece: the plain damage")


func test_phantom_four_shades_stay_longer() -> void:
	var two := _shade(2)
	var four := _shade(4)
	_check(two != null and four != null, "the Skill makes a Shade")
	if two == null or four == null:
		return
	_check(four.ticks_left - two.ticks_left >= 118 and four.ticks_left - two.ticks_left <= 122, "four pieces: 2 s longer (%d vs %d)" % [four.ticks_left, two.ticks_left])
	_check(four.life_extra - two.life_extra == 120, "the extra life is recorded (%d)" % four.life_extra)


func test_state_is_copied_and_in_the_checksum() -> void:
	var sim := _world(_worn(&"blade", 4), null, [40, 80])
	var f := sim.fighters[0]
	_step(sim, 45, false, true)
	var before := sim.snapshot()
	var copy := StateUtil.read(f)
	_check(copy.has("assassin_last_target") and copy.has("assassin_slow_cut"), "StateUtil sees the new fields")
	f.assassin_last_target = 2
	_check(sim.snapshot() != before, "the target is in the checksum")
	f.assassin_last_target = 1
	f.assassin_slow_cut = 8
	_check(sim.snapshot() != before, "the Slow's damage cut is in the checksum")
