extends SceneTree
## Screenshots of a Kingdom Survivors run (needs a window, not --headless):
## a sample character plays on its own, and frames are saved at a few
## moments, plus one of the run level cards.
##   godot --path . --script res://tools/survivor_shots.gd -- archetype=wizard level=10 out=/tmp/surv

const Survivors := preload("res://scripts/game/survivors.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")

var _scene: Node
var _frames := 0
var _out := "user://survivor_shots"
var _shots := {240: "start", 1500: "fight", 3600: "minute"}


func _init() -> void:
	var archetype := "wizard"
	var level := 10
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			match kv[0]:
				"archetype": archetype = kv[1]
				"level": level = int(kv[1])
				"out": _out = kv[1]
	DirAccess.make_dir_recursive_absolute(_out)
	var path := "user://survivor_shots_roster.json"
	var roster := CharacterRoster.new(path)
	roster.slots[0] = SurvivorCards.sample_character(StringName(archetype), level)
	roster.save()
	Survivors.roster_path = path
	Survivors.account_path = "user://survivor_shots_account.json"
	Screen.courtyard_slot = 0
	_scene = load("res://scenes/survivors.tscn").instantiate()
	root.add_child(_scene)
	physics_frame.connect(_tick)


func _tick() -> void:
	_frames += 1
	if _frames % 300 == 0:
		print("frame %d tick %d fighting %s cards %s pause %s reveal %s outcome %s" % [_frames, _scene.run.tick,
			_scene._fighting, _scene._cards_root.visible, _scene._pause_root.visible, _scene._reveal.visible, _scene.outcome])
	if _shots.has(_frames):
		_save(_shots[_frames])
	if _frames == 3700:
		# The cards of a run level.
		_scene.run.levels_waiting += 1
	if _frames == 3720:
		_save("cards")
		quit()


func _save(name_: String) -> void:
	# A window in the background isn't redrawn by itself (macOS).
	RenderingServer.force_draw(false)
	var img := root.get_texture().get_image()
	img.save_png("%s/%s.png" % [_out, name_])
	print("saved ", name_)
