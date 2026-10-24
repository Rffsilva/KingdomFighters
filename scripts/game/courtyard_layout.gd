class_name CourtyardLayout
extends Resource
## Where things stand in the castle courtyard (Kingdom mode), in the sim's
## pixels: the origin is the middle of the courtyard, which is as big as the
## arena (SimConfig.arena_half_width and arena_half_height), y grows toward
## the camera. The walls, the pen's fence, the well and the chest are solid
## (SimConfig.walls); the places the character can use are `spots`.

## The keep's wall along the back of the courtyard: its front face is where
## the Arena and Dungeon doors open.
@export var keep_wall := Rect2i(-560, -400, 1120, 70)
## The Arena's and the Dungeon's doors in the keep's wall: their middle (x)
## and width.
@export var arena_door_x := -300
@export var dungeon_door_x := 300
@export var door_width := 120
## How far in front of a door, chest or gate the character can use it.
@export var reach := 70

## The training pen: the ground inside its fence, where the fight kit works.
## Its gate is a gap in the left side of the fence, from gate_top to
## gate_bottom (y).
@export var pen := Rect2i(150, 0, 370, 350)
@export var pen_gate_top := 120
@export var pen_gate_bottom := 230
@export var fence_thickness := 10
## Fence posts along the fence, this far apart.
@export var fence_post_step := 44
## Where the training dummy stands, inside the pen.
@export var dummy_spot := Vector2i(380, 175)

## The gear chest, and the well in the middle of the courtyard.
@export var chest := Rect2i(-470, 240, 76, 40)
@export var well := Rect2i(-150, 30, 90, 56)

## Where the character appears: coming from the Kingdom screen, and back
## from the chest.
@export var spawn := Vector2i(0, -200)
@export var spawn_chest := Vector2i(-432, 210)


## The doors' ground in front of the keep's wall, where the character uses
## them: Arena first, then Dungeon.
func door_spot(x: int) -> Rect2i:
	return Rect2i(x - door_width / 2, keep_wall.end.y, door_width, reach)


## The places the character can use: {id, name, area (Rect2i the character's
## feet must be in)}. The pen's gate isn't one: walking in is enough.
func spots() -> Array[Dictionary]:
	var out: Array[Dictionary] = [
		{"id": &"arena", "name": "Arena", "area": door_spot(arena_door_x)},
		{"id": &"dungeon", "name": "Dungeon", "area": door_spot(dungeon_door_x)},
		{"id": &"chest", "name": "Gear chest", "area": chest.grow(reach / 2)},
	]
	return out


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


## Everything solid, for SimConfig.walls.
func walls() -> Array[Rect2i]:
	var out: Array[Rect2i] = [keep_wall, chest, well]
	out.append_array(fence())
	return out


## Whether a point (pixels) is inside the pen.
func in_pen(p: Vector2i) -> bool:
	return pen.has_point(p)
