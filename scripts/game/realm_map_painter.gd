class_name RealmMapPainter
extends RefCounted
## The realm map, drawn (realm map step 1, 2026-11-13): a flat painted map on parchment. Each land is a patch tinted
## by its race, with ink borders; every territory is a small picture of its kind (farmland, forest, hills, market
## town, shrine, capital); the Kingdom's castle stands on the rim. On a territory: our banner when held, a coin stack
## when gold waits, crossed swords when a fight is on; land we can attack now glows softly. Every colour comes from
## ArtStyle. View-side only: it reads the RealmState and the RealmConfig and changes nothing.

## Map units around a territory's picture, and around the land's patch.
const SPOT_RADIUS := 36.0
const PATCH_RADIUS := 84.0
## The part of the 1600 x 900 map that holds the lands and the home castle: the view fits this.
const VIEW := Rect2(100, 0, 1400, 850)
const HOME_RADIUS := 32.0
const KIND_NAMES := {"farmland": "Farmland", "forest": "Forest", "hills": "Hills", "market_town": "Market town",
	"shrine": "Shrine", "capital": "Capital"}

var style: ArtStyle
var config: RealmConfig
## The map's frame inside the canvas and the map units to pixels scale.
var area := Rect2()
var scale := 1.0
var _origin := Vector2.ZERO
var _patches := {}


func _init(art: ArtStyle, cfg: RealmConfig) -> void:
	style = art
	config = cfg


## Fits the map's view in `rect`, centred.
func fit(rect: Rect2) -> void:
	area = rect
	scale = minf(rect.size.x / VIEW.size.x, rect.size.y / VIEW.size.y)
	_origin = rect.position + (rect.size - VIEW.size * scale) / 2.0 - VIEW.position * scale
	_patches.clear()


func to_screen(map_pos: Vector2) -> Vector2:
	return _origin + map_pos * scale


func from_screen(p: Vector2) -> Vector2:
	return (p - _origin) / scale


func spot_pos(id: int) -> Vector2:
	return to_screen(Vector2(config.territory(id).get("pos", Vector2i.ZERO)))


func home_screen() -> Vector2:
	return to_screen(Vector2(config.home_pos))


## The territory whose picture is under screen point `p`, or -1.
func spot_at(p: Vector2) -> int:
	var best := -1
	var best_d := (SPOT_RADIUS * scale * 1.3) * (SPOT_RADIUS * scale * 1.3)
	for id in config.territory_count():
		var d := spot_pos(id).distance_squared_to(p)
		if d <= best_d:
			best_d = d
			best = id
	return best


func land_color(land: String) -> Color:
	var i := config.lands.find(land)
	var race := StringName(str(config.land_races[i])) if i >= 0 else &""
	return style.realm_land_colors.get(race, style.stone_light)


func race_color(race: String) -> Color:
	return style.realm_land_colors.get(StringName(race), style.stone_light)


# ------------------------------------------------------------------ the map
## Parchment, the land patches with their borders, the roads, then every territory and the home castle.
## `glow` is 0 to 1, the soft pulse on land that can be attacked.
func draw_map(c: CanvasItem, realm: RealmState, keep_level: int, cursor: int, glow := 1.0) -> void:
	_draw_parchment(c)
	for land in config.lands:
		_draw_patch(c, str(land))
	_draw_roads(c)
	_draw_home(c)
	for id in config.territory_count():
		_draw_spot(c, id, realm, keep_level, glow)
	if cursor >= 0:
		_draw_cursor(c, cursor)


func _draw_parchment(c: CanvasItem) -> void:
	var r := area
	c.draw_rect(r, style.realm_parchment_dark)
	c.draw_rect(r.grow(-6.0 * maxf(scale, 0.6)), style.realm_parchment)
	# A slow wash of a darker parchment toward the edges (rings, no gradients).
	for k in 3:
		c.draw_rect(r.grow(-(6.0 + 10.0 * k) * maxf(scale, 0.6)), Color(style.realm_parchment_dark, 0.10), false, 10.0 * maxf(scale, 0.6))
	c.draw_rect(r, style.realm_line, false, 2.0)


func _patch_polygon(land: String) -> PackedVector2Array:
	if _patches.has(land):
		return _patches[land]
	var pts := PackedVector2Array()
	for id in config.territory_count():
		if config.land_of(id) != land:
			continue
		var p := spot_pos(id)
		for k in 10:
			var a := TAU * k / 10.0
			pts.append(p + Vector2(cos(a), sin(a)) * PATCH_RADIUS * scale)
	var hull := Geometry2D.convex_hull(pts)
	_patches[land] = hull
	return hull


func _draw_patch(c: CanvasItem, land: String) -> void:
	var hull := _patch_polygon(land)
	if hull.size() < 3:
		return
	var tint := land_color(land)
	c.draw_colored_polygon(hull, Color(tint, 0.55))
	c.draw_polyline(hull, style.realm_line, 2.0)


func _draw_roads(c: CanvasItem) -> void:
	for id in config.territory_count():
		for n in config.neighbours_of(id):
			var o := int(n)
			if o > id:
				_dashed(c, spot_pos(id), spot_pos(o), Color(style.realm_line, 0.55))
	for t in config.home_touches:
		_dashed(c, home_screen(), spot_pos(int(t)), Color(style.realm_line, 0.8))


func _dashed(c: CanvasItem, a: Vector2, b: Vector2, color: Color) -> void:
	var length := a.distance_to(b)
	var dir := (b - a) / maxf(length, 0.001)
	var at := SPOT_RADIUS * scale
	while at < length - SPOT_RADIUS * scale:
		var to := minf(at + 7.0, length - SPOT_RADIUS * scale)
		c.draw_line(a + dir * at, a + dir * to, color, 1.5)
		at += 13.0


func _draw_home(c: CanvasItem) -> void:
	var p := home_screen()
	var u := scale
	c.draw_circle(p, HOME_RADIUS * u * 1.15, Color(style.ink, 0.35))
	c.draw_circle(p, HOME_RADIUS * u, style.keep_stone)
	c.draw_arc(p, HOME_RADIUS * u, 0.0, TAU, 28, style.grace, 2.0)
	draw_castle(c, p + Vector2(0, 3.0 * u), u * 1.25, style.keep_light, style.keep_dark, style.ink)
	draw_banner(c, p + Vector2(0, -22.0 * u), u * 1.5)


func _draw_spot(c: CanvasItem, id: int, realm: RealmState, keep_level: int, glow: float) -> void:
	var p := spot_pos(id)
	var u := scale
	var held := realm.is_held(id)
	var why := realm.can_attack(id, keep_level, config)
	if why == "":
		c.draw_circle(p, SPOT_RADIUS * u * (1.55 + 0.18 * glow), Color(style.grace_pale, 0.16 + 0.16 * glow))
		c.draw_circle(p, SPOT_RADIUS * u * 1.3, Color(style.grace_pale, 0.3))
		c.draw_arc(p, SPOT_RADIUS * u * 1.3, 0.0, TAU, 32, Color(style.grace_pale, 0.7), 2.0)
	c.draw_circle(p + Vector2(0, 2.0 * u), SPOT_RADIUS * u, Color(style.ink, 0.35))
	c.draw_circle(p, SPOT_RADIUS * u, style.realm_parchment.lightened(0.1) if not held else style.realm_parchment.lightened(0.22))
	c.draw_arc(p, SPOT_RADIUS * u, 0.0, TAU, 28, style.banner if held else style.realm_line, 2.5 if held else 1.5)
	draw_kind(c, config.kind_of(id), p, u * 1.4, config.land_of(id))
	if held:
		draw_banner(c, p + Vector2(SPOT_RADIUS * 0.7, -SPOT_RADIUS * 0.95) * u, u * 1.5)
		if int(realm.chest_gold.get(id, 0)) > 0:
			draw_coins(c, p + Vector2(-SPOT_RADIUS * 0.85, SPOT_RADIUS * 0.75) * u, u * 1.5, 3)
	if realm.attacking == id:
		draw_swords(c, p + Vector2(SPOT_RADIUS * 0.7, SPOT_RADIUS * 0.7) * u, u * 1.6)


func _draw_cursor(c: CanvasItem, id: int) -> void:
	var p := spot_pos(id)
	var r := SPOT_RADIUS * scale * 1.35
	c.draw_arc(p, r, 0.0, TAU, 36, style.ink, 6.0)
	c.draw_arc(p, r, 0.0, TAU, 36, style.grace, 3.5)


# ------------------------------------------------------------------ pictures (centre `p`, `u` pixels per unit)
## The picture of a territory kind, in ink and the land's own tints.
func draw_kind(c: CanvasItem, kind: String, p: Vector2, u: float, land := "") -> void:
	var line := style.realm_line
	match kind:
		"farmland":
			for k in 3:
				var y := -9.0 + 9.0 * k
				c.draw_rect(Rect2(p + Vector2(-17, y - 3.0) * u, Vector2(34, 6) * u), style.hay if k % 2 == 0 else style.leaf)
			c.draw_rect(Rect2(p + Vector2(-17, -12) * u, Vector2(34, 24) * u), line, false, 1.5)
		"forest":
			for off in [Vector2(-9, 3), Vector2(8, 5), Vector2(0, -6)]:
				var t: Vector2 = p + off * u
				c.draw_colored_polygon(PackedVector2Array([t + Vector2(0, -13) * u, t + Vector2(-8, 4) * u, t + Vector2(8, 4) * u]),
					style.leaf_dark if off.x == 0.0 else style.leaf)
				c.draw_rect(Rect2(t + Vector2(-1.2, 4) * u, Vector2(2.4, 5) * u), style.wood_dark)
		"hills":
			c.draw_colored_polygon(_arc_poly(p + Vector2(-8, 9) * u, 15.0 * u, 12.0 * u), style.dirt)
			c.draw_colored_polygon(_arc_poly(p + Vector2(9, 9) * u, 12.0 * u, 16.0 * u), style.moss)
			c.draw_polyline(_arc_poly(p + Vector2(-8, 9) * u, 15.0 * u, 12.0 * u), line, 1.5)
			c.draw_polyline(_arc_poly(p + Vector2(9, 9) * u, 12.0 * u, 16.0 * u), line, 1.5)
		"market_town":
			for off in [Vector2(-10, 4), Vector2(9, 5)]:
				var h: Vector2 = p + off * u
				c.draw_rect(Rect2(h + Vector2(-6, -3) * u, Vector2(12, 10) * u), style.wood_light)
				c.draw_colored_polygon(PackedVector2Array([h + Vector2(-8, -3) * u, h + Vector2(8, -3) * u, h + Vector2(0, -11) * u]), style.banner)
			# A striped awning: the market.
			for k in 4:
				c.draw_rect(Rect2(p + Vector2(-8 + 4 * k, -14) * u, Vector2(4, 5) * u), style.grace if k % 2 == 0 else style.bone)
			c.draw_rect(Rect2(p + Vector2(-8, -14) * u, Vector2(16, 5) * u), line, false, 1.0)
		"shrine":
			c.draw_circle(p + Vector2(0, -2) * u, 15.0 * u, Color(style.grace_pale, 0.35))
			c.draw_rect(Rect2(p + Vector2(-8, 6) * u, Vector2(16, 4) * u), style.stone_light)
			c.draw_rect(Rect2(p + Vector2(-4, -9) * u, Vector2(8, 15) * u), style.bone)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -9) * u, p + Vector2(8, -9) * u, p + Vector2(0, -16) * u]), style.grace)
			c.draw_rect(Rect2(p + Vector2(-4, -9) * u, Vector2(8, 15) * u), line, false, 1.0)
		"capital":
			draw_castle(c, p, u * 1.05, style.keep_light.lightened(0.15), style.keep_stone, line)
	if land == "":
		return


func _arc_poly(base: Vector2, w: float, h: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 9:
		var a := PI * k / 8.0
		pts.append(base + Vector2(-cos(a) * w, -sin(a) * h))
	return pts


## A small castle: a wall, two towers with merlons, a gate.
static func draw_castle(c: CanvasItem, p: Vector2, u: float, light: Color, dark: Color, line: Color) -> void:
	c.draw_rect(Rect2(p + Vector2(-12, -2) * u, Vector2(24, 13) * u), light)
	for side in [-1.0, 1.0]:
		var t: Vector2 = p + Vector2(side * 11.0, -4.0) * u
		c.draw_rect(Rect2(t + Vector2(-5, -9) * u, Vector2(10, 22) * u), dark)
		for k in 3:
			c.draw_rect(Rect2(t + Vector2(-5.0 + 4.0 * k, -12) * u, Vector2(2.4, 3.5) * u), dark)
		c.draw_rect(Rect2(t + Vector2(-5, -9) * u, Vector2(10, 22) * u), line, false, 1.0)
	c.draw_rect(Rect2(p + Vector2(-4, 3) * u, Vector2(8, 8) * u), line)
	c.draw_rect(Rect2(p + Vector2(-12, -2) * u, Vector2(24, 13) * u), line, false, 1.0)


## Our banner: a pole and a red cloth with a notched end.
func draw_banner(c: CanvasItem, p: Vector2, u: float) -> void:
	c.draw_line(p + Vector2(0, 9) * u, p + Vector2(0, -9) * u, style.wood_dark, 2.0)
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(1, -9) * u, p + Vector2(11, -7) * u, p + Vector2(8, -3.5) * u,
		p + Vector2(11, 0) * u, p + Vector2(1, -1) * u]), style.banner)
	c.draw_polyline(PackedVector2Array([p + Vector2(1, -9) * u, p + Vector2(11, -7) * u, p + Vector2(8, -3.5) * u,
		p + Vector2(11, 0) * u, p + Vector2(1, -1) * u, p + Vector2(1, -9) * u]), style.ink, 1.0)
	c.draw_circle(p + Vector2(0, -10) * u, 1.6 * u, style.grace)


## A coin stack of `n` coins.
func draw_coins(c: CanvasItem, p: Vector2, u: float, n := 3) -> void:
	for k in n:
		var y := -float(k) * 3.4 * u
		var e := PackedVector2Array()
		for j in 12:
			var a := TAU * j / 12.0
			e.append(p + Vector2(cos(a) * 7.0 * u, y + sin(a) * 3.0 * u))
		c.draw_rect(Rect2(p + Vector2(-7.0 * u, y), Vector2(14.0 * u, 3.2 * u)), style.grace_dark)
		c.draw_colored_polygon(e, style.grace)
		c.draw_polyline(e + PackedVector2Array([e[0]]), style.ink, 1.0)


## Crossed swords, in the telegraph red.
func draw_swords(c: CanvasItem, p: Vector2, u: float) -> void:
	c.draw_circle(p, 10.0 * u, Color(style.ink, 0.75))
	for s in [-1.0, 1.0]:
		var a := p + Vector2(-8 * s, -8) * u
		var b := p + Vector2(8 * s, 8) * u
		c.draw_line(a, b, style.telegraph.lightened(0.25), 2.6)
		var d := (b - a).normalized()
		c.draw_line(b - d * 5.0 * u + Vector2(-d.y, d.x) * 3.0 * u, b - d * 5.0 * u - Vector2(-d.y, d.x) * 3.0 * u, style.bone, 2.0)
	c.draw_arc(p, 10.0 * u, 0.0, TAU, 18, style.telegraph, 1.5)


## A skull, `size` pixels wide.
func draw_skull(c: CanvasItem, p: Vector2, size: float, lit := true) -> void:
	var col := style.bone if lit else Color(style.bone, 0.22)
	var r := size * 0.4
	c.draw_circle(p + Vector2(0, -size * 0.08), r, col)
	c.draw_rect(Rect2(p + Vector2(-r * 0.55, size * 0.12), Vector2(r * 1.1, size * 0.3)), col)
	var hole := style.ink
	c.draw_circle(p + Vector2(-r * 0.4, -size * 0.1), r * 0.26, hole)
	c.draw_circle(p + Vector2(r * 0.4, -size * 0.1), r * 0.26, hole)
	c.draw_rect(Rect2(p + Vector2(-r * 0.3, size * 0.26), Vector2(r * 0.6, size * 0.14)), Color(hole, 0.55))


## A row of `of` skulls, `n` lit.
func draw_skulls(c: CanvasItem, p: Vector2, n: int, of := 5, size := 22.0) -> void:
	for k in of:
		draw_skull(c, p + Vector2(k * (size + 3.0) + size * 0.5, size * 0.5), size, k < n)


## An icon for the reason an attack is refused (`why` from RealmState.can_attack), centred on `p`.
func draw_reason(c: CanvasItem, why: String, p: Vector2, size: float) -> void:
	var u := size / 36.0
	match why:
		"own":
			draw_banner(c, p + Vector2(-3, 4) * u, u * 1.9)
		"attacking":
			draw_swords(c, p, u * 1.6)
		"not_adjacent":
			# Two ends of a road with a gap between them, crossed out.
			c.draw_circle(p + Vector2(-13, 4) * u, 4.0 * u, style.realm_line)
			c.draw_circle(p + Vector2(13, 4) * u, 4.0 * u, style.realm_line)
			c.draw_line(p + Vector2(-9, 4) * u, p + Vector2(-3, 4) * u, style.bone, 2.0)
			c.draw_line(p + Vector2(3, 4) * u, p + Vector2(9, 4) * u, style.bone, 2.0)
			c.draw_line(p + Vector2(-5, -10) * u, p + Vector2(5, 14) * u, style.telegraph, 3.0)
		"limit":
			for k in 3:
				draw_banner(c, p + Vector2(-12 + 12 * k, 6) * u, u * 1.1)
			c.draw_line(p + Vector2(-16, 14) * u, p + Vector2(16, 14) * u, style.grace, 3.0)
		_:
			c.draw_circle(p, 12.0 * u, Color(style.telegraph, 0.8))
			c.draw_line(p + Vector2(-6, -6) * u, p + Vector2(6, 6) * u, style.bone, 3.0)
			c.draw_line(p + Vector2(6, -6) * u, p + Vector2(-6, 6) * u, style.bone, 3.0)
