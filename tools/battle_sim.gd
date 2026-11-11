extends SceneTree
## Plays sieges headless (Battles, docs/design/battles.md) with a sample leader and a bot, and prints each siege's
## length, the soldiers lost, the gate left, what the army cost against the spoils, and how long a tick takes:
##   godot --headless --path . --script res://tools/battle_sim.gd -- threat=1,3,5 level=10 archetype=barbarian army=36 policy=hold
## `army` is a number of soldiers dealt like a full army (or `full`), `policy` the bot's orders (hold, push or mix),
## `race` fixes the attackers' race, `seed` the draw, `seeds` how many seeds to run each threat for.

const CONFIG: BattleConfig = preload("res://data/battles/battle_config.tres")


func _init() -> void:
	var threats: Array[int] = [1]
	var level := 10
	var archetype := "barbarian"
	var army_size := CONFIG.army_cap()
	var policy := "hold"
	var race := ""
	var seed_value := 7
	var seeds := 1
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() != 2:
			continue
		match kv[0]:
			"threat":
				threats.clear()
				for t in kv[1].split(","):
					threats.append(int(t))
			"level": level = int(kv[1])
			"archetype": archetype = kv[1]
			"army": army_size = CONFIG.army_cap() if kv[1] == "full" else int(kv[1])
			"policy": policy = kv[1]
			"race": race = kv[1]
			"seed": seed_value = int(kv[1])
			"seeds": seeds = int(kv[1])
	for threat in threats:
		for s in seeds:
			_siege(threat, level, archetype, army_size, policy, race, seed_value + s)
	quit()


## An army of `size` soldiers in the full army's proportions.
static func army_of(size: int) -> Dictionary:
	var army := {}
	var mix := CONFIG.full_army_mix
	var total := 0
	for m in mix:
		total += m
	var given := 0
	for k in BattleConfig.KINDS.size():
		var n := size * mix[k] / maxi(total, 1)
		army[str(BattleConfig.KINDS[k])] = n
		given += n
	army["grunt"] = int(army["grunt"]) + size - given
	return army


func _siege(threat: int, level: int, archetype: String, army_size: int, policy: String, race: String, seed_value: int) -> void:
	var run_config: SurvivorConfig = load("res://data/survivors/survivor_config.tres")
	var cards := SurvivorCards.new(SurvivorCards.sample_character(StringName(archetype), level), run_config, seed_value)
	var config := BattleRunner.sim_config(load("res://data/sim_config.tres"), CONFIG)
	config.free_attack_stamina = true
	var sim := CombatSim.new(config, seed_value)
	sim.cache_stats = true
	var slot := sim.add_fighter(cards.stats(), Vector2i.ZERO, 0)
	var army := army_of(army_size)
	var run := BattleRunner.new(CONFIG, sim, seed_value, threat, army, [slot] as Array[int], StringName(race))
	var input := SimInput.new()
	input.auto_flags = AutoFlags.SURVIVOR
	var inputs: Array[SimInput] = [input]
	var worst := 0
	var total_us := 0
	var peak := 0
	var started := Time.get_ticks_usec()
	while not run.is_over() and run.tick < CONFIG.clock_ticks * 2:
		input.order = _order(run, policy)
		input.move_dir = _walk(run, sim, slot)
		var t0 := Time.get_ticks_usec()
		run.step(inputs)
		sim.step(inputs)
		var us := Time.get_ticks_usec() - t0
		total_us += us
		worst = maxi(worst, us)
		if run.tick % 60 == 0:
			var alive := 0
			for f in sim.fighters:
				if f.status != FighterState.Status.KO:
					alive += 1
			peak = maxi(peak, alive)
		for e in run.events:
			if e.type in ["wave", "warlord", "final_push", "won", "lost"]:
				print("  %5.1f s  %s %s" % [run.tick / 60.0, e.type, e.get("name", e.get("reason", e.get("wave", "")))])
	var r := run.result()
	var lost_cost := 0
	var lost_text: Array[String] = []
	for kind in r.lost:
		lost_cost += CONFIG.price_of(StringName(kind)) * int(r.lost[kind])
		lost_text.append("%d %s" % [r.lost[kind], kind])
	var army_cost := 0
	for kind in army:
		army_cost += CONFIG.price_of(StringName(kind)) * int(army[kind])
	print("threat %d  %s lv%d vs %s  %s  %.1f min  lost [%s] (%d gold)  gate %d/%d  army %d gold, spoils %d  tick avg %.2f ms worst %.2f ms  peak %d fighters  (%.1f s wall)" % [
		threat, archetype, level, r.race, "WON" if r.won else "LOST (%s)" % r.reason, r.ticks / 3600.0, ", ".join(lost_text),
		lost_cost, r.gate_left, r.gate_max, army_cost, CONFIG.spoils_of(threat), total_us / 1000.0 / maxi(run.tick, 1),
		worst / 1000.0, peak, (Time.get_ticks_usec() - started) / 1000000.0])


## The bot's order: hold; push while nothing is left to meet; mix holds until a wave is beaten.
func _order(run: BattleRunner, policy: String) -> int:
	match policy:
		"push": return BattleConfig.ORDER_PUSH
		"mix": return BattleConfig.ORDER_PUSH if run.enemies_alive() < 3 else BattleConfig.ORDER_HOLD
	return BattleConfig.ORDER_HOLD


## The leader walks at the nearest living attacker within sight of the gate's field, else back to its lane.
func _walk(run: BattleRunner, sim: CombatSim, slot: int) -> int:
	var me := sim.fighters[slot]
	var prey := -1
	for i in run.recipes:
		var f := sim.fighters[i]
		if f.status == FighterState.Status.KO:
			continue
		if prey < 0 or sim.gap_px(me, f) < sim.gap_px(me, sim.fighters[prey]):
			prey = i
	if prey >= 0 and sim.gap_px(me, sim.fighters[prey]) < 900:
		if sim.gap_px(me, sim.fighters[prey]) > 60:
			var d := sim.fighters[prey].pos - me.pos
			return Facing.from_offset(d.x, d.y)
		return Facing.NONE
	var home := run.hold_spot_px(run.player_lane[0], 0) * CombatSim.UNITS_PER_PX
	var d := home - me.pos
	if absi(d.x) + absi(d.y) > 80 * CombatSim.UNITS_PER_PX:
		return Facing.from_offset(d.x, d.y)
	return Facing.NONE
