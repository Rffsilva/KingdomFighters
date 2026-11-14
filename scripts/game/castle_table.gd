extends "res://scripts/game/castle_menu.gd"
## The castle table (The castle, step 1): a picture of the castle with a piece for each building. The cursor moves
## over the pieces; the right side shows what the focused building does now and next, its cost as icons with numbers
## (red when short) and the Build button (admins only; a solo player is an admin). Press a piece to go to Build; B
## comes back to the table.

## Castle management adds the crew's queue (a row of order tiles with a ring that fills and the time left, Cancel), the
## Age with its emblem, the Steward's one line and button, and a second page, the Estate: six plots outside the walls and the
## eight outbuildings a Kingdom chooses between.

const PICTURE_COLUMNS := 4
const PLOT_COLUMNS := 3
const ESTATE_TAB := 1
const YARD_TAB := 2
## Opens the realm map (the throne room sets it): the Steward's button when the map has the urgent thing.
var open_map := Callable()
var picked_yard: StringName = &"forge"
var _yards := {}
var picked: StringName = CastleConfig.KEEP
var picked_order := -1
var picked_plot := 0
var picked_out: StringName = &"mill"
var _pieces := {}
var _plots := {}
var _order_tiles: Array[OrderTile] = []
var _build_button: Button
var _tick := 0.0
var _age_seen := 0


func tab_names() -> Array:
	return ["Castle", "Estate", "Courtyard"]


func help_topic_name() -> StringName:
	return &"castle"


func _title_text() -> String:
	return "Castle table"


func _hint() -> String:
	if tab == YARD_TAB:
		return "Six stops grow in five levels: a small perk for every member."
	if tab == ESTATE_TAB:
		return "%d plots, %d outbuildings: choose. A higher Keep opens higher levels." % [CASTLE.plot_keep.size(), CASTLE.outbuildings.size()]
	return "The Keep caps every other building, and the Kingdom's level caps the Keep."


## What building `id` gives at `level`, as a short line.
static func effect_text(id: StringName, level: int, castle: CastleConfig) -> String:
	match str(id):
		"keep":
			return "Other buildings can reach level %d." % level if level > 0 else "Nothing else can be built yet."
		"farm", "lumber_camp", "quarry":
			var good: StringName = &"food" if id == &"farm" else (&"timber" if id == &"lumber_camp" else &"stone")
			return "%d %s an hour." % [castle.production_at(good, level), good]
		"storehouse":
			return "Holds %d of each good." % castle.storage_at(level)
		"barracks":
			return "Soldiers fight %d levels higher; hires cost %d%% of the price." % [
				level / maxi(castle.barracks_levels_per_soldier_level, 1), 100 - castle.barracks_gold_percent_per_level * level]
		"walls":
			return "The gate holds %d%% as much." % (100 + castle.gate_percent_per_level * level)
		"watchtower":
			return "%d archers on the wall." % castle.archers_at(level)
	return ""


func _fill_tab() -> Button:
	_pieces.clear()
	_plots.clear()
	_yards.clear()
	_order_tiles.clear()
	var state := realm()
	_age_moment(state)
	_yard_tip(state)
	goods_row(_list)
	_age_row(state)
	var first_order := _queue_row(state)
	var first: Button = _fill_estate(state) if tab == ESTATE_TAB else (_fill_yard(state) if tab == YARD_TAB else _fill_castle(state))
	_fill_detail()
	return first


## The first time a courtyard building can be ordered, one tip says what they are (once).
func _yard_tip(state: KingdomState) -> void:
	if not _loaded or not is_admin() or message != "":
		return
	for id in CastleConfig.YARD:
		if state.yard_problem(id, CASTLE, KINGDOM) == "":
			message = Tips.take(&"first_yard")
			return


## The Age moment: a fanfare and a line when the Keep crossed into a new Age since the table last looked.
func _age_moment(state: KingdomState) -> void:
	if not _loaded:
		return
	var age := state.age()
	if _age_seen > 0 and age > _age_seen:
		SoundPlayer.sfx(&"jingle_levelup")
		message = "The Kingdom reached the %s Age." % CASTLE.age_name(age)
	_age_seen = age


## The Age's emblem (the Keep in that Age's look) and name, the crews and the queue's room.
func _age_row(state: KingdomState) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_list.add_child(row)
	var badge := AgeBadge.new()
	badge.keep_level = state.keep_level()
	row.add_child(badge)
	var label := Label.new()
	label.text = "%s Age" % CASTLE.age_name(state.age())
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", STYLE.grace)
	row.add_child(label)
	var crews := Label.new()
	crews.text = "   Crews %d   Queue %d / %d" % [CASTLE.crews_at(state.keep_level()), maxi(state.orders.size() - CASTLE.crews_at(state.keep_level()), 0), CASTLE.queue_size]
	row.add_child(crews)


## The crew's orders as tiles. Returns the first one.
func _queue_row(state: KingdomState) -> Button:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_list.add_child(row)
	var first: Button = null
	for k in state.orders.size():
		var o: Dictionary = state.orders[k]
		var tile := OrderTile.new()
		tile.icon_texture = YardBadge.icon(StringName(str(o.id))) if str(o.kind) == "yard" else CastleArt.icon(StringName(str(o.id)))
		tile.target_level = int(o.level)
		tile.set_meta("key", "order:%d" % k)
		tile.tooltip_text = "%s %d" % [state.order_name(str(o.kind), StringName(str(o.id)), CASTLE), int(o.level)]
		tile.focus_entered.connect(func():
			picked_order = k
			_focus.text = tile.tooltip_text
			_fill_detail())
		tile.pressed.connect(func():
			picked_order = k
			_fill_detail()
			var cancel := _detail.find_child("Cancel", true, false)
			if cancel is Button and not cancel.disabled:
				cancel.grab_focus())
		row.add_child(tile)
		_order_tiles.append(tile)
		if first == null:
			first = tile
	_update_order_tiles(int(clock.call()))
	if state.orders.is_empty():
		var none := Label.new()
		none.text = "No orders."
		none.add_theme_color_override("font_color", Color(STYLE.bone, 0.5))
		row.add_child(none)
	return first


## The rings and the time under each order tile, for the time `at`.
func _update_order_tiles(at: int) -> void:
	var state := realm()
	for k in _order_tiles.size():
		if k >= state.orders.size():
			return
		var o: Dictionary = state.orders[k]
		if int(o.end) > 0:
			var whole := maxi(int(o.end) - int(o.start), 1)
			_order_tiles[k].set_progress(clampi((at - int(o.start)) * 1000 / whole, 1, 1000), RealmAdvice.time_text(int(o.end) - at))
		else:
			_order_tiles[k].set_progress(-1, RealmAdvice.time_text(state.order_seconds(int(o.base), CASTLE)))


func _process(delta: float) -> void:
	if not visible or not _loaded:
		return
	_tick += delta
	if _tick < 1.0:
		return
	_tick = 0.0
	var state := realm()
	if state.orders.is_empty():
		return
	var at := int(clock.call())
	var count := state.orders.size()
	state.settle_orders(at, CASTLE)
	if state.orders.size() != count:
		if remote_kingdom == "":
			AccountStore.save(account, account_path)
		picked_order = -1
		_refresh(false)
	else:
		_update_order_tiles(at)


## The castle page: a piece for each building.
func _fill_castle(state: KingdomState) -> Button:
	var building_orders := {}
	for o in state.orders:
		if str(o.kind) == "castle":
			building_orders[str(o.id)] = true
	var picture := GridContainer.new()
	picture.columns = PICTURE_COLUMNS
	picture.add_theme_constant_override("h_separation", 6)
	picture.add_theme_constant_override("v_separation", 6)
	_list.add_child(picture)
	var first: Button = null
	for id in CastleConfig.BUILDINGS:
		var piece := BuildingPiece.new()
		piece.building = id
		piece.level = state.building_level(id)
		piece.max_level = CastleConfig.MAX_LEVEL
		piece.scaffold = building_orders.has(str(id))
		piece.affordable = piece.level < CastleConfig.MAX_LEVEL and state.order_problem(id, CASTLE, KINGDOM) == ""
		piece.set_meta("key", "piece:%s" % id)
		piece.tooltip_text = CASTLE.name_of(id)
		piece.focus_entered.connect(func():
			picked = id
			picked_order = -1
			_focus.text = "%s, level %d" % [CASTLE.name_of(id), state.building_level(id)]
			_fill_detail())
		piece.pressed.connect(func():
			picked = id
			picked_order = -1
			_fill_detail()
			if _build_button != null and not _build_button.disabled:
				_build_button.grab_focus())
		picture.add_child(piece)
		_pieces[str(id)] = piece
		if first == null or id == picked:
			first = piece
	return first


## The Courtyard page: the six stops as buildings.
func _fill_yard(state: KingdomState) -> Button:
	var grid := GridContainer.new()
	grid.columns = PLOT_COLUMNS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	_list.add_child(grid)
	var first: Button = null
	for id in CastleConfig.YARD:
		var tile := YardTile.new()
		tile.building = id
		tile.level = state.yard_level(id)
		tile.scaffold = state.queued_levels("yard", id, -1) > 0
		tile.affordable = state.yard_problem(id, CASTLE, KINGDOM) == ""
		tile.set_meta("key", "yard:%s" % id)
		tile.tooltip_text = "%s (%s)" % [CASTLE.yard_name(id), CASTLE.yard_stop(id)]
		tile.focus_entered.connect(func():
			picked_yard = id
			picked_order = -1
			_focus.text = "%s, level %d" % [CASTLE.yard_name(id), state.yard_level(id)]
			_fill_detail())
		tile.pressed.connect(func():
			picked_yard = id
			picked_order = -1
			_fill_detail()
			if _build_button != null and not _build_button.disabled:
				_build_button.grab_focus())
		grid.add_child(tile)
		_yards[str(id)] = tile
		if first == null or id == picked_yard:
			first = tile
	return first


## The estate page: six plots.
func _fill_estate(state: KingdomState) -> Button:
	var scaffolds := {}
	for o in state.orders:
		if str(o.kind) == "estate":
			scaffolds[int(o.plot)] = true
	var grid := GridContainer.new()
	grid.columns = PLOT_COLUMNS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	_list.add_child(grid)
	var first: Button = null
	for k in CASTLE.plots():
		var plot := EstatePlot.new()
		var here := state.estate_at(k)
		plot.building = StringName(str(here.get("id", "")))
		plot.level = int(here.get("level", 0))
		plot.max_level = CastleConfig.MAX_OUT_LEVEL
		plot.opens_at = 0 if state.keep_level() >= CASTLE.plot_needs(k) else CASTLE.plot_needs(k)
		plot.scaffold = scaffolds.has(k)
		plot.set_meta("key", "plot:%d" % k)
		plot.tooltip_text = "Plot %d" % (k + 1)
		plot.focus_entered.connect(func():
			picked_plot = k
			picked_order = -1
			_focus.text = "Plot %d" % (k + 1)
			_fill_detail())
		plot.pressed.connect(func():
			picked_plot = k
			picked_order = -1
			_fill_detail()
			_focus_detail())
		grid.add_child(plot)
		_plots[k] = plot
		if first == null or k == picked_plot:
			first = plot
	return first


## What outbuilding `id` gives at `level`, as a short line.
static func out_effect_text(id: StringName, level: int, castle: CastleConfig) -> String:
	if level <= 0:
		return "Nothing yet."
	var pct := castle.out_percent_per_level(id) * level
	match str(id):
		"mill":
			return "%d%% more Food." % pct
		"sawmill":
			return "%d%% more Timber." % pct
		"stonemason":
			return "%d%% more Stone." % pct
		"granary":
			return "%d%% more room in the Storehouse." % pct
		"market":
			var rate := castle.swap_rate(level)
			return "Swap %d for %d." % [int(rate.give), int(rate.get)]
		"stables":
			return "%d%% more goods in every cart." % pct
		"workshop":
			return "Orders take %d%% less time." % pct
		"infirmary":
			return "%d%% of the fallen of a won siege return." % pct
	return ""


## A line of cost chips and the time for `cost`.
func _cost_row(cost: Dictionary, seconds: int) -> void:
	var state := realm()
	var costs := HBoxContainer.new()
	costs.add_theme_constant_override("separation", 18)
	_detail.add_child(costs)
	for good in [&"timber", &"stone"]:
		var need := int(cost.get(str(good), 0))
		if need > 0:
			chip(costs, GoodIcons.texture(good), "%d / %d" % [state.goods_of(good), need], state.goods_of(good) < need)
	var gold := int(cost.get("gold", 0))
	if gold > 0:
		chip(costs, ItemIcons.gold_texture(), "%d / %d" % [state.treasury, gold], state.treasury < gold)
	_small(_detail, "At once." if seconds == 0 else RealmAdvice.time_text(seconds))


## The Steward's advice now: the realm map's urgent thing first, then the castle's.
func _advice() -> Dictionary:
	return CastleAdvice.best(realm(), CASTLE, KINGDOM, int(clock.call()), RealmDesk.REALM)


func _steward_pressed() -> void:
	if str(_advice().kind) == "map":
		if open_map.is_valid():
			open_map.call()
		return
	steward()


## The Steward's one line and one button.
func _steward_row() -> void:
	var best := _advice()
	var line := Label.new()
	line.text = "Steward: " + str(best.line)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_color_override("font_color", STYLE.grace_pale)
	_detail.add_child(line)
	if best.button != "":
		var b := _button(_detail, str(best.button), func(): _steward_pressed())
		b.name = "Steward"
		b.custom_minimum_size = Vector2(200, 48)
		b.disabled = not is_admin() and best.kind != "map"
	_detail.add_child(HSeparator.new())


## The right side.
func _fill_detail() -> void:
	for child in _detail.get_children():
		_detail.remove_child(child)
		child.queue_free()
	_build_button = null
	_steward_row()
	if picked_order >= 0 and picked_order < realm().orders.size():
		_order_detail()
	elif tab == ESTATE_TAB:
		_estate_detail()
	elif tab == YARD_TAB:
		_yard_detail()
	else:
		_castle_detail()


func _order_detail() -> void:
	var state := realm()
	var o: Dictionary = state.orders[picked_order]
	var id := StringName(str(o.id))
	var name := state.order_name(str(o.kind), id, CASTLE)
	var title := Label.new()
	title.text = "%s   level %d" % [name, int(o.level)]
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", STYLE.grace)
	_detail.add_child(title)
	_small(_detail, RealmAdvice.time_text(state.order_left(o, int(clock.call()), CASTLE)) + (" left." if int(o.end) > 0 else " when the crew starts it."))
	var refund := Label.new()
	refund.text = "Called off: %d%% of the price back." % (CASTLE.cancel_running_refund_percent if int(o.end) > 0 else 100)
	_detail.add_child(refund)
	var cancel := _button(_detail, "Cancel", func(): cancel_order(picked_order))
	cancel.name = "Cancel"
	cancel.custom_minimum_size = Vector2(200, 52)
	cancel.disabled = not is_admin()


func _castle_detail() -> void:
	var state := realm()
	var id := picked
	var level := state.building_level(id)
	var queued := state.queued_levels("castle", id, -1)
	var title := Label.new()
	title.text = "%s   level %d of %d" % [CASTLE.name_of(id), level, CastleConfig.MAX_LEVEL]
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", STYLE.grace)
	_detail.add_child(title)
	_small(_detail, "Now: " + effect_text(id, level, CASTLE))
	if level + queued >= CastleConfig.MAX_LEVEL:
		_small(_detail, "It is at its highest level." if queued == 0 else "Its last level is ordered.")
		return
	var target := level + queued + 1
	_small(_detail, "Next: " + effect_text(id, target, CASTLE))
	_cost_row(state.order_cost("castle", id, target, CASTLE), state.order_seconds(state.order_base("castle", target, CASTLE), CASTLE))
	var why := state.order_problem(id, CASTLE, KINGDOM)
	if why != "":
		_small(_detail, why)
	var timed := state.order_base("castle", target, CASTLE) > 0
	_build_button = _button(_detail, ("Build" if level == 0 else "Upgrade") if not timed else "Order", func(): build(id))
	_build_button.custom_minimum_size = Vector2(200, 52)
	_build_button.disabled = why != "" or not is_admin()
	if why == "" and not is_admin():
		_small(_detail, "Only the Kingdom's admins build.")


func _yard_detail() -> void:
	var state := realm()
	var id := picked_yard
	var level := state.yard_level(id)
	var queued := state.queued_levels("yard", id, -1)
	var title := Label.new()
	title.text = "%s   level %d of %d" % [CASTLE.yard_name(id), level, CastleConfig.MAX_YARD_LEVEL]
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", STYLE.grace)
	_detail.add_child(title)
	var perk := HBoxContainer.new()
	perk.add_theme_constant_override("separation", 10)
	_detail.add_child(perk)
	var badge := YardBadge.new()
	badge.show_building(id, level)
	perk.add_child(badge)
	_small(perk, "%s: %s" % [CASTLE.yard_stop(id), YardBadge.perk_word(id)])
	if level + queued >= CastleConfig.MAX_YARD_LEVEL:
		_small(_detail, "It is at its highest level." if queued == 0 else "Its last level is ordered.")
		return
	var target := level + queued + 1
	var next := HBoxContainer.new()
	next.add_theme_constant_override("separation", 10)
	_detail.add_child(next)
	_small(next, "Next:")
	_small(next, YardBadge.perk_text(id, target))
	_cost_row(state.order_cost("yard", id, target, CASTLE), state.order_seconds(state.order_base("yard", target, CASTLE), CASTLE))
	var why := state.yard_problem(id, CASTLE, KINGDOM)
	if why != "":
		_small(_detail, why)
	_build_button = _button(_detail, "Order", func(): yard_build(id))
	_build_button.custom_minimum_size = Vector2(200, 52)
	_build_button.disabled = why != "" or not is_admin()
	if why == "" and not is_admin():
		_small(_detail, "Only the Kingdom's admins build.")


func _estate_detail() -> void:
	var state := realm()
	var plot := picked_plot
	var title := Label.new()
	title.text = "Plot %d" % (plot + 1)
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", STYLE.grace)
	_detail.add_child(title)
	if state.keep_level() < CASTLE.plot_needs(plot):
		_small(_detail, "Opens at Keep %d." % CASTLE.plot_needs(plot))
		return
	var here := state.estate_at(plot)
	var id := StringName(str(here.get("id", "")))
	if here.is_empty():
		_pick_outbuilding(state)
		id = picked_out
	var level := int(here.get("level", 0))
	var queued := state.queued_levels("estate", id, plot) if not here.is_empty() else 0
	_small(_detail, "%s   level %d of %d" % [CASTLE.out_name(id), level, CastleConfig.MAX_OUT_LEVEL])
	_small(_detail, "Now: " + out_effect_text(id, level, CASTLE))
	if level + queued >= CastleConfig.MAX_OUT_LEVEL:
		_small(_detail, "It is at its highest level." if queued == 0 else "Its last level is ordered.")
	else:
		var target := level + queued + 1
		_small(_detail, "Next: " + out_effect_text(id, target, CASTLE))
		_cost_row(state.order_cost("estate", id, target, CASTLE), state.order_seconds(state.order_base("estate", target, CASTLE), CASTLE))
		var why := state.estate_problem(plot, id, CASTLE, KINGDOM)
		if why != "":
			_small(_detail, why)
		_build_button = _button(_detail, "Build" if here.is_empty() else ("Order" if state.order_base("estate", target, CASTLE) > 0 else "Upgrade"), func(): estate_build(plot, id))
		_build_button.custom_minimum_size = Vector2(200, 52)
		_build_button.disabled = why != "" or not is_admin()
	if not here.is_empty():
		var clear := _button(_detail, "Clear", func(): estate_clear(plot))
		clear.custom_minimum_size = Vector2(200, 48)
		clear.disabled = not is_admin() or queued > 0
		if id == &"market":
			_market_row(state, level)


## The eight outbuildings as picture tiles for an empty plot.
func _pick_outbuilding(state: KingdomState) -> void:
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	_detail.add_child(grid)
	for id in CastleConfig.OUTBUILDINGS:
		var b := Button.new()
		b.icon = CastleArt.icon(id)
		b.expand_icon = true
		b.custom_minimum_size = Vector2(80, 80)
		b.tooltip_text = CASTLE.out_name(id)
		b.toggle_mode = true
		b.button_pressed = id == picked_out
		b.disabled = state.estate_plot_of(id) >= 0
		b.set_meta("key", "out:%s" % id)
		b.focus_entered.connect(func():
			_focus.text = "%s: %s" % [CASTLE.out_name(id), out_effect_text(id, 1, CASTLE)])
		b.pressed.connect(func():
			picked_out = id
			_fill_detail())
		grid.add_child(b)


## The Market's six swaps: a picture of what is given, an arrow and a picture of what is got.
func _market_row(state: KingdomState, level: int) -> void:
	var rate := CASTLE.swap_rate(level)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	_detail.add_child(head)
	_small(head, "%d  >  %d" % [int(rate.give) * CASTLE.market_batch, int(rate.get) * CASTLE.market_batch])
	var grid := GridContainer.new()
	grid.columns = 3
	_detail.add_child(grid)
	for from in CastleConfig.GOODS:
		for to in CastleConfig.GOODS:
			if from == to:
				continue
			var b := Button.new()
			b.custom_minimum_size = Vector2(110, 44)
			b.tooltip_text = "%s for %s" % [GoodIcons.NAMES[str(from)], GoodIcons.NAMES[str(to)]]
			b.disabled = not is_admin() or state.swap_problem(from, to, 1, CASTLE) != ""
			var inner := HBoxContainer.new()
			inner.alignment = BoxContainer.ALIGNMENT_CENTER
			inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inner.set_anchors_preset(Control.PRESET_FULL_RECT)
			for part in [from, null, to]:
				if part == null:
					var arrow := Label.new()
					arrow.text = ">"
					arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
					inner.add_child(arrow)
				else:
					var icon := TextureRect.new()
					icon.texture = GoodIcons.texture(part)
					icon.custom_minimum_size = Vector2(28, 28)
					icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
					inner.add_child(icon)
			b.add_child(inner)
			b.pressed.connect(func(): swap_goods(from, to))
			grid.add_child(b)


## B from the detail goes back to the piece or plot.
func _step_back() -> void:
	var back: Button = _plots.get(picked_plot) if tab == ESTATE_TAB else (_yards.get(str(picked_yard)) if tab == YARD_TAB else _pieces.get(str(picked)))
	if back != null and is_inside_tree():
		back.grab_focus()


## Moves the cursor into the right column: its first button that can be pressed, the Steward's last.
func _focus_detail() -> void:
	for button in _detail.find_children("*", "Button", true, false):
		if button.name != &"Steward" and not button.disabled and button.focus_mode != Control.FOCUS_NONE and button.is_visible_in_tree():
			button.grab_focus()
			return


class AgeBadge extends Control:
	## The Age's emblem: the Keep in the look of the Keep's level (the three looks are the three Ages).
	var keep_level := 1

	func _init() -> void:
		custom_minimum_size = Vector2(56, 48)

	func _draw() -> void:
		CastleArt.draw_piece(self, Rect2(0, 0, 56, 48), CastleConfig.KEEP, keep_level)
