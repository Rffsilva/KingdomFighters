extends Node2D
## A dungeon run (Kingdom mode): the map the Gatekeeper's DungeonRun made,
## played in the combat sim by a DungeonRunner. The whole fight kit works.
## Locked rooms shut their doors until their monsters are dead, spikes hurt,
## and the gold the mini-bosses drop is shared by the party and kept if the
## dungeon is cleared (the chest room's monsters dead). Esc opens the menu
## (Resume, Controls, Leave the dungeon); after a clear or a defeat, Use goes
## back up to the gate hall. Solo for now: the camera follows the character
## and scrolls both ways (ArenaView.scroll_vertical).
## Not built yet: gates, levers and plates, opening the chests, rewards
## beyond gold, Online co-op and the minimap.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const COURTYARD := "res://scenes/courtyard.tscn"
const ArenaView := preload("res://scripts/game/arena_view.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const CharactersScreen := preload("res://scripts/game/characters_screen.gd")
const CourtyardMenu := preload("res://scripts/game/courtyard_menu.gd")
const DungeonPainter := preload("res://scripts/game/dungeon_painter.gd")
const CourtyardScene := preload("res://scripts/game/courtyard.gd")
const CAMERA_FOLLOW := 0.15
const MESSAGE_TICKS := 150
## Ticks after the end before Use leaves (the fight's last button mustn't).
const END_DELAY_TICKS := 90
## Where the characters are saved (tests use their own file).
static var roster_path := CharacterRoster.SAVE_PATH
static var account_path := AccountStore.SAVE_PATH

var run: DungeonRun
var map: DungeonMap
var sim: CombatSim
var runner: DungeonRunner
var view: ArenaView
var painter: DungeonPainter
var bindings := InputBindings.new()
var touch: TouchControls
var menu: CourtyardMenu
var character: CharacterSheet
var message := ""
var message_ticks := 0
## "", "cleared" or "fell".
var outcome := ""
var outcome_ticks := 0
## The gold the clear put in the account.
var banked := 0
var _overlay := Node2D.new()
var _font: Font
var _title_font: Font


func _ready() -> void:
	Engine.physics_ticks_per_second = CombatSim.TICKS_PER_SECOND
	TouchControls.fit_screen(get_tree().root)
	get_tree().root.size_changed.connect(func(): TouchControls.fit_screen(get_tree().root))
	InputBindings.add_gamepad_ui_buttons()
	bindings.load_saved()
	_font = ThemeDB.fallback_font
	_title_font = STYLE.title_font if STYLE.title_font else _font
	run = DungeonRun.current
	var roster := CharacterRoster.new(roster_path)
	roster.load_saved()
	var slot := CharactersScreen.courtyard_slot
	character = roster.slots[slot] if slot >= 0 and slot < roster.slots.size() else null
	if run == null or character == null:
		_go_up.call_deferred()
		return
	SoundPlayer.music(&"battle")
	view = ArenaView.new()
	view.bindings = bindings
	view.show_hitboxes = false
	view.plain_hud = true
	view.show_opponent = false
	view.overhead_bars = true
	view.scroll_vertical = true
	add_child(view)
	_overlay.draw.connect(_draw_overlay)
	view.add_child(_overlay)
	touch = TouchControls.new()
	touch.bindings = bindings
	touch.menu_pressed.connect(_back)
	add_child(touch)
	menu = CourtyardMenu.new(bindings, "Leave the dungeon", true)
	menu.closed.connect(_on_menu_closed)
	menu.leave_pressed.connect(_go_up)
	add_child(menu)
	build()


## The sim, the runner and the view for the run.
func build() -> void:
	map = run.make_map()
	var config: SimConfig = CONFIG.duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_size_px().x
	config.arena_half_height = map.half_size_px().y
	sim = CombatSim.new(config, run.seed_value)
	var player := character.to_preset(CATALOG.presets, BASE)
	# A fallen character stays down: the run is over.
	player.refill_on_ko = false
	var index := sim.add_fighter(player, map.tile_to_px(map.start_tiles[0]), 2)
	var players: Array[int] = [index]
	runner = DungeonRunner.new(map, run.theme, sim, players)
	view.sim = sim
	view.bounds = Rect2i(map.origin_px(), map.size * map.tile_size)
	painter = DungeonPainter.new(map, STYLE, view, sim, run.theme.id)
	view.live_floor = painter.draw_floor
	view.props = painter.props()
	view.center_on(sim.fighters[0].pos)
	touch.sim = sim
	view.clear_popups()
	_say("%s, level %d. Reach the chest room." % [run.theme.name, run.level])


func _physics_process(_delta: float) -> void:
	if sim == null:
		return
	var state := bindings.poll()
	if outcome != "":
		outcome_ticks += 1
		var use: bool = state.light_attack.pressed or Input.is_action_just_pressed("ui_accept")
		if use and outcome_ticks > END_DELAY_TICKS:
			_go_up()
			return
	runner.step()
	sim.step([bindings.sim_input(state)] as Array[SimInput])
	_read_events()
	view.on_step(sim.events)
	view.center_on(sim.fighters[0].pos, CAMERA_FOLLOW)
	if message_ticks > 0:
		message_ticks -= 1
	if outcome == "":
		if runner.finished:
			_finish("cleared")
		elif runner.failed:
			_finish("fell")
	_overlay.queue_redraw()


func _read_events() -> void:
	for e in runner.events:
		match e.type:
			&"room_locked":
				_say("The doors shut behind you.")
			&"room_cleared":
				_say("The doors open.")
			&"ambush":
				_say("An ambush!")


func _finish(result: String) -> void:
	outcome = result
	outcome_ticks = 0
	if result == "cleared":
		banked = sim.gold
		if banked > 0:
			var account := AccountStore.load_saved(account_path)
			account.gold += banked
			AccountStore.save(account, account_path)
		view.banner = "Dungeon cleared"
	else:
		view.banner = "You fell"


## Back up to the gate hall.
func _go_up() -> void:
	get_tree().paused = false
	CourtyardScene.arrive_at = &"hall"
	get_tree().change_scene_to_file(COURTYARD)


func _say(text: String) -> void:
	message = text
	message_ticks = MESSAGE_TICKS


func _input(event: InputEvent) -> void:
	if ((event is InputEventKey and event.pressed and not event.echo
			and event.physical_keycode == KEY_ESCAPE)
			or (event is InputEventJoypadButton and event.pressed
			and event.button_index == JOY_BUTTON_START)):
		get_viewport().set_input_as_handled()
		_back()


func _back() -> void:
	if menu != null and not menu.is_open():
		touch.release_all()
		touch.visible = false
		menu.open()


func _on_menu_closed() -> void:
	bindings.poll()
	touch.visible = touch.wants_visible()


func _draw_overlay() -> void:
	if sim == null:
		return
	_overlay.draw_string(_font, Vector2(1010, 40), "%s   Level %d" % [run.theme.name, run.level],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 18, STYLE.grace)
	_overlay.draw_string(_font, Vector2(1010, 62), "Monsters level %d   seed %d" % [run.monster_level, run.seed_value],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(STYLE.bone, 0.75))
	if outcome != "":
		var text := "Gold kept: %d" % banked if outcome == "cleared" else "Gold lost: %d" % sim.gold
		_bubble(Vector2(640, 420), text, STYLE.grace)
		if outcome_ticks > END_DELAY_TICKS:
			_bubble(Vector2(640, 470), "Use: back up to the gate hall", STYLE.bone)
	if message_ticks > 0:
		var alpha := clampf(message_ticks / 30.0, 0.0, 1.0)
		_bubble(Vector2(640, 250), message, Color(STYLE.grace, alpha), alpha)


func _bubble(center: Vector2, text: String, color: Color, alpha := 1.0) -> void:
	var size := 18
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var rect := Rect2(center - Vector2(width / 2.0 + 14, 22), Vector2(width + 28, 34))
	_overlay.draw_rect(rect, Color(STYLE.ink, 0.85 * alpha))
	_overlay.draw_rect(rect, Color(STYLE.grace_dark, alpha), false, 2.0)
	_overlay.draw_string(_font, rect.position + Vector2(14, 23), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
