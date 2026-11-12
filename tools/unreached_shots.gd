extends SceneTree
## Shots of the menus that only exist inside a running scene (round 7, M3): the Survivor
## level cards and pause menu, the Duel Pit menu, the dungeon pause menu, the open world's
## Quartermaster and bounty board. Needs a window (not --headless); on a phone run it with
## `--resolution 844x390` in an xvfb screen of that size:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##     --script res://tools/unreached_shots.gd -- <survivor_cards|survivor_pause|duel_pit|dungeon_pause|quartermaster|board> out.png

const Survivors := preload("res://scripts/game/survivors.gd")
const Dungeon := preload("res://scripts/game/dungeon.gd")
const DuelPit := preload("res://scripts/game/duel_pit.gd")
const WorldScene := preload("res://scripts/game/world.gd")
const Screen := preload("res://scripts/game/characters_screen.gd")
const SAVE := "user://unreached_roster.json"
const ACCOUNT := "user://unreached_account.json"

var _case := "survivor_cards"
var _out := "shot.png"
var _scene: Node
var _frames := 0
var _at := 40


func _initialize() -> void:
	var user := OS.get_cmdline_user_args()
	_case = user[0] if user.size() > 0 else _case
	_out = user[1] if user.size() > 1 else _out
	var roster := CharacterRoster.new(SAVE)
	roster.slots[0] = SurvivorCards.sample_character(&"barbarian", 6)
	roster.save()
	Screen.courtyard_slot = 0
	AutoSettings.mark_asked()
	match _case:
		"survivor_cards", "survivor_pause":
			Survivors.roster_path = SAVE
			Survivors.account_path = ACCOUNT
			_scene = load("res://scenes/survivors.tscn").instantiate()
			_at = 150
		"duel_pit":
			DuelPit.roster_path = SAVE
			_scene = load("res://scenes/duel_pit.tscn").instantiate()
		"dungeon_pause":
			Dungeon.roster_path = SAVE
			Dungeon.account_path = ACCOUNT
			var theme: DungeonTheme = load("res://data/dungeons/themes/crypt.tres")
			var party: Array[Dictionary] = [{"name": "Ivo", "level": 6}]
			DungeonRun.current = DungeonRun.new(theme, 3, 7, party)
			_scene = load("res://scenes/dungeon.tscn").instantiate()
		"quartermaster", "board":
			WorldScene.roster_path = SAVE
			WorldScene.account_path = ACCOUNT
			WorldRun.current = WorldRun.new(WorldRun.REGIONS[0], 7, WorldRun.REGIONS[0].levels.x + 2)
			_scene = load("res://scenes/world.tscn").instantiate()
	get_root().add_child(_scene)


func _process(_delta: float) -> bool:
	_frames += 1
	match _case:
		"survivor_cards":
			if _frames == 120:
				_scene.run.run_level += 1
				_scene.run.levels_waiting += 1
		"survivor_pause":
			if _frames == 60:
				_scene._toggle_pause()
		"dungeon_pause":
			if _frames == 20:
				_scene.menu.open()
		"quartermaster":
			if _frames == 3:
				var f: FighterState = _scene.sim.fighters[0]
				f.pos = _scene.map.quartermaster * CombatSim.UNITS_PER_PX
				f.health_milli = maxi(f.health_milli / 3, 1000)
				_scene.view.center_on(f.pos)
			if _frames == 10:
				_scene._open_quartermaster()
		"board":
			if _frames == 3:
				var f: FighterState = _scene.sim.fighters[0]
				f.pos = (_scene.map.outpost + Vector2i(0, -40)) * CombatSim.UNITS_PER_PX
				_scene.view.center_on(f.pos)
			if _frames == 10:
				_scene._board()
	var at := _at if _case != "survivor_pause" else 90
	if _frames == at:
		RenderingServer.force_draw(false)
		get_root().get_texture().get_image().save_png(_out)
		print("saved ", _out)
		quit()
	return false
