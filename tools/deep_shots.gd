extends SceneTree
## Screenshots of the Deep (docs/design/the-deep.md). Needs a display:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --script res://tools/deep_shots.gd -- <gate|hud|banner|slots> out.png [depth=6] [left=20000] [advanced=1] [online=1]
## gate: the Gatekeeper's card on the Deep (depth=<n> is the open Depth); hud: a Deep run's HUD with the sand clock (left=<ticks> of sand left);
## banner: the courtyard's bar with the best Depth; slots: the Characters screen's banners.

const Courtyard := preload("res://scripts/game/courtyard.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const Dungeon := preload("res://scripts/game/dungeon.gd")
const DungeonGate := preload("res://scripts/game/dungeon_gate.gd")
const SAVE := "user://deep_shots_roster.json"
const ACCOUNT := "user://deep_shots_account.json"
const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")

var _mode := "gate"
var _out := "shot.png"
var _args := {}
var _scene: Node
var _frames := 0


func _initialize() -> void:
	var user := OS.get_cmdline_user_args()
	_mode = user[0] if user.size() > 0 else "gate"
	_out = user[1] if user.size() > 1 else "shot.png"
	for a in user.slice(2):
		var kv := a.split("=", true, 1)
		_args[kv[0]] = kv[1]
	var depth := int(_args.get("depth", "6"))
	var roster := CharacterRoster.new(SAVE)
	var c := CharacterSheet.new()
	c.name = "Ivo"
	c.start_as(ARCHETYPES.archetypes[0])
	DevTools.open_deep(c, depth, StatRules.new())
	c.deep_best = depth - 1
	roster.slots[0] = c
	var other := CharacterSheet.new()
	other.name = "Isolde"
	other.start_as(ARCHETYPES.archetypes[8])
	roster.slots[1] = other
	roster.save()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ACCOUNT))
	Screen.courtyard_slot = 0
	Courtyard.roster_path = SAVE
	Dungeon.roster_path = SAVE
	Dungeon.account_path = ACCOUNT
	get_root().size = Vector2i(maxi(int(OS.get_environment("KF_W")), 1280), maxi(int(OS.get_environment("KF_H")), 720))
	if _mode == "hud":
		var members: Array[Dictionary] = [{"name": "Ivo", "level": 30}]
		DungeonRun.current = DungeonRun.deep(depth, int(_args.get("seed", "7")), members)
		_scene = load("res://scenes/dungeon.tscn").instantiate()
	elif _mode == "slots":
		_scene = Screen.new()
		_scene.roster = CharacterRoster.new(SAVE)
	else:
		Courtyard.arrive_at = &"hall"
		_scene = load("res://scenes/courtyard.tscn").instantiate()
	get_root().add_child(_scene)


func _process(_delta: float) -> bool:
	_frames += 1
	if _mode == "gate" and _frames == 5:
		_scene.use_spot(&"gatekeeper")
	if _mode == "gate" and _frames == 8:
		var gate: DungeonGate = _scene.gate
		gate.deep_theme_known = _args.get("online", "0") != "1"
		for k in 8:
			gate.step_theme(1)
		if _args.get("advanced", "0") == "1":
			gate.set_advanced(true)
		gate._refresh(false)
	if _mode == "hud" and _frames == 3:
		_scene.runner.ticks = _scene.runner.clock_limit - int(_args.get("left", "30000"))
	if _frames == int(_args.get("frames", "45")):
		get_root().get_texture().get_image().save_png(_out)
		quit()
	return false
