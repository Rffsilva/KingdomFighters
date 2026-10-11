class_name FighterState
extends RefCounted
## Everything the simulation knows about one fighter on the current tick.
## Positions are in sim units (1 pixel = CombatSim.UNITS_PER_PX units).
## Health and stamina are stored ×1000 so per-tick regen stays an integer.

enum Status { FREE, ACTION, HITSTUN, BLOCKSTUN }
enum Phase { NONE, STARTUP, ACTIVE, RECOVERY }

var stats: FighterStats
var pos := Vector2i.ZERO
var facing := 0
var health_milli := 0
var stamina_milli := 0

var status := Status.FREE
var action: ActionData
var action_tick := 0
## The current action connected with a hit (enables on-hit cancels).
var hit_landed := false
## The current action connected, on hit or on block.
var contact := false
## Fighters the current action already hit or was blocked by.
var connected_with: Array[int] = []
## Fighters that evaded the current action (so the event is sent once).
var evaded_by: Array[int] = []

## Number of attacks in the current gatling chain (1 = no chain yet).
var chain_length := 0
## Poise of the chain's first attack that hit, or -1 if none has hit yet.
var chain_poise := -1

var stun_ticks := 0
## Frames left in the hit freeze. While frozen, nothing advances except the
## button presses being recorded.
var hitstop_ticks := 0
## The last pressed action that hasn't started yet, and how many more ticks
## (including the current one) it stays in the buffer.
var buffered: ActionData
var buffer_ticks := 0


func _init(fighter_stats: FighterStats) -> void:
	stats = fighter_stats
	health_milli = stats.max_health * 1000
	stamina_milli = stats.max_stamina * 1000


func phase() -> Phase:
	if status != Status.ACTION:
		return Phase.NONE
	if action_tick < action.startup:
		return Phase.STARTUP
	if action_tick < action.startup + action.active:
		return Phase.ACTIVE
	return Phase.RECOVERY


func is_in(kind: ActionData.Kind, p: Phase) -> bool:
	return status == Status.ACTION and action.kind == kind and phase() == p


func is_invulnerable() -> bool:
	return is_in(ActionData.Kind.DODGE, Phase.ACTIVE)


func is_parrying() -> bool:
	return is_in(ActionData.Kind.PARRY, Phase.ACTIVE)


func health() -> int:
	return health_milli / 1000


func stamina() -> int:
	return stamina_milli / 1000


func clear_action() -> void:
	action = null
	action_tick = 0
	hit_landed = false
	contact = false
	connected_with.clear()
	evaded_by.clear()


## A stable text dump of the state, used to check determinism.
func snapshot() -> String:
	return "%s|%d|%d|%d|%d|%s|%d|%d|%d|%d|%d|%d" % [
		pos, facing, health_milli, stamina_milli, status,
		action.id if action else &"-", action_tick, stun_ticks, buffer_ticks,
		chain_length, chain_poise, hitstop_ticks,
	]
