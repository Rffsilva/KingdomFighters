extends RefCounted
## Draws the Open World (WorldMap) around the fighters, "muddy comic": the ground in
## patches of moss, mud, water, reeds, rocks and midden, tile by tile on screen only,
## and the obstacles, camps, landmarks and gates as props drawn in depth order with the
## fighters, flat shaded with thick dark outlines. Everything here is art: what is
## solid is the map, and the motion (sway, flames, steam) is a function of the sim tick,
## never of sim state. The colors are the region's palette (data).

const ArenaView := preload("res://scripts/game/arena_view.gd")
const TILE := 128
const MARGIN := 120.0
const OUTLINE := 2.0
## The ground (art revamp 2026-11-06): cells of CELL world px, each a lit relief tile
## (art/terrain/ground_<kind>_<n>.png, tools/gen_terrain_art.py) tinted with the kind's
## color; patch borders wobble up to GROUND_WOBBLE px, and the kind on top (later in
## GROUND_ORDER) reaches up to GROUND_REACH px over a border in GROUND_EDGE_STEPS jags.
const CELL := 64.0
const GROUND_WOBBLE := 110.0
const GROUND_REACH := 22.0
const GROUND_EDGE_STEPS := 6
## How far in from the land's edge the ground starts to darken, world pixels.
const LAND_EDGE_FADE := 150.0
## How many cells across one swell of lighter or darker ground is.
const GROUND_SWELL := 5.0
## Rolling hills (depth pass 2026-11-07): waves of the height field as [wave
## vector (radians per cell), height, phase]; how much a lit slope lightens and a
## shaded one darkens; the light's direction over the ground (from the upper left).
const HILL_WAVES := [[Vector2(0.31, 0.12), 2.2, 0.0], [Vector2(-0.14, 0.27), 1.9, 1.3], [Vector2(0.52, -0.33), 0.7, 2.1]]
## Ground clutter: which props gather on which ground, the clump size (cells),
## how high the clump noise must be, and at most how many pieces a cell holds.
## Each piece is [prop, its region color].
const CLUTTER := {&"moss": [["prop_weeds", &"reeds"], ["prop_weeds", &"moss"], ["prop_flowers", &"bone"]],
	&"rocks": [["prop_boulder_0", &"stone"], ["prop_boulder_1", &"stone"], ["prop_rubble", &"rocks"]],
	&"mud": [["prop_weeds", &"reeds"], ["prop_rubble", &"rocks"]],
	&"midden": [["prop_bones", &"bone"], ["prop_rubble", &"rocks"], ["prop_junk_heap", &"wood"]]}
const CLUTTER_CLUMP := 3
const CLUTTER_THRESHOLD := 0.5
const CLUTTER_MAX := 3.0
## A camp's trampled edge (round 2, 2026-11-07): this many dark dabs, bones and stones round its
## ring so its ground has no clean border; the dabs' size (px), where the ring starts and ends
## (times the camp's radius) and how dark the dabs are.
const CAMP_RING_PIECES := 46
const CAMP_DAB_SIZE := Vector2(16.0, 34.0)
const CAMP_RING_FROM := 0.55
const CAMP_RING_TO := 1.2
const CAMP_DAB_DARK := 0.22
const HILL_LIGHT := 0.09
const HILL_SHADE := 0.3
const HILL_LIGHT_DIR := Vector2(-0.7, -0.7)
## Half the width of a trodden path, px (it wanders 75% to 125%).
## Ground depth (2026-11-10): the land was one flat carpet seen from straight above.
## Terraces: the rolling hills' height (`hill_height`, the field `hill_light` shades)
## is cut at TERRACE_LEVELS into shelves; where a shelf ends a low ledge runs along
## the contour (`Depth.ledge`): its earth face shows where the ground drops toward
## the camera, a lit lip where it drops away. The ledges stop short of roads, camps,
## the outpost and the landmarks (TERRACE_CLEAR, TERRACE_ROAD_CLEAR), so a road
## climbs a shelf through a gap, and never cross water. View only: the map
## the sim walks on is flat, so they stay low (TERRACE_HEIGHT screen pixels).
const TERRACE_LEVELS := [-1.3, 1.5]
const TERRACE_HEIGHT := 16.0
const TERRACE_FACE_DARK := 0.42
const TERRACE_WOBBLE := 0.3
const TERRACE_CLEAR := 110.0
const TERRACE_ROAD_CLEAR := 100.0
## Banks: how far the ground stands over each low kind where a higher kind meets it
## (screen pixels): water lies in its bed, mud a little under the sod.
const BANK_HEIGHT := {&"water": 10.0, &"mud": 5.0}
const BANK_FACE_DARK := 0.45
## A god's arena is a mound: the god's yard is the high ground and the land falls
## away from it in rings of steps (their radius as a share of the arena's half size,
## ARENA_STEPS pixels each), so the party climbs toward the god and the risers on
## the side they come from face the camera.
const ARENA_RINGS := [0.3, 0.5, 0.72]
const ARENA_STEPS := [13.0, 13.0, 15.0]
const ARENA_RING_PIECE := 46.0
const PATH_WIDTH := 22.0
## The outpost's square: the roads stop at its edge instead of meeting at one point
## like a wheel's spokes (director pass 2026-11-06), its radius in world pixels.
const OUTPOST_SQUARE := 150.0
## The Great Midden's dressing: this many heaps, rocks and bones strewn over it,
## none closer than MIDDEN_CLEAR to its middle (dressing only, no walls).
const MIDDEN_PIECES := 180
const MIDDEN_CLEAR := 260.0
const GROUND_ORDER: Array[StringName] = [&"water", &"mud", &"midden", &"rocks", &"reeds", &"moss"]
const GROUND_VARIANTS := {&"moss": 8, &"reeds": 2, &"mud": 8, &"water": 2, &"rocks": 6, &"midden": 6}

var map: WorldMap
## The Quartermaster and the goblin folk as low-poly figures (`NpcFigures`).
var figures := NpcFigures.new()
## The game's look: the one light and its shadows (`Depth`).
var style: ArtStyle = ArenaView.STYLE
## A prop's cast shadow's length, times its half width (depth pass 2026-11-07).
const PROP_SHADOW_HEIGHT := 1.6
var region: WorldRegion
var view: ArenaView
var sim: CombatSim
var runner: WorldRunner
## The life layer (WorldAlive), drawn with the props.
var alive: RefCounted
## Landmarks and camps the party has seen (the minimap shows them).
var tick_now := 0
var orcs := OrcYards.new(self)


func _init(world: WorldMap, arena_view: ArenaView, game_sim: CombatSim, world_runner: WorldRunner) -> void:
	map = world
	region = world.region
	view = arena_view
	sim = game_sim
	runner = world_runner


func c(key: StringName) -> Color:
	return region.color(key)


## World pixels to screen.
func at(p: Vector2) -> Vector2:
	return view.to_screen(Vector2i(p) * CombatSim.UNITS_PER_PX)


func _vis(s: Vector2, m := MARGIN) -> bool:
	return s.x > -m and s.x < seen.x + m and s.y > -m - 160.0 and s.y < seen.y + m + 60.0


## A screen point to world pixels (the inverse of `at`).
func _to_world(p: Vector2) -> Vector2:
	var q := p + view.camera - ArenaView.ARENA_CENTER
	return Vector2(q.x, q.y / ArenaView.Y_SCALE)


# --- The ground ---

## How much of the scene the screen shows (more than 1280 x 720 when the view is pulled back, as in a god's arena).
var seen := Vector2(1280.0, 720.0)


func draw_floor(canvas: CanvasItem) -> void:
	tick_now = sim.tick
	if canvas.has_method(&"view_size"):
		seen = canvas.view_size().max(Vector2(1280.0, 720.0))
	canvas.draw_rect(Rect2(-MARGIN, -MARGIN - 200.0, seen.x + 2.0 * MARGIN, seen.y + 480.0), c(&"void"))
	var half := map.half_px
	var tl := _to_world(Vector2(-CELL, -CELL))
	var br := _to_world(seen + Vector2(CELL, CELL))
	# Up to the land's edge: a land that is not a whole number of cells wide left its last strip unpainted
	# and the character stood on the void (2026-11-13).
	var lim := ceili(float(half) / CELL)
	var t0 := Vector2i((tl / CELL).floor()).clamp(Vector2i(-lim, -lim), Vector2i(lim, lim))
	var t1 := Vector2i((br / CELL).ceil()).clamp(Vector2i(-lim, -lim), Vector2i(lim, lim))
	# The kinds of the visible cells and a row and column past them (for the edges).
	# (A cell's kind, its texture, its colors and its clutter never change: they are worked
	# out the first time the cell is seen and kept, performance pass 2026-11-13.)
	var kinds := _kinds_kept
	for y in range(t0.y - 1, t1.y + 1):
		for x in range(t0.x - 1, t1.x + 1):
			if not kinds.has(Vector2i(x, y)):
				kinds[Vector2i(x, y)] = _kind_at(x, y)
	for y in range(t0.y, t1.y):
		for x in range(t0.x, t1.x):
			if _tile_solid(x, y):
				continue
			var kind: StringName = kinds[Vector2i(x, y)]
			var rect := Rect2(at(Vector2(x, y) * CELL), Vector2(CELL, CELL * ArenaView.Y_SCALE))
			var look: Array = _cell_looks.get(Vector2i(x, y), [])
			if look.is_empty():
				look = [_ground_tex(kind, x, y), TerrainArt.tint(_ground_color(kind, x, y)), _hill_colors(x, y)]
				_cell_looks[Vector2i(x, y)] = look
			canvas.draw_texture_rect(look[0], rect, false, look[1])
			if kind != &"water":
				canvas.draw_polygon(PackedVector2Array([rect.position, rect.position + Vector2(rect.size.x, 0), rect.end,
					rect.position + Vector2(0, rect.size.y)]), look[2])
			if kind == &"water":
				_shimmer(canvas, rect, x, y)
			elif kind == &"mud" and (absi(x * 31 + y * 17) % 9) == 0:
				_bubble(canvas, rect, x, y)
	# Where two kinds meet, the one on top (grass over mud, mud over water) reaches
	# over the border in a ragged tongue with a soft shadow under it, so patches have
	# no straight seams.
	var to_screen := Transform2D(Vector2.RIGHT, Vector2.DOWN, -view.camera)
	for y in range(t0.y - 1, t1.y):
		for x in range(t0.x - 1, t1.x):
			var here: StringName = kinds[Vector2i(x, y)]
			if _tile_solid(x, y):
				continue
			for step in [Vector2i(1, 0), Vector2i(0, 1)]:
				var there: StringName = kinds[Vector2i(x, y) + step]
				if there != here and not _tile_solid(x + step.x, y + step.y):
					_edge(canvas, Vector2i(x, y), step, here, there, to_screen)
	if map.arena:
		_draw_arena_rings(canvas)
	else:
		_draw_terraces(canvas, t0, t1)
		_draw_barrier_mass(canvas, tl, br)
	if not map.arena:
		_draw_clutter(canvas, t0, t1, kinds)
		_draw_paths(canvas)
		_draw_camp_rings(canvas)
	_draw_yards(canvas)
	_draw_land_edge(canvas)


## The land's edge: its last LAND_EDGE_FADE pixels sink into the dark, so the ground does not stop at a
## straight cut and the edge reads as the end of the land (2026-11-13). Past the edge is the void.
func _draw_land_edge(canvas: CanvasItem) -> void:
	var h := float(map.half_px)
	var a := at(Vector2(-h, -h))
	var b := at(Vector2(h, h))
	if a.x < -LAND_EDGE_FADE and a.y < -LAND_EDGE_FADE and b.x > seen.x + LAND_EDGE_FADE and b.y > seen.y + LAND_EDGE_FADE:
		return
	var dark: Color = c(&"void")
	var clear := Color(dark, 0.0)
	var fx := LAND_EDGE_FADE
	var fy := LAND_EDGE_FADE * ArenaView.Y_SCALE
	var over := CELL
	# Each side: a band that darkens toward the edge, then the dark over the cells' overhang.
	for side in [[Vector2(a.x, a.y), Vector2(a.x, b.y), Vector2(fx, 0)], [Vector2(b.x, a.y), Vector2(b.x, b.y), Vector2(-fx, 0)],
			[Vector2(a.x, a.y), Vector2(b.x, a.y), Vector2(0, fy)], [Vector2(a.x, b.y), Vector2(b.x, b.y), Vector2(0, -fy)]]:
		var p0: Vector2 = side[0]
		var p1: Vector2 = side[1]
		var inward: Vector2 = side[2]
		var out := -inward.normalized() * over
		canvas.draw_polygon(PackedVector2Array([p0, p1, p1 + inward, p0 + inward]), PackedColorArray([dark, dark, clear, clear]))
		var along := (p1 - p0).normalized() * over
		canvas.draw_colored_polygon(PackedVector2Array([p0 - along, p1 + along, p1 + along + out, p0 - along + out]), dark)


## Clustered ground clutter (depth pass 2026-11-07): tufts of tall grass, weeds,
## flowers and low stones gather in clumps (never sprinkled evenly), each with a
## soft shadow along the light, so the open ground has things standing on it.
## Seeded by the cell, so nothing moves from frame to frame.
func _draw_clutter(canvas: CanvasItem, t0: Vector2i, t1: Vector2i, kinds: Dictionary) -> void:
	for y in range(t0.y, t1.y):
		for x in range(t0.x, t1.x):
			var cell := Vector2i(x, y)
			if not _clutter_kept.has(cell):
				_clutter_kept[cell] = _clutter_of(x, y, kinds[cell])
			for piece in _clutter_kept[cell]:
				var foot := at(piece[0])
				if not _vis(foot):
					continue
				# The shadow, the texture and the tint of a piece never change: worked out the first time.
				if piece.size() == 4:
					var size0: float = piece[3]
					var tex := TerrainArt.texture(piece[1])
					piece.append(Depth.cast_kept(style, 9.0 * size0, 14.0 * size0, 0.55))
					piece.append(tex)
					piece.append(TerrainArt.PROP_ANCHORS[piece[1]] * size0)
					piece.append(tex.get_size() / 3.0 * size0)
					piece.append(TerrainArt.tint(piece[2]))
				Depth.draw_kept(canvas, piece[4], foot)
				canvas.draw_texture_rect(piece[5], Rect2(foot - piece[6], piece[7]), false, piece[8])


## The clutter standing in cell (x, y) of ground `kind`: [world px, prop, color, size] each;
## none where the kind grows nothing or the clump noise is low.
func _clutter_of(x: int, y: int, kind: StringName) -> Array:
	var out := []
	if not CLUTTER.has(kind) or _tile_solid(x, y):
		return out
	# Clumps: a cell holds clutter only where a coarse noise is high.
	var clump := _unit(x / CLUTTER_CLUMP, y / CLUTTER_CLUMP) * 0.6 + _unit(x, y) * 0.4
	if clump < CLUTTER_THRESHOLD:
		return out
	var pieces: Array = CLUTTER[kind]
	var count := 1 + int(_unit(y, x) * CLUTTER_MAX)
	for k in count:
		var off := Vector2(_unit(x * 7 + k, y), _unit(x, y * 5 + k)) * CELL
		var piece: Array = pieces[int(_unit(x + k, y - k) * pieces.size()) % pieces.size()]
		out.append([Vector2(x, y) * CELL + off, piece[0], c(piece[1]).lightened(0.12), 0.8 + 0.6 * _unit(k, x + y)])
	return out


## Every camp's edge worn into the grass: dark trampled dabs, with bones and rubble among them.
func _draw_camp_rings(canvas: CanvasItem) -> void:
	for k in map.camps.size():
		var camp: Dictionary = map.camps[k]
		var mid := Vector2(camp.center)
		var radius := float(camp.radius)
		if not _vis(at(mid), radius * 1.3 + MARGIN):
			continue
		for i in CAMP_RING_PIECES:
			var ang := _unit(k * 101 + i, 3) * TAU
			var dist := lerpf(CAMP_RING_FROM, CAMP_RING_TO, _unit(i, k * 7 + 1)) * radius
			var foot := at(mid + Vector2(cos(ang), sin(ang)) * dist)
			if not _vis(foot):
				continue
			var size := CAMP_DAB_SIZE.x + (CAMP_DAB_SIZE.y - CAMP_DAB_SIZE.x) * _unit(i + 5, k)
			if i % 3 == 0:
				var piece: Array = [["prop_bones", &"bone"], ["prop_rubble", &"rocks"]][i % 2]
				Depth.cast(canvas, style, foot, 9.0, 14.0, 0.55)
				TerrainArt.draw_prop(canvas, piece[0], foot, c(piece[1]).lightened(0.12), Vector2.ONE * 0.9)
			else:
				canvas.draw_set_transform(foot, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
				canvas.draw_circle(Vector2.ZERO, size, Color(c(&"ink"), CAMP_DAB_DARK))
				canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The ground kind of cell (x, y): the map's patch under the cell's center, nudged by a
## fixed wobble so patch borders wander instead of following the patch grid.
func _kind_at(x: int, y: int) -> StringName:
	var h := absi(x * 73856093 ^ y * 19349663)
	var wobble := Vector2(float(h % 101) / 101.0 - 0.5, float((h >> 8) % 103) / 103.0 - 0.5) * GROUND_WOBBLE
	return map.ground_at(Vector2i((Vector2(x, y) + Vector2(0.5, 0.5)) * CELL + wobble))


func _ground_tex(kind: StringName, x: int, y: int) -> Texture2D:
	var key: StringName = kind if GROUND_VARIANTS.has(kind) else &"mud"
	var count: int = GROUND_VARIANTS[key]
	# The hash's low bits follow x's and y's (a product's parity is its factor's), so a
	# variant from them repeated every few cells in rows (director pass 2026-11-06:
	# mud showed stripes): take higher, well mixed bits.
	var h := (x * 83492791) ^ (y * 38299673)
	h = (h ^ (h >> 13)) * 1274126177
	return TerrainArt.texture("ground_%s_%d" % [key, absi(h >> 16) % count])


## The kind's color, lighter or darker in broad soft swells (value noise over
## GROUND_SWELL cells) so big patches breathe without showing the cell grid.
func _ground_color(kind: StringName, x: int, y: int) -> Color:
	var fx := float(x) / GROUND_SWELL
	var fy := float(y) / GROUND_SWELL
	var x0 := floori(fx)
	var y0 := floori(fy)
	var tx := smoothstep(0.0, 1.0, fx - x0)
	var ty := smoothstep(0.0, 1.0, fy - y0)
	var v := lerpf(lerpf(_swell(x0, y0), _swell(x0 + 1, y0), tx), lerpf(_swell(x0, y0 + 1), _swell(x0 + 1, y0 + 1), tx), ty)
	var base := c(kind)
	base = base.lightened(v * 0.12) if v > 0.0 else base.darkened(-v * 0.16)
	return base


## Rolling hills lit by the world's one light (depth pass 2026-11-07): slopes
## that face the upper left catch the light, the others fall into shade, so the
## ground has relief instead of being one flat carpet. Drawn over each cell with
## the light at its four corners (these colors, kept per cell), so it blends smoothly
## across cells.
func _hill_colors(x: int, y: int) -> PackedColorArray:
	var colors := PackedColorArray()
	for k in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
		var lit := hill_light(x + k.x, y + k.y)
		colors.append(Color(c(&"bone"), lit * HILL_LIGHT) if lit > 0.0 else Color(c(&"ink"), -lit * HILL_SHADE))
	return colors


## How a cell's slope faces the light, -1 (away, in shade) to 1 (toward it): the
## gradient of a smooth height field of long, crossing waves, dotted with the
## light's direction on the ground (upper left).
static func hill_light(x: int, y: int) -> float:
	var gx := 0.0
	var gy := 0.0
	for w in HILL_WAVES:
		var k: Vector2 = w[0]
		var amp: float = w[1]
		var phase: float = w[2]
		var d := cos(k.dot(Vector2(x, y)) + phase) * amp
		gx += d * k.x
		gy += d * k.y
	return clampf(gx * HILL_LIGHT_DIR.x + gy * HILL_LIGHT_DIR.y, -1.0, 1.0) * -1.0


## The height of the rolling hills at cell corner (x, y): the smooth field whose
## slopes `hill_light` shades (long crossing waves), about -5 to 5.
static func hill_height(x: float, y: float) -> float:
	return Depth.rolling(x, y, HILL_WAVES)


## The terraces' ledges in the cells on screen: each cell's pieces are found once
## (`Depth.cell_ledges`; none where a ledge may not go) and kept.
func _draw_terraces(canvas: CanvasItem, t0: Vector2i, t1: Vector2i) -> void:
	var face := c(&"rocks").lerp(c(&"mud"), 0.5).darkened(TERRACE_FACE_DARK)
	for y in range(t0.y, t1.y):
		for x in range(t0.x, t1.x):
			var cell := Vector2i(x, y)
			if not _terrace_cells.has(cell):
				var found := Depth.cell_ledges(x, y, CELL, hill_height, TERRACE_LEVELS, TERRACE_WOBBLE, ArenaView.Y_SCALE)
				_terrace_cells[cell] = found if found.is_empty() or _terrace_free(cell) else []
			for piece in _terrace_cells[cell]:
				Depth.ledge(canvas, style, at(piece[0]), at(piece[1]), piece[2], TERRACE_HEIGHT, face)


## Whether a terrace's ledge may cross cell `cell`: not through or beside water, and
## clear of the outpost, the camps, the landmarks, the obstacles and the roads.
var _terrace_cells := {}
## Kept per ground cell (Vector2i): its kind, [texture, tint, hill light colors] and its clutter.
var _kinds_kept := {}
var _cell_looks := {}
var _clutter_kept := {}
var _terrace_roads: Array = []

func _terrace_free(cell: Vector2i) -> bool:
	if _terrace_roads.is_empty():
		_terrace_roads = road_segments(map)
	var spot := (Vector2(cell) + Vector2(0.5, 0.5)) * CELL
	var free := true
	for side in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var kind := _kind_at(cell.x + side.x, cell.y + side.y)
		if kind == &"water":
			free = false
	if free and spot.distance_to(Vector2(map.outpost)) < map.outpost_radius + TERRACE_CLEAR:
		free = false
	if free:
		for camp in map.camps:
			if spot.distance_to(Vector2(camp.center)) < float(camp.radius) + TERRACE_CLEAR:
				free = false
				break
	if free:
		var marks: Array = [map.mast, map.spring, map.crypt_gate, map.region_gate, map.hoard_gate, map.gate]
		marks.append_array(map.braziers)
		for m in marks:
			if spot.distance_to(Vector2(m)) < TERRACE_CLEAR + 60.0:
				free = false
				break
	if free:
		for o in map.obstacles:
			if Rect2(o.rect).grow(CELL * 0.6).has_point(spot):
				free = false
				break
	if free:
		for r in _terrace_roads:
			if Geometry2D.get_closest_point_to_segment(spot, r[0], r[1]).distance_to(spot) < TERRACE_ROAD_CLEAR:
				free = false
				break
	return free


## A god's arena as a mound (see ARENA_RINGS): rings of steps round the god's yard,
## each dropping away from it. The near arcs show their risers, the far ones a lip.
func _draw_arena_rings(canvas: CanvasItem) -> void:
	if map.camps.is_empty():
		return
	var center := Vector2(map.camps[0].center)
	var face := c(&"rocks").lerp(c(&"mud"), 0.5).darkened(TERRACE_FACE_DARK)
	for ri in ARENA_RINGS.size():
		var radius: float = float(map.half_px) * float(ARENA_RINGS[ri])
		var n := maxi(int(TAU * radius / ARENA_RING_PIECE), 12)
		var prev := Vector2.ZERO
		for k in n + 1:
			var a := TAU * float(k % n) / n
			# A worn rim: the radius wanders a little, the same way every frame.
			var r := radius * (1.0 + 0.018 * sin(a * 7.0 + ri * 1.9) + 0.012 * sin(a * 17.0 + ri))
			var p := at(center + Vector2(cos(a), sin(a)) * r)
			if k > 0 and (_vis(p, 60.0) or _vis(prev, 60.0)):
				var low := Vector2(cos(a), sin(a) * ArenaView.Y_SCALE).normalized()
				Depth.ledge(canvas, style, prev, p, low, ARENA_STEPS[ri], face)
			prev = p


func _swell(x: int, y: int) -> float:
	return float(absi(x * 73856093 ^ y * 19349663) % 1001) / 500.0 - 1.0


## The border between cell `a` and its neighbor `a + step` (right or below), kinds
## `ka` and `kb`: the kind on top reaches up to GROUND_REACH px over in a ragged tongue.
func _edge(canvas: CanvasItem, a: Vector2i, step: Vector2i, ka: StringName, kb: StringName, to_screen: Transform2D) -> void:
	var key := Vector3i(a.x, a.y, step.x)
	var kept: Array = _edges_kept.get(key, [])
	if kept.is_empty():
		kept = _edge_kept(a, step, ka, kb)
		_edges_kept[key] = kept
	# The tongue's shape never changes: kept in the camera's zero, placed on the screen by one native
	# transform, and drawn as ready triangles (performance pass 2026-11-14).
	var screen: PackedVector2Array = to_screen * (kept[0] as PackedVector2Array)
	var item := canvas.get_canvas_item()
	RenderingServer.canvas_item_add_triangle_array(item, kept[2],
		Transform2D(Vector2.RIGHT, Vector2.DOWN, Vector2(0, 3.0)) * screen, EDGE_SHADE)
	RenderingServer.canvas_item_add_triangle_array(item, kept[3], screen, kept[4], kept[1], [], [], kept[5])
	# Over water and mud the higher ground ends in a bank: its earth face toward the
	# camera, a lip and a shadow elsewhere (ground depth 2026-11-10).
	if kept.size() > 6:
		Depth.ledge_line(canvas, style, screen.slice(GROUND_EDGE_STEPS + 1), kept[6], kept[7], kept[8])


var EDGE_SHADE := PackedColorArray([Color(0, 0, 0, 0.18)])
var _edges_kept := {}


## What a border between cell `a` and its neighbor `a + step` is made of, worked out once: [its points
## (screen px with the camera at zero), their uvs, the shade's triangles, the ground's triangles, its
## color, its texture's RID, and for a bank the ledge's direction, height and face color].
func _edge_kept(a: Vector2i, step: Vector2i, ka: StringName, kb: StringName) -> Array:
	var top_a: bool = GROUND_ORDER.find(ka) >= GROUND_ORDER.find(kb)
	var top := ka if top_a else kb
	var from := a if top_a else a + step
	var into := a + step if top_a else a
	var dir := Vector2(step) * (1.0 if top_a else -1.0)
	var e0 := Vector2(a + step) * CELL
	var along := Vector2(step.y, step.x)
	var n := GROUND_EDGE_STEPS
	var seed := absi(a.x * 9973 + a.y * 7919 + step.x * 31)
	var pts := PackedVector2Array()
	for k in n + 1:
		pts.append(e0 + along * CELL * float(k) / n)
	for k in range(n, -1, -1):
		var reach := GROUND_REACH * (0.35 + 0.65 * float(absi(seed * 31 + k * 977) % 89) / 89.0)
		if k == 0 or k == n:
			reach *= 0.3
		pts.append(e0 + along * CELL * float(k) / n + dir * reach)
	var cell_top := Vector2(into) * CELL
	var screen := PackedVector2Array()
	var uvs := PackedVector2Array()
	for p in pts:
		uvs.append((p - cell_top) / CELL)
		screen.append(_zero_screen(p))
	var tris := Geometry2D.triangulate_polygon(screen)
	var tex := _ground_tex(top, into.x, into.y)
	var kept := [screen, uvs, tris, tris, PackedColorArray([TerrainArt.tint(_ground_color(top, from.x, from.y))]), tex.get_rid()]
	var under: StringName = kb if top_a else ka
	if BANK_HEIGHT.has(under):
		kept.append(Vector2(dir.x, dir.y * ArenaView.Y_SCALE).normalized())
		kept.append(BANK_HEIGHT[under])
		kept.append(c(top).lerp(c(&"mud"), 0.6).darkened(BANK_FACE_DARK))
	return kept


## `at(p)` with the camera at zero (what is kept; `at` is this minus the camera).
func _zero_screen(p: Vector2) -> Vector2:
	var q := Vector2i(p) * CombatSim.UNITS_PER_PX
	return ArenaView.ARENA_CENTER + Vector2(q.x, q.y * ArenaView.Y_SCALE) / CombatSim.UNITS_PER_PX


## Pale ripples on water, sliding with the tick.
func _shimmer(canvas: CanvasItem, rect: Rect2, x: int, y: int) -> void:
	var phase := float(tick_now) * 0.03 + x * 1.7 + y * 0.9
	for k in 2:
		var o := sin(phase + k * 2.1)
		var a := rect.position + Vector2(rect.size.x * (0.2 + 0.3 * k) + o * 8.0, rect.size.y * (0.35 + 0.3 * k))
		canvas.draw_line(a, a + Vector2(26.0, 0), Color(c(&"bone"), 0.25 + 0.15 * o), 2.0)


## A mud bubble that grows and pops.
func _bubble(canvas: CanvasItem, rect: Rect2, x: int, y: int) -> void:
	var t := (tick_now + x * 40 + y * 70) % 180
	if t > 40:
		return
	var r := 2.0 + float(t) * 0.15
	var p := rect.position + rect.size * 0.5
	canvas.draw_arc(p, r, 0.0, TAU, 10, Color(c(&"mud").lightened(0.35), 0.8 - float(t) / 50.0), 2.0)


## Trodden paths: pale earth strips from the outpost to every camp and landmark.
func _draw_paths(canvas: CanvasItem) -> void:
	var col := c(&"moss").lerp(c(&"hide").lightened(0.1), 0.55)
	# The outpost's square: a trodden round of the paths' color with a worn rim.
	var sq := at(Vector2(map.gate))
	if _vis(sq, OUTPOST_SQUARE + 40.0):
		canvas.draw_set_transform(sq, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		var rim := PackedVector2Array()
		for k in 20:
			var a := TAU * k / 20.0
			rim.append(Vector2(cos(a), sin(a)) * OUTPOST_SQUARE * (0.94 + 0.08 * sin(k * 2.3)))
		canvas.draw_colored_polygon(rim, col)
		rim.append(rim[0])
		canvas.draw_polyline(rim, Color(col.darkened(0.3), 0.6), 3.0)
		canvas.draw_set_transform(Vector2.ZERO)
	# The roads run along the open cells, from cell middle to cell middle (a branching land has no straight way across).
	for seg in road_segments(map):
		_path(canvas, Vector2i(seg[0]), Vector2i(seg[1]), col)


func _path(canvas: CanvasItem, a: Vector2i, b: Vector2i, col: Color) -> void:
	var key := Vector4i(a.x, a.y, b.x, b.y)
	var kept: Dictionary = _paths_kept.get(key, {})
	if kept.is_empty():
		kept = _path_kept(a, b, col)
		_paths_kept[key] = kept
	# Nothing of a road near the screen: not one segment is looked at.
	var cam := view.camera
	var box: Rect2 = kept.box
	var m := 90.0 + 2.0 * PATH_WIDTH
	if box.position.x - cam.x > seen.x + m or box.end.x - cam.x < -m or box.position.y - cam.y > seen.y + m + 60.0 \
			or box.end.y - cam.y < -m - 160.0:
		return
	var item := canvas.get_canvas_item()
	var colors := PackedColorArray([col])
	var rut: Color = kept.rut
	var x_lo := cam.x - 90.0
	var x_hi := cam.x + seen.x + 90.0
	var y_lo := cam.y - 250.0
	var y_hi := cam.y + seen.y + 150.0
	for seg in kept.segs:
		var z0: Vector2 = seg[0]
		var z1: Vector2 = seg[1]
		# (`_vis` for each end, with the margin 90, on the zero-camera points)
		if not ((z0.x > x_lo and z0.x < x_hi and z0.y > y_lo and z0.y < y_hi)
				or (z1.x > x_lo and z1.x < x_hi and z1.y > y_lo and z1.y < y_hi)):
			continue
		var s0 := z0 - cam
		var s1 := z1 - cam
		var side := (s1 - s0).normalized().orthogonal()
		var w0: float = seg[2]
		var w1: float = seg[3]
		RenderingServer.canvas_item_add_triangle_array(item, _QUAD_TRIS,
			PackedVector2Array([s0 + side * w0, s1 + side * w1, s1 - side * w1, s0 - side * w0]), colors)
		canvas.draw_circle(s1, w1, col)
		canvas.draw_line(s0, s1, rut, PATH_WIDTH * 0.35)


var _paths_kept := {}
var _QUAD_TRIS := PackedInt32Array([0, 1, 2, 0, 2, 3])


## A trodden strip with ragged sides (art revamp 2026-11-06): its width wanders per
## step, a darker rut runs down the middle, and its far edge casts a thin shadow.
## Worked out once: [from, to, width at each end] for each piece, in the camera's zero.
func _path_kept(a: Vector2i, b: Vector2i, col: Color) -> Dictionary:
	var steps := maxi(absi(b.x - a.x), absi(b.y - a.y)) / 70
	var mid := PackedVector2Array()
	for i in range(steps + 1):
		var p := Vector2(a).lerp(Vector2(b), float(i) / maxf(steps, 1.0))
		# A gentle, fixed wobble so a path is not ruler straight.
		p += Vector2(sin(i * 0.5 + a.x * 0.01) * 40.0, cos(i * 0.4 + a.y * 0.01) * 24.0) * sin(PI * float(i) / maxf(steps, 1.0))
		mid.append(p)
	var seed := absi(b.x * 31 + b.y * 17)
	var segs := []
	var box := Rect2(_zero_screen(mid[0]), Vector2.ZERO)
	for i in range(1, mid.size()):
		var s0 := _zero_screen(mid[i - 1])
		var s1 := _zero_screen(mid[i])
		box = box.expand(s0).expand(s1)
		var w0 := PATH_WIDTH * (0.75 + 0.5 * float(absi(seed + i * 977) % 53) / 53.0)
		var w1 := PATH_WIDTH * (0.75 + 0.5 * float(absi(seed + (i + 1) * 977) % 53) / 53.0)
		segs.append([s0, s1, w0, w1])
	return {"box": box, "segs": segs, "rut": Color(col.darkened(0.25), col.a * 0.5)}


# --- The wild: the land's impassable country (branching lands, 2026-12-03) ---
# Every lattice cell that is not carved is solid (`wild` obstacles). It is drawn as the land's own barrier from its palette:
# a dark mass over the cell with a soft shadow cast onto the road, and along each edge toward an open cell a tree line, a
# bank of reeds in water, or a cliff, chosen by the dungeon theme. Painter code only (no sheets); the mass is drawn in
# the floor for the visible cells and the edge pieces are one prop per run of cells, both culled to the screen. What
# is worked out for a cell or a run is kept, so a frame allocates nothing for what is off screen.

const BARRIER_OF := {&"crypt": &"water", &"warcamp": &"trees", &"graveyard": &"trees", &"troll_caverns": &"rock",
	&"ember_forge": &"rock", &"dragons_roost": &"rock"}
## The palette color each kind of barrier is made from.
const BARRIER_COLOR := {&"water": &"water", &"trees": &"moss", &"rock": &"rocks"}
## How dark the mass is next to the ground's own color, and how far its shadow reaches onto the road (px).
const BARRIER_DARK := 0.5
const BARRIER_SHADE_PX := 110.0
const BARRIER_BLOBS := 30
## The edge pieces: how far apart they stand along a boundary, and how far in from it their feet (px).
const BARRIER_STEP := 86.0
const BARRIER_INSET := Vector2(10.0, 46.0)
## How far past a run's rectangle its tall pieces reach, on screen (px).
const BARRIER_REACH := 260.0
const _SIDES: Array[Vector2i] = [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]

var _barrier := &""
var _solid_tiles := {}
var _barrier_blobs := {}
var _barrier_pieces := {}


func barrier_kind() -> StringName:
	if _barrier == &"":
		_barrier = BARRIER_OF.get(region.theme, &"trees")
	return _barrier


func _barrier_color() -> Color:
	return c(BARRIER_COLOR[barrier_kind()])


## Whether the lattice cell holds open ground (everything is open in a god's arena).
func _cell_open(cell: Vector2i) -> bool:
	if map.arena or map.open_cells.is_empty():
		return true
	return map.is_open(Vector2i(-map.half_px + cell.x * map.cell_px + map.cell_px / 2, -map.half_px + cell.y * map.cell_px + map.cell_px / 2))


## Whether ground tile (x, y) lies wholly in solid cells (so nothing of the ground is drawn there).
func _tile_solid(x: int, y: int) -> bool:
	var key := Vector2i(x, y)
	if _solid_tiles.has(key):
		return _solid_tiles[key]
	var solid := false
	if not map.arena and not map.open_cells.is_empty():
		solid = true
		var tile := int(CELL)
		for corner in [Vector2i(0, 0), Vector2i(tile - 1, 0), Vector2i(0, tile - 1), Vector2i(tile - 1, tile - 1)]:
			if map.is_open(Vector2i(x * tile, y * tile) + corner):
				solid = false
				break
	_solid_tiles[key] = solid
	return solid


## The mass of every solid cell on screen, and the shadow the barrier casts on the road beside it.
func _draw_barrier_mass(canvas: CanvasItem, tl: Vector2, br: Vector2) -> void:
	if map.open_cells.is_empty():
		return
	var cpx := float(map.cell_px)
	var half := Vector2(map.half_px, map.half_px)
	var last := Vector2i(region.cells - 1, region.cells - 1)
	var l0 := Vector2i(((tl + half) / cpx).floor()).clamp(Vector2i.ZERO, last)
	var l1 := Vector2i(((br + half) / cpx).floor()).clamp(Vector2i.ZERO, last)
	var kind := barrier_kind()
	var base := _barrier_color().darkened(BARRIER_DARK).lerp(c(&"void"), 0.35)
	var shade := Color(c(&"ink"), 0.55)
	var clear := Color(shade, 0.0)
	for y in range(l0.y, l1.y + 1):
		for x in range(l0.x, l1.x + 1):
			var cell := Vector2i(x, y)
			if _cell_open(cell):
				continue
			var a := at(Vector2(-map.half_px + x * map.cell_px, -map.half_px + y * map.cell_px))
			var rect := Rect2(a, Vector2(cpx, cpx * ArenaView.Y_SCALE))
			canvas.draw_rect(rect, base)
			var blobs: PackedFloat32Array = _barrier_blobs.get(cell, PackedFloat32Array())
			if blobs.is_empty():
				blobs = _blobs_of(cell)
				_barrier_blobs[cell] = blobs
			for i in range(0, blobs.size(), 4):
				var at_s := a + Vector2(blobs[i] * cpx, blobs[i + 1] * cpx * ArenaView.Y_SCALE)
				var r := blobs[i + 2]
				if at_s.x < -r or at_s.x > seen.x + r or at_s.y < -r - 120.0 or at_s.y > seen.y + r + 60.0:
					continue
				_barrier_blob(canvas, kind, at_s, r, blobs[i + 3], i / 4)
			# The shadow on the road side of each edge toward an open cell.
			for d in _SIDES:
				if not _cell_open(cell + d):
					continue
				var reach := Vector2(d) * BARRIER_SHADE_PX
				reach.y *= ArenaView.Y_SCALE
				var p0 := a
				var p1 := a
				match d:
					Vector2i(0, -1):
						p1 = a + Vector2(rect.size.x, 0)
					Vector2i(0, 1):
						p0 = a + Vector2(0, rect.size.y)
						p1 = rect.end
					Vector2i(-1, 0):
						p1 = a + Vector2(0, rect.size.y)
					_:
						p0 = a + Vector2(rect.size.x, 0)
						p1 = rect.end
				canvas.draw_polygon(PackedVector2Array([p0, p1, p1 + reach, p0 + reach]), PackedColorArray([shade, shade, clear, clear]))


## A cell's blobs: [x, y (0 to 1 over the cell), radius px, shade -1 to 1] each, from the cell's own number.
func _blobs_of(cell: Vector2i) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in BARRIER_BLOBS:
		var k := cell.x * 131 + cell.y * 197 + i * 17
		out.append(_unit(k, 41))
		out.append(_unit(k, 42))
		out.append(70.0 + 90.0 * _unit(k, 43))
		out.append(_unit(k, 44) * 2.0 - 1.0)
	return out


## One piece of the mass: a canopy, a swell of dark water or a boulder, by the barrier's kind.
func _barrier_blob(canvas: CanvasItem, kind: StringName, s: Vector2, r: float, shade: float, i: int) -> void:
	var col := _barrier_color().darkened(BARRIER_DARK).lerp(c(&"void"), 0.35)
	col = col.lightened(shade * 0.03) if shade > 0.0 else col.darkened(-shade * 0.22)
	match kind:
		&"water":
			# A slow ripple: a pale arc over a dark swell.
			canvas.draw_set_transform(s, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			canvas.draw_circle(Vector2.ZERO, r * 0.55, Color(col, 0.55))
			canvas.draw_arc(Vector2.ZERO, r * 0.7, 0.4, 2.6, 10, Color(c(&"water").lightened(0.15), 0.1 + 0.05 * shade + 0.04 * sin(tick_now * 0.03 + i)), 3.0)
			canvas.draw_set_transform(Vector2.ZERO)
		&"rock":
			_poly(canvas, [s + Vector2(-r * 0.8, 0), s + Vector2(-r * 0.3, -r * 0.55), s + Vector2(r * 0.4, -r * 0.5), s + Vector2(r * 0.85, 0.0),
				s + Vector2(r * 0.2, r * 0.3)], col, false)
			_poly(canvas, [s + Vector2(-r * 0.3, -r * 0.55), s + Vector2(r * 0.4, -r * 0.5), s + Vector2(r * 0.1, -r * 0.2)], col.lightened(0.07), false)
		_:
			canvas.draw_set_transform(s, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			canvas.draw_circle(Vector2.ZERO, r * 0.8, col)
			canvas.draw_circle(Vector2(-r * 0.25, -r * 0.3), r * 0.45, col.lightened(0.035))
			canvas.draw_set_transform(Vector2.ZERO)


## One run of solid cells (a `wild` obstacle): its edge pieces along every side that touches open ground.
func _draw_wild(canvas: CanvasItem, o: Dictionary) -> void:
	var r: Rect2i = o.rect
	var a := at(Vector2(r.position))
	if a.x > seen.x + MARGIN + BARRIER_REACH or a.x + r.size.x < -MARGIN - BARRIER_REACH \
			or a.y > seen.y + MARGIN + BARRIER_REACH or a.y + r.size.y * ArenaView.Y_SCALE < -MARGIN - BARRIER_REACH:
		return
	var key := r.position
	if not _barrier_pieces.has(key):
		_barrier_pieces[key] = _pieces_of(r)
	var kind := barrier_kind()
	for piece in _barrier_pieces[key]:
		var s := at(piece[0])
		if _vis(s, 160.0):
			_draw_barrier_piece(canvas, kind, s, piece[1], piece[2])


## The edge pieces of a run: [world px, size 0.7 to 1.3, number] along each cell side that borders open ground, by y.
func _pieces_of(r: Rect2i) -> Array:
	var out := []
	var cpx := map.cell_px
	var cx0 := (r.position.x + map.half_px) / cpx
	var cy := (r.position.y + map.half_px) / cpx
	for i in r.size.x / cpx:
		var cell := Vector2i(cx0 + i, cy)
		var org := Vector2(r.position.x + i * cpx, r.position.y)
		for d in _SIDES:
			if not _cell_open(cell + d):
				continue
			var along := 0.0
			var n := 0
			while along < cpx:
				var k := cell.x * 311 + cell.y * 577 + d.x * 31 + d.y * 17 + n * 13
				var inset := BARRIER_INSET.x + (BARRIER_INSET.y - BARRIER_INSET.x) * _unit(k, 51)
				var pos := org
				match d:
					Vector2i(0, -1):
						pos += Vector2(along, inset)
					Vector2i(0, 1):
						pos += Vector2(along, cpx - inset)
					Vector2i(-1, 0):
						pos += Vector2(inset, along)
					_:
						pos += Vector2(cpx - inset, along)
				out.append([pos, 0.7 + 0.6 * _unit(k, 52), k])
				along += BARRIER_STEP * (0.7 + 0.6 * _unit(k, 53))
				n += 1
	out.sort_custom(func(p, q): return p[0].y < q[0].y)
	return out


func _draw_barrier_piece(canvas: CanvasItem, kind: StringName, s: Vector2, size: float, k: int) -> void:
	var base := _barrier_color()
	match kind:
		&"water":
			# Reeds standing out of dark water, a pale shore line at their feet.
			canvas.draw_set_transform(s, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			canvas.draw_circle(Vector2.ZERO, 46.0 * size, Color(c(&"water").darkened(0.5), 0.75))
			canvas.draw_arc(Vector2.ZERO, 46.0 * size, 0.2, 2.9, 8, Color(c(&"water").lightened(0.3), 0.35), 3.0)
			canvas.draw_set_transform(Vector2.ZERO)
			for j in 5:
				var bx := (j - 2) * 11.0 * size + (_unit(k, 60 + j) - 0.5) * 8.0
				var tall := (62.0 + 44.0 * _unit(k, 70 + j)) * size
				var sway := sin(tick_now * 0.035 + k * 0.7 + j) * 5.0
				var root := s + Vector2(bx, -float((j * 3) % 7))
				_poly(canvas, [root + Vector2(-3, 0), root + Vector2(3, 0), root + Vector2(sway, -tall)], c(&"reeds").darkened(0.35 + 0.08 * (j % 3)), false)
				if j % 2 == 0:
					_ellipse(canvas, root + Vector2(sway, -tall + 6.0), 3.0, 9.0, c(&"hide_dark"), false)
		&"rock":
			# A cliff face: a tall dark front, a lit top and a cracked edge.
			var w := (46.0 + 30.0 * _unit(k, 61)) * size
			var h := (80.0 + 90.0 * _unit(k, 62)) * size
			var front := base.darkened(0.55)
			var lean := (_unit(k, 63) - 0.5) * 24.0
			_poly(canvas, [s + Vector2(-w, 0), s + Vector2(w, 0), s + Vector2(w * 0.7 + lean, -h), s + Vector2(-w * 0.2 + lean, -h - 12.0),
				s + Vector2(-w * 0.8, -h * 0.7)], front, false)
			_poly(canvas, [s + Vector2(-w * 0.2 + lean, -h - 12.0), s + Vector2(w * 0.7 + lean, -h), s + Vector2(w * 0.4 + lean, -h + 18.0),
				s + Vector2(-w * 0.4 + lean, -h + 10.0)], base.lightened(0.05), false)
			canvas.draw_line(s + Vector2(-w * 0.3, -h * 0.2), s + Vector2(w * 0.1 + lean * 0.4, -h * 0.75), c(&"ink"), 2.0)
			canvas.draw_line(s + Vector2(-w, 0), s + Vector2(-w * 0.8, -h * 0.7), c(&"ink"), 2.0)
		_:
			# A tree: a dark trunk and a ragged canopy in three lobes, its lit side toward the light.
			var h := (118.0 + 70.0 * _unit(k, 61)) * size
			var bark := c(&"wood_dark").darkened(0.35)
			var leaf := base.darkened(0.62)
			var sway := sin(tick_now * 0.02 + k * 0.9) * 2.0
			_shadow(canvas, s, 26.0 * size, 40.0 * size)
			canvas.draw_line(s, s + Vector2(sway * 0.3, -h * 0.55), bark, 7.0 * size)
			for j in 3:
				var cx := (j - 1) * 24.0 * size + sway
				var cy := -h * (0.62 + 0.14 * (j % 2))
				_ellipse(canvas, s + Vector2(cx, cy), 34.0 * size, 38.0 * size, leaf.lightened(0.04 * j), true)
			_ellipse(canvas, s + Vector2(-10.0 * size + sway, -h * 0.82), 20.0 * size, 22.0 * size, leaf.lightened(0.14), false)


# --- Props, in depth order ---

func props() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for o in map.obstacles:
		var r: Rect2i = o.rect
		out.append({"y": r.end.y * CombatSim.UNITS_PER_PX, "draw": func(canvas): _draw_obstacle(canvas, o)})
	for d in map.decor:
		var pos: Vector2i = d.pos
		# The castle gate's wall stands at the land's south edge, behind a player at the arch.
		var foot_y: int = map.half_px - 20 if d.kind == &"castle_gate" else pos.y + 20
		out.append({"y": foot_y * CombatSim.UNITS_PER_PX, "draw": func(canvas): _draw_decor(canvas, d)})
	for d in wayside():
		var pos: Vector2i = d.pos
		out.append({"y": (pos.y + 20) * CombatSim.UNITS_PER_PX, "draw": func(canvas): _draw_decor(canvas, d)})
	for k in map.camps.size():
		var camp: Dictionary = map.camps[k]
		var chest: Vector2i = camp.chest
		out.append({"y": (chest.y + 14) * CombatSim.UNITS_PER_PX, "draw": func(canvas): _draw_chest(canvas, k)})
	for i in map.braziers.size():
		var spot: Vector2i = map.braziers[i]
		out.append({"y": (spot.y + 20) * CombatSim.UNITS_PER_PX, "draw": func(canvas): _draw_brazier(canvas, i)})
	for k in map.camps.size():
		if map.camps[k].has("boss"):
			out.append({"y": 1 << 29, "draw": func(canvas): _draw_yard_air(canvas, k)})
	for b in map.flames.size():
		var spot: Vector2i = map.flames[b]
		out.append({"y": (spot.y + 20) * CombatSim.UNITS_PER_PX, "draw": func(canvas): _draw_boss_flame(canvas, b)})
	if map.arena:
		out.append({"y": (map.gate.y + 10) * CombatSim.UNITS_PER_PX, "draw": func(canvas): _draw_arena_portal(canvas)})
	if not map.patrols.is_empty():
		out.append({"y": 1 << 29, "draw": func(canvas): _draw_patrols(canvas)})
	if map.region.god is UlgrimGod:
		out.append_array(TrollView.god_props(self, map.region.god))
	var marks := [[&"mast", map.mast], [&"spring", map.spring], [&"crypt", map.crypt_gate], [&"gate", map.region_gate],
		[&"hoard", map.hoard_gate]]
	if map.arena:
		marks = []
	for m in marks:
		var pos: Vector2i = m[1]
		var kind: StringName = m[0]
		out.append({"y": (pos.y + 30) * CombatSim.UNITS_PER_PX, "draw": func(canvas): _draw_landmark(canvas, kind, pos)})
	if map.arena:
		out.append_array(_midden_edge())
		out.append_array(_midden_set())
	else:
		out.append_array(_wild_set())
	if alive != null:
		out.append_array(alive.props(self))
		out.append({"y": 1 << 30, "draw": func(canvas): alive.draw_air(canvas, self)})
	return out


func _poly(canvas: CanvasItem, pts: Array, fill: Color, line := true) -> void:
	var packed := PackedVector2Array(pts)
	canvas.draw_colored_polygon(packed, fill)
	if line:
		var closed := packed.duplicate()
		closed.append(packed[0])
		canvas.draw_polyline(closed, c(&"ink"), OUTLINE)


func _ellipse(canvas: CanvasItem, center: Vector2, rx: float, ry: float, fill: Color, line := true) -> void:
	var pts: Array = []
	for i in 10:
		var a := TAU * i / 10.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	_poly(canvas, pts, fill, line)


## A box seen from the front and above: `base` is the middle of its footprint's front edge.
func _box(canvas: CanvasItem, base: Vector2, w: float, h: float, d: float, front: Color, top: Color) -> void:
	_poly(canvas, [base + Vector2(-w / 2, 0), base + Vector2(w / 2, 0), base + Vector2(w / 2, -h), base + Vector2(-w / 2, -h)], front)
	Depth.shade_face(canvas, style, Rect2(base + Vector2(-w / 2, -h), Vector2(w, h)))
	_poly(canvas, [base + Vector2(-w / 2, -h), base + Vector2(w / 2, -h), base + Vector2(w / 2 - d / 2, -h - d), base + Vector2(-w / 2 + d / 2, -h - d)], top)


## A prop's soft cast shadow along the world's one light (depth pass
## 2026-11-07): `rx` is its half width, `height` how tall it stands (by default
## about as tall as it is wide).
func _shadow(canvas: CanvasItem, s: Vector2, rx: float, height := -1.0) -> void:
	Depth.cast(canvas, style, s, rx * 0.8, height if height >= 0.0 else rx * PROP_SHADOW_HEIGHT)


func _draw_obstacle(canvas: CanvasItem, o: Dictionary) -> void:
	if o.kind == &"wild":
		_draw_wild(canvas, o)
		return
	var r: Rect2i = o.rect
	var a := at(Vector2(r.position))
	var z := at(Vector2(r.end))
	if not _vis(a, 200.0) and not _vis(z, 200.0):
		return
	var kind: StringName = o.kind
	match kind:
		&"reeds":
			var n := maxi(int((z.x - a.x) / 9.0), 3)
			for i in n:
				var x := a.x + (z.x - a.x) * (float(i) + 0.5) / n
				var base := Vector2(x, lerpf(a.y, z.y, 0.35 + 0.6 * float((i * 7) % 5) / 5.0))
				var sway := sin(tick_now * 0.04 + i * 1.3) * 5.0
				var tall := 46.0 + float((i * 13) % 9) * 3.0
				_poly(canvas, [base + Vector2(-4, 0), base + Vector2(4, 0), base + Vector2(sway, -tall)], c(&"reeds").darkened(0.15 + 0.05 * (i % 3)))
				if i % 4 == 0:
					_ellipse(canvas, base + Vector2(sway, -tall + 4.0), 3.0, 8.0, c(&"hide_dark"), false)
		&"wagon":
			var mid := Vector2((a.x + z.x) / 2.0, z.y)
			var w := z.x - a.x
			_shadow(canvas, mid, w * 0.55)
			_box(canvas, mid, w, 34.0, (z.y - a.y) * 0.8, c(&"wood"), c(&"wood_dark"))
			for sx in [-0.3, 0.3]:
				_ellipse(canvas, mid + Vector2(w * sx, -4.0), 14.0, 15.0, c(&"wood_dark"))
				canvas.draw_line(mid + Vector2(w * sx, -4.0), mid + Vector2(w * sx + 9.0, -14.0), c(&"ink"), 2.0)
			_poly(canvas, [mid + Vector2(-w * 0.45, -36), mid + Vector2(-w * 0.1, -58), mid + Vector2(w * 0.3, -40)], c(&"hide"))
		&"post":
			var mid := Vector2((a.x + z.x) / 2.0, z.y)
			_shadow(canvas, mid, 30.0)
			_box(canvas, mid, 34.0, 54.0, 12.0, c(&"wood_dark"), c(&"wood"))
			canvas.draw_line(mid + Vector2(-17, -34), mid + Vector2(17, -22), c(&"iron"), 3.0)
			canvas.draw_line(mid + Vector2(-17, -22), mid + Vector2(17, -34), c(&"iron"), 3.0)
		&"crates":
			var w := z.x - a.x
			var cols := maxi(int(w / 52.0), 1)
			for i in cols:
				var x := a.x + (i + 0.5) * w / cols
				var stack := 1 + (i * 5 + int(r.position.x)) % 3
				for j in stack:
					var base := Vector2(x + (j % 2) * 4.0, z.y - j * 30.0)
					_box(canvas, base, 46.0, 30.0, 14.0, c(&"wood").darkened(0.05 * ((i + j) % 3)), c(&"wood").lightened(0.1))
					canvas.draw_line(base + Vector2(-23, -30), base + Vector2(23, 0), c(&"wood_dark"), 2.0)
		_:
			var mid := Vector2((a.x + z.x) / 2.0, z.y)
			var w := z.x - a.x
			_shadow(canvas, mid, w * 0.55)
			_poly(canvas, [mid + Vector2(-w / 2, -22), mid + Vector2(-w * 0.3, 0), mid + Vector2(w * 0.3, 0), mid + Vector2(w / 2, -26)], c(&"wood_dark"))
			_poly(canvas, [mid + Vector2(-w / 2, -22), mid + Vector2(w / 2, -26), mid + Vector2(w * 0.3, -32), mid + Vector2(-w * 0.3, -30)], c(&"wood"))


func _draw_decor(canvas: CanvasItem, d: Dictionary) -> void:
	var pos: Vector2i = d.pos
	var s := at(Vector2(pos))
	if not _vis(s, 160.0):
		return
	var seed_v: int = d.seed
	var kind: StringName = d.kind
	match kind:
		&"reed":
			for i in 3:
				var sway := sin(tick_now * 0.05 + seed_v + i) * 4.0
				_poly(canvas, [s + Vector2(i * 6.0 - 9.0, 0), s + Vector2(i * 6.0 - 5.0, 0), s + Vector2(i * 6.0 - 7.0 + sway, -26.0 - i * 4.0)], c(&"reeds").darkened(0.1 + 0.08 * i), false)
		&"tuft":
			for i in 3:
				_poly(canvas, [s + Vector2(i * 5.0 - 7.0, 0), s + Vector2(i * 5.0 - 3.0, 0), s + Vector2(i * 5.0 - 5.0 + (i - 1) * 3.0, -11.0)], c(&"moss").lightened(0.15), false)
		&"puddle":
			_ellipse(canvas, s, 16.0, 6.0, c(&"water").lightened(0.1), false)
		&"stone":
			_poly(canvas, [s + Vector2(-9, 0), s + Vector2(-6, -9), s + Vector2(4, -11), s + Vector2(10, 0)], c(&"rocks"))
		&"junk":
			_poly(canvas, [s + Vector2(-8, 0), s + Vector2(-5, -8), s + Vector2(6, -6), s + Vector2(9, 0)], c(&"iron") if seed_v % 2 == 0 else c(&"rust"))
		&"tent":
			_shadow(canvas, s, 54.0)
			_poly(canvas, [s + Vector2(-50, 0), s + Vector2(50, 0), s + Vector2(0, -72)], c(&"hide"))
			_poly(canvas, [s + Vector2(-18, 0), s + Vector2(18, 0), s + Vector2(0, -34)], c(&"ink"), false)
			_poly(canvas, [s + Vector2(8, -30), s + Vector2(30, -14), s + Vector2(14, -8)], c(&"pennant_b"))
			canvas.draw_line(s + Vector2(0, -72), s + Vector2(0, -88), c(&"wood_dark"), 3.0)
			_flag(canvas, s + Vector2(0, -88), seed_v, c(&"pennant_a"))
		&"fire":
			_fire(canvas, s, seed_v)
		&"cauldron":
			_shadow(canvas, s, 34.0)
			_fire(canvas, s + Vector2(0, 14), seed_v, 0.5)
			TerrainArt.draw_prop(canvas, "prop_camp_cauldron", s, Color.WHITE, Vector2.ONE, false)
			_ellipse(canvas, s + Vector2(0, -34), 19.0, 7.0, c(&"goblin").darkened(0.2))
			var b := (tick_now + seed_v) % 50
			_ellipse(canvas, s + Vector2(-8 + b * 0.3, -40 - b * 0.12), 4.0, 3.0, Color(c(&"goblin").lightened(0.3), 1.0 - b / 50.0), false)
		&"rack":
			_shadow(canvas, s, 40.0)
			canvas.draw_line(s + Vector2(-34, 0), s + Vector2(-34, -44), c(&"wood_dark"), 4.0)
			canvas.draw_line(s + Vector2(34, 0), s + Vector2(34, -44), c(&"wood_dark"), 4.0)
			canvas.draw_line(s + Vector2(-38, -42), s + Vector2(38, -42), c(&"wood"), 5.0)
			for i in 4:
				_ellipse(canvas, s + Vector2(-24 + i * 16.0, -28 + sin(tick_now * 0.05 + i) * 1.5), 5.0, 9.0, c(&"goblin").lightened(0.1))
		&"barrel":
			_shadow(canvas, s, 30.0)
			TerrainArt.draw_prop(canvas, "prop_camp_barrel", s + Vector2(0, 6), Color.WHITE, Vector2.ONE, false)
			var roll := (tick_now / 14 + seed_v) % 6
			for i in 2:
				_box(canvas, s + Vector2(-6 + i * 14.0, -34), 9.0, 9.0, 3.0, c(&"bone"), c(&"bone").lightened(0.1))
				canvas.draw_circle(s + Vector2(-6 + i * 14.0, -38), 1.5 + (1.0 if roll == i else 0.0), c(&"ink"))
			_poly(canvas, [s + Vector2(-34, -2), s + Vector2(-26, -2), s + Vector2(-30, -20)], c(&"pennant_b"), false)
		&"anvil":
			_shadow(canvas, s, 30.0)
			TerrainArt.draw_prop(canvas, "prop_camp_anvil", s + Vector2(0, 4), Color.WHITE, Vector2.ONE, false)
			if (tick_now / 7 + seed_v) % 5 == 0:
				for i in 4:
					canvas.draw_line(s + Vector2(0, -24), s + Vector2((i - 1.5) * 9.0, -40 - i % 2 * 6.0), c(&"fire"), 2.0)
		&"bomb_crate":
			_shadow(canvas, s, 34.0)
			TerrainArt.draw_prop(canvas, "prop_camp_bomb_crate", s, Color.WHITE, Vector2.ONE, false)
			for i in 3:
				_ellipse(canvas, s + Vector2(-14 + i * 14.0, -38), 8.0, 8.0, c(&"iron").darkened(0.3))
				canvas.draw_line(s + Vector2(-14 + i * 14.0, -46), s + Vector2(-12 + i * 14.0, -54), c(&"hide"), 2.0)
			if seed_v % 2 == 0:
				var spark := (tick_now / 4) % 3
				canvas.draw_circle(s + Vector2(-12, -55 - spark), 2.5, c(&"fire"))
		&"pen":
			for i in 14:
				var a := TAU * i / 14.0
				var p := s + Vector2(cos(a) * 120.0, sin(a) * 120.0 * ArenaView.Y_SCALE)
				if i == 3:
					continue
				canvas.draw_line(p, p + Vector2(0, -28), c(&"bone").darkened(0.2), 5.0)
				canvas.draw_line(p, p + Vector2(0, -28), c(&"ink"), 1.0)
				if i < 13:
					var q := s + Vector2(cos(TAU * (i + 1) / 14.0) * 120.0, sin(TAU * (i + 1) / 14.0) * 120.0 * ArenaView.Y_SCALE)
					canvas.draw_line(p + Vector2(0, -18), q + Vector2(0, -18), c(&"wood"), 3.0)
		&"shrine_goblin", &"shrine_skeleton", &"shrine_orc", &"shrine_troll", &"shrine_demon", &"shrine_dragonkin":
			_draw_shrine(canvas, kind, s)
		&"egg_clutch", &"scale_pile", &"rune_stone", &"ice_spire":
			DragonkinPainter.decor(self, canvas, kind, s, seed_v)
		&"brimstone_vent", &"contract_pillar", &"soul_cauldron":
			EmberPainter.decor(self, canvas, kind, s, seed_v)
		&"banner":
			canvas.draw_line(s, s + Vector2(0, -92), c(&"wood_dark"), 4.0)
			_flag(canvas, s + Vector2(0, -92), seed_v, c(&"pennant_a") if seed_v % 2 == 0 else c(&"pennant_b"))
		&"hard_banner":
			# A hard camp's red banner (open-world.md section 4): a tall pole, a long dark red cloth with a skull.
			_shadow(canvas, s, 20.0)
			canvas.draw_line(s, s + Vector2(0, -190), c(&"wood_dark"), 5.0)
			var sway := sin(tick_now * 0.06 + seed_v) * 3.0
			_poly(canvas, [s + Vector2(2, -186), s + Vector2(40, -184 + sway), s + Vector2(38, -120 + sway), s + Vector2(21, -132), s + Vector2(2, -118)], Color(0.62, 0.08, 0.08))
			_ellipse(canvas, s + Vector2(21, -164 + sway * 0.5), 7.0, 8.0, c(&"bone"))
			_ellipse(canvas, s + Vector2(0, -192), 5.0, 5.0, c(&"bone"))
		&"castle_gate":
			_draw_castle_gate(canvas)
		&"board":
			_shadow(canvas, s, 32.0)
			canvas.draw_line(s + Vector2(-22, 0), s + Vector2(-22, -58), c(&"wood_dark"), 4.0)
			canvas.draw_line(s + Vector2(22, 0), s + Vector2(22, -58), c(&"wood_dark"), 4.0)
			_poly(canvas, [s + Vector2(-34, -62), s + Vector2(34, -62), s + Vector2(34, -26), s + Vector2(-34, -26)], c(&"wood"))
			for i in 4:
				_poly(canvas, [s + Vector2(-28 + i * 16.0, -56 + (i % 2) * 14.0), s + Vector2(-18 + i * 16.0, -56 + (i % 2) * 14.0),
					s + Vector2(-18 + i * 16.0, -44 + (i % 2) * 14.0), s + Vector2(-28 + i * 16.0, -44 + (i % 2) * 14.0)], c(&"bone"), false)
		&"quartermaster":
			_shadow(canvas, s, 46.0)
			canvas.draw_line(s + Vector2(-40, -8), s + Vector2(-40, -118), c(&"wood_dark"), 4.0)
			canvas.draw_line(s + Vector2(40, -8), s + Vector2(40, -118), c(&"wood_dark"), 4.0)
			# The Quartermaster: a human behind the counter, not a goblin, as a
			# low-poly figure that glances at the player now and then, not the whole time
			# (depth pass 2026-11-07; 2026-11-08).
			var toward := NpcMotion.idle_facing(&"quartermaster", tick_now)
			if view and view.sim and not view.sim.fighters.is_empty():
				var me: Vector2 = view.to_screen(view.sim.fighters[0].pos)
				if NpcMotion.glancing(&"quartermaster", tick_now, s.distance_to(me)):
					toward = NpcMotion.facing_index(s, me)
			figures.draw(canvas, &"quartermaster", s - Vector2(0, 12), toward, 0.0, tick_now)
			_box(canvas, s + Vector2(0, 4), 70.0, 28.0, 18.0, c(&"wood"), c(&"wood").lightened(0.1))
			for i in 3:
				_ellipse(canvas, s + Vector2(-20 + i * 20.0, -34), 7.0, 9.0, [c(&"flame_red"), c(&"flame_blue"), c(&"gold")][i])
			_poly(canvas, [s + Vector2(-48, -122), s + Vector2(48, -122), s + Vector2(40, -104), s + Vector2(-40, -104)], c(&"pennant_a"))
		&"sign":
			canvas.draw_line(s, s + Vector2(0, -66), c(&"wood_dark"), 5.0)
			_poly(canvas, [s + Vector2(-34, -70), s + Vector2(30, -70), s + Vector2(40, -60), s + Vector2(30, -50), s + Vector2(-34, -50)], c(&"wood"))
			_ellipse(canvas, s + Vector2(-4, -60), 5.0, 5.0, c(&"fire"), false)
			_glow(canvas, s + Vector2(-4, -60), 60.0, 0.22)
		&"cart":
			_shadow(canvas, s, 40.0)
			_box(canvas, s, 64.0, 26.0, 18.0, c(&"wood"), c(&"wood_dark"))
			_ellipse(canvas, s + Vector2(-20, -2), 12.0, 12.0, c(&"wood_dark"))
			_ellipse(canvas, s + Vector2(20, -2), 12.0, 12.0, c(&"wood_dark"))
			if seed_v % 3 == 0:
				_poly(canvas, [s + Vector2(-30, -26), s + Vector2(0, -50), s + Vector2(30, -26)], c(&"hide"))
		_:
			BarrowPainter.decor(self, canvas, kind, s, seed_v)


## The castle gate in the land's south barrier: a gatehouse across the trunk's first cell (curtain wall, two towers, an arch
## with its portcullis raised, torches and the Kingdom's banners), the way home. Interact at the arch (world.gd).
const GATE_WALL_HEIGHT := 92.0
const GATE_TOWER_HEIGHT := 190.0
const GATE_PASSAGE := 120.0
const GATE_TOWER_WIDTH := 70.0


func _draw_castle_gate(canvas: CanvasItem) -> void:
	var half_w := float(map.cell_px) / 2.0
	var foot := at(Vector2(map.gate.x, map.half_px - 24))
	if not _vis(foot, half_w + 240.0):
		return
	var stone := style.keep_stone
	var light := style.keep_light
	var dark := style.keep_dark
	for side in [-1.0, 1.0]:
		# The curtain wall from the passage to the tower, a lit top and merlons.
		var x0: float = foot.x + side * GATE_PASSAGE
		var x1: float = foot.x + side * (half_w - GATE_TOWER_WIDTH * 0.5)
		var rect := Rect2(minf(x0, x1), foot.y - GATE_WALL_HEIGHT, absf(x1 - x0), GATE_WALL_HEIGHT)
		canvas.draw_rect(rect, stone)
		canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 10.0)), light)
		canvas.draw_rect(rect, c(&"ink"), false, OUTLINE)
		var mx := rect.position.x + 6.0
		while mx < rect.end.x - 14.0:
			canvas.draw_rect(Rect2(mx, rect.position.y - 14.0, 16.0, 14.0), stone)
			canvas.draw_rect(Rect2(mx, rect.position.y - 14.0, 16.0, 14.0), c(&"ink"), false, 1.5)
			mx += 30.0
		# Block lines on the wall's face.
		var row := 0
		var ly := rect.position.y + 22.0
		while ly < rect.end.y - 4.0:
			canvas.draw_line(Vector2(rect.position.x, ly), Vector2(rect.end.x, ly), Color(dark, 0.7), 1.5)
			var bx := rect.position.x + 14.0 + (row % 2) * 20.0
			while bx < rect.end.x:
				canvas.draw_line(Vector2(bx, ly), Vector2(bx, ly + 20.0), Color(dark, 0.6), 1.5)
				bx += 40.0
			ly += 20.0
			row += 1
		# The tower at the cell's end.
		var tower := Rect2(foot.x + side * half_w - GATE_TOWER_WIDTH * 0.5, foot.y - GATE_TOWER_HEIGHT, GATE_TOWER_WIDTH, GATE_TOWER_HEIGHT)
		canvas.draw_rect(tower, light.darkened(0.08))
		canvas.draw_rect(Rect2(tower.position, Vector2(tower.size.x * 0.4, tower.size.y)), light.lightened(0.06))
		canvas.draw_rect(tower, c(&"ink"), false, OUTLINE)
		canvas.draw_rect(Rect2(tower.position.x - 6.0, tower.position.y - 12.0, tower.size.x + 12.0, 18.0), stone)
		canvas.draw_rect(Rect2(tower.position.x - 6.0, tower.position.y - 12.0, tower.size.x + 12.0, 18.0), c(&"ink"), false, OUTLINE)
		canvas.draw_rect(Rect2(tower.get_center().x - 5.0, tower.position.y + 40.0, 10.0, 26.0), c(&"ink"))
		# The Kingdom's banner hung from the tower.
		var top := Vector2(foot.x + side * (half_w - GATE_TOWER_WIDTH * 0.5 - 38.0), foot.y - GATE_WALL_HEIGHT - 60.0)
		_gate_banner(canvas, top)
	# The passage: a dark arch, the portcullis raised into it, the keystone.
	var arch := Rect2(foot.x - GATE_PASSAGE, foot.y - GATE_WALL_HEIGHT - 16.0, GATE_PASSAGE * 2.0, GATE_WALL_HEIGHT + 16.0)
	canvas.draw_rect(arch, stone)
	canvas.draw_rect(Rect2(arch.position, Vector2(arch.size.x, 10.0)), light)
	var pts := PackedVector2Array([Vector2(foot.x - GATE_PASSAGE + 14.0, foot.y)])
	for k in 9:
		var ang := PI + PI * k / 8.0
		pts.append(Vector2(foot.x + cos(ang) * (GATE_PASSAGE - 14.0), foot.y - GATE_WALL_HEIGHT * 0.55 + sin(ang) * GATE_WALL_HEIGHT * 0.5))
	pts.append(Vector2(foot.x + GATE_PASSAGE - 14.0, foot.y))
	canvas.draw_colored_polygon(pts, Color(c(&"ink"), 0.92))
	canvas.draw_polyline(pts, light.lightened(0.12), 4.0)
	TerrainArt.draw_portcullis(canvas, Rect2(foot.x - GATE_PASSAGE + 20.0, foot.y - GATE_WALL_HEIGHT * 1.05, GATE_PASSAGE * 2.0 - 40.0, 34.0), style.iron)
	canvas.draw_rect(arch, c(&"ink"), false, OUTLINE)
	var pulse := 0.5 + 0.5 * sin(tick_now * 0.08)
	_glow(canvas, foot + Vector2(0, -GATE_WALL_HEIGHT * 0.4), 90.0, 0.1 + 0.04 * pulse, Color(style.grace, 1.0))
	for side in [-1.0, 1.0]:
		_fire(canvas, foot + Vector2(side * (GATE_PASSAGE + 26.0), -GATE_WALL_HEIGHT - 22.0), int(side * 7) + 9, 0.8)
		canvas.draw_line(foot + Vector2(side * (GATE_PASSAGE + 26.0), -GATE_WALL_HEIGHT - 20.0), foot + Vector2(side * (GATE_PASSAGE + 26.0), -GATE_WALL_HEIGHT + 24.0), style.wood, 5.0)


## A banner in the Kingdom's cloth with the gold diamond, hanging from a crossbar at `top`.
func _gate_banner(canvas: CanvasItem, top: Vector2) -> void:
	var w := 34.0
	var h := 78.0
	var sway := sin(tick_now * 0.05 + top.x * 0.01) * 2.0
	canvas.draw_line(top + Vector2(-w / 2 - 5, 0), top + Vector2(w / 2 + 5, 0), style.iron, 4.0)
	_poly(canvas, [top + Vector2(-w / 2, 0), top + Vector2(w / 2, 0), top + Vector2(w / 2 + sway, h), top + Vector2(sway, h - 12), top + Vector2(-w / 2 + sway, h)], style.banner)
	var mid := top + Vector2(sway * 0.5, h * 0.4)
	_poly(canvas, [mid + Vector2(0, -11), mid + Vector2(8, 0), mid + Vector2(0, 11), mid + Vector2(-8, 0)], style.grace, false)


## In a god's arena the way out is the portal the party came through: a standing ring of the god's light.
func _draw_arena_portal(canvas: CanvasItem) -> void:
	var s := at(Vector2(map.gate))
	if not _vis(s, 160.0):
		return
	var col: Color = c(&"gold")
	var pulse := 0.5 + 0.5 * sin(tick_now * 0.07)
	_shadow(canvas, s, 44.0, 20.0)
	canvas.draw_set_transform(s, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	canvas.draw_circle(Vector2.ZERO, 54.0, Color(col, 0.16))
	canvas.draw_arc(Vector2.ZERO, 50.0 + 3.0 * pulse, 0.0, TAU, 28, Color(col, 0.7), 4.0)
	canvas.draw_set_transform(Vector2.ZERO)
	# The ring stands up: an oval of light with a dark middle, two stone posts at its feet.
	var ring := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24.0
		ring.append(s + Vector2(cos(a) * 34.0, -62.0 + sin(a) * 62.0))
	canvas.draw_colored_polygon(ring, Color(c(&"ink"), 0.8))
	canvas.draw_colored_polygon(ring, Color(col, 0.18 + 0.12 * pulse))
	ring.append(ring[0])
	canvas.draw_polyline(ring, Color(col.lightened(0.2), 0.9), 4.0)
	for side in [-1.0, 1.0]:
		_box(canvas, s + Vector2(side * 40.0, 4.0), 16.0, 34.0, 8.0, style.keep_stone, style.keep_light)
	_glow(canvas, s + Vector2(0, -60), 130.0, 0.2 + 0.05 * pulse, col)


## A beaten boss's flame in its yard: it burns in the boss's color, a ring of light on the ground the party can step into.
func _draw_boss_flame(canvas: CanvasItem, b: int) -> void:
	var boss: StringName = region.boss_camps[b]
	if not runner.beaten.has(boss):
		return
	var s := at(Vector2(map.flames[b]))
	if not _vis(s, 160.0):
		return
	var col := _flame_color(boss)
	var pulse := 0.5 + 0.5 * sin(tick_now * 0.09 + b)
	canvas.draw_set_transform(s, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	canvas.draw_circle(Vector2.ZERO, 46.0, Color(col, 0.14))
	canvas.draw_arc(Vector2.ZERO, 40.0 + 3.0 * pulse, 0.0, TAU, 28, Color(col, 0.65), 3.0)
	canvas.draw_set_transform(Vector2.ZERO)
	_shadow(canvas, s, 22.0)
	_poly(canvas, [s + Vector2(-20, -18), s + Vector2(20, -18), s + Vector2(13, -2), s + Vector2(-13, -2)], c(&"iron"))
	for k in 4:
		var h := 34.0 + 12.0 * sin(tick_now * 0.21 + k * 1.7 + b)
		_poly(canvas, [s + Vector2((k - 1.5) * 8.0 - 7, -18), s + Vector2((k - 1.5) * 8.0 + 7, -18),
			s + Vector2((k - 1.5) * 8.0 + sin(tick_now * 0.15 + k) * 5.0, -18 - h)], col.lightened(0.2 * (k % 2)), false)
	_glow(canvas, s + Vector2(0, -34), 110.0, 0.2 + 0.06 * pulse, col)


## A god's shrine (specs/god-echoes.md step 2): the land's race's low-poly shrine (tools/lowpoly/god_shrines.py) with its
## shadow along the one light; the skeletons' candles and the demons' eye give a small light, as the camps' fires do.
## Set dressing like the rest: a region's `decor` puts it in a camp, it blocks nothing.
func _draw_shrine(canvas: CanvasItem, kind: StringName, s: Vector2) -> void:
	var key := "prop_" + String(kind)
	var tall: float = TerrainArt.PROP_ANCHORS[key].y * SHRINE_SCALE
	_shadow(canvas, s, SHRINE_SHADOW * SHRINE_SCALE, tall)
	TerrainArt.draw_prop(canvas, key, s, Color.WHITE, Vector2.ONE * SHRINE_SCALE, false)
	if kind in SHRINE_LIGHTS:
		_glow(canvas, s + SHRINE_LIGHTS[kind] * SHRINE_SCALE, SHRINE_GLOW_RADIUS, SHRINE_GLOW, SHRINE_TINTS.get(kind, c(&"fire")))


## How big a shrine is drawn (a little taller than a fighter, never a god's size), its shadow's half width and its
## small lights: where the light sits over the foot, how far it reaches and
## how strong it is.
const SHRINE_SCALE := 1.45
const SHRINE_SHADOW := 22.0
const SHRINE_LIGHTS := {&"shrine_goblin": Vector2(0, -34), &"shrine_skeleton": Vector2(0, -12), &"shrine_orc": Vector2(0, -22),
	&"shrine_troll": Vector2(0, -30), &"shrine_demon": Vector2(0, -30), &"shrine_dragonkin": Vector2(0, -38)}
## A light's own colour where it is not the camps' fire: the goblin hand's gold, the orc skull's low ember, the troll
## crystal's cyan, the dragonkin disc's sun gold.
const SHRINE_TINTS := {&"shrine_goblin": Color(1.0, 0.82, 0.3), &"shrine_orc": Color(0.9, 0.22, 0.1),
	&"shrine_troll": Color(0.35, 0.9, 1.0), &"shrine_dragonkin": Color(1.0, 0.86, 0.45)}
## Wayside shrines (specs/god-echoes.md step 3): one at the outpost, beside the square's south west and inside its carts,
## and up to this many by the roads, each this far off the road's line (the trodden strip wanders 40 px).
const WAYSIDE_ROADS := 2
const WAYSIDE_OUTPOST := Vector2i(-200, 110)
const WAYSIDE_OFFSET := 125
const WAYSIDE_ROAD_CLEAR := 95.0
const WAYSIDE_YARD_CLEAR := 170
const WAYSIDE_PLACE_CLEAR := 220


## The wayside shrines of a map, made from its seed with a generator of their own (view only: the sim's stream and the
## map's decor are untouched), each a decor piece like a camp's: the outpost's and one or two by the roads between
## camps, never in water or mud, a camp or a boss's yard, on an obstacle or on a road itself.
static func wayside_shrines(map: WorldMap) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var kind := &""
	for purpose in map.region.decor:
		for piece in map.region.decor[purpose]:
			if String(piece[0]).begins_with("shrine_"):
				kind = piece[0]
				break
		if kind != &"":
			break
	if kind == &"" or map.arena:
		return out
	out.append({"kind": kind, "pos": map.outpost + WAYSIDE_OUTPOST, "seed": 21, "camp": -1})
	var rng := DungeonRng.new(map.seed_value * 6151 + 97)
	var roads := road_segments(map)
	var want := WAYSIDE_ROADS
	var tries := 0
	while want > 0 and tries < 60 and not roads.is_empty():
		tries += 1
		var seg: Array = roads[rng.range_int(0, roads.size() - 1)]
		var line: Vector2 = seg[1] - seg[0]
		if line.length() < 700.0:
			continue
		var t := float(rng.range_int(300, 700)) / 1000.0
		var side := 1.0 if rng.chance(50) else -1.0
		var p: Vector2 = seg[0] + line * t + line.normalized().orthogonal() * side * WAYSIDE_OFFSET
		var q := Vector2i(p)
		if _wayside_ok(map, q, out):
			out.append({"kind": kind, "pos": q, "seed": 22 + out.size(), "camp": -1})
			want -= 1
	return out


static func _wayside_ok(map: WorldMap, p: Vector2i, taken: Array[Dictionary]) -> bool:
	if not map.bounds().grow(-300).has_point(p):
		return false
	if map.ground_at(p) in [&"water", &"mud"]:
		return false
	for o in map.obstacles:
		if o.rect.grow(120).has_point(p):
			return false
	for camp in map.camps:
		if Vector2(camp.center - p).length() < float(camp.radius + WAYSIDE_YARD_CLEAR):
			return false
	for q in map.places():
		if absi(q.x - p.x) < WAYSIDE_PLACE_CLEAR and absi(q.y - p.y) < WAYSIDE_PLACE_CLEAR:
			return false
	for d in taken:
		if Vector2(d.pos - p).length() < 600.0:
			return false
	for to in road_ends(map):
		if road_distance(map, to, p) < WAYSIDE_ROAD_CLEAR:
			return false
	return Vector2(p - map.outpost).length() > float(map.outpost_radius) + 60.0


## Where each trodden road ends (the camps and landmarks `_draw_paths` draws to) and how far a point is from its line.
static func road_ends(map: WorldMap) -> Array[Vector2i]:
	var out: Array[Vector2i] = [map.mast, map.crypt_gate, map.region_gate]
	for camp in map.camps:
		out.append(camp.center)
	return out


## How far `p` is from the nearest road (`to` is kept for the old call: every road counts now).
static func road_distance(map: WorldMap, _to: Vector2i, p: Vector2i) -> float:
	var best := INF
	for seg in road_segments(map):
		best = minf(best, Geometry2D.get_closest_point_to_segment(Vector2(p), seg[0], seg[1]).distance_to(Vector2(p)))
	return best


## The roads of a branching land as segments [from, to] (pixels): the trunk from the castle gate to the hub, each branch
## from the hub out to its tip, each spur from the cell it grows from. Cell middle to cell middle. None in a god's arena.
static func road_segments(map: WorldMap) -> Array:
	var out := []
	if map.arena or map.open_cells.is_empty():
		return out
	var middle := func(cell: Vector2i) -> Vector2:
		return Vector2(-map.half_px + cell.x * map.cell_px + map.cell_px / 2.0, -map.half_px + cell.y * map.cell_px + map.cell_px / 2.0)
	var prev := Vector2(map.gate)
	for cell in map.trunk:
		out.append([prev, middle.call(cell)])
		prev = middle.call(cell)
	out.append([prev, Vector2(map.hub)])
	var grown := {}
	for cell in map.trunk:
		grown[cell] = true
	for branch in map.branches:
		prev = Vector2(map.hub)
		for cell in branch:
			out.append([prev, middle.call(cell)])
			prev = middle.call(cell)
			grown[cell] = true
	for spur in map.spurs:
		var parent := Vector2.ZERO
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if grown.has(spur[0] + d):
				parent = middle.call(spur[0] + d)
				break
		prev = parent
		for cell in spur:
			out.append([prev, middle.call(cell)])
			prev = middle.call(cell)
	return out


var _wayside_cache: Array[Dictionary] = []
var _wayside_made := false


func wayside() -> Array[Dictionary]:
	if not _wayside_made:
		_wayside_made = true
		_wayside_cache = wayside_shrines(map)
	return _wayside_cache
const SHRINE_GLOW_RADIUS := 34.0
const SHRINE_GLOW := 0.1


## A flag on a pole's tip flapping in the wind.
func _flag(canvas: CanvasItem, tip: Vector2, seed_v: int, col: Color) -> void:
	var f := sin(tick_now * 0.12 + seed_v) * 5.0
	_poly(canvas, [tip, tip + Vector2(26, 4 + f), tip + Vector2(20, 12), tip + Vector2(28, 18 - f), tip + Vector2(0, 16)], col)


func _glow(canvas: CanvasItem, s: Vector2, radius: float, strength: float, tint := Color(0, 0, 0, 0)) -> void:
	var col := c(&"fire") if tint.a == 0.0 else tint
	view.note_light(canvas, s + Vector2(0, 12), radius * (0.6 + strength), col)
	var flicker := 0.85 + 0.15 * sin(tick_now * 0.3 + s.x)
	for i in 3:
		canvas.draw_circle(s, radius * (1.0 - i * 0.28), Color(col, strength * flicker * 0.4))


func _fire(canvas: CanvasItem, s: Vector2, seed_v: int, size := 1.0) -> void:
	_glow(canvas, s + Vector2(0, -8), 90.0 * size, 0.18)
	canvas.draw_line(s + Vector2(-14, 0) * size, s + Vector2(14, -4) * size, c(&"wood_dark"), 5.0)
	canvas.draw_line(s + Vector2(-14, -4) * size, s + Vector2(14, 0) * size, c(&"wood"), 5.0)
	var f := tick_now * 0.2 + seed_v
	for i in 3:
		var h := (22.0 + 6.0 * sin(f + i * 2.0)) * size * (1.0 - absf(i - 1) * 0.25)
		var x := (i - 1) * 7.0 * size
		_poly(canvas, [s + Vector2(x - 6 * size, -2), s + Vector2(x + 6 * size, -2), s + Vector2(x + sin(f + i) * 3.0, -h)],
			c(&"fire_red") if i != 1 else c(&"fire"), false)
	# Smoke: pale puffs that rise and fade.
	for i in 3:
		var t := float((tick_now + seed_v * 5 + i * 40) % 120) / 120.0
		canvas.draw_circle(s + Vector2(sin(t * 6.0 + i) * 8.0, -26.0 - t * 70.0), 4.0 + t * 7.0, Color(c(&"smoke"), 0.28 * (1.0 - t)))


func _draw_chest(canvas: CanvasItem, k: int) -> void:
	var camp: Dictionary = map.camps[k]
	var run: Dictionary = runner.camps[k]
	var s := at(Vector2(camp.chest))
	if not _vis(s, 100.0):
		return
	match run.chest:
		WorldRunner.Chest.NONE:
			# Locked in the camp: a banner of its purpose marks it from afar, the chest itself waits in the middle.
			TerrainArt.draw_chest(canvas, s, false, Color(0.62, 0.62, 0.62, 0.9))
		WorldRunner.Chest.READY:
			var pulse := 0.5 + 0.5 * sin(tick_now * 0.12)
			canvas.draw_set_transform(s + Vector2(0, 4), 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			canvas.draw_arc(Vector2.ZERO, 38.0 + 4.0 * pulse, 0.0, TAU, 28, Color(c(&"gold"), 0.4 + 0.35 * pulse), 3.0)
			canvas.draw_set_transform(Vector2.ZERO)
			TerrainArt.draw_chest(canvas, s, false)
		WorldRunner.Chest.OPENED:
			TerrainArt.draw_chest(canvas, s, true)
		_:
			TerrainArt.draw_chest(canvas, s, true, Color(0.5, 0.5, 0.5, 0.8))


func _draw_landmark(canvas: CanvasItem, kind: StringName, pos: Vector2i) -> void:
	var s := at(Vector2(pos))
	if not _vis(s, 200.0):
		return
	match kind:
		&"mast":
			_shadow(canvas, s, 44.0)
			for sx in [-1.0, 1.0]:
				canvas.draw_line(s + Vector2(sx * 26.0, 0), s + Vector2(sx * 10.0, -150), c(&"wood_dark"), 6.0)
			for i in 4:
				var y := -20.0 - i * 32.0
				var w := 24.0 - i * 4.0
				canvas.draw_line(s + Vector2(-w, y), s + Vector2(w, y - 18.0), c(&"wood"), 4.0)
				canvas.draw_line(s + Vector2(w, y), s + Vector2(-w, y - 18.0), c(&"wood"), 4.0)
			_box(canvas, s + Vector2(0, -148), 44.0, 8.0, 12.0, c(&"wood"), c(&"wood_dark"))
			_fire(canvas, s + Vector2(0, -160), 3, 1.2)
		&"spring":
			# A pond (director pass 2026-11-06): a soft dark shore, the water with a
			# lighter middle, faceted rocks round the rim (the back ones under the
			# water's edge, the front ones over it) and reeds.
			for k in 6:
				_spring_rock(canvas, s, k, true)
			_ellipse(canvas, s, 134.0, 68.0, Color(c(&"mud").darkened(0.35), 0.8), false)
			_ellipse(canvas, s, 118.0, 58.0, c(&"water"), false)
			_ellipse(canvas, s + Vector2(-10, -4), 80.0, 36.0, c(&"water").lightened(0.12 + 0.05 * sin(tick_now * 0.05)), false)
			for i in 3:
				var t := float((tick_now + i * 50) % 150) / 150.0
				_ellipse(canvas, s + Vector2((i - 1) * 40.0 + sin(t * 5.0) * 8.0, -t * 90.0), 10.0 + t * 12.0, 6.0 + t * 8.0, Color(c(&"bone"), 0.3 * (1.0 - t)), false)
			for k in 6:
				_spring_rock(canvas, s, k, false)
			for k in 3:
				TerrainArt.draw_prop(canvas, "prop_weeds", s + Vector2(-150.0 + k * 14.0, 10.0 - k * 6.0), c(&"reeds"), Vector2.ONE * 2.0)
		&"crypt":
			# A mouth in a hump of faceted rock (director pass 2026-11-06: was a grey box):
			# the dark way down, the rock round it, bones and skulls on stakes.
			_shadow(canvas, s, 120.0)
			_poly(canvas, [s + Vector2(-40, 4), s + Vector2(40, 4), s + Vector2(36, -60), s + Vector2(0, -86), s + Vector2(-36, -60)], c(&"ink"))
			TerrainArt.draw_prop(canvas, "prop_cave_mouth", s + Vector2(0, 14), c(&"stone"), Vector2.ONE * 1.7)
			_poly(canvas, [s + Vector2(-32, 0), s + Vector2(32, 0), s + Vector2(32, -56), s + Vector2(0, -78), s + Vector2(-32, -56)], c(&"ink"))
			for i in 7:
				var x := -26.0 + i * 8.7
				_poly(canvas, [s + Vector2(x, -52 - sin(i * 1.7) * 6.0 - (28 - absf(x) * 0.5)), s + Vector2(x + 4, -52 - (28 - absf(x) * 0.5)),
					s + Vector2(x + 2, -42 - (28 - absf(x) * 0.5))], c(&"bone"), false)
			for sx in [-60.0, 60.0]:
				canvas.draw_line(s + Vector2(sx, -108), s + Vector2(sx, -90), c(&"bone"), 2.0)
				canvas.draw_circle(s + Vector2(sx, -86), 5.0, c(&"bone"))
			_poly(canvas, [s + Vector2(-78, -112), s + Vector2(-40, -118), s + Vector2(-60, -92)], c(&"reeds"), false)
		&"hoard":
			var open := runner.hoard_gate_open()
			_shadow(canvas, s, 110.0)
			for sx in [-1.0, 1.0]:
				_box(canvas, s + Vector2(sx * 74.0, 0), 44.0, 130.0, 20.0, c(&"midden").darkened(0.15), c(&"midden"))
				_ellipse(canvas, s + Vector2(sx * 74.0, -140), 12.0, 12.0, c(&"bone"))
			if open:
				_poly(canvas, [s + Vector2(-50, 0), s + Vector2(50, 0), s + Vector2(40, -110), s + Vector2(-40, -110)], c(&"ink"))
				_glow(canvas, s + Vector2(0, -60), 120.0, 0.3)
			else:
				for i in 5:
					_box(canvas, s + Vector2(-40 + i * 20.0, 0), 14.0, 116.0, 6.0, c(&"iron"), c(&"iron").lightened(0.1))
			_poly(canvas, [s + Vector2(-96, -128), s + Vector2(96, -128), s + Vector2(80, -150), s + Vector2(-80, -150)], c(&"gold").darkened(0.25))
		&"gate":
			# Two pairs of lashed stakes with rocks at their feet (director pass
			# 2026-11-06: was a lone flat frame), a beam over them, a smoke flag.
			_shadow(canvas, s, 110.0)
			for sx in [-1.0, 1.0]:
				TerrainArt.draw_prop(canvas, "prop_stake_post", s + Vector2(sx * 92.0, -6.0), c(&"wood_dark"), Vector2.ONE * 1.6)
				TerrainArt.draw_prop(canvas, "prop_stake_post", s + Vector2(sx * 72.0, 4.0), c(&"wood"), Vector2.ONE * 2.0)
				TerrainArt.draw_prop(canvas, "prop_boulder_1", s + Vector2(sx * 98.0, 12.0), c(&"rocks"), Vector2.ONE * 1.4)
			_poly(canvas, [s + Vector2(-90, -112), s + Vector2(90, -124), s + Vector2(90, -106), s + Vector2(-90, -96)], c(&"wood"))
			_poly(canvas, [s + Vector2(-70, -62), s + Vector2(70, -68), s + Vector2(70, -54), s + Vector2(-70, -48)], c(&"wood").darkened(0.1))
			_flag(canvas, s + Vector2(0, -124), 9, c(&"smoke").darkened(0.3))


## One of the pond's rim rocks: the back half (`back`) is drawn before the water,
## the front half after it.
func _spring_rock(canvas: CanvasItem, s: Vector2, k: int, back: bool) -> void:
	var a := (PI + TAU * (k + 0.5) / 12.0) if back else (TAU * (k + 0.5) / 12.0)
	var p := s + Vector2(cos(a) * 130.0, sin(a) * 64.0)
	var key := "prop_boulder_0" if k % 2 == 0 else "prop_boulder_1"
	TerrainArt.draw_prop(canvas, key, p, c(&"rocks").darkened(0.05 * (k % 3)), Vector2.ONE * (1.2 + 0.3 * float(k % 3)))


# --- The field bosses' yards ---

func _flame_color(boss: StringName) -> Color:
	return c({&"snaggle": &"flame_red", &"fenwick": &"flame_orange", &"gutrot": &"flame_green",
		&"mazka": &"flame_blue", &"cinderwick": &"flame_red", &"brimstone": &"flame_orange",
		&"magistrate": &"flame_green", &"axel": &"flame_blue", &"brakka": &"flame_orange", &"urzha": &"flame_blue",
		&"gorrek": &"flame_green", &"hakka": &"flame_red"}.get(boss, &"fire"))


## A brazier at the outpost: cold iron until its boss falls, then a flame in the boss's color.
func _draw_brazier(canvas: CanvasItem, i: int) -> void:
	var s := at(Vector2(map.braziers[i]))
	if not _vis(s, 120.0):
		return
	var boss: StringName = region.boss_camps[i]
	var lit := runner.beaten.has(boss)
	_shadow(canvas, s, 30.0)
	_poly(canvas, [s + Vector2(-22, -34), s + Vector2(22, -34), s + Vector2(14, -50), s + Vector2(-14, -50)], c(&"iron"))
	canvas.draw_line(s + Vector2(-10, -34), s + Vector2(-16, 0), c(&"iron").darkened(0.2), 4.0)
	canvas.draw_line(s + Vector2(10, -34), s + Vector2(16, 0), c(&"iron").darkened(0.2), 4.0)
	canvas.draw_line(s + Vector2(0, -34), s + Vector2(0, 0), c(&"iron").darkened(0.2), 4.0)
	if lit:
		var col := _flame_color(boss)
		for k in 3:
			var h := 26.0 + 8.0 * sin(tick_now * 0.2 + k * 2.0 + i)
			_poly(canvas, [s + Vector2((k - 1) * 9.0 - 7, -48), s + Vector2((k - 1) * 9.0 + 7, -48),
				s + Vector2((k - 1) * 9.0 + sin(tick_now * 0.17 + k) * 4.0, -48 - h)], col.lightened(0.25 * (k % 2)), false)
		canvas.draw_circle(s + Vector2(0, -60), 70.0, Color(col, 0.12))
	else:
		for k in 3:
			canvas.draw_circle(s + Vector2((k - 1) * 8.0, -52), 3.0, c(&"ink"))


## The floor of a yard: Fenwick's plates, Snaggle's mud, the line a charge will take.
func _draw_yards(canvas: CanvasItem) -> void:
	for k in map.camps.size():
		var camp: Dictionary = map.camps[k]
		if not camp.has("boss") or runner.camps[k].state != WorldRunner.Camp.SPAWNED:
			continue
		var s := at(Vector2(camp.center))
		if not _vis(s, 700.0):
			continue
		var field: FieldBoss = runner.camps[k].field
		if field == null:
			continue
		if EmberPainter.is_ember(field):
			EmberPainter.draw_floor(self, canvas, field, float(camp.radius))
			continue
		if field is SkrabbaFight:
			_draw_god_floor(canvas, field)
			continue
		if field is UlgrimFight:
			TrollView.floor_god(self, canvas, field)
			continue
		if field is BarrowBoss:
			BarrowPainter.ground(self, canvas, field)
			continue
		if field is MorwenFight:
			BarrowPainter.god_ground(self, canvas, field, sim)
			continue
		if field is GorthakFight:
			orcs.god_floor(canvas, field, sim)
			continue
		if field is OrcBoss:
			orcs.yard_floor(canvas, field, camp)
		continue
		if field is AurelionFight:
			DragonkinPainter.god_floor(self, canvas, field)
			continue
		if field is DragonkinBoss:
			DragonkinPainter.yard_floor(self, canvas, field, camp)
			continue
		canvas.draw_set_transform(s, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		canvas.draw_arc(Vector2.ZERO, float(camp.radius), 0.0, TAU, 48, Color(c(&"ink"), 0.35), 4.0)
		canvas.draw_set_transform(Vector2.ZERO)
		for m in field.mud:
			var ms := at(Vector2(m.pos))
			_ellipse(canvas, ms, float(FieldBoss.MUD_RADIUS), float(FieldBoss.MUD_RADIUS) * ArenaView.Y_SCALE,
				Color(c(&"mud").darkened(0.3), minf(1.0, float(m.ticks) / 120.0) * 0.85))
		for p in field.plates:
			var ps := at(Vector2(p.pos))
			var ready: bool = p.rearm == 0
			var col := c(&"trap") if ready else c(&"iron")
			_ellipse(canvas, ps, 26.0, 26.0 * ArenaView.Y_SCALE, col.darkened(0.25))
			match p.kind:
				&"spike":
					for j in 4:
						var a := j * TAU / 4.0 + 0.4
						_poly(canvas, [ps + Vector2(cos(a) * 4.0, sin(a) * 2.0), ps + Vector2(cos(a + 1.5) * 4.0, sin(a + 1.5) * 2.0),
							ps + Vector2(cos(a) * 12.0, sin(a) * 6.0 - (12.0 if ready else 2.0))], col.lightened(0.3), false)
				&"net":
					for j in 3:
						canvas.draw_line(ps + Vector2(-18 + j * 18.0, -8), ps + Vector2(-18 + j * 18.0, 8), c(&"bone"), 1.5)
					canvas.draw_line(ps + Vector2(-20, 0), ps + Vector2(20, 0), c(&"bone"), 1.5)
				_:
					canvas.draw_arc(ps, 14.0 + (4.0 if ready else 0.0), 0.0, TAU, 14, c(&"gold"), 3.0)
		if field is TrollBoss:
			TrollView.floor_boss(self, canvas, field)
		if field.id == &"gutrot" and field.phase == &"aim":
			var from := at(Vector2(sim.fighters[field.boss].pos / CombatSim.UNITS_PER_PX))
			var to := at(Vector2(sim.fighters[field.boss].pos / CombatSim.UNITS_PER_PX) + Vector2(field.dir) * 0.9)
			canvas.draw_line(from, to, Color(c(&"flame_red"), 0.55), 34.0 * ArenaView.Y_SCALE)


## Things standing in a yard, over the fighters: the hump of a burrowed Queen, the flames of the ritual fires.
func _draw_yard_air(canvas: CanvasItem, k: int) -> void:
	var run: Dictionary = runner.camps[k]
	var field: FieldBoss = run.field
	if field == null or run.state != WorldRunner.Camp.SPAWNED:
		return
	if EmberPainter.is_ember(field):
		EmberPainter.draw_air(self, canvas, field)
		return
	if field is SkrabbaFight:
		_draw_god_air(canvas, field)
		return
	if field is UlgrimFight:
		TrollView.air_god(self, canvas, field)
		return
	if field is TrollBoss:
		TrollView.air_boss(self, canvas, field)
	if field is BarrowBoss:
		BarrowPainter.air(self, canvas, field, sim)
		return
	if field is MorwenFight:
		BarrowPainter.god_air(self, canvas, field, sim)
		return
	if field is GorthakFight:
		orcs.god_air(canvas, field)
		return
	if field is OrcBoss:
		orcs.yard_air(canvas, field)
	return
	if field is AurelionFight:
		DragonkinPainter.god_air(self, canvas, field)
		return
	if field is DragonkinBoss:
		DragonkinPainter.yard_air(self, canvas, field, map.camps[k])
		return
	if field.id == &"snaggle" and field.phase == &"burrowed":
		var s := at(Vector2(field.hump))
		var bell := field.timer <= FieldBoss.BELL_TICKS
		_ellipse(canvas, s, 54.0, 26.0, c(&"mud").darkened(0.2))
		_ellipse(canvas, s + Vector2(0, -8), 40.0, 22.0, c(&"mud").lightened(0.05))
		if bell:
			canvas.draw_arc(s, FieldBoss.ERUPT_RADIUS * (0.5 + 0.5 * float(field.timer % 10) / 10.0), 0.0, TAU, 24,
				Color(c(&"flame_red"), 0.9), 3.0)
	elif field.id == &"mazka":
		for fire in field.fires:
			var s := at(Vector2(sim.fighters[fire.slot].pos / CombatSim.UNITS_PER_PX))
			if not _vis(s, 120.0):
				continue
			if fire.lit:
				var col := c(&"flame_blue")
				for j in 3:
					var h := 34.0 + 10.0 * sin(tick_now * 0.22 + j * 2.0 + fire.slot)
					_poly(canvas, [s + Vector2((j - 1) * 10.0 - 8, -10), s + Vector2((j - 1) * 10.0 + 8, -10),
						s + Vector2((j - 1) * 10.0 + sin(tick_now * 0.2 + j) * 4.0, -10 - h)], col.lightened(0.2 * (j % 2)), false)
				for h in int(fire.hits):
					canvas.draw_circle(s + Vector2(-10 + h * 10.0, 6), 3.0, c(&"bone"))
			else:
				_ellipse(canvas, s, 16.0, 7.0, Color(c(&"ink"), 0.7), false)


# --- The Great Midden (Skrabba's arena) ---

## Heaps of junk, rocks and bones strewn over the Great Midden (director pass
## 2026-11-06: the arena was an empty sea of mud): big pieces toward the edge,
## small bones and scuffs nearer the middle, the boss's ground kept clear.
## Dressing only: nothing blocks.
func _midden_edge() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for camp in map.camps:
		if not camp.has("boss"):
			continue
		var center := Vector2(camp.center)
		var half := float(map.half_px) * 0.95
		for k in MIDDEN_PIECES:
			var spot := center + Vector2(_unit(k, 1) * 2.0 - 1.0, _unit(k, 2) * 2.0 - 1.0) * half
			var out_share := maxf(absf(spot.x - center.x), absf(spot.y - center.y)) / half
			if spot.distance_to(center) < MIDDEN_CLEAR:
				continue
			var big := out_share > 0.6
			var keys: Array = ["prop_junk_heap", "prop_boulder_0", "prop_junk_heap", "prop_boulder_1"] if big \
				else ["prop_bone_pile", "prop_bones", "prop_scuff_0", "prop_rubble", "prop_scuff_1"]
			var key: String = keys[k % keys.size()]
			var color: Color = c(&"bone") if key.begins_with("prop_bone") else (c(&"rocks") if key.begins_with("prop_boulder") \
				or key == "prop_rubble" else c(&"midden"))
			var size := (1.5 if big else 1.1) + 0.5 * _unit(k, 3)
			out.append({"y": int(spot.y) * CombatSim.UNITS_PER_PX, "draw": func(canvas):
				var s := at(spot)
				if _vis(s, 120.0):
					if big:
						_shadow(canvas, s, 30.0 * size)
					TerrainArt.draw_prop(canvas, key, s, color, Vector2.ONE * size)})
	return out


## The Great Midden's set (2026-11-10, the pipeline review: god arenas were empty fields): the hoard yard
## Skrabba keeps. On a loose grid over the whole pit stand lantern poles (each a light in the dusk of the
## pit, SceneLight), totems of skulls and banners, and piles of gold that glint. Thin and tall, so a
## fight reads against them and passes in front of and behind them. Dressing only: nothing blocks.
const SET_GRID := 330.0
const SET_JITTER := 100.0
const SET_LANTERN_HEIGHT := 128.0
const SET_LANTERN_LIGHT := 120.0
const SET_TOTEM_HEIGHT := 140.0


## Each god's arena has a set of its own, in the same three roles: a light, a tall landmark, a low heap
## (the colors are the region's palette). An arena without an entry has no set.
const ARENA_SETS := {
	&"hoard_arena": [&"lantern", &"totem", &"gold"],
	&"hollow_arena": [&"candles", &"obelisk", &"graves"],
	&"ember_arena": [&"brazier", &"spike", &"slag"],
	&"warcamp_arena": [&"torch", &"banner", &"stakes"],
	&"sky_roost": [&"beacon", &"column", &"ribs"],
	&"ulgrim_arena": [&"crystal", &"stalagmite", &"shrooms"],
}


func _midden_set() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not ARENA_SETS.has(region.id):
		return out
	for camp in map.camps:
		if not camp.has("boss"):
			continue
		var center := Vector2(camp.center)
		var n := int(float(map.half_px) * 0.94 / SET_GRID)
		for gy in range(-n, n + 1):
			for gx in range(-n, n + 1):
				var k := gx * 31 + gy * 57 + 1000
				var spot := center + Vector2(gx, gy) * SET_GRID \
					+ Vector2(_unit(k, 11) * 2.0 - 1.0, _unit(k, 12) * 2.0 - 1.0) * SET_JITTER
				if spot.distance_to(center) < MIDDEN_CLEAR + 160.0:
					continue
				var kind := int(_unit(k, 13) * 3.0) % 3
				out.append({"y": int(spot.y) * CombatSim.UNITS_PER_PX, "draw": func(canvas): _draw_set_piece(canvas, spot, kind, k)})
	return out


func _draw_set_piece(canvas: CanvasItem, spot: Vector2, kind: int, k: int) -> void:
	var s := at(spot)
	if not _vis(s, 200.0):
		return
	_draw_set_kind(canvas, s, ARENA_SETS[region.id][kind], k)


func _draw_set_kind(canvas: CanvasItem, s: Vector2, name: StringName, k: int) -> void:
	match name:
		&"lantern": _draw_set_lantern(canvas, s, k)
		&"totem": _draw_set_totem(canvas, s, k)
		&"gold": _draw_set_gold(canvas, s, k)
		&"candles": _draw_set_candles(canvas, s, k)
		&"obelisk": _draw_set_obelisk(canvas, s, k)
		&"graves": _draw_set_graves(canvas, s, k)
		&"brazier": _draw_set_brazier(canvas, s, k, c(&"iron"), 1.0)
		&"spike": _draw_set_spikes(canvas, s, k, c(&"ink").lerp(c(&"rocks"), 0.25), c(&"fire_red"))
		&"slag": _draw_set_slag(canvas, s, k)
		&"torch": _draw_set_torch(canvas, s, k)
		&"banner": _draw_set_banner(canvas, s, k)
		&"stakes": _draw_set_stakes(canvas, s, k)
		&"beacon": _draw_set_brazier(canvas, s, k, c(&"stone"), 1.5)
		&"column": _draw_set_column(canvas, s, k)
		&"ribs": _draw_set_ribs(canvas, s, k)
		&"crystal": _draw_set_crystal(canvas, s, k)
		&"stalagmite": _draw_set_spikes(canvas, s, k, c(&"rocks"), Color(0, 0, 0, 0))
		&"shrooms": _draw_set_shrooms(canvas, s, k)
		&"dead_tree": _draw_set_tree(canvas, s, k, c(&"wood_dark").lerp(c(&"ink"), 0.25))
		&"charred": _draw_set_tree(canvas, s, k, c(&"ink").lerp(c(&"rocks"), 0.15), c(&"fire_red"))
		&"standing_stone": _draw_set_standing_stone(canvas, s, k)
		&"giant_shroom": _draw_set_giant_shroom(canvas, s, k)
		&"spire": _draw_set_spikes(canvas, s, k, c(&"rocks").darkened(0.25), Color(0, 0, 0, 0))


## Tall things in the wild (2026-11-10, the pipeline review: the open world had no tall silhouettes, a
## fight read against flat ground only). Each land names its pieces; they stand on a loose grid over the
## whole zone, off the camps, the outpost, the roads, the landmarks and the water. Thin and tall, so a
## fight passes in front of and behind them. View only and dressing only: nothing blocks, and the map
## the sim made is not touched.
const WILD_SETS := {
	&"scrapmoor": [&"dead_tree", &"dead_tree", &"totem", &"standing_stone"],
	&"barrowfields": [&"dead_tree", &"obelisk", &"standing_stone", &"graves"],
	&"ember_marches": [&"charred", &"spike", &"spike", &"slag"],
	&"warcamp": [&"dead_tree", &"banner", &"stakes", &"standing_stone"],
	&"cinderspine": [&"spire", &"spire", &"ribs", &"column"],
	&"deepmoss": [&"giant_shroom", &"giant_shroom", &"stalagmite", &"crystal"],
}
const WILD_GRID := 360.0
const WILD_JITTER := 140.0
## The share of grid spots left empty, so the pieces stand in uneven groups.
const WILD_GAPS := 0.3
const WILD_CLEAR := 170.0
const WILD_ROAD_CLEAR := 90.0


func _wild_set() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not WILD_SETS.has(region.id):
		return out
	var kinds: Array = WILD_SETS[region.id]
	var roads: Array = road_segments(map)
	var marks: Array = [map.mast, map.spring, map.crypt_gate, map.region_gate, map.hoard_gate, map.gate]
	marks.append_array(map.braziers)
	marks.append_array(map.flames)
	var n := int(float(map.half_px) * 0.97 / WILD_GRID)
	for gy in range(-n, n + 1):
		for gx in range(-n, n + 1):
			var k := gx * 37 + gy * 53 + 5000
			if _unit(k, 21) < WILD_GAPS:
				continue
			var spot := Vector2(gx, gy) * WILD_GRID + Vector2(_unit(k, 22) * 2.0 - 1.0, _unit(k, 23) * 2.0 - 1.0) * WILD_JITTER
			if not _wild_free(spot, roads, marks):
				continue
			var kind: StringName = kinds[int(_unit(k, 24) * kinds.size()) % kinds.size()]
			out.append({"y": int(spot.y) * CombatSim.UNITS_PER_PX, "draw": func(canvas):
				var s := at(spot)
				if _vis(s, 220.0):
					_draw_set_kind(canvas, s, kind, k)})
	return out


## Whether a wild piece may stand at `spot` (map pixels).
func _wild_free(spot: Vector2, roads: Array, marks: Array) -> bool:
	if map.ground_at(Vector2i(spot)) == &"water":
		return false
	if spot.distance_to(Vector2(map.outpost)) < map.outpost_radius + WILD_CLEAR:
		return false
	for camp in map.camps:
		if spot.distance_to(Vector2(camp.center)) < float(camp.radius) + WILD_CLEAR:
			return false
	for m in marks:
		if spot.distance_to(Vector2(m)) < WILD_CLEAR + 60.0:
			return false
	for o in map.obstacles:
		if Rect2(o.rect).grow(WILD_CLEAR * 0.5).has_point(spot):
			return false
	for r in roads:
		if Geometry2D.get_closest_point_to_segment(spot, r[0], r[1]).distance_to(spot) < WILD_ROAD_CLEAR:
			return false
	return true


## A bare tree: a leaning trunk that forks into a few crooked limbs. `glow` (if any) is an ember crack.
func _draw_set_tree(canvas: CanvasItem, s: Vector2, k: int, bark: Color, glow := Color(0, 0, 0, 0)) -> void:
	var h := 120.0 + 70.0 * _unit(k, 31)
	var lean := (_unit(k, 32) - 0.5) * 36.0
	_shadow(canvas, s, 16.0, h * 0.8)
	var top := s + Vector2(lean, -h * 0.55)
	_poly(canvas, [s + Vector2(-11, 0), s + Vector2(11, 0), top + Vector2(6, 0), top + Vector2(-6, 0)], bark)
	_poly(canvas, [s + Vector2(3, 0), s + Vector2(11, 0), top + Vector2(6, 0), top + Vector2(2, 0)], Color(c(&"ink"), 0.3), false)
	# Roots.
	for side in [-1.0, 1.0]:
		_poly(canvas, [s + Vector2(side * 6.0, -8), s + Vector2(side * 22.0, 3), s + Vector2(side * 8.0, 2)], bark, false)
	var limbs := 3 + int(_unit(k, 33) * 2.0)
	for i in limbs:
		var a := -PI / 2.0 + (float(i) / float(limbs - 1) - 0.5) * 2.1 + (_unit(k, 40 + i) - 0.5) * 0.4
		var from := top + Vector2(0, h * 0.12 * _unit(k, 50 + i))
		var elbow := from + Vector2(cos(a), sin(a)) * h * (0.22 + 0.1 * _unit(k, 60 + i))
		var tip := elbow + Vector2(cos(a - 0.5 + _unit(k, 70 + i)), sin(a - 0.5 + _unit(k, 70 + i)) - 0.35) * h * 0.2
		canvas.draw_polyline(PackedVector2Array([from, elbow, tip]), c(&"ink"), 8.0)
		canvas.draw_polyline(PackedVector2Array([from, elbow, tip]), bark, 4.5)
		var twig := elbow + Vector2(cos(a + 0.9), sin(a + 0.9) - 0.3) * h * 0.11
		canvas.draw_line(elbow, twig, c(&"ink"), 3.0)
	if glow.a > 0.0:
		var pulse := 0.45 + 0.35 * sin(tick_now * 0.05 + k)
		canvas.draw_polyline(PackedVector2Array([s + Vector2(-2, -6), s + Vector2(3, -h * 0.2) + Vector2(lean * 0.3, 0), s + Vector2(-1, -h * 0.4) + Vector2(lean * 0.7, 0)]),
			Color(glow, pulse), 2.5)


## A weathered standing stone, leaning, with moss at its foot.
func _draw_set_standing_stone(canvas: CanvasItem, s: Vector2, k: int) -> void:
	var h := 90.0 + 50.0 * _unit(k, 34)
	var lean := (_unit(k, 35) - 0.5) * 22.0
	var rock := c(&"rocks").lerp(c(&"stone"), 0.4)
	_shadow(canvas, s, 24.0, h * 0.8)
	var pts := [s + Vector2(-20, 0), s + Vector2(20, 0), s + Vector2(16 + lean, -h * 0.8), s + Vector2(4 + lean, -h), s + Vector2(-14 + lean, -h * 0.88)]
	_poly(canvas, pts, rock)
	_poly(canvas, [s + Vector2(6, 0), s + Vector2(20, 0), s + Vector2(16 + lean, -h * 0.8), s + Vector2(4 + lean, -h)], Color(c(&"ink"), 0.28), false)
	canvas.draw_line(s + Vector2(-15, -6), s + Vector2(-11 + lean, -h * 0.84), Color(rock.lightened(0.35), 0.7), 1.5)
	canvas.draw_line(s + Vector2(-6 + lean * 0.4, -h * 0.45), s + Vector2(8 + lean * 0.4, -h * 0.5), Color(c(&"ink"), 0.5), 1.5)
	_poly(canvas, [s + Vector2(-22, 0), s + Vector2(-16, -12), s + Vector2(-4, -5), s + Vector2(6, -10), s + Vector2(22, 0)], c(&"moss").darkened(0.15), false)


## A mushroom as tall as a tree: a pale stalk and a wide cap that glows a little underneath.
func _draw_set_giant_shroom(canvas: CanvasItem, s: Vector2, k: int) -> void:
	var h := 110.0 + 60.0 * _unit(k, 36)
	var lean := (_unit(k, 37) - 0.5) * 26.0
	var cap := c(&"reeds").lerp(c(&"flame_blue"), 0.35)
	_shadow(canvas, s, 30.0, h * 0.7)
	var top := s + Vector2(lean, -h)
	_poly(canvas, [s + Vector2(-9, 0), s + Vector2(9, 0), top + Vector2(5, 0), top + Vector2(-5, 0)], c(&"bone").darkened(0.2))
	_poly(canvas, [s + Vector2(2, 0), s + Vector2(9, 0), top + Vector2(5, 0), top + Vector2(1, 0)], Color(c(&"ink"), 0.25), false)
	var w := 46.0 + 20.0 * _unit(k, 38)
	_ellipse(canvas, top + Vector2(0, 4), w * 0.8, 9.0, Color(c(&"flame_blue"), 0.55), false)
	var dome: Array = []
	for i in 9:
		var a := PI + PI * i / 8.0
		dome.append(top + Vector2(cos(a) * w, sin(a) * w * 0.55 + 4.0))
	_poly(canvas, dome, cap)
	for i in 3:
		canvas.draw_circle(top + Vector2((i - 1) * w * 0.45, -w * 0.25 - (1 - absi(i - 1)) * 6.0), 4.0, Color(c(&"bone"), 0.6))
	canvas.draw_arc(top + Vector2(0, 4), w * 0.8, PI * 1.15, PI * 1.45, 6, Color(cap.lightened(0.4), 0.7), 2.0)


## A flame at `p` (the palette's fire), flickering.
func _set_flame(canvas: CanvasItem, p: Vector2, k: int, size := 1.0) -> void:
	var f := tick_now * 0.22 + k
	for i in 3:
		canvas.draw_circle(p + Vector2(0, -8.0 * size), (26.0 - i * 8.0) * size, Color(c(&"fire"), 0.1))
	_poly(canvas, [p + Vector2(-7, 0) * size, p + Vector2(7, 0) * size, p + Vector2(sin(f) * 3.0, -20.0 - 4.0 * sin(f * 1.3)) * size],
		c(&"fire_red"), false)
	_poly(canvas, [p + Vector2(-4, 0) * size, p + Vector2(4, 0) * size, p + Vector2(sin(f + 1.0) * 2.0, -12.0 - 3.0 * sin(f * 1.7)) * size],
		c(&"fire"), false)


## An iron stand of grave candles (the Hollow Court).
func _draw_set_candles(canvas: CanvasItem, s: Vector2, k: int) -> void:
	var h := 96.0
	_shadow(canvas, s, 12.0, h)
	view.note_light(canvas, s + Vector2(0, 6), SET_LANTERN_LIGHT, c(&"fire"))
	_poly(canvas, [s + Vector2(-12, 0), s + Vector2(12, 0), s + Vector2(0, -10)], c(&"iron"))
	canvas.draw_line(s, s + Vector2(0, -h), c(&"ink"), 7.0)
	canvas.draw_line(s, s + Vector2(0, -h), c(&"iron"), 4.0)
	canvas.draw_line(s + Vector2(-22, -h + 8), s + Vector2(22, -h + 8), c(&"ink"), 6.0)
	canvas.draw_line(s + Vector2(-22, -h + 8), s + Vector2(22, -h + 8), c(&"iron"), 3.0)
	for i in 3:
		var p := s + Vector2((i - 1) * 20.0, -h + (0.0 if i == 1 else 6.0))
		canvas.draw_rect(Rect2(p + Vector2(-3, -12), Vector2(6, 12)), c(&"bone"))
		_set_flame(canvas, p + Vector2(0, -12), k + i, 0.5)


## A broken standing stone with a rune that breathes.
func _draw_set_obelisk(canvas: CanvasItem, s: Vector2, k: int) -> void:
	var h := 110.0 + 50.0 * _unit(k, 14)
	_shadow(canvas, s, 20.0, h)
	_box(canvas, s, 44.0, 14.0, 8.0, c(&"stone").darkened(0.25), c(&"stone").darkened(0.1))
	_poly(canvas, [s + Vector2(-15, -14), s + Vector2(15, -14), s + Vector2(11, -h + 16), s + Vector2(2, -h), s + Vector2(-10, -h + 8)], c(&"stone"))
	_poly(canvas, [s + Vector2(4, -14), s + Vector2(15, -14), s + Vector2(11, -h + 16), s + Vector2(2, -h)], Color(c(&"ink"), 0.25), false)
	var glow := 0.45 + 0.35 * sin(tick_now * 0.03 + k)
	var mid := s + Vector2(-2, -h * 0.55)
	canvas.draw_line(mid + Vector2(0, -14), mid + Vector2(0, 14), Color(c(&"fire"), glow), 3.0)
	canvas.draw_line(mid + Vector2(-7, -4), mid + Vector2(7, 4), Color(c(&"fire"), glow), 3.0)


## A cluster of headstones.
func _draw_set_graves(canvas: CanvasItem, s: Vector2, k: int) -> void:
	_shadow(canvas, s, 40.0, 30.0)
	for i in 3:
		var p := s + Vector2((i - 1) * 34.0 + (_unit(k, 20 + i) - 0.5) * 10.0, (i % 2) * -14.0)
		var h := 34.0 + 14.0 * _unit(k, 30 + i)
		var lean := (_unit(k, 40 + i) - 0.5) * 8.0
		_poly(canvas, [p + Vector2(-12, 0), p + Vector2(12, 0), p + Vector2(12 + lean, -h), p + Vector2(6 + lean, -h - 8),
			p + Vector2(-6 + lean, -h - 8), p + Vector2(-12 + lean, -h)], c(&"stone").darkened(0.1 * i))
		canvas.draw_line(p + Vector2(lean * 0.6, -h * 0.7), p + Vector2(lean * 0.6, -h * 0.3), Color(c(&"ink"), 0.5), 2.0)
		canvas.draw_line(p + Vector2(-5 + lean * 0.6, -h * 0.58), p + Vector2(5 + lean * 0.6, -h * 0.58), Color(c(&"ink"), 0.5), 2.0)
		_ellipse(canvas, p + Vector2(0, 4), 16.0, 5.0, c(&"mud").darkened(0.2), false)


## A fire bowl on a stand (`size` 1.5: a beacon on a stone drum).
func _draw_set_brazier(canvas: CanvasItem, s: Vector2, k: int, body: Color, size: float) -> void:
	var h := 58.0 * size
	_shadow(canvas, s, 18.0 * size, h)
	view.note_light(canvas, s + Vector2(0, 6), SET_LANTERN_LIGHT * (0.9 + 0.2 * size), c(&"fire"))
	if size > 1.2:
		_box(canvas, s, 34.0, h - 10.0, 8.0, body.darkened(0.15), body)
	else:
		for sx in [-1.0, 0.0, 1.0]:
			canvas.draw_line(s + Vector2(sx * 14.0, 0), s + Vector2(sx * 4.0, -h + 6), c(&"ink"), 6.0)
			canvas.draw_line(s + Vector2(sx * 14.0, 0), s + Vector2(sx * 4.0, -h + 6), body, 3.0)
	var top := s + Vector2(0, -h)
	_poly(canvas, [top + Vector2(-20, -6) * size, top + Vector2(20, -6) * size, top + Vector2(13, 8) * size, top + Vector2(-13, 8) * size], body.darkened(0.3))
	_ellipse(canvas, top + Vector2(0, -6 * size), 20.0 * size, 6.0 * size, c(&"fire_red").darkened(0.3))
	_set_flame(canvas, top + Vector2(0, -6 * size), k, 1.1 * size)


## A cluster of tall shards (obsidian with a glowing crack, or plain rock: a stalagmite).
func _draw_set_spikes(canvas: CanvasItem, s: Vector2, k: int, rock: Color, crack: Color) -> void:
	var h := 100.0 + 60.0 * _unit(k, 14)
	_shadow(canvas, s, 26.0, h * 0.8)
	for i in 3:
		var p := s + Vector2((i - 1) * 20.0, (1 - absi(i - 1)) * 4.0)
		var hh := h * (1.0 if i == 1 else 0.45 + 0.25 * _unit(k, 50 + i))
		var lean := (i - 1) * 8.0 + (_unit(k, 60 + i) - 0.5) * 10.0
		var tip := p + Vector2(lean, -hh)
		_poly(canvas, [p + Vector2(-13, 0), p + Vector2(13, 0), tip], rock)
		_poly(canvas, [p + Vector2(2, 0), p + Vector2(13, 0), tip], Color(c(&"ink"), 0.3), false)
		canvas.draw_line(p + Vector2(-9, -2), tip, Color(rock.lightened(0.35), 0.7), 1.5)
		if crack.a > 0.0 and i == 1:
			var pulse := 0.5 + 0.4 * sin(tick_now * 0.05 + k)
			canvas.draw_polyline(PackedVector2Array([p + Vector2(-2, -4), p + Vector2(3 + lean * 0.3, -hh * 0.35), p + Vector2(-2 + lean * 0.6, -hh * 0.6)]),
				Color(crack, pulse), 2.5)


## A mound of slag with ember cracks.
func _draw_set_slag(canvas: CanvasItem, s: Vector2, k: int) -> void:
	var r := 42.0 + 26.0 * _unit(k, 15)
	_shadow(canvas, s, r * 0.9, r * 0.5)
	var dark := c(&"ink").lerp(c(&"rocks"), 0.3)
	_ellipse(canvas, s + Vector2(0, -r * 0.14), r, r * 0.44, dark)
	_ellipse(canvas, s + Vector2(-r * 0.1, -r * 0.36), r * 0.6, r * 0.3, dark.lightened(0.08))
	var pulse := 0.45 + 0.4 * sin(tick_now * 0.04 + k)
	for i in 4:
		var p := s + Vector2((_unit(k, 20 + i) - 0.5) * r * 1.3, -r * (0.1 + 0.35 * _unit(k, 30 + i)))
		canvas.draw_line(p, p + Vector2(10.0 * (_unit(k, 40 + i) - 0.5) * 2.0, -8.0), Color(c(&"fire"), pulse), 2.5)


## A torch on a rough pole.
func _draw_set_torch(canvas: CanvasItem, s: Vector2, k: int) -> void:
	var h := 104.0
	var top := s + Vector2((k % 3 - 1) * 5.0, -h)
	_shadow(canvas, s, 10.0, h)
	view.note_light(canvas, s + Vector2(0, 6), SET_LANTERN_LIGHT, c(&"fire"))
	canvas.draw_line(s, top, c(&"ink"), 9.0)
	canvas.draw_line(s, top, c(&"wood_dark"), 6.0)
	_poly(canvas, [top + Vector2(-8, 4), top + Vector2(8, 4), top + Vector2(10, -8), top + Vector2(-10, -8)], c(&"iron"))
	_set_flame(canvas, top + Vector2(0, -8), k, 1.0)


## A war banner on a tall pole, a skull at its top.
func _draw_set_banner(canvas: CanvasItem, s: Vector2, k: int) -> void:
	var h := 170.0
	var top := s + Vector2(0, -h)
	_shadow(canvas, s, 12.0, h)
	canvas.draw_line(s, top, c(&"ink"), 8.0)
	canvas.draw_line(s, top, c(&"wood"), 5.0)
	var wave := sin(tick_now * 0.07 + k) * 5.0
	var col := c(&"pennant_a") if k % 2 == 0 else c(&"flame_red")
	_poly(canvas, [top + Vector2(3, 8), top + Vector2(44, 12 + wave), top + Vector2(40, 46 + wave * 0.5), top + Vector2(22, 70 - wave),
		top + Vector2(3, 58)], col)
	canvas.draw_line(top + Vector2(12, 22), top + Vector2(30, 44 + wave * 0.4), Color(c(&"ink"), 0.6), 4.0)
	canvas.draw_line(top + Vector2(30, 22 + wave * 0.5), top + Vector2(12, 44), Color(c(&"ink"), 0.6), 4.0)
	canvas.draw_circle(top, 10.0, c(&"ink"))
	canvas.draw_circle(top, 8.0, c(&"bone"))
	canvas.draw_circle(top + Vector2(-3, -1), 2.0, c(&"ink"))
	canvas.draw_circle(top + Vector2(3, -1), 2.0, c(&"ink"))


## A row of sharpened stakes.
func _draw_set_stakes(canvas: CanvasItem, s: Vector2, k: int) -> void:
	_shadow(canvas, s, 44.0, 40.0)
	for i in 5:
		var p := s + Vector2((i - 2) * 18.0, (i % 2) * 5.0)
		var lean := (i - 2) * 5.0 + (_unit(k, 20 + i) - 0.5) * 8.0
		var h := 48.0 + 18.0 * _unit(k, 30 + i)
		_poly(canvas, [p + Vector2(-6, 0), p + Vector2(6, 0), p + Vector2(5 + lean, -h + 14), p + Vector2(lean, -h), p + Vector2(-5 + lean, -h + 14)],
			c(&"wood") if i % 2 == 0 else c(&"wood_dark"))
	canvas.draw_line(s + Vector2(-42, -18), s + Vector2(42, -16), c(&"ink"), 6.0)
	canvas.draw_line(s + Vector2(-42, -18), s + Vector2(42, -16), c(&"hide"), 3.0)


## A broken column of pale stone.
func _draw_set_column(canvas: CanvasItem, s: Vector2, k: int) -> void:
	var h := 90.0 + 80.0 * _unit(k, 14)
	var stone := c(&"stone").lightened(0.15)
	_shadow(canvas, s, 22.0, h)
	_box(canvas, s, 50.0, 12.0, 8.0, stone.darkened(0.2), stone.darkened(0.05))
	_box(canvas, s + Vector2(0, -12), 34.0, h - 12.0, 8.0, stone, stone.lightened(0.1))
	for i in 3:
		var x := (i - 1) * 9.0
		canvas.draw_line(s + Vector2(x, -18), s + Vector2(x, -h + 4), Color(c(&"ink"), 0.22), 2.0)
	_poly(canvas, [s + Vector2(-17, -h), s + Vector2(-4, -h - 14), s + Vector2(6, -h - 4), s + Vector2(17, -h - 10), s + Vector2(17, -h)], stone, false)


## The ribs of something huge, half buried.
func _draw_set_ribs(canvas: CanvasItem, s: Vector2, k: int) -> void:
	_shadow(canvas, s, 50.0, 50.0)
	var flip := -1.0 if k % 2 == 0 else 1.0
	for i in 4:
		var p := s + Vector2((i - 1.5) * 26.0, (i % 2) * 4.0)
		var h := 62.0 + 22.0 * sin(float(i) * 1.1 + 0.6)
		var pts := PackedVector2Array()
		for j in 7:
			var t := j / 6.0
			pts.append(p + Vector2(flip * 34.0 * sin(t * PI * 0.62), -h * sin(t * PI * 0.5)))
		canvas.draw_polyline(pts, c(&"ink"), 9.0)
		canvas.draw_polyline(pts, c(&"bone"), 6.0)


## A cluster of glowing crystals (the Mountain's Heart).
func _draw_set_crystal(canvas: CanvasItem, s: Vector2, k: int) -> void:
	var col := c(&"flame_green")
	var pulse := 0.75 + 0.25 * sin(tick_now * 0.04 + k)
	_shadow(canvas, s, 22.0, 40.0)
	view.note_light(canvas, s + Vector2(0, 4), SET_LANTERN_LIGHT, col)
	for i in 3:
		canvas.draw_circle(s + Vector2(0, -26), 46.0 - i * 12.0, Color(col, 0.07 * pulse))
	for i in 4:
		var p := s + Vector2((i - 1.5) * 13.0, (i % 2) * 3.0)
		var h := 34.0 + 34.0 * _unit(k, 20 + i)
		var lean := (i - 1.5) * 7.0
		var tip := p + Vector2(lean, -h)
		_poly(canvas, [p + Vector2(-8, 0), p + Vector2(8, 0), tip + Vector2(5, 8), tip, tip + Vector2(-5, 8)], col.darkened(0.25).lerp(col, pulse * 0.6))
		canvas.draw_line(p + Vector2(-3, -3), tip + Vector2(-2, 6), Color(col.lightened(0.6), 0.8), 1.5)


## Cave mushrooms on a rubble patch.
func _draw_set_shrooms(canvas: CanvasItem, s: Vector2, k: int) -> void:
	_shadow(canvas, s, 34.0, 26.0)
	_ellipse(canvas, s, 40.0, 12.0, c(&"rocks").darkened(0.3), false)
	for i in 4:
		var p := s + Vector2((i - 1.5) * 20.0 + (_unit(k, 20 + i) - 0.5) * 8.0, (i % 2) * 5.0 - 2.0)
		var h := 20.0 + 26.0 * _unit(k, 30 + i)
		canvas.draw_line(p, p + Vector2(0, -h), c(&"ink"), 7.0)
		canvas.draw_line(p, p + Vector2(0, -h), c(&"bone").darkened(0.15), 4.0)
		_ellipse(canvas, p + Vector2(0, -h), 13.0 + h * 0.15, 7.0 + h * 0.06, c(&"reeds").lerp(c(&"flame_green"), 0.35))
		canvas.draw_circle(p + Vector2(-4, -h - 1), 2.0, Color(c(&"flame_green").lightened(0.4), 0.8))


## A lantern on a crooked pole: the pit's light.
func _draw_set_lantern(canvas: CanvasItem, s: Vector2, k: int) -> void:
	var side := -1.0 if k % 2 == 0 else 1.0
	var top := s + Vector2(side * 6.0, -SET_LANTERN_HEIGHT)
	var arm := top + Vector2(side * 26.0, 4.0)
	var sway := sin(tick_now * 0.05 + k) * 2.5
	var lamp := arm + Vector2(sway, 20.0)
	_shadow(canvas, s, 12.0, SET_LANTERN_HEIGHT)
	view.note_light(canvas, s + Vector2(side * 20.0, 6.0), SET_LANTERN_LIGHT, c(&"fire"))
	canvas.draw_line(s, top, c(&"ink"), 9.0)
	canvas.draw_line(s, top, c(&"wood_dark"), 6.0)
	canvas.draw_line(s + Vector2(-1.5, 0), top + Vector2(-1.5, 0), c(&"wood"), 2.0)
	canvas.draw_line(top, arm, c(&"ink"), 7.0)
	canvas.draw_line(top, arm, c(&"wood_dark"), 4.0)
	canvas.draw_line(arm, lamp, c(&"iron"), 2.0)
	var flicker := 0.8 + 0.2 * sin(tick_now * 0.31 + k * 1.7)
	for i in 3:
		canvas.draw_circle(lamp + Vector2(0, 8), 30.0 - i * 9.0, Color(c(&"fire"), 0.1 * flicker))
	_poly(canvas, [lamp + Vector2(-8, 0), lamp + Vector2(8, 0), lamp + Vector2(10, 18), lamp + Vector2(-10, 18)], c(&"rust"))
	_poly(canvas, [lamp + Vector2(-5, 4), lamp + Vector2(5, 4), lamp + Vector2(6, 15), lamp + Vector2(-6, 15)],
		c(&"fire").lerp(c(&"fire_red"), 0.3 * (1.0 - flicker)), false)
	_poly(canvas, [lamp + Vector2(-10, 0), lamp + Vector2(10, 0), lamp + Vector2(0, -8)], c(&"iron"))


## A totem of the hoard: a post, skulls on it, a crossbar hung with a ragged banner and a gold ring.
func _draw_set_totem(canvas: CanvasItem, s: Vector2, k: int) -> void:
	var h := SET_TOTEM_HEIGHT * (0.85 + 0.3 * _unit(k, 14))
	_shadow(canvas, s, 16.0, h)
	_box(canvas, s, 18.0, h, 6.0, c(&"wood_dark"), c(&"wood"))
	canvas.draw_line(s + Vector2(-5, -6), s + Vector2(-5, -h + 6), Color(c(&"wood"), 0.7), 2.0)
	for i in 2 + k % 2:
		var at_skull := s + Vector2(0, -h * (0.42 + 0.2 * i))
		canvas.draw_circle(at_skull, 10.0, c(&"ink"))
		canvas.draw_circle(at_skull, 8.0, c(&"bone"))
		canvas.draw_circle(at_skull + Vector2(-3, -1), 2.0, c(&"ink"))
		canvas.draw_circle(at_skull + Vector2(3, -1), 2.0, c(&"ink"))
	var bar := s + Vector2(0, -h + 12)
	canvas.draw_line(bar + Vector2(-30, 0), bar + Vector2(30, 0), c(&"ink"), 8.0)
	canvas.draw_line(bar + Vector2(-30, 0), bar + Vector2(30, 0), c(&"wood"), 5.0)
	_flag(canvas, bar + Vector2(-28, 2), k, c(&"rust") if k % 2 == 0 else c(&"goblin_dark"))
	canvas.draw_arc(bar + Vector2(22, 12), 8.0, 0.0, TAU, 12, c(&"ink"), 5.0)
	canvas.draw_arc(bar + Vector2(22, 12), 8.0, 0.0, TAU, 12, c(&"gold"), 3.0)


## A pile of the hoard: gold heaped on the mud, glinting.
func _draw_set_gold(canvas: CanvasItem, s: Vector2, k: int) -> void:
	var r := 44.0 + 30.0 * _unit(k, 15)
	_shadow(canvas, s, r * 0.9, r * 0.5)
	_ellipse(canvas, s + Vector2(0, -r * 0.12), r, r * 0.42, c(&"gold").darkened(0.45))
	_ellipse(canvas, s + Vector2(-r * 0.08, -r * 0.3), r * 0.72, r * 0.34, c(&"gold").darkened(0.2))
	_ellipse(canvas, s + Vector2(r * 0.05, -r * 0.5), r * 0.4, r * 0.22, c(&"gold"))
	for i in 5:
		var p := s + Vector2((_unit(k, 20 + i) - 0.5) * r * 1.3, -r * (0.15 + 0.5 * _unit(k, 30 + i)))
		var glint := maxf(sin(tick_now * 0.06 + k + i * 2.1), 0.0)
		canvas.draw_circle(p, 2.0 + 2.5 * glint, Color(c(&"gold").lightened(0.6), 0.35 + 0.65 * glint))
	if k % 3 == 0:
		# A blade or a crown stuck in the pile.
		canvas.draw_line(s + Vector2(r * 0.3, -r * 0.4), s + Vector2(r * 0.55, -r * 1.15), c(&"ink"), 6.0)
		canvas.draw_line(s + Vector2(r * 0.3, -r * 0.4), s + Vector2(r * 0.55, -r * 1.15), c(&"iron").lightened(0.2), 3.0)


## A steady number in [0, 1) for a pair of ints.
static func _unit(a: int, b: int) -> float:
	return fposmod(sin(float(a * 127 + b * 311) + 0.5) * 43758.5453, 1.0)


func _ground_ellipse(canvas: CanvasItem, world: Vector2i, rx: float, fill: Color, line := Color(0, 0, 0, 0), width := 3.0) -> void:
	var s := at(Vector2(world))
	canvas.draw_set_transform(s, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	if fill.a > 0.0:
		canvas.draw_circle(Vector2.ZERO, rx, fill)
	if line.a > 0.0:
		canvas.draw_arc(Vector2.ZERO, rx, 0.0, TAU, 40, line, width)
	canvas.draw_set_transform(Vector2.ZERO)


func _draw_god_floor(canvas: CanvasItem, fight: SkrabbaFight) -> void:
	var god := fight.god
	_draw_god_heap(canvas, fight)
	# The pit's rim, and the planks in the pit phase: four lanes along the axes through her.
	_ground_ellipse(canvas, fight.center, float(sim.config.arena_half_width), Color(0, 0, 0, 0), Color(c(&"ink"), 0.6), 6.0)
	if fight.phase_no == 2:
		var lane := float(god.lane_half_px)
		for sx in [-1, 1]:
			for horizontal in [true, false]:
				var a := Vector2(fight.center)
				var b := a + (Vector2(sx * 1400.0, 0.0) if horizontal else Vector2(0.0, sx * 1100.0))
				_poly(canvas, [at(a + (Vector2(0, -lane) if horizontal else Vector2(-lane, 0))), at(b + (Vector2(0, -lane) if horizontal else Vector2(-lane, 0))),
					at(b + (Vector2(0, lane) if horizontal else Vector2(lane, 0))), at(a + (Vector2(0, lane) if horizontal else Vector2(lane, 0)))],
					Color(c(&"wood"), 0.55), false)
	for g in fight.geysers:
		var warn := 1.0 - float(g.ticks) / float(god.geyser_telegraph)
		_ground_ellipse(canvas, g.pos, float(god.geyser_radius), Color(c(&"goblin"), 0.18 + 0.4 * warn), Color(c(&"goblin"), 0.9), 3.0)
	for st in fight.strikes:
		var warn := 1.0 - float(st.ticks) / float(god.hand_telegraph + 40)
		_ground_ellipse(canvas, st.pos, float(st.radius), Color(c(&"flame_red"), 0.15 + 0.35 * clampf(warn, 0.0, 1.0)), Color(c(&"flame_red"), 0.9), 3.0)
	for coin in fight.coins:
		var cs := at(Vector2(coin))
		canvas.draw_circle(cs + Vector2(0, -6), 9.0, c(&"gold"))
		canvas.draw_arc(cs + Vector2(0, -6), 9.0, 0.0, TAU, 12, c(&"ink"), 2.0)
	if fight.phase_no == 5 and fight.rest == 0:
		var col := c(&"gold") if fight.singing else c(&"smoke")
		_ground_ellipse(canvas, fight.ring, float(god.ring_px), Color(col, 0.18 if fight.singing else 0.05), Color(col, 0.9 if fight.singing else 0.3), 4.0)


## The heap she rises from (art pass 2026-11-07, Ricardo: gods "more epic"): a mound of gold, junk and
## bones under her, breathing slowly, with her lullaby drifting off it as notes while she sings. View only.
func _draw_god_heap(canvas: CanvasItem, fight: SkrabbaFight) -> void:
	var s := at(Vector2(fight.center))
	if not _vis(s, 700.0):
		return
	var breath := 1.0 + 0.02 * sin(tick_now * 0.04)
	canvas.draw_set_transform(s, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	canvas.draw_circle(Vector2.ZERO, 330.0 * breath, Color(c(&"ink"), 0.35))
	canvas.draw_circle(Vector2.ZERO, 290.0 * breath, c(&"midden").darkened(0.2))
	canvas.draw_circle(Vector2(0, -10), 220.0 * breath, c(&"midden"))
	canvas.draw_set_transform(Vector2.ZERO)
	for k in 26:
		var a := TAU * (k + 0.37 * _unit(k, 4)) / 26.0
		var r := 120.0 + 170.0 * _unit(k, 5)
		var p := s + Vector2(cos(a) * r, sin(a) * r * ArenaView.Y_SCALE)
		match k % 4:
			0: canvas.draw_circle(p + Vector2(0, -6), 8.0 + 4.0 * _unit(k, 6), c(&"gold"))
			1: _poly(canvas, [p + Vector2(-16, 0), p + Vector2(16, 0), p + Vector2(8, -22), p + Vector2(-10, -26)], c(&"iron"))
			2: canvas.draw_line(p + Vector2(-14, -4), p + Vector2(14, -10), c(&"bone"), 5.0)
			_: _ellipse(canvas, p + Vector2(0, -8), 12.0, 9.0, c(&"rust"))
	if fight.singing and fight.phase_no == 5:
		# The lullaby: notes float up off the heap, a few at a time.
		for k in 6:
			var t := fposmod(float(tick_now) * 0.012 + k / 6.0, 1.0)
			var n := s + Vector2(sin(t * 7.0 + k) * 90.0 + (k - 3) * 40.0, -120.0 - t * 260.0)
			canvas.draw_circle(n, 7.0, Color(c(&"gold"), 1.0 - t))
			canvas.draw_line(n + Vector2(6, 0), n + Vector2(6, -22), Color(c(&"gold"), 1.0 - t), 3.0)
			canvas.draw_line(n + Vector2(6, -22), n + Vector2(16, -16), Color(c(&"gold"), 1.0 - t), 3.0)


## One of her giant hands: an arm of packed mud and junk rising from the heap, a palm, four fingers with
## knuckle rings and a thumb. `raise` 0 lies low on the ground, 1 is lifted high over its target;
## `slam` squashes it flat as it comes down. View only.
func _draw_god_hand(canvas: CanvasItem, s: Vector2, raise: float, aim: Vector2, kind: StringName) -> void:
	var lift := 28.0 + 120.0 * raise
	var reach := aim * 46.0 * raise
	var top := s + Vector2(0, -lift) + reach
	_shadow(canvas, s + reach * 0.6, 54.0 + 26.0 * raise)
	# The arm: wider at the heap, a column of mud with a seam of junk.
	_poly(canvas, [s + Vector2(-34, 6), s + Vector2(34, 6), top + Vector2(22, 14), top + Vector2(-22, 14)], c(&"midden").darkened(0.12))
	canvas.draw_line(s + Vector2(-10, 0), top + Vector2(-6, 14), Color(c(&"iron"), 0.7), 4.0)
	canvas.draw_circle(s + (top - s) * 0.45 + Vector2(10, 0), 6.0, c(&"gold"))
	# The palm and the fingers fanned (a clap spreads them wide).
	var spread := 0.34 if kind == &"clap" else 0.26
	_ellipse(canvas, top, 40.0, 30.0 - 6.0 * (1.0 - raise), c(&"rust"))
	for j in 4:
		var a := -1.57 + (j - 1.5) * spread
		var base := top + Vector2(cos(a) * 28.0, sin(a) * 20.0)
		var tip := top + Vector2(cos(a) * 62.0, sin(a) * 50.0 - 6.0)
		_poly(canvas, [base + Vector2(-7, 4), base + Vector2(7, 4), tip + Vector2(4, 0), tip + Vector2(-4, 0)], c(&"rust").lightened(0.06))
		canvas.draw_circle(base.lerp(tip, 0.45), 4.0, c(&"gold"))
		canvas.draw_circle(tip, 3.0, c(&"iron"))
	_poly(canvas, [top + Vector2(-30, 8), top + Vector2(-48, -4), top + Vector2(-52, 8), top + Vector2(-34, 18)], c(&"rust"))


## Her face is this far above her feet on the screen (px), and the carts' pull opens her mouth.
const GOD_MOUTH_UP := 166.0
const GOD_MOUTH_REACH := 800.0


## In the Offering her mouth opens wider as a cart rolls in (view only): a dark maw with a gold tongue
## and a few teeth, drawn over her face.
func _draw_god_mouth(canvas: CanvasItem, fight: SkrabbaFight) -> void:
	var near := GOD_MOUTH_REACH
	for cart in fight.carts:
		near = minf(near, Vector2(cart.pos).distance_to(Vector2(fight.center)))
	var open := clampf(1.0 - near / GOD_MOUTH_REACH, 0.0, 1.0)
	if open < 0.05:
		return
	var m := at(Vector2(fight.center)) + Vector2(0, -GOD_MOUTH_UP)
	if not _vis(m, 200.0):
		return
	_ellipse(canvas, m, 20.0, 4.0 + 18.0 * open, c(&"ink"))
	_ellipse(canvas, m + Vector2(0, 5.0 * open), 12.0, 3.0 + 8.0 * open, c(&"gold").darkened(0.15), false)
	for j in 5:
		var tx := -14.0 + j * 7.0
		_poly(canvas, [m + Vector2(tx - 2.5, -3.0 - 9.0 * open), m + Vector2(tx + 2.5, -3.0 - 9.0 * open), m + Vector2(tx, -3.0 - 9.0 * open + 6.0)], c(&"bone"), false)


func _draw_god_air(canvas: CanvasItem, fight: SkrabbaFight) -> void:
	if fight.phase_no == 1:
		_draw_god_mouth(canvas, fight)
	for cart in fight.carts:
		var s := at(Vector2(cart.pos))
		if _vis(s, 100.0):
			_box(canvas, s, 54.0, 30.0, 16.0, c(&"wood"), c(&"wood_dark"))
			for sx in [-18.0, 18.0]:
				_ellipse(canvas, s + Vector2(sx, -2.0), 11.0, 11.0, c(&"wood_dark"))
			for j in 3:
				canvas.draw_circle(s + Vector2(-12 + j * 12.0, -36), 6.0, c(&"gold"))
	for h in fight.hand_list:
		var s := at(Vector2(h.pos))
		var down: bool = sim.fighters[h.slot].status == FighterState.Status.KO
		if _vis(s, 160.0) and not down:
			# A hand lifts as its blow's telegraph runs out and comes down on it; it rests low otherwise.
			var raise := 0.0
			var aim := Vector2.DOWN
			for st in fight.strikes:
				if st.kind == h.kind or (h.kind == &"slam" and st.kind == &"slam"):
					var span := float(fight.god.hand_telegraph + 40)
					raise = maxf(raise, clampf(1.0 - float(st.ticks) / span, 0.0, 1.0))
					aim = (at(Vector2(st.aim)) - s).normalized()
			raise = raise * raise * (3.0 - 2.0 * raise)
			_draw_god_hand(canvas, s + Vector2(0, sin(tick_now * 0.05 + h.pos.x) * 3.0), raise, aim, h.kind)
	for plate in fight.plate_list:
		if sim.fighters[plate.slot].status == FighterState.Status.KO:
			continue
		var s := at(Vector2(plate.pos))
		var lit: bool = plate.order == fight.plate_next
		_ellipse(canvas, s + Vector2(0, -34), 34.0, 40.0, c(&"gold") if lit else c(&"gold").darkened(0.45))
		if lit:
			canvas.draw_arc(s + Vector2(0, -34), 42.0 + 4.0 * sin(tick_now * 0.2), 0.0, TAU, 20, Color(c(&"bone"), 0.9), 3.0)
	for g in fight.geysers:
		# A plume of slime rises and splits into drops as the blast nears.
		var gs := at(Vector2(g.pos))
		var warn := clampf(1.0 - float(g.ticks) / float(fight.god.geyser_telegraph), 0.0, 1.0)
		if _vis(gs, 120.0) and warn > 0.35:
			var h := 150.0 * warn * warn * warn
			_poly(canvas, [gs + Vector2(-18, 0), gs + Vector2(18, 0), gs + Vector2(10, -h), gs + Vector2(-10, -h)], Color(c(&"goblin"), 0.85))
			for j in 5:
				canvas.draw_circle(gs + Vector2((j - 2) * 14.0, -h - 8.0 - 12.0 * _unit(j, g.ticks / 4)), 4.0 + 2.0 * _unit(j, 9), c(&"goblin").lightened(0.2))
	for larva in fight.larvae:
		var s := at(Vector2(larva.pos))
		var blink: bool = larva.ticks < 90 and (tick_now / 5) % 2 == 0
		_ellipse(canvas, s + Vector2(0, -14), 14.0, 12.0, c(&"flame_red") if blink else c(&"goblin"))
	for p in fight.shiny:
		var s := at(Vector2(sim.fighters[p].pos / CombatSim.UNITS_PER_PX))
		canvas.draw_arc(s + Vector2(0, -50), 34.0, 0.0, TAU, 20, Color(c(&"gold"), 0.8), 3.0)


## A patrol on its rounds carries a lantern before it: a warm glow and a swinging light on its leader.
func _draw_patrols(canvas: CanvasItem) -> void:
	for k in runner.patrols.size():
		var run: Dictionary = runner.patrols[k]
		if run.state != WorldRunner.Camp.SPAWNED:
			continue
		var s := at(Vector2(run.at)) + Vector2(18.0, -46.0 + sin(tick_now * 0.15 + k) * 2.0)
		if not _vis(s, 100.0):
			continue
		if run.hunting:
			_poly(canvas, [s + Vector2(-4, -30), s + Vector2(4, -30), s + Vector2(2, -14), s + Vector2(-2, -14)], c(&"flame_red"), false)
			canvas.draw_circle(s + Vector2(0, -8), 3.0, c(&"flame_red"))
		else:
			_glow(canvas, s, 54.0, 0.35)
			canvas.draw_circle(s, 5.0, c(&"fire"))
			canvas.draw_arc(s, 5.0, 0.0, TAU, 10, c(&"ink"), 1.5)
