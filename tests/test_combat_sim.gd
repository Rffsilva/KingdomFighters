extends SceneTree
## Headless tests for the combat sim. Run with:
##   godot --headless --script res://tests/test_combat_sim.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const FISTS: WeaponData = preload("res://data/weapons/fists/fists.tres")

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_unarmed_fighter_uses_fists,
		test_light_attack_hits_on_first_active_frame,
		test_parry_negates_damage_and_causes_blockstun,
		test_dodge_active_frames_are_invulnerable,
		test_dodge_is_invulnerable_from_first_frame,
		test_action_needs_full_stamina_cost,
		test_stamina_regen_pauses_during_stamina_actions,
		test_dodge_cancel_on_hit,
		test_no_dodge_cancel_on_whiff,
		test_input_buffer_starts_action_when_free,
		test_dodge_has_longer_buffer,
		test_gatling_light_into_medium_on_hit,
		test_full_gatling_is_a_true_combo,
		test_gatling_needs_contact,
		test_gatling_works_on_block,
		test_gatling_only_goes_up,
		test_gatling_only_during_active_frames,
		test_gatling_keeps_first_hit_poise,
		test_whiffs_are_punishable_by_previous_strength,
		test_whiffed_light_is_not_punishable,
		test_elite_does_not_flinch_from_light_attack,
		test_simultaneous_hits_trade,
		test_same_inputs_give_same_result,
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
		print("%d of %d checks failed." % [_failures.size(), tests.size()])
		quit(1)


# --- Helpers ---

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


## Player at (0, 0) facing east, dummy (no AI) 50 px to the east facing west.
func _make_sim(dummy_distance := 50, dummy_rank := FighterStats.Rank.NORMAL) -> CombatSim:
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	dummy.rank = dummy_rank
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(PLAYER, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(dummy_distance, 0), 4)
	return sim


func _input(button := "", dir := Facing.NONE) -> SimInput:
	var input := SimInput.new()
	input.move_dir = dir
	input.light_attack = button == "light"
	input.medium_attack = button == "medium"
	input.heavy_attack = button == "heavy"
	input.defense = button == "defense"
	input.dodge = button == "dodge"
	return input


## Steps the sim. `schedule` maps tick -> [player input, dummy input].
func _run(sim: CombatSim, ticks: int, schedule := {}) -> Array[Dictionary]:
	var all_events: Array[Dictionary] = []
	for _i in ticks:
		var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
		if schedule.has(sim.tick):
			var entry: Array = schedule[sim.tick]
			for k in entry.size():
				if entry[k] != null:
					inputs[k] = entry[k]
		sim.step(inputs)
		all_events.append_array(sim.events)
	return all_events


## The test input name ("light", "medium", "heavy") for a Fists attack.
func _button_for(a: ActionData) -> String:
	if a == FISTS.light_attack:
		return "light"
	if a == FISTS.medium_attack:
		return "medium"
	if a == FISTS.heavy_attack:
		return "heavy"
	return ""


func _has_event(events: Array[Dictionary], type: String) -> bool:
	return events.any(func(e): return e.type == type)


# --- Tests ---

func test_unarmed_fighter_uses_fists() -> void:
	var sim := _make_sim()
	_check(PLAYER.weapon == null, "player data has no weapon equipped")
	_check(sim.weapon_of(sim.fighters[0]) == FISTS, "no weapon means Fists")
	_check(sim.weapon_of(sim.fighters[1]) == DUMMY.weapon, "an equipped weapon is used")
	_run(sim, 1, {0: [_input("light"), null]})
	_check(sim.fighters[0].action == FISTS.light_attack, "RB starts the Fists light")


func test_light_attack_hits_on_first_active_frame() -> void:
	var sim := _make_sim()
	var dummy := sim.fighters[1]
	var a := FISTS.light_attack
	_run(sim, a.startup, {0: [_input("light"), null]})
	_check(dummy.health() == dummy.stats.max_health, "no damage during SF")
	_run(sim, 1)
	_check(dummy.health() == dummy.stats.max_health - a.damage, "damage on first AF tick")
	_check(dummy.status == FighterState.Status.HITSTUN, "target is in hitstun")


func test_parry_negates_damage_and_causes_blockstun() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	var strike := DUMMY.weapon.light_attack
	# The strike's first AF tick is `strike.startup`; parry so its AF covers it.
	var parry_tick := strike.startup - FISTS.defense.startup - 1
	var events := _run(sim, strike.startup + 1, {
		0: [null, _input("light", 4)],
		parry_tick: [_input("defense"), null],
	})
	_check(_has_event(events, "parry"), "parry event")
	_check(player.health() == PLAYER.max_health, "no damage taken")
	_check(player.status == FighterState.Status.BLOCKSTUN, "defender is in blockstun")


func test_dodge_active_frames_are_invulnerable() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	var strike := DUMMY.weapon.light_attack
	var dodge_tick := strike.startup - PLAYER.dodge.startup
	var events := _run(sim, strike.startup + strike.active, {
		0: [null, _input("light", 4)],
		dodge_tick: [_input("dodge"), null],
	})
	_check(_has_event(events, "evade"), "evade event")
	_check(not _has_event(events, "hit"), "no hit")
	_check(player.health() == PLAYER.max_health, "no damage taken")


func test_dodge_is_invulnerable_from_first_frame() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	var strike := DUMMY.weapon.light_attack
	# Dodge on the very tick the strike becomes active.
	var events := _run(sim, strike.startup + 1, {
		0: [null, _input("light", 4)],
		strike.startup: [_input("dodge"), null],
	})
	_check(_has_event(events, "evade"), "evade event on the dodge's first frame")
	_check(player.health() == PLAYER.max_health, "no damage taken")


func test_action_needs_full_stamina_cost() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	player.stamina_milli = (FISTS.light_attack.stamina_cost - 1) * 1000
	_run(sim, 1, {0: [_input("light"), null]})
	_check(player.status == FighterState.Status.FREE, "attack did not start")
	player.stamina_milli = FISTS.light_attack.stamina_cost * 1000
	_run(sim, 1, {1: [_input("light"), null]})
	_check(player.status == FighterState.Status.ACTION, "attack started with exact cost")
	_check(player.stamina_milli < 1000, "whole cost paid on start")


func test_stamina_regen_pauses_during_stamina_actions() -> void:
	var sim := _make_sim(400)
	var player := sim.fighters[0]
	var a := FISTS.light_attack
	_run(sim, 1, {0: [_input("light"), null]})
	var after_start := player.stamina_milli
	_run(sim, a.total_frames() - 1)
	_check(player.status == FighterState.Status.FREE, "attack finished")
	_check(player.stamina_milli == after_start, "no regen during SF, AF or RF")
	_run(sim, 1)
	_check(player.stamina_milli > after_start, "regen resumes once free")
	var before_move := player.stamina_milli
	_run(sim, 1, {sim.tick: [_input("", 0), null]})
	_check(player.stamina_milli > before_move, "moving doesn't stop regen")


func test_dodge_cancel_on_hit() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	var a := FISTS.light_attack
	_run(sim, a.startup + 1, {0: [_input("light"), null]})
	_check(player.hit_landed, "attack hit")
	_run(sim, 1, {sim.tick: [_input("dodge"), null]})
	_check(player.status == FighterState.Status.ACTION and player.action.kind == ActionData.Kind.DODGE,
		"dodge started during the attack")


func test_no_dodge_cancel_on_whiff() -> void:
	var sim := _make_sim(400)
	var player := sim.fighters[0]
	var a := FISTS.light_attack
	_run(sim, a.startup + 1, {0: [_input("light"), null]})
	_run(sim, 1, {sim.tick: [_input("dodge"), null]})
	_check(player.action == a, "still in the light attack")
	_run(sim, a.total_frames())
	_check(player.status == FighterState.Status.FREE, "buffered dodge expired, fighter is free")


func test_input_buffer_starts_action_when_free() -> void:
	var early := CONFIG.input_buffer_frames_early
	_check(_buffered_press_starts("light", early), "light pressed %d frames early comes out" % early)
	_check(not _buffered_press_starts("light", early + 1), "light pressed %d frames early is dropped" % (early + 1))


func test_dodge_has_longer_buffer() -> void:
	var early := CONFIG.dodge_buffer_frames_early
	_check(early > CONFIG.input_buffer_frames_early, "dodge buffer is longer")
	_check(_buffered_press_starts("dodge", early), "dodge pressed %d frames early comes out" % early)
	_check(not _buffered_press_starts("dodge", early + 1), "dodge pressed %d frames early is dropped" % (early + 1))


## Whiffs a light, presses `button` `frames_early` ticks before the light ends,
## and returns whether that action started on the first free tick.
func _buffered_press_starts(button: String, frames_early: int) -> bool:
	var sim := _make_sim(400)
	var player := sim.fighters[0]
	var first_free := FISTS.light_attack.total_frames()
	_run(sim, first_free + 1, {
		0: [_input("light"), null],
		first_free - frames_early: [_input(button), null],
	})
	return player.status == FighterState.Status.ACTION and player.action_tick == 1


func test_gatling_light_into_medium_on_hit() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	var light := FISTS.light_attack
	var medium := FISTS.medium_attack
	_run(sim, light.startup + 1, {0: [_input("light"), null]})
	var before := player.stamina_milli
	_run(sim, 1, {sim.tick: [_input("medium"), null]})
	_check(player.action == medium, "medium canceled the light during its AF")
	_check(player.chain_length == 2, "chain length is 2")
	_check(before - player.stamina_milli == medium.stamina_cost * 1000 * 120 / 100,
		"gatling attack costs 20% more Stamina")


func test_full_gatling_is_a_true_combo() -> void:
	var sim := _make_sim()
	var dummy := sim.fighters[1]
	var light := FISTS.light_attack
	var medium := FISTS.medium_attack
	var heavy := FISTS.heavy_attack
	var light_hit := light.startup
	var medium_hit := light_hit + 1 + medium.startup
	var heavy_hit := medium_hit + 1 + heavy.startup
	var schedule := {
		0: [_input("light"), null],
		light_hit + 1: [_input("medium"), null],
		medium_hit + 1: [_input("heavy"), null],
	}
	var escaped := false
	for _i in heavy_hit + 1:
		_run(sim, 1, schedule)
		if sim.tick > light_hit and sim.tick <= heavy_hit and dummy.status != FighterState.Status.HITSTUN:
			escaped = true
	_check(not escaped, "dummy stays in hitstun from the light to the heavy")
	_check(dummy.health() == dummy.stats.max_health - light.damage - medium.damage - heavy.damage,
		"all three attacks hit")
	_check(sim.fighters[0].chain_length == 3, "chain length is 3")


func test_gatling_needs_contact() -> void:
	var sim := _make_sim(400)
	var player := sim.fighters[0]
	var light := FISTS.light_attack
	_run(sim, light.startup + 1, {0: [_input("light"), null]})
	_run(sim, 1, {sim.tick: [_input("medium"), null]})
	_check(player.action == light, "no gatling on whiff")


func test_gatling_works_on_block() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	dummy.stats.weapon = FISTS
	var light := FISTS.light_attack
	_run(sim, light.startup + 1, {
		0: [_input("light"), null],
		light.startup - FISTS.defense.startup - 1: [null, _input("defense")],
	})
	_check(dummy.status == FighterState.Status.BLOCKSTUN, "light was parried")
	_run(sim, 1, {sim.tick: [_input("medium"), null]})
	_check(player.action == FISTS.medium_attack, "gatling allowed on block")


func test_gatling_only_goes_up() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	_run(sim, FISTS.light_attack.startup + 1, {0: [_input("light"), null]})
	_run(sim, 1, {sim.tick: [_input("heavy"), null]})
	_check(player.action == FISTS.light_attack, "light can't skip to heavy")


func test_gatling_only_during_active_frames() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	var light := FISTS.light_attack
	# Press medium on the first RF tick, after contact.
	_run(sim, light.startup + light.active, {0: [_input("light"), null]})
	_run(sim, 1, {sim.tick: [_input("medium"), null]})
	_check(player.action == light, "no gatling during RF")


func test_gatling_keeps_first_hit_poise() -> void:
	# A Champion flinches from medium and above.
	var sim := _make_sim(50, FighterStats.Rank.CHAMPION)
	var dummy := sim.fighters[1]
	var light := FISTS.light_attack
	var medium := FISTS.medium_attack
	_run(sim, light.startup + 1, {0: [_input("light"), null]})
	_check(dummy.status == FighterState.Status.FREE, "champion ignores the light")
	_run(sim, medium.startup + 1, {sim.tick: [_input("medium"), null]})
	_check(dummy.health() == dummy.stats.max_health - light.damage - medium.damage, "medium hit")
	_check(dummy.status == FighterState.Status.FREE, "chained medium counts as light: no flinch")

	var fresh := _make_sim(50, FighterStats.Rank.CHAMPION)
	_run(fresh, medium.startup + 1, {0: [_input("medium"), null]})
	_check(fresh.fighters[1].status == FighterState.Status.HITSTUN, "a medium on its own makes a champion flinch")


## Design rule: a whiffed medium or heavy can be punished by the attack one
## strength below after walking in for PUNISH_WALK_TICKS. Lights can't be
## punished at all.
const PUNISH_WALK_TICKS := 8


func test_whiffs_are_punishable_by_previous_strength() -> void:
	_check(_whiff_punish_lands(FISTS.medium_attack, FISTS.light_attack, PUNISH_WALK_TICKS),
		"medium is punishable by light")
	_check(_whiff_punish_lands(FISTS.heavy_attack, FISTS.medium_attack, PUNISH_WALK_TICKS),
		"heavy is punishable by medium")


func test_whiffed_light_is_not_punishable() -> void:
	for walk in PUNISH_WALK_TICKS + 1:
		_check(not _whiff_punish_lands(FISTS.light_attack, FISTS.light_attack, walk),
			"light punished by light after walking %d ticks" % walk)


## Whiffs `move` just out of range; the opponent walks in for `walk` ticks from
## the move's first RF tick, then attacks with `punish`. Returns whether the
## punish hit while the move was still in recovery.
func _whiff_punish_lands(move: ActionData, punish: ActionData, walk: int) -> bool:
	var sim := CombatSim.new(CONFIG)
	var r := PLAYER.body_radius
	var gap := r + move.reach + r + 3
	sim.add_fighter(PLAYER, Vector2i(0, 0), 0)
	sim.add_fighter(PLAYER, Vector2i(gap, 0), 4)
	var attacker := sim.fighters[0]
	var recovery_start := move.startup + move.active
	var schedule := {0: [_input(_button_for(move)), null]}
	for t in walk:
		schedule[recovery_start + t] = [null, _input("", 4)]
	var punish_tick := recovery_start + walk
	schedule[punish_tick] = [null, _input(_button_for(punish), 4)]

	for _i in punish_tick + punish.total_frames():
		var phase_before := attacker.phase()
		for e in _run(sim, 1, schedule):
			if e.type == "hit" and e.attacker == 1:
				return phase_before == FighterState.Phase.RECOVERY
	return false


func test_elite_does_not_flinch_from_light_attack() -> void:
	var sim := _make_sim(50, FighterStats.Rank.ELITE)
	var dummy := sim.fighters[1]
	var a := FISTS.light_attack
	_run(sim, a.startup + 1, {0: [_input("light"), null]})
	_check(dummy.health() == dummy.stats.max_health - a.damage, "elite takes damage")
	_check(dummy.status == FighterState.Status.FREE, "elite does not flinch")


func test_simultaneous_hits_trade() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	var a := FISTS.light_attack
	var strike := DUMMY.weapon.light_attack
	_run(sim, strike.startup + 1, {
		0: [null, _input("light", 4)],
		strike.startup - a.startup: [_input("light"), null],
	})
	_check(player.health() == PLAYER.max_health - strike.damage, "player took the strike")
	_check(dummy.health() == dummy.stats.max_health - a.damage, "dummy took the light attack")


func test_same_inputs_give_same_result() -> void:
	var results: Array[String] = []
	for _run_index in 2:
		var sim := CombatSim.new(CONFIG)
		sim.add_fighter(PLAYER, Vector2i(-120, 0), 0)
		sim.add_fighter(DUMMY, Vector2i(80, 0), 4)
		var rng := RandomNumberGenerator.new()
		rng.seed = 12345
		for _i in 3000:
			var input := SimInput.new()
			input.move_dir = rng.randi_range(-1, 7)
			var roll := rng.randi_range(0, 14)
			input.light_attack = roll == 0
			input.defense = roll == 1
			input.dodge = roll == 2
			input.medium_attack = roll == 3
			input.heavy_attack = roll == 4
			var inputs: Array[SimInput] = [input]
			sim.step(inputs)
		results.append(sim.snapshot())
	_check(results[0] == results[1], "two runs with the same inputs end in the same state")
