class_name NpcMotion
extends RefCounted
## The courtyard NPCs' idle motion: a table of timings per NPC and the curves
## the painter reads each frame. View only: it reads the tick and nothing else,
## so the sim and rollback are untouched. Every NPC the painter draws has a row
## in DEFS (tests/test_npc_motion.gd checks it).
##
## Each NPC breathes all the time and, once every `period` ticks, does one
## thing of its own for `length` ticks (the act): the Trainer swings his
## practice sword, the Herald lifts his horn, the Helper turns a page ...
## While the character stands at an NPC it greets: the head bobs.

const BREATH_AMOUNT := 0.018
const GREET_SPEED := 0.22
const GREET_BOB := 2.5

## id: [breath period, act period, act start, act length, phase]. All in ticks.
const DEFS := {
	&"blacksmith": [170, 360, 250, 70, 0],
	&"gemsmith": [190, 300, 200, 80, 37],
	&"trainer": [150, 330, 220, 70, 71],
	&"helper": [180, 270, 180, 60, 13],
	&"weapon_master": [175, 320, 230, 70, 47],
	&"gatekeeper": [200, 340, 240, 80, 101],
	&"arena": [160, 300, 200, 70, 53],
	&"duel_pit": [140, 280, 190, 60, 89],
	&"online": [185, 360, 240, 90, 29],
	&"kingdom_bank": [0, 90, 0, 90, 0],
	&"armory": [165, 310, 210, 80, 19],
}


static func ids() -> Array:
	return DEFS.keys()


static func has(id: StringName) -> bool:
	return DEFS.has(id)


## -BREATH_AMOUNT .. BREATH_AMOUNT: the chest rising and falling.
static func breath(id: StringName, tick: int) -> float:
	var d: Array = DEFS.get(id, [])
	if d.is_empty() or d[0] == 0:
		return 0.0
	return sin(TAU * float(tick + d[4]) / float(d[0])) * BREATH_AMOUNT


## 0 .. 1 .. 0 over the act's window (a smooth hump), 0 the rest of the time.
static func act(id: StringName, tick: int) -> float:
	var d: Array = DEFS.get(id, [])
	if d.is_empty():
		return 0.0
	var at: int = (tick + d[4]) % d[1]
	if at < d[2] or at >= d[2] + d[3]:
		return 0.0
	return sin(PI * float(at - d[2]) / float(d[3]))


## How far through the act it is, 0 .. 1 (0 outside it).
static func act_progress(id: StringName, tick: int) -> float:
	var d: Array = DEFS.get(id, [])
	if d.is_empty():
		return 0.0
	var at: int = (tick + d[4]) % d[1]
	if at < d[2] or at >= d[2] + d[3]:
		return 0.0
	return float(at - d[2]) / float(d[3])


## A slow side to side value, -1 .. 1 (eyes glancing, a lantern swinging).
static func sway(id: StringName, tick: int, speed := 0.03) -> float:
	var d: Array = DEFS.get(id, [])
	var phase: int = d[4] if not d.is_empty() else 0
	return sin(float(tick + phase) * speed)


## The head's greeting bob in pixels while the character is at the NPC.
static func greet(tick: int, lit: bool) -> float:
	return -absf(sin(tick * GREET_SPEED)) * GREET_BOB if lit else 0.0


## The 8 directions an NPC can look in, as unit steps (screen y down).
const FACE_STEPS := [Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(-1, 1),
	Vector2(-1, 0), Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1)]
## Beyond this many courtyard pixels an NPC does not notice the character.
const NOTICE_RANGE := 420.0


## Which of the 8 directions (an index into FACE_STEPS, 0 is east, turning
## clockwise on screen) points from `from` to `to`.
static func facing_index(from: Vector2, to: Vector2) -> int:
	var d := to - from
	return posmod(roundi(d.angle() / (PI / 4.0)), 8)


## The step (a unit square step) an NPC at `from` looks along to see `to`,
## or zero when the character is too far or on top of it.
static func facing(from: Vector2, to: Vector2) -> Vector2:
	var d := to - from
	if d.length() < 1.0 or d.length() > NOTICE_RANGE:
		return Vector2.ZERO
	return FACE_STEPS[facing_index(from, to)]
