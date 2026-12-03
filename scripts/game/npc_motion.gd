class_name NpcMotion
extends RefCounted
## The courtyard NPCs' idle motion: a table of timings per NPC and the curves
## the painter reads each frame. View only: it reads the tick and nothing else,
## so the sim and rollback are untouched. Every NPC the painter draws has a row
## in DEFS (tests/test_npc_motion.gd checks it).
##
## Each NPC breathes all the time and, once every `period` ticks (about 40
## seconds: Ricardo 2026-11-13, "more idle with more time between action"),
## does one thing of its own for `length` ticks (the act): the Trainer swings his
## practice sword, the Herald lifts his horn, the Helper turns a page ...
## While the character stands at an NPC it greets: the head bobs.

const BREATH_AMOUNT := 0.018
const GREET_SPEED := 0.22
const GREET_BOB := 2.5

## id: [breath period, act period, act start, act length, phase]. All in ticks.
const DEFS := {
	&"blacksmith": [170, 2880, 250, 70, 0],
	&"trainer": [150, 2640, 220, 70, 71],
	&"helper": [180, 2160, 180, 60, 13],
	&"weapon_master": [175, 2560, 230, 70, 47],
	&"timeline": [190, 2400, 200, 80, 37],
	&"gambler": [155, 2080, 170, 60, 61],
	&"marshal": [165, 2480, 200, 70, 83],
	&"gatekeeper": [200, 2720, 240, 80, 101],
	&"arena": [160, 2400, 200, 70, 53],
	&"duel_pit": [140, 2240, 190, 60, 89],
	&"online": [185, 2880, 240, 90, 29],
	&"kingdom_bank": [0, 90, 0, 90, 0],
	&"armory": [165, 2480, 210, 80, 19],
	&"banker": [175, 2640, 100, 60, 7],
	# The Kingdom's folk at every land's outpost (WorldAlive.FOLK).
	&"folk_farrier": [170, 2400, 180, 90, 23],
	&"folk_healer": [190, 3360, 260, 80, 59],
	&"folk_farmer": [160, 2880, 240, 80, 97],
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


# --- Life of an NPC (2026-11-08, Ricardo: "it's weird that the NPCs just look at me all the time while walking
# around", "animations based on their roles"). An NPC no longer turns to the character from across the yard:
# it looks about on a rhythm of its own (LOOKS), glances at the character now and then when the character is
# near (not the whole time), faces the character while the character is using it, and some NPCs pace a short
# beat or work in bursts (PACE, REPEAT). All of it is a function of the tick and the character's place: view
# only, nothing in the sim.

## Beyond this many courtyard pixels the character is not worth a glance.
const GLANCE_RANGE := 230.0
## Inside it, the NPC glances for GLANCE_LENGTH ticks every GLANCE_EVERY (each NPC on its own phase).
const GLANCE_EVERY := 1800
const GLANCE_LENGTH := 60
## The character this close to an NPC is looked at (a greeting) even when it is not using it.
const CLOSE_RANGE := 70.0

## id: [ticks to hold each look, facing, facing, ...] (0 east, 1 south east, 2 south, turning clockwise on
## screen): what the NPC looks at while nobody is by, in its order.
const LOOKS := {
	&"helper": [750, 2, 3, 2, 1, 2, 4],
	&"trainer": [650, 0, 1, 0, 2, 0, 7],
	&"blacksmith": [850, 2, 3, 2, 2, 1],
	&"weapon_master": [1000, 2, 0, 2, 1, 2, 4],
	&"timeline": [1050, 2, 3, 2, 1, 2],
	&"gambler": [700, 2, 1, 2, 3, 2, 2],
	&"marshal": [850, 2, 1, 2, 0, 2, 3, 2, 4],
	## The Steward reads his ledger toward the castle table and looks up now and then.
	&"steward": [1150, 1, 2, 1, 0, 1],
	&"gatekeeper": [550, 2, 1, 2, 3, 2, 0, 2, 4],
	&"arena": [700, 2, 3, 2, 1, 7],
	&"duel_pit": [800, 2, 1, 2, 3, 0, 4],
	&"online": [600, 2, 1, 2, 3, 2, 4, 2, 0],
	&"armory": [950, 2, 3, 2, 4, 2],
	&"kingdom_bank": [1100, 2, 1, 2],
	&"banker": [1100, 2, 1, 2],
	&"quartermaster": [900, 2, 3, 2, 1],
	&"folk_farrier": [800, 0, 0, 1, 2, 0],
	&"folk_healer": [1000, 4, 3, 4, 2],
	&"folk_farmer": [750, 2, 1, 0, 2, 3],
}
const DEFAULT_LOOK := [800, 2, 1, 2, 3]

## id: [axis x, axis y, half beat in courtyard pixels, cycle ticks]: the NPC walks the beat to and fro, pausing
## at each end, while nobody uses it. Only NPCs standing in the open pace; the ones behind a counter stay.
## It stands most of the cycle (PACE_WALK_SHARE of it is one walk; 2026-11-13: the yard was too busy).
const PACE_WALK_SHARE := 0.05
const PACE := {
	&"gatekeeper": [1.0, 0.0, 17.0, 5400],
	&"trainer": [0.0, 1.0, 13.0, 4920],
	&"helper": [1.0, 0.0, 15.0, 5760],
	&"arena": [1.0, 0.0, 15.0, 5280],
	&"duel_pit": [1.0, 0.0, 13.0, 5640],
	&"online": [1.0, 0.0, 15.0, 5160],
	&"weapon_master": [0.0, 1.0, 9.0, 6000],
}

## id: how many times its act repeats inside the act window (the smith's hammer falls three times).
## The Marshal taps the map twice with his baton.
const REPEAT := {&"blacksmith": 3, &"folk_farrier": 3, &"trainer": 2, &"gambler": 2, &"marshal": 2}


## Whether `id` glances at the character `dist` courtyard pixels away on this tick.
static func glancing(id: StringName, tick: int, dist: float) -> bool:
	if dist > GLANCE_RANGE:
		return false
	if dist <= CLOSE_RANGE:
		return true
	var d: Array = DEFS.get(id, [])
	var phase: int = d[4] if not d.is_empty() else 0
	return (tick + phase * 7) % GLANCE_EVERY < GLANCE_LENGTH


## The facing (0 east .. 7, turning clockwise on screen) `id` looks toward when nobody is by.
static func idle_facing(id: StringName, tick: int) -> int:
	var l: Array = LOOKS.get(id, DEFAULT_LOOK)
	var d: Array = DEFS.get(id, [])
	var phase: int = d[4] if not d.is_empty() else 0
	var n: int = l.size() - 1
	return l[1 + ((tick + phase * 13) / l[0]) % n]


## `id`'s pacing at `clock` ticks of walking time: {"offset": Vector2 (courtyard px), "walking": bool,
## "facing": the facing it walks in or -1 while it pauses}. The beat is a pause, a walk to one end, a pause and a
## walk back; an NPC that does not pace stays at 0.
static func pace(id: StringName, clock: int) -> Dictionary:
	var d: Array = PACE.get(id, [])
	if d.is_empty():
		return {"offset": Vector2.ZERO, "walking": false, "facing": -1}
	var axis := Vector2(d[0], d[1])
	var amp: float = d[2]
	var cycle: int = d[3]
	var at: float = float(posmod(clock, cycle)) / float(cycle)
	var t := 0.0
	var dir := 0
	var rest := 0.5 - PACE_WALK_SHARE
	if at < rest:
		t = -1.0
	elif at < 0.5:
		t = lerpf(-1.0, 1.0, (at - rest) / PACE_WALK_SHARE)
		dir = 1
	elif at < 0.5 + rest:
		t = 1.0
	else:
		t = lerpf(1.0, -1.0, (at - 0.5 - rest) / PACE_WALK_SHARE)
		dir = -1
	var face := -1
	if dir != 0:
		face = facing_index(Vector2.ZERO, axis * dir)
	return {"offset": axis * amp * t, "walking": dir != 0, "facing": face}


## The act's progress 0 .. 1 repeated REPEAT times through the window (0 outside it).
static func act_repeating(id: StringName, tick: int) -> float:
	var p := act_progress(id, tick)
	if p <= 0.0:
		return 0.0
	var n: int = REPEAT.get(id, 1)
	return maxf(fposmod(p * n, 1.0), 0.001)
