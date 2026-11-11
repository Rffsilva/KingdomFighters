extends "res://scripts/game/courtyard_painter.gd"
## SAMPLE ONLY (Battles step 1, task B3, 2026-11-11): the siege field outside the courtyard's south wall, painted
## with the courtyard's own stone, turf and helpers so Ricardo can judge the look before the real BattlePainter
## (task B4) is written. View only, nothing here is read by the sim; quick code, no tests.
##
## The field runs north to south: the castle's outer wall and gate at the top (y = WALL_Y), the enemy's camp at the
## bottom, three lanes of trampled mud between them. Coordinates are sim pixels (the view's to_screen).

const WorldAlive := preload("res://scripts/game/world_alive.gd")
const REGION: WorldRegion = preload("res://data/world/regions/warcamp.tres")

## The field: x from -FIELD_HALF_X to FIELD_HALF_X, y from FIELD_TOP to FIELD_BOTTOM.
const FIELD_HALF_X := 1300
const FIELD_TOP := -1300
const FIELD_BOTTOM := 1320
## The outer wall's outer face (its foot on the field), its thickness and height (screen px).
const WALL_Y := -1160.0
const WALL_THICK := 90.0
const WALL_HEIGHT := 118.0
const WALL_TOWER_STEP := 520.0
const WALL_TOWER_WIDTH := 96.0
const WALL_TOWER_HEIGHT := 190.0
## The gatehouse: its half width, the passage's half width, the towers' height and the lintel's.
const GATE_HALF := 190.0
const PASSAGE_HALF := 82.0
const GATEHOUSE_HEIGHT := 250.0
const GATE_LINTEL := 150.0
const GATE_ARCH := 118.0
## The paved forecourt before the gate (a kerb above the field).
const FORECOURT := Rect2(-300, -1160, 600, 150)
const FORECOURT_KERB := 8.0
## The lanes (sim px), their half width and the wobble of their edges.
const LANES := [
	[Vector2(-210, -1030), Vector2(-560, -830), Vector2(-820, -390), Vector2(-860, 240), Vector2(-700, 1010)],
	[Vector2(0, -1020), Vector2(0, -500), Vector2(0, 250), Vector2(0, 1010)],
	[Vector2(210, -1030), Vector2(560, -830), Vector2(820, -390), Vector2(860, 240), Vector2(700, 1010)],
]
const LANE_HALF := 112.0
const LANE_WOBBLE := 16.0
## The ground cells and the turf's broad swell.
const CELL := 64.0
const SWELL := 5.0
## The enemy's camp: its palisade line and the openings the lanes come out of.
const PALISADE_Y := 990.0
const PALISADE_GAP := 150.0
## The light of a torch on the wall, a brazier and a camp fire.
const WALL_TORCH_LIGHT := 90.0
const BRAZIER_LIGHT := 120.0
const FIRE_LIGHT := 140.0

## The mood: &"dusk" (A) or &"night" (B: darker, the field burning in places).
var mood := &"dusk"
## The gate's strength (0 to 100) and how it is shown: &"" none, &"plaque" (B, on the gatehouse) and the beacon.
var gate_strength := 100
var gate_plaque := false
var gate_beacon := false
var _lanes_px: Array = []


func _init(art: ArtStyle, arena_view) -> void:
	super(load("res://data/kingdom/courtyard.tres"), art, arena_view)
	for lane in LANES:
		_lanes_px.append(_smooth(PackedVector2Array(lane), 12))


func ambient() -> Color:
	return WorldAlive.LIGHT_DUSK if mood == &"dusk" else WorldAlive.LIGHT_NIGHT.lerp(WorldAlive.LIGHT_DUSK, 0.25)


static func n01(k: int) -> float:
	return fposmod(sin(k * 12.9898 + 78.233) * 43758.5453, 1.0)


## How far `p` (sim px) is from the nearest lane's middle line, and which lane.
func lane_distance(p: Vector2) -> float:
	var best := INF
	for curve in _lanes_px:
		for i in curve.size() - 1:
			best = minf(best, Geometry2D.get_closest_point_to_segment(p, curve[i], curve[i + 1]).distance_to(p))
	return best


func _ground_color(base: Color, x: int, y: int) -> Color:
	var v := sin(x / SWELL * 1.3 + y / SWELL * 0.4) * 0.5 + sin(y / SWELL * 0.9 - x / SWELL * 0.7 + 1.7) * 0.5
	return base.lightened(v * 0.08) if v > 0.0 else base.darkened(-v * 0.12)


func _tex(kind: String, count: int, x: int, y: int) -> Texture2D:
	var h := (x * 83492791) ^ (y * 38299673)
	h = (h ^ (h >> 13)) * 1274126177
	return TerrainArt.texture("ground_%s_%d" % [kind, absi(h >> 16) % count])


## The lane's ribbon (sim px): left edge out, right edge back, wobbling.
func _ribbon(curve: PackedVector2Array, half: float, seed: int) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in curve.size():
		var a := curve[maxi(i - 1, 0)]
		var b := curve[mini(i + 1, curve.size() - 1)]
		var n := (b - a).normalized().orthogonal()
		var w1 := half + (n01(seed * 131 + i) - 0.5) * 2.0 * LANE_WOBBLE
		var w2 := half + (n01(seed * 131 + i + 57) - 0.5) * 2.0 * LANE_WOBBLE
		left.append(curve[i] + n * w1)
		right.append(curve[i] - n * w2)
	right.reverse()
	return left + right


# --- The ground, drawn live every frame on the view (culled to the screen) ---

func draw_floor(canvas: CanvasItem) -> void:
	var screen := ArenaView.screen_rect(canvas).size / view.zoom
	var tl := _to_field(Vector2(-40, -80))
	var br := _to_field(screen + Vector2(40, 120))
	var x0 := maxi(floori(tl.x / CELL), -2 * FIELD_HALF_X / int(CELL))
	var x1 := mini(ceili(br.x / CELL), 2 * FIELD_HALF_X / int(CELL))
	var y0 := maxi(floori(tl.y / CELL), int(FIELD_TOP / CELL) - 1)
	var y1 := mini(ceili(br.y / CELL), int(FIELD_BOTTOM / CELL) + 1)
	var turf := style.grass.lerp(style.dirt, 0.18)
	if mood == &"night":
		turf = turf.darkened(0.08)
	var camp_ground := style.dirt_dark.lerp(REGION.color(&"mud"), 0.2)
	# Turf everywhere, the camp's beaten earth past the palisade.
	for y in range(y0, y1):
		for x in range(x0, x1):
			var rect := Rect2(at(Vector2(x, y) * CELL), Vector2(CELL, CELL * ArenaView.Y_SCALE))
			var in_camp := (y + 0.5) * CELL > PALISADE_Y + 20.0 + sin(x * 0.7) * 30.0
			var tex := _tex("mud", 6, x, y) if in_camp else _tex("moss", 8, x, y)
			var base := camp_ground if in_camp else turf
			canvas.draw_texture_rect(tex, rect, false, TerrainArt.tint(_ground_color(base, x, y)))
	# Darker trampled patches on the turf near the lanes and before the wall.
	for k in 46:
		var p := Vector2((n01(k * 7 + 1) - 0.5) * 2.0 * FIELD_HALF_X, lerpf(FIELD_TOP + 200.0, PALISADE_Y, n01(k * 7 + 2)))
		if lane_distance(p) > LANE_HALF * 2.6:
			continue
		canvas.draw_colored_polygon(_blob(p, 70.0 + n01(k) * 80.0, k), Color(style.dirt_dark, 0.28))
	# The lanes: trampled mud cut out cell by cell, so each cell keeps its relief tile.
	var lane_tone := style.dirt.lerp(REGION.color(&"mud"), 0.25)
	for li in _lanes_px.size():
		var ribbon := _ribbon(_lanes_px[li], LANE_HALF, li + 3)
		var shade := _ribbon(_lanes_px[li], LANE_HALF + 14.0, li + 3)
		var shade_screen := PackedVector2Array()
		for p in shade:
			shade_screen.append(at(p) + Vector2(0, 3))
		for poly in Geometry2D.offset_polygon(shade, 0.0):
			pass
		canvas.draw_colored_polygon(shade_screen, Color(style.ink, 0.16))
		for y in range(y0, y1):
			for x in range(x0, x1):
				var cell := PackedVector2Array([Vector2(x, y) * CELL, Vector2(x + 1, y) * CELL, Vector2(x + 1, y + 1) * CELL,
					Vector2(x, y + 1) * CELL])
				for part in Geometry2D.intersect_polygons(cell, ribbon):
					var pts := PackedVector2Array()
					var uvs := PackedVector2Array()
					for p in part:
						pts.append(at(p))
						uvs.append((p - Vector2(x, y) * CELL) / CELL)
					canvas.draw_colored_polygon(pts, TerrainArt.tint(_ground_color(lane_tone, x + li * 7, y)), uvs, _tex("mud", 6, x + li * 11, y))
		# Ruts down the lane and scuffs, puddles and boot marks on it.
		var curve: PackedVector2Array = _lanes_px[li]
		for side in [-0.38, 0.32]:
			var rut := PackedVector2Array()
			for i in curve.size():
				var a := curve[maxi(i - 1, 0)]
				var b := curve[mini(i + 1, curve.size() - 1)]
				rut.append(at(curve[i] + (b - a).normalized().orthogonal() * LANE_HALF * side))
			canvas.draw_polyline(rut, Color(style.dirt_dark.darkened(0.3), 0.35), 7.0)
			canvas.draw_polyline(rut, Color(style.dirt.lightened(0.15), 0.12), 2.0)
		for k in 90:
			var i := int(n01(li * 977 + k) * (curve.size() - 1))
			var a := curve[i]
			var b := curve[mini(i + 1, curve.size() - 1)]
			var n := (b - a).normalized().orthogonal()
			var p := a.lerp(b, n01(k * 3 + li)) + n * (n01(k * 5 + li * 3) - 0.5) * 1.7 * LANE_HALF
			if not _visible(canvas, at(p)):
				continue
			if k % 18 == 0:
				TerrainArt.draw_prop(canvas, "prop_puddle", at(p), Color(style.water.lightened(0.3), 0.75), Vector2.ONE * (0.8 + n01(k) * 0.5))
			else:
				TerrainArt.draw_prop(canvas, "prop_scuff_%d" % (k % 2), at(p), Color(style.dirt_dark, 0.5), Vector2.ONE * (0.7 + n01(k + 9) * 0.8))
		# Weeds along the lane's edges: the turf frays into the mud.
		for k in 70:
			var i := int(n01(li * 313 + k * 2) * (curve.size() - 1))
			var a := curve[i]
			var b := curve[mini(i + 1, curve.size() - 1)]
			var n := (b - a).normalized().orthogonal() * (1.0 if k % 2 == 0 else -1.0)
			var p := a.lerp(b, n01(k * 7 + li)) + n * (LANE_HALF + 6.0 + n01(k) * 18.0)
			if _visible(canvas, at(p)):
				TerrainArt.draw_prop(canvas, "prop_weeds" if k % 3 else "prop_moss", at(p), style.leaf.darkened(0.15 + 0.1 * (k % 3)), Vector2.ONE * (0.8 + n01(k + 3) * 0.5))
	_draw_forecourt(canvas)
	_draw_field_clutter(canvas)
	if mood == &"night":
		_draw_burning_patches(canvas)


func _visible(canvas: CanvasItem, p: Vector2) -> bool:
	return ArenaView.screen_rect(canvas).grow(120.0).has_point(p * view.zoom) or view.zoom < 0.6


## Screen (the view's own canvas) to field pixels.
func _to_field(p: Vector2) -> Vector2:
	var q := p + view.camera - ArenaView.ARENA_CENTER
	return Vector2(q.x, q.y / ArenaView.Y_SCALE)


## The paved forecourt before the gate: the courtyard's flagstones a kerb above the field.
func _draw_forecourt(canvas: CanvasItem) -> void:
	var r := FORECOURT
	var stones := [style.stone, style.stone_light, style.stone_light.lightened(0.06)]
	var step := 40.0
	var y := r.position.y
	var row := 0
	while y < r.end.y:
		var x := r.position.x - (step / 2.0 if row % 2 else 0.0)
		while x < r.end.x:
			var a := Vector2(maxf(x, r.position.x), y)
			var b := Vector2(minf(x + step, r.end.x), minf(y + step, r.end.y))
			var from := at(a)
			TerrainArt.draw_floor(canvas, Rect2(from, at(b) - from), row * 7 + int(x / step), stones[absi(int(x / step) + row) % 3],
				Vector2((b.x - a.x) / step, (b.y - a.y) / step))
			x += step
		y += step
		row += 1
	var face := style.stone_light.darkened(KERB_FACE_DARK)
	Depth.ledge(canvas, style, at(Vector2(r.position.x, r.end.y)), at(r.end), Vector2(0, 1), FORECOURT_KERB, face)
	Depth.ledge(canvas, style, at(r.position), at(Vector2(r.position.x, r.end.y)), Vector2(-1, 0), FORECOURT_KERB, face)
	Depth.ledge(canvas, style, at(Vector2(r.end.x, r.position.y)), at(r.end), Vector2(1, 0), FORECOURT_KERB, face)


## Clumps on the turf between the lanes (never in them): rocks, dropped shields, broken spears, craters.
func _draw_field_clutter(canvas: CanvasItem) -> void:
	for k in 60:
		var c := Vector2((n01(k * 11 + 1) - 0.5) * 2.0 * (FIELD_HALF_X - 60), lerpf(FIELD_TOP + 260.0, PALISADE_Y - 60.0, n01(k * 11 + 2)))
		if lane_distance(c) < LANE_HALF + 70.0 or not _visible(canvas, at(c)):
			continue
		var kind := k % 5
		var n := 3 + k % 4
		for j in n:
			var p := c + Vector2((n01(k * 31 + j) - 0.5) * 90.0, (n01(k * 37 + j) - 0.5) * 60.0)
			if lane_distance(p) < LANE_HALF + 30.0:
				continue
			var s := at(p)
			match kind:
				0:
					Depth.cast(canvas, style, s, 8.0, 10.0, 0.6)
					TerrainArt.draw_prop(canvas, "prop_boulder_%d" % (j % 2), s, style.stone_light, Vector2.ONE * (0.35 + n01(j + k) * 0.3))
				1:
					TerrainArt.draw_prop(canvas, "prop_weeds", s, style.leaf.darkened(0.1), Vector2.ONE * 1.1)
				2:
					if j == 0:
						# A crater: a catapult stone's hole, a dark scorched dish with a pale lip.
						canvas.draw_colored_polygon(_blob(p, 34.0, k), Color(style.ink, 0.42))
						canvas.draw_colored_polygon(_blob(p + Vector2(4, 4), 20.0, k + 3), Color(style.void_color, 0.5))
						TerrainArt.draw_prop(canvas, "prop_rubble", s + Vector2(26, 10), style.stone, Vector2.ONE * 0.6)
					else:
						TerrainArt.draw_prop(canvas, "prop_scuff_%d" % (j % 2), s, style.dirt_dark, Vector2.ONE)
				3:
					if j == 0:
						TerrainArt.draw_prop(canvas, "prop_round_shield", s, style.wood_light, Vector2.ONE * 0.55)
					else:
						# A broken spear shaft lying in the grass.
						var d := Vector2(cos(n01(k + j) * TAU), sin(n01(k + j) * TAU) * 0.6) * 18.0
						canvas.draw_line(s - d, s + d, style.ink, 4.0)
						canvas.draw_line(s - d, s + d, style.wood, 2.0)
				4:
					TerrainArt.draw_prop(canvas, "prop_moss", s, style.leaf_dark, Vector2.ONE * 1.3)


## Night: patches of the field still burn where pitch pots fell (between the lanes).
func _draw_burning_patches(canvas: CanvasItem) -> void:
	var fire := REGION.color(&"fire")
	for k in 14:
		var p := Vector2((n01(k * 17 + 4) - 0.5) * 2.0 * (FIELD_HALF_X - 100), lerpf(FIELD_TOP + 400.0, PALISADE_Y - 120.0, n01(k * 17 + 5)))
		if lane_distance(p) < LANE_HALF + 80.0:
			continue
		var s := at(p)
		canvas.draw_colored_polygon(_blob(p, 40.0, k + 50), Color(style.ink, 0.5))
		for j in 3:
			_flame(canvas, s + Vector2(-14 + j * 14, (j % 2) * 4), 12.0 + j * 3, fire, k * 3 + j)
		view.note_light(canvas, s, 90.0, fire)


func _flame(canvas: CanvasItem, base: Vector2, h: float, color: Color, seed: int) -> void:
	var f := sin(_tick() * 0.3 + seed) * 2.0
	_poly(canvas, PackedVector2Array([base + Vector2(-h * 0.4, 0), base + Vector2(-h * 0.2, -h * 0.6 - f), base + Vector2(0, -h - f),
		base + Vector2(h * 0.25, -h * 0.5), base + Vector2(h * 0.4, 0)]), color, 1.0)
	canvas.draw_colored_polygon(PackedVector2Array([base + Vector2(-h * 0.18, 0), base + Vector2(0, -h * 0.55 - f), base + Vector2(h * 0.18, 0)]),
		style.grace_pale)


# --- What stands on the field, y-sorted with the fighters ---

func field_props() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var u := CombatSim.UNITS_PER_PX
	out.append({"y": int(WALL_Y) * u, "draw": func(c): _draw_outer_wall(c)})
	# Braziers flank the forecourt and line the lanes' last stretch to the gate.
	for p in [Vector2(-330, -1020), Vector2(330, -1020), Vector2(-150, -760), Vector2(150, -760)]:
		out.append({"y": int(p.y) * u, "draw": func(c): _draw_brazier(c, p)})
	# Sharpened stakes (chevaux-de-frise) in clumps between the lanes, a tall thing fighters pass behind.
	for k in 16:
		var p := Vector2((n01(k * 19 + 3) - 0.5) * 2.0 * (FIELD_HALF_X - 140), lerpf(-850.0, 820.0, n01(k * 19 + 4)))
		if lane_distance(p) < LANE_HALF + 90.0:
			continue
		out.append({"y": int(p.y) * u, "draw": func(c): _draw_stakes(c, p, k)})
	# Groves at the field's far edges (clumped, never sprinkled), thicker the further out.
	for g in 14:
		var side := -1.0 if g % 2 == 0 else 1.0
		var c0 := Vector2(side * (FIELD_HALF_X + 40.0 + n01(g * 3) * 900.0), lerpf(-950.0, 1150.0, n01(g * 3 + 1)))
		for j in 3 + g % 4:
			var k := g * 10 + j
			var p := c0 + Vector2((n01(k * 7) - 0.5) * 180.0, (n01(k * 7 + 1) - 0.5) * 120.0)
			out.append({"y": int(p.y) * u, "draw": func(c): _draw_pine(c, at(p), k) if k % 3 == 0 else _draw_tree(c, at(p), k)})
	# The enemy's camp: the palisade, tents, banners, fires, a war drum and catapults.
	var x := -float(FIELD_HALF_X)
	var post := 0
	while x <= FIELD_HALF_X:
		var gap := false
		for gx in [-700.0, 0.0, 700.0]:
			gap = gap or absf(x - gx) < PALISADE_GAP
		if not gap:
			var p := Vector2(x, PALISADE_Y + sin(x * 0.01) * 14.0)
			var k := post
			out.append({"y": int(p.y) * u, "draw": func(c): _draw_palisade_post(c, p, k)})
		x += 34.0
		post += 1
	for k in 9:
		var p := Vector2((n01(k * 23 + 1) - 0.5) * 2.0 * (FIELD_HALF_X - 160), lerpf(PALISADE_Y + 130.0, FIELD_BOTTOM - 60.0, n01(k * 23 + 2)))
		if absf(p.x) < 90.0 or absf(absf(p.x) - 700.0) < 90.0:
			p.x += 180.0
		out.append({"y": int(p.y) * u, "draw": func(c): _draw_tent(c, p, k)})
	for gx in [-700.0, 0.0, 700.0]:
		for side in [-1.0, 1.0]:
			var p := Vector2(gx + side * (PALISADE_GAP + 10.0), PALISADE_Y + 30.0)
			out.append({"y": int(p.y) * u, "draw": func(c): _draw_war_banner(c, p)})
		var f := Vector2(gx + 160.0, PALISADE_Y + 150.0)
		out.append({"y": int(f.y) * u, "draw": func(c): _draw_campfire(c, f, int(gx))})
	for p in [Vector2(-1000, PALISADE_Y + 120.0), Vector2(380, PALISADE_Y + 200.0)]:
		out.append({"y": int(p.y) * u, "draw": func(c): _draw_engine(c, p)})
	var drum := Vector2(-280, PALISADE_Y + 110.0)
	out.append({"y": int(drum.y) * u, "draw": func(c): _draw_drum(c, drum)})
	return out


func _draw_brazier(canvas: CanvasItem, p: Vector2) -> void:
	var s := at(p)
	if not _visible(canvas, s):
		return
	Depth.cast(canvas, style, s, 12.0, 46.0, 0.8)
	_poly(canvas, PackedVector2Array([s + Vector2(-4, 0), s + Vector2(4, 0), s + Vector2(3, -34), s + Vector2(-3, -34)]), style.iron)
	_poly(canvas, PackedVector2Array([s + Vector2(-16, -46), s + Vector2(16, -46), s + Vector2(10, -32), s + Vector2(-10, -32)]), style.iron.darkened(0.2))
	Depth.shade_post(canvas, style, s, 8.0, 34.0)
	var fire := REGION.color(&"fire")
	_flame(canvas, s + Vector2(-6, -46), 18.0, fire, int(p.x))
	_flame(canvas, s + Vector2(6, -46), 22.0, fire, int(p.x) + 3)
	canvas.draw_circle(s + Vector2(0, -56), 26.0, Color(fire, 0.12))
	view.note_light(canvas, s + Vector2(0, 30), BRAZIER_LIGHT, fire)


func _draw_stakes(canvas: CanvasItem, p: Vector2, k: int) -> void:
	var s := at(p)
	if not _visible(canvas, s):
		return
	# A beam on the ground with sharpened stakes crossed through it.
	Depth.cast(canvas, style, s, 40.0, 30.0, 0.7)
	_beam(canvas, s + Vector2(-40, 0), s + Vector2(40, -6), style.wood_dark, 7.0)
	for j in 4:
		var foot := s + Vector2(-30 + j * 20, -2 - j * 1.5)
		var lean := 18.0 if j % 2 == 0 else -18.0
		_beam(canvas, foot + Vector2(-lean * 0.4, 8), foot + Vector2(lean, -34), style.wood, 5.0, "prop_wood_face")
		canvas.draw_colored_polygon(PackedVector2Array([foot + Vector2(lean - 2.5, -32), foot + Vector2(lean * 1.25, -42), foot + Vector2(lean + 2.5, -32)]), style.wood_light)


func _draw_palisade_post(canvas: CanvasItem, p: Vector2, k: int) -> void:
	var s := at(p)
	if not _visible(canvas, s):
		return
	TerrainArt.draw_prop(canvas, "prop_stake_post", s, REGION.color(&"wood").lerp(style.wood_dark, 0.4), Vector2.ONE * (1.0 + n01(k) * 0.25))


func _draw_tent(canvas: CanvasItem, p: Vector2, k: int) -> void:
	var s := at(p)
	if not _visible(canvas, s):
		return
	var w := 70.0 + n01(k) * 30.0
	var h := 60.0 + n01(k + 1) * 20.0
	Depth.cast(canvas, style, s, w * 0.6, h, 0.8)
	var hide := REGION.color(&"hide").lerp(REGION.color(&"hide_dark"), n01(k + 2))
	var left := s + Vector2(-w / 2.0, 0)
	var right := s + Vector2(w / 2.0, 0)
	var peak := s + Vector2(0, -h)
	_textured(canvas, PackedVector2Array([left, peak, s + Vector2(0, 4)]), "prop_cloth", hide.lightened(0.1))
	_textured(canvas, PackedVector2Array([s + Vector2(0, 4), peak, right]), "prop_cloth", hide.darkened(0.25))
	_poly(canvas, PackedVector2Array([s + Vector2(-9, 3), s + Vector2(0, -h * 0.55), s + Vector2(9, 3)]), style.void_color, 1.0)
	_beam(canvas, peak + Vector2(0, 2), peak + Vector2(0, -16), style.wood_dark, 3.0)
	_poly(canvas, PackedVector2Array([peak + Vector2(0, -16), peak + Vector2(18, -12), peak + Vector2(0, -7)]), REGION.color(&"pennant_a"), 1.0)


func _draw_war_banner(canvas: CanvasItem, p: Vector2) -> void:
	var s := at(p)
	if not _visible(canvas, s):
		return
	Depth.cast(canvas, style, s, POST_SHADOW_HALF_WIDTH, 120.0, POST_SHADOW_STRENGTH)
	_beam(canvas, s, s + Vector2(0, -128), REGION.color(&"wood_dark"), 5.0, "prop_wood_face")
	canvas.draw_line(s + Vector2(-16, -124), s + Vector2(16, -124), style.iron, 3.0)
	var cloth := PackedVector2Array([s + Vector2(-14, -124), s + Vector2(14, -124), s + Vector2(14, -62), s + Vector2(0, -74), s + Vector2(-14, -62)])
	_textured(canvas, cloth, "prop_cloth", REGION.color(&"pennant_a").darkened(0.15))
	# A black fang mark on the red.
	canvas.draw_colored_polygon(PackedVector2Array([s + Vector2(-7, -112), s + Vector2(7, -112), s + Vector2(0, -88)]), REGION.color(&"pennant_b"))
	for side in [-1.0, 1.0]:
		TerrainArt.draw_prop(canvas, "prop_bones", s + Vector2(side * 12, -132), style.bone, Vector2.ONE * 0.35)


func _draw_campfire(canvas: CanvasItem, p: Vector2, seed: int) -> void:
	var s := at(p)
	if not _visible(canvas, s):
		return
	var fire := REGION.color(&"fire")
	for j in 5:
		var a := TAU * j / 5.0
		TerrainArt.draw_prop(canvas, "prop_boulder_%d" % (j % 2), s + Vector2(cos(a) * 20, sin(a) * 12), style.stone, Vector2.ONE * 0.3)
	_flame(canvas, s + Vector2(-6, 0), 26.0, fire, seed)
	_flame(canvas, s + Vector2(7, 2), 20.0, REGION.color(&"fire_red"), seed + 5)
	canvas.draw_circle(s + Vector2(0, -12), 34.0, Color(fire, 0.1))
	view.note_light(canvas, s, FIRE_LIGHT, fire)


func _draw_engine(canvas: CanvasItem, p: Vector2) -> void:
	var s := at(p)
	if not _visible(canvas, s):
		return
	Depth.cast(canvas, style, s, 50.0, 70.0, 0.8)
	TerrainArt.draw_prop(canvas, "prop_catapult_0", s, Color.WHITE, Vector2.ONE * 1.1, false)


func _draw_drum(canvas: CanvasItem, p: Vector2) -> void:
	var s := at(p)
	if not _visible(canvas, s):
		return
	Depth.cast(canvas, style, s, 26.0, 40.0, 0.8)
	TerrainArt.draw_prop(canvas, "prop_war_drum", s, Color.WHITE, Vector2.ONE, false)


# --- The castle's outer wall and its gate ---

func _draw_outer_wall(canvas: CanvasItem) -> void:
	var view_rect := Rect2(Vector2.ZERO, view.view_size()).grow(200.0)
	var top := at(Vector2(0, WALL_Y)).y - WALL_HEIGHT
	# The curtain in two runs either side of the gatehouse.
	for run in [Rect2(-2.0 * FIELD_HALF_X, WALL_Y - WALL_THICK, 2.0 * FIELD_HALF_X - GATE_HALF + 10.0, WALL_THICK),
			Rect2(GATE_HALF - 10.0, WALL_Y - WALL_THICK, 2.0 * FIELD_HALF_X - GATE_HALF + 10.0, WALL_THICK)]:
		_block(canvas, run, WALL_HEIGHT, style.keep_light, style.keep_stone, 1.5)
		_merlons(canvas, at(run.position).x, at(Vector2(run.end.x, run.position.y)).x, top, view_rect)
		# A string course and arrow slits along the face.
		var a := at(Vector2(run.position.x, WALL_Y)).x
		var b := at(Vector2(run.end.x, WALL_Y)).x
		canvas.draw_rect(Rect2(a, top + 14.0, b - a, 5.0), style.keep_light.lightened(0.12))
		var x := a + 60.0
		while x < b - 40.0:
			if x > view_rect.position.x and x < view_rect.end.x:
				_poly(canvas, _rect(Rect2(x - 4.0, top + 40.0, 8.0, 36.0)), style.void_color, 1.0)
			x += 130.0
	# Towers along the wall, each with a torch on its face; banners between.
	var tx := -2.0 * FIELD_HALF_X + 100.0
	while tx < 2.0 * FIELD_HALF_X:
		if absf(tx) > GATE_HALF + 160.0:
			var foot := at(Vector2(tx, WALL_Y + 12.0))
			if foot.x > view_rect.position.x and foot.x < view_rect.end.x:
				_draw_tower(canvas, foot, WALL_TOWER_WIDTH, WALL_TOWER_HEIGHT, int(tx))
				_draw_torch(canvas, foot + Vector2(0, -WALL_HEIGHT * 0.55), int(tx))
		var bx := at(Vector2(tx + WALL_TOWER_STEP / 2.0, WALL_Y)).x
		if absf(tx + WALL_TOWER_STEP / 2.0) > GATE_HALF + 60.0 and bx > view_rect.position.x and bx < view_rect.end.x:
			_draw_banner(canvas, Vector2(bx, top + 22.0))
			_draw_torch(canvas, Vector2(bx - 70.0, top - 4.0), int(bx))
			_draw_torch(canvas, Vector2(bx + 70.0, top - 4.0), int(bx) + 7)
		tx += WALL_TOWER_STEP
	_draw_gatehouse(canvas)


## The gatehouse: two big round towers, a battlemented lintel, an arch with the portcullis down, torches, banners.
## Damaged as its strength falls: cracks, then fire on the lintel, then a sagging, broken portcullis.
func _draw_gatehouse(canvas: CanvasItem) -> void:
	var foot := at(Vector2(0, WALL_Y))
	if not _on_screen(canvas, foot * view.zoom, 900.0) and view.zoom > 0.6:
		return
	var lx0 := at(Vector2(-PASSAGE_HALF, WALL_Y)).x
	var lx1 := at(Vector2(PASSAGE_HALF, WALL_Y)).x
	var view_rect := Rect2(Vector2.ZERO, view.view_size()).grow(300.0)
	# The gatehouse's front block between the towers.
	_block(canvas, Rect2(-GATE_HALF, WALL_Y - WALL_THICK - 20.0, GATE_HALF * 2.0, WALL_THICK + 20.0), GATE_LINTEL + 30.0,
		style.keep_light, style.keep_stone, 1.5)
	var top := foot.y - GATE_LINTEL - 30.0
	_merlons(canvas, at(Vector2(-GATE_HALF, WALL_Y)).x + 6.0, at(Vector2(GATE_HALF, WALL_Y)).x - 6.0, top, view_rect)
	# The arch and the dark passage.
	var half := (lx1 - lx0) / 2.0
	var arch := PackedVector2Array([Vector2(lx0, foot.y)])
	arch.append(Vector2(lx0, foot.y - GATE_ARCH + 30.0))
	for k in 11:
		var a := PI + PI * k / 10.0
		arch.append(Vector2(foot.x + cos(a) * half, foot.y - GATE_ARCH + 30.0 + sin(a) * 34.0))
	arch.append(Vector2(lx1, foot.y - GATE_ARCH + 30.0))
	arch.append(Vector2(lx1, foot.y))
	_poly(canvas, arch, style.void_color, 0.0)
	_gate_frame(canvas, foot, half, GATE_ARCH - half, 14.0, style.keep_light)
	# The portcullis: whole, or sagging and broken as the gate weakens.
	var grille := Rect2(lx0 + 4, foot.y - GATE_ARCH + 4.0, lx1 - lx0 - 8, GATE_ARCH - 4.0)
	TerrainArt.draw_portcullis(canvas, grille, style.iron)
	if gate_strength < 35:
		for k in 4:
			var gx := grille.position.x + grille.size.x * (0.2 + k * 0.2)
			canvas.draw_line(Vector2(gx, foot.y - 10.0 - k * 6.0), Vector2(gx + 6.0, foot.y - 34.0 - k * 4.0), style.void_color, 6.0)
	# The two towers.
	for side in [-1.0, 1.0]:
		var tf := at(Vector2(side * (GATE_HALF - 30.0), WALL_Y + 16.0))
		_draw_tower(canvas, tf, 110.0, GATEHOUSE_HEIGHT, int(side * 31))
		_draw_banner(canvas, tf + Vector2(0, -GATEHOUSE_HEIGHT * 0.6))
		_draw_torch(canvas, Vector2(foot.x + side * (half + 26.0), foot.y - GATE_ARCH * 0.62), int(side * 9) + 4)
	# Damage: cracks below 75, fire on the lintel below 50, rubble at the foot below 35.
	if gate_strength < 75:
		for k in 3:
			TerrainArt.draw_prop(canvas, "prop_wall_crack", Vector2(foot.x + (-90 + k * 85), foot.y - 40.0 - (k % 2) * 60.0), style.ink, Vector2.ONE * 1.2)
	if gate_strength < 50:
		var fire := REGION.color(&"fire")
		for k in 4:
			_flame(canvas, Vector2(foot.x - 70 + k * 46, top + 4.0), 22.0 + (k % 2) * 8, fire, k * 5)
		view.note_light(canvas, Vector2(foot.x, foot.y + 40.0), 160.0, fire)
	if gate_strength < 35:
		for k in 5:
			TerrainArt.draw_prop(canvas, "prop_rubble", Vector2(foot.x - 120 + k * 60, foot.y + 10 + (k % 2) * 8), style.keep_stone, Vector2.ONE * 0.9)
	if gate_plaque:
		_draw_gate_plaque(canvas, Vector2(foot.x, top - 36.0))
	if gate_beacon:
		_draw_beacon(canvas, Vector2(foot.x, top - 10.0))


## Variant B: the gate's strength on the gatehouse itself, a stone plaque of five gold shields that go dark.
func _draw_gate_plaque(canvas: CanvasItem, c: Vector2) -> void:
	var board := Rect2(c - Vector2(110, 20), Vector2(220, 40))
	_textured(canvas, _rect(board), "prop_wood_top", style.wood_dark)
	canvas.draw_rect(board.grow(-3), style.grace_dark, false, 2.0)
	for k in 5:
		var sc := Vector2(board.position.x + 26 + k * 42, c.y)
		var lit := gate_strength > k * 20
		var part := clampf((gate_strength - k * 20) / 20.0, 0.0, 1.0)
		var shield := PackedVector2Array([sc + Vector2(-12, -13), sc + Vector2(12, -13), sc + Vector2(12, 2), sc + Vector2(0, 14), sc + Vector2(-12, 2)])
		_poly(canvas, shield, style.stone_dark, 1.5)
		if lit:
			var fill := style.grace if gate_strength > 35 else style.health
			var cut := shield.duplicate()
			if part < 1.0:
				cut = Geometry2D.intersect_polygons(shield, _rect(Rect2(sc + Vector2(-14, 14 - 28 * part), Vector2(28, 28))))[0]
			_poly(canvas, cut, fill, 0.0)
			canvas.draw_polyline(shield + PackedVector2Array([shield[0]]), style.ink, 1.5)


## Variant C: a pillar of gold light over the gate, seen from anywhere on the field.
func _draw_beacon(canvas: CanvasItem, base: Vector2) -> void:
	var fire := style.grace
	_draw_brazier_top(canvas, base)
	for k in 6:
		var w := 30.0 - k * 4.0
		canvas.draw_colored_polygon(PackedVector2Array([base + Vector2(-w, 0), base + Vector2(w, 0), base + Vector2(w * 0.4, -520), base + Vector2(-w * 0.4, -520)]),
			Color(fire, 0.045))
	view.note_light(canvas, base + Vector2(0, 200), 220.0, fire)


func _draw_brazier_top(canvas: CanvasItem, s: Vector2) -> void:
	_poly(canvas, PackedVector2Array([s + Vector2(-26, 0), s + Vector2(26, 0), s + Vector2(18, 16), s + Vector2(-18, 16)]), style.iron.darkened(0.2))
	_flame(canvas, s + Vector2(-8, 0), 34.0, style.grace, 3)
	_flame(canvas, s + Vector2(9, 0), 28.0, style.grace, 7)


# --- The Marshal at his map table (a courtyard stop on the training yard) ---

## Turf and a paved square under the Marshal's two looks.
func draw_marshal_stage(canvas: CanvasItem) -> void:
	_paved.clear()
	for y in range(-6, 6):
		for x in range(-8, 8):
			var rect := Rect2(at(Vector2(x, y) * CELL), Vector2(CELL, CELL * ArenaView.Y_SCALE))
			canvas.draw_texture_rect(_tex("moss", 8, x, y), rect, false, TerrainArt.tint(_ground_color(style.grass, x, y)))
	for c in [Vector2(-190, -20), Vector2(190, -20)]:
		_draw_plaza(canvas, c, 150.0)
	_draw_kerbs(canvas)


func marshal_props(which: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var u := CombatSim.UNITS_PER_PX
	var spots := {&"war_marshal": Vector2(-190, -20), &"war_marshal_b": Vector2(190, -20)}
	for id in spots:
		if which != &"both" and which != id:
			continue
		var c: Vector2 = spots[id]
		var man := c + Vector2(-10, -46)
		figures.fighter(id).facing = 2
		out.append({"y": int(man.y) * u, "draw": func(cv): _draw_marshal(cv, id, man)})
		out.append({"y": int(c.y) * u, "draw": func(cv): _draw_map_table(cv, c)})
		var pole := c + Vector2(-110, -70)
		out.append({"y": int(pole.y) * u, "draw": func(cv): _draw_dressing(cv, &"banner_pole", pole)})
		var stand := c + Vector2(100, -40)
		out.append({"y": int(stand.y) * u, "draw": func(cv): _draw_horn_stand(cv, stand)})
	return out


func _draw_marshal(canvas: CanvasItem, id: StringName, feet: Vector2) -> void:
	var p := at(feet)
	Depth.cast(canvas, style, p, NPC_SHADOW_HALF_WIDTH, figures.height(id) * NPC_FIGURE_SHADOW)
	figures.draw(canvas, id, p, 2, 0.0, _tick())


## The map table: a trestle table with the field's map on it (the wall, the three lanes, the enemy's camp),
## gold and red tokens on the lanes, a candle and a dagger pinning the corner.
func _draw_map_table(canvas: CanvasItem, c: Vector2) -> void:
	var r := Rect2(c + Vector2(-70, -20), Vector2(140, 44))
	var h := 30.0
	for x in [r.position.x + 10, r.end.x - 14]:
		var leg := at(Vector2(x, r.end.y - 4))
		_beam(canvas, leg, leg + Vector2(0, -h), style.wood_dark, 6.0, "prop_wood_face")
	_block(canvas, Rect2(r.position, Vector2(r.size.x, r.size.y)), h, style.wood_light, style.wood, 0.0, true)
	# The map: parchment on the table top.
	var a := at(r.position + Vector2(10, 5)) + Vector2(0, -h)
	var b := at(Vector2(r.end.x - 12, r.end.y - 6)) + Vector2(0, -h)
	var map := Rect2(a, b - a)
	var sheet := PackedVector2Array([map.position, Vector2(map.end.x, map.position.y + 3), map.end, Vector2(map.position.x + 2, map.end.y)])
	_poly(canvas, sheet, style.bone.darkened(0.08), 1.5)
	# The wall along the top, three lanes down the map, the camp at the bottom.
	canvas.draw_line(map.position + Vector2(6, 5), Vector2(map.end.x - 6, map.position.y + 6), style.keep_stone, 3.0)
	for k in 3:
		var x0 := map.position.x + map.size.x * (0.25 + 0.25 * k)
		var bend := (k - 1) * 14.0
		canvas.draw_polyline(PackedVector2Array([Vector2(map.get_center().x + (k - 1) * 6, map.position.y + 8),
			Vector2(x0 + bend * 0.5, map.get_center().y), Vector2(x0, map.end.y - 7)]), Color(style.dirt_dark, 0.8), 2.0)
		canvas.draw_circle(Vector2(x0 + bend * 0.4, map.position.y + map.size.y * 0.42), 3.2, style.grace)
		canvas.draw_circle(Vector2(x0, map.end.y - 10), 3.2, style.health)
	canvas.draw_line(Vector2(map.position.x + 6, map.end.y - 5), Vector2(map.end.x - 6, map.end.y - 5), style.ink, 1.5)
	# A candle and a dagger.
	var cd := Vector2(map.end.x + 2, map.position.y + 4)
	TerrainArt.draw_prop(canvas, "prop_candle", cd, Color.WHITE, Vector2.ONE * 0.8, false)
	view.note_light(canvas, cd + Vector2(0, 30), 70.0, style.grace)
	canvas.draw_line(map.position + Vector2(-2, map.size.y - 2), map.position + Vector2(16, map.size.y - 12), style.iron, 3.0)


## A great war horn on a stand: the horn that calls the siege.
func _draw_horn_stand(canvas: CanvasItem, p: Vector2) -> void:
	var s := at(p)
	Depth.cast(canvas, style, s, 14.0, 50.0, 0.7)
	for side in [-1.0, 1.0]:
		_beam(canvas, s + Vector2(side * 12, 0), s + Vector2(side * 4, -44), style.wood_dark, 4.0, "prop_wood_face")
	_beam(canvas, s + Vector2(-14, -40), s + Vector2(14, -40), style.wood, 4.0)
	# The horn: a curling cone from its mouthpiece to the bell, bone with brass bands.
	var pts := PackedVector2Array()
	var widths := []
	for k in 9:
		var t := k / 8.0
		pts.append(s + Vector2(-26 + t * 52, -48 - sin(t * PI) * 18 + t * 6))
		widths.append(2.0 + t * t * 11.0)
	for k in 8:
		var n := (pts[k + 1] - pts[k]).normalized().orthogonal()
		var q := PackedVector2Array([pts[k] + n * widths[k], pts[k + 1] + n * widths[k + 1], pts[k + 1] - n * widths[k + 1], pts[k] - n * widths[k]])
		canvas.draw_colored_polygon(q, style.bone.darkened(0.05 + 0.08 * (k % 2)))
	canvas.draw_polyline(pts, Color(style.ink, 0.3), 1.0)
	for k in [3, 6]:
		var n := (pts[k + 1] - pts[k]).normalized().orthogonal()
		canvas.draw_line(pts[k] + n * (widths[k] + 1), pts[k] - n * (widths[k] + 1), style.grace_dark, 3.0)
	canvas.draw_circle(pts[8], widths[8] * 0.7, style.ink)
