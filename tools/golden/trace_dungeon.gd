extends SceneTree
## Golden trace of the dungeon generator for the TypeScript port (migration, runners slice).
##   godot --headless --path . --script res://tools/golden/trace_dungeon.gd -- <out.json>
## The file holds the Race Fighter roster per race and, per case, the DungeonMap the real generator built. Cases cross every theme and level
## with seeds, party sizes, monster levels and Depths (the Deep rules: elite packs, curses, roamers, guardians).

const DEEP: DeepConfig = preload("res://data/dungeons/deep_config.tres")
const THEMES := [&"crypt", &"graveyard", &"warcamp", &"troll_caverns", &"ember_forge", &"dragons_roost"]
const SEEDS := [1, 7, 99, 31337]
const PARTIES := [1, 2, 4]
const MONSTER_LEVELS := [1, 3, 12, 30]
const DEPTHS := [0, 1, 4, 5, 6, 8, 10, 14, 15]


func _init() -> void:
	var out_path: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp/golden_dungeon.json"
	var themes := {}
	var fighters := {}
	for id in THEMES:
		var theme: DungeonTheme = load("res://data/dungeons/themes/%s.tres" % id)
		themes[id] = theme
		fighters[theme.race] = []
		for f in RaceFighters.of_race(theme.race):
			fighters[theme.race].append(f.id)
	var cases: Array = []
	var n := 0
	for id in THEMES:
		var theme: DungeonTheme = themes[id]
		for lvl in theme.levels:
			for s in SEEDS:
				# Rotate the other inputs through the cases, so the file stays small and every value still appears.
				var party: int = PARTIES[n % PARTIES.size()]
				var mlevel: int = MONSTER_LEVELS[(n / 2) % MONSTER_LEVELS.size()]
				var seats: int = [0, 0, 4][(n / 3) % 3]
				var depth := 0
				n += 1
				cases.append(_case(theme, lvl.level, s, party, mlevel, seats, depth))
	# The Deep: every Depth on every theme's last level, a few seeds.
	for id in THEMES:
		var theme: DungeonTheme = themes[id]
		var last: int = theme.levels.back().level
		for d in DEPTHS:
			if d == 0:
				continue
			for s in [5, 777]:
				cases.append(_case(theme, last, s, 1 + (s + d) % 4, DEEP.monster_level(d), 4, d))
	# Themes and the Deep config come from the data exporter (next/data); the roster is here because the generator reads it through RaceFighters.
	var data := {"fighters": fighters, "cases": cases}
	GoldenCodec.write(out_path, data)
	print("cases: ", cases.size())
	quit(0)


func _case(theme: DungeonTheme, level: int, seed_value: int, party: int, mlevel: int, seats: int, depth: int) -> Dictionary:
	var map := DungeonGenerator.generate(theme, level, seed_value, party, mlevel, seats, depth)
	return {
		"in": {"theme": theme.id, "level": level, "seed": seed_value, "party": party, "monster_level": mlevel, "seats": seats, "depth": depth},
		"map": map,
	}
