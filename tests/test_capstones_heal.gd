extends SceneTree
## Headless tests for the heal and cost capstone effects of the Cleric's Skill trees (bundle B1 of
## docs/content/skill-tree-capstones-spec.md): each fx key baked into the real Cleric Skill with
## SkillUpgrades.from_fx and played in the sim. Run with:
##   godot --headless --path . --script res://tests/test_capstones_heal.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const SPECIALS := "res://data/specials/"
const SOUTH := 2  # Facing.from_offset(0, 1), checked in _init

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_cooldown_and_cooldown_cut,
		test_mana_add,
		test_heal_range,
		test_heal_radius,
		test_heal_radius_set,
		test_heal_radius_from_area,
		test_heal_chain,
		test_heal_burn,
		test_heal_lowest,
		test_low_heal_bonus,
		test_health_cost_and_heal_others_only,
		test_buff_radius,
		test_buff_thorns,
		test_area_ally_buff,
		test_at_ally,
		test_channel_heal,
		test_the_fx_are_rebuilt_from_baked_fx,
		test_runs_are_deterministic,
	]
	if Facing.from_offset(0, 1) != SOUTH:
		_failures.append("SOUTH is not Facing.from_offset(0, 1)")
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


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


## The real Cleric Skill `id` with `fx` baked in, its weapon class and stat requirements lifted for the test.
func _skill(id: String, fx: Dictionary) -> ActionData:
	var a := SkillUpgrades.from_fx(load(SPECIALS + id + ".tres"), fx)
	a.required_class = ActionData.WeaponClass.NONE
	a.requires_spirit = 0
	return a


## Fighter 0 (team 1, at the origin) casts `skill` on Special 1; every row of `others` is [team, x px, y px,
## health percent] (fighter 1 on). Mana is full and counted unless `free`.
func _world(skill: ActionData, others: Array, free := true) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.specials = [skill, null]
	player.infinite_specials = free
	player.infinite_dodges = true
	player.team = 1
	player.health_regen = false
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 4)
	for row in others:
		var stats: FighterStats = (PLAYER if row[0] == 1 else DUMMY).duplicate()
		stats.team = row[0]
		stats.health_regen = false
		stats.ai_attack_interval = 0
		sim.add_fighter(stats, Vector2i(row[1], row[2]), 4)
		sim.fighters[-1].health_milli = sim.fighters[-1].max_health() * 10 * row[3]
	sim.fighters[0].health_milli = sim.fighters[0].max_health() * 500
	sim.fighters[0].mana_milli = sim.fighters[0].max_mana() * 1000
	return sim


## Runs `ticks` ticks pressing Special 1 on the first (aiming `aim`), `hold_from` on: the button held.
func _run(sim: CombatSim, ticks: int, aim := -1, hold_from := -1, hold_to := 1 << 30) -> void:
	for i in ticks:
		var p := SimInput.new()
		p.special_1 = i == 0
		p.move_dir = aim if i == 0 else Facing.NONE
		p.special_1_held = hold_from >= 0 and i >= hold_from and i < hold_to
		var inputs: Array[SimInput] = [p]
		for k in sim.fighters.size() - 1:
			inputs.append(SimInput.new())
		sim.step(inputs)


## Health every fighter gained (or lost, negative) since `before`.
func _deltas(sim: CombatSim, before: Array) -> Array:
	var out := []
	for k in sim.fighters.size():
		out.append(sim.fighters[k].health_milli - before[k])
	return out


func _health(sim: CombatSim) -> Array:
	return sim.fighters.map(func(f): return f.health_milli)


func _gap(sim: CombatSim) -> int:
	return sim.fighters[0].stats.radius() + PLAYER.radius()


func test_cooldown_and_cooldown_cut() -> void:
	var swift := _skill("mending_light", {"instant": true, "cooldown": 480})
	_check(swift.cooldown_ticks == 480 and swift.cast_shape == ActionData.CastShape.INSTANT, "cooldown 480 is baked")
	var sim := _world(swift, [], false)
	_run(sim, 12)
	_check(sim.special_cooldown_left(sim.fighters[0], swift) > 400, "the Skill waits on its cooldown after it starts")
	var shove := _skill("shove_of_faith", {"cooldown_cut": 50})
	_check(shove.cooldown_ticks == 180, "cooldown_cut 50 halves 360 (%d)" % shove.cooldown_ticks)
	var longer := _skill("shove_of_faith", {"cooldown": 100})
	_check(longer.cooldown_ticks == 360, "cooldown never shortens a longer one")


func test_mana_add() -> void:
	var plain := _skill("mending_light", {})
	var more := _skill("mending_light", {"mana_add": 10})
	_check(more.mana_cost == plain.mana_cost + 10, "mana_add adds a flat cost")
	var a := _world(plain, [], false)
	var b := _world(more, [], false)
	_run(a, 2)
	_run(b, 2)
	_check(a.fighters[0].mana_milli - b.fighters[0].mana_milli == 10000, "the sim charges the 10 Mana more")


func test_heal_range() -> void:
	var far := 330  # edge to edge: past the 260 px reach, inside 260 + 30%
	for percent in [0, 30]:
		var skill := _skill("mending_light", {"heal_range": percent} if percent > 0 else {})
		var sim := _world(skill, [[1, 0, far + _gap(sim_of(skill)), 50]])
		var before := _health(sim)
		_run(sim, 70, SOUTH)
		var healed: int = _deltas(sim, before)[1]
		if percent == 0:
			_check(healed == 0, "an ally out of the aimed reach is not healed")
		else:
			_check(healed > 0, "heal_range 30 reaches the ally 330 px away")


## A throwaway sim to read body radii from.
func sim_of(skill: ActionData) -> CombatSim:
	return _world(skill, [])


func test_heal_radius() -> void:
	for fx in [{}, {"heal_radius": 50}]:
		var sim := _world(_skill("martyrs_stand", fx), [[1, 0, 220, 50]])
		var before := _health(sim)
		_run(sim, 80)
		var healed: int = _deltas(sim, before)[1]
		if fx.is_empty():
			_check(healed == 0, "an ally at 220 px is outside the 170 px party heal")
		else:
			_check(healed > 0, "heal_radius 50 widens it to 255 px")


func test_heal_radius_set() -> void:
	for fx in [{}, {"heal_radius_set": 160}]:
		var skill := _skill("renewing_aura", fx)
		var sim := _world(skill, [[1, 0, 100, 50]])
		var before := _health(sim)
		_run(sim, 80)
		var healed: int = _deltas(sim, before)[1]
		if fx.is_empty():
			_check(skill.heal_radius == 0 and healed == 0, "Renewing Aura heals only its user")
		else:
			_check(skill.heal_radius == 160 and healed > 0, "heal_radius_set gives it a 160 px party heal")


func test_heal_radius_from_area() -> void:
	var skill := _skill("wings_of_mercy", {"heal_radius_from_area": true})
	_check(skill.heal_radius == skill.area_radius and skill.heal_radius > 0, "the party heal covers the hit area")
	var sim := _world(skill, [[1, 0, 60, 50], [1, 0, 400, 50]])
	var before := _health(sim)
	_run(sim, 40)
	var d := _deltas(sim, before)
	_check(d[1] > 0 and d[2] == 0, "an ally under the wings is healed, one far away is not")


func test_heal_chain() -> void:
	var skill := _skill("mending_light", {"heal_chain": 2, "heal_chain_falloff": 30})
	var gap := _gap(sim_of(skill))
	# A (aimed), B 60 px past A, C 60 px past B (nearer each than the caster); D out of everyone's jump range.
	var sim := _world(skill, [[1, 0, 100 + gap, 50], [1, 0, 160 + gap, 50], [1, 0, 220 + gap, 50], [1, 0, 900, 50]])
	var before := _health(sim)
	_run(sim, 70, SOUTH)
	var d := _deltas(sim, before)
	_check(d[1] > 0, "the aimed ally is healed")
	_check(absi(d[2] * 100 - d[1] * 70) <= 200, "the first jump is 30%% weaker (%d vs %d)" % [d[2], d[1]])
	_check(absi(d[3] * 100 - d[1] * 49) <= 200, "the second jump is 30%% weaker again (%d vs %d)" % [d[3], d[1]])
	_check(d[4] == 0, "an ally past the jump range is not reached")
	_check(d[0] == 0, "the caster, who was not aimed at, is not healed")
	var plain := _world(_skill("mending_light", {}), [[1, 0, 100 + gap, 50], [1, 0, 160 + gap, 50]])
	var before2 := _health(plain)
	_run(plain, 70, SOUTH)
	_check(_deltas(plain, before2)[2] == 0, "without the capstone the heal does not jump")


func test_heal_burn() -> void:
	var skill := _skill("mending_light", {"heal_burn": 60})
	var gap := _gap(sim_of(skill))
	# The aimed ally at 100 px; an enemy 60 px beside it, another far away.
	var sim := _world(skill, [[1, 0, 100 + gap, 50], [2, 60, 100 + gap, 100], [2, 600, 100 + gap, 100]])
	var before := _health(sim)
	var hits := 0
	for i in 70:
		_run_tick(sim, i)
		for e in sim.events:
			if e.get("type", "") == "hit" and e.get("target", -1) == 2:
				hits += 1
	var d := _deltas(sim, before)
	_check(hits == 1 and d[2] < 0, "the enemy beside the healed ally is burned once")
	_check(sim.fighters[2].status_effect != null and sim.fighters[2].status_effect.id == &"burning", "and set Burning")
	_check(-d[2] <= d[1] * 60 / 100 + 2000, "for no more than 60%% of the heal (%d vs %d)" % [-d[2], d[1]])
	_check(d[3] == 0, "an enemy beyond 90 px of the healed is untouched")


func _run_tick(sim: CombatSim, i: int, aim := SOUTH) -> void:
	var p := SimInput.new()
	p.special_1 = i == 0
	p.move_dir = aim if i == 0 else Facing.NONE
	var inputs: Array[SimInput] = [p]
	for k in sim.fighters.size() - 1:
		inputs.append(SimInput.new())
	sim.step(inputs)


func test_heal_lowest() -> void:
	var skill := _skill("shove_of_faith", {"heal_lowest": true})
	var sim := _world(skill, [[2, 400, 0, 100], [1, 0, 80, 70], [1, 80, 0, 30]])
	var before := _health(sim)
	_run(sim, 40)
	var d := _deltas(sim, before)
	_check(d[3] > 0 and d[2] == 0 and d[0] == 0, "the most wounded ally gets the heal, not the user or the healthier ally")
	var alone := _world(skill, [[2, 400, 0, 100], [1, 900, 0, 30]])
	var before2 := _health(alone)
	_run(alone, 40)
	var d2 := _deltas(alone, before2)
	_check(d2[0] > 0 and d2[2] == 0, "with nobody in range the user is healed")


func test_low_heal_bonus() -> void:
	var amounts := {}
	for fx in [{}, {"low_heal_bonus": 100}]:
		var sim := _world(_skill("miracle", fx), [[1, 0, 100, 1], [1, 100, 0, 50]])
		var before := _health(sim)
		_run(sim, 60)
		amounts[fx.size()] = _deltas(sim, before)
	_check(amounts[0][1] > 0, "the control heals the wounded ally")
	_check(absi(amounts[1][1] - amounts[0][1] * 2) <= 10, "an ally under 25%% gets twice the heal (%d vs %d)" % [amounts[1][1], amounts[0][1]])
	_check(amounts[1][2] == amounts[0][2], "an ally at 50%% gets the usual heal")


func test_health_cost_and_heal_others_only() -> void:
	var skill := _skill("martyrs_stand", {"health_cost": 15, "heal": 50, "heal_others_only": true})
	_check(skill.mana_cost == 0 and skill.health_cost_percent == 15 and skill.heal_others_only, "Health replaces Mana")
	var sim := _world(skill, [[1, 0, 100, 50]], false)
	var max_health: int = sim.fighters[0].max_health()
	var before := _health(sim)
	var mana: int = sim.fighters[0].mana_milli
	_run(sim, 80)
	var d := _deltas(sim, before)
	_check(d[0] == -max_health * 150, "the caster pays 15%% of max Health (%d)" % d[0])
	_check(d[1] > 0, "the ally is healed")
	_check(sim.fighters[0].mana_milli >= mana, "and no Mana is spent")
	var weak := _world(skill, [], false)
	weak.fighters[0].health_milli = 5000
	_run(weak, 4)
	_check(weak.fighters[0].health_milli == 1000, "the cost never kills: 1 Health is left (%d)" % weak.fighters[0].health_milli)
	var down := _world(skill, [], false)
	down.fighters[0].health_milli = 700
	_run(down, 4)
	_check(down.fighters[0].health_milli == 700, "at under 1 Health the cost takes nothing")


func test_buff_radius() -> void:
	var skill := _skill("renewing_aura", {"buff_radius": 160})
	var sim := _world(skill, [[1, 0, 120, 50], [1, 0, 400, 50]])
	_run(sim, 70)
	_check(sim.fighters[0].buff != null, "the user has the aura")
	_check(sim.fighters[1].buff == sim.fighters[0].buff, "an ally within 160 px has it too")
	_check(sim.fighters[2].buff == null, "an ally farther away does not")


func test_buff_thorns() -> void:
	var skill := _skill("renewing_aura", {"buff_thorns": "burning"})
	_check(skill.self_buff.thorns_status != null and skill.self_buff.thorns_status.id == &"burning", "the buff carries the thorns")
	_check(load(SPECIALS + "renewing_aura_buff.tres").thorns_status == null, "the shared buff file is untouched")
	var sim := _world(skill, [[2, 40, 0, 100]])
	_run(sim, 70)
	for i in 100:
		var d := SimInput.new()
		d.normal = i == 0
		var p := SimInput.new()
		var inputs: Array[SimInput] = [p, d]
		sim.step(inputs)
		if sim.fighters[0].health_milli < sim.fighters[0].max_health() * 500 and sim.fighters[0].health_milli > 0:
			pass
	var burned := sim.fighters[1].status_effect
	_check(burned != null and burned.id == &"burning", "whoever hits the buffed fighter is set Burning")


func test_area_ally_buff() -> void:
	var skill := _skill("wings_of_mercy", {"area_ally_buff": "uplifted"})
	var sim := _world(skill, [[1, 0, 60, 50], [1, 0, 400, 50], [2, 50, 0, 100]])
	var base := sim.move_speed_of(sim.fighters[1])
	_run(sim, 40)
	var up := func(k: int) -> bool:
		return sim.fighters[k].status_effect != null and sim.fighters[k].status_effect.id == &"uplifted"
	_check(up.call(1) and up.call(0), "the ally under the wings and the user are Uplifted")
	_check(not up.call(2) and not up.call(3), "an ally far away and the enemy are not")
	_check(sim.move_speed_of(sim.fighters[1]) == base * 130 / 100, "Uplifted runs 30%% faster (%d vs %d)" % [sim.move_speed_of(sim.fighters[1]), base])


func test_at_ally() -> void:
	var gap := _gap(sim_of(_skill("sacred_heart", {})))
	var damage := {}
	var healed := {}
	for fx in [{}, {"at_ally": true}]:
		var skill := _skill("sacred_heart", fx)
		# The ally 150 px south, the enemy 60 px behind it: out of the caster's own 100 px burst.
		var sim := _world(skill, [[1, 0, 150 + gap, 50], [2, 0, 210 + gap, 100]])
		var before := _health(sim)
		_run(sim, 110, SOUTH)
		var d := _deltas(sim, before)
		damage[fx.size()] = d[2]
		healed[fx.size()] = d[1]
	_check(damage[0] == 0, "without the capstone the burst misses the far enemy")
	_check(damage[1] < 0, "centred on the ally the burst hits the enemy beside them")
	_check(healed[1] > 0, "and the ally is healed")


func test_channel_heal() -> void:
	var skill := _skill("martyrs_stand", {"channel_heal": 40, "channel_mana": 8})
	_check(skill.cast_shape == ActionData.CastShape.CHANNEL, "the Skill becomes a channel")
	# The cast ends at tick 54; the button is held from tick 60 to 270: pulses fall 60 ticks after the cast
	# ends (about ticks 115, 175, 235), then the release ends the channel.
	var run := _channel(skill, 60, 270, -1)
	var heals: Array = run.heals
	_check(heals.size() == 4, "the cast heals once and the channel pulses 3 times (%d heals)" % heals.size())
	if heals.size() >= 2:
		_check(absi(heals[1] * 100 - heals[0] * 40) <= 200, "a pulse heals 40%% of the cast (%d vs %d)" % [heals[1], heals[0]])
	var idle := _channel(skill, -1, 0, 60)
	var held := _channel(skill, 60, 270, 60)
	_check(held.spent - idle.spent == 3 * 8000, "each pulse drains 8 Mana (%d more spent)" % (held.spent - idle.spent))
	_check(_channel(skill, -1, 0, -1).heals.size() == 1, "with the button never held the channel gives no pulse")
	_check(_channel(skill, 60, 2000, -1).heals.size() == 7, "a channel pulses at most 6 times")
	_check(_channel(skill, 60, 2000, 34).heals.size() == 2, "a channel ends on empty Mana")


## Heals the ally (fighter 1, 1% Health) gets in a run where the button is held from tick `from` to `to`, with
## `mana_points` Mana (-1: full), and the Mana spent.
func _channel(skill: ActionData, from: int, to: int, mana_points: int) -> Dictionary:
	var sim := _world(skill, [[1, 0, 100, 1]], false)
	if mana_points >= 0:
		sim.fighters[0].mana_milli = mana_points * 1000
	var start: int = sim.fighters[0].mana_milli
	var heals := []
	for i in 700:
		var p := SimInput.new()
		p.special_1 = i == 0
		p.special_1_held = from >= 0 and i >= from and i < to
		var before: int = sim.fighters[1].health_milli
		var inputs: Array[SimInput] = [p, SimInput.new()]
		sim.step(inputs)
		var gained: int = sim.fighters[1].health_milli - before
		if gained > 0:
			heals.append(gained)
	return {"heals": heals, "spent": start - sim.fighters[0].mana_milli}


func test_the_fx_are_rebuilt_from_baked_fx() -> void:
	var fx := {"heal_chain": 2, "heal_chain_falloff": 30, "mana_add": 10}
	var a := _skill("mending_light", fx)
	var b := SkillUpgrades.from_fx(load(a.baked_from), a.baked_fx.duplicate())
	_check(b.heal_chain == 2 and b.heal_chain_falloff == 30 and b.mana_cost == a.mana_cost, "a replica rebuilds the capstone from baked_fx")


func test_runs_are_deterministic() -> void:
	var fx := {"heal_chain": 2, "heal_chain_falloff": 30, "heal_burn": 60}
	var first := _world(_skill("mending_light", fx), [[1, 0, 100, 50], [1, 0, 250, 50], [2, 60, 100, 100]])
	var second := _world(_skill("mending_light", fx), [[1, 0, 100, 50], [1, 0, 250, 50], [2, 60, 100, 100]])
	for sim in [first, second]:
		_run(sim, 90, SOUTH)
	_check(first.snapshot() == second.snapshot(), "two runs give the same state")
	var saved := first.save_state()
	var at := first.snapshot()
	_run(first, 30)
	first.load_state(saved)
	_check(first.snapshot() == at, "a saved state restores exactly")
