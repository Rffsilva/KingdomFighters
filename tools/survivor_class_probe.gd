extends SceneTree
## Survivor run per class with a fixed bot (walks N/E/S/W, 150 ticks each; takes card 0), same seed: how long it lives and what it kills.
## godot --headless --path . --script res://tools/survivor_class_probe.gd -- classes=ranger,crusader level=1 seed=5 ticks=20000
func _init() -> void:
	var classes := "ranger,crusader"
	var level := 1
	var seed_value := 5
	var max_ticks := 20000
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		match kv[0]:
			"classes": classes = kv[1]
			"level": level = int(kv[1])
			"seed": seed_value = int(kv[1])
			"ticks": max_ticks = int(kv[1])
	var cfg: SurvivorConfig = load("res://data/survivors/survivor_config.tres")
	var dirs := [0, 2, 4, 6]
	for cls in classes.split(","):
		var config: SimConfig = (load("res://data/sim_config.tres") as SimConfig).duplicate()
		config.arena_half_width = cfg.field_half_px
		config.arena_half_height = cfg.field_half_px
		var sim := CombatSim.new(config, seed_value)
		sim.cache_stats = true
		var cards := SurvivorCards.new(SurvivorCards.sample_character(StringName(cls), level), cfg, seed_value)
		sim.add_fighter(cards.stats(), Vector2i.ZERO, 2)
		var run := SurvivorRun.new(cfg, sim, seed_value)
		var t := 0
		while t < max_ticks and not run.won and not run.fell:
			run.step()
			var inp := SimInput.new()
			inp.auto_flags = AutoFlags.SURVIVOR
			inp.move_dir = dirs[(run.tick / 150) % 4]
			sim.step([inp])
			while run.levels_waiting > 0:
				var f := sim.fighters[0]
				var hand := cards.draw(run.pull_bonus_px, f.health_milli * 100 / maxi(f.max_health() * 1000, 1))
				if not hand.is_empty():
					var card := hand[0]
					match card.kind:
						"magnet": run.pull_bonus_px += cfg.magnet_step_px
						"heal": sim.heal(f, f.max_health() * 10 * cfg.heal_percent)
						_:
							if cards.apply(card):
								run.set_player_stats(cards.stats())
				run.card_picked()
			t += 1
		print("%s level %d: tick %d kills %d run_level %d hp %d/%d won=%s fell=%s" % [cls, level, run.tick, run.kills, run.run_level, sim.fighters[0].health_milli, sim.fighters[0].max_health() * 1000, run.won, run.fell])
	quit()
