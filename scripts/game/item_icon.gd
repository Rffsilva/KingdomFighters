class_name ItemIcon
extends Control
## An item's icon in its frame, drawn square at whatever size the node has:
## an ink tile with a rim in the color of its rarity, the item's icon
## (ItemIcons), the gear tier as pips along the bottom, the +level at the
## bottom right and the gem sockets down the right edge (filled or empty).
## Gear that is locked (its requirements aren't met) is dimmed under a
## padlock; armor that is too heavy to wear has a weight on it; what is worn
## has a gold check. Display only: it never takes the mouse (ItemTile does).

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")

var texture: Texture2D
## An empty slot: its silhouette drawn dim instead of an item.
var ghost := false
var rarity := 0
var tier := 0
var gear_level := 0
var sockets := 0
var gems := 0
var locked := false
var too_heavy := false
var equipped := false
## The slot being edited: a gold wash behind the icon.
var selected := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(48, 48)


## Shows `item` (a WeaponData or ArmorData): its icon, rarity, tier, +level
## and gems.
func set_item(item) -> void:
	texture = ItemIcons.texture(item)
	ghost = false
	rarity = item.rarity
	tier = item.tier
	gear_level = item.gear_level
	sockets = GearGems.slots_of(item)
	gems = item.gems.size()
	queue_redraw()


## Shows an empty equipment slot `k` (see ItemIcons.slot_texture).
func set_empty(k: int) -> void:
	texture = ItemIcons.slot_texture(k)
	ghost = true
	rarity = 0
	tier = 0
	gear_level = 0
	sockets = 0
	gems = 0
	queue_redraw()


func set_flags(is_locked: bool, is_too_heavy: bool, is_equipped: bool) -> void:
	locked = is_locked
	too_heavy = is_too_heavy
	equipped = is_equipped
	queue_redraw()


func _draw() -> void:
	var s := minf(size.x, size.y)
	if s <= 0.0:
		return
	var box := Rect2((size - Vector2(s, s)) / 2.0, Vector2(s, s))
	var rim := STYLE.rarity_color(rarity)
	draw_rect(box, STYLE.icon_back)
	draw_rect(Rect2(box.position + Vector2(0, s * 0.62), Vector2(s, s * 0.38)), STYLE.icon_shelf)
	if selected:
		draw_rect(box, Color(STYLE.grace_dark, 0.55))
	if ghost:
		rim = Color(STYLE.stone_light, 0.9)
	draw_rect(box.grow(-1), rim, false, maxf(2.0, s * 0.04))
	if rarity > 0 and not ghost:
		# A faint glow just inside the rim.
		draw_rect(box.grow(-s * 0.06), Color(rim, 0.22), false, maxf(1.0, s * 0.03))
	if texture:
		var tint := Color(STYLE.grace_dark, 0.55) if ghost else Color.WHITE
		if locked and not ghost:
			tint = Color(0.5, 0.48, 0.56, 1.0)
		draw_texture_rect(texture, box.grow(-s * 0.1), false, tint)
	_draw_pips(box, s)
	_draw_sockets(box, s)
	if gear_level > 0:
		_draw_text("+%d" % gear_level, box.end - Vector2(s * 0.06, s * 0.08), s * 0.24, STYLE.grace_pale, true)
	if locked and not ghost:
		_draw_lock(box, s)
	if too_heavy and not ghost:
		_draw_weight(box, s)
	if equipped:
		_draw_check(box, s)


## One small diamond per tier along the bottom left.
func _draw_pips(box: Rect2, s: float) -> void:
	var r := s * 0.055
	for k in tier:
		var c := box.position + Vector2(s * 0.12 + k * r * 2.7, s - s * 0.1)
		var diamond := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
		draw_colored_polygon(diamond, STYLE.tier_pip)
		diamond.append(diamond[0])
		draw_polyline(diamond, STYLE.ink, 1.0)


## Gem sockets down the right edge: a gem is a filled diamond, an empty
## socket a ring.
func _draw_sockets(box: Rect2, s: float) -> void:
	var r := s * 0.06
	for k in sockets:
		var c := box.position + Vector2(s - s * 0.1, s * 0.14 + k * r * 2.9)
		if k < gems:
			draw_circle(c, r + 1.0, STYLE.ink)
			draw_circle(c, r, STYLE.gem_filled)
		else:
			draw_arc(c, r, 0.0, TAU, 12, Color(STYLE.bone, 0.8), 1.5)


func _draw_text(text: String, at: Vector2, font_size: float, color: Color, right_aligned := false) -> void:
	var font := ThemeDB.fallback_font
	var px := int(font_size)
	var pos := at
	if right_aligned:
		pos.x -= font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 4, STYLE.ink)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


## A padlock in the middle of the icon.
func _draw_lock(box: Rect2, s: float) -> void:
	var c := box.get_center() + Vector2(0, s * 0.08)
	var body := Rect2(c + Vector2(-s * 0.1, -s * 0.02), Vector2(s * 0.2, s * 0.16))
	draw_arc(c + Vector2(0, -s * 0.02), s * 0.065, PI, TAU, 10, STYLE.ink, maxf(4.0, s * 0.08))
	draw_arc(c + Vector2(0, -s * 0.02), s * 0.065, PI, TAU, 10, STYLE.lock_color, maxf(2.0, s * 0.04))
	draw_rect(body.grow(1.5), STYLE.ink)
	draw_rect(body, STYLE.lock_color)
	draw_circle(body.get_center(), s * 0.025, STYLE.ink)


## A small iron weight on the top left: the armor is too heavy to wear.
func _draw_weight(box: Rect2, s: float) -> void:
	var top := box.position + Vector2(s * 0.1, s * 0.1)
	var shape := PackedVector2Array([top + Vector2(s * 0.06, 0), top + Vector2(s * 0.16, 0),
		top + Vector2(s * 0.22, s * 0.16), top + Vector2(0, s * 0.16)])
	draw_colored_polygon(shape, STYLE.health)
	shape.append(shape[0])
	draw_polyline(shape, STYLE.ink, 1.5)


## A gold tick on the top left of what is worn now.
func _draw_check(box: Rect2, s: float) -> void:
	var o := box.position + Vector2(s * 0.08, s * 0.08)
	var tick := PackedVector2Array([o + Vector2(0, s * 0.1), o + Vector2(s * 0.08, s * 0.18), o + Vector2(s * 0.24, 0)])
	draw_polyline(tick, STYLE.ink, maxf(4.0, s * 0.09))
	draw_polyline(tick, STYLE.grace, maxf(2.0, s * 0.05))
