extends Node2D
## On-screen controls for touch screens, one of the 3 first-class input
## methods with keyboard and gamepad. A stick on the left (centered where the
## thumb lands) and the gamepad's buttons on the right, placed like on the
## pad: the face buttons in a diamond (Y Unique, X Combo, B Dodge, A
## Interact) with the shoulders (LB, RB: the Specials) and triggers (LT
## empty for now, RT Super) above. Each button shows its pad name and
## what it does with the loadout in hand. Interact shows only while something
## is in reach (`interact_name`), so a fight keeps the other buttons.
##
## Landscape only (2026-10-27): the controls lie over the game, the stick
## where the left thumb lands and the buttons where the right thumb rests.
## The web shell and the project settings keep phones sideways, see
## docs/design/controls.md. Touches report straight to InputBindings. Shown on
## touch screens, or after the first touch.

signal menu_pressed
## A battle's order button was tapped (BattleConfig.ORDER_*).
signal order_picked(order: int)

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
## The view the game and the controls are laid out in.
const VIEW := Vector2(1280, 720)

## Each button: action it holds ("menu" opens the menu), pad name, and its
## center and radius in the 1280×720 view. The cluster sits 40 px in from the
## edge so a notch or rounded corner never covers it, and every button is at
## least 76 px across (about 8 mm on a phone).
const BUTTONS := [
	{"action": "normal", "pad": "X", "at": [Vector2(980, 560), 44.0]},
	{"action": "unique", "pad": "Y", "at": [Vector2(1080, 460), 40.0]},
	{"action": "dodge", "pad": "B", "at": [Vector2(1180, 560), 40.0]},
	{"action": "interact", "pad": "A", "at": [Vector2(1080, 660), 40.0]},
	{"action": "special_1", "pad": "LB", "at": [Vector2(980, 370), 42.0]},
	{"action": "special_2", "pad": "RB", "at": [Vector2(1180, 370), 42.0]},
	{"action": "defense", "pad": "LT", "at": [Vector2(1180, 280), 42.0]},
	{"action": "super", "pad": "RT", "at": [Vector2(980, 280), 42.0]},
	{"action": "order_push", "pad": "1", "order": 1, "at": [Vector2(860, 470), 38.0]},
	{"action": "order_hold", "pad": "2", "order": 2, "at": [Vector2(860, 560), 38.0]},
	{"action": "order_fall_back", "pad": "3", "order": 3, "at": [Vector2(860, 650), 38.0]},
	{"action": "reset", "pad": "View", "at": [Vector2(1130, 196), 26.0]},
	{"action": "menu", "pad": "Menu", "at": [Vector2(1200, 196), 26.0]},
]
const GAUGE_MOVES := ["super"]
## Fixed names; the Skills are named from the loadout.
const NAMES := {
	"normal": "Combo",
	"dodge": "Dodge", "reset": "Reset", "menu": "Menu",
	"order_push": "Push", "order_hold": "Hold", "order_fall_back": "Fall back",
}

## The stick: radius, knob, resting place, and touches starting left of this
## x steer it. A thumb that drags past the rim pulls the stick along, so it
## stays under the thumb.
## A stick must pass this to count as the pad being used (not drift).
const PAD_DEADZONE := 0.5
const STICK_RADIUS := 90.0
const KNOB_RADIUS := 38.0
const STICK_HOME := Vector2(170, 560)
const STICK_ZONE_X := 560.0
## The Skill buttons that aim when dragged, and how far off the button's centre (a share of its radius) a thumb
## must go to aim.
const AIM_ACTIONS := ["special_1", "special_2", "super"]
const AIM_DRAG_SHARE := 0.5
## A short buzz when a button goes down (phones that can vibrate), in ms.
const HAPTIC_MS := 12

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
## What Interact would use now (shown on the button), or "" when nothing is in
## reach: the button is then hidden and can't be touched. Set by the scene.
var interact_name := "":
	set(value):
		if value != interact_name:
			interact_name = value
			if value == "":
				_release_action("interact")
			queue_redraw()

## The siege orders' icons (art/icons/menu/), by order, and their size as a share of the button's radius.
const ORDER_ICONS := [&"", &"order_push", &"order_hold", &"order_fall_back"]
const ORDER_ICON_SHARE := 1.1
## In a battle (set by its scene) the three order buttons show, the one in force lit (BattleConfig.ORDER_*, 0 none).
## They are the touch side of the `order` action: a tap gives the order, no wheel.
var battle_orders := false:
	set(value):
		if value != battle_orders:
			battle_orders = value
			queue_redraw()
var order_active := 0

# Ink buttons with a parchment rim; gold when pressed and for the Super button.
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
## A gamepad button or stick was used after the last touch.
var _pad_in_use := false
## The layout in use: button centers and radii and the stick.
var _centers: Array[Vector2] = []
var _radii: Array[float] = []
var _stick_radius := STICK_RADIUS
var _knob_radius := KNOB_RADIUS
var _stick_home := STICK_HOME
## Touches inside this rect, away from the buttons, steer the stick.
var _stick_zone := Rect2()


func _ready() -> void:
	_font = ThemeDB.fallback_font
	visible = wants_visible()
	_layout()
	get_viewport().size_changed.connect(_layout)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


func _on_joy_connection_changed(_device: int, _connected: bool) -> void:
	visible = wants_visible()


func _process(_delta: float) -> void:
	# The names follow the loadout and the weapon set in hand.
	if visible:
		if modulate.a != ViewSettings.touch_opacity_value():
			modulate.a = ViewSettings.touch_opacity_value()
		if _centers.size() > 0 and (_centers[0].x > VIEW.x * 0.5) == ViewSettings.touch_mirrored():
			_layout()
		queue_redraw()


## Hidden while a gamepad is the device in use: a pad is connected and was the
## last thing touched. A touch shows the buttons again, and so does unplugging.
func wants_visible() -> bool:
	if _pad_in_use and not Input.get_connected_joypads().is_empty():
		return false
	return _touched or DisplayServer.is_touchscreen_available()


## The 1280×720 view is always shown whole, with bars where the window's shape
## doesn't match.
static func fit_screen(root: Window) -> void:
	if root.content_scale_aspect != Window.CONTENT_SCALE_ASPECT_KEEP:
		root.set_deferred("content_scale_aspect", Window.CONTENT_SCALE_ASPECT_KEEP)


## Places the buttons and the stick.
func _layout() -> void:
	_centers.clear()
	_radii.clear()
	var mirrored := ViewSettings.touch_mirrored()
	for button in BUTTONS:
		_centers.append(mirror_point(button.at[0], mirrored))
		_radii.append(button.at[1])
	_stick_radius = STICK_RADIUS
	_knob_radius = KNOB_RADIUS
	_stick_home = mirror_point(STICK_HOME, mirrored)
	_stick_zone = Rect2(VIEW.x - STICK_ZONE_X if mirrored else 0.0, 0, STICK_ZONE_X, VIEW.y)
	modulate.a = ViewSettings.touch_opacity_value()
	release_all()


## A point of the right handed layout, flipped left to right for the left handed one.
static func mirror_point(p: Vector2, mirrored: bool) -> Vector2:
	return Vector2(VIEW.x - p.x, p.y) if mirrored else p


## Lets go of every button and the stick (e.g. when the menu opens).
func release_all() -> void:
	_held.clear()
	if bindings:
		bindings.touch_aim = Vector2.ZERO
	_stick_touch = -1
	_stick_center = _stick_home
	_set_stick(Vector2.ZERO)
	if bindings:
		bindings.touch_held.clear()
	queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion
			and absf(event.axis_value) > PAD_DEADZONE):
		_pad_in_use = true
		if visible:
			release_all()
			visible = false
		return
	if event is InputEventScreenTouch:
		_touched = true
		_pad_in_use = false
		visible = true
		var pos := _to_view(event.position)
		if event.pressed:
			_touch_down(event.index, pos)
		else:
			_touch_up(event.index)
		queue_redraw()
	elif event is InputEventScreenDrag and event.index == _stick_touch:
		drag_stick(_to_view(event.position))
		queue_redraw()
	elif event is InputEventScreenDrag and _held.has(event.index):
		drag_aim(event.index, _to_view(event.position))
		queue_redraw()


## The button under `pos`, or -1. The closest one wins where two overlap.
func button_at(pos: Vector2) -> int:
	var best := -1
	var best_distance := INF
	for b in BUTTONS.size():
		if not shown(b):
			continue
		var distance := pos.distance_to(_centers[b])
		if distance <= _radii[b] * 1.15 and distance / _radii[b] < best_distance:
			best = b
			best_distance = distance / _radii[b]
	return best


## Whether button `b` is on screen (Interact only while something is in reach; LT has no move yet, so its button
## stays off until the third Skill, and keeps its slot).
func shown(b: int) -> bool:
	if BUTTONS[b].has("order"):
		return battle_orders
	if BUTTONS[b].action == "defense":
		return false
	return BUTTONS[b].action != "interact" or interact_name != ""


## Lets go of an action held by a touch.
func _release_action(action: String) -> void:
	for index in _held.keys():
		if BUTTONS[_held[index]].action == action:
			_held.erase(index)
	if bindings:
		bindings.touch_held[action] = false


## The thumb is at `pos`: steers the stick, and pulls it along when the thumb
## goes past the rim.
func drag_stick(pos: Vector2) -> void:
	var offset := pos - _stick_center
	if offset.length() > _stick_radius:
		_stick_center += offset - offset.limit_length(_stick_radius)
		_stick_center = _stick_center.clamp(Vector2(_stick_radius, _stick_radius),
			VIEW - Vector2(_stick_radius, _stick_radius))
		offset = pos - _stick_center
	_set_stick(offset)


## A thumb held on a Skill button (LB, RB, RT) and dragged off it aims the cast: the direction from the button's
## centre once it is out of the inner half of the button (cast on release, SimInput.aim_dir).
func drag_aim(index: int, pos: Vector2) -> void:
	var b: int = _held[index]
	if bindings == null or not AIM_ACTIONS.has(BUTTONS[b].get("action", "")):
		return
	var offset := pos - _centers[b]
	bindings.touch_aim = offset.normalized() if offset.length() > _radii[b] * AIM_DRAG_SHARE else Vector2.ZERO


func _touch_down(index: int, pos: Vector2) -> void:
	var b := button_at(pos)
	if b != -1:
		var button: Dictionary = BUTTONS[b]
		if button.action == "menu":
			menu_pressed.emit()
			return
		if button.has("order"):
			order_picked.emit(int(button.order))
			_held[index] = b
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
		if bindings and AIM_ACTIONS.has(BUTTONS[_held[index]].get("action", "")):
			bindings.touch_aim = Vector2.ZERO
		if not BUTTONS[_held[index]].has("order"):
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
## Specials and the Super (empty when the slot is), Block for the Unique
## button while a shield is in hand. Second value: whether it can be used now (a Skill needs a
## weapon of its class in hand).
func button_name(action: String) -> Array:
	if name_overrides.has(action):
		return [name_overrides[action], true]
	if action == "interact":
		return [interact_name, true]
	if NAMES.has(action):
		return [NAMES[action], true]
	var f: FighterState = sim.fighters[fighter] if sim and fighter < sim.fighters.size() else null
	if f == null:
		return ["", true]
	var skill: ActionData = null
	match action:
		"unique":
			return ["Block" if sim.weapon_of(f).defense != null else "Unique", true]
		"special_1", "special_2":
			var k := 0 if action == "special_1" else 1
			var specials := f.specials()
			skill = specials[k] if k < specials.size() else null
		"super":
			var supers := f.supers()
			skill = supers[0] if not supers.is_empty() else null
	if skill == null:
		return ["", false]
	return [skill.display_name, sim.has_class_for(f, skill)]


func _draw() -> void:
	draw_circle(_stick_center, _stick_radius, _fill)
	draw_arc(_stick_center, _stick_radius, 0.0, TAU, 48, _outline, 2.0)
	var knob_fill := _fill_pressed if _stick_touch != -1 else _fill
	draw_circle(_stick_center + _stick_offset, _knob_radius, knob_fill)
	draw_arc(_stick_center + _stick_offset, _knob_radius, 0.0, TAU, 32, _outline, 2.0)

	var pressed := _held.values()
	for b in BUTTONS.size():
		if not shown(b):
			continue
		var button: Dictionary = BUTTONS[b]
		var center := _centers[b]
		var r := _radii[b]
		var outline := _gauge_outline if GAUGE_MOVES.has(button.action) else _outline
		var down: bool = pressed.has(b) or demo_actions.has(button.action) or (button.has("order") and int(button.order) == order_active)
		draw_circle(center, r, _fill_pressed if down else _fill)
		draw_arc(center, r, 0.0, TAU, 32, outline, maxf(2.0, r * 0.05))
		var named := button_name(button.action)
		if button.has("order"):
			# A siege order: its icon over its name.
			var icon := ItemIcons.menu_texture(ORDER_ICONS[int(button.order)])
			if icon != null:
				var side := r * ORDER_ICON_SHARE
				draw_texture_rect(icon, Rect2(center + Vector2(-side / 2.0, -side * 0.62), Vector2(side, side)), false)
			_draw_name(center + Vector2(0, r * 0.5), named[0], r, _name)
			continue
		var pad_size := int(r * (0.42 if button.pad.length() <= 2 else 0.3))
		if named[0] == "":
			_centered(center + Vector2(0, pad_size * 0.35), button.pad, pad_size, r, _dim)
			continue
		_centered(center + Vector2(0, -r * 0.12), button.pad, pad_size, r, _label if named[1] else _dim)
		_draw_name(center + Vector2(0, r * 0.32), named[0], r, _name if named[1] else _dim)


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
