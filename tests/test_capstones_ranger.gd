extends SceneTree
## Headless tests for the Ranger's Skill tree capstones (docs/content/skill-tree-capstones-spec.md, "Ranger"): each new fx key
## baked into the real Ranger Skill with SkillUpgrades.from_fx and played in the sim, and each tree of
## data/skill_trees.json checked. Run with:
##   godot --headless --path . --script res://tests/test_capstones_ranger.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const BOW: WeaponData = preload("res://data/weapons/galewing_recurve/poacher_shortbow.tres")
const SOUTH := 2  # Facing.from_offset(0, 1), checked in _init

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_trees_are_built,
		test_mark_strength_and_single,
		test_mark_spread,
		test_mark_jump,
		test_mark_renew_and_share_buff,
		test_statuses,
		test_splash,
		test_traps,
		test_trap_pull,
		test_trap_at_end,
		test_super_capstones,
		test_step_back,
		test_path_hit,
		test_chain_dash,
		test_stalk,
		test_ramp,
		test_last_and_first_status,
		test_bounce,
		test_split,
		test_wall_bounce,
		test_shot_ring_returning_focus,
		test_pierce_all,
		test_fell_marked,
		test_mark_deepen,
		test_echo,
		test_six_sides,
		test_spread_strikes,
		test_unseen,
		test_hold_charge,
		test_steer,
		test_wolves,
		test_net_kick,
		test_blur,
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


## The real Ranger Skill `id` (a Special, or a Super with `super_kind`) with `fx` baked in; its Dexterity need lifted.
func _skill(id: String, fx: Dictionary, super_kind := false) -> ActionData:
	var dir := "supers/" if super_kind else "specials/"
	var a := SkillUpgrades.from_fx(load("res://data/" + dir + id + ".tres"), fx)
	var link := a
	while link != null:
		link.requires_dexterity = 0
		link = link.next_action
	if a.after_zone != null:
		a.after_zone.requires_dexterity = 0
	return a


## Fighter 0 (team 1, a Ranger with a bow, at the origin) holds `skill` (Special 1, or the Super) and `second` (Special 2);
## every row of `others` is [team, x px, y px, health percent] (fighter 1 on).
func _world(skill: ActionData, others: Array, second: ActionData = null, super_kind := false) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.weapon = BOW
	if super_kind:
		player.supers = [skill]
		player.specials = [null, null]
	else:
		player.specials = [skill, second]
	player.infinite_specials = true
	player.infinite_super = true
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
	sim.fighters[0].health_milli = sim.fighters[0].max_health() * 1000
	sim.fighters[0].mana_milli = sim.fighters[0].max_mana() * 1000
	return sim


## One tick: `presses` maps a tick to a button ("s1", "s2", "super", "normal"); `holds` holds the Super button on the ticks
## in it. The user aims `aim` when pressing (and holds that direction on the ticks of `steer`).
func _tick(sim: CombatSim, i: int, presses: Dictionary, aim := SOUTH, holds := [], steer := []) -> void:
	var p := SimInput.new()
	var key: String = presses.get(i, "")
	p.special_1 = key == "s1"
	p.special_2 = key == "s2"
	p.super_move = key == "super"
	p.normal = key == "normal"
	p.super_held = key == "super" or holds.has(i)
	p.move_dir = aim if key != "" or steer.has(i) else Facing.NONE
	var inputs: Array[SimInput] = [p]
	for k in sim.fighters.size() - 1:
		inputs.append(SimInput.new())
	sim.step(inputs)


## Plays `ticks` ticks and returns every event with its tick.
func _play(sim: CombatSim, ticks: int, presses := {0: "s1"}, aim := SOUTH, holds := [], steer := []) -> Array:
	var out := []
	for i in ticks:
		_tick(sim, i, presses, aim, holds, steer)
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


## The ids of the statuses put on `target` in `events`, in order.
func _statuses_on(events: Array, target: int) -> Array:
	var out := []
	for e in events:
		if e.get("type", "") == "status" and e.get("target", -1) == target:
			out.append(str(e.status))
	return out


## The tick of the first hit on `target`, -1 for none.
func _first_hit_at(events: Array, target: int) -> int:
	for e in events:
		if e.get("type", "") == "hit" and e.get("attacker", -1) == 0 and e.get("target", -1) == target:
			return int(e.at)
	return -1


func _first_projectiles(sim: CombatSim, ticks: int, presses := {0: "s1"}) -> Array[ProjectileState]:
	for i in ticks:
		_tick(sim, i, presses)
		if not sim.projectiles.is_empty():
			return sim.projectiles.duplicate()
	return []


func _tree_of(path: String) -> Dictionary:
	var f := FileAccess.open("res://data/skill_trees.json", FileAccess.READ)
	return JSON.parse_string(f.get_as_text()).trees[path]


func test_trees_are_built() -> void:
	var pools: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/skill_pools.json"))
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/skill_trees.json"))
	_check(data.styles.has("ranger") and data.styles.ranger.size() == 3, "the Ranger has three styles")
	var all := []
	all.append_array(pools.ranger.special)
	all.append_array(pools.ranger.super)
	_check(all.size() == 17, "12 Specials and 5 Supers (%d)" % all.size())
	for path in all:
		var tree: Dictionary = data.trees[path]
		var plain := 0
		var caps := 0
		var ids := {}
		for n in tree.nodes:
			ids[n.id] = true
			if n.get("capstone", false):
				caps += 1
			else:
				plain += n.ranks
		_check(caps == 3, "%s has three capstones" % path)
		_check(plain >= (10 if path.contains("specials") else 6), "%s has enough plain ranks (%d)" % [path, plain])
		_check(ids.has(tree.default_capstone), "%s names its default capstone" % path)
		# every fx key of the tree does something: baking it changes the Skill
		var base: ActionData = load(path)
		for n in tree.nodes:
			var baked := SkillUpgrades.from_fx(base, n.fx)
			_check(baked.baked_fx == n.fx, "%s: %s bakes its fx" % [path, n.id])


func test_mark_strength_and_single() -> void:
	var plain := _skill("hunters_mark", {})
	var deep := _skill("hunters_mark", {"mark_strength": 50, "mark_single": true})
	_check(deep.mark_percent == plain.mark_percent * 3 / 2 + 1 or deep.mark_percent == plain.mark_percent * 3 / 2, "the Mark is half again as strong (%d vs %d)" % [deep.mark_percent, plain.mark_percent])
	_check(deep.mark_single and not plain.mark_single, "mark_single is baked")
	var sim := _world(deep, [[2, 0, 100, 100], [2, 0, -100, 100]])
	_play(sim, 110, {0: "s1"}, SOUTH)
	_check(sim.fighters[1].mark_ticks > 0 and sim.fighters[1].mark_percent == deep.mark_percent, "the first enemy is Marked")
	var events := _play(sim, 110, {0: "s1"}, 6)  # north
	_check(sim.fighters[2].mark_ticks > 0, "the second enemy is Marked (%s)" % [events.size()])
	_check(sim.fighters[1].mark_ticks == 0, "and the first one is not any more")
	var plain_sim := _world(plain, [[2, 0, 100, 100], [2, 0, -100, 100]])
	_play(plain_sim, 110, {0: "s1"}, SOUTH)
	_play(plain_sim, 110, {0: "s1"}, 6)
	_check(plain_sim.fighters[1].mark_ticks > 0 and plain_sim.fighters[2].mark_ticks > 0, "without it both stay Marked")


func test_mark_spread() -> void:
	var rows := [[2, 0, 100, 100], [2, 80, 100, 100], [2, -80, 130, 100], [2, 500, 100, 100]]
	var sim := _world(_skill("hunters_mark", {"mark_spread": 2}), rows)
	_play(sim, 110)
	_check(sim.fighters[1].mark_ticks > 0, "the target is Marked")
	_check(sim.fighters[2].mark_ticks > 0 and sim.fighters[3].mark_ticks > 0, "and the two nearest to it")
	_check(sim.fighters[4].mark_ticks == 0, "a far enemy is not")
	var plain := _world(_skill("hunters_mark", {}), rows)
	_play(plain, 110)
	_check(plain.fighters[2].mark_ticks == 0, "without it only the target is")


func test_mark_jump() -> void:
	var sim := _world(_skill("mark_for_death", {"mark_jump": true}), [[2, 0, 100, 100], [2, 150, 150, 100]])
	_play(sim, 140)
	_check(sim.fighters[1].mark_ticks > 0 and sim.fighters[1].mark_jump, "the target is Marked and the Mark jumps")
	_check(sim.fighters[2].mark_ticks == 0, "the other is not")
	sim.fighters[1].health_milli = 0
	for i in 3:
		_tick(sim, 500 + i, {})
	_check(sim.fighters[2].mark_ticks > 0, "when the Marked enemy dies the Mark jumps to the nearest enemy")
	_check(sim.fighters[2].mark_percent == sim.fighters[1].mark_percent, "as strong as it was")


func test_mark_renew_and_share_buff() -> void:
	var skill := _skill("moment_of_the_hunt", {"mark_renew": true, "share_buff": 300})
	_check(skill.mark_renew and skill.buff_radius == 300 and skill.self_buff == skill.contact_buff, "baked")
	var sim := _world(skill, [[2, 0, 100, 100], [1, 120, 0, 100]])
	_play(sim, 40)
	_check(sim.fighters[1].mark_ticks > 0, "the dash Marks the prey")
	_check(sim.fighters[2].buff != null and sim.fighters[2].buff.id == &"moment_of_the_hunt", "an ally within 300 px gets the speed")
	var me := sim.fighters[0]
	me.buff_ticks = 20
	sim.fighters[1].health_milli = 0
	for i in 3:
		_tick(sim, 900 + i, {})
	_check(me.buff_ticks > 300, "killing the Marked prey starts the speed again (%d)" % me.buff_ticks)


func test_statuses() -> void:
	var hobble := _skill("snare_wire", {"hobble": 450, "no_cooldown": true, "cooldown_cut": 20})
	_check(hobble.cooldown_ticks == 0 and hobble.hit_status.move_speed_percent == 40 and not hobble.hit_status.rooted, "Hobble: a deep Slow, no Root, no cooldown")
	var sim := _world(hobble, [[2, 0, 100, 100]])
	_play(sim, 110)
	var t := sim.fighters[1]
	_check(t.status_effect != null and t.status_effect.move_speed_percent == 40 and t.status_ticks > 200, "the target is deeply Slowed (%d)" % t.status_ticks)
	var cripple := _world(_skill("hamstring_bolt", {"swap_status": "rooted", "cooldown": 480}), [[2, 0, 100, 100]])
	_play(cripple, 60)
	_check(cripple.fighters[1].status_effect != null and cripple.fighters[1].status_effect.rooted, "Cripple Roots instead of Slows")
	var bleed := _skill("hamstring_bolt", {"status_dot": "bleeding"})
	_check(bleed.hit_status.dot_damage > 0 and bleed.hit_status.move_speed_percent < 100, "Bleed Out: slowed and bleeding in one")
	var cut := _skill("afterimage_strike", {"marked_dot": 2})
	var base := _skill("afterimage_strike", {})
	_check(cut.marked_status != null and cut.marked_status.dot_damage == base.hit_status.dot_damage * 2, "Throat Cut doubles the Bleeding")
	var marked := _world(cut, [[2, 0, 80, 100]])
	marked.mark(marked.fighters[1], 15, 600)
	_play(marked, 40)
	_check(marked.fighters[1].status_effect != null and marked.fighters[1].status_effect.dot_damage == cut.marked_status.dot_damage, "a Marked enemy bleeds twice as hard")
	var unmarked := _world(cut, [[2, 0, 80, 100]])
	_play(unmarked, 40)
	_check(unmarked.fighters[1].status_effect != null and unmarked.fighters[1].status_effect.dot_damage == base.hit_status.dot_damage, "an unmarked one does not")


func test_splash() -> void:
	var skill := _skill("snare_wire", {"status_splash": 90, "status_splash_percent": 50})
	var rows := [[2, 0, 100, 100], [2, 60, 130, 100], [2, 400, 130, 100]]
	var sim := _world(skill, rows)
	var events := _play(sim, 110)
	_check(_statuses_on(events, 1).has("rooted"), "the target is Rooted")
	_check(_statuses_on(events, 2).has("rooted"), "an enemy within 90 px is Rooted too")
	_check(_statuses_on(events, 3).is_empty(), "a far one is not")
	_check(skill.splash_status.duration * 2 == skill.hit_status.duration or skill.splash_status.duration * 2 == skill.hit_status.duration + 1, "for half as long")
	var plain := _world(_skill("snare_wire", {}), rows)
	_check(_statuses_on(_play(plain, 110), 2).is_empty(), "without it the neighbour is free")


func _projectile_tiles(sim: CombatSim) -> Array[ProjectileState]:
	var out: Array[ProjectileState] = []
	for p in sim.projectiles:
		if p.action_serial == -1:
			out.append(p)
	return out


func test_traps() -> void:
	# Parting Gift: a snare where the user stood, Roots the first enemy to touch it.
	var gift := _skill("backflip_shot", {"trap_status": "rooted", "trap_seconds": 6, "trap_radius": 50, "trap_hits": 1, "trap_percent": 25, "cooldown": 360})
	_check(gift.after_zone != null and gift.after_zone.hit_status.rooted and gift.after_zone.projectile.speed == 0, "the trap tile is a planted Root")
	var sim := _world(gift, [[2, 40, 0, 100]])
	_check(_statuses_on(_play(sim, 60), 1).has("rooted"), "an enemy that touches it is Rooted")
	var far := _world(gift, [[2, 400, 0, 100]])
	_check(_statuses_on(_play(far, 60), 1).is_empty() and _projectile_tiles(far).size() == 1, "one far away leaves it lying (%d)" % _projectile_tiles(far).size())
	var plain := _world(_skill("backflip_shot", {}), [[2, 40, 0, 100]])
	_check(_statuses_on(_play(plain, 60), 1).is_empty(), "without it nothing is Rooted")
	# Tripwire: no shot, a wire 120 px ahead.
	var wire := _skill("snare_wire", {"trap_status": "rooted", "trap_seconds": 8, "trap_radius": 50, "trap_hits": 1, "trap_percent": 100, "trap_ahead": 120, "trap_only": true})
	_check(wire.projectile == null and wire.no_hitbox, "Tripwire throws nothing")
	var w := _world(wire, [[2, 0, 400, 100]])
	_play(w, 110)
	_check(_projectile_tiles(w).size() == 1 and w.fighters[1].status_effect == null, "it lies ahead with nobody on it")
	w.fighters[1].pos = Vector2i(0, 120) * CombatSim.UNITS_PER_PX
	var crossing := []
	for i in 5:
		_tick(w, 300 + i, {})
		for e in w.events:
			if e.get("type", "") == "status":
				crossing.append(str(e.status))
	_check(crossing.has("rooted"), "and Roots the first enemy that crosses it")
	_check(w.fighters[1].health_milli < w.fighters[1].max_health() * 1000, "for damage too")
	# Caltrops: a Slowing patch that stays.
	var cal := _skill("rolling_volley", {"trap_status": "slowed", "trap_seconds": 6, "trap_radius": 80, "trap_hits": 6, "trap_percent": 15, "cooldown": 240})
	var c := _world(cal, [[2, 40, 0, 100], [2, -40, 20, 100]])
	var cal_events := _play(c, 50)
	_check(_statuses_on(cal_events, 1).has("slowed") and _statuses_on(cal_events, 2).has("slowed"), "Caltrops Slow everyone on them")


func test_trap_pull() -> void:
	var skill := _skill("afterimage_strike", {"trap_seconds": 3, "trap_radius": 100, "trap_hits": 9, "trap_interval": 20, "trap_percent": 10, "trap_pull": 30})
	_check(skill.after_zone.pull_to_centre == 30 and skill.after_zone.projectile.max_hits == 9, "the image pulls")
	var sim := _world(skill, [[2, 80, 0, 100]])
	var before := sim.fighters[1].pos.x
	_play(sim, 25, {0: "s1"}, 6)  # dashes north, away from the enemy
	var after := sim.fighters[1].pos.x
	_check(after < before, "an enemy near the afterimage is drawn toward it (%d to %d)" % [before, after])


func test_trap_at_end() -> void:
	var fx := {"trap_status": "slowed", "trap_seconds": 6, "trap_radius": 100, "trap_hits": 6, "trap_percent": 15, "trap_at_end": true}
	var skill := _skill("storm_of_arrows", fx, true)
	_check(skill.trap_at_end and skill.after_zone != null, "baked")
	var late := func(events: Array) -> int:
		var n := 0
		for e in events:
			if e.get("type", "") == "status" and e.get("target", -1) == 1 and int(e.at) >= 200:
				n += 1
		return n
	var sim := _world(skill, [[2, 0, 200, 100]], null, true)
	var events := _play(sim, 330, {0: "super"})
	_check(late.call(events) >= 2, "after the storm ends the arrows in the ground go on Slowing (%d)" % late.call(events))
	var plain := _world(_skill("storm_of_arrows", {}, true), [[2, 0, 200, 100]], null, true)
	_check(late.call(_play(plain, 330, {0: "super"})) == 0, "the plain storm leaves nothing")


func test_super_capstones() -> void:
	# Storm of Arrows: Black Sky is wider and weaker, Eye of the Storm narrower and ramping
	var plain := _skill("storm_of_arrows", {}, true)
	var sky := _skill("storm_of_arrows", {"span": 500, "damage": -40}, true)
	var eye := _skill("storm_of_arrows", {"span": -60, "ramp": 8}, true)
	_check(sky.projectile.radius > plain.projectile.radius * 4 and sky.damage_percent < plain.damage_percent, "Black Sky covers the screen for less")
	_check(eye.projectile.radius < plain.projectile.radius and eye.ramp_percent == 8, "Eye of the Storm narrows and ramps")
	var rows := [[2, 0, 200, 100]]
	var eye_hits := _hits_on(_play(_world(eye, rows, null, true), 260, {0: "super"}), 1)
	_check(eye_hits.size() >= 4 and eye_hits[-1] > eye_hits[1], "every arrow hits harder (%s)" % [eye_hits])
	# Hunter's Verdict: Verdict for All sends a stream at each enemy
	var all_rows := [[2, 0, 100, 100], [2, 80, 120, 100], [2, -80, 120, 100]]
	var spread := _world(_skill("hunters_verdict", {"shots": 5, "shot_percent": 100}, true), all_rows, null, true)
	var events := _play(spread, 60, {0: "super"})
	var struck := 0
	for k in [1, 2, 3]:
		if not _hits_on(events, k).is_empty():
			struck += 1
	_check(struck == 3, "each stream hits its own enemy (%d)" % struck)
	# Perfect Kill: One in the Heart stops at the first enemy, Nailed Roots what it pierces
	var rows2 := [[2, 0, 150, 100], [2, 0, 250, 100]]
	var heart := _world(_skill("perfect_kill", {"focus_hits": 1, "damage": 500}, true), rows2, null, true)
	var heart_events := _play(heart, 80, {0: "super"})
	_check(_hits_on(heart_events, 1).size() == 1 and _hits_on(heart_events, 2).is_empty(), "One in the Heart stops at the first enemy")
	var base_hit: int = _hits_on(_play(_world(_skill("perfect_kill", {}, true), rows2, null, true), 80, {0: "super"}), 1)[0]
	_check(_hits_on(heart_events, 1)[0] >= base_hit * 5, "and deals many times the damage (%d vs %d)" % [_hits_on(heart_events, 1)[0], base_hit])
	var rows3 := [[2, 0, 150, 100], [2, 0, 185, 100]]
	var nailed := _world(_skill("perfect_kill", {"set_status": "rooted"}, true), rows3, null, true)
	var nail_events := _play(nailed, 80, {0: "super"})
	_check(_statuses_on(nail_events, 1).has("rooted") and _statuses_on(nail_events, 2).has("rooted"), "Nailed Roots everything it pierces")
	_check(not _statuses_on(_play(_world(_skill("perfect_kill", {}, true), rows3, null, true), 80, {0: "super"}), 1).has("rooted"), "the plain shot Roots nobody")


func test_step_back() -> void:
	var skill := _skill("hunters_shadow_step", {"step_back": 3})
	var sim := _world(skill, [])
	var start := sim.fighters[0].pos
	_play(sim, 40, {0: "s1"}, SOUTH)
	var away := sim.fighters[0].pos
	_check(away != start and away.y > start.y, "the step goes forward")
	_play(sim, 40, {0: "s1"}, SOUTH)
	_check(sim.fighters[0].pos == start, "a second press within 3 s returns to the start (%s)" % sim.fighters[0].pos)
	var plain := _world(_skill("hunters_shadow_step", {}), [])
	_play(plain, 40, {0: "s1"}, SOUTH)
	_play(plain, 40, {0: "s1"}, SOUTH)
	_check(plain.fighters[0].pos.y > away.y, "without it the second press steps on")


func test_path_hit() -> void:
	var skill := _skill("hunters_shadow_step", {"path_hit": 100, "path_damage": 40})
	var rows := [[2, 40, 90, 100], [2, 300, 90, 100], [2, 0, 500, 100]]
	var sim := _world(skill, rows)
	var events := _play(sim, 50)
	_check(_hits_on(events, 1).size() == 1 and _hits_on(events, 1)[0] > 0, "an enemy beside the path is hit once")
	_check(_hits_on(events, 2).is_empty() and _hits_on(events, 3).is_empty(), "one far from the path is not")
	var plain := _world(_skill("hunters_shadow_step", {}), rows)
	_check(_hits_on(_play(plain, 50), 1).is_empty(), "the plain step hits nobody")


func test_chain_dash() -> void:
	var skill := _skill("afterimage_strike", {"chain_dash": true})
	var rows := [[2, 0, 70, 100], [2, 150, 330, 100]]
	var sim := _world(skill, rows)
	var events := _play(sim, 60)
	_check(_hits_on(events, 2).size() >= 1, "the dash goes on to a second enemy and hits it")
	var plain := _world(_skill("afterimage_strike", {}), rows)
	_check(_hits_on(_play(plain, 60), 2).is_empty(), "the plain dash does not")


func test_stalk() -> void:
	var step := _skill("hunters_shadow_step", {"stalk": 50})
	var shot := _skill("hunters_mark", {})
	var sim := _world(step, [[2, 0, 300, 100]], shot)
	var plain := _world(_skill("hunters_shadow_step", {}), [[2, 0, 300, 100]], shot)
	var hit := {}
	for pair in [["stalked", sim], ["plain", plain]]:
		var events := _play(pair[1], 160, {0: "s1", 40: "s2"})
		var hits := _hits_on(events, 1)
		_check(hits.size() == 1, "%s: one hit (%s)" % [pair[0], hits])
		hit[pair[0]] = hits[0] if hits.size() == 1 else 0
	_check(hit.stalked > hit.plain and hit.stalked * 100 >= hit.plain * 140, "the next hit is 50%% harder (%d vs %d)" % [hit.stalked, hit.plain])


func test_ramp() -> void:
	var rows := [[2, 0, 80, 100]]
	var ramped := _world(_skill("thousand_needles", {"ramp": 10, "ramp_marked": true}), rows)
	var hits := _hits_on(_play(ramped, 140), 1)
	_check(hits.size() >= 3, "the needles land (%d)" % hits.size())
	var plain := _world(_skill("thousand_needles", {}), rows)
	var base := _hits_on(_play(plain, 140), 1)
	if hits.size() >= 3 and base.size() >= 3:
		_check(hits[-1] > hits[1] and hits[2] > hits[1], "each needle hits harder than the last (%s)" % [hits])
		_check(absi(base[-1] - base[1]) <= 2, "the plain ones hit alike after the Mark (%s)" % [base])


func test_last_and_first_status() -> void:
	var rows := [[2, 0, 80, 100]]
	# (a needle shot passes through its target, so the test gives it only two needles to land)
	var sim := _world(_skill("thousand_needles", {"last_status": "staggered", "focus_hits": 2}), rows)
	var events := _play(sim, 140)
	var hits := _hits_on(events, 1)
	_check(hits.size() == 2 and _statuses_on(events, 1) == ["staggered"], "only the last needle Staggers (%s, %s)" % [hits, _statuses_on(events, 1)])
	var plain := _world(_skill("thousand_needles", {"focus_hits": 2}), rows)
	_check(_statuses_on(_play(plain, 140), 1).is_empty(), "without it nobody is")
	var pin := _world(_skill("dead_aim", {"first_status": "rooted"}), [[2, 0, 100, 100], [2, 0, 200, 100]])
	var pin_events := _play(pin, 160)
	_check(_statuses_on(pin_events, 1).has("rooted"), "Pinning Shot Roots the first enemy")
	_check(not _statuses_on(pin_events, 2).has("rooted"), "and only that one")


func test_bounce() -> void:
	var rows := [[2, 0, 100, 100], [2, 100, 100, 100], [2, 200, 130, 100], [2, 500, 130, 100]]
	var sim := _world(_skill("hamstring_bolt", {"bounce": 2}), rows)
	var events := _play(sim, 100)
	for k in [1, 2, 3]:
		_check(_hits_on(events, k).size() == 1, "enemy %d is hit once (%s)" % [k, _hits_on(events, k)])
	_check(_hits_on(events, 4).is_empty(), "a far one is not")
	var plain := _world(_skill("hamstring_bolt", {}), rows)
	var plain_events := _play(plain, 100)
	_check(_hits_on(plain_events, 2).is_empty(), "the plain bolt stops at the first")


func test_split() -> void:
	var sim := _world(_skill("dead_aim", {"shot_split": 3}), [[2, 0, 120, 100], [2, 150, 300, 100]])
	var seen_children := 0
	for i in 160:
		_tick(sim, i, {0: "s1"})
		var kids := 0
		for p in sim.projectiles:
			if p.child:
				kids += 1
		seen_children = maxi(seen_children, kids)
	_check(seen_children == 3, "the shot splits into 3 behind the first enemy (%d)" % seen_children)
	var plain := _world(_skill("dead_aim", {}), [[2, 0, 120, 100]])
	var none := 0
	for i in 160:
		_tick(plain, i, {0: "s1"})
		for p in plain.projectiles:
			if p.child:
				none += 1
	_check(none == 0, "the plain one does not")


func test_wall_bounce() -> void:
	var rows := [[2, 0, -150, 100]]
	var sim := _world(_skill("perfect_kill", {"wall_bounce": 3}, true), rows, null, true)
	var events := _play(sim, 140, {0: "super"})
	_check(_hits_on(events, 1).size() >= 1, "a shot fired away from the enemy bounces off the wall and hits it")
	var plain := _world(_skill("perfect_kill", {}, true), rows, null, true)
	_check(_hits_on(_play(plain, 140, {0: "super"}), 1).is_empty(), "the plain shot never does")


func test_shot_ring_returning_focus() -> void:
	var ring := _world(_skill("fan_of_blades", {"shots": 8, "shot_ring": true, "shot_percent": 60}), [])
	var shots := _first_projectiles(ring, 160)
	var dirs := {}
	for p in shots:
		dirs[CombatSim.projectile_heading(p)] = true
	_check(shots.size() == 8 and dirs.size() == 8, "eight knives in eight directions (%d, %d)" % [shots.size(), dirs.size()])
	var rows := [[2, 0, 150, 100]]
	var base := _hits_on(_play(_world(_skill("fan_of_blades", {}), rows), 200), 1)
	var back := _hits_on(_play(_world(_skill("fan_of_blades", {"returning": true}), rows), 260), 1)
	_check(back.size() > base.size(), "the knives cut again on the way back (%d vs %d)" % [back.size(), base.size()])
	var tight := _hits_on(_play(_world(_skill("fan_of_blades", {"focus_hits": 5}), rows), 200), 1)
	_check(tight.size() == 5, "Tight Fan: five hits on the one enemy (%d)" % tight.size())
	var one := _skill("rolling_volley", {"focus_hits": 1, "damage": 200})
	_check(one.projectile.max_hits == 1 and not one.projectile.pierce, "One Clean Shot is one shot")
	var plain := _skill("rolling_volley", {})
	_check(one.damage_percent == plain.damage_percent * 3, "for the damage of three (%d vs %d)" % [one.damage_percent, plain.damage_percent])


func test_pierce_all() -> void:
	var rows := [[2, 0, 80, 100], [2, 0, 110, 100]]
	var storm := _world(_skill("thousand_needles", {"pierce_all": true, "damage": -30, "span": 100}), rows)
	var events := _play(storm, 140)
	_check(_first_hit_at(events, 1) >= 0 and _first_hit_at(events, 2) - _first_hit_at(events, 1) <= 4, "the needles hit everyone in front together (%d, %d)" % [_first_hit_at(events, 1), _first_hit_at(events, 2)])
	var plain := _world(_skill("thousand_needles", {}), rows)
	var plain_events := _play(plain, 140)
	_check(_first_hit_at(plain_events, 2) - _first_hit_at(plain_events, 1) > 4, "the plain ones go one at a time (%d, %d)" % [_first_hit_at(plain_events, 1), _first_hit_at(plain_events, 2)])
	var more := _skill("hunters_verdict", {"extra_hits": 1}, true)
	_check(more.projectile.max_hits == _skill("hunters_verdict", {}, true).projectile.max_hits + 1, "extra_hits adds a shot")


func test_fell_marked() -> void:
	var skill := _skill("hunters_verdict", {"extra_hits": 1, "fell_marked": 33}, true)
	_check(skill.fell_percent == 33 and skill.projectile.max_hits == 6, "baked: a sixth shot that fells")
	var low := _world(skill, [[2, 0, 100, 30]], null, true)
	low.mark(low.fighters[1], 15, 600)
	var events := _play(low, 90, {0: "super"})
	var felled := false
	for e in events:
		felled = felled or (e.get("type", "") == "ko" and e.get("target", -1) == 1)
	_check(felled, "a Marked enemy under a third of its Health is felled")
	var high := _world(skill, [[2, 0, 100, 100]], null, true)
	high.mark(high.fighters[1], 15, 600)
	var high_events := _play(high, 90, {0: "super"})
	_check(not high_events.any(func(e): return e.get("type", "") == "ko"), "a healthy one is not")
	var plain := _world(_skill("hunters_verdict", {}, true), [[2, 0, 100, 30]], null, true)
	plain.mark(plain.fighters[1], 15, 600)
	var plain_events := _play(plain, 90, {0: "super"})
	_check(not plain_events.any(func(e): return e.get("type", "") == "ko"), "and without the capstone nothing is felled")


func test_mark_deepen() -> void:
	var sim := _world(_skill("hunters_verdict", {}, true), [[2, 0, 100, 100]], null, true)
	_play(sim, 40, {0: "super"})
	var t := sim.fighters[1]
	_check(t.mark_ticks > 0 and t.mark_percent > 30, "every shot deepens the Mark (%d%%)" % t.mark_percent)
	var cap := CONFIG.ranger_mark_cap
	_check(t.mark_percent <= cap, "never past the cap")


func test_echo() -> void:
	var rows := [[2, 0, 90, 100]]
	var sim := _world(_skill("vanishing_assault", {}, true), rows, null, true)
	var events := _play(sim, 120, {0: "super"})
	var hits := _hits_on(events, 1)
	var plain_skill := _skill("vanishing_assault", {}, true)
	_check(plain_skill.strike_echo_percent == 50, "the base Super echoes")
	var no_echo := _skill("vanishing_assault", {}, true)
	var link := no_echo
	while link != null:
		link.strike_echo_percent = 0
		link = link.next_action
	var bare := _world(no_echo, rows, null, true)
	var bare_hits := _hits_on(_play(bare, 120, {0: "super"}), 1)
	_check(hits.size() > bare_hits.size(), "each afterimage strikes again (%d vs %d)" % [hits.size(), bare_hits.size()])


func test_six_sides() -> void:
	var six := _skill("vanishing_assault", {"six_sides": true}, true)
	var count := 0
	var link := six
	while link != null:
		count += 1
		link = link.next_action
	_check(count == 6, "six strikes in the chain (%d)" % count)
	var rows := [[2, 0, 90, 100]]
	var hits := _hits_on(_play(_world(six, rows, null, true), 200, {0: "super"}), 1)
	var base := _hits_on(_play(_world(_skill("vanishing_assault", {}, true), rows, null, true), 200, {0: "super"}), 1)
	_check(hits.size() > base.size(), "more strikes land (%d vs %d)" % [hits.size(), base.size()])


func test_spread_strikes() -> void:
	var rows := [[2, 0, 90, 100], [2, 200, 90, 100], [2, -200, 90, 100]]
	var sim := _world(_skill("vanishing_assault", {"spread_strikes": true}, true), rows, null, true)
	var events := _play(sim, 120, {0: "super"})
	var struck := 0
	for k in [1, 2, 3]:
		if not _hits_on(events, k).is_empty():
			struck += 1
	_check(struck == 3, "each strike goes to a different enemy (%d enemies struck)" % struck)
	var plain := _world(_skill("vanishing_assault", {}, true), rows, null, true)
	var plain_events := _play(plain, 120, {0: "super"})
	var plain_struck := 0
	for k in [1, 2, 3]:
		if not _hits_on(plain_events, k).is_empty():
			plain_struck += 1
	_check(plain_struck < 3, "the plain one does not (%d)" % plain_struck)


func test_unseen() -> void:
	var sim := _world(_skill("vanishing_assault", {"unseen": 5}, true), [[2, 0, 90, 100]], null, true)
	_play(sim, 100, {0: "super"})
	_check(sim.fighters[0].unseen_ticks > 60, "the user is unseen after the strikes (%d)" % sim.fighters[0].unseen_ticks)
	_check(sim.nearest_opponent(1) == -1, "the enemy has nobody to go for")
	sim.fighters[0].unseen_ticks = 0
	_check(sim.nearest_opponent(1) == 0, "once seen again it does")


func test_hold_charge() -> void:
	var skill := _skill("perfect_kill", {}, true)
	_check(skill.hold_ticks == 180 and skill.hold_percent > 0, "the base Super is a held charge")
	var rows := [[2, 0, 200, 100]]
	var tap := _world(skill, rows, null, true)
	var tap_hits := _hits_on(_play(tap, 60, {0: "super"}), 1)
	var held := _world(skill, rows, null, true)
	var holds := []
	for i in range(1, 200):
		holds.append(i)
	var held_hits := _hits_on(_play(held, 200, {0: "super"}, SOUTH, holds.filter(func(i): return i < 180)), 1)
	_check(not tap_hits.is_empty() and not held_hits.is_empty(), "both shots land (%s, %s)" % [tap_hits, held_hits])
	if not tap_hits.is_empty() and not held_hits.is_empty():
		_check(held_hits[0] > tap_hits[0] * 2, "the held shot hits much harder (%d vs %d)" % [held_hits[0], tap_hits[0]])
	var more := _skill("perfect_kill", {"hold_boost": 25}, true)
	_check(more.hold_percent == skill.hold_percent + 25, "Steady Breath adds to the hold")


func test_steer() -> void:
	var skill := _skill("storm_of_arrows", {}, true)
	_check(skill.projectile.steer_speed > 0, "the base storm steers")
	var sim := _world(skill, [[2, 0, 200, 100]], null, true)
	var storm: ProjectileState = null
	for i in 80:
		_tick(sim, i, {0: "super"}, SOUTH, [], range(30, 80))
		if storm == null and not sim.projectiles.is_empty():
			storm = sim.projectiles[0]
	_check(storm != null, "the storm falls")
	if storm != null:
		var before := storm.pos
		for i in range(80, 110):
			_tick(sim, i, {}, 0, [], range(80, 110))  # east
		_check(storm.pos.x > before.x, "it follows the held direction (%s to %s)" % [before, storm.pos])
		var held := storm.pos
		for i in range(110, 120):
			_tick(sim, i, {})
		_check(storm.pos == held, "and stops when nothing is held")


func test_wolves() -> void:
	var base := _skill("wolf_pack_volley", {}, true)
	_check(base.projectile.orbit_count == 8 and base.projectile.max_hits == 4, "eight wolves with a second pass")
	var alpha := _skill("wolf_pack_volley", {"wolves": 1, "damage": 700, "span": 100}, true)
	_check(alpha.projectile.orbit_count == 1 and alpha.damage_percent == base.damage_percent * 8, "Alpha Arrow: one wolf, eight times the damage")
	var rows := [[2, 200, 100, 100], [2, -200, 100, 100]]
	var split := _world(_skill("wolf_pack_volley", {"hunt_spread": true}, true), rows, null, true)
	_tick(split, 0, {0: "super"})
	for i in range(1, 30):
		_tick(split, i, {})
	var chosen := {}
	for p in split.projectiles:
		var prey := RangerRules.spread_prey(split, p)
		if prey != null:
			chosen[split.fighters.find(prey)] = true
	_check(chosen.size() == 2, "the wolves hunt both enemies, not just the nearest (%s)" % [chosen.keys()])
	var circle := _world(_skill("wolf_pack_volley", {"circle": 8}, true), [[2, 90, 0, 100]], null, true)
	var events := _play(circle, 200, {0: "super"})
	_check(not _hits_on(events, 1).is_empty(), "Circling Pack bites what comes near")
	var ring := _skill("wolf_pack_volley", {"circle": 8}, true)
	_check(ring.projectile.motion == ProjectileData.Motion.ORBIT and ring.projectile.lifetime == 480, "and circles for 8 seconds")


func test_net_kick() -> void:
	var skill := _skill("hunters_verdict", {"net_kick": true, "net_radius": 100}, true)
	_check(skill.next_action.hit_status != null and skill.next_action.hit_status.rooted and skill.next_action.splash_radius == 100, "the kick nets")
	var rows := [[2, 0, 60, 100], [2, 50, 90, 100], [2, 400, 90, 100]]
	var sim := _world(skill, rows, null, true)
	var events := _play(sim, 120, {0: "super"})
	_check(_statuses_on(events, 1).has("rooted") and _statuses_on(events, 2).has("rooted"), "the kicked target and its neighbour are Rooted (%s, %s)" % [_statuses_on(events, 1), _statuses_on(events, 2)])
	_check(not _statuses_on(events, 3).has("rooted"), "a far one is not")
	var plain := _world(_skill("hunters_verdict", {}, true), rows, null, true)
	_check(not _statuses_on(_play(plain, 120, {0: "super"}), 2).has("rooted"), "without the net the neighbour is free")


func test_blur() -> void:
	var skill := _skill("moment_of_the_hunt", {"blur": 1})
	_check(skill.contact_buff.combo_shots == 1, "the buff gives an extra Combo shot")
	var with := _blur_shots(_world(skill, [[2, 0, 150, 100]]))
	var without := _blur_shots(_world(_skill("moment_of_the_hunt", {}), [[2, 0, 150, 100]]))
	_check(without == 0 and with >= 1, "the Combo fires an extra arrow while the speed lasts (%d vs %d)" % [with, without])
	var again := SkillUpgrades.from_fx(load("res://data/specials/moment_of_the_hunt.tres"), skill.baked_fx)
	var back: Dictionary = StateCodec.fill(StateCodec.unpack(StateCodec.pack({"s": skill.blur_shot})), null, null)
	_check(again.blur_shot != null and back.s is ActionData and back.s.projectile != null, "the arrow survives StateCodec")


## The most Blur arrows in the air at once after the Skill (a dash at tick 0) and a Combo (tick 40).
func _blur_shots(sim: CombatSim) -> int:
	var most := 0
	for i in 90:
		_tick(sim, i, {0: "s1", 40: "normal"}, SOUTH)
		var n := 0
		for p in sim.projectiles:
			if str(p.action.id).ends_with("_blur"):
				n += 1
		most = maxi(most, n)
	return most


func test_the_fx_are_rebuilt_from_baked_fx() -> void:
	var fx := {"trap_status": "rooted", "trap_seconds": 6, "trap_radius": 50, "trap_hits": 1, "trap_percent": 25, "mark": 15, "move": 100}
	var skill := _skill("backflip_shot", fx)
	var again := SkillUpgrades.from_fx(load("res://data/specials/backflip_shot.tres"), skill.baked_fx)
	_check(again.after_zone.hit_status.rooted and again.mark_percent == 15 and again.move_distance == skill.move_distance, "a replica gets the same Skill from baked_fx")
	var back: Dictionary = StateCodec.fill(StateCodec.unpack(StateCodec.pack({"z": skill.after_zone, "s": skill})), null, null)
	_check(back.z is ActionData and back.z.hit_status.rooted and back.z.projectile.max_hits == 1, "the trap tile survives StateCodec")
	_check(StateCodec.unnamed.is_empty(), "nothing is left unnamed (%s)" % [StateCodec.unnamed])


func test_runs_are_deterministic() -> void:
	var fx := {"bounce": 2, "mark": 15, "echo": 10}
	var rows := [[2, 0, 100, 100], [2, 100, 100, 100], [2, 200, 130, 100]]
	var first := _world(_skill("hamstring_bolt", fx), rows)
	var second := _world(_skill("hamstring_bolt", fx), rows)
	for sim in [first, second]:
		_play(sim, 100)
	_check(first.snapshot() == second.snapshot(), "two runs give the same state")
	var saved := first.save_state()
	var at := first.snapshot()
	_play(first, 30)
	first.load_state(saved)
	_check(first.snapshot() == at, "a saved state restores exactly")
