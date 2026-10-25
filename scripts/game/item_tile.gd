class_name ItemTile
extends Button
## A button that is an ItemIcon: menus list items as tiles, with the name and
## numbers shown for the focused one (the mouse over a tile focuses it, so a
## stick, a finger and a pointer all see the same thing) and as the tooltip.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")

var icon_view: ItemIcon


func _init(side := 72) -> void:
	custom_minimum_size = Vector2(side, side)
	focus_mode = Control.FOCUS_ALL
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = STYLE.grace
	focus.set_border_width_all(3)
	focus.set_corner_radius_all(3)
	add_theme_stylebox_override("focus", focus)
	icon_view = ItemIcon.new()
	icon_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(icon_view)
	# The icon fills the tile and would cover the focus border, so the ring is
	# drawn by a layer above it.
	var ring := Control.new()
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.draw.connect(func():
		if has_focus():
			FocusRing.draw_on(ring, Rect2(Vector2.ZERO, ring.size)))
	focus_entered.connect(ring.queue_redraw)
	focus_exited.connect(ring.queue_redraw)
	add_child(ring)
	mouse_entered.connect(grab_focus)


## A tile showing `item` (null: an empty slot `slot`), with `tip` as its
## tooltip.
static func of(item, slot: int, tip := "", side := 72) -> ItemTile:
	var t := ItemTile.new(side)
	if item:
		t.icon_view.set_item(item)
	else:
		t.icon_view.set_empty(slot)
	t.tooltip_text = tip
	return t


## A tile showing Skill `a` (null: an empty Skill slot), with `tip` as its
## tooltip.
static func of_skill(a: ActionData, tip := "", side := 72) -> ItemTile:
	var t := ItemTile.new(side)
	if a:
		t.icon_view.set_skill(a)
	else:
		t.icon_view.set_empty_skill()
	t.tooltip_text = tip
	return t


## A tile showing archetype `a`.
static func of_archetype(a: ArchetypeData, tip := "", side := 72) -> ItemTile:
	var t := ItemTile.new(side)
	t.icon_view.set_archetype(a)
	t.tooltip_text = tip
	return t


## A tile showing gem `code` of `table`, `n` of them when given (>= 0).
static func of_gem(table: GemTable, code: int, n := -1, tip := "", side := 72) -> ItemTile:
	var t := ItemTile.new(side)
	t.icon_view.set_gem(table, code)
	t.icon_view.set_count(n)
	t.tooltip_text = tip
	return t


## A tile showing jewel `kind` (a ChestLoot.Jewel), `n` of them.
static func of_jewel(kind: int, n := -1, tip := "", side := 72) -> ItemTile:
	var t := ItemTile.new(side)
	t.icon_view.set_jewel(kind)
	t.icon_view.set_count(n)
	t.tooltip_text = tip
	return t
