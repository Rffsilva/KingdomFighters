extends Node2D
## The tutorial: lessons that teach every combat mechanic, one step at a
## time (data/tutorial/course.tres). Each step tells the player what to do,
## naming the buttons of the device they're using, and moves on once it's
## done (TutorialRunner checks). "Show me" (the View button, Backspace, or
## the touch Show me button) plays the step's demo: the step starts over and
## the game presses the buttons, lighting them up, then hands control back.
## A player stuck on a step gets the demo once by itself.
## Each step opens on a card that pauses the game: what the technique is,
## what it's for and what to do. Enter, the gamepad's A or the card's Start
## button (touch) starts the step; Show me plays its demo from the card.
## Esc, the gamepad's Menu button or the touch Menu button opens the tutorial
## menu (lessons, restart, skip, main menu). Finished lessons are saved.

const COURSE: TutorialCourse = preload("res://data/tutorial/course.tres")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const ArenaView := preload("res://scripts/game/arena_view.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const TutorialMenu := preload("res://scripts/game/tutorial_menu.gd")
const MAIN_MENU := "res://scenes/main_menu.tscn"
## The icons on a step's card: their size and the gap between them, in pixels.
const CARD_ICON := 56
const CARD_ICON_GAP := 10
const SAVE_PATH := "user://tutorial.cfg"
## Where progress is kept (tests point it elsewhere).
static var save_path := SAVE_PATH
const COURTYARD := "res://scenes/courtyard.tscn"
const ONLINE := "res://scenes/online.tscn"

## The one level to play (a LessonData.Level), or -1 for all three in order.
## The courtyard's Helper sets it to teach one level on its own; it is used
## once, when the scene opens. A single level ends back in the courtyard.
static var only_level := -1

## The First fight that plays by itself after a device's first character (see `first_fight_due`): set by the
## Kingdom screen with `only_level` 0, used once. The cards show Skip, and leaving goes to the courtyard the
## player was heading to, not to the Helper.
static var first_fight := false
## The key in SAVE_PATH that says the First fight was offered on this device.
const OFFERED_KEY := "first_fight_offered"


## Whether the First fight should play now: the first character a roster ever held was just made
## (`just_made_first`), it was not offered on this device before, and level 0 is not finished.
static func first_fight_due(just_made_first: bool) -> bool:
	if not just_made_first:
		return false
	var cfg := ConfigFile.new()
	if cfg.load(save_path) == OK and cfg.get_value("tutorial", OFFERED_KEY, false):
		return false
	var p := saved_level_progress(0)
	return p.x < p.y


## Notes that the First fight was offered, so it never comes twice on this device.
static func mark_first_fight_offered() -> void:
	var cfg := ConfigFile.new()
	cfg.load(save_path)
	cfg.set_value("tutorial", OFFERED_KEY, true)
	cfg.save(save_path)

## Ticks on a step before its demo plays by itself (once per step).
const AUTO_DEMO_TICKS := 1200
## Ticks the cheer shows after a step, and after a lesson, before moving on.
const STEP_PAUSE := 60
const LESSON_PAUSE := 120
## Ticks a demo goes on after its step is done (or its track ends).
const DEMO_TAIL := 80
## Ticks the card stays up before a confirm counts, so a button still being
## mashed from the last step doesn't skip it.
const CARD_MIN_TICKS := 20
## Ticks a demo's button stays lit after it's pressed.
const PRESS_LIT := 20
## The buttons a demo can press, in the order they're listed while lit.
const DEMO_BUTTONS := ["normal", "unique", "dodge", "special_1", "special_2", "special_3", "super"]
const BUTTON_LABELS := {
	"normal": "Combo", "unique": "Unique", "dodge": "Dodge",
	"special_1": "Special 1", "special_2": "Special 2", "special_3": "Special 3", "super": "Super",
}

## CARD: the game is paused on the step's card until the player confirms.
## LEVEL_END: the same card after a level's last lesson: Continue or Replay.
enum Phase { CARD, PLAY, DEMO, CHEER, LEVEL_END }
## The device the prompts name buttons for: the last one used.
enum Device { KEYBOARD, GAMEPAD, TOUCH }

var bindings := InputBindings.new()
var runner: TutorialRunner
var view: ArenaView
var touch: TouchControls
var menu: TutorialMenu
var lesson_index := 0
## The level being played alone (see only_level), or -1.
var level_only := -1
var step_index := 0
var phase := Phase.PLAY
var device := Device.KEYBOARD
## Lesson files finished at least once.
var completed := {}

var _phase_ticks := 0
var _step_ticks := 0
var _auto_demo_played := false
var _demo_track := {}
var _demo_done_at := -1
## Button -> ticks it stays lit (demo).
var _lit := {}
var _cheer_lesson_done := false
## A confirm (Enter, A, the card's Start button) seen since the last tick.
var _confirm := false

var _markers: Node2D
var _header: Label
var _title: Label
var _instruction: RichTextLabel
var _progress: Label
var _show_me: Label
var _demo_bar: RichTextLabel
var _panel: Control
var _card: Control
var _card_header: Label
var _card_title: Label
var _card_icons: HBoxContainer
var _card_text: RichTextLabel
var _card_start: Button
## Playing the First fight that came by itself (Skip shows, leaving goes to the courtyard).
var _is_first_fight := false
var _card_show_me: Button
var _card_skip: Button


func _ready() -> void:
	SoundPlayer.music(&"training")
	Engine.physics_ticks_per_second = CombatSim.TICKS_PER_SECOND
	_fit_screen()
	get_tree().root.size_changed.connect(_fit_screen)
	bindings.load_saved()
	if DisplayServer.is_touchscreen_available():
		device = Device.TOUCH
	view = ArenaView.new()
	view.light_scene(ArenaView.ARENA_AMBIENT)
	view.bindings = bindings
	view.plain_hud = true
	view.show_hitboxes = false
	add_child(view)
	_markers = Node2D.new()
	_markers.draw.connect(_draw_markers)
	add_child(_markers)
	touch = TouchControls.new()
	touch.bindings = bindings
	touch.name_overrides = {"reset": "Show me"}
	touch.menu_pressed.connect(func(): menu.open())
	add_child(touch)
	_build_panel()
	menu = TutorialMenu.new()
	menu.tutorial = self
	add_child(menu)
	level_only = only_level
	only_level = -1
	_is_first_fight = first_fight and level_only == 0
	first_fight = false
	if _is_first_fight:
		mark_first_fight_offered()
	_load_progress()
	start_lesson(first_unfinished())


func _fit_screen() -> void:
	TouchControls.fit_screen(get_tree().root)


func lesson() -> LessonData:
	return COURSE.lessons[lesson_index]


func start_lesson(index: int) -> void:
	lesson_index = clampi(index, 0, COURSE.lessons.size() - 1)
	if level_only >= 0:
		lesson_index = clampi(lesson_index, COURSE.first_of(level_only), COURSE.last_of(level_only))
	# The final test is a real fight: its level-end card ends on RunCoach's lesson.
	view.coach.reset()
	view.coach.enabled = lesson().steps.back().goal == LessonStep.Goal.KO
	start_step(0)


## Starts step `index` of the lesson from its setup: on its card, the game
## paused until the player confirms, or (`with_card` false) with the player
## in control.
func start_step(index: int, with_card := true) -> void:
	step_index = index
	_new_runner()
	phase = Phase.CARD if with_card else Phase.PLAY
	_phase_ticks = 0
	_step_ticks = 0
	_confirm = false
	_auto_demo_played = false
	view.banner = ""
	_refresh_texts()


func _new_runner() -> void:
	runner = TutorialRunner.new(lesson(), step_index)
	view.sim = runner.sim
	touch.sim = runner.sim
	view.clear_popups()
	_lit.clear()
	touch.demo_actions.clear()


func has_demo() -> bool:
	return step_index < lesson().steps.size() and not lesson().steps[step_index].demo.is_empty()


## Plays the step's demo: the step starts over and its input track drives the
## player's fighter.
func play_demo() -> void:
	if not has_demo():
		return
	_new_runner()
	_demo_track = TutorialRunner.parse_track(lesson().steps[step_index].demo)
	_demo_done_at = -1
	_phase_ticks = 0
	phase = Phase.DEMO
	view.banner = ""
	_refresh_texts()


func _physics_process(_delta: float) -> void:
	var state := bindings.poll()
	match phase:
		Phase.CARD:
			# Paused: the sim doesn't step. This tick's poll swallows the
			# confirm press, so a confirm on A doesn't also dodge.
			_phase_ticks += 1
			if state.reset.pressed and has_demo():
				play_demo()
				return
			if _confirm and _phase_ticks > CARD_MIN_TICKS:
				_begin_play()
			_confirm = false
		Phase.LEVEL_END:
			_phase_ticks += 1
			if state.reset.pressed:
				start_lesson(COURSE.first_of(lesson().level))
				return
			if _confirm and _phase_ticks > CARD_MIN_TICKS:
				_continue_after_level()
			_confirm = false
		Phase.PLAY:
			if state.reset.pressed and has_demo():
				play_demo()
				return
			# The runner plays by hand whatever the Combat options say, apart from
			# a step that teaches them (`LessonStep.auto_flags`).
			var done := runner.step(bindings.sim_input(state))
			view.on_step(runner.sim.events)
			_step_ticks += 1
			if done:
				_cheer()
			elif _step_ticks >= AUTO_DEMO_TICKS and not _auto_demo_played and has_demo():
				_auto_demo_played = true
				play_demo()
		Phase.DEMO:
			var input: SimInput = _demo_track.get(_phase_ticks, SimInput.new())
			_light_up(input)
			if runner.step(input) and _demo_done_at < 0:
				_demo_done_at = _phase_ticks
			view.on_step(runner.sim.events)
			_phase_ticks += 1
			var end := TutorialRunner.track_length(_demo_track) + DEMO_TAIL
			if _demo_done_at >= 0:
				end = mini(end, _demo_done_at + DEMO_TAIL)
			# Show me again skips the rest of the demo.
			if _phase_ticks > end or state.reset.pressed:
				var auto := _auto_demo_played
				start_step(step_index, false)
				_auto_demo_played = auto
				view.banner = "Your turn"
				_phase_ticks = 0
		Phase.CHEER:
			runner.step(SimInput.new())
			view.on_step(runner.sim.events)
			_phase_ticks += 1
			if _phase_ticks >= (LESSON_PAUSE if _cheer_lesson_done else STEP_PAUSE):
				_after_cheer()
	# "Your turn" fades after a moment.
	if phase == Phase.PLAY and view.banner != "" and _step_ticks > 45:
		view.banner = ""
	_markers.queue_redraw()
	_update_progress()


## Leaves the card: the step starts.
func _begin_play() -> void:
	phase = Phase.PLAY
	_step_ticks = 0
	_refresh_texts()


func _cheer() -> void:
	_cheer_lesson_done = step_index + 1 >= lesson().steps.size()
	phase = Phase.CHEER
	_phase_ticks = 0
	if _cheer_lesson_done:
		completed[_lesson_key(lesson())] = true
		_save_progress()
		if lesson_index == COURSE.last_of(lesson().level):
			view.banner = "%s complete!" % TutorialCourse.LEVEL_NAMES[lesson().level]
		else:
			view.banner = "Lesson complete!"
	else:
		view.banner = "Nice!"
	_refresh_texts()


func _after_cheer() -> void:
	if not _cheer_lesson_done:
		start_step(step_index + 1)
	elif lesson_index == COURSE.last_of(lesson().level):
		phase = Phase.LEVEL_END
		_phase_ticks = 0
		_confirm = false
		view.banner = ""
		_refresh_texts()
	else:
		start_lesson(lesson_index + 1)


## Back to where the tutorial was opened from: the courtyard after a level
## taught by the Helper, else the main menu.
func leave() -> void:
	get_tree().paused = false
	if level_only >= 0 and not _is_first_fight:
		load("res://scripts/game/courtyard.gd").arrive_at = &"helper"
	# A First fight started on the way into a Kingdom goes back to that door.
	if _is_first_fight and OnlineMode.first_fight_back:
		OnlineMode.first_fight_back = false
		OnlineMode.skip_single = true
		get_tree().change_scene_to_file(ONLINE)
		return
	# A lesson taught from a server's room goes back into it.
	var room := OnlineMode.visit_return() if level_only >= 0 else ""
	get_tree().change_scene_to_file(room if room != "" else COURTYARD if level_only >= 0 else MAIN_MENU)


## Skip on the First fight's cards: straight to the courtyard.
func skip_first_fight() -> void:
	if _is_first_fight and (phase == Phase.CARD or phase == Phase.LEVEL_END):
		leave()


## Leaves the level's closing card: the next level's first lesson, or the
## main menu after the last one.
func _continue_after_level() -> void:
	if level_only >= 0:
		leave()
	elif lesson_index + 1 < COURSE.lessons.size():
		start_lesson(lesson_index + 1)
	else:
		get_tree().change_scene_to_file(MAIN_MENU)


## Lights the buttons a demo presses (and holds), on screen and on the touch
## buttons.
func _light_up(input: SimInput) -> void:
	for action in _lit.keys():
		_lit[action] -= 1
		if _lit[action] <= 0:
			_lit.erase(action)
	for action in DEMO_BUTTONS:
		if input.get(action):
			_lit[action] = PRESS_LIT
	if input.move_dir != Facing.NONE:
		_lit["move"] = 2
	touch.demo_actions.clear()
	for action in _lit:
		touch.demo_actions.append(action)


func _input(event: InputEvent) -> void:
	if (phase == Phase.CARD or phase == Phase.LEVEL_END) and _is_confirm(event) \
			and not (_card_show_me.has_focus() and _card_show_me.visible) \
			and not (_card_skip.has_focus() and _card_skip.visible):
		_confirm = true
	var before := device
	if event is InputEventKey and event.pressed:
		device = Device.KEYBOARD
	elif event is InputEventJoypadButton and event.pressed:
		device = Device.GAMEPAD
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		device = Device.GAMEPAD
	elif event is InputEventScreenTouch and event.pressed:
		device = Device.TOUCH
	if device != before:
		_refresh_texts()


## Enter on the keyboard, or A on any gamepad.
static func _is_confirm(event: InputEvent) -> bool:
	if event is InputEventKey:
		return (event.pressed and not event.echo
			and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER])
	if event is InputEventJoypadButton:
		return event.pressed and event.button_index == JOY_BUTTON_A
	return false


## The confirm button on the device in use (the card's Start button on touch).
func confirm_text() -> String:
	match device:
		Device.GAMEPAD:
			return Gamepads.button_name(JOY_BUTTON_A)
		Device.TOUCH:
			return "Start"
	return "Enter"


# --- Button names ---

## The button for `action` on the device in use, e.g. "J", "X", "A + X".
func button_text(action: String) -> String:
	if action == "move":
		match device:
			Device.GAMEPAD:
				return "the left stick"
			Device.TOUCH:
				return "the stick"
		return " ".join(["move_up", "move_left", "move_down", "move_right"].map(
			func(a): return bindings.describe(InputBindings.Device.KEYBOARD, a)))
	match device:
		Device.GAMEPAD:
			return bindings.describe(InputBindings.Device.GAMEPAD, action)
		Device.TOUCH:
			for b in TouchControls.BUTTONS:
				if b.action == action:
					return b.pad
	return bindings.describe(InputBindings.Device.KEYBOARD, action)


## The instruction with its {action} placeholders turned into buttons.
func instruction_text(text: String) -> String:
	var out := text
	var re := RegEx.create_from_string("\\{(\\w+)\\}")
	for m in re.search_all(text):
		var key := "[color=#%s][b]%s[/b][/color]" % [STYLE.grace_pale.to_html(false), button_text(m.get_string(1))]
		out = out.replace(m.get_string(0), key)
	return out


# --- Panel ---

func _build_panel() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiTheme.build(STYLE)
	layer.add_child(root)

	var box := PanelContainer.new()
	_panel = box
	box.position = Vector2(506, 8)
	box.custom_minimum_size = Vector2(424, 0)
	box.size = Vector2(424, 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(STYLE.ink, 0.88)
	panel_style.border_color = STYLE.grace_dark
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(4)
	panel_style.set_content_margin_all(12)
	box.add_theme_stylebox_override("panel", panel_style)
	root.add_child(box)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	box.add_child(column)

	_header = Label.new()
	_header.add_theme_font_size_override("font_size", 13)
	_header.add_theme_color_override("font_color", Color(STYLE.bone, 0.65))
	column.add_child(_header)
	_title = Label.new()
	_title.theme_type_variation = &"TitleLabel"
	_title.add_theme_font_size_override("font_size", 26)
	column.add_child(_title)
	_instruction = RichTextLabel.new()
	_instruction.bbcode_enabled = true
	_instruction.fit_content = true
	_instruction.scroll_active = false
	_instruction.custom_minimum_size = Vector2(400, 0)
	_instruction.add_theme_font_size_override("normal_font_size", 17)
	_instruction.add_theme_font_size_override("bold_font_size", 17)
	_instruction.add_theme_color_override("default_color", STYLE.bone)
	_instruction.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_instruction)
	var footer := HBoxContainer.new()
	column.add_child(footer)
	_progress = Label.new()
	_progress.add_theme_font_size_override("font_size", 15)
	_progress.add_theme_color_override("font_color", STYLE.grace)
	_progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(_progress)
	_show_me = Label.new()
	_show_me.add_theme_font_size_override("font_size", 13)
	_show_me.add_theme_color_override("font_color", Color(STYLE.bone, 0.65))
	footer.add_child(_show_me)

	# While a demo plays: what it's doing and the buttons it presses.
	_demo_bar = RichTextLabel.new()
	_demo_bar.bbcode_enabled = true
	_demo_bar.fit_content = true
	_demo_bar.scroll_active = false
	_demo_bar.position = Vector2(240, 600)
	_demo_bar.size = Vector2(800, 40)
	_demo_bar.add_theme_font_size_override("normal_font_size", 18)
	_demo_bar.add_theme_font_size_override("bold_font_size", 18)
	_demo_bar.add_theme_color_override("default_color", STYLE.bone)
	_demo_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_demo_bar)

	_build_card(root, panel_style)


## The step's card, in the middle of the arena while the game is paused.
func _build_card(root: Control, panel_style: StyleBoxFlat) -> void:
	var card := PanelContainer.new()
	_card = card
	card.position = Vector2(300, 120)
	card.custom_minimum_size = Vector2(680, 0)
	card.size = Vector2(680, 0)
	var style: StyleBoxFlat = panel_style.duplicate()
	style.bg_color = Color(STYLE.ink, 0.95)
	style.border_color = STYLE.grace
	style.set_content_margin_all(22)
	card.add_theme_stylebox_override("panel", style)
	root.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	card.add_child(column)
	_card_header = Label.new()
	_card_header.add_theme_font_size_override("font_size", 15)
	_card_header.add_theme_color_override("font_color", Color(STYLE.bone, 0.65))
	column.add_child(_card_header)
	_card_title = Label.new()
	_card_title.theme_type_variation = &"TitleLabel"
	_card_title.add_theme_font_size_override("font_size", 34)
	column.add_child(_card_title)
	_card_icons = HBoxContainer.new()
	_card_icons.add_theme_constant_override("separation", CARD_ICON_GAP)
	column.add_child(_card_icons)
	_card_text = RichTextLabel.new()
	_card_text.bbcode_enabled = true
	_card_text.fit_content = true
	_card_text.scroll_active = false
	_card_text.custom_minimum_size = Vector2(636, 0)
	_card_text.add_theme_font_size_override("normal_font_size", 20)
	_card_text.add_theme_font_size_override("bold_font_size", 20)
	_card_text.add_theme_constant_override("paragraph_separation", 10)
	_card_text.add_theme_color_override("default_color", STYLE.bone)
	_card_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_card_text)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	column.add_child(buttons)
	# Buttons for touch, the mouse and the gamepad's D-pad (focused only while
	# the card is up, see _focus_card); Enter and A also go through _input.
	_card_show_me = _card_button(buttons, func():
		if phase == Phase.LEVEL_END:
			start_lesson(COURSE.first_of(lesson().level))
		elif phase == Phase.CARD and has_demo():
			play_demo())
	_card_start = _card_button(buttons, func():
		if phase == Phase.CARD or phase == Phase.LEVEL_END:
			_confirm = true)
	_card_skip = _card_button(buttons, skip_first_fight)
	_card_skip.text = "Skip"
	_card_skip.custom_minimum_size = Vector2(120, 54)


func _card_button(parent: Container, on_press: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(220, 54)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b


func _refresh_texts() -> void:
	if _title == null:
		return
	var l := lesson()
	var in_level := COURSE.indices_of(l.level)
	_header.text = "%s  ·  Lesson %d of %d  ·  %s" % [TutorialCourse.LEVEL_NAMES[l.level],
			in_level.find(lesson_index) + 1, in_level.size(), l.chapter]
	_title.text = l.title
	var s: LessonStep = l.steps[mini(step_index, l.steps.size() - 1)]
	_instruction.text = instruction_text(s.instruction)
	if has_demo():
		_show_me.text = "Show me: %s" % button_text("reset")
	else:
		_show_me.text = ""
	var steps := ""
	if l.steps.size() > 1:
		steps = "  ·  Step %d of %d" % [mini(step_index + 1, l.steps.size()), l.steps.size()]
	_card_header.text = _header.text + steps
	_card_title.text = l.title
	var text := ""
	if s.intro != "":
		text = instruction_text(s.intro) + "\n"
	text += "[color=#%s]%s[/color]" % [STYLE.grace_pale.to_html(false), instruction_text(s.instruction)]
	_card_text.text = text
	_fill_card_icons(l, s)
	_card_show_me.visible = has_demo()
	_card_show_me.text = "Show me  (%s)" % button_text("reset") if device != Device.TOUCH else "Show me"
	_card_start.text = "Start  (%s)" % confirm_text() if device != Device.TOUCH else "Start"
	_card_skip.visible = _is_first_fight and phase == Phase.CARD
	if phase == Phase.LEVEL_END:
		_fill_level_end(l)
	var on_card := phase == Phase.CARD or phase == Phase.LEVEL_END
	_card.visible = on_card
	_panel.visible = not on_card
	_focus_card(on_card)
	_update_progress()


## Puts the focus back on a card's buttons (after the menu closed).
func refocus() -> void:
	_focus_card(phase == Phase.CARD or phase == Phase.LEVEL_END)


## The card after a level: what it taught, what comes next, Continue or Replay.
func _fill_level_end(l: LessonData) -> void:
	var name: String = TutorialCourse.LEVEL_NAMES[l.level]
	var last := l.level == TutorialCourse.LEVEL_NAMES.size() - 1
	_card_header.text = "%s level" % name
	_card_title.text = "%s complete!" % name
	_card_icons.visible = false
	_card_text.text = "%s\n[color=#%s]%s[/color]" % [TutorialCourse.LEVEL_BLURBS[l.level],
			STYLE.grace_pale.to_html(false), TutorialCourse.LEVEL_NEXT[l.level]]
	if l.level == 0:
		_fill_role_card()
	var coach_line := view.coach.lesson() if ViewSettings.hints_enabled() else ""
	if coach_line != "" and l.steps.back().goal == LessonStep.Goal.KO:
		_card_text.text += "\n\nLesson: " + coach_line
	_card_show_me.visible = true
	_card_show_me.text = "Replay level  (%s)" % button_text("reset") if device != Device.TOUCH else "Replay level"
	var go := "Back to the courtyard" if level_only >= 0 else ("Main menu" if last else "Continue")
	_card_start.text = "%s  (%s)" % [go, confirm_text()] if device != Device.TOUCH else go


## The First fight's closing card: the three roles, an icon and one line each (no play goal).
func _fill_role_card() -> void:
	for child in _card_icons.get_children():
		_card_icons.remove_child(child)
		child.queue_free()
	var lines := ""
	for role in [PartyRole.Role.DAMAGE, PartyRole.Role.TANK, PartyRole.Role.HEALER]:
		_add_card_icon().set_texture(PartyRole.icon(role))
		lines += "\n" + TutorialCourse.ROLE_LINES[role]
	_card_icons.visible = true
	_card_text.text = "%s%s\n\n[color=#%s]%s[/color]" % [TutorialCourse.LEVEL_BLURBS[0], lines,
			STYLE.grace_pale.to_html(false), TutorialCourse.LEVEL_NEXT[0]]


## On a card the Start button has the focus, so the D-pad and the stick walk
## between it and Show me (MenuNavigation) and A presses the focused one.
func _focus_card(on_card: bool) -> void:
	for b in [_card_show_me, _card_start, _card_skip]:
		b.focus_mode = Control.FOCUS_ALL if on_card else Control.FOCUS_NONE
	if on_card and not _card_start.has_focus() and not _card_show_me.has_focus():
		_card_start.grab_focus()
	elif not on_card:
		_card_start.release_focus()
		_card_show_me.release_focus()
		_card_skip.release_focus()


## The icons of what the step is about, in a row under the title: the
## weapons in hand, the Specials or Super its
## roles use, and the status effects it asks for.
func _fill_card_icons(l: LessonData, s: LessonStep) -> void:
	for child in _card_icons.get_children():
		_card_icons.remove_child(child)
		child.queue_free()
	var p := l.player
	if p != null:
		for w in [p.main_hand()]:
			if w != null and ItemIcons.has_icon(w):
				_add_card_icon().set_item(w)
		var skills: Array[ActionData] = []
		if &"special" in s.roles:
			skills.append_array(l.specials if not l.specials.is_empty() else p.specials)
		if &"super" in s.roles:
			skills.append_array(p.supers)
		for a in skills:
			if a != null:
				_add_card_icon().set_skill(a)
	if s.goal == LessonStep.Goal.STATUS:
		for id in s.statuses:
			_add_card_icon().set_status(id)
	_card_icons.visible = _card_icons.get_child_count() > 0


func _add_card_icon() -> ItemIcon:
	var icon := ItemIcon.new()
	icon.custom_minimum_size = Vector2(CARD_ICON, CARD_ICON)
	_card_icons.add_child(icon)
	return icon


func _update_progress() -> void:
	if _progress == null or runner == null:
		return
	var l := lesson()
	var parts: Array[String] = []
	if l.steps.size() > 1:
		parts.append("Step %d of %d" % [mini(step_index + 1, l.steps.size()), l.steps.size()])
	if phase == Phase.PLAY and runner.needed() > 1:
		parts.append("%d / %d" % [runner.progress, runner.needed()])
	if phase == Phase.CHEER:
		parts.append("Done!")
	_progress.text = "   ".join(parts)
	if phase == Phase.DEMO:
		var keys: Array[String] = []
		for action in DEMO_BUTTONS:
			if _lit.has(action):
				keys.append("[color=#%s][b]%s[/b][/color] %s" % [STYLE.grace_pale.to_html(false),
					button_text(action), BUTTON_LABELS[action]])
		if _lit.has("move"):
			keys.push_front("[b]Move[/b]")
		_demo_bar.text = "[center][color=#%s][b]DEMO[/b][/color]   %s[/center]" % [
			STYLE.grace.to_html(false), "   ".join(keys)]
		_demo_bar.visible = true
	else:
		_demo_bar.visible = false


## The REACH step's marker: a ring of light on the floor with a column of
## light over it.
func _draw_markers() -> void:
	if runner == null:
		return
	var m: Variant = runner.marker()
	if m == null:
		return
	var center := view.position + view.to_screen(m * CombatSim.UNITS_PER_PX)
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 200.0)
	var r := float(TutorialRunner.MARKER_PX)
	_markers.draw_set_transform(center, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	_markers.draw_circle(Vector2.ZERO, r, Color(STYLE.grace, 0.18 + 0.12 * pulse))
	_markers.draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(STYLE.grace, 0.9), 3.0)
	_markers.draw_set_transform(Vector2.ZERO)
	_markers.draw_rect(Rect2(center + Vector2(-6, -90), Vector2(12, 90)), Color(STYLE.grace_pale, 0.15 + 0.15 * pulse))


# --- Progress ---

static func _lesson_key(l: LessonData) -> String:
	return _strip_number(l.resource_path.get_file().get_basename())


## "16_specials" → "specials": lessons are saved by name, so adding a lesson
## (which renumbers the files after it) keeps the player's progress.
static func _strip_number(key: String) -> String:
	var cut := key.find("_")
	if cut > 0 and key.left(cut).is_valid_int():
		return key.substr(cut + 1)
	return key


func is_completed(index: int) -> bool:
	return completed.has(_lesson_key(COURSE.lessons[index]))


## (finished, total) lessons of a level.
func level_progress(level: int) -> Vector2i:
	var found := COURSE.indices_of(level)
	var done := 0
	for k in found:
		if is_completed(k):
			done += 1
	return Vector2i(done, found.size())


## Forgets every finished lesson.
func reset_progress() -> void:
	completed.clear()
	_save_progress()


func first_unfinished() -> int:
	var pool: Array[int] = []
	if level_only >= 0:
		pool = COURSE.indices_of(level_only)
	if pool.is_empty():
		for k in COURSE.lessons.size():
			pool.append(k)
	for k in pool:
		if not is_completed(k):
			return k
	return pool[0]


func _load_progress() -> void:
	completed = read_completed()


## The finished lessons' names saved on this device (the courtyard's Helper
## shows them too).
static func read_completed() -> Dictionary:
	var out := {}
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return out
	for key in cfg.get_value("tutorial", "completed", []):
		out[_strip_number(key)] = true
	return out


## (finished, total) lessons of a level from the saved progress.
static func saved_level_progress(level: int) -> Vector2i:
	var done := read_completed()
	var found := COURSE.indices_of(level)
	var n := 0
	for k in found:
		if done.has(_lesson_key(COURSE.lessons[k])):
			n += 1
	return Vector2i(n, found.size())


func _save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.load(save_path)  # the Kingdom tour keeps its progress in the same file
	cfg.set_value("tutorial", "completed", completed.keys())
	cfg.save(save_path)
