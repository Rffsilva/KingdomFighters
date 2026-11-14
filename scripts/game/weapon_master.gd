class_name WeaponMaster
extends CanvasLayer
## The Weapon Master (2026-11-03, docs/design/weapon-customization.md): the
## courtyard NPC at his own weapon stand where a character picks, for the
## weapon family in its main hand, the **Combo ender** (the chain's third hit)
## and the **Unique** (Y), out of 3 each, equally strong with different
## purposes. The extras unlock with the family's mastery (WeaponMastery),
## earned by fighting with it. Nothing here is needed to play: with nothing
## picked the weapon plays as it always did. **Recommended** equips the newest
## unlocked moves. Picks are free and change at any time.
## Drawn with pictures (polish round 7, 2026-11-12): each move is a tile with
## its job drawn from its data (MoveDiagram) and a caption, the equipped ones
## checked, locked ones dimmed with the rank they need; the mastery is a bar
## with a pip per rank (MasteryBar); the focused move shows its pose
## (art/icons/moves/, tools/gen_move_poses.py; a family without poses shows the
## diagram alone), name, job, one sentence and, small, its numbers.
## Gamepad: D-pad or left stick, A to pick, Start closes. Keyboard: arrows or
## WASD, Enter, Esc. Touch: tap.

signal closed
## A pick changed: the courtyard saves the roster.
signal changed

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")

var sheet: CharacterSheet
var _panel: Control
var _header: MenuHeader
var _body: VBoxContainer
var _first: Control


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_panel.visible = false


func is_open() -> bool:
	return _panel.visible


func open(character: CharacterSheet) -> void:
	sheet = character
	_panel.visible = true
	SoundPlayer.window_opened()
	_header.show_character(sheet)
	_header.show_yard(&"school_of_arms", KingdomDues.my_yard(AccountStore.load_saved()))
	_fill()
	if _first:
		_first.grab_focus()


func close() -> void:
	if not _panel.visible:
		return
	_panel.visible = false
	SoundPlayer.window_closed()
	closed.emit()


func _input(event: InputEvent) -> void:
	if not is_open():
		return
	var back: bool = (event is InputEventKey and event.pressed and not event.echo
			and event.physical_keycode == KEY_ESCAPE)
	back = back or (event is InputEventJoypadButton and event.pressed
			and event.button_index == JOY_BUTTON_START)
	if back:
		close()
		get_viewport().set_input_as_handled()


func _build() -> void:
	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.theme = UiTheme.build(STYLE)
	add_child(_panel)
	MenuHints.attach(_panel, [MenuHints.MOVE, MenuHints.SELECT, MenuHints.MENU])
	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(center)
	var box := PanelContainer.new()
	ViewFit.attach(box)
	box.custom_minimum_size = Vector2(720, 0)
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	_header = MenuHeader.new()
	_header.overlay_parent = _panel
	_header.title.text = "Weapon Master"
	column.add_child(_header)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 8)
	column.add_child(_body)
	var leave := Button.new()
	leave.text = UiTheme.close_text()
	leave.custom_minimum_size = Vector2(0, 44)
	leave.add_theme_font_size_override("font_size", 19)
	leave.pressed.connect(close)
	column.add_child(leave)


const TILE := 104
const ROW_LABEL := 112
const DETAIL_WIDTH := 300
const PREVIEW_SIZE := Vector2(126, 132)
## The detail column keeps one height whatever is focused, so the window
## never jumps (and ViewFit never rescales it) as the focus moves.
const DETAIL_HEIGHT := 300
## A rendered pose of each move with its hit area, by action id
## (tools/gen_move_poses.py); a move without one shows its diagram large.
const POSE_DIR := "res://art/icons/moves/"

## The focused move, shown in the detail column.
var _detail_preview: TextureRect
var _detail_stage: ColorRect
var _detail_diagram: MoveDiagram
var _detail_slot: Label
var _detail_name: Label
var _detail_job: Label
var _detail_text: Label
var _detail_numbers: Label
var _detail_lock: Label
## Every move tile, for the tests: {kind, index, tile, open, equipped}.
var tiles: Array[Dictionary] = []
var mastery_bar: MasteryBar
## The tile focused before a pick rebuilt the window: [kind, index].
var _keep_focus := []


func _line(text: String, size := 16, color := Color(0, 0, 0, 0)) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	if color.a > 0:
		l.add_theme_color_override("font_color", color)
	_body.add_child(l)
	return l


func _fill() -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	_first = null
	tiles.clear()
	mastery_bar = null
	var w := WeaponMastery.main_hand(sheet)
	var ms := WeaponMastery.set_for(w)
	if ms == null:
		_line("Bring me a weapon. Fists, shields and the other off hands have no moves to change: put a weapon in your main hand at the Armory, and I will teach you its ways.")
		return
	_body.add_child(_mastery_row(w, ms))
	var picked := WeaponMastery.picks(sheet, ms)
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 16)
	_body.add_child(split)
	var grid := VBoxContainer.new()
	grid.add_theme_constant_override("separation", 6)
	split.add_child(grid)
	grid.add_child(_row(ms, &"ender", picked[0]))
	grid.add_child(_row(ms, &"unique", picked[1]))
	split.add_child(_detail_column())
	var rec := Button.new()
	rec.text = "Recommended"
	rec.tooltip_text = "Equips the newest moves you have unlocked."
	rec.custom_minimum_size = Vector2(0, 40)
	rec.pressed.connect(func():
		var r := WeaponMastery.recommended(sheet, ms)
		WeaponMastery.pick(sheet, ms, &"ender", r[0])
		WeaponMastery.pick(sheet, ms, &"unique", r[1])
		SoundPlayer.sfx(&"ui_select")
		_changed())
	# Under the tiles, beside the detail: the window keeps a row less (a phone sees it bigger).
	grid.add_child(rec)
	var start: Control = _first
	if _keep_focus.size() == 2:
		for t in tiles:
			if t.kind == _keep_focus[0] and t.index == _keep_focus[1]:
				start = t.tile
		_keep_focus = []
	_first = start
	if _first:
		_show_detail(ms, _first.get_meta("kind"), _first.get_meta("index"))
	# After TouchText has raised the phone's text sizes (deferred too).
	_settle_detail.call_deferred(ms)


## The weapon's icon, its name and the mastery bar with a pip per rank.
func _mastery_row(w: WeaponData, ms: WeaponMoveSet) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var icon := ItemIcon.new()
	icon.custom_minimum_size = Vector2(52, 52)
	icon.set_item(w)
	row.add_child(icon)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	row.add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	var name := Label.new()
	name.text = "%s mastery" % ms.display_name
	name.add_theme_font_size_override("font_size", 18)
	name.add_theme_color_override("font_color", STYLE.grace)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name)
	var rank := WeaponMastery.rank(sheet, ms)
	var pts := WeaponMastery.points(sheet, ms)
	var next := WeaponMastery.next_rank_points(sheet, ms)
	var count := Label.new()
	count.text = ("%d / %d" % [pts, next]) if next > 0 else "Mastered"
	count.add_theme_font_size_override("font_size", 15)
	count.add_theme_color_override("font_color", STYLE.bone)
	top.add_child(count)
	mastery_bar = MasteryBar.new()
	mastery_bar.setup(pts, WeaponMastery.RANKS, rank)
	mastery_bar.custom_minimum_size = Vector2(0, 26)
	mastery_bar.tooltip_text = "Rank %d of %d. Land hits with the %s to earn points: a Combo hit is %d, a Unique hit %d." % [
		rank, WeaponMastery.RANKS.size(), ms.display_name, WeaponMastery.COMBO_POINTS, WeaponMastery.UNIQUE_POINTS]
	col.add_child(mastery_bar)
	return row


## A row of the three moves of `kind`, after its button's name.
func _row(ms: WeaponMoveSet, kind: StringName, picked: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var label := VBoxContainer.new()
	label.custom_minimum_size = Vector2(ROW_LABEL, 0)
	label.alignment = BoxContainer.ALIGNMENT_CENTER
	var word := Label.new()
	word.text = "Combo ender" if kind == &"ender" else "Unique"
	word.add_theme_font_size_override("font_size", 17)
	word.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_child(word)
	var key := Label.new()
	key.text = ("third hit, %s" if kind == &"ender" else "%s") % Gamepads.button_name(JOY_BUTTON_X if kind == &"ender" else JOY_BUTTON_Y)
	key.add_theme_font_size_override("font_size", 14)
	key.add_theme_color_override("font_color", STYLE.lock_color)
	label.add_child(key)
	row.add_child(label)
	var count := ms.enders.size() if kind == &"ender" else ms.uniques.size()
	for i in count:
		var a: ActionData = ms.ender(i) if kind == &"ender" else ms.unique(i)
		if a == null:
			continue
		row.add_child(_tile(ms, kind, i, a, i == picked))
	return row


func _tile(ms: WeaponMoveSet, kind: StringName, i: int, a: ActionData, equipped: bool) -> Control:
	var open := WeaponMastery.unlocked(sheet, ms, kind, i)
	var job := MoveDiagram.job_of(ms, kind, i)
	var cell := VBoxContainer.new()
	cell.add_theme_constant_override("separation", 2)
	var t := ItemTile.new(TILE)
	t.set_meta("kind", kind)
	t.set_meta("index", i)
	t.tooltip_text = a.display_name
	var diagram := MoveDiagram.new()
	diagram.set_anchors_preset(Control.PRESET_FULL_RECT)
	diagram.dim = not open
	if not open:
		diagram.chip = "Rank %d" % WeaponMastery.rank_needed(kind, i)
	diagram.show_move(a, job)
	# Over the tile's back, under its padlock and check.
	t.icon_view.add_child(diagram)
	t.icon_view.move_child(diagram, 1)
	t.icon_view.rim_override = MoveDiagram.job_color(job).darkened(0.35) if open else Color(STYLE.stone_light, 0.9)
	t.icon_view.set_flags(false, false, equipped)
	t.pressed.connect(func():
		if not WeaponMastery.unlocked(sheet, ms, kind, i):
			SoundPlayer.sfx(&"ui_error")
			return
		WeaponMastery.pick(sheet, ms, kind, i)
		SoundPlayer.sfx(&"ui_select")
		_keep_focus = [kind, i]
		_changed())
	t.focus_entered.connect(_show_detail.bind(ms, kind, i))
	cell.add_child(t)
	var cap := Label.new()
	cap.text = String(job).capitalize() if open else "Locked"
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.custom_minimum_size = Vector2(TILE, 0)
	cap.add_theme_font_size_override("font_size", 14)
	cap.add_theme_color_override("font_color", MoveDiagram.job_color(job) if open else STYLE.lock_color)
	cell.add_child(cap)
	tiles.append({"kind": kind, "index": i, "tile": t, "open": open, "equipped": equipped})
	# The focus starts on the equipped ender.
	if kind == &"ender" and (equipped or _first == null):
		_first = t
	return cell


## Makes the detail column as tall as its tallest move, so moving the focus
## never resizes the window (and ViewFit never rescales it).
func _settle_detail(ms: WeaponMoveSet) -> void:
	if _detail_name == null or not is_instance_valid(_detail_name) or tiles.is_empty():
		return
	var col: Control = _detail_name.get_parent()
	var tallest := 0.0
	for t in tiles:
		_show_detail(ms, t.kind, t.index)
		tallest = maxf(tallest, col.get_combined_minimum_size().y)
	col.custom_minimum_size.y = maxf(DETAIL_HEIGHT, tallest)
	var focused := get_viewport().gui_get_focus_owner() if get_viewport() else null
	var shown: Control = focused if focused != null and focused.has_meta("kind") else _first
	if shown:
		_show_detail(ms, shown.get_meta("kind"), shown.get_meta("index"))


## The focused move: a bigger picture, its name, job, sentence, then the numbers.
func _detail_column() -> Control:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(DETAIL_WIDTH, DETAIL_HEIGHT)
	col.add_theme_constant_override("separation", 2)
	var pics := Control.new()
	pics.custom_minimum_size = PREVIEW_SIZE
	col.add_child(pics)
	# A lit stone behind the pose, so the figure reads on the dark panel.
	_detail_stage = ColorRect.new()
	_detail_stage.color = Color(STYLE.icon_shelf, 0.85)
	_detail_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pics.add_child(_detail_stage)
	_detail_preview = TextureRect.new()
	_detail_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_detail_preview.size = PREVIEW_SIZE
	_detail_preview.position = Vector2(maxf(0.0, (DETAIL_WIDTH - PREVIEW_SIZE.x * 2.0 - 6) / 2.0), 0)
	pics.add_child(_detail_preview)
	_detail_diagram = MoveDiagram.new()
	_detail_diagram.size = PREVIEW_SIZE
	pics.add_child(_detail_diagram)
	_detail_slot = Label.new()
	_detail_slot.add_theme_font_size_override("font_size", 14)
	_detail_slot.add_theme_color_override("font_color", STYLE.lock_color)
	col.add_child(_detail_slot)
	_detail_name = Label.new()
	_detail_name.theme_type_variation = &"TitleLabel"
	_detail_name.add_theme_font_size_override("font_size", 22)
	col.add_child(_detail_name)
	_detail_job = Label.new()
	_detail_job.add_theme_font_size_override("font_size", 16)
	col.add_child(_detail_job)
	_detail_text = Label.new()
	_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_text.add_theme_font_size_override("font_size", 17)
	_detail_text.custom_minimum_size = Vector2(DETAIL_WIDTH, 0)
	col.add_child(_detail_text)
	_detail_lock = Label.new()
	_detail_lock.add_theme_font_size_override("font_size", 15)
	_detail_lock.add_theme_color_override("font_color", STYLE.lock_color)
	_detail_lock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_lock.custom_minimum_size = Vector2(DETAIL_WIDTH, 0)
	col.add_child(_detail_lock)
	_detail_numbers = Label.new()
	_detail_numbers.add_theme_font_size_override("font_size", 14)
	_detail_numbers.add_theme_color_override("font_color", STYLE.lock_color)
	_detail_numbers.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_numbers.custom_minimum_size = Vector2(DETAIL_WIDTH, 0)
	col.add_child(_detail_numbers)
	return col


func _show_detail(ms: WeaponMoveSet, kind: StringName, i: int) -> void:
	if _detail_name == null or not is_instance_valid(_detail_name):
		return
	var a: ActionData = ms.ender(i) if kind == &"ender" else ms.unique(i)
	if a == null:
		return
	var job := MoveDiagram.job_of(ms, kind, i)
	var open := WeaponMastery.unlocked(sheet, ms, kind, i)
	var equipped := WeaponMastery.picks(sheet, ms)[0 if kind == &"ender" else 1] == i
	var pose := pose_texture(a)
	_detail_preview.texture = pose
	_detail_preview.visible = pose != null
	_detail_stage.visible = pose != null
	_detail_stage.position = _detail_preview.position + Vector2(6, PREVIEW_SIZE.y * 0.08)
	_detail_stage.size = Vector2(PREVIEW_SIZE.x - 12, PREVIEW_SIZE.y * 0.9)
	# With a pose the diagram sits beside it; alone it fills the space.
	if pose:
		_detail_diagram.size = Vector2(PREVIEW_SIZE.x, PREVIEW_SIZE.y)
		_detail_diagram.position = Vector2(_detail_preview.position.x + PREVIEW_SIZE.x + 6, 0)
	else:
		_detail_diagram.size = PREVIEW_SIZE
		_detail_diagram.position = Vector2((DETAIL_WIDTH - PREVIEW_SIZE.x) / 2.0, 0)
	_detail_diagram.dim = not open
	_detail_diagram.show_move(a, job)
	_detail_slot.text = ("Combo ender" if kind == &"ender" else "Unique") + ("   Equipped" if equipped else "")
	_detail_slot.add_theme_color_override("font_color", STYLE.grace if equipped else STYLE.lock_color)
	_detail_name.text = a.display_name
	_detail_job.text = String(job).capitalize()
	_detail_job.add_theme_color_override("font_color", MoveDiagram.job_color(job))
	_detail_text.text = MoveDiagram.sentence_of(ms, kind, i)
	_detail_lock.text = "" if open else "Unlocks at mastery rank %d." % WeaponMastery.rank_needed(kind, i)
	_detail_lock.visible = not open
	_detail_numbers.text = "Frames %d/%d/%d   Damage %d%%   Stamina %d" % [a.startup, a.active, a.recovery,
		a.damage_percent, a.stamina_cost]


## The rendered pose of move `a` with its hit area, or null.
static func pose_texture(a: ActionData) -> Texture2D:
	if a == null:
		return null
	var path := POSE_DIR + "%s.png" % a.id
	return load(path) if ResourceLoader.exists(path) else null


static func _cap(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1) if s != "" else s


func _changed() -> void:
	if _keep_focus.is_empty() and get_viewport() and get_viewport().gui_get_focus_owner() is ItemTile:
		var f: Control = get_viewport().gui_get_focus_owner()
		if f.has_meta("kind"):
			_keep_focus = [f.get_meta("kind"), f.get_meta("index")]
	changed.emit()
	_fill()
	if _first:
		_first.grab_focus()
