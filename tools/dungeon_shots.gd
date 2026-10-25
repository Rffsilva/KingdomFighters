extends SceneTree
## Screenshots of the gate hall and a dungeon run. Needs a display:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --script res://tools/dungeon_shots.gd -- <hall|gate|dungeon|locked> out.png [level=3] [seed=7] [theme=crypt|graveyard]
## hall: the character in the gate hall; gate: the Gatekeeper's menu open;
## dungeon: the start room of a run; locked: a room whose doors just shut;
## jeweler: the character at the Celestial Jeweler's counter; jeweler_menu: his
## menu open.

const Courtyard := preload("res://scripts/game/courtyard.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const Dungeon := preload("res://scripts/game/dungeon.gd")
const SAVE := "user://shots_roster.json"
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
	if _mode == "jeweler_menu":
		c.start_as(load("res://data/archetypes/barbarian.tres"))
	roster.slots[0] = c
	roster.save()
	Screen.courtyard_slot = 0
	Courtyard.roster_path = SAVE
	Dungeon.roster_path = SAVE
	get_root().size = Vector2i(1280, 720)
	if _mode == "jeweler" or _mode == "jeweler_menu":
		Courtyard.arrive_at = &"jeweler"
		_scene = load("res://scenes/courtyard.tscn").instantiate()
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
	if _mode == "locked" and _frames == 3:
		# Walk to the first locked room's doorway.
		for r in _scene.map.rooms:
			if r.locked and r.kind != &"chest":
				_scene.sim.fighters[0].pos = _scene.map.tile_to_px(r.rect.get_center()) * CombatSim.UNITS_PER_PX
				break
	if _frames == 45:
		var img := get_root().get_texture().get_image()
		img.save_png(_out)
		quit()
	return false
