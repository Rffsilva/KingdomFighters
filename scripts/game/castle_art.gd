class_name CastleArt
extends RefCounted
## The castle's rendered art (The castle, step 1): the throne room's props and the castle table's model, from
## art/castle/ (made by `python3 tools/gen_terrain_art.py castle` from tools/lowpoly/throne_room.py and castle_table.py).
## Every sprite is a low-poly render at 3 file pixels per screen pixel; the table's pieces share one canvas and anchor,
## so stacking them in order draws the castle. TABLE_SIZE, TABLE_ANCHOR, TABLE_SCALE and SPOTS must match the
## generator (test_throne_room checks the canvas).

const DIR := "res://art/castle/"
const TABLE_SIZE := Vector2(202, 147)
const TABLE_ANCHOR := Vector2(101, 73)
const TABLE_SCALE := 0.9
## Props: sprite anchor (the foot) in screen pixels.
const ANCHORS := {"throne_long": Vector2(114, 129), "throne_pair": Vector2(114, 127), "brazier": Vector2(18, 58),
	"lectern": Vector2(39, 68), "map_table": Vector2(71, 42)}
## Where each building stands on the hill (x, y, ground z), the generator's castle_table.SPOTS.
const SPOTS := {&"keep": Vector3(0, -8, 22), &"storehouse": Vector3(-22, 6, 22), &"barracks": Vector3(21, 4, 22),
	&"walls": Vector3(0, 0, 22), &"watchtower": Vector3(35, 20, 22), &"farm": Vector3(-44, 44, 9),
	&"lumber_camp": Vector3(-62, -4, 9), &"quarry": Vector3(60, 10, 9)}
## Back to front, each the building id and the file it draws (%d: its look): the wall's far half goes behind the
## keep, its near half and the tower in front.
const ORDER := [["lumber_camp", "piece_lumber_camp_%d"], ["walls", "piece_walls_%d_back"], ["keep", "piece_keep_%d"],
	["storehouse", "piece_storehouse_%d"], ["barracks", "piece_barracks_%d"], ["quarry", "piece_quarry_%d"],
	["walls", "piece_walls_%d_front"], ["watchtower", "piece_watchtower_%d"], ["farm", "piece_farm_%d"]]

static var _cache := {}


static func texture(key: String) -> Texture2D:
	if not _cache.has(key):
		var path := DIR + key + ".png"
		_cache[key] = load(path) if ResourceLoader.exists(path) else null
	return _cache[key]


## The look of a building at `level`: 0 the plot, 1 to 3 (levels 1-3, 4-7, 8-10).
static func stage_of(level: int) -> int:
	if level <= 0:
		return 0
	return 1 if level <= 3 else (2 if level <= 7 else 3)


## The building's icon (art/icons/castle/<id>.png).
static func icon(id: StringName) -> Texture2D:
	var key := "icon_" + str(id)
	if not _cache.has(key):
		var path := "res://art/icons/castle/%s.png" % id
		_cache[key] = load(path) if ResourceLoader.exists(path) else null
	return _cache[key]


## A sprite whose foot is at `at`, scaled.
static func draw_prop(canvas: CanvasItem, key: String, at: Vector2, scale := 1.0, modulate := Color.WHITE) -> void:
	var tex := texture(key)
	if tex == null:
		return
	var a: Vector2 = ANCHORS[key]
	canvas.draw_texture_rect(tex, Rect2(at - a * scale, tex.get_size() / 3.0 * scale), false, modulate)


## The castle table's model with its anchor at `at`: the hill and table, then each building at its look for
## `levels` (building id to level). `only` limits the drawing to the sprites of one building when set.
static func draw_table(canvas: CanvasItem, at: Vector2, levels: Dictionary, scale := 1.0, only := "") -> void:
	var rect := Rect2(at - TABLE_ANCHOR * scale, TABLE_SIZE * scale)
	if only == "":
		var base := texture("table_base")
		if base != null:
			canvas.draw_texture_rect(base, rect, false)
	for entry in ORDER:
		var id: String = entry[0]
		if only != "" and id != only:
			continue
		var stage := stage_of(int(levels.get(id, levels.get(StringName(id), 0))))
		var tex := texture(str(entry[1]) % stage)
		if tex != null:
			canvas.draw_texture_rect(tex, rect, false)


## Where building `id`'s foot is on the table sprite (sprite pixels).
static func spot_px(id: StringName) -> Vector2:
	var s: Vector3 = SPOTS[id]
	return TABLE_ANCHOR + Vector2(s.x, s.y * 0.5 - s.z) * TABLE_SCALE


## What a piece crop shows around a building's foot, in sprite pixels: half width, height above the foot and below it.
const CROP := Vector3(36.0, 70.0, 12.0)


## One building as the castle table's model shows it at `level` (its look, or the plot), cropped out of the table's
## picture, fitted in `rect` (the crop is drawn at its own size, centred on the rect's lower middle).
static func draw_piece(canvas: CanvasItem, rect: Rect2, id: StringName, level: int) -> void:
	var foot := spot_px(id)
	var crop := Rect2(foot.x - CROP.x, foot.y - CROP.y, CROP.x * 2.0, CROP.y + CROP.z).intersection(Rect2(Vector2.ZERO, TABLE_SIZE))
	var k := minf(rect.size.x / (CROP.x * 2.0), rect.size.y / (CROP.y + CROP.z))
	var origin := Vector2(rect.get_center().x - CROP.x * k, rect.end.y - (CROP.y + CROP.z) * k)
	var dst := Rect2(origin + (crop.position - Vector2(foot.x - CROP.x, foot.y - CROP.y)) * k, crop.size * k)
	var src := Rect2(crop.position * 3.0, crop.size * 3.0)
	var base := texture("table_base")
	if base != null:
		canvas.draw_texture_rect_region(base, dst, src)
	for entry in ORDER:
		if entry[0] != str(id):
			continue
		var tex := texture(str(entry[1]) % stage_of(level))
		if tex != null:
			canvas.draw_texture_rect_region(tex, dst, src)
