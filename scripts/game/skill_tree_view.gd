class_name SkillTreeView
extends HBoxContainer
## The Skill upgrade tree (docs/design/skill-upgrades.md): on the left the
## character's Skills of one kind, equipped ones first, each with a pip for
## every tier taken; on the right the chosen Skill's tree, read left to right
## (tier I, tier II, Mutation) with lines between the nodes, and under it what
## the focused node does to this Skill's own numbers. A node is gold when taken,
## bright when it can be picked now, dim when it is closed or later. With
## `can_pick` the host is told (`picked`) and rebuilds the view; without it the
## tree is only read (the Armory).

signal picked(skill: ActionData, node_id: String)

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const NODE_SIZE := Vector2(232, 60)
const COLUMN_GAP := 272
const ROW_GAP := 68.0
## Where each node sits: its column (tier) and row. Mutations take a row each,
## a tier II node sits between its two Mutations and a tier I node between its two.
const SLOTS := {"a": Vector2(0, 1.5), "b": Vector2(0, 5.5), "a1": Vector2(1, 0.5), "a2": Vector2(1, 2.5),
	"b1": Vector2(1, 4.5), "b2": Vector2(1, 6.5), "a1m": Vector2(2, 0), "a1n": Vector2(2, 1),
	"a2m": Vector2(2, 2), "a2n": Vector2(2, 3), "b1m": Vector2(2, 4), "b1n": Vector2(2, 5),
	"b2m": Vector2(2, 6), "b2n": Vector2(2, 7)}
const TIER_NAMES := ["Tier I", "Tier II", "Mutation"]

var sheet: CharacterSheet
var kind: CharacterSheet.Kind = CharacterSheet.Kind.SPECIAL
var can_pick := true
## The Skill whose tree is shown.
var skill: ActionData
var _list: VBoxContainer
var _canvas: Control
var _header: VBoxContainer
var _detail_title: Label
var _detail_text: Label
var _detail_lines: Label
var _buttons := {}
## What the equipped Skills are, in the character's order, to sort them first.
var _equipped: Array[ActionData] = []


## Shows `c`'s Skills of `of_kind`. `selected` opens that Skill's tree first
## (the first equipped Skill that can still be upgraded when omitted).
func setup(c: CharacterSheet, of_kind: CharacterSheet.Kind, picking: bool, selected: ActionData = null) -> void:
	sheet = c
	kind = of_kind
	can_pick = picking
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_equipped.clear()
	for a in c.set_skills:
		if a != null:
			_equipped.append(a)
	add_theme_constant_override("separation", 14)
	var known := _sorted_known()
	if selected == null or selected not in known:
		selected = known[0] if not known.is_empty() else null
	skill = selected
	_build_list(known)
	_build_tree()
	_wire_focus()


## Spatial pad navigation. The grid in MenuNav reads every node as a row of its
## own (they sit half a row apart), so Left / Right did nothing and Up / Down
## zigzagged. Here the buttons keep their arrows: Left goes to the node before
## (tier I: back to the Skill list), Right to the first node after, Up / Down to
## the neighbour in the same column; the list goes up and down and Right enters
## the tree. Dead ends stay put.
func _wire_focus() -> void:
	var list_buttons: Array[Button] = []
	if _list != null:
		for child in _list.get_children():
			if child is Button:
				list_buttons.append(child)
	var current: Button = null
	for b in list_buttons:
		b.set_meta("own_arrows", true)
		b.focus_neighbor_left = NodePath(".")
		b.focus_neighbor_top = NodePath(".")
		b.focus_neighbor_bottom = NodePath(".")
		if b.has_theme_color_override("font_color"):
			current = b
	for i in list_buttons.size():
		if i > 0:
			list_buttons[i].focus_neighbor_top = list_buttons[i].get_path_to(list_buttons[i - 1])
		if i < list_buttons.size() - 1:
			list_buttons[i].focus_neighbor_bottom = list_buttons[i].get_path_to(list_buttons[i + 1])
	if _buttons.is_empty():
		for b in list_buttons:
			b.focus_neighbor_right = NodePath(".")
		return
	var entry: Button = _buttons.get("a")
	var next := SkillUpgrades.choices(sheet.upgrade_picks(skill))
	if not next.is_empty() and _buttons.has(next[0]):
		entry = _buttons[next[0]]
	for b in list_buttons:
		b.focus_neighbor_right = b.get_path_to(entry)
	for id in _buttons:
		var b: Button = _buttons[id]
		b.set_meta("own_arrows", true)
		var column: Array[String] = []
		for other in _buttons:
			if SLOTS[other].x == SLOTS[id].x:
				column.append(other)
		column.sort_custom(func(p: String, q: String) -> bool: return SLOTS[p].y < SLOTS[q].y)
		var at := column.find(id)
		b.focus_neighbor_top = b.get_path_to(_buttons[column[at - 1]]) if at > 0 else NodePath(".")
		b.focus_neighbor_bottom = b.get_path_to(_buttons[column[at + 1]]) if at < column.size() - 1 else NodePath(".")
		var parent_id: String = id.substr(0, id.length() - 1)
		if id.length() > 1 and _buttons.has(parent_id):
			b.focus_neighbor_left = b.get_path_to(_buttons[parent_id])
		elif current != null:
			b.focus_neighbor_left = b.get_path_to(current)
		else:
			b.focus_neighbor_left = NodePath(".")
		# Right: the first child that exists, preferring the one on the taken path.
		var child: Button = null
		for suffix in (["1", "2"] if id.length() == 1 else ["m", "n"]):
			if child == null and _buttons.has(id + suffix):
				child = _buttons[id + suffix]
		b.focus_neighbor_right = b.get_path_to(child) if child != null else NodePath(".")


func _sorted_known() -> Array[ActionData]:
	var out: Array[ActionData] = []
	out.assign(sheet.learned(kind))
	# Equipped first, then the Skills with a tree still open, then Skills that need no stats last.
	out.sort_custom(func(a: ActionData, b: ActionData) -> bool:
		return _rank(a) < _rank(b))
	return out


func _rank(a: ActionData) -> int:
	var score := 0 if a in _equipped else 10
	score += 0 if sheet.can_upgrade(a) else 5
	score += 0 if a.has_requirements() else 2
	return score + (1 if sheet.upgrade_picks(a).is_empty() else 0)


func _build_list(known: Array[ActionData]) -> void:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(250, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	scroll.add_child(_list)
	var first: Button = null
	for a in known:
		var b := Button.new()
		b.toggle_mode = false
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 52)
		b.pressed.connect(_select.bind(a))
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.add_theme_constant_override("separation", 8)
		b.add_child(row)
		var icon := ItemIcon.new()
		icon.custom_minimum_size = Vector2(44, 44)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.set_skill(a)
		row.add_child(icon)
		var words := Label.new()
		words.text = "%s\n%s" % [a.display_name, pips(sheet.upgrade_picks(a)) + ("  equipped" if a in _equipped else "")]
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_theme_font_size_override("font_size", 14)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.clip_text = true
		row.add_child(words)
		if a == skill:
			b.add_theme_color_override("font_color", STYLE.grace)
			words.add_theme_color_override("font_color", STYLE.grace)
			first = b
		_list.add_child(b)
	if first != null:
		first.call_deferred("grab_focus")


## "●●○" for the tiers taken of a tree 3 deep.
static func pips(picks: Array) -> String:
	var out := ""
	for i in SkillUpgrades.DEPTH:
		out += "●" if i < picks.size() else "○"
	return out


func _select(a: ActionData) -> void:
	setup(sheet, kind, can_pick, a)


func _build_tree() -> void:
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	add_child(right)
	MenuNav.mark_zone(right)
	if skill == null:
		var none := Label.new()
		none.text = "No %s learned yet." % CharacterSheet.KIND_NAMES[kind]
		right.add_child(none)
		return
	var picks := sheet.upgrade_picks(skill)
	_header = VBoxContainer.new()
	right.add_child(_header)
	var title := Label.new()
	title.text = skill.display_name
	title.theme_type_variation = &"TitleLabel"
	title.add_theme_color_override("font_color", STYLE.grace)
	_header.add_child(title)
	var tags := Label.new()
	var purpose := SkillPurposes.name_for(skill)
	tags.text = purpose
	tags.add_theme_font_size_override("font_size", 14)
	tags.add_theme_color_override("font_color", STYLE.grace_pale)
	_header.add_child(tags)
	var heads := HBoxContainer.new()
	right.add_child(heads)
	for t in 3:
		var head := Label.new()
		head.text = TIER_NAMES[t]
		head.custom_minimum_size = Vector2(COLUMN_GAP, 0)
		head.add_theme_font_size_override("font_size", 14)
		head.add_theme_color_override("font_color", STYLE.grace_pale)
		heads.add_child(head)
	_canvas = TreeLines.new()
	_canvas.custom_minimum_size = Vector2(COLUMN_GAP * 2 + NODE_SIZE.x + 4, ROW_GAP * 7 + NODE_SIZE.y)
	right.add_child(_canvas)
	_buttons.clear()
	for id in SLOTS:
		var node := SkillUpgrades.node(skill, id)
		if node.is_empty():
			continue
		var b := _node_button(id, node, picks)
		_canvas.add_child(b)
		_buttons[id] = b
	_canvas.set("rects", _rects())
	_canvas.set("picks", picks)
	_canvas.set("grace", STYLE.grace)
	_canvas.set("dim", STYLE.stone_light)
	# What the focused node does sits in the free space of the tier I column.
	var detail := PanelContainer.new()
	detail.position = Vector2(0, ROW_GAP * 2.6)
	detail.size = Vector2(NODE_SIZE.x, ROW_GAP * 2.8)
	detail.custom_minimum_size = detail.size
	_canvas.add_child(detail)
	var box := VBoxContainer.new()
	detail.add_child(box)
	_detail_title = Label.new()
	_detail_title.theme_type_variation = &"TitleLabel"
	_detail_title.add_theme_font_size_override("font_size", 16)
	_detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_detail_title)
	_detail_text = Label.new()
	_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_text.add_theme_font_size_override("font_size", 13)
	box.add_child(_detail_text)
	_detail_lines = Label.new()
	_detail_lines.add_theme_color_override("font_color", STYLE.grace_pale)
	_detail_lines.add_theme_font_size_override("font_size", 13)
	_detail_lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_detail_lines)
	var next := SkillUpgrades.choices(picks)
	_show_detail(next[0] if not next.is_empty() else "a")


func _position_of(id: String) -> Vector2:
	var slot: Vector2 = SLOTS[id]
	return Vector2(slot.x * COLUMN_GAP, slot.y * ROW_GAP)


func _rects() -> Dictionary:
	var out := {}
	for id in SLOTS:
		out[id] = Rect2(_position_of(id), NODE_SIZE)
	return out


## taken, next (can be picked now), closed (the other branch was taken) or later.
func _state(id: String, picks: Array) -> String:
	if id in picks:
		return "taken"
	if id in SkillUpgrades.choices(picks):
		return "next"
	# Closed when a pick of an earlier tier is not an ancestor of this node.
	for i in mini(id.length(), picks.size()):
		if str(picks[i]) != id.substr(0, i + 1):
			return "closed"
	return "later"


func _node_button(id: String, node: Dictionary, picks: Array) -> Button:
	var state := _state(id, picks)
	var b := Button.new()
	b.position = _position_of(id)
	b.size = NODE_SIZE
	b.custom_minimum_size = NODE_SIZE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.text = "%s\n%s" % [node["name"], str(node["text"])]
	b.add_theme_font_size_override("font_size", 12)
	match state:
		"taken":
			b.add_theme_color_override("font_color", STYLE.grace)
			b.add_theme_color_override("font_hover_color", STYLE.grace)
			b.add_theme_color_override("font_focus_color", STYLE.grace)
			b.text = "● " + b.text
		"next":
			b.add_theme_color_override("font_color", STYLE.bone)
		_:
			b.modulate = Color(1, 1, 1, 0.5)
	b.set_meta("state", state)
	b.focus_entered.connect(_show_detail.bind(id))
	b.mouse_entered.connect(_show_detail.bind(id))
	b.pressed.connect(_press.bind(id))
	return b


func _show_detail(id: String) -> void:
	if skill == null or _detail_title == null:
		return
	var node := SkillUpgrades.node(skill, id)
	if node.is_empty():
		return
	var picks := sheet.upgrade_picks(skill)
	var state := _state(id, picks)
	_detail_title.text = "%s  (%s)" % [node["name"], TIER_NAMES[int(node["tier"]) - 1]]
	_detail_text.text = str(node["text"])
	var lines: Array[String] = []
	match state:
		"taken":
			lines.append("Taken.")
			lines.assign(lines + SkillUpgrades.diff_lines(skill, picks.slice(0, picks.find(id)), id))
		"next":
			lines.assign(SkillUpgrades.diff_lines(skill, picks, id))
			lines.append("Press to take it." if can_pick else "Pick it at the Trainer when you level up.")
		"closed":
			lines.append("Closed: you took the other branch of this tier.")
		_:
			lines.append("Take the tier before it first.")
	_detail_lines.text = "\n".join(lines)


func _press(id: String) -> void:
	if skill == null:
		return
	if _state(id, sheet.upgrade_picks(skill)) != "next" or not can_pick:
		SoundPlayer.sfx(&"ui_error", 0.6)
		return
	SoundPlayer.sfx(&"ui_select")
	picked.emit(skill, id)


## The lines between a node and the nodes after it, gold along the taken path.
class TreeLines extends Control:
	var rects := {}
	var picks: Array = []
	var grace := Color.GOLD
	var dim := Color.GRAY

	func _draw() -> void:
		for id in rects:
			var child_ids: Array = []
			if id.length() == 1:
				child_ids = [id + "1", id + "2"]
			elif id.length() == 2:
				child_ids = [id + "m", id + "n"]
			for child in child_ids:
				var from: Rect2 = rects[id]
				var to: Rect2 = rects[child]
				var taken: bool = id in picks and child in picks
				var a := Vector2(from.end.x, from.get_center().y)
				var b := Vector2(to.position.x, to.get_center().y)
				var mid := (a.x + b.x) / 2.0
				draw_polyline(PackedVector2Array([a, Vector2(mid, a.y), Vector2(mid, b.y), b]),
					grace if taken else dim, 3.0 if taken else 2.0)
