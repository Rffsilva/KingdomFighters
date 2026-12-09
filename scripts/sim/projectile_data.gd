class_name ProjectileData
extends Resource
## A projectile an action fires on its first active frame (e.g. a fireball).
## It hits with its action's damage, poise, hitstop and push.

## How it moves: straight along the facing (or aim), orbiting its owner, or
## seeking the nearest opponent (a familiar on the hunt).
enum Motion { STRAIGHT, ORBIT, SEEK }
@export var motion := Motion.STRAIGHT
## ORBIT: pixels from the owner's center, and how many of ORBIT_STEPS steps it
## turns a frame (positive is clockwise).
@export var orbit_radius := 60
@export var orbit_turn := 1
## ORBIT and SEEK: how many fly out at once, evenly spaced around the owner.
@export var orbit_count := 1
## SEEK: pixels around itself it looks for an opponent; with none it circles
## its owner like an ORBIT projectile.
@export var seek_range := 300
## A familiar (the Wizard's unique, docs/design/class-identity.md): a Skill
## with a will of its own. Its owner keeps at most SimConfig.familiars_per_player
## alive; a new one sends the oldest away. The view draws it as `familiar_look`.
@export var familiar := false
## How far from the owner the enemy AI casts this Skill, in px (0: worked out from the motion, see
## EnemyAi.reach_of: an ORBIT Skill reaches its ring, a SEEK Skill the ring plus its seek range).
@export var ai_cast_range := 0
@export var familiar_look: StringName
## A healing zone: every `heal_interval` frames from when it lands, it heals
## its owner and their allies inside its radius by `heal_pulse` Health
## (scaled with stats like the firing action's heal). One with no damage of
## its own strikes nobody.
@export var heal_pulse := 0
@export var heal_interval := 60
## Consecration (the Crusader's signature, trinity step 6a): while the zone lasts, its owner standing inside it
## has hyperarmor (a hit never flinches them and they take this percent less damage). 0 = none.
@export_range(0, 100) var hyperarmor_percent := 0
## A familiar that follows an ally (the Scholar's signature, trinity step 6a): an ORBIT projectile circles the
## ally of its owner with the lowest Health (within `follow_range` px of the owner, the owner when no other
## is hurt), and its `heal_pulse` mends that ally every `heal_interval` frames.
@export var follows_ally := false
@export var follow_range := 500
## A Shade (the Assassin's signature, trinity step 6a): a SEEK projectile that goes for a Marked fighter first
## (inside its seek range), and the spot Umbral Step blinks to (ActionData.blink_to_shade).
@export var shade := false
## A bomb (burst_radius) that a hostile melee hit can bat back (Boom the Bomb King's, 2026-11-05):
## the batter takes it over, it flies at `hit_back_speed` pixels a second toward whoever lit it,
## bursts after at most `hit_back_fuse` frames, and deals this percent of the batter's hit. 0 = it can't be hit.
@export var hit_back_percent := 0
@export var hit_back_speed := 300
@export var hit_back_fuse := 30
## Pixels per second, along the shooter's facing.
## Rubble: where it bursts (burst_radius) it leaves a heap `rubble_px` wide that stops bodies for `rubble_seconds`;
## past `rubble_max` heaps the oldest crumbles. Mogrash's Rockfall.
@export var rubble_px := 0
@export var rubble_seconds := 20
@export var rubble_max := 6
## A boomerang: half way through its lifetime it turns and flies back to whoever threw it, and may hit again
## everyone it passed. It is gone when it is back in hand. Throk's thrown axe.
@export var returns := false
@export var speed := 330
## Frames before it fades out.
@export var lifetime := 100
## Pixels. Hits a body it touches.
@export var radius := 10
## Spawns this many pixels in front of the shooter's center.
@export var spawn_distance := 28
## Hits before it's gone. More than 1 makes a beam that keeps hitting.
@export var max_hits := 1
## Frames between two hits of a multi-hit projectile.
@export var hit_interval := 0
## A multi-hit projectile that hits every target it touches in each hit (a
## wave sweeping a crowd), not just the first one; max_hits then counts those
## hits, not the targets.
@export var pierce := false
## A bomb: above 0 the projectile hits nobody on the way and bursts when its
## lifetime ends (the fuse), hitting everyone hostile within this many pixels
## of where it lies, once. It flies at its speed until then (0: planted where
## it spawns).
@export var burst_radius := 0


## A lasting ground zone: planted (speed 0), living ZONE_MIN_LIFE frames or more, that pulses on everyone in it (a
## damage, status or heal ground), not a familiar or a rain. Gear cuts' Control line and the Warden's bonus read it.
const ZONE_MIN_LIFE := 90


func is_zone() -> bool:
	return speed == 0 and lifetime >= ZONE_MIN_LIFE and motion == Motion.STRAIGHT and not familiar and rain_count == 0 \
		and (heal_pulse > 0 or max_hits > 1 or hyperarmor_percent > 0)


## True when a hit reaches everyone it touches, not just the first: a piercing
## wave, or a planted zone (speed 0, more than one hit: a burning ground, a
## black hole, a poison cloud) that pulses on everyone standing in it.
func hits_everyone() -> bool:
	return pierce or (speed == 0 and max_hits > 1 and motion == Motion.STRAIGHT and not familiar)

## A rain: the projectile falls `rain_count` times when its action fires, once on each hostile fighter (in turn)
## and the rest at random spots within `rain_radius` px of the user (0: just one, in front). Mogrash's Rockfall,
## Murkgut's bog pools, Frostgrim's ice spikes.
@export var rain_count := 0
## A rain in a lane: the drops fall in one straight line `rain_lane_px` apart, centred on the first hostile fighter,
## along the user's facing turned `rain_lane_turn` eighths of a turn (0 px: no lane). Vyrathax's lanes of fire.
@export var rain_lane_px := 0
@export var rain_lane_turn := 0
## A wall: the lane stands where the projectile spawns (in front of the user) instead of on a fighter, with
## `rain_gaps` openings of `rain_gap_width` missing drops each, placed by the sim's dice. Mogrash's Avalanche.
@export var rain_lane_wall := false
@export var rain_gaps := 0
@export var rain_gap_width := 1
## It rolls along the floor: a room's wall stops it, and where it ends it leaves its rubble (rubble_px) without
## bursting.
@export var rolls := false
@export var rain_radius := 0
## A mark that follows: a drop that falls on a fighter stays on it until this many frames before it lands, then
## holds still (0: it lies where it fell from the start). Malphas's Executioner's Verdict.
@export var rain_follow_ticks := 0

## Wizard capstones (docs/content/skill-tree-capstones-spec.md, "Wizard").
## A piercing projectile hits each fighter it passes once, however many hits it has.
@export var once_each := false
## A planted zone that drifts toward the nearest enemy within seek_range at this many px a second.
@export var drift := 0
## The hit radius grows this many px a second from when it lands.
@export var grow_px_per_second := 0
## Whoever stands within `core_radius` px of the centre when it hits gets `core_status` as well.
@export var core_radius := 0
@export var core_status: BuffData
## A zone that, `freeze_after` ticks after it lands, puts `freeze_status` on every enemy inside it.
@export var freeze_after := 0
@export var freeze_status: BuffData
## A SEEK projectile that follows the stick of its owner while it is held, not the nearest enemy.
@export var steered := false
## A zone any fire Skill of its owner lights again (its time and hits are refilled).
@export var relightable := false
## The hit radius at `age` ticks after it was fired.
func radius_at(age: int) -> int:
	return radius + grow_px_per_second * maxi(0, age) / 60
## A zone whose `hyperarmor_percent` shelters its owner's allies standing in it too, not only the owner (the World
## Tree's canopy).
@export var shelters_allies := false
## Ranger capstones: a planted projectile (a storm) moves with the user's held direction at this many px a second
## (0: it stays); a SEEK shot hunts the k-th nearest enemy (k its slot) instead of the nearest, so each goes its own way.
@export var steer_speed := 0
@export var hunt_spread := false


## Crusader capstones: every heal_interval ticks a zone puts `pulse_buff` (a buff) and `pulse_status` (a status) on its
## owner (`pulse_who` 0), on the owner and every ally standing in it (1) or on every enemy standing in it (2).
@export var pulse_buff: BuffData
@export var pulse_status: BuffData
@export var pulse_who := 0
## The Scholar's jury: a SEEK familiar hunts the k-th enemy nearest its OWNER (k its slot), so each owl keeps its own enemy.
@export var sch_jury := false
## Assassin capstones: a familiar (or Shade) that hunts an enemy already under a status first, like a Shade a Marked one.
@export var asn_prey := false

## Pages (Tome Slam): allies standing in this zone take this percent less damage (the best zone counts once).
@export var guard_percent := 0

## Frost Fan: every blade of one use may hit a target another blade of that use already hit (each blade once), so the
## closer the target stands, the more blades land.
@export var sibling_hits := false

## Gravity Well: every `heal_interval` ticks the zone pulls every enemy standing in it `pull_px` px toward its centre over
## `pull_frames` ticks (never a boss).
@export var pull_px := 0
@export var pull_frames := 8

## Orbiting Censer: an ally standing in this zone refills Stamina `refill_percent` percent as fast (the best zone counts once).
@export var refill_percent := 0

## Bramble Ring: an enemy that crosses this zone's edge (in or out) is given `edge_root` once (never a boss).
@export var edge_root: BuffData

## Javelin: a marker only shows where something stays (a stuck spear); it hits nobody and heals nobody.
@export var marker := false
