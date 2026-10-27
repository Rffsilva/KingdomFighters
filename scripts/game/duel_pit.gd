extends Node2D
## The Duel Pit (Kingdom mode): a duel against an AI rival, PvP practice for
## the player alone (the Arena is PvE, waves of soldiers). The Duel Pit door
## opens a menu: pick a rival (one of the archetype presets) and the rival's
## level (the character's by default), then fight a best-of-3 in the arena
## (the Versus rules). A win gives the XP of a Fighter-rank kill at the rival's
## level (XpRules, shared by nobody: a duel has one winner), no loot; a loss
## gives nothing. Levels earned are picked at the Trainer.
## Esc leaves a fight (a forfeit). Solo only for now.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const XP_CONFIG: XpConfig = preload("res://data/xp_config.tres")
const AI_PROFILE: AiProfile = preload("res://data/ai/versus.tres")
const COURTYARD := "res://scenes/courtyard.tscn"
const CHARACTERS := "res://scenes/characters.tscn"
const ArenaView := preload("res://scripts/game/arena_view.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const CharactersScreen := preload("res://scripts/game/characters_screen.gd")
const Versus := preload("res://scripts/game/versus.gd")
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
## The rival: an index into CATALOG.presets, and its level.
var rival_index := 0
var rival_level := 1
## Whether a second player fights (on their own gamepad) instead of the AI.
var versus_player := false
## The gamepads that are connected: a test swaps in its own list.
var pads_provider := func() -> Array: return Input.get_connected_joypads()
var wins: Array[int] = [0, 0]
var round_number := 1
## "", "won" or "lost" once the duel is over, the XP it gave and the levels.
var outcome := ""
var xp_gained := 0
var levels_gained := 0
var open_scene := func(path: String): get_tree().change_scene_to_file(path)
var _fighting := false
var _p1: InputBindings
var _p2: InputBindings
var _opponent_label: Label
var _over_ticks := -1
var _end_ticks := 0
var _layer: CanvasLayer
var _menu: Control
var _rival_label: Label
var _level_label: Label
var _fight: Button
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
	view = ArenaView.new()
	view.bindings = bindings
	view.show_hitboxes = false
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
	words.text = ("Duel the AI or a friend: first to %d round wins. Beating the AI gives the experience of a Fighter "
		+ "of its level; a duel against a friend gives none. A friend needs their own gamepad.") % ROUNDS_TO_WIN
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(words)
	_opponent_label = _stepper(column, "Opponent", func(_step): pick_versus_player(not versus_player))
	_rival_label = _stepper(column, "Rival", func(step): pick_rival(rival_index + step))
	_level_label = _stepper(column, "Level", func(step): pick_level(rival_level + step))
	var party := Button.new()
	party.text = "Your level"
	party.pressed.connect(func(): pick_level(character.level))
	column.add_child(party)
	_fight = Button.new()
	_fight.text = "Fight"
	_fight.custom_minimum_size = Vector2(0, 48)
	_fight.pressed.connect(start_duel)
	column.add_child(_fight)
	var back := Button.new()
	back.text = "Step back  (Esc / B)"
	back.custom_minimum_size = Vector2(0, 44)
	back.pressed.connect(leave)
	column.add_child(back)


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
	less.text = "<" if name_ in ["Rival", "Opponent"] else "-"
	less.custom_minimum_size = Vector2(56, 44)
	less.pressed.connect(func(): on_step.call(-1))
	row.add_child(less)
	var value := Label.new()
	value.custom_minimum_size = Vector2(380, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(value)
	var more := Button.new()
	more.text = ">" if name_ in ["Rival", "Opponent"] else "+"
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
	_opponent_label.text = ("Second player" if versus_player else "AI rival") + ("" if not versus_player or _controllers().size() == 2 else "  (needs a gamepad)")
	_rival_label.text = CATALOG.presets[rival_index].display_name
	_level_label.text = "Level %d" % rival_level


## Who the two sides read: the first two gamepads, or the keyboard (and touch)
## for player 1 when only one is connected. Empty when there is no second player's pad.
func _controllers() -> Array:
	var pads: Array = pads_provider.call()
	if pads.size() >= 2:
		return [pads[0], pads[1]]
	if pads.size() == 1:
		return [InputBindings.KEYBOARD_CONTROLLER, pads[0]]
	return []


func pick_versus_player(on: bool) -> void:
	versus_player = on
	_refresh()


func pick_rival(index: int) -> void:
	rival_index = posmod(index, CATALOG.presets.size())
	_refresh()


func pick_level(level: int) -> void:
	rival_level = clampi(level, 1, _max_level())
	_refresh()


func _max_level() -> int:
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	return rules.max_level


# --- The duel ---

## The rival: the preset's gear and Skills, its stats in proportion to the
## level (the preset is a level-max build).
func rival_stats() -> FighterStats:
	var preset: FighterStats = CATALOG.presets[rival_index]
	var f: FighterStats = BASE.duplicate()
	Versus.dress(f, preset)
	f.level = rival_level
	for key in CharacterSheet.STAT_KEYS:
		f.set(key, int(preset.get(key)) * rival_level / _max_level())
	f.ai = null if versus_player else AI_PROFILE
	f.refill_on_ko = false
	return f


func start_duel() -> void:
	if versus_player:
		var controllers := _controllers()
		if controllers.size() < 2:
			_refresh()
			return
		_p1 = InputBindings.new()
		_p1.controller = controllers[0]
		_p1.load_saved()
		_p2 = InputBindings.new()
		_p2.controller = controllers[1]
		_p2.load_saved()
	else:
		_p1 = bindings
		_p2 = null
	wins = [0, 0]
	round_number = 1
	outcome = ""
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
	view.versus_names = ["%s  (%s)" % [player.display_name, "P1" if versus_player else "you"],
		"%s  (%s)" % [CATALOG.presets[rival_index].display_name, "P2" if versus_player else "level %d" % rival_level]]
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
			var use: bool = bindings.poll().normal.pressed or Input.is_action_just_pressed("ui_accept")
			if use and _end_ticks > LEAVE_DELAY:
				leave()
		return
	var second: SimInput = _p2.sim_input(_p2.poll()) if _p2 else null
	sim.step([_p1.sim_input(_p1.poll()), second] as Array[SimInput])
	view.on_step(sim.events)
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
	var names := ["Player 1", "Player 2"] if versus_player else ["You", "The rival"]
	view.banner = "%s wins round %d" % [names[winner], round_number]
	SoundPlayer.sfx(&"jingle_round_win")


func _finish() -> void:
	_fighting = false
	_end_ticks = 0
	touch.visible = false
	if wins[0] > wins[1]:
		outcome = "won"
		if not versus_player:
			award_xp()
		view.banner = "Victory"
		SoundPlayer.sfx(&"jingle_victory")
	else:
		outcome = "lost"
		view.banner = "Defeated"
		SoundPlayer.sfx(&"jingle_defeat")


## The XP of beating the rival: a Fighter-rank kill at its level, to the
## character alone. Returns the levels it gave.
func award_xp() -> int:
	var pool := XpRules.kill_pool(XP_CONFIG, &"fighter", rival_level)
	xp_gained = XpRules.kill_xp(XP_CONFIG, pool, rival_level, character.level, 1, 0)
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	levels_gained = character.gain_xp(xp_gained, rules, XP_CONFIG)
	if levels_gained > 0:
		SoundPlayer.sfx(&"jingle_levelup")
	roster.save()
	return levels_gained


## Out of the Duel Pit: back to the courtyard (levels the duel earned are
## picked at the Trainer).
func leave() -> void:
	get_tree().paused = false
	open_scene.call(COURTYARD)


## Esc or the Menu button: in a fight, a forfeit back to the menu.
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


func _draw_overlay() -> void:
	if outcome == "":
		return
	var lines := ["%s" % ("You won the duel" if outcome == "won" else "You lost the duel")]
	if versus_player:
		lines = ["Player 1 wins the duel" if outcome == "won" else "Player 2 wins the duel"]
	if outcome == "won" and not versus_player:
		lines.append("Experience: +%d%s" % [xp_gained, "   Level up! Visit the Trainer" if levels_gained > 0 else ""])
	if _end_ticks > LEAVE_DELAY:
		lines.append("Use: leave the Duel Pit")
	var y := 400.0
	for text in lines:
		ArenaView.zoom_overlay(_overlay, Vector2(640, y))
		var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var rect := Rect2(Vector2(640 - width / 2.0 - 14, y - 22), Vector2(width + 28, 34))
		_overlay.draw_rect(rect, Color(STYLE.ink, 0.85))
		_overlay.draw_rect(rect, STYLE.grace_dark, false, 2.0)
		_overlay.draw_string(_font, rect.position + Vector2(14, 23), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, STYLE.grace)
		ArenaView.zoom_overlay_end(_overlay)
		y += 44.0
