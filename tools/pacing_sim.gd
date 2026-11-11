extends SceneTree
## How fast a character levels, read from the data with no fight played (docs/design/experience.md): what each
## dungeon floor, each land of the Open World and a Survivor run's chest pay in XP, as a share of the level the
## character is on, and the level a character reaches by clearing every floor once, in order. It only counts what a
## full clear pays, so the times are yours to add. Run with:
##   godot --headless --path . --script res://tools/pacing_sim.gd -- seeds=5
## Used by the `gameplay-review` skill. Solo, Easy.

const XP: XpConfig = preload("res://data/xp_config.tres")
const SURVIVORS: SurvivorConfig = preload("res://data/survivors/survivor_config.tres")
const THEMES: Array[String] = ["crypt", "graveyard", "warcamp", "troll_caverns", "ember_forge", "dragons_roost"]
const MAX_LEVEL := 30


func _init() -> void:
	var seeds := 5
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2 and kv[0] == "seeds":
			seeds = maxi(int(kv[1]), 1)
	_floors_once(seeds)
	_floor_table(seeds)
	_lands(seeds)
	_survivors()
	quit(0)


## The XP one clear of `theme`'s `floor_number` pays a `level` character with monsters at its level:
## [kill XP, chest XP, kills], the mean of `seeds` maps.
func _floor_xp(theme: DungeonTheme, floor_number: int, level: int, seeds: int) -> Array:
	var dungeon_level := theme.level_of_floor(floor_number)
	var kill_xp := 0
	var kills := 0
	for s in seeds:
		var map := DungeonGenerator.generate(theme, dungeon_level, 1000 + s * 77, 1, level)
		for spawn in map.spawns:
			var pool := XpRules.kill_pool(XP, spawn.rank, spawn.level, DungeonRunner.is_mini_boss(spawn), spawn.get("fighter", &"") != &"")
			kill_xp += XpRules.kill_xp(XP, pool, spawn.level, level, 1, 0)
			kills += 1
	var chest := XpRules.chest_xp(XP, level, dungeon_level, level, 0)
	return [kill_xp / seeds, chest, kills / seeds]


func _need(level: int) -> int:
	return XpRules.xp_to_next(XP, level, MAX_LEVEL) if level < MAX_LEVEL else XP.xp_to_next_per_level * level


func _theme(id: String) -> DungeonTheme:
	return load("res://data/dungeons/themes/%s.tres" % id)


## A character that clears every floor of every dungeon once, in order, monsters at its own level.
func _floors_once(seeds: int) -> void:
	print("== Every dungeon floor once, in order (solo, Easy, monsters at the character's level) ==")
	print("dungeon         floor  level in  kills  kill XP  chest XP  level out")
	var level := 1
	var xp := 0
	var runs := 0
	for id in THEMES:
		var theme := _theme(id)
		for f in range(1, theme.floor_count() + 1):
			var got := _floor_xp(theme, f, level, seeds)
			var before := level
			var after := XpRules.add_xp(XP, level, xp, int(got[0]) + int(got[1]), MAX_LEVEL)
			level = after[0]
			xp = after[1]
			runs += 1
			print("%-15s %5d  %8d  %5d  %7d  %8d  %9d" % [id, f, before, got[2], got[0], got[1], level])
	print("After %d runs: level %d. The dungeons' bands end at 5, 10, 15, 20, 25, 30." % [runs, level])
	print("")


## What one clear is worth, in levels, at the start of each dungeon's band.
func _floor_table(seeds: int) -> void:
	print("== One clear, as a share of the level the character is on (percent) ==")
	print("dungeon         level  floor 1  floor 2  floor 3")
	for i in THEMES.size():
		var theme := _theme(THEMES[i])
		var level := i * 5 + 1
		var row := "%-15s %5d" % [THEMES[i], level]
		for f in range(1, theme.floor_count() + 1):
			var got := _floor_xp(theme, f, level, seeds)
			row += "  %7d" % ((int(got[0]) + int(got[1])) * 100 / _need(level))
		print(row)
	print("")


## A whole land once: every camp, patrol and field boss, at the band's first level.
func _lands(seeds: int) -> void:
	print("== One full clear of a land (camps, patrols, 4 field bosses), at its band's first level ==")
	print("land             level  kills  XP      levels (percent)")
	for region in WorldRun.REGIONS:
		var level: int = region.levels.x
		var theme := _theme(String(region.theme))
		var total := 0
		var kills := 0
		for s in seeds:
			var map := WorldGenerator.generate(region, 500 + s * 13, 1, level)
			var groups: Array = []
			for c in map.camps:
				groups.append(c.spawns)
			for p in map.patrols:
				groups.append(p.spawns)
			for spawns in groups:
				for spawn in spawns:
					var offset := region.boss_level_offset if spawn.rank == &"boss" \
						else int(theme.rank_level_offset.get(spawn.rank, 0))
					var enemy := clampi(map.monster_level + offset, 1, MAX_LEVEL)
					var pool := XpRules.kill_pool(XP, spawn.rank, enemy, false, spawn.rank == &"fighter")
					total += XpRules.kill_xp(XP, pool, enemy, level, 1, 0)
					kills += 1
		total /= seeds
		print("%-16s %5d  %5d  %6d  %d" % [region.id, level, kills / seeds, total, total * 100 / _need(level)])
	print("")


## The chest of a Survivor run: the top level stands in for the dungeon level, so it grows with the square.
func _survivors() -> void:
	print("== A Survivor run's chest XP (run reaches the character's level), as a share of the level (percent) ==")
	var row := ""
	for level in [3, 5, 10, 15, 20, 25, 29]:
		var chest: int = XpRules.chest_xp(XP, level, level, level, 1) * SURVIVORS.xp_percent / 100
		row += "level %d: %d%%   " % [level, chest * 100 / _need(level)]
	print(row)
