extends RefCounted
## The throne room, drawn (The castle, step 1): the keep's great hall in the courtyard's own stone. One light: tall
## windows in the west wall throw shafts across the floor and braziers answer them (the sample sheet's 1A); a dais
## and the throne at the far end under the family's one long banner (1C); the castle table in the middle with the
## castle model showing the Kingdom's real building levels; the roll's book on a lectern; the Steward from the NPC
## cast. Props are low-poly renders (art/castle/, `CastleArt`), shadows along the one light (`Depth`), pools of
## light through the view's `note_light`. Every colour comes from ArtStyle. Same calls as the placeholder had:
## `draw_ground`, `props`, `highlight`.

const ArenaView := preload("res://scripts/game/arena_view.gd")

## The two looks the sample sheet left open, each flipped here by one constant: the light (`window` by day, the
## braziers answering, or `dusk`, the braziers the key light) and the banner (`long`, one drop, or `pair`).
const LIGHT := &"window"
const BANNER := &"long"
const LIGHTS := {
	&"window": {"ambient": Color(0.6, 0.62, 0.72), "shaft": 0.09, "pool": Color(0.8, 0.88, 1.0), "pool_radius": 150.0, "fire_radius": 120.0},
	&"dusk": {"ambient": Color(0.42, 0.44, 0.58), "shaft": 0.05, "pool": Color(0.45, 0.55, 0.85), "pool_radius": 90.0, "fire_radius": 210.0},
}
## Where the windows are in the west wall (a share of the room's depth), and how far their light reaches.
const WINDOWS := [0.2, 0.47, 0.74]
const SHAFT_REACH := 520.0
const SHAFT_HALF := 26.0
const SHAFT_DROP := 0.28
const POOLS := 3
## The braziers' places (world pixels): two by the dais, one by the table.
const BRAZIERS := [Vector2(-150, -262), Vector2(215, -262), Vector2(-230, 120)]
const BRAZIER_HEIGHT := 40.0
const STONE := 64.0
const WALL_HEIGHT := 78.0
const TABLE_DRAW_SCALE := 1.0
const SHADOWS := {"throne": [96.0, 70.0], "brazier": [14.0, 40.0], "lectern": [28.0, 26.0], "steward": [20.0, 0.0]}

var layout: ThroneRoomLayout
var style: ArtStyle
var view: ArenaView
var figures := NpcFigures.new()
## The station the character stands at (its id), lit while it is.
var highlight: StringName = &""
## Where the character is (the Steward looks up when it is near).
var watch_at := Vector2.ZERO
var watching := false
## The Kingdom's buildings: id to level, as the castle table shows them.
var levels := {}
## Whether the Great Tree's tapestry hangs (a level 30 account) and a point waits (a leaf on the door).
var tree_shown := false
var points_waiting := false
var tree_ranks := {}


func _init(room: ThroneRoomLayout, art: ArtStyle, arena_view: ArenaView) -> void:
	layout = room
	style = art
	view = arena_view


func ambient() -> Color:
	return LIGHTS[LIGHT].ambient


func at(p: Vector2) -> Vector2:
	return view.to_screen(Vector2i(p * CombatSim.UNITS_PER_PX))


func _tick() -> int:
	return view.sim.tick if view and view.sim else 0


func _quad(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([at(r.position), at(Vector2(r.end.x, r.position.y)), at(r.end), at(Vector2(r.position.x, r.end.y))])


func _window_y(share: float) -> float:
	return layout.bounds.position.y + layout.bounds.size.y * share


func draw_ground(canvas: CanvasItem) -> void:
	var b := Rect2(layout.bounds)
	# The paving, stone by stone.
	var top_left := at(b.position)
	var bottom_right := at(b.end)
	var cell := Vector2(STONE, STONE * ArenaView.Y_SCALE)
	var row := 0
	var y := top_left.y
	while y < bottom_right.y - 0.01:
		var col := 0
		var x := top_left.x
		var h := minf(cell.y, bottom_right.y - y)
		while x < bottom_right.x - 0.01:
			var w := minf(cell.x, bottom_right.x - x)
			TerrainArt.draw_floor(canvas, Rect2(x, y, w, h), row * 7 + col * 3 + (row * col) % 5,
				style.keep_stone.lightened(0.1 + 0.04 * float((row + col) % 3)), Vector2(w / cell.x, h / cell.y), &"slab")
			x += cell.x
			col += 1
		y += cell.y
		row += 1
	# A carpet from the door to the dais, with a darker border.
	var rug := Rect2(-34, layout.throne.end.y, 68, layout.door.position.y - layout.throne.end.y)
	canvas.draw_colored_polygon(_quad(rug.grow(4)), style.banner.darkened(0.55))
	canvas.draw_colored_polygon(_quad(rug), style.banner.darkened(0.2))
	canvas.draw_colored_polygon(_quad(Rect2(rug.position.x + 5, rug.position.y, 3, rug.size.y)), Color(style.grace_dark, 0.7))
	canvas.draw_colored_polygon(_quad(Rect2(rug.end.x - 8, rug.position.y, 3, rug.size.y)), Color(style.grace_dark, 0.7))
	# The door in the south wall, an arch of dark wood.
	var d := Rect2(layout.door)
	canvas.draw_colored_polygon(_quad(d), style.ink)
	canvas.draw_colored_polygon(_quad(Rect2(d.position.x, d.position.y, d.size.x, 6.0)), style.wood_dark)
	if points_waiting:
		PassivePiece.draw_leaf(canvas, at(Vector2(d.get_center().x, d.position.y - 22.0)) , 12.0, style.stamina.lightened(0.2))
	_draw_shafts(canvas)


## The windows' light falling across the floor, in three fading strips.
func _draw_shafts(canvas: CanvasItem) -> void:
	if ViewSettings.reduced_effects_on():
		return
	var strength: float = LIGHTS[LIGHT].shaft
	var x0 := float(layout.bounds.position.x)
	for share in WINDOWS:
		var cy := _window_y(share)
		for k in 3:
			var reach := SHAFT_REACH * (1.0 - 0.22 * k)
			var half := SHAFT_HALF * (1.0 - 0.12 * k)
			var pts := PackedVector2Array([at(Vector2(x0, cy - half)), at(Vector2(x0, cy + half)),
				at(Vector2(x0 + reach, cy + half + reach * SHAFT_DROP)), at(Vector2(x0 + reach, cy - half + reach * SHAFT_DROP))])
			canvas.draw_colored_polygon(pts, Color(style.grace_pale.lerp(Color.WHITE, 0.5), strength * (1.0 - 0.28 * k)))


## The windows' light as pools for the scene light (`ArenaView.light_scene`'s sources): a few along each shaft.
func light_sources() -> Array:
	var out := []
	if ViewSettings.reduced_effects_on():
		return out
	var cfg: Dictionary = LIGHTS[LIGHT]
	var x0 := float(layout.bounds.position.x)
	for share in WINDOWS:
		var cy := _window_y(share)
		for k in POOLS:
			var reach := SHAFT_REACH * (0.15 + 0.3 * k)
			out.append({"pos": at(Vector2(x0 + reach, cy + reach * SHAFT_DROP)), "radius": float(cfg.pool_radius) * (1.0 - 0.15 * k),
				"color": cfg.pool, "h": 0})
	return out


func props() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var b := layout.bounds
	out.append({"y": b.position.y * CombatSim.UNITS_PER_PX, "draw": _draw_back_wall})
	out.append({"y": (b.position.y + 40) * CombatSim.UNITS_PER_PX, "draw": _draw_dais})
	out.append({"y": (b.position.y + 41) * CombatSim.UNITS_PER_PX, "draw": _draw_tapestry})
	for i in BRAZIERS.size():
		var p: Vector2 = BRAZIERS[i]
		out.append({"y": int(p.y) * CombatSim.UNITS_PER_PX, "draw": func(canvas: CanvasItem): _draw_brazier(canvas, p)})
	out.append({"y": layout.steward.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_steward})
	out.append({"y": layout.table.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_table})
	out.append({"y": layout.roll.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_lectern})
	out.append({"y": layout.map_table.end.y * CombatSim.UNITS_PER_PX, "draw": _draw_map_table})
	return out


## The north wall's face and cap, the west wall's top with its tall windows, and a cold shadow at the foot.
func _draw_back_wall(canvas: CanvasItem) -> void:
	var b := Rect2(layout.bounds)
	var a := at(b.position)
	var c := at(Vector2(b.end.x, b.position.y))
	var face := Rect2(a.x, a.y - WALL_HEIGHT, c.x - a.x, WALL_HEIGHT)
	TerrainArt.draw_face(canvas, face, 3, style.keep_stone.lightened(0.15), 1.0)
	Depth.shade_face(canvas, style, face)
	canvas.draw_rect(Rect2(a.x, a.y - 8.0, c.x - a.x, 8.0), Color(style.ink, 0.35))
	TerrainArt.draw_caps(canvas, Rect2(a.x - 30.0, a.y - WALL_HEIGHT - 14.0, c.x - a.x + 60.0, 14.0), style.keep_stone.lightened(0.25), Vector2(48, 14))
	# The west wall: its top as a strip down the left edge, with a pale bay for each window.
	var d := at(Vector2(b.position.x, b.end.y))
	canvas.draw_rect(Rect2(a.x - 30.0, a.y - WALL_HEIGHT, 30.0, d.y - a.y + WALL_HEIGHT), style.keep_stone.darkened(0.15))
	canvas.draw_rect(Rect2(a.x - 30.0, a.y - WALL_HEIGHT, 30.0, d.y - a.y + WALL_HEIGHT), Color(style.ink, 0.25), false, 1.5)
	var lit: Color = Color(0.62, 0.78, 1.0) if LIGHT == &"window" else Color(0.34, 0.42, 0.7)
	for share in WINDOWS:
		var p := at(Vector2(b.position.x, _window_y(share)))
		canvas.draw_rect(Rect2(p.x - 24.0, p.y - 38.0, 18.0, 44.0), style.ink)
		canvas.draw_rect(Rect2(p.x - 22.0, p.y - 36.0, 14.0, 40.0), lit)
		view.note_light(canvas, p + Vector2(4, 0), 60.0, lit)


## The Great Tree's tapestry: a woven tree in the hall's banner red with its trunk in bone and five boughs, each in its
## branch's colour (ArtStyle), a bough growing fuller with the ranks in it. Hangs on the north wall; only a level 30
## account sees it.
func _draw_tapestry(canvas: CanvasItem) -> void:
	if not tree_shown:
		return
	var cfg: PassiveTreeConfig = PassiveEffects.CONFIG
	var r := Rect2(layout.tree)
	var base := at(Vector2(r.get_center().x, layout.bounds.position.y))
	var cloth := Rect2(base.x - 40.0, base.y - WALL_HEIGHT + 6.0, 80.0, 66.0)
	canvas.draw_rect(cloth, style.banner.darkened(0.15))
	canvas.draw_rect(cloth, style.grace_dark, false, 2.0)
	canvas.draw_rect(Rect2(cloth.position.x - 4.0, cloth.position.y - 5.0, cloth.size.x + 8.0, 4.0), style.wood_dark)
	var root := Vector2(cloth.get_center().x, cloth.end.y - 6.0)
	var crown := Vector2(cloth.get_center().x, cloth.position.y + 22.0)
	canvas.draw_line(root, crown, style.bone, 3.0)
	var ids := cfg.branch_ids()
	for k in ids.size():
		var ranks := 0
		for pid in cfg.passives_of(ids[k]):
			ranks += int(tree_ranks.get(str(pid), 0))
		var color: Color = style.get(str(cfg.branch(ids[k]).color))
		var spread := (float(k) - 2.0) / 2.0
		var tip := crown + Vector2(spread * 30.0, -12.0 + absf(spread) * 8.0)
		canvas.draw_line(crown + Vector2(0, 14.0 - 3.0 * absf(spread)), tip, color, 2.0)
		canvas.draw_circle(tip, 3.0 + 5.0 * float(ranks) / 25.0, color)
	if highlight == &"tree":
		canvas.draw_rect(cloth.grow(5.0), Color(style.grace, 0.85), false, 2.5)


func _draw_dais(canvas: CanvasItem) -> void:
	var key := "throne_long" if BANNER == &"long" else "throne_pair"
	var foot := at(Vector2(0, layout.bounds.position.y + 14))
	Depth.cast(canvas, style, foot + Vector2(0, 26), SHADOWS.throne[0], SHADOWS.throne[1], 0.6)
	CastleArt.draw_prop(canvas, key, foot)
	if highlight == &"throne":
		var t := Rect2(layout.throne)
		canvas.draw_polyline(PackedVector2Array(_quad(t) + PackedVector2Array([at(t.position)])), Color(style.grace, 0.85), 2.5)


## A brazier on its tripod: a shadow, the model, a flame light that answers the windows.
func _draw_brazier(canvas: CanvasItem, p: Vector2) -> void:
	var s := at(p)
	Depth.cast(canvas, style, s, SHADOWS.brazier[0], SHADOWS.brazier[1], 0.8)
	CastleArt.draw_prop(canvas, "brazier", s)
	var flick := 1.0
	if not ViewSettings.reduced_effects_on():
		flick = 1.0 + 0.06 * sin(float(_tick()) * 0.19 + p.x)
	view.note_light(canvas, s + Vector2(0, -BRAZIER_HEIGHT), float(LIGHTS[LIGHT].fire_radius) * flick, style.grace)


func _draw_steward(canvas: CanvasItem) -> void:
	var origin := Vector2(layout.steward.get_center().x, layout.steward.end.y)
	var t := _tick()
	var life := figures.live(&"steward", origin, watch_at, watching, highlight == &"steward", t)
	var p := at(origin + life.offset)
	Depth.cast(canvas, style, p, SHADOWS.steward[0], figures.height(&"steward") * 0.55)
	figures.draw(canvas, &"steward", p, life.toward, life.act, t, life.walk)


func _draw_table(canvas: CanvasItem) -> void:
	var t := Rect2(layout.table)
	var c := at(t.get_center()) + Vector2(0, 8)
	var half := CastleArt.TABLE_SIZE.x * 0.5 * TABLE_DRAW_SCALE
	Depth.cast(canvas, style, c + Vector2(0, 28), half * 0.85, 34.0, 0.55)
	CastleArt.draw_table(canvas, c, levels, TABLE_DRAW_SCALE)
	# Light falls on the model, as on a map table.
	view.note_light(canvas, c + Vector2(0, -20), 100.0, style.grace_pale)
	if highlight == &"table":
		canvas.draw_polyline(PackedVector2Array(_quad(t.grow(4)) + PackedVector2Array([at(t.grow(4).position)])), Color(style.grace, 0.85), 2.5)


func _draw_map_table(canvas: CanvasItem) -> void:
	var r := Rect2(layout.map_table)
	var p := at(r.get_center() + Vector2(0, r.size.y * 0.3))
	Depth.cast(canvas, style, p + Vector2(0, 10), 62.0, 30.0, 0.55)
	CastleArt.draw_prop(canvas, "map_table", p)
	view.note_light(canvas, p + Vector2(0, -20), 80.0, style.grace_pale)
	if highlight == &"map":
		canvas.draw_polyline(PackedVector2Array(_quad(r.grow(4)) + PackedVector2Array([at(r.grow(4).position)])), Color(style.grace, 0.85), 2.5)


func _draw_lectern(canvas: CanvasItem) -> void:
	var r := Rect2(layout.roll)
	var p := at(r.get_center() + Vector2(0, r.size.y * 0.4))
	Depth.cast(canvas, style, p, SHADOWS.lectern[0], SHADOWS.lectern[1], 0.7)
	CastleArt.draw_prop(canvas, "lectern", p)
	if highlight == &"roll":
		canvas.draw_polyline(PackedVector2Array(_quad(r.grow(6)) + PackedVector2Array([at(r.grow(6).position)])), Color(style.grace, 0.85), 2.5)
