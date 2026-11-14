extends Control
## The realm map screen (realm map step 1, 2026-11-13), opened at the throne room's map table. A flat painted map
## (RealmMapPainter) of the 36 territories. The stick or arrows move a cursor between neighbouring territories; A (Enter,
## a tap) opens the territory's card (its picture, race, threat as skulls, gold an hour, what waits, an Attack button
## with the reason shown as a picture and one short line when it is refused); X collects every chest at once; Y (or
## Tab) shows the news; B (Backspace) closes one level; Start or Esc leaves.
##
## The screen talks to the game only through a `desk` handed to it (set `desk` before `open`):
##   realm() -> RealmState, config() -> RealmConfig, keep_level() -> int, refresh(done), collect(done(gold)),
##   begin_attack(territory, done(reason, kit)), settle_attack(won, lost, done), and for step 2 (managing land):
##   upgrade(territory, track, done(reason)), govern(territory, code, done(reason)), ungovern(territory, done(reason)),
##   begin_defence(done(reason, kit)), settle_defence(won, lost, done), sworn_fighters() -> [{code, name, level}],
##   stores() -> {gold, food, timber, stone}, raid() -> the raid in the air ({} for none). A desk may also give `now_seconds()`
##   (seconds; the system clock when it has none).
## When an attack starts the screen emits `attack_started(territory, kit)` and stops: the siege scene is wired later,
## and calls `finish_attack(won, lost)` when the fight is over. A defence is the same: `defence_started(kit)` and
## `finish_defence(won, lost)`.
##
## Step 2 (2026-11-14): the card of held land has the Hold ring, three tracks (Yield, Fort, Garrison) with an Upgrade
## button each, the governor's seat and picker, and the defence against the raid's strength; the map's marks show the
## Hold, forts, governors, affordable upgrades and the raid with its countdown; the Steward at the foot of the map names
## the one best thing to do (RealmAdvice) and RB or Q (or its button) does it.
## Same interface as the castle's menus for the throne room: `open(roster, slot)`, `closed`, `remote_kingdom`,
## `account_path`.

signal closed
signal attack_started(territory: int, kit: Dictionary)

## What an upgrade sounds like: the castle's build stings by what the track is made of.
const UPGRADE_SOUNDS := {"yield": &"castle_build_wood", "fort": &"castle_build_stone", "garrison": &"castle_build_iron"}
## The announced_at of the last raid whose horn this screen played.
var _raid_heard := -1
signal defence_started(kit: Dictionary)

## Online, with friends (docs/design/realm.md, Friends in an attack): the room's way to start an attack, `(territory)`. When
## set, Attack asks the server to march the members at the map table, and the answer is the room changing to the siege,
## or `party_refused`. Unset: the desk begins the attack and the screen emits `attack_started` (the device, and alone).
var party_start := Callable()
## The same for the defence of the raid in the air (`func()`); empty: the desk begins it and `defence_started` is emitted.
var party_defend := Callable()

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const CONFIG: RealmConfig = preload("res://data/kingdom/realm_config.tres")
const Painter := preload("res://scripts/game/realm_map_painter.gd")
const PANEL_SIZE := Vector2(1200, 712)
const CARD_WIDTH := 380.0
## The card of held land is wider: a track's gain and price share a line.
const HELD_CARD_WIDTH := 430.0
const NEWS_ROWS := 10
## The short line when an upgrade is refused, by RealmAdvice.upgrade_reason / the desk's reason.
const UPGRADE_LINES := {
	"not_held": "That land is not yours.",
	"track": "No such track.",
	"max": "Fully built.",
	"keep": "Raise the Keep to build higher.",
	"gold": "Not enough gold.",
	"goods": "Not enough goods.",
}
const GOVERN_LINES := {
	"not_held": "That land is not yours.",
	"not_sworn": "That fighter is not sworn in.",
	"taken": "The seat is taken.",
	"busy": "That fighter governs another land.",
	"none": "Nobody governs here.",
	"not_yours": "Only the member who posted the governor can send them home.",
}
const DEFENCE_LINES := {
	"none": "No raid to ride out to.",
	"begun": "The defence has begun already.",
	"landed": "The raid has landed.",
}
const TRACK_NAMES := {"yield": "Yield", "fort": "Fort", "garrison": "Garrison"}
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
## The governor picker is showing on the card.
var picker_open := false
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
var _defend_button: Button
var _gov_button: Button
var _upgrade_buttons := {}
var _stores := {}
var _advice := {}
var _advice_label: Label
var _advice_button: Button
var _goods_box: HBoxContainer
var _raid_chip: HBoxContainer
var _raid_label: Label
var _defend_top: Button
var _tick := 0.0
var _strip: HBoxContainer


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
		margin.add_theme_constant_override("margin_" + side, 10)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	margin.add_child(box)
	box.add_child(_header())
	_stage = Control.new()
	_stage.custom_minimum_size = Vector2(1100, 420)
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
	box.add_child(_steward_row())
	_info = Label.new()
	_info.add_theme_color_override("font_color", STYLE.grace_pale)
	_info.custom_minimum_size.y = 26
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.max_lines_visible = 2
	_info.custom_minimum_size.x = 100
	box.add_child(_info)
	_hints = MenuHints.attach(box, [])
	_hints.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_hints.offset_top = 0
	_hints.offset_bottom = 0
	_hints.custom_minimum_size.y = 22
	_hints.modulate = Color(1, 1, 1, 0.85)
	_set_hints()


func _header() -> Control:
	# Returns the whole bar (two lines).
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
	# The second line of the bar: the goods the Yields make in a day, and the raid in the air with its Defend button.
	_strip = HBoxContainer.new()
	_strip.add_theme_constant_override("separation", 14)
	_strip.visible = false
	_goods_box = HBoxContainer.new()
	_goods_box.add_theme_constant_override("separation", 6)
	_strip.add_child(_goods_box)
	_raid_chip = HBoxContainer.new()
	_raid_chip.add_theme_constant_override("separation", 6)
	_raid_chip.add_child(_Glyph.new(self, "raid", 30.0))
	_raid_label = Label.new()
	_raid_label.add_theme_color_override("font_color", STYLE.telegraph.lightened(0.35))
	_raid_chip.add_child(_raid_label)
	_raid_chip.visible = false
	_strip.add_child(_raid_chip)
	_defend_top = Button.new()
	_defend_top.text = "Defend"
	_defend_top.custom_minimum_size.y = 34
	_defend_top.visible = false
	_defend_top.pressed.connect(defend_raid)
	_strip.add_child(_defend_top)
	var bar := VBoxContainer.new()
	bar.add_theme_constant_override("separation", 4)
	bar.add_child(row)
	bar.add_child(_strip)
	return bar


## The Steward's line and button at the foot of the map.
func _steward_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(_Glyph.new(self, "steward", 34.0))
	_advice_label = Label.new()
	_advice_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_advice_label.clip_text = true
	_advice_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_advice_label.add_theme_color_override("font_color", STYLE.grace_pale)
	row.add_child(_advice_label)
	_advice_button = Button.new()
	_advice_button.custom_minimum_size = Vector2(150, 38)
	_advice_button.pressed.connect(steward)
	row.add_child(_advice_button)
	return row


# ------------------------------------------------------------------ the desk
func realm() -> RealmState:
	return desk.realm()


func config() -> RealmConfig:
	return desk.config()


## The desk's clock in seconds (its own when it has one, else the system's).
func _now() -> int:
	if desk != null and desk.has_method("now_seconds"):
		return int(desk.now_seconds())
	return int(Time.get_unix_time_from_system())


func _raid() -> Dictionary:
	return desk.raid() if desk != null and desk.has_method("raid") else {}


func _stores_now() -> Dictionary:
	return desk.stores() if desk != null and desk.has_method("stores") else {}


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
	picker_open = false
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
	picker_open = false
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
		"hold": r.hold_of(id), "defence": r.defence_of(id, cfg), "strength": cfg.strength_of(cfg.threat_of(id)),
		"raided": held and not r.raid.is_empty() and int(r.raid.territory) == id,
	}


static func reason_line(why: String) -> String:
	if why == "":
		return ""
	return REASON_LINES.get(why, "Can't attack now.")


func open_card() -> void:
	if cursor < 0 or card_open or news_open:
		return
	picker_open = false
	card_open = true
	SoundPlayer.sfx(&"ui_select")
	_build_card()
	_update()


func close_card() -> void:
	card_open = false
	news_open = false
	picker_open = false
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
	_defend_button = null
	_gov_button = null
	_upgrade_buttons = {}
	if _stage != null:
		_stage.focus_mode = Control.FOCUS_ALL


func _card_shell(tall := false) -> VBoxContainer:
	_clear_overlay()
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -CARD_WIDTH - 10.0
	panel.offset_right = -10.0
	panel.offset_top = 6.0
	panel.custom_minimum_size.x = CARD_WIDTH
	if tall:
		# Held land: as tall as the map, the card scrolls when the stage is short (a phone).
		panel.offset_left = -HELD_CARD_WIDTH - 10.0
		panel.custom_minimum_size.x = HELD_CARD_WIDTH
		panel.anchor_bottom = 1.0
		panel.offset_bottom = -6.0
	_overlay.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8 if tall else 12)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	if tall:
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.follow_focus = true
		margin.add_child(scroll)
		var pad := MarginContainer.new()
		pad.add_theme_constant_override("margin_right", 14)
		pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(pad)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pad.add_child(box)
		box.add_theme_constant_override("separation", 4)
		_stage.focus_mode = Control.FOCUS_NONE
		return box
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)
	_stage.focus_mode = Control.FOCUS_NONE
	return box


func _build_card(focus := "") -> void:
	var info := card_info(cursor)
	if info.held:
		_build_held_card(info, focus)
		return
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



# ------------------------------------------------------------------ the card of held land (step 2)
func _label(text: String, size := 16, color := Color(0, 0, 0, 0)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	if color.a > 0.0:
		l.add_theme_color_override("font_color", color)
	return l


func _row(sep := 8) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", sep)
	return r


func _build_held_card(info: Dictionary, focus := "") -> void:
	var r := realm()
	var cfg := config()
	var id: int = info.id
	var box := _card_shell(true)
	_stores = _stores_now()
	# Name, land and the Hold ring.
	var top := _row(10)
	top.add_child(_Glyph.new(self, "kind:" + str(info.kind), 48.0, info))
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := _label(str(info.kind_name), 21)
	title.theme_type_variation = &"TitleLabel"
	names.add_child(title)
	var race_row := _row(6)
	var swatch := ColorRect.new()
	swatch.custom_minimum_size = Vector2(14, 14)
	swatch.color = painter.race_color(str(info.race))
	race_row.add_child(swatch)
	race_row.add_child(_label("%s land" % info.land_name, 14))
	names.add_child(race_row)
	top.add_child(names)
	var hold_box := VBoxContainer.new()
	hold_box.add_child(_Glyph.new(self, "hold", 50.0, info))
	hold_box.tooltip_text = "Hold: land is lost only if it reaches 0."
	top.add_child(hold_box)
	box.add_child(top)
	# What it makes: gold an hour, goods an hour, what waits.
	var makes := _row(6)
	makes.add_child(_Glyph.new(self, "coin", 24.0))
	makes.add_child(_label("%d an hour" % r.pay_at(id, cfg), 15))
	var made := cfg.yield_goods(id, r.track_level(id, "yield"))
	for good in made:
		makes.add_child(_Glyph.new(self, "good:" + str(good), 22.0))
		makes.add_child(_label("+%d" % int(made[good]), 15))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	makes.add_child(spacer)
	makes.add_child(_Glyph.new(self, "coins" if int(info.waiting) > 0 else "coin_none", 24.0))
	makes.add_child(_label("%d / %d" % [int(info.waiting), int(info.cap)], 15, STYLE.grace_pale))
	box.add_child(makes)
	# The defence against the raid it must meet.
	var def_row := _row(8)
	def_row.add_child(_Glyph.new(self, "defence", 26.0, {"defence": info.defence, "strength": info.strength, "w": 200.0}))
	var holds_itself: bool = int(info.defence) >= int(info.strength)
	var def_text := "Holds itself" if holds_itself else "%d of %d" % [int(info.defence), int(info.strength)]
	if not holds_itself and not r.is_border(id, cfg):
		def_text = "Inner land: never raided"
	elif holds_itself and not r.is_border(id, cfg):
		def_text = "Inner land: never raided"
	var def_label := _label(def_text, 14, STYLE.grace_pale)
	def_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	def_row.add_child(def_label)
	box.add_child(def_row)
	if info.raided:
		var raid := _raid()
		var warn := _row(6)
		warn.add_child(_Glyph.new(self, "raid", 28.0))
		var left := int(raid.get("lands_at", 0)) - _now()
		var warn_text := "A raid lands in %s." % RealmAdvice.time_text(left) if int(raid.get("begun_at", -1)) < 0 else "The defence is on."
		warn.add_child(_label(warn_text, 15, STYLE.telegraph.lightened(0.4)))
		box.add_child(warn)
	# The three tracks.
	for track in RealmState.TRACKS:
		_track_row(box, id, str(track))
	# The governor.
	_governor_row(box, id)
	# Buttons.
	var buttons := _row(8)
	if info.raided and RealmAdvice.raid_open(_raid(), _now()):
		_defend_button = Button.new()
		_defend_button.text = "Defend"
		_defend_button.custom_minimum_size.y = 36
		_defend_button.pressed.connect(defend_raid)
		buttons.add_child(_defend_button)
	_back_button = Button.new()
	_back_button.text = UiTheme.back_text()
	_back_button.custom_minimum_size.y = 36
	_back_button.pressed.connect(close_card)
	buttons.add_child(_back_button)
	box.add_child(buttons)
	var want: Button = null
	if focus.begins_with("track:"):
		want = _upgrade_buttons.get(focus.substr(6), null)
	elif focus == "governor":
		want = _gov_button
	if want == null:
		want = _defend_button
	if want == null:
		for track in RealmState.TRACKS:
			if RealmAdvice.upgrade_reason(r, cfg, desk.keep_level(), _stores, id, str(track)) == "":
				want = _upgrade_buttons.get(str(track), null)
				break
	_focus_later(want if want != null else _back_button)


## One track: its picture, name and five pips, what the next level gives, the Upgrade button, and the price (dimmed,
## with the reason, when it cannot be bought).
func _track_row(box: VBoxContainer, id: int, track: String) -> void:
	var r := realm()
	var cfg := config()
	var level := r.track_level(id, track)
	var why := RealmAdvice.upgrade_reason(r, cfg, desk.keep_level(), _stores, id, track)
	var maxed := level >= cfg.max_track_level
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	var line := _row(8)
	line.add_child(_Glyph.new(self, "track:" + track, 32.0))
	var name_row := _row(8)
	name_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(_label(str(TRACK_NAMES[track]), 15))
	name_row.add_child(_Glyph.new(self, "pips", 13.0, {"level": level, "of": cfg.max_track_level, "pip": 13.0}))
	line.add_child(name_row)
	var button := Button.new()
	button.text = "Max" if maxed else "Upgrade"
	button.custom_minimum_size = Vector2(88, 32)
	button.modulate = Color(1, 1, 1, 0.6) if why != "" else Color.WHITE
	button.pressed.connect(upgrade.bind(id, track))
	line.add_child(button)
	_upgrade_buttons[track] = button
	row.add_child(line)
	# What the next level gives, and its price: dimmed, the short good in red and the reason's picture, when it cannot be bought.
	var info := _row(6)
	var gives := _label("Fully built" if maxed else _gives_line(id, track), 13, STYLE.grace_pale)
	gives.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gives.clip_text = true
	info.add_child(gives)
	if not maxed:
		var cost := cfg.track_cost(track, level + 1)
		var short := {}
		if why == "gold" or why == "goods":
			for good in ["gold", "food", "timber", "stone"]:
				if int(cost.get(good, 0)) > int(_stores.get(good, 0)):
					short[good] = true
		for good in ["gold", "food", "timber", "stone"]:
			if int(cost.get(good, 0)) <= 0:
				continue
			info.add_child(_Glyph.new(self, "coin" if good == "gold" else "good:" + good, 20.0))
			info.add_child(_label(str(int(cost[good])), 13, STYLE.telegraph.lightened(0.4) if short.has(good) else STYLE.bone))
		if why != "":
			var mark := _Glyph.new(self, "reason:" + ("short" if why in ["gold", "goods"] else why), 22.0)
			mark.tooltip_text = _price_reason(why, id, track)
			info.add_child(mark)
			info.modulate = Color(1, 1, 1, 0.72)
	row.add_child(info)
	box.add_child(row)


func _gives_line(id: int, track: String) -> String:
	var g := RealmAdvice.gives(realm(), config(), id, track)
	var parts: Array[String] = []
	if g.has("gold"):
		parts.append("+%d gold an hour" % int(g.gold))
	for good in g.get("goods", {}):
		parts.append("+%d %s" % [int(g.goods[good]), good])
	if g.has("soldiers"):
		parts.append("+%d soldiers" % int(g.soldiers))
	if g.has("defence") and track == "fort":
		parts.append("+%d defence" % int(g.defence))
	elif g.has("defence"):
		parts.append("%d defence" % int(g.defence))
	return ", ".join(parts)


## The short line for an upgrade that cannot be bought.
func _upgrade_line(why: String, id: int, track: String) -> String:
	if why == "goods":
		var good := RealmAdvice.short_good(realm(), config(), _stores, id, track)
		return "Short of %s." % good if good != "" else UPGRADE_LINES.goods
	if why == "keep":
		return "Keep level %d needed." % (realm().track_level(id, track) + 1)
	return UPGRADE_LINES.get(why, "Can't upgrade now.")


## The same, shortest, for the price row of the card.
func _price_reason(why: String, id: int, track: String) -> String:
	match why:
		"gold":
			return "Need gold"
		"goods":
			var good := RealmAdvice.short_good(realm(), config(), _stores, id, track)
			return "Need %s" % good if good != "" else "Need goods"
		"keep":
			return "Keep %d needed" % (realm().track_level(id, track) + 1)
	return _upgrade_line(why, id, track)


func _governor_row(box: VBoxContainer, id: int) -> void:
	var gov := realm().governor_of(id)
	var row := _row(10)
	if gov.is_empty():
		row.add_child(_Glyph.new(self, "seat", 36.0))
	else:
		row.add_child(_Glyph.new(self, "portrait", 36.0, {"code": str(gov.get("code", ""))}))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	text.add_child(_label("Governor", 13, STYLE.grace_pale))
	var who := KingdomState.code_name(str(gov.get("code", ""))) if not gov.is_empty() else ""
	text.add_child(_label(who if who != "" else ("Governs" if not gov.is_empty() else "Empty seat"), 16))
	row.add_child(text)
	_gov_button = Button.new()
	_gov_button.text = "Send home" if not gov.is_empty() else "Station"
	_gov_button.custom_minimum_size = Vector2(110, 34)
	_gov_button.pressed.connect(ungovern.bind(id) if not gov.is_empty() else open_picker.bind(id))
	row.add_child(_gov_button)
	box.add_child(row)


## The territory a sworn fighter (by code) governs, -1 for none.
func _governs(code: String) -> int:
	var name := KingdomState.code_name(code)
	for t in realm().governors:
		var g: Dictionary = realm().governors[t]
		if str(g.code) == code or (name != "" and KingdomState.code_name(str(g.code)) == name):
			return int(t)
	return -1


func open_picker(id: int) -> void:
	if _busy or not card_open:
		return
	picker_open = true
	SoundPlayer.sfx(&"ui_select")
	_build_picker(id)
	_update()


func _build_picker(id: int) -> void:
	var box := _card_shell(true)
	var title := _label("Station a governor", 20)
	title.theme_type_variation = &"TitleLabel"
	box.add_child(title)
	var cfg := config()
	var head := _row(8)
	head.add_child(_Glyph.new(self, "kind:" + cfg.kind_of(id), 36.0, card_info(id)))
	head.add_child(_label("%s, %s" % [Painter.KIND_NAMES.get(cfg.kind_of(id), ""), cfg.land_of(id).capitalize()], 15))
	box.add_child(head)
	var fighters: Array = desk.sworn_fighters() if desk.has_method("sworn_fighters") else []
	var first: Button = null
	if fighters.is_empty():
		var none := _label("No fighter is sworn in. Swear one in at the roll in the throne room.", 14, STYLE.grace_pale)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.custom_minimum_size.x = HELD_CARD_WIDTH - 40.0
		box.add_child(none)
	for f in fighters:
		var code := str(f.get("code", ""))
		var elsewhere := _governs(code)
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 46
		b.text = "%s   Lv %d" % [str(f.get("name", "")), int(f.get("level", 1))]
		for state in ["normal", "hover", "pressed", "focus"]:
			var sb := b.get_theme_stylebox(state).duplicate() as StyleBox
			if sb != null:
				sb.content_margin_left = 54.0
				b.add_theme_stylebox_override(state, sb)
		var portrait := _Glyph.new(self, "portrait", 36.0, {"code": code})
		portrait.position = Vector2(10, 5)
		b.add_child(portrait)
		if elsewhere >= 0 and elsewhere != id:
			var mark := _Glyph.new(self, "kind:" + cfg.kind_of(elsewhere), 30.0, {"held": true, "land": cfg.land_of(elsewhere)})
			mark.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
			mark.position = Vector2(HELD_CARD_WIDTH - 24.0 - 30.0 - 14.0, 8)
			b.add_child(mark)
			b.modulate = Color(1, 1, 1, 0.7)
			b.tooltip_text = "Governs %s" % RealmAdvice.where(cfg, elsewhere)
		b.pressed.connect(station.bind(id, code))
		box.add_child(b)
		if first == null:
			first = b
	_back_button = Button.new()
	_back_button.text = UiTheme.back_text()
	_back_button.custom_minimum_size.y = 40
	_back_button.pressed.connect(_back)
	box.add_child(_back_button)
	_focus_later(first if first != null else _back_button)


## Station the sworn fighter `code` at `id`.
func station(id: int, code: String) -> void:
	if _busy:
		return
	var elsewhere := _governs(code)
	if elsewhere >= 0 and elsewhere != id:
		message = "%s governs %s." % [KingdomState.code_name(code), RealmAdvice.where(config(), elsewhere)]
		SoundPlayer.sfx(&"ui_error")
		_update()
		return
	_busy = true
	desk.govern(id, code, func(reason: String):
		_busy = false
		if reason != "":
			message = GOVERN_LINES.get(reason, "Can't station them now.")
			SoundPlayer.sfx(&"ui_error")
			_update()
			return
		message = "%s governs %s." % [KingdomState.code_name(code), RealmAdvice.where(config(), id)]
		SoundPlayer.sfx(&"ui_select")
		picker_open = false
		_rebuild("governor")
		_update())


func ungovern(id: int) -> void:
	if _busy:
		return
	_busy = true
	desk.ungovern(id, func(reason: String):
		_busy = false
		if reason != "":
			message = GOVERN_LINES.get(reason, "Can't send them home now.")
			SoundPlayer.sfx(&"ui_error")
			_update()
			return
		message = "The governor goes home."
		SoundPlayer.sfx(&"ui_back")
		_rebuild("governor")
		_update())


## Builds the card again (after a purchase), keeping the focus on `focus` ("track:<name>" or "governor").
func _rebuild(focus := "") -> void:
	if card_open and cursor >= 0:
		_build_card(focus)


## Buys the next level of `track` at territory `id`.
func upgrade(id: int, track: String) -> void:
	if _busy:
		return
	_stores = _stores_now()
	var why := RealmAdvice.upgrade_reason(realm(), config(), desk.keep_level(), _stores, id, track)
	if why != "":
		_refuse_upgrade(why, id, track)
		return
	_busy = true
	desk.upgrade(id, track, func(reason: String):
		_busy = false
		if reason != "":
			_refuse_upgrade(reason, id, track)
			return
		message = "%s raised to %d at %s." % [TRACK_NAMES.get(track, track), realm().track_level(id, track), RealmAdvice.where(config(), id)]
		SoundPlayer.sfx(UPGRADE_SOUNDS.get(track, &"ui_select"))
		_rebuild("track:" + track)
		_update())


func _refuse_upgrade(why: String, id: int, track: String) -> void:
	message = _upgrade_line(why, id, track) if why != "gold" and why != "goods" else _need_line(why, id, track)
	SoundPlayer.sfx(&"ui_error")
	_update()


## "Not enough gold." / "Not enough timber." in full.
func _need_line(why: String, id: int, track: String) -> String:
	if why == "gold":
		return UPGRADE_LINES.gold
	var good := RealmAdvice.short_good(realm(), config(), _stores, id, track)
	return "Not enough %s." % good if good != "" else UPGRADE_LINES.goods


# ------------------------------------------------------------------ defend and the Steward
## Ride out to the raid in the air: the desk locks it and the screen emits `defence_started(kit)` and stops (the
## siege is wired later, like attack_started).
func defend_raid() -> void:
	if _busy:
		return
	if not RealmAdvice.raid_open(_raid(), _now()):
		message = DEFENCE_LINES.none
		SoundPlayer.sfx(&"ui_error")
		_update()
		return
	# Online in the hall: whoever stands round the table rides out together, through the Kingdom's server.
	if party_defend.is_valid():
		SoundPlayer.sfx(&"realm_march")
		message = "To the walls: the defence begins."
		close_card()
		_update()
		party_defend.call()
		return
	_busy = true
	desk.begin_defence(func(reason: String, kit: Dictionary):
		_busy = false
		if reason != "":
			message = DEFENCE_LINES.get(reason, "Can't ride out now.")
			SoundPlayer.sfx(&"ui_error")
			_update()
			return
		SoundPlayer.sfx(&"realm_march")
		message = "To the walls: the defence begins."
		close_card()
		defence_started.emit(kit))


## The defence is over (the later siege scene calls this): the desk settles it and the map refreshes.
func finish_defence(won: bool, lost: Dictionary) -> void:
	if won:
		SoundPlayer.sfx(&"realm_beaten")
	desk.settle_defence(won, lost, func(_paid = null):
		desk.refresh(func():
			message = "The raid is beaten." if won else "The raid was lost."
			_update()))


## The Steward's button: collects, buys the upgrade, or opens the card where the thing is done.
func steward() -> void:
	if _busy or card_open or news_open:
		return
	var a := _advice
	match str(a.get("kind", "none")):
		"collect":
			collect()
		"yield", "fort", "garrison":
			upgrade(int(a.territory), str(a.track))
		"defend", "save", "attack":
			cursor = int(a.territory)
			open_card()
		_:
			message = "The Steward has nothing to add."
			_update()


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
			"raid", "beaten", "lost_raid", "land_lost", "upgraded":
				row.add_child(_Glyph.new(self, "news:" + str(e.kind), 28.0))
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
		"raid":
			return "Raid on %s" % where
		"beaten":
			return "Raid beaten: %s" % where
		"lost_raid":
			return "Raid lost: %s, %d gold carried off" % [where, int(e.get("gold", 0))]
		"land_lost":
			return "Land lost: %s" % where
		"called_off":
			return "Raid called off: %s" % where
		"upgraded":
			return "%s %d: %s" % [TRACK_NAMES.get(str(e.get("track", "")), "Upgrade"), int(e.get("n", 0)), where]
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
			KEY_Q:
				_handled()
				steward()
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
			JOY_BUTTON_RIGHT_SHOULDER:
				_handled()
				steward()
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
	if picker_open:
		picker_open = false
		_rebuild("governor")
		_update()
		SoundPlayer.sfx(&"ui_back")
	elif card_open or news_open:
		close_card()
		SoundPlayer.sfx(&"ui_back")


func _stage_input(event: InputEvent) -> void:
	if card_open or news_open:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tap(event.position)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		hover(event.position)


## The pointer over the map: the territory under it gets the cursor, as a step of the pad would give it.
func hover(at: Vector2) -> void:
	painter.fit(Rect2(Vector2.ZERO, _stage.size))
	var id := painter.spot_at(at)
	if id >= 0 and id != cursor:
		cursor = id
		SoundPlayer.sfx(&"realm_move")
		_update()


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
	_tick += delta
	if _tick >= 1.0:
		_tick = 0.0
		_tick_raid()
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


## Once a second: the raid's countdown on the bar and the map.
func _tick_raid() -> void:
	var raid := _raid()
	if raid.is_empty() or _stage == null:
		return
	_raid_text(raid)
	_advice = RealmAdvice.best(realm(), config(), desk.keep_level(), _stores, _now())
	_show_advice()
	_stage.queue_redraw()


func _raid_text(raid: Dictionary) -> void:
	if raid.is_empty():
		_raid_chip.visible = false
		_defend_top.visible = false
		_strip.visible = _goods_box.get_child_count() > 0
		return
	_strip.visible = true
	_raid_chip.visible = true
	if int(raid.get("begun_at", -1)) >= 0:
		_raid_label.text = "Defence on"
	else:
		_raid_label.text = "Raid in %s" % RealmAdvice.time_text(int(raid.get("lands_at", 0)) - _now())
	_defend_top.visible = RealmAdvice.raid_open(raid, _now())


func _show_advice() -> void:
	if _advice_label == null:
		return
	_advice_label.text = str(_advice.get("line", ""))
	_advice_button.text = str(_advice.get("button", ""))
	_advice_button.visible = str(_advice.get("button", "")) != ""


func _update_goods(r: RealmState, cfg: RealmConfig) -> void:
	for child in _goods_box.get_children():
		_goods_box.remove_child(child)
		child.queue_free()
	var per_day := {}
	for t in r.held:
		var made := cfg.yield_goods(int(t), r.track_level(int(t), "yield"))
		for good in made:
			per_day[good] = int(per_day.get(good, 0)) + int(made[good]) * 24
	for good in ["food", "timber", "stone", "renown"]:
		if int(per_day.get(good, 0)) > 0:
			_goods_box.add_child(_Glyph.new(self, "good:" + good, 26.0))
			var l := _label("+%d" % int(per_day[good]), 16, STYLE.grace_pale)
			_goods_box.add_child(l)
	if _goods_box.get_child_count() > 0:
		_goods_box.add_child(_label("a day", 14))
	_strip.visible = _goods_box.get_child_count() > 0 or _raid_chip.visible


func _update() -> void:
	if _stage == null or desk == null:
		return
	var r := realm()
	var cfg := config()
	var keep: int = desk.keep_level()
	_stores = _stores_now()
	(_chips.land as Label).text = "%d / %d" % [r.held_count(), cfg.land_limit(keep)]
	(_chips.pay as Label).text = "%d an hour" % r.pay_per_hour(cfg)
	(_chips.waiting as Label).text = "%d waiting" % r.waiting()
	_update_goods(r, cfg)
	var raid := _raid()
	_raid_text(raid)
	if not raid.is_empty():
		# The raiders' horn, once for each raid this screen sees.
		if int(raid.get("announced_at", 0)) != _raid_heard:
			_raid_heard = int(raid.get("announced_at", 0))
			SoundPlayer.sfx(&"realm_raid")
		var tip := Tips.take(&"realm_raid")
		if tip != "":
			message = tip
	_advice = RealmAdvice.best(r, cfg, keep, _stores, _now())
	_show_advice()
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
		_hints.set_items([MenuHints.MOVE, Item_OPEN, Item_COLLECT, Item_NEWS, Item_STEWARD, MenuHints.MENU])


static var Item_OPEN := MenuHints.Item.new("Card", "A", "Enter", "Tap")
static var Item_COLLECT := MenuHints.Item.new("Collect", "X", "X")
static var Item_NEWS := MenuHints.Item.new("News", "Y", "Tab")
static var Item_STEWARD := MenuHints.Item.new("Steward", "RB", "Q")


func _draw_stage() -> void:
	if desk == null:
		return
	painter.fit(Rect2(Vector2.ZERO, _stage.size))
	painter.animated = Painter.life_allowed()
	painter.stores = _stores
	painter.now = _now()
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
		if picture == "pips":
			custom_minimum_size = Vector2(int(details.get("of", 5)) * (size + 4.0), size)
			size_flags_vertical = Control.SIZE_SHRINK_CENTER
		elif picture == "defence":
			custom_minimum_size = Vector2(float(details.get("w", 200.0)), size)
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
			if what == "reason:short":
				p.draw_coins(self, c + Vector2(0, 6) * u, u * 1.6, 1)
				self.draw_line(c + Vector2(-16, -14) * u, c + Vector2(16, 14) * u, p.style.telegraph.lightened(0.2), 2.4)
			elif what == "reason:max":
				p.draw_pips(self, Vector2(0, c.y), 5, 5, s * 0.16)
			elif what == "reason:keep":
				Painter.draw_castle(self, c + Vector2(0, 2) * u, u * 0.7, p.style.keep_light.lightened(0.15), p.style.keep_stone, p.style.ink)
				self.draw_line(c + Vector2(-16, -14) * u, c + Vector2(16, 14) * u, p.style.telegraph.lightened(0.2), 2.4)
			else:
				p.draw_reason(self, what.substr(7), c, s)
		elif what.begins_with("track:"):
			p.draw_track(self, what.substr(6), c, s)
		elif what.begins_with("good:"):
			p.draw_good(self, what.substr(5), c, s)
		elif what.begins_with("news:"):
			p.draw_news_mark(self, what.substr(5), c, s)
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
				"hold":
					p.draw_hold_big(self, c, s, int(info.get("hold", 0)))
				"pips":
					p.draw_pips(self, Vector2(0, c.y), int(info.get("level", 0)), int(info.get("of", 5)), float(info.get("pip", 13.0)))
				"defence":
					p.draw_defence_bar(self, Vector2(0, c.y), size.x, int(info.get("defence", 0)), int(info.get("strength", 1)))
				"raid":
					p.draw_banner(self, c + Vector2(-4, 4) * u * 2.0, u * 2.3, 0.0, p.style.telegraph.darkened(0.1))
				"steward":
					p.draw_good(self, "renown", c, s * 0.9)
				"seat":
					draw_circle(c, s * 0.48, Color(p.style.ink, 0.6))
					p.draw_empty_seat(self, c + Vector2(0, 2) * u, u * 1.5)
				"portrait":
					draw_circle(c, s * 0.5, Color(p.style.ink, 0.7))
					draw_arc(c, s * 0.5 - 1.0, 0.0, TAU, 24, p.style.grace_dark, 2.0)
					p.draw_governor(self, c + Vector2(0, 2) * u, u * 2.4)
