extends Control
## The realm map screen (realm map step 1, 2026-11-13), opened at the throne room's map table. A flat painted map
## (RealmMapPainter) of the 36 territories. The stick or arrows move a cursor between neighbouring territories; A (Enter,
## a tap) opens the territory's card (its picture, race, threat as skulls, gold an hour, what waits, an Attack button
## with the reason shown as a picture and one short line when it is refused); X collects every chest at once; Y (or
## Tab) shows the news; B (Backspace) closes one level; Start or Esc leaves.
##
## The screen talks to the game only through a `desk` handed to it (set `desk` before `open`):
##   realm() -> RealmState, config() -> RealmConfig, keep_level() -> int, refresh(done), collect(done(gold)),
##   begin_attack(territory, done(reason, kit)), settle_attack(won, lost, done).
## When an attack starts the screen emits `attack_started(territory, kit)` and stops: the siege scene is wired later,
## and calls `finish_attack(won, lost)` when the fight is over.
## Same interface as the castle's menus for the throne room: `open(roster, slot)`, `closed`, `remote_kingdom`,
## `account_path`.

signal closed
signal attack_started(territory: int, kit: Dictionary)

## Online, with friends (docs/design/realm.md, Friends in an attack): the room's way to start an attack, `(territory)`. When
## set, Attack asks the server to march the members at the map table, and the answer is the room changing to the siege,
## or `party_refused`. Unset: the desk begins the attack and the screen emits `attack_started` (the device, and alone).
var party_start := Callable()

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const CONFIG: RealmConfig = preload("res://data/kingdom/realm_config.tres")
const Painter := preload("res://scripts/game/realm_map_painter.gd")
const PANEL_SIZE := Vector2(1200, 690)
const CARD_WIDTH := 350.0
const NEWS_ROWS := 12
## The short line when an attack is refused, by RealmState.can_attack's reason.
const REASON_LINES := {
	"own": "Already yours.",
	"attacking": "A fight is on already.",
	"not_adjacent": "Too far: take land beside yours.",
	"limit": "Land limit reached: raise the Keep.",
}

var desk = null
var remote_kingdom := ""
var account_path := ""
## The territory under the cursor, and what is showing over the map.
var cursor := -1
var card_open := false
var news_open := false
## The last words under the map, and the reason the last attack was refused ("" when it was not).
var message := ""
var last_refusal := ""
var painter: RealmMapPainter
var _stage: Control
## The still layer of the map (sheet, sea, land, roads), drawn behind the stage and only again when the size changes.
var _ground: Control
## Set by the room: the Kingdom's name, written on the map.
var kingdom_name := "Your Kingdom"
var _life_step := -1
var _overlay: Control
var _info: Label
var _hints: MenuHints
var _chips := {}
var _collect_button: Button
var _busy := false
var _glow := 1.0
var _clock := 0.0
var _opened_frame := -1
var _attack_button: Button
var _back_button: Button


func _init() -> void:
	visible = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.build(STYLE)
	painter = Painter.new(STYLE, CONFIG)
	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.8)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = PANEL_SIZE
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)
	box.add_child(_header())
	_stage = Control.new()
	_stage.custom_minimum_size = Vector2(1100, 500)
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.focus_mode = Control.FOCUS_ALL
	_stage.set_meta("own_arrows", true)
	_stage.clip_contents = true
	_stage.draw.connect(_draw_stage)
	_stage.gui_input.connect(_stage_input)
	_stage.resized.connect(func():
		if _ground != null:
			_ground.queue_redraw()
		_stage.queue_redraw())
	box.add_child(_stage)
	_ground = Control.new()
	_ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ground.show_behind_parent = true
	_ground.draw.connect(_draw_ground)
	_stage.add_child(_ground)
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_overlay)
	_info = Label.new()
	_info.add_theme_color_override("font_color", STYLE.grace_pale)
	_info.custom_minimum_size.y = 26
	box.add_child(_info)
	_hints = MenuHints.attach(box, [])
	_hints.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_hints.offset_top = 0
	_hints.offset_bottom = 0
	_hints.custom_minimum_size.y = 22
	_hints.modulate = Color(1, 1, 1, 0.85)
	_set_hints()


func _header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var title := Label.new()
	title.text = "Realm map"
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 24)
	row.add_child(title)
	for key in ["land", "pay", "waiting"]:
		var chip := HBoxContainer.new()
		chip.add_theme_constant_override("separation", 6)
		var glyph := _Glyph.new(self, "banner" if key == "land" else ("coin" if key == "pay" else "coins"), 30.0)
		chip.add_child(glyph)
		var label := Label.new()
		label.add_theme_color_override("font_color", STYLE.grace_pale)
		chip.add_child(label)
		_chips[key] = label
		row.add_child(chip)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	_collect_button = Button.new()
	_collect_button.text = "Collect  (X)"
	_collect_button.pressed.connect(collect)
	row.add_child(_collect_button)
	var news := Button.new()
	news.text = "News  (Y)"
	news.pressed.connect(toggle_news)
	row.add_child(news)
	var leave := Button.new()
	leave.text = UiTheme.close_text()
	leave.pressed.connect(close)
	row.add_child(leave)
	return row


# ------------------------------------------------------------------ the desk
func realm() -> RealmState:
	return desk.realm()


func config() -> RealmConfig:
	return desk.config()


## Opens the map: the desk refreshes (settles the chests), then the map shows.
## The "?" opens the Glossary's part on the realm.
func help_topic_name() -> StringName:
	return &"realm"


func open(_roster = null, _slot := 0) -> void:
	if desk == null:
		return
	visible = true
	card_open = false
	news_open = false
	message = Tips.take(&"map_table")
	last_refusal = ""
	_opened_frame = Engine.get_process_frames()
	painter.kingdom_name = kingdom_name
	_ground.queue_redraw()
	if cursor < 0:
		cursor = default_cursor()
	_clear_overlay()
	_busy = true
	desk.refresh(func():
		_busy = false
		_update()
		if visible and not card_open and not news_open:
			_stage.grab_focus())
	_update()
	_stage.grab_focus()
	# The map's own opening sound in place of the window's (the window mark still keeps the button click quiet).
	var player := SoundPlayer.instance()
	if player:
		player.mark_window(Engine.get_process_frames())
	SoundPlayer.sfx(&"realm_open")


func close() -> void:
	if not visible:
		return
	_clear_overlay()
	card_open = false
	news_open = false
	visible = false
	SoundPlayer.window_closed()
	closed.emit()


## The first territory the Kingdom can attack, else one the home castle touches.
func default_cursor() -> int:
	var r := realm()
	var cfg := config()
	for id in cfg.territory_count():
		if r.can_attack(id, desk.keep_level(), cfg) == "":
			return id
	return int(cfg.home_touches[0]) if not cfg.home_touches.is_empty() else 0


# ------------------------------------------------------------------ the cursor
## The territory one step from `from` toward `dir` (a unit vector on the map): a neighbour in that direction, the
## one straightest and then nearest; when none lies that way, any territory in a narrow cone. `from` when nothing is.
static func step(cfg: RealmConfig, from: int, dir: Vector2) -> int:
	var origin := Vector2(cfg.territory(from).get("pos", Vector2i.ZERO))
	var best := from
	var best_score := -INF
	for pass_index in 2:
		var ids: Array = cfg.neighbours_of(from) if pass_index == 0 else range(cfg.territory_count())
		var need := 0.35 if pass_index == 0 else 0.7
		for n in ids:
			var id := int(n)
			if id == from:
				continue
			var d := Vector2(cfg.territory(id).get("pos", Vector2i.ZERO)) - origin
			var aim := d.normalized().dot(dir)
			if aim < need:
				continue
			var score := aim * 2.0 - d.length() / 600.0
			if score > best_score:
				best_score = score
				best = id
		if best != from:
			return best
	return from


func move_cursor(dir: Vector2) -> void:
	if cursor < 0:
		cursor = default_cursor()
	var to := step(config(), cursor, dir)
	if to != cursor:
		cursor = to
		SoundPlayer.sfx(&"realm_move")
		_update()


# ------------------------------------------------------------------ the card
## What the card of territory `id` shows.
func card_info(id: int) -> Dictionary:
	var cfg := config()
	var r := realm()
	var kind := cfg.kind_of(id)
	var why := r.can_attack(id, desk.keep_level(), cfg)
	var held := r.is_held(id)
	return {
		"id": id, "kind": kind, "kind_name": Painter.KIND_NAMES.get(kind, kind), "land": cfg.land_of(id),
		"land_name": cfg.land_of(id).capitalize(), "race": cfg.race_of(id), "threat": cfg.threat_of(id),
		"pay": cfg.pay_of(id), "held": held, "waiting": int(r.chest_gold.get(id, 0)) if held else 0,
		"cap": cfg.chest_cap(id), "attacking": r.attacking == id, "why": why, "reason_line": reason_line(why),
	}


static func reason_line(why: String) -> String:
	if why == "":
		return ""
	return REASON_LINES.get(why, "Can't attack now.")


func open_card() -> void:
	if cursor < 0 or card_open or news_open:
		return
	card_open = true
	SoundPlayer.sfx(&"ui_select")
	_build_card()
	_update()


func close_card() -> void:
	card_open = false
	news_open = false
	_clear_overlay()
	_stage.focus_mode = Control.FOCUS_ALL
	_stage.grab_focus()
	_update()


func _focus_later(button: Button) -> void:
	_grab.call_deferred(button)


func _grab(button: Button) -> void:
	if is_instance_valid(button) and button.is_inside_tree() and visible:
		button.grab_focus()


func _clear_overlay() -> void:
	for child in _overlay.get_children():
		_overlay.remove_child(child)
		child.queue_free()
	_attack_button = null
	_back_button = null
	if _stage != null:
		_stage.focus_mode = Control.FOCUS_ALL


func _card_shell() -> VBoxContainer:
	_clear_overlay()
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -CARD_WIDTH - 10.0
	panel.offset_right = -10.0
	panel.offset_top = 10.0
	panel.custom_minimum_size.x = CARD_WIDTH
	_overlay.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)
	_stage.focus_mode = Control.FOCUS_NONE
	return box


func _build_card() -> void:
	var info := card_info(cursor)
	var box := _card_shell()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.add_child(_Glyph.new(self, "kind:" + str(info.kind), 64.0, info))
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := Label.new()
	title.text = str(info.kind_name)
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 22)
	names.add_child(title)
	var race_row := HBoxContainer.new()
	race_row.add_theme_constant_override("separation", 6)
	var swatch := ColorRect.new()
	swatch.custom_minimum_size = Vector2(16, 16)
	swatch.color = painter.race_color(str(info.race))
	race_row.add_child(swatch)
	var race := Label.new()
	race.text = "%s, %s land" % [info.land_name, str(info.race).capitalize()]
	race.add_theme_font_size_override("font_size", 15)
	race_row.add_child(race)
	names.add_child(race_row)
	top.add_child(names)
	box.add_child(top)
	# Threat as skulls, and what the land pays.
	var threat := HBoxContainer.new()
	threat.add_theme_constant_override("separation", 8)
	threat.add_child(_Glyph.new(self, "skulls", 24.0, info))
	box.add_child(threat)
	var pay := HBoxContainer.new()
	pay.add_theme_constant_override("separation", 6)
	pay.add_child(_Glyph.new(self, "coin", 28.0))
	var pay_label := Label.new()
	pay_label.text = "%d gold an hour" % int(info.pay)
	pay.add_child(pay_label)
	box.add_child(pay)
	# What waits: our chest, or the race that holds the land.
	var waits := HBoxContainer.new()
	waits.add_theme_constant_override("separation", 6)
	if info.held:
		waits.add_child(_Glyph.new(self, "banner", 28.0))
		waits.add_child(_Glyph.new(self, "coins" if int(info.waiting) > 0 else "coin_none", 28.0))
		var gold := Label.new()
		gold.text = "%d / %d gold waiting" % [int(info.waiting), int(info.cap)]
		gold.add_theme_color_override("font_color", STYLE.grace_pale)
		waits.add_child(gold)
	else:
		var holder := Label.new()
		holder.text = "Held by the %ss" % str(info.race)
		waits.add_child(holder)
	box.add_child(waits)
	if info.attacking:
		var fight := HBoxContainer.new()
		fight.add_theme_constant_override("separation", 6)
		fight.add_child(_Glyph.new(self, "reason:attacking", 30.0))
		var fight_label := Label.new()
		fight_label.text = "A fight is on here."
		fight.add_child(fight_label)
		box.add_child(fight)
	_card_reason(box, str(info.why) if not info.held else "")
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	if not info.held:
		_attack_button = Button.new()
		_attack_button.text = "Attack"
		_attack_button.custom_minimum_size.y = 40
		_attack_button.pressed.connect(attack)
		buttons.add_child(_attack_button)
	_back_button = Button.new()
	_back_button.text = UiTheme.back_text()
	_back_button.custom_minimum_size.y = 40
	_back_button.pressed.connect(close_card)
	buttons.add_child(_back_button)
	box.add_child(buttons)
	_focus_later(_attack_button if _attack_button != null else _back_button)


## The refusal row: the reason as a picture and one short line (nothing when the attack may start).
func _card_reason(box: VBoxContainer, why: String) -> void:
	for child in box.get_children():
		if child.has_meta("reason_row"):
			box.remove_child(child)
			child.queue_free()
	if why == "":
		return
	var row := HBoxContainer.new()
	row.set_meta("reason_row", true)
	row.add_theme_constant_override("separation", 8)
	row.add_child(_Glyph.new(self, "reason:" + why, 36.0))
	var line := Label.new()
	line.text = reason_line(why)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size.x = CARD_WIDTH - 90.0
	line.add_theme_color_override("font_color", STYLE.grace_pale)
	row.add_child(line)
	box.add_child(row)
	# Keep the buttons last.
	for child in box.get_children():
		if child is HBoxContainer and not child.has_meta("reason_row") and child.get_child_count() > 0 and child.get_child(0) is Button:
			box.move_child(child, box.get_child_count() - 1)


## Attack the territory under the cursor: refused with its reason, or started on the desk.
func attack() -> void:
	if _busy or not card_open:
		return
	var id := cursor
	var why := realm().can_attack(id, desk.keep_level(), config())
	if why != "":
		_refuse(why)
		return
	if party_start.is_valid():
		message = "The Marshal sounds his horn..."
		SoundPlayer.sfx(&"realm_march")
		party_start.call(id)
		_update()
		return
	_busy = true
	desk.begin_attack(id, func(reason: String, kit: Dictionary):
		_busy = false
		if reason != "":
			_refuse(reason)
			return
		last_refusal = ""
		SoundPlayer.sfx(&"realm_march")
		message = "To arms: the siege begins."
		close_card()
		attack_started.emit(id, kit))


## The server did not march the party (`text` is its sentence): the card shows it as a refusal.
func party_refused(text: String) -> void:
	last_refusal = text
	message = text
	SoundPlayer.sfx(&"ui_error")
	_update()


func _refuse(why: String) -> void:
	last_refusal = why
	message = reason_line(why)
	SoundPlayer.sfx(&"ui_error")
	if card_open and _attack_button != null and _attack_button.get_parent() != null:
		var box := _attack_button.get_parent().get_parent() as VBoxContainer
		if box != null:
			_card_reason(box, why)
	_update()


## The siege is over (the later siege scene calls this): the desk settles it and the map refreshes.
func finish_attack(won: bool, lost: Dictionary) -> void:
	desk.settle_attack(won, lost, func(_paid = null):
		desk.refresh(func():
			message = "The land is yours." if won else "The attack failed."
			_update()))


# ------------------------------------------------------------------ collect and news
func collect() -> void:
	if _busy:
		return
	if realm().held_count() == 0:
		message = "You hold no land yet."
		SoundPlayer.sfx(&"ui_error")
		_update()
		return
	_busy = true
	desk.collect(func(gold: int):
		_busy = false
		message = "%d gold to the treasury." % gold if gold > 0 else "Nothing waits yet."
		SoundPlayer.sfx(&"realm_collect" if gold > 0 else &"ui_error")
		_update())


func toggle_news() -> void:
	if news_open:
		close_card()
		return
	if card_open:
		return
	news_open = true
	_build_news()
	_update()


func _build_news() -> void:
	var box := _card_shell()
	var title := Label.new()
	title.text = "News"
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_font_size_override("font_size", 22)
	box.add_child(title)
	var news := realm().news
	if news.is_empty():
		var none := Label.new()
		none.text = "Nothing yet."
		box.add_child(none)
	for i in mini(news.size(), NEWS_ROWS):
		var e: Dictionary = news[news.size() - 1 - i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var id := int(e.get("territory", -1))
		match str(e.get("kind", "")):
			"taken":
				row.add_child(_Glyph.new(self, "banner", 28.0))
			"lost":
				row.add_child(_Glyph.new(self, "reason:attacking", 28.0))
			_:
				row.add_child(_Glyph.new(self, "coins", 28.0))
		if id >= 0:
			row.add_child(_Glyph.new(self, "kind:" + config().kind_of(id), 28.0, card_info(id)))
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 15)
		label.text = news_line(e)
		row.add_child(label)
		box.add_child(row)
	_back_button = Button.new()
	_back_button.text = UiTheme.back_text()
	_back_button.custom_minimum_size.y = 40
	_back_button.pressed.connect(close_card)
	box.add_child(_back_button)
	_focus_later(_back_button)


func news_line(e: Dictionary) -> String:
	var id := int(e.get("territory", -1))
	var where := "%s, %s" % [Painter.KIND_NAMES.get(config().kind_of(id), ""), config().land_of(id).capitalize()] if id >= 0 else ""
	match str(e.get("kind", "")):
		"taken":
			return "Taken: %s" % where
		"lost":
			return "Lost: %s" % where
		"collected":
			return "+%d gold" % int(e.get("gold", 0))
	return where


# ------------------------------------------------------------------ input
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		if not event.pressed or event.echo:
			return
		match event.physical_keycode:
			KEY_ESCAPE:
				_handled()
				close()
				return
			KEY_BACKSPACE:
				_handled()
				_back()
				return
			KEY_X:
				_handled()
				collect()
				return
			KEY_Y, KEY_TAB:
				_handled()
				toggle_news()
				return
	elif event is InputEventJoypadButton:
		if not event.pressed:
			return
		match event.button_index:
			JOY_BUTTON_START:
				_handled()
				close()
				return
			JOY_BUTTON_B:
				_handled()
				_back()
				return
			JOY_BUTTON_X:
				_handled()
				collect()
				return
			JOY_BUTTON_Y:
				_handled()
				toggle_news()
				return
	if card_open or news_open:
		return
	if _stage.focus_mode == Control.FOCUS_NONE:
		return
	var dir := MenuNav.direction_of(event)
	if dir != "" and (event is InputEventKey or event is InputEventJoypadButton or event is InputEventAction):
		if get_viewport().gui_get_focus_owner() != _stage:
			_stage.grab_focus()
		_handled()
		move_cursor(_vector_of(dir))
		return
	if event.is_action_pressed("ui_accept") and Engine.get_process_frames() != _opened_frame:
		if get_viewport().gui_get_focus_owner() == _stage:
			_handled()
			open_card()


func _handled() -> void:
	if is_inside_tree():
		get_viewport().set_input_as_handled()


static func _vector_of(dir: String) -> Vector2:
	match dir:
		"ui_left":
			return Vector2.LEFT
		"ui_right":
			return Vector2.RIGHT
		"ui_up":
			return Vector2.UP
	return Vector2.DOWN


## B: one level up (the card or the news to the map); on the map itself nothing.
func _back() -> void:
	if card_open or news_open:
		close_card()
		SoundPlayer.sfx(&"ui_back")


func _stage_input(event: InputEvent) -> void:
	if card_open or news_open:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tap(event.position)


## A tap or click on the map: the territory under the finger gets the cursor and its card.
func tap(at: Vector2) -> void:
	painter.fit(Rect2(Vector2.ZERO, _stage.size))
	var id := painter.spot_at(at)
	if id < 0:
		return
	cursor = id
	open_card()


# ------------------------------------------------------------------ drawing
func _process(delta: float) -> void:
	if not visible:
		return
	painter.animated = Painter.life_allowed()
	if not painter.animated:
		return
	_clock += delta
	var g := 0.5 + 0.5 * sin(_clock * 2.4)
	# The small life moves in steps (RealmMapPainter.LIFE_HZ): the map is drawn again only when a step passes.
	var step := int(_clock * RealmMapPainter.LIFE_HZ)
	if step != _life_step or absf(g - _glow) > 0.12:
		_life_step = step
		_glow = g
		painter.time = _clock
		_stage.queue_redraw()


func _update() -> void:
	if _stage == null or desk == null:
		return
	var r := realm()
	var cfg := config()
	var keep: int = desk.keep_level()
	(_chips.land as Label).text = "%d / %d" % [r.held_count(), cfg.land_limit(keep)]
	(_chips.pay as Label).text = "%d an hour" % r.pay_per_hour(cfg)
	(_chips.waiting as Label).text = "%d waiting" % r.waiting()
	_collect_button.disabled = false
	_info.text = message
	_set_hints()
	_stage.queue_redraw()
	for chip in _chips.values():
		chip.get_parent().get_child(0).queue_redraw()


func _set_hints() -> void:
	if _hints == null:
		return
	if card_open:
		_hints.set_items([MenuHints.SELECT, MenuHints.BACK])
	elif news_open:
		_hints.set_items([MenuHints.BACK])
	else:
		_hints.set_items([MenuHints.MOVE, Item_OPEN, Item_COLLECT, Item_NEWS, MenuHints.MENU])


static var Item_OPEN := MenuHints.Item.new("Card", "A", "Enter", "Tap")
static var Item_COLLECT := MenuHints.Item.new("Collect", "X", "X")
static var Item_NEWS := MenuHints.Item.new("News", "Y", "Tab")


func _draw_stage() -> void:
	if desk == null:
		return
	painter.fit(Rect2(Vector2.ZERO, _stage.size))
	painter.animated = Painter.life_allowed()
	var glow := _glow if painter.animated else 1.0
	painter.draw_marks(_stage, realm(), desk.keep_level(), cursor if not news_open else -1, glow)


func _draw_ground() -> void:
	painter.fit(Rect2(Vector2.ZERO, _stage.size))
	painter.draw_ground(_ground)


## A small picture for the header, the card and the news: drawn by the map's painter.
class _Glyph extends Control:
	var screen
	var what := ""
	var info := {}

	func _init(owner_screen, picture: String, size: float, details := {}) -> void:
		screen = owner_screen
		what = picture
		info = details
		custom_minimum_size = Vector2(size, size) if picture != "skulls" else Vector2(5.0 * (size + 3.0), size)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var p: RealmMapPainter = screen.painter
		if p == null:
			return
		var s := minf(size.x, size.y)
		var c := Vector2(s, s) / 2.0
		var u := s / 62.0
		if what.begins_with("kind:"):
			draw_circle(c, s * 0.48, p.style.realm_parchment.lightened(0.15))
			draw_arc(c, s * 0.48, 0.0, TAU, 24, p.style.banner if info.get("held", false) else p.style.realm_line, 2.0)
			p.draw_kind(self, what.substr(5), c + Vector2(0, 2) * u, u * 0.95, str(info.get("land", "")))
		elif what.begins_with("reason:"):
			p.draw_reason(self, what.substr(7), c, s)
		else:
			match what:
				"banner":
					p.draw_banner(self, c + Vector2(-4, 4) * u * 2.0, u * 2.3)
				"coin":
					p.draw_coins(self, c + Vector2(0, 4) * u, u * 2.3, 1)
				"coin_none":
					p.draw_coins(self, c + Vector2(0, 4) * u, u * 2.3, 1)
				"coins":
					p.draw_coins(self, c + Vector2(0, 10) * u, u * 2.3, 3)
				"skulls":
					p.draw_skulls(self, Vector2.ZERO, int(info.get("threat", 1)), 5, s)
