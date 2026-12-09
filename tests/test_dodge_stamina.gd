extends SceneTree
## Headless tests for trinity step 4a (docs/design/roles-and-stats.md): Stamina (2026-12-09, was: no Stamina, two dodge charges), Y is Block with a shield in hand and the Unique without, nobody parries,
## Perfect Block rewards, and a monster backs off on a timer after an attack string. Run with:
##   godot --headless --path . --script res://tests/test_dodge_stamina.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
## A marker for "this fighter's weapon is a shield weapon" (see _sim); a shield is a flag on the weapon now.
const SHIELD := "shield"
const BLOCK: ActionData = preload("res://data/weapons/shield_guard/guard.tres")
const SPEAR: WeaponData = preload("res://data/weapons/elderthorn_spear/sharpened_branch.tres")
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
	_test_nobody_parries()
	_test_a_missed_block_costs_only_its_recovery()
	_test_the_ai_retreats_on_a_timer()
	_test_the_ai_without_a_shield_dodges()
	if _failures.is_empty():
		print("test_dodge_stamina: all passed")
		quit(0)
	else:
		for f in _failures:
			print("FAIL ", f)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)


func _sim(shield_on = null, main: WeaponData = null, gap := 10) -> CombatSim:
	var p: FighterStats = PLAYER.duplicate()
	p.weapon = main
	# Any non-null first argument (the old off hand slot) gives the main weapon a shield (Y blocks).
	if shield_on != null:
		var w: WeaponData = (main if main else FISTS).duplicate()
		w.shield = true
		w.soldier_unit = &""
		w.defense = BLOCK
		p.weapon = w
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
		# "guard": Y held for 12 ticks (past the 10 of a tap); "unique": a tap.
		a.defense_held = button == "guard" and k < 12
		if k == 0:
			a.dodge = button == "dodge"
			a.unique = button == "unique" or button == "guard"
			a.defense = button == "defense"
			a.defense_held = a.defense_held or button == "defense"
		var inputs: Array[SimInput] = [a, SimInput.new()]
		sim.step(inputs)


func _test_no_stamina() -> void:
	var f := _sim().fighters[0]
	_check(StateUtil.names_of(f).has("stamina_milli"), "Stamina is in the fighter's state")
	_check(not StateUtil.names_of(f).has("dodge_charges"), "and the dodge charges are gone")
	_check(StatRules.new().stamina_base == 100 and StatRules.new().stamina_regen_seconds == 8, "base 100, empty to full in 8 s")


func _test_charges_start_full_and_a_dodge_spends_one() -> void:
	var sim := _sim()
	var f := sim.fighters[0]
	_check(f.stamina_milli == f.max_stamina() * 1000, "a fighter starts with a full bar")
	_step(sim, 1, "dodge")
	_check(f.action != null and f.action.kind == ActionData.Kind.DODGE, "the dodge started")
	_check(f.stamina_milli == f.max_stamina() * 1000 - f.action.stamina_cost * 1000, "and paid its Stamina")


func _test_no_charge_no_dodge() -> void:
	var sim := _sim()
	var f := sim.fighters[0]
	f.stamina_milli = 0
	_step(sim, 1, "dodge")
	_check(f.status == FighterState.Status.FREE, "no Stamina, no dodge")
	# Four dodges empty the bar of 100 (25 each), a fifth is refused.
	var many := _sim()
	var g := many.fighters[0]
	for k in 4:
		_step(many, 1, "dodge")
		_check(g.action != null and g.action.kind == ActionData.Kind.DODGE, "dodge %d starts" % (k + 1))
		_step(many, 40)
	g.stamina_milli = 20 * 1000
	_step(many, 1, "dodge")
	_check(g.status == FighterState.Status.FREE, "a dodge with too little in the bar is refused")


func _test_recharge() -> void:
	var sim := _sim()
	var f := sim.fighters[0]
	f.stamina_milli = 0
	_step(sim, 480)
	_check(f.stamina_milli == f.max_stamina() * 1000, "empty to full in 8 s (%d)" % f.stamina_milli)
	_step(sim, 1, "dodge")
	var after := f.stamina_milli
	_step(sim, 5)
	_check(f.stamina_milli == after, "no refill during the dodge's frames")


func _test_state_and_checksum() -> void:
	var sim := _sim()
	_step(sim, 1, "dodge")
	var f := sim.fighters[0]
	var snap := f.snapshot()
	var saved := StateUtil.read(f)
	_check(saved.has("stamina_milli") and saved.stamina_milli < f.max_stamina() * 1000, "Stamina is in the saved state")
	_step(sim, 60)
	_check(f.snapshot() != snap, "it changes the checksum text")
	StateUtil.write(f, saved)
	_check(f.snapshot() == snap, "restoring brings it back")


func _test_y_is_block_with_a_shield() -> void:
	var sim := _sim(SHIELD)
	var f := sim.fighters[0]
	var block := BLOCK
	_check(block.startup == 2 and block.active == 14 and block.recovery == 6, "Block is 2 / 14 / 6")
	_check(sim.weapon_of(f).defense == block, "a shield gives the Block")
	_step(sim, 1, "guard")
	_check(f.action == block, "holding Y starts the Block")


func _test_y_is_the_unique_without_one() -> void:
	var sim := _sim(null, SPEAR)
	var f := sim.fighters[0]
	_check(sim.weapon_of(f).defense == null, "no shield, no defense")
	_step(sim, 1, "unique")
	_check(f.action == SPEAR.unique_action(), "Y is the weapon's Unique")
	var bare := _sim()
	_step(bare, 1, "unique")
	_check(bare.fighters[0].action != null and bare.fighters[0].action.kind == ActionData.Kind.ATTACK, "Fists: the Unique too")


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
	var block := BLOCK
	var hp := f.health_milli
	_step(sim, 12, "guard")
	_step(sim, block.startup + block.active + block.recovery)
	_check(f.status == FighterState.Status.FREE, "free again after its recovery")
	_check(f.health_milli == hp and f.stamina_milli == f.max_stamina() * 1000 and f.super_milli == 0, "a miss cost nothing else")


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
	b.ai.block_percent = 100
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
