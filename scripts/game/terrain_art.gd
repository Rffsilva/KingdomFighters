class_name TerrainArt
extends RefCounted
## The world's low-poly textures (art/terrain/, made by tools/gen_terrain_art.py):
## paving stones, wall faces and caps in grey that the game tints with each
## place's stone colors, and the chest. Art only. The painters call these so the
## floors and walls are faceted and flat shaded like the fighters.

## The grey textures are shaded to about this much of their color, so a tint
## is the wanted color divided by it.
const SHADE := 0.75
## The paving stone and cap textures are this many screen pixels square, the
## wall face texture this wide and tall, and the chest sprite this square.
const TILE := 64.0
const FACE_SIZE := Vector2(64.0, 22.0)
const FLOORS := 8
## The themed floors (floor_<style>_<n>): boards, cobbles and a big plate, this many variants each.
const STYLE_VARIANTS := 4
const FLOOR_STYLES: Array[StringName] = [&"plank", &"cobble", &"slab", &"plate", &"scale", &"cave"]
const FACES := 2
const CAPS := 2
## Where the chest's footprint center lies in its sprite.
const CHEST_ANCHOR := Vector2(32.0, 44.0)

## The props (art/terrain/prop_*.png, tools/lowpoly/props.py): where each
## standing model's footprint center (or a torch's flame base) lies in its
## sprite, in screen pixels. The wood, cloth and iron ones are grey and
## tinted; the torch has its own colors.
const PROP_ANCHORS := {
	"prop_spike": Vector2(8.0, 28.0), "prop_torch": Vector2(8.0, 12.0), "prop_chain": Vector2(6.0, 5.0),
	"prop_headstone": Vector2(13.0, 22.0), "prop_coffin": Vector2(36.0, 22.0), "prop_bone_pile": Vector2(16.0, 16.0),
	"prop_rubble": Vector2(18.0, 14.0), "prop_mushrooms": Vector2(14.0, 22.0), "prop_candle": Vector2(6.0, 16.0),
	# The last flat shapes (2026-10-31): ground marks, the dressing's webs and vines, the courtyard's stone ring,
	# arches, vault door, rack and stand.
	"prop_bones": Vector2(16.0, 16.0), "prop_scuff_0": Vector2(10.0, 11.0), "prop_scuff_1": Vector2(12.0, 11.0), "prop_puddle": Vector2(13.0, 12.0),
	"prop_blood": Vector2(17.0, 13.0), "prop_crack": Vector2(20.0, 7.0), "prop_moss": Vector2(18.0, 12.0),
	"prop_weeds": Vector2(12.0, 16.0), "prop_flowers": Vector2(13.0, 18.0), "prop_mist": Vector2(34.0, 31.0),
	"prop_lantern": Vector2(9.0, 20.0), "prop_vines_0": Vector2(0.0, 3.0), "prop_vines_1": Vector2(0.0, 3.0),
	"prop_cobweb": Vector2(1.0, 2.0), "prop_wall_crack": Vector2(5.0, 3.0), "prop_well_ring": Vector2(57.0, 58.0),
	"prop_weapon_rack": Vector2(32.0, 70.0), "prop_armor_stand": Vector2(19.0, 70.0),
	"prop_gate_arch": Vector2(84.0, 108.0), "prop_vault_door": Vector2(26.0, 26.0),
	"prop_exit_pillar": Vector2(18.0, 178.0), "prop_exit_lintel": Vector2(50.0, 46.0),
	"prop_round_shield": Vector2(15.0, 15.0), "prop_crossed_swords": Vector2(16.0, 16.0),
	# The Scrapmoor's landmarks (director pass 2026-11-06).
	"prop_camp_anvil": Vector2(32.0, 36.0), "prop_camp_cauldron": Vector2(32.0, 40.0), "prop_camp_barrel": Vector2(24.0, 38.0),
	"prop_camp_bomb_crate": Vector2(32.0, 34.0),
	"prop_boulder_0": Vector2(22.0, 24.0), "prop_boulder_1": Vector2(18.0, 20.0), "prop_stake_post": Vector2(8.0, 62.0),
	"prop_junk_heap": Vector2(32.0, 38.0), "prop_cave_mouth": Vector2(75.0, 70.0),
	# The orcs' siege arm in four poses, and the war drum standing and stove in (OrcYards).
	"prop_catapult_0": Vector2(60.0, 112.0), "prop_catapult_1": Vector2(60.0, 112.0), "prop_catapult_2": Vector2(60.0, 112.0),
	"prop_catapult_3": Vector2(60.0, 112.0), "prop_war_drum": Vector2(39.0, 54.0), "prop_war_drum_broken": Vector2(45.0, 54.0),
	# The gods' shrines, one a land (tools/lowpoly/god_shrines.py SHRINES, specs/god-echoes.md step 2).
	"prop_shrine_goblin": Vector2(28.0, 76.0), "prop_shrine_skeleton": Vector2(29.0, 56.0), "prop_shrine_orc": Vector2(28.0, 76.0),
	"prop_shrine_troll": Vector2(28.0, 50.0), "prop_shrine_demon": Vector2(28.0, 76.0), "prop_shrine_dragonkin": Vector2(31.0, 80.0),
}
## The packed earth tiles (earth_0..1), drawn like the paving stones.
const EARTHS := 2
## The wood face texture's cell, in screen pixels (4 planks across).
const WOOD_FACE_SIZE := Vector2(64.0, 32.0)

static var _cache := {}
## The cap and wall face textures in order, found once (a block draws them every frame: no key to build).
static var _cap_textures: Array[Texture2D] = []
static var _face_textures: Array[Texture2D] = []


static func _kept_caps() -> Array[Texture2D]:
	for i in CAPS:
		_cap_textures.append(texture("cap_%d" % i))
	return _cap_textures


static func _kept_faces() -> Array[Texture2D]:
	for i in FACES:
		_face_textures.append(texture("wall_face_%d" % i))
	return _face_textures


static func texture(key: String) -> Texture2D:
	if not _cache.has(key):
		_cache[key] = load("res://art/terrain/%s.png" % key)
	return _cache[key]


## The modulate that turns a grey texture into `color`.
static func tint(color: Color) -> Color:
	return Color(minf(color.r / SHADE, 1.0), minf(color.g / SHADE, 1.0), minf(color.b / SHADE, 1.0), color.a)


## One paving stone (or its left and top part: `part` is the share of the
## texture's width and height drawn, for a stone cut by an edge).
static func draw_floor(canvas: CanvasItem, rect: Rect2, variant: int, color: Color, part := Vector2.ONE,
		style: StringName = &"") -> void:
	var src := Rect2(Vector2.ZERO, Vector2(TILE, TILE) * part * 3.0)
	var name := "floor_%d" % (absi(variant) % FLOORS)
	if style in FLOOR_STYLES:
		name = "floor_%s_%d" % [style, absi(variant) % STYLE_VARIANTS]
	canvas.draw_texture_rect_region(texture(name), rect, src, tint(color))


## The top of a wall over `rect`: a cap stone per `cell`, the last ones cut,
## each a variant picked from `seed` and its place.
static func draw_caps(canvas: CanvasItem, rect: Rect2, color: Color, cell: Vector2, seed := 0) -> void:
	var mod := tint(color)
	var row := 0
	var y := rect.position.y
	while y < rect.end.y - 0.01:
		var h := minf(cell.y, rect.end.y - y)
		var col := 0
		var x := rect.position.x
		while x < rect.end.x - 0.01:
			var w := minf(cell.x, rect.end.x - x)
			var tex := _cap_textures[absi(seed + col * 7 + row * 3) % CAPS] if not _cap_textures.is_empty() else _kept_caps()[absi(seed + col * 7 + row * 3) % CAPS]
			canvas.draw_texture_rect_region(tex, Rect2(x, y, w, h),
				Rect2(0.0, 0.0, w / cell.x * TILE * 3.0, h / cell.y * TILE * 3.0), mod)
			x += cell.x
			col += 1
		y += cell.y
		row += 1


## A wall's face over `rect`: the course texture tiled from the bottom left,
## drawn `scale` times its size, a cut course at the top and right.
static func draw_face(canvas: CanvasItem, rect: Rect2, variant: int, color: Color, scale := 1.0) -> void:
	var faces := _face_textures if not _face_textures.is_empty() else _kept_faces()
	_tile_face(canvas, faces[absi(variant) % FACES], FACE_SIZE, rect, color, scale)


## A wooden face over `rect` (a counter's front, a post, planks): the plank
## texture tiled from the bottom left, `scale` times its size.
static func draw_wood_face(canvas: CanvasItem, rect: Rect2, color: Color, scale := 1.0) -> void:
	_tile_face(canvas, texture("prop_wood_face"), WOOD_FACE_SIZE, rect, color, scale)


## The top of a wooden thing over `rect`: planks along x, tiled from the top left.
static func draw_wood_top(canvas: CanvasItem, rect: Rect2, color: Color) -> void:
	var cell := Vector2(TILE, TILE * 0.5)
	var tex := texture("prop_wood_top")
	var mod := tint(color)
	var y := rect.position.y
	while y < rect.end.y - 0.01:
		var h := minf(cell.y, rect.end.y - y)
		var x := rect.position.x
		while x < rect.end.x - 0.01:
			var w := minf(cell.x, rect.end.x - x)
			canvas.draw_texture_rect_region(tex, Rect2(x, y, w, h),
				Rect2(0.0, 0.0, w / cell.x * TILE * 3.0, h / cell.y * TILE * 3.0), mod)
			x += cell.x
		y += cell.y


static func _tile_face(canvas: CanvasItem, tex: Texture2D, face_size: Vector2, rect: Rect2, color: Color, scale: float) -> void:
	var cell := face_size * scale
	var mod := tint(color)
	var y := rect.end.y
	while y > rect.position.y + 0.01:
		var h := minf(cell.y, y - rect.position.y)
		var x := rect.position.x
		while x < rect.end.x - 0.01:
			var w := minf(cell.x, rect.end.x - x)
			var src := Rect2(0.0, (cell.y - h) / scale * 3.0, w / scale * 3.0, h / scale * 3.0)
			canvas.draw_texture_rect_region(tex, Rect2(x, y - h, w, h), src, mod)
			x += cell.x
		y -= cell.y


## The chest's sprite, its footprint centered on `center`.
## `pts` filled with a grey texture (`key`, a prop texture) stretched over the
## polygon's bounds and tinted `color`: a roof, a banner, a door leaf, a rail.
static func fill(canvas: CanvasItem, pts: PackedVector2Array, key: String, color: Color) -> void:
	var box := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		box = box.expand(p)
	var size := box.size.max(Vector2.ONE)
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var mod := tint(color)
	for p in pts:
		uvs.append((p - box.position) / size)
		cols.append(mod)
	canvas.draw_polygon(pts, cols, uvs, texture(key))


## A prop's sprite with its anchor at `at_point`, `scale` times its size,
## tinted `color` (`tinted` false draws it in its own colors, `color` then
## multiplies them).
static func draw_prop(canvas: CanvasItem, key: String, at_point: Vector2, color := Color.WHITE,
		scale := Vector2.ONE, tinted := true) -> void:
	var tex := texture(key)
	var anchor: Vector2 = PROP_ANCHORS[key]
	canvas.draw_texture_rect(tex, Rect2(at_point - anchor * scale, tex.get_size() / 3.0 * scale), false,
		tint(color) if tinted else color)


## Packed earth (or sand) over `rect`: the earth texture tiled in cells of
## `cell` screen pixels, the last ones cut, a variant picked from the cell.
static func draw_earth(canvas: CanvasItem, rect: Rect2, color: Color, cell := Vector2(64.0, 51.0)) -> void:
	var mod := tint(color)
	var row := 0
	var y := rect.position.y
	while y < rect.end.y - 0.01:
		var h := minf(cell.y, rect.end.y - y)
		var col := 0
		var x := rect.position.x
		while x < rect.end.x - 0.01:
			var w := minf(cell.x, rect.end.x - x)
			var tex := texture("earth_%d" % (absi(col * 7 + row * 3) % EARTHS))
			canvas.draw_texture_rect_region(tex, Rect2(x, y, w, h),
				Rect2(0.0, 0.0, w / cell.x * TILE * 3.0, h / cell.y * TILE * 3.0), mod)
			x += cell.x
			col += 1
		y += cell.y
		row += 1


## A prop texture (the grille, the vault door) stretched over `rect` in `color`.
static func draw_stretched(canvas: CanvasItem, key: String, rect: Rect2, color: Color, tinted := true) -> void:
	canvas.draw_texture_rect(texture(key), rect, false, tint(color) if tinted else color)


## The iron grille (portcullis) stretched over `rect`.
static func draw_portcullis(canvas: CanvasItem, rect: Rect2, color: Color) -> void:
	canvas.draw_texture_rect(texture("prop_portcullis"), rect, false, tint(color))


static func draw_chest(canvas: CanvasItem, center: Vector2, opened: bool, tint := Color.WHITE) -> void:
	canvas.draw_texture_rect(texture("chest_open" if opened else "chest_closed"),
		Rect2(center - CHEST_ANCHOR, Vector2(TILE, TILE)), false, tint)
