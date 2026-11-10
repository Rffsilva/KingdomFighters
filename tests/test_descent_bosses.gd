extends SceneTree
## Co-op descents against every theme's boss room: four players stand in the
## boss room of a level 4 dungeon, the boss wakes, and a game saved mid-fight
## and played again from that save must end in the same state as one that
## never rewound. This is what rollback does all the time, so any boss state
## that is not saved (heat, ice walls, eggs, hunts, summons, party scaling)
## desyncs a co-op party. Run with:
##   godot --headless --path . --script res://tests/test_descent_bosses.gd

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const THEMES := ["crypt", "graveyard", "warcamp", "troll_caverns", "ember_forge", "dragons_roost"]
const PLAYERS := 4
const FRAMES := 600
const SAVE_AT := 240

var _failures: Array[String] = []


func _init() -> void:
	for id in THEMES:
		_theme(id)
	if _failures.is_empty():
		print("test_descent_bosses: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _script(side: int, f: int) -> int:
	var input := SimInput.new()
	input.move_dir = ((f / 25) * 7 + side * 3) % 9 - 1
	input.defense_held = (f / 15 + side) % 6 == 0
	var h: int = (f * 2654435761 + side * 40503 + 17) & 0x7fffffff
	input.normal = h % 7 == 0
	input.unique = h % 41 == 2
	input.special_1 = h % 37 == 3
	input.special_2 = h % 43 == 4
	input.dodge = h % 53 == 5
	return NetInput.pack(input)


func _step(g: DungeonGame, f: int) -> void:
	var values: Array[SimInput] = []
	for s in PLAYERS:
		values.append(NetInput.unpack(_script(s, f)))
	g.step(values)


func _game(theme_id: String) -> DungeonGame:
	var theme: DungeonTheme = load("res://data/dungeons/themes/%s.tres" % theme_id)
	var party: Array[Dictionary] = []
	var presets: Array[FighterStats] = []
	for k in PLAYERS:
		party.append({"name": "P%d" % k, "level": 20})
		presets.append(CATALOG.presets[k].duplicate())
	var run := DungeonRun.new(theme, 4, 11, party, 20)
	var g := DungeonGame.new(run, presets)
	var at := g.map.tile_to_px(g.map.rooms[g.map.boss_room].rect.get_center())
	for k in PLAYERS:
		g.sim.fighters[k].pos = (at + Vector2i(k * 40 - 60, 60)) * CombatSim.UNITS_PER_PX
	return g


func _theme(id: String) -> void:
	var g := _game(id)
	var saved: Dictionary
	for f in FRAMES:
		if f == SAVE_AT:
			saved = g.save()
		_step(g, f)
	var woke: bool = g.runner.rooms[g.map.boss_room].entered
	_check(woke, "%s: the party woke the boss room" % id)
	var end := g.checksum()
	g.load(saved)
	for f in range(SAVE_AT, FRAMES):
		_step(g, f)
	_check(g.checksum() == end, "%s: replaying the boss fight from a save must match (boss %s)" % [id, g.runner.boss_unit_id()])
	# A game that never rewound agrees too.
	var ref := _game(id)
	for f in FRAMES:
		_step(ref, f)
	_check(ref.checksum() == end, "%s: a rewound game must match one that never was" % id)
