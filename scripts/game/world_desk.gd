class_name WorldDesk
extends CanvasLayer
## The outpost's two windows in the Open World (to-do sweep 2026-11-12: they were panels drawn over the world, the
## board left on a timer and neither had a Close): the **Quartermaster** (what a restock fills, its price as a gold
## chip, Restock and Close) and the **bounty board** (a picture row per job: the job's mark, its line, its gold and
## jewel as chips and whether it is done or paid; Claim and Close). The world goes on behind it (an Online party
## never pauses); the character stands while it is open (world.gd). Walking away closes it. View only: what a press
## does is the world's (`restock_pressed`, `claim_pressed`).
## Gamepad: D-pad, A to press, B or Start closes. Keyboard: arrows, Enter, Esc. Touch: tap, Close.

signal closed
signal restock_pressed
signal claim_pressed

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const WIDTH := 640
## The picture at the head of a board row, and the chips' icons.
const MARK := 44
const MARK_PHONE := 60
const CHIP := 28
## A bounty kind's mark (art/icons/menu/<key>.png); a field boss shows its face.
const KIND_MARKS := {
	&"clear_camp": &"soldier_grunt",
	&"beat_fighter": &"rank_fighter",
	&"light_mast": &"brazier_lit",
	&"patrols": &"soldier_champion",
}

enum Kind { NONE, QUARTERMASTER, BOARD }

var kind := Kind.NONE
var _root: Control
var _title: Label
var _body: VBoxContainer
var _note: Label
var _action: Button
var _close: Button
## Each board row's mark, for tests: one TextureRect a job.
var marks: Array[TextureRect] = []


func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _root == null:
		_build()


func is_open() -> bool:
	return _root != null and _root.visible


## The Quartermaster: `cost` gold refills Health, Stamina and Specials; `hurt` whether there is anything to fill;
## `note` a line under it (what he said last).
func open_quartermaster(cost: int, hurt: bool, note := "") -> void:
	_ensure()
	kind = Kind.QUARTERMASTER
	_title.text = "Quartermaster"
	_clear()
	var row := _row()
	for k in [PickupState.Kind.HEALTH_POTION, PickupState.Kind.RECALL_POTION]:
		row.add_child(_icon(ItemIcons.potion_texture(k), _mark_side()))
	var words := Label.new()
	words.text = "Health, Stamina and Specials, full"
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(words)
	row.add_child(_chip(ItemIcons.gold_texture(), str(cost), STYLE.grace_pale))
	_action.text = "Restock" if hurt else "You look fine"
	_action.disabled = not hurt
	_action.visible = true
	_note.text = note
	open()


## The bounty board: `jobs` are [{text, gold, jewel (ChestLoot.Jewel), state ("", "done", "paid"), mark
## (Texture2D)}]; Claim shows while one is done.
func open_board(board_name: String, jobs: Array, note := "") -> void:
	_ensure()
	kind = Kind.BOARD
	_title.text = board_name
	_clear()
	var ready := 0
	for job in jobs:
		var row := _row()
		var mark := _icon(job.get("mark"), _mark_side())
		marks.append(mark)
		row.add_child(mark)
		var words := Label.new()
		words.text = str(job.text)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var state: String = job.get("state", "")
		if state == "paid":
			words.modulate = Color(1, 1, 1, 0.5)
		row.add_child(words)
		row.add_child(_chip(ItemIcons.gold_texture(), str(job.gold), STYLE.grace_pale))
		row.add_child(_chip(ItemIcons.jewel_texture(int(job.jewel)), "", STYLE.bone))
		var tick := Label.new()
		tick.custom_minimum_size = Vector2(64, 0)
		tick.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tick.text = {"done": "Done", "paid": "Paid"}.get(state, "")
		tick.add_theme_color_override("font_color", STYLE.grace if state == "done" else Color(STYLE.bone, 0.55))
		row.add_child(tick)
		if state == "done":
			ready += 1
	_action.text = "Claim %d" % ready if ready > 0 else "Claim"
	_action.visible = ready > 0
	_action.disabled = ready == 0
	_note.text = note
	open()


## A line under the rows (what was paid, what the Quartermaster said).
func say(text: String) -> void:
	if _note:
		_note.text = text


func close() -> void:
	if not is_open():
		return
	_root.visible = false
	kind = Kind.NONE
	SoundPlayer.window_closed()
	closed.emit()


func _input(event: InputEvent) -> void:
	if not is_open():
		return
	var back: bool = event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE
	back = back or (event is InputEventJoypadButton and event.pressed
			and event.button_index in [JOY_BUTTON_START, JOY_BUTTON_B])
	if back:
		get_viewport().set_input_as_handled()
		close()


func _ensure() -> void:
	if _root == null:
		_build()


## Shows the window (the Quartermaster and the board fill it first).
func open() -> void:
	if not _root.visible:
		SoundPlayer.window_opened()
	_root.visible = true
	(_action if _action.visible and not _action.disabled else _close).grab_focus()


func _clear() -> void:
	marks.clear()
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_body.add_child(row)
	return row


## A row's picture, bigger on a phone.
func _mark_side() -> int:
	return MARK_PHONE if UiTheme.small_screen() else MARK


func _icon(tex: Texture2D, side: int) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.custom_minimum_size = Vector2(side, side)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r


## An icon and its amount (empty for one of a thing), the number second.
func _chip(tex: Texture2D, amount: String, color: Color) -> HBoxContainer:
	var chip := HBoxContainer.new()
	chip.add_theme_constant_override("separation", 3)
	chip.add_child(_icon(tex, QuestIcons.chip_size() if UiTheme.small_screen() else CHIP))
	if amount != "":
		var l := Label.new()
		l.text = amount
		l.add_theme_color_override("font_color", color)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		chip.add_child(l)
	return chip


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = UiTheme.build(STYLE)
	_root.visible = false
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var box := PanelContainer.new()
	ViewFit.attach(box)
	box.custom_minimum_size = Vector2(WIDTH, 0)
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	_title = Label.new()
	_title.theme_type_variation = &"TitleLabel"
	_title.add_theme_font_size_override("font_size", UiTheme.TITLE_SIZE)
	column.add_child(_title)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 8)
	column.add_child(_body)
	_note = Label.new()
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.add_theme_color_override("font_color", STYLE.grace_pale)
	column.add_child(_note)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	column.add_child(buttons)
	_action = Button.new()
	_action.custom_minimum_size = Vector2(0, 44)
	_action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_action.pressed.connect(func():
		if kind == Kind.QUARTERMASTER:
			restock_pressed.emit()
		elif kind == Kind.BOARD:
			claim_pressed.emit())
	buttons.add_child(_action)
	_close = Button.new()
	_close.text = UiTheme.close_text("Esc / %s" % Gamepads.button_name(JOY_BUTTON_B))
	_close.custom_minimum_size = Vector2(0, 44)
	_close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_close.pressed.connect(close)
	buttons.add_child(_close)
	MenuHints.attach(_root, [MenuHints.MOVE, MenuHints.SELECT])
