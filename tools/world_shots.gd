extends SceneTree
## Screenshots of the Open World. Needs a display (not --headless):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --script res://tools/world_shots.gd -- <place> out.png [region=N] [seed=N] [ticks=N] [size=WxH] [hour=0..1] [spot=x,y] [nohud=1] [zoom=x] [level=N] [arch=name]
## nohud=1 hides the HUD (clean screenshots); level and arch set the sample character (3, barbarian).
## `place` is outpost, board, quartermaster (their windows open), near5 .. near8 (close to that yard's boss), camp0 .. camp8 (camps 5 to 8 are the field bosses' yards; the camp, woken or asleep as it is), mast, spring, crypt, gate, god1 .. god5 (Skrabba's phase), shrine0 / shrine1 (a god's shrine in a camp), wayside0 (the outpost's shrine) / wayside1 / wayside2 (by the roads), or x,y (map pixels).

const WorldPainter := preload("res://scripts/game/world_painter.gd")
const WorldScene := preload("res://scripts/game/world.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const SAVE := "user://world_shots_roster.json"
const ACCOUNT := "user://world_shots_account.json"

var _place := "outpost"
var _out := "world.png"
var _seed := 7
var _region := 0
var _ticks := 90
var _size := Vector2i(1280, 720)
var _zone := 0
## The hour to shoot at (0 dawn .. 1 night); below 0 leaves the seed's own.
var _hour := -1.0
var _arena := ""
## Where the player stands in a god's arena (spot=x,y): 0,-230 is at the god's feet.
var _god_spot := Vector2i(0, -40)
var _scene: Node
var _nohud := false
var _zoom := 0.0
var _level := 3
var _arch := &"barbarian"
var _frames := 0
## win=1: every field boss counts as beaten (flames burn, braziers lit); fullmap=1: the full map open on a partly walked land.
var _win := false
var _fullmap := false


func _initialize() -> void:
	var user := OS.get_cmdline_user_args()
	_place = user[0] if user.size() > 0 else _place
	_out = user[1] if user.size() > 1 else _out
	for a in user.slice(2):
		var kv := a.split("=", true, 1)
		match kv[0]:
			"seed": _seed = int(kv[1])
			"zone": _zone = int(kv[1])
			"ticks": _ticks = int(kv[1])
			"region": _region = int(kv[1])
			"hour": _hour = float(kv[1])
			"spot":
				var xy := kv[1].split(",")
				_god_spot = Vector2i(int(xy[0]), int(xy[1]))
			"nohud": _nohud = kv[1] == "1"
			"win": _win = kv[1] == "1"
			"fullmap": _fullmap = kv[1] == "1"
			"zoom": _zoom = float(kv[1])
			"level": _level = int(kv[1])
			"arch": _arch = StringName(kv[1])
			"size":
				var wh := kv[1].split("x")
				_size = Vector2i(int(wh[0]), int(wh[1]))
	var roster := CharacterRoster.new(SAVE)
	var c := SurvivorCards.sample_character(_arch, _level)
	roster.slots[0] = c
	roster.save()
	Screen.courtyard_slot = 0
	WorldScene.roster_path = SAVE
	WorldScene.account_path = ACCOUNT
	AutoSettings.mark_asked()
	DisplayServer.window_set_size(_size)
	get_root().size = _size
	if _place.begins_with("god"):
		WorldRun.current = WorldRun.new(WorldRun.REGIONS[_region].arena, _seed, WorldRun.REGIONS[_region].levels.x + 2)
	else:
		WorldRun.current = WorldRun.new(WorldRun.REGIONS[_region], _seed, WorldRun.REGIONS[_region].levels.x + 2)
	_scene = load("res://scenes/world.tscn").instantiate()
	get_root().add_child(_scene)


func _spot() -> Vector2i:
	var m: WorldMap = _scene.map
	match _place:
		"outpost": return m.outpost + Vector2i(0, -40)
		"mast": return m.mast + Vector2i(0, 120)
		"spring": return m.spring + Vector2i(0, 140)
		"crypt": return m.crypt_gate + Vector2i(0, 160)
		"gate": return m.region_gate + Vector2i(0, 160)
		"hoard": return m.hoard_gate + Vector2i(0, 160)
		"castle": return m.gate + Vector2i(0, -140)
		"hub": return m.hub + Vector2i(0, 420)
		"fullmap": return m.hub + Vector2i(0, 420)
		"brazier": return m.braziers[1] + Vector2i(0, 200)
		"board": return m.board + Vector2i(0, 40)
		"quartermaster": return m.quartermaster + Vector2i(0, 40)
	if _place.begins_with("god"):
		return _god_spot
	if _place.begins_with("shrine"):
		# The n-th god's shrine of the map's set dressing (specs/god-echoes.md step 2), from a little south of it.
		var n := int(_place.trim_prefix("shrine"))
		for d in m.decor:
			if String(d.kind).begins_with("shrine_"):
				if n == 0:
					return d.pos + Vector2i(70, 150)
				n -= 1
	if _place.begins_with("wayside"):
		# The n-th wayside shrine (0 is the outpost's), from a little south of it.
		var w := WorldPainter.wayside_shrines(m)
		return w[mini(int(_place.trim_prefix("wayside")), w.size() - 1)].pos + Vector2i(70, 150)
	if _place.begins_with("branch"):
		# Branch n, its second cell's middle (a camp stands there), seen from a little south of it.
		var cell: Vector2i = m.branches[int(_place.trim_prefix("branch"))][1]
		return Vector2i(-m.half_px + cell.x * m.cell_px + m.cell_px / 2, -m.half_px + cell.y * m.cell_px + m.cell_px / 2) + Vector2i(0, 300)
	if _place.begins_with("yard"):
		return m.flames[int(_place.trim_prefix("yard"))] + Vector2i(-140, 120)
	if _place.begins_with("near"):
		return m.camps[int(_place.trim_prefix("near"))].center + Vector2i(0, 170)
	if _place.begins_with("camp"):
		return m.camps[int(_place.trim_prefix("camp"))].center + Vector2i(0, 420)
	var xy := _place.split(",")
	return Vector2i(int(xy[0]), int(xy[1]))


func _process(_delta: float) -> bool:
	_frames += 1
	if _place.begins_with("god") and _frames == 6:
		# god1 .. god5: that phase of Skrabba's fight, its rest skipped.
		var fight: GodFight = _scene.runner.god_fight()
		fight._begin(int(_place.trim_prefix("god")), 1)
	if _frames == 2 and _win:
		for b in _scene.map.region.boss_camps.size():
			_scene.runner.beaten.append(_scene.map.region.boss_camps[b])
			_scene.runner.camps[_scene.runner.boss_camp(b)].state = WorldRunner.Camp.CLEARED
	if _frames == 3 and _fullmap:
		var m: WorldMap = _scene.map
		for c in m.trunk + m.hub_cells + m.branches[0] + m.branches[2] + m.spurs[0]:
			_scene._cells_seen[c] = true
		for k in m.camps.size():
			if m.camps[k].center.y > m.hub.y - 3000 and (k < 2 or k >= 6):
				_scene.seen["camp%d" % k] = true
		_scene._map_open = true
	if _frames == 3 or (_frames > 3 and (_place.begins_with("shrine") or _place.begins_with("wayside"))):
		# A shrine shot waits for the opening toast to pass and holds the player at its spot meanwhile (the outing
		# puts a player back at the outpost).
		if _hour >= 0.0:
			_scene.alive.dusk_base = _hour
		_scene.sim.fighters[0].pos = _spot() * CombatSim.UNITS_PER_PX
		if (_place.begins_with("shrine") or _place.begins_with("wayside")):
			_scene.sim.fighters[0].health_milli = _scene.sim.fighters[0].max_health() * 1000
		_scene.view.center_on(_scene.sim.fighters[0].pos)
	if _frames >= 3 and _nohud:
		_scene.view.show_hud = false
		_scene.xp_bar.visible = false
		_scene._overlay.visible = false
		_scene.touch.visible = false
		_scene.view.unit_bars = false
		_scene.view.tips.enabled = false
		_scene.view.coach.enabled = false
		# Only the player and the biggest fighter (the god) stay in frame: its adds are sent far off.
		var god := 0
		for k in _scene.sim.fighters.size():
			if _scene.sim.fighters[k].max_health() > _scene.sim.fighters[god].max_health():
				god = k
		for k in range(1, _scene.sim.fighters.size()):
			if k != god:
				_scene.sim.fighters[k].pos = Vector2i(900000000, 900000000)
	if _frames >= 3 and _zoom > 0.0:
		_scene.view.zoom = _zoom
	if _frames == 3 + _ticks - 2 and _place in ["board", "quartermaster"]:
		# The board's or the Quartermaster's window, opened as Interact opens it.
		if _place == "quartermaster":
			_scene.sim.fighters[0].health_milli = _scene.sim.fighters[0].max_health() * 500
		_scene._use()
	if _frames == 3 + _ticks:
		get_root().get_texture().get_image().save_png(_out)
		quit()
	return false
