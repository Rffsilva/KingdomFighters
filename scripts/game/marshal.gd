class_name Marshal
extends CanvasLayer
## The Marshal (Battles, step 1: docs/design/battles.md; built 2026-11-11, numbers Proposed): the courtyard NPC at his
## map table on the training yard, open from level 10 (StopReveal). His page shows the Kingdom's army as a tile per
## kind with its count, hires a soldier for the price of the kind from the Kingdom's treasury (a ledger line, and a
## refusal shows its reason as an icon and numbers: gold short, army full, archers one in five, one Elite a battalion),
## picks the threat of the siege (1 to the highest won) and sends the character to defend the gate (`defend`).
## An empty army warns once and still lets the player go. Solo uses the device's Kingdom (AccountChest.realm); in an
## Online Kingdom hiring goes through the server (`realm_hire`), the fight itself is solo in step 1.
## The mode is open to players (`ENABLED_FOR_ALL`); `available()` is the one place that says so.
## Gamepad: D-pad or left stick, A to press, Start closes. Keyboard: arrows or WASD, Enter, Esc. Touch: tap.

signal closed
## The player pressed Defend: the courtyard starts the siege at this threat.
signal defend(threat: int)
## The army or the treasury changed: the courtyard saves and tells the room.
signal changed

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const BATTLE: BattleConfig = preload("res://data/battles/battle_config.tres")
const CASTLE: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const KINGDOM: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
## Open to players since 2026-11-12; false would show the Marshal only with the dev flag.
const ENABLED_FOR_ALL := true
## The level the Marshal opens at (StopReveal reads it).
const OPEN_LEVEL := 10
const TILE := 92
## Tests turn the mode on without the dev flag.
static var force_on := false

## Where the account is saved (the courtyard sets it; tests point it elsewhere).
var account_path := ""
## The code of the Online Kingdom whose treasury the server keeps, or "" for the device's own.
var remote_kingdom := ""
## Where requests to the server go: (op: Dictionary, done: Callable). Tests set their own; by default VaultSync.
var request := Callable()
## Seconds since 1970 for the ledger (tests set their own).
var clock: Callable = func() -> int: return int(Time.get_unix_time_from_system())
var sheet: CharacterSheet
var account: AccountChest
var threat := 1
var message := ""
## The army's page was warned once about going out with no soldiers.
var warned := false
var shared_realm := KingdomState.new()
var _loaded := true
var _busy := false
var _panel: Control
var _header: MenuHeader
var _body: VBoxContainer
var _focus_line: Label
var _tiles: Array[ItemTile] = []
var _threat_buttons: Array[Button] = []
var _defend: Button


## Whether the mode is shown to this player (the dev flag, until ENABLED_FOR_ALL).
static func available() -> bool:
	return ENABLED_FOR_ALL or force_on or DevTools.enabled()


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _panel == null:
		_build()
		_panel.visible = false


func is_open() -> bool:
	return _panel != null and _panel.visible


func open(character: CharacterSheet) -> void:
	if _panel == null:
		_build()
	sheet = character
	account = AccountStore.load_saved(account_path)
	message = ""
	warned = false
	_busy = false
	_loaded = remote_kingdom == ""
	_panel.visible = true
	SoundPlayer.window_opened()
	threat = clampi(realm().siege_open, 1, BATTLE.max_threat)
	_fill(&"defend")
	if remote_kingdom != "":
		_ask({"op": "realm_get"}, func(a: Dictionary):
			if a.get("ok", false):
				_take_realm(a)
				threat = clampi(realm().siege_open, 1, BATTLE.max_threat)
			else:
				message = "The Kingdom can't be reached. Try again."
			if is_open():
				_fill(&"defend"))


func close() -> void:
	if not is_open():
		return
	_panel.visible = false
	SoundPlayer.window_closed()
	closed.emit()


## The Kingdom's own things as this page holds them: the server's in an Online Kingdom, else the device's.
## The player's passive ranks (Cheap recruits, Lean rations).
func _ranks() -> Dictionary:
	return KingdomDues.my_ranks(account)


func realm() -> KingdomState:
	return shared_realm if remote_kingdom != "" else account.realm


func _take_realm(a: Dictionary) -> void:
	shared_realm = KingdomState.from_dict(a.get("realm", {}))
	_loaded = true


## Why one soldier of `kind` can't be hired now, "" when it can (KingdomState.hire_problem).
func problem_of(kind: StringName) -> String:
	if remote_kingdom == "" and account != null:
		account.realm.settle(int(clock.call()), CASTLE)
	return realm().hire_problem(kind, 1, BATTLE, CASTLE)


## Hires one soldier of `kind` with the treasury. Returns "" when it was done (or asked of the server), else the
## reason (unknown, full, archers, elite, gold, busy).
func hire(kind: StringName) -> String:
	if sheet == null or account == null:
		return "unknown"
	var problem := problem_of(kind)
	if problem != "":
		message = _problem_text(problem, kind)
		_fill(kind)
		return problem
	if remote_kingdom != "":
		if _busy or not _loaded:
			message = "Wait a moment: the Marshal is answering."
			_fill(kind)
			return "busy"
		_busy = true
		_ask({"op": "realm_hire", "kind": str(kind), "count": 1}, func(a: Dictionary):
			_busy = false
			if not a.get("ok", false):
				var why := str(a.get("error", ""))
				message = _problem_text(why, kind) if why in ["gold", "full", "archers", "elite", "food", "unknown"] else "The Kingdom can't be reached. Try again."
			else:
				_take_realm(a)
				message = "One more %s joins the army." % str(kind)
				SoundPlayer.sfx(&"siege_hire")
				changed.emit()
			if is_open():
				_fill(kind))
		return ""
	var done := account.realm.hire(sheet.name, kind, 1, int(clock.call()), KINGDOM, BATTLE, CASTLE, _ranks())
	if done != "":
		message = _problem_text(done, kind)
		_fill(kind)
		return done
	AccountStore.save(account, account_path)
	SoundPlayer.sfx(&"siege_hire")
	message = "One more %s joins the army." % str(kind)
	changed.emit()
	_fill(kind)
	return ""


## Presses Defend: an empty army warns once, then the siege starts at the picked threat. Returns whether it started.
func start_siege() -> bool:
	if realm().army_total() == 0 and not warned:
		warned = true
		message = "You have no soldiers. The gate will hold on you alone. Press Defend again to go anyway."
		_fill(&"defend")
		return false
	_panel.visible = false
	defend.emit(threat)
	return true


func pick_threat(t: int) -> void:
	if t < 1 or t > mini(realm().siege_open, BATTLE.max_threat):
		return
	threat = t
	_fill(StringName("threat%d" % t))


func _problem_text(problem: String, kind: StringName) -> String:
	match problem:
		"gold": return "The treasury holds %d gold; a %s costs %d." % [realm().treasury, kind, realm().hire_price(kind, BATTLE, CASTLE, _ranks())]
		"full": return "The army is full: %d soldiers." % BATTLE.army_cap()
		"archers": return "Archers are at most one in %d of the army." % BATTLE.archer_one_in
		"elite": return "One Elite to a battalion."
		"food": return "The stores hold %d food; a %s needs %d." % [realm().goods_of(&"food"), kind, realm().hire_food(kind, CASTLE, _ranks())]
	return "That can't be hired."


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


func _ask(op: Dictionary, done: Callable) -> void:
	op["kingdom"] = remote_kingdom
	if request.is_valid():
		request.call(op, done)
		return
	var sync := VaultSync.service()
	if sync == null:
		done.call({"ok": false, "error": "unreachable"})
	else:
		sync.request(op, done)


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
	box.custom_minimum_size = Vector2(820, 0)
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
	_header.title.text = "Marshal"
	_header.help_topic = &"battles"
	column.add_child(_header)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	column.add_child(_body)


func _line(text: String, size := 16, color := Color(0, 0, 0, 0)) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	if color.a > 0:
		l.add_theme_color_override("font_color", color)
	_body.add_child(l)
	return l


## An icon with a number beside it, in `parent`.
func _mark(parent: Control, texture: Texture2D, text: String, size := 20, color := Color(0, 0, 0, 0)) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	parent.add_child(row)
	var icon := TextureRect.new()
	icon.texture = texture
	icon.custom_minimum_size = Vector2(size + 6, size + 6)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	if color.a > 0:
		l.add_theme_color_override("font_color", color)
	row.add_child(l)


## The icon of a kind of the Kingdom's soldiers (art/icons/menu/soldier_<kind>.png, tools/lowpoly/menu_glyphs.py).
static func kind_texture(kind: StringName) -> Texture2D:
	return ItemIcons.menu_texture(StringName("soldier_%s" % kind))


## The refusal of `problem` as an icon and numbers (never a sentence): gold the treasury lacks, the army's count,
## the archers' or Elites' share.
func _chip(parent: Control, kind: StringName, problem: String) -> void:
	var state := realm()
	var red := STYLE.health.lightened(0.15)
	match problem:
		"gold":
			_mark(parent, ItemIcons.gold_texture(), "%d / %d" % [state.treasury, realm().hire_price(kind, BATTLE, CASTLE, _ranks())], 15, red)
		"food":
			_mark(parent, GoodIcons.texture(&"food"), "%d / %d" % [state.goods_of(&"food"), realm().hire_food(kind, CASTLE, _ranks())], 15, red)
		"full":
			_mark(parent, ItemIcons.menu_texture(&"kingdom"), "%d / %d" % [state.army_total(), BATTLE.army_cap()], 15, red)
		"archers", "elite":
			var after := state.army_total() + 1
			_mark(parent, kind_texture(kind), "%d / %d" % [state.army_count(kind), BATTLE.allowed_of(kind, after)], 15, red)


## Rebuilds the page and focuses the control named `focus` (a kind, "defend" or "threatN").
func _fill(focus: StringName) -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	_tiles.clear()
	_threat_buttons.clear()
	_header.show_character(sheet, account.gold)
	var state := realm()
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 40)
	_body.add_child(top)
	_mark(top, ItemIcons.gold_texture(), str(state.treasury), 22, STYLE.grace)
	_mark(top, ItemIcons.menu_texture(&"kingdom"), "%d / %d" % [state.army_total(), BATTLE.army_cap()], 22)
	# The Armourer's siege kits waiting for the next siege (Trades step 3): a shield with a bolt and the count.
	if state.siege_kits > 0:
		var kits := HBoxContainer.new()
		kits.name = "KitsMark"
		kits.add_theme_constant_override("separation", 4)
		top.add_child(kits)
		var shield := Control.new()
		shield.custom_minimum_size = Vector2(28, 28)
		shield.draw.connect(func():
			shield.draw_colored_polygon(PackedVector2Array([Vector2(4, 3), Vector2(24, 3), Vector2(24, 15), Vector2(14, 26), Vector2(4, 15)]), STYLE.iron.lightened(0.3))
			shield.draw_line(Vector2(8, 11), Vector2(20, 11), STYLE.grace, 3.0))
		kits.add_child(shield)
		var count := Label.new()
		count.text = "x%d" % state.siege_kits
		count.add_theme_font_size_override("font_size", 22)
		count.add_theme_color_override("font_color", STYLE.grace)
		kits.add_child(count)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	_body.add_child(row)
	var focus_target: Control = null
	for kind in BattleConfig.KINDS:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		row.add_child(cell)
		var problem := problem_of(kind)
		var tile := ItemTile.new(TILE)
		tile.icon_view.set_texture(kind_texture(kind))
		tile.icon_view.set_count(state.army_count(kind))
		tile.name = str(kind)
		tile.tooltip_text = "%s: %d gold" % [str(kind).capitalize(), realm().hire_price(kind, BATTLE, CASTLE, _ranks())]
		tile.modulate = Color(1, 1, 1, 0.55) if problem != "" else Color.WHITE
		tile.pressed.connect(hire.bind(kind))
		tile.focus_entered.connect(func(): _focus_line.text = "Hire a %s for %d gold" % [str(kind).capitalize(), realm().hire_price(kind, BATTLE, CASTLE, _ranks())])
		cell.add_child(tile)
		_tiles.append(tile)
		if problem == "":
			_mark(cell, ItemIcons.gold_texture(), str(realm().hire_price(kind, BATTLE, CASTLE, _ranks())), 15)
		else:
			_chip(cell, kind, problem)
		if focus == kind:
			focus_target = tile
	_focus_line = _line("", 17, STYLE.grace)
	_focus_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# The threat: one button for each, those not won yet locked.
	var threats := HBoxContainer.new()
	threats.alignment = BoxContainer.ALIGNMENT_CENTER
	threats.add_theme_constant_override("separation", 10)
	_body.add_child(threats)
	var group := ButtonGroup.new()
	for t in range(1, BATTLE.max_threat + 1):
		var b := Button.new()
		b.text = str(t)
		b.name = "threat%d" % t
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = t == threat
		b.custom_minimum_size = Vector2(58, 44)
		b.disabled = t > state.siege_open
		b.tooltip_text = "Threat %d" % t
		b.pressed.connect(pick_threat.bind(t))
		threats.add_child(b)
		_threat_buttons.append(b)
		if focus == StringName(b.name):
			focus_target = b
	var odds := HBoxContainer.new()
	odds.alignment = BoxContainer.ALIGNMENT_CENTER
	odds.add_theme_constant_override("separation", 30)
	_body.add_child(odds)
	_mark(odds, ItemIcons.rank_texture(&"grunt"), "Lv %d" % BATTLE.enemy_level(sheet.level, threat), 18)
	_mark(odds, ItemIcons.gold_texture(), "+%d" % BATTLE.spoils_of(threat), 18, STYLE.grace)
	_mark(odds, ItemIcons.menu_texture(&"kingdom"), "+%d" % BATTLE.renown_of(threat), 18, STYLE.grace)
	if message != "":
		_line(message, 16, STYLE.grace)
	_defend = Button.new()
	_defend.text = "Defend"
	_defend.icon = ItemIcons.menu_texture(&"siege_gate")
	_defend.expand_icon = false
	_defend.add_theme_constant_override("icon_max_width", 36)
	_defend.name = "defend"
	_defend.custom_minimum_size = Vector2(0, 48)
	_defend.add_theme_font_size_override("font_size", 20)
	_defend.pressed.connect(start_siege)
	_body.add_child(_defend)
	var leave := Button.new()
	leave.text = UiTheme.close_text()
	leave.custom_minimum_size = Vector2(0, 44)
	leave.add_theme_font_size_override("font_size", 19)
	leave.pressed.connect(close)
	_body.add_child(leave)
	if focus_target == null:
		focus_target = _defend
	_grab_later.call_deferred(focus_target)


func _grab_later(target: Control) -> void:
	if is_instance_valid(target) and target.is_inside_tree() and target.is_visible_in_tree():
		target.grab_focus()
