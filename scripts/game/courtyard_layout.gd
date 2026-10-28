class_name CourtyardLayout
extends Resource
## Where things stand in the castle courtyard (Kingdom and Online modes), in
## the sim's pixels: the origin is the middle of the original courtyard, y
## grows toward the camera. The castle is wider than the screen (the camera
## scrolls over `bounds`): the dueling ground lies to the left. The walls, the
## fences, the well and the chest are solid (SimConfig.walls); the places the
## character can use are `spots`.

## The ground of the castle, the gate hall at its east end included. The sim's
## arena is as wide as its left and right sides (see half_width); the east
## border is a solid wall past `bounds`.
@export var bounds := Rect2i(-1560, -520, 3140, 1240)
## The keep's wall along the back of the courtyard: its front face is where
## the Arena and Dungeon doors open.
@export var keep_wall := Rect2i(-1560, -520, 2380, 70)
## The Arena's and the Dungeon's doors in the keep's wall: their middle (x)
## and width.
@export var arena_door_x := -380
@export var dungeon_door_x := 380
## The Duel Pit's door, between them (player vs player duels; AI opponents are in Versus).
@export var duel_pit_door_x := 0
## The Online door (2026-10-27, it was a main menu entry): the courtyard shared
## with friends. In the keep's wall, west of the Arena.
@export var online_door_x := -700
@export var door_width := 120
## How far in front of a door, chest or gate the character can use it.
@export var reach := 70

## The castle's east wall, 120 thick: the courtyard ends here, and the gate
## hall lies beyond it. Nobody walks through it; the Dungeon door's stairs
## lead down to the hall (see `hall`).
@export var castle_wall := Rect2i(820, -520, 120, 1240)
## The dungeon's gate hall, east of the castle: the staging area where the
## party gathers before it descends. Its walls are the slabs north and south
## of it (see hall_north, hall_south) and the castle's wall to the west.
@export var hall := Rect2i(940, -330, 640, 560)
## Where the character appears coming down the Dungeon door's stairs, and the
## stairs back up (a spot) on the hall's west side.
@export var hall_arrival := Vector2i(1090, -50)
@export var hall_stairs := Rect2i(950, -130, 80, 160)
## The Gatekeeper's lectern (the NPC stands behind it, to the north), in
## front of the great gate in the hall's north wall: where the party picks
## its dungeon and level and goes down (dungeon_gate.gd).
@export var gatekeeper := Rect2i(1210, -150, 80, 30)
## The great gate's middle (x) in the hall's north wall, and its width.
@export var great_gate_x := 1250
@export var great_gate_width := 200
## Where the character appears coming back up the stairs: in front of the
## Dungeon door.
@export var spawn_door := Vector2i(380, -340)

## The training pen: the ground inside its fence, where the fight kit works.
## Its gate is a gap in the left side of the fence, from gate_top to
## gate_bottom (y).
@export var pen := Rect2i(300, 20, 460, 420)
@export var pen_gate_top := 160
@export var pen_gate_bottom := 290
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


## The doors' ground in front of the keep's wall, where the character uses
## them: Arena first, then Dungeon, then Online.
func door_spot(x: int) -> Rect2i:
	return Rect2i(x - door_width / 2, keep_wall.end.y, door_width, reach)


## The places the character can use: {id, name, area (Rect2i the character's
## feet must be in)}. The pen's gate isn't one: walking in is enough.
func spots() -> Array[Dictionary]:
	var out: Array[Dictionary] = [
		{"id": &"arena", "name": "Arena", "area": door_spot(arena_door_x)},
		{"id": &"duel_pit", "name": "Duel Pit", "area": door_spot(duel_pit_door_x)},
		{"id": &"dungeon", "name": "Dungeon", "area": door_spot(dungeon_door_x)},
		{"id": &"online", "name": "Online", "area": door_spot(online_door_x)},
		{"id": &"hall_stairs", "name": "Stairs up", "area": hall_stairs},
		{"id": &"gatekeeper", "name": "Gatekeeper", "area": gatekeeper.grow(reach / 2)},
		{"id": &"armory", "name": "Armory", "area": armory.grow(reach / 2)},
		{"id": &"gemsmith", "name": "Gemsmith", "area": gemsmith.grow(reach / 2)},
		{"id": &"blacksmith", "name": "Celestial Blacksmith", "area": blacksmith.grow(reach / 2)},
		{"id": &"kingdom_bank", "name": "Kingdom Bank", "area": kingdom_bank.grow(reach / 2)},
		{"id": &"trainer", "name": "Trainer", "area": trainer.grow(reach / 2)},
		{"id": &"helper", "name": "Helper", "area": helper.grow(reach / 2)},
	]
	out.append({"id": &"stands", "name": "Spectator stands", "area": stands_spot()})
	for k in duel_marks.size():
		var r := duel_mark_radius
		out.append({"id": StringName("duel%d" % k), "name": "Duel mark", "area": Rect2i(duel_marks[k] - Vector2i(r, r),
			Vector2i(r, r) * 2)})
	return out


## The walkway in front of the stands, where a seat is taken.
func stands_spot() -> Rect2i:
	return Rect2i(stands.position.x, stands.end.y, stands.size.x, stands_walkway)


## The mark (0 or 1) whose spot id is `id` ("duel0", "duel1"), or -1.
static func duel_mark_of(id: StringName) -> int:
	return int(String(id).substr(4)) if String(id).begins_with("duel") else -1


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


## The slabs of wall north and south of the gate hall (the castle's top and
## bottom rows beyond the castle wall).
func hall_north() -> Rect2i:
	return Rect2i(hall.position.x, bounds.position.y, hall.size.x, hall.position.y - bounds.position.y)


func hall_south() -> Rect2i:
	return Rect2i(hall.position.x, hall.end.y, hall.size.x, bounds.end.y - hall.end.y)


## Whether a point (pixels) is in the gate hall: the staging area.
func in_hall(p: Vector2i) -> bool:
	return hall.has_point(p)


## The wall along the east edge, and everything beyond it.
func east_wall() -> Rect2i:
	return Rect2i(bounds.end.x, bounds.position.y, bounds.size.x, bounds.size.y)


## Everything solid, for SimConfig.walls.
func walls() -> Array[Rect2i]:
	var out: Array[Rect2i] = [keep_wall, stands, armory, gemsmith, blacksmith, kingdom_bank, trainer, well, east_wall(), castle_wall, hall_north(),
		hall_south(), gatekeeper]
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
