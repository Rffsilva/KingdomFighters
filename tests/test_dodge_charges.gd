extends SceneTree
## Headless tests for trinity step 4a (docs/design/roles-and-stats.md): no Stamina, the dodge works on two charges
## that come back one every 180 ticks, Y is Block with a shield in hand and the Unique without, nobody parries,
## Perfect Block rewards, and a monster backs off on a timer after an attack string. Run with:
##   godot --headless --path . --script res://tests/test_dodge_charges.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const SHIELD: WeaponData = preload("res://data/weapons/round_shield/round_shield.tres")
const SEAL: WeaponData = preload("res://data/weapons/sunward_seal/sunward_seal.tres")
const SPEAR: WeaponData = preload("res://data/weapons/spear/spear.tres")
const FISTS: WeaponData = preload("res://data/weapons/fists/fists.tres")
const BRIGAND: FighterStats = preload("res://data/fighters/brigand.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_no_stamina()
	_test_charges_start_full_and_a_dodge_spends_one()
	_test_no_charge_no_dodge()
	_test_recharge()
	_test_state_and_checksum()
	_test_y_is_block_with_a_shield()
	_test_y_is_the_unique_without_one()
	_test_other_off_hands_do_not_block()
	_test_nobody_parries()
	_test_a_missed_block_costs_only_its_recovery()
	_test_perfect_block_rewards()
	_test_the_ai_retreats_on_a_timer()
	_test_the_ai_without_a_shield_dodges()
	if _failures.is_empty():
		print("test_dodge_charges: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAIL ", f)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)


func _sim(off_hand: WeaponData = null, main: WeaponData = null, gap := 10) -> CombatSim:
	var p: FighterStats = PLAYER.duplicate()
	p.weapon = main
	p.off_hand = off_hand
	var d: FighterStats = DUMMY.duplicate()
	d.ai_attack_interval = 0
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(p, Vector2i.ZERO, 0)
	sim.add_fighter(d, Vector2i(p.body_radius + d.body_radius + gap, 0), 4)
	return sim


## Steps `ticks` ticks; `button` is pressed on the first one.
func _step(sim: CombatSim, ticks := 1, button := "") -> void:
	for k in ticks:
		var a := SimInput.new()
		if k == 0:
			a.dodge = button == "dodge"
			a.unique = button == "unique"
			a.defense = button == "defense"
			a.defense_held = button == "defense"
		var inputs: Array[SimInput] = [a, SimInput.new()]
		sim.step(inputs)


func _test_no_stamina() -> void:
	var f := _sim().fighters[0]
	_check(not StateUtil.names_of(f).has("stamina_milli"), "no Stamina in the fighter's state")
	_check(not f.has_method("max_stamina"), "no max Stamina")
	_check(not CombatSim.new(CONFIG).has_method("stamina_cost_milli"), "no Stamina cost in the sim")
	_check(not "stamina_cost" in ActionData.new(), "an action has no Stamina cost")
	_check(not StatRules.new().has_method("max_stamina"), "no Stamina in the stat rules")


func _test_charges_start_full_and_a_dodge_spends_one() -> void:
	var sim := _sim()
	var f := sim.fighters[0]
	_check(sim.rules.dodge_charges == 2 and sim.rules.dodge_recharge_ticks == 180, "two charges, one back every 180 ticks")
	_check(f.dodge_charges == 2, "a fighter starts with both charges")
	_step(sim, 1, "dodge")
	_check(f.action != null and f.action.kind == ActionData.Kind.DODGE, "the dodge started")
	_check(f.dodge_charges == 1, "and spent one charge")


func _test_no_charge_no_dodge() -> void:
	var sim := _sim()
	var f := sim.fighters[0]
	f.dodge_charges = 0
	f.dodge_recharge_ticks = 100
	_step(sim, 1, "dodge")
	_check(f.status == FighterState.Status.FREE, "no charge, no dodge")
	# Two dodges in a row use both, a third has to wait.
	var two := _sim()
	var g := two.fighters[0]
	_step(two, 1, "dodge")
	_step(two, 40)
	_check(g.status == FighterState.Status.FREE, "the first dodge is over")
	_step(two, 1, "dodge")
	_check(g.dodge_charges == 0, "the second dodge spent the last charge")
	_step(two, 40)
	_step(two, 1, "dodge")
	_check(g.status == FighterState.Status.FREE, "a third dodge is refused")


func _test_recharge() -> void:
	var sim := _sim()
	var f := sim.fighters[0]
	_step(sim, 1, "dodge")
	_check(f.dodge_charges == 1 and f.dodge_recharge_ticks > 0, "the timer runs while a charge is missing")
	_step(sim, 170)
	_check(f.dodge_charges == 1, "not back before 180 ticks")
	_step(sim, 15)
	_check(f.dodge_charges == 2, "one charge back after 180 ticks (tick %d)" % sim.tick)
	_check(f.dodge_recharge_ticks == 0, "the timer rests at full")
	# Both spent: they come back one at a time.
	f.dodge_charges = 0
	f.dodge_recharge_ticks = 0
	_step(sim, 181)
	_check(f.dodge_charges == 1, "the first of two comes back after 180 ticks")
	_step(sim, 180)
	_check(f.dodge_charges == 2, "the second 180 ticks later")


func _test_state_and_checksum() -> void:
	var sim := _sim()
	_step(sim, 1, "dodge")
	var f := sim.fighters[0]
	var snap := f.snapshot()
	var saved := StateUtil.read(f)
	_check(saved.has("dodge_charges") and saved.dodge_charges == 1, "the charges are in the saved state")
	_check(saved.has("dodge_recharge_ticks"), "and the timer")
	_step(sim, 60)
	_check(f.snapshot() != snap, "they change the checksum text")
	StateUtil.write(f, saved)
	_check(f.snapshot() == snap, "restoring brings them back")


func _test_y_is_block_with_a_shield() -> void:
	var sim := _sim(SHIELD)
	var f := sim.fighters[0]
	var block := SHIELD.defense
	_check(block.startup == 2 and block.active == 14 and block.recovery == 6, "Block is 2 / 14 / 6")
	_check(sim.weapon_of(f).defense == block, "a shield gives the Block")
	_step(sim, 1, "unique")
	_check(f.action == block, "Y starts the Block")


func _test_y_is_the_unique_without_one() -> void:
	var sim := _sim(null, SPEAR)
	var f := sim.fighters[0]
	_check(sim.weapon_of(f).defense == null, "no shield, no defense")
	_step(sim, 1, "unique")
	_check(f.action == SPEAR.unique_action(), "Y is the weapon's Unique")
	var bare := _sim()
	_step(bare, 1, "unique")
	_check(bare.fighters[0].action != null and bare.fighters[0].action.kind == ActionData.Kind.ATTACK, "Fists: the Unique too")


func _test_other_off_hands_do_not_block() -> void:
	for off in [SEAL, load("res://data/weapons/catalyst/catalyst.tres"), load("res://data/weapons/wasp_buckler/wasp_buckler.tres")]:
		var sim := _sim(off)
		_check(sim.weapon_of(sim.fighters[0]).defense == null, "%s gives no block" % off.display_name)


func _test_nobody_parries() -> void:
	var sim := _sim()
	_step(sim, 1, "defense")
	_check(sim.fighters[0].status == FighterState.Status.FREE, "the LT defense does nothing")
	var shielded := _sim(SHIELD)
	_step(shielded, 1, "defense")
	_check(shielded.fighters[0].status == FighterState.Status.FREE, "...with a shield too: LT is empty for now")
	for d in DirAccess.open("res://data/weapons").get_directories():
		_check(not ResourceLoader.exists("res://data/weapons/%s/parry.tres" % d), "%s has no parry action" % d)


func _test_a_missed_block_costs_only_its_recovery() -> void:
	var sim := _sim(SHIELD, null, 300)
	var f := sim.fighters[0]
	var block := SHIELD.defense
	var hp := f.health_milli
	_step(sim, 1, "unique")
	_step(sim, block.startup + block.active + block.recovery)
	_check(f.status == FighterState.Status.FREE, "free again after its recovery")
	_check(f.health_milli == hp and f.dodge_charges == 2 and f.super_milli == 0, "a miss cost nothing else")


func _test_perfect_block_rewards() -> void:
	var found := false
	for delay in 40:
		var sim := _sim(SHIELD)
		var f := sim.fighters[0]
		var attacker := sim.fighters[1]
		attacker.stats.weapon = FISTS
		var perfect := false
		var hp := f.health_milli
		for i in 60:
			var a := SimInput.new()
			var b := SimInput.new()
			b.normal = i == 0
			a.unique = i == delay
			var inputs: Array[SimInput] = [a, b]
			sim.step(inputs)
			for e in sim.events:
				if e.get("type", "") == "parry" and e.get("perfect", false):
					perfect = true
		if perfect:
			found = true
			_check(f.health_milli == hp, "a Perfect Block takes no damage")
			_check(f.riposte_bonus_ticks > 0 or f.riposte_bonus_percent > 0, "the next hit hits harder")
			_check(f.perfect_streak >= 1, "and a streak starts")
			_check(f.super_milli > 0, "and the Super gauge fills")
			break
	_check(found, "some timing made a Perfect Block")


func _test_the_ai_retreats_on_a_timer() -> void:
	_check(BRIGAND.ai.retreat_after_string_ticks == 60, "the default is 60 ticks of attack string")
	var sim := CombatSim.new(CONFIG, 3)
	sim.add_fighter(PLAYER.duplicate(), Vector2i.ZERO, 0)
	sim.add_fighter(BRIGAND, Vector2i(60, 0), 4)
	var brigand := sim.fighters[1]
	var retreated := false
	for i in 600:
		var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
		sim.step(inputs)
		if brigand.ai_mode == EnemyAi.Mode.RETREAT:
			retreated = true
	_check(retreated, "after an attack string the AI backs off")


func _test_the_ai_without_a_shield_dodges() -> void:
	var sim := CombatSim.new(CONFIG, 5)
	var player: FighterStats = PLAYER.duplicate()
	sim.add_fighter(player, Vector2i.ZERO, 0)
	var b: FighterStats = BRIGAND.duplicate()
	b.ai = BRIGAND.ai.duplicate()
	b.ai.parry_percent = 100
	b.ai.dodge_percent = 0
	b.ai.reaction_frames = 1
	sim.add_fighter(b, Vector2i(40, 0), 4)
	var dodged := false
	for i in 400:
		var a := SimInput.new()
		a.unique = i % 60 == 0
		var inputs: Array[SimInput] = [a, SimInput.new()]
		sim.step(inputs)
		var f := sim.fighters[1]
		if f.status == FighterState.Status.ACTION and f.action.kind == ActionData.Kind.DODGE:
			dodged = true
		_check(not (f.status == FighterState.Status.ACTION and f.action.kind == ActionData.Kind.BLOCK), "no Block without a shield")
	_check(dodged, "the AI dodges where it would have parried")
