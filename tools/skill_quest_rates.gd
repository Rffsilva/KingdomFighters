extends SceneTree
## Measures how often each Skill quest counter grows (skill rework 2 section 11:
## a quest's count is minutes of play times its counter's rate,
## tools/gen_skill_quests.gd RATES). Plays a headless Survivor run per archetype
## with the fully automatic Combat options (Combo, Unique, Specials and Super by
## themselves) and the survivor_sim walker, counts with SuperTally as a real run
## does, and writes the rates per minute to docs/content/skill-quest-rates.md
## (the console gets the table too). Survivor hordes are denser than a dungeon
## floor, so read the numbers as an upper bound for dungeon play. Run with:
##   godot --headless --path . --script res://tools/skill_quest_rates.gd -- seconds=300 level=10

const OUT := "res://docs/content/skill-quest-rates.md"
const GenQuests := preload("res://tools/gen_skill_quests.gd")


func _init() -> void:
	var seconds := 300
	var level := 10
	var only := ""
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() != 2:
			continue
		match kv[0]:
			"seconds": seconds = int(kv[1])
			"level": level = int(kv[1])
			"archetype": only = kv[1]
	var archetypes: ArchetypeList = load("res://data/archetypes/all.tres")
	var counters: Array = GenQuests.RATES.keys()
	var rows := []
	var totals := {}
	for arch in archetypes.archetypes:
		if only != "" and String(arch.id) != only:
			continue
		var r := _run(arch.id, seconds, level)
		rows.append(r)
		for c in counters:
			totals[c] = int(totals.get(c, 0)) + int(r.per_min.get(c, 0))
	var lines := PackedStringArray()
	lines.append("# Skill quest rates (measured)")
	lines.append("")
	lines.append("Written by `tools/skill_quest_rates.gd` (%d s Survivor runs at level %d, fully automatic Combat options; a Survivor horde is denser than a dungeon floor, so these are upper bounds). Per minute of play, per counter; **guess** is `tools/gen_skill_quests.gd` RATES." % [seconds, level])
	lines.append("")
	var head := "| Archetype | Played (s) |"
	var rule := "|---|---|"
	for c in counters:
		head += " %s |" % c
		rule += "---|"
	lines.append(head)
	lines.append(rule)
	for r in rows:
		var line := "| %s | %d |" % [r.name, r.played]
		for c in counters:
			line += " %d |" % int(r.per_min.get(c, 0))
		lines.append(line)
	var guess := "| **guess** | |"
	for c in counters:
		guess += " %d |" % int(GenQuests.RATES[c])
	lines.append(guess)
	lines.append("")
	lines.append("A counter reads 0 for an archetype that never does that thing (a Barbarian lands no Magic hits). Supers used is per minute times 10 (so 5 is 0.5 a minute).")
	var text := "\n".join(lines) + "\n"
	print(text)
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	quit()


## One run: {name, played, per_min: counter -> per minute (Supers x10)}.
func _run(archetype: StringName, seconds: int, level: int) -> Dictionary:
	var run_config: SurvivorConfig = load("res://data/survivors/survivor_config.tres")
	var config: SimConfig = (load("res://data/sim_config.tres") as SimConfig).duplicate()
	config.free_attack_stamina = true
	config.arena_half_width = run_config.field_half_px
	config.arena_half_height = run_config.field_half_px
	var seed_value := 11
	var sim := CombatSim.new(config, seed_value)
	sim.cache_stats = true
	var sheet := SurvivorCards.sample_character(archetype, level)
	var cards := SurvivorCards.new(sheet, run_config, seed_value)
	sim.add_fighter(cards.stats(), Vector2i.ZERO, 2)
	var run := SurvivorRun.new(run_config, sim, seed_value)
	var tally := SuperTally.new()
	tally.enabled = true
	var input := SimInput.new()
	input.auto_flags = AutoFlags.FULLY
	var ticks := 0
	for t in seconds * 60:
		input.move_dir = _kite(sim)
		run.step()
		sim.step([input] as Array[SimInput])
		tally.observe(sim, 0, sim.events)
		while run.levels_waiting > 0:
			var f := sim.fighters[0]
			var hand := cards.draw(run.pull_bonus_px, f.health_milli * 100 / maxi(f.max_health() * 1000, 1))
			if not hand.is_empty() and hand[0].kind not in ["magnet", "heal"] and cards.apply(hand[0]):
				run.set_player_stats(cards.stats())
			run.card_picked()
		ticks = t + 1
		if run.fell or run.won:
			break
	var per_min := {}
	for c in tally.quest_counts:
		var n := int(tally.quest_counts[c]) * 3600 / maxi(ticks, 1)
		if c == "supers_used":
			n = int(tally.quest_counts[c]) * 36000 / maxi(ticks, 1)
		per_min[c] = n
	return {"name": String(archetype), "played": ticks / 60, "per_min": per_min}


## survivor_sim.gd's walker: goes at a living Fighter or Boss, steps away from a
## monster that is very close, else stands and lets the kit fight.
func _kite(sim: CombatSim) -> int:
	var me := sim.fighters[0]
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
