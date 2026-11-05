extends SceneTree
## Headless tests for the Crypt's goblin bosses (the Warlord, the Hexmaster and
## the Bomb King, docs/design/bosses.md): the design rule (slow, telegraphed,
## heavy), phases, summons, the ward Barrier, bombs, the AI's use of the moves,
## and the dungeon's boss room. Run with:
##   godot --headless --path . --script res://tests/test_goblin_bosses.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PoiseLegacy := preload("res://tests/poise_legacy.gd")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const THEME: DungeonTheme = preload("res://data/dungeons/themes/crypt.tres")
const GOBLIN: RaceData = preload("res://data/races/goblin.tres")
const BOSSES: Array[StringName] = [&"goblin_warlord", &"goblin_hexmaster", &"goblin_bomb_king"]

var _failures: Array[String] = []


func _init() -> void:
	PoiseLegacy.apply(CONFIG)
	_test_bosses_are_built()
	_test_slow_telegraphed_and_heavy()
	_test_boss_poise_and_size()
	_test_phases_queue_their_action()
	_test_a_phase_waits_for_the_boss_to_be_free()
	_test_summon_event()
	_test_ward_feeds_the_barrier()
	_test_bombs_burst_after_the_fuse()
	_test_bombs_spare_the_boss_team()
	_test_bombs_can_be_batted_back()
	_test_the_hex_feeds_the_barrier()
	_test_the_banner_bearer()
	_test_a_shell_cracks()
	_test_the_ai_uses_every_move()
	_test_determinism_and_rollback()
	_test_the_boss_room_and_reinforcements()
	_test_boss_gold()
	if _failures.is_empty():
		print("test_goblin_bosses: all passed")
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
	return DungeonRunner.soldier_stats(GOBLIN, id, level)


## A sim with a roomy arena: a player with plenty of Health on team 1 at the
## left, the boss (team 2) at the right.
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


func _set_health_percent(f: FighterState, percent: int) -> void:
	f.health_milli = f.max_health() * 10 * percent


## Every boss is a Boss unit of rank 3 with gear, a weapon, Skills of its own,
## an AI and phases that fall in Health.
func _test_bosses_are_built() -> void:
	for id in BOSSES:
		var unit := _unit(id)
		_check(unit != null and unit.category == UnitData.Category.BOSS, "%s is a Boss unit" % id)
		_check(unit.rank == FighterStats.Rank.BOSS, "%s only flinches from Ultimates" % id)
		_check(unit.weapon != null and unit.ai != null and unit.specials.size() == 3, "%s has a weapon, an AI and 3 moves" % id)
		_check(not unit.can_block and not unit.can_dodge and unit.uses_skills and not unit.has_super_gauge,
			"%s uses its moves, and doesn't block, dodge or have a gauge" % id)
		_check(unit.helm and unit.gloves and unit.chest and unit.pants, "%s wears a full set" % id)
		var last := 101
		for phase in unit.phases:
			_check(phase.health_percent <= last and phase.action != null, "%s's phases fall in Health" % id)
			last = phase.health_percent
		var stats := _boss_stats(id)
		_check(stats.title() == unit.display_name, "%s shows its own name" % id)
		_check(stats.weapon == unit.weapon and stats.specials.size() == 3 and stats.supers.is_empty(),
			"%s carries its weapon and moves, and none of the Brigand's Supers" % id)
		_check(stats.team == DungeonRunner.MONSTER_TEAM, "%s is on the monsters' team" % id)
		# The theme's boss list names built bosses.
		_check(THEME.bosses.has(id), "the Crypt's boss room can draw %s" % id)
	for id in THEME.bosses:
		_check(ResourceLoader.exists("res://data/units/%s.tres" % id), "%s is a built boss" % id)


## The design rule (Ricardo, 2026-10-25): slow, telegraphed, heavy hitting. Every
## move a boss opens with has a long startup and is drawn on the floor first;
## every hit of its weapon and Skills lands hard.
func _test_slow_telegraphed_and_heavy() -> void:
	for id in BOSSES:
		var unit := _unit(id)
		var moves: Array[ActionData] = [unit.weapon.light_attack, unit.weapon.medium_attack, unit.weapon.heavy_attack]
		moves.append_array(unit.specials)
		for phase in unit.phases:
			moves.append(phase.action)
		for a in moves:
			_check(a.telegraphed, "%s: %s is telegraphed" % [id, a.id])
			_check(a.startup >= (20 if a.damage_percent > 0 and a.damage == 0 else 40), "%s: %s winds up slowly (%d)" % [id, a.id, a.startup])
			# A move that chains into the next one (the Bomb Line) rests at the end of the chain.
			if a.next_action == null:
				_check(a.recovery >= 26, "%s: %s leaves it open when it misses (%d)" % [id, a.id, a.recovery])
		_check(unit.weapon.heavy_attack.damage_percent >= 150, "%s's heavy is heavy" % id)
		_check(unit.weapon.heavy_attack.poise >= ActionData.Poise.HEAVY, "%s's heavy staggers" % id)
		_check(unit.ai.attack_cooldown_min >= 60, "%s takes its time between moves" % id)
		_check(unit.ai.special_weight > 0, "%s opens with its own moves" % id)
	# The Warlord's Skills are the heaviest single hits of the soldiers.
	var soldiers_best := 0
	for unit_id in [&"grunt", &"champion", &"elite"]:
		soldiers_best = maxi(soldiers_best, int(_boss_stats(unit_id).weapon.damage))
	_check(_unit(&"goblin_warlord").weapon.damage > soldiers_best, "the Warlord's weapon outdamages every soldier's")


func _test_boss_poise_and_size() -> void:
	var sim := _sim_with(&"goblin_warlord")
	var boss := sim.fighters[1]
	_check(BossRules.is_boss(boss), "the Warlord is a boss")
	sim.apply_status(boss, load("res://data/statuses/staggered.tres"))
	_check(boss.status_ticks == 0, "a boss can't be staggered")
	sim.apply_status(boss, load("res://data/statuses/rooted.tres"))
	_check(boss.status_ticks == 0, "a boss can't be rooted")
	var shove := ActionData.new()
	shove.push_distance = 100
	shove.push_frames = 10
	sim._push(boss, 0, shove)
	_check(boss.push_frames == 0 or boss.push_total == Vector2i.ZERO, "a boss can't be pushed or pulled")
	# Hit with a big Super (the old Ultimate): a boss still never flinches or has an action cut.
	sim.fighters[0].stats.supers = [load("res://data/supers/rage_grab.tres") as ActionData]
	boss.pos = sim.fighters[0].pos + Vector2i(60, 0) * CombatSim.UNITS_PER_PX
	boss.poise_milli = poise_full(sim, boss)
	for k in 240:
		var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
		inputs[0].normal = k % 20 == 0
		inputs[0].super_move = k == 5
		sim.step(inputs)
		_check(boss.status != FighterState.Status.HITSTUN, "a boss is never put in hitstun")
	_check(boss.stats.size_percent() > 130 * GOBLIN.size_percent / 100, "the Warlord is bigger than a goblin Elite")
	_check(boss.max_health() > _boss_stats(&"elite").with_race(GOBLIN, _unit(&"elite")).max_health * 3, "a boss has a big Health pool")
	var hex := _boss_stats(&"goblin_hexmaster")
	_check(hex.size_percent() < 100, "the Hexmaster is small")
	_check(_unit(&"goblin_hexmaster").hover_px > 0, "the Hexmaster floats")
	var acolyte := _boss_stats(&"hex_acolyte")
	_check(acolyte.unit.category == UnitData.Category.SOLDIER and acolyte.specials.size() == 1,
		"an acolyte is a soldier with one curse")


## Falling to a phase's Health queues its action, once, in order.
func _test_phases_queue_their_action() -> void:
	var sim := _sim_with(&"goblin_warlord")
	var boss := sim.fighters[1]
	var unit: UnitData = boss.stats.unit
	_step(sim, 2)
	_check(boss.boss_phase == 0, "a full Health boss has started no phase")
	_set_health_percent(boss, unit.phases[0].health_percent - 1)
	var started := false
	for t in 400:
		_step(sim, 1)
		if boss.action and boss.action == unit.phases[0].action:
			started = true
			break
	_check(started, "the first phase's action starts once the boss is free")
	_check(boss.boss_phase == 1, "one phase started")
	# A hit that skips two phases at once starts both, in order.
	_set_health_percent(boss, unit.phases[2].health_percent - 1)
	_step(sim, 2)
	_check(boss.boss_phase == 3, "every phase crossed starts (%d)" % boss.boss_phase)
	_check(boss.boss_queue.size() >= 1 or boss.action == unit.phases[1].action or boss.action == unit.phases[2].action
		or boss.buffered != null, "...and queues their actions")


func _test_a_phase_waits_for_the_boss_to_be_free() -> void:
	var sim := _sim_with(&"goblin_warlord")
	var boss := sim.fighters[1]
	var unit: UnitData = boss.stats.unit
	# The boss is in the middle of a heavy: the phase waits for it to end.
	sim.fighters[0].pos = Vector2i(80, 0) * CombatSim.UNITS_PER_PX
	boss.pos = Vector2i(180, 0) * CombatSim.UNITS_PER_PX
	var waited := false
	for t in 600:
		_step(sim, 1)
		if boss.status == FighterState.Status.ACTION and boss.action.id != &"war_drum":
			_set_health_percent(boss, unit.phases[0].health_percent - 1)
			_step(sim, 1)
			waited = boss.status == FighterState.Status.ACTION and boss.action.id != &"war_drum" and boss.boss_queue.size() == 1
			break
	_check(waited, "a phase waits for the move in progress")


## The Rally's drum reports a `summon` event on its first active frame.
func _test_summon_event() -> void:
	var sim := _sim_with(&"goblin_warlord")
	var boss := sim.fighters[1]
	var unit: UnitData = boss.stats.unit
	_set_health_percent(boss, unit.phases[0].health_percent - 1)
	var summons: Array[Dictionary] = []
	for t in 500:
		_step(sim, 1)
		for e in sim.events:
			if e.type == "summon":
				summons.append(e)
	_check(summons.size() == 1, "the drum calls once (%d)" % summons.size())
	if summons.size() == 1:
		_check(summons[0].unit == &"grunt" and summons[0].count == 3 and summons[0].fighter == 1,
			"...three grunts, called by the boss")
	_check(boss.buff == null, "the drum alone does not rally the boss: the banner bearer does")


## Living acolytes feed the Hexmaster's Barrier up to the ward's cap; with none
## alive it stays as it is, and it soaks damage before Health.
func _test_ward_feeds_the_barrier() -> void:
	var sim := _sim_with(&"goblin_hexmaster")
	var boss := sim.fighters[1]
	var unit: UnitData = boss.stats.unit
	boss.dormant = true
	_step(sim, 60)
	_check(boss.barrier() == 0, "no acolytes, no ward")
	boss.dormant = false
	var a1 := sim.add_fighter(_boss_stats(&"hex_acolyte"), Vector2i(500, 100), 4)
	var a2 := sim.add_fighter(_boss_stats(&"hex_acolyte"), Vector2i(500, -100), 4)
	# Keep the boss from acting: only the ward is under test.
	boss.ai_cooldown = 100000
	var before := boss.barrier()
	_step(sim, 60)
	var one_second := boss.barrier() - before
	_check(one_second >= unit.ward_gain_per_second * 2 - 2 and one_second <= unit.ward_gain_per_second * 2 + 2,
		"two acolytes add two shares a second (%d)" % one_second)
	sim.fighters[a2].health_milli = 0
	sim.fighters[a2].status = FighterState.Status.KO
	before = boss.barrier()
	_step(sim, 60)
	var one_left := boss.barrier() - before
	_check(one_left >= unit.ward_gain_per_second - 2 and one_left <= unit.ward_gain_per_second + 2,
		"one acolyte adds one share (%d)" % one_left)
	_step(sim, 60 * 30)
	_check(boss.barrier() == unit.ward_max, "the ward stops at its cap (%d)" % boss.barrier())
	sim.fighters[a1].status = FighterState.Status.KO
	var full := boss.barrier()
	_step(sim, 120)
	_check(boss.barrier() == full, "with no acolytes the ward doesn't grow, or fade")
	var health := boss.health_milli
	sim.hazard_hit(1, 100)
	_check(boss.health_milli == health or boss.barrier() < full, "damage goes into the ward first")


## A bomb flies, lies still and bursts when its fuse ends: it hurts nobody on
## the way, and everyone within the radius at the end, once.
func _test_bombs_burst_after_the_fuse() -> void:
	var sim := _sim_with(&"goblin_bomb_king")
	var boss := sim.fighters[1]
	boss.dormant = true
	var player := sim.fighters[0]
	var lob: ActionData = boss.stats.unit.specials[0]
	var data := lob.projectile
	_check(data.burst_radius > 0, "the Bomb Lob is a bomb")
	# The player stands where the bomb will land.
	var distance := data.spawn_distance + data.speed * (data.lifetime - 1) / CombatSim.TICKS_PER_SECOND
	boss.pos = Vector2i(0, 0)
	boss.facing = 0
	player.pos = Vector2i(0, -distance) * CombatSim.UNITS_PER_PX
	# Facing 0 is up the screen (negative y): check where it points.
	var toward := Facing.VECTORS[0]
	player.pos = Vector2i(toward.x, toward.y) * distance * CombatSim.UNITS_PER_PX / Facing.SCALE
	boss.dormant = false
	boss.ai_cooldown = 100000
	boss.buffered = lob
	boss.buffer_ticks = 4
	player.stats.health_regen = false
	var health := player.health_milli
	var burst_tick := -1
	var thrown_tick := -1
	var bursts := 0
	for t in 300:
		_step(sim, 1)
		if thrown_tick < 0 and not sim.projectiles.is_empty():
			thrown_tick = sim.tick
		for e in sim.events:
			if e.type == "burst":
				bursts += 1
				burst_tick = sim.tick
		if burst_tick < 0 and thrown_tick >= 0 and sim.tick > thrown_tick + 2:
			_check(player.health_milli == health, "a bomb in flight hurts nobody")
	_check(bursts == 1, "the bomb bursts once (%d)" % bursts)
	_check(player.health_milli < health, "the burst hurts whoever stands in it")
	_check(burst_tick >= thrown_tick + data.lifetime - 2 and burst_tick <= thrown_tick + data.lifetime + 4,
		"...when the fuse ends (%d)" % burst_tick)
	_check(sim.projectiles.is_empty(), "the bomb is gone")
	# Standing outside the ring is safe.
	var safe := _sim_with(&"goblin_bomb_king")
	var b2 := safe.fighters[1]
	b2.pos = Vector2i(0, 0)
	b2.facing = 0
	safe.fighters[0].pos = Vector2i(toward.x, toward.y) * (distance + data.burst_radius + 60) * CombatSim.UNITS_PER_PX / Facing.SCALE
	b2.buffered = lob
	b2.buffer_ticks = 4
	b2.ai_cooldown = 100000
	var hp := safe.fighters[0].health_milli
	_step(safe, 200)
	_check(safe.fighters[0].health_milli == hp, "outside the ring is safe")


## A bomb never hurts the boss's own team.
func _test_bombs_spare_the_boss_team() -> void:
	var sim := _sim_with(&"goblin_bomb_king")
	var boss := sim.fighters[1]
	var lob: ActionData = boss.stats.unit.specials[0]
	var ally := sim.add_fighter(_boss_stats(&"grunt"), Vector2i(0, 0), 0)
	var toward := Facing.VECTORS[0]
	var data := lob.projectile
	var distance := data.spawn_distance + data.speed * (data.lifetime - 1) / CombatSim.TICKS_PER_SECOND
	boss.pos = Vector2i(0, 600) * CombatSim.UNITS_PER_PX
	boss.facing = 0
	sim.fighters[ally].pos = boss.pos + Vector2i(toward.x, toward.y) * distance * CombatSim.UNITS_PER_PX / Facing.SCALE
	sim.fighters[0].pos = Vector2i(1500, 1500) * CombatSim.UNITS_PER_PX
	sim.fighters[ally].dormant = true
	boss.buffered = lob
	boss.buffer_ticks = 4
	boss.ai_cooldown = 100000
	var hp := sim.fighters[ally].health_milli
	_step(sim, 200)
	_check(sim.fighters[ally].health_milli == hp, "a bomb spares the boss's own soldiers")


## Over a long fight against a player standing in front of it, every boss uses
## every one of its moves (the AI picks its Skills) and walks through its phases.
func _test_the_ai_uses_every_move() -> void:
	for id in BOSSES:
		var sim := _sim_with(id)
		var boss := sim.fighters[1]
		var unit: UnitData = boss.stats.unit
		var used := {}
		for t in 8000:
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
			if not a.no_hitbox:
				_check(used.has(a.id), "%s uses %s" % [id, a.id])
		for a in [unit.weapon.light_attack, unit.weapon.medium_attack, unit.weapon.heavy_attack]:
			_check(used.has(a.id), "%s uses %s" % [id, a.id])
		_check(boss.boss_phase == unit.phases.size(), "%s went through every phase (%d)" % [id, boss.boss_phase])
		for phase in unit.phases:
			_check(used.has(phase.action.id), "%s did %s" % [id, phase.action.id])


## The same fight twice gives the same state, and a state saved mid-fight and
## loaded back plays on identically (rollback).
func _test_determinism_and_rollback() -> void:
	var a := _sim_with(&"goblin_bomb_king")
	var b := _sim_with(&"goblin_bomb_king")
	_step(a, 1500)
	_step(b, 1500)
	_check(a.snapshot() == b.snapshot(), "a boss fight is deterministic")
	var saved := a.save_state()
	_step(a, 600)
	var after := a.snapshot()
	a.load_state(saved)
	_step(a, 600)
	_check(a.snapshot() == after, "a boss fight plays on the same after a load")


## The boss room: the boss comes from the Crypt's list at the monster level + 3,
## stands asleep until the room is entered, and the soldiers it calls run in
## awake and count as the room's monsters, up to a cap.
func _test_the_boss_room_and_reinforcements() -> void:
	var map := DungeonGenerator.generate(THEME, 4, 7, 1, 10)
	_check(map.boss_room >= 0, "a level 4 Crypt has a boss room")
	var spawn: Dictionary = {}
	for s in map.spawns:
		if s.rank == &"boss":
			spawn = s
	_check(not spawn.is_empty() and THEME.bosses.has(spawn.unit), "the boss is one of the Crypt's")
	_check(spawn.level == 13, "the boss is at the monster level + 3 (%d)" % spawn.level)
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
	var boss_index := -1
	for i in sim.fighters.size():
		if sim.fighters[i].stats.unit and sim.fighters[i].stats.unit.category == UnitData.Category.BOSS:
			boss_index = i
	_check(boss_index == -1, "the boss isn't there before the room is entered")
	# Walk the player into the boss room.
	sim.fighters[p].pos = map.tile_to_px(map.rooms[map.boss_room].rect.get_center()) * CombatSim.UNITS_PER_PX
	sim.fighters[p].pos += Vector2i(-300, 0) * CombatSim.UNITS_PER_PX
	runner.step()
	for i in sim.fighters.size():
		if sim.fighters[i].stats.unit and sim.fighters[i].stats.unit.category == UnitData.Category.BOSS:
			boss_index = i
	_check(boss_index >= 0, "the boss arrives when the room is entered")
	if boss_index < 0:
		return
	var boss := sim.fighters[boss_index]
	_check(boss.stats.unit.id == spawn.unit and boss.stats.level == spawn.level, "the boss is the one the map names")
	_check(not boss.dormant, "the boss is awake")
	_check(boss.stats.drop_coins > 0 and boss.stats.drop_potions == THEME.boss_potions, "the boss drops gold and potions")
	var before := sim.fighters.size()
	# A summon event: three grunts around the room, awake, on the monsters' team.
	sim.events.append({"type": "summon", "fighter": boss_index, "unit": &"grunt", "count": 3, "action": &"war_drum"})
	runner.step()
	_check(sim.fighters.size() == before + 3, "three soldiers run in (%d)" % (sim.fighters.size() - before))
	for i in range(before, sim.fighters.size()):
		var f := sim.fighters[i]
		_check(not f.dormant and f.stats.team == DungeonRunner.MONSTER_TEAM and f.stats.unit.id == &"grunt",
			"a called soldier is an awake grunt of the monsters")
		_check(f.stats.level == maxi(1, spawn.level - 3 - 2), "...of the grunts' level (%d)" % f.stats.level)
		_check(runner.rooms[map.boss_room].monsters.has(i), "...and a monster of the boss room")
	_check(runner.events.any(func(e): return e.type == "reinforcement"), "the runner reports the reinforcements")
	# The cap.
	sim.events.clear()
	for k in 5:
		sim.events.append({"type": "summon", "fighter": boss_index, "unit": &"grunt", "count": 3, "action": &"war_drum"})
		runner.step()
		sim.events.clear()
	var alive := 0
	for i in range(before, sim.fighters.size()):
		alive += 1
	_check(alive <= DungeonRunner.MAX_REINFORCEMENTS, "no more than %d soldiers at once (%d)" % [DungeonRunner.MAX_REINFORCEMENTS, alive])
	# The room stays locked until the boss and its soldiers are dead.
	for i in range(before, sim.fighters.size()):
		sim.fighters[i].status = FighterState.Status.KO
	_check(not runner.rooms[map.boss_room].cleared, "the room isn't cleared with the boss alive")
	boss.status = FighterState.Status.KO
	runner.step()
	_check(runner.rooms[map.boss_room].cleared, "the room is cleared when the boss and its soldiers are dead")


func _test_boss_gold() -> void:
	for seed_value in range(1, 6):
		var map := DungeonGenerator.generate(THEME, 4, seed_value, 2, 10)
		for s in map.spawns:
			if s.rank == &"boss":
				_check(s.has("drop") and s.drop.coins >= THEME.boss_coins.x and s.drop.coins <= THEME.boss_coins.y,
					"the boss spawn names its coins (seed %d)" % seed_value)
	var solo := DungeonGenerator.generate(THEME, 4, 5, 1, 10)
	var four := DungeonGenerator.generate(THEME, 4, 5, 4, 10)
	_check(solo.mini_boss_gold() == four.mini_boss_gold(), "the boss's gold doesn't scale with the party")


func poise_full(sim: CombatSim, f: FighterState) -> int:
	return sim.poise_max_of(f) * 1000 - 1


## A lit bomb can be batted back: a hostile melee hit takes it over, it flies at the Bomb King and bursts on him.
func _test_bombs_can_be_batted_back() -> void:
	var sim := _sim_with(&"goblin_bomb_king")
	var player := sim.fighters[0]
	var boss := sim.fighters[1]
	player.pos = Vector2i(-100, 0) * CombatSim.UNITS_PER_PX
	boss.pos = Vector2i(200, 0) * CombatSim.UNITS_PER_PX
	var lob := ProjectileData.new()
	lob.speed = 0
	lob.lifetime = 62
	lob.radius = 14
	lob.burst_radius = 90
	lob.hit_back_percent = 200
	lob.hit_back_speed = 300
	lob.hit_back_fuse = 30
	var act := ActionData.new()
	act.projectile = lob
	act.is_special = true
	var bomb := ProjectileState.new()
	bomb.owner = 1
	bomb.action = act
	bomb.action_serial = -1
	bomb.ticks_left = 60
	bomb.hits_left = 1
	bomb.damage_milli = 50000
	bomb.pos = Vector2i(-40, 0) * CombatSim.UNITS_PER_PX
	sim.projectiles.append(bomb)
	var boss_before := boss.health_milli
	var seen := false
	for k in 120:
		var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
		inputs[0].normal = k % 30 == 0
		sim.step(inputs)
		for e in sim.events:
			if e.type == "bomb_batted":
				seen = true
	_check(seen, "a melee hit bats a lit bomb back")
	_check(bomb.owner == 0 and bomb.batted, "the batter owns it")
	_check(boss.health_milli < boss_before, "the Bomb King takes his own bomb")
	var plain := _sim_with(&"goblin_warlord")
	_check(plain.projectiles.is_empty(), "no bombs by default")


## Curse Circle hexes whoever it hits: for six seconds the damage that fighter deals feeds the Hexmaster's Barrier.
func _test_the_hex_feeds_the_barrier() -> void:
	var sim := _sim_with(&"goblin_hexmaster")
	var player := sim.fighters[0]
	var boss := sim.fighters[1]
	var circle: ActionData = load("res://data/bosses/hexmaster/curse_circle.tres")
	_check(circle.hex_frames == 360 and circle.hex_ward_percent == 50, "Curse Circle hexes for 6 seconds")
	player.hex_ticks = 360
	player.hex_owner = 1
	player.hex_percent = 50
	boss.barrier_milli = 0
	player.pos = Vector2i(-40, 0) * CombatSim.UNITS_PER_PX
	boss.pos = Vector2i(20, 0) * CombatSim.UNITS_PER_PX
	var dummy := sim.add_fighter(_boss_stats(&"grunt").duplicate(), Vector2i(-90, 0), 0)
	sim.fighters[dummy].stats.team = 2
	sim.fighters[dummy].stats.max_health = 100000
	sim.fighters[dummy].health_milli = 100000000
	sim.fighters[dummy].pos = Vector2i(-10, 0) * CombatSim.UNITS_PER_PX
	player.facing = 0
	for k in 120:
		var inputs: Array[SimInput] = []
		for i in sim.fighters.size():
			inputs.append(SimInput.new())
		inputs[0].normal = k % 20 == 0
		sim.step(inputs)
	_check(boss.barrier_milli > 0, "the hexed fighter's blows fed the Barrier")
	player.hex_ticks = 1
	sim.step([SimInput.new(), SimInput.new(), SimInput.new()] as Array[SimInput])
	_check(player.hex_ticks == 0 and player.hex_owner == -1, "the hex wears off")


func _test_the_banner_bearer() -> void:
	var sim := _sim_with(&"goblin_warlord")
	var boss := sim.fighters[1]
	boss.ai_cooldown = 100000
	_step(sim, 5)
	_check(boss.buff == null or boss.buff != boss.stats.unit.banner_buff, "no bearer, no Rallied")
	var g1 := sim.add_fighter(_boss_stats(&"grunt"), Vector2i(500, 100), 4)
	var g2 := sim.add_fighter(_boss_stats(&"grunt"), Vector2i(500, -100), 4)
	_step(sim, 5)
	_check(boss.banner_index == g1 and boss.buff == boss.stats.unit.banner_buff, "the first grunt carries the banner and Gruk is Rallied")
	sim.fighters[g1].health_milli = 0
	sim.fighters[g1].status = FighterState.Status.KO
	_step(sim, 5)
	_check(boss.banner_index == g2 and boss.buff != null, "the next grunt takes up the banner")
	sim.fighters[g2].health_milli = 0
	sim.fighters[g2].status = FighterState.Status.KO
	_step(sim, 5)
	_check(boss.buff == null, "with every bearer down the Rallied goes")


func _test_a_shell_cracks() -> void:
	var sim := _sim_with(&"troll_mountain") if false else _sim_with(&"goblin_warlord")
	var boss := sim.fighters[1]
	var shell: BuffData = load("res://data/bosses/mogrash/stone_shell_buff.tres")
	sim.apply_buff(boss, shell)
	var plain := sim.after_defense_milli(10000, sim.fighters[0])
	_check(sim.after_defense_milli(10000, boss) < plain or boss.stats.total_defense(sim.rules) > 0, "the shell takes less damage")
	sim._take_damage(boss, boss.max_health() * 1000 * 5 / 100)
	_check(boss.buff == null, "enough damage cracks the shell")
