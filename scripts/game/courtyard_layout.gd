class_name CourtyardLayout
extends Resource
## Where things stand in the castle courtyard (Kingdom and Online modes), in
## the sim's pixels: the origin is the middle of the original courtyard, y
## grows toward the camera. The castle is wider than the screen (the camera
## scrolls over `bounds`): the dueling ground lies to the left. The walls, the
## fences, the well and the chest are solid (SimConfig.walls); the places the
## character can use are `spots`.

## The ground of the castle, the four yards behind the keep's wall included.
## The sim's arena is as wide as its left and right sides (see half_width);
## the east border is a solid wall past `bounds`.
@export var bounds := Rect2i(-1560, -1060, 2380, 1780)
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
@export var pen := Rect2i(300, 20, 460, 420)
@export var pen_gate_top := 120
@export var pen_gate_bottom := 340
## The gate's two tall posts stand at the gap's ends and stick up this far
## (pixels) over the fence, so the way out is easy to see.
@export var pen_gate_post_extra := 22
@export var fence_thickness := 10
## Fence posts along the fence, this far apart.
@export var fence_post_step := 44
## Where the training dummy stands, inside the pen.
@export var dummy_spot := Vector2i(540, 230)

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

## The Gemsmith's counter (the NPC stands behind it, to the north), east of
## the Armory: Enchant, Prime, Salvage and combining gems (gem_smith.gd).
@export var gemsmith := Rect2i(-380, 470, 96, 36)
## The Celestial Blacksmith's counter (he stands behind it, to the north), east
## of the Gemsmith's: upgrade levels with jewels (celestial_blacksmith.gd).
@export var blacksmith := Rect2i(-150, 470, 96, 36)

## The Trainer's practice rack (he stands behind it, to the north), west of
## the Armory: where levels are picked and stat points reset
## (trainer in characters_screen.gd).
@export var trainer := Rect2i(-860, 470, 96, 36)

## The Helper, a figure standing in the open ground south of the keep, who
## teaches the tutorial a level at a time (helper.gd). Not solid (Online's
## server walls don't list him).
@export var helper := Rect2i(-330, -300, 60, 24)

## The Weapon Master (2026-11-03), west of the Helper: a figure by a weapon
## stand who sets each weapon family's Combo ender and Unique
## (weapon_master.gd). Not solid, like the Helper (Online's server walls don't
## list it).
@export var weapon_master := Rect2i(-470, -300, 70, 24)

## The Wardrobe (2026-10-28), east of the Helper: opens the Characters
## screen to pick, edit or create a character (wardrobe in characters_screen.gd).
## Not solid, like the Helper (Online's server walls don't list it).
@export var wardrobe := Rect2i(-230, -300, 120, 30)

## The Skill book (skill rework 2 step 4, 2026-11-03): a big book on a
## lectern east of the Wardrobe, where the Skill quests' themes are read (the
## Armory's Skill book tab). Not solid, like the Wardrobe.
@export var book := Rect2i(-60, -300, 50, 24)

## The Kingdom Bank (2026-10-25, it was the kingdom chest), east of the
## Celestial Blacksmith's counter: a stone strongroom, the Kingdom's storage as
## the Armory is the account's (kingdom_bank.gd). Solid.
@export var kingdom_bank := Rect2i(100, 430, 170, 80)

## The Armory (2026-10-25, the gear chest before it): a timber pavilion with
## a weapon rack, an armor stand and the account's chest, west of the
## Gemsmith's counter. It is solid. Its menu is the Equipment and Skills
## screen (gear_chest.gd); it is the account's, the Kingdom Bank is the Kingdom's.
@export var armory := Rect2i(-660, 430, 150, 90)

## The well in the middle of the courtyard.
@export var well := Rect2i(-60, 60, 110, 70)

## Where the character appears: coming from the Kingdom screen, and back
## from the Armory.
@export var spawn := Vector2i(0, -330)
@export var spawn_armory := Vector2i(-585, 400)
@export var spawn_gemsmith := Vector2i(-254, 488)
@export var spawn_blacksmith := Vector2i(-24, 488)
@export var spawn_kingdom_bank := Vector2i(185, 538)
@export var spawn_trainer := Vector2i(-812, 530)
@export var spawn_helper := Vector2i(-300, -250)
@export var spawn_wardrobe := Vector2i(-200, -250)
@export var spawn_weapon_master := Vector2i(-435, -250)
@export var spawn_book := Vector2i(-35, -250)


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
		{"id": &"gemsmith", "name": "Gemsmith", "area": gemsmith.grow(reach / 2)},
		{"id": &"blacksmith", "name": "Celestial Blacksmith", "area": blacksmith.grow(reach / 2)},
		{"id": &"kingdom_bank", "name": "Kingdom Bank", "area": kingdom_bank.grow(reach / 2)},
		{"id": &"trainer", "name": "Trainer", "area": trainer.grow(reach / 2)},
		{"id": &"helper", "name": "Helper", "area": helper.grow(reach / 2)},
		{"id": &"wardrobe", "name": "Wardrobe", "area": wardrobe.grow(reach / 2)},
		{"id": &"weapon_master", "name": "Weapon Master", "area": weapon_master.grow(reach / 2)},
		{"id": &"book", "name": "Skill book", "area": book.grow(reach / 2)},
	]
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
	if String(id).begins_with("duel"):
		return int(String(id).substr(4))
	if String(id).begins_with("pit"):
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


## Everything solid, for SimConfig.walls.
func walls() -> Array[Rect2i]:
	var out: Array[Rect2i] = [stands, armory, gemsmith, blacksmith, kingdom_bank, trainer, well, east_wall(), south_wall(),
		hall_north(), keep_west(), keep_east(), gatekeeper, herald, arena_master, pit_marshal]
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
