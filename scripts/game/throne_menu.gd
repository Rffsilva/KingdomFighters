extends "res://scripts/game/castle_menu.gd"
## The throne (The castle, step 1): the Kingdom's name and level, Renown, the stores and the treasury with its ledger
## and gifts, the reward to claim, and who may do what. The Kingdom Bank's Treasury tab keeps showing the same page.


func tab_names() -> Array:
	return ["Throne"]


func help_topic_name() -> StringName:
	return &"castle"


func _title_text() -> String:
	return "Throne"


func _hint() -> String:
	return "Every member gives, hires and builds; admins also cancel orders and manage the roster. You are %s." % ("an admin" if is_admin() else "a member")


func _fill_tab() -> Button:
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
