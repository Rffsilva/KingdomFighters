class_name TimelineTile
extends Button
## A tile of the Timeline Manager's window (polish round 7, 2026-11-12): a field boss's face, or the land's
## great clock, with its state drawn instead of written. A boss tile: standing (the face in colour, no badge),
## fallen (the face greyed, its brazier burning at the outpost) or rewound on this visit (the face in colour under
## an hourglass, a glass-blue rim). A clock tile: the great clock, dim when no boss of the land has fallen, ringed
## in red while it waits for the second strike, with how many braziers it would put out. The name and the action
## are the window's detail column; the tile only shows. View only.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const HOURGLASS: Texture2D = preload("res://art/icons/menu/hourglass.png")
const CLOCK: Texture2D = preload("res://art/icons/menu/great_clock.png")
const BRAZIER_LIT: Texture2D = preload("res://art/icons/menu/brazier_lit.png")

enum Kind { BOSS, CLOCK }
enum State { STANDING, FALLEN, REWOUND }

## How big a badge is, as a share of the tile's side.
const BADGE := 0.36
## How dark and grey a fallen boss's face is.
const FALLEN_SATURATION := 0.1
const FALLEN_BRIGHTNESS := 0.72

var kind := Kind.BOSS
var state := State.STANDING
## Whether pressing the tile does something (a fallen boss, a clock with a fallen boss in its land).
var available := false
## A clock waiting for its second strike.
var pending := false
## How many braziers the clock would put out.
var count := 0
## The land's colour: the rim of a standing boss and of the clock.
var land_color := Color.WHITE
var portrait: Texture2D
var _grey: Texture2D

static var _grey_cache := {}


func _init(side := 88) -> void:
	custom_minimum_size = Vector2(side, side)
	focus_mode = Control.FOCUS_ALL
	for s in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	mouse_entered.connect(grab_focus)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


## A field boss's tile: its face from `path` (art/icons/bosses/<unit id>.png).
static func boss(path: String, s: State, color: Color, side := 88) -> TimelineTile:
	var t := TimelineTile.new(side)
	t.kind = Kind.BOSS
	t.state = s
	t.available = s == State.FALLEN
	t.land_color = color
	t.portrait = load(path) if ResourceLoader.exists(path) else null
	if s == State.FALLEN and t.portrait:
		t._grey = greyed(path, t.portrait)
	return t


## A land's great clock: `fallen` of its bosses would stand again.
static func clock(fallen: int, waiting: bool, color: Color, side := 88) -> TimelineTile:
	var t := TimelineTile.new(side)
	t.kind = Kind.CLOCK
	t.count = fallen
	t.available = fallen > 0
	t.pending = waiting
	t.land_color = color
	return t


static func greyed(path: String, tex: Texture2D) -> Texture2D:
	if _grey_cache.has(path):
		return _grey_cache[path]
	var img := tex.get_image()
	if img == null:
		return tex
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.adjust_bcs(FALLEN_BRIGHTNESS, 1.0, FALLEN_SATURATION)
	var out := ImageTexture.create_from_image(img)
	_grey_cache[path] = out
	return out


func _rim() -> Color:
	if kind == Kind.CLOCK:
		if pending:
			return STYLE.health
		return STYLE.grace if available else Color(STYLE.stone_light, 0.9)
	match state:
		State.FALLEN:
			return STYLE.grace_dark
		State.REWOUND:
			return STYLE.parry
	return land_color


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, STYLE.icon_back)
	# The land's ground under the face, a band at the bottom (the boss stands in its land).
	draw_rect(Rect2(0, size.y * 0.62, size.x, size.y * 0.38), Color(land_color, 0.35))
	var inner := r.grow(-3)
	var b := size.x * BADGE
	if kind == Kind.BOSS:
		var tex: Texture2D = _grey if state == State.FALLEN and _grey else portrait
		if tex:
			draw_texture_rect(tex, inner, false)
		if state == State.FALLEN:
			draw_texture_rect(BRAZIER_LIT, Rect2(size.x - b - 2, size.y - b - 2, b, b), false)
		elif state == State.REWOUND:
			draw_texture_rect(HOURGLASS, Rect2(size.x - b - 2, 2, b, b), false)
	else:
		var glyph := inner.grow(-size.x * 0.1)
		draw_texture_rect(CLOCK, glyph, false, Color.WHITE if available else Color(1, 1, 1, 0.3))
		if available:
			# The braziers it would put out: a lit brazier and the count, bottom right.
			var bb := b * 0.85
			draw_texture_rect(BRAZIER_LIT, Rect2(size.x - bb * 1.9, size.y - bb - 2, bb, bb), false)
			var font := get_theme_default_font()
			var fs := int(bb * 0.8)
			draw_string_outline(font, Vector2(size.x - bb * 0.95, size.y - 6), "%d" % count,
				HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, STYLE.ink)
			draw_string(font, Vector2(size.x - bb * 0.95, size.y - 6), "%d" % count,
				HORIZONTAL_ALIGNMENT_LEFT, -1, fs, STYLE.grace_pale)
	draw_rect(r.grow(-1), _rim(), false, 3.0 if pending or state == State.REWOUND else 2.0)
	if has_focus():
		FocusRing.draw_on(self, r)
