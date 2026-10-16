extends Node2D
## The tutorial: lessons that teach every combat mechanic, one step at a
## time (data/tutorial/course.tres). Each step tells the player what to do,
## naming the buttons of the device they're using, and moves on once it's
## done (TutorialRunner checks). "Show me" (the View button, Backspace, or
## the touch Show me button) plays the step's demo: the step starts over and
## the game presses the buttons, lighting them up, then hands control back.
## A player stuck on a step gets the demo once by itself.
## Esc, the gamepad's Menu button or the touch Menu button opens the tutorial
## menu (lessons, restart, skip, main menu). Finished lessons are saved.

const COURSE: TutorialCourse = preload("res://data/tutorial/course.tres")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const ArenaView := preload("res://scripts/game/arena_view.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const TutorialMenu := preload("res://scripts/game/tutorial_menu.gd")
const MAIN_MENU := "res://scenes/main_menu.tscn"
const SAVE_PATH := "user://tutorial.cfg"

## Ticks on a step before its demo plays by itself (once per step).
const AUTO_DEMO_TICKS := 1200
## Ticks the cheer shows after a step, and after a lesson, before moving on.
const STEP_PAUSE := 60
const LESSON_PAUSE := 120
## Ticks a demo goes on after its step is done (or its track ends).
const DEMO_TAIL := 80
## Ticks a demo's button stays lit after it's pressed.
const PRESS_LIT := 20
## The buttons a demo can press, in the order they're listed while lit.
const DEMO_BUTTONS := ["light_attack", "medium_attack", "heavy_attack", "defense", "dodge",
	"weapon_swap", "special_x", "special_b", "special_y", "super_1", "super_2", "ultimate"]
const BUTTON_LABELS := {
	"light_attack": "Light", "medium_attack": "Medium", "heavy_attack": "Heavy",
	"defense": "Parry / block", "dodge": "Dodge", "weapon_swap": "Swap",
	"special_x": "Special 1", "special_b": "Special 2", "special_y": "Special 3",
	"super_1": "Super 1", "super_2": "Super 2", "ultimate": "Ultimate",
}

enum Phase { PLAY, DEMO, CHEER }
## The device the prompts name buttons for: the last one used.
enum Device { KEYBOARD, GAMEPAD, TOUCH }

var bindings := InputBindings.new()
var runner: TutorialRunner
var view: ArenaView
var touch: TouchControls
var menu: TutorialMenu
var lesson_index := 0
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

var _markers: Node2D
var _header: Label
var _title: Label
var _instruction: RichTextLabel
var _progress: Label
var _show_me: Label
var _demo_bar: RichTextLabel


func _ready() -> void:
	Engine.physics_ticks_per_second = CombatSim.TICKS_PER_SECOND
	_fit_screen()
	get_tree().root.size_changed.connect(_fit_screen)
	bindings.load_saved()
	if DisplayServer.is_touchscreen_available():
		device = Device.TOUCH
	view = ArenaView.new()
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
	_load_progress()
	start_lesson(_first_unfinished())


func _fit_screen() -> void:
	TouchControls.fit_screen(get_tree().root)


func lesson() -> LessonData:
	return COURSE.lessons[lesson_index]


func start_lesson(index: int) -> void:
	lesson_index = clampi(index, 0, COURSE.lessons.size() - 1)
	start_step(0)


## Starts step `index` of the lesson from its setup, with the player in
## control.
func start_step(index: int) -> void:
	step_index = index
	_new_runner()
	phase = Phase.PLAY
	_step_ticks = 0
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
		Phase.PLAY:
			if state.reset.pressed and has_demo():
				play_demo()
				return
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
				start_step(step_index)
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


func _cheer() -> void:
	_cheer_lesson_done = step_index + 1 >= lesson().steps.size()
	phase = Phase.CHEER
	_phase_ticks = 0
	if _cheer_lesson_done:
		completed[_lesson_key(lesson())] = true
		_save_progress()
		view.banner = "Tutorial complete!" if lesson_index + 1 >= COURSE.lessons.size() else "Lesson complete!"
	else:
		view.banner = "Nice!"
	_refresh_texts()


func _after_cheer() -> void:
	if not _cheer_lesson_done:
		start_step(step_index + 1)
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
	if input.defense_held:
		_lit["defense"] = maxi(_lit.get("defense", 0), 2)
	if input.move_dir != Facing.NONE:
		_lit["move"] = 2
	touch.demo_actions.clear()
	for action in _lit:
		touch.demo_actions.append(action)


func _input(event: InputEvent) -> void:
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


# --- Button names ---

## The button for `action` on the device in use, e.g. "J", "X", "Space + 1".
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


func _refresh_texts() -> void:
	if _title == null:
		return
	var l := lesson()
	_header.text = "Lesson %d of %d  ·  %s" % [lesson_index + 1, COURSE.lessons.size(), l.chapter]
	_title.text = l.title
	var s: LessonStep = l.steps[mini(step_index, l.steps.size() - 1)]
	_instruction.text = instruction_text(s.instruction)
	if has_demo():
		_show_me.text = "Show me: %s" % button_text("reset")
	else:
		_show_me.text = ""
	_update_progress()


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
	var center := view.to_screen(m * CombatSim.UNITS_PER_PX)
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


func _first_unfinished() -> int:
	for k in COURSE.lessons.size():
		if not is_completed(k):
			return k
	return 0


func _load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for key in cfg.get_value("tutorial", "completed", []):
		completed[_strip_number(key)] = true


func _save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("tutorial", "completed", completed.keys())
	cfg.save(SAVE_PATH)
