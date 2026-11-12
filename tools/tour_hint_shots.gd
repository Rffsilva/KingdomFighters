extends SceneTree
## Screenshot of the Online tour's side panel (TourHint) over the offline courtyard
## (the Online room needs a server; the panel is the same). 
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##     --script res://tools/tour_hint_shots.gd -- out=<file.png> [stop=<tour stop index>] [at=x,y]
## For a phone run at 844x390 (`--resolution 844x390`, screen 844x390x24).

const Courtyard := preload("res://scripts/game/courtyard.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const SAVE := "user://tour_hint_shots_roster.json"

var args := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_run.call_deferred()


func _run() -> void:
	KingdomTour.save_path = "user://tour_hint_shots.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KingdomTour.save_path))
	var roster := CharacterRoster.new(SAVE)
	var c := CharacterSheet.new()
	c.name = "Ivo"
	c.start_as(Screen.ARCHETYPES.find(&"barbarian"))
	c.level = 6
	roster.slots[0] = c
	roster.save()
	Screen.courtyard_slot = 0
	AutoSettings.mark_asked()
	Courtyard.roster_path = SAVE
	var yard = load("res://scenes/courtyard.tscn").instantiate()
	yard.tour_hint_mode = true
	root.add_child(yard)
	for k in 8:
		await process_frame
	if args.has("at"):
		var xy := str(args.at).split(",")
		yard.sim.fighters[0].pos = Vector2i(int(xy[0]), int(xy[1])) * CombatSim.UNITS_PER_PX
		yard.view.center_on(yard.sim.fighters[0].pos)
	yard.start_hint_tour()
	yard.tour_index = int(args.get("stop", 0))
	yard._show_hint_stop()
	for k in 40:
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(str(args.get("out", "user://tour_hint.png")))
	quit()
