extends SceneTree
## Screenshot of painted enemy attacks (online combat, step 4): a monster's heavy as a cone, a monster's
## projectile Skill as a lane, a monster's cast (its cast bar), each mid wind-up with a fighter in front of it.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --script res://tools/telegraph_shot.gd -- out=/tmp/telegraphs.png
const ArenaView := preload("res://scripts/game/arena_view.gd")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const CLERIC: FighterStats = preload("res://data/presets/cleric_penitent_lash.tres")
const AXE: WeaponData = preload("res://data/weapons/greatmaul/greatmaul.tres")
const SHARD: ActionData = preload("res://data/specials/lumen_shard.tres")
var _out := "/tmp/telegraphs.png"
var _frames := 0
var _view
var _sim: CombatSim


func _monster(base: FighterStats) -> FighterStats:
	var s: FighterStats = base.duplicate()
	var u := UnitData.new()
	u.telegraphs = true
	s.unit = u
	s.team = 2
	s.health_regen = false
	return s


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	_sim = CombatSim.new(CONFIG, 1)
	var xs := [-440, -20, 400]
	var axe := _monster(PLAYER)
	axe.weapon = AXE
	_sim.add_fighter(axe, Vector2i(xs[0], 0), 0)
	var lane: ActionData = SHARD.duplicate()
	lane.cast_shape = ActionData.CastShape.INSTANT
	lane.startup = 10
	var shooter := _monster(CLERIC)
	var only: Array[ActionData] = [lane]
	shooter.specials = only
	_sim.add_fighter(shooter, Vector2i(xs[1], 0), 0)
	var cast: ActionData = SHARD.duplicate()
	cast.cast_shape = ActionData.CastShape.CAST
	cast.startup = 90
	var caster := _monster(CLERIC)
	var theirs: Array[ActionData] = [cast]
	caster.specials = theirs
	_sim.add_fighter(caster, Vector2i(xs[2], 0), 0)
	for k in 3:
		var hero: FighterStats = CLERIC.duplicate()
		hero.team = 1
		hero.health_regen = false
		_sim.add_fighter(hero, Vector2i(xs[k] + 150, 10), 4)
	_sim._start_action(_sim.fighters[0], AXE.heavy_attack, 0)
	_view = ArenaView.new()
	_view.bindings = InputBindings.new()
	_view.sim = _sim
	root.add_child(_view)
	physics_frame.connect(_tick)


func _tick() -> void:
	_frames += 1
	if _frames <= 24:
		var inputs: Array[SimInput] = []
		for i in _sim.fighters.size():
			var input := SimInput.new()
			if _frames == 1 and i in [1, 2]:
				input.special_1 = true
			inputs.append(input)
		_sim.step(inputs)
	if _frames == 30:
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png(_out)
		quit(0)
