extends SceneTree
## Headless tests for the bosses and dungeons of levels 11 to 30 (docs/design/bosses.md, docs/design/dungeons.md): Throk
## Bloodaxe (Warcamp), Mogrash (Troll Caverns), Azrakul (Ember Forge) and Vyrathax (Dragon's Roost): the
## design rule, the AI's use of every move and phase, the race passives on a boss, rollback, the boss room, and
## the six dungeons covering levels 1 to 30 in steps of 5. Run with:
##   godot --headless --path . --script res://tests/test_late_bosses.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
## boss id -> [theme path, race path]
const BOSSES := {
	&"orc_warchief": ["res://data/dungeons/themes/warcamp.tres", "res://data/races/orc.tres"],
	&"troll_mountain": ["res://data/dungeons/themes/troll_caverns.tres", "res://data/races/troll.tres"],
	&"demon_forgelord": ["res://data/dungeons/themes/ember_forge.tres", "res://data/races/demon.tres"],
	&"dragonkin_wyrm": ["res://data/dungeons/themes/dragons_roost.tres", "res://data/races/dragonkin.tres"],
	&"orc_bonecaller": ["res://data/dungeons/themes/warcamp.tres", "res://data/races/orc.tres"],
	&"orc_siegebreaker": ["res://data/dungeons/themes/warcamp.tres", "res://data/races/orc.tres"],
	&"troll_bog": ["res://data/dungeons/themes/troll_caverns.tres", "res://data/races/troll.tres"],
	&"troll_frost": ["res://data/dungeons/themes/troll_caverns.tres", "res://data/races/troll.tres"],
	&"demon_ashwitch": ["res://data/dungeons/themes/ember_forge.tres", "res://data/races/demon.tres"],
	&"demon_pitwarden": ["res://data/dungeons/themes/ember_forge.tres", "res://data/races/demon.tres"],
	&"dragonkin_ember": ["res://data/dungeons/themes/dragons_roost.tres", "res://data/races/dragonkin.tres"],
	&"dragonkin_frost": ["res://data/dungeons/themes/dragons_roost.tres", "res://data/races/dragonkin.tres"],
}

var _failures: Array[String] = []


func _init() -> void:
	_test_bosses_are_built()
	_test_slow_telegraphed_and_heavy()
	_test_the_ai_uses_every_move()
	_test_determinism_and_rollback()
	_test_the_boss_rooms()
	_test_the_dungeons_cover_level_1_to_30()
	_test_every_race_has_three_bosses()
	_test_dukar_crashes_into_a_wall()
	_test_blood_moon_and_totems()
	_test_the_trolls_rain()
	_test_doubles_chill_and_the_rest()
	if _failures.is_empty():
		print("test_late_bosses: all passed")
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


func _theme(id: StringName) -> DungeonTheme:
	return load(BOSSES[id][0])


func _race(id: StringName) -> RaceData:
	return load(BOSSES[id][1])


func _stats(id: StringName, level := 20) -> FighterStats:
	return DungeonRunner.soldier_stats(_race(id), id, level)


func _sim_with(id: StringName, level := 20) -> CombatSim:
	var config: SimConfig = CONFIG.duplicate()
	config.arena_half_width = 2000
	config.arena_half_height = 2000
	config.loot = null
	var sim := CombatSim.new(config, 5)
	var player: FighterStats = PLAYER.duplicate()
	player.team = 1
	player.max_health = 100000
	sim.add_fighter(player, Vector2i(-300, 0), 0)
	sim.add_fighter(_stats(id, level), Vector2i(300, 0), 4)
	return sim


func _step(sim: CombatSim, ticks: int) -> void:
	for k in ticks:
		var inputs: Array[SimInput] = []
		for i in sim.fighters.size():
			inputs.append(SimInput.new())
		sim.step(inputs)


func _test_bosses_are_built() -> void:
	for id in BOSSES:
		var unit := _unit(id)
		_check(unit != null and unit.category == UnitData.Category.BOSS, "%s is a Boss unit" % id)
		_check(unit.rank == FighterStats.Rank.BOSS, "%s only flinches from Ultimates" % id)
		_check(unit.weapon != null and unit.ai != null and unit.specials.size() >= 3 and unit.phases.size() >= 2,
			"%s has a weapon, an AI, moves and phases" % id)
		_check(unit.helm and unit.gloves and unit.chest and unit.pants, "%s wears a full set" % id)
		_check(_theme(id).bosses.has(id), "%s's dungeon draws it" % id)
		for piece in [unit.helm, unit.gloves, unit.chest, unit.pants]:
			var file: String = ["head_S.png", "arm.png", "body_S.png", "legs_S_0.png"][piece.slot]
			_check(ResourceLoader.exists("res://art/armor/%s/%s" % [piece.art_folder(), file]), "%s has art" % piece.id)
		_check(ResourceLoader.exists("res://art/weapons/%s/weapon.png" % unit.weapon.id), "%s has art" % unit.weapon.id)
		var stats := _stats(id)
		_check(stats.title() == unit.display_name and stats.race == _race(id) and stats.supers.is_empty(),
			"%s is a boss of its race" % id)


func _test_slow_telegraphed_and_heavy() -> void:
	for id in BOSSES:
		var unit := _unit(id)
		var moves: Array[ActionData] = [unit.weapon.light_attack, unit.weapon.medium_attack, unit.weapon.heavy_attack]
		moves.append_array(unit.specials)
		for phase in unit.phases:
			moves.append(phase.action)
		for a in moves:
			_check(a.telegraphed, "%s: %s is telegraphed" % [id, a.id])
			_check(a.startup >= (20 if a.damage_percent > 0 and a.damage == 0 else 40),
				"%s: %s winds up slowly (%d)" % [id, a.id, a.startup])
			_check(a.recovery >= 26, "%s: %s leaves it open when it misses (%d)" % [id, a.id, a.recovery])
		_check(unit.weapon.heavy_attack.damage_percent >= 150 and unit.weapon.heavy_attack.poise >= ActionData.Poise.HEAVY,
			"%s's heavy is heavy and staggers" % id)
		_check(unit.ai.attack_cooldown_min >= 60 and unit.ai.special_weight > 0, "%s takes its time and uses its moves" % id)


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
						sim.add_fighter(DungeonRunner.soldier_stats(boss.stats.race, e.unit, 5), Vector2i(500, -200 + 200 * k), 4)
			# The first phase's own moves get their time before the Health starts to fall.
			if t % 8 == 0 and t >= 2400 and boss.status != FighterState.Status.KO:
				boss.health_milli = maxi(1000, boss.health_milli - boss.max_health() * 3)
		for a in unit.specials:
			_check(used.has(a.id), "%s uses %s" % [id, a.id])
		for a in [unit.weapon.light_attack, unit.weapon.medium_attack, unit.weapon.heavy_attack]:
			_check(used.has(a.id), "%s uses %s" % [id, a.id])
		_check(boss.boss_phase == unit.phases.size(), "%s went through every phase (%d)" % [id, boss.boss_phase])
		for phase in unit.phases:
			_check(used.has(phase.action.id), "%s did %s" % [id, phase.action.id])


func _test_determinism_and_rollback() -> void:
	for id in BOSSES:
		var a := _sim_with(id)
		var b := _sim_with(id)
		_step(a, 300)
		_step(b, 300)
		_check(a.snapshot() == b.snapshot(), "%s: the same fight twice is the same" % id)
		var saved := a.save_state()
		_step(a, 400)
		var after := a.snapshot()
		a.load_state(saved)
		_step(a, 400)
		_check(a.snapshot() == after, "%s: a saved state plays on the same" % id)


## Each dungeon's level 4 has a boss room with its boss and summons from its race.
func _test_the_boss_rooms() -> void:
	for id in BOSSES:
		var theme := _theme(id)
		# The dungeon picks one of the theme's bosses from its seed: find a seed that picks this one.
		var map: DungeonMap = null
		var spawn: Dictionary = {}
		for seed_value in range(1, 200):
			map = DungeonGenerator.generate(theme, 4, seed_value, 1, 20)
			spawn = {}
			for s in map.spawns:
				if s.rank == &"boss":
					spawn = s
			if not spawn.is_empty() and spawn.unit == id:
				break
		_check(not spawn.is_empty() and spawn.unit == id, "%s's boss room holds %s" % [theme.id, id])
		var config: SimConfig = CONFIG.duplicate()
		config.walls = map.wall_rects()
		config.arena_half_width = map.half_size_px().x
		config.arena_half_height = map.half_size_px().y
		config.loot = null
		var sim := CombatSim.new(config, 3)
		var p := sim.add_fighter(PLAYER.duplicate(), map.tile_to_px(map.start_tiles[0]), 2)
		var players: Array[int] = [p]
		var runner := DungeonRunner.new(map, theme, sim, players)
		sim.fighters[p].pos = map.tile_to_px(map.rooms[map.boss_room].rect.get_center()) * CombatSim.UNITS_PER_PX
		sim.fighters[p].pos += Vector2i(-300, 0) * CombatSim.UNITS_PER_PX
		runner.step()
		var boss: FighterState = null
		for f in sim.fighters:
			if f.stats.unit and f.stats.unit.category == UnitData.Category.BOSS:
				boss = f
		_check(boss != null and boss.stats.race == _race(id) and boss.stats.unit.id == id, "%s arrives with its room" % id)


## Six dungeons of 3 floors and 5 levels each: Crypt 1 to 5, Graveyard 6 to 10, then four more up to 30,
## each unlocked by the one before; each with a race, a look, an emblem and a boss that is built.
func _test_the_dungeons_cover_level_1_to_30() -> void:
	var themes := DungeonRun.THEMES
	_check(themes.size() == 6, "six dungeons")
	var next := 1
	for theme in themes:
		_check(theme.recommended_levels.x == next and theme.recommended_levels.y == next + 4,
			"%s is for levels %d to %d (got %s)" % [theme.id, next, next + 4, theme.recommended_levels])
		next += 5
		_check(theme.floor_count() == 3 and theme.levels.size() == 4, "%s has 3 floors" % theme.id)
		_check(ResourceLoader.exists("res://data/races/%s.tres" % theme.race), "%s's race is built" % theme.id)
		_check(ResourceLoader.exists("res://art/icons/menu/dungeon_%s.png" % theme.id), "%s has an emblem" % theme.id)
		var look: DungeonLook = (load("res://art/style/dungeon_looks.tres") as DungeonLooks).look_of(theme.id)
		_check(look != null and not look.props.is_empty(), "%s has a look with dressing" % theme.id)
		for b in theme.bosses:
			_check(ResourceLoader.exists("res://data/units/%s.tres" % b), "%s's boss %s is built" % [theme.id, b])
		_check(theme.gatekeeper_lines.size() == 4, "%s: the Gatekeeper has a line for each level" % theme.id)
	_check(next == 31, "the dungeons reach level 30")
	var races := {}
	for theme in themes:
		races[theme.race] = true
	_check(races.size() == 6, "every dungeon has a race of its own")


func _test_every_race_has_three_bosses() -> void:
	var by_theme := {}
	for id in BOSSES:
		var path: String = BOSSES[id][0]
		by_theme[path] = by_theme.get(path, 0) + 1
	for path in by_theme:
		_check(by_theme[path] >= 3, "%s has at least 3 boss units" % path)
		var theme: DungeonTheme = load(path)
		_check(theme.bosses.size() >= 3, "%s lists at least 3 bosses" % theme.id)
		for boss_id in theme.bosses:
			_check(BOSSES.has(boss_id), "%s: boss %s is tested" % [theme.id, boss_id])


func _test_dukar_crashes_into_a_wall() -> void:
	var sim := _sim_with(&"orc_siegebreaker")
	var boss := sim.fighters[1]
	boss.pos = Vector2i(1650, 0) * CombatSim.UNITS_PER_PX
	boss.facing = 0
	sim.fighters[0].pos = Vector2i(-1900, 1900) * CombatSim.UNITS_PER_PX
	boss.buffered = load("res://data/bosses/siegebreaker/ram_charge.tres")
	boss.buffer_ticks = 10
	var crashed := false
	for k in 200:
		var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
		sim.step(inputs)
		for e in sim.events:
			if e.type == "wall_crash":
				crashed = true
		if crashed:
			break
	_check(crashed, "Dukar's Ram Charge into a wall crashes")
	_check(boss.status == FighterState.Status.HITSTUN and boss.stun_ticks > 100, "and leaves him stunned for his own mistake")


func _test_blood_moon_and_totems() -> void:
	var moon: ActionData = load("res://data/bosses/warchief/blood_moon.tres")
	_check(moon.next_action != null and moon.next_action.next_action != null, "Throk's Blood Moon is three swings in a row")
	_check(moon.next_action.next_action.recovery >= 150, "and ends with him exhausted for seconds")
	var throk := _unit(&"orc_warchief")
	_check(throk.phases.size() == 3, "Throk has the Blood Moon phase besides the call and the roar")
	var grasha := _unit(&"orc_bonecaller")
	_check(grasha.ward_unit == &"spirit_totem" and _unit(&"spirit_totem") != null, "Grasha's Ward is fed by Spirit Totems")
	_check(grasha.phases[0].action.summon_unit == &"spirit_totem", "and he raises them at the start of the fight")


func _test_the_trolls_rain() -> void:
	for id in [&"troll_mountain", &"troll_bog", &"troll_frost", &"demon_forgelord", &"demon_ashwitch", &"demon_pitwarden", &"dragonkin_wyrm", &"dragonkin_ember", &"dragonkin_frost"]:
		var found := false
		for a in _unit(id).specials:
			if a.projectile != null and a.projectile.rain_count > 0:
				found = true
		_check(found, "%s has a rain move" % id)
	# A rain falls once on each fighter and the rest at random.
	var sim := _sim_with(&"troll_mountain")
	var boss := sim.fighters[1]
	var rockfall: ActionData = load("res://data/bosses/mogrash/rockfall.tres")
	boss.boss_queue.append(rockfall)
	var bombs := 0
	for k in 260:
		var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
		sim.step(inputs)
		bombs = maxi(bombs, sim.projectiles.size())
	_check(bombs >= 6, "Rockfall drops six boulders (saw %d)" % bombs)


func _test_doubles_chill_and_the_rest() -> void:
	var dbl := _unit(&"ash_double")
	_check(dbl.death_burst_radius > 0, "Vexara's ash doubles burst when they fall")
	var sim := _sim_with(&"demon_ashwitch")
	var d := sim.add_fighter(_stats(&"demon_ashwitch"), Vector2i(-250, 0), 0)
	sim.fighters[d].stats.unit = dbl
	sim.fighters[d].stats.team = 2
	var hp := sim.fighters[0].health_milli
	sim.fighters[d].health_milli = 0
	sim._check_ko(sim.fighters[d], d)
	_check(sim.fighters[0].health_milli < hp, "and hurt whoever stands next to them")
	var fg := _unit(&"troll_frost")
	_check(fg.chill_freezes, "Frostgrim's third chill freezes")
	var s2 := _sim_with(&"troll_frost")
	var me := s2.fighters[0]
	var slowed: BuffData = load("res://data/statuses/slowed.tres")
	for k in 3:
		var before := me.status_effect
		s2.apply_status(me, slowed)
		s2._chill_stack(me, null, 0)
	_check(me.frozen_ticks > 0, "the third chill freezes a player")
	_check(_unit(&"dragonkin_wyrm").specials.back().invulnerable_frames > 0, "the Elder Wyrm is untargetable while he flies")
	var lash: ActionData = load("res://data/bosses/malphas/chain_lash.tres")
	_check(lash.push_distance < 0, "Malphas's Chain Lash drags you to him")
