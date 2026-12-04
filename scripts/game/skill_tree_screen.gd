class_name SkillTreeScreen
extends CanvasLayer
## A Skill's tree (trinity step 6b, docs/design/skill-upgrades.md): the Skill's level and
## experience, the points it has, its 8 nodes as tiles in rows (a node needs the one above it) and
## the budget meter shared by every equipped Skill. A (or a click) puts a point in the focused
## node, "Reset tree" gives them all back for free; points left alone follow the default path by
## themselves. Pad, keys, touch and mouse all work: every node is a Button on the MenuNav grid.

signal closed

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const NODE_SIZE := Vector2(196, 62)
## The side of a node's picture on its tile.
const ICON_SIDE := 40
const ROW_GAP := 22
const PIP_FULL := "●"
const PIP_EMPTY := "○"
## Where the frame of a pip row in a node's text starts; the Skill's own icon size.
const SKILL_TILE := 56

var sheet: CharacterSheet
var roster: CharacterRoster
var skill: ActionData
## The fighter the Skill is read for (its school stats are the budget, its slots the kit).
var fighter: FighterStats

var _plan := {}
var _tree_area: Control
var _lines: Control
var _buttons := {}
var _lines_key := -1.0
## How many nodes the equipped Skills have in all: the most the budget can ever pay for.
var _kit_nodes := 0
var _focus_id := ""
var _title: Label
var _xp_bar: ProgressBar
var _xp_text: Label
var _points: Label
var _budget: Control
var _budget_text: Label
var _detail_name: Label
var _detail: Label
var _say: Label
var _reset: Button
var _header_icon: Control
var _root: Control


## Opens the tree of `a` for `character` (`p`: the fighter it is equipped on, for the budget).
func open(character: CharacterSheet, character_roster: CharacterRoster, a: ActionData, p: FighterStats) -> void:
	sheet = character
	roster = character_roster
	skill = a
	fighter = p
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_refresh()
	_focus_first.call_deferred()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(STYLE.void_color, 0.85)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.theme = UiTheme.build(STYLE)
	add_child(dim)
	_root = dim
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var panel := PanelContainer.new()
	ViewFit.attach(panel)
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.custom_minimum_size = Vector2(620, 0)
	margin.add_child(column)

	# The Skill, its level and its experience.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	column.add_child(head)
	var tile := ItemTile.of_skill(skill, skill.display_name, SKILL_TILE)
	tile.focus_mode = Control.FOCUS_NONE
	head.add_child(tile)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 4)
	head.add_child(words)
	_title = Label.new()
	_title.theme_type_variation = &"TitleLabel"
	words.add_child(_title)
	_xp_bar = ProgressBar.new()
	_xp_bar.show_percentage = false
	_xp_bar.custom_minimum_size = Vector2(0, 14)
	words.add_child(_xp_bar)
	_xp_text = Label.new()
	_xp_text.add_theme_font_size_override("font_size", 13)
	_xp_text.add_theme_color_override("font_color", STYLE.grace)
	words.add_child(_xp_text)
	var points_box := HBoxContainer.new()
	points_box.add_theme_constant_override("separation", 6)
	head.add_child(points_box)
	if CardIcons.has_glyph("skill_point"):
		var icon := TextureRect.new()
		icon.texture = CardIcons.glyph("skill_point")
		icon.custom_minimum_size = Vector2(32, 32)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		points_box.add_child(icon)
	_points = Label.new()
	_points.theme_type_variation = &"TitleLabel"
	points_box.add_child(_points)

	# The budget meter: one cell for each node the four school stats pay for.
	var meter := HBoxContainer.new()
	meter.add_theme_constant_override("separation", 10)
	column.add_child(meter)
	_budget = Control.new()
	_budget.custom_minimum_size = Vector2(0, 22)
	_budget.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_budget.draw.connect(_draw_budget)
	meter.add_child(_budget)
	_budget_text = Label.new()
	_budget_text.add_theme_font_size_override("font_size", 13)
	meter.add_child(_budget_text)

	# The tree: a row of nodes for each depth.
	_tree_area = MarginContainer.new()
	column.add_child(_tree_area)
	_lines = Control.new()
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.draw.connect(_draw_lines)

	var detail_box := VBoxContainer.new()
	detail_box.add_theme_constant_override("separation", 2)
	detail_box.custom_minimum_size = Vector2(0, 74)
	column.add_child(detail_box)
	_detail_name = Label.new()
	_detail_name.add_theme_color_override("font_color", STYLE.grace_pale)
	detail_box.add_child(_detail_name)
	_detail = Label.new()
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_theme_font_size_override("font_size", 15)
	detail_box.add_child(_detail)
	_say = Label.new()
	_say.add_theme_font_size_override("font_size", 14)
	_say.add_theme_color_override("font_color", STYLE.grace)
	column.add_child(_say)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	_reset = Button.new()
	_reset.text = "Reset tree (free)"
	_reset.custom_minimum_size = Vector2(0, 44)
	_reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reset.pressed.connect(_on_reset)
	row.add_child(_reset)
	var close := Button.new()
	close.text = UiTheme.close_text("Esc / %s" % Gamepads.button_name(JOY_BUTTON_START))
	close.custom_minimum_size = Vector2(0, 44)
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close.pressed.connect(_close)
	row.add_child(close)
	MenuHints.attach(column, [MenuHints.Item.new("Spend a point", "A", "Enter", "Tap"), MenuHints.MOVE, MenuHints.BACK])


# --- Content ---

## The plan for the equipped Skills with this Skill in the kit, and everything drawn from it.
func _refresh() -> void:
	var kit: Array = []
	if fighter != null:
		kit.append_array(fighter.specials)
		kit.append_array(fighter.supers)
	var in_kit := false
	for k in kit:
		if k != null and k.data_path() == skill.data_path():
			in_kit = true
	if not in_kit:
		kit.append(skill)
	var budget := SkillUpgrades.budget_of(fighter) if fighter != null else SkillUpgrades.budget_of(sheet.fighter_stats())
	_plan = SkillUpgrades.plan(kit, sheet.upgrades, sheet.skill_levels(), sheet.tree_log, budget)
	_kit_nodes = 0
	for k in kit:
		_kit_nodes += SkillUpgrades.nodes(k).size()
	var xp := int(sheet.skill_xp.get(skill.data_path(), 0))
	var level := SkillUpgrades.level_of(xp)
	_title.text = "%s   Lv %d" % [skill.display_name, level]
	var prog := SkillUpgrades.progress(xp)
	_xp_bar.max_value = maxi(prog.y, 1)
	_xp_bar.value = prog.x if prog.y > 0 else 1
	_xp_text.text = "%d / %d XP" % [prog.x, prog.y] if prog.y > 0 else "Top level"
	_points.text = "%d" % sheet.points_left(skill)
	_points.tooltip_text = "Points left: they follow the default build until you spend them."
	_budget_text.text = "%d / %d" % [_active_count(), SkillUpgrades.nodes_paid(budget)]
	_budget_text.tooltip_text = "Budget %d: your Strength, Precision, Intelligence and Spirit added up. %d each active node." % [
		budget, SkillUpgrades.node_cost()]
	_budget.tooltip_text = _budget_text.tooltip_text
	_budget.set_meta("paid", SkillUpgrades.nodes_paid(budget))
	_budget.queue_redraw()
	_reset.disabled = sheet.upgrades.get(skill.data_path(), []).is_empty()
	_build_tree()
	if _focus_id != "" and _buttons.has(_focus_id):
		_grab.call_deferred(_focus_id)


## Nodes taken (with a point) across the equipped kit that count against the budget.
func _active_count() -> int:
	var n := 0
	for path in _plan:
		n += _distinct(_plan[path].picks).size()
	return n


func _taken_total() -> int:
	var n := 0
	for path in _plan:
		n += _distinct(_plan[path].all).size()
	return n


static func _distinct(ids: Array) -> Array:
	var out := []
	for id in ids:
		if id not in out:
			out.append(id)
	return out


func _depth_of(id: String) -> int:
	var d := 0
	var n := SkillUpgrades.node(skill, id)
	while not n.is_empty() and n.parent != "":
		d += 1
		n = SkillUpgrades.node(skill, str(n.parent))
	return d


func _build_tree() -> void:
	for c in _tree_area.get_children():
		if c != _lines:
			_tree_area.remove_child(c)
			c.queue_free()
	_buttons.clear()
	var nodes := SkillUpgrades.nodes(skill)
	var rows := {}
	var caps: Array = []
	for n in nodes:
		if SkillUpgrades.is_capstone(n):
			caps.append(n)
			continue
		var d := _depth_of(n.id)
		if not rows.has(d):
			rows[d] = []
		rows[d].append(n)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", ROW_GAP)
	_tree_area.add_child(box)
	if _lines.get_parent() == null:
		_tree_area.add_child(_lines)
	_tree_area.move_child(_lines, -1)
	var depths := rows.keys()
	depths.sort()
	var path := skill.data_path()
	var plan: Dictionary = _plan.get(path, {"picks": [], "all": [], "off": []})
	for d in depths:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 14)
		box.add_child(row)
		for n in rows[d]:
			var b := _node_button(n, plan)
			row.add_child(b)
			_buttons[str(n.id)] = b
	if not caps.is_empty():
		var pick := Label.new()
		pick.text = "Pick one"
		pick.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pick.add_theme_color_override("font_color", STYLE.grace_pale)
		box.add_child(pick)
		var cap_row := HBoxContainer.new()
		cap_row.alignment = BoxContainer.ALIGNMENT_CENTER
		cap_row.add_theme_constant_override("separation", 14)
		box.add_child(cap_row)
		for n in caps:
			var cell := VBoxContainer.new()
			cell.add_theme_constant_override("separation", 2)
			cap_row.add_child(cell)
			var b := _node_button(n, plan)
			cell.add_child(b)
			_buttons[str(n.id)] = b
			var style := _style_of(n)
			if not style.is_empty():
				var chip := Label.new()
				chip.text = str(style.name)
				chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				chip.add_theme_font_size_override("font_size", 13)
				chip.add_theme_color_override("font_color", _style_color(str(style.id)))
				chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
				cell.add_child(chip)
	if nodes.is_empty():
		var none := Label.new()
		none.text = "This Skill has no tree."
		box.add_child(none)
	_show_node(_focus_id)


## The connectors follow the tiles: redrawn whenever a tile has moved (the rows settle a frame or
## two after they are made, and the window fits itself to the screen).
func _process(_delta: float) -> void:
	if _root == null or _lines == null:
		return
	var key := 0.0
	for id in _buttons:
		var b: Control = _buttons[id]
		key += b.global_position.x * 3.0 + b.global_position.y * 7.0 + b.size.x
	if key != _lines_key:
		_lines_key = key
		_lines.queue_redraw()


## The play style `n` (a capstone) belongs to: {id, name, text}, empty when it has none.
func _style_of(n: Dictionary) -> Dictionary:
	var sid := str(n.get("style", ""))
	if sid == "":
		return {}
	for st in _styles():
		if str(st.id) == sid:
			return st
	return {}


## The styles of the class of the fighter this Skill is read for.
func _styles() -> Array:
	var arch := ""
	if sheet != null:
		arch = str(sheet.archetype)
	var all: Dictionary = SkillUpgrades.data().get("styles", {})
	var wanted := {}
	for n in SkillUpgrades.capstones(skill):
		wanted[str(n.get("style", ""))] = true
	if all.has(arch):
		for st in all[arch]:
			if wanted.has(str(st.id)):
				return all[arch]
	# no class known, or a Skill of another class: the class that lists this style
	for a in all:
		for st in all[a]:
			for n in SkillUpgrades.capstones(skill):
				if str(n.get("style", "")) == str(st.id):
					return all[a]
	return []


func _style_color(style_id: String) -> Color:
	var i := 0
	for st in _styles():
		if str(st.id) == style_id:
			break
		i += 1
	var colors := STYLE.family_colors
	return colors[i % colors.size()] if not colors.is_empty() else STYLE.grace


## Whether the player chose a capstone of this tree themselves (the default build's does not
## count: any of the three can still be taken in its place).
func _own_capstone() -> bool:
	return SkillUpgrades.capstone_taken(skill, sheet.upgrades.get(skill.data_path(), []))


## Whether capstone `n` can be taken now: the tree holds its points and no capstone is taken.
func _capstone_open(n: Dictionary, plan: Dictionary) -> bool:
	return SkillUpgrades.rank_of(plan.all, str(n.id)) > 0 or (
		plan.all.size() >= SkillUpgrades.capstone_points() and not _own_capstone())


func _node_button(n: Dictionary, plan: Dictionary) -> Button:
	var id: String = n.id
	var ranks := SkillUpgrades.rank_of(plan.all, id)
	var own := SkillUpgrades.rank_of(sheet.upgrades.get(skill.data_path(), []), id)
	var full := int(n.ranks)
	var b := Button.new()
	b.custom_minimum_size = NODE_SIZE
	b.clip_text = true
	b.add_theme_font_size_override("font_size", 16)
	var pips := ""
	for r in full:
		pips += PIP_FULL if r < ranks else PIP_EMPTY
	b.text = "%s\n%s" % [n.name, pips]
	# What the node does, as a picture: a capstone in its play style's color, a plain node in the
	# Skill's element.
	var tint := _style_color(str(n.get("style", ""))) if SkillUpgrades.is_capstone(n) else Color(SkillIcons.colors(STYLE, skill)[0])
	b.icon = TreeIcons.texture(n, tint)
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", ICON_SIDE)
	var off: bool = id in plan.off
	var reachable: bool = n.parent == "" or SkillUpgrades.rank_of(plan.all, str(n.parent)) > 0
	if SkillUpgrades.is_capstone(n):
		reachable = _capstone_open(n, plan)
		if ranks == 0 and _own_capstone():
			b.modulate = Color(1, 1, 1, 0.35)
			b.disabled = false
		elif ranks == 0 and not reachable:
			b.text += "\n%d points needed" % SkillUpgrades.capstone_points()
		elif ranks > 0 and own == 0:
			b.text += "\nDefault"
	if ranks == 0:
		if b.modulate.a == 1.0:
			b.modulate = Color(1, 1, 1, 0.8 if reachable else 0.5)
	elif off:
		# Taken, but the budget does not pay for it: red.
		b.modulate = Color(1.0, 0.55, 0.5)
		b.text += "  off"
	else:
		b.add_theme_color_override("font_color", STYLE.grace_pale)
		# Points the player spent are gold; the default path's are paler.
		b.modulate = Color(1, 1, 1) if own > 0 else Color(0.85, 0.9, 0.95)
	b.focus_entered.connect(func():
		_focus_id = id
		_show_node(id))
	b.pressed.connect(_on_node.bind(id))
	return b


func _show_node(id: String) -> void:
	if id == "" or _detail == null:
		return
	var n := SkillUpgrades.node(skill, id)
	if n.is_empty():
		return
	var plan: Dictionary = _plan.get(skill.data_path(), {"picks": [], "all": [], "off": []})
	var ranks := SkillUpgrades.rank_of(plan.all, id)
	_detail_name.text = "%s  %d / %d" % [n.name, ranks, int(n.ranks)]
	var lines := str(n.text)
	if id in plan.off:
		lines += "\nInactive: the budget pays for %d nodes." % SkillUpgrades.nodes_paid(
			SkillUpgrades.budget_of(fighter) if fighter != null else SkillUpgrades.budget_of(sheet.fighter_stats()))
	elif SkillUpgrades.is_capstone(n) and ranks == 0 and _own_capstone():
		lines += "\nYou took another capstone. Reset the tree to choose again."
	elif SkillUpgrades.is_capstone(n) and ranks == 0 and plan.all.size() < SkillUpgrades.capstone_points():
		lines += "\n%d points needed in this tree first." % SkillUpgrades.capstone_points()
	elif n.parent != "" and SkillUpgrades.rank_of(plan.all, str(n.parent)) == 0:
		lines += "\nNeeds %s first." % SkillUpgrades.node(skill, str(n.parent)).get("name", n.parent)
	else:
		var diff := SkillUpgrades.diff_lines(skill, plan.picks, id)
		if not diff.is_empty():
			lines += "\n" + "   ".join(diff)
	_detail.text = lines


# --- Actions ---

func _on_node(id: String) -> void:
	if sheet.pick_toward(skill, id):
		SoundPlayer.sfx(&"ui_select")
		sheet.note_quest("skill_tree_set")
		roster.save()
		_say.text = ""
		_focus_id = id
		_refresh()
	else:
		SoundPlayer.sfx(&"ui_error")
		var plan: Dictionary = _plan.get(skill.data_path(), {"all": []})
		if SkillUpgrades.rank_of(sheet.upgrades.get(skill.data_path(), []), id) >= SkillUpgrades.max_rank(skill, id):
			_say.text = "That node is full."
		elif SkillUpgrades.is_capstone(SkillUpgrades.node(skill, id)) and _own_capstone():
			_say.text = "You took another capstone. Reset the tree to choose again."
		elif SkillUpgrades.is_capstone(SkillUpgrades.node(skill, id)) and plan.all.size() < SkillUpgrades.capstone_points():
			_say.text = "%d points needed in this tree first." % SkillUpgrades.capstone_points()
		elif sheet.points_left(skill) <= 0:
			_say.text = "No points left: this Skill levels as it hits and heals."
		else:
			_say.text = "Not enough points to reach it."
		if plan.all.is_empty():
			_say.text = "Level 2 gives the first point."


func _on_reset() -> void:
	sheet.reset_tree(skill)
	sheet.note_quest("skill_tree_set")
	roster.save()
	SoundPlayer.sfx(&"ui_back")
	_say.text = "Your points follow the default path again."
	_refresh()


func _grab(id: String) -> void:
	var b: Control = _buttons.get(id)
	if b != null and is_instance_valid(b) and b.is_inside_tree():
		b.grab_focus()


func _focus_first() -> void:
	var first: Button = _buttons.get(_focus_id) if _focus_id != "" else null
	if first == null:
		for id in _buttons:
			first = _buttons[id]
			break
	if first != null and first.is_inside_tree():
		first.grab_focus()
	elif _reset != null and _reset.is_inside_tree():
		_reset.grab_focus()


func _input(event: InputEvent) -> void:
	if _root == null:
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed
			and event.button_index == JOY_BUTTON_START):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	if _root == null:
		return
	_root = null
	SoundPlayer.sfx(&"ui_back")
	closed.emit()
	queue_free()


# --- Drawing ---

## The budget: a cell for each node the stats pay for; gold when a node uses it, red for the
## nodes taken past it, a hollow cell when it is free.
func _draw_budget() -> void:
	var paid: int = int(_budget.get_meta("paid", 0))
	var taken := _taken_total()
	var cells := maxi(maxi(mini(paid, _kit_nodes), taken), 1)
	var size_px := _budget.size
	var gap := 3.0
	var w := minf((size_px.x - gap * (cells - 1)) / cells, 34.0)
	for i in cells:
		var r := Rect2(Vector2(i * (w + gap), 2), Vector2(w, size_px.y - 4))
		if i < taken and i < paid:
			_budget.draw_rect(r, STYLE.grace)
		elif i < taken:
			_budget.draw_rect(r, Color(0.8, 0.28, 0.25))
		elif i < paid:
			_budget.draw_rect(r, STYLE.grace_dark, false, 2.0)
		else:
			_budget.draw_rect(r, STYLE.stone_light, false, 1.0)


func _draw_lines() -> void:
	for n in SkillUpgrades.nodes(skill):
		if n.parent == "" or not _buttons.has(str(n.id)) or not _buttons.has(str(n.parent)):
			continue
		var a: Control = _buttons[str(n.parent)]
		var b: Control = _buttons[str(n.id)]
		var inverse := _lines.get_global_transform().affine_inverse()
		var from: Vector2 = inverse * (a.get_global_rect().position + Vector2(a.size.x / 2.0, a.size.y))
		var to: Vector2 = inverse * (b.get_global_rect().position + Vector2(b.size.x / 2.0, 0))
		_lines.draw_line(from, to, STYLE.grace_dark, 2.0)
