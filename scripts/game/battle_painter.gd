class_name BattlePainter
extends "res://scripts/game/courtyard_painter.gd"
## The siege's field (Battles, step 1, docs/design/battles.md; final art 2026-11-12 from the sample Ricardo picked:
## the dusk field, pennants on the Kingdom's soldiers, the gate's strength on a HUD bar with an edge pointer and its
## damage on the gate itself). The land outside the courtyard's south wall, in the courtyard's own stone and turf,
## at dusk under siege: the castle's outer wall with its gatehouse at the north end, three lanes of trampled mud down
## to the attackers' camp at the south end (their land's own tents, banners and fires), turf between the lanes with
## its clutter in clumps, groves past the field's edges. The gate shows its damage in stages as its strength falls.
## Each of the Kingdom's soldiers carries a small pennant in the Kingdom's crimson and gold (`draw_fighter_mark`).
##
## View only: it reads the runner (lanes, gate, strength) and never writes it. Colors are the ArtStyle's and the
## attackers' land's (`WorldRegion.palette`), every number a constant here. It extends the courtyard's painter for
## its stone, towers, banners, torches and trees. Reduced effects drops the lanes' small decals, the field's clutter
## and the flicker, keeps everything that tells the player where to go.
##
## The interface battle.gd uses: `_init(style, view, run)`; `draw_floor(canvas)` (ArenaView.live_floor); `props()`
## (ArenaView.props: the wall and gate, braziers, stakes, groves and the camp, as {"y", "draw"} entries); `ambient()`
## (the scene's light); `gate_screen_pos()` (the gate's foot on the view's canvas, for the edge pointer);
## `gate_ratio()` (0 to 1); `draw_fighter_mark(canvas, i, f, feet, behind)` (ArenaView.fighter_marks).

const WorldAlive := preload("res://scripts/game/world_alive.gd")
const StrongholdArt := preload("res://scripts/game/stronghold_art.gd")
const COURTYARD_LAYOUT: CourtyardLayout = preload("res://data/kingdom/courtyard.tres")

## The attackers' land by race: its palette dresses their camp.
const CAMP_REGIONS := {
	&"goblin": "res://data/world/regions/scrapmoor.tres",
	&"skeleton": "res://data/world/regions/barrowfields.tres",
	&"orc": "res://data/world/regions/warcamp.tres",
	&"troll": "res://data/world/regions/deepmoss.tres",
	&"demon": "res://data/world/regions/ember_marches.tres",
	&"dragonkin": "res://data/world/regions/cinderspine.tres",
}
const DEFAULT_CAMP := "res://data/world/regions/warcamp.tres"

## How far past the sim's field the land is still drawn (pixels), for the groves and a zoomed-out view.
const LAND_MARGIN := 700
## The outer wall's thickness (pixels; its front face is BattleConfig.wall_front_px before the gate)
## and its height, and the towers along it (screen pixels).
const WALL_THICK := 90.0
const WALL_HEIGHT := 112.0 # the plot's wall; WALL_STAGE_HEIGHT[0]
const WALL_TOWER_STEP := 520.0
const WALL_TOWER_WIDTH := 92.0
const WALL_TOWER_HEIGHT := 176.0
const WALL_SLIT_STEP := 130.0
## The gatehouse: its half width and the passage's (pixels), the towers' and the lintel's height, the arch's rise.
const GATE_HALF := 190.0
const PASSAGE_HALF := 82.0
const GATE_TOWER_WIDTH := 110.0
const GATEHOUSE_HEIGHT := 220.0
const GATE_LINTEL := 140.0
## The castle's buildings by level (docs/design/castle.md): a building's look is CastleArt.stage_of(level), 0 the plot
## (the wall and towers as they always were), 1 to 3 the table's three looks. The wall's height by stage (pixels; the
## first stage is a timber palisade, the others stone, the last the tallest), the Watchtower's towers on each side of
## the gate by its level (level 0 index), where the first stands past the gatehouse and the step between them, and
## each stage's tower width and height (stage 0 unused).
const WALL_STAGE_HEIGHT := [112.0, 84.0, 118.0, 150.0]
const WATCH_TOWERS_PER_SIDE := [0, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3]
const WATCH_FIRST := 210.0
const WATCH_STEP := 250.0
const WATCH_WIDTH := [0.0, 64.0, 88.0, 100.0]
const WATCH_HEIGHT := [0.0, 150.0, 180.0, 216.0]
## The gate's leaf by stage: planks (timber), planks with iron straps (iron-bound), iron plate behind the portcullis;
## the strap's height and spacing, the rivet's size (pixels).
const LEAF_STRAP := 9.0
const LEAF_STRAP_STEP := 30.0
const LEAF_PLANK := 14.0
const LEAF_RIVET := 2.5
## The archers' footing: its half width and depth on the ground and its height (pixels).
const POST_HALF := Vector2(26.0, 12.0)
const POST_HEIGHT := 8.0
const GATE_ARCH := 112.0
## A stronghold's wall is at least this tall (pixels), so its look reads even on a plot without a Walls level.
const STRONGHOLD_MIN_HEIGHT := 112.0
## The battering ram before the gate: how far in front of the wall its head rests (pixels), its size, how far the log
## pulls back (screen pixels), and the share of the beat at which the swing lands (pull back, thrust, land, settle).
## The defender's side: where its god's shrine and the war banner stand off the gate (pixels), and what lies about the
## field by look (prop keys of the terrain art, tinted by the land).
const DEFENDER_SHRINE_X := 470.0
const DEFENDER_SHRINE_Y := 70.0
const DEFENDER_CLUTTER := {
	&"goblin": ["prop_junk_heap", "prop_stake_post"], &"skeleton": ["prop_headstone", "prop_bone_pile"],
	&"orc": ["prop_stake_post", "prop_war_drum_broken"], &"troll": ["prop_boulder_0", "prop_boulder_1"],
	&"demon": ["prop_spike", "prop_bones"], &"dragonkin": ["prop_boulder_1", "prop_bones"],
}
const RAM_FRONT := 70.0
const RAM_HALF := Vector2(62.0, 36.0)
const RAM_HEIGHT := 64.0
const RAM_PULL := 26.0
const RAM_LAND := 0.75
const RAM_PULL_SHARE := 0.6
## The paved forecourt before the gate: its half width and depth (pixels), a kerb above the field.
const FORECOURT_HALF := 300.0
const FORECOURT_DEPTH := 150.0
const FORECOURT_STONE := 40.0
const FORECOURT_KERB := 8.0
## How much lighter the forecourt's flagstones are than the courtyard's, so they never read as the wall's face.
const FORECOURT_LIFT := 0.12
## The lanes: half width, the wobble of their edges and the share of each lane's ruts, all in pixels; a side lane
## bends in to the gate over its last LANE_BEND pixels.
const LANE_HALF := 100.0
const LANE_WOBBLE := 14.0
const LANE_SHADE := 14.0
const LANE_SHADE_ALPHA := 0.16
const LANE_BEND := 640.0
## How far past the bend a lane is held straight, so the smoothing cannot swing it off its sim lane further down.
const LANE_STRAIGHT := 220.0
const LANE_SMOOTH := 10
const RUTS := [-0.38, 0.32]
const LANE_DECALS := 90
const LANE_WEEDS := 70
## The ground: cell size (pixels), the turf's broad swell, how many trampled patches and how dark.
const CELL := 64.0
const SWELL := 5.0
const SWELL_LIGHT := 0.08
const SWELL_DARK := 0.12
const TURF_DIRT := 0.18
const LANE_MUD := 0.25
const CAMP_MUD := 0.2
const PATCHES := 46
const PATCH_ALPHA := 0.28
## Clutter on the turf between the lanes, in clumps (never in a lane): how many clumps and how far from a lane.
const CLUMPS := 60
const CLUMP_CLEAR := 40.0
## The attackers' camp: the palisade stands this far behind their spawn line, its posts' spacing and the openings
## the lanes come out of (half width); tents, fires, banners, engines.
const PALISADE_BEHIND := 90.0
const PALISADE_STEP := 34.0
const PALISADE_GAP := 150.0
const TENTS := 9
const CAMP_DEPTH := 380.0
## The Kingdom's braziers before the gate and the stakes in clumps out on the flanks.
const BRAZIER_SPOTS := [Vector2(-330, 130), Vector2(330, 130), Vector2(-160, 400), Vector2(160, 400)]
const STAKE_CLUMPS := 16
## Groves past the field's edges: how many and how deep.
const GROVES := 14
## Light: a torch on the wall, a brazier, a camp fire, the burning gate (pixels of reach).
const BRAZIER_LIGHT := 120.0
const FIRE_LIGHT := 140.0
const GATE_FIRE_LIGHT := 160.0
const FIRE_FLICKER := 0.3
## The gate's damage stages by strength left (percent): cracks, then fire on the lintel, then a bent portcullis and
## rubble at its foot; at zero the portcullis is torn away.
const CRACKS_BELOW := 75
const FIRE_BELOW := 50
## How the damage reads on the gate: the cracks' size, the fire's flames and the soot behind them.
const GATE_CRACK_SCALE := 1.7
const GATE_FLAME := 30.0
const GATE_SOOT_RADIUS := 120.0
const GATE_SOOT_ALPHA := 0.45
const BROKEN_BELOW := 35
## The Kingdom's pennant on a soldier's back: how far behind its middle, the pole's height over the head, the flag's
## size and its flutter (pixels, ticks).
const PENNANT_BACK := 14.0
const PENNANT_OVER := 26.0
const PENNANT_SIZE := Vector2(22.0, 22.0)
const PENNANT_FLUTTER := 3.0
const PENNANT_FLUTTER_SPEED := 0.12
const FIGURE_HEIGHT := 112.0
## How far above the field's top the camera may rise (screen pixels), so the gatehouse shows whole from the forecourt.
const CAMERA_HEADROOM := 180.0

var run: BattleRunner
var region: WorldRegion
## The defender's stronghold (an attack on a race with a look), else null: the plain stone castle.
var stronghold: StrongholdArt = null
## The territory's land behind a frontier outpost's wall (defending a territory): the road from the gate is this wide
## (half, pixels), the motif and the kind's piece stand this far back (pixels), and the gate of a small fort (Fort 1) is
## this much smaller than the castle's (percent).
const OUTPOST_ROAD_HALF := 90.0
const OUTPOST_CLUTTER := 9
const OUTPOST_BACK := 150.0
const OUTPOST_DEPTH := 560.0
const SMALL_GATE_PERCENT := 66
## The ram: the sim tick it came up at (-1: not yet) and its beat in ticks (the scene sets both).
var ram_origin := -1
var ram_beat := 54
## The Kingdom's building levels this siege draws ({"walls": n, "watchtower": n}); empty: the plot's look.
var levels := {}
## The territory's land region (a frontier outpost) and its race's look, for the ground and the motif behind the wall.
var land: WorldRegion
var land_look: StringName = &"goblin"
var _lanes: Array[PackedVector2Array] = []
var _ribbons: Array[PackedVector2Array] = []
var _shades: Array[PackedVector2Array] = []
var _wall_y := 0.0
var _palisade_y := 0.0
var _half_x := 0.0
var _top := 0.0
var _bottom := 0.0


func _init(art_style: ArtStyle, arena_view: ArenaView, battle_run: BattleRunner, building_levels := {}) -> void:
	super(COURTYARD_LAYOUT, art_style, arena_view)
	run = battle_run
	levels = building_levels
	region = load(CAMP_REGIONS.get(run.race_id, DEFAULT_CAMP))
	land = region
	if run.is_outpost():
		land_look = StringName(str(levels.get("land_race", run.race_id)))
		var land_path := "res://data/world/regions/%s.tres" % str(levels.get("land", ""))
		land = load(land_path) if ResourceLoader.exists(land_path) else load(CAMP_REGIONS.get(land_look, DEFAULT_CAMP))
	if run.is_attack() and StrongholdArt.look_of(run.race_id) != &"":
		stronghold = StrongholdArt.new(self, StrongholdArt.look_of(run.race_id))
	var cfg := run.config
	_wall_y = float(cfg.gate_y_px + cfg.wall_front_px)
	_palisade_y = float(cfg.spawn_y_px) + PALISADE_BEHIND
	_half_x = float(cfg.field_half_x_px)
	_top = float(-cfg.field_half_y_px)
	_bottom = float(cfg.field_half_y_px)
	for l in cfg.lanes:
		var curve := _smooth(_lane_points(l), LANE_SMOOTH)
		_lanes.append(curve)
		_ribbons.append(_ribbon(curve, LANE_HALF, l + 3))
		_shades.append(_ribbon(curve, LANE_HALF + LANE_SHADE, l + 3))


## The look (0 to 3) of the wall and of the Watchtower's towers, and the towers on each side of the gate.
func wall_stage() -> int:
	return CastleArt.stage_of(int(levels.get("walls", 0)))


func watch_stage() -> int:
	return CastleArt.stage_of(int(levels.get("watchtower", 0)))


## A frontier outpost (defending a territory) and its Fort level: 0 a bare palisade gate, 1 a small timber gate, then
## the castle's own stages.
func is_outpost() -> bool:
	return run.is_outpost()


func fort() -> int:
	return int(levels.get("fort", 0))


func _bare_gate() -> bool:
	return is_outpost() and fort() == 0


func _small_gate() -> bool:
	return is_outpost() and fort() == 1


func watch_towers_per_side() -> int:
	return WATCH_TOWERS_PER_SIDE[clampi(int(levels.get("watchtower", 0)), 0, WATCH_TOWERS_PER_SIDE.size() - 1)]


func ambient() -> Color:
	return WorldAlive.LIGHT_DUSK


## The gate's foot on the view's canvas (the edge pointer finds it from here).
func gate_screen_pos() -> Vector2:
	return view.to_screen(run.gate_pos_px() * CombatSim.UNITS_PER_PX)


## The gate's strength left, 0 to 1.
func gate_ratio() -> float:
	return clampf(float(run.gate_milli) / maxf(float(run.gate_max) * 1000.0, 1.0), 0.0, 1.0)


static func n01(k: int) -> float:
	return fposmod(sin(k * 12.9898 + 78.233) * 43758.5453, 1.0)


func _reduced() -> bool:
	return ViewSettings.reduced_effects_on()


## A lane's middle line from the gate's forecourt to the camp (pixels): the middle lane straight down, a side lane
## straight down its x and bending in to the gate's front over its last LANE_BEND pixels.
func _lane_points(l: int) -> PackedVector2Array:
	var cfg := run.config
	var x := float(run.lane_x(l))
	var front := run.gate_front_px(l)
	var start := Vector2(front.x, _wall_y + FORECOURT_DEPTH * 0.5)
	var end_y := _palisade_y + PALISADE_BEHIND
	if absf(x) < 1.0:
		return PackedVector2Array([start, Vector2(0, (start.y + end_y) * 0.5), Vector2(0, end_y)])
	var bend_end := start.y + LANE_BEND
	return PackedVector2Array([start, start.lerp(Vector2(x, bend_end), 0.35) + Vector2(x * 0.18, 0),
		Vector2(x, bend_end), Vector2(x, bend_end + LANE_STRAIGHT), Vector2(x, float(cfg.spawn_y_px)), Vector2(x, end_y)])


## How far `p` (pixels) is from the nearest lane's middle line.
func lane_distance(p: Vector2) -> float:
	var best := INF
	for curve in _lanes:
		for i in curve.size() - 1:
			best = minf(best, Geometry2D.get_closest_point_to_segment(p, curve[i], curve[i + 1]).distance_to(p))
	return best


func _ground_color(base: Color, x: int, y: int) -> Color:
	var v := sin(x / SWELL * 1.3 + y / SWELL * 0.4) * 0.5 + sin(y / SWELL * 0.9 - x / SWELL * 0.7 + 1.7) * 0.5
	return base.lightened(v * SWELL_LIGHT) if v > 0.0 else base.darkened(-v * SWELL_DARK)


func _tex(kind: String, count: int, x: int, y: int) -> Texture2D:
	var h := (x * 83492791) ^ (y * 38299673)
	h = (h ^ (h >> 13)) * 1274126177
	return TerrainArt.texture("ground_%s_%d" % [kind, absi(h >> 16) % count])


## A lane's ribbon (pixels): its left edge out and its right edge back, wobbling.
func _ribbon(curve: PackedVector2Array, half: float, seed: int) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in curve.size():
		var n := _normal(curve, i)
		left.append(curve[i] + n * (half + (n01(seed * 131 + i) - 0.5) * 2.0 * LANE_WOBBLE))
		right.append(curve[i] - n * (half + (n01(seed * 131 + i + 57) - 0.5) * 2.0 * LANE_WOBBLE))
	right.reverse()
	return left + right


static func _normal(curve: PackedVector2Array, i: int) -> Vector2:
	return (curve[mini(i + 1, curve.size() - 1)] - curve[maxi(i - 1, 0)]).normalized().orthogonal()


## Screen (the view's canvas) to field pixels.
func _to_field(p: Vector2) -> Vector2:
	var q := p + view.camera - ArenaView.ARENA_CENTER
	return Vector2(q.x, q.y / ArenaView.Y_SCALE)


func _visible(canvas: CanvasItem, p: Vector2, margin := 120.0) -> bool:
	return ArenaView.screen_rect(canvas).grow(margin).has_point(p * view.zoom) or view.zoom < 0.6


# --- The ground, drawn live every frame on the view (only what the screen shows) ---

func draw_floor(canvas: CanvasItem) -> void:
	var screen := ArenaView.screen_rect(canvas).size / view.zoom
	var tl := _to_field(Vector2(-40, -80))
	var br := _to_field(screen + Vector2(40, 120))
	var x0 := maxi(floori(tl.x / CELL), floori(-(_half_x + LAND_MARGIN) / CELL))
	var x1 := mini(ceili(br.x / CELL), ceili((_half_x + LAND_MARGIN) / CELL))
	var y0 := maxi(floori(tl.y / CELL), floori((_top - LAND_MARGIN) / CELL))
	var y1 := mini(ceili(br.y / CELL), ceili((_bottom + LAND_MARGIN) / CELL))
	var turf := style.grass.lerp(style.dirt, TURF_DIRT)
	var camp_ground := style.dirt_dark.lerp(region.color(&"mud"), CAMP_MUD)
	var lane_tone := style.dirt.lerp(region.color(&"mud"), LANE_MUD)
	var cell_size := Vector2(CELL, CELL * ArenaView.Y_SCALE)
	# Turf, the camp's beaten earth past the palisade and the castle's flagstones behind the wall.
	for y in range(y0, y1):
		for x in range(x0, x1):
			var rect := Rect2(at(Vector2(x, y) * CELL), cell_size)
			if (y + 1) * CELL <= _wall_y - WALL_THICK:
				if is_outpost():
					_draw_land_cell(canvas, rect, x, y)
					continue
				TerrainArt.draw_floor(canvas, rect, absi(x * 7 + y * 3) % 11, style.stone_dark.darkened(0.15 + 0.05 * (absi(x + y) % 3)))
				continue
			var in_camp := (y + 0.5) * CELL > _palisade_y + 20.0 + sin(x * 0.7) * 30.0
			var tex := _tex("mud", 6, x, y) if in_camp else _tex("moss", 8, x, y)
			canvas.draw_texture_rect(tex, rect, false, TerrainArt.tint(_ground_color(camp_ground if in_camp else turf, x, y)))
	# Darker trampled patches on the turf near the lanes.
	for k in PATCHES:
		var p := Vector2((n01(k * 7 + 1) - 0.5) * 2.0 * _half_x, lerpf(_wall_y + 200.0, _palisade_y, n01(k * 7 + 2)))
		if lane_distance(p) > LANE_HALF * 2.6 or not _visible(canvas, at(p), 200.0):
			continue
		canvas.draw_colored_polygon(_blob(p, 70.0 + n01(k) * 80.0, k), Color(style.dirt_dark, PATCH_ALPHA))
	for li in _lanes.size():
		_draw_lane(canvas, li, x0, x1, y0, y1, lane_tone)
	_draw_forecourt(canvas)
	if not _reduced():
		_draw_field_clutter(canvas)


## One cell of the territory's land behind the wall: the race land's own ground, a packed road from the gate.
func _draw_land_cell(canvas: CanvasItem, rect: Rect2, x: int, y: int) -> void:
	var cx := (x + 0.5) * CELL
	var road := absf(cx) < OUTPOST_ROAD_HALF + sin(y * 0.9) * 14.0 and (y + 1) * CELL > _wall_y - OUTPOST_DEPTH
	var ground := land.color(&"moss").lerp(style.grass, 0.3)
	if road:
		ground = style.dirt.lerp(land.color(&"mud"), LANE_MUD)
	elif n01(x * 31 + y * 17) < 0.14:
		ground = ground.lerp(land.color(&"midden"), 0.18)
	canvas.draw_texture_rect(_tex("mud" if road else "moss", 6 if road else 8, x, y), rect, false, TerrainArt.tint(_ground_color(ground, x, y)))


func _screen_poly(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(at(p))
	return out


## One lane: a soft shade at its edge, trampled mud cell by cell (each cell keeps its relief tile; only the cells on
## its edge are cut), ruts down it, scuffs and puddles on it and weeds fraying its edges.
func _draw_lane(canvas: CanvasItem, li: int, x0: int, x1: int, y0: int, y1: int, tone: Color) -> void:
	var shade := _screen_poly(_shades[li])
	for k in shade.size():
		shade[k] += Vector2(0, 3)
	canvas.draw_colored_polygon(shade, Color(style.ink, LANE_SHADE_ALPHA))
	var ribbon := _ribbons[li]
	var curve := _lanes[li]
	var inner := LANE_HALF - LANE_WOBBLE - CELL * 0.75
	var outer := LANE_HALF + LANE_WOBBLE + CELL * 0.75
	var cell_size := Vector2(CELL, CELL * ArenaView.Y_SCALE)
	for y in range(y0, y1):
		for x in range(x0, x1):
			var mid := (Vector2(x, y) + Vector2(0.5, 0.5)) * CELL
			var d := _curve_distance(curve, mid)
			if d > outer:
				continue
			var tex := _tex("mud", 6, x + li * 11, y)
			var color := TerrainArt.tint(_ground_color(tone, x + li * 7, y))
			if d < inner:
				canvas.draw_texture_rect(tex, Rect2(at(Vector2(x, y) * CELL), cell_size), false, color)
				continue
			var cell := PackedVector2Array([Vector2(x, y) * CELL, Vector2(x + 1, y) * CELL, Vector2(x + 1, y + 1) * CELL,
				Vector2(x, y + 1) * CELL])
			for part in Geometry2D.intersect_polygons(cell, ribbon):
				var pts := PackedVector2Array()
				var uvs := PackedVector2Array()
				for p in part:
					pts.append(at(p))
					uvs.append((p - Vector2(x, y) * CELL) / CELL)
				canvas.draw_colored_polygon(pts, color, uvs, tex)
	if _reduced():
		return
	for side in RUTS:
		var rut := PackedVector2Array()
		for i in curve.size():
			rut.append(at(curve[i] + _normal(curve, i) * LANE_HALF * side))
		canvas.draw_polyline(rut, Color(style.dirt_dark.darkened(0.3), 0.35), 7.0)
		canvas.draw_polyline(rut, Color(style.dirt.lightened(0.15), 0.12), 2.0)
	for k in LANE_DECALS:
		var i := int(n01(li * 977 + k) * (curve.size() - 1))
		var p := curve[i].lerp(curve[mini(i + 1, curve.size() - 1)], n01(k * 3 + li)) \
			+ _normal(curve, i) * (n01(k * 5 + li * 3) - 0.5) * 1.7 * LANE_HALF
		if not _visible(canvas, at(p)):
			continue
		if k % 18 == 0:
			TerrainArt.draw_prop(canvas, "prop_puddle", at(p), Color(style.water.lightened(0.3), 0.75), Vector2.ONE * (0.8 + n01(k) * 0.5))
		else:
			TerrainArt.draw_prop(canvas, "prop_scuff_%d" % (k % 2), at(p), Color(style.dirt_dark, 0.5), Vector2.ONE * (0.7 + n01(k + 9) * 0.8))
	for k in LANE_WEEDS:
		var i := int(n01(li * 313 + k * 2) * (curve.size() - 1))
		var n := _normal(curve, i) * (1.0 if k % 2 == 0 else -1.0)
		var p := curve[i].lerp(curve[mini(i + 1, curve.size() - 1)], n01(k * 7 + li)) + n * (LANE_HALF + 6.0 + n01(k) * 18.0)
		if _visible(canvas, at(p)):
			TerrainArt.draw_prop(canvas, "prop_weeds" if k % 3 else "prop_moss", at(p), style.leaf.darkened(0.15 + 0.1 * (k % 3)),
				Vector2.ONE * (0.8 + n01(k + 3) * 0.5))


static func _curve_distance(curve: PackedVector2Array, p: Vector2) -> float:
	var best := INF
	for i in curve.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, curve[i], curve[i + 1]).distance_to(p))
	return best


## The paved forecourt before the gate: the courtyard's flagstones a kerb above the field.
func _draw_forecourt(canvas: CanvasItem) -> void:
	if is_outpost():
		return
	var r := Rect2(-FORECOURT_HALF, _wall_y, FORECOURT_HALF * 2.0, FORECOURT_DEPTH)
	if not _visible(canvas, at(r.get_center()), 400.0):
		return
	var stones := [style.stone.lightened(FORECOURT_LIFT), style.stone_light.lightened(FORECOURT_LIFT),
		style.stone_light.lightened(FORECOURT_LIFT + 0.06)]
	var y := r.position.y
	var row := 0
	while y < r.end.y:
		var x := r.position.x - (FORECOURT_STONE / 2.0 if row % 2 else 0.0)
		while x < r.end.x:
			var a := Vector2(maxf(x, r.position.x), y)
			var b := Vector2(minf(x + FORECOURT_STONE, r.end.x), minf(y + FORECOURT_STONE, r.end.y))
			var from := at(a)
			TerrainArt.draw_floor(canvas, Rect2(from, at(b) - from), row * 7 + int(x / FORECOURT_STONE),
				stones[absi(int(x / FORECOURT_STONE) + row) % 3], (b - a) / FORECOURT_STONE)
			x += FORECOURT_STONE
		y += FORECOURT_STONE
		row += 1
	var face := style.stone_light.darkened(KERB_FACE_DARK)
	Depth.ledge(canvas, style, at(Vector2(r.position.x, r.end.y)), at(r.end), Vector2(0, 1), FORECOURT_KERB, face)
	Depth.ledge(canvas, style, at(r.position), at(Vector2(r.position.x, r.end.y)), Vector2(-1, 0), FORECOURT_KERB, face)
	Depth.ledge(canvas, style, at(Vector2(r.end.x, r.position.y)), at(r.end), Vector2(1, 0), FORECOURT_KERB, face)


## Clumps on the turf between and beside the lanes (never in them): rocks, weeds, a catapult stone's crater, a
## dropped shield and broken spears, moss.
func _draw_field_clutter(canvas: CanvasItem) -> void:
	for k in CLUMPS:
		var c := Vector2((n01(k * 11 + 1) - 0.5) * 2.0 * (_half_x + 200.0), lerpf(_wall_y + 260.0, _palisade_y - 60.0, n01(k * 11 + 2)))
		if lane_distance(c) < LANE_HALF + CLUMP_CLEAR or not _visible(canvas, at(c)):
			continue
		for j in 3 + k % 4:
			var p := c + Vector2((n01(k * 31 + j) - 0.5) * 90.0, (n01(k * 37 + j) - 0.5) * 60.0)
			if lane_distance(p) < LANE_HALF + 20.0:
				continue
			var s := at(p)
			match k % 5:
				0:
					Depth.cast(canvas, style, s, 8.0, 10.0, 0.6)
					TerrainArt.draw_prop(canvas, "prop_boulder_%d" % (j % 2), s, style.stone_light, Vector2.ONE * (0.35 + n01(j + k) * 0.3))
				1:
					TerrainArt.draw_prop(canvas, "prop_weeds", s, style.leaf.darkened(0.1), Vector2.ONE * 1.1)
				2:
					if j == 0:
						canvas.draw_colored_polygon(_blob(p, 30.0, k), Color(style.ink, 0.42))
						canvas.draw_colored_polygon(_blob(p + Vector2(4, 4), 18.0, k + 3), Color(style.void_color, 0.5))
						TerrainArt.draw_prop(canvas, "prop_rubble", s + Vector2(26, 10), style.stone, Vector2.ONE * 0.6)
					else:
						TerrainArt.draw_prop(canvas, "prop_scuff_%d" % (j % 2), s, style.dirt_dark, Vector2.ONE)
				3:
					if j == 0:
						TerrainArt.draw_prop(canvas, "prop_round_shield", s, style.wood_light, Vector2.ONE * 0.55)
					else:
						var d := Vector2(cos(n01(k + j) * TAU), sin(n01(k + j) * TAU) * 0.6) * 18.0
						canvas.draw_line(s - d, s + d, style.ink, 4.0)
						canvas.draw_line(s - d, s + d, style.wood, 2.0)
				4:
					TerrainArt.draw_prop(canvas, "prop_moss", s, style.leaf_dark, Vector2.ONE * 1.3)


func _flame(canvas: CanvasItem, base: Vector2, h: float, color: Color, seed: int) -> void:
	var f := 0.0 if _reduced() else sin(_tick() * FIRE_FLICKER + seed) * 2.0
	_poly(canvas, PackedVector2Array([base + Vector2(-h * 0.4, 0), base + Vector2(-h * 0.2, -h * 0.6 - f), base + Vector2(0, -h - f),
		base + Vector2(h * 0.25, -h * 0.5), base + Vector2(h * 0.4, 0)]), color, 1.0)
	canvas.draw_colored_polygon(PackedVector2Array([base + Vector2(-h * 0.18, 0), base + Vector2(0, -h * 0.55 - f),
		base + Vector2(h * 0.18, 0)]), style.grace_pale)


# --- What stands on the field, y-sorted with the fighters ---

func props() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var u := CombatSim.UNITS_PER_PX
	out.append({"y": int(_wall_y) * u, "draw": _draw_outer_wall})
	if levels.get("watchtower", 0) > 0:
		for slot in run.wall:
			var post := Vector2(run.wall[slot])
			out.append({"y": int(post.y - POST_HALF.y) * u, "draw": func(c): _draw_archer_post(c, post)})
	if is_outpost():
		_outpost_props(out)
	for i in BRAZIER_SPOTS.size():
		var spot: Vector2 = BRAZIER_SPOTS[i]
		var p: Vector2 = Vector2(spot.x, _wall_y + spot.y)
		if stronghold != null and i < 2:
			# The defender's own piece before its gate (the race's motif), in place of the Kingdom's brazier.
			out.append({"y": int(p.y) * u, "draw": func(c): _draw_defender_piece(c, p, i)})
		else:
			var fire: Color = stronghold.c.glow if stronghold != null else style.grace
			out.append({"y": int(p.y) * u, "draw": func(c): _draw_brazier(c, p, fire)})
	if stronghold != null:
		# The god's shrine on one side of the gate and the race's war banner on the other.
		var shrine := Vector2(-DEFENDER_SHRINE_X, _wall_y + DEFENDER_SHRINE_Y)
		var banner := Vector2(DEFENDER_SHRINE_X, _wall_y + DEFENDER_SHRINE_Y)
		out.append({"y": int(shrine.y) * u, "draw": func(c): _draw_shrine(c, shrine)})
		out.append({"y": int(banner.y) * u, "draw": func(c): _draw_war_banner(c, banner)})
	# Sharpened stakes in clumps out on the flanks, tall things the fighters pass behind.
	for k in STAKE_CLUMPS:
		var p := Vector2((n01(k * 19 + 3) - 0.5) * 2.0 * (_half_x + 300.0), lerpf(_wall_y + 360.0, _palisade_y - 200.0, n01(k * 19 + 4)))
		if lane_distance(p) < LANE_HALF + 90.0:
			continue
		if stronghold != null:
			out.append({"y": int(p.y) * u, "draw": func(c): _draw_defender_clutter(c, p, k)})
		else:
			out.append({"y": int(p.y) * u, "draw": func(c): _draw_stakes(c, p)})
	# Groves past the field's edges, thicker the further out.
	for g in GROVES:
		var side := -1.0 if g % 2 == 0 else 1.0
		var c0 := Vector2(side * (_half_x + 60.0 + n01(g * 3) * (LAND_MARGIN - 120.0)), lerpf(_wall_y + 200.0, _bottom, n01(g * 3 + 1)))
		for j in 3 + g % 4:
			var k := g * 10 + j
			var p := c0 + Vector2((n01(k * 7) - 0.5) * 180.0, (n01(k * 7 + 1) - 0.5) * 120.0)
			out.append({"y": int(p.y) * u, "draw": func(c): _draw_grove_tree(c, p, k)})
	if not run.is_attack():
		_camp_props(out)
	else:
		out.append({"y": int(_wall_y + RAM_FRONT + 20.0) * u, "draw": _draw_ram})
	return out


## An attack's castle is the defender's: its banners are the race's dark cloth with a bone diamond, not the Kingdom's.
func _draw_banner(canvas: CanvasItem, top_mid: Vector2) -> void:
	if not run.is_attack():
		super(canvas, top_mid)
		return
	var w := 26.0
	var h := 58.0
	var cloth := PackedVector2Array([top_mid + Vector2(-w / 2, 0), top_mid + Vector2(w / 2, 0),
		top_mid + Vector2(w / 2, h), top_mid + Vector2(0, h - 10), top_mid + Vector2(-w / 2, h)])
	_textured(canvas, cloth, "prop_cloth", style.void_color.lerp(region.color(&"mud"), 0.45))
	var c := top_mid + Vector2(0, h * 0.42)
	_poly(canvas, PackedVector2Array([c + Vector2(0, -9), c + Vector2(7, 0), c + Vector2(0, 9), c + Vector2(-7, 0)]), style.bone, 1.0)
	canvas.draw_line(top_mid + Vector2(-w / 2 - 4, 0), top_mid + Vector2(w / 2 + 4, 0), style.iron, 3.0)


func _draw_grove_tree(canvas: CanvasItem, p: Vector2, k: int) -> void:
	var s := at(p)
	if not _visible(canvas, s, 160.0):
		return
	if k % 3 == 0:
		_draw_pine(canvas, s, k)
	else:
		_draw_tree(canvas, s, k)


## The attackers' camp behind its palisade: posts with openings where the lanes come out, tents, banners at the
## openings, fires, a war drum and two siege engines, in their land's colors.
func _camp_props(out: Array[Dictionary]) -> void:
	var u := CombatSim.UNITS_PER_PX
	var gaps: Array[float] = []
	for l in run.config.lanes:
		gaps.append(float(run.lane_x(l)))
	var x := -_half_x - LAND_MARGIN * 0.5
	var post := 0
	while x <= _half_x + LAND_MARGIN * 0.5:
		var gap := false
		for gx in gaps:
			gap = gap or absf(x - gx) < PALISADE_GAP
		if not gap:
			var p := Vector2(x, _palisade_y + sin(x * 0.01) * 14.0)
			var k := post
			out.append({"y": int(p.y) * u, "draw": func(c): _draw_palisade_post(c, p, k)})
		x += PALISADE_STEP
		post += 1
	for k in TENTS:
		var p := Vector2((n01(k * 23 + 1) - 0.5) * 2.0 * (_half_x - 60.0), _palisade_y + 130.0 + n01(k * 23 + 2) * (CAMP_DEPTH - 130.0))
		for gx in gaps:
			if absf(p.x - gx) < 90.0:
				p.x += 180.0 * (1.0 if p.x >= gx else -1.0)
		out.append({"y": int(p.y) * u, "draw": func(c): _draw_tent(c, p, k)})
	for gx in gaps:
		for side in [-1.0, 1.0]:
			var p := Vector2(gx + side * (PALISADE_GAP + 10.0), _palisade_y + 30.0)
			out.append({"y": int(p.y) * u, "draw": func(c): _draw_war_banner(c, p)})
		var f := Vector2(gx + 160.0, _palisade_y + 150.0)
		out.append({"y": int(f.y) * u, "draw": func(c): _draw_campfire(c, f, int(gx))})
	for p in [Vector2(-_half_x + 120.0, _palisade_y + 120.0), Vector2(_half_x * 0.5, _palisade_y + 220.0)]:
		out.append({"y": int(p.y) * u, "draw": func(c): _draw_engine(c, p)})
	var drum := Vector2(-_half_x * 0.37, _palisade_y + 110.0)
	out.append({"y": int(drum.y) * u, "draw": func(c): _draw_drum(c, drum)})


func _draw_brazier(canvas: CanvasItem, p: Vector2, fire := Color.TRANSPARENT) -> void:
	if fire.a == 0.0:
		fire = style.grace
	var s := at(p)
	if not _visible(canvas, s):
		return
	Depth.cast(canvas, style, s, 12.0, 46.0, 0.8)
	_poly(canvas, PackedVector2Array([s + Vector2(-4, 0), s + Vector2(4, 0), s + Vector2(3, -34), s + Vector2(-3, -34)]), style.iron)
	_poly(canvas, PackedVector2Array([s + Vector2(-16, -46), s + Vector2(16, -46), s + Vector2(10, -32), s + Vector2(-10, -32)]), style.iron.darkened(0.2))
	Depth.shade_post(canvas, style, s, 8.0, 34.0)
	_flame(canvas, s + Vector2(-6, -46), 18.0, fire, int(p.x))
	_flame(canvas, s + Vector2(6, -46), 22.0, fire, int(p.x) + 3)
	canvas.draw_circle(s + Vector2(0, -56), 26.0, Color(fire, 0.12))
	view.note_light(canvas, s + Vector2(0, 30), BRAZIER_LIGHT, fire)


func _draw_stakes(canvas: CanvasItem, p: Vector2) -> void:
	var s := at(p)
	if not _visible(canvas, s):
		return
	Depth.cast(canvas, style, s, 40.0, 30.0, 0.7)
	_beam(canvas, s + Vector2(-40, 0), s + Vector2(40, -6), style.wood_dark, 7.0)
	for j in 4:
		var foot := s + Vector2(-30 + j * 20, -2 - j * 1.5)
		var lean := 18.0 if j % 2 == 0 else -18.0
		_beam(canvas, foot + Vector2(-lean * 0.4, 8), foot + Vector2(lean, -34), style.wood, 5.0, "prop_wood_face")
		canvas.draw_colored_polygon(PackedVector2Array([foot + Vector2(lean - 2.5, -32), foot + Vector2(lean * 1.25, -42),
			foot + Vector2(lean + 2.5, -32)]), style.wood_light)


func _draw_palisade_post(canvas: CanvasItem, p: Vector2, k: int) -> void:
	var s := at(p)
	if not _visible(canvas, s):
		return
	TerrainArt.draw_prop(canvas, "prop_stake_post", s, region.color(&"wood").lerp(style.wood_dark, 0.4), Vector2.ONE * (1.0 + n01(k) * 0.25))


func _draw_tent(canvas: CanvasItem, p: Vector2, k: int) -> void:
	var s := at(p)
	if not _visible(canvas, s):
		return
	var w := 70.0 + n01(k) * 30.0
	var h := 60.0 + n01(k + 1) * 20.0
	Depth.cast(canvas, style, s, w * 0.6, h, 0.8)
	var hide := region.color(&"hide").lerp(region.color(&"hide_dark"), n01(k + 2))
	var peak := s + Vector2(0, -h)
	_textured(canvas, PackedVector2Array([s + Vector2(-w / 2.0, 0), peak, s + Vector2(0, 4)]), "prop_cloth", hide.lightened(0.1))
	_textured(canvas, PackedVector2Array([s + Vector2(0, 4), peak, s + Vector2(w / 2.0, 0)]), "prop_cloth", hide.darkened(0.25))
	_poly(canvas, PackedVector2Array([s + Vector2(-9, 3), s + Vector2(0, -h * 0.55), s + Vector2(9, 3)]), style.void_color, 1.0)
	_beam(canvas, peak + Vector2(0, 2), peak + Vector2(0, -16), style.wood_dark, 3.0)
	_poly(canvas, PackedVector2Array([peak + Vector2(0, -16), peak + Vector2(18, -12), peak + Vector2(0, -7)]), region.color(&"pennant_a"), 1.0)


func _draw_war_banner(canvas: CanvasItem, p: Vector2) -> void:
	var s := at(p)
	if not _visible(canvas, s, 200.0):
		return
	Depth.cast(canvas, style, s, POST_SHADOW_HALF_WIDTH, 120.0, POST_SHADOW_STRENGTH)
	_beam(canvas, s, s + Vector2(0, -128), region.color(&"wood_dark"), 5.0, "prop_wood_face")
	canvas.draw_line(s + Vector2(-16, -124), s + Vector2(16, -124), style.iron, 3.0)
	var cloth := PackedVector2Array([s + Vector2(-14, -124), s + Vector2(14, -124), s + Vector2(14, -62), s + Vector2(0, -74), s + Vector2(-14, -62)])
	_textured(canvas, cloth, "prop_cloth", region.color(&"pennant_a").darkened(0.15))
	canvas.draw_colored_polygon(PackedVector2Array([s + Vector2(-7, -112), s + Vector2(7, -112), s + Vector2(0, -88)]), region.color(&"pennant_b"))
	for side in [-1.0, 1.0]:
		TerrainArt.draw_prop(canvas, "prop_bones", s + Vector2(side * 12, -132), region.color(&"bone"), Vector2.ONE * 0.35)


func _draw_campfire(canvas: CanvasItem, p: Vector2, seed: int) -> void:
	var s := at(p)
	if not _visible(canvas, s):
		return
	var fire := region.color(&"fire")
	for j in 5:
		var a := TAU * j / 5.0
		TerrainArt.draw_prop(canvas, "prop_boulder_%d" % (j % 2), s + Vector2(cos(a) * 20, sin(a) * 12), style.stone, Vector2.ONE * 0.3)
	_flame(canvas, s + Vector2(-6, 0), 26.0, fire, seed)
	_flame(canvas, s + Vector2(7, 2), 20.0, region.color(&"fire_red"), seed + 5)
	canvas.draw_circle(s + Vector2(0, -12), 34.0, Color(fire, 0.1))
	view.note_light(canvas, s, FIRE_LIGHT, fire)


func _draw_engine(canvas: CanvasItem, p: Vector2) -> void:
	var s := at(p)
	if not _visible(canvas, s, 200.0):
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
	var view_rect := ArenaView.screen_rect(canvas).grow(200.0)
	var foot_y := at(Vector2(0, _wall_y)).y
	if foot_y - GATEHOUSE_HEIGHT - ROOF_HEIGHT > view_rect.end.y or foot_y + 200.0 < view_rect.position.y:
		return
	var stage := wall_stage()
	var height: float = WALL_STAGE_HEIGHT[stage]
	if stronghold != null:
		height = maxf(height, STRONGHOLD_MIN_HEIGHT)
	var top := foot_y - height
	var reach := _half_x + LAND_MARGIN
	for wall in [Rect2(-reach, _wall_y - WALL_THICK, reach - GATE_HALF + 10.0, WALL_THICK),
			Rect2(GATE_HALF - 10.0, _wall_y - WALL_THICK, reach - GATE_HALF + 10.0, WALL_THICK)]:
		var a := at(Vector2(wall.position.x, _wall_y)).x
		var b := at(Vector2(wall.end.x, _wall_y)).x
		if stronghold != null:
			stronghold.segment(canvas, wall, maxf(height, STRONGHOLD_MIN_HEIGHT), view_rect)
			continue
		if stage == 1:
			_block(canvas, wall, height, style.wood_light, style.wood, 0.0, true)
			var sx := a
			while sx < b:
				if sx > view_rect.position.x and sx < view_rect.end.x:
					_poly(canvas, PackedVector2Array([Vector2(sx, top), Vector2(sx + LEAF_PLANK * 0.5, top - LEAF_PLANK * 1.2),
						Vector2(sx + LEAF_PLANK, top)]), style.wood_dark, 1.0)
				sx += LEAF_PLANK
			canvas.draw_rect(Rect2(a, top + 18.0, b - a, 5.0), style.wood_dark)
			continue
		var face := style.keep_light.lightened(0.1) if stage == 3 else style.keep_light
		_block(canvas, wall, height, face, style.keep_stone, 1.5)
		_merlons(canvas, at(wall.position).x, at(Vector2(wall.end.x, wall.position.y)).x, top, view_rect)
		canvas.draw_rect(Rect2(a, top + 14.0, b - a, 5.0), style.keep_light.lightened(0.12))
		var x := a + 60.0
		while x < b - 40.0:
			if x > view_rect.position.x and x < view_rect.end.x:
				_poly(canvas, _rect(Rect2(x - 4.0, top + 40.0, 8.0, 36.0)), style.void_color, 1.0)
			x += WALL_SLIT_STEP
	if levels.get("watchtower", 0) > 0:
		# The Watchtower's towers on both sides of the gate, in the look of its level.
		for side in [-1.0, 1.0]:
			for k in watch_towers_per_side():
				var foot := at(Vector2(side * (GATE_HALF + WATCH_FIRST + k * WATCH_STEP), _wall_y + 12.0))
				if foot.x > view_rect.position.x and foot.x < view_rect.end.x:
					_draw_watch_tower(canvas, foot, watch_stage(), int(side) * 7 + k)
	var tx := -reach + 100.0
	while tx < reach and levels.get("watchtower", 0) <= 0 and not is_outpost():
		if absf(tx) > GATE_HALF + 160.0:
			var foot := at(Vector2(tx, _wall_y + 12.0))
			if foot.x > view_rect.position.x and foot.x < view_rect.end.x:
				if stronghold != null:
					stronghold.tower(canvas, foot, WALL_TOWER_WIDTH, WALL_TOWER_HEIGHT, int(tx))
				else:
					_draw_tower(canvas, foot, WALL_TOWER_WIDTH, WALL_TOWER_HEIGHT, int(tx))
					_draw_torch(canvas, foot + Vector2(0, -height * 0.55), int(tx))
		var mid := tx + WALL_TOWER_STEP / 2.0
		var bx := at(Vector2(mid, _wall_y)).x
		if absf(mid) > GATE_HALF + 60.0 and bx > view_rect.position.x and bx < view_rect.end.x:
			_draw_banner(canvas, Vector2(bx, top + 22.0))
			_draw_torch(canvas, Vector2(bx - 70.0, top - 4.0), int(bx))
			_draw_torch(canvas, Vector2(bx + 70.0, top - 4.0), int(bx) + 7)
		tx += WALL_TOWER_STEP
	if levels.get("watchtower", 0) > 0:
		# Banners and torches along the wall between the towers.
		var mx := -reach + 100.0 + WALL_TOWER_STEP / 2.0
		while mx < reach:
			var bx := at(Vector2(mx, _wall_y)).x
			if absf(mx) > GATE_HALF + 60.0 and bx > view_rect.position.x and bx < view_rect.end.x:
				_draw_banner(canvas, Vector2(bx, top + 22.0))
				_draw_torch(canvas, Vector2(bx - 70.0, top - 4.0), int(bx))
				_draw_torch(canvas, Vector2(bx + 70.0, top - 4.0), int(bx) + 7)
			mx += WALL_TOWER_STEP
	_draw_gatehouse(canvas)


## The gatehouse: two towers, a battlemented front block, an arch with the portcullis down, torches and banners.
## Its damage follows the gate's strength: cracks, then fire on the lintel, then a bent portcullis with rubble at its
## foot, at zero a torn away portcullis and a dark gap.
func _draw_gatehouse(canvas: CanvasItem) -> void:
	var foot := at(Vector2(0, _wall_y))
	var strength := gate_ratio() * 100.0
	var lx0 := at(Vector2(-PASSAGE_HALF, _wall_y)).x
	var lx1 := at(Vector2(PASSAGE_HALF, _wall_y)).x
	var view_rect := ArenaView.screen_rect(canvas).grow(300.0)
	var lintel_ground := Rect2(-GATE_HALF, _wall_y - WALL_THICK - 20.0, GATE_HALF * 2.0, WALL_THICK + 20.0)
	var top := foot.y - GATE_LINTEL - 30.0
	if stronghold != null:
		stronghold.segment(canvas, lintel_ground, GATE_LINTEL + 30.0, view_rect)
	elif _bare_gate():
		pass
	elif _small_gate():
		_block(canvas, lintel_ground, GATE_LINTEL * 0.55, style.wood_light, style.wood, 0.0, true)
	else:
		_block(canvas, lintel_ground, GATE_LINTEL + 30.0, style.keep_light, style.keep_stone, 1.5)
		_merlons(canvas, at(Vector2(-GATE_HALF, _wall_y)).x + 6.0, at(Vector2(GATE_HALF, _wall_y)).x - 6.0, top, view_rect)
	var half := (lx1 - lx0) / 2.0
	var arch := PackedVector2Array([Vector2(lx0, foot.y), Vector2(lx0, foot.y - GATE_ARCH + 30.0)])
	for k in 11:
		var a := PI + PI * k / 10.0
		arch.append(Vector2(foot.x + cos(a) * half, foot.y - GATE_ARCH + 30.0 + sin(a) * 34.0))
	arch.append(Vector2(lx1, foot.y - GATE_ARCH + 30.0))
	arch.append(Vector2(lx1, foot.y))
	_poly(canvas, arch, style.void_color, 0.0)
	var grille := Rect2(lx0 + 4, foot.y - GATE_ARCH + 4.0, lx1 - lx0 - 8, GATE_ARCH - 4.0)
	var wstage := wall_stage()
	if stronghold != null:
		# The race's leaf, breached and hanging by its strength, under the race's frame; the cracks, fire and rubble follow.
		stronghold.leaf(canvas, grille, strength)
		stronghold.frame(canvas, foot, half, GATE_ARCH)
	else:
		if _bare_gate() or _small_gate():
			_draw_gate_posts(canvas, foot, half)
		else:
			_gate_frame(canvas, foot, half, GATE_ARCH - half, 14.0, style.keep_light)
		if wstage > 0:
			_draw_gate_leaf(canvas, grille, wstage, strength)
	if stronghold != null:
		pass
	elif wstage == 1 or wstage == 2:
		# A timber or iron-bound leaf has no portcullis; its damage is the leaf's own (below the cracks and fire).
		if strength > 0.0 and strength < BROKEN_BELOW:
			for k in 4:
				var gx := grille.position.x + grille.size.x * (0.2 + k * 0.2)
				canvas.draw_line(Vector2(gx, foot.y - 6.0 - k * 6.0), Vector2(gx + 6.0, foot.y - 34.0 - k * 4.0), style.void_color, 6.0)
	elif strength > 0.0:
		if strength < BROKEN_BELOW:
			# Bent and holed: the portcullis sags to one side and its lower bars are gone.
			grille.position.y += 10.0
			TerrainArt.draw_portcullis(canvas, grille, style.iron.darkened(0.25))
			for k in 4:
				var gx := grille.position.x + grille.size.x * (0.2 + k * 0.2)
				canvas.draw_line(Vector2(gx, foot.y - 6.0 - k * 6.0), Vector2(gx + 6.0, foot.y - 34.0 - k * 4.0), style.void_color, 6.0)
		else:
			TerrainArt.draw_portcullis(canvas, grille, style.iron)
	elif wstage == 0 or wstage == 3:
		# Fallen: only stubs of the portcullis hang under the arch.
		var stub := Rect2(grille.position, Vector2(grille.size.x, grille.size.y * 0.3))
		TerrainArt.draw_portcullis(canvas, stub, style.iron.darkened(0.35))
	for side in [-1.0, 1.0]:
		var tf := at(Vector2(side * (GATE_HALF - 30.0), _wall_y + 16.0))
		var tower_h := GATEHOUSE_HEIGHT
		if stronghold != null:
			stronghold.tower(canvas, tf, GATE_TOWER_WIDTH, GATEHOUSE_HEIGHT, int(side * 31))
		elif _bare_gate():
			tower_h = GATE_ARCH + 30.0
			tf = Vector2(foot.x + side * (half + 22.0), foot.y)
		elif _small_gate():
			tower_h = GATEHOUSE_HEIGHT * SMALL_GATE_PERCENT / 100.0
			_draw_timber_tower(canvas, tf, GATE_TOWER_WIDTH * SMALL_GATE_PERCENT / 100.0, tower_h, int(side * 31))
		else:
			_draw_tower(canvas, tf, GATE_TOWER_WIDTH, GATEHOUSE_HEIGHT, int(side * 31))
		_draw_banner(canvas, tf + Vector2(0, -tower_h * 0.6))
		_draw_torch(canvas, Vector2(foot.x + side * (half + 26.0), foot.y - GATE_ARCH * 0.62), int(side * 9) + 4)
	if strength < CRACKS_BELOW:
		var cracks := 3 if strength >= BROKEN_BELOW else 6
		for k in cracks:
			TerrainArt.draw_prop(canvas, "prop_wall_crack", Vector2(foot.x + (-110 + (k % 3) * 100) + (k / 3) * 40, foot.y - 40.0 - (k % 2) * 60.0 - (k / 3) * 30.0),
				style.ink, Vector2.ONE * GATE_CRACK_SCALE)
	if strength < FIRE_BELOW:
		var fire := region.color(&"fire")
		var lintel := foot.y - GATE_ARCH - 4.0
		# Soot over the arch, then the fire on the lintel and up on the battlements.
		canvas.draw_set_transform(Vector2(foot.x, lintel - 20.0), 0.0, Vector2(1.0, 0.45))
		canvas.draw_circle(Vector2.ZERO, GATE_SOOT_RADIUS, Color(style.ink, GATE_SOOT_ALPHA))
		canvas.draw_set_transform(Vector2.ZERO)
		for k in 5:
			_flame(canvas, Vector2(foot.x - 92 + k * 46, lintel - (k % 2) * 10.0), GATE_FLAME + (k % 2) * 10, fire, k * 5)
		for k in 3:
			_flame(canvas, Vector2(foot.x - 60 + k * 60, top + 4.0), GATE_FLAME * 0.8, fire, k * 7 + 2)
		view.note_light(canvas, Vector2(foot.x, foot.y + 40.0), GATE_FIRE_LIGHT, fire)
	if strength < BROKEN_BELOW:
		for k in 5:
			TerrainArt.draw_prop(canvas, "prop_rubble", Vector2(foot.x - 120 + k * 60, foot.y + 10 + (k % 2) * 8), style.keep_stone, Vector2.ONE * 0.9)


## A frontier gate's two tall posts and the lintel log across them (Fort 0 and 1), in the wall's timber.
func _draw_gate_posts(canvas: CanvasItem, foot: Vector2, half: float) -> void:
	var h := GATE_ARCH + 30.0
	for side in [-1.0, 1.0]:
		var x: float = foot.x + side * (half + 4.0)
		_beam(canvas, Vector2(x, foot.y), Vector2(x, foot.y - h), style.wood_dark, 16.0, "prop_wood_face")
		_poly(canvas, PackedVector2Array([Vector2(x - 8.0, foot.y - h), Vector2(x, foot.y - h - 14.0), Vector2(x + 8.0, foot.y - h)]), style.wood_light, 1.0)
	_beam(canvas, Vector2(foot.x - half - 8.0, foot.y - h + 18.0), Vector2(foot.x + half + 8.0, foot.y - h + 18.0), style.wood, 12.0)


## A small timber gate tower (Fort 1): a plank body on a log frame under a hip roof.
func _draw_timber_tower(canvas: CanvasItem, foot: Vector2, w: float, h: float, variant: int) -> void:
	var body := Rect2(foot.x - w / 2.0, foot.y - h, w, h)
	TerrainArt.draw_wood_face(canvas, body, style.wood, 1.0)
	canvas.draw_rect(Rect2(body.position.x, body.position.y, w * 0.3, h), Color(style.wood_light, 0.25))
	canvas.draw_rect(body, style.ink, false, OUTLINE)
	_poly(canvas, PackedVector2Array([Vector2(body.position.x - 8.0, body.position.y), Vector2(foot.x, body.position.y - h * 0.22),
		Vector2(body.end.x + 8.0, body.position.y)]), style.wood_dark)
	_poly(canvas, _rect(Rect2(foot.x - 7.0, foot.y - h * 0.62, 14.0, h * 0.2)), style.void_color, 1.0)
	_draw_torch(canvas, Vector2(foot.x + (w / 2.0 + 10.0) * (1.0 if variant > 0 else -1.0), foot.y - h * 0.45), variant)


## A Watchtower tower at `stage` (1 a timber lookout on its platform, 2 a stone tower with a crenellated top, 3 the
## tall tower with iron bands, a banner and a torch), standing on `foot` (screen).
func _draw_watch_tower(canvas: CanvasItem, foot: Vector2, stage: int, variant: int) -> void:
	if stronghold != null:
		stronghold.tower(canvas, foot, WATCH_WIDTH[stage], WATCH_HEIGHT[stage], variant)
		return
	var w: float = WATCH_WIDTH[stage]
	var h: float = WATCH_HEIGHT[stage]
	var body := Rect2(foot.x - w / 2.0, foot.y - h, w, h)
	var view_rect := ArenaView.screen_rect(canvas).grow(200.0)
	if stage == 1:
		TerrainArt.draw_wood_face(canvas, body, style.wood, 1.0)
		canvas.draw_rect(Rect2(body.position.x, body.position.y, w * 0.3, h), Color(style.wood_light, 0.25))
		canvas.draw_rect(Rect2(body.end.x - w * 0.3, body.position.y, w * 0.3, h), Color(style.ink, 0.28))
		canvas.draw_rect(body, style.ink, false, OUTLINE)
		for k in 2:
			canvas.draw_rect(Rect2(body.position.x, body.position.y + h * (0.35 + 0.3 * k), w, 5.0), style.wood_dark)
		var deck := Rect2(body.position.x - 12.0, body.position.y - 8.0, w + 24.0, 12.0)
		canvas.draw_rect(deck, style.wood_light)
		canvas.draw_rect(deck, style.ink, false, 1.5)
		for k in 5:
			var px := deck.position.x + 3.0 + k * (deck.size.x - 6.0) / 4.0
			canvas.draw_line(Vector2(px, deck.position.y), Vector2(px, deck.position.y - 22.0), style.wood_dark, 4.0)
		canvas.draw_line(Vector2(deck.position.x, deck.position.y - 20.0), Vector2(deck.end.x, deck.position.y - 20.0), style.wood_dark, 4.0)
		return
	_stone_rect(canvas, body, style.keep_stone if stage == 2 else style.keep_light.darkened(0.08), variant)
	canvas.draw_rect(Rect2(body.position.x, body.position.y, w * 0.3, h), Color(style.keep_light, 0.28))
	canvas.draw_rect(Rect2(body.end.x - w * 0.3, body.position.y, w * 0.3, h), Color(style.ink, 0.28))
	canvas.draw_rect(body, style.ink, false, OUTLINE)
	for k in 3:
		canvas.draw_rect(Rect2(body.position.x, body.position.y + h * (0.3 + 0.25 * k), w,
			6.0 if stage == 3 else 4.0), style.iron.lightened(0.1) if stage == 3 else Color(style.keep_light, 0.35))
	_poly(canvas, _rect(Rect2(foot.x - 4.0, body.position.y + h * 0.45, 8.0, 34.0)), style.void_color, 1.0)
	var crown := Rect2(body.position.x - 8.0, body.position.y - 10.0, w + 16.0, 12.0)
	canvas.draw_rect(crown, style.keep_light)
	canvas.draw_rect(crown, style.ink, false, 1.5)
	_merlons(canvas, crown.position.x, crown.end.x, crown.position.y, view_rect)
	if stage == 3:
		_draw_banner(canvas, foot + Vector2(0, -h * 0.55))
		_draw_torch(canvas, Vector2(foot.x, crown.position.y - 6.0), variant + 3)


## The gate's leaf behind the portcullis for the wall's stage: planks (1), planks with iron straps (2), iron plate with
## rivets (3). `rect` is the passage (screen); at zero strength only its top third hangs.
func _draw_gate_leaf(canvas: CanvasItem, rect: Rect2, stage: int, strength: float) -> void:
	var leaf := rect
	if strength <= 0.0:
		leaf.size.y *= 0.3
	if stage >= 3:
		canvas.draw_rect(leaf, style.iron.darkened(0.2))
		var y := leaf.position.y + 6.0
		while y < leaf.end.y - 4.0:
			var x := leaf.position.x + 8.0
			while x < leaf.end.x - 4.0:
				canvas.draw_circle(Vector2(x, y), LEAF_RIVET, style.iron.lightened(0.15))
				x += LEAF_STRAP_STEP
			y += LEAF_STRAP_STEP
	else:
		canvas.draw_rect(leaf, style.wood)
		var px := leaf.position.x + LEAF_PLANK
		while px < leaf.end.x:
			canvas.draw_line(Vector2(px, leaf.position.y), Vector2(px, leaf.end.y), style.wood_dark, 2.0)
			px += LEAF_PLANK
		if stage == 2:
			var sy := leaf.position.y + LEAF_STRAP_STEP * 0.5
			while sy < leaf.end.y - LEAF_STRAP:
				canvas.draw_rect(Rect2(leaf.position.x, sy, leaf.size.x, LEAF_STRAP), style.iron)
				sy += LEAF_STRAP_STEP
	canvas.draw_line(Vector2(rect.get_center().x, leaf.position.y), Vector2(rect.get_center().x, leaf.end.y), style.ink, 3.0)
	canvas.draw_rect(leaf, style.ink, false, 1.5)


## The footing the Watchtower's archers stand on, one under each spot the sim put them at, in the wall's material.
func _draw_archer_post(canvas: CanvasItem, spot: Vector2) -> void:
	var ground := Rect2(spot - POST_HALF, POST_HALF * 2.0)
	if watch_stage() == 1:
		_block(canvas, ground, POST_HEIGHT, style.wood_light, style.wood, 0.0, true)
	else:
		_block(canvas, ground, POST_HEIGHT, style.keep_light, style.keep_stone, 1.5)


# --- The Kingdom's pennant on its soldiers ---

## ArenaView.fighter_marks: a small pennant in the Kingdom's crimson with its gold diamond on a pole at the back of
## each of the Kingdom's soldiers (not the leader: the character has its own ring and HUD). Drawn before the body
## (`behind`) when the soldier faces the camera, after it when it faces away, so it always sits on the back.
func draw_fighter_mark(canvas: CanvasItem, i: int, f: FighterState, feet: Vector2, behind: bool) -> void:
	if not run.allies.has(i) or f.status == FighterState.Status.KO or f.is_tombstone():
		return
	var facing := Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE
	if (facing.y > 0.0) != behind:
		return
	var back := -signf(facing.x) if absf(facing.x) > 0.1 else 1.0
	var h := FIGURE_HEIGHT * f.stats.size_percent() / 100.0
	var base := feet + Vector2(back * PENNANT_BACK, -h * 0.45)
	var top := feet + Vector2(back * (PENNANT_BACK + 2.0), -h - PENNANT_OVER)
	canvas.draw_line(base, top, style.ink, 4.0)
	canvas.draw_line(base, top, style.wood_light, 2.0)
	var wave := 0.0 if _reduced() else sin(_tick() * PENNANT_FLUTTER_SPEED + i) * PENNANT_FLUTTER
	var w := PENNANT_SIZE.x
	var hh := PENNANT_SIZE.y
	var cloth := PackedVector2Array([top + Vector2(0, 2), top + Vector2(back * w, 4 + wave), top + Vector2(back * w * 0.8, hh * 0.55 + wave),
		top + Vector2(back * w, hh + wave), top + Vector2(0, hh)])
	canvas.draw_colored_polygon(cloth, style.banner.lightened(0.08))
	canvas.draw_polyline(cloth + PackedVector2Array([cloth[0]]), style.ink, 1.5)
	var d := top + Vector2(back * w * 0.42, hh * 0.55 + wave * 0.5)
	canvas.draw_colored_polygon(PackedVector2Array([d + Vector2(0, -5), d + Vector2(4, 0), d + Vector2(0, 5), d + Vector2(-4, 0)]), style.grace)
	canvas.draw_circle(top, 3.0, style.grace)


# --- The battering ram (attack sieges) ---

## Where the swing is, -0.3 (the log thrust in, landed) to 1 (pulled all the way back), at `tick`.
func ram_swing(tick: int) -> float:
	var ph := float(posmod(tick - ram_origin, maxi(ram_beat, 2))) / float(maxi(ram_beat, 2))
	if ph < RAM_PULL_SHARE:
		return sin(ph / RAM_PULL_SHARE * PI * 0.5)
	if ph < RAM_LAND:
		return lerpf(1.0, -0.3, (ph - RAM_PULL_SHARE) / (RAM_LAND - RAM_PULL_SHARE))
	return lerpf(-0.3, 0.0, (ph - RAM_LAND) / (1.0 - RAM_LAND))


## Our ram at the gate: a hide roofed frame on wheels seen from behind, its log swinging out of the front under an
## iron head. Drawn once the scene has brought it up (`ram_origin`) and while the gate stands.
func _draw_ram(canvas: CanvasItem) -> void:
	if ram_origin < 0 or run.gate_milli <= 0:
		return
	var s := at(Vector2(0, _wall_y + RAM_FRONT * 0.6))
	if not _visible(canvas, s, 200.0):
		return
	var sw := ram_swing(_tick())
	var hx := RAM_HALF.x
	var y0 := s.y + RAM_HALF.y
	var y1 := s.y - RAM_HALF.y
	var wood := style.wood
	var hide := style.wood_light.lerp(style.banner, 0.3)
	Depth.cast(canvas, style, s + Vector2(0, RAM_HALF.y), hx, RAM_HEIGHT, 0.8)
	# Wheels on both sides.
	for side in [-1.0, 1.0]:
		for yy in [y0 - 6.0, y1 + 10.0]:
			canvas.draw_circle(Vector2(s.x + side * (hx + 2.0), yy), 12.0, style.ink)
			canvas.draw_circle(Vector2(s.x + side * (hx + 2.0), yy), 9.5, style.wood_dark)
			canvas.draw_circle(Vector2(s.x + side * (hx + 2.0), yy), 3.0, style.iron)
	# The frame: posts at the corners and the roof, two slopes of hide meeting at a ridge.
	for side in [-1.0, 1.0]:
		_beam(canvas, Vector2(s.x + side * (hx - 6.0), y0), Vector2(s.x + side * (hx - 6.0), y0 - RAM_HEIGHT * 0.7), style.wood_dark, 9.0, "prop_wood_face")
	var eave_back := y0 - RAM_HEIGHT * 0.7
	var eave_front := y1 - RAM_HEIGHT * 0.7
	var ridge := RAM_HEIGHT * 0.3
	_textured(canvas, PackedVector2Array([Vector2(s.x - hx, eave_back), Vector2(s.x, eave_back - ridge), Vector2(s.x, eave_front - ridge), Vector2(s.x - hx, eave_front)]), "prop_cloth", hide.lightened(0.08))
	_textured(canvas, PackedVector2Array([Vector2(s.x, eave_back - ridge), Vector2(s.x + hx, eave_back), Vector2(s.x + hx, eave_front), Vector2(s.x, eave_front - ridge)]), "prop_cloth", hide.darkened(0.18))
	# Shields along the front eave and the back gable's dark opening.
	for k in 5:
		var m := Vector2(s.x - hx + 12.0 + k * (hx * 2.0 - 24.0) / 4.0, eave_back + 8.0)
		canvas.draw_circle(m, 8.0, style.ink)
		canvas.draw_circle(m, 6.5, style.banner if k % 2 == 0 else style.iron)
	canvas.draw_line(Vector2(s.x - hx, eave_back), Vector2(s.x, eave_back - ridge), style.ink, 2.0)
	canvas.draw_line(Vector2(s.x, eave_back - ridge), Vector2(s.x + hx, eave_back), style.ink, 2.0)
	# The log out of the roof's front under its iron head, and the glint on the landing.
	var front := Vector2(s.x, eave_front - ridge + 6.0)
	var head := Vector2(s.x, eave_front - ridge - 14.0 + sw * RAM_PULL)
	_beam(canvas, front, head, wood, 20.0, "prop_wood_face")
	canvas.draw_circle(head, 15.0, style.ink)
	canvas.draw_circle(head, 13.0, style.iron)
	canvas.draw_circle(head + Vector2(-3, -3), 5.0, style.iron.lightened(0.3))
	if sw < -0.1:
		canvas.draw_circle(head + Vector2(0, -8.0), 22.0, Color(style.grace_pale, 0.35))


# --- The defender's side of the field (attack sieges) ---

## The race's god on its shrine (the land's shrine prop), before the wall.
func _draw_shrine(canvas: CanvasItem, p: Vector2) -> void:
	var s := at(p)
	if not _visible(canvas, s, 200.0):
		return
	Depth.cast(canvas, style, s, 30.0, 70.0, 0.8)
	TerrainArt.draw_prop(canvas, "prop_shrine_%s" % run.race_id, s, Color.WHITE, Vector2.ONE * 1.3, false)
	view.note_light(canvas, s + Vector2(0, 30), BRAZIER_LIGHT, stronghold.c.glow)


## One of the two pieces beside the gate: the race's motif in place of the Kingdom's brazier.
func _draw_defender_piece(canvas: CanvasItem, p: Vector2, i: int) -> void:
	var s := at(p)
	if not _visible(canvas, s, 200.0):
		return
	var keys: Array = DEFENDER_CLUTTER[stronghold.look]
	Depth.cast(canvas, style, s, 34.0, 50.0, 0.8)
	var tint := Color.WHITE
	if stronghold.look in [&"troll", &"dragonkin", &"skeleton"]:
		tint = stronghold.c.rock.lightened(0.15)
	if stronghold.look == &"demon":
		_flame(canvas, s + Vector2(0, -2), 26.0, stronghold.c.ember, i)
	TerrainArt.draw_prop(canvas, keys[i % keys.size()], s, tint, Vector2.ONE * 1.5)
	if stronghold.look == &"troll":
		stronghold._crystal(canvas, s + Vector2(10, -16), 5.0, 28.0, stronghold.c.crystal)


func _draw_defender_clutter(canvas: CanvasItem, p: Vector2, k: int) -> void:
	var s := at(p)
	if not _visible(canvas, s):
		return
	var keys: Array = DEFENDER_CLUTTER[stronghold.look]
	var key: String = keys[k % keys.size()]
	Depth.cast(canvas, style, s, 26.0, 36.0, 0.7)
	var tint := region.color(&"wood").lerp(style.wood_dark, 0.4) if key == "prop_stake_post" else Color.WHITE
	if key.begins_with("prop_boulder") or key == "prop_headstone":
		tint = stronghold.c.rock.lightened(0.1)
	TerrainArt.draw_prop(canvas, key, s, tint, Vector2.ONE * (1.0 + n01(k) * 0.3), key in ["prop_stake_post", "prop_boulder_0", "prop_boulder_1", "prop_headstone", "prop_spike"])


# --- The territory behind the wall (defending a territory) ---

## What stands on the land behind a frontier outpost's wall: the Kingdom's banners beside the road, the race land's motif in
## clumps, and the territory's own piece by kind (farmland a hayfield, forest trees, hills boulders, a shrine its god,
## a market town its stalls, a capital its hall). Tall things only: the wall hides what is low and close.
func _outpost_props(out: Array[Dictionary]) -> void:
	var u := CombatSim.UNITS_PER_PX
	var base := _wall_y - WALL_THICK
	for side in [-1.0, 1.0]:
		var p := Vector2(side * (GATE_HALF + 70.0), base - OUTPOST_BACK * 0.5)
		out.append({"y": int(p.y) * u, "draw": func(c): _draw_pole_banner(c, p)})
	for k in OUTPOST_CLUTTER:
		var p := Vector2((n01(k * 13 + 5) - 0.5) * 2.0 * (_half_x + 200.0), base - OUTPOST_BACK - n01(k * 13 + 6) * OUTPOST_DEPTH)
		if absf(p.x) < OUTPOST_ROAD_HALF + 50.0:
			p.x += 220.0 * (1.0 if p.x >= 0.0 else -1.0)
		out.append({"y": int(p.y) * u, "draw": func(c): _draw_land_clutter(c, p, k)})
	var kind := str(levels.get("kind", ""))
	for k in 6:
		var p := Vector2((-1.0 if k % 2 == 0 else 1.0) * (OUTPOST_ROAD_HALF + 150.0 + (k / 2) * 190.0), base - OUTPOST_BACK - 40.0 - n01(k + 40) * 200.0)
		match kind:
			"farmland":
				out.append({"y": int(p.y) * u, "draw": func(c): _draw_haystack(c, p, k)})
			"forest":
				out.append({"y": int(p.y) * u, "draw": func(c): _draw_grove_tree(c, p, k)})
			"hills":
				out.append({"y": int(p.y) * u, "draw": func(c): _draw_big_rock(c, p, k)})
			"market_town":
				if k < 4:
					out.append({"y": int(p.y) * u, "draw": func(c): _draw_stall(c, p, k)})
			"shrine":
				if k < 2:
					var q := Vector2(p.x * 1.3, p.y - 30.0)
					out.append({"y": int(q.y) * u, "draw": func(c): _draw_land_shrine(c, q)})
	if kind == "capital":
		var hall := Vector2(0, base - OUTPOST_BACK - 150.0)
		out.append({"y": int(hall.y) * u, "draw": func(c): _draw_hall(c, hall)})


func _draw_pole_banner(canvas: CanvasItem, p: Vector2) -> void:
	var s := at(p)
	if not _visible(canvas, s, 200.0):
		return
	Depth.cast(canvas, style, s, POST_SHADOW_HALF_WIDTH, 120.0, POST_SHADOW_STRENGTH)
	_beam(canvas, s, s + Vector2(0, -132), style.wood_dark, 5.0, "prop_wood_face")
	_draw_banner(canvas, s + Vector2(0, -128))


func _draw_land_clutter(canvas: CanvasItem, p: Vector2, k: int) -> void:
	var s := at(p)
	if not _visible(canvas, s):
		return
	var keys: Array = DEFENDER_CLUTTER.get(land_look, DEFENDER_CLUTTER[&"goblin"])
	var key: String = keys[k % keys.size()]
	Depth.cast(canvas, style, s, 26.0, 36.0, 0.7)
	var tint := land.color(&"wood").lerp(style.wood_dark, 0.4) if key == "prop_stake_post" else Color.WHITE
	if key.begins_with("prop_boulder") or key == "prop_headstone":
		tint = land.color(&"rocks").lightened(0.1)
	TerrainArt.draw_prop(canvas, key, s, tint, Vector2.ONE * (1.0 + n01(k) * 0.3), key in ["prop_stake_post", "prop_boulder_0", "prop_boulder_1", "prop_headstone", "prop_spike"])


func _draw_haystack(canvas: CanvasItem, p: Vector2, k: int) -> void:
	var s := at(p)
	if not _visible(canvas, s):
		return
	var hay := land.color(&"hide").lightened(0.3)
	var w := 54.0 + n01(k) * 16.0
	Depth.cast(canvas, style, s, w * 0.6, 60.0, 0.7)
	_poly(canvas, PackedVector2Array([s + Vector2(-w / 2.0, 0), s + Vector2(-w * 0.36, -34), s + Vector2(0, -62), s + Vector2(w * 0.36, -34),
		s + Vector2(w / 2.0, 0)]), hay)
	for j in 4:
		canvas.draw_line(s + Vector2(-w * 0.3 + j * w * 0.2, -4), s + Vector2(-w * 0.2 + j * w * 0.12, -50 + j * 6), hay.darkened(0.25), 1.5)
	canvas.draw_line(s + Vector2(-w * 0.2, -22), s + Vector2(w * 0.2, -22), land.color(&"wood_dark"), 3.0)


func _draw_big_rock(canvas: CanvasItem, p: Vector2, k: int) -> void:
	var s := at(p)
	if not _visible(canvas, s, 200.0):
		return
	Depth.cast(canvas, style, s, 40.0, 70.0, 0.7)
	TerrainArt.draw_prop(canvas, "prop_boulder_%d" % (k % 2), s, land.color(&"rocks").lightened(0.12), Vector2.ONE * (1.7 + n01(k) * 0.5), true)


func _draw_stall(canvas: CanvasItem, p: Vector2, k: int) -> void:
	var s := at(p)
	if not _visible(canvas, s):
		return
	Depth.cast(canvas, style, s, 44.0, 70.0, 0.7)
	for side in [-1.0, 1.0]:
		_beam(canvas, s + Vector2(side * 38.0, 0), s + Vector2(side * 38.0, -62), style.wood_dark, 5.0, "prop_wood_face")
	var cloth := land.color(&"pennant_a") if k % 2 == 0 else land.color(&"pennant_b")
	_textured(canvas, PackedVector2Array([s + Vector2(-46, -62), s + Vector2(46, -62), s + Vector2(52, -42), s + Vector2(-52, -42)]), "prop_cloth", cloth)
	_poly(canvas, _rect(Rect2(s.x - 36.0, s.y - 24.0, 72.0, 24.0)), style.wood, 1.5)
	TerrainArt.draw_prop(canvas, "prop_camp_barrel", s + Vector2(54, 2), Color.WHITE, Vector2.ONE * 0.8, false)


func _draw_land_shrine(canvas: CanvasItem, p: Vector2) -> void:
	var s := at(p)
	if not _visible(canvas, s, 200.0):
		return
	Depth.cast(canvas, style, s, 30.0, 70.0, 0.8)
	TerrainArt.draw_prop(canvas, "prop_shrine_%s" % land_look, s, Color.WHITE, Vector2.ONE * 1.3, false)
	view.note_light(canvas, s + Vector2(0, 30), BRAZIER_LIGHT, land.color(&"fire"))


## A capital's hall: a long timber-and-stone block with a hip roof and the Kingdom's banners on its face.
func _draw_hall(canvas: CanvasItem, p: Vector2) -> void:
	var s := at(p)
	if not _visible(canvas, s, 400.0):
		return
	_block(canvas, Rect2(p.x - 230.0, p.y - 40.0, 460.0, 80.0), 150.0, style.keep_light, style.keep_stone, 1.5)
	var top := s.y - 150.0
	_poly(canvas, PackedVector2Array([Vector2(s.x - 250.0, top), Vector2(s.x - 190.0, top - 54.0), Vector2(s.x + 190.0, top - 54.0), Vector2(s.x + 250.0, top)]), style.banner.darkened(0.35))
	for side in [-1.0, 1.0]:
		_draw_banner(canvas, Vector2(s.x + side * 120.0, top + 36.0))
	_poly(canvas, _rect(Rect2(s.x - 22.0, s.y - 84.0, 44.0, 84.0)), style.void_color, 1.5)
