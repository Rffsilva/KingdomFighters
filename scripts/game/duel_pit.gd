extends Node2D
## The Duel Pit (Kingdom mode): the place for a player vs player duel, always
## open from the courtyard. Your character fights a friend on a second
## controller (the second player picks one of the archetype presets and its
## level, or one of the saved characters as it is, the character's own level by default; the second player
## plays on a second gamepad or on the same keyboard's arrows), best of 3 in the arena (the old Versus
## rules, removed 2026-12-03: this is the one 1 vs 1 door). A duel gives no experience and no loot. AI opponents are not here:
## spar against the AI dummy in the Training Room. Esc, Start or the touch Menu
## button cancels a duel in progress (back to the menu, no result); Esc on the
## menu leaves for the courtyard. Solo only for now (Online mode has its
## dueling ground).

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const COURTYARD := "res://scenes/courtyard.tscn"
const CHARACTERS := "res://scenes/characters.tscn"
const ArenaView := preload("res://scripts/game/arena_view.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const CharactersScreen := preload("res://scripts/game/characters_screen.gd")
const FighterLoadout := preload("res://scripts/game/fighter_loadout.gd")
## Rounds a side needs to win the duel (best of 3).
const ROUNDS_TO_WIN := 2
const START_POS := [Vector2i(-120, 0), Vector2i(120, 0)]
const START_FACING := [0, 4]
## Ticks between a KO and the next round, or the end of the duel.
const END_DELAY := 120
## Ticks after the end before Use leaves.
const LEAVE_DELAY := 60
static var roster_path := ""

var roster: CharacterRoster
var character: CharacterSheet
var sim: CombatSim
var view: ArenaView
var bindings := InputBindings.new()
var touch: TouchControls
## The second player's fighter: an index into CATALOG.presets, and its level.
var rival_index := 0
var rival_level := 1
## The saved characters the second player can be (presets come first in the list).
var rival_characters: Array[CharacterSheet] = []
## The second player uses the keyboard's arrows (SECOND_KEYBOARD) instead of a second gamepad.
var p2_keyboard := false
## The gamepads that are connected: a test swaps in its own list.
var pads_provider := func() -> Array: return Input.get_connected_joypads()
var wins: Array[int] = [0, 0]
var round_number := 1
## "", "won" (player 1) or "lost" (player 2) once the duel is over.
var outcome := ""
var open_scene := func(path: String): get_tree().change_scene_to_file(path)
var _fighting := false
var _p1: InputBindings
var _p2: InputBindings
var _over_ticks := -1
var _end_ticks := 0
var _layer: CanvasLayer
var _menu: Control
var _rival_label: Label
var _level_label: Label
## The rival preset's main hand, beside its name.
var _rival_icon: TextureRect
const RIVAL_ICON := 44
var _fight: Button
var _controls_button: Button
## What the menu says after Fight was pressed with no second gamepad.
var _notice: Label
var _overlay := Node2D.new()
var _font: Font


func _ready() -> void:
	Engine.physics_ticks_per_second = CombatSim.TICKS_PER_SECOND
	TouchControls.fit_screen(get_tree().root)
	InputBindings.add_gamepad_ui_buttons()
	bindings.load_saved()
	_font = ThemeDB.fallback_font
	roster = CharacterRoster.new(roster_path)
	roster.load_saved()
	var slot := CharactersScreen.courtyard_slot
	character = roster.slots[slot] if slot >= 0 and slot < roster.slots.size() else null
	if character == null:
		open_scene.call(COURTYARD)
		return
	rival_level = character.level
	for c in roster.slots:
		if c:
			rival_characters.append(c)
	view = ArenaView.new()
	view.light_scene(ArenaView.ARENA_AMBIENT)
	view.bindings = bindings
	view.show_hitboxes = false
	# A finished duel counts for player 1's Skill quests and Super modifiers.
	view.super_tally.enabled = true
	view.coach.enabled = true
	add_child(view)
	_overlay.draw.connect(_draw_overlay)
	view.add_child(_overlay)
	touch = TouchControls.new()
	touch.bindings = bindings
	touch.menu_pressed.connect(_leave_fight)
	add_child(touch)
	touch.visible = false
	_layer = CanvasLayer.new()
	add_child(_layer)
	_build_menu()
	SoundPlayer.music(&"title")
	show_menu()


# --- The menu ---

func _build_menu() -> void:
	_menu = Control.new()
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.theme = UiTheme.build(STYLE)
	_layer.add_child(_menu)
	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.85)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(center)
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(760, 0)
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 28)
	title.text = "The Duel Pit"
	column.add_child(title)
	var words := Label.new()
	# Short (to-do sweep 2026-11-12: on a phone the panel filled the window height).
	words.text = "First to %d round wins, no experience, no loot. Player 2 plays on a second gamepad or the keyboard's arrows (M , / ; ' [ and Shift fight). Esc or Start cancels." % ROUNDS_TO_WIN
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(words)
	_rival_label = _stepper(column, "Player 2", func(step): pick_rival(rival_index + step))
	_rival_icon = TextureRect.new()
	_rival_icon.custom_minimum_size = Vector2(RIVAL_ICON, RIVAL_ICON)
	_rival_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rival_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_rival_label.get_parent().add_child(_rival_icon)
	_rival_label.get_parent().move_child(_rival_icon, 1)
	_level_label = _stepper(column, "Level", func(step): pick_level(rival_level + step))
	var options := HBoxContainer.new()
	options.add_theme_constant_override("separation", 8)
	column.add_child(options)
	var party := Button.new()
	party.text = "Your level"
	party.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	party.pressed.connect(func(): pick_level(character.level))
	options.add_child(party)
	_controls_button = Button.new()
	_controls_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_controls_button.pressed.connect(func(): set_p2_keyboard(not p2_keyboard))
	options.add_child(_controls_button)
	_notice = Label.new()
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice.add_theme_color_override("font_color", STYLE.grace_pale)
	column.add_child(_notice)
	# Fight and Back side by side.
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	column.add_child(buttons)
	_fight = Button.new()
	_fight.text = "Fight"
	_fight.custom_minimum_size = Vector2(0, 48)
	_fight.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fight.size_flags_stretch_ratio = 2.0
	_fight.pressed.connect(start_duel)
	buttons.add_child(_fight)
	var back := Button.new()
	back.text = UiTheme.back_text()
	back.custom_minimum_size = Vector2(0, 48)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(leave)
	buttons.add_child(back)


## A row "name  [<] value [>]"; returns the value's label.
func _stepper(column: VBoxContainer, name_: String, on_step: Callable) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	var name_label := Label.new()
	name_label.text = name_
	name_label.custom_minimum_size = Vector2(110, 0)
	row.add_child(name_label)
	var less := Button.new()
	less.text = "<" if name_ == "Player 2" else "-"
	less.custom_minimum_size = Vector2(56, 44)
	less.pressed.connect(func(): on_step.call(-1))
	row.add_child(less)
	var value := Label.new()
	value.custom_minimum_size = Vector2(240, 0)
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(value)
	var more := Button.new()
	more.text = ">" if name_ == "Player 2" else "+"
	more.custom_minimum_size = Vector2(56, 44)
	more.pressed.connect(func(): on_step.call(1))
	row.add_child(more)
	return value


func show_menu() -> void:
	_fighting = false
	outcome = ""
	view.sim = null
	touch.visible = false
	_menu.visible = true
	_refresh()
	_fight.grab_focus()


func _refresh() -> void:
	_rival_label.text = rival_name()
	_controls_button.text = "Player 2: %s" % ("keyboard arrows" if p2_keyboard else "gamepad")
	_fight.text = "Fight" if _controllers().size() == 2 else "Fight  (the second player needs a gamepad)"
	_level_label.text = ("Level %d" % rival_level) if rival_index < CATALOG.presets.size() else ("Its own level, %d" % rival_fighter().level)
	_rival_icon.texture = ItemIcons.texture(rival_fighter().weapon)
	if _controllers().size() == 2:
		_notice.text = ""


## Who the two sides read: the first two gamepads, or the keyboard (and touch)
## for player 1 when only one is connected. Empty when there is no second player's pad.
func _controllers() -> Array:
	var pads: Array = pads_provider.call()
	if p2_keyboard:
		return [pads[0] if pads.size() >= 1 else InputBindings.KEYBOARD_CONTROLLER, InputBindings.SECOND_KEYBOARD_CONTROLLER]
	if pads.size() >= 2:
		return [pads[0], pads[1]]
	if pads.size() == 1:
		return [InputBindings.KEYBOARD_CONTROLLER, pads[0]]
	return []


func pick_rival(index: int) -> void:
	rival_index = posmod(index, CATALOG.presets.size() + rival_characters.size())
	_refresh()


func set_p2_keyboard(on: bool) -> void:
	p2_keyboard = on
	_refresh()


## Who the second player is: a preset's name, or a saved character's.
func rival_name() -> String:
	if rival_index < CATALOG.presets.size():
		return CATALOG.presets[rival_index].display_name
	return "%s  (saved character)" % rival_characters[rival_index - CATALOG.presets.size()].name


## The fighter the second player plays before the level is applied.
func rival_fighter() -> FighterStats:
	if rival_index < CATALOG.presets.size():
		return CATALOG.presets[rival_index]
	return rival_characters[rival_index - CATALOG.presets.size()].to_preset(CATALOG.presets, BASE)


func pick_level(level: int) -> void:
	rival_level = clampi(level, 1, _max_level())
	_refresh()


func _max_level() -> int:
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	return rules.max_level


# --- The duel ---

## The second player's fighter: the preset's gear and Skills, its stats in
## proportion to the level (the preset is a level-max build), no AI.
func rival_stats() -> FighterStats:
	if rival_index >= CATALOG.presets.size():
		# A saved character plays as it is: its level, stats, gear and Skills.
		var own := rival_fighter()
		own.ai = null
		own.refill_on_ko = false
		return own
	var preset: FighterStats = CATALOG.presets[rival_index]
	var f: FighterStats = BASE.duplicate()
	FighterLoadout.dress(f, preset)
	f.level = rival_level
	for key in CharacterSheet.STAT_KEYS:
		f.set(key, int(preset.get(key)) * rival_level / _max_level())
	f.ai = null
	f.refill_on_ko = false
	return f


func start_duel() -> void:
	var controllers := _controllers()
	if controllers.size() < 2:
		_refresh()
		_notice.text = "No second controller found. Connect a gamepad (press a button on it) for the second player, or play them on the keyboard's arrows, then press Fight. To fight the AI, spar in the Training Room."
		return
	_p1 = InputBindings.new()
	_p1.controller = controllers[0]
	_p1.load_saved()
	_p2 = InputBindings.new()
	if controllers[1] == InputBindings.SECOND_KEYBOARD_CONTROLLER:
		_p2.use_second_keyboard()
	else:
		_p2.controller = controllers[1]
		_p2.load_saved()
	wins = [0, 0]
	round_number = 1
	outcome = ""
	# The duel's lesson (RunCoach) follows player 1, the fighter the HUD follows.
	view.coach.reset()
	view.coach.enabled = true
	_menu.visible = false
	_start_round()


func _start_round() -> void:
	SoundPlayer.music(&"battle")
	SoundPlayer.sfx(&"jingle_fight")
	sim = CombatSim.new(CONFIG, randi())
	var player := character.to_preset(CATALOG.presets, BASE)
	player.refill_on_ko = false
	sim.add_fighter(player, START_POS[0], START_FACING[0])
	sim.add_fighter(rival_stats(), START_POS[1], START_FACING[1])
	view.sim = sim
	view.duel_names = ["%s  (P1)" % player.display_name,
		"%s  (P2)" % rival_name().get_slice("  (", 0)]
	view.round_wins = wins
	view.rounds_to_win = ROUNDS_TO_WIN
	view.round_number = round_number
	view.banner = ""
	view.clear_popups()
	touch.sim = sim
	touch.visible = touch.wants_visible()
	_p1.poll()
	if _p2:
		_p2.poll()
	_over_ticks = -1
	_fighting = true


func _physics_process(_delta: float) -> void:
	if not _fighting:
		if outcome != "":
			_end_ticks += 1
			var use: bool = bindings.poll().interact.pressed
			if use and _end_ticks > LEAVE_DELAY:
				leave()
		return
	sim.step([_p1.sim_input(_p1.poll()), _p2.sim_input(_p2.poll())] as Array[SimInput])
	view.on_step(sim.events)
	WeaponMastery.note_events(character, 0, sim.events)
	_check_ko()
	_overlay.queue_redraw()


## A KO ends the round; the first to ROUNDS_TO_WIN takes the duel.
func _check_ko() -> void:
	if _over_ticks >= 0:
		_over_ticks += 1
		if _over_ticks == END_DELAY:
			if wins[0] >= ROUNDS_TO_WIN or wins[1] >= ROUNDS_TO_WIN:
				_finish()
			else:
				round_number += 1
				_start_round()
		return
	var down := sim.fighters.map(func(f): return f.status == FighterState.Status.KO)
	if not down.has(true):
		return
	_over_ticks = 0
	if not down.has(false):
		view.banner = "Draw"
		return
	var winner := 1 if down[0] else 0
	wins[winner] += 1
	roster.save()
	view.banner = "Player %d wins round %d" % [winner + 1, round_number]
	SoundPlayer.sfx(&"jingle_round_win")


func _finish() -> void:
	_fighting = false
	_end_ticks = 0
	touch.visible = false
	if wins[0] > wins[1]:
		outcome = "won"
		view.super_tally.count_deed("duel_wins", 1)
		view.banner = "Player 1 wins"
	else:
		outcome = "lost"
		view.banner = "Player 2 wins"
	if view.super_tally.save_into(character):
		roster.save()
	SoundPlayer.sfx(&"jingle_victory")


## Out of the Duel Pit: back to the courtyard.
func leave() -> void:
	get_tree().paused = false
	open_scene.call(COURTYARD)


## Esc or the Menu button: in a fight, cancels the duel (back to the menu).
func _leave_fight() -> void:
	if _fighting:
		show_menu()


func _input(event: InputEvent) -> void:
	var pressed: bool = ((event is InputEventKey and event.pressed and not event.echo
			and event.physical_keycode == KEY_ESCAPE)
			or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START)
			or event.is_action_pressed("ui_cancel"))
	if not pressed or character == null:
		return
	get_viewport().set_input_as_handled()
	if _fighting:
		show_menu()
	elif _menu.visible or outcome != "":
		leave()


## `text` broken into lines of at most `width` characters.
static func _wrap(text: String, width: int) -> Array[String]:
	var out: Array[String] = []
	var line := ""
	for word in text.split(" ", false):
		if line != "" and line.length() + 1 + word.length() > width:
			out.append(line)
			line = word
		else:
			line = word if line == "" else line + " " + word
	if line != "":
		out.append(line)
	return out


func _draw_overlay() -> void:
	var lines: Array[String] = []
	if _fighting:
		lines.append("Cancel the duel: Esc / %s / Menu" % Gamepads.button_name(JOY_BUTTON_START))
	elif outcome != "":
		lines.append("Player 1 wins the duel" if outcome == "won" else "Player 2 wins the duel")
		var lesson := view.coach.lesson() if ViewSettings.hints_enabled() else ""
		if lesson != "":
			lines.append_array(_wrap("Lesson for player 1: " + lesson, 70))
		if _end_ticks > LEAVE_DELAY:
			lines.append("Press %s to leave the Duel Pit" % bindings.use_names())
	var y := 60.0 if _fighting else 400.0
	for text in lines:
		var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var rect := Rect2(Vector2(640 - width / 2.0 - 14, y - 22), Vector2(width + 28, 34))
		_overlay.draw_rect(rect, Color(STYLE.ink, 0.85))
		_overlay.draw_rect(rect, STYLE.grace_dark, false, 2.0)
		_overlay.draw_string(_font, rect.position + Vector2(14, 23), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, STYLE.grace)
		y += 38.0
