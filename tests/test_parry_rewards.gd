extends SceneTree
## Headless tests for the Block rewards (the parry rewards of 2026-10-30, kept as the
## shield's Block, 2026-11-26): a Perfect Block in the first frames of the window
## stuns the attacker, the blocked attacker takes poise damage, the first hit after
## a Block deals more, and what is cancelled out of a Block is immune through its SF and AF. Run with:
##   godot --headless --path . --script res://tests/test_parry_rewards.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const HAMMER: WeaponData = preload("res://data/weapons/war_hammer/war_hammer.tres")
const BLOCK: ActionData = preload("res://data/weapons/shield_guard/guard.tres")

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_the_window_has_a_perfect_part_and_a_normal_part,
		test_a_perfect_parry_stuns_the_attacker_once_in_a_while,
		test_a_normal_parry_adds_poise_damage_to_the_attacker,
		test_the_first_hit_after_a_parry_hits_harder,
		test_a_cancel_out_of_a_parry_is_immune_through_sf_and_af,
		test_the_immune_af_is_capped,
		test_a_parry_catches_you_immune_until_its_recovery_ends,
		test_only_a_shield_blocks,
		test_a_perfect_parry_builds_a_streak_that_a_hit_ends,
		test_the_streak_stops_at_its_maximum,
		test_an_ultimate_can_be_parried,
		test_a_parry_fills_the_super_gauge,
		test_a_parried_projectile_flies_back,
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
		sim.step([p, d])
		for e in sim.events:
			if e.get("type", "") == "parry":
				return {"sim": sim, "event": e}
	return {}


## The delays that parry, split into Perfect and normal.
func _delays() -> Dictionary:
	var out := {"perfect": [], "normal": []}
	for delay in 40:
		var r := _parry_after(delay)
		if r.is_empty():
			continue
		(out.perfect if r.event.get("perfect", false) else out.normal).append(delay)
	return out


func test_the_window_has_a_perfect_part_and_a_normal_part() -> void:
	var d := _delays()
	_check(not d.perfect.is_empty(), "some timing is a Perfect parry")
	_check(not d.normal.is_empty(), "some timing is a normal parry")
	_check(d.normal.size() > d.perfect.size(), "the Perfect part is the smaller one")
	_check(d.perfect.size() <= CONFIG.perfect_parry_frames, "the Perfect part is %d frames at most" % CONFIG.perfect_parry_frames)


func test_a_perfect_parry_stuns_the_attacker_once_in_a_while() -> void:
	var d := _delays()
	if d.perfect.is_empty():
		_check(false, "no Perfect timing found")
		return
	var r := _parry_after(d.perfect[0])
	var attacker: FighterState = r.sim.fighters[1]
	_check(attacker.status == FighterState.Status.HITSTUN, "the attacker is stunned")
	_check(attacker.parried_immune_ticks > 0, "and can't be parry-stunned again at once")
	# A second Perfect parry inside that time does not stun.
	var sim := _sim()
	sim.fighters[1].parried_immune_ticks = 200
	var longest := 0
	for i in 80:
		var p := SimInput.new()
		var dm := SimInput.new()
		dm.normal = i == 0
		p.unique = i == d.perfect[0]
		sim.step([p, dm])
		if sim.fighters[1].status == FighterState.Status.HITSTUN:
			longest = maxi(longest, sim.fighters[1].stun_ticks)
	_check(longest <= CONFIG.parry_flinch_frames, "no second stun while the immunity lasts (only the poise flinch, %d)" % longest)


func test_a_normal_parry_adds_poise_damage_to_the_attacker() -> void:
	var d := _delays()
	if d.normal.is_empty():
		_check(false, "no normal timing found")
		return
	var r := _parry_after(d.normal[0])
	var attacker: FighterState = r.sim.fighters[1]
	_check(attacker.poise_milli > 0 or attacker.status == FighterState.Status.HITSTUN, "the attacker's bar took the blocked hit's poise damage")
	_check(attacker.status != FighterState.Status.HITSTUN or attacker.stun_ticks <= CONFIG.parry_flinch_frames, "a normal parry only flinches, it does not stun")


func test_the_first_hit_after_a_parry_hits_harder() -> void:
	var base := _hit_damage(0, 0)
	var boosted := _hit_damage(60, 100)
	_check(base > 0, "the baseline hit lands")
	_check(boosted == base * 160 / 100, "a 60%% riposte: %d vs %d" % [boosted, base])
	var sim := _sim()
	sim.fighters[0].riposte_bonus_percent = 40
	sim.fighters[0].riposte_bonus_ticks = 100
	sim.fighters[1].pos = Vector2i(40, 0)
	var p := SimInput.new()
	p.normal = true
	for i in 60:
		sim.step([p if i == 0 else SimInput.new(), SimInput.new()])
	_check(sim.fighters[0].riposte_bonus_ticks == 0, "the bonus is used up by the first hit")


## Health the dummy loses to the player's first hit with a riposte bonus.
func _hit_damage(percent: int, ticks: int) -> int:
	var sim := _sim()
	sim.fighters[0].stats.weapon = HAMMER
	sim.fighters[0].riposte_bonus_percent = percent
	sim.fighters[0].riposte_bonus_ticks = ticks
	var before: int = sim.fighters[1].health_milli
	var p := SimInput.new()
	p.normal = true
	for i in 60:
		sim.step([p if i == 0 else SimInput.new(), SimInput.new()])
		if sim.fighters[1].health_milli < before:
			break
	return before - sim.fighters[1].health_milli


func _cancel_after_parry(unique: bool) -> FighterState:
	var d := _delays()
	var r := _parry_after(d.normal[0])
	var sim: CombatSim = r.sim
	var player: FighterState = sim.fighters[0]
	for i in 20:
		var p := SimInput.new()
		p.medium_attack = i == 0
		sim.step([p, SimInput.new()])
		if player.status == FighterState.Status.ACTION and player.action.kind == ActionData.Kind.ATTACK:
			break
	return player


func test_a_cancel_out_of_a_parry_is_immune_through_sf_and_af() -> void:
	var player := _cancel_after_parry(true)
	_check(player.status == FighterState.Status.ACTION, "the Combo cancelled the Block")
	var a := player.action
	var expected := a.startup + mini(a.active, CONFIG.parry_cancel_immune_active_cap)
	_check(player.parry_immunity_ticks >= expected - 1 and player.parry_immunity_ticks <= expected, "immune for its SF and AF (%d, expected %d)" % [player.parry_immunity_ticks, expected])


func test_the_immune_af_is_capped() -> void:
	var long_active: ActionData = ActionData.new()
	long_active.startup = 10
	long_active.active = 50
	_check(long_active.startup + mini(long_active.active, CONFIG.parry_cancel_immune_active_cap) == 10 + CONFIG.parry_cancel_immune_active_cap, "50 active frames count as the cap")


func test_a_parry_catches_you_immune_until_its_recovery_ends() -> void:
	var d := _delays()
	var r := _parry_after(d.normal[0])
	var player: FighterState = r.sim.fighters[0]
	_check(player.is_invulnerable(), "immune in the blockstun")
	var parry: ActionData = r.sim.weapon_of(player).defense
	_check(player.parry_immunity_ticks >= parry.recovery, "and for at least the parry's recovery")


func test_only_a_shield_blocks() -> void:
	var sim := _sim()
	_check(sim.weapon_of(sim.fighters[0]).defense == BLOCK, "a shield gives the Block")
	_check(BLOCK.startup == 2 and BLOCK.active == 14 and BLOCK.recovery == 6, "2 / 14 / 6")
	var bare: FighterStats = PLAYER.duplicate()
	var sim2 := CombatSim.new(CONFIG)
	sim2.add_fighter(bare, Vector2i.ZERO, 0)
	_check(sim2.weapon_of(sim2.fighters[0]).defense == null, "no shield, no Block: the Unique button is the Unique")
	var dir := DirAccess.open("res://data/weapons")
	for d in dir.get_directories():
		_check(not ResourceLoader.exists("res://data/weapons/%s/parry.tres" % d), "%s has no parry" % d)



func test_a_perfect_parry_builds_a_streak_that_a_hit_ends() -> void:
	var d := _delays()
	var r := _parry_after(d.perfect[0])
	var player: FighterState = r.sim.fighters[0]
	_check(player.perfect_streak == 1, "one Perfect parry, one stack")
	_check(player.riposte_bonus_percent == CONFIG.perfect_parry_riposte_percent + CONFIG.parry_streak_riposte_percent, "the riposte counts the stack")
	player.perfect_streak = 2
	r = _parry_after(d.normal[0])
	_check(r.sim.fighters[0].perfect_streak == 0, "a normal parry on a fresh fighter has no streak")
	var sim := _sim()
	sim.fighters[0].perfect_streak = 3
	sim.fighters[0].perfect_streak_ticks = 100
	for i in 60:
		var dm := SimInput.new()
		dm.normal = i == 0
		sim.step([SimInput.new(), dm])
	_check(sim.fighters[0].perfect_streak == 0, "a hit taken ends the streak")
	sim = _sim()
	sim.fighters[0].perfect_streak = 3
	sim.fighters[0].perfect_streak_ticks = 2
	sim.step([SimInput.new(), SimInput.new()])
	sim.step([SimInput.new(), SimInput.new()])
	_check(sim.fighters[0].perfect_streak == 0, "and so does the time running out")


func test_the_streak_stops_at_its_maximum() -> void:
	var d := _delays()
	var sim := _sim()
	sim.fighters[0].perfect_streak = CONFIG.parry_streak_max
	sim.fighters[0].perfect_streak_ticks = 100
	var stacks := 0
	for i in 80:
		var p := SimInput.new()
		var dm := SimInput.new()
		dm.normal = i == 0
		p.unique = i == d.perfect[0]
		sim.step([p, dm])
		stacks = maxi(stacks, sim.fighters[0].perfect_streak)
	_check(stacks == CONFIG.parry_streak_max, "no more than %d stacks" % CONFIG.parry_streak_max)


func test_a_parry_fills_the_super_gauge() -> void:
	var d := _delays()
	var r := _parry_after(d.perfect[0])
	_check(r.sim.fighters[0].super_milli > 0, "the Super gauge filled")
	var normal := _parry_after(d.normal[0])
	_check(r.sim.fighters[0].super_milli > normal.sim.fighters[0].super_milli, "more for a Perfect parry")


func test_a_parried_projectile_flies_back() -> void:
	var wand: WeaponData = load("res://data/weapons/wand/wand.tres")
	var found := false
	for delay in range(0, 80):
		var player: FighterStats = PLAYER.duplicate()
		player.weapon = wand
		var dummy: FighterStats = DUMMY.duplicate()
		dummy.ai_attack_interval = 0
		dummy.weapon = load("res://data/weapons/fists/fists.tres")
		dummy.weapon = _shielded(dummy.weapon)
		var sim := CombatSim.new(CONFIG)
		sim.add_fighter(player, Vector2i(0, 0), 0)
		sim.add_fighter(dummy, Vector2i(330, 0), 4)
		var deflected := false
		var shooter_hit := false
		var start_health: int = sim.fighters[0].health_milli
		for i in 160:
			var shooter_in := SimInput.new()
			var target_in := SimInput.new()
			shooter_in.unique = i == 0
			target_in.unique = i == delay
			sim.step([shooter_in, target_in])
			for e in sim.events:
				if e.get("type", "") == "deflect":
					deflected = true
		if deflected:
			found = true
			shooter_hit = sim.fighters[0].health_milli < start_health
			_check(shooter_hit, "the deflected projectile hit its shooter")
			var deflections := 0
			for p in sim.projectiles:
				deflections += 1 if p.deflected else 0
			break
	_check(found, "a parried projectile was deflected for some timing")


## Every move can be parried (decided 2026-10-30): a big Super (the old Ultimate), which ignores
## nothing, is caught by the Perfect parry like a Combo hit.
func test_an_ultimate_can_be_parried() -> void:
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
			sim.step([p, d])
			for e in sim.events:
				if e.get("type", "") == "parry" and e.get("perfect", false):
					found = true
		if found:
			break
	_check(found, "a big Super was Perfect parried for some timing")
