extends SceneTree
## Headless tests for the Gladiator's two-part hybrid Skills (Cleave and Cast, Bladestorm, Pinning Chop: ActionData.part2,
## Strength first, Precision second) and for the fx keys of its Skill trees (docs/content/skill-tree-capstones-spec.md,
## "Two-part hybrid Skills" and "Gladiator"). Run with:
##   godot --headless --path . --script res://tests/test_capstones_gladiator.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const AXE: WeaponData = preload("res://data/weapons/bloodsand_axe/bloodsand_axe.tres")
const SPECIALS := "res://data/specials/"
const SOUTH := 2  # Facing.from_offset(0, 1), checked in _init

var _failures: Array[String] = []
var _current := ""


func _init() -> void:
	var tests: Array[Callable] = [
		test_part2_has_its_own_stat,
		test_part2_requirements_count,
		test_part2_damage_node_grows_both,
		test_cleave_and_cast,
		test_bladestorm,
		test_pinning_chop,
		test_arena_rush,
		test_hatchet_toss,
		test_net_throw,
		test_cleave_capstones,
		test_bladestorm_capstones,
		test_javelin_pin,
		test_sand_kick,
		test_arena_champion,
		test_caltrop_ring,
		test_pinning_chop_capstones,
		test_unyielding,
		test_emperors_decree,
		test_every_capstone_changes_its_skill,
		test_spinning_titan,
		test_rain_of_spears,
		test_arena_quake,
		test_titan_of_the_arena,
		test_ave_imperator,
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


## The real Skill `id` with `fx` baked in.
func _skill(id: String, fx: Dictionary = {}) -> ActionData:
	return SkillUpgrades.from_fx(load(SPECIALS + id + ".tres"), fx)


## Fighter 0 (team 1, at the origin) has `skill` on Special 1 (and `second` on Special 2) with Strength `str_points` and
## Precision `dex_points`; every row of `others` is [x px, y px] of an enemy dummy, or [x, y, team]. Real stat rules.
func _world(skill: ActionData, others: Array, str_points := 0, dex_points := 0, second: ActionData = null) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.specials = [skill, second]
	player.infinite_specials = true
	player.infinite_dodges = true
	player.team = 1
	player.weapon = AXE
	player.health_regen = false
	player.strength = str_points
	player.dexterity = dex_points
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 4)
	for row in others:
		var stats: FighterStats = DUMMY.duplicate()
		stats.team = row[2] if row.size() > 2 else 2
		stats.health_regen = false
		stats.max_health = 20000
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


func _damage(a: ActionData, str_points: int, dex_points: int) -> int:
	var sim := _world(a, [], str_points, dex_points)
	return sim.hit_damage_milli(sim.fighters[0], a, true)


func test_part2_has_its_own_stat() -> void:
	for id in ["gut_cleave", "whirling_halberd", "colossus_overhead"]:
		var two := _skill(id)
		_check(two.part2 != null, "%s has a second part" % id)
		_check(two.part2.required_class == ActionData.WeaponClass.RANGED, "%s: the second part is Ranged" % id)
		var pure := two.duplicate()
		pure.part2 = null
		var base := _damage(two, 80, 80)
		var more_str := _damage(two, 160, 80)
		_check(more_str > base, "%s: Strength grows the first part (%d vs %d)" % [id, more_str, base])
		# Precision grows the second part (its own stat) on top of the amplifier that grows every hit.
		var grow_two := _damage(two, 80, 160) - base
		var grow_pure := _damage(pure, 80, 160) - _damage(pure, 80, 80)
		_check(grow_two > grow_pure, "%s: Precision grows the second part more (%d vs %d)" % [id, grow_two, grow_pure])
		# Strength changes only the first part: the same gain with or without the second part.
		var str_two := _damage(two, 160, 80) - base
		var str_pure := _damage(pure, 160, 80) - _damage(pure, 80, 80)
		_check(absi(str_two - str_pure) <= 2, "%s: Strength grows only the first part (%d vs %d)" % [id, str_two, str_pure])
		var alone: ActionData = two.part2.duplicate()
		alone.is_special = true
		var sum := _damage(pure, 80, 80) + _damage(alone, 80, 80)
		_check(absi(sum - base) <= 2, "%s: the two parts add up exactly (%d vs %d)" % [id, sum, base])


func test_part2_requirements_count() -> void:
	for id in ["gut_cleave", "whirling_halberd", "colossus_overhead"]:
		var two: ActionData = load(SPECIALS + id + ".tres")
		var names := []
		for pair in two.requirements():
			names.append(pair[0])
		_check(names.has("Str") and names.has("Prec"), "%s asks Strength and Precision (%s)" % [id, names])
		var weak: FighterStats = PLAYER.duplicate()
		weak.strength = 200
		weak.dexterity = 0
		_check(not two.requirements_met(weak), "%s: no Precision: not met" % id)
		weak.dexterity = 200
		_check(two.requirements_met(weak), "%s: both stats: met" % id)


func test_part2_damage_node_grows_both() -> void:
	for id in ["gut_cleave", "whirling_halberd", "colossus_overhead"]:
		var plain := _skill(id)
		var more := _skill(id, {"damage": 50})
		_check(more.damage_percent > plain.damage_percent, "%s: the first part grows" % id)
		_check(more.part2.damage_percent > plain.part2.damage_percent, "%s: the second part grows" % id)
		_check((load(SPECIALS + id + "_" + {"gut_cleave": "hatchet", "whirling_halberd": "blades", "colossus_overhead": "javelin"}[id] + ".tres") as ActionData).damage_percent == plain.part2.damage_percent,
			"%s: the shared resource is untouched" % id)


func test_cleave_and_cast() -> void:
	var a := _skill("gut_cleave")
	var sim := _world(a, [[0, 50]], 80, 80)
	var events := _play(sim, 60)
	var hits := _hits_on(events, 1)
	_check(hits.size() == 1, "one hit (%s)" % [hits])
	if hits.size() == 1:
		var pure := a.duplicate()
		pure.part2 = null
		var one := (sim.hit_damage_milli(sim.fighters[0], pure, true) + 500) / 1000
		_check(hits[0] > one * 0.9 and hits[0] > 0, "the hit carries the hatchet too (%d vs %d)" % [hits[0], one])
	_check(not _of_type(events, "status").filter(func(e): return e.get("status", &"") == &"stunned").is_empty(),
		"the cleave lifts the enemy")


func test_bladestorm() -> void:
	var a := _skill("whirling_halberd")
	var plain := a.duplicate()
	plain.part2 = null
	var with := _hits_on(_play(_world(a, [[0, 45]], 80, 80), 70), 1)
	var without := _hits_on(_play(_world(plain, [[0, 45]], 80, 80), 70), 1)
	_check(with.size() >= 3 and with.size() == without.size(), "a spin of blows (%d vs %d)" % [with.size(), without.size()])
	if with.size() >= 3 and with.size() == without.size():
		for k in with.size():
			_check(with[k] > without[k], "blow %d flings a blade (%s vs %s)" % [k, with, without])


func test_pinning_chop() -> void:
	var a := _skill("colossus_overhead")
	var sim := _world(a, [[0, 60]], 80, 80)
	var hits := _hits_on(_play(sim, 80), 1)
	_check(hits.size() == 1 and hits[0] > 0, "one hit (%s)" % [hits])
	_check(sim.fighters[1].status_effect != null and sim.fighters[1].status_effect.rooted, "the javelin pins the enemy")



# --- The trees: the capstones' fx are read from the data file, so a test fails when a tree and its rule drift apart ---

var _trees := {}


## The fx of node `node` of Skill `id`'s tree (tools/data/skill_trees/gladiator.json).
func _fx(id: String, node: String, folder := "specials") -> Dictionary:
	if _trees.is_empty():
		_trees = JSON.parse_string(FileAccess.get_file_as_string("res://tools/data/skill_trees/gladiator.json")).trees
	for n in _trees["res://data/%s/%s.tres" % [folder, id]].nodes:
		if n.id == node:
			return n.fx
	_failures.append("%s: no node %s in the tree of %s" % [_current, node, id])
	return {}


func _cap(id: String, node: String) -> ActionData:
	return _skill(id, _fx(id, node))


func _px(v: int) -> int:
	return v / CombatSim.UNITS_PER_PX


func _rooted(f: FighterState) -> bool:
	return f.status_effect != null and f.status_ticks > 0 and f.status_effect.rooted


func _status_is(f: FighterState, id: StringName) -> bool:
	return f.status_effect != null and f.status_ticks > 0 and f.status_effect.id == id


func _total(events: Array, target: int) -> int:
	var sum := 0
	for d in _hits_on(events, target):
		sum += d
	return sum


func _lost(sim: CombatSim, k: int) -> int:
	return 20000 * 1000 - sim.fighters[k].health_milli


func _echoes(events: Array) -> int:
	return _of_type(events, "echo").size()


func test_arena_rush() -> void:
	var rush := _cap("arena_rush", "shield_rush")
	var sim := _world(rush, [[0, 60]], 80, 80)
	_play(sim, 60)
	_check(sim.fighters[1].taunt_ticks > 0 and sim.fighters[1].taunt_by == 0, "Shield Rush taunts what it hits")
	_check(sim.fighters[0].buff != null and sim.fighters[0].buff.damage_taken_percent == 70, "and you take 30% less")
	# Hit and Run: the user ends farther back than a plain rush.
	var plain := _world(_skill("arena_rush"), [[0, 60]], 80, 80)
	var hop := _world(_cap("arena_rush", "hit_and_run"), [[0, 60]], 80, 80)
	_play(plain, 70)
	_play(hop, 70)
	_check(_px(plain.fighters[0].pos.y) - _px(hop.fighters[0].pos.y) >= 100, "Hit and Run hops back (%d vs %d px)" % [_px(hop.fighters[0].pos.y), _px(plain.fighters[0].pos.y)])
	# Opening Act: the next throw flies at three enemies.
	var three := [[0, 300], [70, 300], [-70, 300]]
	var act := _world(_cap("arena_rush", "opening_act"), three, 80, 80, _skill("hatchet_toss"))
	var ev := _play(act, 220, [], [70])
	var hit_targets := 0
	for k in [1, 2, 3]:
		if not _hits_on(ev, k).is_empty():
			hit_targets += 1
	_check(hit_targets == 3, "Opening Act: the next throw hits three enemies (%d)" % hit_targets)
	var cold := _world(_skill("arena_rush"), three, 80, 80, _skill("hatchet_toss"))
	var ev2 := _play(cold, 220, [], [70])
	var cold_targets := 0
	for k in [1, 2, 3]:
		if not _hits_on(ev2, k).is_empty():
			cold_targets += 1
	_check(cold_targets == 1, "without it the throw hits one (%d)" % cold_targets)
	_check(act.fighters[0].glad_open_ticks == 0, "and the window is spent")


func test_hatchet_toss() -> void:
	var plain := _play(_world(_skill("hatchet_toss"), [[0, 150]], 80, 80), 220)
	var back := _play(_world(_cap("hatchet_toss", "returning_hatchet"), [[0, 150]], 80, 80), 260)
	_check(_hits_on(plain, 1).size() == 1, "the plain hatchet hits once (%s)" % [_hits_on(plain, 1)])
	_check(_hits_on(back, 1).size() >= 2, "the returning hatchet hits again on the way back (%s)" % [_hits_on(back, 1)])
	var two := _play(_world(_cap("hatchet_toss", "two_hatchets"), [[0, 150], [60, 150]], 80, 80), 220)
	_check(not _hits_on(two, 1).is_empty() and not _hits_on(two, 2).is_empty(), "Two Hatchets hit two enemies")
	var leap := _cap("hatchet_toss", "follow_the_axe")
	var sim := _world(leap, [[0, 250]], 80, 80)
	_play(sim, 90)
	_check(sim.fighters[0].glad_recast_ticks > 0, "the hit arms the second press")
	var before := _px(sim.fighters[0].pos.y)
	var ev := []
	for i in range(90, 170):
		_tick(sim, i, [90] if i == 90 else [])
		ev.append_array(sim.events.duplicate())
	_check(_px(sim.fighters[0].pos.y) > before + 100, "pressing again leaps to the enemy (%d to %d px)" % [before, _px(sim.fighters[0].pos.y)])
	var struck := ev.filter(func(e): return e.get("type", "") == "hit" and e.get("target", -1) == 1 and str(e.get("action", "")) == "hatchet_toss_recast")
	_check(struck.size() == 1, "and strikes it once")
	_check(sim.fighters[0].glad_recast_ticks == 0, "the leap is spent")


func test_net_throw() -> void:
	var wide := _world(_cap("net_throw", "wide_net"), [[0, 150], [70, 150], [400, 150]], 80, 80)
	_play(wide, 90)
	_check(_rooted(wide.fighters[1]), "the target is netted")
	_check(_rooted(wide.fighters[2]), "Wide Net roots the one beside the target")
	_check(not _rooted(wide.fighters[3]), "and not the one far away")
	var plain := _world(_skill("net_throw"), [[0, 150], [70, 150]], 80, 80)
	_play(plain, 90)
	_check(not _rooted(plain.fighters[2]), "a plain net roots one")
	var d_plain := _world(_skill("net_throw"), [[0, 250]], 80, 80)
	var d_drag := _world(_cap("net_throw", "drag_net"), [[0, 250]], 80, 80)
	_play(d_plain, 110)
	_play(d_drag, 110)
	_check(_px(d_plain.fighters[1].pos.y) - _px(d_drag.fighters[1].pos.y) >= 60, "Drag Net pulls the enemy in (%d vs %d px)" % [_px(d_drag.fighters[1].pos.y), _px(d_plain.fighters[1].pos.y)])
	# Caught Prey: a Combo hit on the netted enemy lands harder.
	var prey := _world(_cap("net_throw", "caught_prey"), [[0, 70]], 80, 80)
	var base := _world(_skill("net_throw"), [[0, 70]], 80, 80)
	var normals := range(75, 140, 12)
	_play(prey, 140, normals)
	_play(base, 140, normals)
	var a := _lost(prey, 1)
	var b := _lost(base, 1)
	_check(a > b, "Caught Prey: more damage on a netted enemy (%d vs %d)" % [a, b])


func test_cleave_capstones() -> void:
	var base := _world(_skill("gut_cleave"), [[0, 50]], 80, 80)
	_play(base, 24)
	_check(base.is_stunned(base.fighters[1]), "the cleave lifts the enemy")
	var plain_ticks: int = base.fighters[1].stun_ticks
	var sky_skill := _cap("gut_cleave", "sky_cleave")
	var sky := _world(sky_skill, [[0, 50]], 80, 80)
	_play(sky, 24)
	_check(sky_skill.part2 == null, "Sky Cleave has no hatchet")
	_check(sky.fighters[1].stun_ticks > plain_ticks + 20, "and lifts for longer (%d vs %d)" % [sky.fighters[1].stun_ticks, plain_ticks])
	_check(sky_skill.half_width > _skill("gut_cleave").half_width, "and is wider")
	var bites := _echoes(_play(_world(_cap("gut_cleave", "hatchet_rain"), [[0, 50]], 80, 80), 70))
	_check(bites == 3, "Hatchet Rain: three more hatchets (%d)" % bites)
	# Juggle: hits on the lifted enemy keep it up.
	var juggle := _world(_cap("gut_cleave", "juggle"), [[0, 50]], 80, 80)
	var still := _world(_skill("gut_cleave"), [[0, 50]], 80, 80)
	_play(juggle, 20)
	_play(still, 20)
	var combo: ActionData = AXE.light_attack
	for sim in [juggle, still]:
		for _k in 3:
			var res: Array[Dictionary] = []
			GladiatorRules.after_hit(sim, sim.fighters[0], 0, sim.fighters[1], 1, combo, 1000, {"melee": true}, res)
	_check(juggle.fighters[1].stun_ticks > still.fighters[1].stun_ticks + 30, "each hit keeps it up longer (%d vs %d)" % [juggle.fighters[1].stun_ticks, still.fighters[1].stun_ticks])
	_check(juggle.fighters[1].stun_ticks - still.fighters[1].stun_ticks == 45, "0.25 seconds a hit")


func test_bladestorm_capstones() -> void:
	var iron_skill := _cap("whirling_halberd", "iron_storm")
	_check(iron_skill.part2 == null, "Iron Storm has no blades")
	var iron := _world(iron_skill, [[0, 75]], 80, 80)
	var plain := _world(_skill("whirling_halberd"), [[0, 75]], 80, 80)
	_play(iron, 40)
	_play(plain, 40)
	_check(iron.fighters[0].buff != null and iron.fighters[0].buff.damage_taken_percent == 70, "you take 30% less")
	_check(_px(iron.fighters[1].pos.y) < _px(plain.fighters[1].pos.y) - 10, "and enemies are pulled in (%d vs %d px)" % [_px(iron.fighters[1].pos.y), _px(plain.fighters[1].pos.y)])
	var ring := _cap("whirling_halberd", "blade_ring")
	_check(ring.part2.damage_percent == 40 and ring.area_radius > _skill("whirling_halberd").area_radius, "Blade Ring: twice the blades, farther")
	var enc := _held_blows(_world(_cap("whirling_halberd", "encore"), [[0, 45]], 80, 80))
	var norm := _held_blows(_world(_skill("whirling_halberd"), [[0, 45]], 80, 80))
	_check(enc.size() >= norm.size() + 3, "Encore adds turns (%d vs %d blows)" % [enc.size(), norm.size()])
	_check(enc.size() <= norm.size() + 4, "but never more than four (%d vs %d)" % [enc.size(), norm.size()])


## The blows of a spin on an enemy that is put back where it stood every tick (a spin pushes it away).
func _held_blows(sim: CombatSim) -> Array:
	var out := []
	for i in 140:
		sim.fighters[1].pos = Vector2i(0, 45) * CombatSim.UNITS_PER_PX
		_tick(sim, i, [0])
		for e in sim.events:
			if e.get("type", "") == "hit" and e.get("attacker", -1) == 0 and e.get("target", -1) == 1:
				out.append(int(e.damage))
	return out


func test_javelin_pin() -> void:
	var plain := _world(_skill("javelin_pin"), [[0, 150]], 80, 80)
	var longer := _world(_cap("javelin_pin", "long_pin"), [[0, 150]], 80, 80)
	_play(plain, 90)
	_play(longer, 90)
	_check(longer.fighters[1].status_ticks > plain.fighters[1].status_ticks + 20, "Long Pin roots longer (%d vs %d)" % [longer.fighters[1].status_ticks, plain.fighters[1].status_ticks])
	_check(_cap("javelin_pin", "long_pin").cooldown_ticks == 480, "and the cooldown is 2 seconds longer")
	var skewer := _world(_cap("javelin_pin", "skewer"), [[0, 100], [0, 200], [0, 300], [0, 400]], 80, 80)
	_play(skewer, 100)
	var pinned := 0
	for k in [1, 2, 3, 4]:
		if _rooted(skewer.fighters[k]):
			pinned += 1
	_check(pinned == 3, "Skewer pins three in a line (%d)" % pinned)
	var one := _world(_skill("javelin_pin"), [[0, 100], [0, 200]], 80, 80)
	_play(one, 100)
	_check(_rooted(one.fighters[1]) and not _rooted(one.fighters[2]), "a plain javelin pins one")
	var leap := _world(_cap("javelin_pin", "leap_to_pin"), [[0, 300]], 80, 80)
	_play(leap, 90)
	var before := _px(leap.fighters[0].pos.y)
	for i in range(90, 160):
		_tick(leap, i, [90] if i == 90 else [])
	_check(_px(leap.fighters[0].pos.y) > before + 100, "Leap to the Pin jumps to the pinned enemy (%d to %d)" % [before, _px(leap.fighters[0].pos.y)])


func test_sand_kick() -> void:
	var wide := _world(_cap("sand_kick", "sandstorm"), [[0, 60], [90, 20]], 80, 80)
	var plain := _world(_skill("sand_kick"), [[0, 60], [90, 20]], 80, 80)
	_play(wide, 30)
	_play(plain, 30)
	_check(_status_is(wide.fighters[2], &"slowed") and not _status_is(plain.fighters[2], &"slowed"), "Sandstorm reaches the one at the side")
	var dirty := _world(_cap("sand_kick", "dirty_fighting"), [[0, 40]], 80, 80)
	var normal := _world(_skill("sand_kick"), [[0, 40]], 80, 80)
	_play(dirty, 50)
	_play(normal, 50)
	_check(_status_is(dirty.fighters[1], &"staggered"), "Dirty Fighting staggers")
	_check(_px(dirty.fighters[0].pos.y) > _px(normal.fighters[0].pos.y) + 40, "and does not hop back")
	var blind := _world(_cap("sand_kick", "blind_side"), [[0, 40]], 80, 80)
	var base := _world(_skill("sand_kick"), [[0, 40]], 80, 80)
	for sim in [blind, base]:
		_play(sim, 45)
		sim.fighters[1].pos = sim.fighters[0].pos + Vector2i(0, 40) * CombatSim.UNITS_PER_PX
		for i in range(45, 110):
			_tick(sim, i, [], [60])
	var a := _lost(blind, 1)
	var b := _lost(base, 1)
	_check(a > b, "Blind Side: the next blow on the blinded enemy lands harder (%d vs %d)" % [a, b])


func test_arena_champion() -> void:
	var duel := _world(_cap("arena_champion", "duel"), [[0, 60]], 80, 80)
	_play(duel, 40)
	var foe: FighterState = duel.fighters[1]
	_check(foe.glad_soft_ticks > 0 and foe.glad_soft_by == 0, "the challenged enemy is softened")
	_check(GladiatorRules.damage(duel, foe, 1, duel.fighters[0], 0, _skill("arena_champion"), 1000) == 1000, "but not against you")
	_check(GladiatorRules.damage(duel, foe, 1, duel.fighters[0], 5, _skill("arena_champion"), 1000) == 700, "and 30% less against anyone else")
	var crowd := _world(_cap("arena_champion", "crowd_favorite"), [[0, 60], [100, 60], [500, 60]], 80, 80)
	_play(crowd, 40)
	_check(crowd.fighters[2].mark_ticks > 0 and crowd.fighters[3].mark_ticks == 0, "Crowd Favorite spreads the Mark to the ones near")
	var plain := _world(_skill("arena_champion"), [[0, 60], [100, 60]], 80, 80)
	_play(plain, 40)
	_check(plain.fighters[2].mark_ticks == 0, "a plain Gambit marks one")
	var thumbs := _world(_cap("arena_champion", "thumbs_down"), [[0, 60]], 80, 80)
	_play(thumbs, 30)
	_check(thumbs.fighters[0].glad_thumb_ticks > 0, "Thumbs Down: the show is on")
	thumbs.fighters[0].mana_milli = 0
	thumbs.fighters[1].health_milli = 0
	_play(thumbs, 3, [], [], [])
	_check(thumbs.fighters[0].mana_milli > 0, "its Mana is back when the challenged enemy dies (%d)" % thumbs.fighters[0].mana_milli)
	_check(thumbs.fighters[0].glad_thumb_ticks == 0, "and the show is over")


func test_caltrop_ring() -> void:
	var thrown := _world(_cap("caltrop_ring", "thrown_caltrops"), [[0, 180]], 80, 80)
	var far_zone := 0
	for i in 120:
		_tick(thrown, i, [0])
		for p in thrown.projectiles:
			far_zone = maxi(far_zone, _px(p.pos.y))
	_check(far_zone >= 120, "Thrown Caltrops land at range (%d px)" % far_zone)
	var plain := _world(_skill("caltrop_ring"), [[0, 180]], 80, 80)
	var near := 0
	for i in 120:
		_tick(plain, i, [0])
		for p in plain.projectiles:
			near = maxi(near, _px(p.pos.y))
	_check(near <= 60, "the plain ring is round you (%d px)" % near)
	var pit := _world(_cap("caltrop_ring", "spiked_pit"), [[0, 40]], 80, 80)
	_play(pit, 140)
	_check(_rooted(pit.fighters[1]) or pit.fighters[1].root_immunity_ticks > 0, "Spiked Pit roots what stands in it")
	var floor_skill := _cap("caltrop_ring", "arena_floor")
	var sim := _world(floor_skill, [[0, 300]], 80, 80)
	_play(sim, 100)
	var a := GladiatorRules.damage(sim, sim.fighters[0], 0, sim.fighters[1], 1, floor_skill, 1000)
	_check(a == 1200, "Arena Floor: 20%% harder inside the ring (%d)" % a)
	sim.fighters[0].pos = Vector2i(1500, 0) * CombatSim.UNITS_PER_PX
	_check(GladiatorRules.damage(sim, sim.fighters[0], 0, sim.fighters[1], 1, floor_skill, 1000) == 1000, "and not outside it")


func test_pinning_chop_capstones() -> void:
	var col := _cap("colossus_overhead", "colossus")
	var base := _skill("colossus_overhead")
	_check(col.part2 == null and col.hit_status.id == &"staggered", "Colossus: no javelin, it staggers")
	_check(col.half_width > base.half_width and col.damage_percent > base.damage_percent, "wider and heavier")
	var sim := _world(col, [[0, 60]], 80, 80)
	_play(sim, 80)
	_check(_status_is(sim.fighters[1], &"staggered"), "it staggers in the sim")
	var vol_bites := _echoes(_play(_world(_cap("colossus_overhead", "javelin_volley"), [[0, 60]], 80, 80), 90))
	_check(vol_bites == 3, "Javelin Volley: three more javelins (%d)" % vol_bites)
	var ex := _world(_cap("colossus_overhead", "execution"), [[0, 60]], 80, 80)
	var pl := _world(_skill("colossus_overhead"), [[0, 60]], 80, 80)
	ex.fighters[1].status_effect = load("res://data/statuses/rooted.tres")
	ex.fighters[1].status_ticks = 300
	pl.fighters[1].status_effect = load("res://data/statuses/rooted.tres")
	pl.fighters[1].status_ticks = 300
	var a := _total(_play(ex, 80), 1)
	var b := _total(_play(pl, 80), 1)
	_check(a > b * 3 / 2, "Execution: twice as hard on a pinned enemy (%d vs %d)" % [a, b])


func test_unyielding() -> void:
	var imm := _cap("unyielding_gladiator", "immovable")
	_check(imm.self_buff.damage_taken_percent == 60 and imm.self_buff.hit_bonus_damage == 0, "Immovable: 40% less, no bonus")
	var wind := _cap("unyielding_gladiator", "second_wind")
	_check(wind.self_buff.poise_bonus == 0 and wind.self_buff.refill_dodge_percent == 100 and wind.self_buff.move_speed_percent == 130, "Second Wind: dodges and speed, no poise")
	var roar := _cap("unyielding_gladiator", "roar_of_the_crowd")
	_check(roar.buff_radius == 300 and roar.buff_ally != null and roar.buff_ally.hit_bonus_damage == roar.self_buff.hit_bonus_damage / 2, "Roar: allies get half")
	var sim := _world(roar, [[100, 0, 1], [900, 0, 1]], 80, 80)
	_play(sim, 30)
	_check(sim.fighters[0].buff != null and sim.fighters[0].buff.poise_bonus == 3, "you get all of it")
	_check(sim.fighters[1].buff != null and sim.fighters[1].buff.poise_bonus == 1, "the ally near gets half")
	_check(sim.fighters[2].buff == null, "the one far away gets none")
	var base := _skill("unyielding_gladiator")
	_check(base.buff_ally == null and base.self_buff.poise_bonus == 3, "the plain Skill is unchanged")


func test_emperors_decree() -> void:
	var guard := _world(_cap("emperors_decree", "imperial_guard"), [[0, 80], [30, 140]], 80, 80)
	_play(guard, 60)
	_check(guard.fighters[1].taunt_ticks > 0 and guard.fighters[2].taunt_ticks > 0, "Imperial Guard taunts everyone it cuts")
	var dec := _hits_on(_play(_world(_cap("emperors_decree", "decimate"), [[0, 100]], 80, 80), 80), 1)
	var plain := _hits_on(_play(_world(_skill("emperors_decree"), [[0, 100]], 80, 80), 80), 1)
	_check(dec.size() > plain.size(), "Decimate: blades along the path (%d vs %d hits)" % [dec.size(), plain.size()])
	var mercy := _world(_cap("emperors_decree", "mercy_or_death"), [[0, 80]], 80, 80)
	mercy.fighters[1].health_milli = 1
	_play(mercy, 60)
	var base := _world(_skill("emperors_decree"), [[0, 80]], 80, 80)
	base.fighters[1].health_milli = 1
	_play(base, 60)
	_check(_px(mercy.fighters[0].pos.y) > _px(base.fighters[0].pos.y) + 40, "Mercy or Death: a kill takes the dash farther (%d vs %d px)" % [_px(mercy.fighters[0].pos.y), _px(base.fighters[0].pos.y)])


## Every capstone of the class changes its Skill (a field of the baked copy or its tiles differs).
func test_every_capstone_changes_its_skill() -> void:
	if _trees.is_empty():
		_fx("arena_rush", "power")
	for path in _trees:
		var base: ActionData = load(path)
		for n in _trees[path].nodes:
			if not n.get("capstone", false):
				continue
			var baked := SkillUpgrades.from_fx(base, n.fx)
			_check(_differs(base, baked, 0), "%s / %s changes nothing" % [path.get_file(), n.id])


func _differs(a: Object, b: Object, depth: int) -> bool:
	for prop in a.get_property_list():
		if not (prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE) or prop.name.begins_with("baked"):
			continue
		var x: Variant = a.get(prop.name)
		var y: Variant = b.get(prop.name)
		if x is Resource or y is Resource:
			if x == null or y == null:
				if x != y:
					return true
			elif x != y and depth < 3 and _differs(x, y, depth + 1):
				return true
		elif x != y:
			return true
	return false



# --- The Supers ---

const SUPERS_DIR := "res://data/supers/"


func _super(id: String, fx: Dictionary = {}) -> ActionData:
	return SkillUpgrades.from_fx(load(SUPERS_DIR + id + ".tres"), fx)


func _scap(id: String, node: String) -> ActionData:
	return _super(id, _fx(id, node, "supers"))


## Fighter 0 uses `skill` on RT (full gauge). Rows of `others` as in _world.
func _super_world(skill: ActionData, others: Array, str_points := 80, dex_points := 80) -> CombatSim:
	var sim := _world(null, others, str_points, dex_points)
	var stats := sim.fighters[0].stats
	stats.specials = []
	stats.supers = [skill]
	stats.infinite_super = true
	sim.fighters[0].super_milli = sim.super_max_milli(sim.fighters[0])
	return sim


func _supertick(sim: CombatSim, i: int, presses: Array, normals := []) -> void:
	var p := SimInput.new()
	p.super_move = presses.has(i)
	p.normal = normals.has(i)
	p.move_dir = SOUTH if presses.has(i) or normals.has(i) else Facing.NONE
	var inputs: Array[SimInput] = [p]
	for k in sim.fighters.size() - 1:
		inputs.append(SimInput.new())
	sim.step(inputs)


func _superplay(sim: CombatSim, ticks: int, presses := [0], normals := []) -> Array:
	var out := []
	for i in ticks:
		_supertick(sim, i, presses, normals)
		for e in sim.events:
			var c: Dictionary = e.duplicate()
			c["at"] = i
			out.append(c)
	return out


func _bursts(events: Array) -> int:
	return _of_type(events, "burst").size()


func test_spinning_titan() -> void:
	var base := _super("spinning_titan")
	_check(base.steer and base.felled_percent > 0, "the spin is steered and felled enemies throw their weapons")
	var weak := [[0, 60], [0, 200]]
	var sim := _super_world(base, weak)
	sim.fighters[1].health_milli = 1
	var ev := _superplay(sim, 60)
	_check(_bursts(ev) >= 1, "a felled enemy throws off a blade")
	var none := _super("spinning_titan")
	none.felled_percent = 0
	var cold := _super_world(none, weak)
	cold.fighters[1].health_milli = 1
	_check(_bursts(_superplay(cold, 60)) == 0, "without it, no blade")
	# the stick turns the spin
	var steer := _super_world(base, [[500, 500]])
	for i in 50:
		var p := SimInput.new()
		p.super_move = i == 0
		p.move_dir = SOUTH if i < 12 else Facing.from_offset(1, 0)
		var inputs: Array[SimInput] = [p, SimInput.new()]
		steer.step(inputs)
	_check(_px(steer.fighters[0].pos.x) > 60, "steering turns the spin (%d px across)" % _px(steer.fighters[0].pos.x))
	var whirl := _superplay(_super_world(_scap("spinning_titan", "whirlwind_of_steel"), [[0, 100]]), 60)
	_check(_bursts(whirl) >= 6, "Whirlwind of Steel flings blades along the whole spin (%d)" % _bursts(whirl))
	var devil := _super_world(_scap("spinning_titan", "sand_devil"), [[60, 70]])
	var plain := _super_world(base, [[60, 70]])
	_superplay(devil, 24)
	_superplay(plain, 24)
	_check(devil.fighters[0].buff != null and devil.fighters[0].buff.damage_taken_percent == 50, "Sand Devil: half the damage")
	_check(_px((devil.fighters[1].pos - devil.fighters[0].pos).x) < _px((plain.fighters[1].pos - plain.fighters[0].pos).x), "and enemies are pulled in")
	var entrance := _super_world(_scap("spinning_titan", "grand_entrance"), [[0, 150], [120, 0, 1]])
	var eev := _superplay(entrance, 70)
	_check(_bursts(eev) >= 1, "Grand Entrance ends in a leap that hits")
	_check(entrance.fighters[2].buff != null and entrance.fighters[2].buff.move_speed_percent == 130, "and the roar speeds the ally near")


func test_rain_of_spears() -> void:
	var base := _super("rain_of_spears")
	_check(base.recast != null and base.recast_on_start and base.zone_seconds == 8, "the spears stay planted and one can be pulled")
	var sim := _super_world(base, [[0, 200]])
	var ev := _superplay(sim, 60)
	_check(sim.fighters[0].glad_recast_ticks > 0, "the rain arms the pull")
	for i in range(60, 120):
		_supertick(sim, i, [60])
		for e in sim.events:
			var c: Dictionary = e.duplicate()
			c["at"] = i
			ev.append(c)
	var pulled := ev.filter(func(e): return e.get("type", "") == "hit" and str(e.get("action", "")) == "rain_of_spears_pull")
	_check(pulled.size() == 1, "pressing again throws a spear (%d hits)" % pulled.size())
	var late := ev.filter(func(e): return e.get("type", "") == "hit" and str(e.get("action", "")) == "rain_of_spears" and e.at > 200)
	for i in range(120, 260):
		_supertick(sim, i, [])
		for e in sim.events:
			if e.get("type", "") == "hit" and str(e.get("action", "")) == "rain_of_spears":
				late.append(e)
	_check(late.size() >= 2, "the planted spears keep hitting for seconds (%d late hits)" % late.size())
	var forest := _super_world(_scap("rain_of_spears", "forest_of_spears"), [[0, 200]])
	_superplay(forest, 60)
	_check(forest.rubble_count() > 0, "Forest of Spears rings the place")
	var plain := _super_world(base, [[0, 200]])
	_superplay(plain, 60)
	_check(plain.rubble_count() == 0, "a plain rain does not")
	var great := _super_world(_scap("rain_of_spears", "one_great_spear"), [[0, 150], [200, 150]])
	great.fighters[2].stats.max_health = 40000
	great.fighters[2].health_milli = 40000 * 1000
	_superplay(great, 40)
	_check(_rooted(great.fighters[2]) and not _rooted(great.fighters[1]), "One Great Spear pins the biggest enemy")
	_check(great.fighters[2].max_health() * 1000 - great.fighters[2].health_milli > 100000, "and hits hard")
	var dance := _super_world(_scap("rain_of_spears", "spear_dance"), [[0, 150], [200, 150], [-200, 150]])
	var dev := _superplay(dance, 80)
	var hit_k := {}
	for e in dev:
		if e.get("type", "") == "hit" and e.get("attacker", -1) == 0:
			hit_k[e.target] = true
	_check(hit_k.size() >= 3, "Spear Dance strikes three enemies (%d)" % hit_k.size())


func test_arena_quake() -> void:
	var base := _super("arena_quake")
	var sim := _super_world(base, [[0, 60]])
	_superplay(sim, 30)
	_check(sim.rubble_count() > 0 and sim.fighters[0].glad_arena_ticks > 0, "the sand rises as a wall")
	for i in range(30, 560):
		_supertick(sim, i, [])
	_check(sim.rubble_count() == 0 and sim.fighters[0].glad_arena_ticks == 0, "and falls again after 8 seconds")
	# nobody enters: an enemy outside the wall cannot reach the user
	var outside := _super_world(base, [[400, 0]])
	_superplay(outside, 30)
	for i in range(30, 200):
		var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
		inputs[1].move_dir = Facing.from_offset(-1, 0)
		outside.step(inputs)
	_check(_px(outside.fighters[1].pos.x) > 130, "nobody enters (%d px)" % _px(outside.fighters[1].pos.x))
	var sand := _super_world(_scap("arena_quake", "sandstorm"), [[0, 100]])
	_superplay(sand, 60)
	_check(sand.fighters[1].mark_ticks > 0 and _status_is(sand.fighters[1], &"slowed"), "Sandstorm slows and Marks what is inside")
	var games := _super_world(_scap("arena_quake", "the_games"), [[0, 80], [200, 0, 1]])
	_superplay(games, 24)
	var before: int = games.fighters[2].super_milli
	games.fighters[1].health_milli = 1
	var res: Array[Dictionary] = []
	GladiatorRules.on_kill(games, games.fighters[0], 0, games.fighters[1], 1, base, res)
	_check(games.fighters[2].super_milli > before, "The Games: a kill inside gives the party Super (%d to %d)" % [before, games.fighters[2].super_milli])
	var pit_skill := _scap("arena_quake", "pit_fight")
	var pit := _super_world(pit_skill, [[0, 60], [80, 0], [-80, 0]])
	pit.fighters[2].stats.max_health = 60000
	pit.fighters[2].health_milli = 60000 * 1000
	_superplay(pit, 6)
	_check(pit.fighters[0].glad_pit_target == 2, "Pit Fight keeps the strongest")
	var gone := 0
	for k in [1, 3]:
		if (pit.fighters[k].pos - pit.fighters[0].pos).length() > 200 * CombatSim.UNITS_PER_PX:
			gone += 1
	_check(gone == 2, "and throws the others out (%d)" % gone)
	_check(GladiatorRules.damage(pit, pit.fighters[0], 0, pit.fighters[2], 2, pit_skill, 1000) == 1300, "you hit it 30% harder")
	_check(GladiatorRules.damage(pit, pit.fighters[2], 2, pit.fighters[0], 0, pit_skill, 1000) == 1300, "and it hits you 30% harder")
	_check(GladiatorRules.damage(pit, pit.fighters[1], 1, pit.fighters[0], 0, pit_skill, 1000) == 1000, "not the others")


func test_titan_of_the_arena() -> void:
	var base := _super("titan_of_the_arena")
	var sim := _super_world(base, [[0, 60]])
	_superplay(sim, 20)
	_check(sim.fighters[0].buff != null and sim.fighters[0].buff.max_health_percent == 130 and sim.fighters[0].buff.hit_status != null, "you are a titan")
	_check(sim.fighters[0].buff_ticks > 600, "for twelve seconds")
	var col := _super_world(_scap("titan_of_the_arena", "colossus"), [[0, 400]])
	var cev := _superplay(col, 600)
	_check(_bursts(cev) >= 8, "Colossus: the titan's steps quake the ground (%d)" % _bursts(cev))
	_check(col.fighters[0].buff.max_health_percent == 160, "and it is bigger")
	var hands := _super_world(_scap("titan_of_the_arena", "hundred_hands"), [[0, 60]])
	_superplay(hands, 20)
	_check(hands.fighters[0].echo_ticks > 0 and hands.fighters[0].echo_hit_percent == 60, "Hundred Hands: every blow throws a spear")
	var crowd := _super_world(_scap("titan_of_the_arena", "crowds_champion"), [[0, 60]])
	_superplay(crowd, 20)
	var left: int = crowd.fighters[0].buff_ticks
	var res: Array[Dictionary] = []
	GladiatorRules.on_kill(crowd, crowd.fighters[0], 0, crowd.fighters[1], 1, base, res)
	_check(crowd.fighters[0].buff_ticks == left + 120, "Crowd's Champion: a kill adds 2 seconds (%d to %d)" % [left, crowd.fighters[0].buff_ticks])
	for _k in 10:
		GladiatorRules.on_kill(crowd, crowd.fighters[0], 0, crowd.fighters[1], 1, base, res)
	_check(crowd.fighters[0].buff_ticks == left + 120 * 6, "up to six kills")


## How many enemies a Thumbs Down felled (the \"thumb\" events with `down`).
func _felled(events: Array) -> int:
	var seen := {}
	for e in events:
		if e.get("type", "") == "thumb" and e.get("fell", false):
			seen[e.target] = true
	return seen.size()


func test_ave_imperator() -> void:
	var base := _super("ave_imperator")
	_check(base.verdict_percent == 50 and base.next_action.verdict_percent == 50, "the emperor watches every part of the show")
	var sim := _super_world(base, [[0, 300]])
	sim.fighters[1].health_milli = sim.fighters[1].max_health() * 400
	_check(GladiatorRules.damage(sim, sim.fighters[0], 0, sim.fighters[1], 1, base, 1000) == 1500, "an enemy under half Health takes 50% more")
	sim.fighters[1].health_milli = sim.fighters[1].max_health() * 900
	_check(GladiatorRules.damage(sim, sim.fighters[0], 0, sim.fighters[1], 1, base, 1000) == 1000, "a healthy one does not")
	# Thumbs Down: the cleave fells everything under half Health in a row.
	var rows := [[0, 120], [0, 190], [0, 260], [0, 330]]
	var down := _super_world(_scap("ave_imperator", "thumbs_down"), rows)
	var plain := _super_world(base, rows)
	var down_ev := []
	var plain_ev := []
	for s in [down, plain]:
		for k in [1, 2, 3, 4]:
			s.fighters[k].health_milli = s.fighters[k].max_health() * 450
		(down_ev if s == down else plain_ev).append_array(_superplay(s, 140))
	var dead_down := _felled(down_ev)
	var dead_plain := _felled(plain_ev)
	_check(dead_down > dead_plain and dead_down >= 3, "Thumbs Down fells the row (%d vs %d)" % [dead_down, dead_plain])
	# a boss is never felled
	var boss := _super_world(_scap("ave_imperator", "thumbs_down"), [[0, 120]])
	_check(down.fighters[0].supers()[0].next_action.next_action.fell or down.fighters[0].supers()[0].next_action.fell, "the last blow of the show carries it")
	_check(boss.fighters[0].supers()[0].fell == false, "and only the last")
	var guard := _super_world(_scap("ave_imperator", "imperial_guard"), [[0, 300]])
	_superplay(guard, 20)
	var legion := guard.projectiles.filter(func(p): return p.action.projectile.familiar)
	_check(legion.size() == 4, "Imperial Guard: four legionaries (%d)" % legion.size())
	var triumph := _super_world(_scap("ave_imperator", "triumph"), [[0, 200]])
	var tev := _superplay(triumph, 80)
	_check(_bursts(tev) >= 6, "Triumph: javelins along the dash (%d)" % _bursts(tev))
	var cold := _super_world(base, [[0, 200]])
	_check(_bursts(_superplay(cold, 80)) == 0, "a plain dash has none")


func test_runs_are_deterministic() -> void:
	var out := []
	for run in 2:
		var sim := _world(_skill("whirling_halberd"), [[0, 45]], 80, 80)
		out.append(_hits_on(_play(sim, 70), 1))
	_check(out[0] == out[1], "same run, same hits (%s vs %s)" % [out[0], out[1]])
