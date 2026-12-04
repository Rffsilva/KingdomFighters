extends SceneTree
## Headless tests for gear cuts (docs/content/gear-cuts-spec.md, bundle A): the lines by tier, level and slot, mixed
## tiers in one set, the six Cleric set bonuses played in the sim, a fighter without cut armor, saves, drops. Run with:
##   godot --headless --path . --script res://tests/test_cuts.gd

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
		test_table_numbers,
		test_every_tiered_class_piece_has_its_default_cut,
		test_lines_by_tier_and_slot,
		test_lines_by_upgrade_level,
		test_mixed_tiers_count_toward_one_set,
		test_a_piece_short_of_its_requirement_gives_nothing,
		test_fighter_without_cut_armor_is_unchanged,
		test_health_mana_guard_threat_lines,
		test_haste_line_speeds_attacks,
		test_damage_and_healing_lines,
		test_shepherd_two_pieces,
		test_shepherd_four_pieces,
		test_battle_priest_two_pieces,
		test_battle_priest_four_pieces,
		test_warden_two_pieces,
		test_warden_four_pieces,
		test_summons_line_on_familiars,
		test_cleric_uniques_have_cuts,
		test_save_entry_round_trip,
		test_account_pieces_round_trip,
		test_invalid_cut_is_rejected,
		test_drop_lean,
		test_drops_are_deterministic,
		test_gambler_rolls_a_cut,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("test_cuts: all %d tests passed." % tests.size())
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


# --- Data ---

func test_table_numbers() -> void:
	var t := GearCuts.TABLE
	_check(t.cuts.size() == 30, "30 cuts (%d)" % t.cuts.size())
	_check(str(t.full_set_percent_by_tier) == "[8, 10, 12, 15]", "full set percents")
	_check(t.small_line_percent == 50 and t.recut_gold_per_tier == 200, "small line 50, recut 200 gold a tier")
	_check(str(t.slot_share) == "[20, 10, 40, 30]", "slot shares")
	_check(CHEST.cut_lean_percent == 300, "cut lean 300")
	var defaults := 0
	for c in t.cuts:
		if c.is_default:
			defaults += 1
		_check(GearCuts.LINES.has(c.main_line) and GearCuts.LINES.has(c.small_line), "%s names real lines" % c.id)
	_check(defaults == 10, "one default cut a class (%d)" % defaults)
	_check(t.of(&"shepherd").main_line == &"healing" and t.of(&"shepherd").small_line == &"mana", "shepherd lines")
	_check(t.of(&"summoner").main_line == &"summons" and t.of(&"wheel").small_line == &"damage", "other lines")
	_check(t.of_archetype(&"cleric").size() == 3 and t.default_of(&"cleric").id == &"battle_priest", "the Cleric's three")


func test_every_tiered_class_piece_has_its_default_cut() -> void:
	var checked := 0
	for entry in POOL.entries:
		var want := GearCuts.TABLE.default_of(entry.archetype)
		for p in entry.armor:
			checked += 1
			_check(p.cut == want.id, "%s carries %s (%s)" % [p.id, want.id, p.cut])
	_check(checked == 160, "160 tiered class armor pieces (%d)" % checked)


# --- Lines ---

func test_lines_by_tier_and_slot() -> void:
	var full := GearCuts.TABLE.full_set_percent_by_tier
	for tier in [1, 2, 3, 4]:
		var set := _full_set(&"cleric", tier, &"battle_priest")
		_check(_lines(set, GearCuts.DAMAGE) == full[tier - 1] * 100, "tier %d full set Damage %d" % [tier, _lines(set, GearCuts.DAMAGE)])
		_check(_lines(set, GearCuts.HEALING) == full[tier - 1] * 50, "tier %d small line is half" % tier)
		_check(_lines(set, GearCuts.GUARD) == 0 and _lines(set, GearCuts.MANA) == 0, "other lines stay empty")
	var shares := [20, 10, 40, 30]
	for s in SLOTS:
		var one := [_piece(&"cleric", 3, s, &"battle_priest")]
		_check(_lines(one, GearCuts.DAMAGE) == 1200 * shares[s] / 100, "slot %d is %d%% of the line" % [s, shares[s]])
	_check(_lines(_full_set(&"barbarian", 4, &"wall"), GearCuts.GUARD) == 1500, "Wall, tier 4: Guard 15%")
	_check(_lines(_full_set(&"wizard", 1, &"summoner"), GearCuts.SUMMONS) == 800 + 1500, "Summoner, tier 1: Summons 8% + the set bonus 15%")


func test_lines_by_upgrade_level() -> void:
	var table := GearLevels.TABLE
	for level in [0, 1, 6, 12]:
		var set := _full_set(&"cleric", 2, &"battle_priest", level)
		var want := 1000 * table.level_percent(level) / 100
		_check(absi(_lines(set, GearCuts.DAMAGE) - want) <= 4, "level +%d scales the line (%d vs %d)" % [level, _lines(set, GearCuts.DAMAGE), want])
	_check(_lines(_full_set(&"cleric", 2, &"battle_priest", 12), GearCuts.DAMAGE) > _lines(_full_set(&"cleric", 2, &"battle_priest", 0), GearCuts.DAMAGE),
		"a higher level gives more")


func test_mixed_tiers_count_toward_one_set() -> void:
	var mixed := [_piece(&"cleric", 1, 0, &"shepherd"), _piece(&"cleric", 3, 1, &"shepherd"), _piece(&"cleric", 2, 2, &"shepherd"),
		_piece(&"cleric", 4, 3, &"warden")]
	_check(GearCuts.count(mixed, &"shepherd") == 3 and GearCuts.count(mixed, &"warden") == 1, "three shepherd pieces of three tiers")
	_check(GearCuts.rule_on(mixed, &"heal_mana_discount") and not GearCuts.rule_on(mixed, &"heal_overflow_barrier"), "2 on, 4 off")
	var healing := 800 * 20 / 100 + 1200 * 10 / 100 + 1000 * 40 / 100
	_check(_lines(mixed, GearCuts.HEALING) == healing, "the lines add up per piece (%d vs %d)" % [_lines(mixed, GearCuts.HEALING), healing])
	var four := [_piece(&"cleric", 1, 0, &"shepherd"), _piece(&"cleric", 2, 1, &"shepherd"), _piece(&"cleric", 3, 2, &"shepherd"),
		_piece(&"cleric", 4, 3, &"shepherd")]
	_check(GearCuts.rule_on(four, &"heal_overflow_barrier"), "four pieces of four tiers are a full set")


func test_a_piece_short_of_its_requirement_gives_nothing() -> void:
	var set := _full_set(&"cleric", 4, &"battle_priest")
	var s := _stats(set)
	_check(s.cut_line(GearCuts.DAMAGE) == 1500, "worn with the stats, the full line")
	s.spirit = 1
	_check(s.cut_line(GearCuts.DAMAGE) == 0, "short of the requirement it gives nothing")


func test_fighter_without_cut_armor_is_unchanged() -> void:
	var bare := _stats([null, null, null, null])
	var plain: Array = []
	for s in SLOTS:
		var p: ArmorData = POOL.entry_of(&"cleric").armor.filter(func(a): return a.tier == 2 and a.slot == s)[0].duplicate()
		p.cut = &""
		plain.append(p)
	var worn := _stats(plain)
	for line in GearCuts.LINES:
		_check(bare.cut_line(line) == 0 and worn.cut_line(line) == 0, "line %s is 0 without cuts" % line)
	_check(not worn.has_cut_armor() and not worn.cut_rule_on(&"heal_mana_discount"), "no cut, no bonus")
	var rules := StatRules.new()
	var cut_worn := _stats(_full_set(&"cleric", 2, &"battle_priest"))
	var cleared: Array = []
	for p in _full_set(&"cleric", 2, &"battle_priest"):
		var q: ArmorData = p.duplicate()
		q.cut = &""
		cleared.append(q)
	var cleared_stats := _stats(cleared)
	_check(rules.max_health(cleared_stats) == rules.max_health(worn), "max Health is the same for the same armor without cuts")
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(cleared_stats, Vector2i.ZERO, 0)
	sim.add_fighter(cut_worn, Vector2i(40, 0), 4)
	var a: ActionData = sim.fighters[0].stats.weapon.light_attack if sim.fighters[0].stats.weapon else null
	if a != null:
		_check(sim.hit_damage_milli(sim.fighters[0], a, true) < sim.hit_damage_milli(sim.fighters[1], a, true),
			"the same hit is stronger with a Damage line")


func test_health_mana_guard_threat_lines() -> void:
	var rules := StatRules.new()
	var cut_set := _full_set(&"druid", 4, &"wild")
	var cleared: Array = []
	for p in cut_set:
		var q: ArmorData = p.duplicate()
		q.cut = &""
		cleared.append(q)
	# Wild: Damage, small Health.
	var health_line := _stats(cut_set).cut_line(GearCuts.HEALTH)
	_check(health_line == 750, "Wild tier 4 full set: Health 7.5%% (%d)" % health_line)
	var with_cut := rules.max_health(_stats(cut_set))
	var without := rules.max_health(_stats(cleared))
	_check(with_cut == GearCuts.more(without, health_line) and with_cut > without, "max Health %d is %d raised by the line" % [with_cut, without])
	# Shepherd: small Mana.
	var shepherd := _full_set(&"cleric", 4, &"shepherd")
	var plain: Array = []
	for p in shepherd:
		var q: ArmorData = p.duplicate()
		q.cut = &""
		plain.append(q)
	var mana_with := rules.max_mana(_stats(shepherd))
	var mana_without := rules.max_mana(_stats(plain))
	_check(mana_with == GearCuts.more(mana_without, 750) and mana_with > mana_without, "max Mana %d from %d" % [mana_with, mana_without])
	# Wall: Guard 15%, Threat 7.5%.
	var wall := _full_set(&"barbarian", 4, &"wall")
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(_stats(wall), Vector2i.ZERO, 0)
	var bare := _stats([null, null, null, null])
	bare.team = 2
	sim.add_fighter(bare, Vector2i(40, 0), 4)
	var cleared_wall: Array = []
	for p in wall:
		var q: ArmorData = p.duplicate()
		q.cut = &""
		cleared_wall.append(q)
	sim.add_fighter(_stats(cleared_wall), Vector2i(-40, 0), 0)
	var guarded := sim.after_defense_milli(1000000, sim.fighters[0])
	var unguarded := sim.after_defense_milli(1000000, sim.fighters[2])
	_check(guarded == GearCuts.less(unguarded, 1500), "Guard 15%% takes damage from %d to %d" % [unguarded, guarded])
	sim.fighters[1].threat = [0, 0, 0]
	sim.add_threat(sim.fighters[1], 0, 100000)
	sim.add_threat(sim.fighters[1], 2, 100000)
	_check(sim.fighters[1].threat[0] == GearCuts.more(sim.fighters[1].threat[2], 750 + 1000) and sim.fighters[1].threat[0] > sim.fighters[1].threat[2],
		"Threat 7.5%% + the set bonus 10%% (%d vs %d)" % [sim.fighters[1].threat[0], sim.fighters[1].threat[2]])


func test_haste_line_speeds_attacks() -> void:
	var hunter := _full_set(&"ranger", 4, &"hunter")
	var cleared: Array = []
	for p in hunter:
		var q: ArmorData = p.duplicate()
		q.cut = &""
		cleared.append(q)
	_check(_stats(hunter).cut_line(GearCuts.HASTE) == 750, "Hunter tier 4: Haste 7.5%")
	var cast := _skill("consecrate")
	var fast := _attack_length(hunter, cast)
	var slow := _attack_length(cleared, cast)
	_check(fast > 0 and fast < slow, "the same attack ends sooner with Haste (%d vs %d ticks)" % [fast, slow])


## Ticks fighter 0 stays in its Skill's action.
func _attack_length(pieces: Array, skill: ActionData) -> int:
	var sim := _world(pieces, skill, [[_dummy(2), 4000, 0]])
	var ticks := 0
	for i in 300:
		var p := SimInput.new()
		p.special_1 = i == 0
		sim.step([p, SimInput.new()] as Array[SimInput])
		if sim.fighters[0].status == FighterState.Status.ACTION:
			ticks += 1
		elif i > 2:
			break
	return ticks


func test_damage_and_healing_lines() -> void:
	var priest := _full_set(&"cleric", 3, &"battle_priest")
	var bare := [null, null, null, null]
	var shove := _skill("shove_of_faith")
	var sim := _world(priest, shove, [])
	sim.add_fighter(_stats(bare), Vector2i(100, 0), 0)
	var line := sim.fighters[0].stats.cut_line(GearCuts.DAMAGE)
	# 4 pieces of Battle priest: its 2-piece bonus (Incantations +8%) rides on a Spirit Skill.
	var with_cut := sim.hit_damage_milli(sim.fighters[0], shove, false)
	var without := sim.hit_damage_milli(sim.fighters[1], shove, false)
	_check(line == 1200 and with_cut == GearCuts.more(without, line + 800), "Damage line + Incantation bonus: %d from %d" % [with_cut, without])
	var mend := _skill("mending_light")
	var shepherd := _full_set(&"cleric", 3, &"shepherd")
	var sim2 := _world(shepherd, mend, [])
	sim2.add_fighter(_stats(bare), Vector2i(100, 0), 0)
	var heal_with := sim2.skill_heal_milli(sim2.fighters[0], mend, mend.heal)
	var heal_without := sim2.skill_heal_milli(sim2.fighters[1], mend, mend.heal)
	_check(heal_with == heal_without * (10000 + 1200) / 10000 and heal_with > heal_without, "Healing line: %d from %d" % [heal_with, heal_without])


# --- The Cleric's set bonuses ---

func test_shepherd_two_pieces() -> void:
	var mend := _skill("mending_light")
	var consecrate := _skill("consecrate")
	var none := _world(_pieces_cut(&"cleric", [0], &"shepherd"), mend)
	var two := _world(_pieces_cut(&"cleric", [0, 1], &"shepherd"), mend)
	var base := mend.mana_cost * 1000
	_check(none.mana_cost_milli(none.fighters[0], mend) == base, "one Shepherd piece: full cost")
	_check(two.mana_cost_milli(two.fighters[0], mend) == base * 90 / 100, "two: a healing Special costs 10%% less (%d)" % two.mana_cost_milli(two.fighters[0], mend))
	var control := _world(_pieces_cut(&"cleric", [0, 1], &"shepherd"), consecrate)
	_check(control.mana_cost_milli(control.fighters[0], consecrate) == consecrate.mana_cost * 1000, "a Special that does not heal costs the same")


func test_shepherd_four_pieces() -> void:
	var mend := _skill("mending_light")
	var four := _world(_full_set(&"cleric", 2, &"shepherd"), mend)
	var three := _world(_pieces_cut(&"cleric", [0, 1, 2], &"shepherd"), mend)
	for sim in [four, three]:
		sim.fighters[0].health_milli = sim.fighters[0].max_health() * 1000
		sim.fighters[0].barrier_milli = 0
		_step(sim, 90, true)
	var cap: int = four.fighters[0].max_health() * 100
	_check(four.fighters[0].barrier_milli > 0, "healing past full Health stays as Barrier (%d)" % four.fighters[0].barrier_milli)
	_check(four.fighters[0].barrier_milli <= cap, "never past 10%% of max Health (%d <= %d)" % [four.fighters[0].barrier_milli, cap])
	_check(three.fighters[0].barrier_milli == 0, "three pieces: no Barrier")


func test_battle_priest_two_pieces() -> void:
	var shove := _skill("shove_of_faith")
	var one := _world(_pieces_cut(&"cleric", [0], &"battle_priest"), shove)
	var two := _world(_pieces_cut(&"cleric", [0, 1], &"battle_priest"), shove)
	var base_one := one.hit_damage_milli(one.fighters[0], shove, false)
	var base_two := two.hit_damage_milli(two.fighters[0], shove, false)
	var bare := _world([null, null, null, null], shove)
	var plain := bare.hit_damage_milli(bare.fighters[0], shove, false)
	_check(base_one == GearCuts.more(plain, 200), "one piece: the Damage line only (%d from %d)" % [base_one, plain])
	_check(base_two == GearCuts.more(plain, 300 + 800), "two pieces: Damage line and +8%% Incantation (%d from %d)" % [base_two, plain])
	var swing := _world(_pieces_cut(&"cleric", [0, 1], &"battle_priest"), null)
	var fists := swing.fighters[0].stats.weapon
	_check(fists == null or swing.school_stat_of_action(swing.fighters[0], fists.light_attack) != &"spirit", "a Fists swing is not an Incantation")


func test_battle_priest_four_pieces() -> void:
	var priest := _full_set(&"cleric", 3, &"battle_priest")
	var three := _pieces_cut(&"cleric", [0, 1, 2], &"battle_priest", 3)
	for pieces in [priest, three]:
		var ally := _stats([null, null, null, null])
		var enemy := _dummy(2)
		var sim := _world(pieces, null, [[enemy, 40, 0], [ally, 60, 120]])
		sim.fighters[2].health_milli = sim.fighters[2].max_health() * 100
		sim.fighters[0].health_milli = sim.fighters[0].max_health() * 1000
		var enemy_before: int = sim.fighters[1].health_milli
		var ally_before: int = sim.fighters[2].health_milli
		_step(sim, 40, false, true)
		var dealt: int = enemy_before - sim.fighters[1].health_milli + 0
		var gained: int = sim.fighters[2].health_milli - ally_before
		if pieces == priest:
			_check(dealt > 0 and gained > 0, "four pieces: the hit heals the lowest-Health ally (%d dealt, %d healed)" % [dealt, gained])
			_check(gained * 100 >= dealt * 14 and gained * 100 <= dealt * 16, "about 15%% of the damage (%d of %d)" % [gained, dealt])
		else:
			_check(dealt > 0 and gained == 0, "three pieces: the ally is not healed (%d)" % gained)
	# Alone: yourself.
	var alone := _world(priest, null, [[_dummy(2), 40, 0]])
	alone.fighters[0].health_milli = alone.fighters[0].max_health() * 500
	var before: int = alone.fighters[0].health_milli
	_step(alone, 40, false, true)
	_check(alone.fighters[0].health_milli > before, "alone, the hit heals yourself")


func test_warden_two_pieces() -> void:
	var consecrate := _skill("consecrate")
	var one := _stats(_pieces_cut(&"cleric", [0], &"warden"))
	var two := _stats(_pieces_cut(&"cleric", [0, 1], &"warden"))
	_check(one.cut_line(GearCuts.CONTROL) == 200, "one Warden piece: only its own Control line (%d)" % one.cut_line(GearCuts.CONTROL))
	_check(two.cut_line(GearCuts.CONTROL) == 200 + 100 + 1500, "two: +15%% Control on top (%d)" % two.cut_line(GearCuts.CONTROL))
	# A status lasts longer for the wearer's hits.
	var sim := _world(_pieces_cut(&"cleric", [0, 1], &"warden"), consecrate, [[_dummy(2), 40, 0], [_dummy(2), 40, 200]])
	var slowed: BuffData = load("res://data/buffs/slowed.tres") if ResourceLoader.exists("res://data/buffs/slowed.tres") else CombatSim.SLOWED
	sim.apply_status(sim.fighters[1], slowed)
	sim.apply_status(sim.fighters[2], slowed, 0, sim.fighters[0].stats.cut_line(GearCuts.CONTROL))
	_check(sim.fighters[2].status_ticks > sim.fighters[1].status_ticks, "a status lasts longer (%d vs %d)" % [sim.fighters[2].status_ticks, sim.fighters[1].status_ticks])
	# A ground zone too.
	sim.fighters[0].mana_milli = sim.fighters[0].max_mana() * 1000
	_step(sim, 100, true)
	var zone: ProjectileState = null
	for p in sim.projectiles:
		if p.action.projectile.is_zone():
			zone = p
	_check(zone != null, "Consecrate plants a zone")
	if zone != null:
		var want: int = GearCuts.more(zone.action.projectile.lifetime, two.cut_line(GearCuts.CONTROL)) - zone.action.projectile.lifetime
		_check(zone.life_extra == want and want > 0, "the zone lives %d ticks longer" % zone.life_extra)


func test_warden_four_pieces() -> void:
	var consecrate := _skill("consecrate")
	var sim := _world(_full_set(&"cleric", 2, &"warden"), consecrate, [[_stats([null, null, null, null]), 1000, 0], [_dummy(2), 1000, 400]])
	sim.fighters[1].stats.team = 1
	sim.fighters[0].mana_milli = sim.fighters[0].max_mana() * 1000
	_step(sim, 100, true)
	var zone: ProjectileState = null
	for p in sim.projectiles:
		if p.action.projectile.is_zone():
			zone = p
	_check(zone != null, "Consecrate plants a zone")
	if zone == null:
		return
	var warden: FighterState = sim.fighters[0]
	var ally: FighterState = sim.fighters[1]
	var enemy: FighterState = sim.fighters[2]
	warden.pos = zone.pos
	ally.pos = zone.pos + Vector2i(20 * CombatSim.UNITS_PER_PX, 0)
	enemy.pos = zone.pos
	var inside_self := sim.after_defense_milli(1000000, warden)
	var inside_ally := sim.after_defense_milli(1000000, ally)
	var inside_enemy := sim.after_defense_milli(1000000, enemy)
	var zones: Array[ProjectileState] = sim.projectiles.duplicate()
	sim.projectiles.clear()
	var outside_self := sim.after_defense_milli(1000000, warden)
	var outside_ally := sim.after_defense_milli(1000000, ally)
	sim.projectiles.append_array(zones)
	_check(inside_self == outside_self * 85 / 100, "the Warden takes 15%% less in its own zone (%d vs %d)" % [inside_self, outside_self])
	_check(inside_ally == outside_ally * 92 / 100, "an ally takes 8%% less (%d vs %d)" % [inside_ally, outside_ally])
	_check(inside_enemy == sim.after_defense_milli(1000000, enemy), "an enemy is not protected")
	ally.pos = zone.pos + Vector2i(900 * CombatSim.UNITS_PER_PX, 0)
	_check(sim.after_defense_milli(1000000, ally) == outside_ally, "outside the zone, nothing")
	# Three pieces: no zone bonus.
	var three := _world(_pieces_cut(&"cleric", [0, 1, 2], &"warden"), consecrate)
	three.fighters[0].mana_milli = three.fighters[0].max_mana() * 1000
	_step(three, 100, true)
	var plain_zone: ProjectileState = null
	for p in three.projectiles:
		if p.action.projectile.is_zone():
			plain_zone = p
	if plain_zone != null:
		three.fighters[0].pos = plain_zone.pos
		var in3 := three.after_defense_milli(1000000, three.fighters[0])
		three.projectiles.clear()
		_check(in3 == three.after_defense_milli(1000000, three.fighters[0]), "three pieces: no zone bonus")


func test_summons_line_on_familiars() -> void:
	var familiar := _skill("familiar_tome")
	if familiar.projectile == null or not familiar.projectile.familiar:
		return
	var sim := _world(_full_set(&"wizard", 2, &"summoner"), familiar)
	var line := sim.fighters[0].stats.cut_line(GearCuts.SUMMONS)
	_check(line == 1000 + 1500, "Summoner tier 2: Summons 10%% + the set bonus 15%% (%d)" % line)
	_step(sim, 100, true)
	var damage := 0
	for p in sim.projectiles:
		if p.action.projectile.familiar:
			damage = p.damage_milli
	var base := sim.hit_damage_milli(sim.fighters[0], familiar, false)
	_check(damage == 0 or damage == GearCuts.more(base, line), "a familiar hits %d%% harder (%d vs %d)" % [10, damage, base])


func test_cleric_uniques_have_cuts() -> void:
	var want := {"warchanters_greaves": &"shepherd", "brimstone_veil": &"shepherd", "glacial_grasp": &"battle_priest", "stoneskin_slab": &"warden"}
	for id in want:
		var piece: ArmorData = load("res://data/uniques/%s.tres" % id)
		_check(piece.cut == want[id], "%s is %s (%s)" % [id, want[id], piece.cut])
	var seal = load("res://data/uniques/seal_of_winter.tres")
	_check(not "cut" in seal, "a weapon unique carries no cut")
	# A unique counts toward its cut's set.
	var set := [_piece(&"cleric", 3, 0, &"warden"), _piece(&"cleric", 3, 2, &"warden"), null, null]
	set[3] = load("res://data/uniques/stoneskin_slab.tres")
	_check(GearCuts.count(set.filter(func(p): return p != null), &"warden") == 3, "the unique counts as a Warden piece")


# --- Saves ---

func _load(path: String) -> Resource:
	return load(path)


func test_save_entry_round_trip() -> void:
	var base: ArmorData = POOL.entry_of(&"cleric").armor.filter(func(a): return a.tier == 3 and a.slot == 2)[0]
	_check(base.cut == &"battle_priest", "the data piece has the default cut")
	var code := GearAttributes.TABLE.code(GearAttributes.TABLE.kinds_of_face(AttributeData.Face.ARMOR)[0], 0)
	var own := GearInstance.make(base, 1, [code] as Array[int], 5, &"warden")
	_check(own.cut == &"warden" and own != base, "a recut piece is its own copy")
	var entry = GearInstance.to_entry(own)
	_check(entry is Dictionary and entry.get("cut") == "warden", "the entry carries the cut")
	var back: ArmorData = GearInstance.from_entry(entry, _load)
	_check(back.cut == &"warden" and back.gear_level == 5 and back.rarity == 1 and back.attributes.size() == 1, "it loads whole")
	# Through JSON, as a save file is.
	var json = JSON.parse_string(JSON.stringify(entry))
	_check((GearInstance.from_entry(json, _load) as ArmorData).cut == &"warden", "and through JSON")
	# An old entry has no cut: the data piece's default.
	var old := {"path": base.resource_path, "rarity": 1, "attributes": [code], "level": 2}
	var loaded: ArmorData = GearInstance.from_entry(old, _load)
	_check(loaded.cut == &"battle_priest", "an old entry loads with the default cut")
	# A plain string entry too.
	_check((GearInstance.from_entry(base.resource_path, _load) as ArmorData).cut == &"battle_priest", "a path loads as the data piece")
	# A piece with the default cut and nothing else stays the shared resource.
	_check(GearInstance.make(base, 0, [] as Array[int], 0, &"battle_priest") == base, "the default cut makes no copy")
	# Weapons have no cut.
	var weapon: Resource = POOL.entry_of(&"cleric").weapons[0]
	_check(not GearInstance.to_entry(GearInstance.make(weapon, 1, [0] as Array[int], 0, &"warden")).has("cut"), "a weapon saves no cut")


func test_account_pieces_round_trip() -> void:
	var base: ArmorData = POOL.entry_of(&"cleric").armor[0]
	var loot := LootItem.new(base, 1, &"cleric")
	loot.cut = &"shepherd"
	var saved := AccountStore._pieces_to_array([loot] as Array[LootItem])
	_check(saved[0].get("cut") == "shepherd", "the account file keeps the cut")
	var out: Array[LootItem] = []
	AccountStore._pieces_from_array(JSON.parse_string(JSON.stringify(saved)), out)
	_check(out.size() == 1 and out[0].cut == &"shepherd" and out[0].to_instance().cut == &"shepherd", "it loads and becomes the instance")
	var old := [{"path": base.resource_path, "rarity": 0, "archetype": "cleric", "attributes": [], "level": 0}]
	var out2: Array[LootItem] = []
	AccountStore._pieces_from_array(old, out2)
	_check(out2.size() == 1 and out2[0].effective_cut() == base.cut, "an old account piece has the data cut")
	# The server vault's piece goes through the same code.
	var bad := [{"path": base.resource_path, "rarity": 0, "archetype": "cleric", "attributes": [], "level": 0, "cut": "reaver"}]
	var out3: Array[LootItem] = []
	AccountStore._pieces_from_array(bad, out3)
	_check(out3[0].effective_cut() == base.cut, "another class's cut is turned into the default")


func test_invalid_cut_is_rejected() -> void:
	var base: ArmorData = POOL.entry_of(&"cleric").armor.filter(func(a): return a.tier == 1 and a.slot == 0)[0]
	for bad in ["nonsense", "reaver", "", "SHEPHERD", "wall"]:
		var entry := {"path": base.resource_path, "rarity": 0, "attributes": [], "level": 0, "cut": bad}
		var piece: ArmorData = GearInstance.from_entry(entry, _load)
		_check(piece.cut == base.cut, "'%s' is not a Cleric cut: the default stays (%s)" % [bad, piece.cut])
	_check(GearCuts.valid_cut(base, &"warden") == &"warden", "a Cleric cut is valid")
	_check(GearCuts.valid_cut(base, &"zeal") == base.cut, "a Crusader cut is not")


# --- Drops ---

func test_drop_lean() -> void:
	var item: ArmorData = POOL.entry_of(&"cleric").armor[0]
	var counts := {}
	var n := 3000
	var worn_shepherd := _stats(_pieces_cut(&"cleric", [0, 1, 2], &"shepherd"))
	for seed_value in n:
		var cut := ChestRoller.roll_cut(DungeonRng.new(seed_value * 31 + 7), CHEST, item, worn_shepherd)
		counts[cut] = int(counts.get(cut, 0)) + 1
	var share: int = counts.get(&"shepherd", 0) * 100 / n
	_check(share >= 56 and share <= 64, "the most worn cut drops 60%% of the time (%d%%)" % share)
	_check(int(counts.get(&"warden", 0)) * 100 / n >= 16 and int(counts.get(&"battle_priest", 0)) * 100 / n >= 16, "the others about 20% each")
	# Nothing worn: the class's default.
	counts.clear()
	for seed_value in n:
		var cut := ChestRoller.roll_cut(DungeonRng.new(seed_value * 17 + 3), CHEST, item, null)
		counts[cut] = int(counts.get(cut, 0)) + 1
	_check(int(counts.get(&"battle_priest", 0)) * 100 / n >= 56, "no cut worn: the default leans")
	# A weapon or another class's armor: its own class's cuts.
	var wizard: ArmorData = POOL.entry_of(&"wizard").armor[0]
	_check(GearCuts.TABLE.of(ChestRoller.roll_cut(DungeonRng.new(1), CHEST, wizard, worn_shepherd)).archetype == &"wizard", "a Wizard piece rolls a Wizard cut")
	_check(ChestRoller.roll_cut(DungeonRng.new(1), CHEST, POOL.entry_of(&"cleric").weapons[0], null) == &"", "a weapon has none")
	# A chest's pieces: every armor piece has a cut of its class.
	var armor_pieces := 0
	for seed_value in 40:
		var loot := ChestRoller.roll(CHEST, POOL, 3, 15, &"cleric", seed_value, 0, true, worn_shepherd)
		for piece in loot.gear:
			if piece.item is ArmorData:
				armor_pieces += 1
				var cut := GearCuts.TABLE.of(piece.effective_cut())
				_check(cut != null and cut.archetype == GearCuts.archetype_of(piece.item), "a dropped piece has a cut of its class")
			else:
				_check(piece.cut == &"", "a weapon has no cut")
	_check(armor_pieces > 20, "enough armor dropped to test (%d)" % armor_pieces)


func test_drops_are_deterministic() -> void:
	var worn := _stats(_pieces_cut(&"cleric", [0, 1], &"warden"))
	var a := ChestRoller.roll(CHEST, POOL, 3, 15, &"cleric", 77, 1, true, worn)
	var b := ChestRoller.roll(CHEST, POOL, 3, 15, &"cleric", 77, 1, true, worn)
	var c := ChestRoller.roll(CHEST, POOL, 3, 15, &"cleric", 78, 1, true, worn)
	_check(a.gear.size() == b.gear.size(), "same seed, same chest")
	var same := true
	var differs := false
	for i in a.gear.size():
		same = same and a.gear[i].cut == b.gear[i].cut and a.gear[i].item == b.gear[i].item
	for i in mini(a.gear.size(), c.gear.size()):
		differs = differs or a.gear[i].cut != c.gear[i].cut or a.gear[i].item != c.gear[i].item
	_check(same, "the cuts are the same from the same seed")
	_check(differs, "another seed gives another chest")
	# The cut roll never moves the rest of the chest: the pieces and attributes match a stats-free roll's items.
	var d := ChestRoller.roll(CHEST, POOL, 3, 15, &"cleric", 77, 1, true, null)
	_check(d.gold == a.gold and d.jewels == a.jewels, "the cut roll leaves gold and jewels alone")


func test_gambler_rolls_a_cut() -> void:
	var worn := _stats(_pieces_cut(&"cleric", [0, 1, 2], &"shepherd"))
	var shepherd := 0
	var n := 200
	for k in n:
		var piece := ChestRoller.gamble(CHEST, POOL, &"cleric", ChestRoller.Gamble.CHEST, 20, 9000 + k, worn)
		_check(piece != null and piece.item is ArmorData, "the Gambler sells a chest piece")
		var again := ChestRoller.gamble(CHEST, POOL, &"cleric", ChestRoller.Gamble.CHEST, 20, 9000 + k, worn)
		_check(piece.cut == again.cut and piece.cut != &"", "the same seed, the same cut")
		if piece.cut == &"shepherd":
			shepherd += 1
	_check(shepherd * 100 / n >= 48, "the Gambler leans to the worn cut too (%d%%)" % (shepherd * 100 / n))
	var weapon := ChestRoller.gamble(CHEST, POOL, &"cleric", ChestRoller.Gamble.MAIN_HAND, 20, 5, worn)
	_check(weapon.cut == &"", "a weapon from the Gambler has no cut")
