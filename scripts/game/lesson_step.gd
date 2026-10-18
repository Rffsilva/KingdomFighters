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
	## Parry `count` attacks (only projectiles with `projectile`).
	PARRY,
	## Block `count` attacks with a shield.
	BLOCK,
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
	## Get your Stamina below `amount` percent.
	STAMINA_BELOW,
	## Let your Stamina refill completely.
	STAMINA_FULL,
	## Get your Mana to at least `amount`.
	MANA_AT_LEAST,
}

## What the technique is and what it's for: shown on the card that pauses the
## game before the step starts, above the instruction. Empty: the card shows
## the instruction alone. {action} placeholders work as in the instruction.
@export_multiline var intro: String
## What to do, shown on the card and then in the corner while the player
## does it. {action} placeholders (e.g. {light_attack}, {dodge},
## {super_1}) become the button for the player's device.
@export_multiline var instruction: String
@export var goal: Goal = Goal.HIT
@export var count := 1

@export_group("Filters")
## Action roles that count (see TutorialRunner.roles_of): light, medium,
## heavy, special, special_x, special_b, special_y, super, super_1, super_2,
## ultimate, dodge, parry, block, guard_counter, weapon_swap. Empty: any.
@export var roles: Array[StringName] = []
## What the action was canceled out of: a role, or free, blockstun, hitstun.
## Empty: anything.
@export var from_roles: Array[StringName] = []
## HIT: the opponent's combo count after the hit is at least this.
@export var min_combo := 0
## HIT: the opponent is next to a wall of the arena.
@export var near_wall := false
## HIT: while still immune from one of your parries (a counter).
@export var after_parry := false
## PARRY: only projectiles count.
@export var projectile := false
## STATUS: the status ids that count.
@export var statuses: Array[StringName] = []
## START: you must have this status on (e.g. rooted).
@export var self_status: StringName
## HIT, START: the weapon set (0 or 1) in hand; -1 for either.
@export var weapon_set := -1
## REACH: the markers, in arena pixels.
@export var markers: Array[Vector2i] = []
## STAMINA_BELOW: percent of max Stamina. MANA_AT_LEAST: Mana points.
@export var amount := 0

@export_group("Start")
## Each step starts the lesson over. Stamina and Mana at the step's start,
## in percent of the max; -1 for the lesson's.
@export var start_stamina_percent := -1
@export var start_mana_percent := -1

@export_group("Demo")
## The demo's input track, one entry per line: "TICK tokens" or
## "FROM-TO tokens" (see TutorialRunner.parse_track). Empty: no demo.
## An Array[String], not a PackedStringArray: the web export's conversion of
## the lessons to binary dropped a PackedStringArray, so no demo played there.
@export var demo: Array[String] = []
