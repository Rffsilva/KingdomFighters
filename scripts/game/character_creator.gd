class_name CharacterCreator
extends Control
## The character creator (reworked 2026-10-25): a few short steps with the
## preview always on screen and a Turn control always under it.
##   1. Archetype (new characters only): it decides the gear the preview wears.
##   2. Weapons (new characters only, 2026-10-28): the main hand and off hand,
##      from the tier 1 weapons the archetype's starting stats can wield.
##   3. Face (zoomed on the face): sex, face shape, skin, eyes, markings.
##   4. Hair (zoomed on the face): hair style and color, facial hair (men).
##   5. Outfit (the whole body in the archetype's armor): armor dye and the
##      color of the plain clothes.
##   6. Name (new characters only): the name, then Create.
## A character already made goes through steps 2 to 4 only (Appearance) and
## keeps its own gear in the preview. Choices are tiles (a head for a shape,
## a swatch for a color) rather than < > rows; the name of the choice shows
## above its tiles and as a tooltip.
## Gamepad: D-pad or stick to move, A to pick, B to go back a step, LB and RB
## turn the model. Keyboard: arrows or WASD, Enter, Esc, Q and E turn, Page
## Up and Page Down change step. Touch: tap, and drag on the model to turn it.

const TouchControls := preload("res://scripts/game/touch_controls.gd")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const RIG: SpriteRig = preload("res://art/human/rig.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")

enum Step { ARCHETYPE, FACE, HAIR, OUTFIT, NAME, WEAPONS }
const STEP_NAMES := ["Archetype", "Face", "Hair", "Outfit", "Name", "Weapons"]
## The steps of a new character, and of one changing its look.
const NEW_STEPS: Array[int] = [Step.ARCHETYPE, Step.WEAPONS, Step.FACE, Step.HAIR, Step.OUTFIT, Step.NAME]
const EDIT_STEPS: Array[int] = [Step.FACE, Step.HAIR, Step.OUTFIT]
## The quick start of a first character (first-hour streamlining): archetype
## (with sex) and name, a random look and the archetype's own weapons;
## "Customize look and weapons" opens the full steps.
const QUICK_STEPS: Array[int] = [Step.ARCHETYPE, Step.NAME]

## The archetype tiles: their side and how many in a row.
const ARCHETYPE_TILE := 68
const ARCHETYPE_COLUMNS := 10
## The head tiles' and color swatches' sides.
const HEAD_TILE := 68
const SWATCH := 44
## Tiles per row: heads and swatches.
const HEAD_COLUMNS := 5
const SWATCH_COLUMNS := 12
## The preview, in the view's pixels, and the vertical squash of the arena's camera.
const PREVIEW_SIZE := Vector2(400, 420)
const PREVIEW_Y_SCALE := 0.8
## How much of the preview the whole body fills.
const BODY_FILL := 0.46
## The face view: the part of the head's height (the rig's head_top_height)
## the preview shows, and the point it centers on, as a share of that height
## above the neck.
const FACE_SHOWN := 2.0
const FACE_CENTER := 0.55
## A head tile: how much of the head's height it shows (like FACE_SHOWN) and
## where it centers (like FACE_CENTER), per Appearance part: hair needs the
## whole head, a face shape or a marking the face close up.
const TILE_SHOWN := {"sex": 2.1, "hair": 2.3, "facial_hair": 1.5, "jewelry": 1.6, "face": 1.45, "markings": 1.45}
const TILE_CENTER := {"sex": 0.55, "hair": 0.6, "facial_hair": 0.35, "jewelry": 0.5, "face": 0.4, "markings": 0.4}
## Seconds the preview takes to zoom between the face and the body.
const ZOOM_SECONDS := 0.3
## Pixels of dragging that turn the model one facing.
const DRAG_PER_FACING := 36.0
## The model starts facing the camera (facing index 2: south).
const FACING_FRONT := 2

signal finished(archetype: ArchetypeData, look: Appearance, character_name: String)
signal cancelled

var rules: StatRules
## The step shown (a Step), the steps this creator goes through and the one shown.
var step := Step.FACE
var steps: Array[int] = []
var look: Appearance
## The new character's archetype (null while changing the look of one made).
var archetype: ArchetypeData
## Weapon style help on the Weapons step.
const STYLE_TWO_HANDED := "Two-handed: fills both hands, so no off hand. Hits harder (its scaling is 20% higher) and still parries with B, but you cannot block."
const STYLE_ONE_HANDED := "One-handed alone: the other hand stays free. B parries (time it to counter), and you keep the freedom to add an off hand, or a second one-handed weapon, later."
const STYLE_OFF_HAND := "One-handed plus an off hand: the off hand has no attacks, but B holds a block that soaks hits, safer than a parry. Your damage comes from the main hand only."
const STYLE_DUAL_WIELD := "Dual wield: a one-handed weapon in the off hand. B parries with it (time it for a Perfect parry), it makes no attacks, and it adds %d%% of its base damage and %d%% of its scaling to your attacks. You give up the block."
const OFF_HAND_HELP := {
	WeaponData.OffHand.SHIELD: "Shield (Strength): each blocked hit costs less Stamina.",
	WeaponData.OffHand.SEAL: "Seal (Spirit): holding the block drains less Stamina.",
	WeaponData.OffHand.CATALYST: "Catalyst (Intelligence): the block covers a wider arc.",
	WeaponData.OffHand.BUCKLER: "Buckler (Dexterity): the block comes up faster.",
}

## The new character's weapons: main hand and off hand (null = empty), the
## archetype's own until another is picked on the Weapons step.
var weapons: Array[WeaponData] = [null, null]
var character_name := ""
var facing := FACING_FRONT

var _editing: CharacterSheet
var _painter := CharacterPainter.new(RIG)
var _gear: FighterStats
## Whether the preview wears the gear (else plain clothes), on the Outfit
## step; the face steps always show the bare head in clothes.
var _armored := true
## 0 shows the whole body, 1 the face (eased between the two), and where it is heading.
var _view := 1.0
var view_target := 1.0
var _tween: Tween
var _built := false

var _title: Label
var _header: HBoxContainer
var _customize_button: Button
var _tabs: Array[Button] = []
var _main: BoxContainer
var _stage: VBoxContainer
var _preview: Panel
var _doll: Node2D
var _options: VBoxContainer
var _scroll: ScrollContainer
var _back_button: Button
var _next_button: Button
var _name_edit: LineEdit
var _detail: Label
## Under the Weapons step's detail: the focused weapon's requirements as stat chips.
var _detail_reqs: HBoxContainer
var _hint: Label
## Whether the last input came from a gamepad (else keyboard or pointer).
var _pad_input := false
var _drag := 0.0
## The tiles of the step shown: each {part, buttons, header, title, names}.
var _rows: Array[Dictionary] = []
var _archetype_tiles: Array[ItemTile] = []
var _weapon_tiles: Array[ItemTile] = []
var _head_tiles: Array[Control] = []


## Starts the creator: for a new character (`existing` null) or for the look
## of `existing`.
func begin(existing: CharacterSheet, default_name: String, stat_rules: StatRules, quick := false) -> void:
	rules = stat_rules
	_editing = existing
	character_name = existing.name if existing else default_name
	look = Appearance.from_dict(existing.appearance.to_dict() if existing else {}, RIG.skin_tones.size())
	archetype = null if existing else ARCHETYPES.archetypes[0]
	weapons = _archetype_weapons(null) if existing else _archetype_weapons(archetype)
	steps = EDIT_STEPS.duplicate() if existing else NEW_STEPS.duplicate()
	if quick and not existing:
		steps = QUICK_STEPS.duplicate()
		randomize_look()
	facing = FACING_FRONT
	_armored = true
	_build()
	_update_gear()
	_show_step(steps[0], false)


## Whether this creator is on the quick start (two steps).
func is_quick() -> bool:
	return steps == QUICK_STEPS


## A random look of the sex now picked: face, hair, skin, eyes, hair color and
## clothes. No markings, beard or jewelry: those are for the full steps.
func randomize_look() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var sex := look.sex
	look = Appearance.new()
	look.sex = sex
	look.face = rng.randi_range(0, Appearance.FACE_NAMES[sex].size() - 1)
	look.hair = rng.randi_range(0, Appearance.HAIR_NAMES[sex].size() - 1)
	look.skin = rng.randi_range(0, RIG.skin_tones.size() - 1)
	look.hair_color = rng.randi_range(0, Appearance.HAIR_COLOR_NAMES.size() - 1)
	look.eye_color = rng.randi_range(0, Appearance.EYE_COLOR_NAMES.size() - 1)
	look.clothes_color = rng.randi_range(0, Appearance.CLOTHES_COLOR_NAMES.size() - 1)


## Opens the full steps from the quick start, on the step shown.
func customize() -> void:
	if not is_quick():
		return
	steps = NEW_STEPS.duplicate()
	_make_tabs()
	_customize_button.visible = false
	_show_step(step, false)


func _make_tabs() -> void:
	for tab in _tabs:
		_header.remove_child(tab)
		tab.queue_free()
	_tabs.clear()
	for i in steps.size():
		var tab := Button.new()
		tab.toggle_mode = true
		tab.custom_minimum_size = Vector2(0, 44)
		var index := i
		tab.pressed.connect(func(): go_to(steps[index]))
		_header.add_child(tab)
		_tabs.append(tab)


func _build() -> void:
	if _built:
		return
	_built = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Tighter on a phone, where the bigger buttons need every pixel of height.
	var edge := 4 if UiTheme.small_screen() else 16
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, edge)
	add_child(margin)
	var panel := PanelContainer.new()
	margin.add_child(panel)
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 8 if UiTheme.small_screen() else 16)
	panel.add_child(pad)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4 if UiTheme.small_screen() else 10)
	pad.add_child(column)

	var header := HBoxContainer.new()
	_header = header
	header.add_theme_constant_override("separation", 8)
	column.add_child(header)
	_title = Label.new()
	_title.theme_type_variation = &"TitleLabel"
	_title.add_theme_font_size_override("font_size", 26)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.clip_text = true
	header.add_child(_title)
	_make_tabs()

	_main = BoxContainer.new()
	_main.add_theme_constant_override("separation", 16)
	_main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_main)

	_stage = VBoxContainer.new()
	_stage.add_theme_constant_override("separation", 8)
	_main.add_child(_stage)
	# The Turn buttons are a zone beside the options, so left and right cross to them.
	MenuNav.mark_zone(_stage)
	_preview = Panel.new()
	_preview.clip_contents = true
	_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := StyleBoxFlat.new()
	box.bg_color = STYLE.void_color
	box.border_color = STYLE.grace_dark
	box.set_border_width_all(2)
	box.set_corner_radius_all(3)
	_preview.add_theme_stylebox_override("panel", box)
	_preview.gui_input.connect(_on_preview_input)
	_preview.resized.connect(func(): _doll.queue_redraw())
	_stage.add_child(_preview)
	_doll = Node2D.new()
	_doll.draw.connect(_draw_preview)
	_preview.add_child(_doll)
	_stage.add_child(_turn_row())

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.follow_focus = true
	_main.add_child(_scroll)
	_options = VBoxContainer.new()
	_options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_options.add_theme_constant_override("separation", 12)
	_scroll.add_child(_options)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	column.add_child(footer)
	_back_button = Button.new()
	_back_button.custom_minimum_size = Vector2(220, 48)
	_back_button.pressed.connect(back)
	footer.add_child(_back_button)
	_customize_button = Button.new()
	_customize_button.text = "Customize look and weapons"
	_customize_button.custom_minimum_size = Vector2(300, 48)
	_customize_button.visible = is_quick()
	_customize_button.pressed.connect(customize)
	footer.add_child(_customize_button)
	_hint = Label.new()
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.add_theme_font_size_override("font_size", 15)
	footer.add_child(_hint)
	_next_button = Button.new()
	_next_button.custom_minimum_size = Vector2(220, 48)
	_next_button.pressed.connect(next)
	footer.add_child(_next_button)
	_pad_input = not Input.get_connected_joypads().is_empty()
	_update_hint()
	_fit_layout()


## The Turn control under the preview: < Turn >, with how to turn it from the
## keyboard and a gamepad.
func _turn_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var left := Button.new()
	left.text = "<"
	left.custom_minimum_size = Vector2(64, 48)
	left.tooltip_text = "Turn left"
	left.focus_mode = Control.FOCUS_ALL
	left.pressed.connect(func(): turn(-1))
	row.add_child(left)
	var label := Label.new()
	label.text = "Turn"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.tooltip_text = "Drag the model, or use Q and E, or %s and %s" % [
		Gamepads.button_name(JOY_BUTTON_LEFT_SHOULDER), Gamepads.button_name(JOY_BUTTON_RIGHT_SHOULDER)]
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(label)
	var right := Button.new()
	right.text = ">"
	right.custom_minimum_size = Vector2(64, 48)
	right.tooltip_text = "Turn right"
	right.focus_mode = Control.FOCUS_ALL
	right.pressed.connect(func(): turn(1))
	row.add_child(right)
	return row


## The preview beside the options.
func _fit_layout() -> void:
	_main.vertical = false
	_stage.custom_minimum_size = Vector2(PREVIEW_SIZE.x, 0)
	_stage.size_flags_vertical = Control.SIZE_FILL
	_stage.size_flags_stretch_ratio = 1.0
	_stage.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_preview.custom_minimum_size = PREVIEW_SIZE


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not _built:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back()
		return
	var from_pad: bool = event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5)
	if from_pad != _pad_input and (from_pad or event is InputEventKey or event is InputEventMouseButton):
		_pad_input = from_pad
		_update_hint()
	var typing := get_viewport().gui_get_focus_owner() is LineEdit
	if event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_LEFT_SHOULDER:
			turn(-1)
		elif event.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			turn(1)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_PAGEUP:
			_move_step(-1)
		elif event.physical_keycode == KEY_PAGEDOWN:
			_move_step(1)
		elif not typing and event.physical_keycode == KEY_Q:
			turn(-1)
		elif not typing and event.physical_keycode == KEY_E:
			turn(1)


## The controls line at the bottom, for the gamepad or the keyboard in use.
func _update_hint() -> void:
	if _pad_input:
		_hint.text = "D-pad / stick: move   %s: pick   %s: back   %s / %s: turn the model" % [
			Gamepads.button_name(JOY_BUTTON_A), Gamepads.button_name(JOY_BUTTON_B),
			Gamepads.button_name(JOY_BUTTON_LEFT_SHOULDER), Gamepads.button_name(JOY_BUTTON_RIGHT_SHOULDER)]
	else:
		_hint.text = "Arrows / WASD: move   Enter: pick   Esc: back   Q / E: turn the model   PgUp / PgDn: step"


# --- Steps ---

## Shows `s` (one of this creator's steps).
func go_to(s: int) -> void:
	if s in steps:
		_show_step(s, true)


func next() -> void:
	var i := steps.find(step)
	if i == steps.size() - 1:
		finish()
	else:
		_show_step(steps[i + 1], true)


## One step back; from the first step the creator is cancelled.
func back() -> void:
	var i := steps.find(step)
	if i == 0:
		cancelled.emit()
	else:
		_show_step(steps[i - 1], true)


func _move_step(by: int) -> void:
	var i := clampi(steps.find(step) + by, 0, steps.size() - 1)
	_show_step(steps[i], true)


## Turns the model one facing (-1 or 1), at any step.
func turn(by: int) -> void:
	facing = posmod(facing - by, 8)
	_redraw_preview()


## The new character is done: its archetype, look and name.
func finish() -> void:
	character_name = _name_edit.text.strip_edges() if is_instance_valid(_name_edit) and step == Step.NAME \
			else character_name
	finished.emit(archetype, look, character_name)


func _show_step(s: int, animate: bool) -> void:
	step = s as Step
	_name_edit = null
	for child in _options.get_children():
		_options.remove_child(child)
		child.queue_free()
	_rows.clear()
	_archetype_tiles.clear()
	_weapon_tiles.clear()
	_head_tiles.clear()
	var i := steps.find(s)
	_title.text = "Appearance: %s" % character_name if _editing else "New character"
	for k in _tabs.size():
		_tabs[k].text = "%d  %s" % [k + 1, STEP_NAMES[steps[k]]]
		_tabs[k].set_pressed_no_signal(k == i)
	_back_button.text = UiTheme.keyed("Cancel", "Esc / %s" % Gamepads.button_name(JOY_BUTTON_B)) if i == 0 else UiTheme.back_text()
	var last := i == steps.size() - 1
	_next_button.text = ("Save" if _editing else "Create") if last else "Next"
	match step:
		Step.ARCHETYPE:
			_build_archetype()
		Step.WEAPONS:
			_build_weapons()
		Step.FACE:
			_build_face()
		Step.HAIR:
			_build_hair()
		Step.OUTFIT:
			_build_outfit()
		Step.NAME:
			_build_name()
	_scroll.scroll_vertical = 0
	_zoom_to(1.0 if step in [Step.FACE, Step.HAIR] else 0.0, animate)
	_refresh()
	_focus_first()


func _focus_first() -> void:
	if _name_edit:
		_name_edit.grab_focus()
		_name_edit.select_all()
		return
	var target: Control = _next_button
	if step == Step.ARCHETYPE and not _archetype_tiles.is_empty():
		target = _archetype_tiles[ARCHETYPES.archetypes.find(archetype)]
	elif step == Step.WEAPONS and not _weapon_tiles.is_empty():
		target = _weapon_tiles[0]
		for tile in _weapon_tiles:
			if tile.get_meta("hand") == 0 and _tile_weapon(tile) == weapons[0]:
				target = tile
	else:
		for row in _rows:
			var chosen: Control = row.buttons[int(look.get(row.part))] if row.buttons.size() > int(look.get(row.part)) else null
			if chosen:
				target = chosen
				break
	target.grab_focus()


## The preview zooms to the face (1) or the whole body (0).
func _zoom_to(view: float, animate: bool) -> void:
	view_target = view
	if _tween:
		_tween.kill()
	if not animate or not is_inside_tree():
		_view = view
		return
	_tween = create_tween()
	_tween.tween_method(func(v: float):
		_view = v
		_doll.queue_redraw(), _view, view, ZOOM_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


# --- The steps' tiles ---

func _build_archetype() -> void:
	_head_row("Sex", "sex", Appearance.SEX_NAMES)
	_label("Pick an archetype: it spends your first %d stat points and gives your starting armor (swap the weapons on the next step). Nothing stays locked in: your stats and weapons decide what you become." % rules.stat_points_per_level)
	# The archetype's card sits above its tiles, so it never falls below the fold.
	_detail = _label(archetype_text(archetype))
	_detail.custom_minimum_size = Vector2(0, 100)
	var grid := GridContainer.new()
	grid.columns = ARCHETYPE_COLUMNS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 8)
	_options.add_child(grid)
	for a in ARCHETYPES.archetypes:
		var picked: ArchetypeData = a
		var tile := ItemTile.of_archetype(picked, picked.display_name, ARCHETYPE_TILE)
		tile.pressed.connect(func(): choose_archetype(picked))
		tile.focus_entered.connect(func(): _detail.text = archetype_text(picked))
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		cell.add_child(tile)
		var caption := Label.new()
		caption.text = picked.display_name
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.add_theme_font_size_override("font_size", 12)
		cell.add_child(caption)
		grid.add_child(cell)
		_archetype_tiles.append(tile)


## Picks the new character's archetype: the preview puts on its gear.
func choose_archetype(a: ArchetypeData) -> void:
	archetype = a
	weapons = _archetype_weapons(a)
	_update_gear()
	if _detail:
		_detail.text = archetype_text(a)
	_refresh()


## The archetype's own starting weapons, as a typed pair.
static func _archetype_weapons(a: ArchetypeData) -> Array[WeaponData]:
	var out: Array[WeaponData] = [null, null]
	for k in mini(a.weapons.size() if a else 0, 2):
		out[k] = a.weapons[k]
	return out


## The weapons this archetype can start with in a hand (0 main, 1 off hand).
func weapon_choices(hand: int) -> Array[WeaponData]:
	return archetype.starting_weapons(CATALOG.weapons, hand == 1)


## Picks `w` for a hand (null: no off hand). A two-handed main hand empties the
## off hand, which stays empty while it is held.
func choose_weapon(w: WeaponData, hand: int) -> void:
	if hand == 1 and weapons[0] and weapons[0].two_handed:
		return
	weapons[hand] = w
	if hand == 0 and w and w.two_handed:
		weapons[1] = null
	_update_gear()
	_refresh()
	_show_weapon_detail(w, hand)


func _build_weapons() -> void:
	_label("Pick your weapons. You can wield what your %s starting stats allow; you will find and wear more from the Armory later." % archetype.display_name)
	for hand in 2:
		var title := _label("Main hand" if hand == 0 else "Off hand (blocks, or a one-handed weapon that parries)")
		title.add_theme_font_size_override("font_size", 18)
		var grid := GridContainer.new()
		grid.columns = ARCHETYPE_COLUMNS
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 8)
		_options.add_child(grid)
		var choices := weapon_choices(hand)
		if hand == 1:
			choices.insert(0, null)
		for w in choices:
			var picked: WeaponData = w
			var tile := ItemTile.of(picked, 1, picked.display_name if picked else "No off hand", ARCHETYPE_TILE)
			tile.set_meta("hand", hand)
			tile.set_meta("weapon", picked)
			tile.pressed.connect(func(): choose_weapon(picked, hand))
			tile.focus_entered.connect(func(): _show_weapon_detail(picked, hand))
			grid.add_child(tile)
			_weapon_tiles.append(tile)
	_detail = _label("")
	_detail.custom_minimum_size = Vector2(0, 120)
	_detail_reqs = HBoxContainer.new()
	_detail_reqs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_options.add_child(_detail_reqs)
	_show_weapon_detail(weapons[0], 0)


## The weapon a Weapons tile shows (a null weapon is not kept as meta).
func _tile_weapon(tile: ItemTile) -> WeaponData:
	return tile.get_meta("weapon") if tile.has_meta("weapon") else null


func _show_weapon_detail(w: WeaponData, hand: int) -> void:
	if _detail == null or step != Step.WEAPONS:
		return
	if w == null:
		_detail.text = "No off hand\n" + STYLE_ONE_HANDED
		StatMarks.fill(_detail_reqs, [])
		return
	var lines := PackedStringArray([w.display_name])
	var kinds := w.types_text()
	if kinds != "":
		lines.append(kinds)
	if w.two_handed:
		lines.append("Two-handed: no off hand")
	var text := " · ".join(lines)
	if w.is_off_hand():
		text += "\n" + OFF_HAND_HELP[w.off_hand_kind] + "\n" + STYLE_OFF_HAND
	elif w.two_handed:
		text += "\n" + STYLE_TWO_HANDED
	elif hand == 1:
		text += "\n" + STYLE_DUAL_WIELD % [rules.off_hand_weapon_damage_percent, rules.off_hand_weapon_scaling_percent]
	else:
		text += "\n" + STYLE_ONE_HANDED
	_detail.text = text
	StatMarks.fill(_detail_reqs, StatMarks.requirements_of(w, hand == 1), null, 16)


func _build_face() -> void:
	if _editing:
		# A new character picks the sex with the archetype.
		_head_row("Sex", "sex", Appearance.SEX_NAMES)
	_head_row("Face", "face", Appearance.FACE_NAMES[look.sex])
	_swatch_row("Skin", "skin", [], RIG.skin_tones)
	_swatch_row("Eyes", "eye_color", Appearance.EYE_COLOR_NAMES, RIG.eye_tones)
	_head_row("Markings", "markings", Appearance.MARKING_NAMES)
	if look.marking_takes_color():
		_swatch_row("Marking color", "marking_color", Appearance.MARKING_COLOR_NAMES, RIG.marking_tones)


func _build_hair() -> void:
	_head_row("Hair", "hair", Appearance.HAIR_NAMES[look.sex])
	_swatch_row("Hair color", "hair_color", Appearance.HAIR_COLOR_NAMES, RIG.hair_tones)
	if look.sex == 0:
		_head_row("Facial hair", "facial_hair", Appearance.FACIAL_HAIR_NAMES)
	else:
		_head_row("Jewelry", "jewelry", Appearance.JEWELRY_NAMES)
		if look.jewelry > 0:
			_swatch_row("Jewelry color", "jewelry_color", Appearance.JEWELRY_COLOR_NAMES, RIG.metal_tones)


func _build_outfit() -> void:
	_swatch_row("Armor dye", "armor_dye", Appearance.ARMOR_DYE_NAMES, RIG.dye_tones, true)
	_swatch_row("Clothes", "clothes_color", Appearance.CLOTHES_COLOR_NAMES, RIG.clothes_tones)
	_label("The preview wears the armor; the clothes color shows on the plain clothes under it.")
	var group := ButtonGroup.new()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_options.add_child(row)
	for armored in [true, false]:
		var b := Button.new()
		b.text = "In armor" if armored else "In clothes"
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(160, 44)
		b.set_pressed_no_signal(armored == _armored)
		b.pressed.connect(func():
			_armored = armored
			_redraw_preview())
		row.add_child(b)


func _build_name() -> void:
	_label("Name your character. They start at level 1.")
	_name_edit = LineEdit.new()
	_name_edit.text = character_name if character_name != "" else "Fighter"
	_name_edit.max_length = 24
	_name_edit.custom_minimum_size = Vector2(0, 52)
	_name_edit.select_all_on_focus = true
	_name_edit.text_submitted.connect(func(_t): finish())
	TextPrompt.attach(_name_edit, "Name your character")
	_options.add_child(_name_edit)
	var limit := _label("Up to %d characters." % _name_edit.max_length)
	limit.add_theme_font_size_override("font_size", 14)
	_name_edit.text_changed.connect(func(t: String):
		var full := t.length() >= _name_edit.max_length
		limit.text = "That is the longest a name can be (%d characters)." % _name_edit.max_length if full \
			else "Up to %d characters." % _name_edit.max_length
		limit.add_theme_color_override("font_color", STYLE.grace_pale if full else STYLE.bone))
	var summary := HBoxContainer.new()
	summary.add_theme_constant_override("separation", 12)
	_options.add_child(summary)
	var badge := ItemIcon.new()
	badge.custom_minimum_size = Vector2(72, 72)
	badge.set_archetype(archetype)
	summary.add_child(badge)
	var words := _label(archetype_text(archetype, weapons))
	_options.remove_child(words)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.add_child(words)


## `picked`: the weapons the player chose (main hand, off hand), in place of the
## archetype's own.
static func archetype_text(a: ArchetypeData, picked: Array = []) -> String:
	var stats := PackedStringArray()
	for k in a.starting_stats.size():
		if a.starting_stats[k] > 0:
			stats.append("%s %d" % [CharacterSheet.STAT_NAMES[k], a.starting_stats[k]])
	var gear := PackedStringArray()
	for w in (picked if not picked.is_empty() else a.weapons):
		if w:
			gear.append(w.display_name)
	var armor := a.armor.filter(func(piece): return piece != null)
	if not armor.is_empty():
		gear.append("%d armor pieces (%s)" % [armor.size(), ", ".join(armor.map(func(piece: ArmorData): return piece.display_name))])
	return "%s: %s\nStarts with %s. Gear: %s" % [a.display_name, a.description, ", ".join(stats), ", ".join(gear)]


func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_options.add_child(label)
	return label


## A row of head tiles (a shape: the tile shows the head with that choice).
func _head_row(title: String, part: String, names: Array) -> void:
	var header := _row_header()
	var flow := _tile_grid(HEAD_COLUMNS)
	var buttons: Array = []
	for i in names.size():
		var tile := HeadTile.new(self, part, i, HEAD_TILE)
		tile.tooltip_text = names[i]
		tile.pressed.connect(func(): pick(part, i))
		tile.mouse_entered.connect(tile.grab_focus)
		flow.add_child(tile)
		buttons.append(tile)
		_head_tiles.append(tile)
	_rows.append({"part": part, "buttons": buttons, "header": header, "title": title, "names": names})


## A row of color swatches, ending in "Custom color", which opens a color
## picker. `none_first`: the first is "no color" (the armor's own).
func _swatch_row(title: String, part: String, names: Array, tones: PackedColorArray, none_first := false) -> void:
	var header := _row_header()
	var flow := _tile_grid(SWATCH_COLUMNS)
	var buttons: Array = []
	var count := tones.size() + (1 if none_first else 0)
	for i in count + 1:
		var swatch := Swatch.new(UiTheme.touch_square(SWATCH))
		if i == count:
			swatch.custom = true
			swatch.tone = look.custom_color(part) if look.custom.has(part) else Color.WHITE
			swatch.has_tone = look.custom.has(part)
			swatch.tooltip_text = "Custom color"
			swatch.pressed.connect(func(): _pick_custom(part, swatch))
		else:
			if none_first and i == 0:
				swatch.none = true
			else:
				swatch.tone = tones[i - (1 if none_first else 0)]
			var tip: String = names[i] if i < names.size() else "%d / %d" % [i + 1, count]
			swatch.tooltip_text = tip
			swatch.pressed.connect(func(): pick(part, i))
		swatch.mouse_entered.connect(swatch.grab_focus)
		flow.add_child(swatch)
		buttons.append(swatch)
	var shown_names: Array = []
	for i in count:
		shown_names.append(names[i] if i < names.size() else "%d / %d" % [i + 1, count])
	shown_names.append("Custom color")
	_rows.append({"part": part, "buttons": buttons, "header": header, "title": title, "names": shown_names})


## Opens the color picker for a part's custom color.
func _pick_custom(part: String, swatch: Swatch) -> void:
	var start := look.custom_color(part) if look.custom.has(part) else Color("c08040")
	ColorPrompt.ask(self, "Custom color", start, func(color: Color, accepted: bool):
		if not accepted:
			if is_inside_tree():
				swatch.grab_focus.call_deferred()
			return
		look.set_custom(part, color, RIG.skin_tones.size())
		swatch.tone = color
		swatch.has_tone = true
		pick(part, int(look.get(part)))
		if is_inside_tree():
			swatch.grab_focus.call_deferred())


## A grid of tiles with a fixed number of columns (the same in every row of
## the step, so the pad's columns line up).
func _tile_grid(columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	_options.add_child(grid)
	return grid


func _row_header() -> Label:
	var header := Label.new()
	header.add_theme_font_size_override("font_size", 17)
	header.add_theme_color_override("font_color", STYLE.grace_pale)
	_options.add_child(header)
	return header


## Sets one part of the look (an Appearance property) to choice `value`.
func pick(part: String, value: int) -> void:
	var before_color := look.marking_takes_color()
	var before_jewelry := look.jewelry > 0
	look.set(part, value)
	if part == "sex":
		# A new sex starts on its first face and hair style (a random look on the quick start).
		look.face = 0
		look.hair = 0
		look.facial_hair = 0
		look.jewelry = 0
		if is_quick():
			randomize_look()
		_show_step(step, false)
		_focus_choice(part, value)
		return
	if (part == "markings" and look.marking_takes_color() != before_color) \
			or (part == "jewelry" and (value > 0) != before_jewelry):
		_show_step(step, false)
		_focus_choice(part, value)
		return
	# Show what the change colors.
	if part == "armor_dye":
		_armored = true
	elif part == "clothes_color":
		_armored = false
	_refresh()


## Puts the focus back on the tile just picked in row `part`, after the step's
## options were rebuilt (a rebuild would leave it on the first row).
func _focus_choice(part: String, value: int) -> void:
	for row in _rows:
		if row.part == part and value < row.buttons.size():
			row.buttons[value].grab_focus()
			return


## Marks each row's picked tile, names the choice and redraws the preview and
## the head tiles (their colors follow the look).
func _refresh() -> void:
	for row in _rows:
		var at := int(look.get(row.part))
		row.header.text = "%s  ·  %s" % [row.title, row.names[at]]
		for i in row.buttons.size():
			row.buttons[i].chosen = i == at
			row.buttons[i].queue_redraw()
	for k in _archetype_tiles.size():
		_archetype_tiles[k].icon_view.set_flags(false, false, ARCHETYPES.archetypes[k] == archetype)
	for tile in _weapon_tiles:
		var hand: int = tile.get_meta("hand")
		var locked: bool = hand == 1 and weapons[0] != null and weapons[0].two_handed and _tile_weapon(tile) != null
		tile.disabled = locked
		tile.icon_view.set_flags(locked, false, weapons[hand] == _tile_weapon(tile))
	if step == Step.OUTFIT:
		for b in _options.find_children("*", "Button", true, false):
			if b.button_group:
				b.set_pressed_no_signal((b.text == "In armor") == _armored)
	_redraw_preview()


func _redraw_preview() -> void:
	if _doll:
		_doll.queue_redraw()
	for tile in _head_tiles:
		tile.redraw()


# --- The preview ---

## The gear the preview wears: the new character's archetype, or the gear of
## the one made.
func _update_gear() -> void:
	var sheet: CharacterSheet = _editing
	if sheet == null:
		sheet = CharacterSheet.new()
		sheet.start_as(archetype, weapons)
	_gear = sheet.to_preset(CATALOG.presets, BASE)


## A fighter for the preview with `with_look`: in the gear (armor, and the
## weapons on the steps that show the whole body) or in plain clothes.
func _fighter(with_look: Appearance, geared: bool, with_weapons: bool, turned := facing) -> FighterState:
	var stats: FighterStats = _gear.duplicate() if geared else BASE.duplicate()
	stats.appearance = with_look
	var keys := [] if geared else ["helm", "gloves", "chest", "pants"]
	if not (geared and with_weapons):
		keys += ["weapon", "off_hand"]
	for key in keys:
		stats.set(key, null)
	var f := FighterState.new(stats, rules)
	f.facing = turned
	return f


## Draws `f` into `doll` so the point `up` pixels above its feet is at the
## middle of `box`, magnified by `zoom`.
func _paint(doll: Node2D, f: FighterState, box: Vector2, zoom: float, up: float) -> void:
	doll.scale = Vector2(zoom, zoom)
	var feet := box / 2.0 / zoom + Vector2(0, up * PREVIEW_Y_SCALE)
	doll.draw_set_transform(feet, 0.0, Vector2(1.0, PREVIEW_Y_SCALE))
	doll.draw_circle(Vector2.ZERO, f.stats.body_radius * RIG.shadow_scale, Color(STYLE.ink, 0.5))
	_painter.forget_fighters()
	_painter.draw(doll, f, feet, PREVIEW_Y_SCALE, 0, 0, Color.WHITE)


## The view of the whole body and of the face: [zoom, point above the feet].
func _body_view(box: Vector2) -> Array:
	var height := _painter.head_top()
	return [box.y * BODY_FILL / (height * PREVIEW_Y_SCALE), height / 2.0]


func _face_view(box: Vector2, shown: float, center: float) -> Array:
	var head := RIG.head_top_height
	return [minf(box.y, box.x) / (head * shown * PREVIEW_Y_SCALE), RIG.neck_height + head * center]


func _draw_preview() -> void:
	var box := _preview.size
	var body := _body_view(box)
	var face := _face_view(box, FACE_SHOWN, FACE_CENTER)
	var zoom := lerpf(body[0], face[0], _view)
	var up := lerpf(body[1], face[1], _view)
	var on_face := step in [Step.FACE, Step.HAIR]
	_paint(_doll, _fighter(look, _armored and not on_face, step != Step.OUTFIT or _armored), box, zoom, up)


func _on_preview_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_drag += event.relative.x
		while absf(_drag) >= DRAG_PER_FACING:
			turn(int(signf(_drag)))
			_drag -= signf(_drag) * DRAG_PER_FACING
	elif event is InputEventMouseButton:
		_drag = 0.0


## A head drawn into a tile, for the choice `value` of `part` (the rest of
## the look as it is now).
func _draw_head_tile(doll: Node2D, tile: Control, part: String, value: int) -> void:
	var shown := Appearance.from_dict(look.to_dict(), RIG.skin_tones.size())
	shown.set(part, value)
	if part == "sex":
		shown.face = 0
		shown.hair = 0
		shown.facial_hair = 0
		shown.jewelry = 0
	var view := _face_view(tile.size, TILE_SHOWN[part], TILE_CENTER[part])
	_paint(doll, _fighter(shown, false, false, FACING_FRONT), tile.size, view[0], view[1])


# --- Tiles ---

## A color to pick: a swatch (or, for "none", a crossed-out one).
class Swatch extends Button:
	var tone := Color.WHITE
	var none := false
	## The "Custom color" swatch: a rainbow until a color is picked, then that color.
	var custom := false
	var has_tone := false
	var chosen := false

	func _init(side: int) -> void:
		custom_minimum_size = Vector2(side, side)
		focus_mode = Control.FOCUS_ALL
		var kingdom: ArtStyle = load("res://art/style/kingdom.tres")
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		var focus := StyleBoxFlat.new()
		focus.draw_center = false
		focus.border_color = kingdom.grace
		focus.set_border_width_all(3)
		focus.set_corner_radius_all(3)
		add_theme_stylebox_override("focus", focus)
		_init_focus_redraw()

	func _draw() -> void:
		var kingdom: ArtStyle = load("res://art/style/kingdom.tres")
		var inner := Rect2(Vector2.ZERO, size).grow(-6)
		if custom and not has_tone:
			for k in 6:
				draw_rect(Rect2(inner.position + Vector2(inner.size.x * k / 6.0, 0), Vector2(inner.size.x / 6.0 + 1, inner.size.y)),
					Color.from_hsv(k / 6.0, 0.7, 0.9))
		else:
			draw_rect(inner, kingdom.stone if none else tone)
		if custom:
			var c := inner.get_center()
			draw_line(c - Vector2(7, 0), c + Vector2(7, 0), kingdom.ink, 3.0)
			draw_line(c - Vector2(0, 7), c + Vector2(0, 7), kingdom.ink, 3.0)
		if none:
			draw_line(inner.position + Vector2(0, inner.size.y), inner.position + Vector2(inner.size.x, 0), kingdom.health, 3.0)
		draw_rect(inner, kingdom.ink, false, 2.0)
		if chosen:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-1), kingdom.grace, false, 3.0)
		if has_focus():
			FocusRing.draw_on(self, Rect2(Vector2.ZERO, size))

	func _init_focus_redraw() -> void:
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)


## A head to pick: a tile that draws the character's head with one choice.
class HeadTile extends Button:
	var chosen := false

	func _init(creator: CharacterCreator, part: String, value: int, side: int) -> void:
		custom_minimum_size = Vector2(side, side)
		focus_mode = Control.FOCUS_ALL
		clip_contents = true
		var kingdom: ArtStyle = load("res://art/style/kingdom.tres")
		var back := StyleBoxFlat.new()
		back.bg_color = kingdom.void_color
		back.set_corner_radius_all(3)
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(state, back)
		var focus := StyleBoxFlat.new()
		focus.draw_center = false
		focus.border_color = kingdom.grace
		focus.set_border_width_all(3)
		focus.set_corner_radius_all(3)
		add_theme_stylebox_override("focus", focus)
		var doll := Node2D.new()
		doll.draw.connect(creator._draw_head_tile.bind(doll, self, part, value))
		add_child(doll)
		var rim := Control.new()
		rim.set_anchors_preset(Control.PRESET_FULL_RECT)
		rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rim.draw.connect(func():
			rim.draw_rect(Rect2(Vector2.ZERO, rim.size).grow(-1), kingdom.grace if chosen else kingdom.stone_light,
				false, 3.0 if chosen else 2.0)
			if has_focus():
				FocusRing.draw_on(rim, Rect2(Vector2.ZERO, rim.size)))
		focus_entered.connect(rim.queue_redraw)
		focus_exited.connect(rim.queue_redraw)
		add_child(rim)

	func redraw() -> void:
		queue_redraw()
		for child in get_children():
			child.queue_redraw()
