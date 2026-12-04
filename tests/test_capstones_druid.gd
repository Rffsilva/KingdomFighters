extends SceneTree
## Headless tests for the Druid's two-part hybrid Skills (Rootbreaker, Thornpath Charge, Pack Frenzy: ActionData.part2
## and a trail of another kind) and for the fx keys of its Skill trees (docs/content/skill-tree-capstones-spec.md,
## "Two-part hybrid Skills" and "Druid"). Run with:
##   godot --headless --path . --script res://tests/test_capstones_druid.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const SPECIALS := "res://data/specials/"
const SOUTH := 2  # Facing.from_offset(0, 1), checked in _init

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_part2_has_its_own_stat,
		test_part2_requirements_count,
		test_part2_damage_node_grows_both,
		test_rootbreaker_hits_and_roots,
		test_thornpath_trail_is_magic,
		test_pack_frenzy_bites_every_blow,
		test_taunt,
		test_breaker_and_held_bonus,
		test_spread,
		test_echo,
		test_pounce_and_snap_next,
		test_rehit_ramp,
		test_familiar_boost,
		test_guard,
		test_with_familiar,
		test_form_buffs,
		test_trail_keys,
		test_swarm_keys,
		test_finish_bites,
		test_venom,
		test_every_capstone_changes_its_skill,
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


## The real Skill `id` with `fx` baked in. A Magic Skill gets the Neutral type for the test (it would need a Magic weapon
## in hand to start): it still scales by the Intelligence it requires.
func _skill(id: String, fx: Dictionary = {}) -> ActionData:
	var a := SkillUpgrades.from_fx(load(SPECIALS + id + ".tres"), fx)
	if a.required_class == ActionData.WeaponClass.MAGIC:
		a.required_class = ActionData.WeaponClass.NONE
	return a


## Fighter 0 (team 1, at the origin) has `skill` on Special 1 (and `second` on Special 2) with Strength `str_points` and
## Intelligence `int_points`; every row of `others` is [x px, y px] of an enemy dummy, or [x, y, team]. Real stat rules.
func _world(skill: ActionData, others: Array, str_points := 0, int_points := 0, second: ActionData = null) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.specials = [skill, second]
	player.infinite_specials = true
	player.infinite_dodges = true
	player.team = 1
	player.health_regen = false
	player.strength = str_points
	player.intelligence = int_points
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 4)
	for row in others:
		var stats: FighterStats = DUMMY.duplicate()
		stats.team = row[2] if row.size() > 2 else 2
		stats.health_regen = false
		stats.ai_attack_interval = 0
		sim.add_fighter(stats, Vector2i(row[0], row[1]), 4)
	sim.fighters[0].mana_milli = sim.fighters[0].max_mana() * 1000
	return sim


## One tick: Special 1 pressed at the ticks in `presses`, Special 2 at `second`, the Combo at `normals`, aiming SOUTH.
func _tick(sim: CombatSim, i: int, presses: Array, normals := [], second := []) -> void:
	var p := SimInput.new()
	p.special_1 = presses.has(i)
	p.special_2 = second.has(i)
	p.normal = normals.has(i)
	p.move_dir = SOUTH if presses.has(i) or normals.has(i) or second.has(i) else Facing.NONE
	var inputs: Array[SimInput] = [p]
	for k in sim.fighters.size() - 1:
		inputs.append(SimInput.new())
	sim.step(inputs)


func _play(sim: CombatSim, ticks: int, normals := [], second := [], presses := [0]) -> Array:
	var out := []
	for i in ticks:
		_tick(sim, i, presses, normals, second)
		for e in sim.events:
			var c: Dictionary = e.duplicate()
			c["at"] = i
			out.append(c)
	return out


func _hits_on(events: Array, target: int) -> Array:
	var out := []
	for e in events:
		if e.get("type", "") == "hit" and e.get("attacker", -1) == 0 and e.get("target", -1) == target:
			out.append(int(e.damage))
	return out


func _of_type(events: Array, type: String) -> Array:
	return events.filter(func(e): return e.get("type", "") == type)


func _rooted(f: FighterState) -> bool:
	return f.status_effect != null and f.status_ticks > 0 and f.status_effect.rooted


## The damage (milli) of one hit of `a` with the given stats.
func _damage(a: ActionData, str_points: int, int_points: int) -> int:
	var sim := _world(a, [], str_points, int_points)
	return sim.hit_damage_milli(sim.fighters[0], a, true)


func test_part2_has_its_own_stat() -> void:
	var two := _skill("oak_bash")
	_check(two.part2 != null, "Rootbreaker has a second part")
	var base := _damage(two, 40, 40)
	var more_str := _damage(two, 100, 40)
	var more_int := _damage(two, 40, 100)
	_check(more_str > base, "Strength grows the first part (%d vs %d)" % [more_str, base])
	_check(more_int > base, "Intelligence grows the second part (%d vs %d)" % [more_int, base])
	# The same Skill without its second part is a pure Strength blow: Intelligence changes nothing.
	var pure := two.duplicate()
	pure.part2 = null
	_check(_damage(pure, 40, 100) == _damage(pure, 40, 40), "without the second part Intelligence adds nothing")
	_check(_damage(pure, 40, 40) < base, "the second part adds its damage (%d vs %d)" % [_damage(pure, 40, 40), base])
	# The second part is a hit of its own kind: its damage equals what it would deal as a Skill by itself.
	var alone: ActionData = two.part2.duplicate()
	alone.is_special = true
	var sum := _damage(pure, 40, 40) + _damage(alone, 40, 40)
	_check(absi(sum - base) <= 2, "the two parts add up exactly (%d + %d vs %d)" % [_damage(pure, 40, 40), _damage(alone, 40, 40), base])


func test_part2_requirements_count() -> void:
	var two: ActionData = load(SPECIALS + "oak_bash.tres")
	var names := []
	for pair in two.requirements():
		names.append(pair[0])
	_check(names.has("Str") and names.has("Int"), "Rootbreaker asks Strength and Intelligence (%s)" % [names])
	var weak: FighterStats = PLAYER.duplicate()
	weak.strength = 100
	weak.intelligence = 0
	_check(not two.requirements_met(weak), "no Intelligence: not met")
	weak.intelligence = 100
	_check(two.requirements_met(weak), "both stats: met")
	var charge: ActionData = load(SPECIALS + "bear_form_charge.tres")
	names.clear()
	for pair in charge.requirements():
		names.append(pair[0])
	_check(names.has("Str") and names.has("Int"), "Thornpath Charge asks both through its thorns (%s)" % [names])


func test_part2_damage_node_grows_both() -> void:
	var plain := _skill("oak_bash")
	var more := _skill("oak_bash", {"damage": 50})
	_check(more.damage_percent > plain.damage_percent, "the first part grows")
	_check(more.part2.damage > plain.part2.damage, "the second part grows")
	_check(load(SPECIALS + "oak_bash_roots.tres").damage == plain.part2.damage, "the shared resource is untouched")
	var charge := _skill("bear_form_charge", {"damage": 50})
	_check(charge.trail_action.damage > (load(SPECIALS + "bear_form_charge_tile.tres") as ActionData).damage, "the thorns grow too")


func test_rootbreaker_hits_and_roots() -> void:
	var a := _skill("oak_bash")
	var sim := _world(a, [[0, 50]], 40, 40)
	var events := _play(sim, 60)
	var hits := _hits_on(events, 1)
	_check(hits.size() == 1, "one hit (%s)" % [hits])
	if hits.size() == 1:
		var expect := (sim.hit_damage_milli(sim.fighters[0], a, true) + 500) / 1000
		var got: int = hits[0]
		# the hit is the whole Skill's damage (the dummy has no defense to speak of)
		_check(got > 0 and got <= expect, "the hit carries both parts (%d, Skill says %d)" % [got, expect])
		var pure := a.duplicate()
		pure.part2 = null
		var one := (sim.hit_damage_milli(sim.fighters[0], pure, true) + 500) / 1000
		_check(got > one * 0.9 and expect > one, "and more than the club alone (%d vs %d)" % [got, one])
	_check(sim.fighters[1].status_effect != null and sim.fighters[1].status_effect.rooted, "the roots hold the target")


func test_thornpath_trail_is_magic() -> void:
	var a := _skill("bear_form_charge")
	var sim := _world(a, [[0, 150]], 40, 40)
	var low := _world(a, [[0, 150]], 40, 0)
	var tile: ActionData = a.trail_action
	_check(tile != null and tile.required_class == ActionData.WeaponClass.MAGIC, "the thorns are a Magic part")
	_check(sim.hit_damage_milli(sim.fighters[0], tile, false) > low.hit_damage_milli(low.fighters[0], tile, false),
		"Intelligence grows the thorns")
	_check(sim.hit_damage_milli(sim.fighters[0], a, true) == low.hit_damage_milli(low.fighters[0], a, true),
		"and not the charge")
	var laid := 0
	for i in 80:
		_tick(sim, i, [0])
		laid = maxi(laid, sim.projectiles.size())
	_check(laid >= 2, "the charge lays thorns on its way (%d)" % laid)


func test_pack_frenzy_bites_every_blow() -> void:
	var a := _skill("mauling_frenzy")
	var plain := a.duplicate()
	plain.part2 = null
	plain.next_action = a.next_action.duplicate()
	plain.next_action.part2 = null
	var with := _world(a, [[0, 45]], 40, 40)
	var without := _world(plain, [[0, 45]], 40, 40)
	var ev_with := _hits_on(_play(with, 70), 1)
	var ev_without := _hits_on(_play(without, 70), 1)
	_check(ev_with.size() >= 3 and ev_with.size() == ev_without.size(), "a flurry of blows (%d vs %d)" % [ev_with.size(), ev_without.size()])
	if ev_with.size() >= 3 and ev_with.size() == ev_without.size():
		for k in ev_with.size():
			_check(ev_with[k] > ev_without[k], "blow %d carries a bite (%s vs %s)" % [k, ev_with, ev_without])
	_check(a.next_action != null and a.next_action.part2 != null, "the finishing blow bites too")


func test_runs_are_deterministic() -> void:
	var out := []
	for run in 2:
		var sim := _world(_skill("mauling_frenzy"), [[0, 45]], 40, 40)
		var hits := _hits_on(_play(sim, 70), 1)
		out.append(hits)
	_check(out[0] == out[1], "the same run twice gives the same hits")


func test_taunt() -> void:
	var enemies := [[0, 100]]
	var plain := _world(_skill("wolf_companion"), enemies)
	_play(plain, 260)
	var taunting := _world(_skill("wolf_companion", {"taunt": 5}), enemies)
	_play(taunting, 260)
	_check(plain.fighters[1].taunt_ticks == 0, "without it no taunt")
	_check(taunting.fighters[1].taunt_ticks > 0 and taunting.fighters[1].taunt_by == 0, "the wolf's bite taunts the Druid")
	_check(_skill("primal_roar", {"taunt": 10}).taunt_ticks == 600, "a longer taunt is the longer of the two")


func test_breaker_and_held_bonus() -> void:
	var a := _skill("oak_bash", {"no_roots": true, "held_bonus": 100, "cooldown_cut": 100})
	_check(a.part2 == null and a.hit_status == null and a.cooldown_ticks == 0, "no roots, no second part, no cooldown")
	var plain := _skill("oak_bash", {"no_roots": true})
	var held := _world(a, [[0, 50]], 40, 40)
	held.apply_status(held.fighters[1], load("res://data/statuses/rooted.tres"))
	var free := _world(a, [[0, 50]], 40, 40)
	var hit := _hits_on(_play(held, 60), 1)
	var base := _hits_on(_play(free, 60), 1)
	var one := _hits_on(_play(_world(plain, [[0, 50]], 40, 40), 60), 1)
	_check(hit.size() == 1 and one.size() == 1 and base.size() == 1, "one hit each")
	if hit.size() == 1 and one.size() == 1 and base.size() == 1:
		_check(base[0] == one[0], "on a free enemy the bonus changes nothing (%d vs %d)" % [base[0], one[0]])
		_check(absi(hit[0] - one[0] * 2) <= 2, "twice as hard on a held one (%d vs %d)" % [hit[0], one[0]])


func test_spread() -> void:
	var enemies := [[0, 50], [70, 50], [300, 50]]
	var plain := _world(_skill("oak_bash"), enemies, 40, 40)
	_play(plain, 40)
	_check(not _rooted(plain.fighters[2]), "without it the neighbour is not held")
	var wide := _world(_skill("oak_bash", {"spread": 90}), enemies, 40, 40)
	_play(wide, 40)
	_check(_rooted(wide.fighters[1]) and _rooted(wide.fighters[2]), "the roots spread to the neighbour")
	_check(not _rooted(wide.fighters[3]), "but not past the radius")
	var half := _world(_skill("oak_bash", {"spread": 90, "spread_percent": 50}), enemies, 40, 40)
	_play(half, 40)
	_check(half.fighters[2].status_ticks > 0 and half.fighters[2].status_ticks < half.fighters[1].status_ticks - 10,
		"for half as long (%d vs %d)" % [half.fighters[2].status_ticks, half.fighters[1].status_ticks])


func test_echo() -> void:
	# Overgrowth: weapon hits on the held enemy burst the roots for a share of their damage.
	var enemies := [[0, 50]]
	var echo := _skill("oak_bash", {"echo_seconds": 6, "echo_percent": 150, "echo_need": "rooted"})
	var events := _play(_world(echo, enemies, 40, 40), 140, [40, 70, 100])
	var bursts := _of_type(events, "echo")
	_check(bursts.size() >= 2, "each Combo hit on the held enemy echoes (%d)" % bursts.size())
	var none := _play(_world(_skill("oak_bash"), enemies, 40, 40), 140, [40, 70, 100])
	_check(_of_type(none, "echo").is_empty(), "no echo without the node")
	var wrong := _skill("oak_bash", {"echo_seconds": 6, "echo_percent": 150, "echo_need": "poisoned"})
	_check(_of_type(_play(_world(wrong, enemies, 40, 40), 140, [40, 70, 100]), "echo").is_empty(), "only on a target under the status")
	var once := _skill("oak_bash", {"echo_seconds": 6, "echo_percent": 150, "echo_need": "rooted", "echo_hits": 1})
	_check(_of_type(_play(_world(once, enemies, 40, 40), 140, [40, 70, 100]), "echo").size() == 1, "echo_hits 1 echoes once")
	var timed := _skill("oak_bash", {"echo_seconds": 1, "echo_percent": 150, "echo_need": "rooted"})
	_check(_of_type(_play(_world(timed, enemies, 40, 40), 200, [150]), "echo").is_empty(), "and only while it lasts")
	# Hunter's Snare: the echo is a share of the weapon hit itself.
	var share := _skill("oak_bash", {"echo_seconds": 6, "echo_hit_percent": 30, "echo_need": "rooted"})
	var ev := _play(_world(share, enemies, 40, 40), 100, [40])
	var echoes := _of_type(ev, "echo")
	var combo := _hits_on(ev, 1)
	_check(echoes.size() == 1 and echoes[0].damage > 0, "a share of the hit echoes")
	if echoes.size() == 1 and combo.size() >= 2:
		_check(absi(int(echoes[0].damage) - int(combo[-1]) * 30 / 100) <= 1, "30%% of the Combo hit (%d vs %d)" % [echoes[0].damage, combo[-1]])
	# The echo hurts: the same fight deals more in all (a training dummy would get up again, so the damage is summed).
	var total := func(events: Array) -> int:
		var sum := 0
		for e in events:
			if e.get("type", "") in ["hit", "echo"] and e.get("attacker", -1) == 0:
				sum += int(e.damage)
		return sum
	var with_echo: int = total.call(_play(_world(echo, [[0, 50]], 40, 40), 110, [40, 70, 100]))
	var without: int = total.call(_play(_world(_skill("oak_bash"), [[0, 50]], 40, 40), 110, [40, 70, 100]))
	_check(with_echo > without, "the echo deals damage (%d vs %d)" % [with_echo, without])
	# Hunting Bond and Hornets: a flat bite of the Skill's own damage on every Combo hit.
	var bond := _world(_skill("wolf_companion", {"echo_seconds": 7, "echo_percent": 120}), [[0, 400]], 40, 40)
	_check(_of_type(_play(bond, 200, [100, 130]), "echo").is_empty(), "the bite waits for an enemy to hit (none in reach)")
	var close := _world(_skill("wolf_companion", {"echo_seconds": 7, "echo_percent": 120}), [[0, 40]], 40, 40)
	_check(_of_type(_play(close, 200, [100, 130]), "echo").size() >= 1, "the wolf's bite follows a Combo hit")
	# The thorns' damage stands in for a Skill with no damage of its own (Thorn Burst).
	var burst := _world(_skill("thorn_carpet", {"echo_seconds": 4, "echo_percent": 400, "echo_need": "poisoned", "echo_hits": 1}), [[0, 215]], 40, 40)
	burst.apply_status(burst.fighters[1], load("res://data/statuses/poisoned.tres"))
	var thorn := _of_type(_play(burst, 130, [70, 90]), "echo")
	_check(thorn.size() == 1 and thorn[0].damage > 0, "Thorn Burst bursts once on a poisoned enemy (%s)" % [thorn])


func test_pounce_and_snap_next() -> void:
	var plain := _world(_skill("spear_lunge_beast"), [[0, 60]], 40, 40)
	var pounce := _world(_skill("spear_lunge_beast", {"range": 50, "pass_through": true}), [[0, 60]], 40, 40)
	_play(plain, 60)
	_play(pounce, 60)
	_check(pounce.fighters[0].pos.y > plain.fighters[0].pos.y + 30 * CombatSim.UNITS_PER_PX, "the pounce leaps over and farther (%d vs %d)" % [pounce.fighters[0].pos.y, plain.fighters[0].pos.y])
	# Cat's Grace: the next spell with a cast bar has none.
	var wolf := _skill("wolf_companion")
	var first_shot := func(sim: CombatSim) -> int:
		for i in 200:
			_tick(sim, i, [0], [], [40])
			if not sim.projectiles.is_empty():
				return i
		return 999
	var slow: int = first_shot.call(_world(_skill("spear_lunge_beast"), [[0, 300]], 40, 40, wolf))
	var fast: int = first_shot.call(_world(_skill("spear_lunge_beast", {"snap_next": 6}), [[0, 300]], 40, 40, wolf))
	_check(slow - fast >= 60, "the cast bar is skipped (%d vs %d ticks)" % [fast, slow])
	var spent := _world(_skill("spear_lunge_beast", {"snap_next": 6}), [[0, 300]], 40, 40, wolf)
	_play(spent, 120, [], [40])
	_check(spent.fighters[0].snap_ticks == 0, "using it up spends it")


func test_rehit_ramp() -> void:
	var plain := _world(_skill("mauling_frenzy"), [[0, 45]], 40, 40)
	var ramp := _world(_skill("mauling_frenzy", {"rehit_ramp": 1}), [[0, 45]], 40, 40)
	var a := _hits_on(_play(plain, 70), 1).size()
	var b := _hits_on(_play(ramp, 70), 1).size()
	_check(b > a, "each blow sooner than the last gives more blows (%d vs %d)" % [b, a])
	_check(_skill("mauling_frenzy", {"rehit_ramp": 1}).rehit_ramp == 1 and _skill("oak_bash", {"rehit_ramp": 1}).rehit_ramp == 0,
		"only on a barrage")


func test_familiar_boost() -> void:
	var wolf := _skill("wolf_companion")
	var run := func(roar: ActionData) -> Array:
		var sim := _world(wolf, [[0, 100]], 40, 40, roar)
		return _hits_on(_play(sim, 330, [], [100]), 1)
	var base: Array = run.call(_skill("primal_roar"))
	var up: Array = run.call(_skill("primal_roar", {"familiar_boost": 30, "familiar_boost_seconds": 5}))
	_check(base.size() >= 3 and up.size() >= 3, "the wolf bites (%d, %d)" % [base.size(), up.size()])
	if base.size() >= 3 and up.size() >= 3:
		_check(up[-1] > base[-1], "a bite after the howl is harder (%d vs %d)" % [up[-1], base[-1]])
		_check(up[0] == base[0], "and the first bite, before it, is not")


func test_guard() -> void:
	var a := _skill("swarm_of_wasps", {"guard": 20, "guard_seconds": 4})
	_check(a.self_buff != null and a.self_buff.damage_taken_percent == 80 and a.self_buff.duration == 240, "a 20% cut for 4 seconds")
	_check((load(SPECIALS + "swarm_of_wasps.tres") as ActionData).self_buff == null, "the shared Skill keeps none")
	var sim := _world(a, [[0, 300]], 40, 40)
	var plain := _world(_skill("swarm_of_wasps"), [[0, 300]], 40, 40)
	_play(sim, 110)
	_play(plain, 110)
	_check(sim.fighters[0].buff != null, "the buff is on the Druid")
	_check(sim.after_defense_milli(100000, sim.fighters[0]) < plain.after_defense_milli(100000, plain.fighters[0]) * 85 / 100,
		"and the damage taken is lower")


func test_with_familiar() -> void:
	var a := _skill("mauling_frenzy", {"with_familiar": "wolf", "familiar_seconds": 4})
	_check(a.projectile != null and a.projectile.familiar and a.projectile.lifetime == 240, "wolves for 4 seconds")
	var sim := _world(a, [[0, 200]], 40, 40)
	var spawned := 0
	for i in 40:
		_tick(sim, i, [0])
		spawned = maxi(spawned, sim.projectiles.size())
	_check(spawned >= 1, "the wolf is out (%d)" % spawned)
	var plain := _world(_skill("mauling_frenzy"), [[0, 200]], 40, 40)
	for i in 40:
		_tick(plain, i, [0])
	_check(plain.projectiles.is_empty(), "none without it")
	var bear := _skill("primal_avatar", {"with_familiar": "grizzly", "familiar_seconds": 10})
	_check(bear.projectile != null and bear.projectile.lifetime == 600, "a grizzly for 10 seconds")


func test_form_buffs() -> void:
	var dire := _skill("wolf_form", {"buff_hit_status": "bleeding"})
	var sim := _world(dire, [[0, 40]], 40, 40)
	_play(sim, 120, [60])
	_check(sim.fighters[1].status_effect != null and sim.fighters[1].status_effect.id == &"bleeding", "a Combo hit Bleeds the enemy")
	var spirit := _skill("wolf_form", {"buff_spell_cost": 50})
	var second := _skill("wolf_companion")
	var s2 := _world(spirit, [], 40, 40, second)
	var before := s2.mana_cost_milli(s2.fighters[0], second)
	_play(s2, 40)
	_check(s2.fighters[0].buff != null and s2.mana_cost_milli(s2.fighters[0], second) == before / 2, "Specials cost half while it lasts (%d vs %d)" % [s2.mana_cost_milli(s2.fighters[0], second), before])
	var pack := _skill("wolf_form", {"buff_radius": 300, "buff_ally_half": true})
	var p := _world(pack, [[100, 0, 1]], 40, 40)
	_play(p, 40)
	var mine: int = p.fighters[0].buff.move_speed_percent
	var theirs: int = p.fighters[1].buff.move_speed_percent if p.fighters[1].buff != null else 100
	_check(mine > 100 and theirs == 100 + (mine - 100) / 2, "an ally near gets half the speed (%d vs %d)" % [theirs, mine])


func test_trail_keys() -> void:
	var carpet := _skill("thorn_carpet")
	var wide := _skill("thorn_carpet", {"trail_wider": 60, "trail_lasting": 50})
	_check(wide.trail_action.projectile.radius > carpet.trail_action.projectile.radius and wide.trail_action.projectile.lifetime > carpet.trail_action.projectile.lifetime, "wider and longer")
	_check(wide.trail_action.baked_tile == "trail" and wide.trail_action.baked_from != "", "and named for a replica")
	var rebuilt := SkillUpgrades.from_fx(load(SPECIALS + "thorn_carpet.tres"), wide.baked_fx).trail_action
	_check(rebuilt.projectile.radius == wide.trail_action.projectile.radius, "a replica rebuilds it")
	var hide := _skill("thorn_carpet", {"no_trail": true, "buff": 100, "buff_thorns": "poisoned"})
	_check(hide.trail_action == null and hide.self_buff.thorns_status != null and hide.self_buff.duration == 480, "Thorn Hide: no carpet, thorns on you for 8 seconds")
	var wall := _skill("bear_form_charge", {"trail_lasting": 100, "trail_status": "rooted"})
	_check(wall.trail_action.hit_status.rooted and wall.trail_action.projectile.lifetime == 360, "Thorn Wall roots and lasts twice as long")
	# Blooming Path: thorns laid after enemies were trampled hit harder.
	var enemies := [[0, 40], [0, 90]]
	var most := func(skill: ActionData) -> int:
		var sim := _world(skill, enemies, 40, 40)
		var top := 0
		for i in 80:
			_tick(sim, i, [0])
			for q in sim.projectiles:
				top = maxi(top, q.damage_milli)
		return top
	var base: int = most.call(_skill("bear_form_charge"))
	var grown: int = most.call(_skill("bear_form_charge", {"trail_grow": 25}))
	_check(base > 0 and grown > base, "thorns laid after a trample hit harder (%d vs %d)" % [grown, base])


func test_swarm_keys() -> void:
	var count := func(skill: ActionData) -> int:
		var sim := _world(skill, [[0, 600]], 40, 40)
		var top := 0
		for i in 120:
			_tick(sim, i, [0])
			top = maxi(top, sim.projectiles.size())
		return top
	var five: int = count.call(_skill("swarm_of_wasps"))
	var two: int = count.call(_skill("swarm_of_wasps", {"swarm_count": 2}))
	_check(five > two and two >= 1, "fewer wasps (%d vs %d)" % [two, five])
	# Sent: flies to an enemy 220 px away and stays on it, stinging more than once.
	var stings := func(skill: ActionData) -> int:
		var sim := _world(skill, [[0, 220]], 40, 40)
		return _hits_on(_play(sim, 300), 1).size()
	_check(stings.call(_skill("swarm_of_wasps")) == 0, "the plain swarm never reaches it")
	_check(stings.call(_skill("swarm_of_wasps", {"swarm_sent": true})) >= 2, "the sent swarm stays and stings")


func test_finish_bites() -> void:
	var plain := _skill("mauling_frenzy")
	var alpha := _skill("mauling_frenzy", {"finish_bites": 3})
	_check(alpha.next_action.part2.damage == plain.next_action.part2.damage * 3, "the last blow bites three times")
	_check(alpha.part2.damage == plain.part2.damage, "the others do not")
	_check((load(SPECIALS + "mauling_frenzy_bite.tres") as ActionData).damage == plain.part2.damage, "the shared resource is untouched")


func test_venom() -> void:
	var enemies := [[0, 200]]
	var run := func(skill: ActionData) -> Array:
		var sim := _world(skill, enemies, 40, 40)
		var events := _play(sim, 60)
		var at: int = sim.fighters[1].health_milli
		_play(sim, 300, [], [], [])
		return [_hits_on(events, 1).size(), at - sim.fighters[1].health_milli, sim.fighters[1].venom_ticks]
	var plain: Array = run.call(_skill("bramble_snare"))
	var venom: Array = run.call(_skill("bramble_snare", {"venom": 150, "venom_seconds": 5}))
	_check(plain[0] == 1 and venom[0] == 1, "the snare lands (%s, %s)" % [plain, venom])
	_check(plain[1] == 0, "nothing hurts it afterwards without venom (%s)" % [plain])
	_check(venom[1] > 0, "the venom keeps hurting (%s)" % [venom])


## Every node of the Druid's file changes its Skill in a way the data shows (never a capstone that does nothing).
func test_every_capstone_changes_its_skill() -> void:
	var file := FileAccess.open("res://tools/data/skill_trees/druid.json", FileAccess.READ)
	if file == null:
		_check(false, "tools/data/skill_trees/druid.json exists")
		return
	var json: Dictionary = JSON.parse_string(file.get_as_text())
	_check(json.trees.size() == 17, "12 Specials and 5 Supers (%d)" % json.trees.size())
	for path in json.trees:
		var tree: Dictionary = json.trees[path]
		var skill: ActionData = load(path)
		var plain := SkillUpgrades.from_fx(skill, {})
		var caps := 0
		var plains := 0
		var ranks := 0
		for n in tree.nodes:
			_check(_differs(plain, SkillUpgrades.from_fx(skill, n.fx), 0), "%s / %s changes the Skill" % [path.get_file(), n.id])
			if n.get("capstone", false):
				caps += 1
			else:
				plains += 1
				ranks += int(n.ranks)
		_check(caps == 3 and plains == 4, "%s has 4 plain nodes and 3 capstones (%d, %d)" % [path.get_file(), plains, caps])
		_check(ranks >= (6 if path.contains("/supers/") else 10), "%s has enough ranks (%d)" % [path.get_file(), ranks])


## Whether `b` differs from `a` in a field (looking into the resources, to depth 3).
func _differs(a: Object, b: Object, depth: int) -> bool:
	if a == null or b == null:
		return a != b
	if depth > 3:
		return false
	for name in StateUtil.names_of(a):
		if name in ["baked_fx", "baked_nodes", "baked_from", "baked_tile"]:
			continue
		var x: Variant = a.get(name)
		var y: Variant = b.get(name)
		if x is Resource or y is Resource:
			if x == y:
				continue
			if x is Resource and y is Resource and x.resource_path != "" and x.resource_path == y.resource_path:
				continue
			if _differs(x, y, depth + 1):
				return true
		elif x is Array and y is Array:
			if x.size() != y.size():
				return true
		elif x != y:
			return true
	return false
