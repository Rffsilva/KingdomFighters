class_name QuestRow
extends Button
## One quest as a row of pictures (polish round 7, pictures over text), used by
## the Helper's Quests tab and the quest log: the emblem of the stop it sends
## you to (QuestIcons, the same stop as the guide arrow), its name, its
## progress as pips or a bar with the count second, its reward as chips, and a
## mark for its state: a green "+" to take, a padlock for one that comes later,
## a gold flag and a gold edge for the tracked one, a gold tick when done.
## The description is shown on focus by the window that holds the row.

enum State { AVAILABLE, LATER, TAKEN, TRACKED, DONE }

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
## The emblem's side and the row's least height, in px.
const ICON := 48
## On a phone the emblem and the chips grow (the window is drawn at about half size).
const PHONE_ICON := 62
const MIN_HEIGHT := 60
## The tracked row's gold edge, in px.
const EDGE := 5
const PIP := 15
const BAR_HEIGHT := 10

var quest: QuestBook.Quest
var state := State.TAKEN
## The emblem (an ItemIcon: its tick marks a done quest, its padlock a later one).
var icon_view: ItemIcon
var name_label: Label
## Pips or a bar, and the count beside it (null when the quest has no count to show).
var meter: Control
var count_label: Label
var reward_box: HBoxContainer
var _margin: MarginContainer
var _mark: Control


## A row for `q` in `state`, its progress `have` (x of y; y <= 1 shows none),
## `count` the count's words ("2 / 5"), `pips` whether it is drawn as pips.
func _init(q: QuestBook.Quest = null, row_state := State.TAKEN, have := Vector2i.ZERO, count := "",
		pips := false, texture: Texture2D = null, title := "", rewards: Control = null) -> void:
	quest = q
	state = row_state
	focus_mode = Control.FOCUS_ALL
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	clip_contents = false
	_margin = MarginContainer.new()
	_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["top", "bottom"]:
		_margin.add_theme_constant_override("margin_" + side, 6)
	_margin.add_theme_constant_override("margin_left", 10 + EDGE)
	_margin.add_theme_constant_override("margin_right", 12)
	add_child(_margin)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 12)
	_margin.add_child(line)
	var holder := Control.new()
	var side := PHONE_ICON if UiTheme.small_screen() else ICON
	holder.custom_minimum_size = Vector2(side, side)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(holder)
	icon_view = ItemIcon.new()
	icon_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon_view.set_emblem(texture if texture != null else QuestIcons.texture(q))
	icon_view.set_flags(state == State.LATER, false, state == State.DONE)
	holder.add_child(icon_view)
	_mark = Control.new()
	_mark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark.draw.connect(_draw_mark)
	holder.add_child(_mark)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation", 3)
	line.add_child(words)
	name_label = Label.new()
	name_label.text = title if title != "" else (q.title if q else "")
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.add_theme_font_size_override("font_size", 17)
	name_label.add_theme_color_override("font_color", _name_color())
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(name_label)
	if have.y > 1 and state in [State.TAKEN, State.TRACKED]:
		var strip := HBoxContainer.new()
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.add_theme_constant_override("separation", 8)
		words.add_child(strip)
		meter = Meter.new(have, pips)
		meter.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if pips else Control.SIZE_EXPAND_FILL
		meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		strip.add_child(meter)
		count_label = Label.new()
		count_label.text = count
		count_label.add_theme_font_size_override("font_size", 14)
		count_label.add_theme_color_override("font_color", STYLE.bone)
		count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.add_child(count_label)
	reward_box = rewards if rewards != null else (QuestIcons.reward_row(q, QuestIcons.chip_size(), QuestIcons.chip_font()) if q else HBoxContainer.new())
	reward_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if state == State.DONE:
		reward_box.modulate = Color(1, 1, 1, 0.45)
	line.add_child(reward_box)
	_margin.minimum_size_changed.connect(_fit)
	focus_entered.connect(_mark.queue_redraw)
	_fit()


## A row for quest `q` of `sheet` (its progress read with `ctx`).
static func of(q: QuestBook.Quest, sheet: CharacterSheet, ctx: QuestBook.Context) -> QuestRow:
	var st := state_of(sheet, q)
	var have := QuestIcons.progress(sheet, q, ctx)
	var count := QuestIcons.progress_text(sheet, q, ctx)
	if count == "":
		have.y = 0
	var row := QuestRow.new(q, st, have, count, QuestIcons.as_pips(q))
	row.tooltip_text = ("Take: " if st == State.AVAILABLE else "") + q.title
	return row


## Where quest `q` stands for `sheet`.
static func state_of(sheet: CharacterSheet, q: QuestBook.Quest) -> State:
	if QuestBook.is_done(sheet, q):
		return State.DONE
	if not QuestBook.is_accepted(sheet, q):
		return State.AVAILABLE if q.side else State.LATER
	return State.TRACKED if q == QuestBook.active(sheet) else State.TAKEN


## The row is as tall as what it holds (the name wraps on a narrow phone row).
func _fit() -> void:
	custom_minimum_size.y = maxf(MIN_HEIGHT, _margin.get_combined_minimum_size().y)


func _name_color() -> Color:
	match state:
		State.TRACKED:
			return STYLE.grace_pale
		State.DONE, State.LATER:
			return Color(STYLE.bone, 0.6)
	return STYLE.bone


func _draw() -> void:
	if state == State.TRACKED:
		draw_rect(Rect2(Vector2(2, 3), Vector2(EDGE, size.y - 6)), STYLE.grace)


## The state's mark on the emblem: a "+" to take, a gold flag for the tracked
## one (the tick and the padlock are the ItemIcon's own).
func _draw_mark() -> void:
	var s := _mark.size.x
	match state:
		State.AVAILABLE:
			var c := Vector2(s - s * 0.16, s * 0.16)
			var r := s * 0.17
			_mark.draw_circle(c, r + 1.5, STYLE.ink)
			_mark.draw_circle(c, r, STYLE.stamina)
			var w := maxf(2.0, s * 0.06)
			_mark.draw_line(c - Vector2(r * 0.6, 0), c + Vector2(r * 0.6, 0), STYLE.bone, w)
			_mark.draw_line(c - Vector2(0, r * 0.6), c + Vector2(0, r * 0.6), STYLE.bone, w)
		State.TRACKED:
			var o := Vector2(s - s * 0.3, s * 0.04)
			var pole := Rect2(o, Vector2(maxf(2.0, s * 0.05), s * 0.36))
			var flag := PackedVector2Array([o + Vector2(pole.size.x, 0), o + Vector2(pole.size.x + s * 0.22, s * 0.08),
				o + Vector2(pole.size.x, s * 0.16)])
			_mark.draw_rect(pole.grow(1.5), STYLE.ink)
			_mark.draw_colored_polygon(PackedVector2Array([flag[0] + Vector2(-1, -2), flag[1] + Vector2(2, 0), flag[2] + Vector2(-1, 2)]), STYLE.ink)
			_mark.draw_rect(pole, STYLE.grace_pale)
			_mark.draw_colored_polygon(flag, STYLE.grace)


## How far a quest is: pips for a small count, a bar for the rest.
class Meter:
	extends Control
	var have := Vector2i.ZERO
	var pips := false

	func _init(value: Vector2i, as_pips: bool) -> void:
		have = value
		pips = as_pips
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(value.y * (PIP + 6) if pips else 60, PIP if pips else BAR_HEIGHT)

	func _draw() -> void:
		if pips:
			for k in have.y:
				var c := Vector2(PIP * 0.5 + k * (PIP + 6), size.y * 0.5)
				var d := PackedVector2Array([c + Vector2(0, -PIP * 0.5), c + Vector2(PIP * 0.5, 0), c + Vector2(0, PIP * 0.5), c + Vector2(-PIP * 0.5, 0)])
				draw_colored_polygon(d, STYLE.ink)
				var inner := PackedVector2Array()
				for p in d:
					inner.append(c + (p - c) * 0.7)
				draw_colored_polygon(inner, STYLE.grace if k < have.x else STYLE.grace_dark.darkened(0.45))
			return
		var r := Rect2(Vector2(0, (size.y - BAR_HEIGHT) * 0.5), Vector2(size.x, BAR_HEIGHT))
		draw_rect(r, STYLE.ink)
		var fill := r.grow(-2)
		fill.size.x *= clampf(float(have.x) / maxf(1.0, have.y), 0.0, 1.0)
		draw_rect(r.grow(-2), STYLE.stone_light)
		if fill.size.x > 0:
			draw_rect(fill, STYLE.grace)
		draw_rect(r, STYLE.grace_dark, false, 1.0)
