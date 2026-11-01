extends SceneTree
## Headless tests for the wave Arena: the rules of the waves (who comes in each
## round, the hard waves, levels, party size), clearing waves and rounds, the
## chest of a round, the XP, falling, cashing out and where leaving goes. Run with:
##   godot --headless --path . --script res://tests/test_arena.gd

const Arena := preload("res://scripts/game/arena.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const TEST_SAVE := "user://test_arena.json"
const TEST_ACCOUNT := "user://test_arena_account.json"

var _failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _counts(waves: ArenaWaves, wave: int, party: int) -> Dictionary:
	var out := {}
	for e in waves.composition(wave, party):
		out[e.unit] = int(out.get(e.unit, 0)) + e.count
	return out


func _run() -> void:
	var config: ArenaConfig = Arena.ARENA_CONFIG
	var sim := CombatSim.new(Arena.CONFIG, 5)
	sim.add_fighter(Arena.BASE.duplicate(), Vector2i.ZERO, 0)
	var party: Array[int] = [0]
	var waves := ArenaWaves.new(config, sim, party, &"goblin", 10, 99)
	# A soldier that spawns in a far corner still goes for the player (QA: a goblin stood idle
	# outside its aggro range and held the wave).
	var far_pit := CombatSim.new(Arena.CONFIG, 5)
	far_pit.add_fighter(Arena.BASE.duplicate(), Vector2i(480, 320), 0)
	var far := ArenaWaves.new(config, far_pit, party, &"goblin", 10, 99)
	far.seated = [true]
	far._spawn_wave(1)
	var start_gap := 0
	for k in range(1, far_pit.fighters.size()):
		_check(far_pit.fighters[k].provoked_by == 0, "a spawned soldier is after the player")
		start_gap = maxi(start_gap, far_pit.gap_px(far_pit.fighters[k], far_pit.fighters[0]))
	_check(far_pit.fighters.size() > 1 and start_gap > 500, "some soldier starts outside the aggro range")
	for t in 300:
		far_pit.step([SimInput.new()] as Array[SimInput])
	var near_gap := 99999
	for k in range(1, far_pit.fighters.size()):
		near_gap = mini(near_gap, far_pit.gap_px(far_pit.fighters[k], far_pit.fighters[0]))
	_check(near_gap < 200, "the far soldiers close in (gap %d)" % near_gap)
	# The rules of the waves.
	_check(waves.round_of(5) == 1 and waves.round_of(6) == 2 and waves.wave_in_round(10) == 5, "5 waves make a round")
	_check(waves.is_hard(5) and waves.is_hard(10) and not waves.is_hard(4), "the 5th wave is the hard one")
	var w1 := _counts(waves, 1, 1)
	_check(w1.keys() == [&"grunt"] and w1[&"grunt"] == config.base_count, "round 1, wave 1: grunts only")
	var seen_champion := false
	for w in [2, 3, 4]:
		var c := _counts(waves, w, 1)
		_check(not c.has(&"elite") and not c.has(&"fighter") and not c.has(&"boss"), "round 1 has grunts and champions only")
		seen_champion = seen_champion or c.has(&"champion")
	_check(seen_champion, "round 1 brings champions")
	_check(_counts(waves, 5, 1).get(&"elite", 0) == 1 and _counts(waves, 5, 3).get(&"elite", 0) == 3,
		"round 1's hard wave brings an Elite per player")
	var all := {}
	for w in [6, 7, 8, 9]:
		var c := _counts(waves, w, 1)
		_check(not c.has(&"fighter") and not c.has(&"boss"), "round 2 has soldiers only")
		for k in c:
			all[k] = true
	_check(all.has(&"grunt") and all.has(&"champion") and all.has(&"elite"), "round 2 has every soldier type")
	_check(_counts(waves, 10, 1).get(&"fighter", 0) == 1 and _counts(waves, 10, 2).get(&"fighter", 0) == 2,
		"round 2's hard wave brings a Fighter per player")
	for w in [11, 12, 13, 14]:
		_check(_counts(waves, w, 2).get(&"fighter", 0) == 2 and not _counts(waves, w, 2).has(&"boss"),
			"round 3 has a Fighter per player in every wave")
	var hard3 := _counts(waves, 15, 2)
	var boss_units := 0
	for k in hard3:
		if k in waves.boss_ids():
			boss_units += hard3[k]
	_check(boss_units == 1, "round 3's hard wave is a boss")
	_check(_counts(waves, 1, 4)[&"grunt"] > w1[&"grunt"], "bigger parties, bigger waves")
	# Endless: round 4 starts a harder cycle with round 1's rules.
	_check(waves.cycle_of(3) == 0 and waves.cycle_of(4) == 1 and waves.round_in_cycle(4) == 1, "rounds go in cycles of 3")
	var c2 := _counts(waves, 16, 1)
	_check(not c2.has(&"elite") and not c2.has(&"fighter") and c2.get(&"grunt", 0) + c2.get(&"champion", 0) > w1[&"grunt"],
		"cycle 2 starts with round 1's soldiers, more of them")
	_check(waves.level_of(&"grunt", 4) > waves.level_of(&"grunt", 3) + config.level_per_round - 1 + 0, "cycle 2 is higher level")
	var f2 := _counts(waves, 26, 1)
	_check(f2.get(&"fighter", 0) == config.fighters_per_player + config.extra_fighters_per_cycle,
		"cycle 2's round 3 brings more Fighters per wave")
	_check(waves.composition(12, 2) == waves.composition(12, 2), "a wave is the same every time (seeded)")
	_check(waves.level_of(&"grunt", 1) == 8 and waves.level_of(&"elite", 2) == 13, "levels follow rank and round")
	var skeletons := ArenaWaves.new(config, sim, party, &"skeleton", 10, 99)
	_check(skeletons.boss_ids().has(&"skeleton_lich") and not waves.boss_ids().has(&"skeleton_lich"), "each race has its bosses")

	# Every race's hard waves spawn (Elite, Fighter and boss gear exist) and clear.
	for race in config.races:
		var pit := CombatSim.new(Arena.CONFIG, 3)
		pit.add_fighter(Arena.BASE.duplicate(), Vector2i.ZERO, 0)
		var run := ArenaWaves.new(config, pit, party, race, 10, 7)
		for n in [5, 10, 15]:
			run._spawn_wave(n)
		_check(pit.fighters.size() > 1 + 3, "%s: the hard waves spawn" % race)
		for i in range(1, pit.fighters.size()):
			pit.hazard_hit(i, 10000000)
		for k in 3:
			pit.step([null] as Array[SimInput])
		run.step()
		_check(run.kills > 0 or race == &"skeleton", "%s: fallen soldiers count (skeletons rise as bones)" % race)
	# The scene.
	var roster := CharacterRoster.new(TEST_SAVE)
	var c := CharacterSheet.new()
	c.name = "Ana"
	c.start_as(Screen.ARCHETYPES.find(&"barbarian"))
	c.level = 5
	roster.slots[0] = c
	roster.save()
	Arena.roster_path = TEST_SAVE
	Arena.account_path = TEST_ACCOUNT
	Screen.courtyard_slot = 0
	var arena = load("res://scenes/arena.tscn").instantiate()
	var went := []
	arena.open_scene = func(path: String): went.append(path)
	root.add_child(arena)
	_check(arena._menu.visible and arena.monster_level == 5, "the menu opens on the character's level")
	arena.pick_level(99)
	_check(arena.monster_level == 30, "the monster level stops at the top")
	arena.pick_level(0)
	_check(arena.monster_level == 1, "...and at 1")
	arena.pick_race(-1)
	_check(arena.race_index == config.races.size() - 1, "the races wrap around")
	arena.pick_race(0)
	arena.pick_level(3)
	arena.start_run()
	_check(arena._fighting and arena.sim.fighters.size() == 1 and not arena._menu.visible, "a run starts")
	_check(arena.sim.fighters[0].stats.team == DungeonRunner.PLAYER_TEAM, "the player is on the players' team")
	var xp_before: int = arena.character.xp
	# Wave 1 comes after the start delay and fights the player.
	for k in config.start_ticks + 2:
		arena._physics_process(1.0 / 60.0)
	_check(arena.waves.wave == 1 and arena.sim.fighters.size() == 1 + config.base_count, "wave 1 comes in")
	_check(arena.sim.fighters[1].stats.team == DungeonRunner.MONSTER_TEAM, "the soldiers are the monsters")
	# Clear the first round by felling every soldier (the player is kept alive).
	var guard := 0
	while arena.waves.rounds_cleared == 0 and guard < 40000:
		guard += 1
		for i in range(1, arena.sim.fighters.size()):
			if arena.sim.fighters[i].health() > 0:
				arena.sim.hazard_hit(i, 10000000)
		arena.sim.fighters[0].stats.refill_on_ko = false
		arena._physics_process(1.0 / 60.0)
		if arena._reveal.visible:
			break
	_check(arena.waves.rounds_cleared == 1 and arena.waves.waves_cleared == 5, "clearing 5 waves clears the round")
	_check(arena.chests_opened == 0 and not arena._reveal.visible, "no chest before you walk out")
	_check(arena.waves.kills > 0 and arena.character.xp != xp_before or arena.character.level > 5, "kills give XP")
	_check(arena.waves.phase == ArenaWaves.Phase.DECISION and arena._decision.visible, "the run waits for the choice")
	# Going on starts round 2 after a pause.
	arena.go_on()
	for k in config.pause_ticks + 2:
		arena._physics_process(1.0 / 60.0)
	_check(arena.waves.wave == 6 and arena.waves.round_of(6) == 2, "going on starts round 2")
	# Falling gives no chest.
	arena.sim.hazard_hit(0, 10000000)
	for k in 5:
		arena._physics_process(1.0 / 60.0)
	_check(arena.outcome == "fell" and not arena._fighting and arena.chests_opened == 0, "falling ends the run, no chest")
	_check(RunLoot.pending.size() == 1 and RunLoot.pending[0].loot.gear.is_empty(), "a fall leaves an empty loot summary for the courtyard")
	RunLoot.pending.clear()
	arena.leave()
	_check(went == [Arena.COURTYARD], "leaving goes to the courtyard")
	# Cashing out after a round.
	arena.show_menu()
	arena.start_run()
	arena.waves.phase = ArenaWaves.Phase.DECISION
	arena.waves.wave = 5
	arena.waves.rounds_cleared = 1
	arena.cash_out()
	_check(arena.outcome == "cashed" and arena.waves.cashed_out, "cashing out ends the run")
	_check(not arena._reveal.visible and arena.chests_opened == 1, "walking out settles the loot")
	_check(RunLoot.pending.size() == 1 and not RunLoot.pending[0].loot.gear.is_empty(), "...and queues its summary for the courtyard")
	RunLoot.pending.clear()
	_check(AccountStore.load_saved(TEST_ACCOUNT).pieces.size() > 0, "the chest's loot is in the Armory")
	# Esc in a run ends it, keeping what was banked.
	arena.show_menu()
	arena.start_run()
	arena._leave_fight()
	_check(not arena._fighting and arena.outcome == "fell", "Esc in a run ends it")
	arena.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_ACCOUNT))
	Arena.roster_path = CharacterRoster.SAVE_PATH
	Arena.account_path = ""
	Screen.courtyard_slot = -1
	if _failures.is_empty():
		print("test_arena: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)
