class_name MenuNav
extends Node
## One way to move through every menu with the D-pad, the left stick and the
## arrow keys, loaded as the MenuNavigation autoload. Godot's own focus steps
## pick "the closest control in that direction", which jumps around when
## rows have different widths. This reads the menu as a grid instead:
## - Items are grouped into rows by where they sit on screen; a row is
##   ordered left to right.
## - Left and right move along the row and wrap around its ends.
## - Up and down move to the row above or below and wrap from the first row
##   to the last. They keep the column you were in: going down a short row
##   and back up lands where you started.
## - Sliders (left and right change the value), text fields, lists and an
##   open drop-down keep their own left and right.
## - On a page with a single row and a scrolling window (Info), up and down
##   scroll the window.
## LT and RT jump to the zone on the left or right (crafting's two columns).
## Tabs: each screen with tabs switches them with the shoulder buttons.
## Accept and back: A / Enter and B / Esc, on every menu.
## The mouse: the pointer moving onto a button, tile or slider focuses it, so
## hovering shows what the pad's focus shows (names, details, the ring), and
## the pad or keys carry on from where the pointer was.

## Pixels a scroll step moves.
const SCROLL_STEP := 120
## A row takes an item whose center is within this share of the smaller
## height away from the row's center.
const ROW_TOLERANCE := 0.5

## How far a trigger is pulled to count as a press.
const TRIGGER_PRESS := 0.6

const DIRECTIONS := ["ui_up", "ui_down", "ui_left", "ui_right"]

## The control focused after the last move, and the x its column is at.
var _last: Control
var _anchor_x := 0.0
## Which triggers are held, so one press jumps once.
var _trigger_down := {}

## True while the pointer (not a key or the pad) is moving the focus. A screen
## that scrolls to its focused item by itself skips that then, so a list never
## jumps under the pointer.
static var by_mouse := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		# A finger's emulated mouse and a drag (a slider, a scroll bar) are not hovering.
		if event.device != InputEvent.DEVICE_ID_EMULATION and event.button_mask == 0:
			_hover_focus.call_deferred()
		return
	var side := trigger_side(event)
	if side != 0:
		_jump_zone(side)
		return
	var dir := direction_of(event)
	if dir == "":
		return
	var current := get_viewport().gui_get_focus_owner()
	if current == null or not handles(current, dir):
		return
	var items := focusables(top_control(current))
	var at := items.find(current)
	if at < 0:
		return
	if current != _last:
		_anchor_x = current.get_global_rect().get_center().x
	var grid := grid_of(items)
	var rects: Array[Rect2] = grid.rects
	var to := pick(rects, at, dir, _anchor_x, grid.zones, grid.zone_rects)
	if to < 0:
		# Nothing else in that direction: a page with one row scrolls.
		if dir == "ui_up" or dir == "ui_down":
			var scroll := scroll_in(top_control(current))
			if scroll:
				scroll.scroll_vertical += SCROLL_STEP * (1 if dir == "ui_down" else -1)
				get_viewport().set_input_as_handled()
		elif dir == "ui_left" or dir == "ui_right":
			get_viewport().set_input_as_handled()
		return
	var target: Control = items[to]
	if dir == "ui_left" or dir == "ui_right":
		_anchor_x = rects[to].get_center().x
	show_in_scroll(target)
	target.grab_focus()
	_last = target
	get_viewport().set_input_as_handled()


## Focuses what the pointer is on. Deferred from the motion event, so the
## viewport already knows what is hovered.
func _hover_focus() -> void:
	var view := get_viewport()
	var current := view.gui_get_focus_owner()
	# Typing keeps its field. (A button on a fight's HUD has no focus stop,
	# FOCUS_NONE, so hovering it never arms A or Enter.)
	if current is LineEdit or current is TextEdit:
		return
	var over := hover_target(view.gui_get_hovered_control())
	if over == null or over == current:
		return
	# No scroll on hover: follow_focus would pull a half-seen row under the pointer.
	var held: Array[ScrollContainer] = []
	var node := over.get_parent()
	while node:
		if node is ScrollContainer and node.follow_focus:
			node.follow_focus = false
			held.append(node)
		node = node.get_parent()
	by_mouse = true
	over.grab_focus()
	by_mouse = false
	for scroll in held:
		scroll.follow_focus = true


## The control a hovering pointer focuses: the hovered control or the nearest
## one around it that a menu step can land on (a tile under its icon). Text
## fields and readers are left alone: they take focus by a click.
static func hover_target(hovered: Control) -> Control:
	var node: Node = hovered
	while node is Control:
		if is_focusable(node):
			if node is LineEdit or node is TextEdit or node is RichTextLabel \
					or node is ItemList or node is Tree:
				return null
			return node
		node = node.get_parent()
	return null


## -1 when the event is the left trigger pressed past `TRIGGER_PRESS`, 1 for the
## right one, else 0. Releasing in between re-arms it.
func trigger_side(event: InputEvent) -> int:
	if not (event is InputEventJoypadMotion):
		return 0
	var side := 0
	if event.axis == JOY_AXIS_TRIGGER_LEFT:
		side = -1
	elif event.axis == JOY_AXIS_TRIGGER_RIGHT:
		side = 1
	if side == 0:
		return 0
	var down: bool = event.axis_value > TRIGGER_PRESS
	var was: bool = _trigger_down.get(side, false)
	_trigger_down[side] = down
	return side if down and not was else 0


## LT / RT: jumps to the zone on the left or right (a menu with two areas, like
## crafting), landing on the item level with the one focused.
func _jump_zone(side: int) -> void:
	var current := get_viewport().gui_get_focus_owner()
	if current == null:
		return
	var items := focusables(top_control(current))
	var at := items.find(current)
	if at < 0:
		return
	var grid := grid_of(items)
	var to := zone_jump(grid.rects, at, side, grid.zones, grid.zone_rects)
	if to < 0:
		return
	show_in_scroll(items[to])
	items[to].grab_focus()
	_last = items[to]
	_anchor_x = grid.rects[to].get_center().x
	get_viewport().set_input_as_handled()


## The item in the next zone to the left (`side` -1) or right (1) of the zone of
## item `at`, the one nearest its height; -1 when there is no such zone.
static func zone_jump(rects: Array[Rect2], at: int, side: int, zones: Array[int], zone_rects: Dictionary) -> int:
	var z: int = zones[at] if at < zones.size() else 0
	if not zone_rects.has(z):
		return -1
	var x: float = zone_rects[z].get_center().x
	var best_zone := -1
	var best_gap := INF
	for other in zone_rects:
		var gap: float = (zone_rects[other].get_center().x - x) * side
		if other != z and gap > 0.0 and gap < best_gap:
			best_gap = gap
			best_zone = other
	if best_zone < 0:
		return -1
	var best := -1
	var best_dy := INF
	var best_dx := INF
	for i in rects.size():
		if (zones[i] if i < zones.size() else 0) != best_zone:
			continue
		var dy: float = absf(rects[i].get_center().y - rects[at].get_center().y)
		var dx: float = absf(rects[i].get_center().x - rects[at].get_center().x)
		# Level with the item; of tiles equally level, the nearest across.
		if dy < best_dy or (dy == best_dy and dx < best_dx):
			best_dy = dy
			best_dx = dx
			best = i
	return best


## "ui_up", "ui_down", "ui_left" or "ui_right" when the event is a press of
## one (key, D-pad, or the stick's step), else "".
static func direction_of(event: InputEvent) -> String:
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventAction):
		return ""
	for action in DIRECTIONS:
		if event.is_action_pressed(action, true):
			return action
	return ""


## Whether the menu grid moves focus for this control and direction. Text
## fields, lists and sliders keep the directions they use themselves.
static func handles(control: Control, dir: String) -> bool:
	var horizontal := dir == "ui_left" or dir == "ui_right"
	if control is TextEdit or control is ItemList or control is Tree or control is RichTextLabel:
		return false
	if horizontal and (control is LineEdit or control is Slider or control is SpinBox):
		return false
	if control is OptionButton and control.get_popup().visible:
		return false
	return not control.has_meta("own_arrows")


## The screen a control belongs to: its topmost Control ancestor.
static func top_control(control: Control) -> Control:
	var top := control
	while top.get_parent() is Control:
		top = top.get_parent()
	return top


## Every control in a screen that a menu step can land on.
static func focusables(root: Control) -> Array[Control]:
	var found: Array[Control] = []
	_collect(root, found)
	return found


static func _collect(node: Node, found: Array[Control]) -> void:
	if node is CanvasItem and not node.visible:
		return
	if node is Control and is_focusable(node):
		found.append(node)
	for child in node.get_children():
		_collect(child, found)


static func is_focusable(c: Control) -> bool:
	if c.focus_mode != Control.FOCUS_ALL or c is ScrollContainer or not c.is_visible_in_tree() \
			or not c.can_process():
		return false
	if "disabled" in c and c.disabled:
		return false
	return c.size.x > 0.0 and c.size.y > 0.0


## Where a set of controls sit: {rects, zones, zone_rects} for `rows_of` and `pick`.
static func grid_of(items: Array[Control]) -> Dictionary:
	var rects: Array[Rect2] = []
	var zones: Array[int] = []
	var zone_rects := {}
	for c in items:
		rects.append(c.get_global_rect())
		var z := zone_of(c)
		zones.append(z.get_instance_id() if z else 0)
		if z:
			zone_rects[z.get_instance_id()] = z.get_global_rect()
	return {"rects": rects, "zones": zones, "zone_rects": zone_rects}


## Marks a container as a zone of its own: its items form rows apart from the
## rest of the screen (a side panel beside a list). Scrolling windows always are.
static func mark_zone(node: Control) -> void:
	node.set_meta("menu_zone", true)


## The zone a control sits in: its nearest scrolling window or marked
## container, or null for the loose rest of the screen.
static func zone_of(control: Control) -> Control:
	var node := control.get_parent()
	while node is Control:
		if node is ScrollContainer or node.has_meta("menu_zone"):
			return node
		node = node.get_parent()
	return null


static func scroll_in(root: Node) -> ScrollContainer:
	if root is ScrollContainer and root.is_visible_in_tree():
		return root
	for child in root.get_children():
		var found := scroll_in(child)
		if found:
			return found
	return null


## Scrolls the windows around a control so it can be seen.
static func show_in_scroll(control: Control) -> void:
	var node: Node = control.get_parent()
	while node:
		if node is ScrollContainer:
			node.ensure_control_visible(control)
		node = node.get_parent()


## The rows of a set of rectangles: indices grouped by zone and height, each
## row from left to right. Rows run top to bottom by where their zone starts,
## then by height (a scrolling window's rows follow each other). `zones`
## gives each item's zone (see `zone_of`); `zone_rects` the area of the zones
## that have one.
static func rows_of(rects: Array[Rect2], zones: Array[int] = [], zone_rects := {}) -> Array:
	var zone := func(i: int) -> int: return zones[i] if i < zones.size() else 0
	var order := range(rects.size())
	order.sort_custom(func(a, b):
		var za: int = zone.call(a)
		var zb: int = zone.call(b)
		if za != zb:
			return za < zb
		var ya := rects[a].get_center().y
		var yb := rects[b].get_center().y
		return ya < yb or (ya == yb and rects[a].position.x < rects[b].position.x))
	var rows: Array = []
	var row_y := 0.0
	var row_h := 0.0
	for i in order:
		var r := rects[i]
		if not rows.is_empty() and zone.call(rows[-1][0]) == zone.call(i) \
				and absf(r.get_center().y - row_y) <= ROW_TOLERANCE * minf(r.size.y, row_h):
			rows[-1].append(i)
			row_h = minf(row_h, r.size.y)
		else:
			rows.append([i])
			row_y = r.get_center().y
			row_h = r.size.y
	for row in rows:
		row.sort_custom(func(a, b): return rects[a].position.x < rects[b].position.x)
	var top := func(row: Array) -> float:
		var z: int = zone.call(row[0])
		return zone_rects[z].position.y if zone_rects.has(z) else rects[row[0]].get_center().y
	rows.sort_custom(func(a, b):
		var ta: float = top.call(a)
		var tb: float = top.call(b)
		if ta != tb:
			return ta < tb
		var za: int = zone.call(a[0])
		var zb: int = zone.call(b[0])
		if za != zb:
			return rects[a[0]].position.x < rects[b[0]].position.x
		return rects[a[0]].get_center().y < rects[b[0]].get_center().y)
	return rows


## The item a step leads to from item `at`, or -1 to stay. `anchor_x` is the
## column that up and down keep. At the end of a row, left and right cross
## into the next zone on that side that is level with the item (a window
## beside a window), else wrap around the row.
static func pick(rects: Array[Rect2], at: int, dir: String, anchor_x: float,
		zones: Array[int] = [], zone_rects := {}) -> int:
	var rows := rows_of(rects, zones, zone_rects)
	var ri := 0
	var pos := 0
	for r in rows.size():
		var p: int = rows[r].find(at)
		if p >= 0:
			ri = r
			pos = p
	if dir == "ui_left" or dir == "ui_right":
		var row: Array = rows[ri]
		var step := 1 if dir == "ui_right" else -1
		if pos + step >= 0 and pos + step < row.size():
			return row[pos + step]
		var across := _across(rects, rows, ri, step, zones, zone_rects)
		if across >= 0:
			return across
		if row.size() < 2:
			return -1
		return row[posmod(pos + step, row.size())]
	var chain := _chain(rects, rows, ri, anchor_x, zones, zone_rects)
	var here: int = chain.find(ri)
	if chain.size() < 2:
		return -1
	var next: Array = rows[chain[posmod(here + (1 if dir == "ui_down" else -1), chain.size())]]
	return _nearest_x(rects, next, anchor_x)


## The rows up and down walk through from row `ri`, top to bottom: inside a
## zone, its own rows with the loose rows above and below it; from a loose
## row, the loose rows with the zone under the column `anchor_x` between them.
static func _chain(rects: Array[Rect2], rows: Array, ri: int, anchor_x: float, zones: Array[int],
		zone_rects: Dictionary) -> Array:
	var z: int = zones[rows[ri][0]] if rows[ri][0] < zones.size() else 0
	var pane := z
	if pane == 0:
		var best := INF
		for other in zone_rects:
			var area: Rect2 = zone_rects[other]
			var gap := maxf(maxf(area.position.x - anchor_x, anchor_x - area.end.x), 0.0)
			if gap < best:
				best = gap
				pane = other
	var chain := []
	for k in rows.size():
		var rz: int = zones[rows[k][0]] if rows[k][0] < zones.size() else 0
		if rz == pane and pane != 0:
			chain.append(k)
		elif rz == 0:
			var y: float = rects[rows[k][0]].get_center().y
			if pane == 0 or y < zone_rects[pane].position.y or y > zone_rects[pane].end.y:
				chain.append(k)
	return chain


static func _nearest_x(rects: Array[Rect2], row: Array, x: float) -> int:
	var best: int = row[0]
	for i in row:
		if absf(rects[i].get_center().x - x) < absf(rects[best].get_center().x - x):
			best = i
	return best


## The item in the zone beside a row's end (`step` -1 left, 1 right) that is
## level with the row, or -1.
static func _across(rects: Array[Rect2], rows: Array, ri: int, step: int, zones: Array[int],
		zone_rects: Dictionary) -> int:
	var here: Rect2 = rects[rows[ri][0]]
	var z: int = zones[rows[ri][0]] if rows[ri][0] < zones.size() else 0
	var y := here.get_center().y
	var best_zone := -1
	var best_gap := INF
	var edge: float = rects[rows[ri][-1 if step > 0 else 0]].get_center().x
	for other in zone_rects:
		var area: Rect2 = zone_rects[other]
		if other == z or y < area.position.y or y > area.end.y:
			continue
		var gap := (area.get_center().x - edge) * step
		if gap > 0.0 and gap < best_gap:
			best_gap = gap
			best_zone = other
	if best_zone < 0:
		return -1
	var best_row: Array = []
	for row in rows:
		if (zones[row[0]] if row[0] < zones.size() else 0) != best_zone:
			continue
		if best_row.is_empty() or absf(rects[row[0]].get_center().y - y) < absf(rects[best_row[0]].get_center().y - y):
			best_row = row
	if best_row.is_empty():
		return -1
	return best_row[0] if step > 0 else best_row[-1]
