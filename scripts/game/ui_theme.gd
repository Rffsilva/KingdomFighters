class_name UiTheme
extends RefCounted
## Builds the menus' Theme from an ArtStyle: ink panels with a gold rim,
## parchment text, worn stone buttons that light up gold on focus.
## See docs/design/art-style.md.


## The text size of every menu label and button without a size of its own, and
## the room above and below a button's text (a button is about 44 px tall, enough
## for a fingertip).
const TEXT_SIZE := 18
const BUTTON_PAD := 9
## The size of a screen's title (the Settings, Info, Kingdom, Tutorial, ... pages).
const TITLE_SIZE := 26
## The button padding of crowded screens (the Celestial Blacksmith and Kingdom Bank).
const COMPACT_PAD := 4
## Below this window scale (a phone in landscape) menus get larger buttons and text.
const SMALL_SCREEN_SCALE := 0.8
## The height a finger needs, in real pixels, and how many pixels a button may grow.
const TOUCH_TARGET := 44.0
const TOUCH_BOOST_MAX := 28.0
const TOUCH_TEXT_BOOST := 4
## On a phone no menu text is smaller than this many real pixels (`TouchText`),
## up to TOUCH_TEXT_MOST view pixels (review 2026-11-06: body text was 7 px).
const TOUCH_TEXT_REAL := 10.0
const TOUCH_TEXT_MOST := 20
## The window style: its header band's height, how much lighter than ink its
## fill is, and its drop shadow (`_panel`).
const PANEL_HEADER := 5
const PANEL_LIFT := 0.25
const PANEL_SHADOW := 10
const PANEL_SHADOW_ALPHA := 0.55
## A swatch or stepper button on a phone: real pixels wide, view pixels at most.
const TOUCH_SQUARE := 32.0
const TOUCH_SQUARE_MAX := 60.0


## `pad` is the room above and below a button's text; crowded screens (the
## Blacksmith's panels) pass a smaller one.
static func build(style: ArtStyle, pad := BUTTON_PAD) -> Theme:
	var t := Theme.new()
	t.default_font_size = TEXT_SIZE + touch_text_boost()
	pad += touch_pad_boost()
	t.set_stylebox("panel", "PanelContainer", _panel(style))
	t.set_stylebox("panel", "TabContainer", _box(Color(style.void_color, 0.9), style.grace_dark, 1, 10))

	var normal := _padded(pad, _box(style.stone, style.ink, 2, 6))
	var hover := _padded(pad, _box(style.stone_light, style.grace_dark, 2, 6))
	var pressed := _padded(pad, _box(style.grace_dark, style.grace, 2, 6))
	# Focus must show on a plain and on a toggled (gold) button: a light wash
	# and a thick pale border.
	var focus := _padded(pad, _box(Color(style.grace_pale, 0.18), style.grace_pale, 3, 6))
	for type in ["Button", "OptionButton", "CheckBox", "CheckButton"]:
		t.set_stylebox("normal", type, normal)
		t.set_stylebox("hover", type, hover)
		# A toggled check stays a plain button; its switch shows the state.
		var down := hover if type.begins_with("Check") else pressed
		t.set_stylebox("pressed", type, down)
		t.set_stylebox("hover_pressed", type, down)
		t.set_stylebox("focus", type, focus)
		t.set_stylebox("disabled", type, _padded(pad, _box(style.stone_dark, style.ink, 2, 6)))
		t.set_color("font_color", type, style.bone)
		t.set_color("font_hover_color", type, style.grace_pale)
		t.set_color("font_pressed_color", type, style.grace_pale)
		t.set_color("font_focus_color", type, style.grace_pale)
		t.set_color("font_hover_pressed_color", type, style.grace_pale)

	# A text field is a sunk box that lights up gold while typing.
	t.set_stylebox("normal", "LineEdit", _box(style.stone_dark, style.grace_dark, 2, 10))
	t.set_stylebox("focus", "LineEdit", _box(style.stone_dark, style.grace, 2, 10))
	t.set_stylebox("read_only", "LineEdit", _box(style.stone_dark, style.ink, 2, 10))
	t.set_color("font_color", "LineEdit", style.bone)
	t.set_color("font_placeholder_color", "LineEdit", Color(style.bone, 0.45))
	t.set_color("caret_color", "LineEdit", style.grace_pale)

	t.set_stylebox("tab_selected", "TabContainer", _tab(style.grace_dark, style.grace))
	t.set_stylebox("tab_hovered", "TabContainer", _tab(style.stone_light, style.grace_dark))
	t.set_stylebox("tab_unselected", "TabContainer", _tab(style.stone_dark, style.ink))
	t.set_stylebox("tab_focus", "TabContainer", _box(Color.TRANSPARENT, style.grace, 2, 6))
	t.set_color("font_selected_color", "TabContainer", style.grace_pale)
	t.set_color("font_hovered_color", "TabContainer", style.bone)
	t.set_color("font_unselected_color", "TabContainer", Color(style.bone, 0.6))

	# A scroll bar must be seen (round 7, 2026-11-12): a wide gold grabber on a dark
	# track, so a text box that holds more than it shows says so, on touch too.
	var track := _box(Color(style.void_color, 0.6), Color.TRANSPARENT, 0, 0)
	track.content_margin_left = 7
	track.content_margin_right = 7
	track.content_margin_top = 7
	track.content_margin_bottom = 7
	for bar in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", bar, track)
		t.set_stylebox("scroll_focus", bar, track)
		t.set_stylebox("grabber", bar, _box(style.grace_dark, style.grace_dark, 0, 7))
		t.set_stylebox("grabber_highlight", bar, _box(style.grace, style.grace, 0, 7))
		t.set_stylebox("grabber_pressed", bar, _box(style.grace_pale, style.grace_pale, 0, 7))

	t.set_stylebox("panel", "PopupMenu", _box(style.ink, style.grace_dark, 2, 6))
	t.set_color("font_color", "PopupMenu", style.bone)
	t.set_color("font_hover_color", "PopupMenu", style.grace_pale)
	t.set_stylebox("hover", "PopupMenu", _box(style.grace_dark, style.grace_dark, 0, 4))
	t.set_color("font_color", "Label", style.bone)
	if style.title_font:
		t.set_type_variation("TitleLabel", "Label")
		t.set_font("font", "TitleLabel", style.title_font)
		t.set_color("font_color", "TitleLabel", style.grace)
	return t


## How much the window is scaled down from the 1280 x 720 the menus are laid
## out for (1 on a desktop, about 0.54 on a landscape phone).
static func screen_scale() -> float:
	var size := DisplayServer.window_get_size()
	if size.x <= 0 or size.y <= 0:
		return 1.0
	return minf(float(size.x) / 1280.0, float(size.y) / 720.0)


## Whether the window is a phone's: the menus then drop what is not needed to
## act (key hints on buttons, the vitals strip) so every button stays on screen.
static func small_screen() -> bool:
	return screen_scale() < SMALL_SCREEN_SCALE


## A button's text with its key hint ("Close  (Esc / Menu)"); on a small screen
## just the word, since a phone has no Esc and the hint takes width.
static func keyed(word: String, hint: String) -> String:
	return word if small_screen() else "%s  (%s)" % [word, hint]


## The one way out of a menu (round 7, rule in the controller-menus skill).
## "Back" inside a flow of pages (main menu pages, creator steps, account
## pages): the pad button B and Esc. "Close" on a window opened over the game
## (NPC windows, the Armory): Esc and the Menu button, or the `hint` of the
## button that really leaves it. A pause menu keeps "Resume". On a phone the
## brackets go, there is no Esc.
const LEAVE_BACK := "Back"
const LEAVE_CLOSE := "Close"


static func back_text(hint := "") -> String:
	return keyed(LEAVE_BACK, hint if hint != "" else "Esc / %s" % Gamepads.button_name(JOY_BUTTON_B))


static func close_text(hint := "") -> String:
	return keyed(LEAVE_CLOSE, hint if hint != "" else "Esc / %s" % Gamepads.button_name(JOY_BUTTON_START))


## The fight HUD on a phone (to-do sweep 2026-11-12: its bars' text was 7 real
## pixels at 844x390): each corner's group of the HUD (ArenaView) grows about its
## own corner until the bars' text (HUD_BAR_TEXT) reaches touch_min_text(), at
## most HUD_TOUCH_MOST. HUD_BARS_END is where the bars end on the right at 1x.
const HUD_TOUCH_MOST := 1.4
const HUD_BAR_TEXT := 14
const HUD_BARS_END := 260.0


## 1 on a desktop, about 1.36 on a 844 x 390 phone.
static func hud_scale() -> float:
	return hud_scale_at(screen_scale())


## hud_scale for a window scaled by `scale` (tests).
static func hud_scale_at(scale: float) -> float:
	var least := touch_min_text_at(scale)
	if least <= 0:
		return 1.0
	return clampf(float(least) / HUD_BAR_TEXT, 1.0, HUD_TOUCH_MOST)


## A HUD text size, at least touch size on a phone (scene overlays: the
## dungeon's and the land's title lines, the quest note).
static func hud_text(size: int) -> int:
	return maxi(size, touch_min_text())


## Where the HUD's bars end on the right, in view pixels: a note drawn beside
## them starts past this.
static func hud_bars_end() -> float:
	return HUD_BARS_END * hud_scale()


## Extra button padding on a small screen, so a button is about TOUCH_TARGET
## real pixels tall (capped, the menus have to fit). 0 on a desktop.
static func touch_pad_boost() -> int:
	var scale := screen_scale()
	if scale >= SMALL_SCREEN_SCALE:
		return 0
	return int(minf(TOUCH_TARGET / scale - TOUCH_TARGET, TOUCH_BOOST_MAX) / 2.0)


## Extra text size on a small screen: 18 px text is 10 real pixels on a phone.
static func touch_text_boost() -> int:
	return 0 if screen_scale() >= SMALL_SCREEN_SCALE else TOUCH_TEXT_BOOST


## The smallest menu text on a small screen, in view pixels (TouchText raises
## anything smaller). 0 on a desktop.
static func touch_min_text() -> int:
	return touch_min_text_at(screen_scale())


## touch_min_text for a window scaled by `scale` (tests).
static func touch_min_text_at(scale: float) -> int:
	if scale >= SMALL_SCREEN_SCALE:
		return 0
	return mini(int(ceil(TOUCH_TEXT_REAL / scale)), TOUCH_TEXT_MOST)


## A fixed-size touch target (a swatch, a stepper button) grown on a small
## screen so it measures TOUCH_SQUARE real pixels, up to TOUCH_SQUARE_MAX
## view pixels. Unchanged on a desktop.
static func touch_square(base: int) -> int:
	var scale := screen_scale()
	if scale >= SMALL_SCREEN_SCALE:
		return base
	return maxi(base, int(minf(TOUCH_SQUARE / scale, TOUCH_SQUARE_MAX)))


static func _padded(pad: int, b: StyleBoxFlat) -> StyleBoxFlat:
	b.content_margin_top = pad
	b.content_margin_bottom = pad
	return b


static func _box(fill: Color, border: Color, width: int, margin: int) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.border_color = border
	b.set_border_width_all(width)
	b.set_corner_radius_all(3)
	b.set_content_margin_all(margin)
	return b


static func _tab(fill: Color, border: Color) -> StyleBoxFlat:
	var b := _box(fill, border, 2, 8)
	b.content_margin_left = 16
	b.content_margin_right = 16
	return b


## A window (review 2026-11-06: every panel was a flat dark box with a thin
## gold line): a heavier gold band along its top like a header, an inner shade
## from a slightly lighter fill with a dark inner line, and a soft drop shadow so
## it lifts off the game behind it.
static func _panel(style: ArtStyle) -> StyleBoxFlat:
	var b := _box(style.ink.lerp(style.stone_dark, PANEL_LIFT), style.grace_dark, 2, 14)
	b.border_width_top = PANEL_HEADER
	b.content_margin_top = 14 + PANEL_HEADER - 2
	b.shadow_color = Color(style.void_color, PANEL_SHADOW_ALPHA)
	b.shadow_size = PANEL_SHADOW
	b.shadow_offset = Vector2(0, 3)
	b.set_corner_radius_all(4)
	return b
