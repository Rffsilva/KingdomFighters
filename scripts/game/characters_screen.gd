extends Control
## The Kingdom screen: 3 character slots (CharacterRoster). An empty slot has
## Create (a name, then the character creator's looks), a filled one
## Rename, Appearance and Delete (only the name and look can change), and its banner opens Kingdom mode for that
## character: their castle's courtyard (courtyard.gd), whose gear chest
## changes their gear. A new character starts at level 1 and doesn't level
## up here (2026-10-24): levels are earned in the Dungeon (and later the
## Arena), which raises `level`, and the pages below pick each earned level
## (`levels_to_pick`): the dungeon's end opens them (`level_up_slot`), and a
## slot with levels waiting has a Level up button. Each level spends its stat points,
## then makes the level's Skill offers (a Special every 3 levels, a Super
## every 5, an Ultimate every 10: SkillOffers rolls 3, the player picks 1, or
## spends one of the character's rerolls for 3 others), and at level 30 the
## gear pages pick the weapons, armor (within carry capacity) and each
## weapon set's Skills.
## Gamepad: D-pad or left stick to move, A to pick, B to go back. Keyboard:
## arrows or WASD, Enter, Esc. Touch: tap.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const MAIN_MENU := "res://scenes/main_menu.tscn"
const RIG: SpriteRig = preload("res://art/human/rig.tres")
const VersusSelectScript := preload("res://scripts/game/versus_select.gd")
const StarChart := preload("res://scripts/game/star_chart.gd")
const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")
## The archetype page: the side of an archetype's tile and the tiles in a row.
const ARCHETYPE_TILE := 96
const ARCHETYPE_COLUMNS := 5

enum Page { SLOTS, NAME, LOOK, ARCHETYPE, DELETE, STATS, OFFER, WEAPONS, ARMOR, SKILLS, DONE }

## The panel's size, and with the side panel of learned Skills.
const BOX_SIZE := Vector2(860, 660)
const BOX_SIZE_WITH_SIDE := Vector2(1240, 690)
const SIDE_WIDTH := 330
## The character creator's preview: how much bigger than in a fight, and the
## view's vertical squash (as in the arena).
const PREVIEW_ZOOM := 2.8
const PREVIEW_Y_SCALE := 0.8
## Kingdom mode: the castle courtyard.
const COURTYARD := "res://scenes/courtyard.tscn"

## The courtyard's character (a slot).
static var courtyard_slot := -1
## The slot whose earned levels the screen opens on, set by the dungeon's
## end (-1: the Kingdom's slots as usual).
static var level_up_slot := -1

## Changes scene (to the courtyard); tests swap it to stay on this screen.
var open_scene := func(path: String): get_tree().change_scene_to_file(path)

var roster := CharacterRoster.new()
var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
var rng := RandomNumberGenerator.new()

var _page := Page.SLOTS
## Opened by the dungeon's end: once the levels are picked, back to the courtyard.
var _from_dungeon := false
var _body: VBoxContainer
var _title: Label
## The slot being created, levelled up or deleted.
var _slot := 0
## The character being levelled up: a working copy, saved into the slot once
## the level is done.
var _draft: CharacterSheet
## Points spent this level, per stat (they can be taken back until the
## level is confirmed).
var _added: Array[int] = []
## Skill offers still to make at this level, and the one shown.
var _pending: Array[CharacterSheet.Kind] = []
var _offer: Array[ActionData] = []
var _name_edit: LineEdit
## The character creator: the new character's name, the look being picked
## (a copy, kept only on Start or Save) and the preview's facing.
var _new_name := ""
var _look: Appearance
var _look_facing := 2
## Whether the preview wears the character's armor (else plain clothes).
var _look_armor := false
var _painter := CharacterPainter.new(RIG)
var _box: PanelContainer
var _side: PanelContainer
var _side_body: VBoxContainer
## Gear editing: whether the Skill picker starts from the automatic loadout
## (no Skills picked yet).
var _auto_skills := false


func _ready() -> void:
	SoundPlayer.music(&"title")
	TouchControls.fit_screen(get_tree().root)
	InputBindings.add_gamepad_ui_buttons()
	rng.randomize()
	roster.load_saved()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.build(STYLE)
	var background := ColorRect.new()
	background.color = STYLE.void_color
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_box = PanelContainer.new()
	_box.custom_minimum_size = BOX_SIZE
	center.add_child(_box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	_box.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	margin.add_child(row)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	_build_side(row)
	_title = Label.new()
	_title.theme_type_variation = &"TitleLabel"
	_title.add_theme_font_size_override("font_size", 26)
	column.add_child(_title)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 12)
	scroll.add_child(_body)
	var pick := level_up_slot
	level_up_slot = -1
	if pick >= 0 and pick < roster.slots.size() and roster.slots[pick] != null and roster.slots[pick].levels_to_pick() > 0:
		courtyard_slot = pick
		_from_dungeon = true
		_start_level(pick)
	else:
		_show_slots(courtyard_slot)


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	match _page:
		Page.SLOTS:
			get_tree().change_scene_to_file(MAIN_MENU)
		Page.ARCHETYPE:
			_show_look(_slot)
		Page.LOOK:
			# Back to the name when creating, else nothing changes.
			if roster.slots[_slot] == null:
				_show_name(_slot, _new_name)
			else:
				_show_slots(_slot)
		Page.DONE, Page.WEAPONS, Page.ARMOR, Page.SKILLS:
			# Gear changes are saved only by the Skills page's Save.
			_show_slots(_slot)
		_:
			# Leaving a level halfway drops it: nothing is saved.
			_show_slots()


# --- Pages ---

func _show_slots(focus_slot := -1) -> void:
	_start_page(Page.SLOTS, "Kingdom")
	_text("Up to %d characters. Each starts at level 1; levels (up to %d) are earned in the Dungeon (the Arena later). Pick a character's banner to enter the Kingdom with them: their gear chest is in the courtyard." % [
		CharacterRoster.SLOTS, rules.max_level])
	var first: Button = null
	var focus: Button = null
	for i in CharacterRoster.SLOTS:
		var c: CharacterSheet = roster.slots[i]
		var panel := PanelContainer.new()
		_body.add_child(panel)
		var pad := MarginContainer.new()
		for side in ["left", "right", "top", "bottom"]:
			pad.add_theme_constant_override("margin_" + side, 12)
		panel.add_child(pad)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		pad.add_child(row)
		var slot := i
		var main: Button
		if c == null:
			var info := Label.new()
			info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.text = "Slot %d: empty" % (i + 1)
			row.add_child(info)
		else:
			# The banner: picking it enters Kingdom mode with this character.
			var archetype := ARCHETYPES.find(c.archetype)
			if archetype:
				var badge := ItemIcon.new()
				badge.custom_minimum_size = Vector2(64, 64)
				badge.set_archetype(archetype)
				row.add_child(badge)
			main = _button(row, _summary(c), func(): _enter_courtyard(slot))
			main.alignment = HORIZONTAL_ALIGNMENT_LEFT
			main.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			main.tooltip_text = "Enter the Kingdom with %s" % c.name
		var buttons := VBoxContainer.new()
		row.add_child(buttons)
		if c == null:
			main = _button(buttons, "Create", func(): _show_name(slot))
		else:
			if c.levels_to_pick() > 0:
				_button(buttons, "Level up (%d)" % c.levels_to_pick(), func(): _start_level(slot))
			_button(buttons, "Rename", func(): _show_name(slot))
			_button(buttons, "Appearance", func(): _show_look(slot))
			_button(buttons, "Delete", func(): _show_delete(slot))
		if first == null:
			first = main
		if i == focus_slot:
			focus = main
	var back := _button(_body, "Back  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B),
		func(): get_tree().change_scene_to_file(MAIN_MENU))
	(focus if focus else first if first else back).grab_focus()


## Kingdom mode with the character in `slot`: their castle's courtyard.
func _enter_courtyard(slot: int) -> void:
	courtyard_slot = slot
	open_scene.call(COURTYARD)


## Names a new character (then the look), or renames one already made: a
## character's name and look can always change, nothing else.
func _show_name(slot: int, given := "") -> void:
	_slot = slot
	var c: CharacterSheet = roster.slots[slot]
	_start_page(Page.NAME, "Rename: %s" % c.name if c else "New character")
	if c:
		_text("Change %s's name. A character's name and look can always change; their level, stats, Skills and gear are earned in the Kingdom." % c.name)
	else:
		_text("Name your character. They start at level 1. Next, pick how they look, then their archetype.")
	_name_edit = LineEdit.new()
	_name_edit.text = given if given != "" else c.name if c else "Fighter %d" % (slot + 1)
	_name_edit.max_length = 24
	_name_edit.custom_minimum_size = Vector2(0, 48)
	_name_edit.select_all_on_focus = true
	_name_edit.text_submitted.connect(func(_t): _rename() if c else _to_look())
	_name_edit.gui_input.connect(_on_name_input)
	_body.add_child(_name_edit)
	var next := _button(_body, "Save name" if c else "Next: appearance", _rename if c else _to_look)
	_button(_body, "Cancel  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B), func(): _show_slots(slot))
	next.grab_focus()


## On a phone Godot's own text field doesn't bring up the keyboard in the
## browser, so a tap asks for the name with the browser's own prompt (like
## Online Versus's room code). Only a tap does: a real mouse click and the
## keyboard type into the field as usual.
func _on_name_input(event: InputEvent) -> void:
	var tapped: bool = event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT \
			and event.device == InputEvent.DEVICE_ID_EMULATION
	if not tapped or not OS.has_feature("web"):
		return
	_name_edit.accept_event()
	var typed: Variant = JavaScriptBridge.eval("window.prompt('Name your character', %s)" % JSON.stringify(_name_edit.text), true)
	if typed is String:
		_name_edit.text = typed.strip_edges().left(_name_edit.max_length)


## Saves the renamed character (an empty name keeps the old one).
func _rename() -> void:
	var c: CharacterSheet = roster.slots[_slot]
	var name := _name_edit.text.strip_edges()
	if name != "":
		c.name = name
		roster.save()
	_show_slots(_slot)


func _to_look() -> void:
	_new_name = _name_edit.text.strip_edges()
	_look = null
	_show_look(_slot)


## The character creator's look: sex, face, hair style and color, facial
## hair (men), eye and skin color, markings and their color and the clothes'
## color, with
## a preview that turns. For a new character (an empty slot) it ends with
## the archetype page; for one already made, Save keeps the new look.
func _show_look(slot: int, focus_part := "sex", focus_next := true) -> void:
	_slot = slot
	var c: CharacterSheet = roster.slots[slot]
	if _look == null or _page != Page.LOOK:
		_look = Appearance.from_dict(c.appearance.to_dict() if c else {}, RIG.skin_tones.size())
	_start_page(Page.LOOK, "Appearance: %s" % (c.name if c else _new_name))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_body.add_child(row)
	var box := Control.new()
	box.custom_minimum_size = Vector2(240, 300)
	box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(box)
	var preview := Node2D.new()
	preview.scale = Vector2(PREVIEW_ZOOM, PREVIEW_ZOOM)
	preview.draw.connect(_draw_preview.bind(preview, box))
	box.add_child(preview)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 4)
	grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(grid)
	# Each row: label, Appearance property, choice names, and the rig's
	# tones for a color (shown as a swatch).
	var rows: Array = [
		["Sex", "sex", Appearance.SEX_NAMES, null],
		["Face", "face", Appearance.FACE_NAMES[_look.sex], null],
		["Hair", "hair", Appearance.HAIR_NAMES[_look.sex], null],
		["Hair color", "hair_color", Appearance.HAIR_COLOR_NAMES, RIG.hair_tones],
	]
	if _look.sex == 0:
		rows.append(["Facial hair", "facial_hair", Appearance.FACIAL_HAIR_NAMES, null])
	rows.append_array([
		["Eyes", "eye_color", Appearance.EYE_COLOR_NAMES, RIG.eye_tones],
		["Skin", "skin", [], RIG.skin_tones],
		["Markings", "markings", Appearance.MARKING_NAMES, null],
		["Marking color", "marking_color", Appearance.MARKING_COLOR_NAMES, RIG.marking_tones],
		["Clothes", "clothes_color", Appearance.CLOTHES_COLOR_NAMES, RIG.clothes_tones],
		["Armor dye", "armor_dye", Appearance.ARMOR_DYE_NAMES, null],
	])
	var focus: Button = null
	for entry in rows:
		var part: String = entry[1]
		var at := int(_look.get(part))
		var names: Array = entry[2]
		var tones = entry[3]
		var count: int = names.size() if not names.is_empty() else tones.size()
		var text := "%s  (%d / %d)" % [names[at], at + 1, count] if not names.is_empty() else "%d / %d" % [at + 1, count]
		var buttons := _picker_row(grid, entry[0], text, func(step): _step_look(part, step, count), false)
		var value: Label = grid.get_child(grid.get_child_count() - 2)
		value.custom_minimum_size = Vector2(260, 0)
		if tones != null:
			# A swatch of the color next to its name or number.
			value.add_theme_color_override("font_color", (tones[at] as Color).lerp(Color.WHITE, 0.15))
			value.text = "■■■  " + value.text
		if part == focus_part:
			focus = buttons[1] if focus_next else buttons[0]
	var shown := _picker_row(grid, "Preview", "In armor" if _look_armor else "In clothes", func(_step):
		_look_armor = not _look_armor
		_show_look(_slot, "preview"), false)
	if focus_part == "preview":
		focus = shown[1]
	var turn := _picker_row(grid, "Turn", "", func(step):
		_look_facing = posmod(_look_facing - step, 8)
		preview.queue_redraw(), false)
	if focus_part == "turn":
		focus = turn[1]
	var done: Button
	if c == null:
		done = _button(_body, "Next: archetype", func(): _show_archetype(slot))
		_button(_body, "Back to the name  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B),
			func(): _show_name(slot, _new_name))
	else:
		done = _button(_body, "Save", func():
			c.appearance = _look
			roster.save()
			_show_slots(slot))
		_button(_body, "Cancel  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B), func(): _show_slots(slot))
	(focus if focus else done).grab_focus()


## Steps one part of the look (an Appearance property) to the next or
## previous choice, wrapping around. A new sex starts on its first face and
## hair style.
func _step_look(part: String, step: int, count: int) -> void:
	_look.set(part, posmod(int(_look.get(part)) + step, count))
	if part == "sex":
		_look.face = 0
		_look.hair = 0
		_look.facial_hair = 0
	# Show what the change colors.
	if part == "armor_dye":
		_look_armor = true
	elif part == "clothes_color":
		_look_armor = false
	_show_look(_slot, part, step > 0)


## The preview: the character standing, facing `_look_facing`, in plain
## clothes or in the armor they wear (`_look_armor`), drawn into `doll`
## (scaled up by PREVIEW_ZOOM) in `box`.
func _draw_preview(doll: Node2D, box: Control) -> void:
	var stats: FighterStats = BASE.duplicate()
	if _look_armor:
		var c: CharacterSheet = roster.slots[_slot] if roster.slots[_slot] else CharacterSheet.new()
		stats = c.to_preset(CATALOG.presets, BASE)
	stats.appearance = _look
	for key in ["weapon", "off_hand", "weapon_2", "off_hand_2"] + ([] if _look_armor else ["helm", "gloves",
			"chest", "pants"]):
		stats.set(key, null)
	var f := FighterState.new(stats, rules)
	f.facing = _look_facing
	var feet := Vector2(box.size.x / 2.0, box.size.y - 20) / PREVIEW_ZOOM
	doll.draw_set_transform(feet, 0.0, Vector2(1.0, PREVIEW_Y_SCALE))
	doll.draw_circle(Vector2.ZERO, stats.body_radius * RIG.shadow_scale, Color(STYLE.ink, 0.5))
	_painter.forget_fighters()
	_painter.draw(doll, f, feet, PREVIEW_Y_SCALE, 0, 0, Color.WHITE)


## The new character's archetype (decided 2026-10-25): it spends level 1's
## stat points and gives the starting gear; the chest starts empty.
func _show_archetype(slot: int) -> void:
	_slot = slot
	_start_page(Page.ARCHETYPE, "Archetype: %s" % _new_name)
	_text("Pick an archetype. It spends your first %d stat points and gives your starting gear; your chest starts empty. After that nothing is locked in: your stats and weapons decide what you become." % rules.stat_points_per_level)
	var first: Button = null
	var grid := GridContainer.new()
	grid.columns = ARCHETYPE_COLUMNS
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_body.add_child(grid)
	var detail := _text("")
	detail.custom_minimum_size = Vector2(0, 96)
	for a in ARCHETYPES.archetypes:
		var archetype: ArchetypeData = a
		var b := ItemTile.of_archetype(archetype, archetype.display_name, ARCHETYPE_TILE)
		b.pressed.connect(func(): _create(archetype))
		b.focus_entered.connect(func(): detail.text = _archetype_text(archetype))
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		cell.add_child(b)
		var caption := Label.new()
		caption.text = archetype.display_name
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.add_theme_font_size_override("font_size", 15)
		cell.add_child(caption)
		grid.add_child(cell)
		if first == null:
			first = b
	_button(_body, "Back to the look  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B), func(): _show_look(slot))
	first.grab_focus()


static func _archetype_text(a: ArchetypeData) -> String:
	var stats := PackedStringArray()
	for k in a.starting_stats.size():
		if a.starting_stats[k] > 0:
			stats.append("%s %d" % [CharacterSheet.STAT_NAMES[k], a.starting_stats[k]])
	var gear := PackedStringArray()
	for w in a.weapons:
		if w:
			gear.append(w.display_name)
	var armor := a.armor.filter(func(piece): return piece != null)
	if not armor.is_empty():
		gear.append("%d armor pieces (%s)" % [armor.size(), ", ".join(armor.map(func(piece: ArmorData): return piece.display_name))])
	return "%s: %s\nStarts with %s. Gear: %s" % [a.display_name, a.description, ", ".join(stats), ", ".join(gear)]


## Makes the new character: the name and look picked, starting as `a`.
func _create(a: ArchetypeData = null) -> void:
	if _page == Page.NAME and is_instance_valid(_name_edit):
		_new_name = _name_edit.text.strip_edges()
	var c := CharacterSheet.new()
	if a:
		c.start_as(a)
	c.name = _new_name
	if c.name == "":
		c.name = "Fighter %d" % (_slot + 1)
	if _look:
		c.appearance = _look
	roster.slots[_slot] = c
	roster.save()
	_look = null
	# A new character starts at level 1: levels are earned in the Kingdom
	# (the Arena and the Dungeon), not here.
	_show_slots(_slot)


func _show_delete(slot: int) -> void:
	_slot = slot
	var c: CharacterSheet = roster.slots[slot]
	_start_page(Page.DELETE, "Delete %s?" % c.name)
	_text("%s (level %d) will be gone for good." % [c.name, c.level])
	var cancel := _button(_body, "Cancel  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B),
		func(): _show_slots(slot))
	_button(_body, "Delete %s" % c.name, func():
		roster.slots[slot] = null
		roster.save()
		_show_slots(slot))
	cancel.grab_focus()


## The next level: a working copy of the character one level up, with that
## level's stat points to spend.
func _start_level(slot: int) -> void:
	_slot = slot
	var c: CharacterSheet = roster.slots[slot]
	if c.levels_to_pick() <= 0:
		_show_slots(slot)
		return
	_draft = CharacterSheet.from_dict(c.to_dict())
	_draft.level = c.picked() + 1
	_added.clear()
	_added.resize(_draft.stats.size())
	_added.fill(0)
	if _points_left() > 0:
		_show_stats()
	else:
		_after_stats()


func _points_left() -> int:
	return CharacterSheet.points_at(_draft.level, rules) - _draft.spent_points()


func _show_stats(focus_row := 0, focus_plus := true) -> void:
	_start_page(Page.STATS, "%s: level %d" % [_draft.name, _draft.level])
	var left := _points_left()
	_text("Level %d. Spend %d stat point%s (%d left)." % [_draft.level, rules.stat_points_per_level,
		"" if rules.stat_points_per_level == 1 else "s", left])
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	_body.add_child(grid)
	var focus: Button = null
	for k in CharacterSheet.STAT_NAMES.size():
		var label := Label.new()
		label.text = CharacterSheet.STAT_NAMES[k]
		label.custom_minimum_size = Vector2(220, 0)
		grid.add_child(label)
		var value := Label.new()
		value.text = str(_draft.stats[k]) + ("  (+%d)" % _added[k] if _added[k] > 0 else "")
		value.custom_minimum_size = Vector2(110, 0)
		if _added[k] > 0:
			value.add_theme_color_override("font_color", STYLE.grace)
		grid.add_child(value)
		var stat := k
		var minus := _button(grid, "-", func(): _change(stat, -1, false))
		minus.custom_minimum_size = Vector2(64, 44)
		minus.disabled = _added[k] <= 0
		var plus := _button(grid, "+", func(): _change(stat, 1, true))
		plus.custom_minimum_size = Vector2(64, 44)
		plus.disabled = left <= 0
		if k == focus_row:
			focus = plus if focus_plus else minus
	var s := _draft.fighter_stats(BASE)
	_show_side(s)
	_text("Health %d   Mana %d   Stamina %d   Carry capacity %d" % [rules.max_health(s), rules.max_mana(s),
		rules.max_stamina(s), rules.carry_capacity(s)])
	var unlocks := CharacterSheet.unlocks_at(_draft.level, rules)
	if not unlocks.is_empty():
		_text("Then choose: %s." % ", ".join(unlocks.map(func(k): return "a " + CharacterSheet.KIND_NAMES[k])))
	var confirm := _button(_body, "Confirm level %d" % _draft.level, _after_stats)
	confirm.disabled = left > 0
	_button(_body, "Stop here  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B), func(): _show_slots(_slot))
	if focus == null or focus.disabled:
		focus = confirm if not confirm.disabled else null
	if focus == null:
		# The first stat with a button that still works.
		for child in grid.get_children():
			if child is Button and not child.disabled:
				focus = child
				break
	if focus:
		focus.grab_focus()


func _change(stat: int, step: int, plus: bool) -> void:
	if step > 0 and _points_left() <= 0:
		return
	if step < 0 and _added[stat] <= 0:
		return
	_added[stat] += step
	_draft.stats[stat] += step
	_show_stats(stat, plus)


func _after_stats() -> void:
	_pending = CharacterSheet.unlocks_at(_draft.level, rules)
	_next_offer()


func _next_offer() -> void:
	if _pending.is_empty():
		_finish_level()
		return
	var kind: CharacterSheet.Kind = _pending[0]
	_offer = _saved().offer_for(_draft.level, kind)
	if _offer.is_empty():
		_roll(kind, [])
	_show_offer(kind)


func _saved() -> CharacterSheet:
	return roster.slots[_slot]


## Rolls the offer of `kind`, leaving out `skip` too (the offer a reroll
## replaces) unless that leaves nothing, and saves it on the character.
func _roll(kind: CharacterSheet.Kind, skip: Array[ActionData]) -> void:
	var s := _draft.fighter_stats()
	var known: Array[ActionData] = _draft.learned(kind).duplicate()
	known.append_array(skip)
	_offer = SkillOffers.roll(_pool(kind), s, known, rules.offer_choices, rng, rules)
	if _offer.is_empty() and not skip.is_empty():
		_offer = SkillOffers.roll(_pool(kind), s, _draft.learned(kind), rules.offer_choices, rng, rules)
	_saved().set_offer(_draft.level, kind, _offer)
	roster.save()


func _reroll(kind: CharacterSheet.Kind) -> void:
	if _draft.rerolls_left(kind, rules) <= 0:
		return
	_draft.rerolls_used[kind] += 1
	_saved().rerolls_used[kind] = _draft.rerolls_used[kind]
	_roll(kind, _offer.duplicate())
	_show_offer(kind)


func _pool(kind: CharacterSheet.Kind) -> Array[ActionData]:
	return [CATALOG.specials, CATALOG.supers, CATALOG.ultimates][kind]


func _show_offer(kind: CharacterSheet.Kind) -> void:
	var kind_name: String = CharacterSheet.KIND_NAMES[kind]
	_start_page(Page.OFFER, "%s: level %d" % [_draft.name, _draft.level])
	var s := _draft.fighter_stats()
	_show_side(s)
	var total := 0
	for skill in SkillOffers.candidates(_pool(kind), s, _draft.learned(kind), rules):
		total += SkillOffers.weight(skill, s, rules)
	if _offer.is_empty():
		_text("No %s can be offered yet: put points in the stats Skills require (Strength, Intelligence, Precision, Spirit or Dexterity)." %
			kind_name)
		_button(_body, "Continue", _picked.bind(null)).grab_focus()
		return
	var left := _draft.rerolls_left(kind, rules)
	_text("Choose a %s. Offers are drawn like a raffle: each %s gets a ticket per point you have in the stats it requires, minus %d per point you're short of them (up to %d short; %d tickets in all). One you can't use yet stays locked until you meet its requirements." % [
		kind_name, kind_name, rules.offer_missing_point_penalty, rules.offer_lookahead_points, total])
	var first: Button = null
	for skill in _offer:
		var needs := skill.requirements_text()
		var missing := SkillOffers.missing_points(skill, s)
		var b := _skill_card(skill, "%s %s · %s%s · %d tickets" % [
			ActionData.skill_class_name(skill.required_class), kind_name,
			"requires " + needs if needs != "" else "no requirements, no weapon needed",
			" (%d more, locked until then)" % missing if missing > 0 else "",
			SkillOffers.weight(skill, s, rules)])
		b.pressed.connect(_picked.bind(skill))
		_body.add_child(b)
		if first == null:
			first = b
	var reroll := _button(_body, "Reroll  (%d of %d %s rerolls left)" % [left,
		CharacterSheet.rerolls_for(kind, rules), kind_name], _reroll.bind(kind))
	reroll.disabled = left <= 0
	_button(_body, "Stop here  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B), func(): _show_slots(_slot))
	first.grab_focus()


## A button showing a Skill: its name, `info`, what it does and its star
## chart.
func _skill_card(skill: ActionData, info: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 168)
	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 10)
	b.add_child(pad)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	pad.add_child(row)
	var icon := ItemIcon.new()
	icon.custom_minimum_size = Vector2(120, 120)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.set_skill(skill)
	row.add_child(icon)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 2)
	row.add_child(words)
	var title := _small(words, skill.display_name, 20)
	title.add_theme_color_override("font_color", STYLE.grace)
	_small(words, info, 14).add_theme_color_override("font_color", STYLE.grace_pale)
	_small(words, skill.description, 15)
	var chart := StarChart.new()
	chart.scores = StarChart.scores_for(skill)
	chart.custom_minimum_size = Vector2(220, 148)
	row.add_child(chart)
	return b


func _picked(skill: ActionData) -> void:
	var kind: CharacterSheet.Kind = _pending.pop_front()
	if skill:
		_draft.learned(kind).append(skill)
		_draft.equip_new(skill, kind)
	_next_offer()


func _finish_level() -> void:
	_draft.clear_offers()
	# The draft stood at the level being picked; the character is as high as
	# the XP took them.
	var earned := _saved().level
	_draft.picked_level = _draft.level
	_draft.level = maxi(earned, _draft.level)
	roster.slots[_slot] = _draft
	roster.save()
	if _draft.picked_level >= rules.max_level:
		_open_gear(_slot)
	elif _draft.levels_to_pick() > 0:
		_start_level(_slot)
	else:
		_show_leveled()


## The levels are all picked: back to the Kingdom's slots (or, when the
## dungeon sent the player here, to the courtyard's gate hall).
func _show_leveled() -> void:
	if _from_dungeon:
		open_scene.call(COURTYARD)
	else:
		_show_slots(_slot)


## Gear, at the end of creation (and from Edit gear on a level 30 slot):
## weapons, then armor, then each weapon set's Skills, saved together at the
## end. Each starts from the picked ones, or the closest archetype preset's
## (weapons and armor have no stat requirements).
func _open_gear(slot: int) -> void:
	_slot = slot
	_draft = CharacterSheet.from_dict(_saved().to_dict())
	var gear := _draft.closest_preset(CATALOG.presets)
	if not _draft.weapons_chosen:
		for k in CharacterSheet.WEAPON_KEYS.size():
			var w: WeaponData = gear.get(CharacterSheet.WEAPON_KEYS[k]) if gear else null
			_draft.weapons[k] = w if w and w in hand_choices(k) else null
	if not _draft.armor_chosen:
		for k in CharacterSheet.ARMOR_KEYS.size():
			_draft.armor[k] = gear.get(CharacterSheet.ARMOR_KEYS[k]) if gear else null
	_auto_skills = not _draft.skills_chosen
	_draft.weapons_chosen = true
	_draft.armor_chosen = true
	_show_weapons()


## Where the empty armor silhouettes start in ItemIcons.slot_texture (after
## the 4 hands), and the size of a picker row's icon.
const PICKER_ARMOR_SLOT := 4
const PICKER_ICON := 48
const HAND_NAMES := ["Set 1 main hand", "Set 1 off hand", "Set 2 main hand", "Set 2 off hand"]
const SLOT_NAMES := ["Helm", "Gloves", "Chest", "Pants"]
const SKILL_SLOT_NAMES := ["Special 1", "Special 2", "Special 3", "Super 1", "Super 2", "Ultimate"]


## The weapons a hand can hold: any but a shield in a main hand, a
## one-handed weapon or a shield in an off hand (weapons have no stat
## requirements since 2026-10-24); null is empty.
static func hand_choices(hand: int) -> Array:
	var out: Array = [null]
	for w in CATALOG.weapons:
		if (hand % 2 == 0 and not w.is_shield) or (hand % 2 == 1 and not w.two_handed):
			out.append(w)
	return out


## The armor pieces for `slot` (ArmorData.Slot), all of them (armor has no
## stat requirements since 2026-10-24, only weight); null is none.
static func armor_choices(slot: int) -> Array:
	var out: Array = [null]
	for piece in CATALOG.armor:
		if piece.slot == slot:
			out.append(piece)
	return out


## The Skills slot `index` (CharacterSheet.SET_KINDS) of weapon set `set`
## can hold: learned ones of its kind the set's weapons can use, whose
## requirements are met (others stay locked), not already
## in another slot of that set; null is empty.
func skill_choices(set: int, index: int, p: FighterStats) -> Array:
	var out: Array = [null]
	var hands := CharacterSheet.hands(p, set)
	var taken := _draft.set_skills.slice(set * CharacterSheet.SET_SIZE, (set + 1) * CharacterSheet.SET_SIZE)
	taken.remove_at(index)
	for a in _draft.learned(CharacterSheet.SET_KINDS[index]):
		if a not in taken and CharacterSheet.usable(a, hands, p):
			out.append(a)
	return out


func _show_weapons(focus_hand := 0, focus_next := true) -> void:
	_start_page(Page.WEAPONS, "%s: weapons" % _draft.name)
	var s := _draft.fighter_stats()
	_text("Choose the weapons of both weapon sets (RT + LT switches in a fight). Every weapon can be picked. Next: armor, then each set's Skills.")
	var grid := _picker_grid()
	var focus: Button = null
	for hand in HAND_NAMES.size():
		var main: WeaponData = _draft.weapons[hand - hand % 2]
		var blocked := hand % 2 == 1 and main != null and main.two_handed
		var w: WeaponData = _draft.weapons[hand]
		var buttons := _picker_row(grid, HAND_NAMES[hand],
			"(two-handed main hand)" if blocked else _weapon_text(w), func(step): _cycle_weapon(hand, step), blocked,
			_item_icon(w, hand))
		if hand == focus_hand:
			focus = buttons[1] if focus_next else buttons[0]
	var p := _draft.to_preset(CATALOG.presets, BASE)
	var next := _button(_body, "Next: armor", _show_armor)
	_button(_body, "Cancel  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B), func(): _show_slots(_slot))
	(focus if focus and not focus.disabled else next).grab_focus()
	_show_side(p)


func _cycle_weapon(hand: int, step: int) -> void:
	var choices := hand_choices(hand)
	var i := maxi(choices.find(_draft.weapons[hand]), 0)
	_draft.weapons[hand] = choices[posmod(i + step, choices.size())]
	_show_weapons(hand, step > 0)


func _show_armor(focus_slot := 0, focus_next := true) -> void:
	_start_page(Page.ARMOR, "%s: armor" % _draft.name)
	var s := _draft.fighter_stats()
	_text("Choose each armor piece: any piece, as long as the armor doesn't weigh more than your carry capacity. Light, Medium, Heavy and Fortified pieces give more of their type's defenses the heavier they are.")
	var grid := _picker_grid()
	var focus: Button = null
	for slot in SLOT_NAMES.size():
		var buttons := _picker_row(grid, SLOT_NAMES[slot], _armor_text(_draft.armor[slot]),
			func(step): _cycle_armor(slot, step), false, _item_icon(_draft.armor[slot], PICKER_ARMOR_SLOT + slot))
		if slot == focus_slot:
			focus = buttons[1] if focus_next else buttons[0]
	var p := _draft.to_preset(CATALOG.presets, BASE)
	var weight := CharacterSheet.armor_weight(_draft.armor)
	var capacity := rules.carry_capacity(s)
	_text("Defense %d   Barrier %d   Glancing Blows %d%%   Health %d   Health regeneration %s/s" % [
		p.total_defense(rules), p.max_barrier(rules), p.glancing_percent(rules), rules.max_health(p),
		_milli_text(p.health_regen_milli(rules))])
	var weight_line := _text("Armor weight %d of %d%s" % [weight, capacity,
		"" if weight <= capacity else ": too heavy, put on lighter pieces"])
	if weight > capacity:
		weight_line.add_theme_color_override("font_color", STYLE.health)
	var next := _button(_body, "Next: Skills", _show_skills)
	next.disabled = weight > capacity
	_button(_body, "Back to weapons", _show_weapons)
	_button(_body, "Cancel  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B), func(): _show_slots(_slot))
	(focus if focus else next).grab_focus()
	_show_side(p)


func _cycle_armor(slot: int, step: int) -> void:
	var choices := armor_choices(slot)
	var i := maxi(choices.find(_draft.armor[slot]), 0)
	_draft.armor[slot] = choices[posmod(i + step, choices.size())]
	_show_armor(slot, step > 0)


func _show_skills(focus_slot := 0, focus_next := true) -> void:
	_start_page(Page.SKILLS, "%s: Skills" % _draft.name)
	if _auto_skills:
		var auto := CharacterSheet.from_dict(_draft.to_dict())
		auto.skills_chosen = false
		_draft.pick_skills_from(auto.to_preset(CATALOG.presets, BASE))
		_auto_skills = false
	_draft.skills_chosen = true
	var p := _draft.to_preset(CATALOG.presets, BASE)
	# Drop picks the set's weapons can no longer use.
	for i in _draft.set_skills.size():
		var a: ActionData = _draft.set_skills[i]
		var set := i / CharacterSheet.SET_SIZE
		if a and not CharacterSheet.usable(a, CharacterSheet.hands(p, set), p):
			_draft.set_skills[i] = null
	_text("Choose the Skills each weapon set equips, from the ones you learned that its weapons can use and whose requirements you meet (others stay locked). A Skill can be in both sets. An empty set 2 slot uses set 1's Skill.")
	var focus: Button = null
	for set in 2:
		if set == 1 and p.main_hand(1) == null and p.off_hand_of(1) == null:
			_text("Set 2 has no weapons: it uses set 1's Skills.")
			continue
		_text(VersusSelectScript.weapon_set_name(p, set)).add_theme_color_override("font_color", STYLE.grace)
		var grid := _picker_grid()
		for i in CharacterSheet.SET_SIZE:
			var index := set * CharacterSheet.SET_SIZE + i
			var a: ActionData = _draft.set_skills[index]
			var value := "Empty" if a == null else "%s  (%s)" % [a.display_name,
				ActionData.skill_class_name(a.required_class)]
			var buttons := _picker_row(grid, SKILL_SLOT_NAMES[i], value, func(step): _cycle_skill(set, i, step),
				skill_choices(set, i, p).size() <= 1 and a == null, _skill_icon(a))
			if index == focus_slot:
				focus = buttons[1] if focus_next else buttons[0]
	var save := _button(_body, "Save", _confirm_gear)
	_button(_body, "Back to armor", _show_armor)
	_button(_body, "Cancel  (Esc / %s)" % Gamepads.button_name(JOY_BUTTON_B), func(): _show_slots(_slot))
	(focus if focus and not focus.disabled else save).grab_focus()
	_show_side(p)


func _cycle_skill(set: int, i: int, step: int) -> void:
	var choices := skill_choices(set, i, _draft.to_preset(CATALOG.presets, BASE))
	var index := set * CharacterSheet.SET_SIZE + i
	var at := maxi(choices.find(_draft.set_skills[index]), 0)
	_draft.set_skills[index] = choices[posmod(at + step, choices.size())]
	_show_skills(index, step > 0)


func _confirm_gear() -> void:
	_draft.weapons_chosen = true
	_draft.armor_chosen = true
	_draft.skills_chosen = true
	roster.slots[_slot] = _draft
	roster.save()
	_show_done()


static func _weapon_text(w: WeaponData) -> String:
	if w == null:
		return "Empty"
	return "%s  (%s%s, weight %d)" % [w.display_name, w.types_text(), ", two-handed" if w.two_handed else "",
		w.weight]


static func _armor_text(piece: ArmorData) -> String:
	if piece == null:
		return "None"
	var gives := PackedStringArray()
	if piece.defense:
		gives.append("defense %d" % piece.defense)
	if piece.barrier:
		gives.append("barrier %d" % piece.barrier)
	if piece.glancing_percent:
		gives.append("glancing %d%%" % piece.glancing_percent)
	if piece.health:
		gives.append("health %d" % piece.health)
	if piece.health_regen_milli:
		gives.append("regen %s/s" % _milli_text(piece.health_regen_milli))
	gives.append("weight %d" % piece.weight)
	return "%s\n%s%s" % [piece.display_name, _tier_text(piece.tier, piece.requirement_text()), ", ".join(gives)]


## "Tier 2, needs Str 30: " for a tiered item (requirement_text), "" for others.
static func _tier_text(tier: int, needs: String) -> String:
	if tier <= 0:
		return ""
	return "Tier %d%s: " % [tier, ", needs " + needs if needs != "" else ""]


static func _milli_text(milli: int) -> String:
	return "%d.%d" % [milli / 1000, milli % 1000 / 100]


## What each weapon set equips.
static func _loadout_text(p: FighterStats) -> String:
	var lines := PackedStringArray()
	for set in 2:
		var specials: Array[ActionData] = p.specials if set == 0 else p.specials_2
		var supers: Array[ActionData] = p.supers if set == 0 else p.supers_2
		var ultimate: ActionData = p.ultimate if set == 0 else p.ultimate_2
		var names := PackedStringArray()
		for a in specials + supers + [ultimate]:
			if a:
				names.append(a.display_name)
		lines.append("%s equips: %s" % [VersusSelectScript.weapon_set_name(p, set),
			", ".join(names) if not names.is_empty() else "no Skills"])
	return "\n".join(lines)


func _show_done() -> void:
	_start_page(Page.DONE, "%s: level %d" % [_draft.name, _draft.level])
	_text("%s reached level %d, their peak. Edit gear on their slot, or the chest in their courtyard, changes weapons, armor and Skills." % [
		_draft.name, _draft.level])
	_text(_summary(_draft))
	var p := _draft.to_preset(CATALOG.presets, BASE)
	_text(_loadout_text(p))
	var worn := PackedStringArray()
	for piece in p.armor():
		worn.append(piece.display_name)
	_text("Armor: " + (", ".join(worn) if not worn.is_empty() else "none"))
	_button(_body, "Done", func(): _show_slots(_slot)).grab_focus()


# --- Helpers ---

func _start_page(page: Page, title: String) -> void:
	_page = page
	_title.text = title
	_side.visible = false
	_box.custom_minimum_size = BOX_SIZE
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()


func _text(s: String) -> Label:
	var label := Label.new()
	label.text = s
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(780, 0)
	_body.add_child(label)
	return label


func _small(parent: Control, text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label


func _picker_grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 6)
	_body.add_child(grid)
	return grid


## The icon of a picked weapon or armor piece (`slot` is the empty silhouette:
## a hand 0 to 3, or PICKER_ARMOR_SLOT plus the armor slot).
func _item_icon(item, slot: int) -> ItemIcon:
	var icon := ItemIcon.new()
	icon.custom_minimum_size = Vector2(PICKER_ICON, PICKER_ICON)
	if item == null:
		icon.set_empty(slot)
	else:
		icon.set_item(item)
	return icon


## The icon of a picked Skill (or an empty Skill slot).
func _skill_icon(a: ActionData) -> ItemIcon:
	var icon := ItemIcon.new()
	icon.custom_minimum_size = Vector2(PICKER_ICON, PICKER_ICON)
	if a == null:
		icon.set_empty_skill()
	else:
		icon.set_skill(a)
	return icon


## A picker row: a label, < value >. `on_step` takes -1 or 1. Returns the
## < and > buttons.
func _picker_row(grid: GridContainer, label_text: String, value_text: String, on_step: Callable,
		disabled: bool, icon: ItemIcon = null) -> Array[Button]:
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(170, 0)
	grid.add_child(label)
	var prev := _button(grid, "<", func(): on_step.call(-1))
	prev.custom_minimum_size = Vector2(56, 44)
	var value := Label.new()
	value.text = value_text
	value.custom_minimum_size = Vector2(420 if icon == null else 420 - PICKER_ICON - 8, 0)
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if icon == null:
		grid.add_child(value)
	else:
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 8)
		cell.add_child(icon)
		cell.add_child(value)
		grid.add_child(cell)
	var next := _button(grid, ">", func(): on_step.call(1))
	next.custom_minimum_size = Vector2(56, 44)
	prev.disabled = disabled
	next.disabled = disabled
	return [prev, next]


# --- Side panel: the Skills learned so far ---

func _build_side(row: HBoxContainer) -> void:
	_side = PanelContainer.new()
	_side.custom_minimum_size = Vector2(SIDE_WIDTH, 0)
	_side.visible = false
	row.add_child(_side)
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 10)
	_side.add_child(pad)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	pad.add_child(column)
	var title := Label.new()
	title.text = "Your Skills"
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 20)
	column.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = false
	column.add_child(scroll)
	_side_body = VBoxContainer.new()
	_side_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side_body.add_theme_constant_override("separation", 6)
	scroll.add_child(_side_body)


## Shows the side panel with the Skills learned so far: what each one does
## and its requirements, against `s`'s stats (gold when met).
func _show_side(s: FighterStats) -> void:
	_side.visible = true
	_box.custom_minimum_size = BOX_SIZE_WITH_SIDE
	for child in _side_body.get_children():
		_side_body.remove_child(child)
		child.queue_free()
	var any := false
	for kind in CharacterSheet.Kind.values():
		var skills: Array[ActionData] = _draft.learned(kind)
		if skills.is_empty():
			continue
		any = true
		_small(_side_body, CharacterSheet.KIND_NAMES[kind] + "s", 17).add_theme_color_override(
			"font_color", STYLE.grace_pale)
		for a in skills:
			var met := a.requirements_met(s)
			var needs := a.requirements_text()
			var entry := HBoxContainer.new()
			entry.add_theme_constant_override("separation", 8)
			_side_body.add_child(entry)
			var icon := ItemIcon.new()
			icon.custom_minimum_size = Vector2(52, 52)
			icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			icon.set_skill(a)
			icon.set_flags(not met, false, false)
			entry.add_child(icon)
			var words := VBoxContainer.new()
			words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			entry.add_child(words)
			_small(words, a.display_name, 16).add_theme_color_override("font_color",
				STYLE.grace if met else STYLE.health)
			_small(words, "%s · %s%s" % [ActionData.skill_class_name(a.required_class),
				"requires " + needs if needs != "" else "no requirements", "" if met else " (locked: not met)"], 13)
			_small(words, a.description, 13).add_theme_color_override("font_color", STYLE.staggered)
	if not any:
		_small(_side_body, "None yet. Specials come every %d levels, Supers every %d, Ultimates every %d." % [
			rules.special_every_levels, rules.super_every_levels, rules.ultimate_every_levels], 14)


func _button(parent: Control, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(200, 44)
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b


func _summary(c: CharacterSheet) -> String:
	var lines := PackedStringArray()
	var archetype := ARCHETYPES.find(c.archetype)
	lines.append("%s, level %d%s%s" % [c.name, c.level, " %s" % archetype.display_name if archetype else "",
		"   (%d level%s to pick)" % [c.levels_to_pick(), "" if c.levels_to_pick() == 1 else "s"] if c.levels_to_pick() > 0 else ""])
	var stats := PackedStringArray()
	for k in c.stats.size():
		if c.stats[k] > 0:
			stats.append("%s %d" % [CharacterSheet.STAT_NAMES[k], c.stats[k]])
	lines.append("Stats: " + (", ".join(stats) if not stats.is_empty() else "none yet"))
	for kind in CharacterSheet.Kind.values():
		var skills: Array[ActionData] = c.learned(kind)
		if not skills.is_empty():
			lines.append("%ss: %s" % [CharacterSheet.KIND_NAMES[kind],
				", ".join(skills.map(func(a: ActionData): return a.display_name))])
	var rerolls := PackedStringArray()
	for kind in CharacterSheet.Kind.values():
		rerolls.append("%d %s" % [c.rerolls_left(kind, rules), CharacterSheet.KIND_NAMES[kind]])
	lines.append("Rerolls left: " + ", ".join(rerolls))
	return "\n".join(lines)
