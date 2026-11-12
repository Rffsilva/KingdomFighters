class_name DisplaySettings
extends VBoxContainer
## The Display tab of the Settings screen: the options that only change how the
## game looks (`ViewSettings`): the screen shake switch and the attack timing
## overlay's checkboxes.

var shake_check: CheckButton
var fullscreen_check: CheckButton
## Windowed size, desktop only (DesktopShell.RESOLUTIONS).
var resolution_pick: OptionButton
var gauges_check: CheckButton
var hints_check: CheckButton
var hints_reset: Button
var reduced_check: CheckButton
var touch_opacity_slider: HSlider
var touch_haptics_check: CheckButton
var touch_left_check: CheckButton
var timing_checks := {}


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	shake_check = CheckButton.new()
	shake_check.text = "Screen shake"
	shake_check.button_pressed = ViewSettings.shake_enabled()
	shake_check.toggled.connect(ViewSettings.set_screen_shake)
	add_child(shake_check)
	fullscreen_check = CheckButton.new()
	fullscreen_check.text = "Full screen"
	fullscreen_check.button_pressed = is_fullscreen()
	fullscreen_check.toggled.connect(set_fullscreen)
	add_child(fullscreen_check)
	if DesktopShell.has_window_options():
		_add_resolution_pick()
	gauges_check = CheckButton.new()
	gauges_check.text = "Show every gauge (Barrier, poise, Delayed damage)"
	gauges_check.tooltip_text = "Off: the Health bar's extras show only while they hold something. On: their empty slots stay on screen."
	gauges_check.button_pressed = ViewSettings.gauges_forced()
	gauges_check.toggled.connect(ViewSettings.set_all_gauges)
	add_child(gauges_check)
	hints_check = CheckButton.new()
	hints_check.text = "Hints (guide arrow, tips, button legend)"
	hints_check.button_pressed = ViewSettings.hints_enabled()
	hints_check.toggled.connect(func(on): ViewSettings.set_hints(on))
	add_child(hints_check)
	reduced_check = CheckButton.new()
	reduced_check.text = "Reduced effects (fewer animals and folk in the Open World, no weather)"
	reduced_check.button_pressed = ViewSettings.reduced_effects_on()
	reduced_check.toggled.connect(func(on): ViewSettings.set_reduced_effects(on))
	add_child(reduced_check)
	var touch_label := Label.new()
	touch_label.text = "Touch controls: opacity"
	add_child(touch_label)
	touch_opacity_slider = HSlider.new()
	touch_opacity_slider.min_value = ViewSettings.TOUCH_OPACITY_MIN
	touch_opacity_slider.max_value = 1.0
	touch_opacity_slider.step = 0.05
	touch_opacity_slider.value = ViewSettings.touch_opacity_value()
	touch_opacity_slider.custom_minimum_size = Vector2(240, 24)
	touch_opacity_slider.value_changed.connect(func(v): ViewSettings.set_touch_opacity(v))
	add_child(touch_opacity_slider)
	touch_haptics_check = CheckButton.new()
	touch_haptics_check.text = "Touch buttons buzz (phones that can vibrate)"
	touch_haptics_check.button_pressed = ViewSettings.touch_haptics_on()
	touch_haptics_check.toggled.connect(func(on): ViewSettings.set_touch_haptics(on))
	add_child(touch_haptics_check)
	touch_left_check = CheckButton.new()
	touch_left_check.text = "Left handed touch controls (stick on the right, buttons on the left)"
	touch_left_check.button_pressed = ViewSettings.touch_mirrored()
	touch_left_check.toggled.connect(func(on): ViewSettings.set_touch_left_handed(on))
	add_child(touch_left_check)
	hints_reset = Button.new()
	hints_reset.text = "Show every tip again"
	hints_reset.pressed.connect(Tips.reset)
	add_child(hints_reset)
	var timing_label := Label.new()
	timing_label.text = "Attack timing: show for"
	add_child(timing_label)
	var timing_boxes := HBoxContainer.new()
	timing_boxes.add_theme_constant_override("separation", 12)
	add_child(timing_boxes)
	for kind in ViewSettings.TIMING_NAMES:
		var box := CheckBox.new()
		box.text = ViewSettings.TIMING_NAMES[kind]
		box.button_pressed = ViewSettings.timing_mode() & kind != 0
		box.toggled.connect(func(on): ViewSettings.set_timing_kind(kind, on))
		timing_boxes.add_child(box)
		timing_checks[kind] = box
	var timing_help := Label.new()
	timing_help.text = "Shows when a melee attack hurts: its hitbox fills in orange while it starts up, is solid while it hits, and the fighter turns orange while it recovers. Pick whose attacks it draws: you, your allies, and the enemy types (Bosses, Soldiers, Fighters)."
	timing_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	timing_help.modulate = Color(1, 1, 1, 0.7)
	add_child(timing_help)


## The windowed size picker: one row of sizes the screen can hold, the saved one chosen
## (the window's own size when nothing is saved).
func _add_resolution_pick() -> void:
	var label := Label.new()
	label.text = "Window size"
	add_child(label)
	resolution_pick = OptionButton.new()
	resolution_pick.custom_minimum_size = Vector2(240, 40)
	var sizes := DesktopShell.resolutions(DisplayServer.screen_get_size())
	var current := ViewSettings.window_size if ViewSettings.window_size != Vector2i.ZERO else Vector2i(get_window().size)
	var chosen := 0
	for i in sizes.size():
		resolution_pick.add_item("%d x %d" % [sizes[i].x, sizes[i].y])
		resolution_pick.set_item_metadata(i, sizes[i])
		if sizes[i] == current:
			chosen = i
	resolution_pick.select(chosen)
	resolution_pick.item_selected.connect(func(i: int):
		var size: Vector2i = resolution_pick.get_item_metadata(i)
		ViewSettings.set_window_size(size)
		DesktopShell.apply_size(size))
	add_child(resolution_pick)


## Whether the window (or, on the web, the browser page) is full screen.
static func is_fullscreen() -> bool:
	var mode := DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


## Switches full screen on or off. A browser only allows it from a user gesture,
## so this is called from the checkbox's click or key press, never at start up
## (the setting is not remembered for that reason). The canvas keeps its 16:9
## aspect through the project's stretch mode.
static func set_fullscreen(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	if DesktopShell.has_window_options():
		# A desktop window remembers its mode (user://view.cfg) and comes back to its size.
		ViewSettings.set_window_fullscreen(on)
		if not on and ViewSettings.window_size != Vector2i.ZERO:
			DesktopShell.apply_size(ViewSettings.window_size)
	# Phones are played sideways (OrientationGuard): a browser only lets a page lock
	# the screen's turn while it is full screen, so ask now. Ignored where unsupported.
	if on and OS.has_feature("web"):
		JavaScriptBridge.eval("try { screen.orientation.lock('landscape').catch(function () {}); } catch (e) {}", true)


## The player can leave full screen with Esc or F11 in the browser: follow it.
func _process(_delta: float) -> void:
	var now := is_fullscreen()
	if fullscreen_check != null and fullscreen_check.button_pressed != now:
		fullscreen_check.set_pressed_no_signal(now)
