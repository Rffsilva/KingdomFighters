extends Node2D
## On-screen controls for touch screens, one of the 3 first-class input
## methods with keyboard and gamepad. A stick on the left (centered where the
## thumb lands) and the gamepad's buttons on the right, placed like on the
## pad: the face buttons in a diamond (Y, X, B, A) with the shoulders (LB, RB)
## and triggers (LT, RT) above. The two-button moves have their own button
## between their two buttons: Super 1 between A and X, Super 2 between B and
## Y, the Ultimate between LB and RB, the weapon swap between LT and RT.
## Each button shows its pad name and what it does with the loadout in hand.
##
## Landscape: the controls lie over the game. Portrait: the game sits at the
## top and the controls on a panel below it, like a handheld console.
## Touches report straight to InputBindings. Shown on touch screens, or after
## the first touch.

signal menu_pressed

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
## The game is laid out in this view; portrait adds the panel below it.
const VIEW := Vector2(1280, 720)

## Each button: action it holds ("menu" opens the menu), pad name, and its
## center and radius in each layout. Landscape is in the 1280×720 view.
## Portrait is in a 1280×1000 box on the panel, scaled to fit.
const BUTTONS := [
	{"action": "light_attack", "pad": "RB", "land": [Vector2(1220, 370), 42.0], "port": [Vector2(1160, 280), 80.0]},
	{"action": "medium_attack", "pad": "LB", "land": [Vector2(1020, 370), 38.0], "port": [Vector2(760, 280), 75.0]},
	{"action": "heavy_attack", "pad": "RT", "land": [Vector2(1220, 280), 38.0], "port": [Vector2(1160, 100), 75.0]},
	{"action": "defense", "pad": "LT", "land": [Vector2(1020, 280), 38.0], "port": [Vector2(760, 100), 75.0]},
	{"action": "special_y", "pad": "Y", "land": [Vector2(1120, 460), 40.0], "port": [Vector2(960, 450), 75.0]},
	{"action": "special_x", "pad": "X", "land": [Vector2(1020, 560), 40.0], "port": [Vector2(760, 650), 75.0]},
	{"action": "special_b", "pad": "B", "land": [Vector2(1220, 560), 40.0], "port": [Vector2(1160, 650), 75.0]},
	{"action": "dodge", "pad": "A", "land": [Vector2(1120, 660), 40.0], "port": [Vector2(960, 850), 75.0]},
	{"action": "super_1", "pad": "A+X", "land": [Vector2(1070, 610), 28.0], "port": [Vector2(860, 750), 58.0]},
	{"action": "super_2", "pad": "B+Y", "land": [Vector2(1170, 510), 28.0], "port": [Vector2(1060, 550), 58.0]},
	{"action": "ultimate", "pad": "RB+LB", "land": [Vector2(1120, 370), 30.0], "port": [Vector2(960, 280), 60.0]},
	{"action": "weapon_swap", "pad": "RT+LT", "land": [Vector2(1120, 280), 28.0], "port": [Vector2(960, 100), 58.0]},
	{"action": "reset", "pad": "View", "land": [Vector2(1170, 196), 22.0], "port": [Vector2(520, 950), 40.0]},
	{"action": "menu", "pad": "Menu", "land": [Vector2(1240, 196), 22.0], "port": [Vector2(680, 950), 40.0]},
]
const GAUGE_MOVES := ["super_1", "super_2", "ultimate"]
## Fixed names; the attacks and Skills are named from the loadout.
const NAMES := {
	"light_attack": "Light", "medium_attack": "Medium", "heavy_attack": "Heavy",
	"dodge": "Dodge", "weapon_swap": "Swap", "reset": "Reset", "menu": "Menu",
}

## Landscape stick: radius, knob, resting place, and touches starting left of
## this x steer it.
const STICK_RADIUS := 90.0
const KNOB_RADIUS := 38.0
const STICK_HOME := Vector2(170, 560)
const STICK_ZONE_X := 560.0
## Portrait stick, in the 1280×1000 box. Touches on the panel left of the
## buttons steer it.
const PORT_STICK_RADIUS := 200.0
const PORT_KNOB_RADIUS := 85.0
const PORT_STICK_HOME := Vector2(330, 560)
const PORT_STICK_ZONE_X := 680.0
## The portrait box: its size, how much it can grow or shrink to fit the
## panel, and where it sits in the panel's spare height (0 top, 1 bottom).
const PORT_BOX := Vector2(1280, 1000)
const PORT_MIN_SCALE := 0.5
const PORT_MAX_SCALE := 1.0
const PORT_BOX_ANCHOR := 0.45
## Portrait on an iPhone: Safari blurs the top of the page under the status
## bar, so the game moves down by this share of the screen's width and the
## blurred strip stays empty.
const IOS_TOP_MARGIN := 0.12

var bindings: InputBindings
## The match being played, to name the buttons after the player's loadout.
var sim: CombatSim
## The fighter the buttons control (for the Skill names on them).
var fighter := 0
## Names that replace a button's usual one (the tutorial's View button shows
## "Show me").
var name_overrides := {}
## Actions drawn as pressed though no finger is on them (the tutorial's demo
## shows its inputs on the buttons).
var demo_actions: Array[String] = []

# Ink buttons with a parchment rim; gold when pressed and for the Super and Ultimate buttons.
var _fill := Color(STYLE.ink, 0.35)
var _fill_pressed := Color(STYLE.grace, 0.4)
var _outline := Color(STYLE.bone, 0.45)
var _gauge_outline := Color(STYLE.grace, 0.8)
var _label := Color(STYLE.bone, 0.9)
var _name := Color(STYLE.bone, 0.7)
var _dim := Color(STYLE.bone, 0.3)

var _font: Font
## Touch index -> button index, for touches holding a button.
var _held := {}
## Touch index steering the stick, or -1.
var _stick_touch := -1
var _stick_center := Vector2.ZERO
var _stick_offset := Vector2.ZERO
var _touched := false
## The layout in use: button centers and radii, the stick and the panel.
var _portrait := false
var _centers: Array[Vector2] = []
var _radii: Array[float] = []
var _stick_radius := STICK_RADIUS
var _knob_radius := KNOB_RADIUS
var _stick_home := STICK_HOME
## Touches inside this rect, away from the buttons, steer the stick.
var _stick_zone := Rect2()
## Portrait only: the panel under the game.
var _panel := Rect2()


func _ready() -> void:
	_font = ThemeDB.fallback_font
	visible = wants_visible()
	_layout()
	get_viewport().size_changed.connect(_layout)


func _process(_delta: float) -> void:
	# The names follow the loadout and the weapon set in hand.
	if visible:
		queue_redraw()


func wants_visible() -> bool:
	return _touched or DisplayServer.is_touchscreen_available()


## Whether the screen is taller than wide: the game then sits on top and the
## controls below it.
static func is_portrait(view_size: Vector2) -> bool:
	return view_size.y > view_size.x


## Landscape screens show the 1280×720 view whole (with bars on the sides if
## needed). Portrait screens grow the view downward: the game stays at the
## top and the touch controls get the space below it.
static func fit_screen(root: Window) -> void:
	var aspect := Window.CONTENT_SCALE_ASPECT_KEEP
	if is_portrait(Vector2(root.size)):
		aspect = Window.CONTENT_SCALE_ASPECT_KEEP_WIDTH
	if root.content_scale_aspect != aspect:
		# Deferred: set inside the window's own resize (size_changed), the
		# change was dropped on the way back to portrait and the game stayed
		# letterboxed small in the middle of the screen.
		root.set_deferred("content_scale_aspect", aspect)


## How far down the game sits: in portrait on iOS, below the strip Safari
## blurs; elsewhere at the very top.
static func top_margin(view_size: Vector2, ios := OS.has_feature("web_ios")) -> float:
	if not ios or not is_portrait(view_size):
		return 0.0
	return roundf(view_size.x * IOS_TOP_MARGIN)


## Places the buttons and stick for the view's shape.
func _layout() -> void:
	var view := get_viewport_rect().size
	_portrait = is_portrait(view)
	_centers.clear()
	_radii.clear()
	if _portrait:
		var top := top_margin(view)
		_panel = Rect2(0, top + VIEW.y, view.x, view.y - top - VIEW.y)
		var scale := clampf(minf(_panel.size.x / PORT_BOX.x, _panel.size.y / PORT_BOX.y),
			PORT_MIN_SCALE, PORT_MAX_SCALE)
		var box := PORT_BOX * scale
		var origin := _panel.position + Vector2((_panel.size.x - box.x) / 2.0,
			(_panel.size.y - box.y) * PORT_BOX_ANCHOR)
		for button in BUTTONS:
			_centers.append(origin + button.port[0] * scale)
			_radii.append(button.port[1] * scale)
		_stick_radius = PORT_STICK_RADIUS * scale
		_knob_radius = PORT_KNOB_RADIUS * scale
		_stick_home = origin + PORT_STICK_HOME * scale
		_stick_zone = Rect2(_panel.position, Vector2(origin.x + PORT_STICK_ZONE_X * scale, _panel.size.y))
	else:
		_panel = Rect2()
		for button in BUTTONS:
			_centers.append(button.land[0])
			_radii.append(button.land[1])
		_stick_radius = STICK_RADIUS
		_knob_radius = KNOB_RADIUS
		_stick_home = STICK_HOME
		_stick_zone = Rect2(0, 0, STICK_ZONE_X, VIEW.y)
	release_all()


## Lets go of every button and the stick (e.g. when the menu opens).
func release_all() -> void:
	_held.clear()
	_stick_touch = -1
	_stick_center = _stick_home
	_set_stick(Vector2.ZERO)
	if bindings:
		bindings.touch_held.clear()
	queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_touched = true
		visible = true
		var pos := _to_view(event.position)
		if event.pressed:
			_touch_down(event.index, pos)
		else:
			_touch_up(event.index)
		queue_redraw()
	elif event is InputEventScreenDrag and event.index == _stick_touch:
		_set_stick(_to_view(event.position) - _stick_center)
		queue_redraw()


## The button under `pos`, or -1. The closest one wins where two overlap.
func button_at(pos: Vector2) -> int:
	var best := -1
	var best_distance := INF
	for b in BUTTONS.size():
		var distance := pos.distance_to(_centers[b])
		if distance <= _radii[b] * 1.15 and distance / _radii[b] < best_distance:
			best = b
			best_distance = distance / _radii[b]
	return best


func _touch_down(index: int, pos: Vector2) -> void:
	var b := button_at(pos)
	if b != -1:
		var button: Dictionary = BUTTONS[b]
		if button.action == "menu":
			menu_pressed.emit()
			return
		_held[index] = b
		bindings.touch_held[button.action] = true
		return
	if _stick_zone.has_point(pos) and _stick_touch == -1:
		# The stick is centered wherever the thumb lands.
		_stick_touch = index
		_stick_center = pos
		_set_stick(Vector2.ZERO)


func _touch_up(index: int) -> void:
	if _held.has(index):
		bindings.touch_held[BUTTONS[_held[index]].action] = false
		_held.erase(index)
	elif index == _stick_touch:
		_stick_touch = -1
		_stick_center = _stick_home
		_set_stick(Vector2.ZERO)


func _set_stick(offset: Vector2) -> void:
	_stick_offset = offset.limit_length(_stick_radius)
	if bindings:
		bindings.touch_stick = _stick_offset / _stick_radius


## Screen position to the view the game is laid out in.
func _to_view(screen_pos: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * screen_pos


## What a button does with the player's loadout: the Skill's name for the
## Specials, Supers and Ultimate (empty when the slot is), Parry or Block for
## the defense. Second value: whether it can be used now (a Skill needs a
## weapon of its class in hand).
func button_name(action: String) -> Array:
	if name_overrides.has(action):
		return [name_overrides[action], true]
	if NAMES.has(action):
		return [NAMES[action], true]
	var f: FighterState = sim.fighters[fighter] if sim and fighter < sim.fighters.size() else null
	if f == null:
		return ["", true]
	var skill: ActionData = null
	match action:
		"defense":
			return ["Block" if sim.weapon_of(f).defense.kind == ActionData.Kind.BLOCK else "Parry", true]
		"special_x", "special_b", "special_y":
			var k := ["special_x", "special_b", "special_y"].find(action)
			var specials := f.specials()
			skill = specials[k] if k < specials.size() else null
		"super_1", "super_2":
			var k := 0 if action == "super_1" else 1
			var supers := f.supers()
			skill = supers[k] if k < supers.size() else null
		"ultimate":
			skill = f.ultimate()
	if skill == null:
		return ["", false]
	return [skill.display_name, sim.has_class_for(f, skill)]


func _draw() -> void:
	if _portrait:
		_draw_panel()
	draw_circle(_stick_center, _stick_radius, _fill)
	draw_arc(_stick_center, _stick_radius, 0.0, TAU, 48, _outline, 2.0)
	var knob_fill := _fill_pressed if _stick_touch != -1 else _fill
	draw_circle(_stick_center + _stick_offset, _knob_radius, knob_fill)
	draw_arc(_stick_center + _stick_offset, _knob_radius, 0.0, TAU, 32, _outline, 2.0)

	var pressed := _held.values()
	for b in BUTTONS.size():
		var button: Dictionary = BUTTONS[b]
		var center := _centers[b]
		var r := _radii[b]
		var outline := _gauge_outline if GAUGE_MOVES.has(button.action) else _outline
		var down: bool = pressed.has(b) or demo_actions.has(button.action)
		draw_circle(center, r, _fill_pressed if down else _fill)
		draw_arc(center, r, 0.0, TAU, 32, outline, maxf(2.0, r * 0.05))
		var named := button_name(button.action)
		var pad_size := int(r * (0.42 if button.pad.length() <= 2 else 0.3))
		if named[0] == "":
			_centered(center + Vector2(0, pad_size * 0.35), button.pad, pad_size, r, _dim)
			continue
		_centered(center + Vector2(0, -r * 0.12), button.pad, pad_size, r, _label if named[1] else _dim)
		_draw_name(center + Vector2(0, r * 0.32), named[0], r, _name if named[1] else _dim)


## The portrait panel under the game: a dark slab with a gold rim.
func _draw_panel() -> void:
	draw_rect(_panel, STYLE.ink)
	draw_line(_panel.position, _panel.position + Vector2(_panel.size.x, 0), Color(STYLE.grace, 0.6), 4.0)


## A move's name under the pad name: one line if it fits, else two, shrunk
## to fit the button.
func _draw_name(pos: Vector2, text: String, r: float, color: Color) -> void:
	var width := r * 1.7
	var size := int(r * 0.3)
	var lines := PackedStringArray([text])
	var words := text.split(" ")
	if words.size() > 1 and _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		var half := ceili(words.size() / 2.0)
		lines = PackedStringArray([" ".join(words.slice(0, half)), " ".join(words.slice(half))])
		size = int(r * 0.24)
	for line in lines:
		size = mini(size, _fit(line, width, size))
	for k in lines.size():
		_centered(pos + Vector2(0, k * (size + 1)), lines[k], size, r, color)


## The largest font size up to `size` at which `text` fits in `width`.
func _fit(text: String, width: float, size: int) -> int:
	while size > 8 and _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		size -= 1
	return size


func _centered(pos: Vector2, text: String, size: int, r: float, color: Color) -> void:
	size = _fit(text, r * 1.8, size)
	draw_string(_font, Vector2(pos.x - r, pos.y + size * 0.35), text,
		HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, size, color)
