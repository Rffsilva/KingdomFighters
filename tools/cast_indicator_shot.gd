extends SceneTree
## Screenshot of the cast indicator (docs/design/roles-and-stats.md rule 6): a projectile line, an area circle and
## an aimed heal's ring, three casters holding their Skill button.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --script res://tools/cast_indicator_shot.gd -- out=/tmp/cast.png
const ArenaView := preload("res://scripts/game/arena_view.gd")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const CLERIC: FighterStats = preload("res://data/presets/cleric_penitent_lash.tres")
const SKILLS := ["res://data/specials/lumen_shard.tres", "res://data/specials/consecrated_ground.tres", "res://data/specials/heal.tres"]
var _out := "/tmp/cast_indicator.png"
var _frames := 0
var _view
var _sim: CombatSim


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	_sim = CombatSim.new(CONFIG, 1)
	var spots := [Vector2i(-420, 60), Vector2i(-40, 60), Vector2i(340, 60)]
	for k in 3:
		var s: FighterStats = CLERIC.duplicate()
		var only: Array[ActionData] = [load(SKILLS[k])]
		s.specials = only
		s.team = 1
		_sim.add_fighter(s, spots[k], 0)
	var ally: FighterStats = CLERIC.duplicate()
	ally.team = 1
	_sim.add_fighter(ally, spots[2] + Vector2i(0, -150), 0)
	var foe: FighterStats = CLERIC.duplicate()
	foe.team = 2
	_sim.add_fighter(foe, Vector2i(0, 400), 0)
	_view = ArenaView.new()
	_view.bindings = InputBindings.new()
	_view.sim = _sim
	root.add_child(_view)
	physics_frame.connect(_tick)


func _tick() -> void:
	_frames += 1
	if _frames <= 30:
		var inputs: Array[SimInput] = []
		for i in _sim.fighters.size():
			var input := SimInput.new()
			if i < 3:
				input.special_1_held = true
				input.aim_dir = [0, 2, 6][i]
			inputs.append(input)
		_sim.step(inputs)
	if _frames == 36:
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png(_out)
		quit(0)
