extends SceneTree
## Headless tests for Stamina (decided 2026-12-09, numbers Proposed; docs/design/combat.md): the Unique and the dodge cost
## it, an action starts only with its whole cost in the bar, time refills it (not during an action that cost it), Block
## needs a minimum and each blocked hit takes some (a hit the bar cannot pay lands), bosses never tire, Agility
## (key `dexterity`) grows the bar, and the Precision amplifier is gone. Run with:
##   godot --headless --path . --script res://tests/test_stamina.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const BLOCK: ActionData = preload("res://data/weapons/shield_guard/guard.tres")
const SPEAR: WeaponData = preload("res://data/weapons/elderthorn_spear/sharpened_branch.tres")
const HAMMER: WeaponData = preload("res://data/weapons/war_hammer/war_hammer.tres")
const FISTS: WeaponData = preload("res://data/weapons/fists/fists.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_costs_are_data()
	_test_unique_costs_and_is_refused_when_empty()
	_test_dodge_costs_and_is_refused_when_empty()
	_test_refill_time_and_rest()
	_test_block_needs_a_minimum_and_pays_per_hit()
	_test_block_fails_at_zero()
	_test_tireless()
	_test_agility_grows_the_bar()
	_test_no_amplifier()
	if _failures.is_empty():
		print("test_stamina: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAIL ", f)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)


func _sim(weapon: WeaponData = null, shield := false, gap := 10, attacker_interval := 0) -> CombatSim:
	var p: FighterStats = PLAYER.duplicate()
	p.weapon = weapon
	if shield:
		var w: WeaponData = (weapon if weapon else FISTS).duplicate()
		w.shield = true
		w.soldier_unit = &""
		w.defense = BLOCK
		p.weapon = w
	var d: FighterStats = DUMMY.duplicate()
	d.ai_attack_interval = attacker_interval
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(p, Vector2i.ZERO, 0)
	sim.add_fighter(d, Vector2i(p.body_radius + d.body_radius + gap, 0), 4)
	return sim


func _step(sim: CombatSim, ticks := 1, button := "") -> Array:
	var events := []
	for k in ticks:
		var a := SimInput.new()
		if k == 0:
			a.dodge = button == "dodge"
			a.unique = button == "unique"
			a.defense_held = button == "unique"
		var inputs: Array[SimInput] = [a, SimInput.new()]
		sim.step(inputs)
		events.append_array(sim.events)
	return events


func _test_costs_are_data() -> void:
	var rules := StatRules.new()
	_check(rules.stamina_base == 100 and rules.stamina_per_point == 2 and rules.stamina_regen_seconds == 8, "base 100, 2 a point, 8 s")
	_check(rules.block_min_stamina == 10 and rules.block_stamina_combo == 10 and rules.block_stamina_unique == 20 and rules.block_stamina_skill == 30, "Block numbers")
	_check(SPEAR.unique_action().stamina_cost == 40, "the Spear's signature Unique costs 40")
	for fam in ["war_hammer", "kestrel_knives"]:
		var set := load("res://data/weapon_moves/%s.tres" % fam) as WeaponMoveSet
		var want: Array = {"war_hammer": [35, 40], "kestrel_knives": [35, 35]}[fam]  # the signature Uniques' own costs (Bundle S4: Skull Splitter 35, Hammer Rush 40)
		for k in range(1, set.uniques.size()):
			_check((set.uniques[k] as ActionData).stamina_cost == want[k - 1], "%s: the alternative Unique %d costs %d" % [fam, k, want[k - 1]])
	_check((load("res://data/actions/dodge.tres") as ActionData).stamina_cost == 25, "the dodge costs 25")


func _test_unique_costs_and_is_refused_when_empty() -> void:
	var sim := _sim(SPEAR)
	var f := sim.fighters[0]
	_check(f.stamina_milli == 100 * 1000, "starts full")
	_step(sim, 1, "unique")
	_check(f.action == SPEAR.unique_action(), "the Unique started")
	_check(f.stamina_milli == 60 * 1000, "and paid 40 at the start (%d)" % f.stamina_milli)
	var empty := _sim(SPEAR)
	empty.fighters[0].stamina_milli = 39 * 1000
	_step(empty, 1, "unique")
	_check(empty.fighters[0].status == FighterState.Status.FREE, "39 Stamina cannot pay 40: the Unique does not start")
	_check(empty.fighters[0].stamina_milli >= 39 * 1000, "and nothing was taken")


func _test_dodge_costs_and_is_refused_when_empty() -> void:
	var sim := _sim()
	var f := sim.fighters[0]
	_step(sim, 1, "dodge")
	_check(f.action != null and f.action.kind == ActionData.Kind.DODGE and f.stamina_milli == 75 * 1000, "a dodge costs 25 at the start")
	var empty := _sim()
	empty.fighters[0].stamina_milli = 24 * 1000
	_step(empty, 1, "dodge")
	_check(empty.fighters[0].status == FighterState.Status.FREE, "24 cannot pay a dodge")


func _test_refill_time_and_rest() -> void:
	var sim := _sim()
	var f := sim.fighters[0]
	f.stamina_milli = 0
	_step(sim, 240)
	_check(f.stamina_milli > 49 * 1000 and f.stamina_milli <= 51 * 1000, "half the bar after 4 s (%d)" % f.stamina_milli)
	_step(sim, 240)
	_check(f.stamina_milli == 100 * 1000, "empty to full in 8 s")
	var rest := _sim(SPEAR)
	var g := rest.fighters[0]
	_step(rest, 1, "unique")
	var paid := g.stamina_milli
	_step(rest, 10)
	_check(g.action != null and g.stamina_milli == paid, "no refill during the Unique's frames")
	_step(rest, 240)
	_check(g.stamina_milli > paid, "it refills once the action is over")
	# A hit gives none.
	var hit := _sim(HAMMER)
	hit.fighters[0].stamina_milli = 0
	var before := hit.fighters[0].stamina_milli
	var a := SimInput.new()
	a.normal = true
	var inputs: Array[SimInput] = [a, SimInput.new()]
	hit.step(inputs)
	_check(hit.fighters[0].stamina_milli <= before + 300, "a hit does not refill the bar")


func _test_block_needs_a_minimum_and_pays_per_hit() -> void:
	var low := _sim(null, true)
	low.fighters[0].stamina_milli = 9 * 1000
	_step(low, 1, "unique")
	_check(low.fighters[0].status == FighterState.Status.FREE, "Block needs 10 Stamina to start")
	var sim := _sim(null, true, 10, 20)
	var f := sim.fighters[0]
	var blocked := false
	var lost := 0
	var poise := 0
	for k in 160:
		var a := SimInput.new()
		a.unique = true
		a.defense_held = true
		var inputs: Array[SimInput] = [a, SimInput.new()]
		var before := f.stamina_milli
		sim.step(inputs)
		for e in sim.events:
			if e.type == "block" or e.type == "parry":
				blocked = true
				lost = before - f.stamina_milli
				poise = e.poise
				break
		if blocked:
			break
	_check(blocked, "a held Block stops the dummy's Combo hit")
	var expected := (10 if poise < ActionData.Poise.HEAVY else 20) * 1000
	_check(lost >= expected - 400 and lost <= expected, "and the hit took %d Stamina by its poise %d (%d)" % [expected / 1000, poise, lost])
	_check(StatRules.new().block_stamina_milli(HAMMER.unique_action()) == 20 * 1000, "a Unique takes 20")
	var skill := ActionData.new()
	skill.is_special = true
	_check(StatRules.new().block_stamina_milli(skill) == 30 * 1000, "a Special takes 30")
	_check(StatRules.new().block_stamina_milli(HAMMER.light_attack, true) == 30 * 1000, "a boss move takes 30")


func _test_block_fails_at_zero() -> void:
	var sim := _sim(null, true, 10, 20)
	var f := sim.fighters[0]
	var start := f.health_milli
	var blocks := 0
	for k in 160:
		var a := SimInput.new()
		a.unique = true
		a.defense_held = true
		var inputs: Array[SimInput] = [a, SimInput.new()]
		f.stamina_milli = mini(f.stamina_milli, 4 * 1000) if f.action != null else f.stamina_milli
		if k == 0:
			f.stamina_milli = 10 * 1000
		sim.step(inputs)
		for e in sim.events:
			if e.type == "block" or e.type == "parry":
				blocks += 1
	_check(blocks == 0, "with 4 Stamina the Combo hit is not blocked (%d blocks)" % blocks)
	_check(f.health_milli < start, "it lands")


func _test_tireless() -> void:
	var sim := _sim()
	var d := sim.fighters[1]
	d.stats.tireless = true
	d.stamina_milli = 0
	_check(sim.stamina_free(d) and sim.stamina_cost_milli(d, d.stats.usable_dodge() if d.stats.usable_dodge() else SPEAR.unique_action()) == 0, "a tireless fighter pays nothing")
	var boss: FighterStats = DUMMY.duplicate()
	boss.unit = UnitData.new()
	boss.unit.category = UnitData.Category.BOSS
	_check(boss.is_tireless(), "a boss is tireless by its category")
	_check(not DUMMY.is_tireless() and not PLAYER.is_tireless(), "a Grunt or a player is not")
	var gruntless := _sim(SPEAR)
	gruntless.fighters[1].stamina_milli = 0
	_check(not gruntless.stamina_free(gruntless.fighters[1]), "a dummy pays like a player")


func _test_agility_grows_the_bar() -> void:
	var rules := StatRules.new()
	var s: FighterStats = PLAYER.duplicate()
	var plain := rules.max_stamina(s)
	s.dexterity = 30
	var agile := rules.max_stamina(s)
	_check(plain == 100 and agile == 100 + rules.eff(30) * 2 / 1000 and agile > plain, "Agility adds 2 a point (%d, %d)" % [plain, agile])
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(s, Vector2i.ZERO, 0)
	_check(sim.fighters[0].stamina_milli == agile * 1000, "a fighter starts with the bigger bar full")


func _test_no_amplifier() -> void:
	var damages := []
	for points in [0, 60]:
		var s: FighterStats = PLAYER.duplicate()
		s.weapon = HAMMER
		s.dexterity = points
		var sim := CombatSim.new(CONFIG, 1)
		sim.add_fighter(s, Vector2i.ZERO, 0)
		damages.append(sim.hit_damage_milli(sim.fighters[0], HAMMER.light_attack, true))
	_check(damages[0] == damages[1] and damages[0] > 0, "60 points of Agility deal the same Melee damage as 0 (%s)" % str(damages))
	_check(not ("amplifier_hundredths_per_point" in StatRules.new()), "the amplifier setting is deleted")
