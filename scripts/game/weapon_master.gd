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
## Gamepad: D-pad or left stick, A to pick, Start closes. Keyboard: arrows or
## WASD, Enter, Esc. Touch: tap.

signal closed
## A pick changed: the courtyard saves the roster.
signal changed

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const ROW_WIDTH := 220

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
	_header.show_character(sheet)
	_fill()
	if _first:
		_first.grab_focus()


func close() -> void:
	if not _panel.visible:
		return
	_panel.visible = false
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
	var w := WeaponMastery.main_hand(sheet)
	var ms := WeaponMastery.set_for(w)
	if ms == null:
		_line("Bring me a weapon. Fists, shields and the other off hands have no moves to change: put a weapon in your main hand at the Armory, and I will teach you its ways.")
		return
	_line("Every weapon has three last hits for its Combo and three Uniques. Each does a different job, none is stronger. Fight with your %s to earn the others; you never have to change anything." % ms.display_name)
	var rank := WeaponMastery.rank(sheet, ms)
	var next := WeaponMastery.next_rank_points(sheet, ms)
	var pts := WeaponMastery.points(sheet, ms)
	var mastery := "%s mastery: rank %d of %d" % [ms.display_name, rank, WeaponMastery.RANKS.size()]
	if next > 0:
		mastery += "   (%d / %d points: a Combo hit is %d, a Unique hit %d)" % [pts, next,
			WeaponMastery.COMBO_POINTS, WeaponMastery.UNIQUE_POINTS]
	else:
		mastery += "   (mastered)"
	_line(mastery, 16, STYLE.grace)
	var picked := WeaponMastery.picks(sheet, ms)
	_line("Combo ender: the third hit of the chain (X)", 18)
	_row(ms, &"ender", ms.enders.size(), picked[0])
	_line("Unique (Y)", 18)
	_row(ms, &"unique", ms.uniques.size(), picked[1])
	var rec := Button.new()
	rec.text = "Recommended"
	rec.tooltip_text = "Equips the newest moves you have unlocked."
	rec.custom_minimum_size = Vector2(0, 40)
	rec.pressed.connect(func():
		var r := WeaponMastery.recommended(sheet, ms)
		WeaponMastery.pick(sheet, ms, &"ender", r[0])
		WeaponMastery.pick(sheet, ms, &"unique", r[1])
		_changed())
	_body.add_child(rec)


func _row(ms: WeaponMoveSet, kind: StringName, count: int, picked: int) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_body.add_child(row)
	for i in count:
		var a: ActionData = ms.ender(i) if kind == &"ender" else ms.unique(i)
		if a == null:
			continue
		var purposes: PackedStringArray = ms.ender_purposes if kind == &"ender" else ms.unique_purposes
		var purpose := purposes[i] if i < purposes.size() else ""
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(ROW_WIDTH, 112)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 15)
		var open := WeaponMastery.unlocked(sheet, ms, kind, i)
		var head := a.display_name + ("   ✓ Equipped" if i == picked else "")
		var numbers := "%d / %d / %d  %d%%" % [a.startup, a.active, a.recovery, a.damage_percent]
		if kind == &"unique":
			numbers += "  %d Stamina" % a.stamina_cost
		if open:
			b.text = "%s\n%s\n%s" % [head, _cap(purpose), numbers]
			var index := i
			b.pressed.connect(func():
				WeaponMastery.pick(sheet, ms, kind, index)
				_changed())
		else:
			b.text = "%s\n%s\nUnlocks at mastery rank %d" % [a.display_name, _cap(purpose),
				WeaponMastery.rank_needed(kind, i)]
			b.disabled = true
		row.add_child(b)
		# The focus starts on the equipped ender.
		if open and kind == &"ender" and (i == picked or _first == null):
			_first = b


static func _cap(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1) if s != "" else s


func _changed() -> void:
	changed.emit()
	_fill()
	if _first:
		_first.grab_focus()
