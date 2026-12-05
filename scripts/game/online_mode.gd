class_name OnlineMode
extends Node
## Online mode: the castle courtyard of Kingdom mode shared with friends. A
## player picks one of their characters, then hosts a server (a room code and
## an invite link, ?world=CODE) or joins one by its code or link; once in, the
## courtyard (online_courtyard.gd) shows everybody in the room walking about.
## The game server (ServerEndpoint) hosts every room and nobody's browser is the
## host (see docs/design/online.md and docs/design/server.md; the serverless
## PeerJS rooms were deleted 2026-12-03). The rooms are Kingdoms: the account pages (KingdomsScreen)
## come first, then the character is picked and the Kingdom's room entered.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const Yard := preload("res://scripts/game/online_courtyard.gd")
const TouchControls := preload("res://scripts/game/touch_controls.gd")
const CharactersScreen := preload("res://scripts/game/characters_screen.gd")
const MAIN_MENU := "res://scenes/main_menu.tscn"

## A room code to fill in as soon as the screen opens (from ?world= in the link).
static var pending_code := ""
## An access link's token and a Kingdom's invite code to use as soon as the
## screen opens (from ?access= and ?join=).
static var pending_access := ""
static var pending_join := ""
## The link of an email confirmation (?confirm=).
static var pending_confirm := ""
## Set by the main menu's Play with a saved sign-in: an account with one Kingdom skips the list.
static var skip_single := false
## The First fight was started from here for a first character: the tutorial
## comes back to this scene (Tutorial.leave) and on to the Kingdom.
static var first_fight_back := false
## Why the last room ended, shown once on the next visit.
static var notice := ""
## Set when a Kingdom's room was lost to the connection (a server restart, a
## dropped network): {slot, kingdom, tries}. The next visit goes straight back
## in, trying again for a while.
static var rejoin := {}
## Set by a dungeon the party leaves: {link, code, account, kingdom, slot}.
## The next visit puts the courtyard of the same room back at once.
static var resume := {}
const REJOIN_TRIES := 8
## Set by the Online courtyard (a Kingdom's room) before a visit to a screen
## outside the room, the Wardrobe or the Helper's lessons: {slot, kingdom}.
## Whoever ends the visit asks `visit_return` where to go.
static var visit_back := {}


## Ends a visit: the scene to open to get back into the room (the lobby goes
## in by itself, see `rejoin`), with `chosen_slot` as the character when the
## visit changed it. "" when the visit did not start in a room.
static func visit_return(chosen_slot := -1) -> String:
	if visit_back.is_empty():
		return ""
	rejoin = {"slot": chosen_slot if chosen_slot >= 0 else int(visit_back.slot), "kingdom": visit_back.kingdom, "tries": 0}
	visit_back = {}
	return "res://scenes/online.tscn"

## The width of a panel's column.
const PANEL_WIDTH := 520
enum Screen { START, WAITING, KINGDOMS }

## The game server's address; the page's or the command line's unless set
## before the node enters the tree (tests).
var server_url := ""
var transport: HubTransport
var link: WorldLink
var screen := Screen.START
var _hints: MenuHints
var is_host := false
## The slot of the character that goes in.
var slot := -1

var _roster: CharacterRoster
var _layer: CanvasLayer
var _panels := {}
var _status: Label
var _waiting_label: Label
var _slot_buttons: Array[Button] = []
## The slot each of _slot_buttons stands for.
var _button_slots: Array[int] = []
var _host_button: Button
var _code_edit: LineEdit
var _join_button: Button
var _inside := false
## The game server is known: rooms are Kingdoms, entered through accounts.
var _accounts := false
var _kingdoms: KingdomsScreen
## Keeps the account's characters in step with the server (the autoload;
## tests give their own, or none).
var vault: VaultSync
## The Kingdom picked on the account pages: {code, name, role, owner, members}.
var _kingdom := {}
var _enter_button: Button
## Shown when the roster is empty.
var _no_characters: Label
## Opens the character creator while a slot is free.
var _create_button: Button
var _creator: Control
var _root: Control
## Going back into a Kingdom after the connection dropped (see `rejoin`).
var _rejoining := false
## The room came back from a dungeon (see `resume`).
var _resumed := false


func _ready() -> void:
	SoundPlayer.music(&"title")
	TouchControls.fit_screen(get_tree().root)
	get_tree().root.size_changed.connect(func(): TouchControls.fit_screen(get_tree().root))
	InputBindings.add_gamepad_ui_buttons()
	if server_url == "":
		server_url = ServerEndpoint.url()
		vault = VaultSync.service()
	_accounts = server_url != ""
	if resume.is_empty():
		transport = ServerEndpoint.make_transport(server_url)
		transport.hosting.connect(_on_hosting)
		transport.connected.connect(_on_connected)
		transport.failed.connect(_fail)
	_roster = CharacterRoster.new(Yard.roster_path)
	_roster.load_saved()
	for k in _roster.slots.size():
		if _roster.slots[k] and slot < 0:
			slot = k
	_build_ui()
	if not resume.is_empty():
		_resume_room()
		return
	if _accounts:
		if not rejoin.is_empty() and _start_rejoin():
			return
		rejoin = {}
		_kingdoms.skip_single = skip_single
		skip_single = false
		_kingdoms.start(pending_access, pending_join, pending_confirm)
		pending_access = ""
		pending_join = ""
		pending_confirm = ""
		_show(Screen.KINGDOMS)
		return
	if pending_code != "":
		_code_edit.text = pending_code
		pending_code = ""
	_show(Screen.START)


func _exit_tree() -> void:
	if transport and not _inside:
		transport.close()


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 5
	add_child(_layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UiTheme.build(STYLE)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(root)
	_root = root
	var backdrop := ColorRect.new()
	backdrop.color = STYLE.void_color
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)

	_hints = MenuHints.attach(root, [MenuHints.MOVE, MenuHints.SELECT, MenuHints.BACK])
	_panels[Screen.START] = _panel(root, "Online")
	var start: VBoxContainer = _panels[Screen.START].get_meta("column")
	_status = _label(start, "Pick the character that goes in." if _accounts else "Walk your castle's courtyard with friends. Pick a character, then host a server and share its invite link, or join a friend's.")
	for k in CharacterRoster.SLOTS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(320, 48)
		# The picked character stays lit (the theme's gold pressed look).
		b.toggle_mode = true
		b.pressed.connect(func():
			slot = k
			_refresh())
		start.add_child(b)
		_slot_buttons.append(b)
		_button_slots.append(k)
	_no_characters = _label(start, "You have no characters yet. Make one now.")
	_create_button = _button(start, "Create a character", _open_creator)
	if _accounts:
		_enter_button = _button(start, "Enter the Kingdom", _enter_kingdom)
		_button(start, UiTheme.back_text(), func(): _show(Screen.KINGDOMS))
		_build_waiting(root)
		_kingdoms = KingdomsScreen.new(server_url)
		_kingdoms.vault = vault
		_kingdoms.enter_requested.connect(_pick_character)
		_kingdoms.closed.connect(_leave)
		root.add_child(_kingdoms)
		return
	_host_button = _button(start, "Host a server", _host)
	var code_caption := Label.new()
	code_caption.text = "Server code of a friend's room"
	code_caption.add_theme_font_size_override("font_size", 15)
	code_caption.modulate = Color(STYLE.bone, 0.7)
	start.add_child(code_caption)
	_code_edit = LineEdit.new()
	_code_edit.max_length = NetTransport.CODE_LENGTH
	_code_edit.custom_minimum_size = Vector2(320, 48)
	_code_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_edit.text_changed.connect(func(t: String):
		var clean := NetTransport.clean_code(t)
		if clean != t:
			_code_edit.text = clean
			_code_edit.caret_column = clean.length())
	_code_edit.text_submitted.connect(func(_t): _join())
	TextPrompt.attach(_code_edit, "Server code")
	start.add_child(_code_edit)
	_join_button = _button(start, "Join with code", _join)
	_button(start, UiTheme.back_text(), _leave)
	_build_waiting(root)


func _build_waiting(root: Control) -> void:
	_panels[Screen.WAITING] = _panel(root, "Online")
	var waiting: VBoxContainer = _panels[Screen.WAITING].get_meta("column")
	_waiting_label = _label(waiting, "")
	_button(waiting, "Cancel", _cancel)


func _panel(root: Control, title_text: String) -> Control:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var box := PanelContainer.new()
	ViewFit.attach(box)
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	box.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	margin.add_child(column)
	var title := Label.new()
	title.text = title_text
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", UiTheme.TITLE_SIZE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	center.set_meta("column", column)
	return center


func _label(column: VBoxContainer, text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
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
	if _hints:
		_hints.set_items([MenuHints.MOVE, MenuHints.SELECT, MenuHints.CANCEL if next == Screen.WAITING else MenuHints.BACK])
	for key in _panels:
		_panels[key].visible = key == next
	if _kingdoms:
		_kingdoms.visible = next == Screen.KINGDOMS
	if next == Screen.KINGDOMS:
		return
	if next == Screen.START:
		_refresh()
		if notice != "":
			_status.text = notice
			notice = ""
		elif not transport.is_supported():
			_status.text = "Online play needs the browser version of the game for now. Open it on the game's web page."
		for b in _panels[next].find_children("*", "Button", true, false):
			if not b.disabled:
				b.grab_focus()
				break


## The character buttons (the picked one marked) and whether hosting works.
func _refresh() -> void:
	var any := false
	for k in _slot_buttons.size():
		var c: CharacterSheet = _roster.slots[_button_slots[k]]
		_slot_buttons[k].visible = c != null
		if c == null:
			continue
		any = true
		_slot_buttons[k].text = "%s  (level %d)" % [c.name, c.level]
		_slot_buttons[k].set_pressed_no_signal(_button_slots[k] == slot)
	_no_characters.visible = not any
	_create_button.visible = _free_slot() >= 0
	if _accounts:
		_enter_button.disabled = slot < 0
		return
	_host_button.disabled = slot < 0
	_join_button.disabled = slot < 0


## The first empty character slot, or -1.
func _free_slot() -> int:
	for k in _roster.slots.size():
		if _roster.slots[k] == null:
			return k
	return -1


## A new character in the first free slot, made by the Kingdom screen's own
## creator and first Skills pages, so it is the same as offline.
func _open_creator() -> void:
	var free := _free_slot()
	if free < 0 or _creator:
		return
	for key in _panels:
		_panels[key].visible = false
	_creator = CharactersScreen.new()
	_creator.roster = CharacterRoster.new(Yard.roster_path)
	_creator.roster.load_saved()
	_creator.rules = _rules()
	_creator.create_only_slot = free
	var first_ever := _roster.slots.count(null) == _roster.slots.size()
	_creator.create_finished.connect(func():
		_reload_roster()
		var made := free < _roster.slots.size() and _roster.slots[free] != null
		slot = free if made else slot
		_close_creator()
		# A device's first character plays the First fight once, then comes back.
		var tutorial := load("res://scripts/game/tutorial.gd")
		if made and first_ever and DisplayServer.get_name() != "headless" and tutorial.first_fight_due(true):
			first_fight_back = true
			tutorial.first_fight = true
			tutorial.only_level = 0
			_drop_link()
			get_tree().change_scene_to_file("res://scenes/tutorial.tscn"))
	_root.add_child(_creator)


func _close_creator() -> void:
	if _creator:
		_root.remove_child(_creator)
		_creator.queue_free()
		_creator = null
	_show(Screen.START)


# --- Joining and hosting ---

func _host() -> void:
	if slot < 0 or not transport.is_supported():
		return
	is_host = true
	_waiting_label.text = "Opening your server..."
	_show(Screen.WAITING)
	transport.host()


func _join() -> void:
	var code := NetTransport.clean_code(_code_edit.text)
	if code.length() != NetTransport.CODE_LENGTH:
		_status.text = "Type the %d letters of the server code." % NetTransport.CODE_LENGTH
		return
	if slot < 0 or not transport.is_supported():
		return
	is_host = false
	_waiting_label.text = "Joining the server %s..." % code
	_show(Screen.WAITING)
	transport.join(code)


## The characters in use: the account's while signed in, which the vault
## fills in after the sign-in, so they are read again when they arrive.
func _reload_roster() -> void:
	_roster = CharacterRoster.new(Yard.roster_path)
	_roster.load_saved()
	if slot < 0 or slot >= _roster.slots.size() or _roster.slots[slot] == null:
		slot = -1
		for k in _roster.slots.size():
			if _roster.slots[k] and slot < 0:
				slot = k


## The Kingdom picked: now the character.
func _pick_character(kingdom: Dictionary) -> void:
	_kingdom = kingdom
	_reload_roster()
	_status.text = "Pick the character that enters %s." % kingdom.name
	_show(Screen.START)


func _enter_kingdom() -> void:
	if slot < 0:
		return
	is_host = false
	_waiting_label.text = "Entering %s..." % _kingdom.name
	_show(Screen.WAITING)
	(transport as WsHubTransport).enter(str(_kingdom.code), _kingdoms.token)


func _cancel() -> void:
	_drop_link()
	if _rejoining:
		_give_up_rejoin("")
		return
	_show(Screen.KINGDOMS if _accounts else Screen.START)


func _drop_link() -> void:
	if link:
		link.close()
		link = null
	transport.close()


func _leave() -> void:
	_drop_link()
	get_tree().change_scene_to_file(MAIN_MENU)


func _fail(text: String) -> void:
	_drop_link()
	if _rejoining:
		_retry_rejoin(text)
		return
	if _accounts:
		_kingdoms.notice = text
		_kingdoms.reopen()
		_show(Screen.KINGDOMS)
		return
	_show(Screen.START)
	_status.text = text


## Back into the Kingdom the connection was lost in, with the saved sign-in.
## False when there is nothing to go back with.
func _start_rejoin() -> bool:
	_kingdoms.token = AccountSession.saved_token(server_url)
	slot = int(rejoin.slot)
	_kingdom = rejoin.kingdom
	if _kingdoms.token == "" or slot < 0 or slot >= _roster.slots.size() or _roster.slots[slot] == null:
		return false
	_rejoining = true
	_enter_kingdom()
	return true


## The server could not be reached yet (it may be restarting): wait and try
## again; any other answer, or too many tries, ends it.
func _retry_rejoin(text: String) -> void:
	var tries := int(rejoin.get("tries", 0)) + 1
	if (text != WsHubTransport.UNREACHABLE and text != WorldLink.LOST) or tries > REJOIN_TRIES:
		_give_up_rejoin(text)
		return
	rejoin.tries = tries
	_waiting_label.text = "Lost the connection to the server. Trying again (%d of %d)..." % [tries, REJOIN_TRIES]
	_show(Screen.WAITING)
	get_tree().create_timer(minf(3.0 * tries, 15.0)).timeout.connect(func():
		if _rejoining and not _inside:
			_enter_kingdom())


func _give_up_rejoin(text: String) -> void:
	_rejoining = false
	rejoin = {}
	_kingdoms.notice = text
	_kingdoms.start()
	_show(Screen.KINGDOMS)


func _rules() -> StatRules:
	return CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()


func _on_hosting(code: String) -> void:
	link = WorldLink.new(transport, true, _roster.slots[slot], _rules())
	_enter(code)


func _on_connected() -> void:
	link = WorldLink.new(transport, false, _roster.slots[slot], _rules())
	# A party's packets go straight between its players where the build can (the room carries the rest).
	if WebRtcPeerLink.supported():
		link.use_mesh(PeerMesh.new(func() -> PeerLink: return WebRtcPeerLink.new()))
	link.welcomed.connect(func():
		link.ask_server("SLOT|%d" % slot)
		_enter(_room_code()))
	link.ended.connect(_fail)
	_waiting_label.text = "Connected. Waiting for the server to let you in..."


## The code of the room this player is in: the one the game server made for a
## new room, else the one typed.
func _room_code() -> String:
	if transport is WsHubTransport and transport.room_code != "":
		return transport.room_code
	return NetTransport.clean_code(_code_edit.text)


func _physics_process(_delta: float) -> void:
	if _inside:
		return
	if link:
		link.poll()
	else:
		transport.poll()


## Back from a dungeon: the same room, with its open link.
func _resume_room() -> void:
	var back := resume
	resume = {}
	link = back.link
	transport = link.transport
	slot = int(back.slot)
	_accounts = bool(back.account)
	if _accounts:
		_kingdom = back.kingdom
		_kingdoms.token = AccountSession.saved_token(server_url)
	_resumed = true
	# Back from a run the server paid: wait for its copy of the character, so the courtyard shows the new XP.
	if _accounts and vault != null:
		await vault.refreshed()
		_reload_roster()
	_enter(str(back.code))


## In: the courtyard takes over with the open link.
func _enter(code: String) -> void:
	_inside = true
	_rejoining = false
	rejoin = {}
	_layer.visible = false
	if link.ended.is_connected(_fail):
		link.ended.disconnect(_fail)
	CharactersScreen.courtyard_slot = slot
	var yard := Yard.new()
	yard.resumed = _resumed
	yard.link = link
	yard.room_code = code
	if _accounts:
		yard.account_room = true
		yard.kingdom = _kingdom
		yard.slot = slot
	add_child(yard)


func _input(event: InputEvent) -> void:
	if not _inside and not _creator and event.is_action_pressed("ui_cancel"):
		if screen == Screen.WAITING:
			_cancel()
		elif screen == Screen.START and _accounts:
			_show(Screen.KINGDOMS)
		elif screen == Screen.KINGDOMS:
			_kingdoms.go_back()
		else:
			_leave()
		get_viewport().set_input_as_handled()
