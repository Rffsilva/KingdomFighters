class_name ItemIcon
extends Control
## An icon in its frame, drawn square at whatever size the node has: a tile
## with a rim in the color of its rarity, the art (a child TextureRect: an
## item's icon from ItemIcons, a Skill's glyph from SkillIcons), and over it
## the gear tier (or a Skill's gauge bars) as pips along the bottom, the +level
## at the bottom right
## and a Skill's weapon type at the top left. Gear that is locked (its
## requirements aren't met) is dimmed under a padlock; armor or a weapon that is too heavy
## to carry has a weight on it; what is worn has a gold check. Display only: it
## never takes the mouse (ItemTile does).

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
## The art's margin inside the tile, as a share of its side.
const ART_MARGIN := 0.1

## An empty slot: its silhouette drawn dim instead of an item.
var ghost := false
var rarity := 0
var tier := 0
var gear_level := 0
## How many attributes the piece rolled: small stones at the top right.
var attributes := 0
var locked := false
## Locked because the wearer lacks the stats: a red wash under the padlock.
var unmet := false
## Shows the check for the selected tile too (the smiths' lists).
var check_selected := false
var too_heavy := false
var equipped := false
## A piece better than the one worn in its slot (GearBest): a green arrow at
## the top left.
var better := false
## How many of it (jewels in the pouch), shown "x3" at the bottom right;
## -1 shows nothing and 0 dims the icon.
var count := -1
## The slot being edited: a gold wash behind the icon.
var selected := false
## A Skill's frame: its rim and back colors (a Skill has no rarity), and the
## weapon type shown at the top left (ActionData.WeaponClass, 0 = none).
var rim_override := Color(0, 0, 0, 0)
var back_override := Color(0, 0, 0, 0)
var shelf_override := Color(0, 0, 0, 0)
var weapon_type := 0
## A Special's Mana price: a drop and the number at the bottom right (0 shows nothing).
var mana_cost := 0
var _art: TextureRect
var _overlay: Control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(48, 48)
	_art = TextureRect.new()
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_art)
	_overlay = Control.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	resized.connect(_fit_art)


## The art of the icon now showing.
func art() -> TextureRect:
	return _art


## Shows `item` (a WeaponData or ArmorData, or a LootItem of the account
## chest): its icon, rarity, tier, +level.
func set_item(item) -> void:
	_reset()
	var piece = item.item if item is LootItem else item
	_art.texture = ItemIcons.texture(piece)
	rarity = item.rarity
	tier = piece.tier
	gear_level = item.gear_level
	attributes = item.attributes.size() if "attributes" in item else 0
	_changed()


## Shows a jewel (a ChestLoot.Jewel).
func set_jewel(kind: int) -> void:
	_reset()
	_art.texture = ItemIcons.jewel_texture(kind)
	_changed()


## Shows any texture in the frame (a potion, the gold coin).
func set_texture(texture: Texture2D) -> void:
	_reset()
	_art.texture = texture
	_changed()


## Shows status effect `id` (Burning, Slowed, ...): its glyph in its look's
## colors.
func set_status(id: StringName) -> void:
	_reset()
	var colors := STYLE.aura_colors(SkillIcons.LOOKS.status_type(id))
	var glow: Color = colors[0]
	_art.texture = SkillIcons.status_texture(id)
	_art.material = SkillIcons.status_material(STYLE, id)
	back_override = glow.darkened(0.78)
	shelf_override = glow.darkened(0.68)
	rim_override = Color(STYLE.stone_light, 1.0).lightened(0.35)
	_changed()


## Shows archetype `a`: its signature weapon.
func set_archetype(a: ArchetypeData) -> void:
	_reset()
	_art.texture = ItemIcons.archetype_texture(a)
	_changed()


## Shows a main menu emblem `texture`, in the same chip frame as every other icon.
func set_emblem(texture: Texture2D) -> void:
	_reset()
	_art.texture = texture
	_changed()


## Shows how many there are (see `count`).
func set_count(n: int) -> void:
	count = n
	_changed()


## Shows an empty equipment slot `k` (see ItemIcons.slot_texture).
func set_empty(k: int) -> void:
	_reset()
	_art.texture = ItemIcons.slot_texture(k)
	ghost = true
	_changed()


## Shows Skill `a`: its glyph in its element's colors, a rim by kind
## (Special stone, Super gold, a 2+ bar Super red), its gauge bars for a
## Super and its weapon type.
func set_skill(a: ActionData) -> void:
	_reset()
	var colors := SkillIcons.colors(STYLE, a)
	var glow: Color = colors[0]
	_art.texture = SkillIcons.texture(a)
	if SkillIcons.is_buff_icon(a):
		_art.self_modulate = colors[1]
	else:
		_art.material = SkillIcons.material(STYLE, SkillIcons.element(a))
	back_override = glow.darkened(0.78)
	shelf_override = glow.darkened(0.68)
	var kind := SkillIcons.kind(a)
	rim_override = [Color(STYLE.stone_light, 1.0).lightened(0.35), STYLE.grace, STYLE.rarity_color(3)][kind]
	tier = SkillIcons.bars(a)
	weapon_type = a.required_class
	mana_cost = a.mana_cost if a.is_special else 0
	_changed()


## Shows an empty Skill slot.
func set_empty_skill() -> void:
	_reset()
	ghost = true
	_changed()


func set_flags(is_locked: bool, is_too_heavy: bool, is_equipped: bool) -> void:
	locked = is_locked
	too_heavy = is_too_heavy
	equipped = is_equipped
	_changed()


func set_unmet(value: bool) -> void:
	unmet = value
	_changed()


func set_better(value: bool) -> void:
	better = value
	_changed()


func _reset() -> void:
	better = false
	unmet = false
	check_selected = false
	ghost = false
	rarity = 0
	tier = 0
	gear_level = 0
	attributes = 0
	count = -1
	weapon_type = 0
	mana_cost = 0
	rim_override = Color(0, 0, 0, 0)
	back_override = Color(0, 0, 0, 0)
	shelf_override = Color(0, 0, 0, 0)
	_art.material = null
	_art.self_modulate = Color.WHITE


func _changed() -> void:
	_art.modulate = Color(STYLE.grace_dark, 0.55) if ghost else Color(0.5, 0.48, 0.56) if locked or count == 0 else Color.WHITE
	_fit_art()
	queue_redraw()
	_overlay.queue_redraw()


## Keeps the art square inside the tile.
func _fit_art() -> void:
	var s := minf(size.x, size.y)
	var m := s * ART_MARGIN
	_art.position = (size - Vector2(s, s)) / 2.0 + Vector2(m, m)
	_art.size = Vector2(s, s) - Vector2(m, m) * 2.0
	queue_redraw()
	_overlay.queue_redraw()


func _box() -> Rect2:
	var s := minf(size.x, size.y)
	return Rect2((size - Vector2(s, s)) / 2.0, Vector2(s, s))


func _draw() -> void:
	var box := _box()
	var s := box.size.x
	if s <= 0.0:
		return
	var back := back_override if back_override.a > 0 else STYLE.icon_back
	var shelf := shelf_override if shelf_override.a > 0 else STYLE.icon_shelf
	var rim := rim_override if rim_override.a > 0 else STYLE.rarity_color(rarity)
	if ghost:
		rim = Color(STYLE.stone_light, 0.9)
	IconFrame.draw_tile(self, box, back, shelf, rim, selected, rarity > 0 and not ghost)


## Everything drawn over the art.
func _draw_overlay() -> void:
	var box := _box()
	var s := box.size.x
	if s <= 0.0:
		return
	IconFrame.draw_pips(_overlay, box, tier)
	IconFrame.draw_attributes(_overlay, box, attributes)
	if gear_level > 0:
		_draw_text("+%d" % gear_level, box.end - Vector2(s * 0.06, s * 0.08), s * 0.24, STYLE.grace_pale, true)
	if count > 0:
		_draw_text("x%d" % count, box.end - Vector2(s * 0.06, s * 0.08), s * 0.24, STYLE.grace_pale, true)
	if weapon_type > 0:
		IconFrame.draw_weapon_type(_overlay, box, weapon_type)
	if mana_cost > 0:
		_draw_mana_cost(box, s)
	if unmet and locked and not ghost:
		_overlay.draw_rect(box, Color(STYLE.health, 0.35))
	if locked and not ghost:
		_draw_lock(box, s)
	if too_heavy and not ghost:
		_draw_weight(box, s)
	if equipped or (check_selected and selected):
		_draw_check(box, s)
	if better and not equipped and not ghost:
		_draw_better(box, s)


## A Special's Mana price at the bottom right: the number, with the Mana drop before it.
func _draw_mana_cost(box: Rect2, s: float) -> void:
	var text := str(mana_cost)
	var px := maxi(9, int(s * 0.24))
	var width := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := box.end - Vector2(s * 0.06, s * 0.08)
	_draw_text(text, at, px, STYLE.mana.lightened(0.5), true)
	var c := Vector2(at.x - width - s * 0.09, at.y - px * 0.34)
	var size := px * 0.9
	# The same drop as the fight HUD's Mana glyph (ArenaView.glyph_shapes).
	var pts := PackedVector2Array([c + Vector2(0.0, -1.0) * size * 0.5])
	for i in 9:
		var a := deg_to_rad(-35.0 + 250.0 * i / 8.0)
		pts.append(c + (Vector2(cos(a), sin(a)) * 0.68 + Vector2(0.0, 0.3)) * size * 0.5)
	var rim := pts.duplicate()
	rim.append(pts[0])
	_overlay.draw_polyline(rim, STYLE.ink, 2.5)
	_overlay.draw_colored_polygon(pts, STYLE.mana.lightened(0.35))


## One small diamond per tier along the bottom left.
func _draw_text(text: String, at: Vector2, font_size: float, color: Color, right_aligned := false) -> void:
	var font := ThemeDB.fallback_font
	var px := int(font_size)
	var pos := at
	if right_aligned:
		pos.x -= font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	_overlay.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 4, STYLE.ink)
	_overlay.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


## A Skill's weapon type at the top left, small on an ink disc: a blade
## (Melee), a star (Magic), a cross (Holy) or an arrow (Ranged).
## A padlock in the middle of the icon.
func _draw_lock(box: Rect2, s: float) -> void:
	var c := box.get_center() + Vector2(0, s * 0.08)
	var body := Rect2(c + Vector2(-s * 0.1, -s * 0.02), Vector2(s * 0.2, s * 0.16))
	_overlay.draw_arc(c + Vector2(0, -s * 0.02), s * 0.065, PI, TAU, 10, STYLE.ink, maxf(4.0, s * 0.08))
	_overlay.draw_arc(c + Vector2(0, -s * 0.02), s * 0.065, PI, TAU, 10, STYLE.lock_color, maxf(2.0, s * 0.04))
	_overlay.draw_rect(body.grow(1.5), STYLE.ink)
	_overlay.draw_rect(body, STYLE.lock_color)
	_overlay.draw_circle(body.get_center(), s * 0.025, STYLE.ink)


## A small iron weight on the top left: the armor or weapon is too heavy to carry.
func _draw_weight(box: Rect2, s: float) -> void:
	var top := box.position + Vector2(s * 0.1, s * 0.1)
	var shape := PackedVector2Array([top + Vector2(s * 0.06, 0), top + Vector2(s * 0.16, 0),
		top + Vector2(s * 0.22, s * 0.16), top + Vector2(0, s * 0.16)])
	_overlay.draw_colored_polygon(shape, STYLE.health)
	shape.append(shape[0])
	_overlay.draw_polyline(shape, STYLE.ink, 1.5)


## A gold tick on the top left of what is worn now.
func _draw_check(box: Rect2, s: float) -> void:
	var o := box.position + Vector2(s * 0.08, s * 0.08)
	var tick := PackedVector2Array([o + Vector2(0, s * 0.1), o + Vector2(s * 0.08, s * 0.18), o + Vector2(s * 0.24, 0)])
	_overlay.draw_polyline(tick, STYLE.ink, maxf(4.0, s * 0.09))
	_overlay.draw_polyline(tick, STYLE.grace, maxf(2.0, s * 0.05))


## A green arrow pointing up on a dark disc, top left.
func _draw_better(box: Rect2, s: float) -> void:
	var c := box.position + Vector2(s * 0.2, s * 0.2)
	var r := s * 0.15
	_overlay.draw_circle(c, r + 1.5, STYLE.ink)
	_overlay.draw_circle(c, r, Color(0.2, 0.62, 0.3))
	var arrow := PackedVector2Array([c + Vector2(0, -r * 0.7), c + Vector2(r * 0.65, r * 0.1), c + Vector2(r * 0.25, r * 0.1),
		c + Vector2(r * 0.25, r * 0.7), c + Vector2(-r * 0.25, r * 0.7), c + Vector2(-r * 0.25, r * 0.1), c + Vector2(-r * 0.65, r * 0.1)])
	_overlay.draw_colored_polygon(arrow, Color(0.9, 1.0, 0.9))
