extends "res://scripts/game/castle_menu.gd"
## The Great Tree (docs/design/castle-management.md, section 5): the passive tree behind the throne. Five columns, one
## per way of playing, in the branch's colour; each passive is a seal (PassivePiece) with pips for its ranks and its
## number. Press a seal to put a point in it; Recommended spends the waiting points; Refund takes every point back.
## On the device or on the game server (RealmDesk's ops). Gamepad: D-pad, A buys, Start closes. Keyboard: arrows,
## Enter, Esc. Touch: tap.

const TREE: PassiveTreeConfig = preload("res://data/kingdom/passive_tree.tres")
var picked: StringName = &"delver_rare"
var _pieces := {}


func tab_names() -> Array:
	return ["Great Tree"]


func help_topic_name() -> StringName:
	return &"castle"


func _title_text() -> String:
	return "The Great Tree"


func _hint() -> String:
	return "The Kingdom earns %d points for each of its levels, and every member gains what they buy. A passive opens when the one above has %d ranks. Nothing here makes you stronger." % [TREE.points_per_kingdom_level, TREE.gate_ranks]


## The value `passive` gives at `rank`, as written: "+15%" or "20 s".
static func value_text(passive: StringName, rank: int, config: PassiveTreeConfig = TREE) -> String:
	if rank <= 0:
		return ""
	var total := rank * config.per_rank(passive)
	return amount_text(str(config.passive(passive).unit), total, true)


## `n` in a passive's unit: "20 s", "+15%" or "+40" (slots); `plus` puts the sign in front of a total.
static func amount_text(unit: String, n: int, plus := false) -> String:
	if unit == "seconds":
		return "%d s" % n
	if unit == "slots":
		return "+%d" % n
	return ("+%d%%" if plus else "%d%%") % n


func _color_of(branch_id: StringName) -> Color:
	return STYLE.get(str(TREE.branch(branch_id).color))


## Puts a point into `id`. False when it was refused before it was asked.
func buy(id: StringName) -> bool:
	var why := realm().tree_problem(id, TREE)
	if why != "":
		return _refused(_problem_text(why, id))
	picked = id
	if remote_kingdom != "":
		if _busy or not _loaded:
			return _refused("Wait a moment: the Tree is answering.")
		_busy = true
		_ask({"op": "realm_tree_buy", "passive": str(id)}, func(a: Dictionary):
			_busy = false
			if not a.get("ok", false):
				_refused("That can't be bought now.")
				return
			_take_realm(a)
			SoundPlayer.sfx(&"castle_oath")
			message = ""
			if visible:
				_refresh(true))
		return true
	account.realm.tree_buy(id, TREE)
	SoundPlayer.sfx(&"castle_oath")
	_save_and_show("", true)
	return true


## Takes every point back.
func refund() -> bool:
	if not is_admin():
		return _refused("Only the Kingdom's admins take points back or spend them the recommended way.")
	if realm().tree_spent() == 0:
		return _refused("There is nothing to take back.")
	if remote_kingdom != "":
		if _busy or not _loaded:
			return _refused("Wait a moment: the Tree is answering.")
		_busy = true
		_ask({"op": "realm_tree_refund"}, func(a: Dictionary):
			_busy = false
			if a.get("ok", false):
				_take_realm(a)
				message = "Every point is back."
			if visible:
				_refresh(true))
		return true
	account.realm.tree_refund()
	_save_and_show("Every point is back.", true)
	return true


## Spends the waiting points the recommended way.
func recommend() -> bool:
	if not is_admin():
		return _refused("Only the Kingdom's admins take points back or spend them the recommended way.")
	if realm().tree_points(TREE) <= 0:
		return _refused("No point is waiting.")
	if remote_kingdom != "":
		if _busy or not _loaded:
			return _refused("Wait a moment: the Tree is answering.")
		_busy = true
		_ask({"op": "realm_tree_recommend"}, func(a: Dictionary):
			_busy = false
			if a.get("ok", false):
				_take_realm(a)
				SoundPlayer.sfx(&"castle_oath")
			if visible:
				_refresh(true))
		return true
	account.realm.tree_recommend(TREE)
	SoundPlayer.sfx(&"castle_oath")
	_save_and_show("", true)
	return true


func _problem_text(why: String, id: StringName) -> String:
	match why:
		"points":
			return "No point is waiting. Every Kingdom level earns %d." % TREE.points_per_kingdom_level
		"locked":
			return "Needs %d ranks in %s first." % [TREE.gate_ranks, str(TREE.passive(TREE.above(id)).name)]
		"max":
			return "It is at its highest rank."
	return "That can't be bought."


func _fill_tab() -> Button:
	_pieces.clear()
	var state := realm()
	# The right side: the points waiting and the two buttons.
	for child in _detail.get_children():
		_detail.remove_child(child)
		child.queue_free()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	_detail.add_child(head)
	head.add_child(LeafBadge.new())
	var points := Label.new()
	points.text = "%d waiting" % state.tree_points(TREE)
	points.add_theme_font_size_override("font_size", 28)
	points.add_theme_color_override("font_color", STYLE.grace_pale)
	head.add_child(points)
	_small(_detail, "%d from the Kingdom's level, %d spent." % [state.tree_points_total(TREE), state.tree_spent()])
	var spend := _button(_detail, "Recommended", func(): recommend())
	spend.set_meta("key", "recommended")
	spend.custom_minimum_size = Vector2(220, 52)
	spend.disabled = state.tree_points(TREE) <= 0 or not is_admin()
	var back := _button(_detail, "Refund all", func(): refund())
	back.set_meta("key", "refund")
	back.custom_minimum_size = Vector2(220, 52)
	back.disabled = state.tree_spent() == 0 or not is_admin()
	# The left side: a row for each branch, its five passives top to bottom of the branch.
	var first: Button = null
	for b in TREE.branch_ids():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		_list.add_child(row)
		var name := Label.new()
		name.text = str(TREE.branch(b).name)
		name.custom_minimum_size = Vector2(86, 0)
		name.add_theme_font_size_override("font_size", 18)
		name.add_theme_color_override("font_color", _color_of(b))
		row.add_child(name)
		for id in TREE.passives_of(b):
			var piece := PassivePiece.new()
			piece.passive = id
			piece.color = _color_of(b)
			piece.rank = state.tree_rank(id)
			piece.value_text = value_text(id, piece.rank)
			var why := state.tree_problem(id, TREE)
			piece.locked = why == "locked"
			piece.can_buy = why == ""
			piece.set_meta("key", "passive:%s" % id)
			piece.tooltip_text = str(TREE.passive(id).name)
			piece.focus_entered.connect(func():
				picked = id
				_focus.text = _describe(id))
			piece.pressed.connect(func(): buy(id))
			row.add_child(piece)
			_pieces[str(id)] = piece
			if first == null or id == picked:
				first = piece
	return first


## The line for the focused passive: its name, what a rank gives, the rank it holds and why it is shut.
func _describe(id: StringName) -> String:
	var p := TREE.passive(id)
	var rank := realm().tree_rank(id)
	var per := amount_text(str(p.unit), int(p.per_rank))
	var line := "%s: %s, %s a rank. Rank %d of %d." % [p.name, str(p.text).to_lower(), per, rank, PassiveTreeConfig.MAX_RANK]
	var why := realm().tree_problem(id, TREE)
	return line if why in ["", "max"] else line + " " + _problem_text(why, id)


## The leaf by the points waiting.
class LeafBadge extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(34, 34)

	func _draw() -> void:
		PassivePiece.draw_leaf(self, size / 2.0, 14.0, preload("res://art/style/kingdom.tres").stamina.lightened(0.2))
