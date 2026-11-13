class_name DungeonMinimap
extends RefCounted
## The dungeon's minimap: every floor tile the player has been near, a dot for
## the player and the end chest once seen. Engine-facing only (it
## reads the sim and draws); the map itself is DungeonMap.

## Tiles around the player that count as seen.
const SEE_RADIUS := 6
## The box the map is scaled into (pixels).
const BOX := Vector2(240, 150)

var map: DungeonMap
var _seen := PackedByteArray()


func _init(dungeon: DungeonMap) -> void:
	map = dungeon
	_seen.resize(map.size.x * map.size.y)


## Marks the tiles around `tile` as seen.
func explore(tile: Vector2i) -> void:
	for y in range(tile.y - SEE_RADIUS, tile.y + SEE_RADIUS + 1):
		for x in range(tile.x - SEE_RADIUS, tile.x + SEE_RADIUS + 1):
			if x >= 0 and y >= 0 and x < map.size.x and y < map.size.y \
					and Vector2i(x, y).distance_squared_to(tile) <= SEE_RADIUS * SEE_RADIUS:
				_seen[y * map.size.x + x] = 1


func is_seen(t: Vector2i) -> bool:
	return t.x >= 0 and t.y >= 0 and t.x < map.size.x and t.y < map.size.y and _seen[t.y * map.size.x + t.x] == 1


func seen_count() -> int:
	var n := 0
	for b in _seen:
		n += b
	return n


## Pixels per tile on the minimap.
func scale_px() -> float:
	return minf(BOX.x / map.size.x, BOX.y / map.size.y)


## Its size on screen, pixels.
func size_px() -> Vector2:
	return Vector2(map.size) * scale_px()


## Draws the map with its top-left corner at `at`; `player` is a tile.
## `mates` are the party's other players, wherever they are (seen or not):
## {"tile": Vector2i, "seat": int, "down": bool}.
## `own_seat` (a party seat, -1 when playing alone) dyes the player's own dot
## and the chest that is theirs. `alpha` fades the map (a fighter stands under it).
func draw(canvas: CanvasItem, at: Vector2, player: Vector2i, style: ArtStyle, mates: Array = [], own_seat := -1, alpha := 1.0) -> void:
	var k := scale_px()
	canvas.draw_rect(Rect2(at - Vector2(4, 4), Vector2(map.size) * k + Vector2(8, 8)), Color(style.ink, 0.75 * alpha))
	for y in map.size.y:
		for x in map.size.x:
			var t := Vector2i(x, y)
			if is_seen(t) and map.is_floor(t):
				canvas.draw_rect(Rect2(at + Vector2(t) * k, Vector2(k, k)), Color(style.bone, 0.8 * alpha))
	for f in map.features:
		if f.kind == &"chest" and is_seen(_feature_tile(f)):
			var c := _fade(style.grace, alpha)
			var box := Rect2(at + Vector2(_feature_tile(f)) * k - Vector2(1, 1), Vector2(k + 2, k + 2))
			if own_seat >= 0:
				c = _fade(mate_color(style, f.slot), alpha)
				if f.slot == own_seat:
					# Your chest: a pale frame around it.
					canvas.draw_rect(box.grow(2.0), style.grace_pale, false, 2.0)
			canvas.draw_rect(box, c)
	for m in mates:
		var c := at + (Vector2(m.tile) + Vector2(0.5, 0.5)) * k
		var r := maxf(k, 2.5)
		if m.down:
			# A tombstone: a grey cross.
			canvas.draw_line(c - Vector2(r, r), c + Vector2(r, r), style.ko, 2.0)
			canvas.draw_line(c + Vector2(-r, r), c + Vector2(r, -r), style.ko, 2.0)
		else:
			canvas.draw_circle(c, r + 1.0, style.ink)
			canvas.draw_circle(c, r, mate_color(style, m.seat))
	var me_at := at + (Vector2(player) + Vector2(0.5, 0.5)) * k
	if own_seat >= 0:
		canvas.draw_circle(me_at, maxf(k, 2.5) + 2.0, style.grace_pale)
		canvas.draw_circle(me_at, maxf(k, 2.5), mate_color(style, own_seat))
	else:
		canvas.draw_circle(me_at, maxf(k, 2.5), style.grace_pale)


## `color` at strength `alpha`, never under 0.7 of itself: a dot stays readable on a faded map.
static func _fade(color: Color, alpha: float) -> Color:
	return Color(color, color.a * maxf(alpha, 0.7))


## A party seat's dot color (the player's own dot stays pale gold).
static func mate_color(style: ArtStyle, seat: int) -> Color:
	var colors: Array[Color] = [style.mana, style.stamina, style.barrier, style.parry]
	return colors[posmod(seat, colors.size())]


## A courtyard player's color: one of 8, by their id (the first 4 are the
## party seat colors).
static func player_color(style: ArtStyle, id: int) -> Color:
	var colors: Array[Color] = [style.mana, style.stamina, style.barrier, style.parry, style.health, style.grace,
		style.wood_light, style.parry_magic]
	return colors[posmod(id, colors.size())]


## The name of a seat's color, for the HUD ("You are Blue").
static func mate_color_name(seat: int) -> String:
	var names: Array[String] = ["Blue", "Green", "Violet", "Ice"]
	return names[posmod(seat, names.size())]


func _feature_tile(f: Dictionary) -> Vector2i:
	return f.tile if f.has("tile") else f.rect.position
