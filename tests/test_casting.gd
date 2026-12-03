extends SceneTree
## Headless tests for casting on release and aimed heals (docs/design/roles-and-stats.md rule 6). Run with:
##   godot --headless --path . --script res://tests/test_casting.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const CLERIC: FighterStats = preload("res://data/presets/cleric_penitent_lash.tres")
const HEAL: ActionData = preload("res://data/specials/heal.tres")
const SHARD: ActionData = preload("res://data/specials/lumen_shard.tres")

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	CONFIG.set("stat_rules", StatRules.unboosted())
	var tests: Array[Callable] = [
		test_tap_casts_with_the_same_frames_as_a_press,
		test_hold_aims_and_release_casts_toward_the_aim,
		test_cast_bar_flies_where_the_stick_points_at_the_end,
		test_manual_casting_works_with_combat_options_on,
		test_combo_while_holding_cancels_the_cast,
		test_heal_with_no_direction_lands_on_yourself,
		test_heal_with_a_direction_lands_on_the_ally_that_way,
		test_net_input_carries_holds_and_aim,
		test_cast_indicator_shapes,
		test_press_still_casts_at_once,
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


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


## A caster with `skill` on LB (team 1), allies east and north of it (team 1) and an enemy far south-west (team 2).
func _sim(skill: ActionData) -> CombatSim:
	var caster: FighterStats = CLERIC.duplicate()
	var only: Array[ActionData] = [skill]
	caster.specials = only
	caster.team = 1
	caster.health_regen = false
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(caster, Vector2i(0, 0), 0)
	for at in [Vector2i(120, 0), Vector2i(0, -120)]:
		var ally: FighterStats = PLAYER.duplicate()
		ally.team = 1
		ally.health_regen = false
		sim.add_fighter(ally, at, 0)
	var foe: FighterStats = PLAYER.duplicate()
	foe.team = 2
	sim.add_fighter(foe, Vector2i(-900, 900), 0)
	for f in sim.fighters:
		f.health_milli = f.max_health() * 500
	return sim


func _step(sim: CombatSim, input: SimInput) -> void:
	var inputs: Array[SimInput] = []
	for i in sim.fighters.size():
		inputs.append(input if i == 0 else SimInput.new())
	sim.step(inputs)


func _held(move_dir := Facing.NONE, aim_dir := Facing.NONE) -> SimInput:
	var input := SimInput.new()
	input.special_1_held = true
	input.move_dir = move_dir
	input.aim_dir = aim_dir
	return input


func _hold(sim: CombatSim, ticks: int, move_dir := Facing.NONE, aim_dir := Facing.NONE) -> void:
	for t in ticks:
		_step(sim, _held(move_dir, aim_dir))


## Lets go of the button with the stick on `move_dir`.
func _release(sim: CombatSim, move_dir := Facing.NONE) -> void:
	var input := SimInput.new()
	input.move_dir = move_dir
	_step(sim, input)


func test_tap_casts_with_the_same_frames_as_a_press() -> void:
	var a := _sim(HEAL)
	var press := SimInput.new()
	press.special_1 = true
	_step(a, press)
	var b := _sim(HEAL)
	_hold(b, 3)
	_check(b.fighters[0].action == null, "nothing starts while the button is down")
	_release(b)
	_check(b.fighters[0].action == HEAL, "a tap casts on release")
	_check(a.fighters[0].action == HEAL and a.fighters[0].action_tick == b.fighters[0].action_tick,
		"with the same frames as a press (%d vs %d)" % [a.fighters[0].action_tick, b.fighters[0].action_tick])
	for t in HEAL.startup:
		_step(b, SimInput.new())
	_check(b.fighters[0].phase() == FighterState.Phase.ACTIVE or b.fighters[0].action_tick >= HEAL.startup,
		"its startup counts from the release")


func test_press_still_casts_at_once() -> void:
	var sim := _sim(SHARD)
	var press := SimInput.new()
	press.special_1 = true
	_step(sim, press)
	_check(sim.fighters[0].action == SHARD, "an AI or auto combat press and release in one tick")


func test_hold_aims_and_release_casts_toward_the_aim() -> void:
	var sim := _sim(SHARD)
	_hold(sim, 30, 0, 6)  # walking east, aiming north
	_check(sim.fighters[0].action == null, "holding casts nothing")
	_check(sim.fighters[0].cast_aim == 6, "the aim is kept (%d)" % sim.fighters[0].cast_aim)
	_release(sim, Facing.NONE)
	_check(sim.fighters[0].action == SHARD, "release casts")
	_check(sim.fighters[0].facing == 6, "toward the aim, north (facing %d)" % sim.fighters[0].facing)
	var keeps_walking := _sim(SHARD)
	var x := keeps_walking.fighters[0].pos.x
	_hold(keeps_walking, 20, 0)
	_check(keeps_walking.fighters[0].pos.x > x, "the fighter keeps walking while aiming")


func test_combo_while_holding_cancels_the_cast() -> void:
	var sim := _sim(SHARD)
	_hold(sim, 20, 0)
	var combo := _held(0)
	combo.normal = true
	_step(sim, combo)
	_check(sim.fighters[0].action != null and sim.fighters[0].action != SHARD, "the Combo starts")
	_hold(sim, 2, 0)
	_release(sim, 0)
	_check(sim.fighters[0].action != SHARD, "letting go casts nothing")
	_check(sim.special_cooldown_left(sim.fighters[0], SHARD) == 0, "and costs nothing")


func _cast_heal(dir: int) -> CombatSim:
	var sim := _sim(HEAL)
	_hold(sim, 20, dir)
	_release(sim, dir)
	for t in HEAL.startup + 4:
		_step(sim, SimInput.new())
	return sim


func test_heal_with_no_direction_lands_on_yourself() -> void:
	var sim := _cast_heal(Facing.NONE)
	var half := sim.fighters[1].max_health() * 500
	_check(sim.fighters[0].health_milli > sim.fighters[0].max_health() * 500, "the caster is healed")
	_check(sim.fighters[1].health_milli == half and sim.fighters[2].health_milli == half, "no ally is")


func test_heal_with_a_direction_lands_on_the_ally_that_way() -> void:
	var east := _cast_heal(0)
	var half := east.fighters[1].max_health() * 500
	var mine := east.fighters[0].max_health() * 500
	_check(east.fighters[1].health_milli > half and east.fighters[0].health_milli == mine
		and east.fighters[2].health_milli == half, "east heals the ally to the east only")
	var north := _cast_heal(6)
	_check(north.fighters[2].health_milli > half and north.fighters[1].health_milli == half
		and north.fighters[0].health_milli == mine, "north heals the ally to the north only")
	var west := _cast_heal(4)
	_check(west.fighters[0].health_milli > mine and west.fighters[1].health_milli == half,
		"no ally that way: yourself")


func test_net_input_carries_holds_and_aim() -> void:
	var input := _held(2, 6)
	input.super_held = true
	var back := NetInput.unpack(NetInput.pack(input))
	_check(back.special_1_held and back.super_held and not back.special_2_held, "the held Skills travel")
	_check(back.aim_dir == 6 and back.move_dir == 2, "and the aim, apart from the stick")
	var none := NetInput.unpack(NetInput.pack(SimInput.new()))
	_check(none.aim_dir == Facing.NONE and not none.special_1_held, "no aim, no hold")
	var guess := NetInput.unpack(NetInput.predict(NetInput.pack(input)))
	_check(guess.special_1_held and guess.aim_dir == 6, "a prediction keeps the hold and the aim")
	_check(NetInput.unpack(1 << 5).special_1_held == false, "an old packed input has no hold")


func test_cast_indicator_shapes() -> void:
	var sim := _sim(SHARD)
	_hold(sim, 20, 0, 6)
	var d := CastIndicator.describe(sim, sim.fighters[0], 0)
	_check(CastIndicator.showing(sim, sim.fighters[0], 0), "shows past the tap")
	_check(d.shape == CastIndicator.SHAPE_LINE and d.dir == 6 and d.length > 0, "a projectile is a line north")
	var heal := _sim(HEAL)
	_hold(heal, 20, 0)
	var r := CastIndicator.describe(heal, heal.fighters[0], 0)
	_check(r.shape == CastIndicator.SHAPE_RING and r.target == 1, "an aimed heal rings the ally east")
	var tap := _sim(HEAL)
	_hold(tap, 3, 0)
	_check(not CastIndicator.showing(tap, tap.fighters[0], 0), "a tap shows nothing")


## A cast with a cast bar flies where the stick points when the bar ends, not where it began.
func test_cast_bar_flies_where_the_stick_points_at_the_end() -> void:
	var sim := _sim(SHARD)
	var press := SimInput.new()
	press.special_1 = true
	press.move_dir = 0
	_step(sim, press)
	var turn := SimInput.new()
	turn.move_dir = 6
	for t in 4:
		_step(sim, turn)
	_check(sim.fighters[0].facing == 6, "the stick turns the caster during the cast bar (facing %d)" % sim.fighters[0].facing)


## Combat options on (any kind automated): a held Skill button still casts on release.
func test_manual_casting_works_with_combat_options_on() -> void:
	var sim := _sim(SHARD)
	var held := _held()
	held.auto_flags = AutoFlags.COMBO
	for t in 30:
		_step(sim, held)
	var up := SimInput.new()
	up.auto_flags = AutoFlags.COMBO
	_step(sim, up)
	_check(sim.fighters[0].action == SHARD, "release casts with Combo automated")
	var blocker := _sim(SHARD)
	var d := SimInput.new()
	d.auto_flags = AutoFlags.COMBO
	d.defense_held = true
	_step(blocker, d)
	_check(blocker.fighters[0].defense_held, "Block's hold survives auto combat")
