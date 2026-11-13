extends SceneTree
## Headless test for the Deep, step 1 (docs/design/the-deep.md): the opening rule, a Depth's monster level, a normal
## run left alone, the theme and guardian drawn from the seed, Elite packs from Depth 6, the Race Fighter of every
## fifth Depth, the sand clock, the pay, the saved progress, the party's Depth, the Gatekeeper's Deep entry and
## monsters at levels 31 to 43. Run with:
##   godot --headless --path . --script res://tests/test_deep.gd

const D: DeepConfig = preload("res://data/dungeons/deep_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const CHEST: ChestConfig = preload("res://data/loot/chest_config.tres")
const POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const DungeonGate := preload("res://scripts/game/dungeon_gate.gd")
const U := CombatSim.UNITS_PER_PX

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _initialize() -> void:
	_test_opening()
	_test_levels()
	_test_normal_run_unchanged()
	_test_draw()
	_test_elite_packs()
	_test_fighter_depths()
	_test_clock()
	_test_pay()
	_test_curses()
	_test_roamer()
	_test_past_ten()
	_test_weekly()
	_test_saves()
	_test_party()
	_test_high_levels()
	_test_party_game()
	await _test_gate()
	if _failures.is_empty():
		print("test_deep: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _sheet(level: int, roost_floors: int) -> CharacterSheet:
	var c := CharacterSheet.new()
	c.level = level
	if roost_floors > 0:
		c.dungeon_floors[String(D.open_theme)] = roost_floors
	return c


func _test_opening() -> void:
	_check(not DeepRules.unlocked(null), "no character, no Deep")
	_check(not DeepRules.unlocked(_sheet(30, 2)), "the Roost's third floor not beaten: closed")
	_check(not DeepRules.unlocked(_sheet(29, 3)), "level 29: closed")
	_check(DeepRules.unlocked(_sheet(30, 3)), "level 30 with the third floor beaten: open")
	_check(DeepRules.open_depth(_sheet(30, 2)) == 0, "closed means Depth 0 open")
	_check(DeepRules.open_depth(_sheet(30, 3)) == 1, "the first Depth opens first")
	var c := _sheet(30, 3)
	c.deep_open = 4
	_check(DeepRules.open_depth(c) == 4, "an opened Depth is the highest open")
	c.deep_open = 99
	_check(DeepRules.open_depth(c) == D.last_depth, "the Deep ends at the last built Depth")


func _test_levels() -> void:
	for depth in range(1, D.last_depth + 1):
		_check(D.monster_level(depth) == 30 + depth, "Depth %d plays at monster level %d" % [depth, 30 + depth])
		_check(D.depth_of(30 + depth) == depth, "monster level %d means Depth %d" % [30 + depth, depth])
	_check(D.depth_of(30) == 0 and D.depth_of(1) == 0, "a normal run's monster level is no Depth")
	var run := DungeonRun.deep(7, 12345, [{"name": "A", "level": 30}] as Array[Dictionary])
	_check(run.depth == 7 and run.monster_level == 37 and run.is_deep(), "a Deep run knows its Depth and monster level")
	_check(run.floor_number() == run.theme.floor_count(), "a Deep run plays the theme's boss floor")
	_check(run.theme.level_data(run.level).boss_room, "...which ends on the boss")
	_check(DungeonRun.max_level() == 30 and DungeonRun.max_level(true) == 30 + D.last_depth, "levels past 30 are for the Deep only")
	var map := run.make_map()
	_check(map.depth == 7 and map.monster_level == 37, "the map is made for the Depth")


func _spawn_signature(map: DungeonMap) -> String:
	var parts: Array[String] = []
	for s in map.spawns:
		parts.append("%d|%s|%s|%d|%s|%s" % [s.room, s.tile, s.rank, s.level, s.unit, s.trigger])
	return ";".join(parts)


func _test_normal_run_unchanged() -> void:
	for theme in DungeonRun.THEMES:
		for seed_value in [3, 11]:
			var a := DungeonGenerator.generate(theme, 4, seed_value, 2, 30)
			var b := DungeonGenerator.generate(theme, 4, seed_value, 2, 30, 0, 0)
			_check(_spawn_signature(a) == _spawn_signature(b) and a.depth == 0, "%s: depth 0 is the normal dungeon" % theme.id)
			for s in a.spawns:
				_check(s.level <= theme.max_enemy_level, "%s: a normal run keeps its level cap" % theme.id)
	var run := DungeonRun.new(DungeonRun.THEMES[0], 3, 5, [{"name": "A", "level": 12}] as Array[Dictionary])
	_check(run.depth == 0 and not run.is_deep(), "a normal run has no Depth")
	var sheet := CharacterSheet.new()
	_check(run.record_clear(sheet) and sheet.floors_cleared(&"crypt") == 2, "a normal run still records its floor")
	var deep := DungeonRun.deep(1, 9, [{"name": "A", "level": 30}] as Array[Dictionary])
	_check(not deep.record_clear(sheet), "a Deep run records no dungeon floor")
	var runner := _runner_for(DungeonRun.THEMES[2], 4, 8, 0)
	_check(not runner.has_clock() and runner.clock_left() == 0 and not runner.cleared_in_time(), "a normal run has no clock")


func _test_draw() -> void:
	var seen := {}
	for seed_value in range(1, 200):
		var a := DungeonRun.deep(1, seed_value, [] as Array[Dictionary])
		var b := DungeonRun.deep(1, seed_value, [] as Array[Dictionary])
		_check(a.theme == b.theme, "the theme is the seed's")
		seen[a.theme.id] = true
		var map := a.make_map()
		var boss := ""
		for s in map.spawns:
			if s.rank == &"boss":
				boss = str(s.unit)
		_check(a.theme.bosses.has(StringName(boss)), "the guardian is one of the theme's bosses")
		_check(_spawn_signature(map) == _spawn_signature(b.make_map()), "the same seed makes the same floor")
	_check(seen.size() == DungeonRun.THEMES.size(), "every theme can be drawn")


## Soldiers' ranks of each room of a map: room -> [rank].
func _packs(map: DungeonMap) -> Dictionary:
	var out := {}
	for s in map.spawns:
		if s.rank in [&"grunt", &"champion", &"elite"]:
			if not out.has(s.room):
				out[s.room] = []
			out[s.room].append(s.rank)
	return out


func _test_elite_packs() -> void:
	for theme in DungeonRun.THEMES:
		for seed_value in [2, 9, 40]:
			var floor_level := theme.level_of_floor(theme.floor_count())
			var below := DungeonGenerator.generate(theme, floor_level, seed_value, 1, 33, 0, 3)
			var plain := DungeonGenerator.generate(theme, floor_level, seed_value, 1, 35, 0, 0)
			var same := true
			for k in plain.spawns.size():
				if below.spawns[k].rank != plain.spawns[k].rank:
					same = false
			_check(same, "%s: no Elite pack rule below Depth %d" % [theme.id, D.curse_from_depth])
			var deep := DungeonGenerator.generate(theme, floor_level, seed_value, 1, 36, 0, 6)
			var packs := _packs(deep)
			_check(not packs.is_empty(), "%s: a Deep floor has packs" % theme.id)
			for room in packs:
				var ranks: Array = packs[room]
				_check(ranks.has(&"elite"), "%s seed %d: every pack has an Elite from Depth 6" % [theme.id, seed_value])
			# One Grunt in three of what is left a Champion: no pack keeps three or more Grunts in a row.
			for room in packs:
				var run := 0
				for r in packs[room]:
					run = run + 1 if r == &"grunt" else 0
					_check(run < D.champion_every, "%s: a Champion replaces every third Grunt" % theme.id)
			for s in deep.spawns:
				if s.rank == &"elite":
					_check(s.level == 36 + int(theme.rank_level_offset.elite) and s.unit == StringName("%s_elite" % theme.race), "an Elite pack Elite is the race's Elite at its level")
			_check(_spawn_signature(deep) == _spawn_signature(DungeonGenerator.generate(theme, floor_level, seed_value, 1, 36, 0, 6)), "Elite packs are deterministic")


func _fighters_in(map: DungeonMap) -> int:
	var n := 0
	for s in map.spawns:
		if s.rank == &"fighter" and s.trigger == &"enter":
			n += 1
	return n


func _test_fighter_depths() -> void:
	for theme in DungeonRun.THEMES:
		var lvl := theme.level_of_floor(theme.floor_count())
		for depth in range(1, D.last_depth + 1):
			var map := DungeonGenerator.generate(theme, lvl, 17, 1, 30 + depth, 0, depth)
			var want := 1 if depth % D.fighter_every == 0 else 0
			var boss_here := map.spawns.any(func(s): return s.rank == &"boss" and s.room == map.boss_room)
			_check(boss_here, "%s Depth %d: the boss is there" % [theme.id, depth])
			_check(_fighters_in(map) == want, "%s Depth %d: %d Race Fighter(s) at the end" % [theme.id, depth, want])
			if want == 1:
				for s in map.spawns:
					if s.rank == &"fighter" and s.trigger == &"enter":
						_check(s.room == map.boss_room and s.trigger == &"enter" and s.has("fighter") and s.level == 30 + depth,
							"%s Depth %d: the Fighter guards the boss room at the monsters' level" % [theme.id, depth])
				var taken := {}
				for s in map.spawns:
					if s.room == map.boss_room:
						_check(not taken.has(s.tile), "no two end guards share a tile")
						taken[s.tile] = true


func _runner_for(theme: DungeonTheme, level_number: int, seed_value: int, depth: int) -> DungeonRunner:
	var map := DungeonGenerator.generate(theme, level_number, seed_value, 1, 30 + depth if depth > 0 else 20, 0, depth)
	var config: SimConfig = CONFIG.duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_size_px().x
	config.arena_half_height = map.half_size_px().y
	var sim := CombatSim.new(config, 5)
	var stats: FighterStats = PLAYER.duplicate()
	stats.refill_on_ko = false
	var p := sim.add_fighter(stats, map.tile_to_px(map.start_tiles[0]), 0)
	var players: Array[int] = [p]
	return DungeonRunner.new(map, theme, sim, players)


func _clear(runner: DungeonRunner) -> void:
	var map := runner.map
	runner.sim.fighters[0].pos = map.tile_to_px(map.rooms[map.chest_room].rect.get_center()) * U
	runner.step()
	for m in runner.rooms[map.chest_room].monsters:
		runner.sim.hazard_hit(m, 100000000)
	runner.step()


func _test_clock() -> void:
	var theme: DungeonTheme = DungeonRun.THEMES[5]
	var runner := _runner_for(theme, 4, 6, 3)
	_check(runner.has_clock() and runner.clock_limit == D.clock_ticks and runner.clock_left() == D.clock_ticks, "a Deep run starts with the whole sand")
	for k in 600:
		runner.step()
	_check(runner.ticks == 600 and runner.clock_left() == D.clock_ticks - 600 and not runner.clock_out(), "the sand runs a tick at a time")
	var saved := runner.save()
	var twin := _runner_for(theme, 4, 6, 3)
	twin.load(saved)
	_check(twin.ticks == 600 and twin.checksum() == runner.checksum(), "the clock is part of the saved state")
	_check(DeepRules.clock_text(D.clock_ticks) == "12:00" and DeepRules.clock_text(1) == "0:01", "the clock reads minutes and seconds")
	_clear(runner)
	_check(runner.finished and runner.cleared_in_time() and runner.clear_ticks == 602, "a clear with sand left is in time")
	var left := runner.clock_left()
	for k in 100:
		runner.step()
	_check(runner.clock_left() == left and runner.ticks == 602, "the clock stops at the clear")
	# Late.
	var late := _runner_for(theme, 4, 6, 3)
	late.ticks = D.clock_ticks + 50
	_check(late.clock_out() and late.clock_left() == 0, "the sand has run out")
	_clear(late)
	_check(late.finished and not late.cleared_in_time() and late.clock_out(), "a late clear is not in time but is a clear")
	# A fall.
	var fall := _runner_for(theme, 4, 6, 3)
	for k in 30:
		fall.step()
	fall.sim.hazard_hit(0, 100000000)
	fall.step()
	var stopped := fall.ticks
	for k in 30:
		fall.step()
	_check(fall.failed and not fall.cleared_in_time() and fall.clear_ticks == 0 and fall.ticks == stopped, "a fall stops the sand and opens nothing")
	# What a clear writes.
	var c := _sheet(30, 3)
	var got := DeepRules.record(c, 1, true)
	_check(got.first and got.opened and c.deep_open == 2 and c.deep_best == 1, "an in time clear of Depth 1 opens Depth 2")
	got = DeepRules.record(c, 2, false)
	_check(got.first and not got.opened and c.deep_open == 2 and c.deep_best == 2, "a late clear opens nothing")
	got = DeepRules.record(c, 2, true)
	_check(not got.first and got.opened and c.deep_open == 3, "...an in time clear after it still opens the next Depth")
	got = DeepRules.record(c, 1, true)
	_check(not got.first and not got.opened and c.deep_open == 3, "a lower Depth opens nothing and is no first clear")
	c.deep_open = D.last_depth
	got = DeepRules.record(c, D.last_depth, true)
	_check(not got.opened and c.deep_open == D.last_depth and c.deep_best == D.last_depth, "the last built Depth opens nothing more")


func _total(loot: ChestLoot) -> int:
	var n := 0
	for j in loot.jewels:
		n += j
	return n


func _test_pay() -> void:
	var boss := &"dragonkin_wyrm"
	var base := ChestRoller.roll(CHEST, POOL, 4, 35, 0, &"barbarian", 77, 0, true, null, 0, boss, 0)
	var plain := ChestRoller.roll(CHEST, POOL, 4, 35, 0, &"barbarian", 77, 0, true, null, 0, boss, 0, [], {}, false, 0, false)
	_check(_total(base) == _total(plain) and base.gold == plain.gold, "depth 0 rolls as before")
	_check(base.gold == CHEST.gold_per_level * 35, "a boss floor pays 100 gold x the monsters' level")
	var d3 := ChestRoller.roll(CHEST, POOL, 4, 33, 0, &"barbarian", 77, 0, true, null, 0, boss, 0, [], {}, false, 3, false)
	var d3_base := ChestRoller.roll(CHEST, POOL, 4, 33, 0, &"barbarian", 77, 0, true, null, 0, boss, 0)
	_check(_total(d3) == _total(d3_base) and d3.gear.size() == d3_base.gear.size(), "Depth 3 rolls no extra jewel and no Fighter's rolls")
	_check(D.fighters_beaten(5) == 1 and D.fighters_beaten(10) == 1 and D.fighters_beaten(4) == 0, "only the Depths with a Race Fighter count one beaten")
	for depth: int in D.jewel_roll_depths:
		var ml := 30 + depth
		var with := ChestRoller.roll(CHEST, POOL, 4, ml, 0, &"barbarian", 77, 0, true, null, 0, boss, 0, [], {}, false, depth, false)
		var without := ChestRoller.roll(CHEST, POOL, 4, ml, 0, &"barbarian", 77, 0, true, null, 0, boss, 0)
		var fighter_jewels := D.fighter_chest_rolls * CHEST.fighter_jewel_rolls + D.curse_jewel_rolls * D.curse_count(depth)
		_check(_total(with) == _total(without) + D.extra_jewel_rolls + fighter_jewels, "Depth %d rolls %d extra jewel(s) and the Race Fighter's" % [depth, D.extra_jewel_rolls])
		_check(with.gear.size() == without.gear.size() + D.fighter_chest_rolls * CHEST.fighter_gear_rolls, "Depth %d adds the Race Fighter's gear roll" % depth)
	var first := ChestRoller.roll(CHEST, POOL, 4, 31, 0, &"barbarian", 77, 0, true, null, 0, boss, 0, [], {}, false, 1, true)
	var again := ChestRoller.roll(CHEST, POOL, 4, 31, 0, &"barbarian", 77, 0, true, null, 0, boss, 0, [], {}, false, 1, false)
	_check(first.jewels[D.first_clear_jewel] == again.jewels[D.first_clear_jewel] + D.first_clear_jewels and _total(first) == _total(again) + D.first_clear_jewels,
		"a first clear adds its jewel on top of the rolls")
	var c := _sheet(30, 3)
	var r1 := DeepRules.record(c, 1, false)
	var r2 := DeepRules.record(c, 1, true)
	_check(r1.jewels.get(D.first_clear_jewel, 0) == D.first_clear_jewels and r2.jewels.is_empty(), "the first clear pays its jewel once per Depth")
	_check(DeepRules.cleared_before(c, 1) and not DeepRules.cleared_before(c, 2), "a Depth cleared before is remembered")
	# The unique: double on every fifth Depth. At the pity cap (50%) the double is certain; at Depth 4 it is not.
	var u := Uniques.TABLE.of_boss(boss)
	_check(u != null, "the test boss has a unique")
	var cap_misses := 100
	var five := 0
	var four := 0
	for seed_value in range(1, 121):
		if ChestRoller.roll(CHEST, POOL, 4, 35, 0, &"barbarian", seed_value, 0, true, null, 0, boss, cap_misses, [], {}, false, 5, false).unique_dropped:
			five += 1
		if ChestRoller.roll(CHEST, POOL, 4, 34, 0, &"barbarian", seed_value, 0, true, null, 0, boss, cap_misses, [], {}, false, 4, false).unique_dropped:
			four += 1
	_check(five == 120, "at the cap the double chance is certain on Depth 5 (%d of 120)" % five)
	_check(four < 100 and four > 30, "Depth 4 keeps the normal chance (%d of 120)" % four)
	_check(D.unique_percent(5) == 200 and D.unique_percent(10) == 200 and D.unique_percent(4) == 100 and D.unique_percent(0) == 100, "every fifth Depth doubles")


func _test_saves() -> void:
	var c := _sheet(30, 3)
	c.deep_open = 6
	c.deep_best = 5
	var back := CharacterSheet.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	_check(back.deep_open == 6 and back.deep_best == 5, "the Deep's progress is saved and loaded")
	var old := c.to_dict()
	old.erase("deep_open")
	old.erase("deep_best")
	var loaded := CharacterSheet.from_dict(old)
	_check(loaded.deep_open == 0 and loaded.deep_best == 0, "an old save loads with the Deep at 0")
	# A character sent as text carries its open Depth (the floors it comes from stay home).
	var sent := CharacterSheet.from_code(c.to_code(), StatRules.new())
	_check(sent.deep_remote and DeepRules.open_depth(sent) == 6, "a character's text carries its open Depth for the party rule")
	var shut := _sheet(30, 2)
	shut.deep_open = 4
	var shut_sent := CharacterSheet.from_code(shut.to_code(), StatRules.new())
	_check(DeepRules.open_depth(shut_sent) == 0, "a closed Deep stays closed in a character's text")


func _vault_with(sheet: CharacterSheet) -> Dictionary:
	return {"roster": {"slots": [sheet.to_dict()]}, "chest": AccountStore.to_dict(AccountChest.new())}


func _test_server_pay() -> void:
	var c := _sheet(30, 3)
	c.deep_open = 3
	var vault := _vault_with(c)
	var got := DungeonRewards.deep_clear(vault, 0, 3, true)
	var back := CharacterSheet.from_dict(vault.roster.slots[0])
	_check(got.depth == 3 and got.first and back.deep_open == 4 and back.deep_best == 3, "the server writes an in time clear on the vault's character")
	got = DungeonRewards.deep_clear(vault, 0, 3, false)
	_check(got.depth == 3 and not got.first and CharacterSheet.from_dict(vault.roster.slots[0]).deep_open == 4, "a repeat is no first clear")
	got = DungeonRewards.deep_clear(vault, 0, 9, true)
	_check(got.depth == 0 and not got.first and CharacterSheet.from_dict(vault.roster.slots[0]).deep_open == 4, "a Depth the vault has not opened pays as a plain boss floor")
	var open := DungeonRewards.chest(vault, 0, 0, 4, 35, 0, 77, true, 0, &"dragonkin_wyrm", [], false, 5, true)
	_check(open.has("loot") and open.loot.jewels[D.first_clear_jewel] >= D.first_clear_jewels, "the server's chest carries the Depth's pay")


func _test_party() -> void:
	_test_server_pay()
	var a := _sheet(30, 3)
	a.deep_open = 5
	var b := _sheet(30, 3)
	b.deep_open = 3
	var closed := _sheet(30, 1)
	_check(DeepRules.party_depth([a, b]) == 3, "a party plays the lowest of its members' open Depths")
	_check(DeepRules.party_depth([a]) == 5, "alone, the character's own")
	_check(DeepRules.party_depth([a, closed]) == 0, "a member without the Deep keeps it closed for the party")
	_check(DeepRules.party_depth([]) == 0, "nobody, no Depth")


func _test_high_levels() -> void:
	for theme in DungeonRun.THEMES:
		var race: RaceData = load("res://data/races/%s.tres" % theme.race)
		for level in range(31, 54):
			for rank in [&"grunt", &"champion", &"elite"]:
				var stats := DungeonRunner.soldier_stats(race, rank, level)
				_check(stats != null and stats.level == level, "%s %s builds at level %d" % [theme.id, rank, level])
		for id in theme.bosses:
			for level in [33, 43, 53]:
				var spawn := {"rank": &"boss", "unit": id, "level": level, "tile": Vector2i(3, 3), "party": 1}
				var stats := DungeonRunner.monster_stats(theme, spawn)
				_check(stats != null and stats.level == level, "%s builds at level %d" % [id, level])
		for f in RaceFighters.of_race(theme.race):
			for level in [31, 36, 40, 50]:
				var stats := DungeonRunner.named_fighter_stats(f.id, race, level)
				_check(stats != null and stats.deep_levels == level - 30, "%s builds at level %d" % [f.id, level])
	# Health grows with the level, for soldiers and for Fighters.
	var race: RaceData = load("res://data/races/goblin.tres")
	var s30 := DungeonRunner.soldier_stats(race, &"elite", 30)
	var s42 := DungeonRunner.soldier_stats(race, &"elite", 42)
	var sim := CombatSim.new(CONFIG, 1)
	var i30 := sim.add_fighter(s30, Vector2i.ZERO, 0)
	var i42 := sim.add_fighter(s42, Vector2i(100, 0), 0)
	_check(sim.fighters[i42].max_health() > sim.fighters[i30].max_health(), "a level 42 soldier has more Health than a level 30 one")
	var fr: RaceFighterData = RaceFighters.of_race(&"goblin")[0]
	var f30 := sim.add_fighter(DungeonRunner.named_fighter_stats(fr.id, race, 30), Vector2i(200, 0), 0)
	var f40 := sim.add_fighter(DungeonRunner.named_fighter_stats(fr.id, race, 40), Vector2i(300, 0), 0)
	_check(sim.fighters[f40].max_health() > sim.fighters[f30].max_health(), "a level 40 Fighter has more Health than a level 30 one")
	_check(sim.rules.soldier_level_damage_percent(sim.fighters[f40].stats) > sim.rules.soldier_level_damage_percent(sim.fighters[f30].stats),
		"...and hits harder")
	var top_stats: FighterStats = PLAYER.duplicate()
	top_stats.level = 30
	var over_stats: FighterStats = PLAYER.duplicate()
	over_stats.level = 60
	var top := sim.add_fighter(top_stats, Vector2i(400, 0), 0)
	var over := sim.add_fighter(over_stats, Vector2i(500, 0), 0)
	_check(sim.fighters[top].max_health() == sim.fighters[over].max_health(), "a player's level still stops at the top")
	# A Deep floor plays: a hundred ticks of a level 43 floor run without error.
	var runner := _runner_for(DungeonRun.THEMES[4], 4, 3, 10)
	runner.sim.fighters[0].pos = runner.map.tile_to_px(runner.map.rooms[1].rect.get_center()) * U
	for k in 100:
		runner.step()
		var inputs: Array[SimInput] = [SimInput.new()]
		for n in range(1, runner.sim.fighters.size()):
			inputs.append(SimInput.new())
		runner.sim.step(inputs)
	_check(runner.sim.tick == 100, "a Depth 10 floor plays")


## The party's game of a Deep run is deterministic and its clock travels with the saved game (rollback, a newcomer, a
## kept dungeon).
func _test_party_game() -> void:
	var members: Array[Dictionary] = [{"name": "A", "level": 30}, {"name": "B", "level": 30}]
	var make := func() -> DungeonGame:
		var run := DungeonRun.deep(10, 21, members)
		run.seats = DungeonRun.MAX_PARTY
		var presets: Array[FighterStats] = []
		for m in members:
			presets.append(DungeonGame.player_stats(PLAYER.duplicate()))
		return DungeonGame.new(run, presets, true)
	var a: DungeonGame = make.call()
	var b: DungeonGame = make.call()
	_check(a.runner.has_clock() and a.map.depth == 10, "the party's game is the Deep's")
	for k in 200:
		var inputs: Array[SimInput] = []
		for n in DungeonRun.MAX_PARTY:
			inputs.append(SimInput.new())
		a.step(inputs)
		b.step(inputs)
	_check(a.checksum() == b.checksum() and a.runner.ticks == 200, "two games of the same Deep run agree")
	var saved := a.save()
	for k in 50:
		var inputs: Array[SimInput] = []
		for n in DungeonRun.MAX_PARTY:
			inputs.append(SimInput.new())
		a.step(inputs)
	a.load(saved)
	_check(a.runner.ticks == 200 and a.checksum() == b.checksum(), "a rollback puts the clock back with the game")
	var text := a.pack(saved)
	var c: DungeonGame = make.call()
	var stats := {}
	for k in 2:
		stats[k] = DungeonGame.player_stats(PLAYER.duplicate())
	_check(c.unpack(text, stats) and c.runner.ticks == 200 and c.runner.clock_limit == D.clock_ticks, "a newcomer receives the clock")


func _test_gate() -> void:
	DungeonGate.last_theme = -1
	var gate: DungeonGate = DungeonGate.new()
	root.add_child(gate)
	await process_frame
	var members: Array[Dictionary] = [{"name": "Ana", "level": 30, "archetype": &"barbarian"}]
	# A character the Deep is closed to never reaches it.
	gate.sheet = _sheet(30, 2)
	gate.open(members)
	for k in 8:
		gate.step_theme(1)
	_check(not gate.in_deep() and gate.theme_index == DungeonRun.THEMES.size() - 1 if DungeonRun.dungeon_open(gate.sheet, DungeonRun.THEMES.size() - 1) else not gate.in_deep(),
		"a closed Deep is not offered")
	# An open one is the entry after the six dungeons; Go enters the highest open Depth.
	var c := _sheet(30, 3)
	c.deep_open = 4
	for theme in DungeonRun.THEMES:
		c.dungeon_floors[String(theme.id)] = theme.floor_count()
	gate.sheet = c
	members[0]["deep"] = 4
	gate.open(members)
	for k in 8:
		gate.step_theme(1)
	_check(gate.in_deep() and gate.depth_picked == 4, "the Deep is the entry after the six dungeons, on the highest open Depth")
	_check(gate._mode_buttons.size() == 1, "only Easy is shown")
	var got: Array = []
	gate.descend.connect(func(r): got.append(r))
	gate._on_start()
	_check(got.size() == 1 and got[0].depth == 4 and got[0].monster_level == 34 and got[0].level == got[0].theme.level_of_floor(3),
		"Go enters the highest open Depth at its monster level")
	gate.open(members)
	gate.pick_depth(2)
	_check(gate.depth_picked == 2, "a lower Depth can be picked")
	gate.pick_depth(9)
	_check(gate.depth_picked == 2, "a Depth not open is refused")
	_check(gate._deep_row.get_child_count() >= 3 and gate._ranks.get_child_count() >= 2, "the card shows icons and numbers")
	gate.set_advanced(true)
	gate.set_advanced(false)
	gate.pick_theme(0)
	_check(not gate.in_deep(), "a dungeon can be picked again")
	# This week's Depth: the week's seed at the fixed Depth, only once it is open.
	gate.open(members)
	gate.pick_theme(DungeonGate.deep_index())
	gate.pick_weekly(true)
	_check(not gate.weekly, "this week's Depth is refused while its Depth is not open")
	c.deep_open = D.weekly_depth
	members[0]["deep"] = D.weekly_depth
	gate.open(members)
	gate.pick_theme(DungeonGate.deep_index())
	gate.pick_weekly(true)
	_check(gate.weekly and gate.depth_picked == D.weekly_depth and gate.deep_seed == D.weekly_seed(DeepRules.this_week()), "this week's Depth is the fixed Depth with the week's seed")
	gate.pick_depth(2)
	_check(not gate.weekly and gate.depth_picked == 2, "picking another Depth leaves this week's")
	gate.pick_weekly(true)
	var wk: Array = []
	gate.descend.connect(func(r): wk.append(r))
	gate._on_start()
	_check(wk.size() == 1 and wk[0].depth == D.weekly_depth and wk[0].seed_value == D.weekly_seed(DeepRules.this_week()), "Go plays this week's Depth on the week's seed")
	gate.board = [{"name": "Ana", "ticks": 21600}]
	gate.open(members)
	gate.pick_theme(DungeonGate.deep_index())
	_check("Ana" in gate.deep_text() and not gate.weekly, "the card lists the Kingdom's board; opening forgets the pick")
	# A party plays its lowest member's Depth.
	members.append({"name": "Bo", "level": 30, "archetype": &"wizard", "deep": 2})
	gate.open(members)
	gate.step_theme(1)
	gate.pick_theme(DungeonGate.deep_index())
	_check(gate.depth_picked == 2, "a party's default Depth is its lowest")
	gate.queue_free()


func _test_curses() -> void:
	_check(D.curse_ids.size() == 5 and D.curse_names.size() == 5 and D.curse_lines.size() == 5 and D.curse_icons.size() == 5 and D.curse_percents.size() == 5,
		"the curse table has five entries of every column")
	for depth in range(0, D.curse_from_depth):
		_check(D.curse_count(depth) == 0 and D.curses(depth, 77).is_empty(), "Depth %d has no curse" % depth)
	for depth in range(D.curse_from_depth, D.second_curse_from_depth):
		_check(D.curse_count(depth) == 1 and D.curses(depth, 77).size() == 1, "Depth %d has one curse" % depth)
	_check(D.curse_count(D.second_curse_from_depth) == 2, "two curses from Depth %d" % D.second_curse_from_depth)
	var two := D.curses(D.second_curse_from_depth, 5)
	_check(two.size() == 2 and two[0] != two[1], "two curses are different")
	var seen := {}
	for seed_value in 60:
		var a := D.curses(5, seed_value)
		_check(a == D.curses(5, seed_value) and a.size() == 1 and D.curse_ids.has(a[0]), "the curse is drawn from the seed, the same twice")
		seen[a[0]] = true
	_check(seen.size() == D.curse_ids.size(), "every curse is drawn by some seed")
	for id in D.curse_ids:
		_check(D.curse_name(id) != "" and D.curse_line(id) != "" and D.curse_icon(id) != "", "curse %s has a name, a line and an icon" % id)
		var cell := DeepRules.curse_cell(id, load("res://art/style/kingdom.tres"))
		_check(cell.has("texture") and cell.texture != null or cell.has("glyph"), "curse %s has a picture" % id)
	# The levers on the monsters, through a runner built on a seed that draws each curse.
	var theme: DungeonTheme = DungeonRun.THEMES[0]
	var floor_level := theme.level_of_floor(theme.floor_count())
	for id in D.curse_ids:
		var seed_value := 1
		while not D.curses(5, seed_value).has(id):
			seed_value += 1
		var runner := _runner_for(theme, floor_level, seed_value, 5)
		var plain := _runner_for(theme, floor_level, seed_value, 3)
		_check(runner.curses == [id] and plain.curses.is_empty(), "the runner carries its curse (%s)" % id)
		var spawn: Dictionary = runner.map.spawns[0].duplicate()
		spawn["party"] = 1
		var base := DungeonRunner.monster_stats(theme, spawn)
		var cursed := DungeonRunner.monster_stats(theme, spawn, runner.curses)
		match id:
			&"fury":
				_check(cursed.damage_percent() == base.damage_percent() * D.curse_percent(id) / 100 and cursed.health_percent() == base.health_percent(), "Fury raises the monsters' damage only")
			&"thick_hide":
				_check(cursed.health_percent() == base.health_percent() * D.curse_percent(id) / 100 and cursed.damage_percent() == base.damage_percent(), "Thick hide raises Health only")
			&"dry":
				_check(cursed.curse_no_potions and not base.curse_no_potions, "Drought stops potions dropping")
			&"fast_sand":
				_check(runner.clock_limit == D.clock_ticks * 100 / D.curse_percent(id) and plain.clock_limit == D.clock_ticks, "Fast sand shortens the clock")
			&"twin_elites":
				for room in _packs(runner.map):
					var pack: Array = _packs(runner.map)[room]
					var grunts := pack.filter(func(r): return r != &"elite").size()
					_check(pack.count(&"elite") >= mini(2, pack.size()) or grunts == 0, "Twin Elites: a pack holds two Elites: %s" % [pack])
	# The potion curse works in the sim: a killed monster drops none.
	var sim_runner := _runner_for(theme, floor_level, 1, 5)
	var stats: FighterStats = PLAYER.duplicate()
	stats.curse_no_potions = true
	stats.drop_potions = 3
	var sim := sim_runner.sim
	var m := sim.add_fighter(stats, Vector2i.ZERO, 0)
	var before := sim.pickups.size()
	sim._drop_loot(sim.fighters[m])
	_check(sim.pickups.size() == before, "a cursed monster drops no potion")
	var stats2: FighterStats = PLAYER.duplicate()
	stats2.drop_potions = 3
	var m2 := sim.add_fighter(stats2, Vector2i.ZERO, 0)
	sim._drop_loot(sim.fighters[m2])
	_check(sim.pickups.size() > before, "...and an uncursed one drops them")
	# The pay.
	var boss := &"dragonkin_wyrm"
	var cursed_loot := ChestRoller.roll(CHEST, POOL, 4, 35, 0, &"barbarian", 77, 0, true, null, 0, boss, 0, [], {}, false, 5, false)
	var clear := ChestRoller.roll(CHEST, POOL, 4, 33, 0, &"barbarian", 77, 0, true, null, 0, boss, 0, [], {}, false, 3, false)
	_check(D.gold_percent(5) == 100 + D.curse_gold_percent and D.gold_percent(3) == 100, "a cursed Depth pays its gold knob more")
	_check(cursed_loot.gold == CHEST.gold_per_level * 35 * D.gold_percent(5) / 100 and clear.gold == CHEST.gold_per_level * 33, "the chest gold follows it")
	_check(_total(cursed_loot) == _total(ChestRoller.roll(CHEST, POOL, 4, 35, 0, &"barbarian", 77, 0, true, null, 0, boss, 0)) + D.extra_jewel_rolls + D.fighter_chest_rolls * CHEST.fighter_jewel_rolls + D.curse_jewel_rolls,
		"a curse rolls its extra jewel")
	_check(DeepRules.curse_lines(5, 1).size() == 1 and DeepRules.curse_lines(3, 1).is_empty(), "the card has a line for each curse")


func _roamers_in(map: DungeonMap) -> Array:
	return map.spawns.filter(func(s): return s.trigger == &"roam")


func _test_roamer() -> void:
	_check(not D.roams(D.roam_from_depth - 1) and D.roams(D.roam_from_depth) and D.roams(D.last_depth), "a Fighter roams from Depth %d" % D.roam_from_depth)
	for theme in DungeonRun.THEMES:
		var lvl := theme.level_of_floor(theme.floor_count())
		for depth in [D.roam_from_depth - 1, D.roam_from_depth, D.last_depth]:
			var map := DungeonGenerator.generate(theme, lvl, 23, 1, 30 + depth, 0, depth)
			var roam := _roamers_in(map)
			if not D.roams(depth):
				_check(roam.is_empty(), "%s Depth %d: no roaming Fighter" % [theme.id, depth])
				continue
			_check(roam.size() == 1, "%s Depth %d: one roaming Fighter" % [theme.id, depth])
			if roam.size() != 1:
				continue
			var r: Dictionary = roam[0]
			var at := map.main_path.find(r.room)
			_check(at > 0 and at < map.main_path.size() - 1 and r.rank == &"fighter" and r.has("fighter") and r.level == 30 + depth,
				"%s Depth %d: it starts on the main path between the start and the boss room, at the monsters' level" % [theme.id, depth])
			_check(_spawn_signature(map) == _spawn_signature(DungeonGenerator.generate(theme, lvl, 23, 1, 30 + depth, 0, depth)), "the roaming Fighter is deterministic")
	var theme: DungeonTheme = DungeonRun.THEMES[1]
	var lvl := theme.level_of_floor(theme.floor_count())
	var runner := _runner_for(theme, lvl, 23, D.roam_from_depth)
	var map := runner.map
	_check(runner.roamer >= 0 and runner.sim.fighters[runner.roamer].dormant, "the roamer waits as a sleeper on the floor")
	var guards := 0
	for room in runner.rooms:
		guards += room.monsters.has(runner.roamer) as int
	_check(guards == 0, "it is no room's monster, so no room waits for its death")
	runner.sim.fighters[0].pos = Vector2i(-10000000, -10000000)
	var start := runner.roam_at
	var moved := false
	for k in 600:
		runner.step()
		moved = moved or runner.roam_at != start
	_check(moved and not runner.roam_hunting, "it walks while nobody is near")
	var off_floor := 0
	for k in 600:
		runner.step()
		var tile := Vector2i((runner.roam_at - map.origin_px()) / map.tile_size)
		if not map.is_floor(tile):
			off_floor += 1
	_check(off_floor == 0, "it keeps to the floor, corridors included")
	var saved := runner.save()
	var other := _runner_for(theme, lvl, 23, D.roam_from_depth)
	other.load(saved)
	_check(other.roam_at == runner.roam_at and other.roam_leg == runner.roam_leg and other.checksum() == runner.checksum(), "its walk is saved and loaded")
	runner.sim.fighters[0].pos = runner.roam_at * U + Vector2i(D.roam_sight_px / 2 * U, 0)
	runner.step()
	_check(runner.roam_hunting and not runner.sim.fighters[runner.roamer].dormant, "it hunts a player within its sight")
	_check(runner.events.any(func(e): return e.type == &"roamer_spotted"), "and says so")
	var held := runner.roam_at
	for k in 30:
		runner.step()
	_check(runner.roam_at == held, "a hunting roamer is no longer walked by the runner")


func _test_past_ten() -> void:
	_check(D.last_depth == 20 and D.is_built(11) and D.is_built(20) and not D.is_built(21), "the climb goes on to Depth 20")
	_check(D.monster_level(20) == 50 and D.depth_of(50) == 20 and DungeonRun.max_level(true) == 50, "Depth 20 plays at monster level 50")
	for depth in [11, 15, 20]:
		_check(D.elite_packs(depth) and D.curse_count(depth) == (2 if depth >= D.second_curse_from_depth else 1), "Depth %d keeps the Elite packs and stacks its curses" % depth)
		_check(D.curses(depth, 9).size() == D.curse_count(depth), "Depth %d draws its curses" % depth)
	_check(D.fighter_depth(15) and D.fighter_depth(20) and D.jewel_rolls(15) == D.extra_jewel_rolls and D.unique_percent(20) == D.unique_chance_percent, "Depths 15 and 20 pay as Depths 5 and 10 do")
	_check(D.clock_ticks == 43200 and D.clock_for(11, 1) >= D.clock_ticks * 100 / 150, "the clock is still 12 minutes")
	# A character opens Depths past 10 and the first clears past 10 pay no new jewel.
	var c := _sheet(30, 3)
	c.deep_open = 10
	var got := DeepRules.record(c, 10, true)
	_check(got.first and got.opened and c.deep_open == 11 and got.jewels.get(D.first_clear_jewel, 0) == D.first_clear_jewels, "Depth 10 still pays its first clear and opens Depth 11")
	got = DeepRules.record(c, 11, true)
	_check(got.first and got.opened and c.deep_open == 12 and got.jewels.is_empty(), "Depth 11 opens Depth 12 and pays no first-clear jewel")
	c.deep_open = 20
	got = DeepRules.record(c, 20, true)
	_check(c.deep_best == 20 and c.deep_open == 20 and DeepRules.open_depth(c) == 20, "the best Depth is kept, and the last Depth opens nothing more")
	var boss := &"dragonkin_wyrm"
	var first := ChestRoller.roll(CHEST, POOL, 4, 41, 0, &"barbarian", 77, 0, true, null, 0, boss, 0, [], {}, false, 11, true)
	var again := ChestRoller.roll(CHEST, POOL, 4, 41, 0, &"barbarian", 77, 0, true, null, 0, boss, 0, [], {}, false, 11, false)
	_check(_total(first) == _total(again), "the chest past Depth 10 adds no first-clear jewel")
	var tenth := ChestRoller.roll(CHEST, POOL, 4, 40, 0, &"barbarian", 77, 0, true, null, 0, boss, 0, [], {}, false, 10, true)
	var tenth_again := ChestRoller.roll(CHEST, POOL, 4, 40, 0, &"barbarian", 77, 0, true, null, 0, boss, 0, [], {}, false, 10, false)
	_check(_total(tenth) == _total(tenth_again) + D.first_clear_jewels, "...but Depth 10's still does")
	var party := [_sheet(30, 3), _sheet(30, 3)]
	party[0].deep_open = 15
	party[1].deep_open = 12
	_check(DeepRules.party_depth(party) == 12, "a party plays the lowest open Depth past 10 too")
	# Depth 20 plays: its floor builds and runs.
	for theme in DungeonRun.THEMES:
		var map := DungeonGenerator.generate(theme, theme.level_of_floor(theme.floor_count()), 31, 1, 50, 0, 20)
		_check(map != null and map.depth == 20, "%s: a Depth 20 floor builds" % theme.id)
		for sp in map.spawns:
			_check(sp.level <= D.max_enemy_level, "%s: no monster past the level cap" % theme.id)
	var runner := _runner_for(DungeonRun.THEMES[2], DungeonRun.THEMES[2].level_of_floor(3), 5, 20)
	for k in 60:
		runner.step()
		var inputs: Array[SimInput] = []
		for n in runner.sim.fighters.size():
			inputs.append(SimInput.new())
		runner.sim.step(inputs)
	_check(runner.sim.tick == 60 and runner.curses.size() == 2, "a Depth 20 floor plays with two curses")


func _test_weekly() -> void:
	_check(D.week_of(0) == 0 and D.week_of(3 * 86400 + 86399) == 0 and D.week_of(4 * 86400) == 1 and D.week_of(10 * 86400 + 86399) == 1 and D.week_of(11 * 86400) == 2,
		"weeks run Monday to Sunday (UTC): 1 Jan 1970 was a Thursday")
	_check(D.week_of(1767225600) == 2922 and D.week_of(1767225600 + 4 * 86400) == 2923 and D.week_of(1767225600 + 4 * 86400 - 1) == 2922, "a week changes at midnight UTC on a Monday")
	var seen := {}
	for week in 200:
		var sd := D.weekly_seed(week)
		_check(sd >= 1 and sd <= 999999 and sd == D.weekly_seed(week), "the weekly seed is a valid seed, the same twice")
		seen[sd] = true
	_check(seen.size() > 190, "a new seed most weeks")
	_check(D.is_weekly(D.weekly_depth, D.weekly_seed(40), 40) and not D.is_weekly(D.weekly_depth + 1, D.weekly_seed(40), 40) and not D.is_weekly(D.weekly_depth, D.weekly_seed(40), 41),
		"a run is this week's by its Depth and seed")
	var c := _sheet(30, 3)
	_check(c.record_weekly(40, 20000) and c.weekly_best(40) == 20000, "a first time is kept")
	_check(not c.record_weekly(40, 20000) and not c.record_weekly(40, 25000) and c.weekly_best(40) == 20000, "a slower or equal time is not")
	_check(c.record_weekly(40, 19000) and c.weekly_best(40) == 19000, "a faster one is")
	_check(c.weekly_best(41) == 0 and c.record_weekly(41, 30000) and c.weekly_best(41) == 30000 and c.weekly_best(40) == 0, "a new week forgets the old time")
	_check(not c.record_weekly(41, 0), "no clear, no time")
	var back := CharacterSheet.from_dict(c.to_dict())
	_check(back.weekly_best(41) == 30000, "the best time is saved with the character")
	var d := _sheet(30, 3)
	d.deep_open = D.weekly_depth
	_check(DeepRules.weekly_open(d) and not DeepRules.weekly_open(_sheet(30, 3)) and not DeepRules.weekly_open(null), "this week's Depth is open from its Depth")
	_check(DeepRules.record_weekly(d, D.weekly_depth, D.weekly_seed(7), 7, 15000) and not DeepRules.record_weekly(d, D.weekly_depth, 5, 7, 10000) and not DeepRules.record_weekly(d, D.weekly_depth - 1, D.weekly_seed(7), 7, 10000),
		"only a clear of this week's Depth on its seed counts")
	# The server writes it on the vault's character.
	var vault := _vault_with(d)
	var got := DungeonRewards.deep_clear(vault, 0, D.weekly_depth, true, D.weekly_seed(7), 7, 14000)
	_check(got.weekly == 14000 and CharacterSheet.from_dict(vault.roster.slots[0]).weekly_best(7) == 14000, "the server keeps the time on the vault's character")
	got = DungeonRewards.deep_clear(vault, 0, D.weekly_depth, true, D.weekly_seed(7), 7, 16000)
	_check(got.weekly == 14000, "...the best of them")
	got = DungeonRewards.deep_clear(vault, 0, D.weekly_depth, false, D.weekly_seed(7), 7, 9000)
	_check(got.weekly == 0 and CharacterSheet.from_dict(vault.roster.slots[0]).weekly_best(7) == 14000, "a late clear sets no time")
	# The Kingdom board: the best ten of the week, a player once.
	var book := KingdomBook.new(load("res://data/server_rules.tres"))
	var code: String = book.create(1, "Test Kingdom").code
	_check(not book.post_time("NOPE", 7, "Ana", 100, D.board_size) and book.times_of(code, 7).is_empty(), "an unknown Kingdom has no board")
	for k in 12:
		book.post_time(code, 7, "Fighter%d" % k, 30000 - k * 100, D.board_size)
	var times := book.times_of(code, 7)
	_check(times.size() == D.board_size and times[0].name == "Fighter11" and times[0].ticks == 28900,
		"the board keeps the best %d times, best first" % D.board_size)
	_check(not book.post_time(code, 7, "Slow", 99999, D.board_size) and book.times_of(code, 7).size() == D.board_size, "a time that is too slow is not on the board")
	book.post_time(code, 7, "Fighter11", 31000, D.board_size)
	_check(book.times_of(code, 7)[0].ticks == 28900, "a player's slower time does not replace their best")
	book.post_time(code, 7, "Fighter0", 20000, D.board_size)
	var names := book.times_of(code, 7).map(func(t): return t.name)
	_check(book.times_of(code, 7)[0].name == "Fighter0" and names.count("Fighter0") == 1, "a better time replaces a player's own, once")
	_check(book.times_of(code, 8).is_empty(), "another week's board is empty")
	book.post_time(code, 8, "Ana", 12345, D.board_size)
	_check(book.times_of(code, 8).size() == 1 and book.times_of(code, 7).is_empty(), "a new week starts the board again")
	var loaded := KingdomBook.new(load("res://data/server_rules.tres"))
	loaded.load_dict(book.to_dict())
	_check(loaded.times_of(code, 8) == book.times_of(code, 8), "the board is saved with the Kingdoms")
	_check(DeepRules.board_lines(book.times_of(code, 8))[0].begins_with("1. Ana"), "the card lists the board")
