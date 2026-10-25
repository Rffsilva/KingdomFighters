extends SceneTree
## Screenshots of the gate hall and a dungeon run. Needs a display:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --script res://tools/dungeon_shots.gd -- <hall|gate|dungeon|locked> out.png [level=3] [seed=7] [theme=crypt|graveyard]
## hall: the character in the gate hall; gate: the Gatekeeper's menu open;
## dungeon: the start room of a run (room=<kind> nth=<n> for another room); locked: a room whose doors just shut;
## gates: the character before the first gate; lever: beside the first lever
## (add pull=1 to attack it); chest: the cleared chest room, the chest waiting;
## chest_warn: its full-chest warning (full=1 fills the account chest);
## arena: the Arena's menu; arena_fight: a duel (rival=<level> preset=<n>); chest_loot: the chest broken open; levelup: the level-up page the run's XP
## opens (xp=1800);
## kingdom_chest: the character at the kingdom chest; armory: the character by the Armory; armory_menu: its menu with some pieces;
## jeweler: the character at the Celestial Jeweler's counter; jeweler_menu: his
## menu open; trainer: the character at the Trainer's rack; trainer_menu: his
## page (levelup: the level page after Level up; reset: Reset points).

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
	if _mode == "jeweler_menu" or _mode.begins_with("chest") or _mode.begins_with("arena") or _mode in ["levelup", "trainer_menu", "reset"]:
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
	get_root().size = Vector2i(1280, 720)
	if _mode == "kingdom_chest" or _mode == "armory" or _mode == "armory_menu":
		Courtyard.arrive_at = &"kingdom_chest" if _mode == "kingdom_chest" else &"armory"
		_scene = load("res://scenes/courtyard.tscn").instantiate()
	elif _mode == "jeweler" or _mode == "jeweler_menu":
		Courtyard.arrive_at = &"jeweler"
		_scene = load("res://scenes/courtyard.tscn").instantiate()
	elif _mode == "arena" or _mode == "arena_fight":
		load("res://scripts/game/arena.gd").roster_path = SAVE
		_scene = load("res://scenes/arena.tscn").instantiate()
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
	if _mode == "kingdom_chest" and _frames == 3:
		# Step aside so the chest shows.
		_scene.sim.fighters[0].pos = Vector2i(-20, 340) * CombatSim.UNITS_PER_PX
	if _mode == "armory" and _frames == 3:
		_scene.sim.fighters[0].pos = Vector2i(-300, 340) * CombatSim.UNITS_PER_PX
	if _mode == "armory_menu" and _frames == 5:
		_scene.use_spot(&"armory")
	if _mode == "levelup" and _frames == 3:
		_scene._start_level(0)
	if _mode == "reset" and _frames == 3:
		_scene._start_respend(0)
	if _mode == "gate" and _frames == 5:
		_scene.use_spot(&"gatekeeper")
	if _mode == "jeweler_menu" and _frames == 5:
		_scene.use_spot(&"jeweler")
		# Some jewels, and the first piece at +9 picked with 2 extra jewels.
		var jeweler = _scene.jeweler
		jeweler.account.jewels.assign([6, 3, 2])
		var piece = jeweler.all_pieces()[0]
		piece = jeweler._own_level_copy(piece)
		piece.gear_level = 9
		jeweler._select(piece)
		jeweler.add_extra(0, 2)
		jeweler.add_extra(1, 1)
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
	if _mode == "locked" and _frames == 3:
		# Walk to the first locked room's doorway.
		for r in _scene.map.rooms:
			if r.locked and r.kind != &"chest":
				_scene.sim.fighters[0].pos = _scene.map.tile_to_px(r.rect.get_center()) * CombatSim.UNITS_PER_PX
				break
	if _mode == "gates" and _frames == 3:
		for f in _scene.map.features:
			if f.kind == &"gate":
				var c: Dictionary = _scene.map.corridors[f.corridor]
				var from: int = c.a if c.b == f.room else c.b
				var here: Vector2i = _scene.map.tile_to_px(f.rect.position + f.rect.size / 2)
				var there: Vector2i = _scene.map.tile_to_px(_scene.map.rooms[from].rect.get_center())
				var away := Vector2i(signi(there.x - here.x), signi(there.y - here.y))
				if absi(there.x - here.x) > absi(there.y - here.y):
					away.y = 0
				else:
					away.x = 0
				_scene.sim.fighters[0].pos = (here + away * 3 * _scene.map.tile_size) * CombatSim.UNITS_PER_PX
				break
	if _mode == "lever" and _frames == 3:
		for f in _scene.map.features:
			if f.kind == &"lever":
				_scene.sim.fighters[0].pos = _scene.map.tile_to_px(f.tile + Vector2i(-2, 1)) * CombatSim.UNITS_PER_PX
				if _args.get("pull", "0") == "1":
					var index: int = _scene.map.features.find(f)
					_scene.runner.switched[index] = true
					_scene.runner.gates[f.gate] = true
				break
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
	if _mode == "arena_fight" and _frames == 3:
		_scene.pick_level(int(_args.get("rival", "8")))
		_scene.pick_rival(int(_args.get("preset", "3")))
		_scene.start_duel()
	if _frames == 45:
		var img := get_root().get_texture().get_image()
		img.save_png(_out)
		quit()
	return false
