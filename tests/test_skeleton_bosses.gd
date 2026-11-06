extends SceneTree
## Headless tests for the Graveyard's skeleton bosses (the Bone King, the Lich
## and the Grave Knight, docs/design/bosses.md): the design rule, the bones a
## boss gets up from, the guard of a shield wall, phase-gated moves, the thralls'
## ward Barrier, the AI's use of the moves and the dungeon's boss room. Run with:
##   godot --headless --path . --script res://tests/test_skeleton_bosses.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const THEME: DungeonTheme = preload("res://data/dungeons/themes/graveyard.tres")
const SKELETON: RaceData = preload("res://data/races/skeleton.tres")
const BOSSES: Array[StringName] = [&"skeleton_bone_king", &"skeleton_lich", &"skeleton_grave_knight"]

var _failures: Array[String] = []


func _init() -> void:
	_test_bosses_are_built()
	_test_slow_telegraphed_and_heavy()
	_test_bones_of_the_bone_king()
	_test_bone_spires()
	_test_the_others_stay_down()
	_test_a_shield_wall_guards_the_front()
	_test_the_grave_circle_stays_and_the_wall_reflects()
	_test_moves_gated_by_phase()
	_test_thralls_feed_the_ward()
	_test_the_ai_uses_every_move()
	_test_determinism_and_rollback()
	_test_the_boss_room()
	if _failures.is_empty():
		print("test_skeleton_bosses: all passed")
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


func _boss_stats(id: StringName, level := 10) -> FighterStats:
	return DungeonRunner.soldier_stats(SKELETON, id, level)


func _sim_with(id: StringName, level := 10) -> CombatSim:
	var config: SimConfig = CONFIG.duplicate()
	config.arena_half_width = 2000
	config.arena_half_height = 2000
	config.loot = null
	var sim := CombatSim.new(config, 5)
	var player: FighterStats = PLAYER.duplicate()
	player.team = 1
	player.max_health = 100000
	sim.add_fighter(player, Vector2i(-300, 0), 0)
	sim.add_fighter(_boss_stats(id, level), Vector2i(300, 0), 4)
	return sim


func _step(sim: CombatSim, ticks: int) -> void:
	for k in ticks:
		var inputs: Array[SimInput] = []
		for i in sim.fighters.size():
			inputs.append(SimInput.new())
		sim.step(inputs)


func _count_events(sim: CombatSim, type: String) -> int:
	var n := 0
	for e in sim.events:
		if e.type == type:
			n += 1
	return n


func _test_bosses_are_built() -> void:
	for id in BOSSES:
		var unit := _unit(id)
		_check(unit != null and unit.category == UnitData.Category.BOSS, "%s is a Boss unit" % id)
		_check(unit.rank == FighterStats.Rank.BOSS, "%s only flinches from Ultimates" % id)
		_check(unit.weapon != null and unit.ai != null and unit.specials.size() == (4 if id == &"skeleton_bone_king" else 3),
			"%s has a weapon, an AI and its moves" % id)
		_check(unit.helm and unit.gloves and unit.chest and unit.pants, "%s wears a full set" % id)
		_check(THEME.bosses.has(id), "the Graveyard's boss room can draw %s" % id)
		var stats := _boss_stats(id)
		_check(stats.title() == unit.display_name and stats.specials.size() == (4 if id == &"skeleton_bone_king" else 3) and stats.supers.is_empty(),
			"%s carries its own weapon and moves" % id)
	var thrall := _unit(&"lich_thrall")
	_check(thrall.category == UnitData.Category.SOLDIER and thrall.specials.size() == 1 and thrall.revives == 0,
		"a thrall is a soldier with one bolt and no bones")
	_check(thrall.hover_px > 0 and _unit(&"skeleton_lich").hover_px > 0, "the Lich and his thralls float")


func _test_slow_telegraphed_and_heavy() -> void:
	for id in BOSSES:
		var unit := _unit(id)
		var moves: Array[ActionData] = [unit.weapon.light_attack, unit.weapon.medium_attack, unit.weapon.heavy_attack]
		moves.append_array(unit.specials)
		for phase in unit.phases:
			moves.append(phase.action)
		if unit.rise_action:
			moves.append(unit.rise_action)
		for a in moves:
			_check(a.telegraphed, "%s: %s is telegraphed" % [id, a.id])
			_check(a.startup >= (20 if a.damage_percent > 0 and a.damage == 0 else 40),
				"%s: %s winds up slowly (%d)" % [id, a.id, a.startup])
			if a.next_action == null:
				_check(a.recovery >= 26, "%s: %s leaves it open when it misses (%d)" % [id, a.id, a.recovery])
		_check(unit.weapon.heavy_attack.damage_percent >= 150, "%s's heavy is heavy" % id)
		_check(unit.weapon.heavy_attack.poise >= ActionData.Poise.HEAVY, "%s's heavy staggers" % id)
		_check(unit.ai.attack_cooldown_min >= 60 and unit.ai.special_weight > 0, "%s takes its time, and uses its own moves" % id)
	var knight := _unit(&"skeleton_grave_knight")
	_check(knight.specials[0].next_action.startup >= 30, "the shield bash that ends the wall winds up")


## Bone Spires rain on every fighter and across the room.
func _test_bone_spires() -> void:
	var sim := _sim_with(&"skeleton_bone_king")
	var boss := sim.fighters[1]
	boss.boss_queue.append(load("res://data/bosses/bone_king/bone_spires.tres"))
	var most := 0
	for k in 260:
		var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
		sim.step(inputs)
		most = maxi(most, sim.projectiles.size())
	_check(most >= 5, "Bone Spires drop five spires (saw %d)" % most)


## The Bone King falls into a pile that takes 4 hits to break; left alone it
## gets up with half its Health and calls the dead, twice. The third fall is final.
func _test_bones_of_the_bone_king() -> void:
	var sim := _sim_with(&"skeleton_bone_king")
	var boss := sim.fighters[1]
	var unit: UnitData = boss.stats.unit
	_check(unit.revives == 2 and unit.bones_hits == 4 and unit.rise_action != null, "the Bone King's bones are set")
	boss.health_milli = 0
	sim._check_ko(boss, 1)
	_check(boss.is_bones() and boss.bones_hits_left == 4, "he falls into a pile that takes 4 hits")
	for k in 3:
		sim._break_bones(boss, 1, 0)
	_check(boss.is_bones() and boss.bones_hits_left == 1, "three hits don't break it")
	sim._break_bones(boss, 1, 0)
	_check(not boss.is_bones() and boss.status == FighterState.Status.KO, "the fourth hit breaks it for good")
	# Left alone, he gets up.
	var risen := _sim_with(&"skeleton_bone_king")
	var b2 := risen.fighters[1]
	b2.dormant = true
	for fall in 2:
		b2.health_milli = 0
		risen._check_ko(b2, 1)
		_check(b2.is_bones(), "fall %d is a pile" % (fall + 1))
		_step(risen, b2.stats.revive_ticks() + 2)
		_check(b2.status != FighterState.Status.KO and b2.health_milli > 0, "he gets up (rise %d)" % (fall + 1))
		_check(b2.health() <= b2.max_health() / 2 + 2, "...with half his Health")
		_check(b2.boss_queue.has(unit.rise_action) or b2.buffered == unit.rise_action or b2.action == unit.rise_action,
			"...and calls the dead")
		b2.boss_queue.clear()
		b2.buffered = null
	b2.health_milli = 0
	risen._check_ko(b2, 1)
	_check(not b2.is_bones() and b2.status == FighterState.Status.KO and b2.bones_falls == 2,
		"the third fall is final (no pile)")
	# The call itself: the rise move sends a summon event.
	var call := _sim_with(&"skeleton_bone_king")
	var b3 := call.fighters[1]
	b3.ai_cooldown = 100000
	b3.buffered = unit.rise_action
	b3.buffer_ticks = 4
	var summoned := 0
	for t in 300:
		_step(call, 1)
		for e in call.events:
			if e.type == "summon":
				summoned += e.count
	_check(summoned == unit.rise_action.summon_count, "Rise Again calls %d skeletons (%d)" % [unit.rise_action.summon_count, summoned])


func _test_the_others_stay_down() -> void:
	for id in [&"skeleton_lich", &"skeleton_grave_knight", &"lich_thrall"]:
		var sim := _sim_with(id)
		var f := sim.fighters[1]
		f.health_milli = 0
		sim._check_ko(f, 1)
		_check(f.status == FighterState.Status.KO and not f.is_bones(), "%s leaves no bones" % id)
	var soldier := _sim_with(&"grunt")
	var g := soldier.fighters[1]
	g.health_milli = 0
	soldier._check_ko(g, 1)
	_check(g.is_bones() and g.bones_hits_left == 1, "a skeleton grunt still falls in a pile that one hit breaks")


## A tower shield's Shield Wall takes the damage of hits from the front, keeps
## going and never flinches; from behind it hurts as usual.
func _test_a_shield_wall_guards_the_front() -> void:
	var wall: ActionData = _unit(&"skeleton_grave_knight").specials[0]
	_check(wall.guard_cut_percent == 100 and wall.max_boss_phase == 0, "the Shield Wall is a full guard of phase 0")
	for side in [-1, 1]:
		var sim := _sim_with(&"skeleton_grave_knight")
		var player := sim.fighters[0]
		var boss := sim.fighters[1]
		boss.dormant = false
		boss.ai_cooldown = 100000
		boss.pos = Vector2i(0, 0)
		# The knight faces west and the player attacks from the west (front) or east (behind).
		boss.facing = Facing.from_offset(-1, 0)
		boss.status = FighterState.Status.ACTION
		boss.action = wall
		boss.action_tick = wall.startup + 4
		# side 1: the player is 60 px west of him (his front); side -1: 60 px east (behind him)
		player.pos = Vector2i(-60 * side * CombatSim.UNITS_PER_PX, 0)
		player.facing = Facing.from_offset(-player.pos.x, 0)
		player.parry_immunity_ticks = 100000  # the shove of the wall can't interrupt the test's attacker
		var health := boss.health_milli
		var blocked := 0
		var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
		inputs[0].normal = true
		sim.step(inputs)
		for t in 40:
			_step(sim, 1)
			for e in sim.events:
				if e.type == "block" and e.target == 1:
					blocked += 1
			if boss.status != FighterState.Status.ACTION or boss.action != wall:
				break
		if side == 1:
			_check(blocked > 0, "a hit from the front is blocked by the wall")
			_check(boss.health_milli == health, "...and takes no damage")
			_check(boss.status == FighterState.Status.ACTION and boss.action == wall, "...and the wall keeps going")
		else:
			_check(boss.health_milli < health, "a hit from behind hurts the knight")


func _test_moves_gated_by_phase() -> void:
	var sim := _sim_with(&"skeleton_grave_knight")
	var boss := sim.fighters[1]
	var wall: ActionData = boss.stats.unit.specials[0]
	var rend: ActionData = boss.stats.unit.specials[2]
	_check(sim.can_start(boss, wall) and not sim.can_start(boss, rend), "at first: the wall, not the rend")
	boss.boss_phase = 1
	_check(not sim.can_start(boss, wall) and sim.can_start(boss, rend), "after the shield flies off: the rend, not the wall")


## Thrall soldiers of the Lich feed his Barrier; none left, it stops.
func _test_thralls_feed_the_ward() -> void:
	var sim := _sim_with(&"skeleton_lich")
	var boss := sim.fighters[1]
	boss.ai_cooldown = 100000
	boss.barrier_milli = 0
	_step(sim, 30)
	_check(boss.barrier_milli == 0, "no thralls, no Barrier")
	var thralls: Array[int] = []
	for k in 3:
		thralls.append(sim.add_fighter(_boss_stats(&"lich_thrall", 5), Vector2i(400, -200 + 200 * k), 4))
		sim.fighters[thralls[k]].ai_cooldown = 100000
	_step(sim, 60)
	_check(boss.barrier_milli > 0, "living thralls feed the Lich a Barrier")
	var full := boss.barrier_milli
	for t in thralls:
		sim.fighters[t].status = FighterState.Status.KO
	_step(sim, 60)
	_check(boss.barrier_milli <= full, "a Barrier isn't fed by the dead")
	var unit: UnitData = boss.stats.unit
	_step(sim, 1)
	_check(boss.barrier_milli <= unit.ward_max * 1000, "the Barrier is capped")


func _test_the_ai_uses_every_move() -> void:
	for id in BOSSES:
		var sim := _sim_with(id)
		var boss := sim.fighters[1]
		var unit: UnitData = boss.stats.unit
		var used := {}
		for t in 9000:
			_step(sim, 1)
			if boss.status == FighterState.Status.ACTION:
				used[boss.action.id] = true
			for e in sim.events:
				if e.type == "summon":
					for k in e.count:
						sim.add_fighter(_boss_stats(e.unit, 5), Vector2i(500, -200 + 200 * k), 4)
			if t % 8 == 0 and boss.status != FighterState.Status.KO:
				boss.health_milli = maxi(1000, boss.health_milli - boss.max_health() * 1000 / 1000)
		for a in unit.specials:
			_check(used.has(a.id), "%s uses %s" % [id, a.id])
		_check(id != &"skeleton_grave_knight" or used.has(&"shield_bash"), "the knight follows the wall with the bash")
		for a in [unit.weapon.light_attack, unit.weapon.medium_attack, unit.weapon.heavy_attack]:
			_check(used.has(a.id), "%s uses %s" % [id, a.id])
		_check(boss.boss_phase == unit.phases.size(), "%s went through every phase (%d)" % [id, boss.boss_phase])
		for phase in unit.phases:
			_check(used.has(phase.action.id), "%s did %s" % [id, phase.action.id])


func _test_determinism_and_rollback() -> void:
	for id in [&"skeleton_bone_king", &"skeleton_grave_knight"]:
		var a := _sim_with(id)
		var b := _sim_with(id)
		for sim in [a, b]:
			sim.fighters[1].health_milli = 0
			sim._check_ko(sim.fighters[1], 1)
		_step(a, 150)
		_step(b, 150)
		_check(a.snapshot() == b.snapshot(), "%s: the same fight twice is the same" % id)
		var saved := a.save_state()
		_step(a, 400)
		var after := a.snapshot()
		a.load_state(saved)
		_step(a, 400)
		_check(a.snapshot() == after, "%s: a saved state plays on the same, bones and all" % id)


## The Graveyard's boss room: one of the three, the boss's thralls and
## skeletons run in as the room's monsters.
func _test_the_boss_room() -> void:
	var map := DungeonGenerator.generate(THEME, 4, 7, 1, 10)
	var spawn: Dictionary = {}
	for s in map.spawns:
		if s.rank == &"boss":
			spawn = s
	_check(not spawn.is_empty() and THEME.bosses.has(spawn.unit), "the boss is one of the Graveyard's")
	_check(ResourceLoader.exists("res://data/units/%s.tres" % spawn.unit), "...and it is built")
	var config: SimConfig = CONFIG.duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_size_px().x
	config.arena_half_height = map.half_size_px().y
	config.loot = null
	var sim := CombatSim.new(config, 3)
	var player: FighterStats = PLAYER.duplicate()
	var p := sim.add_fighter(player, map.tile_to_px(map.start_tiles[0]), 2)
	var players: Array[int] = [p]
	var runner := DungeonRunner.new(map, THEME, sim, players)
	sim.fighters[p].pos = map.tile_to_px(map.rooms[map.boss_room].rect.get_center()) * CombatSim.UNITS_PER_PX
	sim.fighters[p].pos += Vector2i(-300, 0) * CombatSim.UNITS_PER_PX
	runner.step()
	var boss_index := -1
	for i in sim.fighters.size():
		if sim.fighters[i].stats.unit and sim.fighters[i].stats.unit.category == UnitData.Category.BOSS:
			boss_index = i
	_check(boss_index >= 0, "the boss arrives when the room is entered")
	if boss_index < 0:
		return
	var boss := sim.fighters[boss_index]
	_check(boss.stats.race == SKELETON and boss.stats.unit.id == spawn.unit, "it is a skeleton, the one the map names")
	var before := sim.fighters.size()
	sim.events.append({"type": "summon", "fighter": boss_index, "unit": &"lich_thrall", "count": 3, "action": &"raise_thralls"})
	runner.step()
	_check(sim.fighters.size() == before + 3, "three thralls come in (%d)" % (sim.fighters.size() - before))
	for i in range(before, sim.fighters.size()):
		_check(sim.fighters[i].stats.unit.id == &"lich_thrall" and runner.rooms[map.boss_room].monsters.has(i),
			"a thrall is a monster of the boss room")


func _test_the_grave_circle_stays_and_the_wall_reflects() -> void:
	var circle: ActionData = load("res://data/bosses/lich/grave_circle.tres")
	_check(circle.projectile != null and circle.projectile.speed == 0 and circle.projectile.max_hits > 1
		and circle.projectile.lifetime >= 300, "the Lich's Grave Circle is a lasting zone that keeps clawing")
	var knight: UnitData = load("res://data/units/skeleton_grave_knight.tres")
	_check(knight.reflect_percent == 100, "the Grave Knight's Shield Wall reflects projectiles")
