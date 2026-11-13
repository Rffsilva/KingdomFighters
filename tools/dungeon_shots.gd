extends SceneTree
## Screenshots of the gate hall and a dungeon run. Needs a display:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --script res://tools/dungeon_shots.gd -- <hall|gate|dungeon> out.png [level=3] [seed=7] [theme=crypt|graveyard]
## hall: the character in the gate hall; gate: the Gatekeeper's menu open;
## dungeon: the start room of a run (room=<kind> nth=<n> for another room)
## chest: the cleared chest room, the chest waiting;
## chest_warn: its full-chest warning (full=1 fills the account chest);
## chest_loot (frames=<n> to wait longer): the chest broken open; levelup: the level-up page the run's XP
## opens (xp=1800);
## kingdom_bank: the character at the Kingdom Bank; armory: the character by the Armory; armory_menu: its menu with some pieces;
## blacksmith: the character at the Celestial Blacksmith's counter; blacksmith_menu: his
## menu open; trainer: the character at the Trainer's rack; trainer_menu: his
## page (levelup: the level page after Level up; reset: Reset points).
## doors: the keep's doors (x=<px> y=<px> to stand elsewhere, e.g. y=-700 in a yard);
## versus: a Versus match (preset 1 against the AI);
## touch=1 shows the touch controls; gust=1 (dungeon) knocks every wall torch as a Super would.

const Courtyard := preload("res://scripts/game/courtyard.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const Dungeon := preload("res://scripts/game/dungeon.gd")
const SAVE := "user://shots_roster.json"
const ACCOUNT := "user://shots_account.json"
const LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")

var _mode := "hall"
var _out := "shot.png"
var _args := {}
var _scene: Node
var _frames := 0


func _initialize() -> void:
	var user := OS.get_cmdline_user_args()
	_mode = user[0] if user.size() > 0 else "hall"
	_out = user[1] if user.size() > 1 else "shot.png"
	for a in user.slice(2):
		var kv := a.split("=", true, 1)
		_args[kv[0]] = kv[1]
	var roster := CharacterRoster.new(SAVE)
	var c := CharacterSheet.new()
	c.name = "Ivo"
	c.level = int(_args.get("hero", "10"))
	if _mode == "blacksmith_menu" or _mode.begins_with("chest") or _mode in ["levelup", "trainer_menu", "reset"]:
		c.start_as(load("res://data/archetypes/%s.tres" % _args.get("archetype", "barbarian")))
	if _mode in ["levelup", "trainer_menu", "reset"]:
		c.level = 1
		c.gain_xp(int(_args.get("xp", "1800")), StatRules.new(), load("res://data/xp_config.tres"))
	roster.slots[0] = c
	roster.save()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ACCOUNT))
	Screen.courtyard_slot = 0
	Courtyard.roster_path = SAVE
	Dungeon.roster_path = SAVE
	Dungeon.account_path = ACCOUNT
	if _mode == "chest_warn" and _args.get("full", "0") == "1":
		var full := AccountChest.new()
		var cfg: ChestConfig = load("res://data/loot/chest_config.tres")
		var pool: GearPool = load("res://data/loot/gear_pool.tres")
		while full.free_slots(cfg) > 2:
			full.pieces.append(LootItem.new(pool.entries[0].weapons[0], 0, &"barbarian"))
		AccountStore.save(full, ACCOUNT)
	get_root().size = Vector2i(maxi(int(OS.get_environment("KF_W")), 1280), maxi(int(OS.get_environment("KF_H")), 720))
	if _mode == "kingdom_bank" or _mode == "armory" or _mode == "armory_menu":
		Courtyard.arrive_at = &"kingdom_bank" if _mode == "kingdom_bank" else &"armory"
		_scene = load("res://scenes/courtyard.tscn").instantiate()
	elif _mode == "blacksmith" or _mode == "blacksmith_menu":
		Courtyard.arrive_at = &"blacksmith"
		_scene = load("res://scenes/courtyard.tscn").instantiate()
	elif _mode == "versus":
		_scene = load("res://scenes/versus.tscn").instantiate()
	elif _mode == "doors":
		# x=<px> puts the character in front of the keep wall at that x.
		_scene = load("res://scenes/courtyard.tscn").instantiate()
	elif _mode == "trainer":
		Courtyard.arrive_at = &"trainer"
		_scene = load("res://scenes/courtyard.tscn").instantiate()
	elif _mode in ["levelup", "trainer_menu", "reset"]:
		Screen.trainer_slot = 0
		_scene = Screen.new()
		_scene.roster = CharacterRoster.new(SAVE)
	elif _mode == "hall" or _mode == "gate":
		Courtyard.arrive_at = &"hall"
		_scene = load("res://scenes/courtyard.tscn").instantiate()
	else:
		var theme: DungeonTheme = load("res://data/dungeons/themes/%s.tres" % _args.get("theme", "crypt"))
		var party: Array[Dictionary] = [{"name": "Ivo", "level": c.level}]
		DungeonRun.current = DungeonRun.new(theme, int(_args.get("level", "3")), int(_args.get("seed", "7")), party)
		_scene = load("res://scenes/dungeon.tscn").instantiate()
	get_root().add_child(_scene)


func _process(_delta: float) -> bool:
	_frames += 1
	if _mode == "kingdom_bank" and _frames == 3:
		# Step aside so the chest shows.
		_scene.sim.fighters[0].pos = Vector2i(20, 620) * CombatSim.UNITS_PER_PX
	if _mode == "doors" and _frames == 3:
		_scene.sim.fighters[0].pos = Vector2i(int(_args.get("x", "-190")), int(_args.get("y", "-380"))) * CombatSim.UNITS_PER_PX
	if _mode == "armory" and _frames == 3:
		_scene.sim.fighters[0].pos = Vector2i(-440, 600) * CombatSim.UNITS_PER_PX
	if _mode == "armory_menu" and _frames == 5:
		_scene.use_spot(&"armory")
	if _mode == "levelup" and _frames == 3:
		_scene._start_stats(0)
	if _mode == "reset" and _frames == 3:
		_scene._start_respend(0)
	if _mode == "gate" and _frames == 5:
		_scene.use_spot(&"gatekeeper")
	if _mode == "blacksmith_menu" and _frames == 5:
		_scene.use_spot(&"blacksmith")
		# Some jewels, and the first piece at +9 picked with 2 extra jewels.
		var blacksmith = _scene.blacksmith
		blacksmith.account.jewels.assign([6, 3, 2])
		var piece = blacksmith.all_pieces()[0]
		piece = blacksmith._own_level_copy(piece)
		piece.gear_level = 9
		blacksmith._select(piece)
		blacksmith.add_extra(0, 2)
		blacksmith.add_extra(1, 1)
	if _mode == "dungeon" and _frames == 3 and _args.has("room"):
		# room=<kind> (start, combat, rest, trap, ambush, mini_boss, chest, boss): stand in the first room of that kind
		# (nth=<n> for a later one), monsters asleep.
		var nth := int(_args.get("nth", "0"))
		for r in _scene.map.rooms:
			if str(r.kind) == _args.room:
				if nth == 0:
					_scene.sim.fighters[0].pos = _scene.map.tile_to_px(r.rect.get_center()) * CombatSim.UNITS_PER_PX
					break
				nth -= 1
	if _mode.begins_with("chest") and _frames == 3:
		var map: DungeonMap = _scene.map
		_scene.sim.fighters[0].pos = map.tile_to_px(map.rooms[map.chest_room].rect.get_center()) * CombatSim.UNITS_PER_PX
	if _mode.begins_with("chest") and _frames == 5:
		for m in _scene.runner.rooms[_scene.map.chest_room].monsters:
			_scene.sim.hazard_hit(m, 1000000)
	if _mode.begins_with("chest") and _frames == 12:
		var tile: Vector2i = _scene.runner.chest_feature(0).tile
		_scene.sim.fighters[0].pos = _scene.map.tile_to_px(tile + Vector2i(-1, 0)) * CombatSim.UNITS_PER_PX
	if (_mode == "chest_warn" or _mode == "chest_loot") and _frames == 30:
		_scene.outcome_ticks = 1000
		_scene._use_after_end()
		if _mode == "chest_loot" and _scene.reveal.visible and _scene.chest_loot == null:
			_scene._break_chest()
	if _mode == "versus" and _frames == 3:
		_scene._start_fight()
	# gust=1: a Super lands just west of every wall torch a few frames before the shot (the knocked flames).
	if _mode == "dungeon" and _args.get("gust", "") == "1" and _frames == int(_args.get("frames", "45")) - 4:
		for item in _scene.painter.dressing.wall_items:
			if item.prop.kind == &"torch":
				_scene.painter.dressing.gust(Vector2(item.pos) + Vector2(-70, 0), ImpactWeight.RUNG_SUPER, _scene.sim.tick)
	if _frames == int(_args.get("frames", "45")) - 5 and _args.get("touch", "") == "1" and "touch" in _scene and _scene.touch:
		_scene.touch._touched = true
		_scene.touch.visible = true
	if _frames == int(_args.get("frames", "45")):
		var img := get_root().get_texture().get_image()
		img.save_png(_out)
		quit()
	return false
