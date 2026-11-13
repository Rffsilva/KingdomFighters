class_name CourtyardLayout
extends Resource
## Where things stand in the castle courtyard (Kingdom and Online modes), in
## the sim's pixels: the origin is the middle of the original courtyard, y
## grows toward the camera. The castle is wider than the screen (the camera
## scrolls over `bounds`): the dueling ground lies to the left. The walls, the
## fences, the well and the chest are solid (SimConfig.walls); the places the
## character can use are `spots`.
##
## Since 2026-11-04 (Ricardo: "more organic") the bailey is laid out in
## quarters instead of two rows: the keep's steps (the arrival, the Helper,
## the Skill book, the Wardrobe) under the keep and its four gates, the well
## square in the middle with the Armory and the Kingdom Bank on its rim, the
## training yard (the pen, the Trainer, the Weapon Master) to the east, the
## crafting quarter round the forge (the Celestial Blacksmith)
## to the south-west, and the Open World gate in the south wall. Worn paths
## join them (`paths`), paved squares (`plazas`), trees and lamps stand
## between (`dressing`), and bastions break the curtain wall's
## line (`bastions`).

## The ground of the castle, the four yards behind the keep's wall included.
## The sim's arena is as wide as its left and right sides (see half_width);
## the east border is a solid wall past `bounds`.
@export var bounds := Rect2i(-1560, -1060, 2380, 1920)
## The keep's wall along the back of the courtyard. It is low (a gate in it
## leads to each yard); the doors open in it at `door_x`.
@export var keep_wall := Rect2i(-1560, -520, 2380, 70)
## The four doors in the keep's wall: their middle (x). Each is a real gate
## (door_width wide) into the yard behind it: the character walks through.
@export var online_door_x := -720
@export var arena_door_x := -360
## The Duel Pit's door (player vs player duels; AI opponents are in Versus).
@export var duel_pit_door_x := 0
@export var dungeon_door_x := 360
@export var door_width := 120
## How far in front of a door, chest or gate the character can use it.
@export var reach := 70

## The yards behind the keep (2026-10-28): each door leads to a staging area
## of its own, `yard_width` wide, from `yard_top` down to the keep's wall,
## with its handler's lectern at the back. The party gathers there. A solid
## wall `yard_wall` thick stands between two yards.
@export var yard_width := 320
@export var yard_top := -1000
@export var yard_wall := 40
## The Dungeon yard, the gate hall: where the party gathers before it
## descends (the yard of `dungeon_door_x`, see yard_rect).
@export var hall := Rect2i(200, -1000, 320, 480)
## Where the character appears coming back from a dungeon: in front of the
## Gatekeeper, and in front of the door the Dungeon yard opens from.
@export var hall_arrival := Vector2i(360, -760)
@export var spawn_door := Vector2i(360, -400)
## The handlers' lecterns (the NPC stands behind each, to the north), one per
## yard, at the back of it: the Online Herald, the Arena Master, the Pit
## Marshal and the Gatekeeper (dungeon_gate.gd), in front of the great gate in
## the back wall.
@export var herald := Rect2i(-760, -840, 80, 30)
@export var arena_master := Rect2i(-400, -840, 80, 30)
@export var pit_marshal := Rect2i(-40, -840, 80, 30)
@export var gatekeeper := Rect2i(320, -840, 80, 30)
## The great gate's middle (x) in the back wall of the Dungeon yard, and its width.
@export var great_gate_x := 360
@export var great_gate_width := 200
## The Duel Pit yard's two chalk marks (P1, P2): in Online mode a duel starts
## when two players stand on them, like the marks of the dueling ground (the
## same two places in the room's queue, `duel_marks` and these).
@export var pit_marks: Array[Vector2i] = [Vector2i(-80, -700), Vector2i(80, -700)]
## Where the character appears coming back from the Arena or the Duel Pit.
@export var spawn_arena := Vector2i(-360, -760)
@export var spawn_duel_pit := Vector2i(0, -760)

## The training pen: the ground inside its fence, where the fight kit works.
## Its gate is a gap in the left side of the fence, from gate_top to
## gate_bottom (y).
@export var pen := Rect2i(400, -230, 380, 400)
@export var pen_gate_top := -150
@export var pen_gate_bottom := 70
## The gate's two tall posts stand at the gap's ends and stick up this far
## (pixels) over the fence, so the way out is easy to see.
@export var pen_gate_post_extra := 22
@export var fence_thickness := 10
## Fence posts along the fence, this far apart.
@export var fence_post_step := 44
## Where the training dummy stands, inside the pen.
@export var dummy_spot := Vector2i(600, -30)

## The dueling ground to the left: a fenced sand ring where two players fight
## each other for real (Online mode). Its gate is a gap in the right side of
## the fence, from duel_gate_top to duel_gate_bottom (y).
@export var duel_ground := Rect2i(-1480, -240, 640, 560)
@export var duel_gate_top := -40
@export var duel_gate_bottom := 120
## Where the two duelists stand (P1, P2), and how close counts as on a mark.
@export var duel_marks: Array[Vector2i] = [Vector2i(-1300, 40), Vector2i(-1020, 40)]
@export var duel_mark_radius := 38

## The spectator stands north of the dueling ground, against the keep's
## wall (solid, tiers rising toward the wall), and how deep the walkway in
## front of them is: a player standing there can take a seat and watch the
## duel (Online mode).
@export var stands := Rect2i(-1470, -450, 620, 120)
@export var stands_walkway := 48

## The Celestial Blacksmith's counter (he stands behind it, to the north), in
## the crafting quarter west of the forge: upgrade levels with jewels
## (celestial_blacksmith.gd).
@export var blacksmith := Rect2i(-1120, 520, 96, 36)
## The forge at the heart of the crafting quarter (2026-11-04): a stone hearth
## with a chimney between the two smiths' counters. Solid, art only.
@export var forge := Rect2i(-930, 430, 140, 70)

## The Trainer's practice rack (he stands behind it, to the north), in the
## training yard by the pen's gate: where levels are picked and stat points
## reset (trainer in characters_screen.gd).
@export var trainer := Rect2i(190, -180, 96, 36)

## The Helper, a figure standing on the keep's steps west of where the
## character arrives, who teaches the tutorial a level at a time (helper.gd).
## Not solid (Online's server walls don't list him).
@export var helper := Rect2i(-230, -330, 60, 24)

## The Weapon Master (2026-11-03), in the training yard south of the pen's
## gate: a figure by a weapon stand who sets each weapon family's Combo ender
## and Unique (weapon_master.gd). Not solid, like the Helper (Online's server
## walls don't list it).
@export var weapon_master := Rect2i(230, 110, 70, 24)

## The Timeline Manager's counter (2026-11-07; he stands behind it, to the
## north), on the grass west of the Open World gate's apron: rewinds the Open
## World's boss yards (timeline_manager.gd, WorldTimeline). Solid, like the
## Blacksmith's.
@export var timeline := Rect2i(-420, 560, 96, 36)
## The great clock behind his counter's west end: a tall case clock whose
## hands run backward. Solid, art only.
@export var timeline_clock := Rect2i(-416, 528, 26, 18)

## The Gambler's dice table (2026-11-11; she stands behind it, to the north), on the grass east of the Open World
## gate's apron, across from the Timeline Manager: gold for a piece of gear in a chosen slot (gambler.gd). Solid.
@export var gambler := Rect2i(186, 524, 96, 36)

## The Marshal (Battles step 1, 2026-11-11), at his map table in the training yard between the Trainer and the Weapon
## Master: the Kingdom's army, hiring and the sieges (marshal.gd). Not solid, like the Weapon Master. Hidden from
## players until the mode's art lands (Marshal.available()).
@export var marshal := Rect2i(235, -30, 80, 24)
## The Marshal's staging area (Online lanes): the party that stands round his map table rides out together. It holds
## the table's use spot and a little more, so three friends can stand beside each other.
func marshal_yard() -> Rect2i:
	return marshal.grow(reach)
## The throne room's door (The castle step 1), on the keep's steps between the Helper and the Wardrobe: walk up and use
## it to go in (throne_room.gd). Open from level 10 (StopReveal).
@export var throne_door := Rect2i(-20, -405, 60, 30)

## The Wardrobe (2026-10-28), against the keep's wall between the Duel Pit's
## and the Dungeon's gates: opens the Characters screen to pick, edit or
## create a character (wardrobe in characters_screen.gd). Not solid, like the
## Helper (Online's server walls don't list it).
@export var wardrobe := Rect2i(150, -405, 120, 30)

## The Skill book (skill rework 2 step 4, 2026-11-03): a big book on a
## lectern on the keep's steps, south-east of the Helper, where the Skill
## quests' themes are read (the Armory's Skill book tab). Not solid, like the
## Wardrobe.
@export var book := Rect2i(-125, -215, 50, 24)

## The Kingdom Bank (2026-10-25, it was the kingdom chest), on the road from
## the well square to the Open World gate: a stone strongroom, the Kingdom's
## storage as the Armory is the account's (kingdom_bank.gd). Solid.
@export var kingdom_bank := Rect2i(130, 330, 170, 80)

## The Armory (2026-10-25, the gear chest before it): a timber pavilion with
## a weapon rack, an armor stand and the account's chest, on the west rim of
## the well square, on the way to the crafting quarter. It is solid. Its menu is the Equipment and Skills
## screen (gear_chest.gd); it is the account's, the Kingdom Bank is the Kingdom's.
@export var armory := Rect2i(-560, 170, 150, 90)

## The well in the middle of the well square.
@export var well := Rect2i(-175, 105, 110, 70)

## The Open World gate (2026-11-04): a gatehouse in the south curtain wall
## where the road out of the castle starts (the Open World mode, built
## 2026-11-05: the Scrapmoor, docs/design/goblin-lands.md). Two towers flank a passage `open_world_passage`
## wide in its middle, shut at the wall's face by a portcullis
## `open_world_portcullis` deep; the towers and the portcullis are solid
## (open_world_walls). The character uses it from `open_world_spot`, the
## passage and the ground north of it; while `open_world_open` is false it
## is shut and says the road opens soon (open since 2026-11-05).
@export var open_world_gate := Rect2i(-230, 780, 340, 80)
@export var open_world_passage := 120
@export var open_world_portcullis := 20
@export var open_world_spot := Rect2i(-150, 680, 180, 160)
@export var open_world_open := true

## The curtain wall's bastions (2026-11-04): solid stone corners and bays
## standing into the ground, so the bailey's edge isn't one straight line.
@export var bastions: Array[Rect2i] = [Rect2i(-1560, 700, 240, 160), Rect2i(620, 690, 200, 170),
	Rect2i(760, 250, 60, 140)]

## Paved squares, each a circle (x, y, radius; courtyard pixels): the keep's
## steps, the well square and the apron of the Open World gate. Art only.
@export var plazas: Array[Vector3i] = [Vector3i(0, -380, 170), Vector3i(-120, 140, 210), Vector3i(-60, 600, 190)]
## Packed earth yards (x, y, radius): the crafting quarter round the forge.
@export var earth_yards: Array[Vector3i] = [Vector3i(-900, 560, 250)]
## Worn paths between the quarters, as lines of points (courtyard pixels)
## the painter smooths into curves. Art only: walking is free everywhere.
@export var paths: Array[PackedVector2Array] = [
	# The keep's steps down to the well square and on to the Open World gate.
	PackedVector2Array([Vector2(0, -300), Vector2(-40, -180), Vector2(-100, -70)]),
	PackedVector2Array([Vector2(-110, 340), Vector2(-50, 420), Vector2(-70, 520)]),
	# Along the keep's wall to the Survive and Online gates, and to the Dungeon's.
	PackedVector2Array([Vector2(-170, -400), Vector2(-360, -425), Vector2(-540, -395), Vector2(-720, -430)]),
	PackedVector2Array([Vector2(170, -395), Vector2(290, -400), Vector2(360, -430)]),
	# The training yard: the well square to the pen's gate.
	PackedVector2Array([Vector2(60, 60), Vector2(250, -40), Vector2(395, -40)]),
	# The crafting quarter: the well square past the Armory to the forge.
	PackedVector2Array([Vector2(-320, 230), Vector2(-440, 350), Vector2(-650, 430), Vector2(-800, 540)]),
	# The road's branch to the Kingdom Bank's door.
	PackedVector2Array([Vector2(-60, 400), Vector2(80, 450), Vector2(215, 430)]),
	# The keep's steps to the dueling ground's gate.
	PackedVector2Array([Vector2(-200, -300), Vector2(-470, -220), Vector2(-680, -80), Vector2(-830, 40)]),
]
## The set dressing (2026-11-04): {kind, at (courtyard pixels, the footprint's
## middle)}. Each kind's footprint (DRESSING_FOOTPRINTS) is solid; kinds
## without one (flowers, weeds) are art only. Drawn by the painter. Only
## nature, lamps and banners (Ricardo 2026-11-06: the market stalls, carts,
## crates, barrels, benches, hay, woodpiles and targets looked usable and
## weren't, so they went).
@export var dressing: Array[Dictionary] = [
	# The keep's steps.
	{"kind": &"lamp", "at": Vector2i(-150, -230)}, {"kind": &"lamp", "at": Vector2i(150, -250)},
	{"kind": &"pine", "at": Vector2i(-560, -310)}, {"kind": &"pine", "at": Vector2i(600, -330)},
	{"kind": &"banner_pole", "at": Vector2i(-250, -420)}, {"kind": &"banner_pole", "at": Vector2i(110, -430)},
	# The well square.
	{"kind": &"lamp", "at": Vector2i(-320, 300)}, {"kind": &"lamp", "at": Vector2i(80, -40)},
	{"kind": &"tree", "at": Vector2i(-330, -110)}, {"kind": &"flowers", "at": Vector2i(-360, 130)},
	{"kind": &"flowers", "at": Vector2i(70, -150)},
	# The road south.
	{"kind": &"lamp", "at": Vector2i(-210, 600)}, {"kind": &"lamp", "at": Vector2i(90, 690)},
	# Trees: the west below the dueling ground, the east, a few between.
	{"kind": &"tree", "at": Vector2i(-1420, 440)}, {"kind": &"tree", "at": Vector2i(-1300, 560)},
	{"kind": &"pine", "at": Vector2i(-1460, 620)}, {"kind": &"tree", "at": Vector2i(-1280, 420)},
	{"kind": &"tree", "at": Vector2i(-560, 760)}, {"kind": &"pine", "at": Vector2i(-420, 800)},
	{"kind": &"tree", "at": Vector2i(560, 400)}, {"kind": &"tree", "at": Vector2i(690, 480)},
	{"kind": &"pine", "at": Vector2i(500, 560)}, {"kind": &"tree", "at": Vector2i(420, 700)},
	{"kind": &"tree", "at": Vector2i(-700, 240)}, {"kind": &"pine", "at": Vector2i(-760, -340)},
	{"kind": &"tree", "at": Vector2i(-640, 40)}, {"kind": &"flowers", "at": Vector2i(-600, 100)},
	{"kind": &"weeds", "at": Vector2i(-1100, 790)}, {"kind": &"flowers", "at": Vector2i(600, 620)},
	{"kind": &"flowers", "at": Vector2i(-1380, 760)}, {"kind": &"weeds", "at": Vector2i(330, 780)},
]
## The solid footprint (width, depth; courtyard pixels) of each dressing kind.
const DRESSING_FOOTPRINTS := {
	&"tree": Vector2i(26, 18), &"pine": Vector2i(22, 16), &"lamp": Vector2i(12, 10), &"banner_pole": Vector2i(12, 10),
}


## Where the character appears: coming from the Kingdom screen, and back
## from the Armory.
@export var spawn := Vector2i(0, -330)
@export var spawn_armory := Vector2i(-485, 290)
@export var spawn_blacksmith := Vector2i(-994, 538)
@export var spawn_kingdom_bank := Vector2i(215, 438)
@export var spawn_trainer := Vector2i(238, -120)
@export var spawn_helper := Vector2i(-200, -280)
@export var spawn_wardrobe := Vector2i(210, -345)
@export var spawn_weapon_master := Vector2i(265, 160)
@export var spawn_book := Vector2i(-100, -165)
@export var spawn_open_world := Vector2i(-60, 740)
@export var spawn_timeline := Vector2i(-372, 626)
@export var spawn_gambler := Vector2i(234, 590)
@export var spawn_marshal := Vector2i(275, 16)
@export var spawn_throne := Vector2i(10, -362)


## The x of the middle of each yard's door, west to east, with the id of the
## yard's handler spot.
func yard_doors() -> Array[Dictionary]:
	return [
		{"id": &"online", "x": online_door_x},
		{"id": &"arena", "x": arena_door_x},
		{"id": &"duel_pit", "x": duel_pit_door_x},
		{"id": &"dungeon", "x": dungeon_door_x},
	]


## The ground of the yard behind the door at `x`.
func yard_rect(x: int) -> Rect2i:
	return Rect2i(x - yard_width / 2, yard_top, yard_width, keep_wall.position.y - yard_top)


## The lectern of a yard's handler by the handler's spot id.
func lectern_of(id: StringName) -> Rect2i:
	match id:
		&"online":
			return herald
		&"arena":
			return arena_master
		&"duel_pit":
			return pit_marshal
	return gatekeeper


## The places the character can use: {id, name, area (Rect2i the character's
## feet must be in)}. The doors aren't one: walking in is enough.
func spots() -> Array[Dictionary]:
	var out: Array[Dictionary] = [
		{"id": &"online", "name": "Herald", "area": herald.grow(reach / 2)},
		{"id": &"arena", "name": "Warden", "area": arena_master.grow(reach / 2)},
		{"id": &"duel_pit", "name": "Pit Marshal", "area": pit_marshal.grow(reach / 2)},
		{"id": &"gatekeeper", "name": "Gatekeeper", "area": gatekeeper.grow(reach / 2)},
		{"id": &"armory", "name": "Armory", "area": armory.grow(reach / 2)},
		{"id": &"blacksmith", "name": "Celestial Blacksmith", "area": blacksmith.grow(reach / 2)},
		{"id": &"kingdom_bank", "name": "Kingdom Bank", "area": kingdom_bank.grow(reach / 2)},
		{"id": &"trainer", "name": "Trainer", "area": trainer.grow(reach / 2)},
		{"id": &"helper", "name": "Helper", "area": helper.grow(reach / 2)},
		{"id": &"wardrobe", "name": "Wardrobe", "area": wardrobe.grow(reach / 2)},
		{"id": &"weapon_master", "name": "Weapon Master", "area": weapon_master.grow(reach / 2)},
		{"id": &"book", "name": "Skill book", "area": book.grow(reach / 2)},
		{"id": &"open_world", "name": "Open World gate", "area": open_world_spot},
		{"id": &"timeline", "name": "Timeline Manager", "area": timeline.grow(reach / 2)},
		{"id": &"gambler", "name": "Gambler", "area": gambler.grow(reach / 2)},
	]
	if Marshal.available():
		out.append({"id": &"marshal", "name": "Marshal", "area": marshal.grow(reach / 2)})
	if ThroneRoomLayout.available():
		out.append({"id": &"throne", "name": "Throne room", "area": throne_door.grow(reach / 2)})
	out.append({"id": &"stands", "name": "Spectator stands", "area": stands_spot()})
	for k in duel_marks.size():
		var r := duel_mark_radius
		out.append({"id": StringName("duel%d" % k), "name": "Duel mark", "area": Rect2i(duel_marks[k] - Vector2i(r, r),
			Vector2i(r, r) * 2)})
	for k in pit_marks.size():
		var r := duel_mark_radius
		out.append({"id": StringName("pit%d" % k), "name": "Duel mark", "area": Rect2i(pit_marks[k] - Vector2i(r, r),
			Vector2i(r, r) * 2)})
	return out


## The walkway in front of the stands, where a seat is taken.
func stands_spot() -> Rect2i:
	return Rect2i(stands.position.x, stands.end.y, stands.size.x, stands_walkway)


## The mark (0 or 1) whose spot id is `id` ("duel0", "duel1", "pit0", "pit1"), or -1.
static func duel_mark_of(id: StringName) -> int:
	# "duel_pit" (the Pit Marshal) is no mark: only the digit after the prefix makes one.
	if String(id).begins_with("duel") and String(id).substr(4).is_valid_int():
		return int(String(id).substr(4))
	if String(id).begins_with("pit") and String(id).substr(3).is_valid_int():
		return int(String(id).substr(3))
	return -1


## The spot ids of mark `k` (0 or 1): on the dueling ground and in the Duel Pit yard.
static func mark_ids(k: int) -> Array[StringName]:
	return [StringName("duel%d" % k), StringName("pit%d" % k)]


## The fence around the pen, a gap left for the gate, as wall rectangles.
func fence() -> Array[Rect2i]:
	var t := fence_thickness
	var outer := pen.grow(t)
	var out: Array[Rect2i] = [
		Rect2i(outer.position.x, outer.position.y, outer.size.x, t),
		Rect2i(outer.position.x, pen.end.y, outer.size.x, t),
		Rect2i(pen.end.x, pen.position.y, t, pen.size.y),
		Rect2i(outer.position.x, pen.position.y, t, pen_gate_top - pen.position.y),
		Rect2i(outer.position.x, pen_gate_bottom, t, pen.end.y - pen_gate_bottom),
	]
	return out


## The fence around the dueling ground, a gap left for its gate (on the right).
func duel_fence() -> Array[Rect2i]:
	var t := fence_thickness
	var outer := duel_ground.grow(t)
	var out: Array[Rect2i] = [
		Rect2i(outer.position.x, outer.position.y, outer.size.x, t),
		Rect2i(outer.position.x, duel_ground.end.y, outer.size.x, t),
		Rect2i(outer.position.x, duel_ground.position.y, t, duel_ground.size.y),
		Rect2i(duel_ground.end.x, duel_ground.position.y, t, duel_gate_top - duel_ground.position.y),
		Rect2i(duel_ground.end.x, duel_gate_bottom, t, duel_ground.end.y - duel_gate_bottom),
	]
	return out


## The wall along the back of the yards (tall, dressed stone), and the solid
## masses of the keep to the west and east of the yards.
func hall_north() -> Rect2i:
	return Rect2i(bounds.position.x, bounds.position.y, bounds.size.x, yard_top - bounds.position.y)


func keep_west() -> Rect2i:
	var edge := yard_rect(online_door_x).position.x
	return Rect2i(bounds.position.x, yard_top, edge - bounds.position.x, keep_wall.end.y - yard_top)


func keep_east() -> Rect2i:
	var edge := yard_rect(dungeon_door_x).end.x
	return Rect2i(edge, yard_top, bounds.end.x - edge, keep_wall.end.y - yard_top)


## The walls between two yards, west to east.
func yard_dividers() -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	var doors := yard_doors()
	for k in doors.size() - 1:
		var left := yard_rect(doors[k].x)
		var right := yard_rect(doors[k + 1].x)
		out.append(Rect2i(left.end.x, yard_top, right.position.x - left.end.x, keep_wall.position.y - yard_top))
	return out


## The keep's wall in pieces between the gates: [x from, x to] by door.
func keep_segments() -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	var from := keep_wall.position.x
	for door in yard_doors():
		var gap: int = door.x - door_width / 2
		out.append(Rect2i(from, keep_wall.position.y, gap - from, keep_wall.size.y))
		from = door.x + door_width / 2
	out.append(Rect2i(from, keep_wall.position.y, keep_wall.end.x - from, keep_wall.size.y))
	return out


## Whether a point (pixels) is in a yard (the Dungeon's is the gate hall).
func in_hall(p: Vector2i) -> bool:
	return hall.has_point(p)


## The id of the yard a point (pixels) is in ("online", "arena", "duel_pit"
## or "dungeon"), or &"".
func yard_at(p: Vector2i) -> StringName:
	for door in yard_doors():
		if yard_rect(door.x).has_point(p):
			return door.id
	return &""


## The wall along the east edge, and everything beyond it.
func east_wall() -> Rect2i:
	return Rect2i(bounds.end.x, bounds.position.y, bounds.size.x, bounds.size.y)


## The ground south of the castle, solid (the sim's arena is as tall above
## the middle as below it).
func south_wall() -> Rect2i:
	return Rect2i(bounds.position.x, bounds.end.y, bounds.size.x, half_height() - bounds.end.y)


## The solid footprint of each piece of set dressing that has one.
func dressing_walls() -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	for d in dressing:
		var size: Vector2i = DRESSING_FOOTPRINTS.get(d.kind, Vector2i.ZERO)
		if size != Vector2i.ZERO:
			out.append(Rect2i(d.at - size / 2, size))
	return out


## The Open World gate's passage (between its towers, up to the portcullis).
func open_world_lane() -> Rect2i:
	var g := open_world_gate
	return Rect2i(g.get_center().x - open_world_passage / 2, g.position.y, open_world_passage,
		g.size.y - open_world_portcullis)


## The Open World gate's solid parts: its two towers and, while it is shut,
## the portcullis across the end of its passage.
func open_world_walls() -> Array[Rect2i]:
	var g := open_world_gate
	var lane := open_world_lane()
	var out: Array[Rect2i] = [Rect2i(g.position.x, g.position.y, lane.position.x - g.position.x, g.size.y),
		Rect2i(lane.end.x, g.position.y, g.end.x - lane.end.x, g.size.y)]
	if not open_world_open:
		out.append(Rect2i(lane.position.x, lane.end.y, lane.size.x, open_world_portcullis))
	return out


## Everything solid, for SimConfig.walls.
func walls() -> Array[Rect2i]:
	var out: Array[Rect2i] = [stands, armory, blacksmith, timeline, timeline_clock, gambler, kingdom_bank, trainer, well, forge,
		east_wall(), south_wall(), hall_north(), keep_west(), keep_east(), gatekeeper, herald, arena_master, pit_marshal]
	out.append_array(open_world_walls())
	out.append_array(bastions)
	out.append_array(dressing_walls())
	out.append_array(keep_segments())
	out.append_array(yard_dividers())
	out.append_array(fence())
	out.append_array(duel_fence())
	return out


## The arena's half width and half height the sim needs to hold the castle.
func half_width() -> int:
	return maxi(-bounds.position.x, bounds.end.x)


func half_height() -> int:
	return maxi(-bounds.position.y, bounds.end.y)


## Whether a point (pixels) is on the dueling ground, inside its fence.
func in_duel_ground(p: Vector2i) -> bool:
	return duel_ground.has_point(p)


## Whether a point (pixels) is inside the pen.
func in_pen(p: Vector2i) -> bool:
	return pen.has_point(p)
