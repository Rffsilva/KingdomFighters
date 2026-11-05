extends SceneTree
## Measures how often each Skill quest counter grows (skill rework 2 section 11:
## a quest's count is minutes of play times its counter's rate,
## tools/gen_skill_quests.gd RATES). Plays a headless Survivor run per archetype
## with the survivor_sim walker and the Player bot (Combo, Unique and Super
## automatic, Specials by hand, Defend and Dodge timed from the sim), counts with SuperTally as a real run
## does, and writes the rates per minute to docs/content/skill-quest-rates.md
## (the console gets the table too). Survivor hordes are denser than a dungeon
## floor, so read the numbers as an upper bound for dungeon play. Run with:
##   godot --headless --path . --script res://tools/skill_quest_rates.gd -- seconds=300 level=10
## Dungeon floor mode (mode=dungeon) plays solo floors instead: every archetype
## through every dungeon's floors (or `archetype=`, `theme=`, `floor=`), the
## character at the floor's level (the dungeon's recommended range, low to high
## by floor), a walker that clears the nearest room first and the chest room
## last, the same Player bot (only while an awake enemy is near: automation
## would shoot sleeping monsters through walls; a Skeleton's bones get Combo
## presses), at most `seconds` a floor (900 by default); its Health is filled
## again when low so it reaches the end (survive=0: a fall ends the floor).
## `jobs=` archetypes play at once in child processes (5 by default; with
## jobs=10 the 180 floors take about an hour on Ricardo's Mac; trace=1 prints
## where the bot is every 5 seconds).
## It rewrites the file's "Dungeon floors" section only:
##   godot --headless --path . --script res://tools/skill_quest_rates.gd -- mode=dungeon

const OUT := "res://docs/content/skill-quest-rates.md"
const GenQuests := preload("res://tools/gen_skill_quests.gd")


func _init() -> void:
	var seconds := 300
	var level := 10
	var only := ""
	var mode := "survivor"
	var only_theme := ""
	var only_floor := 0
	var given_seconds := false
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() != 2:
			continue
		match kv[0]:
			"seconds":
				seconds = int(kv[1])
				given_seconds = true
			"level": level = int(kv[1])
			"archetype": only = kv[1]
			"mode": mode = kv[1]
			"theme": only_theme = kv[1]
			"floor": only_floor = int(kv[1])
			"survive": survive = kv[1] != "0"
			"jobs": jobs = int(kv[1])
			"raw": raw_out = kv[1]
			"trace": trace = kv[1] != "0"
	if mode == "dungeon":
		_dungeons(seconds if given_seconds else 900, only, only_theme, only_floor)
		quit()
		return
	var archetypes: ArchetypeList = load("res://data/archetypes/all.tres")
	var rows := []
	for arch in archetypes.archetypes:
		if only != "" and String(arch.id) != only:
			continue
		var r := _run(arch.id, seconds, level)
		rows.append({"id": r.name, "ticks": r.played * 60, "counts": r.counts})
	var lines := PackedStringArray()
	lines.append("# Skill quest rates (measured)")
	lines.append("")
	lines.append("Written by `tools/skill_quest_rates.gd` for the Skill quests v3 ([docs/design/skill-quests.md](../design/skill-quests.md)). **Every number is per 10 minutes of play.** The quests count a Survivor run at a quarter (`SuperTally.SURVIVOR_SHARE`), so the generator's RATES (per minute, `tools/gen_skill_quests.gd`) come from the dungeon floors below.")
	lines.append("")
	lines.append("## Survivor runs")
	lines.append("")
	lines.append("%d s Survivor runs at level %d, the bot of the dungeon floors below (`Player`: Combo, Unique and Super automatic, Specials by hand, chains finished, Defend and Dodge timed; a Survivor horde is denser than a dungeon floor: read these as upper bounds)." % [seconds, level])
	lines.append("")
	lines.append_array(_table(rows, false))
	var text := "\n".join(lines) + "\n"
	print(text)
	# The dungeon floors' section (mode=dungeon) stays as it was.
	var old := FileAccess.get_file_as_string(OUT)
	var at := old.find(DUNGEON_HEAD)
	if at >= 0:
		text += "\n" + old.substr(at)
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	quit()


## One run: {name, played, counts: counter -> count, with the per Skill ones}.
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
	var player := Player.new(sim, 0, seed_value)
	var ticks := 0
	for t in seconds * 60:
		input.move_dir = _kite(sim, player.keep_px)
		player.step(input, true)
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
	var counts := _with_bot(tally.quest_counts.duplicate(), player)
	counts["max_super_cast_kills"] = tally.best_cast_kills
	_per_skill(counts, sim.fighters[0])
	return {"name": String(archetype), "played": ticks / 60, "counts": counts}


## survivor_sim.gd's walker: goes at a living Fighter or Boss, steps away from a
## monster that is very close, else stands and lets the kit fight.
func _kite(sim: CombatSim, keep_px := 70) -> int:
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
	if near == null or sim.gap_px(me, near) > keep_px:
		return Facing.NONE
	var d := me.pos - near.pos
	return Facing.from_offset(d.x, d.y)


# --- Dungeon floors (mode=dungeon) ---

const DUNGEON_HEAD := "## Dungeon floors"
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
## Dungeon mode: the bot's Health is filled again when it drops under
## SURVIVE_PERCENT (a player who drinks potions and gets through the floor), so
## every floor is played to its end; survive=0 lets it fall (the run ends).
var survive := true
const SURVIVE_PERCENT := 25
## Dungeon mode: how many archetypes play at once (child processes), and the
## file a child writes its raw counts to ("" for the table).
var jobs := 5
var raw_out := ""
## Dungeon mode: prints where the bot is every 5 seconds (trace=1).
var trace := false


## Every archetype through every floor of every dungeon (or the ones named):
## the rates per minute, per archetype and their mean, into the Dungeon floors
## section of OUT.
func _dungeons(seconds: int, only: String, only_theme: String, only_floor: int) -> void:
	var archetypes: ArchetypeList = load("res://data/archetypes/all.tres")
	var counters: Array = GenQuests.RATES.keys()
	var res := {"by_arch": {}, "order": [], "floors": 0, "cleared": 0, "fell": 0, "ticks": 0, "refills": 0}
	if jobs > 1 and only == "":
		_children(archetypes, seconds, only_theme, only_floor, res)
	else:
		for arch in archetypes.archetypes:
			if only == "" or String(arch.id) == only:
				_play_archetype(String(arch.id), seconds, only_theme, only_floor, res)
	if raw_out != "":
		var raw := FileAccess.open(raw_out, FileAccess.WRITE)
		raw.store_string(JSON.stringify(res))
		raw.close()
		return
	var by_arch: Dictionary = res.by_arch
	var order: Array = res.order
	var floors: int = res.floors
	var cleared: int = res.cleared
	var fell: int = res.fell
	var all_ticks: int = res.ticks
	var refills: int = res.refills
	var lines := PackedStringArray()
	lines.append(DUNGEON_HEAD)
	lines.append("")
	lines.append("Written by `tools/skill_quest_rates.gd -- mode=dungeon` (%d solo floors%s, at the floor's level, at most %d s a floor; %d cleared, %d fell, %d timed out; a bot that walks to the nearest room not cleared, the chest room last, and fights what wakes, the `Player` bot: Combo, Unique and Super automatic, a Special by hand every 2.5 s, a started chain finished, Defend pressed at 30%% of the melee attacks that start near it and Dodge at 15%% (the `bot_` rows), a ranged player backing off when close; %s). Per 10 minutes of dungeon play, walking included. **Mean** is over the archetypes that count it (more than 0), the line to compare with the RATES (per minute, so a tenth of these)." % [floors,
		(" (floor %d of each dungeon only, a reduced sample)" % only_floor) if only_floor > 0 else ": each archetype on every floor of every dungeon", seconds, cleared, fell, floors - cleared - fell,
		("Health filled again under %d%%, %d times in all, so every floor plays to its end; each refill reads as a comeback, as a potion would" % [SURVIVE_PERCENT, refills]) if survive else "a fall ends the floor"])
	lines.append("")
	var rows := []
	for id in order:
		rows.append({"id": id, "ticks": by_arch[id].ticks, "counts": by_arch[id].counts})
	lines.append_array(_table(rows, true))
	var section := "\n".join(lines) + "\n"
	print(section)
	if only != "" or only_theme != "":
		print("(a partial run: %s not rewritten)" % OUT)
		return
	var old := FileAccess.get_file_as_string(OUT)
	var at := old.find(DUNGEON_HEAD)
	var keep := old.substr(0, at) if at >= 0 else old
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(keep.strip_edges(false, true) + "\n\n" + section)
	f.close()


## Plays every floor (or the named ones) with archetype `id`, adding to `res`.
func _play_archetype(id: String, seconds: int, only_theme: String, only_floor: int, res: Dictionary) -> void:
	res.order.append(id)
	var mine := {"counts": {}, "ticks": 0}
	res.by_arch[id] = mine
	for theme in DungeonRun.THEMES:
		if only_theme != "" and String(theme.id) != only_theme:
			continue
		for n in range(1, theme.floor_count() + 1):
			if only_floor > 0 and n != only_floor:
				continue
			var r := _floor(StringName(id), theme, n, seconds)
			res.floors += 1
			if r.cleared:
				res.cleared += 1
			if r.fell:
				res.fell += 1
			res.refills += int(r.refills)
			print("%s %s floor %d (level %d): %d s, %s, %d kills, %d refills %s" % [id, theme.id, n, r.level, r.ticks / 60,
				"cleared" if r.cleared else ("fell" if r.fell else "time out"), r.kills, r.refills, str(r.counts)])
			mine.ticks += r.ticks
			res.ticks += r.ticks
			for c in r.counts:
				if str(c).begins_with("max_"):
					mine.counts[c] = maxi(int(mine.counts.get(c, 0)), int(r.counts[c]))
				else:
					mine.counts[c] = int(mine.counts.get(c, 0)) + int(r.counts[c])


## Plays the archetypes in `jobs` child processes at once (one archetype each,
## raw counts through a file), adding their results to `res` in archetype order.
func _children(archetypes: ArchetypeList, seconds: int, only_theme: String, only_floor: int, res: Dictionary) -> void:
	var exe := OS.get_executable_path()
	var dir := OS.get_user_data_dir()
	var waiting: Array = []
	var running := {}
	for arch in archetypes.archetypes:
		waiting.append(String(arch.id))
	var files := {}
	while not waiting.is_empty() or not running.is_empty():
		while running.size() < jobs and not waiting.is_empty():
			var id: String = waiting.pop_front()
			var file := dir.path_join("skill_quest_rates_%s.json" % id)
			DirAccess.remove_absolute(file)
			files[id] = file
			var args := PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script",
				"res://tools/skill_quest_rates.gd", "--", "mode=dungeon", "archetype=" + id, "seconds=%d" % seconds,
				"survive=%d" % (1 if survive else 0), "raw=" + file])
			if only_theme != "":
				args.append("theme=" + only_theme)
			if only_floor > 0:
				args.append("floor=%d" % only_floor)
			running[id] = OS.create_process(exe, args)
			print("started %s" % id)
		OS.delay_msec(500)
		for id in running.keys():
			if not OS.is_process_running(running[id]):
				running.erase(id)
				print("done %s" % id)
	for arch in archetypes.archetypes:
		var id := String(arch.id)
		var part = JSON.parse_string(FileAccess.get_file_as_string(files[id]))
		if not part is Dictionary:
			push_error("skill_quest_rates: no result from %s" % id)
			continue
		res.order.append(id)
		res.by_arch[id] = part.by_arch[id]
		for k in ["floors", "cleared", "fell", "ticks", "refills"]:
			res[k] += int(part[k])


## The counters the table shows: SuperTally's, `status` for every status
## inflicted, and per Skill hits and casts (the mean over the carried Specials,
## and the Super).
const COUNTERS := ["hits_melee", "hits_ranged", "hits_magic", "hits_holy", "hits_bare", "armored_hits", "mark_hits",
	"familiar_hits", "healed", "kills", "kills_elite", "hits_taken", "guards", "parries", "perfect_parries", "evades",
	"comebacks", "chains", "chain_kills", "poise_breaks", "multi_hits", "far_hits", "status", "specials_cast",
	"special_hits", "supers_used", "use_special", "cast_special", "use_super", "cast_super", "super_kills",
	"max_super_cast_kills", "bot_attacks_near", "bot_parry_presses", "bot_dodge_presses"]


static func _per_10_min(n: int, ticks: int) -> int:
	return n * 36000 / maxi(ticks, 1)


## Rows of {id, ticks, counts} as a table, a counter a line and an archetype a
## column (per 10 minutes), with the mean over the archetypes that count it and
## (`with_rates`) the generator's RATES times 10.
static func _table(rows: Array, with_rates: bool) -> PackedStringArray:
	var lines := PackedStringArray()
	var head := "| Counter |"
	var rule := "|---|"
	for r in rows:
		head += " %s |" % r.id
		rule += "---|"
	head += " **mean** |"
	rule += "---|"
	if with_rates:
		head += " **in use** |"
		rule += "---|"
	lines.append(head)
	lines.append(rule)
	var played := "| played (s) |"
	for r in rows:
		played += " %d |" % (int(r.ticks) / 60)
	lines.append(played + (" | |" if with_rates else " |"))
	for c in COUNTERS:
		var line := "| %s |" % c
		var sum := 0
		var users := 0
		for r in rows:
			# A max_ row is the best of one floor or run, not a rate.
			var n := int(r.counts.get(c, 0)) if str(c).begins_with("max_") else _per_10_min(int(r.counts.get(c, 0)), int(r.ticks))
			line += " %d |" % n
			if n > 0:
				sum += n
				users += 1
		line += " **%d** |" % (sum / maxi(users, 1))
		if with_rates:
			line += " %s |" % str(snappedf(float(GenQuests.RATES.get(c, 0.0)) * 10.0, 0.1))
		lines.append(line)
	return lines


## Adds the per Skill counters to a run's `counts`: `status` (every status
## inflicted), and the mean hits and casts of `f`'s carried Specials and Super.
static func _per_skill(counts: Dictionary, f: FighterState) -> void:
	var statuses := 0
	for k in counts:
		if str(k).begins_with("status_"):
			statuses += int(counts[k])
	counts["status"] = statuses
	for kind in [["special", f.specials()], ["super", f.supers()]]:
		var n := 0
		var hits := 0
		var casts := 0
		for a in kind[1]:
			if a == null:
				continue
			n += 1
			hits += int(counts.get("use:%s" % a.id, 0))
			casts += int(counts.get("cast:%s" % a.id, 0))
		counts["use_" + kind[0]] = hits / maxi(n, 1)
		counts["cast_" + kind[0]] = casts / maxi(n, 1)


## One solo floor: {level, ticks, cleared, fell, kills, counts}.
func _floor(archetype: StringName, theme: DungeonTheme, number: int, seconds: int) -> Dictionary:
	var lv := theme.recommended_levels
	var level := lv.x + (lv.y - lv.x) * (number - 1) / maxi(theme.floor_count() - 1, 1)
	var sheet := SurvivorCards.sample_character(archetype, level)
	var seed_value := 11 + number * 101
	var party: Array[Dictionary] = [{"name": "Bot", "level": level}]
	var run := DungeonRun.new(theme, theme.level_of_floor(number), seed_value, party)
	var map := run.make_map()
	var config: SimConfig = (load("res://data/sim_config.tres") as SimConfig).duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_size_px().x
	config.arena_half_height = map.half_size_px().y
	var sim := CombatSim.new(config, seed_value)
	sim.cache_stats = true
	var player := sheet.to_preset(CATALOG.presets, DungeonGame.BASE)
	player.refill_on_ko = false
	var me := sim.add_fighter(player, map.tile_to_px(map.start_tiles[0]), 2)
	var players: Array[int] = [me]
	var runner := DungeonRunner.new(map, theme, sim, players)
	var tally := SuperTally.new()
	tally.enabled = true
	var input := SimInput.new()
	var walker := Walker.new(map, runner, sim, me)
	var bot := Player.new(sim, me, seed_value)
	walker.keep_px = bot.keep_px
	var ticks := 0
	var fell := false
	var refills := 0
	for t in seconds * 60:
		input.move_dir = walker.step()
		# The kit fires only at what is awake and near, as a player attacks what
		# fights them: automation would shoot sleeping monsters through walls.
		bot.step(input, walker.fighting)
		input.normal = input.normal or walker.strike
		runner.step()
		sim.step([input] as Array[SimInput])
		tally.observe(sim, me, sim.events)
		ticks = t + 1
		var f := sim.fighters[me]
		if trace and t % 300 == 0:
			print("  t %d tile %s room %d goal %s dir %d status %d" % [t / 60, walker.tile_of(f.pos), map.room_at(walker.tile_of(f.pos)),
				walker._goal, input.move_dir, f.status])
		if survive and f.status != FighterState.Status.KO and f.health_milli < f.max_health() * 10 * SURVIVE_PERCENT:
			f.health_milli = f.max_health() * 1000
			refills += 1
		if runner.finished:
			break
		if sim.fighters[me].status == FighterState.Status.KO:
			fell = true
			break
	return {"level": level, "ticks": ticks, "cleared": runner.finished, "fell": fell, "kills": runner.kills,
		"refills": refills, "counts": _with_max(_with_bot(_with_skills(tally.quest_counts, sim.fighters[me]), bot), tally)}


## What the bot did, beside the counts: melee attacks that started near it,
## and the Defend and Dodge presses it made at them.
static func _with_bot(counts: Dictionary, bot: Player) -> Dictionary:
	counts["bot_attacks_near"] = bot.seen
	counts["bot_parry_presses"] = bot.parried
	counts["bot_dodge_presses"] = bot.dodged
	return counts


static func _with_max(counts: Dictionary, tally: SuperTally) -> Dictionary:
	counts["max_super_cast_kills"] = tally.best_cast_kills
	return counts


static func _with_skills(counts: Dictionary, f: FighterState) -> Dictionary:
	var out := counts.duplicate()
	_per_skill(out, f)
	return out


## Walks a solo player through a floor: at the nearest awake enemy when one is
## near, else to the nearest room not cleared yet (the chest room last), along
## a breadth-first path over the floor tiles.
class Walker:
	extends RefCounted
	const FIGHT_PX := 360
	const CLOSE_PX := 50
	const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var map: DungeonMap
	var runner: DungeonRunner
	var sim: CombatSim
	var me := 0
	var _goal := Vector2i(-1, -1)
	var _dist := PackedInt32Array()
	var _last_pos := Vector2i.ZERO
	var _still := 0
	var _jiggle := 0
	var _jiggle_dir := 0
	var _tick := 0
	## Whether an awake enemy is near (the kit may fire), and whether to press
	## Combo this tick (at a pile of bones).
	var fighting := false
	var strike := false
	## A ranged player keeps this far from what it fights (Player.keep_px).
	var keep_px := 0
	var _backoff := 0
	const BACKOFF_TICKS := 90
	const HOLD_PX := 0
	const NEAR_PX := 160

	func _init(m: DungeonMap, r: DungeonRunner, s: CombatSim, index: int) -> void:
		map = m
		runner = r
		sim = s
		me = index

	func tile_of(pos: Vector2i) -> Vector2i:
		return (pos / CombatSim.UNITS_PER_PX - map.origin_px()) / map.tile_size

	func step() -> int:
		_tick += 1
		var f := sim.fighters[me]
		var busy := f.status == FighterState.Status.ACTION
		if f.pos == _last_pos and not busy:
			_still += 1
		else:
			_still = 0
		_last_pos = f.pos
		if _jiggle > 0:
			_jiggle -= 1
			return _jiggle_dir
		var foe := _nearest_foe(f)
		strike = false
		# The kit fires at an awake enemy in this room or close; a pile of bones
		# (a Skeleton that will rise) gets Combo presses, as automation skips it.
		fighting = foe != null and not foe.is_bones() and (sim.gap_px(f, foe) <= NEAR_PX
			or map.room_at(tile_of(foe.pos)) == map.room_at(tile_of(f.pos)))
		if foe != null and keep_px > 0 and not foe.is_bones() and fighting:
			# A ranged player backs off when it is too close, holds where it can shoot.
			# It backs off for at most BACKOFF_TICKS, then stands its ground (a
			# wall behind it, a foe as fast as it) until the gap opens again.
			var gap := sim.gap_px(f, foe)
			if gap >= keep_px + HOLD_PX:
				_backoff = 0
			if gap < keep_px and _backoff < BACKOFF_TICKS:
				_backoff += 1
				var away := f.pos - foe.pos
				return Facing.from_offset(away.x, away.y)
			if gap < keep_px + HOLD_PX:
				return Facing.NONE
		if foe != null:
			if sim.gap_px(f, foe) <= CLOSE_PX:
				_still = 0
				if foe.is_bones():
					strike = _tick % 10 == 0
					var to := foe.pos - f.pos
					return Facing.from_offset(to.x, to.y) if _tick % 10 == 0 else Facing.NONE
				return Facing.NONE
			var at := _floor_near(tile_of(foe.pos))
			if _tick % 15 == 0 or _goal != at:
				_route(at)
			return _along(f, foe.pos)
		var room := _next_room(f)
		var target := _floor_near(map.rooms[room].rect.get_center())
		if _goal != target:
			_route(target)
		if tile_of(f.pos) == target:
			return Facing.NONE
		return _along(f, map.tile_to_px(target) * CombatSim.UNITS_PER_PX)

	## The nearest living, awake enemy within FIGHT_PX.
	func _nearest_foe(f: FighterState) -> FighterState:
		var best: FighterState = null
		var best_gap := FIGHT_PX + 1
		for t in sim.fighters:
			if t == f or (t.status == FighterState.Status.KO and not t.is_bones()) or t.stats.replica or t.dormant:
				continue
			if not CombatSim.hostile(f, t):
				continue
			var gap := sim.gap_px(f, t)
			if gap < best_gap:
				best = t
				best_gap = gap
		return best

	## The room to go to: the nearest by path not entered or not cleared yet,
	## the chest room once every other one is.
	func _next_room(f: FighterState) -> int:
		var field := _field(_floor_near(tile_of(f.pos)))
		var best := -1
		var best_d := 1 << 30
		for i in map.rooms.size():
			var st: Dictionary = runner.rooms[i]
			if (st.entered and st.cleared) or i == map.chest_room:
				continue
			var d := field[_index(_floor_near(map.rooms[i].rect.get_center()))]
			if d >= 0 and d < best_d:
				best = i
				best_d = d
		return best if best >= 0 else map.chest_room

	func _index(t: Vector2i) -> int:
		return clampi(t.y, 0, map.size.y - 1) * map.size.x + clampi(t.x, 0, map.size.x - 1)

	## `t`, or the nearest floor tile to it.
	func _floor_near(t: Vector2i) -> Vector2i:
		if map.is_floor(t):
			return t
		for r in range(1, 6):
			for dy in range(-r, r + 1):
				for dx in range(-r, r + 1):
					if map.is_floor(t + Vector2i(dx, dy)):
						return t + Vector2i(dx, dy)
		return t

	## Path steps from every floor tile to `goal` (-1: none).
	func _field(goal: Vector2i) -> PackedInt32Array:
		var d := PackedInt32Array()
		d.resize(map.size.x * map.size.y)
		d.fill(-1)
		if not map.is_floor(goal):
			return d
		var queue: Array[Vector2i] = [goal]
		d[_index(goal)] = 0
		var head := 0
		while head < queue.size():
			var t := queue[head]
			head += 1
			for o in SIDES:
				var n: Vector2i = t + o
				if map.is_floor(n) and d[_index(n)] < 0:
					d[_index(n)] = d[_index(t)] + 1
					queue.append(n)
		return d

	func _route(goal: Vector2i) -> void:
		_goal = goal
		_dist = _field(goal)

	## The direction toward `target_units` along the path field: two path steps
	## ahead when the corner between is floor, straight at the target in its tile.
	func _along(f: FighterState, target_units: Vector2i) -> int:
		if _still > 40:
			_still = 0
			_jiggle = 20
			_jiggle_dir = (_tick / 7) % 8
			return _jiggle_dir
		var here := tile_of(f.pos)
		var aim := target_units
		if here != _goal and map.is_floor(here) and _dist[_index(here)] > 0:
			var one := _downhill(here)
			var two := _downhill(one)
			var corner_ok := map.is_floor(Vector2i(here.x, two.y)) and map.is_floor(Vector2i(two.x, here.y))
			aim = map.tile_to_px(two if corner_ok else one) * CombatSim.UNITS_PER_PX
		var d := aim - f.pos
		return Facing.from_offset(d.x, d.y)

	## The side neighbour of `t` one step nearer the goal (`t` at the goal).
	func _downhill(t: Vector2i) -> Vector2i:
		var v := _dist[_index(t)]
		for o in SIDES:
			var n: Vector2i = t + o
			if map.is_floor(n) and _dist[_index(n)] >= 0 and _dist[_index(n)] < v:
				return n
		return t


## Plays the fight part like a person (2026-11-04): Combo, Unique and Super
## automatic while an enemy is near, a Special by hand every SPECIAL_EVERY
## frames (automation would fire one the moment it can, and the Combo would
## never come out), once a chain starts Combo alone until the chain's last
## hit, and Defend and Dodge
## timed from the sim: of the melee attacks that start close by, it parries
## PARRY_PERCENT (pressed 2 to 14 frames before the hit, so about 5 in 13 of
## its parries are Perfect) and dodges DODGE_PERCENT; the rest it takes. A
## ranged or magic player (no Melee main hand) keeps KEEP_PX away.
class Player:
	extends RefCounted
	const PARRY_PERCENT := 30
	const DODGE_PERCENT := 15
	const PARRY_EARLIEST := 14
	const PARRY_LATEST := 2
	const DODGE_AT := 2
	const THREAT_PX := 150
	const KEEP_PX := 70
	const BLOCK_HOLD := 24
	const CHAIN_HOLD := 45
	const SPECIAL_EVERY := 150
	const SPECIAL_PX := 250
	const SPECIAL_WINDOW := 30
	var _chain_ticks := 0
	var _hold := 0
	var sim: CombatSim
	var me := 0
	var keep_px := 0
	var _rng := RandomNumberGenerator.new()
	## attacker|serial -> [plan ("parry", "dodge", ""), frames before the hit]
	var _plans := {}
	var _tick := 0
	## What it did (for the doc): incoming attacks seen, parries and dodges pressed.
	var seen := 0
	var parried := 0
	var dodged := 0

	func _init(s: CombatSim, index: int, seed_value: int) -> void:
		sim = s
		me = index
		_rng.seed = seed_value * 7919 + 3
		var w := s.fighters[index].stats.weapon
		if w != null and not w.melee and (w.ranged or w.magic):
			keep_px = KEEP_PX

	func step(input: SimInput, fighting: bool) -> void:
		_tick += 1
		# Specials by hand every few seconds: automation fires one the moment it
		# can, so the Combo would never come out.
		input.auto_flags = (AutoFlags.FULLY & ~AutoFlags.SPECIALS) if fighting else 0
		input.special_1 = false
		input.special_2 = false
		input.unique = false
		input.defense = false
		input.dodge = false
		input.normal = false
		var f := sim.fighters[me]
		# A block (an off hand) is held a moment, a parry is a press.
		input.defense_held = _hold > 0
		if _hold > 0:
			_hold -= 1
		if f.status == FighterState.Status.KO:
			return
		# In the middle of a Combo chain it keeps pressing Combo, nothing else
		# fires: a player finishes the chain.
		var w := sim.weapon_of(f)
		if f.status == FighterState.Status.ACTION and w != null and f.action != null \
				and (f.action == w.light_attack or f.action == w.medium_attack):
			_chain_ticks = CHAIN_HOLD
		# The mask reaches the fighter a tick late, so it is held for the chain:
		# Combo alone is automatic, nothing cancels it.
		if _chain_ticks > 0 and fighting:
			_chain_ticks -= 1
			input.auto_flags = AutoFlags.COMBO
		var near: FighterState = null
		for i in sim.fighters.size():
			var t := sim.fighters[i]
			if i == me or t.stats.replica or t.status == FighterState.Status.KO or not CombatSim.hostile(f, t):
				continue
			var gap := sim.gap_px(f, t)
			if near == null or gap < sim.gap_px(f, near):
				near = t
			if t.status != FighterState.Status.ACTION or t.action == null or not t.action.has_melee_hitbox() \
					or t.phase() != FighterState.Phase.STARTUP or gap > THREAT_PX:
				continue
			var key := "%d|%d" % [i, t.action_serial]
			if not _plans.has(key):
				seen += 1
				var roll := _rng.randi_range(0, 99)
				if roll < PARRY_PERCENT:
					_plans[key] = ["parry", _rng.randi_range(PARRY_LATEST, PARRY_EARLIEST)]
				elif roll < PARRY_PERCENT + DODGE_PERCENT:
					_plans[key] = ["dodge", _rng.randi_range(1, DODGE_AT + 1)]
				else:
					_plans[key] = ["", 0]
				if _plans.size() > 64:
					_plans.clear()
					_plans[key] = ["", 0]
			var plan: Array = _plans[key]
			var left := t.action.startup - t.action_tick
			if plan[0] != "" and left <= int(plan[1]):
				if plan[0] == "parry":
					input.defense = true
					input.defense_held = true
					if f.stats.blocking_off_hand() != null:
						_hold = BLOCK_HOLD
					parried += 1
				else:
					input.dodge = true
					var away := f.pos - t.pos
					input.move_dir = Facing.from_offset(away.x, away.y)
					dodged += 1
				plan[0] = ""
		if input.defense or input.dodge:
			input.normal = false
		elif fighting and _chain_ticks == 0 and near != null and sim.gap_px(f, near) <= SPECIAL_PX \
				and _tick % SPECIAL_EVERY < SPECIAL_WINDOW and f.status != FighterState.Status.ACTION:
			var to := near.pos - f.pos
			input.aim_dir = Facing.from_offset(to.x, to.y)
			if (_tick / SPECIAL_EVERY) % 2 == 0:
				input.special_1 = true
			else:
				input.special_2 = true

