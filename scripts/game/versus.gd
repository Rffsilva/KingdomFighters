extends Node2D
## Versus: a 1 vs 1 match. Side select, then character select (the presets,
## then the characters made on the Characters screen),
## then the fight. Each side is played by its own controller, or by the AI
## when no controller took it. A match is played in rounds: a KO wins the
## round, and the first side to the round wins picked on side select takes
## the match (Rematch, Character select or Main menu). Each side's Super gauge
## carries over from one round to the next. Esc, the gamepad's Menu button or the touch Menu
## button pauses.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
## The base fighter every side starts from; the preset dresses it.
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
## How the AI plays a side nobody took: the Brigand's habits, but it never
## loses interest in its opponent (aggro range wider than the arena).
const AI_PROFILE: AiProfile = preload("res://data/ai/versus.tres")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const ArenaView := preload("res://scripts/game/arena_view.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const VersusSelect := preload("res://scripts/game/versus_select.gd")
const MAIN_MENU := "res://scenes/main_menu.tscn"
## Where each side starts, and which way it faces.
const START_POS := [Vector2i(-120, 0), Vector2i(120, 0)]
const START_FACING := [0, 4]
## Ticks between the KO and the next round, or the end-of-match menu.
const END_DELAY := 120

## The controller that started Versus (set by the main menu). It picks the
## AI sides' fighters and leads the menus.
static var main_controller := InputBindings.KEYBOARD_CONTROLLER

var setup: VersusSetup
## The archetype presets, then the saved characters (CharacterRoster.playable).
var presets: Array[FighterStats] = []
var sim: CombatSim
var view: ArenaView
var touch: TouchControls
var select: VersusSelect
## Per side: the bindings of its controller, or null for the AI.
var side_bindings: Array[InputBindings] = [null, null]
var _fighting := false
## Ticks since the round was decided, or -1 while it's on.
var _over_ticks := -1
## Per side: rounds won this match. And the round being played (from 1).
var wins: Array[int] = [0, 0]
var round_number := 1

var _menu: CanvasLayer
var _menu_title: Label
var _menu_lesson: Label
var _resume: Button
var _rematch: Button
var _menu_main: VBoxContainer
var _menu_info: VBoxContainer
var _menu_info_page: CharacterPage
var _menu_settings: VBoxContainer
var _settings: SettingsPage
var _saved_bindings: InputBindings


func _ready() -> void:
	# The pause menu keeps working while the tree is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.physics_ticks_per_second = CombatSim.TICKS_PER_SECOND
	_fit_screen()
	get_tree().root.size_changed.connect(_fit_screen)
	InputBindings.add_gamepad_ui_buttons()
	var saved := InputBindings.new()
	saved.load_saved()
	_saved_bindings = saved
	presets.assign(CATALOG.presets)
	# The saved characters, as CharacterRoster.playable makes them, with their
	# archetypes for the picker's badges.
	var archetypes: Array[StringName] = []
	var roster := CharacterRoster.new()
	roster.load_saved()
	for c in roster.slots:
		if c:
			presets.append(c.to_preset(CATALOG.presets, PLAYER))
			archetypes.append(c.archetype)
	setup = VersusSetup.new(main_controller, presets.size(), saved.gamepad_preset)
	view = ArenaView.new()
	view.light_scene(ArenaView.ARENA_AMBIENT)
	view.show_hitboxes = false
	add_child(view)
	touch = TouchControls.new()
	touch.process_mode = Node.PROCESS_MODE_PAUSABLE
	touch.bindings = InputBindings.new()
	touch.menu_pressed.connect(_open_menu)
	add_child(touch)
	touch.visible = false
	select = VersusSelect.new()
	select.setup = setup
	select.presets = presets
	select.character_archetypes = archetypes
	select.finished.connect(_start_fight)
	SoundPlayer.music(&"title")
	select.cancelled.connect(_to_main_menu)
	add_child(select)
	_build_menu()


func _fit_screen() -> void:
	TouchControls.fit_screen(get_tree().root)


## Puts a preset's weapons, armor, stats and Skills on a fighter.
static func dress(f: FighterStats, p: FighterStats) -> void:
	f.display_name = p.display_name
	f.appearance = p.appearance
	f.weapon = WeaponPicks.baked(p.weapon, p.ender_pick, p.unique_pick)
	f.off_hand = p.off_hand
	f.helm = p.helm
	f.gloves = p.gloves
	f.chest = p.chest
	f.pants = p.pants
	f.specials = p.specials.duplicate()
	f.supers = p.supers.duplicate()
	f.level = p.level
	for key in [&"strength", &"intelligence", &"dexterity", &"spirit", &"speed",
			&"carry_weight", &"vitality"]:
		f.set(key, p.get(key))
	f.learned_specials = p.learned_specials.duplicate()
	f.learned_supers = p.learned_supers.duplicate()


## Starts a match with the sides and fighters picked.
func _start_fight() -> void:
	# The match's lesson (RunCoach) follows the first side, when a person plays it.
	view.coach.reset()
	view.coach.enabled = true
	wins = [0, 0]
	round_number = 1
	_start_round([0, 0])


## Starts a round, each side's Super gauge at `gauges` (milli).
func _start_round(gauges: Array) -> void:
	select.visible = false
	SoundPlayer.music(&"battle")
	SoundPlayer.sfx(&"jingle_fight")
	# A new seed each match: the AI plays differently, but the match itself
	# stays deterministic.
	sim = CombatSim.new(CONFIG, randi())
	var names: Array[String] = []
	touch.visible = false
	for side in VersusSetup.SIDES:
		var stats: FighterStats = PLAYER.duplicate()
		dress(stats, presets[setup.pick[side]])
		stats.refill_on_ko = false
		var c := setup.controller_on(side)
		if c == VersusSetup.NOBODY:
			stats.ai = AI_PROFILE
			side_bindings[side] = null
		else:
			var b := InputBindings.new()
			b.controller = c
			b.load_saved()
			b.set_gamepad_preset(setup.controls[side])
			# Inputs still held from the menu don't count as presses.
			b.poll()
			side_bindings[side] = b
			if c == InputBindings.KEYBOARD_CONTROLLER:
				touch.bindings = b
				touch.fighter = side
				touch.visible = touch.wants_visible()
		sim.add_fighter(stats, START_POS[side], START_FACING[side])
		sim.fighters[side].super_milli = mini(gauges[side], sim.super_max_milli())
		names.append("P%d  %s%s" % [side + 1, stats.display_name, "  (AI)" if c == VersusSetup.NOBODY else ""])
	view.sim = sim
	view.versus_names = names
	view.side_bindings = side_bindings
	view.round_wins = wins
	view.rounds_to_win = setup.rounds_to_win
	view.round_number = round_number
	view.banner = ""
	view.clear_popups()
	touch.sim = sim
	_over_ticks = -1
	_fighting = true


func _physics_process(_delta: float) -> void:
	if not _fighting or get_tree().paused:
		return
	var inputs: Array[SimInput] = []
	for b in side_bindings:
		inputs.append(b.sim_input(b.poll()) if b else null)
	sim.step(inputs)
	view.on_step(sim.events)
	_check_ko()


## A KO ends the round: the banner shows who won it (a double KO is a draw,
## won by nobody). Then the next round starts, or the end-of-match menu
## opens once a side has the round wins it needs.
func _check_ko() -> void:
	if _over_ticks >= 0:
		_over_ticks += 1
		if _over_ticks == END_DELAY:
			if match_winner() != -1:
				_open_menu()
			else:
				round_number += 1
				_start_round(sim.fighters.map(func(f): return f.super_milli))
		return
	var down := sim.fighters.map(func(f): return f.status == FighterState.Status.KO)
	if not down.has(true):
		return
	_over_ticks = 0
	if not down.has(false):
		view.banner = "Draw"
		return
	var winner := 1 if down[0] else 0
	wins[winner] += 1
	if match_winner() != -1:
		view.banner = "P%d wins  %d - %d" % [winner + 1, wins[0], wins[1]]
		SoundPlayer.sfx(&"jingle_victory")
	else:
		view.banner = "P%d wins round %d" % [winner + 1, round_number]
		SoundPlayer.sfx(&"jingle_round_win")
	var player := SoundPlayer.instance()
	if player:
		player.duck_music(3.0)


## The side that has won the match, or -1 while it's on.
func match_winner() -> int:
	for side in VersusSetup.SIDES:
		if wins[side] >= setup.rounds_to_win:
			return side
	return -1


func _input(event: InputEvent) -> void:
	if not _fighting:
		return
	var toggle: bool = (event is InputEventKey and event.pressed and not event.echo
			and event.physical_keycode == KEY_ESCAPE)
	toggle = toggle or (event is InputEventJoypadButton and event.pressed
			and event.button_index == JOY_BUTTON_START)
	var back: bool = _menu.visible and event.is_action_pressed("ui_cancel")
	if (toggle or back) and _menu.visible and not _menu_main.visible:
		# Inside Character or Settings, Back returns to the menu first.
		if not _settings.is_capturing():
			_show_menu_page(null)
			get_viewport().set_input_as_handled()
		return
	if toggle or back:
		if _menu.visible:
			if match_winner() == -1:
				_close_menu()
		else:
			_open_menu()
		get_viewport().set_input_as_handled()


# --- The pause and end-of-match menu ---

func _build_menu() -> void:
	_menu = CanvasLayer.new()
	_menu.layer = 10
	add_child(_menu)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UiTheme.build(STYLE)
	_menu.add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	MenuHints.attach(root, [MenuHints.MOVE, MenuHints.SELECT, MenuHints.BACK])
	var box := PanelContainer.new()
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	_menu_title = Label.new()
	_menu_title.theme_type_variation = &"TitleLabel"
	_menu_title.add_theme_font_size_override("font_size", 32)
	_menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_menu_title)
	_menu_lesson = Label.new()
	_menu_lesson.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_menu_lesson.custom_minimum_size = Vector2(520, 0)
	_menu_lesson.add_theme_font_size_override("font_size", 16)
	_menu_lesson.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu_lesson.visible = false
	column.add_child(_menu_lesson)
	_menu_main = VBoxContainer.new()
	_menu_main.add_theme_constant_override("separation", 12)
	column.add_child(_menu_main)
	_resume = _menu_button(_menu_main, "Resume", _close_menu)
	_rematch = _menu_button(_menu_main, "Rematch", func():
		_close_menu()
		_start_fight())
	_menu_button(_menu_main, "Character", func():
		_fill_character_page()
		_show_menu_page(_menu_info))
	_menu_button(_menu_main, "Settings", func():
		_settings.refresh()
		_show_menu_page(_menu_settings))
	_menu_button(_menu_main, "Character select", func():
		_close_menu()
		_fighting = false
		view.sim = null
		touch.visible = false
		setup.unlock_all()
		select.show_characters())
	_menu_button(_menu_main, "Main menu", _to_main_menu)
	BuildInfo.add_label(_menu_main)
	_menu_info = VBoxContainer.new()
	_menu_info.add_theme_constant_override("separation", 12)
	column.add_child(_menu_info)
	_menu_info_page = CharacterPage.new()
	_menu_info_page.custom_minimum_size = Vector2(640, 380)
	_menu_info.add_child(_menu_info_page)
	_menu_button(_menu_info, UiTheme.back_text(), func(): _show_menu_page(null))
	_menu_settings = VBoxContainer.new()
	_menu_settings.add_theme_constant_override("separation", 12)
	column.add_child(_menu_settings)
	_settings = SettingsPage.new(_saved_bindings)
	_settings.custom_minimum_size = Vector2(700, 460)
	_menu_settings.add_child(_settings)
	_menu_button(_menu_settings, UiTheme.back_text(), func(): _show_menu_page(null))
	_show_menu_page(null)
	_menu.visible = false


func _menu_button(column: VBoxContainer, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(320, 48)
	b.pressed.connect(on_press)
	column.add_child(b)
	return b


## Shows one of the menu's pages (Character or Settings), or the main buttons
## with null.
func _show_menu_page(page: Control) -> void:
	_menu_main.visible = page == null
	_menu_info.visible = page == _menu_info
	_menu_settings.visible = page == _menu_settings
	if page == null:
		(_rematch if match_winner() != -1 else _resume).grab_focus()
	else:
		page.get_child(page.get_child_count() - 1).grab_focus()


## Both fighters on the Character page, a button each.
func _fill_character_page() -> void:
	if sim == null:
		return
	var list: Array[FighterState] = []
	list.assign(sim.fighters)
	var names := PackedStringArray()
	for side in sim.fighters.size():
		names.append(view.versus_names[side] if side < view.versus_names.size() else "Fighter %d" % (side + 1))
	_menu_info_page.show_fighters(sim, list, names)


## Pauses. Once the match is won it's the end-of-match menu: no Resume.
func _open_menu() -> void:
	var over := match_winner() != -1
	_menu_title.text = view.banner if over else "Paused"
	_menu_lesson.text = ""
	if over and ViewSettings.hints_enabled() and setup.controller_on(0) != VersusSetup.NOBODY:
		var lesson := view.coach.lesson()
		if lesson != "":
			_menu_lesson.text = "Lesson for P1: " + lesson
	_menu_lesson.visible = _menu_lesson.text != ""
	_show_menu_page(null)
	_resume.visible = not over
	_menu.visible = true
	get_tree().paused = true
	touch.release_all()
	touch.visible = false
	(_rematch if over else _resume).grab_focus()


func _close_menu() -> void:
	_menu.visible = false
	get_tree().paused = false
	for b in side_bindings:
		if b:
			# Inputs still held from the menu don't count as presses.
			b.poll()
	if _fighting and side_bindings.has(touch.bindings):
		touch.visible = touch.wants_visible()


func _to_main_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU)
