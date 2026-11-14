extends SceneTree
## Screenshots of the siege's screens (Battles step 1, B6 and the final art B4). Needs a display (not --headless):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --script res://tools/battle_shots.gd -- <mode> out.png [race=orc] [attack=<territory>] [outpost=<fort 0-5>] [territory=<id>] [ticks=N] [gate=40] [at=x,y] [walls=N] [tower=N]
## Modes:
##   marshal   the Marshal's page over the courtyard's dark
##   stop      the Marshal at his stop in the courtyard (his map table, banner and horn), the character at it
##   field     the field at the start, the camera on the character
##   siege     a siege played for `ticks` frames (150, six siege ticks each), the field with its HUD
##   mid       mid siege: `ticks` frames (500) played, the gate's strength set to `gate` percent (view only, for the shot),
##             the camera on the gate with the allies before it [at=x,y]
##   pointer   mid siege with the camera out on the field (`at`, default 0,0): the gate is off screen, the pointer shows
##   wheel     the order wheel open over the character, Push lit
##   summary   wins a siege and shoots the courtyard with the loot summary on it

## outpost=<fort>: the defence of a territory (docs/design/battles.md, Defending a territory) at that Fort level, on
## `territory` (6, a barrowfields farm) against `race` raiders; with `mid` the camera is on the gate mid raid.
const Battle := preload("res://scripts/game/battle.gd")
const Courtyard := preload("res://scripts/game/courtyard.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const ArenaView := preload("res://scripts/game/arena_view.gd")
const ROSTER := "user://battle_shots_roster.json"
const ACCOUNT := "user://battle_shots_account.json"
const SIEGE_TICKS := 900
## Siege ticks played for each frame drawn while getting to the shot (`ticks` counts frames).
const TICKS_PER_FRAME := 6
## Where the character stands for the `stop` shot, beside the Marshal's table (courtyard pixels).
const STOP_SIDE := Vector2i(350, 2)

var _mode := "marshal"
var _out := "battle.png"
var _args := {}
var _ticks := SIEGE_TICKS
var _scene: Node
var _frames := 0


func _initialize() -> void:
	var user := OS.get_cmdline_user_args()
	_mode = user[0] if user.size() > 0 else _mode
	_out = user[1] if user.size() > 1 else _out
	for a in user.slice(2):
		var kv: PackedStringArray = a.split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_ticks = int(_args.get("ticks", str({"mid": 500, "pointer": 400, "field": 3, "wheel": 60}.get(_mode, SIEGE_TICKS / TICKS_PER_FRAME))))
	DisplayServer.window_set_size(Vector2i(maxi(int(OS.get_environment("KF_W")), 1280), maxi(int(OS.get_environment("KF_H")), 720)))
	get_root().size = Vector2i(maxi(int(OS.get_environment("KF_W")), 1280), maxi(int(OS.get_environment("KF_H")), 720))
	Marshal.force_on = true
	AutoSettings.mark_asked()
	KingdomTour.mark_offered()
	var hero := CharacterSheet.new()
	hero.start_as(load("res://data/archetypes/barbarian.tres"))
	hero.name = "Ivo"
	hero.level = 12
	var roster := CharacterRoster.new(ROSTER)
	roster.slots[0] = hero
	roster.save()
	var account := AccountChest.new()
	account.realm.treasury = 640
	account.realm.army = {"grunt": 9, "archer": 3, "champion": 2, "elite": 1}
	account.realm.siege_open = 3
	# walls=N tower=N: the castle's building levels (the wall, gate and towers by level).
	account.realm.buildings[&"walls"] = int(_args.get("walls", "0"))
	account.realm.buildings[&"watchtower"] = int(_args.get("tower", "0"))
	AccountStore.save(account, ACCOUNT)
	Screen.courtyard_slot = 0
	Battle.roster_path = ROSTER
	Battle.account_path = ACCOUNT
	Courtyard.roster_path = ROSTER
	BattleSetup.reset()
	BattleSetup.seed_value = 7
	BattleSetup.race = StringName(_args.get("race", "orc"))
	if _mode == "marshal":
		var back := ColorRect.new()
		back.color = Color(0.08, 0.07, 0.06)
		back.set_anchors_preset(Control.PRESET_FULL_RECT)
		get_root().add_child(back)
		var page := Marshal.new()
		page.account_path = ACCOUNT
		get_root().add_child(page)
		page.open(hero)
		_scene = page
	elif _mode == "stop":
		Courtyard.arrive_at = &"marshal"
		_scene = load("res://scenes/courtyard.tscn").instantiate()
		get_root().add_child(_scene)
	elif _mode in ["siege", "field", "mid", "pointer", "wheel"]:
		BattleSetup.threat = 2
		if _args.has("attack"):
			# An attack siege on a territory of the realm map (docs/design/realm.md): attack=<territory id>.
			var realm_cfg: RealmConfig = load("res://data/kingdom/realm_config.tres")
			BattleSetup.mode = BattleRunner.MODE_ATTACK
			BattleSetup.defender = realm_cfg.defender_kit(int(_args.attack))
			if _args.has("race"):
				BattleSetup.defender["race"] = str(_args.race)
			BattleSetup.threat = int(BattleSetup.defender.get("threat", 1))
		if _args.has("outpost"):
			var kit := {"territory": int(_args.get("territory", "6")), "threat": 3, "race": str(_args.get("race", "orc")), "level": 14,
				"soldiers": 24, "fort": int(_args.outpost), "garrison": 6, "governor": ""}
			BattleSetup.outpost = kit
			BattleSetup.threat = 3
			BattleSetup.race = StringName(kit.race)
		_scene = load("res://scenes/battle.tscn").instantiate()
		get_root().add_child(_scene)
	else:
		BattleSetup.threat = 1
		_scene = load("res://scenes/battle.tscn").instantiate()
		get_root().add_child(_scene)


func _process(_delta: float) -> bool:
	_frames += 1
	if _mode in ["siege", "field", "mid", "pointer", "wheel"]:
		if _frames < _ticks:
			# Several ticks a frame, so a long siege is quick to shoot.
			for k in TICKS_PER_FRAME:
				_scene._physics_process(0.0)
				# The character stays up for the picture (nobody plays it here): the dev panel's refill.
				if _scene.sim != null and _scene.outcome == "":
					DevTools.refill(_scene.sim, 0)
			return false
		if _frames == _ticks:
			_frame_shot()
		if _frames == _ticks + 5:
			_save()
		return false
	if _mode == "stop":
		if _frames == 30:
			# The character steps to the table's side so the Marshal and his map are in view (still within reach).
			_scene.sim.fighters[0].pos = STOP_SIDE * CombatSim.UNITS_PER_PX
		if _frames == 90:
			_save()
		return false
	if _mode == "summary":
		if _frames == 30:
			_scene.run.won = true
			_scene._physics_process(0.0)
		if _frames == 40:
			_scene.free()
			_scene = load("res://scenes/courtyard.tscn").instantiate()
			get_root().add_child(_scene)
		if _frames == 120:
			_save()
		return false
	if _frames == 20:
		_save()
	return false


## Sets up the moment the shot shows (view only: the gate's strength for the picture, the camera, the wheel).
func _frame_shot() -> void:
	var run: BattleRunner = _scene.run
	var view: ArenaView = _scene.view
	match _mode:
		"mid":
			run.gate_milli = run.gate_max * 10 * int(_args.get("gate", "40"))
			var at: PackedStringArray = _args.get("at", "0,%d" % (run.config.gate_y_px + 150)).split(",")
			view.center_on(Vector2i(int(at[0]), int(at[1])) * CombatSim.UNITS_PER_PX)
		"pointer":
			run.gate_milli = run.gate_max * 10 * int(_args.get("gate", "62"))
			var at: PackedStringArray = _args.get("at", "0,0").split(",")
			view.center_on(Vector2i(int(at[0]), int(at[1])) * CombatSim.UNITS_PER_PX)
		"wheel":
			_scene.wheel.open = true
			_scene.wheel.highlight = BattleConfig.ORDER_PUSH
	# Hold the moment: the scene's own ticks would move the camera back and close the wheel before the picture.
	_scene.process_mode = Node.PROCESS_MODE_DISABLED
	_scene._overlay.queue_redraw()
	view.queue_redraw()


func _save() -> void:
	get_root().get_texture().get_image().save_png(_out)
	quit()
