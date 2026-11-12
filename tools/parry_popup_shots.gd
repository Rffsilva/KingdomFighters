extends SceneTree
## Screenshot of the Perfect parry popup with two fighters standing high on
## the screen, close to the Health bars (the popup must not cover a bar).
## Runs in the Training Room (a Health bar over each head).
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --script res://tools/parry_popup_shots.gd -- out=/tmp/parry.png

const TOP_PX := -150
const APART_PX := 70
const START_FRAME := 20
const SHOT_FRAME := 40

var _scene: Node
var _frames := 0
var _out := "/tmp/parry_popup.png"


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	_scene = load("res://scenes/training_room.tscn").instantiate()
	root.add_child(_scene)
	physics_frame.connect(_tick)


func _tick() -> void:
	_frames += 1
	var sim: CombatSim = _scene.sim
	if _frames == START_FRAME and sim != null:
		sim.fighters[0].pos = Vector2i(-APART_PX * CombatSim.UNITS_PER_PX, TOP_PX * CombatSim.UNITS_PER_PX)
		sim.fighters[1].pos = Vector2i(APART_PX * CombatSim.UNITS_PER_PX, TOP_PX * CombatSim.UNITS_PER_PX)
		sim.fighters[0].perfect_streak = 3
		_scene.view.on_step([
			{"type": "parry", "attacker": 1, "target": 0, "perfect": true},
			{"type": "parry", "attacker": 0, "target": 1, "perfect": true},
			{"type": "block", "attacker": 0, "target": 0}] as Array[Dictionary])
	if _frames == SHOT_FRAME:
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png(_out)
		quit(0)
