extends "res://scripts/game/castle_menu.gd"
## The castle table (The castle, step 1): a picture of the castle with a piece for each building. The cursor moves
## over the pieces; the right side shows what the focused building does now and next, its cost as icons with numbers
## (red when short) and the Build button (admins only; a solo player is an admin). Press a piece to go to Build; B
## comes back to the table.

const PICTURE_COLUMNS := 4
var picked: StringName = CastleConfig.KEEP
var _pieces := {}
var _build_button: Button


func tab_names() -> Array:
	return ["Castle"]


func help_topic_name() -> StringName:
	return &"kingdom"


func _title_text() -> String:
	return "Castle table"


func _hint() -> String:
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
	var state := realm()
	goods_row(_list)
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
		piece.affordable = piece.level < CastleConfig.MAX_LEVEL and state.build_problem(id, CASTLE, KINGDOM) == ""
		piece.set_meta("key", "piece:%s" % id)
		piece.tooltip_text = CASTLE.name_of(id)
		piece.focus_entered.connect(func():
			picked = id
			_focus.text = "%s, level %d" % [CASTLE.name_of(id), state.building_level(id)]
			_fill_detail())
		piece.pressed.connect(func():
			picked = id
			_fill_detail()
			if _build_button != null and not _build_button.disabled:
				_build_button.grab_focus())
		picture.add_child(piece)
		_pieces[str(id)] = piece
		if first == null or id == picked:
			first = piece
	_fill_detail()
	return first


## The right side for `picked`.
func _fill_detail() -> void:
	for child in _detail.get_children():
		_detail.remove_child(child)
		child.queue_free()
	var state := realm()
	var id := picked
	var level := state.building_level(id)
	var title := Label.new()
	title.text = "%s   level %d of %d" % [CASTLE.name_of(id), level, CastleConfig.MAX_LEVEL]
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", STYLE.grace)
	_detail.add_child(title)
	_small(_detail, "Now: " + effect_text(id, level, CASTLE))
	_build_button = null
	if level >= CastleConfig.MAX_LEVEL:
		_small(_detail, "It is at its highest level.")
		return
	_small(_detail, "Next: " + effect_text(id, level + 1, CASTLE))
	var costs := HBoxContainer.new()
	costs.add_theme_constant_override("separation", 18)
	_detail.add_child(costs)
	for good in [&"timber", &"stone"]:
		var need := CASTLE.cost_of(id, level + 1, good)
		if need > 0:
			chip(costs, GoodIcons.texture(good), "%d / %d" % [state.goods_of(good), need], state.goods_of(good) < need)
	var gold := CASTLE.cost_of(id, level + 1, &"gold")
	if gold > 0:
		chip(costs, ItemIcons.gold_texture(), "%d / %d" % [state.treasury, gold], state.treasury < gold)
	var why := state.build_problem(id, CASTLE, KINGDOM)
	if why != "":
		_small(_detail, why)
	_build_button = _button(_detail, "Build" if level == 0 else "Upgrade", func(): build(id))
	_build_button.custom_minimum_size = Vector2(200, 52)
	_build_button.disabled = why != "" or not is_admin()
	if why == "" and not is_admin():
		_small(_detail, "Only the Kingdom's admins build.")


## B from the Build button goes back to the piece.
func _step_back() -> void:
	var piece: Button = _pieces.get(str(picked))
	if piece != null and is_inside_tree():
		piece.grab_focus()
