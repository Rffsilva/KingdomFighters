extends Node2D
## Online Versus: a 1 vs 1 match against a friend over the internet. The host
## opens a room and shares its code or link; the guest joins. Each picks a
## preset or one of their own characters (Characters screen: the whole
## character is sent to the other player as text, CharacterSheet.to_code),
## then the match plays like Versus (rounds, the Super gauge carried
## over) on rollback netcode (scripts/net/): the host is P1, the guest P2.
## Esc, the gamepad's Menu button or the touch Menu button opens the menu
## (the match keeps going, there is no pause online).

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const ArenaView := preload("res://scripts/game/arena_view.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const Versus := preload("res://scripts/game/versus.gd")
const VersusSelect := preload("res://scripts/game/versus_select.gd")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const MAIN_MENU := "res://scenes/main_menu.tscn"
## No packet for this many ticks (5 s) means the other player is gone.
const TIMEOUT_TICKS := 300

## A room code to join as soon as the screen opens (from ?room= in the link).
static var pending_code := ""

enum Screen { START, HOSTING, JOINING, PICK, FIGHT, ENDED }

var transport: NetTransport
var screen := Screen.START
var is_host := false
## Per side: the preset index picked, and whether it's locked in. This
## player's own pick indexes the presets, then their characters
## (_my_characters); on the wire a character is -1, sent beforehand with a
## "C" message.
var picks: Array[int] = [0, 0]
## Per side: the character picked (a CharacterSheet), or null for a preset.
var characters: Array = [null, null]
## This player's saved characters, and their fighters.
var _my_characters: Array[CharacterSheet] = []
var _my_fighters: Array[FighterStats] = []
var ready_flags: Array[bool] = [false, false]
## Per side: the weapon set it starts every round with (0 or 1).
var start_sets: Array[int] = [0, 0]
## This player's gamepad controls (an InputBindings preset id).
var gamepad_preset := InputBindings.DEFAULT_GAMEPAD_PRESET
var rounds_to_win := VersusSetup.DEFAULT_ROUNDS

var match_state: OnlineMatch
var session: RollbackSession
var view: ArenaView
var touch: TouchControls
var bindings: InputBindings
var _rematch := [false, false]

var _root: Control
var _backdrop: ColorRect
var _panels := {}
var _title: Label
var _status: Label
var _code_label: Label
var _link_label: Label
var _code_edit: LineEdit
var _join_button: Button
var _pick_buttons: Array[Button] = []
var _ready_button: Button
var _controls_button: Button
var _set_button: Button
var _opponent_label: Label
var _net_label: Label
var _menu: Control
var _menu_title: Label
var _rematch_button: Button
var _resume_button: Button
var _ended_label: Label
## Whether the match's jingle has played.
var _result_played := false


func _ready() -> void:
	SoundPlayer.music(&"title")
	Engine.physics_ticks_per_second = CombatSim.TICKS_PER_SECOND
	TouchControls.fit_screen(get_tree().root)
	get_tree().root.size_changed.connect(func(): TouchControls.fit_screen(get_tree().root))
	InputBindings.add_gamepad_ui_buttons()
	transport = PeerJsTransport.new()
	transport.hosting.connect(_on_hosting)
	transport.connected.connect(_on_connected)
	transport.closed.connect(_on_closed)
	transport.failed.connect(_fail)
	transport.message.connect(_on_message)
	view = ArenaView.new()
	view.show_hitboxes = false
	view.visible = false
	add_child(view)
	touch = TouchControls.new()
	touch.bindings = InputBindings.new()
	touch.menu_pressed.connect(_open_menu)
	add_child(touch)
	touch.visible = false
	_build_ui()
	if pending_code != "":
		var code := pending_code
		pending_code = ""
		_code_edit.text = code
		_join()
	else:
		_show(Screen.START)


func _exit_tree() -> void:
	transport.close()


# --- Screens ---

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = UiTheme.build(STYLE)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_root)
	_backdrop = ColorRect.new()
	_backdrop.color = STYLE.void_color
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_backdrop)

	_net_label = Label.new()
	_net_label.position = Vector2(520, 72)
	_net_label.add_theme_font_size_override("font_size", 14)
	_net_label.modulate = Color(1, 1, 1, 0.6)
	_root.add_child(_net_label)

	_panels[Screen.START] = _panel("Online Versus")
	var start: VBoxContainer = _panels[Screen.START].get_meta("column")
	_status = _label(start, "Play a friend over the internet. One of you hosts a room and shares the code or link.")
	_button(start, "Host a room", _host)
	_code_edit = LineEdit.new()
	_code_edit.placeholder_text = "Room code"
	_code_edit.max_length = NetTransport.CODE_LENGTH
	_code_edit.custom_minimum_size = Vector2(320, 44)
	_code_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_edit.text_changed.connect(func(t: String):
		var clean := NetTransport.clean_code(t)
		if clean != t:
			_code_edit.text = clean
			_code_edit.caret_column = clean.length())
	_code_edit.text_submitted.connect(func(_t): _join())
	_code_edit.gui_input.connect(_on_code_input)
	start.add_child(_code_edit)
	_join_button = _button(start, "Join with code", _join)
	_button(start, "Back", _leave)

	_panels[Screen.HOSTING] = _panel("Your room")
	var hosting: VBoxContainer = _panels[Screen.HOSTING].get_meta("column")
	_code_label = _label(hosting, "...")
	_code_label.add_theme_font_size_override("font_size", 48)
	_link_label = _label(hosting, "")
	_link_label.add_theme_font_size_override("font_size", 14)
	_label(hosting, "Waiting for your friend to join...")
	_button(hosting, "Copy invite link", func():
		DisplayServer.clipboard_set(_link_label.text)
		_link_label.text += "   (copied)" if not _link_label.text.ends_with("(copied)") else "")
	_button(hosting, "Cancel", _cancel_to_start)

	_panels[Screen.JOINING] = _panel("Joining")
	var joining: VBoxContainer = _panels[Screen.JOINING].get_meta("column")
	_label(joining, "Connecting to the room...")
	_button(joining, "Cancel", _cancel_to_start)

	_panels[Screen.PICK] = _panel("Pick your fighter")
	var pick: VBoxContainer = _panels[Screen.PICK].get_meta("column")
	# Two columns, so every archetype's preset fits on screen.
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	pick.add_child(grid)
	var roster := CharacterRoster.new()
	roster.load_saved()
	for c in roster.slots:
		if c:
			_my_characters.append(c)
			_my_fighters.append(c.to_preset(CATALOG.presets, PLAYER))
	for i in _pick_count():
		var p: FighterStats = _local_fighter(i)
		var b := Button.new()
		b.text = "%s  (level %d)" % [p.display_name, p.level]
		b.custom_minimum_size = Vector2(240, 36)
		b.pressed.connect(func(): _pick(i))
		grid.add_child(b)
		_pick_buttons.append(b)
	_set_button = _button(pick, "", func():
		if not ready_flags[_me()]:
			start_sets[_me()] = 1 - start_sets[_me()]
			_send_pick()
			_refresh_pick())
	_controls_button = _button(pick, "", func():
		if not ready_flags[_me()]:
			_cycle_controls())
	_ready_button = _button(pick, "Ready", _toggle_ready)
	_opponent_label = _label(pick, "")
	_button(pick, "Leave", _leave)

	_panels[Screen.ENDED] = _panel("Match over")
	var ended: VBoxContainer = _panels[Screen.ENDED].get_meta("column")
	_ended_label = _label(ended, "")
	_button(ended, "Back to menu", _leave)

	_menu = _panel("Paused")
	_menu_title = _menu.get_meta("title")
	var menu_column: VBoxContainer = _menu.get_meta("column")
	_resume_button = _button(menu_column, "Resume", _close_menu)
	_rematch_button = _button(menu_column, "Rematch", _ask_rematch)
	_button(menu_column, "Leave match", _leave)
	_menu.visible = false


## A centered panel with a title and a column to fill. It's added to _root.
func _panel(title_text: String) -> Control:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var box := PanelContainer.new()
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.custom_minimum_size = Vector2(420, 0)
	margin.add_child(column)
	var title := Label.new()
	title.text = title_text
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	center.set_meta("column", column)
	center.set_meta("title", title)
	return center


func _label(column: VBoxContainer, text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(420, 0)
	column.add_child(l)
	return l


func _button(column: VBoxContainer, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(320, 48)
	b.pressed.connect(on_press)
	column.add_child(b)
	return b


func _show(next: Screen) -> void:
	screen = next
	for key in _panels:
		_panels[key].visible = key == next
	_menu.visible = false
	view.visible = next == Screen.FIGHT
	_backdrop.visible = next != Screen.FIGHT
	SoundPlayer.music(&"battle" if next == Screen.FIGHT else &"title")
	if next != Screen.FIGHT:
		touch.visible = false
	match next:
		Screen.START:
			_net_label.text = ""
			if not DisplayServer.is_touchscreen_available():
				_code_edit.grab_focus.call_deferred()
			if not transport.is_supported():
				_status.text = "Online play needs the browser version of the game for now. Open it on the game's web page."
		Screen.PICK:
			_refresh_pick()


## On a phone Godot's own text field doesn't reliably bring up the keyboard
## in the browser, so a tap asks for the code with the browser's own prompt.
func _on_code_input(event: InputEvent) -> void:
	var tapped: bool = (event is InputEventScreenTouch and event.pressed) \
			or (event is InputEventMouseButton and event.pressed and DisplayServer.is_touchscreen_available())
	if not tapped or not transport.is_supported() or not DisplayServer.is_touchscreen_available():
		return
	_code_edit.accept_event()
	var typed: Variant = JavaScriptBridge.eval("window.prompt('Room code', %s)" % JSON.stringify(_code_edit.text), true)
	if typed is String:
		_code_edit.text = NetTransport.clean_code(typed)
		if _code_edit.text.length() == NetTransport.CODE_LENGTH:
			_join()


func _first_focus(panel: Control) -> void:
	for b in panel.find_children("*", "Button", true, false):
		b.grab_focus()
		return


# --- Lobby flow ---

func _host() -> void:
	if not transport.is_supported():
		return
	is_host = true
	_code_label.text = "..."
	_link_label.text = ""
	_show(Screen.HOSTING)
	transport.host()


func _join() -> void:
	var code := NetTransport.clean_code(_code_edit.text)
	if code.length() != NetTransport.CODE_LENGTH:
		_status.text = "Type the %d letters of the room code." % NetTransport.CODE_LENGTH
		return
	if not transport.is_supported():
		return
	is_host = false
	_show(Screen.JOINING)
	transport.join(code)


func _cancel_to_start() -> void:
	transport.close()
	_show(Screen.START)


func _leave() -> void:
	transport.close()
	get_tree().change_scene_to_file(MAIN_MENU)


func _fail(text: String) -> void:
	transport.close()
	_show(Screen.START)
	_status.text = text


func _on_hosting(code: String) -> void:
	_code_label.text = code
	_link_label.text = transport.invite_link(code)


func _on_connected() -> void:
	if screen != Screen.HOSTING and screen != Screen.JOINING:
		return
	picks = [0, 0]
	characters = [null, null]
	start_sets = [0, 0]
	ready_flags = [false, false]
	var saved := InputBindings.new()
	saved.load_saved()
	gamepad_preset = saved.gamepad_preset
	_rematch = [false, false]
	_show(Screen.PICK)
	_first_focus(_panels[Screen.PICK])


func _on_closed() -> void:
	if screen == Screen.START or screen == Screen.ENDED:
		return
	_end_with("Your opponent left the match.")


func _end_with(text: String) -> void:
	session = null
	transport.close()
	_ended_label.text = text
	_show(Screen.ENDED)
	_first_focus(_panels[Screen.ENDED])


# --- Picking fighters ---

func _me() -> int:
	return 0 if is_host else 1


## Presets, then this player's characters.
func _pick_count() -> int:
	return CATALOG.presets.size() + _my_fighters.size()


func _local_fighter(index: int) -> FighterStats:
	var n := CATALOG.presets.size()
	return CATALOG.presets[index] if index < n else _my_fighters[index - n]


## The fighter a side plays: its character, or its preset.
func fighter_for(side: int) -> FighterStats:
	if side == _me():
		return _local_fighter(picks[side])
	if characters[side]:
		return characters[side].to_preset(CATALOG.presets, PLAYER)
	return CATALOG.presets[clampi(picks[side], 0, CATALOG.presets.size() - 1)]


## A side's pick as sent: a preset index, or -1 for a character.
func _wire_pick(side: int) -> int:
	return picks[side] if picks[side] < CATALOG.presets.size() else -1


func _pick(index: int) -> void:
	if ready_flags[_me()]:
		return
	picks[_me()] = index
	var n := CATALOG.presets.size()
	characters[_me()] = _my_characters[index - n] if index >= n else null
	_send_pick()
	_refresh_pick()


func _toggle_ready() -> void:
	ready_flags[_me()] = not ready_flags[_me()]
	_send_pick()
	_refresh_pick()
	_maybe_start()


func _send_pick() -> void:
	if characters[_me()]:
		transport.send("ctl", "C|" + characters[_me()].to_code())
	transport.send("ctl", "P|%d|%d|%d" % [_wire_pick(_me()), 1 if ready_flags[_me()] else 0, start_sets[_me()]])


func _refresh_pick() -> void:
	for i in _pick_buttons.size():
		var chosen := i == picks[_me()]
		var p := _local_fighter(i)
		_pick_buttons[i].text = ("> " if chosen else "") + "%s  (level %d)" % [p.display_name, p.level]
		_pick_buttons[i].disabled = ready_flags[_me()]
	var mine: FighterStats = fighter_for(_me())
	_set_button.text = "Starts with:  < %s >" % VersusSelect.weapon_set_name(mine, start_sets[_me()])
	_set_button.disabled = ready_flags[_me()]
	_controls_button.text = "Gamepad controls:  < %s >" % InputBindings.preset_label(gamepad_preset)
	_controls_button.disabled = ready_flags[_me()]
	_ready_button.text = "Ready: waiting (tap to change)" if ready_flags[_me()] else "Ready"
	var other := 1 - _me()
	var theirs := fighter_for(other)
	_opponent_label.text = "Opponent: %s (level %d), %s%s" % [theirs.display_name, theirs.level,
		VersusSelect.weapon_set_name(theirs, start_sets[other]),
		"  (ready)" if ready_flags[other] else "  (choosing)"]


## Steps through the gamepad presets (the keyboard and touch don't change).
func _cycle_controls() -> void:
	var ids: Array[String] = []
	for pair in InputBindings.GAMEPAD_PRESETS:
		ids.append(pair[0])
	gamepad_preset = ids[(ids.find(gamepad_preset) + 1) % ids.size()]
	_refresh_pick()


## The host starts the match once both are ready: it picks the seed.
func _maybe_start() -> void:
	if not is_host or not (ready_flags[0] and ready_flags[1]):
		return
	var match_seed := randi()
	transport.send("ctl", "S|%d|%d|%d|%d|%d|%d" % [match_seed, rounds_to_win, _wire_pick(0), _wire_pick(1), start_sets[0], start_sets[1]])
	_start_match(match_seed)


func _on_message(channel: String, text: String) -> void:
	if channel == "inp":
		if session:
			session.receive(text, Time.get_ticks_msec())
		return
	if text.begins_with("C|"):
		# The other player's character: the rest of the message is its code.
		characters[1 - _me()] = CharacterSheet.from_code(text.substr(2), _rules())
		return
	var parts := text.split("|")
	match parts[0]:
		"P":
			var other := 1 - _me()
			var pick := int(parts[1])
			if pick < 0 and characters[other] == null:
				return
			if pick >= 0:
				characters[other] = null
			picks[other] = clampi(pick, -1, CATALOG.presets.size() - 1)
			ready_flags[other] = parts[2] == "1"
			start_sets[other] = clampi(int(parts[3]), 0, 1)
			if screen == Screen.PICK:
				_refresh_pick()
				_maybe_start()
		"S":
			if not is_host:
				rounds_to_win = int(parts[2])
				# Only the host's pick: this player's own pick stays as it is.
				picks[0] = int(parts[3])
				start_sets = [int(parts[5]), int(parts[6])]
				_start_match(int(parts[1]))
		"R":
			_rematch[1 - _me()] = true
			_maybe_rematch()


# --- The match ---

func _start_match(match_seed: int) -> void:
	var presets: Array[FighterStats] = [fighter_for(0), fighter_for(1)]
	match_state = OnlineMatch.new(match_seed, presets, rounds_to_win, start_sets)
	session = RollbackSession.new(match_state, _me())
	_rematch = [false, false]
	bindings = InputBindings.new()
	bindings.controller = Versus.main_controller
	bindings.load_saved()
	bindings.set_gamepad_preset(gamepad_preset)
	# Inputs still held from the menu don't count as presses.
	bindings.poll()
	touch.bindings = bindings
	touch.fighter = _me()
	view.versus_names = ["P1  %s%s" % [presets[0].display_name, "  (you)" if _me() == 0 else ""],
		"P2  %s%s" % [presets[1].display_name, "  (you)" if _me() == 1 else ""]]
	view.rounds_to_win = rounds_to_win
	view.clear_popups()
	_menu.visible = false
	_result_played = false
	_show(Screen.FIGHT)
	SoundPlayer.sfx(&"jingle_fight")
	touch.visible = touch.wants_visible()
	_sync_view()


func _sync_view() -> void:
	view.sim = match_state.sim
	touch.sim = match_state.sim
	view.round_wins = match_state.wins
	view.round_number = match_state.round_number
	view.banner = match_state.banner()


func _physics_process(_delta: float) -> void:
	transport.poll()
	if screen != Screen.FIGHT or session == null:
		return
	var packed := 0
	if not _menu.visible:
		packed = NetInput.pack(bindings.sim_input(bindings.poll()))
	else:
		bindings.poll()
	var advanced := session.update(packed, Time.get_ticks_msec())
	for packet in session.outgoing:
		transport.send("inp", packet)
	session.outgoing.clear()
	_sync_view()
	if advanced:
		view.on_step(match_state.sim.events)
	_net_label.text = "ping %s ms   guessing %d   rollbacks %d" % [
		str(session.rtt_ms) if session.rtt_ms >= 0 else "-", session.predicted_frames(), session.rollbacks]
	if session.desync_frame >= 0:
		_end_with("The two games went out of sync (at frame %d). Start a new match." % session.desync_frame)
		return
	if session.silent_ticks > TIMEOUT_TICKS:
		_end_with("Lost the connection to your opponent.")
		return
	if match_state.finished and not _menu.visible:
		_open_menu()


func _input(event: InputEvent) -> void:
	if screen != Screen.FIGHT:
		if event.is_action_pressed("ui_cancel") and screen in [Screen.START, Screen.HOSTING, Screen.JOINING]:
			if screen == Screen.START:
				_leave()
			else:
				_cancel_to_start()
			get_viewport().set_input_as_handled()
		return
	var toggle: bool = (event is InputEventKey and event.pressed and not event.echo
			and event.physical_keycode == KEY_ESCAPE)
	toggle = toggle or (event is InputEventJoypadButton and event.pressed
			and event.button_index == JOY_BUTTON_START)
	if toggle or (_menu.visible and event.is_action_pressed("ui_cancel")):
		if _menu.visible:
			if not match_state.finished:
				_close_menu()
		else:
			_open_menu()
		get_viewport().set_input_as_handled()


func _open_menu() -> void:
	var over := match_state.finished
	if over and not _result_played:
		_result_played = true
		_play_result()
	_menu_title.text = match_state.banner() if over else "Paused (the match keeps going)"
	_resume_button.visible = not over
	_rematch_button.visible = over
	_rematch_button.text = "Rematch"
	_rematch_button.disabled = false
	_menu.visible = true
	touch.release_all()
	touch.visible = false
	(_rematch_button if over else _resume_button).grab_focus()


## The match's jingle: the happy one if you won it, the sad one if not.
func _play_result() -> void:
	var winner := match_state.match_winner()
	SoundPlayer.sfx(&"jingle_victory" if winner == _me() else &"jingle_defeat")
	var player := SoundPlayer.instance()
	if player:
		player.duck_music(3.0)


func _close_menu() -> void:
	_menu.visible = false
	bindings.poll()
	touch.visible = touch.wants_visible()


func _ask_rematch() -> void:
	_rematch[_me()] = true
	_rematch_button.text = "Waiting for your opponent..."
	_rematch_button.disabled = true
	transport.send("ctl", "R")
	_maybe_rematch()


func _maybe_rematch() -> void:
	if not (_rematch[0] and _rematch[1]) or not is_host:
		return
	var match_seed := randi()
	transport.send("ctl", "S|%d|%d|%d|%d|%d|%d" % [match_seed, rounds_to_win, _wire_pick(0), _wire_pick(1), start_sets[0], start_sets[1]])
	_start_match(match_seed)


func _rules() -> StatRules:
	return CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
