class_name Facing
extends RefCounted
## The 8 directions characters move, face and attack in.
## Index 0 is east, then clockwise on screen (y points down).

const NONE := -1
const COUNT := 8

## Unit vectors scaled by SCALE, so all direction math stays in integers.
const SCALE := 1000
const VECTORS: Array[Vector2i] = [
	Vector2i(1000, 0),     # E
	Vector2i(707, 707),    # SE
	Vector2i(0, 1000),     # S
	Vector2i(-707, 707),   # SW
	Vector2i(-1000, 0),    # W
	Vector2i(-707, -707),  # NW
	Vector2i(0, -1000),    # N
	Vector2i(707, -707),   # NE
]
const NAMES: Array[String] = ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]


## Snaps an integer offset to the nearest of the 8 directions.
## Uses tan(22.5°) ≈ 0.414 so no floating-point math is involved.
static func from_offset(dx: int, dy: int) -> int:
	if dx == 0 and dy == 0:
		return NONE
	var ax := absi(dx)
	var ay := absi(dy)
	if ay * 1000 <= ax * 414:
		return 0 if dx > 0 else 4
	if ax * 1000 <= ay * 414:
		return 2 if dy > 0 else 6
	if dx > 0:
		return 1 if dy > 0 else 7
	return 3 if dy > 0 else 5


## Snaps a stick vector to a direction, or NONE inside the deadzone.
static func from_stick(v: Vector2, deadzone: float) -> int:
	if v.length() < deadzone:
		return NONE
	return from_offset(roundi(v.x * 1000.0), roundi(v.y * 1000.0))
