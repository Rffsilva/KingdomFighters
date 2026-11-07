extends SceneTree
## Plays a god's fight headless with a sample character that walks at the god and fires its kit by itself (auto
## combat, every attack kind), and prints each phase's length and the damage it took, to check the god's Health
## against `RaceGod.target_seconds` (docs/design/open-world.md; the generators assume a damage a second):
##   godot --headless --path . --script res://tools/god_sim.gd -- arena=ulgrim archetype=barbarian level=18 seconds=900 immortal=1
## `arena` is a substring of the arena region's file in data/world/regions/ (ulgrim, hoard, hollow, ember, warcamp,
## ...), `immortal=1` refills the player every tick (the damage it could deal if it never fell), `seed=N`.

func _init() -> void:
	var arena_key := "ulgrim"
	var archetype := "barbarian"
	var level := 18
	var seconds := 900
	var seed_value := 3
	var immortal := true
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() != 2:
			continue
		match kv[0]:
			"arena": arena_key = kv[1]
			"archetype": archetype = kv[1]
			"level": level = int(kv[1])
			"seconds": seconds = int(kv[1])
			"seed": seed_value = int(kv[1])
			"immortal": immortal = kv[1] != "0"
	var region: WorldRegion = null
	for r in WorldRun.ALL:
		if r.god != null and str(r.resource_path).contains(arena_key):
			region = r
	if region == null:
		printerr("no arena like '%s'" % arena_key)
		quit(1)
		return
	var map := WorldGenerator.generate_arena(region, seed_value, 1, level)
	var config: SimConfig = (load("res://data/sim_config.tres") as SimConfig).duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_px
	config.arena_half_height = map.half_px
	config.free_attack_stamina = true
	var sim := CombatSim.new(config, seed_value)
	sim.cache_stats = true
	var sheet := SurvivorCards.sample_character(StringName(archetype), level)
	var player := sim.add_fighter(SurvivorCards.new(sheet, load("res://data/survivors/survivor_config.tres"), seed_value).stats(), map.spawn, 2)
	var runner := WorldRunner.new(map, sim, [player] as Array[int], level)
	var input := SimInput.new()
	input.auto_flags = AutoFlags.ALL
	var god_slot := -1
	var last_phase := -1
	var phase_start := 0
	var health_at_start := 0
	var falls := 0
	var won := false
	for t in seconds * 60:
		runner.step()
		var fight := runner.god_fight()
		if fight != null and god_slot < 0:
			god_slot = runner.camps[0].slots[0]
		if god_slot >= 0:
			var god := sim.fighters[god_slot]
			var me := sim.fighters[player]
			var to := god.pos - me.pos
			input.move_dir = Facing.from_offset(to.x, to.y) if sim.gap_px(me, god) > 70 else Facing.NONE
			if t % 300 == 0 and OS.get_environment("GOD_TRACE") != "":
				print("   t=%d me=%s god=%s gap=%d hp=%d state=%s" % [t, me.pos / CombatSim.UNITS_PER_PX, god.pos / CombatSim.UNITS_PER_PX, sim.gap_px(me, god), god.health(), me.status])
			if fight.phase_no != last_phase:
				if last_phase >= 0:
					print("  phase %d: %5.1f s, %d damage taken from the god (%d a second)" % [last_phase, (t - phase_start) / 60.0,
						(health_at_start - god.health()), (health_at_start - god.health()) * 60 / maxi(t - phase_start, 1)])
				last_phase = fight.phase_no
				phase_start = t
				health_at_start = god.health()
		if immortal:
			sim.fighters[player].health_milli = sim.fighters[player].max_health() * 1000
		sim.step([input] as Array[SimInput])
		if OS.get_environment("GOD_TRACE") != "" and t < 1500:
			for e in sim.events:
				if e.get("attacker", -1) == player or e.get("target", -1) == god_slot:
					print("    ", t, " ", e.type, " ", e.get("action", ""), " dmg=", e.get("damage", "?"), " hp=", sim.fighters[god_slot].health())
		for e in runner.events:
			if e.type == "god_beaten":
				won = true
			if e.type in ["god_fell", "checkpoint", "wipe"]:
				falls += 1
		if won:
			break
	var total: int = sim.fighters[god_slot].max_health() if god_slot >= 0 else 0
	print("%s, level %d %s: %s after %.0f s (target %d s solo), god Health left %d of %d, falls %d" % [
		str(region.resource_path).get_file(), level, archetype, "WON" if won else "not beaten", runner.tick / 60.0 if "tick" in runner else seconds,
		region.god.target_seconds_solo, sim.fighters[god_slot].health() if god_slot >= 0 else 0, total, falls])
	quit()
