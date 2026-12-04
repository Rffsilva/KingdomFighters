extends RefCounted
## The castle's named places as buildings (courtyard look pass 2026-11-14, view only): each stop stands before a
## building whose front faces the street, in the castle's three roof colors (red tile for the keep and towers, slate
## for stone buildings, thatch for timber ones). The Tavern, the Clock tower, the Barracks, the Herald's tower, the
## sally port and the Descent are drawn here; the Smithy, the Armory and the Bank keep their own painters (with a
## roof from `Buildings`). The stop's counter, lectern and NPC are drawn by the painter in front of the building.

const ArenaView := preload("res://scripts/game/arena_view.gd")
const Buildings := preload("res://scripts/game/courtyard_buildings.gd")

const TAVERN_BASE := 24.0
const TAVERN_WALL := 78.0
const TAVERN_ROOF := 48.0
const BARRACKS_BASE := 22.0
const BARRACKS_WALL := 86.0
const BARRACKS_ROOF := 46.0
const CLOCK_WING := 66.0
const CLOCK_TOWER_WALL := 168.0
const CLOCK_TOWER_ROOF := 64.0
const HERALD_WIDTH := 124.0
const HERALD_BODY := 150.0
const HERALD_BALCONY := 92.0
const PORT_WALL := 108.0
const DESCENT_WALL := 124.0


static func props(p) -> Array[Dictionary]:
	var layout: CourtyardLayout = p.layout
	var u := CombatSim.UNITS_PER_PX
	var out: Array[Dictionary] = []
	var tavern := Rect2(layout.tavern)
	out.append({"y": tavern.end.y * u, "draw": func(c): _tavern(p, c, tavern)})
	var cookhouse := Rect2(layout.cookhouse)
	out.append({"y": cookhouse.end.y * u, "draw": func(c): _cookhouse(p, c, cookhouse)})
	var clock := Rect2(layout.clock_tower)
	out.append({"y": clock.end.y * u, "draw": func(c): _clock_tower(p, c, clock)})
	var barracks := Rect2(layout.barracks)
	out.append({"y": barracks.end.y * u, "draw": func(c): _barracks(p, c, barracks)})
	var herald := Rect2(layout.herald_tower)
	out.append({"y": herald.end.y * u, "draw": func(c): _herald(p, c, herald)})
	var port := Rect2(layout.port)
	out.append({"y": port.end.y * u, "draw": func(c): _port(p, c, port)})
	var descent := Rect2(layout.descent)
	out.append({"y": descent.end.y * u, "draw": func(c): _descent(p, c, descent)})
	return out


## The front face's bottom-left and bottom-right on screen.
static func _foot(p, r: Rect2) -> Array[Vector2]:
	return [p.at(Vector2(r.position.x, r.end.y)), p.at(r.end)]


## A timber building: a stone base under planks and half-timbering, `wall` tall in all.
static func _timber(p, canvas: CanvasItem, r: Rect2, base: float, wall: float) -> void:
	var style: ArtStyle = p.style
	p._block(canvas, r, wall, style.wood_light, style.wood, 0.0, true)
	var f := _foot(p, r)
	var w: float = f[1].x - f[0].x
	# Half timbering: dark posts and a rail between the floors, braces in the end bays.
	var post := 5.0
	var bays := maxi(2, int(w / 46.0))
	for k in bays + 1:
		var x: float = f[0].x + w * k / bays
		canvas.draw_rect(Rect2(x - post / 2.0, f[0].y - wall, post, wall - base), style.wood_dark)
	canvas.draw_rect(Rect2(f[0].x, f[0].y - wall, w, 4.0), style.wood_dark)
	canvas.draw_rect(Rect2(f[0].x, f[0].y - base - 4.0, w, 4.0), style.wood_dark)
	for k in [0, bays - 1]:
		var x0: float = f[0].x + w * k / bays
		var x1: float = f[0].x + w * (k + 1) / bays
		canvas.draw_line(Vector2(x0, f[0].y - base - 4.0), Vector2(x1, f[0].y - wall + 4.0), style.wood_dark, 3.0)
	# The stone base.
	var face := Rect2(f[0].x, f[0].y - base, w, base)
	TerrainArt.draw_face(canvas, face, int(r.position.x / 64.0), style.keep_stone, 1.0)
	Depth.shade_face(canvas, style, face)
	canvas.draw_rect(face, style.ink, false, 1.5)


## A stone building, `wall` tall, with courses.
static func _stone(p, canvas: CanvasItem, r: Rect2, wall: float) -> void:
	var style: ArtStyle = p.style
	p._block(canvas, r, wall, style.keep_light, style.keep_stone, 1.5)


static func _chimney(p, canvas: CanvasItem, base: Vector2, height: float, smoke := true) -> void:
	var style: ArtStyle = p.style
	p._stone_rect(canvas, Rect2(base.x - 11.0, base.y - height, 22.0, height), style.keep_stone, int(base.x))
	canvas.draw_rect(Rect2(base.x - 14.0, base.y - height - 5.0, 28.0, 7.0), style.keep_light)
	canvas.draw_rect(Rect2(base.x - 14.0, base.y - height - 5.0, 28.0, 7.0), style.ink, false, 1.5)
	if smoke:
		for k in 3:
			var n := fmod(p._tick() * 0.006 + k * 0.33, 1.0)
			canvas.draw_circle(Vector2(base.x + sin(n * 6.0 + k) * 6.0 + n * 14.0, base.y - height - 12.0 - n * 54.0), 6.0 + n * 8.0,
				Color(style.staggered, 0.32 * (1.0 - n)))


static func _tavern(p, canvas: CanvasItem, r: Rect2) -> void:
	var style: ArtStyle = p.style
	var f := _foot(p, r)
	if not p._in_view(canvas, Rect2(f[0].x - 40.0, f[0].y - 200.0, f[1].x - f[0].x + 80.0, 220.0), 40.0):
		return
	_timber(p, canvas, r, TAVERN_BASE, TAVERN_WALL)
	var w: float = f[1].x - f[0].x
	Buildings.door(p, canvas, Vector2(f[0].x + w * 0.3, f[0].y), 28.0, 44.0)
	Buildings.window(p, canvas, Vector2(f[0].x + w * 0.62, f[0].y - 22.0), 22.0, 28.0, true, false)
	Buildings.window(p, canvas, Vector2(f[0].x + w * 0.62, f[0].y - 56.0), 18.0, 18.0, true, false)
	Buildings.window(p, canvas, Vector2(f[0].x + w * 0.3, f[0].y - 56.0), 18.0, 18.0, true, false)
	_chimney(p, canvas, Vector2(f[1].x - 26.0, f[0].y - TAVERN_WALL - 20.0), 44.0)
	Buildings.roof(p, canvas, r, TAVERN_WALL, TAVERN_ROOF, Buildings.THATCH, 12.0)
	# The hanging dice sign: an iron bracket from the corner and a board with two dice.
	var bracket := Vector2(f[1].x + 2.0, f[0].y - 62.0)
	canvas.draw_line(bracket, bracket + Vector2(26.0, -2.0), style.iron, 3.0)
	canvas.draw_line(bracket + Vector2(26.0, -2.0), bracket + Vector2(26.0, 6.0), style.iron, 2.0)
	var board := Rect2(bracket + Vector2(8.0, 6.0), Vector2(36.0, 26.0))
	p._textured(canvas, p._rect(board), "prop_wood_top", style.wood_light, 1.5)
	for k in 2:
		var d := Rect2(board.position + Vector2(5.0 + k * 15.0, 5.0 + k * 3.0), Vector2(13.0, 13.0))
		canvas.draw_rect(d, style.bone)
		canvas.draw_rect(d, style.ink, false, 1.2)
		canvas.draw_circle(d.get_center(), 1.6, style.ink)
		if k == 1:
			canvas.draw_circle(d.position + Vector2(3.5, 3.5), 1.3, style.ink)
			canvas.draw_circle(d.end - Vector2(3.5, 3.5), 1.3, style.ink)
	if p.highlight == &"gambler":
		canvas.draw_rect(Rect2(f[0].x, f[0].y - TAVERN_WALL, w, TAVERN_WALL), Color(style.grace, 0.5), false, 2.0)


## The Cookhouse (the Cook's building in the Work yards, 2026-12-04): the Tavern's timber and thatch with a wide door
## toward the hearth in front of it, two lit windows and two chimneys, one smoking.
static func _cookhouse(p, canvas: CanvasItem, r: Rect2) -> void:
	var style: ArtStyle = p.style
	var f := _foot(p, r)
	if not p._in_view(canvas, Rect2(f[0].x - 40.0, f[0].y - 200.0, f[1].x - f[0].x + 80.0, 220.0), 40.0):
		return
	_timber(p, canvas, r, TAVERN_BASE, TAVERN_WALL)
	var w: float = f[1].x - f[0].x
	Buildings.door(p, canvas, Vector2(f[0].x + w * 0.5, f[0].y), 36.0, 46.0)
	for share in [0.17, 0.83]:
		Buildings.window(p, canvas, Vector2(f[0].x + w * share, f[0].y - 28.0), 20.0, 26.0, true, false)
	_chimney(p, canvas, Vector2(f[0].x + 30.0, f[0].y - TAVERN_WALL - 20.0), 52.0)
	_chimney(p, canvas, Vector2(f[1].x - 30.0, f[0].y - TAVERN_WALL - 20.0), 44.0, false)
	Buildings.roof(p, canvas, r, TAVERN_WALL, TAVERN_ROOF, Buildings.THATCH, 12.0)
	if p.highlight == &"hearth" or p.highlight == &"feast":
		canvas.draw_rect(Rect2(f[0].x, f[0].y - TAVERN_WALL, w, TAVERN_WALL), Color(style.grace, 0.5), false, 2.0)


static func _barracks(p, canvas: CanvasItem, r: Rect2) -> void:
	var style: ArtStyle = p.style
	var f := _foot(p, r)
	if not p._in_view(canvas, Rect2(f[0].x - 40.0, f[0].y - 200.0, f[1].x - f[0].x + 80.0, 220.0), 40.0):
		return
	_timber(p, canvas, r, BARRACKS_BASE, BARRACKS_WALL)
	var w: float = f[1].x - f[0].x
	# A double door in the middle with the crossed swords over it, a window each side.
	Buildings.door(p, canvas, Vector2(f[0].x + w * 0.5, f[0].y), 46.0, 50.0)
	TerrainArt.draw_prop(canvas, "prop_crossed_swords", Vector2(f[0].x + w * 0.5, f[0].y - 56.0), Color.WHITE, Vector2.ONE, false)
	for share in [0.17, 0.83]:
		Buildings.window(p, canvas, Vector2(f[0].x + w * share, f[0].y - 28.0), 20.0, 26.0, true, false)
	_chimney(p, canvas, Vector2(f[0].x + 24.0, f[0].y - BARRACKS_WALL - 22.0), 40.0, false)
	Buildings.roof(p, canvas, r, BARRACKS_WALL, BARRACKS_ROOF, Buildings.THATCH, 12.0)
	# Banners hang from the eave at each end.
	for x in [f[0].x + 10.0, f[1].x - 10.0]:
		p._draw_banner(canvas, Vector2(x, f[0].y - BARRACKS_WALL + 6.0))


static func _clock_tower(p, canvas: CanvasItem, r: Rect2) -> void:
	var style: ArtStyle = p.style
	var f := _foot(p, r)
	if not p._in_view(canvas, Rect2(f[0].x - 40.0, f[0].y - 330.0, f[1].x - f[0].x + 80.0, 350.0), 40.0):
		return
	# The low wing across the front, in stone under slate, then the tower rising from its middle.
	_stone(p, canvas, r, CLOCK_WING)
	var w: float = f[1].x - f[0].x
	Buildings.door(p, canvas, Vector2(f[0].x + w * 0.2, f[0].y), 24.0, 38.0, true)
	Buildings.window(p, canvas, Vector2(f[0].x + w * 0.82, f[0].y - 20.0), 18.0, 26.0, true, true)
	Buildings.roof(p, canvas, r, CLOCK_WING, 34.0, Buildings.SLATE, 10.0)
	var tw := 78.0
	var tower := Rect2(r.get_center().x - tw / 2.0, r.position.y + 6.0, tw, 44.0)
	_stone(p, canvas, tower, CLOCK_TOWER_WALL)
	var tf := _foot(p, tower)
	var mid: float = (tf[0].x + tf[1].x) / 2.0
	var face_c := Vector2(mid, tf[0].y - CLOCK_TOWER_WALL * 0.62)
	p._clock_face(canvas, face_c, 24.0, float(p._tick()) * 0.02)
	canvas.draw_arc(face_c, 27.0, 0.0, TAU, 24, style.ink, 2.0)
	Buildings.window(p, canvas, Vector2(mid, tf[0].y - CLOCK_TOWER_WALL * 0.2), 12.0, 30.0, false, true)
	Buildings.window(p, canvas, Vector2(mid, tf[0].y - CLOCK_TOWER_WALL + 34.0), 14.0, 22.0, true, true)
	Buildings.roof(p, canvas, tower, CLOCK_TOWER_WALL, CLOCK_TOWER_ROOF, Buildings.SLATE, 8.0)
	if p.highlight == &"timeline":
		canvas.draw_rect(Rect2(f[0].x, f[0].y - CLOCK_WING, w, CLOCK_WING), Color(style.grace, 0.5), false, 2.0)


## The Herald's tower: a round tower with a balcony and the Online door and sign at its foot.
static func _herald(p, canvas: CanvasItem, r: Rect2) -> void:
	var style: ArtStyle = p.style
	var base := Vector2(r.get_center().x, r.end.y)
	var foot: Vector2 = p.at(base)
	if not p._in_view(canvas, Rect2(foot.x - 90.0, foot.y - 300.0, 180.0, 320.0), 40.0):
		return
	p._draw_tower(canvas, foot, HERALD_WIDTH, HERALD_BODY, int(base.x))
	# The balcony: a plank ring around the tower with a rail and posts.
	var y := foot.y - HERALD_BALCONY
	var ring := PackedVector2Array([Vector2(foot.x - HERALD_WIDTH / 2.0 - 16.0, y), Vector2(foot.x + HERALD_WIDTH / 2.0 + 16.0, y),
		Vector2(foot.x + HERALD_WIDTH / 2.0 + 8.0, y + 16.0), Vector2(foot.x - HERALD_WIDTH / 2.0 - 8.0, y + 16.0)])
	p._textured(canvas, ring, "prop_wood_top", style.wood_light, 1.5)
	canvas.draw_line(ring[3], ring[2], style.wood_dark, 4.0)
	var n := 7
	for k in n + 1:
		var x: float = lerpf(ring[0].x + 4.0, ring[1].x - 4.0, float(k) / n)
		canvas.draw_line(Vector2(x, y + 14.0), Vector2(x, y - 20.0), style.wood_dark, 3.0)
	canvas.draw_line(Vector2(ring[0].x + 4.0, y - 20.0), Vector2(ring[1].x - 4.0, y - 20.0), style.wood, 4.0)
	# A plain door at the tower's foot, and the Online sign hung on the balcony rail.
	Buildings.door(p, canvas, foot, 34.0, 52.0)
	var look: Dictionary = p.DOOR_LOOKS[&"online"]
	p._draw_door_sign(canvas, foot + Vector2(0, -HERALD_BALCONY - 6.0), look, p.highlight == &"online")
	p._draw_pennant(canvas, foot + Vector2(-HERALD_WIDTH / 2.0 - 10.0, -HERALD_BALCONY - 30.0), look.board)
	p._draw_pennant(canvas, foot + Vector2(HERALD_WIDTH / 2.0 + 10.0, -HERALD_BALCONY - 30.0), look.board)


## The sally port: a small gate in the west wall, a watch fire beside it.
static func _port(p, canvas: CanvasItem, r: Rect2) -> void:
	var style: ArtStyle = p.style
	var f := _foot(p, r)
	if not p._in_view(canvas, Rect2(f[0].x - 60.0, f[0].y - 260.0, f[1].x - f[0].x + 120.0, 280.0), 40.0):
		return
	_stone(p, canvas, r, PORT_WALL)
	for x in [r.position.x + 18.0, r.end.x - 18.0]:
		p._block(canvas, Rect2(x - 12.0, r.end.y - 14.0, 24.0, 14.0), PORT_WALL + 14.0, style.keep_light, style.keep_stone, 1.5)
	var view_rect: Rect2 = ArenaView.screen_rect(canvas).grow(120.0)
	Buildings.teeth(p, canvas, f[0].x + 3.0, f[1].x - 3.0, p.at(r.position).y - PORT_WALL, view_rect)
	# A small arched gate in the wall: stone frame, open dark leaves, the sign on a plank over it.
	var foot: Vector2 = p.at(Vector2(r.get_center().x, r.end.y))
	var half := 26.0
	var spring := 34.0
	var gate := Buildings.arch_poly(foot, half, spring)
	p._poly(canvas, gate, style.void_color, 1.0)
	canvas.draw_rect(Rect2(foot.x - half + 3.0, foot.y - 14.0, half * 2.0 - 6.0, 14.0), Color(style.hyperarmor_rim, 0.25))
	p._gate_frame(canvas, foot, half, spring, 12.0, style.keep_light)
	p._open_leaves(canvas, foot, half, spring, style.wood)
	var look: Dictionary = p.DOOR_LOOKS[&"arena"]
	p._draw_door_sign(canvas, foot + Vector2(0, -PORT_WALL - 26.0), look, p.highlight == &"arena")
	# The watch fire: an iron basket on a post at the gate's side.
	for fx in [r.position.x - 6.0, r.end.x + 6.0]:
		p._hall_brazier(canvas, Vector2(fx, r.end.y + 2.0))


## The Descent: a heavy stone mass over a stair mouth, with buttresses, teeth and the great arch.
static func _descent(p, canvas: CanvasItem, r: Rect2) -> void:
	var style: ArtStyle = p.style
	var f := _foot(p, r)
	if not p._in_view(canvas, Rect2(f[0].x - 60.0, f[0].y - 280.0, f[1].x - f[0].x + 120.0, 300.0), 40.0):
		return
	p._block(canvas, r, DESCENT_WALL, style.keep_light.darkened(0.08), style.keep_stone.darkened(0.12), 1.75)
	var view_rect: Rect2 = ArenaView.screen_rect(canvas).grow(120.0)
	Buildings.teeth(p, canvas, f[0].x + 3.0, f[1].x - 3.0, p.at(r.position).y - DESCENT_WALL, view_rect)
	# Two buttresses either side of the arch, standing out of the face.
	for x in [r.position.x + 22.0, r.end.x - 22.0]:
		var b := Rect2(x - 12.0, r.end.y - 16.0, 24.0, 16.0)
		p._block(canvas, b, DESCENT_WALL + 12.0, style.keep_light, style.keep_stone, 1.5)
	p._draw_great_gate(canvas, r)
	for x in [-88.0, 88.0]:
		p._hall_brazier(canvas, Vector2(p.layout.great_gate_x + x, r.end.y - 2.0))
