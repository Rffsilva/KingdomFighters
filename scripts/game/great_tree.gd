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
	return "One point is %d Renown you brought your Kingdom. A passive opens when the one above has %d ranks. Nothing here makes you stronger." % [TREE.point_xp, TREE.gate_ranks]


## The value `passive` gives at `rank`, as written: "+15%" or "20 s".
static func value_text(passive: StringName, rank: int, config: PassiveTreeConfig = TREE) -> String:
	if rank <= 0:
		return ""
	var total := rank * config.per_rank(passive)
	return "%d s" % total if str(config.passive(passive).unit) == "seconds" else "+%d%%" % total


func _color_of(branch_id: StringName) -> Color:
	return STYLE.get(str(TREE.branch(branch_id).color))


## Puts a point into `id`. False when it was refused before it was asked.
func buy(id: StringName) -> bool:
	var why := realm().tree_problem(member(), id, TREE)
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
	account.realm.tree_buy(member(), id, TREE)
	SoundPlayer.sfx(&"castle_oath")
	_save_and_show("", true)
	return true


## Takes every point back.
func refund() -> bool:
	if realm().tree_spent(member()) == 0:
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
	account.realm.tree_refund(member())
	_save_and_show("Every point is back.", true)
	return true


## Spends the waiting points the recommended way.
func recommend() -> bool:
	if realm().tree_points(member(), TREE) <= 0:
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
	account.realm.tree_recommend(member(), TREE)
	SoundPlayer.sfx(&"castle_oath")
	_save_and_show("", true)
	return true


func _problem_text(why: String, id: StringName) -> String:
	match why:
		"points":
			return "No point is waiting. Every %d Renown you bring your Kingdom earns one." % TREE.point_xp
		"locked":
			return "Needs %d ranks in %s first." % [TREE.gate_ranks, str(TREE.passive(TREE.above(id)).name)]
		"max":
			return "It is at its highest rank."
	return "That can't be bought."


func _fill_tab() -> Button:
	_pieces.clear()
	var state := realm()
	var who := member()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	_list.add_child(head)
	var leaf := LeafBadge.new()
	head.add_child(leaf)
	var points := Label.new()
	points.text = "%d waiting   (%d earned)" % [state.tree_points(who, TREE), state.tree_points_total(who, TREE)]
	points.add_theme_font_size_override("font_size", 22)
	points.add_theme_color_override("font_color", STYLE.grace_pale)
	head.add_child(points)
	var spend := _button(head, "Recommended", func(): recommend())
	spend.set_meta("key", "recommended")
	spend.disabled = state.tree_points(who, TREE) <= 0
	var back := _button(head, "Refund all", func(): refund())
	back.set_meta("key", "refund")
	back.disabled = state.tree_spent(who) == 0
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 10)
	_list.add_child(columns)
	var first: Button = null
	for b in TREE.branch_ids():
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		columns.add_child(col)
		var name := Label.new()
		name.text = str(TREE.branch(b).name)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name.add_theme_font_size_override("font_size", 20)
		name.add_theme_color_override("font_color", _color_of(b))
		col.add_child(name)
		for id in TREE.passives_of(b):
			var piece := PassivePiece.new()
			piece.passive = id
			piece.color = _color_of(b)
			piece.rank = state.tree_rank(who, id)
			piece.value_text = value_text(id, piece.rank)
			var why := state.tree_problem(who, id, TREE)
			piece.locked = why == "locked"
			piece.can_buy = why == ""
			piece.set_meta("key", "passive:%s" % id)
			piece.tooltip_text = str(TREE.passive(id).name)
			piece.focus_entered.connect(func():
				picked = id
				_focus.text = _describe(id))
			piece.pressed.connect(func(): buy(id))
			col.add_child(piece)
			_pieces[str(id)] = piece
			if first == null or id == picked:
				first = piece
	return first


## The line for the focused passive: its name, what a rank gives, the rank it holds and why it is shut.
func _describe(id: StringName) -> String:
	var p := TREE.passive(id)
	var rank := realm().tree_rank(member(), id)
	var per := "%d s" % int(p.per_rank) if str(p.unit) == "seconds" else "%d%%" % int(p.per_rank)
	var line := "%s: %s, %s a rank. Rank %d of %d." % [p.name, str(p.text).to_lower(), per, rank, PassiveTreeConfig.MAX_RANK]
	var why := realm().tree_problem(member(), id, TREE)
	return line if why in ["", "max"] else line + " " + _problem_text(why, id)


## The leaf by the points waiting.
class LeafBadge extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(34, 34)

	func _draw() -> void:
		PassivePiece.draw_leaf(self, size / 2.0, 14.0, preload("res://art/style/kingdom.tres").stamina.lightened(0.2))
