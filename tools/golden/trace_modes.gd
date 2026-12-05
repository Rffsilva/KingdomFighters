extends SceneTree
## Golden trace of the Survivor run and the Battles runner for the TypeScript port (migration, runners slice).
##   godot --headless --path . --script res://tools/golden/trace_modes.gd -- <out.json>
## Each scenario builds the sim and the runner, then plays `ticks` ticks: the player stands still (healed every tick, so the
## run goes on), the Survivors cards are picked by the script, and every `EVERY` ticks the runner's save() and a summary of
## every fighter are written. `steps` has the picks and orders the TypeScript side repeats at the same tick.

const SIM: SimConfig = preload("res://data/sim_config.tres")
const SURVIVOR: SurvivorConfig = preload("res://data/survivors/survivor_config.tres")
const BATTLE: BattleConfig = preload("res://data/battles/battle_config.tres")
const EVERY := 120


func _init() -> void:
	var out_path: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp/golden_modes.json"
	var survivors: Array = []
	for c in [["barbarian_war_hammer", 12, 21, 1], ["wizard_wand", 25, 8, 2], ["cleric_penitent_lash", 5, 3, 1]]:
		survivors.append(_survivor(c))
	var battles: Array = []
	for c in [
		["defend", 1, 7, {"grunt": 6, "archer": 2}, &"goblin", {}],
		["defend", 3, 11, {"grunt": 10, "champion": 3, "elite": 1, "archer": 3}, &"troll", {}],
		["attack", 2, 5, {"grunt": 8, "archer": 2}, &"", {"race": "orc", "threat": 2}],
	]:
		battles.append(_battle(c))
	GoldenCodec.write(out_path, {"survivors": survivors, "battles": battles})
	quit(0)


func _summary(sim: CombatSim) -> Array:
	var out: Array = []
	for f in sim.fighters:
		out.append([f.stats.team, f.health_milli, f.pos.x, f.pos.y, f.dormant, int(f.status)])
	return out


func _survivor(c: Array) -> Dictionary:
	# The fighter is a preset (the game's SurvivorCards builds the player's stats and lives outside the sim).
	var hero: FighterStats = load("res://data/presets/%s.tres" % c[0]).duplicate()
	hero.level = c[1]
	var config: SimConfig = SIM.duplicate()
	config.arena_half_width = SURVIVOR.field_half_px
	config.arena_half_height = SURVIVOR.field_half_px
	var sim := CombatSim.new(config, c[2])
	sim.cache_stats = true
	var seats: Array[int] = []
	for i in c[3]:
		seats.append(sim.add_fighter(hero.duplicate(), Vector2i(i * 40, 0), 2))
	var run := SurvivorRun.new(SURVIVOR, sim, c[2], seats)
	var ticks := 3600
	var samples: Array = []
	var picks: Array = []
	for t in ticks:
		for s in seats:
			sim.fighters[s].health_milli = sim.fighters[s].max_health() * 1000
		var inputs: Array[SimInput] = []
		for i in sim.fighters.size():
			inputs.append(SimInput.new())
		# A waiting run level: the card is taken (the game does this when the player picks; recorded by tick so the
		# other side calls card_picked at the same tick).
		for s in seats:
			inputs[s].auto_flags = AutoFlags.SURVIVOR
		if run.waiting[0] > 0:
			run.card_picked(0)
			picks.append(t)
		run.step()
		sim.step(inputs)
		if (t + 1) % EVERY == 0:
			samples.append({"tick": t + 1, "run": run.save(), "fighters": _summary(sim)})
	return {"in": {"preset": c[0], "level": c[1], "seed": c[2], "seats": c[3]}, "ticks": ticks, "picks": picks, "samples": samples}


func _battle(c: Array) -> Dictionary:
	var hero: FighterStats = load("res://data/presets/barbarian_war_hammer.tres").duplicate()
	hero.level = 15
	var sc := BattleRunner.sim_config(SIM, BATTLE)
	var sim := CombatSim.new(sc, c[2])
	sim.cache_stats = true
	var slot := sim.add_fighter(hero, Vector2i.ZERO, 0)
	var run: BattleRunner
	if c[0] == "attack":
		run = BattleRunner.new(BATTLE, sim, c[2], c[1], c[3], [slot] as Array[int], &"", {}, BattleRunner.MODE_ATTACK, c[5])
	else:
		run = BattleRunner.new(BATTLE, sim, c[2], c[1], c[3], [slot] as Array[int], c[4])
	var ticks := 3000
	var samples: Array = []
	var orders: Array = []
	for t in ticks:
		sim.fighters[slot].health_milli = sim.fighters[slot].max_health() * 1000
		var input := SimInput.new()
		input.auto_flags = AutoFlags.SURVIVOR
		# Orders: Push at the start, Hold at 900, Fall back at 1500, Push again at 2100.
		var order := 0
		for o in [[0, 1], [900, 2], [1500, 3], [2100, 1]]:
			if o[0] == t:
				order = o[1]
		input.order = order
		if order != 0:
			orders.append([t, order])
		var inputs: Array[SimInput] = [input]
		for i in range(1, sim.fighters.size()):
			inputs.append(SimInput.new())
		run.step()
		sim.step(inputs)
		if (t + 1) % EVERY == 0:
			samples.append({"tick": t + 1, "run": run.save(), "fighters": _summary(sim)})
	return {"in": {"mode": c[0], "threat": c[1], "seed": c[2], "army": c[3], "race": c[4], "kit": c[5]}, "ticks": ticks, "orders": orders, "samples": samples}
