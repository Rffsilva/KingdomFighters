extends SceneTree
## Screenshots of the First fight (docs/design/tutorial.md): the first card with Skip, the painted-attack
## lesson in play, and the closing roles card.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##     --script res://tools/first_fight_shots.gd -- mode=card|paint|roles out=/tmp/first_fight.png

var _mode := "card"
var _out := "/tmp/first_fight.png"
var _t
var _frames := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("mode="):
			_mode = a.substr(5)
	var Tutorial := load("res://scripts/game/tutorial.gd")
	Tutorial.save_path = "user://first_fight_shots.cfg"
	Tutorial.first_fight = true
	Tutorial.only_level = 0
	_t = load("res://scenes/tutorial.tscn").instantiate()
	root.add_child(_t)
	physics_frame.connect(_tick)


func _tick() -> void:
	_frames += 1
	match _mode:
		"paint":
			if _frames == 3:
				_t.start_lesson(2)
				_t.start_step(0, false)
			if _frames > 3 and _t.runner != null and _t.runner.sim.is_telegraphing(_t.runner.sim.fighters[1]) \
					and _t.runner.sim.windup_permille(_t.runner.sim.fighters[1]) > 600:
				_shot()
		"roles":
			if _frames == 3:
				_t.start_lesson(_t.COURSE.last_of(0))
				_t.phase = _t.Phase.LEVEL_END
				_t._refresh_texts()
			if _frames == 10:
				_shot()
		_:
			if _frames == 10:
				_shot()
	if _frames > 900:
		quit(1)


func _shot() -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(_out)
	quit(0)
