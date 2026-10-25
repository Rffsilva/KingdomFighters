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
const FLOORS := 4
const FACES := 2
const CAPS := 2
## Where the chest's footprint center lies in its sprite.
const CHEST_ANCHOR := Vector2(32.0, 44.0)

static var _cache := {}


static func texture(key: String) -> Texture2D:
	if not _cache.has(key):
		_cache[key] = load("res://art/terrain/%s.png" % key)
	return _cache[key]


## The modulate that turns a grey texture into `color`.
static func tint(color: Color) -> Color:
	return Color(minf(color.r / SHADE, 1.0), minf(color.g / SHADE, 1.0), minf(color.b / SHADE, 1.0), color.a)


## One paving stone (or its left and top part: `part` is the share of the
## texture's width and height drawn, for a stone cut by an edge).
static func draw_floor(canvas: CanvasItem, rect: Rect2, variant: int, color: Color, part := Vector2.ONE) -> void:
	var src := Rect2(Vector2.ZERO, Vector2(TILE, TILE) * part * 3.0)
	canvas.draw_texture_rect_region(texture("floor_%d" % (absi(variant) % FLOORS)), rect, src, tint(color))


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
			var tex := texture("cap_%d" % (absi(seed + col * 7 + row * 3) % CAPS))
			canvas.draw_texture_rect_region(tex, Rect2(x, y, w, h),
				Rect2(0.0, 0.0, w / cell.x * TILE * 3.0, h / cell.y * TILE * 3.0), mod)
			x += cell.x
			col += 1
		y += cell.y
		row += 1


## A wall's face over `rect`: the course texture tiled from the bottom left,
## drawn `scale` times its size, a cut course at the top and right.
static func draw_face(canvas: CanvasItem, rect: Rect2, variant: int, color: Color, scale := 1.0) -> void:
	var tex := texture("wall_face_%d" % (absi(variant) % FACES))
	var cell := FACE_SIZE * scale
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
static func draw_chest(canvas: CanvasItem, center: Vector2, opened: bool) -> void:
	canvas.draw_texture_rect(texture("chest_open" if opened else "chest_closed"),
		Rect2(center - CHEST_ANCHOR, Vector2(TILE, TILE)), false)
