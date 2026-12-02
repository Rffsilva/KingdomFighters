class_name LessonStep
extends Resource
## One step of a tutorial lesson: what to do (the instruction), how the game
## knows it's done (the goal and its filters) and a demo that does it (an
## input track, see TutorialRunner.parse_track). Read by TutorialRunner.

enum Goal {
	## Walk onto each of `markers`, in order.
	REACH,
	## Hit the opponent `count` times with an action matching the filters.
	HIT,
	## Block `count` attacks with a shield's Block (only projectiles with `projectile`; `perfect`: Perfect Blocks).
	PARRY,
	## Retired with the held block (2026-11-26); keeps its place in the saved lessons.
	RETIRED_BLOCK,
	## Let `count` attacks pass through you (dodge i-frames, invulnerability),
	## while doing an action of `roles` (any when empty).
	EVADE,
	## Start an action of `roles`, canceled out of `from_roles` (any when
	## empty), with `self_status` on (when set).
	START,
	## Put one of `statuses` on the opponent.
	STATUS,
	## Bring the opponent's Health to 0.
	KO,
	## Spend your dodge charges down to `amount` (0: none left).
	NO_DODGE_CHARGE,
	## Wait until every dodge charge is back.
	DODGE_FULL,
	## Get your first Special ready again (its cooldown run out).
	SPECIAL_READY,
	## Take `count` hits (the opponent's attacks that land on you). With
	## `barrier` only the hits your Barrier soaked up count.
	HURT,
	## Interrupt the opponent's cast `count` times (an `interrupted` event on it).
	INTERRUPT,
}

## What the technique is and what it's for: shown on the card that pauses the
## game before the step starts, above the instruction. Empty: the card shows
## the instruction alone. {action} placeholders work as in the instruction.
@export_multiline var intro: String
## What to do, shown on the card and then in the corner while the player
## does it. {action} placeholders (e.g. {normal}, {dodge},
## {super}) become the button for the player's device.
@export_multiline var instruction: String
@export var goal: Goal = Goal.HIT
@export var count := 1

@export_group("Filters")
## Action roles that count (see TutorialRunner.roles_of): light, medium,
## heavy, special, special_1, special_2, super, dodge, parry,
## block, guard_counter. Empty: any.
@export var roles: Array[StringName] = []
## What the action was canceled out of: a role, or free, blockstun.
## Empty: anything.
@export var from_roles: Array[StringName] = []
## HIT: the opponent's combo count after the hit is at least this.
@export var min_combo := 0
## HIT: the opponent is next to a wall of the arena.
@export var near_wall := false
## HIT: while still immune from one of your parries (a counter).
@export var after_parry := false
## PARRY: only Perfect parries count (the first moments of the parry).
@export var perfect := false
## HURT: only hits the Barrier absorbed (some or all of) count.
@export var barrier := false
## PARRY (a Block): only projectiles count.
@export var projectile := false
## STATUS: the status ids that count.
@export var statuses: Array[StringName] = []
## START: you must have this status on (e.g. rooted).
@export var self_status: StringName
## REACH: the markers, in arena pixels.
@export var markers: Array[Vector2i] = []
## NO_DODGE_CHARGE: the charges left.
@export var amount := 0

@export_group("Combat options")
## The attack kinds the game fires for the player in this step (`AutoFlags`);
## -1: none, the lesson is played by hand whatever the account's setting says.
@export var auto_flags := -1

@export_group("Start")
## Each step starts the lesson over. Dodge charges at the step's start (-1: as they are), and the share of each
## Special's cooldown that is running (percent of the full cooldown); -1 for the lesson's.
@export var start_dodge_charges := -1
@export var start_cooldown_percent := -1

@export_group("Demo")
## The demo's input track, one entry per line: "TICK tokens" or
## "FROM-TO tokens" (see TutorialRunner.parse_track). Empty: no demo.
## An Array[String], not a PackedStringArray: the web export's conversion of
## the lessons to binary dropped a PackedStringArray, so no demo played there.
@export var demo: Array[String] = []
