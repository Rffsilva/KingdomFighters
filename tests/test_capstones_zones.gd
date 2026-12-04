extends SceneTree
## Headless tests for the shot and zone capstone effects of the Cleric's Skill trees (bundle B2 of
## docs/content/skill-tree-capstones-spec.md): each fx key baked into the real Cleric Skill with
## SkillUpgrades.from_fx and played in the sim. Run with:
##   godot --headless --path . --script res://tests/test_capstones_zones.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const SPECIALS := "res://data/specials/"
const SOUTH := 2  # Facing.from_offset(0, 1), checked in _init

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_shots,
		test_shots_lone_target_keeps_full_damage,
		test_shot_fan,
		test_status_burst,
		test_ally_heal_percent,
		test_zone_heal,
		test_expire_burst_and_status,
		test_zone_seconds,
		test_trail_heal,
		test_charges,
		test_land_burst,
		test_pulses,
		test_after_zone,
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
	if a.trail_action != null:
		a.trail_action.required_class = ActionData.WeaponClass.NONE
	if a.after_zone != null:
		a.after_zone.required_class = ActionData.WeaponClass.NONE
	return a


## Fighter 0 (team 1, at the origin) casts `skill` on Special 1; every row of `others` is [team, x px, y px,
## health percent] (fighter 1 on). Mana is full and counted unless `free` (which also resets every cooldown).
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


## One tick: Special 1 pressed at the ticks in `presses`, aiming SOUTH then.
func _tick(sim: CombatSim, i: int, presses: Array) -> void:
	var p := SimInput.new()
	p.special_1 = presses.has(i)
	p.move_dir = SOUTH if presses.has(i) else Facing.NONE
	var inputs: Array[SimInput] = [p]
	for k in sim.fighters.size() - 1:
		inputs.append(SimInput.new())
	sim.step(inputs)


## Runs `ticks` ticks (Special 1 pressed at tick 0 and at `more`) and returns every event of them, with the tick.
func _play(sim: CombatSim, ticks: int, more: Array = []) -> Array:
	var presses: Array = [0]
	presses.append_array(more)
	var out := []
	for i in ticks:
		_tick(sim, i, presses)
		for e in sim.events:
			var c: Dictionary = e.duplicate()
			c["at"] = i
			out.append(c)
	return out


## The "damage" of every hit of fighter 0 on `target` in `events`, in order.
func _hits_on(events: Array, target: int) -> Array:
	var out := []
	for e in events:
		if e.get("type", "") == "hit" and e.get("attacker", -1) == 0 and e.get("target", -1) == target:
			out.append(int(e.damage))
	return out


## Every heal event on `target`, in order (its amount).
func _heals_on(events: Array, target: int) -> Array:
	var out := []
	for e in events:
		if e.get("type", "") == "heal" and e.get("target", -1) == target:
			out.append(int(e.amount))
	return out


func _first_projectiles(sim: CombatSim, ticks: int) -> Array[ProjectileState]:
	for i in ticks:
		_tick(sim, i, [0])
		if not sim.projectiles.is_empty():
			return sim.projectiles.duplicate()
	return []


func test_shots() -> void:
	var enemies := [[2, 0, 100, 100], [2, 30, 150, 100], [2, -30, 190, 100], [2, 600, 0, 100]]
	var plain := _world(_skill("pillar_of_dawn", {}), enemies)
	var base := _hits_on(_play(plain, 80), 1)
	_check(base.size() == 1 and base[0] > 0, "the plain Pillar hits the nearest enemy once")
	var baseline: int = base[0]
	var three := _skill("pillar_of_dawn", {"shots": 3, "shot_percent": 60})
	_check(three.shots == 3 and three.shot_percent == 60, "shots and shot_percent are baked")
	var sim := _world(three, enemies)
	var events := _play(sim, 80)
	for target in [1, 2, 3]:
		var hits := _hits_on(events, target)
		_check(hits.size() == 1, "enemy %d is hit once (%s)" % [target, hits])
		if hits.size() == 1:
			_check(absi(hits[0] - baseline * 60 / 100) <= 1, "for 60%% of the plain hit (%d vs %d)" % [hits[0], baseline])
	_check(_hits_on(events, 4).is_empty(), "an enemy out of range is not hit")
	var straight := _world(_skill("holy_spark", {"shots": 2, "shot_percent": 60}), [[2, 0, 120, 100], [2, 80, 150, 100]])
	var fired := _first_projectiles(straight, 80)
	_check(fired.size() == 2, "a flying Spark with shots 2 fires two (%d)" % fired.size())
	if fired.size() == 2:
		_check(fired[0].dir != fired[1].dir, "at two different enemies")


func test_shots_lone_target_keeps_full_damage() -> void:
	var plain := _world(_skill("pillar_of_dawn", {}), [[2, 0, 100, 100]])
	var base := _hits_on(_play(plain, 80), 1)
	var sim := _world(_skill("pillar_of_dawn", {"shots": 3, "shot_percent": 60}), [[2, 0, 100, 100]])
	var hits := _hits_on(_play(sim, 80), 1)
	_check(hits.size() == 1 and hits[0] == base[0], "with one enemy the lone pillar keeps its full damage (%s vs %s)" % [hits, base])


func test_shot_fan() -> void:
	var plain := _world(_skill("radiant_lance", {}), [])
	var one := _first_projectiles(plain, 120)
	_check(one.size() == 1, "the plain Lance is one projectile")
	var skill := _skill("radiant_lance", {"shots": 3, "shot_percent": 50, "shot_fan": true})
	var sim := _world(skill, [])
	var fan := _first_projectiles(sim, 120)
	_check(fan.size() == 3, "a fan of three (%d)" % fan.size())
	if fan.size() == 3 and one.size() == 1:
		var dirs := {}
		for p in fan:
			dirs[p.dir if p.dir != Vector2i.ZERO else Facing.VECTORS[p.facing]] = true
			_check(p.damage_milli == one[0].damage_milli * 50 / 100, "each at 50%% of the damage (%d)" % p.damage_milli)
		_check(dirs.size() == 3, "in three different directions")
		var a: Vector2i = fan[1].dir
		var b: Vector2i = fan[2].dir
		_check(a.x * b.x + a.y * b.y < 1000 * 1000 and a.x != b.x, "turned apart")


func test_status_burst() -> void:
	var enemies := [[2, 0, 150, 100], [2, 70, 150, 100], [2, 500, 150, 100]]
	var plain := _world(_skill("holy_spark", {}), enemies)
	plain.apply_status(plain.fighters[1], load("res://data/statuses/burning.tres"))
	var base := _hits_on(_play(plain, 120), 2)
	_check(base.is_empty(), "without Kindle the neighbour is not hit")
	var skill := _skill("holy_spark", {"status_burst": 100})
	var lit := _world(skill, enemies)
	lit.apply_status(lit.fighters[1], load("res://data/statuses/burning.tres"))
	var events := _play(lit, 120)
	var near := _hits_on(events, 2)
	_check(near.size() >= 1 and near[0] > 0, "a hit on a Burning target hits the enemy within 90 px of it (%s)" % [near])
	_check(_hits_on(events, 3).is_empty(), "an enemy farther away is not hit")
	var cold := _world(skill, enemies)
	_check(_hits_on(_play(cold, 120), 2).is_empty(), "a target not yet Burning bursts nothing")


func test_ally_heal_percent() -> void:
	var skill := _skill("pillar_of_dawn", {"ally_heal_percent": 60})
	var enemies := [[2, 0, 150, 100], [1, 30, 150, 10], [1, 400, 150, 10]]
	var sim := _world(skill, enemies)
	var damage := sim.hit_damage_milli(sim.fighters[0], skill, false)
	var before := sim.fighters[2].health_milli
	var far_before := sim.fighters[3].health_milli
	var user_before := sim.fighters[0].health_milli
	for i in 80:
		_tick(sim, i, [0])
	_check(damage > 0, "the pillar has a damage number")
	var got: int = sim.fighters[2].health_milli - before
	_check(got == damage * 60 / 100, "the ally in the pillar is healed 60%% of its damage number, once (%d vs %d)" % [got, damage])
	_check(sim.fighters[3].health_milli == far_before, "an ally far from it is not")
	_check(sim.fighters[0].health_milli == user_before, "nor the user")
	var plain := _world(_skill("pillar_of_dawn", {}), enemies)
	var plain_before := plain.fighters[2].health_milli
	_play(plain, 80)
	_check(plain.fighters[2].health_milli == plain_before, "the plain Pillar heals nobody")


func test_zone_heal() -> void:
	var skill := _skill("consecrate", {"zone_heal": 4})
	_check(skill.projectile.heal_pulse == 4, "zone_heal is baked into the zone")
	var rows := [[1, 50, 0, 50], [2, 0, 60, 100]]
	var sim := _world(skill, rows)
	var ally_before := sim.fighters[1].health_milli
	var user_before := sim.fighters[0].health_milli
	var events := _play(sim, 200)
	_check(sim.fighters[1].health_milli > ally_before, "an ally standing in the zone is healed")
	_check(sim.fighters[0].health_milli > user_before, "and the user")
	_check(_heals_on(events, 1).size() >= 2, "every second (%d pulses)" % _heals_on(events, 1).size())
	var plain := _world(_skill("consecrate", {}), rows)
	var plain_before := plain.fighters[1].health_milli
	_play(plain, 200)
	_check(plain.fighters[1].health_milli == plain_before, "the plain zone heals nobody")


func test_expire_burst_and_status() -> void:
	var skill := _skill("consecrate", {"expire_burst": 150, "expire_status": "rooted", "cooldown": 360})
	_check(skill.expire_burst_percent == 150 and skill.expire_status != null and skill.cooldown_ticks == 360, "baked, with its cooldown")
	var rows := [[2, 0, 60, 100], [2, 600, 0, 100]]
	var plain := _world(_skill("consecrate", {}), rows)
	var plain_events := _play(plain, 320)
	var sim := _world(skill, rows)
	var events := _play(sim, 320)
	var plain_hits := _hits_on(plain_events, 1)
	var hits := _hits_on(events, 1)
	_check(hits.size() == plain_hits.size() + 1, "one more hit than the plain zone when it ends (%d vs %d)" % [hits.size(), plain_hits.size()])
	if hits.size() == plain_hits.size() + 1:
		_check(hits[-1] > plain_hits[0], "bigger than a zone hit (%d vs %d)" % [hits[-1], plain_hits[0]])
	var rooted := events.filter(func(e): return e.get("type", "") == "status" and e.get("target", -1) == 1 and e.get("status", &"") == &"rooted")
	_check(rooted.size() == 1, "the burst Roots (%d)" % rooted.size())
	_check(_hits_on(events, 2).is_empty(), "an enemy outside the zone is untouched")
	var none := plain_events.filter(func(e): return e.get("status", &"") == &"rooted")
	_check(none.is_empty(), "the plain zone never Roots")


func test_zone_seconds() -> void:
	var skill := _skill("pillar_of_dawn", {"zone_seconds": 4})
	_check(skill.zone_seconds == 4 and skill.projectile.lifetime >= 240, "baked: stays four seconds")
	var sim := _world(skill, [[2, 0, 150, 100]])
	var events := _play(sim, 330)
	var hits := _hits_on(events, 1)
	_check(hits.size() == 4, "the pillar hits once a second for four seconds (%s)" % [hits])
	if hits.size() == 4:
		_check(absi(hits[1] - hits[0] * CONFIG.zone_tick_percent / 100) <= 1, "later hits at 30%% (%d vs %d)" % [hits[1], hits[0]])
	var plain := _world(_skill("pillar_of_dawn", {}), [[2, 0, 150, 100]])
	_check(_hits_on(_play(plain, 330), 1).size() == 1, "the plain pillar hits once")


func test_trail_heal() -> void:
	var skill := _skill("lightwing_dash", {"trail_heal": 3})
	_check(skill.trail_action.damage == 0 and skill.trail_action.projectile.heal_pulse == 3, "the trail heals and deals no damage")
	var rows := [[1, 5, 74, 40], [2, 0, 138, 100]]
	var sim := _world(skill, rows)
	var ally_before := sim.fighters[1].health_milli
	var events := _play(sim, 140)
	_check(sim.fighters[1].health_milli > ally_before, "an ally on the trail is mended")
	_check(_hits_on(events, 2).is_empty() and sim.fighters[2].health_milli == sim.fighters[2].max_health() * 1000, "an enemy on it is not hurt")
	var plain := _world(_skill("lightwing_dash", {}), rows)
	var plain_events := _play(plain, 140)
	_check(not _hits_on(plain_events, 2).is_empty(), "the plain trail does hurt it")
	_check(plain.fighters[1].health_milli == ally_before, "and heals nobody")


func test_charges() -> void:
	var skill := _skill("pillar_of_dawn", {"charges": 2})
	var plain := _world(_skill("pillar_of_dawn", {}), [[2, 0, 150, 100]], false)
	for i in 12:
		_tick(plain, i, [0])
	_check(plain.special_cooldown_left(plain.fighters[0], plain.fighters[0].stats.specials[0]) > 0, "the plain Skill waits on its cooldown")
	var sim := _world(skill, [[2, 0, 150, 100]], false)
	var a: ActionData = sim.fighters[0].stats.specials[0]
	for i in 12:
		_tick(sim, i, [0, 70])
	_check(sim.special_cooldown_left(sim.fighters[0], a) == 0, "with 2 charges the first use sets no cooldown")
	for i in range(12, 90):
		_tick(sim, i, [0, 70])
	_check(sim.special_cooldown_left(sim.fighters[0], a) > 250, "the second use inside the window starts it (%d)" % sim.special_cooldown_left(sim.fighters[0], a))
	var lone := _world(skill, [[2, 0, 150, 100]], false)
	for i in 100:
		_tick(lone, i, [0])
	_check(lone.special_cooldown_left(lone.fighters[0], a) == 0, "inside the window it is still ready")
	for i in range(100, 200):
		_tick(lone, i, [0])
	var left := lone.special_cooldown_left(lone.fighters[0], a)
	_check(left > 0 and left < 360, "a window that closes unused starts the cooldown, shorter by the window (%d)" % left)


func test_land_burst() -> void:
	var skill := _skill("lightwing_dash", {"land_burst": 100, "cooldown": 360})
	skill.trail_action = skill.trail_action.duplicate()
	skill.trail_action.damage = 100  # the trail's own 5 is lost in the dummy's armor
	_check(skill.land_burst_percent == 100 and skill.cooldown_ticks == 360, "baked")
	var rows := [[2, 0, 200, 100], [2, 600, 200, 100]]
	var plain_skill := _skill("lightwing_dash", {})
	plain_skill.trail_action = plain_skill.trail_action.duplicate()
	plain_skill.trail_action.damage = 100
	var plain := _world(plain_skill, rows)
	var plain_events := _play(plain, 90)
	_check(_hits_on(plain_events, 1).is_empty(), "the plain Dash hits nobody where it lands")
	var sim := _world(skill, rows)
	var events := _play(sim, 90)
	var hits := _hits_on(events, 1)
	_check(hits.size() == 1 and hits[0] > 0, "the landing hits the enemy near it once (%s)" % [hits])
	_check(sim.fighters[1].pos.y > plain.fighters[1].pos.y, "and knocks it back")
	_check(_hits_on(events, 2).is_empty() and sim.fighters[2].pos == plain.fighters[2].pos, "an enemy farther away is untouched")


func test_pulses() -> void:
	var rows := [[2, 60, 0, 100]]
	var plain := _world(_skill("sacred_heart", {}), rows)
	var plain_events := _play(plain, 620)
	_check(_hits_on(plain_events, 1).size() == 1 and _heals_on(plain_events, 0).size() == 1, "the plain Skill hits and heals once")
	var skill := _skill("sacred_heart", {"pulses": 3, "pulse_percent": 40, "pulse_interval": 120})
	var sim := _world(skill, rows)
	var events := _play(sim, 620)
	var hits := _hits_on(events, 1)
	var heals := _heals_on(events, 0)
	_check(hits.size() == 4, "the cast and three beats hit (%d)" % hits.size())
	_check(heals.size() == 4, "and heal (%d)" % heals.size())
	if hits.size() == 4 and heals.size() == 4:
		_check(absi(hits[1] - hits[0] * 40 / 100) <= 1, "each beat for 40%% of the burst (%d vs %d)" % [hits[1], hits[0]])
		_check(absi(heals[1] - heals[0] * 40 / 100) <= 1, "and of the heal (%d vs %d)" % [heals[1], heals[0]])
	var ats := events.filter(func(e): return e.get("type", "") == "hit" and e.get("target", -1) == 1).map(func(e): return e.at)
	if ats.size() == 4:
		_check(ats[2] - ats[1] == 120 and ats[3] - ats[2] == 120, "every 120 ticks (%s)" % [ats])


func test_after_zone() -> void:
	var skill := _skill("miracle", {"after_zone_heal": 5, "after_zone_seconds": 6})
	_check(skill.after_zone != null and skill.after_zone.projectile.heal_pulse == 5, "baked as a zone")
	var rows := [[1, 60, 0, 10]]
	var plain := _world(_skill("miracle", {}), rows)
	var plain_heals := _heals_on(_play(plain, 600), 1)
	_check(plain_heals.size() == 1, "the plain Miracle heals the ally once (%d)" % plain_heals.size())
	var sim := _world(skill, rows)
	var events := _play(sim, 600)
	var heals := events.filter(func(e): return e.get("type", "") == "heal" and e.get("target", -1) == 1)
	_check(heals.size() >= 6 and heals.size() <= 8, "the zone mends the ally every second for six seconds (%d heals)" % heals.size())
	if not heals.is_empty():
		_check(int(heals[-1].at) < 550, "and then is gone (last at %d)" % int(heals[-1].at))
	_check(sim.projectiles.is_empty(), "no zone is left")


func test_the_fx_are_rebuilt_from_baked_fx() -> void:
	var fx := {"trail_heal": 3, "charges": 2, "land_burst": 100}
	var skill := _skill("lightwing_dash", fx)
	var again := SkillUpgrades.from_fx(load(SPECIALS + "lightwing_dash.tres"), skill.baked_fx)
	_check(again.trail_action.projectile.heal_pulse == 3 and again.charges == 2 and again.land_burst_percent == 100, "a replica gets the same Skill from baked_fx")
	# A zone made at run time travels in a saved state as its Skill and its part.
	var packed := StateCodec.pack({"tile": skill.trail_action, "skill": skill})
	var back: Dictionary = StateCodec.fill(StateCodec.unpack(packed), null, null)
	_check(back.tile is ActionData and back.tile.projectile.heal_pulse == 3 and back.tile.damage == 0, "the trail zone survives StateCodec")
	_check(back.skill is ActionData and back.skill.charges == 2, "and its Skill")
	var after := _skill("miracle", {"after_zone_heal": 5, "after_zone_seconds": 6})
	var back2: Dictionary = StateCodec.fill(StateCodec.unpack(StateCodec.pack({"z": after.after_zone})), null, null)
	_check(back2.z is ActionData and back2.z.projectile.heal_pulse == 5, "so does the left-behind zone")
	_check(StateCodec.unnamed.is_empty(), "nothing is left unnamed (%s)" % [StateCodec.unnamed])


func test_runs_are_deterministic() -> void:
	var fx := {"shots": 3, "shot_percent": 60, "ally_heal_percent": 60, "zone_seconds": 4}
	var rows := [[2, 0, 100, 100], [2, 30, 150, 100], [1, 30, 100, 40], [2, -30, 190, 100]]
	var first := _world(_skill("pillar_of_dawn", fx), rows)
	var second := _world(_skill("pillar_of_dawn", fx), rows)
	for sim in [first, second]:
		_play(sim, 100)
	_check(first.snapshot() == second.snapshot(), "two runs give the same state")
	var saved := first.save_state()
	var at := first.snapshot()
	_play(first, 30)
	first.load_state(saved)
	_check(first.snapshot() == at, "a saved state restores exactly")
