extends SceneTree
## Headless tests for the Block rule (no Perfect tier, decided 2026-12-03): a Block
## negates the hit and adds poise damage to the attacker; it never stuns by itself
## (only a full poise bar does, by the ordinary rule), gives no bonus to the next
## hit, a blocked projectile just disappears, and the AI follows the same rule. Run with:
##   godot --headless --path . --script res://tests/test_block.gd

## Ticks Y is held for a Block (more than SimConfig.block_tap_ticks: shorter is a tap, the Unique).
const HOLD := 12
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const HAMMER: WeaponData = preload("res://data/weapons/war_hammer/war_hammer.tres")
const BLOCK: ActionData = preload("res://data/weapons/shield_guard/guard.tres")

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_a_block_negates_the_hit,
		test_a_block_adds_poise_damage_and_never_stuns_by_itself,
		test_a_full_poise_bar_from_blocks_stuns_by_the_ordinary_rule,
		test_the_next_hit_has_no_bonus,
		test_a_block_catches_you_immune_until_its_recovery_ends,
		test_only_a_shield_blocks,
		test_a_big_super_can_be_blocked,
		test_a_block_fills_the_super_gauge,
		test_a_blocked_projectile_is_not_sent_back,
		test_the_ai_blocks_by_the_same_rule,
		test_the_block_has_no_counter_cancel,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("All %d tests passed." % tests.size())
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		print("%d checks failed." % _failures.size())
		quit(1)


## `w` (Fists when null) as a shield weapon: its Unique button is the Block (trinity step 4b).
func _shielded(w: WeaponData) -> WeaponData:
	var copy: WeaponData = (w if w else load("res://data/weapons/fists/fists.tres")).duplicate()
	copy.shield = true
	copy.soldier_unit = &""
	copy.defense = load("res://data/weapons/shield_guard/guard.tres")
	return copy

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


## The dummy attacks at once; the player (with a shield) presses Block `delay` ticks later.
func _sim() -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.weapon = _shielded(player.weapon)
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(player.body_radius + dummy.body_radius + 10, 0), 4)
	return sim


## Steps until the first parry event; returns {sim, event}, or an
## empty dictionary when the delay did not parry.
func _parry_after(delay: int) -> Dictionary:
	var sim := _sim()
	for i in 80:
		var p := SimInput.new()
		var d := SimInput.new()
		d.normal = i == 0
		p.unique = i == delay
		p.defense_held = i >= delay and i < delay + HOLD  # Y held past the tap window
		sim.step([p, d])
		for e in sim.events:
			if e.get("type", "") == "parry":
				return {"sim": sim, "event": e}
	return {}


## The delays that block.
func _delays() -> Array[int]:
	var out: Array[int] = []
	for delay in 40:
		if not _parry_after(delay).is_empty():
			out.append(delay)
	return out


func test_a_block_negates_the_hit() -> void:
	var d := _delays()
	_check(not d.is_empty(), "some timing blocks")
	for delay in d:
		var r := _parry_after(delay)
		_check(r.sim.fighters[0].health_milli == r.sim.fighters[0].max_health() * 1000, "no damage taken (delay %d)" % delay)
		_check(not r.event.has("perfect"), "the Block event has no Perfect flag")


func test_a_block_adds_poise_damage_and_never_stuns_by_itself() -> void:
	for delay in _delays():
		var r := _parry_after(delay)
		var attacker: FighterState = r.sim.fighters[1]
		_check(attacker.poise_milli > 0, "the attacker's bar took the blocked hit's poise damage (%d)" % delay)
		_check(attacker.status != FighterState.Status.HITSTUN, "a Block does not stun by itself (%d)" % delay)


func test_a_full_poise_bar_from_blocks_stuns_by_the_ordinary_rule() -> void:
	var d := _delays()
	var sim := _sim()
	sim.fighters[1].poise_milli = sim.poise_max_of(sim.fighters[1]) * 1000 - 1
	var stunned := false
	for i in 80:
		var p := SimInput.new()
		var dm := SimInput.new()
		dm.normal = i == 0
		p.unique = i == d[0]
		p.defense_held = i >= d[0] and i < d[0] + HOLD
		sim.step([p, dm])
		stunned = stunned or sim.fighters[1].status == FighterState.Status.HITSTUN
	_check(stunned, "a bar filled by a Block stuns")
	var boss := _sim()
	boss.fighters[1].stats.unit = UnitData.new()
	boss.fighters[1].stats.unit.category = UnitData.Category.BOSS
	boss.fighters[1].poise_milli = boss.poise_max_of(boss.fighters[1]) * 1000 - 1
	for i in 80:
		var p := SimInput.new()
		var dm := SimInput.new()
		dm.normal = i == 0
		p.unique = i == d[0]
		p.defense_held = i >= d[0] and i < d[0] + HOLD
		boss.step([p, dm])
		_check(boss.fighters[1].status != FighterState.Status.HITSTUN, "a boss is never stunned")


func test_the_next_hit_has_no_bonus() -> void:
	var d := _delays()
	var r := _parry_after(d[0])
	var sim: CombatSim = r.sim
	var base := _hit_damage()
	sim.fighters[1].pos = Vector2i(40, 0)
	for i in 120:
		sim.step([SimInput.new(), SimInput.new()])
	var before: int = sim.fighters[1].health_milli
	var p := SimInput.new()
	p.normal = true
	for i in 60:
		sim.step([p if i == 0 else SimInput.new(), SimInput.new()])
		if sim.fighters[1].health_milli < before:
			break
	_check(base > 0 and before - sim.fighters[1].health_milli == base, "the hit after a Block deals its plain damage")


## Health the dummy loses to the player's first hit with the Hammer.
func _hit_damage() -> int:
	var sim := _sim()
	var before: int = sim.fighters[1].health_milli
	var p := SimInput.new()
	p.normal = true
	for i in 60:
		sim.step([p if i == 0 else SimInput.new(), SimInput.new()])
		if sim.fighters[1].health_milli < before:
			break
	return before - sim.fighters[1].health_milli


func test_a_block_catches_you_immune_until_its_recovery_ends() -> void:
	var d := _delays()
	var r := _parry_after(d[0])
	var player: FighterState = r.sim.fighters[0]
	_check(player.is_invulnerable(), "immune in the blockstun")
	var block: ActionData = r.sim.weapon_of(player).defense
	_check(player.parry_immunity_ticks >= block.recovery, "and for at least the Block's recovery")


func test_only_a_shield_blocks() -> void:
	var sim := _sim()
	_check(sim.weapon_of(sim.fighters[0]).defense == BLOCK, "a shield gives the Block")
	_check(BLOCK.startup == 2 and BLOCK.active == 14 and BLOCK.recovery == 6, "2 / 14 / 6")
	var bare: FighterStats = PLAYER.duplicate()
	var sim2 := CombatSim.new(CONFIG)
	sim2.add_fighter(bare, Vector2i.ZERO, 0)
	_check(sim2.weapon_of(sim2.fighters[0]).defense == null, "no shield, no Block: the Unique button is the Unique")


func test_the_block_has_no_counter_cancel() -> void:
	var d := _delays()
	var r := _parry_after(d[0])
	var sim: CombatSim = r.sim
	_check(sim.fighters[0].status == FighterState.Status.BLOCKSTUN, "in blockstun")
	var p := SimInput.new()
	p.normal = true
	sim.step([p, SimInput.new()])
	_check(sim.fighters[0].status == FighterState.Status.BLOCKSTUN, "the Combo cannot cancel the blockstun")


func test_a_block_fills_the_super_gauge() -> void:
	var r := _parry_after(_delays()[0])
	_check(r.sim.fighters[0].super_milli > 0, "the Super gauge filled")


func test_a_blocked_projectile_is_not_sent_back() -> void:
	var wand: WeaponData = load("res://data/weapons/wand/wand.tres")
	var blocked := false
	for delay in range(0, 80):
		var player: FighterStats = PLAYER.duplicate()
		player.weapon = wand
		var dummy: FighterStats = DUMMY.duplicate()
		dummy.ai_attack_interval = 0
		dummy.weapon = _shielded(load("res://data/weapons/fists/fists.tres"))
		var sim := CombatSim.new(CONFIG)
		sim.add_fighter(player, Vector2i(0, 0), 0)
		sim.add_fighter(dummy, Vector2i(330, 0), 4)
		var start_health: int = sim.fighters[0].health_milli
		var got_block := false
		for i in 160:
			var shooter_in := SimInput.new()
			var target_in := SimInput.new()
			shooter_in.unique = i == 0
			target_in.unique = i == delay
			target_in.defense_held = i >= delay and i < delay + HOLD
			sim.step([shooter_in, target_in])
			for e in sim.events:
				if e.get("type", "") == "parry":
					got_block = true
		if got_block:
			blocked = true
			_check(sim.fighters[0].health_milli == start_health, "the shooter was not hit by anything sent back")
			_check(sim.projectiles.is_empty(), "the blocked projectile is gone")
			break
	_check(blocked, "a projectile was blocked for some timing")


func test_the_ai_blocks_by_the_same_rule() -> void:
	var brigand: FighterStats = load("res://data/fighters/brigand.tres").duplicate()
	brigand.ai = brigand.ai.duplicate()
	brigand.ai.attack_cooldown_min = 10000
	brigand.ai.attack_cooldown_max = 10000
	brigand.ai.spacing_tolerance = 1000
	brigand.ai.block_percent = 100
	brigand.ai.dodge_percent = 0
	brigand.ai.punish_percent = 0
	brigand.weapon = _shielded(brigand.weapon)
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(PLAYER.duplicate(), Vector2i(0, 0), 0)
	sim.add_fighter(brigand, Vector2i(PLAYER.body_radius + brigand.body_radius + 30, 0), 4)
	sim.fighters[1].ai_cooldown = brigand.ai.attack_cooldown_max
	var saw := false
	for i in 120:
		var p := SimInput.new()
		p.unique = i == 0
		p.defense_held = i < HOLD
		var inputs: Array[SimInput] = [p, null]
		sim.step(inputs)
		for e in sim.events:
			if e.get("type", "") == "parry" and e.target == 1:
				saw = true
	_check(saw, "the AI blocked a hit")
	_check(sim.fighters[1].health_milli == sim.fighters[1].max_health() * 1000, "and took no damage")


## Every move can be blocked: a big Super is caught by a Block like a Combo hit.
func test_a_big_super_can_be_blocked() -> void:
	var found := false
	for delay in range(0, 80):
		var player: FighterStats = PLAYER.duplicate()
		player.weapon = _shielded(player.weapon)
		var dummy: FighterStats = DUMMY.duplicate()
		dummy.ai_attack_interval = 0
		dummy.supers = [load("res://data/supers/rage_grab.tres") as ActionData]
		var sim := CombatSim.new(CONFIG)
		sim.add_fighter(player, Vector2i(0, 0), 0)
		sim.add_fighter(dummy, Vector2i(player.body_radius + dummy.body_radius + 10, 0), 4)
		sim.fighters[1].super_milli = 100000000
		for i in 120:
			var p := SimInput.new()
			var d := SimInput.new()
			d.super_move = i == 0
			p.unique = i == delay
			p.defense_held = i >= delay and i < delay + HOLD
			sim.step([p, d])
			for e in sim.events:
				if e.get("type", "") == "parry":
					found = true
		if found:
			break
	_check(found, "a big Super was blocked for some timing")
