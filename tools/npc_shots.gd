extends SceneTree
## Strips of the courtyard NPCs' idle motion. Needs a display:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --script res://tools/npc_shots.gd -- <spot id> out_prefix [ticks=0,60,...] [lit=1] [away=<px south>] [at=x,y]
## Writes out_prefix_<tick>.png for each tick: the character stands at the spot
## (`lit=0` steps away so the NPC doesn't greet). Spots: blacksmith, gemsmith,
## trainer, helper, combat_master, gatekeeper, online, arena, duel_pit, kingdom_bank.

const Courtyard := preload("res://scripts/game/courtyard.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const SAVE := "user://npc_shots_roster.json"

var _spot := &"blacksmith"
var _prefix := "npc"
var _ticks: PackedStringArray = ["0", "40", "80", "250", "280", "320"]
var _lit := true
var _away := 130
## `at=x,y`: stand at this spot (pixels) instead of at the NPC's.
var _at := Vector2i.ZERO
var _at_set := false
var _scene: Node
var _frames := 0
var _shot := 0


func _initialize() -> void:
	var user := OS.get_cmdline_user_args()
	_spot = StringName(user[0]) if user.size() > 0 else &"blacksmith"
	_prefix = user[1] if user.size() > 1 else "npc"
	for a in user.slice(2):
		var kv := a.split("=", true, 1)
		if kv[0] == "ticks":
			_ticks = kv[1].split(",")
		elif kv[0] == "at":
			var xy := kv[1].split(",")
			_at = Vector2i(int(xy[0]), int(xy[1]))
			_at_set = true
		elif kv[0] == "away":
			_away = int(kv[1])
		elif kv[0] == "lit":
			_lit = kv[1] == "1"
	var roster := CharacterRoster.new(SAVE)
	var c := CharacterSheet.new()
	c.name = "Ivo"
	roster.slots[0] = c
	roster.save()
	Screen.courtyard_slot = 0
	KingdomTour.mark_offered()
	Courtyard.roster_path = SAVE
	get_root().size = Vector2i(1280, 720)
	Courtyard.arrive_at = _spot
	_scene = load("res://scenes/courtyard.tscn").instantiate()
	get_root().add_child(_scene)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < 4:
		return false
	if _frames == 4:
		# Stand at the spot (the yards' handlers are far from the spawn).
		if _at_set:
			_scene.sim.fighters[0].pos = _at * CombatSim.UNITS_PER_PX
		for spot in Courtyard.LAYOUT.spots():
			if _at_set:
				break
			if spot.id == _spot:
				var feet: Vector2i = spot.area.get_center() + Vector2i(0, _away if not _lit else 0)
				_scene.sim.fighters[0].pos = feet * CombatSim.UNITS_PER_PX
		return false
	var step := (_frames - 5)
	if step % 8 == 0:
		_scene.sim.tick = int(_ticks[_shot]) if _shot < _ticks.size() else 0
	elif step % 8 == 7:
		get_root().get_texture().get_image().save_png("%s_%s.png" % [_prefix, _ticks[_shot]])
		_shot += 1
		if _shot >= _ticks.size():
			quit()
	return false
