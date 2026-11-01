extends Node2D
## The Arena (Kingdom mode): waves of soldiers in a pit (docs/design/arena.md,
## decided 2026-10-27). The Arena door opens a menu: pick a race and a monster
## level, then fight. Every 5 waves is a round and its last wave is the hard
## one; after a round you decide to go on or walk out, and the chest (better
## the more rounds you cleared) opens only when you walk out. Kills give XP
## as in the dungeons, kept whatever happens. Falling ends the run
## with no chest (kill XP is kept). The Arena is endless, harder every 3 rounds. Esc leaves (a forfeit, the same). Solo for now.
## The rules are in ArenaWaves (scripts/sim), this scene draws and listens.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const XP_CONFIG: XpConfig = preload("res://data/xp_config.tres")
const ARENA_CONFIG: ArenaConfig = preload("res://data/arena/arena_config.tres")
const CHEST_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")
const GEAR_POOL: GearPool = preload("res://data/loot/gear_pool.tres")
const COURTYARD := "res://scenes/courtyard.tscn"
const ArenaView := preload("res://scripts/game/arena_view.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const CharactersScreen := preload("res://scripts/game/characters_screen.gd")
const ChestReveal := preload("res://scripts/game/chest_reveal.gd")
const START_POS := Vector2i(0, 0)
const START_FACING := 4
## Ticks a wave's banner stays up, and the ticks after the end before Use leaves.
const BANNER_TICKS := 150
const LEAVE_DELAY := 60
static var roster_path := ""
static var account_path := ""

var roster: CharacterRoster
var account: AccountChest
var character: CharacterSheet
var sim: CombatSim
var waves: ArenaWaves
var view: ArenaView
var bindings := InputBindings.new()
var touch: TouchControls
## The chosen race (an index into ARENA_CONFIG.races) and monster level.
var race_index := 0
var monster_level := 1
## "", "cashed" or "fell" once the run is over, and what it gave.
var outcome := ""
var xp_gained := 0
var levels_gained := 0
var chests_opened := 0
var open_scene := func(path: String): get_tree().change_scene_to_file(path)
var _fighting := false
var _end_ticks := 0
var _banner_ticks := 0
var _xp_banked := 0
var _run_seed := 1
var _layer: CanvasLayer
var _menu: Control
var _decision: Control
var _decision_label: Label
var _next: Button
var _reveal: ChestReveal
var _xp_bar: XpBar
var _race_label: Label
var _level_label: Label
var _fight: Button
var _overlay := Node2D.new()
## The tracked quest, shown at the top left.
var _quest := QuestTracker.new()
var _font: Font


func _ready() -> void:
	Engine.physics_ticks_per_second = CombatSim.TICKS_PER_SECOND
	TouchControls.fit_screen(get_tree().root)
	InputBindings.add_gamepad_ui_buttons()
	bindings.load_saved()
	_font = ThemeDB.fallback_font
	roster = CharacterRoster.new(roster_path)
	roster.load_saved()
	account = AccountStore.load_saved(account_path)
	var slot := CharactersScreen.courtyard_slot
	character = roster.slots[slot] if slot >= 0 and slot < roster.slots.size() else null
	if character == null:
		open_scene.call(COURTYARD)
		return
	monster_level = character.level
	view = ArenaView.new()
	view.bindings = bindings
	view.show_hitboxes = false
	view.plain_hud = true
	view.show_opponent = false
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
	_xp_bar = XpBar.new()
	_layer.add_child(_xp_bar)
	_build_menu()
	_build_decision()
	var reveal_layer := CanvasLayer.new()
	reveal_layer.layer = 20
	add_child(reveal_layer)
	_reveal = ChestReveal.new()
	reveal_layer.add_child(_reveal)
	SoundPlayer.music(&"title")
	show_menu()


# --- The menu ---

func _panel(width: int) -> VBoxContainer:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UiTheme.build(STYLE)
	_layer.add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.85)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(width, 0)
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	column.set_meta("root", root)
	return column


func _build_menu() -> void:
	var column := _panel(760)
	_menu = column.get_meta("root")
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 28)
	title.text = "The Arena"
	column.add_child(title)
	var words := Label.new()
	words.text = ("Waves of soldiers come into the pit. Every %d waves is a round and its last wave is the hard one. "
		+ "After a round its chest opens and you choose: go on, or cash out. Better loot every round.") % ARENA_CONFIG.waves_per_round
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(words)
	_race_label = _stepper(column, "Race", func(step): pick_race(race_index + step))
	_level_label = _stepper(column, "Monster level", func(step): pick_level(monster_level + step))
	var party := Button.new()
	party.text = "Your level"
	party.pressed.connect(func(): pick_level(character.level))
	column.add_child(party)
	_fight = Button.new()
	_fight.text = "Fight"
	_fight.custom_minimum_size = Vector2(0, 48)
	_fight.pressed.connect(start_run)
	column.add_child(_fight)
	var back := Button.new()
	back.text = "Step back  (Esc / B)"
	back.custom_minimum_size = Vector2(0, 44)
	back.pressed.connect(leave)
	column.add_child(back)


## The choice after a round: go on, or cash out.
func _build_decision() -> void:
	var column := _panel(560)
	_decision = column.get_meta("root")
	_decision.visible = false
	var title := Label.new()
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 28)
	title.text = "Round cleared"
	column.add_child(title)
	_decision_label = Label.new()
	_decision_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_decision_label)
	_next = Button.new()
	_next.custom_minimum_size = Vector2(0, 48)
	_next.pressed.connect(go_on)
	column.add_child(_next)
	var out := Button.new()
	out.text = "Cash out and leave"
	out.custom_minimum_size = Vector2(0, 48)
	out.pressed.connect(cash_out)
	column.add_child(out)


## A row "name  [<] value [>]"; returns the value's label.
func _stepper(column: VBoxContainer, name_: String, on_step: Callable) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	var name_label := Label.new()
	name_label.text = name_
	name_label.custom_minimum_size = Vector2(170, 0)
	row.add_child(name_label)
	var less := Button.new()
	less.text = "<" if name_ == "Race" else "-"
	less.custom_minimum_size = Vector2(56, 44)
	less.pressed.connect(func(): on_step.call(-1))
	row.add_child(less)
	var value := Label.new()
	value.custom_minimum_size = Vector2(320, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(value)
	var more := Button.new()
	more.text = ">" if name_ == "Race" else "+"
	more.custom_minimum_size = Vector2(56, 44)
	more.pressed.connect(func(): on_step.call(1))
	row.add_child(more)
	return value


func show_menu() -> void:
	_fighting = false
	outcome = ""
	view.sim = null
	touch.visible = false
	_decision.visible = false
	_menu.visible = true
	_refresh()
	_fight.grab_focus()


func _refresh() -> void:
	_race_label.text = race().display_name
	_level_label.text = "Level %d" % monster_level


func race() -> RaceData:
	return load(ArenaWaves.RACES_DIR % ARENA_CONFIG.races[race_index])


func pick_race(index: int) -> void:
	race_index = posmod(index, ARENA_CONFIG.races.size())
	_refresh()


func pick_level(level: int) -> void:
	monster_level = clampi(level, 1, _max_level())
	_refresh()


func _max_level() -> int:
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	return rules.max_level


# --- The run ---

func start_run() -> void:
	outcome = ""
	xp_gained = 0
	levels_gained = 0
	chests_opened = 0
	_xp_banked = 0
	_end_ticks = 0
	_run_seed = randi()
	_menu.visible = false
	SoundPlayer.music(&"arena")
	SoundPlayer.sfx(&"jingle_fight")
	sim = CombatSim.new(CONFIG, _run_seed)
	sim.cache_stats = true
	var player := character.to_preset(CATALOG.presets, BASE)
	player.refill_on_ko = false
	var index := sim.add_fighter(player, START_POS, START_FACING)
	var party: Array[int] = [index]
	waves = ArenaWaves.new(ARENA_CONFIG, sim, party, ARENA_CONFIG.races[race_index], monster_level, _run_seed)
	view.sim = sim
	view.hud_fighter = index
	view.banner = ""
	view.hard_wave_ticks = 0
	view.clear_popups()
	touch.sim = sim
	touch.visible = touch.wants_visible()
	bindings.poll()
	_fighting = true


func _physics_process(_delta: float) -> void:
	_quest.update(character, account)
	if not _fighting:
		if outcome != "":
			_end_ticks += 1
			var use: bool = bindings.poll().normal.pressed or Input.is_action_just_pressed("ui_accept")
			if use and _end_ticks > LEAVE_DELAY and not _reveal.visible:
				leave()
		return
	if _decision.visible or _reveal.visible:
		return
	waves.step()
	sim.step([bindings.sim_input(bindings.poll())] as Array[SimInput])
	view.on_step(sim.events)
	_read_events()
	_xp_bar.show_sheet(character, CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new(), XP_CONFIG,
			maxi(waves.kill_xp[0] - _xp_banked, 0))
	if _banner_ticks > 0:
		_banner_ticks -= 1
		if _banner_ticks == 0:
			view.banner = ""
	_overlay.queue_redraw()


func _read_events() -> void:
	for e in waves.events:
		match e.type:
			&"wave":
				view.banner = "Hard wave!" if e.hard else "Wave %d" % waves.wave_in_round(e.wave)
				view.banner_color = view.STYLE.health.lightened(0.25) if e.hard else view.STYLE.grace
				view.hard_wave_ticks = view.HARD_WAVE_TICKS if e.hard else 0
				_banner_ticks = BANNER_TICKS
				SoundPlayer.sfx(&"jingle_hard_wave" if e.hard else &"jingle_fight")
			&"round_cleared":
				_round_cleared(e.round)
			&"fell":
				finish("fell")


## A round is cleared: the kills' XP is banked, then the choice. The chest
## comes only when you walk out.
func _round_cleared(round_number: int) -> void:
	SoundPlayer.sfx(&"jingle_round_win")
	character.note_quest("arena_round", round_number)
	var levels := _bank_xp()
	touch.release_all()
	_ask_decision(round_number, levels)


func _ask_decision(round_number: int, levels := 0) -> void:
	view.banner = ""
	_decision_label.text = ("Round %d cleared. Walk out to bring your loot home, or go on: the next round is harder and "
		+ "its loot better, but falling loses it.%s") % [round_number, "\nLevel up! Visit the Trainer." if levels > 0 else ""]
	_next.text = "Go on to round %d" % (round_number + 1)
	_decision.visible = true
	_next.grab_focus()


func go_on() -> void:
	_decision.visible = false
	waves.continue_run()
	bindings.poll()


## Walking out: the chest of the last round cleared opens (its loot to the
## Armory, its XP to the character), then the run ends.
func cash_out() -> void:
	_decision.visible = false
	waves.cash_out()
	var rounds := waves.rounds_cleared
	var loot := ChestRoller.roll(CHEST_CONFIG, GEAR_POOL, waves.chest_level(rounds), waves.mode,
		character.archetype, _run_seed + rounds, 0, rounds >= ARENA_CONFIG.rounds_per_cycle, character.fighter_stats(), waves.fighters_beaten)
	var result := account.receive(loot, CHEST_CONFIG)
	AccountStore.save(account, account_path)
	chests_opened += 1
	var chest_xp := waves.chest_xp(rounds, character.level)
	waves.kill_xp[0] += chest_xp
	var levels := _bank_xp()
	touch.release_all()
	finish("cashed")
	RunLoot.push("Arena", loot, result, waves.kill_xp[0], levels_gained,
		"Round %d cleared. You walked out of the Arena." % rounds)


## Adds the XP earned since the last time to the character and saves.
## Returns the levels it gave.
func _bank_xp() -> int:
	var fresh := waves.kill_xp[0] - _xp_banked
	if fresh <= 0:
		return 0
	_xp_banked += fresh
	xp_gained += fresh
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	var levels := character.gain_xp(fresh, rules, XP_CONFIG)
	levels_gained += levels
	if levels > 0:
		SoundPlayer.sfx(&"jingle_levelup")
	roster.save()
	return levels


func finish(result: String) -> void:
	if outcome != "":
		return
	outcome = result
	_end_ticks = 0
	_fighting = false
	touch.visible = false
	_bank_xp()
	view.banner_color = view.STYLE.grace
	if result != "cashed":
		RunLoot.push_none("Arena", 0, xp_gained, levels_gained,
			"You fell in round %d. The loot is lost, the XP is kept." % (waves.rounds_cleared + 1))
	view.banner = "Cashed out" if result == "cashed" else "Defeated"
	SoundPlayer.sfx(&"jingle_victory" if result == "cashed" else &"jingle_defeat")


## Out of the Arena: back to the courtyard (levels the run earned are
## picked at the Trainer).
func leave() -> void:
	get_tree().paused = false
	open_scene.call(COURTYARD)


## Esc or the Menu button: in a run, a forfeit (what was banked is kept).
func _leave_fight() -> void:
	if _fighting and not _decision.visible:
		finish("fell")


func _input(event: InputEvent) -> void:
	var pressed: bool = ((event is InputEventKey and event.pressed and not event.echo
			and event.physical_keycode == KEY_ESCAPE)
			or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START)
			or event.is_action_pressed("ui_cancel"))
	if not pressed or character == null or _reveal.visible:
		return
	get_viewport().set_input_as_handled()
	if _fighting:
		_leave_fight()
	elif _menu.visible or outcome != "":
		leave()


func _draw_overlay() -> void:
	if _fighting:
		_quest.draw(_overlay, _font, STYLE, Vector2(24, 36), 470.0)
	var lines: Array[String] = []
	if _fighting and waves != null:
		var shown := maxi(waves.wave, 1)
		lines.append("Round %d   Wave %d / %d%s" % [waves.round_of(shown), waves.wave_in_round(shown),
			ARENA_CONFIG.waves_per_round, "   HARD" if waves.is_hard(shown) else ""])
		var y := 18.0
		for text in lines:
			_panel_line(text, y, 18)
			y += 44.0
		return
	if outcome == "":
		return
	lines.append("You cashed out" if outcome == "cashed" else "You fell")
	lines.append("Rounds cleared: %d    Kills: %d" % [waves.rounds_cleared, waves.kills])
	lines.append("Experience: +%d%s" % [xp_gained, "   Level up! Visit the Trainer" if levels_gained > 0 else ""])
	if _end_ticks > LEAVE_DELAY:
		lines.append("Press %s to leave the Arena" % bindings.use_names())
	var y := 400.0
	for text in lines:
		_panel_line(text, y, 18)
		y += 44.0


func _panel_line(text: String, y: float, size: int) -> void:
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var rect := Rect2(Vector2(640 - width / 2.0 - 14, y), Vector2(width + 28, 34))
	_overlay.draw_rect(rect, Color(STYLE.ink, 0.85))
	_overlay.draw_rect(rect, STYLE.grace_dark, false, 2.0)
	_overlay.draw_string(_font, rect.position + Vector2(14, 23), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, STYLE.grace)
