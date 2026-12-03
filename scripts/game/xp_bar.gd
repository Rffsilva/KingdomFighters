class_name XpBar
extends Control
## The experience bar (2026-10-25): a thin bar along the bottom of the screen
## with the level, the XP held toward the next level and, once a level is
## waiting for its points, a hint to visit the Trainer. `show_values` is cheap
## to call every tick: it only redraws when a number changed. A gain pops up as
## "+N XP" for a moment (docs/design/experience.md).

const TouchControls := preload("res://scripts/game/touch_controls.gd")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const BAR_HEIGHT := 5.0
const MARGIN := 16.0
const FONT_SIZE := 13
const GAIN_TICKS := 150
const FADE_TICKS := 40
const DEEP_OFFSET := 16.0
const ArenaViewScript := preload("res://scripts/game/arena_view.gd")

var _level := -1
## The Kingdom's level for the chip at the right end (0 hides it).
var _kingdom := 0
## The best Depth of the Deep this character cleared, drawn as an hourglass and a number beside the Kingdom chip (0 hides it).
var _deep := 0
## The dish the member is fed with (Trades step 2), drawn as its picture left of the Deep chip ("" hides it).
var _fed := &""
var _xp := 0
var _need := 0
var _waiting := 0
var _gain := 0
var _extra := 0
var _gain_ticks := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


## The level, the XP toward the next, the XP that level takes (0 at the highest
## level) and how many earned levels wait for the Trainer.
func show_values(level: int, xp: int, need: int, waiting: int) -> void:
	if level == _level and xp == _xp and need == _need and waiting == _waiting:
		return
	if _level == level and xp > _xp:
		_gain += xp - _xp
		_gain_ticks = GAIN_TICKS
	_level = level
	_xp = xp
	_need = need
	_waiting = waiting
	queue_redraw()


## The Kingdom's level, drawn as an icon and a number at the bar's right end.
func show_kingdom(level: int) -> void:
	if level == _kingdom:
		return
	_kingdom = level
	queue_redraw()


## The dish the member ate and has not used yet (&"" for none).
func show_fed(dish: StringName) -> void:
	if dish == _fed:
		return
	_fed = dish
	queue_redraw()


## The character's best Depth of the Deep (docs/design/the-deep.md), an hourglass and a number on the banner.
func show_deep(depth: int) -> void:
	if depth == _deep:
		return
	_deep = depth
	queue_redraw()


## The bar for a character's sheet, with `extra` XP earned and not added yet.
func show_sheet(sheet: CharacterSheet, rules: StatRules, config: XpConfig, extra := 0) -> void:
	if extra > _extra:
		_gain += extra - _extra
		_gain_ticks = GAIN_TICKS
	_extra = extra
	var now := XpRules.add_xp(config, sheet.level, sheet.xp, extra, rules.max_level)
	var waiting := maxi(int(now[0]) - sheet.picked(), 0)
	show_values(int(now[0]), int(now[1]), XpRules.xp_to_next(config, int(now[0]), rules.max_level), waiting)


func _physics_process(_delta: float) -> void:
	if _gain_ticks > 0:
		_gain_ticks -= 1
		if _gain_ticks == 0:
			_gain = 0
		queue_redraw()


func _draw() -> void:
	if _level < 0:
		return
	var font := ThemeDB.fallback_font
	var w := size.x - MARGIN * 2.0
	var y := size.y - (BAR_HEIGHT + 4.0)
	draw_rect(Rect2(MARGIN, y, w, BAR_HEIGHT), STYLE.ink)
	var fill := 1.0 if _need <= 0 else clampf(float(_xp) / float(_need), 0.0, 1.0)
	draw_rect(Rect2(MARGIN, y, w * fill, BAR_HEIGHT), STYLE.grace)
	var text := "Lv %d" % _level
	if _need > 0:
		text += "   %d / %d XP" % [_xp, _need]
	else:
		text += "   Highest level"
	if _waiting > 0:
		text += "   Level up! Visit the Trainer"
	draw_string(font, Vector2(MARGIN, y - 4.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.hud_text(FONT_SIZE),
			STYLE.grace_pale)
	if _kingdom > 0:
		var icon := ItemIcons.menu_texture(&"kingdom")
		var label := str(_kingdom)
		var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.hud_text(FONT_SIZE)).x
		var right := size.x - MARGIN
		draw_string(font, Vector2(right - tw, y - 4.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.hud_text(FONT_SIZE), STYLE.grace)
		if icon:
			draw_texture_rect(icon, Rect2(right - tw - 24.0, y - 20.0, 20.0, 20.0), false, STYLE.grace)
	if _deep > 0:
		var label := str(_deep)
		var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.hud_text(FONT_SIZE)).x
		var right := size.x - MARGIN - DEEP_OFFSET - (_kingdom_width(font) if _kingdom > 0 else 0.0)
		draw_string(font, Vector2(right - tw, y - 4.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.hud_text(FONT_SIZE), STYLE.grace)
		_draw_hourglass(Vector2(right - tw - 12.0, y - 11.0), 16.0)
	if _fed != &"":
		var shift := _kingdom_width(font) if _kingdom > 0 else 0.0
		shift += (font.get_string_size(str(_deep), HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.hud_text(FONT_SIZE)).x + DEEP_OFFSET + 16.0) if _deep > 0 else 0.0
		DishIcons.draw(self, Vector2(size.x - MARGIN - shift - 24.0, y - 10.0), 22.0, _fed, STYLE)
	if _gain_ticks > 0:
		var fade := clampf(float(_gain_ticks) / FADE_TICKS, 0.0, 1.0)
		var tint := STYLE.grace_pale
		tint.a = fade
		draw_string(font, Vector2(MARGIN, y - 8.0 + FONT_SIZE), "+%d XP" % _gain,
				HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.hud_text(FONT_SIZE) + 2, tint)


## The room the Kingdom chip takes at the right end (its icon and number).
func _kingdom_width(font: Font) -> float:
	return font.get_string_size(str(_kingdom), HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.hud_text(FONT_SIZE)).x + 24.0


## The HUD's hourglass glyph (the Delayed damage one) `size` px across, centred on `at`.
func _draw_hourglass(at: Vector2, size_px: float) -> void:
	for shape in ArenaViewScript.glyph_shapes(&"delayed"):
		var pts := PackedVector2Array()
		for p in shape:
			pts.append(at + p * size_px * 0.5)
		draw_colored_polygon(pts, STYLE.grace)
