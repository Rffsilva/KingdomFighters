extends SceneTree
## Headless tests for the rest of the boss reworks (docs/design/boss-uniques.md, Part 1): Throk's Hunted player,
## Murkgut's submerge, Azrakul's Heat gauge, Frostgrim's ice walls, Nyssara's bouncing beam and Skarn's eggs. Run with:
##   godot --headless --path . --script res://tests/test_boss_reworks.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const U := CombatSim.UNITS_PER_PX

var _failures: Array[String] = []


func _init() -> void:
	_test_hunted()
	_test_heat_gauge()
	_test_submerge()
	_test_ice_walls()
	_test_bouncing_beam()
	_test_eggs()
	_test_bloodrage_ramp()
	_test_thrown_axe()
	_test_raise_the_fallen()
	_test_siege_gate()
	_test_rubble()
	_test_plague_and_frenzy()
	_test_whiteout()
	_test_unbound()
	_test_blink()
	_test_closing_ring()
	_test_ghost_wail_sacrifice()
	_test_verdict_follows()
	_test_molt()
	_test_avalanche()
	_test_endless_beam()
	_test_sweeping_breath()
	_test_dry_stone()
	_test_whisper()
	_test_forge_anvils()
	_test_throk_fists()
	_test_burning_floor()
	_test_flight()
	_test_data()
	if _failures.is_empty():
		print("test_boss_reworks: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _unit(id: StringName) -> UnitData:
	return load("res://data/units/%s.tres" % id)


func _boss_stats(id: StringName, race: StringName) -> FighterStats:
	return DungeonRunner.soldier_stats(load("res://data/races/%s.tres" % race), id, 20)


## A boss at (300, 0) facing west and `players` players, all on a big empty floor.
func _sim(id: StringName, race: StringName, players: Array[Vector2i]) -> CombatSim:
	var config: SimConfig = CONFIG.duplicate()
	config.arena_half_width = 2000
	config.arena_half_height = 2000
	config.loot = null
	var sim := CombatSim.new(config, 5)
	for at in players:
		var p: FighterStats = PLAYER.duplicate()
		p.team = 1
		p.max_health = 100000
		p.refill_on_ko = false
		sim.add_fighter(p, at, 0)
	sim.add_fighter(_boss_stats(id, race), Vector2i(300, 0), 4)
	return sim


func _step(sim: CombatSim, ticks: int) -> void:
	for k in ticks:
		var inputs: Array[SimInput] = []
		for i in sim.fighters.size():
			inputs.append(SimInput.new())
		sim.step(inputs)


func _test_hunted() -> void:
	var sim := _sim(&"orc_warchief", &"orc", [Vector2i(-300, 0), Vector2i(-600, 100)])
	var boss := sim.fighters[2]
	_step(sim, 3)
	_check(boss.hunt_index == 0 or boss.hunt_index == 1, "Throk picks a player to hunt")
	var prey := boss.hunt_index
	var other := 1 - prey
	# Even when the other player stands right next to him, he goes for his prey.
	sim.fighters[other].pos = boss.pos + Vector2i(-80, 0) * U
	sim.fighters[prey].pos = Vector2i(-900, 0) * U
	_check(sim.nearest_opponent(2) == prey, "he hunts the marked player, not the nearest")
	_step(sim, 12 * 60 + 5)
	_check(boss.hunt_index != prey, "after twelve seconds he marks the next")
	var next := boss.hunt_index
	sim.hazard_hit(next, 99999999)
	_step(sim, 3)
	_check(boss.hunt_index != next, "when his prey falls he turns to the other")
	var a := _sim(&"orc_warchief", &"orc", [Vector2i(-300, 0), Vector2i(-600, 100)])
	var b := _sim(&"orc_warchief", &"orc", [Vector2i(-300, 0), Vector2i(-600, 100)])
	_step(a, 900)
	_step(b, 900)
	_check(a.snapshot() == b.snapshot(), "a hunt is deterministic")


func _test_bloodrage_ramp() -> void:
	var sim := _sim(&"orc_warchief", &"orc", [Vector2i(-300, 0)])
	var boss := sim.fighters[1]
	_check(BossRules.ramp_percent(boss, true) == 100, "at full Health Throk's ramp adds nothing")
	boss.health_milli = boss.max_health() * 1000 * 45 / 100
	var unit := _unit(&"orc_warchief")
	_check(BossRules.ramp_steps(boss) == 5, "at 45%% Health the ramp is five steps (got %d)" % BossRules.ramp_steps(boss))
	_check(BossRules.ramp_percent(boss, true) == 100 + 5 * unit.ramp_damage_percent, "his hits grow by the step")
	_check(BossRules.ramp_percent(boss, false) == 100 + 5 * unit.ramp_area_percent, "and his ring reaches further")
	var whirl: ActionData = load("res://data/bosses/warchief/whirling_axes.tres")
	var full: int = sim.hit_damage_milli(boss, whirl, true) if sim.has_method("hit_damage_milli") else 0
	var told := false
	sim.step([SimInput.new(), SimInput.new()] as Array[SimInput])
	for e in sim.events:
		if e.type == "boss_ramp" and e.steps == 5:
			told = true
	_check(told, "the view is told when the ramp climbs")
	_check(BossRules.ramp_percent(sim.fighters[0], true) == 100 and full >= 0, "a player has no ramp")


func _test_thrown_axe() -> void:
	var hurl: ActionData = load("res://data/bosses/warchief/hurl_the_axe.tres")
	_check(hurl.projectile.returns and hurl.min_boss_phase == 3, "the axe returns, and he only throws it in his last phase")
	var sim := _sim(&"orc_warchief", &"orc", [Vector2i(-100, 0)])
	var boss := sim.fighters[1]
	_check(not sim.can_start(boss, hurl), "not before the last phase")
	boss.boss_phase = 3
	boss.ai_cooldown = 100000
	boss.facing = 4
	boss.buffered = hurl
	boss.buffer_ticks = 10
	var hits := 0
	var far := 0
	var seen := false
	var turned := false
	for k in 400:
		boss.ai_cooldown = 100000
		_step(sim, 1)
		for e in sim.events:
			if e.type == "hit" and e.get("target", -1) == 0:
				hits += 1
			if e.type == "boomerang_turn":
				turned = true
		for p in sim.projectiles:
			if p.action == hurl:
				seen = true
				far = maxi(far, absi(p.pos.x - boss.pos.x) / U)
		if seen and sim.projectiles.is_empty():
			break
	_check(seen and turned, "the axe flies and turns")
	_check(far > 300, "it goes a long way out (%d px)" % far)
	_check(sim.projectiles.is_empty(), "and ends in his hand")
	_check(hits >= 2, "it hits on the way out and on the way back (%d hits)" % hits)


func _test_raise_the_fallen() -> void:
	var sim := _sim(&"orc_bonecaller", &"orc", [Vector2i(-900, 0)])
	var boss := sim.fighters[1]
	var grunt := sim.add_fighter(DungeonRunner.soldier_stats(load("res://data/races/orc.tres"), &"grunt", 12), Vector2i(200, 100), 0)
	sim.fighters[grunt].stats.team = boss.stats.team
	var raise: ActionData = load("res://data/bosses/bonecaller/raise_the_fallen.tres")
	# Nothing dead on the floor: nothing rises.
	_step(sim, 200)
	boss.boss_queue.append(raise)
	var rose := 0
	for k in 200:
		boss.ai_cooldown = 100000
		sim.fighters[grunt].ai_cooldown = 100000
		_step(sim, 1)
		for e in sim.events:
			if e.type == "raise_fallen":
				rose += 1
	_check(rose == 0, "with no corpse on the floor nothing rises")
	sim.hazard_hit(grunt, 99999999)
	_step(sim, 2)
	_check(sim.fighters[grunt].lies_dead(), "the grunt lies dead")
	boss.boss_queue.append(raise)
	for k in 200:
		boss.ai_cooldown = 100000
		_step(sim, 1)
		for e in sim.events:
			if e.type == "raise_fallen" and e.target == grunt:
				rose += 1
	_check(rose == 1 and sim.fighters[grunt].status != FighterState.Status.KO, "Grasha raises the corpse as a ghost")
	_check(sim.fighters[grunt].health_milli == sim.fighters[grunt].max_health() * 10 * raise.raise_health_percent
		or sim.fighters[grunt].health_milli > 0, "with a share of its Health")
	sim.hazard_hit(grunt, 99999999)
	_step(sim, 2)
	boss.boss_queue.append(raise)
	for k in 200:
		boss.ai_cooldown = 100000
		_step(sim, 1)
	_check(sim.fighters[grunt].lies_dead(), "a ghost that falls stays down")
	var unit := _unit(&"orc_bonecaller")
	_check(unit.phases.size() == 4 and unit.phases[3].action.self_buff != null and unit.phases[3].action.raise_fallen > 0,
		"his last phase is the Ghost Walk")


func _test_siege_gate() -> void:
	var unit := _unit(&"orc_siegebreaker")
	var ram: ActionData = load("res://data/bosses/siegebreaker/ram_charge.tres")
	var gate: ActionData = load("res://data/bosses/siegebreaker/gate_charge.tres")
	_check(unit.specials.has(gate) and unit.phases.size() == 3 and unit.phases[1].health_percent == 50, "Dukar takes up the gate at half Health")
	var sim := _sim(&"orc_siegebreaker", &"orc", [Vector2i(-300, 0)])
	var boss := sim.fighters[1]
	_check(sim.can_start(boss, ram) and not sim.can_start(boss, gate), "before it he charges bare")
	boss.boss_phase = 2
	_check(sim.can_start(boss, gate) and not sim.can_start(boss, ram), "with it he only charges behind the slab")
	_check(gate.wall_crash_frames > ram.wall_crash_frames and gate.startup < ram.startup, "faster, and a wall stops him for longer")
	boss.facing = 4
	boss.ai_cooldown = 100000
	boss.boss_queue.append(gate)
	var guarded := false
	for k in gate.startup + gate.active + 20:
		boss.ai_cooldown = 100000
		_step(sim, 1)
		if boss.status == FighterState.Status.ACTION and boss.action == gate and boss.guards_from(4):
			guarded = true
			_check(not boss.guards_from(0), "the slab guards his front only")
	_check(guarded, "the slab guards him while he charges")


func _test_rubble() -> void:
	var sim := _sim(&"troll_mountain", &"troll", [Vector2i(-300, 0)])
	var boss := sim.fighters[1]
	var rockfall: ActionData = load("res://data/bosses/mogrash/rockfall.tres")
	_check(rockfall.projectile.rubble_px > 0, "Rockfall leaves rubble")
	boss.boss_queue.append(rockfall)
	for k in 300:
		boss.ai_cooldown = 100000
		_step(sim, 1)
	_check(sim.rubble_count() >= 3 and sim.rubble_count() <= rockfall.projectile.rubble_max,
		"heaps stand where the boulders fell (%d)" % sim.rubble_count())
	var rect := Rect2i(sim.rubble[0], sim.rubble[1], sim.rubble[2], sim.rubble[3])
	var p := sim.fighters[0]
	p.pos = rect.get_center() * U
	_step(sim, 2)
	_check(not rect.has_point(p.pos / U), "a heap stops a body")
	var saved := sim.save_state()
	var count := sim.rubble_count()
	sim.rubble = PackedInt32Array()
	sim.load_state(saved)
	_check(sim.rubble_count() == count, "the rubble is part of the saved state")
	for k in 8:
		sim.add_rubble(Rect2i(900 + k * 60, 900, 40, 40), 600, 6)
	_check(sim.rubble_count() == 6, "past six heaps the oldest crumbles")
	sim.rubble = PackedInt32Array()
	sim.add_rubble(Rect2i(0, 0, 10, 10), 3, 6)
	_step(sim, 5)
	_check(sim.rubble_count() == 0, "a heap crumbles when its time runs out")


func _test_plague_and_frenzy() -> void:
	var unit := _unit(&"troll_bog")
	_check(unit.plague_status != null and unit.plague_radius_px > 0, "Murkgut's poison is a plague")
	var sim := _sim(&"troll_bog", &"troll", [Vector2i(-700, 0), Vector2i(-760, 0), Vector2i(-700, 900)])
	var boss := sim.fighters[3]
	sim.apply_status(sim.fighters[0], unit.plague_status)
	for k in unit.plague_seconds * 60 + 2:
		boss.ai_cooldown = 100000
		_step(sim, 1)
	_check(sim.fighters[1].status_effect == unit.plague_status, "the poison jumps to a fighter who stands close")
	_check(sim.fighters[2].status_effect != unit.plague_status, "but not to one far away")
	_check(boss.status_effect != unit.plague_status, "and never to Murkgut himself")
	# Rot Frenzy: from his last phase he leaves pools where he walks.
	_check(unit.frenzy_phase == 2 and unit.frenzy_pool != null and unit.phases[1].action.summon_count == 0,
		"his last phase is the Rot Frenzy, with no more trolls from the swamp")
	var before := sim.projectiles.size()
	boss.boss_phase = 2
	var pools := 0
	for k in 240:
		boss.ai_cooldown = 100000
		boss.pos += Vector2i(-3, 0) * U
		_step(sim, 1)
		for e in sim.events:
			if e.type == "frenzy_pool":
				pools += 1
	_check(pools >= 5 and sim.projectiles.size() > before, "he leaves a pool every few steps (%d)" % pools)
	var a := _sim(&"troll_bog", &"troll", [Vector2i(-300, 0)])
	var b := _sim(&"troll_bog", &"troll", [Vector2i(-300, 0)])
	a.fighters[1].boss_phase = 2
	b.fighters[1].boss_phase = 2
	_step(a, 600)
	_step(b, 600)
	_check(a.snapshot() == b.snapshot(), "the frenzy is deterministic")


func _test_whiteout() -> void:
	var unit := _unit(&"troll_frost")
	var white: ActionData = unit.phases[1].action
	_check(white.shatter_walls and white.summon_count == 0 and unit.blizzard_phase == 2, "Frostgrim's last phase is the Whiteout")
	var sim := _sim(&"troll_frost", &"troll", [Vector2i(-300, 0), Vector2i(-900, 900)])
	var boss := sim.fighters[2]
	sim.add_ice_wall(Rect2i(-340, -100, 36, 200), 6000)
	sim.add_ice_wall(Rect2i(600, 600, 200, 36), 6000)
	var hurt: Array[int] = []
	boss.boss_queue.append(white)
	var burst := 0
	for k in 200:
		boss.ai_cooldown = 100000
		boss.wall_ticks = 100000
		_step(sim, 1)
		for e in sim.events:
			if e.type == "ice_shatter":
				burst += 1
			if e.type == "hazard":
				hurt.append(e.target)
	_check(burst == 2 and sim.ice_wall_count() == 0, "every wall bursts at once (%d)" % burst)
	_check(hurt.has(0), "whoever stands by a wall is hit by the shrapnel")
	_check(not hurt.has(1) and not hurt.has(2), "and whoever stands clear is not, nor Frostgrim")


func _test_heat_gauge() -> void:
	var sim := _sim(&"demon_forgelord", &"demon", [Vector2i(-300, 0)])
	var boss := sim.fighters[1]
	var unit := _unit(&"demon_forgelord")
	_check(unit.heat_max > 0 and unit.heat_vent != null, "Azrakul has a Heat gauge and a vent")
	# A landed hit adds heat.
	sim.fighters[0].pos = boss.pos + Vector2i(-90, 0) * U
	boss.buffered = unit.weapon.light_attack
	boss.buffer_ticks = 10
	_step(sim, 60)
	_check(boss.boss_heat >= unit.heat_per_hit, "a hit he lands adds heat (%d)" % boss.boss_heat)
	# At full heat he vents, and the gauge empties.
	boss.boss_heat = unit.heat_max
	var vented := false
	for k in 400:
		_step(sim, 1)
		for e in sim.events:
			if e.type == "heat_vent":
				vented = true
		if vented:
			break
	_check(vented and boss.boss_heat == 0, "at full heat he vents and the gauge empties")
	_check(unit.heat_vent.area_radius > 190 - 1 and unit.heat_vent.next_action != null, "the vent is a huge ring with lava after")


func _test_unbound() -> void:
	var unit := _unit(&"demon_forgelord")
	_check(unit.unbound_phase == 2 and unit.phases[1].health_percent == 30 and unit.phases[1].action.summon_count == 0,
		"Azrakul is Unbound at 30%, and calls nobody for it")
	_check(unit.unbound_vent.area_radius > unit.heat_vent.area_radius, "the Unbound vent is a bigger ring")
	_check(unit.unbound_vent.next_action.projectile.lifetime > unit.heat_vent.next_action.projectile.lifetime * 3,
		"and its lava stays far longer")
	var sim := _sim(&"demon_forgelord", &"demon", [Vector2i(-300, 0)])
	var boss := sim.fighters[1]
	_check(BossRules.heat_per_hit(boss) == unit.heat_per_hit and not BossRules.unbound(boss), "bound, a hit adds the plain heat")
	boss.boss_phase = 2
	_check(BossRules.unbound(boss) and BossRules.heat_per_hit(boss) == unit.heat_per_hit * 2, "Unbound, twice as much")
	boss.boss_heat = unit.heat_max
	var vent := &""
	var pools := 0
	for k in 400:
		boss.ai_cooldown = 100000
		_step(sim, 1)
		if boss.status == FighterState.Status.ACTION and boss.action == unit.unbound_vent:
			vent = boss.action.id
		pools = maxi(pools, sim.projectiles.size())
	_check(vent == &"unbound_vent", "a full gauge fires the Unbound Vent")
	_check(pools >= 5, "and lava floods the floor (%d pools)" % pools)
	_check(boss.boss_heat == 0, "the vent's own hits add no heat (%d)" % boss.boss_heat)


func _test_blink() -> void:
	var unit := _unit(&"demon_ashwitch")
	_check(unit.blink_range_px > 0 and unit.blink_double == &"ash_double" and unit.veil_phase == 3, "Vexara blinks, leaves doubles, and veils the room last")
	var sim := _sim(&"demon_ashwitch", &"demon", [Vector2i(-300, 0)])
	var boss := sim.fighters[1]
	boss.boss_phase = 1
	boss.boss_queue.clear()
	boss.ai_cooldown = 100000
	var early := false
	for k in 30:
		_step(sim, 1)
		for e in sim.events:
			if e.type == "blink":
				early = true
	_check(not early, "nobody near: she stays")
	var p := sim.fighters[0]
	p.pos = boss.pos + Vector2i(-100, 0) * U
	var from := boss.pos
	var to := boss.pos
	var blinked := false
	var doubles := 0
	var at := Vector2i.ZERO
	for k in 10:
		boss.ai_cooldown = 100000
		_step(sim, 1)
		for e in sim.events:
			if e.type == "blink":
				blinked = true
				to = e.to
			if e.type == "summon" and e.unit == &"ash_double":
				doubles = e.count
				at = e.at
	var gone: int = int((to - from).length()) / U
	_check(blinked and absi(gone - unit.blink_distance_px) <= 2, "a player comes close: she is gone, %d px away" % gone)
	_check(to.x > from.x, "away from the player")
	_check(doubles == 1 and at == from / U, "one double stands where she was")
	var cloud := false
	for pr in sim.projectiles:
		if pr.action == unit.blink_cloud and pr.pos == from:
			cloud = true
	_check(cloud, "in a cloud of burning ash")
	p.pos = boss.pos + Vector2i(-100, 0) * U
	var again := false
	for k in 60:
		boss.ai_cooldown = 100000
		_step(sim, 1)
		for e in sim.events:
			if e.type == "blink":
				again = true
	_check(not again, "she cannot blink again at once")
	boss.blink_ticks = 0
	boss.boss_phase = 2
	p.pos = boss.pos + Vector2i(-100, 0) * U
	doubles = 0
	for k in 10:
		boss.ai_cooldown = 100000
		_step(sim, 1)
		for e in sim.events:
			if e.type == "summon" and e.unit == &"ash_double":
				doubles = e.count
	_check(doubles == 2, "from 66%% she leaves two (%d)" % doubles)
	# A wall behind her: she goes another way, never through it.
	var config: SimConfig = CONFIG.duplicate()
	config.arena_half_width = 2000
	config.arena_half_height = 2000
	config.loot = null
	config.walls = [Rect2i(400, -600, 60, 1200)]
	var walled := CombatSim.new(config, 5)
	var pl: FighterStats = PLAYER.duplicate()
	pl.team = 1
	walled.add_fighter(pl, Vector2i(200, 0), 0)
	walled.add_fighter(_boss_stats(&"demon_ashwitch", &"demon"), Vector2i(300, 0), 4)
	var w := walled.fighters[1]
	w.boss_phase = 1
	w.boss_queue.clear()
	for k in 10:
		w.ai_cooldown = 100000
		_step(walled, 1)
	_check(w.pos != Vector2i(300, 0) * U and w.pos.x < 400 * U, "a wall behind her: she blinks to the side, not through it")


func _test_closing_ring() -> void:
	var unit := _unit(&"demon_pitwarden")
	_check(unit.ring_phase == 1 and unit.ring_end_px < unit.ring_start_px, "Malphas closes the pit at 66%")
	var twin: ActionData = load("res://data/bosses/malphas/twin_chains.tres")
	var lash: ActionData = load("res://data/bosses/malphas/chain_lash.tres")
	var sim := _sim(&"demon_pitwarden", &"demon", [Vector2i(200, 0), Vector2i(300 - unit.ring_start_px - 100, 0)])
	var boss := sim.fighters[2]
	_check(sim.can_start(boss, lash) and not sim.can_start(boss, twin), "one chain before the last phase")
	_check(BossRules.ring_radius_px(boss) < 0, "no ring before its phase")
	boss.boss_phase = 1
	var burnt: Array[int] = []
	for k in 130:
		boss.ai_cooldown = 100000
		boss.boss_queue.clear()
		_step(sim, 1)
		for e in sim.events:
			if e.type == "ring_burn":
				burnt.append(e.target)
	_check(boss.ring_on and boss.ring_center == Vector2i(300, 0) * U, "the ring closes round where he stood")
	_check(burnt.count(1) == 2 and not burnt.has(0) and not burnt.has(2), "whoever is outside burns every second, the rest do not")
	var early := BossRules.ring_radius_px(boss)
	boss.ring_ticks = unit.ring_seconds * 60 + 500
	_check(early < unit.ring_start_px and early > unit.ring_end_px and BossRules.ring_radius_px(boss) == unit.ring_end_px,
		"it shrinks to its smallest and stops")
	boss.boss_phase = 2
	_check(sim.can_start(boss, twin), "two chains in the last phase")
	var all: ActionData = load("res://data/bosses/malphas/verdict_for_all.tres")
	_check(sim.can_start(boss, all) and all.projectile.rain_count >= 4, "and a verdict on everyone")
	var a := _sim(&"demon_pitwarden", &"demon", [Vector2i(-600, 0)])
	var b := _sim(&"demon_pitwarden", &"demon", [Vector2i(-600, 0)])
	a.fighters[1].boss_phase = 1
	b.fighters[1].boss_phase = 1
	_step(a, 200)
	_step(b, 200)
	_check(a.snapshot() == b.snapshot(), "the ring is deterministic")


func _test_burning_floor() -> void:
	var skarn := _unit(&"dragonkin_ember")
	_check(skarn.floor_phase == skarn.phases.size() and skarn.phases[-1].health_percent == 25 and skarn.phases[-1].action.summon_count == 0,
		"Skarn's Inferno comes at 25%, and calls nobody")
	_check(skarn.frenzy_phase == 1 and skarn.frenzy_pool != null, "from 66% he leaves embers where he walks")
	var nyssara := _unit(&"dragonkin_frost")
	_check(nyssara.floor_phase == nyssara.phases.size() and nyssara.floor_look == &"frost" and nyssara.phases[-1].action.summon_count == 0,
		"Nyssara's last phase is Absolute Zero")
	var sim := _sim(&"dragonkin_ember", &"dragonkin", [Vector2i(-600, 0), Vector2i(300, 0)])
	var boss := sim.fighters[2]
	_check(BossRules.floor_spots(boss).is_empty(), "no islands before the floor is lit")
	boss.boss_phase = skarn.floor_phase
	boss.boss_queue.clear()
	boss.ai_cooldown = 100000
	_step(sim, 1)
	var spots := BossRules.floor_spots(boss)
	_check(spots.size() == 3, "three islands (%d)" % spots.size())
	var apart := true
	for k in spots.size():
		var d: int = int(Vector2(spots[k] - boss.floor_center).length()) / U
		if absi(d - skarn.floor_spread_px) > 3:
			apart = false
		for j in k:
			if Vector2(spots[k] - spots[j]).length() < skarn.floor_island_px * 2 * U:
				apart = false
	_check(apart, "set evenly round where he stood, clear of each other")
	sim.fighters[1].pos = spots[0]
	var burnt: Array[int] = []
	var warned := true
	for k in (skarn.floor_warn_seconds + 2) * 60 + 5:
		boss.ai_cooldown = 100000
		boss.boss_queue.clear()
		sim.fighters[1].pos = spots[0]
		sim.fighters[0].pos = Vector2i(-600, 0) * U
		_step(sim, 1)
		for e in sim.events:
			if e.type == "floor_burn":
				burnt.append(e.target)
				if boss.floor_ticks < skarn.floor_warn_seconds * 60:
					warned = false
	_check(warned and burnt.count(0) >= 2, "after the warning the floor burns whoever is off the islands, every second (%d)" % burnt.count(0))
	_check(not burnt.has(1) and not burnt.has(2), "and neither who stands on one nor Skarn")
	var a := _sim(&"dragonkin_frost", &"dragonkin", [Vector2i(-600, 0)])
	var b := _sim(&"dragonkin_frost", &"dragonkin", [Vector2i(-600, 0)])
	a.fighters[1].boss_phase = nyssara.floor_phase
	b.fighters[1].boss_phase = nyssara.floor_phase
	_step(a, 400)
	_step(b, 400)
	_check(a.fighters[1].floor_on and a.snapshot() == b.snapshot(), "the floor is deterministic")
	var slowed := false
	for k in 200:
		_step(a, 1)
		if a.fighters[0].status_effect == nyssara.floor_status:
			slowed = true
	_check(slowed, "Absolute Zero chills whoever is away from the braziers")


func _test_flight() -> void:
	var unit := _unit(&"dragonkin_wyrm")
	var flight: ActionData = unit.phases[0].action
	var storm: ActionData = unit.phases[1].action
	_check(flight.summon_count == 0 and storm.summon_count == 0, "Vyrathax calls nobody: he flies")
	_check(flight.next_action != null and flight.next_action.next_action != null and flight.next_action.next_action.area_radius > 0,
		"a flight is a lane of fire, a second across it, and a landing")
	_check(unit.ring_phase == 2 and storm.self_buff != null, "the second flight is the Dragonstorm: the ring closes")
	var lane := flight.projectile
	var cross := flight.next_action.projectile
	_check(lane.rain_lane_px > 0 and cross.rain_lane_turn == 2, "the lanes cross")
	var sim := _sim(&"dragonkin_wyrm", &"dragonkin", [Vector2i(-300, 0)])
	var boss := sim.fighters[1]
	boss.boss_queue.append(flight)
	var up := 0
	var hit_in_air := false
	var drops: Array[Vector2i] = []
	var seen := {}
	var landed := false
	var start := boss.pos
	for k in 500:
		boss.ai_cooldown = 100000
		_step(sim, 1)
		if boss.status == FighterState.Status.ACTION and boss.action == flight.next_action:
			up += 1
			if not boss.is_invulnerable():
				hit_in_air = true
		for pr in sim.projectiles:
			if pr.action == flight and not seen.has(pr):
				seen[pr] = true
				drops.append(pr.pos)
		if boss.status == FighterState.Status.ACTION and boss.action == flight.next_action.next_action and boss.action_tick >= boss.action.startup:
			landed = true
	_check(up > 0 and not hit_in_air, "nothing can reach him while he is up")
	_check(drops.size() == lane.rain_count, "the lane is %d drops (%d)" % [lane.rain_count, drops.size()])
	var straight := true
	for d in drops:
		if d.y != drops[0].y:
			straight = false
	_check(straight and drops.size() > 1 and absi(drops[1].x - drops[0].x) == lane.rain_lane_px * U, "in one straight line, evenly apart")
	_check(landed and boss.pos != start, "then he comes down somewhere else")


func _test_submerge() -> void:
	var sim := _sim(&"troll_bog", &"troll", [Vector2i(-300, 0)])
	var boss := sim.fighters[1]
	var swim: ActionData = load("res://data/bosses/murkgut/submerge.tres")
	boss.pos = Vector2i(80, 0) * U
	boss.buffered = swim
	boss.buffer_ticks = 10
	var start_gap: int = absi(boss.pos.x - sim.fighters[0].pos.x) / U
	var invulnerable_ticks := 0
	var erupted := false
	var hurt_before: int = sim.fighters[0].health_milli
	for k in 260:
		_step(sim, 1)
		if boss.is_invulnerable():
			invulnerable_ticks += 1
		for e in sim.events:
			if e.type == "hit" and e.attacker == 1 and e.action == swim.id:
				erupted = true
	var gap: int = absi(boss.pos.x - sim.fighters[0].pos.x) / U
	_check(invulnerable_ticks >= 60, "Murkgut cannot be hit while he swims (%d frames)" % invulnerable_ticks)
	_check(gap < start_gap - 200, "he swims toward the player (gap %d from %d)" % [gap, start_gap])
	_check(erupted or sim.fighters[0].health_milli < hurt_before, "and erupts where he stops")


func _test_ice_walls() -> void:
	var sim := _sim(&"troll_frost", &"troll", [Vector2i(-300, 0)])
	var boss := sim.fighters[1]
	var unit := _unit(&"troll_frost")
	_check(unit.wall_seconds > 0, "Frostgrim raises ice walls")
	_step(sim, unit.wall_seconds * 60 + 5)
	_check(sim.ice_wall_count() >= 1, "a wall of ice stands after %d s" % unit.wall_seconds)
	# A body inside it is pushed out and cannot walk back through.
	var rect := Rect2i(sim.ice_walls[0], sim.ice_walls[1], sim.ice_walls[2], sim.ice_walls[3])
	var player := sim.fighters[0]
	player.pos = Vector2i(rect.position.x + rect.size.x / 2, rect.position.y + rect.size.y / 2) * U
	_step(sim, 2)
	var px := player.pos / U
	_check(not rect.has_point(px), "the wall pushes a body out of itself")
	# Save, load, and expire.
	var saved := sim.save_state()
	var count := sim.ice_wall_count()
	_step(sim, unit.wall_life_seconds * 60 + 10)
	sim.load_state(saved)
	_check(sim.ice_wall_count() == count, "the walls are part of the saved state")
	var walls_left := PackedInt32Array()
	sim.ice_walls = walls_left
	sim.add_ice_wall(Rect2i(0, 0, 10, 10), 3)
	_step(sim, 5)
	_check(sim.ice_wall_count() == 0, "a wall shatters when its time runs out")
	var a := _sim(&"troll_frost", &"troll", [Vector2i(-300, 0)])
	var b := _sim(&"troll_frost", &"troll", [Vector2i(-300, 0)])
	_step(a, 1200)
	_step(b, 1200)
	_check(a.snapshot() == b.snapshot(), "walls are deterministic")


func _test_bouncing_beam() -> void:
	var sim := _sim(&"dragonkin_frost", &"dragonkin", [Vector2i(-600, 900)])
	var boss := sim.fighters[1]
	boss.pos = Vector2i(0, 0)
	boss.facing = 0
	boss.boss_phase = 4
	var race: RaceData = load("res://data/races/dragonkin.tres")
	var a := sim.add_fighter(DungeonRunner.soldier_stats(race, &"frost_crystal", 20), Vector2i(300, 0), 0)
	var b := sim.add_fighter(DungeonRunner.soldier_stats(race, &"frost_crystal", 20), Vector2i(300, 500), 0)
	# The player stands far out of the boss's reach: only the bounced beam can hurt them.
	sim.fighters[0].pos = Vector2i(900, 0) * U
	var beam: ActionData = load("res://data/bosses/nyssara/frost_beam.tres")
	boss.buffered = beam
	boss.buffer_ticks = 10
	var bounced: Array = []
	var burned := false
	for k in 200:
		_step(sim, 1)
		for e in sim.events:
			if e.type == "beam":
				bounced = e.points
			if e.type == "hazard" and e.target == 0:
				burned = true
	_check(bounced.size() >= 4, "the beam bends off the crystals (%d points)" % bounced.size())
	_check(burned, "and hurts a player on the bounced line")
	_check(a >= 0 and b >= 0 and beam.beam_bounces > 0, "Nyssara's Frost Beam has bounces")
	# Without crystals the beam is only a line.
	var plain := _sim(&"dragonkin_frost", &"dragonkin", [Vector2i(-600, 900)])
	plain.fighters[1].pos = Vector2i(0, 0)
	plain.fighters[1].facing = 0
	plain.fighters[1].boss_phase = 4
	plain.fighters[1].buffered = beam
	plain.fighters[1].buffer_ticks = 10
	var points := 0
	for k in 200:
		_step(plain, 1)
		for e in plain.events:
			if e.type == "beam":
				points = e.points.size()
	_check(points <= 2, "with no crystal the beam does not bounce")


func _test_eggs() -> void:
	var theme: DungeonTheme = load("res://data/dungeons/themes/crypt.tres")
	var map := DungeonGenerator.generate(theme, 4, 7, 1, 10)
	var config: SimConfig = CONFIG.duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_size_px().x
	config.arena_half_height = map.half_size_px().y
	var sim := CombatSim.new(config, 5)
	var stats: FighterStats = PLAYER.duplicate()
	stats.refill_on_ko = false
	var p := sim.add_fighter(stats, map.tile_to_px(map.start_tiles[0]), 0)
	var players: Array[int] = [p]
	var runner := DungeonRunner.new(map, theme, sim, players)
	var room: int = map.boss_room
	sim.fighters[0].pos = map.tile_to_px(map.rooms[room].rect.get_center()) * U
	runner.step()
	var boss := -1
	for m in runner.rooms[room].monsters:
		if runner._spawn_of[m].rank == &"boss":
			boss = m
	_check(boss >= 0, "the boss is there")
	sim.events.append({"type": "summon", "fighter": boss, "unit": &"dragon_egg", "count": 2})
	runner.step()
	var eggs: Array = runner._eggs.keys()
	_check(eggs.size() == 2, "the Clutch lays two eggs (%d)" % eggs.size())
	var count := sim.fighters.size()
	# One egg is smashed in time; the other hatches.
	sim.hazard_hit(eggs[0], 99999999)
	var guard: Array[SimInput] = [SimInput.new()]
	for k in DungeonRunner.EGG_HATCH_TICKS + 5:
		sim.step(guard)
		sim.fighters[0].health_milli = sim.fighters[0].max_health() * 1000
		runner.step()
	var wyrmlings := 0
	for i in range(count, sim.fighters.size()):
		if sim.fighters[i].stats.unit != null and sim.fighters[i].stats.unit.id == &"wyrmling":
			wyrmlings += 1
	_check(wyrmlings == 1, "the smashed egg hatches nothing, the other hatches a wyrmling (%d)" % wyrmlings)
	_check(runner._eggs.is_empty(), "no egg is left waiting")


func _test_data() -> void:
	var skarn := _unit(&"dragonkin_ember")
	var laid := false
	for ph in skarn.phases:
		if ph.action != null and ph.action.summon_unit == &"dragon_egg":
			laid = true
	_check(laid, "Skarn's Clutch phase lays dragon eggs")
	var nyssara := _unit(&"dragonkin_frost")
	var stands := false
	for ph in nyssara.phases:
		if ph.action != null and ph.action.summon_unit == &"frost_crystal":
			stands = true
	_check(stands, "Nyssara raises frost crystals")
	_check(_unit(&"frost_crystal") != null and _unit(&"frost_crystal").category == UnitData.Category.SOLDIER, "a crystal is a helper unit")
	_check(_unit(&"orc_warchief").hunts, "Throk hunts")


## Ghost Wail eats Grasha's raised dead: they fall for good and the Wail hits harder for each.
func _test_ghost_wail_sacrifice() -> void:
	var wail: ActionData = load("res://data/bosses/bonecaller/ghost_wail.tres")
	_check(wail.sacrifice_raised_percent > 0, "the Ghost Wail sacrifices")
	var sim := _sim(&"orc_bonecaller", &"orc", [Vector2i(-900, 0)])
	var boss := sim.fighters[1]
	var plain := sim.hit_damage_milli(boss, wail, true)
	var ghosts: Array[int] = []
	for k in 2:
		var g := sim.add_fighter(DungeonRunner.soldier_stats(load("res://data/races/orc.tres"), &"grunt", 12), Vector2i(700, 300 + 100 * k), 0)
		sim.fighters[g].stats.team = boss.stats.team
		sim.fighters[g].raised = true
		ghosts.append(g)
	var bystander := sim.add_fighter(DungeonRunner.soldier_stats(load("res://data/races/orc.tres"), &"grunt", 12), Vector2i(700, -300), 0)
	sim.fighters[bystander].stats.team = boss.stats.team
	boss.boss_queue.append(wail)
	var eaten := 0
	var fed := 0
	for k in 200:
		boss.ai_cooldown = 100000
		for i in sim.fighters.size():
			if i > 1:
				sim.fighters[i].ai_cooldown = 100000
		_step(sim, 1)
		for e in sim.events:
			if e.type == "sacrifice":
				eaten += 1
		if boss.action == wail and boss.status == FighterState.Status.ACTION:
			fed = maxi(fed, sim.hit_damage_milli(boss, wail, true))
	_check(eaten == 2, "both ghosts fall into the Wail (%d)" % eaten)
	for g in ghosts:
		_check(sim.fighters[g].lies_dead() or sim.fighters[g].status == FighterState.Status.KO, "a sacrificed ghost is dead")
	_check(sim.fighters[bystander].status != FighterState.Status.KO and not sim.fighters[bystander].lies_dead(), "a soldier never raised is spared")
	_check(fed == plain * (100 + 2 * wail.sacrifice_raised_percent) / 100, "the Wail hits harder for each (%d of %d)" % [fed, plain])
	# The next Wail, with no ghost left, is plain again.
	_step(sim, 200)
	boss.boss_queue.append(wail)
	var again := 0
	for k in 400:
		boss.ai_cooldown = 100000 if boss.status == FighterState.Status.ACTION else 0
		_step(sim, 1)
		if boss.action == wail and boss.status == FighterState.Status.ACTION and boss.action_tick > wail.startup:
			again = sim.hit_damage_milli(boss, wail, true)
	_check(again == plain, "with no ghost to eat it is plain again (%d of %d)" % [again, plain])


## The Executioner's Verdict follows its player until its last second, then holds still.
func _test_verdict_follows() -> void:
	var verdict: ActionData = load("res://data/bosses/malphas/executioners_verdict.tres")
	var hold := verdict.projectile.rain_follow_ticks
	_check(hold > 0 and hold < verdict.projectile.lifetime, "the verdict's mark follows, then stops")
	var sim := _sim(&"demon_pitwarden", &"demon", [Vector2i(-600, 0)])
	var boss := sim.fighters[1]
	var player := sim.fighters[0]
	boss.boss_queue.append(verdict)
	var followed := false
	var held := Vector2i.ZERO
	var held_at := -1
	for k in 400:
		boss.ai_cooldown = 100000
		_step(sim, 1)
		if sim.projectiles.is_empty():
			if followed:
				break
			continue
		var mark := sim.projectiles[0]
		# The player keeps running.
		player.pos += Vector2i(4, 2) * U
		if mark.ticks_left > hold + 1:
			if mark.follows == 0:
				followed = true
		elif mark.ticks_left < hold - 1:
			if held_at < 0:
				held = mark.pos
				held_at = k
			_check(mark.pos == held, "in its last second the mark holds still")
	_check(followed, "the mark stays on its player while it follows")
	_check(held_at >= 0 and held != player.pos, "and the player can run out from under it")


## Skarn's molt: every few hits he takes crack his scales, he is faster with every crack, and it stops at the last.
func _test_molt() -> void:
	var unit := _unit(&"dragonkin_ember")
	_check(unit.molt_hits > 0 and unit.molt_max > 0 and unit.molt_speed_percent > 0, "Skarn molts")
	var sim := _sim(&"dragonkin_ember", &"dragonkin", [Vector2i(230, 0)])
	var boss := sim.fighters[1]
	var player := sim.fighters[0]
	var walk := sim.move_speed_of(boss)
	boss.ai_cooldown = 100000
	# A real hit of the player's counts toward the next crack.
	var landed := false
	for k in 200:
		boss.ai_cooldown = 100000
		if player.status == FighterState.Status.FREE:
			player.buffered = sim.weapon_of(player).light_attack
		_step(sim, 1)
		if boss.molt_count > 0:
			landed = true
			break
	_check(landed, "a hit he takes counts toward a crack")
	_check(sim.move_speed_of(boss) == walk, "and he is no faster before the first crack")
	sim.events.clear()
	boss.molt_count = 0
	for k in unit.molt_hits:
		BossRules.molt_hit(sim, 1, boss)
	_check(boss.molt_cracks == 1 and boss.molt_count == 0, "%d hits crack his scales once" % unit.molt_hits)
	var told := false
	for e in sim.events:
		if e.type == "molt" and e.cracks == 1 and not e.last:
			told = true
	_check(told, "and the view is told")
	_check(sim.move_speed_of(boss) == walk * (100 + unit.molt_speed_percent) / 100, "he walks faster for it")
	_check(BossRules.molt_percent(boss) == unit.molt_speed_percent, "and his moves are as much faster")
	for k in unit.molt_hits * (unit.molt_max + 2):
		BossRules.molt_hit(sim, 1, boss)
	_check(boss.molt_cracks == unit.molt_max, "the molt stops at its last crack")
	_check(BossRules.molt_percent(player) == 0, "a player has no molt")


## Mogrash's Avalanche: a wall of boulders with two openings rolls away from him, hits whoever it rolls over, stops
## at a room's wall and stays as rubble.
func _test_avalanche() -> void:
	var unit := _unit(&"troll_mountain")
	var move: ActionData = load("res://data/bosses/mogrash/avalanche.tres")
	var shot := move.projectile
	_check(unit.phases[1].action == move and unit.specials.has(move), "the Avalanche is Mogrash's 33% and his from then on")
	_check(move.summon_unit == &"" or move.summon_count == 0, "and it calls no trolls")
	var sim := _sim(&"troll_mountain", &"troll", [Vector2i(-200, 0)])
	var boss := sim.fighters[1]
	var player := sim.fighters[0]
	boss.boss_phase = 2
	boss.boss_queue.append(move)
	var most := 0
	var hit := false
	var before := player.health_milli
	var rolled := 0
	for k in 600:
		boss.ai_cooldown = 100000
		_step(sim, 1)
		if sim.projectiles.size() > most:
			most = sim.projectiles.size()
			var ys := {}
			for p in sim.projectiles:
				ys[p.pos.y] = true
				_check(p.pos.x < boss.pos.x, "the wall stands in front of him")
			_check(ys.size() == most, "side by side across the room")
		elif most > 0 and not sim.projectiles.is_empty():
			rolled = maxi(rolled, boss.pos.x - sim.projectiles[0].pos.x)
		if player.health_milli < before:
			hit = true
		if most > 0 and sim.projectiles.is_empty():
			break
	_check(most == shot.rain_count - shot.rain_gaps * shot.rain_gap_width, "the wall has its openings (%d boulders)" % most)
	_check(rolled > 300 * U, "the boulders roll across the room")
	_check(hit, "a boulder that rolls over a player hits them")
	_check(before - player.health_milli <= 2 * move.damage * 1500, "and each boulder only once (%d)" % ((before - player.health_milli) / 1000))
	_check(sim.rubble_count() > 0 and sim.rubble_count() <= shot.rubble_max, "and they stay as rubble where they stop (%d)" % sim.rubble_count())
	# A room's wall stops them.
	var walled := _sim(&"troll_mountain", &"troll", [Vector2i(-900, 900)])
	walled.config.walls = [Rect2i(-40, -1500, 40, 3000)] as Array[Rect2i]
	var boss2 := walled.fighters[1]
	boss2.boss_phase = 2
	boss2.boss_queue.append(move)
	var past := false
	for k in 600:
		boss2.ai_cooldown = 100000
		_step(walled, 1)
		for p in walled.projectiles:
			if p.pos.x < -40 * U:
				past = true
	_check(not past, "a wall of the room stops the boulders")
	var by_wall := false
	for k in range(0, walled.rubble.size(), 5):
		if walled.rubble[k] < 80 and walled.rubble[k] >= 0:
			by_wall = true
	_check(by_wall, "and their rubble lies against it")


## Nyssara's beam never stops in Absolute Zero: she fires it again every few seconds, and never before that phase.
func _test_endless_beam() -> void:
	var unit := _unit(&"dragonkin_frost")
	_check(unit.beam_phase > 0 and unit.beam_seconds > 0 and unit.beam_move != null and unit.beam_move.beam_bounces > 0,
		"Nyssara's beam has a last phase")
	var sim := _sim(&"dragonkin_frost", &"dragonkin", [Vector2i(-300, 0)])
	var boss := sim.fighters[1]
	boss.boss_phase = unit.beam_phase - 1
	var early := 0
	for k in 600:
		boss.ai_cooldown = 100000
		_step(sim, 1)
		for e in sim.events:
			if e.type == "endless_beam":
				early += 1
	_check(early == 0, "before her last phase the beam is only hers to choose")
	boss.boss_phase = unit.beam_phase
	var beams := 0
	var first := -1
	var second := -1
	for k in 1500:
		boss.ai_cooldown = 100000
		_step(sim, 1)
		for e in sim.events:
			if e.type == "beam":
				beams += 1
				if first < 0:
					first = k
				elif second < 0:
					second = k
	_check(beams >= 2, "in Absolute Zero she fires beam after beam (%d)" % beams)
	_check(second - first >= unit.beam_seconds * 60, "never sooner than every %d s" % unit.beam_seconds)


## Vyrathax's Dragonfire sweeps: it starts where he faces and turns toward the side his enemy stands on, an eighth
## at a time, so a fighter beside the first cone is caught by a later one, and one on the far side never is.
func _test_sweeping_breath() -> void:
	var move: ActionData = load("res://data/bosses/wyrm/fire_breath.tres")
	_check(move.sweep_turns == 2 and move.active >= 3 * 12, "the breath sweeps, slowly")
	for side in [1, -1]:
		# The boss stands at (300, 0) facing west; the player stands off the first cone, to one side of it.
		var sim := _sim(&"dragonkin_wyrm", &"dragonkin", [Vector2i(100, 0)])
		var boss := sim.fighters[1]
		var player := sim.fighters[0]
		boss.facing = 4
		boss.boss_queue.append(move)
		var before := player.health_milli
		var hit_at := -1
		var turns: Array[int] = []
		for k in 260:
			boss.ai_cooldown = 100000
			# While he draws breath the player steps out of the line, to one side.
			if k == 30:
				player.pos = Vector2i(160, -200 * side) * U
			_step(sim, 1)
			for e in sim.events:
				if e.type == "sweep_turn":
					turns.append(e.facing)
			if hit_at < 0 and player.health_milli < before:
				hit_at = turns.size()
		var way := posmod(4 + side, 8)
		_check(turns.size() == 2 and turns[0] == way and turns[1] == posmod(way + side, 8),
			"it turns twice toward the player's side (%s)" % str(turns))
		_check(hit_at >= 1, "and catches a fighter who stood beside the first cone (after %d turns)" % hit_at)
	# A fighter on the other side of the sweep is never touched.
	var safe := _sim(&"dragonkin_wyrm", &"dragonkin", [Vector2i(100, -60), Vector2i(160, 200)])
	var boss2 := safe.fighters[2]
	boss2.facing = 4
	boss2.boss_queue.append(move)
	var far := safe.fighters[1]
	var far_before := far.health_milli
	for k in 260:
		boss2.ai_cooldown = 100000
		_step(safe, 1)
	_check(far.health_milli == far_before, "whoever stands against the sweep is safe")


## Murkgut's Rot Frenzy has dry stone: three slabs his pools never lie on and cannot reach, on a floor that does not
## hurt by itself.
func _test_dry_stone() -> void:
	var unit := _unit(&"troll_bog")
	_check(unit.floor_dry and unit.floor_phase == unit.frenzy_phase and unit.floor_damage == 0, "the Rot Frenzy has dry stone")
	var sim := _sim(&"troll_bog", &"troll", [Vector2i(-900, -900)])
	var boss := sim.fighters[1]
	var player := sim.fighters[0]
	boss.boss_phase = unit.frenzy_phase
	boss.ai_cooldown = 100000
	_step(sim, 2)
	var spots := BossRules.floor_spots(boss)
	_check(spots.size() == unit.floor_islands, "three slabs stand round where the fever took him")
	# He walks straight over a slab: pools before and after it, none on it.
	var slab: Vector2i = spots[0]
	boss.pos = slab - Vector2i(400, 0) * U
	boss.frenzy_at = boss.pos
	var pools_on := 0
	var pools := 0
	for k in 200:
		boss.ai_cooldown = 100000
		boss.pos += Vector2i(4, 0) * U
		_step(sim, 1)
		for e in sim.events:
			if e.type == "frenzy_pool":
				pools += 1
				if BossRules.on_dry(boss, e.pos, unit.frenzy_pool.projectile.radius):
					pools_on += 1
	_check(pools >= 3 and pools_on == 0, "his pools lie on the floor (%d), never on the stone" % pools)
	# A fighter on the stone is not touched by a pool that laps at its edge; one beside it is.
	var edge := slab - Vector2i(unit.floor_island_px + 20, 0) * U
	var p := ProjectileState.new()
	p.owner = 1
	p.action = unit.frenzy_pool
	p.action_serial = -1
	p.poise = 1
	p.damage_milli = 10000
	p.ticks_left = 600
	p.hits_left = 40
	p.pos = edge
	sim.projectiles.append(p)
	boss.pos = slab + Vector2i(900, 900) * U
	boss.frenzy_at = boss.pos
	player.pos = slab - Vector2i(unit.floor_island_px - 10, 0) * U
	for k in 90:
		boss.ai_cooldown = 100000
		boss.frenzy_at = boss.pos
		_step(sim, 1)
	_check(player.status_effect == null, "a fighter on the stone is out of the pool's reach")
	player.pos = edge
	for k in 90:
		boss.ai_cooldown = 100000
		boss.frenzy_at = boss.pos
		_step(sim, 1)
	_check(player.status_effect != null, "off the stone the pool poisons")


## Vexara's doubles whisper in the Veil of Ash: while she winds a telegraphed move up they name it; not before the
## veil, not once the move is out, and only her living doubles speak.
func _test_whisper() -> void:
	var unit := _unit(&"demon_ashwitch")
	var sim := _sim(&"demon_ashwitch", &"demon", [Vector2i(-300, 0)])
	var boss := sim.fighters[1]
	var double_stats := _boss_stats(unit.blink_double, &"demon")
	double_stats.team = boss.stats.team
	sim.add_fighter(double_stats, Vector2i(0, 300), 0)
	var double := sim.fighters[2]
	var move: ActionData = null
	for a in unit.specials:
		if a.telegraphed and a.min_boss_phase <= unit.veil_phase:
			move = a
			break
	_check(move != null, "Vexara has a telegraphed move")
	boss.boss_phase = unit.veil_phase - 1
	boss.boss_queue.append(move)
	boss.ai_cooldown = 100000
	_step(sim, 5)
	_check(boss.action == move and BossRules.whisper_of(boss) == "", "before the veil her doubles keep quiet")
	boss.boss_phase = unit.veil_phase
	_check(BossRules.whisper_of(boss) == move.display_name, "in the veil they name the move she winds up")
	_check(BossRules.whisperers(sim, boss) == [double], "her living doubles whisper, nobody else")
	var out := false
	for k in move.startup * 3:
		boss.ai_cooldown = 100000
		_step(sim, 1)
		if boss.action == move and boss.action_tick >= move.startup:
			out = BossRules.whisper_of(boss) == ""
			break
	_check(out, "once the move is out they fall silent")
	double.health_milli = 0
	double.status = FighterState.Status.KO
	_check(BossRules.whisperers(sim, boss).is_empty(), "a fallen double says nothing")


## Azrakul's Forge Anvils stay: the move calls two anvils, and an anvil stands still and spits fireballs at the
## nearest fighter until it is broken.
func _test_forge_anvils() -> void:
	var unit := _unit(&"demon_forgelord")
	var move: ActionData = load("res://data/bosses/forgelord/forge_anvils.tres")
	_check(unit.specials.has(move) and move.summon_unit == &"forge_anvil" and move.summon_count == 2, "Forge Anvils leaves two anvils")
	var sim := _sim(&"demon_forgelord", &"demon", [Vector2i(-200, 0)])
	var boss := sim.fighters[1]
	boss.boss_queue.append(move)
	var called := 0
	for k in 200:
		boss.ai_cooldown = 100000
		_step(sim, 1)
		for e in sim.events:
			if e.type == "summon" and e.unit == &"forge_anvil":
				called += e.count
	_check(called == 2, "the move calls them (%d)" % called)
	# Armored imps: with an anvil standing his imps come as Champions; without one, as grunts.
	var imps: ActionData = load("res://data/bosses/forgelord/summon_imps.tres")
	for with_anvil in [false, true]:
		var forge := _sim(&"demon_forgelord", &"demon", [Vector2i(-200, 0)])
		var lord := forge.fighters[1]
		if with_anvil:
			var anvil_stats := _boss_stats(&"forge_anvil", &"demon")
			anvil_stats.team = lord.stats.team
			forge.add_fighter(anvil_stats, Vector2i(300, 300), 0)
		lord.boss_queue.append(imps)
		var kind := &""
		for k in 200:
			lord.ai_cooldown = 100000
			_step(forge, 1)
			for e in forge.events:
				if e.type == "summon" and e.action == imps.id:
					kind = e.unit
		_check(kind == (&"champion" if with_anvil else &"grunt"),
			"his imps come %s (%s)" % ["tempered while an anvil stands" if with_anvil else "bare with no anvil", kind])
	# An anvil on its own: it never walks, and it fires.
	var alone := _sim(&"forge_anvil", &"demon", [Vector2i(0, 0)])
	var anvil := alone.fighters[1]
	var stood := anvil.pos
	var shots := 0
	var seen := {}
	for k in 900:
		_step(alone, 1)
		for p in alone.projectiles:
			if p.owner == 1 and not seen.has(p):
				seen[p] = true
				shots += 1
	_check(shots >= 2, "an anvil spits fireballs (%d in 15 s)" % shots)
	_check((anvil.pos - stood).length() < 30 * U, "and stands where it was hammered down")
	_check(_unit(&"forge_anvil").health_percent < 100, "a few hits break it")
	# Grasha's totems had the same fault (a unit that stands still acted at 1% speed): they fire now.
	var totem_sim := _sim(&"spirit_totem", &"orc", [Vector2i(0, 0)])
	var bolts := {}
	for k in 900:
		_step(totem_sim, 1)
		for p in totem_sim.projectiles:
			if p.owner == 1:
				bolts[p] = true
	_check(bolts.size() >= 3, "a Spirit Totem spits its slow bolts (%d in 15 s)" % bolts.size())


## Throk fights on with his fists while his thrown axe is in the air, and with the axe again once it is back.
func _test_throk_fists() -> void:
	var unit := _unit(&"orc_warchief")
	_check(unit.unarmed_weapon != null and unit.unarmed_weapon != unit.weapon, "Throk has fists")
	var sim := _sim(&"orc_warchief", &"orc", [Vector2i(-500, 0)])
	var boss := sim.fighters[1]
	boss.boss_phase = 3
	_check(not sim.weapon_away(boss) and sim.weapon_of(boss).light_attack == unit.weapon.light_attack, "with the axe in hand he swings the axe")
	boss.boss_queue.append(load("res://data/bosses/warchief/hurl_the_axe.tres"))
	var fists_seen := false
	var back := false
	for k in 400:
		boss.ai_cooldown = 100000
		_step(sim, 1)
		if sim.weapon_away(boss):
			fists_seen = true
			_check(sim.weapon_of(boss).light_attack == unit.unarmed_weapon.light_attack
				and sim.weapon_of(boss).heavy_attack == unit.unarmed_weapon.heavy_attack, "while it flies his attacks are his fists'")
		elif fists_seen:
			back = true
			break
	_check(fists_seen, "the thrown axe leaves his hand")
	_check(back and sim.weapon_of(boss).light_attack == unit.weapon.light_attack, "and once it is back he swings the axe again")
	var fist: ActionData = unit.unarmed_weapon.light_attack
	_check(fist.startup < unit.weapon.light_attack.startup and fist.reach < unit.weapon.light_attack.reach
		and fist.damage_percent < unit.weapon.light_attack.damage_percent, "a fist is quicker, shorter and lighter than the axe")
