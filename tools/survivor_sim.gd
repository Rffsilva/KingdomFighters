extends SceneTree
## Plays a Survivor mode run headless with a sample character that walks in a slow
## circle, and prints how it goes each 30 seconds (kills, run level, alive
## monsters, Health, ms a frame). For tuning docs/design/survivors.md:
##   godot --headless --path . --script res://tools/survivor_sim.gd -- archetype=barbarian seconds=180 level=10

func _init() -> void:
	var archetype := "barbarian"
	var seconds := 180
	var level := -1
	var seed_value := 11
	var walk := true
	var chase := true
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() != 2:
			continue
		match kv[0]:
			"archetype": archetype = kv[1]
			"seconds": seconds = int(kv[1])
			"level": level = int(kv[1])
			"seed": seed_value = int(kv[1])
			"walk": walk = kv[1] != "0"
			"chase": chase = kv[1] != "0"
	var run_config: SurvivorConfig = load("res://data/survivors/survivor_config.tres")
	var config: SimConfig = (load("res://data/sim_config.tres") as SimConfig).duplicate()
	config.free_attack_stamina = true
	config.arena_half_width = run_config.field_half_px
	config.arena_half_height = run_config.field_half_px
	var sim := CombatSim.new(config, seed_value)
	sim.cache_stats = true
	var cards := SurvivorCards.new(SurvivorCards.sample_character(StringName(archetype), maxi(level, 1)), run_config, seed_value)
	sim.add_fighter(cards.stats(), Vector2i.ZERO, 2)
	var run := SurvivorRun.new(run_config, sim, seed_value)
	var input := _in()
	var started := Time.get_ticks_usec()
	var window := Time.get_ticks_usec()
	for t in seconds * 60:
		input.move_dir = _kite(sim, chase) if walk else Facing.NONE
		run.step()
		sim.step([input] as Array[SimInput])
		# Each run level takes the first card drawn.
		while run.levels_waiting > 0:
			var f := sim.fighters[0]
			var hand := cards.draw(run.pull_bonus_px, f.health_milli * 100 / maxi(f.max_health() * 1000, 1))
			if not hand.is_empty():
				var card: Dictionary = hand[0]
				print("  %5.1f s  card: %s" % [t / 60.0, card.title])
				if card.kind == "magnet":
					run.pull_bonus_px += run_config.magnet_step_px
				elif card.kind == "heal":
					sim.heal(f, f.max_health() * 10 * run_config.heal_percent)
				elif cards.apply(card):
					run.set_player_stats(cards.stats())
			run.card_picked()
		if OS.get_environment("SURV_TRACE") != "":
			for e in sim.events:
				if e.get("target", -1) == 0 and e.type in ["hit", "parry_hit", "block"]:
					var a := sim.fighters[e.attacker]
					print("    %5.1f s hit by %s lv%d (%s) for %s, hp %d" % [t / 60.0, a.stats.shown_name() if a.stats.has_method("shown_name") else a.stats.display_name, a.stats.level, e.get("action", ""), e.get("damage", "?"), sim.fighters[0].health()])
		for e in run.events:
			if e.type in ["boss", "boss_down", "fighter", "won", "fell", "act"]:
				print("  %5.1f s  %s %s" % [t / 60.0, e.type, e.get("name", "")])
		if run.fell or run.won:
			break
		if t % 1800 == 1799:
			var alive := 0
			for i in run.recipes:
				if run._alive(i):
					alive += 1
			var now := Time.get_ticks_usec()
			print("%4d s  kills %d  run level %d  alive %d  slots %d  monster lv %d  hp %d/%d  %.2f ms" % [
				(t + 1) / 60, run.kills, run.run_level, alive, sim.fighters.size(), run.monster_level(&"grunt"),
				sim.fighters[0].health(), sim.fighters[0].max_health(), (now - window) / 1800000.0])
			window = now
	print("done: %s after %.0f s, kills %d, run level %d, xp %d, gold %d, %.2f ms a frame" % [
		"won" if run.won else "fell" if run.fell else "time", run.tick / 60.0, run.kills, run.run_level, run.xp, sim.gold,
		(Time.get_ticks_usec() - started) / 1000.0 / maxi(run.tick, 1)])
	quit()


## A simple player: walks at a living Fighter or Boss (what a person does, since
## auto combat takes the nearest target and a ranged Fighter would otherwise plink
## from afar; `chase=0` turns it off), steps away from the nearest monster when it is
## very close, else stands and lets the kit fight.
func _kite(sim: CombatSim, chase := true) -> int:
	var me := sim.fighters[0]
	if chase:
		var prey: FighterState = null
		for t in sim.fighters:
			if t == me or t.status == FighterState.Status.KO or t.lies_dead() or t.stats.replica or not CombatSim.hostile(me, t):
				continue
			if t.stats.unit != null and t.stats.unit.category != UnitData.Category.SOLDIER:
				if prey == null or sim.gap_px(me, t) < sim.gap_px(me, prey):
					prey = t
		if prey != null and sim.gap_px(me, prey) > 60:
			var to := prey.pos - me.pos
			return Facing.from_offset(to.x, to.y)
	var near := AutoCombat.nearest_target(sim, me)
	if near == null or sim.gap_px(me, near) > 70:
		return Facing.NONE
	var d := me.pos - near.pos
	return Facing.from_offset(d.x, d.y)


## An input that plays the Survivor preset (Combo, Unique and Specials by themselves).
func _in() -> SimInput:
	var i := SimInput.new()
	i.auto_flags = AutoFlags.SURVIVOR
	return i
