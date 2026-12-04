extends "res://scripts/game/castle_menu.gd"
## The throne (The castle, step 1): the Kingdom's name and level, Renown, the stores and the treasury with its ledger
## and gifts, the reward to claim, and who may do what. The Kingdom Bank's Treasury tab keeps showing the same page.


## The Trades desk (set by the courtyard): the "This week" page asks it.
var trade_desk


func tab_names() -> Array:
	return ["Throne", "This week"]


func help_topic_name() -> StringName:
	return &"castle"


func _title_text() -> String:
	return "Throne"


func _hint() -> String:
	return "Every member gives, hires and builds; admins also cancel orders and manage the roster. You are %s." % ("an admin" if is_admin() else "a member")


func _fill_tab() -> Button:
	if tab == 1:
		return _fill_week()
	var first := _fill_treasury()
	var name_label := Label.new()
	name_label.text = kingdom_name()
	name_label.add_theme_font_size_override("font_size", 30)
	name_label.add_theme_color_override("font_color", STYLE.grace_pale)
	_list.add_child(name_label)
	_list.move_child(name_label, 0)
	goods_row(_list)
	_small(_list, "Goods grow while you are away, up to what the Storehouse holds, and runs bring more home.")
	return first


## "This week" (Trades step 1): one row per member with pictures and numbers: Renown from fights, goods gathered, time built.
func _fill_week() -> Button:
	_small(_list, "This week at work. Renown from fights, goods gathered, time built, feasts cooked, gold earned, siege kits made and tempered steel, one row a member.")
	var rows: Array = trade_desk.week() if trade_desk != null else []
	if rows.is_empty():
		_small(_list, "Nobody has worked yet this week.")
		return null
	for r in rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 22)
		_list.add_child(row)
		var name_label := Label.new()
		name_label.text = str(r.get("name", ""))
		name_label.custom_minimum_size = Vector2(150, 0)
		name_label.add_theme_font_size_override("font_size", 22)
		name_label.add_theme_color_override("font_color", STYLE.grace_pale)
		row.add_child(name_label)
		var renown := Label.new()
		renown.text = "Renown %d" % int(r.get("renown", 0))
		renown.add_theme_color_override("font_color", STYLE.grace)
		renown.custom_minimum_size = Vector2(110, 0)
		row.add_child(renown)
		chip(row, GoodIcons.texture(&"stone"), "%d" % int(r.get("goods", 0)))
		chip(row, GoodIcons.texture(&"timber"), WorkMode.clock_text(int(r.get("built", 0))))
		if int(r.get("gold", 0)) > 0:
			chip(row, ItemIcons.gold_texture(), "%d" % int(r.get("gold", 0)))
		if int(r.get("kits", 0)) > 0:
			var kit_chip := HBoxContainer.new()
			row.add_child(kit_chip)
			var kit_art := Control.new()
			kit_art.custom_minimum_size = Vector2(26, 26)
			kit_art.draw.connect(func():
				kit_art.draw_colored_polygon(PackedVector2Array([Vector2(4, 3), Vector2(22, 3), Vector2(22, 14), Vector2(13, 24), Vector2(4, 14)]), STYLE.iron.lightened(0.3))
				kit_art.draw_line(Vector2(8, 10), Vector2(18, 10), STYLE.grace, 3.0))
			kit_chip.add_child(kit_art)
			var kit_count := Label.new()
			kit_count.text = "%d" % int(r.get("kits", 0))
			kit_chip.add_child(kit_count)
		if int(r.get("steel", 0)) > 0:
			var steel_chip := HBoxContainer.new()
			row.add_child(steel_chip)
			var steel_art := Control.new()
			steel_art.custom_minimum_size = Vector2(26, 26)
			steel_art.draw.connect(func(): WorkMode.draw_steel(steel_art, Vector2(13, 14), true, STYLE))
			steel_chip.add_child(steel_art)
			var steel_count := Label.new()
			steel_count.text = "%d" % int(r.get("steel", 0))
			steel_chip.add_child(steel_count)
		var pots := int(r.get("feasts", 0))
		if pots > 0:
			var feasts_chip := HBoxContainer.new()
			row.add_child(feasts_chip)
			var dish_art := Control.new()
			dish_art.custom_minimum_size = Vector2(26, 26)
			dish_art.draw.connect(func(): DishIcons.draw(dish_art, Vector2(13, 13), 24.0, &"stew", STYLE))
			feasts_chip.add_child(dish_art)
			var count := Label.new()
			count.text = "%d" % pots
			feasts_chip.add_child(count)
	return null
