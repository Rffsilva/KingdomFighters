class_name RealmMapPainter
extends RefCounted
## The realm map, painted (realm map step 1, painted look 2026-11-13): a hand-painted war map lying on the throne
## room's table. One landmass in a sea, a worn parchment sheet with grain, a compass rose and the Kingdom's name; the
## six lands share borders, each with its own motif (goblin junk fens, grave hills, orc steppe with tents, troll
## forest and caves, lava fields, dragon peaks), rivers, a road along every neighbour link. Every territory is a small
## painted place of its kind (walled farm, forest lodge, hill quarry, market town, shrine, the race's stronghold);
## the Kingdom's castle stands on an isle in the north-west sea. Held land wears the Kingdom's colour and flies its banner, land we can
## attack has a soft pulsing outline, gold waiting is a coin stack, a fight is crossed swords and a march line.
##
## Two layers so the map is drawn no more than it must be: `draw_ground` (the sheet, sea, land, rivers, roads; only
## when the size changes) and `draw_marks` (places, tints, marks, cursor and the small life, when something
## changes). Everything is generated from a fixed seed, procedurally (no art files). Every colour comes from
## ArtStyle. View-side only: it reads the RealmState and the RealmConfig and changes nothing.

const Pace := preload("res://scripts/game/frame_pace.gd")

## Map units around a territory's place, and the radius of the touch target around its centre.
const SPOT_RADIUS := 36.0
const HIT_RADIUS := 51.0
## The part of the map the view fits: the sheet, sea margins and the castle's isle.
const VIEW := Rect2(-110, 0, 1820, 900)
const HOME_RADIUS := 32.0
const SEED := 20261113
## The coast: a superellipse (tools/gen_realm_map.py puts the rim sites on the same curve).
const COAST_CENTER := Vector2(800, 455)
const COAST_RADII := Vector2(700, 400)
const COAST_POWER := 2.9
const WARP := 46.0
## Bays and capes on the coast: (angle, depth as a share of the radius, width in radians).
const COAST_BAYS := [Vector3(-0.35, 0.03, 0.15), Vector3(2.5, -0.05, 0.12), Vector3(0.05, -0.05, 0.1), Vector3(-2.2, -0.04, 0.1)]
## The small life moves in steps of this many a second.
const LIFE_HZ := 8.0
const KIND_NAMES := {"farmland": "Farmland", "forest": "Forest", "hills": "Hills", "market_town": "Market town",
	"shrine": "Shrine", "capital": "Capital"}

var style: ArtStyle
var config: RealmConfig
## The map's frame inside the canvas and the map units to pixels scale.
var area := Rect2()
var scale := 1.0
## The Kingdom's name, written on the map.
var kingdom_name := "Your Kingdom"
## The small life (banner sway, cloud shadows, the sea's edge, the march) and its clock in seconds.
var animated := true
var time := 0.0
## What the marks need besides the realm (set by the screen before it draws): the stores ({gold, food, timber, stone})
## for the up arrow, and the clock for the raid's countdown.
var stores: Dictionary = {}
var now := 0
var _origin := Vector2.ZERO
var _lwk := 1.0
var _built := false
var _noise := FastNoiseLite.new()
var _coast := PackedVector2Array()
var _cells: Array = []
var _tcells: Dictionary = {}
var _rivers: Array = []
var _roads: Array = []
var _decor: Array = []
var _sheet := PackedVector2Array()
var _shallows: Array = []
var _grain := PackedVector2Array()
var _grain_light := PackedVector2Array()
var _ripples := PackedVector2Array()
var _blots: Array = []
var _clouds: Array = []
var _lava := Color()


func _init(art: ArtStyle, cfg: RealmConfig) -> void:
	style = art
	config = cfg
	_lava = art.telegraph.lerp(art.grace, 0.45)


## Whether the small life may move: not with reduced effects, and not while the frame pace is switched off (a tool
## measuring the idle cost).
static func life_allowed() -> bool:
	return not ViewSettings.reduced_effects_on() and Pace.enabled


## Fits the map's view in `rect`, centred.
func fit(rect: Rect2) -> void:
	area = rect
	scale = minf(rect.size.x / VIEW.size.x, rect.size.y / VIEW.size.y)
	_origin = rect.position + (rect.size - VIEW.size * scale) / 2.0 - VIEW.position * scale


func to_screen(map_pos: Vector2) -> Vector2:
	return _origin + map_pos * scale


func from_screen(p: Vector2) -> Vector2:
	return (p - _origin) / scale


func spot_pos(id: int) -> Vector2:
	return to_screen(Vector2(config.territory(id).get("pos", Vector2i.ZERO)))


func home_screen() -> Vector2:
	return to_screen(Vector2(config.home_pos))


## The territory whose place is under screen point `p`, or -1.
func spot_at(p: Vector2) -> int:
	var best := -1
	var best_d := (HIT_RADIUS * scale) * (HIT_RADIUS * scale)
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


func race_of_land(land: String) -> String:
	var i := config.lands.find(land)
	return str(config.land_races[i]) if i >= 0 else ""


## Whether a kind has a drawn place (every kind does).
static func has_place(kind: String) -> bool:
	return KIND_NAMES.has(kind)


## The coast in map units, and a territory's ground.
func coast_polygon() -> PackedVector2Array:
	_build()
	return _coast


func territory_ground(id: int) -> PackedVector2Array:
	_build()
	return _tcells.get(id, PackedVector2Array())


# ------------------------------------------------------------------ the map
## The whole map in one go (a canvas that does not split the layers).
func draw_map(c: CanvasItem, realm: RealmState, keep_level: int, cursor: int, glow := 1.0) -> void:
	draw_ground(c)
	draw_marks(c, realm, keep_level, cursor, glow)


## The still layer: table, sheet, sea, land, borders, rivers, roads, the compass and the name. Drawn when the size changes.
func draw_ground(c: CanvasItem) -> void:
	_build()
	c.draw_rect(area, style.wood_dark)
	for k in range(1, 7):
		var x := area.position.x + area.size.x * k / 7.0
		c.draw_line(Vector2(x, area.position.y), Vector2(x, area.end.y), Color(style.ink, 0.3), 2.0)
	_lwk = 1.0 / maxf(scale, 0.2)
	c.draw_set_transform(_origin, 0.0, Vector2(scale, scale))
	_draw_sheet(c)
	_draw_sea(c)
	_draw_land(c)
	_draw_rivers(c)
	_draw_territory_lines(c)
	_draw_roads(c)
	for d in _decor:
		_draw_decor(c, d)
	_draw_ships(c)
	_draw_compass(c)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_lwk = 1.0
	_draw_title(c)


## What is shown on territory `id`: {held, attackable, coins (0 to 3, the stack shown), attacked}, and for held land
## {hold, hold_low, fort, governed, upgrade (an upgrade can be bought), goods (the good its Yield makes, or ""),
## raided, raid_left (seconds, -1 once the defence is begun)}.
func marks_of(id: int, realm: RealmState, keep_level: int) -> Dictionary:
	var held := realm.is_held(id)
	var gold := int(realm.chest_gold.get(id, 0)) if held else 0
	var out := {"held": held, "attackable": realm.can_attack(id, keep_level, config) == "",
		"coins": 0 if gold <= 0 else (3 if gold >= 100 else (2 if gold >= 40 else 1)), "attacked": realm.attacking == id,
		"hold": 0, "hold_low": false, "fort": 0, "governed": false, "upgrade": false, "goods": "", "raided": false, "raid_left": 0}
	if not held:
		return out
	out.hold = realm.hold_of(id)
	out.hold_low = int(out.hold) < config.hold_lost
	out.fort = realm.track_level(id, "fort")
	out.governed = realm.governors.has(id)
	out.upgrade = RealmAdvice.any_upgrade(realm, config, keep_level, stores, id)
	if realm.track_level(id, "yield") >= 1:
		var made := config.yield_goods(id, realm.track_level(id, "yield"))
		if not made.is_empty():
			out.goods = str(made.keys()[0])
	if not realm.raid.is_empty() and int(realm.raid.territory) == id:
		out.raided = true
		out.raid_left = -1 if int(realm.raid.begun_at) >= 0 else int(realm.raid.lands_at) - now
	return out


## The layer that changes: tints, places, marks, the cursor, and the small life.
func draw_marks(c: CanvasItem, realm: RealmState, keep_level: int, cursor: int, glow := 1.0) -> void:
	_build()
	_lwk = 1.0
	if animated:
		_draw_sea_edge(c)
		_draw_clouds(c)
	var attackable: Array[int] = []
	for id in config.territory_count():
		var m := marks_of(id, realm, keep_level)
		if m.attackable:
			attackable.append(id)
		if m.held:
			_draw_held_ground(c, id)
	for id in attackable:
		_draw_attackable(c, id, glow)
	if not realm.raid.is_empty() and realm.is_held(int(realm.raid.territory)):
		_draw_raid_path(c, realm, int(realm.raid.territory), glow)
	if realm.attacking >= 0:
		_draw_march(c, realm, realm.attacking)
	_draw_home(c)
	for id in config.territory_count():
		_draw_spot(c, id, marks_of(id, realm, keep_level))
	if cursor >= 0:
		_draw_cursor(c, cursor, glow)


# ------------------------------------------------------------------ building (once, from the seed)
func _build() -> void:
	if _built:
		return
	_built = true
	_noise.seed = SEED
	_noise.frequency = 0.016
	_noise.fractal_octaves = 4
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	_build_coast()
	_build_cells()
	_build_sheet(rng)
	_build_rivers(rng)
	_build_roads(rng)
	_build_decor(rng)
	_build_sea_life(rng)


func _coast_point(t: float) -> Vector2:
	var ct := cos(t)
	var st := sin(t)
	var ex := 2.0 / COAST_POWER
	return COAST_CENTER + Vector2(signf(ct) * pow(absf(ct), ex) * COAST_RADII.x, signf(st) * pow(absf(st), ex) * COAST_RADII.y)


func _build_coast() -> void:
	var n := 200
	for k in n:
		var t := TAU * k / n
		var base := _coast_point(t)
		var dir := base - COAST_CENTER
		var f := 1.0 + 0.034 * _noise.get_noise_2d(cos(t) * 90.0 + 40.0, sin(t) * 90.0) \
			+ 0.018 * _noise.get_noise_2d(cos(t) * 260.0, sin(t) * 260.0 + 70.0) + 0.012 * _noise.get_noise_2d(cos(t) * 700.0, sin(t) * 700.0 + 5.0)
		# Two bays and a cape, so the coast is not a rounded box.
		for bay in COAST_BAYS:
			f += bay.y * exp(-pow(angle_difference(dir.angle(), bay.x) / bay.z, 2.0))
		_coast.append(COAST_CENTER + dir * f)


func _warp(p: Vector2) -> Vector2:
	return p + Vector2(_noise.get_noise_2d(p.x, p.y), _noise.get_noise_2d(p.x + 500.0, p.y + 300.0)) * WARP


## An edge a to b cut into short pieces and warped; both cells that share an edge get the very same points.
func _dense(a: Vector2, b: Vector2) -> PackedVector2Array:
	var snap := Vector2(0.5, 0.5)
	a = a.snapped(snap)
	b = b.snapped(snap)
	var flip := a.x > b.x or (a.x == b.x and a.y > b.y)
	var lo := b if flip else a
	var hi := a if flip else b
	var n := maxi(int(lo.distance_to(hi) / 14.0), 1)
	var pts := PackedVector2Array()
	for k in n + 1:
		pts.append(_warp(lo.lerp(hi, float(k) / n)))
	if flip:
		pts.reverse()
	return pts


func _warp_polygon(poly: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in poly.size():
		var seg := _dense(poly[i], poly[(i + 1) % poly.size()])
		for k in seg.size() - 1:
			out.append(seg[k])
	return out


func _clip_half(poly: PackedVector2Array, n: Vector2, d: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var da := n.dot(a) - d
		var db := n.dot(b) - d
		if da <= 0.0:
			out.append(a)
		if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0):
			out.append(a.lerp(b, da / (da - db)))
	return out


static func _area(poly: PackedVector2Array) -> float:
	var s := 0.0
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		s += a.x * b.y - b.x * a.y
	return absf(s) * 0.5


static func _largest(polys: Array) -> PackedVector2Array:
	var best := PackedVector2Array()
	var best_a := -1.0
	for p in polys:
		var a := _area(p)
		if a > best_a:
			best_a = a
			best = p
	return best


func _big_rect() -> PackedVector2Array:
	return PackedVector2Array([Vector2(-300, -300), Vector2(1900, -300), Vector2(1900, 1200), Vector2(-300, 1200)])


## Each land is the ground nearest its capital, each territory the ground nearest its place inside the land; the
## borders are warped by noise so they wander, and a border is shared between neighbours.
func _build_cells() -> void:
	var cap: Array = []
	for i in config.lands.size():
		cap.append(Vector2(config.territory(i * 6 + 5).get("pos", Vector2i.ZERO)))
	for i in config.lands.size():
		var poly := _big_rect()
		for j in cap.size():
			if j != i:
				poly = _clip_half(poly, cap[j] - cap[i], (cap[j] - cap[i]).dot((cap[i] + cap[j]) / 2.0))
		_cells.append(_largest(Geometry2D.intersect_polygons(_warp_polygon(poly), _coast)))
	for id in config.territory_count():
		var land_i := config.lands.find(config.land_of(id))
		var pi := Vector2(config.territory(id).get("pos", Vector2i.ZERO))
		var poly := _big_rect()
		for o in config.territory_count():
			if o != id and config.land_of(o) == config.land_of(id):
				var po := Vector2(config.territory(o).get("pos", Vector2i.ZERO))
				poly = _clip_half(poly, po - pi, (po - pi).dot((pi + po) / 2.0))
		_tcells[id] = _largest(Geometry2D.intersect_polygons(_warp_polygon(poly), _cells[land_i]))


func _build_sheet(rng: RandomNumberGenerator) -> void:
	var r := VIEW.grow(-10.0)
	var pts: Array[Vector2] = []
	var step := 22.0
	var x := r.position.x
	while x < r.end.x:
		pts.append(Vector2(x, r.position.y))
		x += step
	var y := r.position.y
	while y < r.end.y:
		pts.append(Vector2(r.end.x, y))
		y += step
	x = r.end.x
	while x > r.position.x:
		pts.append(Vector2(x, r.end.y))
		x -= step
	y = r.end.y
	while y > r.position.y:
		pts.append(Vector2(r.position.x, y))
		y -= step
	for p in pts:
		_sheet.append(p + Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(-4.0, 4.0)) \
			+ Vector2(_noise.get_noise_2d(p.x * 3.0, p.y * 3.0), _noise.get_noise_2d(p.y * 3.0, p.x * 3.0 + 9.0)) * 7.0)
	for k in 700:
		var p := Vector2(rng.randf_range(VIEW.position.x, VIEW.end.x), rng.randf_range(0.0, VIEW.end.y))
		var a := rng.randf_range(-0.5, 0.5) + (0.0 if k % 3 else PI * 0.5)
		var l := rng.randf_range(3.0, 11.0)
		_grain.append(p)
		_grain.append(p + Vector2(cos(a), sin(a)) * l)
	for k in 500:
		var p := Vector2(rng.randf_range(VIEW.position.x, VIEW.end.x), rng.randf_range(0.0, VIEW.end.y))
		_grain_light.append(p)
		_grain_light.append(p + Vector2(rng.randf_range(2.0, 6.0), rng.randf_range(-1.0, 1.0)))
	# Water stains, big and faint, and four darker corners where the sheet was held.
	for k in 22:
		_blots.append([Vector2(rng.randf_range(VIEW.position.x, VIEW.end.x), rng.randf_range(0.0, VIEW.end.y)), rng.randf_range(24.0, 90.0), rng.randf_range(0.03, 0.08)])
	for corner in [VIEW.position, Vector2(VIEW.end.x, VIEW.position.y), Vector2(VIEW.position.x, VIEW.end.y), VIEW.end]:
		_blots.append([corner, 120.0, 0.16])


func _build_sea_life(rng: RandomNumberGenerator) -> void:
	for d in [60.0, 34.0, 16.0]:
		_shallows.append(_largest(Geometry2D.offset_polygon(_coast, d, Geometry2D.JOIN_ROUND)))
	var ring := _largest(Geometry2D.offset_polygon(_coast, 40.0, Geometry2D.JOIN_ROUND))
	var frame := VIEW.grow(-44.0)
	var tries := 0
	while _ripples.size() < 840 and tries < 4000:
		tries += 1
		var p := Vector2(rng.randf_range(frame.position.x + 10.0, frame.end.x - 10.0), rng.randf_range(frame.position.y + 10.0, frame.end.y - 10.0))
		if Geometry2D.is_point_in_polygon(p, ring):
			continue
		_ripples.append(p + Vector2(-6, 0))
		_ripples.append(p + Vector2(-2, -2.5))
		_ripples.append(p + Vector2(-2, -2.5))
		_ripples.append(p + Vector2(2, 0))
		_ripples.append(p + Vector2(2, 0))
		_ripples.append(p + Vector2(6, -2.5))
	for k in 4:
		_clouds.append([Vector2(rng.randf_range(0.0, VIEW.size.x), rng.randf_range(80.0, 820.0)), Vector2(rng.randf_range(150.0, 230.0), rng.randf_range(50.0, 80.0)), rng.randf_range(5.0, 11.0)])


func _build_rivers(rng: RandomNumberGenerator) -> void:
	for src: Vector2 in [Vector2(1215, 520), Vector2(770, 200), Vector2(300, 590), Vector2(1180, 255)]:
		var pts := PackedVector2Array([src])
		var dir := (src - COAST_CENTER).normalized()
		var p: Vector2 = src
		for step in 90:
			var turn := _noise.get_noise_2d(p.x * 2.0 + 77.0, p.y * 2.0) * 1.1
			dir = dir.rotated(turn * 0.35 + rng.randf_range(-0.08, 0.08))
			dir = dir.lerp((p - COAST_CENTER).normalized(), 0.04).normalized()
			p += dir * 12.0
			pts.append(p)
			if not Geometry2D.is_point_in_polygon(p, _coast):
				break
		_rivers.append(pts)


func _build_roads(rng: RandomNumberGenerator) -> void:
	for id in config.territory_count():
		for n in config.neighbours_of(id):
			var o := int(n)
			if o > id:
				_roads.append(_road(Vector2(config.territory(id).get("pos", Vector2i.ZERO)), Vector2(config.territory(o).get("pos", Vector2i.ZERO)), rng, false))
	for t in config.home_touches:
		_roads.append(_road(Vector2(config.home_pos) + Vector2(0, 14), Vector2(config.territory(int(t)).get("pos", Vector2i.ZERO)), rng, true))


func _road(a: Vector2, b: Vector2, rng: RandomNumberGenerator, main: bool) -> Dictionary:
	var side := (b - a).orthogonal().normalized() * (b - a).length() * rng.randf_range(-0.12, 0.12)
	var pts := PackedVector2Array()
	for k in 13:
		var f := float(k) / 12.0
		pts.append(a.lerp(b, f) + side * 4.0 * f * (1.0 - f))
	return {"pts": pts, "main": main}


func _near_spot(p: Vector2, gap: float) -> bool:
	for id in config.territory_count():
		if p.distance_to(Vector2(config.territory(id).get("pos", Vector2i.ZERO))) < gap:
			return true
	return p.distance_to(Vector2(config.home_pos)) < gap + 30.0


func _pick(rng: RandomNumberGenerator, land_i: int, placed: Array, gap: float, spot_gap := 54.0) -> Variant:
	var cell: PackedVector2Array = _cells[land_i]
	var bb := Rect2(cell[0], Vector2.ZERO)
	for q in cell:
		bb = bb.expand(q)
	for attempt in 60:
		var p := Vector2(rng.randf_range(bb.position.x, bb.end.x), rng.randf_range(bb.position.y, bb.end.y))
		if not Geometry2D.is_point_in_polygon(p, cell) or _near_spot(p, spot_gap):
			continue
		var ok := true
		for q in placed:
			if p.distance_to(q) < gap:
				ok = false
				break
		if ok:
			placed.append(p)
			return p
	return null


## The motif of each land, scattered by the seed. Items are sorted by depth when drawn.
func _build_decor(rng: RandomNumberGenerator) -> void:
	var placed: Array = []
	var motif := {
		"scrapmoor": [["tuft", 22], ["puddle", 6], ["scrap", 7], ["tuft_dark", 8]],
		"barrowfields": [["mound", 10], ["dead_tree", 9], ["stone", 6]],
		"warcamp": [["grass", 24], ["tent", 6], ["spikes", 4]],
		"deepmoss": [["clump", 9], ["cave", 3]],
		"ember_marches": [["lava_pool", 7], ["crack", 7], ["volcano", 2], ["ash", 8]],
		"cinderspine": [["peak", 0]],
	}
	for i in config.lands.size():
		var land := str(config.lands[i])
		for entry in motif.get(land, []):
			var kind: String = entry[0]
			if kind == "peak":
				_peaks(rng, i)
				continue
			for k in int(entry[1]):
				var gap := 62.0 if kind == "clump" else (46.0 if kind in ["volcano", "cave", "tent"] else 24.0)
				var p = _pick(rng, i, placed, gap, 60.0 if kind == "clump" else 54.0)
				if p == null:
					continue
				if kind == "clump":
					for m in rng.randi_range(5, 8):
						_decor.append({"k": "tree", "p": p + Vector2(rng.randf_range(-26, 26), rng.randf_range(-14, 14)), "s": rng.randf_range(0.8, 1.25), "land": land})
				elif kind in ["puddle", "lava_pool", "crack", "mound"]:
					_decor.append({"k": kind, "p": p, "s": rng.randf_range(0.8, 1.3), "land": land, "poly": _blob(rng, 7, 1.0)})
				else:
					_decor.append({"k": kind, "p": p, "s": rng.randf_range(0.85, 1.2), "land": land})
	# A few foothills along the barrow and warcamp edges echo the spine.
	for i in [1, 2]:
		for k in 4:
			var p = _pick(rng, i, placed, 40.0)
			if p != null:
				_decor.append({"k": "peak", "p": p, "s": rng.randf_range(0.5, 0.8), "land": str(config.lands[i])})
	_decor.sort_custom(func(a, b): return a.p.y < b.p.y)


## The mountain spine: peaks along a wandering line through the Cinderspine, tallest in the middle.
func _peaks(rng: RandomNumberGenerator, land_i: int) -> void:
	var cap := Vector2(config.territory(land_i * 6 + 5).get("pos", Vector2i.ZERO))
	var a := cap + Vector2(-150, -170)
	var b := cap + Vector2(170, 175)
	var placed: Array = []
	for k in 34:
		var f := float(k) / 33.0
		var p := a.lerp(b, f) + Vector2(sin(f * 7.0) * 38.0, 0.0) + Vector2(rng.randf_range(-34, 34), rng.randf_range(-26, 26))
		if not Geometry2D.is_point_in_polygon(p, _cells[land_i]) or _near_spot(p, 50.0):
			continue
		var close := false
		for q in placed:
			if p.distance_to(q) < 22.0:
				close = true
		if close:
			continue
		placed.append(p)
		_decor.append({"k": "peak", "p": p, "s": rng.randf_range(0.8, 1.35) * (1.0 - 0.45 * absf(f - 0.5)), "land": "cinderspine"})


func _blob(rng: RandomNumberGenerator, n: int, radius: float) -> Array:
	var pts: Array = []
	for k in n:
		var a := TAU * k / n
		var r := radius * rng.randf_range(0.7, 1.2)
		pts.append(Vector2(cos(a) * r, sin(a) * r * 0.6))
	return pts


# ------------------------------------------------------------------ the still layer
func _sea_color() -> Color:
	return style.water.lightened(0.22).lerp(style.realm_parchment, 0.3)


func _draw_sheet(c: CanvasItem) -> void:
	var shadow := PackedVector2Array()
	for p in _sheet:
		shadow.append(p + Vector2(7, 9))
	c.draw_colored_polygon(shadow, Color(style.ink, 0.45))
	c.draw_colored_polygon(_sheet, style.realm_parchment)
	for b in _blots:
		c.draw_circle(b[0], b[1], Color(style.realm_parchment_dark, b[2]))
	c.draw_multiline(_grain, Color(style.realm_parchment_dark, 0.22), _lwk * 0.8)
	c.draw_multiline(_grain_light, Color(style.bone, 0.22), _lwk)
	# The worn edge: darker toward the rim, a ragged ink-brown line.
	var ring := _ring(_sheet)
	c.draw_polyline(ring, Color(style.realm_parchment_dark, 0.5), 16.0)
	c.draw_polyline(ring, Color(style.realm_parchment_dark, 0.7), 7.0)
	c.draw_polyline(ring, Color(style.realm_line, 0.6), _lwk * 1.4)


func _draw_sea(c: CanvasItem) -> void:
	var frame := VIEW.grow(-40.0)
	c.draw_rect(frame, _sea_color())
	for blot in _blots:
		if frame.has_point(blot[0]):
			c.draw_circle(blot[0], blot[1] * 0.8, Color(style.water, blot[2] * 0.8))
	for k in _shallows.size():
		var col := _sea_color().lerp(style.bone, 0.14 + 0.16 * k)
		c.draw_colored_polygon(_shallows[k], Color(col, 0.7))
	c.draw_multiline(_ripples, Color(style.bone, 0.5), _lwk * 1.1)
	# The map's frame: a double ink line.
	c.draw_rect(frame, Color(style.realm_line, 0.9), false, _lwk * 2.2)
	c.draw_rect(frame.grow(-7.0), Color(style.realm_line, 0.6), false, _lwk * 1.0)


func _draw_land(c: CanvasItem) -> void:
	var sh := PackedVector2Array()
	for p in _coast:
		sh.append(p + Vector2(5, 7))
	c.draw_colored_polygon(sh, Color(style.ink, 0.32))
	c.draw_colored_polygon(_coast, style.realm_parchment.lightened(0.1))
	# The isle of the castle.
	var hp := Vector2(config.home_pos)
	var head := _ellipse(hp + Vector2(0, -2), 92.0, 40.0, 24)
	c.draw_colored_polygon(head, style.realm_parchment.lightened(0.1))
	c.draw_polyline(_ring(head), Color(style.realm_line, 0.5), _lwk * 1.2)
	for i in config.lands.size():
		c.draw_colored_polygon(_cells[i], Color(land_color(str(config.lands[i])), 0.62))
	# Ground wash inside each land: a lighter band along its edge so it is not flat.
	for i in config.lands.size():
		var tint := land_color(str(config.lands[i]))
		for o in Geometry2D.offset_polygon(_cells[i], -22.0):
			c.draw_polyline(_ring(o), Color(tint.lightened(0.18), 0.35), 14.0)
	# Borders between lands (inked) and the shore.
	for i in config.lands.size():
		c.draw_polyline(_ring(_cells[i]), Color(style.realm_line, 0.8), _lwk * 2.0)
	c.draw_polyline(_ring(_coast), Color(style.bone, 0.55), 11.0)
	c.draw_polyline(_ring(_coast), Color(style.realm_line, 0.95), _lwk * 2.4)


func _draw_territory_lines(c: CanvasItem) -> void:
	for id in config.territory_count():
		c.draw_polyline(_ring(_tcells[id]), Color(style.realm_line, 0.32), _lwk * 1.1)


func _draw_rivers(c: CanvasItem) -> void:
	var water := style.water.lerp(style.bone, 0.3)
	for r in _rivers:
		var n := (r as PackedVector2Array).size()
		for k in n - 1:
			c.draw_line(r[k], r[k + 1], Color(style.realm_line, 0.55), lerpf(2.2, 8.0, float(k) / maxf(n - 2, 1)) + 2.0)
		for k in n - 1:
			c.draw_line(r[k], r[k + 1], water, lerpf(2.2, 8.0, float(k) / maxf(n - 2, 1)))


func _draw_roads(c: CanvasItem) -> void:
	for r in _roads:
		var main: bool = r.main
		c.draw_polyline(r.pts, Color(style.realm_line, 0.5), 8.0 if main else 6.0)
		c.draw_polyline(r.pts, style.hay.lightened(0.25), 5.0 if main else 3.4)


func _draw_ships(c: CanvasItem) -> void:
	for s in [[Vector2(1595, 330), 1.0], [Vector2(-10, 640), -0.8], [Vector2(1560, 800), 0.8]]:
		var p: Vector2 = s[0]
		var sgn := signf(s[1])
		var u := absf(s[1])
		var ink := Color(style.realm_line, 0.9)
		_poly(c, p, u, [Vector2(-18 * sgn, 0), Vector2(18 * sgn, 0), Vector2(12 * sgn, 8), Vector2(-12 * sgn, 8)], style.wood, ink, 1.4)
		c.draw_line(p, p + Vector2(0, -26) * u, style.wood_dark, 2.0)
		_poly(c, p, u, [Vector2(1 * sgn, -25), Vector2(15 * sgn, -6), Vector2(1 * sgn, -6)], style.bone, ink, 1.2)
		_poly(c, p, u, [Vector2(-1 * sgn, -20), Vector2(-11 * sgn, -6), Vector2(-1 * sgn, -6)], style.bone.darkened(0.1), ink, 1.2)
		c.draw_polyline(PackedVector2Array([p + Vector2(-24 * sgn, 11) * u, p + Vector2(-16 * sgn, 9) * u, p + Vector2(-8 * sgn, 11) * u]), Color(style.bone, 0.7), 1.5)


func _draw_compass(c: CanvasItem) -> void:
	var p := Vector2(-10, 330)
	var r := 72.0
	c.draw_circle(p, r, Color(style.bone, 0.2))
	c.draw_arc(p, r, 0.0, TAU, 48, style.realm_line, _lwk * 1.6)
	c.draw_arc(p, r * 0.78, 0.0, TAU, 40, Color(style.realm_line, 0.6), _lwk)
	for k in 8:
		var a := -PI / 2.0 + TAU * k / 8.0
		var long := r * (1.0 if k % 2 == 0 else 0.6)
		var d := Vector2(cos(a), sin(a))
		var side := d.orthogonal() * r * 0.11
		var col := style.banner if k == 0 else (style.realm_line if k % 2 == 0 else style.realm_parchment_dark)
		c.draw_colored_polygon(PackedVector2Array([p + side, p + d * long, p - side]), Color(col, 0.95))
	c.draw_circle(p, r * 0.09, style.grace)
	c.draw_arc(p, r * 0.09, 0.0, TAU, 12, style.realm_line, _lwk)
	# North: a small fleur at the tip.
	_poly(c, p + Vector2(0, -r - 12.0), 1.0, [Vector2(0, -9), Vector2(6, 2), Vector2(0, -1), Vector2(-6, 2)], style.grace, style.realm_line, 1.2)


func _draw_title(c: CanvasItem) -> void:
	var font: Font = style.title_font if style.title_font != null else ThemeDB.fallback_font
	var size := maxi(int(round(34.0 * scale)), 13)
	var text := kingdom_name
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var centre := to_screen(Vector2(805, 30))
	var half := w / 2.0 + 30.0 * scale + 8.0
	var h := 22.0 * scale + 6.0
	var tail := 16.0 * scale
	var top := centre.y - h + 6.0
	var bottom := centre.y + h - 4.0
	var ribbon := PackedVector2Array([Vector2(centre.x - half - tail, top), Vector2(centre.x + half + tail, top),
		Vector2(centre.x + half + tail * 0.5, centre.y + 1.0), Vector2(centre.x + half + tail, bottom),
		Vector2(centre.x - half - tail, bottom), Vector2(centre.x - half - tail * 0.5, centre.y + 1.0)])
	var shadow := PackedVector2Array()
	for q in ribbon:
		shadow.append(q + Vector2(2, 3))
	c.draw_colored_polygon(shadow, Color(style.ink, 0.4))
	c.draw_colored_polygon(ribbon, style.banner.darkened(0.15))
	c.draw_polyline(_ring(ribbon), style.ink, 1.6)
	c.draw_rect(Rect2(centre.x - half, top + 3.0, half * 2.0, bottom - top - 6.0), Color(style.grace, 0.5), false, 1.0)
	var at := Vector2(centre.x - w / 2.0, centre.y + size * 0.34)
	c.draw_string(font, at + Vector2(1.5, 1.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(style.ink, 0.8))
	c.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, style.grace_pale)


# ------------------------------------------------------------------ decor (map units, under the map transform)
func _draw_decor(c: CanvasItem, d: Dictionary) -> void:
	var p: Vector2 = d.p
	var u: float = d.s
	var ln := Color(style.realm_line, 0.85)
	match str(d.k):
		"tree":
			var dark: bool = d.land == "deepmoss"
			_poly(c, p, u, [Vector2(-1.6, 0), Vector2(1.6, 0), Vector2(1.6, 6), Vector2(-1.6, 6)], style.wood_dark)
			_poly(c, p, u, [Vector2(0, -17), Vector2(-9, -3), Vector2(9, -3)], style.leaf_dark if dark else style.leaf, ln, 1.0)
			_poly(c, p, u, [Vector2(0, -11), Vector2(-11, 3), Vector2(11, 3)], style.leaf_dark.lightened(0.05) if dark else style.leaf.lightened(0.05), ln, 1.0)
		"dead_tree":
			c.draw_line(p, p + Vector2(0, -20) * u, style.wood_dark, 2.2 * u)
			c.draw_line(p + Vector2(0, -11) * u, p + Vector2(8, -19) * u, style.wood_dark, 1.6 * u)
			c.draw_line(p + Vector2(0, -7) * u, p + Vector2(-7, -15) * u, style.wood_dark, 1.6 * u)
			c.draw_line(p + Vector2(0, -16) * u, p + Vector2(-4, -24) * u, style.wood_dark, 1.4 * u)
		"peak":
			var h := 40.0
			var w := 24.0
			_poly(c, p, u, [Vector2(-w, 0), Vector2(0, -h), Vector2(w, 0)], style.stone_light.lightened(0.28), ln, 1.2)
			_poly(c, p, u, [Vector2(0, -h), Vector2(w, 0), Vector2(4, 0), Vector2(2, -h * 0.45)], style.stone.lightened(0.12))
			_poly(c, p, u, [Vector2(0, -h), Vector2(-7, -h * 0.68), Vector2(-2, -h * 0.74), Vector2(2, -h * 0.64), Vector2(6, -h * 0.7)], style.bone)
		"mound":
			_poly(c, p, u, _arc_pts(Vector2.ZERO, 18.0, 11.0), style.stone_light.lightened(0.2), ln, 1.0)
			c.draw_line(p + Vector2(3, -13) * u, p + Vector2(3, -23) * u, style.bone, 1.8 * u)
			c.draw_line(p + Vector2(-1, -19) * u, p + Vector2(7, -19) * u, style.bone, 1.8 * u)
		"stone":
			_poly(c, p, u, [Vector2(-5, 0), Vector2(-5, -9), Vector2(-2, -12), Vector2(2, -12), Vector2(5, -9), Vector2(5, 0)], style.bone.darkened(0.12), ln, 1.0)
		"tuft", "tuft_dark":
			var col := style.moss if d.k == "tuft" else style.leaf_dark
			for k in 4:
				c.draw_line(p + Vector2(-5 + 3.2 * k, 0) * u, p + Vector2(-6 + 4.2 * k, -9 - (k % 2) * 3) * u, col, 1.6 * u)
		"puddle":
			_poly(c, p, u, _scaled(d.poly, 16.0), Color(style.water.lerp(style.leaf, 0.35), 0.85), ln, 1.0)
		"scrap":
			_poly(c, p, u, [Vector2(-9, 3), Vector2(-6, -6), Vector2(2, -3), Vector2(8, 3)], style.wood_light.darkened(0.15), ln, 1.0)
			_poly(c, p, u, [Vector2(-2, -4), Vector2(3, -12), Vector2(9, -5), Vector2(6, 1)], style.dirt.lightened(0.35), ln, 1.0)
			c.draw_line(p + Vector2(-8, -1) * u, p + Vector2(-2, -9) * u, style.telegraph.darkened(0.3), 2.0 * u)
		"grass":
			for k in 3:
				c.draw_line(p + Vector2(-5 + 5 * k, 0) * u, p + Vector2(-6 + 5 * k, -7) * u, Color(style.hay, 0.9), 1.4 * u)
		"tent":
			_poly(c, p, u, [Vector2(-15, 0), Vector2(0, -22), Vector2(15, 0)], style.wood_light.lightened(0.1), ln, 1.2)
			_poly(c, p, u, [Vector2(-4, 0), Vector2(0, -9), Vector2(4, 0)], style.wood_dark)
			c.draw_line(p + Vector2(0, -22) * u, p + Vector2(0, -32) * u, style.wood_dark, 1.6 * u)
			_poly(c, p, u, [Vector2(0, -32), Vector2(8, -29), Vector2(0, -26)], style.telegraph.darkened(0.2))
		"spikes":
			for k in 4:
				_poly(c, p, u, [Vector2(-10 + 7 * k, 0), Vector2(-7 + 7 * k, -12), Vector2(-4 + 7 * k, 0)], style.wood_dark, ln, 0.8)
		"cave":
			_poly(c, p, u, _arc_pts(Vector2.ZERO, 18.0, 15.0), style.stone_light.lightened(0.15), ln, 1.2)
			_poly(c, p, u, _arc_pts(Vector2.ZERO, 8.0, 9.0), style.void_color)
		"lava_pool":
			_poly(c, p, u, _scaled(d.poly, 20.0), style.ink.lightened(0.1), ln, 1.0)
			_poly(c, p, u, _scaled(d.poly, 12.0), _lava, Color(style.grace, 0.7), 1.0)
		"crack":
			var a := Vector2(-20, 4)
			for k in 5:
				var b := a + Vector2(9, ((k * 7) % 5 - 2) * 3.0)
				c.draw_line(p + a * u, p + b * u, Color(style.ink, 0.9), 3.4 * u)
				c.draw_line(p + a * u, p + b * u, _lava, 1.6 * u)
				a = b
		"volcano":
			_poly(c, p, u, [Vector2(-30, 0), Vector2(-8, -34), Vector2(8, -34), Vector2(30, 0)], style.ink.lightened(0.22), ln, 1.3)
			_poly(c, p, u, [Vector2(-8, -34), Vector2(8, -34), Vector2(5, -29), Vector2(0, -32), Vector2(-5, -28)], _lava)
			c.draw_line(p + Vector2(-2, -32) * u, p + Vector2(-5, -22) * u, _lava, 2.0 * u)
			c.draw_circle(p + Vector2(3, -42) * u, 6.0 * u, Color(style.stone_light, 0.5))
			c.draw_circle(p + Vector2(-2, -50) * u, 8.0 * u, Color(style.stone_light, 0.35))
		"ash":
			for k in 3:
				c.draw_circle(p + Vector2(k * 5 - 5, (k % 2) * 3), 1.6 * u, Color(style.ink, 0.45))


func _scaled(pts: Array, k: float) -> Array:
	var out: Array = []
	for q in pts:
		out.append(q * k)
	return out


# ------------------------------------------------------------------ helpers
func _ellipse(centre: Vector2, rx: float, ry: float, n := 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n:
		var a := TAU * k / n
		pts.append(centre + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


static func _ring(poly: PackedVector2Array) -> PackedVector2Array:
	var out := poly.duplicate()
	if poly.size() > 0:
		out.append(poly[0])
	return out


func _scr(poly: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in poly:
		out.append(to_screen(q))
	return out


func _at(p: Vector2, u: float, pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in pts:
		out.append(p + q * u)
	return out


## A polygon of points local to `p`, scaled by `u`, filled and outlined.
func _poly(c: CanvasItem, p: Vector2, u: float, pts: Array, fill: Color, line := Color(0, 0, 0, 0), lw := 1.0) -> void:
	var arr := PackedVector2Array()
	for q in pts:
		arr.append(p + (q as Vector2) * u)
	if fill.a > 0.0:
		c.draw_colored_polygon(arr, fill)
	if line.a > 0.0:
		arr.append(arr[0])
		c.draw_polyline(arr, line, lw * _lwk)


func _box(c: CanvasItem, p: Vector2, u: float, x: float, y: float, w: float, h: float, fill: Color, line := Color(0, 0, 0, 0), lw := 1.0) -> void:
	if fill.a > 0.0:
		c.draw_rect(Rect2(p + Vector2(x, y) * u, Vector2(w, h) * u), fill)
	if line.a > 0.0:
		c.draw_rect(Rect2(p + Vector2(x, y) * u, Vector2(w, h) * u), line, false, lw * _lwk)


# ------------------------------------------------------------------ the changing layer
func _step() -> float:
	return floorf(time * LIFE_HZ) / LIFE_HZ if animated else 0.0


func _draw_sea_edge(c: CanvasItem) -> void:
	var t := _step()
	for k in 2:
		var grow := 11.0 + 3.5 * sin(t * 1.4 + k * 2.1) + 7.0 * k
		var ring := PackedVector2Array()
		for q in _coast:
			ring.append(to_screen(COAST_CENTER + (q - COAST_CENTER) * (1.0 + grow / 400.0)))
		c.draw_polyline(_ring(ring), Color(style.bone, 0.5 - 0.2 * k), maxf(2.0 * scale, 1.2))


func _draw_clouds(c: CanvasItem) -> void:
	var t := _step()
	for cl in _clouds:
		var x: float = fposmod(cl[0].x + t * cl[2] * 4.0 - VIEW.position.x, VIEW.size.x + 400.0) + VIEW.position.x - 200.0
		c.draw_colored_polygon(_scr(_ellipse(Vector2(x, cl[0].y), cl[1].x, cl[1].y, 18)), Color(style.ink, 0.07))


func _draw_held_ground(c: CanvasItem, id: int) -> void:
	var poly := _scr(territory_ground(id))
	if poly.size() < 3:
		return
	c.draw_colored_polygon(poly, Color(style.banner, 0.34))
	c.draw_polyline(_ring(poly), Color(style.banner.lightened(0.15), 0.9), maxf(3.0 * scale, 2.0))


func _draw_attackable(c: CanvasItem, id: int, glow: float) -> void:
	var poly := _scr(territory_ground(id))
	if poly.size() < 3:
		return
	c.draw_colored_polygon(poly, Color(style.grace_pale, 0.08 + 0.12 * glow))
	c.draw_polyline(_ring(poly), Color(style.grace_pale, 0.45 + 0.4 * glow), maxf((2.5 + 2.0 * glow) * scale * 1.3, 2.0))


func _draw_march(c: CanvasItem, realm: RealmState, id: int) -> void:
	var target := spot_pos(id)
	var origin := home_screen()
	var best := INF
	for n in config.neighbours_of(id):
		if realm.is_held(int(n)):
			var d := spot_pos(int(n)).distance_to(target)
			if d < best:
				best = d
				origin = spot_pos(int(n))
	if best == INF and not config.home_touches.has(id):
		return
	var dir := (target - origin).normalized()
	var a := origin + dir * SPOT_RADIUS * scale * 1.1
	var b := target - dir * SPOT_RADIUS * scale * 1.2
	var length := a.distance_to(b)
	var col := style.telegraph.lightened(0.2)
	var at := fposmod(_step() * 22.0 * scale, 14.0 * scale + 1.0) if animated else 0.0
	while at < length - 6.0 * scale:
		var to := minf(at + 8.0 * scale, length - 6.0 * scale)
		c.draw_line(a + dir * at, a + dir * to, Color(style.ink, 0.8), maxf(5.0 * scale, 3.5))
		c.draw_line(a + dir * at, a + dir * to, col, maxf(3.0 * scale, 2.2))
		at += 14.0 * scale
	var side := dir.orthogonal()
	var head := PackedVector2Array([b, b - dir * 12.0 * scale + side * 7.0 * scale, b - dir * 12.0 * scale - side * 7.0 * scale])
	c.draw_colored_polygon(head, col)
	c.draw_polyline(_ring(head), style.ink, 1.4)
	c.draw_circle(a, 4.0 * scale + 1.0, col)
	# The fight on the ground.
	var poly := _scr(territory_ground(id))
	if poly.size() >= 3:
		c.draw_colored_polygon(poly, Color(style.telegraph, 0.16))
		c.draw_polyline(_ring(poly), Color(style.telegraph, 0.9), maxf(3.0 * scale, 2.0))


func _draw_home(c: CanvasItem) -> void:
	var p := home_screen()
	var u := scale
	# Pier and boat in the water.
	c.draw_rect(Rect2(p + Vector2(-82, 14) * u, Vector2(36, 5) * u), style.wood_dark)
	for k in 4:
		c.draw_rect(Rect2(p + Vector2(-80 + 10 * k, 19) * u, Vector2(2.4, 7) * u), style.wood_dark)
	_poly(c, p + Vector2(-92, 16) * u, u, [Vector2(-12, -2), Vector2(12, -2), Vector2(8, 6), Vector2(-8, 6)], style.wood, style.ink, 1.2)
	# The rock and the castle: curtain wall, two towers, the keep and its flag.
	c.draw_colored_polygon(_at(p, u, _ellipse(Vector2(0, 14), 76.0, 18.0, 22)), style.stone_light.lerp(style.realm_parchment_dark, 0.35))
	var light := style.keep_light.lightened(0.12)
	var dark := style.keep_stone
	var line := style.ink
	_box(c, p, u, -52, -12, 104, 28, light, line, 1.4)
	for k in 11:
		_box(c, p, u, -52 + 9.6 * k, -17, 5.2, 6, light, line, 1.0)
	for tx in [-52.0, 52.0]:
		_box(c, p, u, tx - 12, -40, 24, 58, dark, line, 1.4)
		for k in 3:
			_box(c, p, u, tx - 12 + 9.5 * k, -46, 5, 7, dark, line, 1.0)
		_poly(c, p + Vector2(tx, -46) * u, u, [Vector2(-13, 0), Vector2(0, -22), Vector2(13, 0)], style.banner.darkened(0.2), line, 1.2)
		_box(c, p, u, tx - 2, -30, 4, 9, line)
	_box(c, p, u, -20, -58, 40, 76, light.lightened(0.05), line, 1.4)
	for k in 5:
		_box(c, p, u, -20 + 9.3 * k, -64, 5.4, 7, light.lightened(0.05), line, 1.0)
	_box(c, p, u, -6, -42, 12, 14, line)
	_poly(c, p, u, [Vector2(-9, 18), Vector2(-9, 2), Vector2(0, -6), Vector2(9, 2), Vector2(9, 18)], style.void_color, line, 1.2)
	c.draw_line(p + Vector2(0, -64) * u, p + Vector2(0, -92) * u, style.wood_dark, 2.4)
	draw_banner(c, p + Vector2(0, -83) * u, u * 1.9, _step() + 0.5)


func _draw_spot(c: CanvasItem, id: int, marks: Dictionary) -> void:
	var p := spot_pos(id)
	var u := scale
	var land := config.land_of(id)
	# Trodden ground under the place.
	c.draw_colored_polygon(_at(p, u, _ellipse(Vector2(0, 8), 40.0, 22.0, 20)), Color(style.dirt, 0.4))
	var ground := _at(p, u, _ellipse(Vector2(0, 5), 37.0, 20.0, 20))
	c.draw_colored_polygon(ground, Color(style.realm_parchment.lerp(land_color(land), 0.45), 0.9))
	c.draw_polyline(_ring(ground), Color(style.realm_line, 0.55), maxf(1.2 * u, 1.0))
	if marks.held and int(marks.fort) > 0:
		draw_fort(c, p, u, int(marks.fort))
	draw_kind(c, config.kind_of(id), p, u * 1.15, land)
	if marks.held:
		var b := p + Vector2(31, -26) * u
		draw_hold_mark(c, b + Vector2(5, -4) * u, 14.0 * u, int(marks.hold), bool(marks.hold_low))
		draw_banner(c, b, u * 1.5, _step() + id * 0.3)
		if int(marks.coins) > 0:
			draw_coins(c, p + Vector2(-34, 24) * u, u * 1.6, int(marks.coins))
		if marks.governed:
			draw_governor(c, p + Vector2(-33, -22) * u, u * 1.9)
		if str(marks.goods) != "":
			draw_good(c, str(marks.goods), p + Vector2(37, 4) * u, maxf(15.0 * u, 11.0), true)
		if marks.upgrade:
			var bob := (0.5 + 0.5 * sin(time * 4.0)) * 3.0 * u if animated else 0.0
			draw_arrow_up(c, p + Vector2(35, 26) * u - Vector2(0, bob), u * 1.6, style.stamina.lightened(0.15))
		if marks.raided:
			draw_raid_flag(c, p + Vector2(-26, -42) * u, u * 2.4, int(marks.raid_left), _step() + id * 0.3)
	if marks.attacked:
		draw_swords(c, p + Vector2(0, -6) * u, u * 2.0)


## The raided land: a pulsing border, and the raiders' path from the land they come from.
func _draw_raid_path(c: CanvasItem, realm: RealmState, id: int, glow: float) -> void:
	var poly := _scr(territory_ground(id))
	if poly.size() >= 3:
		c.draw_colored_polygon(poly, Color(style.telegraph, 0.08 + 0.1 * glow))
		c.draw_polyline(_ring(poly), Color(style.telegraph, 0.5 + 0.5 * glow), maxf((2.5 + 3.0 * glow) * scale, 2.2))
	var from := int(realm.raid.get("from", -1))
	if from < 0:
		return
	var target := spot_pos(id)
	var dir := (target - spot_pos(from)).normalized()
	var a := spot_pos(from) + dir * SPOT_RADIUS * scale * 1.1
	var b := target - dir * SPOT_RADIUS * scale * 1.2
	var length := a.distance_to(b)
	if length < 10.0:
		return
	var col := style.telegraph.lightened(0.15)
	var at := fposmod(_step() * 18.0 * scale, 14.0 * scale + 1.0) if animated else 0.0
	while at < length - 6.0 * scale:
		var to := minf(at + 7.0 * scale, length - 6.0 * scale)
		c.draw_line(a + dir * at, a + dir * to, Color(style.ink, 0.85), maxf(7.0 * scale, 4.6))
		c.draw_line(a + dir * at, a + dir * to, col, maxf(4.0 * scale, 2.8))
		at += 14.0 * scale
	var side := dir.orthogonal()
	var head := PackedVector2Array([b, b - dir * 11.0 * scale + side * 6.0 * scale, b - dir * 11.0 * scale - side * 6.0 * scale])
	c.draw_colored_polygon(head, col)
	c.draw_polyline(_ring(head), style.ink, 1.3)


func _draw_cursor(c: CanvasItem, id: int, glow: float) -> void:
	var p := spot_pos(id)
	var rx := 46.0 * scale + 2.0 * glow
	var ry := 32.0 * scale + 1.5 * glow
	var ring := _at(p, 1.0, _ellipse(Vector2(0, 4), rx, ry, 36))
	c.draw_polyline(_ring(ring), style.ink, 7.0)
	c.draw_polyline(_ring(ring), style.grace, 3.5)
	# Four studs and an arrow above, so it is found at a glance on a small screen.
	for k in 4:
		var a := PI / 4.0 + PI / 2.0 * k
		var d := Vector2(cos(a) * rx, 4.0 + sin(a) * ry)
		c.draw_circle(p + d, 4.5, style.ink)
		c.draw_circle(p + d, 3.0, style.grace_pale)
	var tip := p + Vector2(0, 4.0 - ry - 3.0)
	var arrow := PackedVector2Array([tip, tip + Vector2(-9, -12), tip + Vector2(9, -12)])
	c.draw_colored_polygon(arrow, style.grace)
	c.draw_polyline(_ring(arrow), style.ink, 1.6)


# ------------------------------------------------------------------ places (centre `p`, `u` pixels per unit)
## The painted place of a territory kind, about 70 units wide. `land` sets the capital's race.
func draw_kind(c: CanvasItem, kind: String, p: Vector2, u: float, land := "") -> void:
	var ln := Color(style.realm_line, 0.95)
	var lk := _lwk
	_lwk = 1.0
	match kind:
		"farmland":
			# A walled farm: fields in strips, a fence, a farmhouse with a thatched roof, a haystack.
			for k in 3:
				_box(c, p, u, -30, -6 + 8 * k, 28, 6.5, style.hay if k % 2 == 0 else style.leaf, ln, 0.8)
			_box(c, p, u, -33, -10, 66, 32, Color(0, 0, 0, 0), style.wood_dark, 1.6)
			for k in 8:
				_box(c, p, u, -33 + 9 * k - 1, -12, 2.4, 4, style.wood_dark)
			_box(c, p, u, 4, -6, 22, 17, style.wood_light.lightened(0.15), ln, 1.0)
			_poly(c, p, u, [Vector2(1, -6), Vector2(29, -6), Vector2(21, -19), Vector2(9, -19)], style.hay.darkened(0.15), ln, 1.0)
			_box(c, p, u, 12, 2, 6, 9, style.wood_dark)
			c.draw_circle(p + Vector2(-8, -16) * u, 6.0 * u, style.hay)
			c.draw_arc(p + Vector2(-8, -16) * u, 6.0 * u, 0.0, TAU, 14, ln, maxf(u, 1.0))
		"forest":
			# A forest lodge: a log cabin in a clump of pines, smoke from the chimney.
			for off in [Vector2(-26, 2), Vector2(24, 0), Vector2(-14, -12), Vector2(14, -14), Vector2(-30, 14), Vector2(30, 14)]:
				var t: Vector2 = p + off * u
				_poly(c, t, u, [Vector2(0, -20), Vector2(-9, -4), Vector2(9, -4)], style.leaf_dark, ln, 0.9)
				_poly(c, t, u, [Vector2(0, -13), Vector2(-11, 4), Vector2(11, 4)], style.leaf, ln, 0.9)
				_box(c, t, u, -1.4, 4, 2.8, 5, style.wood_dark)
			_box(c, p, u, -12, -2, 24, 16, style.wood_light, ln, 1.0)
			for k in 3:
				c.draw_line(p + Vector2(-12, 2 + 5 * k) * u, p + Vector2(12, 2 + 5 * k) * u, style.wood, maxf(u, 1.0))
			_poly(c, p, u, [Vector2(-16, -2), Vector2(16, -2), Vector2(0, -17)], style.wood_dark, ln, 1.0)
			_box(c, p, u, 6, -16, 4, 8, style.stone_light, ln, 0.8)
			_box(c, p, u, -3, 6, 6, 8, style.void_color)
			c.draw_circle(p + Vector2(10, -22) * u, 3.0 * u, Color(style.bone, 0.5))
			c.draw_circle(p + Vector2(12, -28) * u, 4.0 * u, Color(style.bone, 0.35))
		"hills":
			# A hill quarry: a grey cut face with stacked blocks, a crane and a cart.
			_poly(c, p, u, _arc_pts(Vector2(-12, 14), 28.0, 26.0), style.dirt.lightened(0.15), ln, 1.0)
			_poly(c, p, u, _arc_pts(Vector2(16, 14), 22.0, 30.0), style.moss.lightened(0.05), ln, 1.0)
			_poly(c, p, u, [Vector2(-4, 14), Vector2(-2, -4), Vector2(12, -8), Vector2(20, 14)], style.stone_light.lightened(0.3), ln, 1.0)
			for r in [[-1, 2, 9, 5], [9, 2, 9, 5], [3, 8, 10, 5], [-8, 8, 9, 5]]:
				_box(c, p, u, r[0], r[1], r[2], r[3], style.stone_light.lightened(0.42), ln, 0.8)
			c.draw_line(p + Vector2(-20, 16) * u, p + Vector2(-20, -10) * u, style.wood_dark, maxf(2.0 * u, 1.2))
			c.draw_line(p + Vector2(-20, -10) * u, p + Vector2(-3, -14) * u, style.wood_dark, maxf(2.0 * u, 1.2))
			c.draw_line(p + Vector2(-4, -14) * u, p + Vector2(-4, -2) * u, ln, maxf(u, 1.0))
			_box(c, p, u, -6, -2, 5, 4, style.stone_light.lightened(0.4), ln, 0.8)
			_box(c, p, u, 22, 12, 14, 7, style.wood, ln, 0.8)
			c.draw_circle(p + Vector2(25, 21) * u, 2.4 * u, style.wood_dark)
			c.draw_circle(p + Vector2(33, 21) * u, 2.4 * u, style.wood_dark)
		"market_town":
			# A market town: houses of different heights, a tower, striped awnings and a well.
			_box(c, p, u, -28, -2, 15, 18, style.wood_light.lightened(0.2), ln, 1.0)
			_poly(c, p, u, [Vector2(-31, -2), Vector2(-10, -2), Vector2(-20, -15)], style.banner, ln, 1.0)
			_box(c, p, u, -9, -14, 13, 30, style.stone_light.lightened(0.3), ln, 1.0)
			_poly(c, p, u, [Vector2(-12, -14), Vector2(7, -14), Vector2(-2, -28)], style.banner.darkened(0.15), ln, 1.0)
			_box(c, p, u, -4, -6, 3, 5, style.void_color)
			_box(c, p, u, 8, 2, 18, 14, style.wood_light.lightened(0.1), ln, 1.0)
			_poly(c, p, u, [Vector2(5, 2), Vector2(29, 2), Vector2(17, -10)], style.hay.darkened(0.2), ln, 1.0)
			for k in 5:
				_box(c, p, u, -22 + 5 * k, 16, 5, 5, style.grace if k % 2 == 0 else style.bone)
			_box(c, p, u, -22, 16, 25, 5, Color(0, 0, 0, 0), ln, 0.9)
			c.draw_circle(p + Vector2(15, 22) * u, 4.5 * u, style.stone_light.lightened(0.3))
			c.draw_circle(p + Vector2(15, 22) * u, 2.4 * u, style.water)
		"shrine":
			# A shrine: steps, four pillars, a pediment and a lit flame.
			c.draw_circle(p + Vector2(0, -6) * u, 26.0 * u, Color(style.grace_pale, 0.28))
			_box(c, p, u, -26, 12, 52, 5, style.stone_light.lightened(0.4), ln, 1.0)
			_box(c, p, u, -22, 8, 44, 5, style.stone_light.lightened(0.5), ln, 1.0)
			for k in 4:
				_box(c, p, u, -19 + 12.5 * k, -10, 5.5, 19, style.bone, ln, 0.9)
			_poly(c, p, u, [Vector2(-25, -10), Vector2(25, -10), Vector2(0, -26)], style.stone_light.lightened(0.45), ln, 1.2)
			_poly(c, p, u, [Vector2(-3, -12), Vector2(0, -20), Vector2(3, -12)], style.grace)
			_poly(c, p, u, [Vector2(0, 0), Vector2(-4, 5), Vector2(0, 9), Vector2(4, 5)], style.grace_pale, ln, 0.8)
		"capital":
			_draw_stronghold(c, p, u * 1.12, race_of_land(land))
	_lwk = lk


func _arc_pts(base: Vector2, w: float, h: float) -> Array:
	var pts: Array = []
	for k in 9:
		var a := PI * k / 8.0
		pts.append(base + Vector2(-cos(a) * w, -sin(a) * h))
	return pts


## The race's stronghold, the land's capital.
func _draw_stronghold(c: CanvasItem, p: Vector2, u: float, race: String) -> void:
	var ln := Color(style.ink, 0.95)
	match race:
		"goblin":
			# Scrap fort: leaning plank towers, a rag banner, a junk heap.
			for tx in [-22.0, 20.0]:
				_poly(c, p + Vector2(tx, 0) * u, u, [Vector2(-8, 16), Vector2(-6, -20), Vector2(8, -22), Vector2(9, 16)], style.wood_light.darkened(0.1), ln, 1.2)
				for k in 3:
					c.draw_line(p + Vector2(tx - 7, -12 + 9 * k) * u, p + Vector2(tx + 8, -12 + 9 * k) * u, style.wood_dark, maxf(u, 1.0))
				_poly(c, p + Vector2(tx, -22) * u, u, [Vector2(-10, 0), Vector2(0, -9), Vector2(10, 1)], style.dirt.lightened(0.3), ln, 1.0)
			_box(c, p, u, -16, -2, 32, 18, style.wood.lightened(0.05), ln, 1.2)
			_box(c, p, u, -5, 6, 10, 10, style.void_color)
			_poly(c, p + Vector2(0, 14) * u, u, [Vector2(-28, 6), Vector2(-22, -4), Vector2(-12, 0), Vector2(-6, -5), Vector2(-2, 6)], style.dirt.lightened(0.35), ln, 1.0)
			c.draw_line(p + Vector2(0, -2) * u, p + Vector2(0, -26) * u, style.wood_dark, maxf(2.0 * u, 1.2))
			_poly(c, p + Vector2(0, -26) * u, u, [Vector2(0, 0), Vector2(11, 3), Vector2(0, 7)], style.leaf_dark, ln, 1.0)
		"skeleton":
			# Bone keep: a pale barrow tower with a skull over the gate and two spires.
			_box(c, p, u, -22, -2, 44, 18, style.bone.darkened(0.25), ln, 1.2)
			for tx in [-24.0, 24.0]:
				_box(c, p, u, tx - 7, -24, 14, 40, style.bone.darkened(0.15), ln, 1.2)
				_poly(c, p + Vector2(tx, -24) * u, u, [Vector2(-9, 0), Vector2(0, -20), Vector2(9, 0)], style.stone_light, ln, 1.2)
			_box(c, p, u, -9, -16, 18, 33, style.bone.darkened(0.08), ln, 1.2)
			_poly(c, p + Vector2(0, -16) * u, u, [Vector2(-11, 0), Vector2(0, -16), Vector2(11, 0)], style.stone_light.darkened(0.1), ln, 1.2)
			_poly(c, p, u, [Vector2(-6, 16), Vector2(-6, 6), Vector2(0, 2), Vector2(6, 6), Vector2(6, 16)], style.void_color)
			draw_skull(c, p + Vector2(0, -8) * u, 12.0 * u, true)
		"orc":
			# War camp fort: a spiked log palisade round a hide hall, a skull pole.
			for k in 9:
				var x := -32.0 + 8.0 * k
				_poly(c, p, u, [Vector2(x - 3.5, 16), Vector2(x - 3.5, -4), Vector2(x, -12), Vector2(x + 3.5, -4), Vector2(x + 3.5, 16)], style.wood_light.darkened(0.1 * (k % 2)), ln, 1.0)
			_poly(c, p, u, [Vector2(-18, -2), Vector2(0, -28), Vector2(18, -2)], style.wood_light.lightened(0.1), ln, 1.2)
			_poly(c, p, u, [Vector2(-5, -2), Vector2(0, -12), Vector2(5, -2)], style.wood_dark)
			c.draw_line(p + Vector2(26, 0) * u, p + Vector2(26, -30) * u, style.wood_dark, maxf(2.0 * u, 1.2))
			draw_skull(c, p + Vector2(26, -36) * u, 11.0 * u, true)
			_poly(c, p + Vector2(0, -28) * u, u, [Vector2(0, 0), Vector2(12, 3), Vector2(0, 7)], style.telegraph.darkened(0.2), ln, 1.0)
		"troll":
			# Boulder hall: stacked rough stones with a mossy roof and a cave door.
			for b in [[-22, 2, 20, 15], [2, 0, 22, 17], [-8, -12, 22, 16], [14, -4, 14, 12]]:
				_poly(c, p, u, [Vector2(b[0], b[1] + b[3]), Vector2(b[0] + 2, b[1] + 3), Vector2(b[0] + b[2] * 0.5, b[1]), Vector2(b[0] + b[2] - 2, b[1] + 3), Vector2(b[0] + b[2], b[1] + b[3])], style.stone_light.lightened(0.26), ln, 1.2)
			_poly(c, p, u, [Vector2(-14, -9), Vector2(0, -24), Vector2(14, -9), Vector2(0, -12)], style.leaf, ln, 1.2)
			_poly(c, p, u, _arc_pts(Vector2(2, 18), 7.0, 11.0), style.void_color)
			for off in [Vector2(-30, 8), Vector2(30, 6)]:
				_poly(c, p + off * u, u, [Vector2(0, -16), Vector2(-7, 0), Vector2(7, 0)], style.leaf_dark, ln, 0.9)
		"demon":
			# Obsidian citadel: black spired towers with glowing windows and fire at the gate.
			_box(c, p, u, -22, -2, 44, 18, style.ink.lightened(0.18), ln, 1.2)
			for tx in [-24.0, 0.0, 24.0]:
				var h := 46.0 if tx == 0.0 else 34.0
				_box(c, p, u, tx - 6, 16 - h, 12, h, style.ink.lightened(0.24), ln, 1.2)
				_poly(c, p + Vector2(tx, 16 - h) * u, u, [Vector2(-8, 0), Vector2(0, -20), Vector2(8, 0)], style.ink.lightened(0.34), ln, 1.2)
				_box(c, p, u, tx - 1.5, 16 - h + 8, 3, 7, _lava)
				_box(c, p, u, tx - 1.5, 16 - h + 20, 3, 7, _lava)
			_poly(c, p, u, [Vector2(-5, 16), Vector2(-5, 8), Vector2(0, 4), Vector2(5, 8), Vector2(5, 16)], _lava, ln, 1.0)
			_poly(c, p, u, [Vector2(-34, 16), Vector2(-30, 6), Vector2(-26, 16)], _lava, ln, 0.8)
			_poly(c, p, u, [Vector2(26, 16), Vector2(30, 6), Vector2(34, 16)], _lava, ln, 0.8)
		"dragonkin":
			# Dragon spire: a tall tower between two wing-fins, a horned crown and an ember at the top.
			var wing: Color = style.realm_land_colors.get(&"dragonkin", style.stone_light).darkened(0.3)
			_poly(c, p, u, [Vector2(-8, 16), Vector2(-34, -2), Vector2(-26, -14), Vector2(-14, -4), Vector2(-8, -20)], wing, ln, 1.2)
			_poly(c, p, u, [Vector2(8, 16), Vector2(34, -2), Vector2(26, -14), Vector2(14, -4), Vector2(8, -20)], wing, ln, 1.2)
			_box(c, p, u, -10, -22, 20, 38, style.stone_light.lightened(0.28), ln, 1.2)
			_poly(c, p + Vector2(0, -22) * u, u, [Vector2(-13, 0), Vector2(-9, -12), Vector2(-3, -4), Vector2(0, -22), Vector2(3, -4), Vector2(9, -12), Vector2(13, 0)], style.stone.lightened(0.3), ln, 1.2)
			_box(c, p, u, -2, -14, 4, 8, _lava)
			_poly(c, p, u, [Vector2(-5, 16), Vector2(-5, 8), Vector2(0, 4), Vector2(5, 8), Vector2(5, 16)], style.void_color)
			c.draw_circle(p + Vector2(0, -46) * u, 3.0 * u, _lava)
		_:
			draw_castle(c, p, u * 1.05, style.keep_light.lightened(0.15), style.keep_stone, ln)


## A castle: a wall, two towers with merlons, a gate.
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


## Our banner: a pole and a red cloth with a notched end. `t` is the sway's time (0 holds it still).
func draw_banner(c: CanvasItem, p: Vector2, u: float, t := 0.0, cloth_color := Color(0, 0, 0, 0)) -> void:
	var sway := sin(t * 3.2) * 1.6 if animated and t != 0.0 else 0.0
	c.draw_line(p + Vector2(0, 9) * u, p + Vector2(0, -9) * u, style.wood_dark, maxf(2.0 * u, 1.6))
	var cloth := PackedVector2Array([p + Vector2(1, -9) * u, p + Vector2(11 + sway, -7 + sway * 0.3) * u, p + Vector2(8 + sway * 0.6, -3.5) * u,
		p + Vector2(11 + sway, 0 - sway * 0.3) * u, p + Vector2(1, -1) * u])
	c.draw_colored_polygon(cloth, style.banner if cloth_color.a == 0.0 else cloth_color)
	c.draw_polyline(_ring(cloth), style.ink, 1.0)
	c.draw_circle(p + Vector2(0, -10) * u, 1.8 * u, style.grace)


## A coin stack of `n` coins.
func draw_coins(c: CanvasItem, p: Vector2, u: float, n := 3) -> void:
	c.draw_circle(p + Vector2(0, 1) * u, 10.0 * u, Color(style.ink, 0.3))
	for k in n:
		var y := -float(k) * 3.4 * u
		var e := PackedVector2Array()
		for j in 12:
			var a := TAU * j / 12.0
			e.append(p + Vector2(cos(a) * 7.0 * u, y + sin(a) * 3.0 * u))
		c.draw_rect(Rect2(p + Vector2(-7.0 * u, y), Vector2(14.0 * u, 3.2 * u)), style.grace_dark)
		c.draw_colored_polygon(e, style.grace)
		c.draw_polyline(_ring(e), style.ink, 1.0)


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


# ------------------------------------------------------------------ step 2 marks and pictures
## The Hold as a ring of radius `r` round `p`: gold as far as the Hold goes, red under the loss of one raid.
func draw_hold_mark(c: CanvasItem, p: Vector2, r: float, hold: int, low: bool, width := 0.0) -> void:
	var w := width if width > 0.0 else maxf(r * 0.2, 2.2)
	c.draw_circle(p, r, Color(style.ink, 0.5))
	c.draw_arc(p, r, 0.0, TAU, 28, Color(style.ink, 0.9), w + 1.6)
	var col := style.telegraph.lightened(0.2) if low else style.grace
	if hold > 0:
		c.draw_arc(p, r, -PI / 2.0, -PI / 2.0 + TAU * clampf(float(hold) / float(maxi(config.hold_max, 1)), 0.0, 1.0), 28, col, w)


## The fort round a place, bigger with its level (1 to 5): a wall ring that thickens, towers that multiply.
func draw_fort(c: CanvasItem, p: Vector2, u: float, level: int) -> void:
	var rx := 42.0 + 2.2 * level
	var ry := 23.0 + 1.3 * level
	var ring := _at(p, u, _ellipse(Vector2(0, 8), rx, ry, 30))
	var w := (2.2 + 0.9 * level) * u
	c.draw_polyline(_ring(ring), style.ink, maxf(w + 2.4, 3.0))
	c.draw_polyline(_ring(ring), style.stone_light.lightened(0.25), maxf(w, 1.8))
	var angles := [PI / 2.0, PI * 0.12, PI * 0.88, PI * 1.5, PI * 0.35]
	for k in mini(level, angles.size()):
		var a: float = angles[k]
		var tw := 8.0 + 0.9 * level
		var th := 12.0 + 1.7 * level
		var x := cos(a) * rx
		var y := 8.0 + sin(a) * ry
		_box(c, p, u, x - tw / 2.0, y - th, tw, th, style.keep_light.lightened(0.12), style.ink, 1.2)
		for j in 3:
			_box(c, p, u, x - tw / 2.0 + (tw - 2.4) * j / 2.0, y - th - 2.6, 2.4, 3.0, style.keep_light.lightened(0.12), style.ink, 0.8)


## A small governor: a cloaked figure with a plumed helm.
func draw_governor(c: CanvasItem, p: Vector2, u: float) -> void:
	c.draw_circle(p + Vector2(0, -1) * u, 9.5 * u, Color(style.ink, 0.5))
	var body := PackedVector2Array([p + Vector2(-5, 8) * u, p + Vector2(-3.5, -1) * u, p + Vector2(3.5, -1) * u, p + Vector2(5, 8) * u])
	c.draw_colored_polygon(body, style.grace_dark)
	c.draw_polyline(_ring(body), style.ink, 1.0)
	c.draw_circle(p + Vector2(0, -4.5) * u, 3.4 * u, style.bone)
	c.draw_arc(p + Vector2(0, -4.8) * u, 3.6 * u, PI, TAU, 8, style.ink, 1.2)
	var plume := PackedVector2Array([p + Vector2(0, -8) * u, p + Vector2(5, -10.5) * u, p + Vector2(1.5, -6.5) * u])
	c.draw_colored_polygon(plume, style.banner.lightened(0.15))


## The empty seat of a territory with no governor.
func draw_empty_seat(c: CanvasItem, p: Vector2, u: float) -> void:
	var col := Color(style.bone, 0.45)
	c.draw_line(p + Vector2(-7, 10) * u, p + Vector2(-7, -2) * u, col, 2.0)
	c.draw_line(p + Vector2(-7, -2) * u, p + Vector2(-7, -14) * u, col, 2.0)
	c.draw_line(p + Vector2(-7, 2) * u, p + Vector2(7, 2) * u, col, 2.0)
	c.draw_line(p + Vector2(7, 2) * u, p + Vector2(7, 10) * u, col, 2.0)


## An arrow pointing up, `u` pixels per unit (about 14 units tall).
func draw_arrow_up(c: CanvasItem, p: Vector2, u: float, color: Color) -> void:
	var pts := PackedVector2Array([p + Vector2(0, -8) * u, p + Vector2(7, 0) * u, p + Vector2(2.5, 0) * u, p + Vector2(2.5, 7) * u,
		p + Vector2(-2.5, 7) * u, p + Vector2(-2.5, 0) * u, p + Vector2(-7, 0) * u])
	c.draw_colored_polygon(pts, color)
	c.draw_polyline(_ring(pts), style.ink, 1.4)


## The raiders' flag over the raided land: a banner in the raiders' dread red with the time left in a plaque
## (`left` seconds; -1 once the defence is being played).
func draw_raid_flag(c: CanvasItem, p: Vector2, u: float, left: int, t := 0.0) -> void:
	draw_banner(c, p, u, t, style.telegraph.darkened(0.1))
	var text := "Defence" if left < 0 else _short_time(left)
	var font := ThemeDB.fallback_font
	var fs := clampi(int(round(14.0 * maxf(scale * 1.6, 0.9))), 12, 18)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 10.0
	var box := Rect2(p + Vector2(-8.0, 6.0 * u), Vector2(w, fs + 6.0))
	c.draw_rect(box, Color(style.ink, 0.92))
	c.draw_rect(box, style.telegraph.lightened(0.1), false, 1.6)
	c.draw_string(font, box.position + Vector2(5.0, fs + 1.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, style.bone)


static func _short_time(seconds: int) -> String:
	var s := maxi(seconds, 0)
	return "%d:%02d" % [s / 3600, (s % 3600) / 60]


## A shield of side `size` centred on `p`; `fill` is its colour.
func draw_shield(c: CanvasItem, p: Vector2, size: float, fill: Color) -> void:
	var u := size / 28.0
	var pts := PackedVector2Array([p + Vector2(-11, -12) * u, p + Vector2(0, -14) * u, p + Vector2(11, -12) * u, p + Vector2(11, 0) * u,
		p + Vector2(0, 14) * u, p + Vector2(-11, 0) * u])
	c.draw_colored_polygon(pts, fill)
	c.draw_polyline(_ring(pts), style.ink, 1.6)
	c.draw_line(p + Vector2(0, -12) * u, p + Vector2(0, 11) * u, Color(style.ink, 0.35), 1.2)


## A good's picture (`good`: food, timber, stone, renown) centred on `p`, about `size` wide; `backed` puts a dark disc behind.
func draw_good(c: CanvasItem, good: String, p: Vector2, size: float, backed := false) -> void:
	var u := size / 24.0
	if backed:
		c.draw_circle(p, size * 0.62, Color(style.ink, 0.62))
	match good:
		"food":
			# A sheaf of wheat.
			for k in 3:
				var tilt := (k - 1) * 4.0
				c.draw_line(p + Vector2(0, 11) * u, p + Vector2(tilt * 1.4, -4) * u, style.hay.darkened(0.15), maxf(1.4 * u, 1.0))
				c.draw_circle(p + Vector2(tilt * 1.5, -7) * u, 4.0 * u, style.hay.lightened(0.15))
			c.draw_line(p + Vector2(-5, 7) * u, p + Vector2(5, 7) * u, style.banner, maxf(2.0 * u, 1.4))
		"timber":
			for k in 2:
				var r := Rect2(p + Vector2(-10, -7 + 8 * k) * u, Vector2(20, 7) * u)
				c.draw_rect(r, style.wood_light)
				c.draw_rect(r, style.ink, false, 1.0)
				c.draw_circle(p + Vector2(10, -3.5 + 8 * k) * u, 3.5 * u, style.wood.lightened(0.2))
		"stone":
			var a := PackedVector2Array([p + Vector2(-11, 8) * u, p + Vector2(-8, -3) * u, p + Vector2(0, -8) * u, p + Vector2(9, -2) * u, p + Vector2(11, 8) * u])
			c.draw_colored_polygon(a, style.stone_light.lightened(0.5))
			c.draw_polyline(_ring(a), style.ink, 1.2)
			c.draw_line(p + Vector2(-1, -8) * u, p + Vector2(2, 8) * u, Color(style.ink, 0.5), 1.0)
		_:
			# Renown: a star.
			var star := PackedVector2Array()
			for k in 10:
				var r := 11.0 if k % 2 == 0 else 4.8
				var ang := -PI / 2.0 + PI * k / 5.0
				star.append(p + Vector2(cos(ang), sin(ang)) * r * u)
			c.draw_colored_polygon(star, style.grace)
			c.draw_polyline(_ring(star), style.ink, 1.2)


## A track's picture: Yield a coin stack with an arrow, Fort a tower, Garrison a helm and spear.
func draw_track(c: CanvasItem, track: String, p: Vector2, size: float) -> void:
	var u := size / 36.0
	match track:
		"yield":
			draw_coins(c, p + Vector2(-4, 8) * u, u * 1.8, 3)
			draw_arrow_up(c, p + Vector2(10, -2) * u, u * 1.2, style.stamina.lightened(0.15))
		"fort":
			draw_castle(c, p + Vector2(0, 3) * u, u * 0.95, style.keep_light.lightened(0.15), style.keep_stone, style.ink)
		_:
			c.draw_line(p + Vector2(11, 14) * u, p + Vector2(11, -14) * u, style.wood_light, maxf(2.0 * u, 1.6))
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(11, -17) * u, p + Vector2(14, -10) * u, p + Vector2(8, -10) * u]), style.arrowhead)
			var helm := PackedVector2Array([p + Vector2(-12, 8) * u, p + Vector2(-12, -3) * u, p + Vector2(-6, -11) * u, p + Vector2(2, -11) * u, p + Vector2(7, -3) * u, p + Vector2(7, 8) * u])
			c.draw_colored_polygon(helm, style.iron.lightened(0.2))
			c.draw_polyline(_ring(helm), style.ink, 1.4)
			c.draw_rect(Rect2(p + Vector2(-6, -2) * u, Vector2(10, 3) * u), style.ink)
			c.draw_line(p + Vector2(-2, -3) * u, p + Vector2(-2, 8) * u, style.ink, 1.4)


## Five pips (or `of`), `level` filled, centred vertically on `p` (left edge), each `size` wide.
func draw_pips(c: CanvasItem, p: Vector2, level: int, of: int, size: float) -> void:
	for k in of:
		var at := p + Vector2(k * (size + 4.0) + size * 0.5, 0)
		if k < level:
			c.draw_circle(at, size * 0.5, style.grace)
			c.draw_arc(at, size * 0.5, 0.0, TAU, 14, style.ink, 1.4)
		else:
			c.draw_circle(at, size * 0.5, Color(style.ink, 0.6))
			c.draw_arc(at, size * 0.5, 0.0, TAU, 14, Color(style.grace_dark, 0.8), 1.4)


## The Hold ring with its number inside, for the card.
func draw_hold_big(c: CanvasItem, p: Vector2, size: float, hold: int) -> void:
	var r := size * 0.42
	draw_hold_mark(c, p, r, hold, hold < config.hold_lost, maxf(size * 0.1, 3.0))
	var font := ThemeDB.fallback_font
	var fs := int(size * 0.34)
	var text := str(hold)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	c.draw_string(font, p + Vector2(-w * 0.5, fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, style.bone)


## A defence bar: a shield, then a bar of `defence` against `strength` with the mark where the strength is.
func draw_defence_bar(c: CanvasItem, p: Vector2, width: float, defence: int, strength: int) -> void:
	var holds := defence >= strength
	draw_shield(c, p + Vector2(14, 0), 26.0, style.stamina.darkened(0.1) if holds else style.telegraph.darkened(0.1))
	var x0 := p.x + 34.0
	var w := width - 34.0
	var top := maxf(maxf(float(strength), float(defence)), 1.0) * 1.25
	var bar := Rect2(x0, p.y - 6.0, w, 12.0)
	c.draw_rect(bar, Color(style.ink, 0.85))
	var fill := Rect2(bar.position, Vector2(w * clampf(defence / top, 0.0, 1.0), bar.size.y))
	c.draw_rect(fill, style.stamina if holds else style.timing)
	c.draw_rect(bar, style.grace_dark, false, 1.4)
	var mx := x0 + w * clampf(strength / top, 0.0, 1.0)
	c.draw_line(Vector2(mx, p.y - 10.0), Vector2(mx, p.y + 10.0), style.telegraph.lightened(0.25), 2.4)


## A news line's picture: raid, beaten, lost_raid, land_lost, upgraded.
func draw_news_mark(c: CanvasItem, kind: String, p: Vector2, size: float) -> void:
	var u := size / 30.0
	match kind:
		"raid":
			draw_banner(c, p + Vector2(-4, 4) * u * 1.8, u * 2.0, 0.0, style.telegraph.darkened(0.1))
		"beaten":
			draw_shield(c, p, size, style.stamina.darkened(0.1))
			c.draw_line(p + Vector2(-5, 0) * u, p + Vector2(-1, 5) * u, style.bone, 2.4)
			c.draw_line(p + Vector2(-1, 5) * u, p + Vector2(6, -5) * u, style.bone, 2.4)
		"lost_raid":
			draw_shield(c, p, size, style.telegraph.darkened(0.1))
			c.draw_line(p + Vector2(0, -12) * u, p + Vector2(-3, -2) * u, style.ink, 2.0)
			c.draw_line(p + Vector2(-3, -2) * u, p + Vector2(3, 4) * u, style.ink, 2.0)
			c.draw_line(p + Vector2(3, 4) * u, p + Vector2(0, 12) * u, style.ink, 2.0)
		"land_lost":
			draw_banner(c, p + Vector2(-4, 4) * u * 1.8, u * 2.0)
			c.draw_line(p + Vector2(-11, -9) * u, p + Vector2(11, 11) * u, style.telegraph.lightened(0.2), 3.0)
			c.draw_line(p + Vector2(11, -9) * u, p + Vector2(-11, 11) * u, style.telegraph.lightened(0.2), 3.0)
		_:
			draw_arrow_up(c, p, u * 1.7, style.stamina.lightened(0.15))
