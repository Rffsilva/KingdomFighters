class_name HitShape
extends RefCounted
## Where an action can hit, for the view (2026-11-15, Ricardo: "The hitboxes of the skills and their animations
## have nothing to do with each other"). The sim owns the hit (CombatSim.hitbox_contains_point, the projectiles);
## this reads the same numbers into one small dictionary a picture can be placed and sized by, so an effect
## lands where the blow lands and is as big as what it hits. View side only: it changes nothing.
##
## The shape (px, on the floor, from the caster's centre along its facing):
##   kind    Kind below
##   radius  the circle that hits: an AREA's or RAIN's radius round the caster, a ZONE's, a SHOT's own radius,
##           an ORBIT's ring radius; half the length of a BOX
##   ahead   how far in front of the caster the hit's centre is when it starts: 0 for an AREA, the middle of a
##           BOX, where a SHOT or ZONE appears
##   near, far  the hit's span along the facing (far counts a SHOT's whole flight)
##   half    its half width across the facing
##   travel  how far a SHOT flies (0 for the rest)
##   burst   the radius of a bomb's burst at the end of its flight or fuse (0: none)
##   ground_cast  a ZONE that lands on the nearest opponent within `ahead` px, else `ahead` px in front
## A melee move that also fires (a weapon attack with a projectile) is its BOX; `shot` then holds the projectile's
## own shape.

enum Kind { NONE, AREA, BOX, SHOT, ZONE, ORBIT, SEEK, RAIN }

## Where in an area round the caster a picture that wants "a spot ahead" may stand: this share of the radius.
const AREA_SPOT_SHARE := 0.45
const TICKS_PER_SECOND := 60.0


## The shape of the action `f` is in (its area with the caster's attributes and scale).
static func of(sim: CombatSim, f: FighterState) -> Dictionary:
	if f == null or f.action == null:
		return none()
	var a := f.action
	var area := float(sim.area_radius_of(f)) if a.area_radius > 0 else 0.0
	return of_action(a, f.stats, area, float(sim.reach_attribute_of(f)) if a.reach > 0 else 0.0)


## The shape of `a` used by `stats`; `area_px` and `extra_reach` are the sim's own when the caller has them.
static func of_action(a: ActionData, stats: FighterStats, area_px := -1.0, extra_reach := 0.0) -> Dictionary:
	if a == null or stats == null:
		return none()
	var shot := _shot(a, stats)
	if a.has_melee_hitbox() and a.area_radius > 0:
		var r := area_px if area_px >= 0.0 else float(stats.scaled(a.area_radius))
		return _with_shot(_shape(Kind.AREA, r, 0.0, -r, r, r), shot)
	if a.has_melee_hitbox() and a.reach > 0:
		var length := float(stats.radius() + stats.scaled(a.reach)) + extra_reach
		var half := float(stats.scaled(a.half_width))
		if a.cone_percent > 0:
			half = maxf(half, length * a.cone_percent / 100.0)
		return _with_shot(_shape(Kind.BOX, length * 0.5, length * 0.5, 0.0, length, half), shot)
	return shot


static func none() -> Dictionary:
	return _shape(Kind.NONE, 0.0, 0.0, 0.0, 0.0, 0.0)


static func _shape(kind: int, radius: float, ahead: float, near: float, far: float, half: float) -> Dictionary:
	return {"kind": kind, "radius": radius, "ahead": ahead, "near": near, "far": far, "half": half,
		"travel": 0.0, "burst": 0.0, "ground_cast": false}


static func _with_shot(shape: Dictionary, shot: Dictionary) -> Dictionary:
	if int(shot.kind) != Kind.NONE:
		shape.shot = shot
	return shape


## The shape of the projectile `a` fires (NONE without one, or one that only heals).
static func _shot(a: ActionData, stats: FighterStats) -> Dictionary:
	var data := a.projectile
	if data == null or a.kind != ActionData.Kind.ATTACK:
		return none()
	var r := float(data.radius)
	var spawn := float(CombatSim.spawn_distance_of(stats, data))
	var out: Dictionary
	if data.rain_count > 0 and data.rain_radius > 0:
		var reach := float(data.rain_radius) + maxf(r, float(data.burst_radius))
		out = _shape(Kind.RAIN, reach, 0.0, -reach, reach, reach)
	elif data.motion == ProjectileData.Motion.ORBIT:
		var reach := float(data.orbit_radius) + r
		out = _shape(Kind.ORBIT, float(data.orbit_radius), 0.0, -reach, reach, reach)
	elif data.motion == ProjectileData.Motion.SEEK:
		var reach := float(data.orbit_radius + data.seek_range) + r
		out = _shape(Kind.SEEK, r, 0.0, -reach, reach, reach)
	elif data.speed == 0:
		var zone := maxf(r, float(data.burst_radius))
		out = _shape(Kind.ZONE, zone, spawn, spawn - zone, spawn + zone, zone)
		out.ground_cast = data.burst_radius == 0 and data.spawn_distance > CombatSim.GROUND_CAST_MIN_DISTANCE \
			and not a.telegraphed
	else:
		var travel := float(data.speed) * data.lifetime / TICKS_PER_SECOND
		if data.returns:
			travel *= 0.5
		var wide := maxf(r, float(data.burst_radius))
		out = _shape(Kind.SHOT, r, spawn, spawn - r, spawn + travel + wide, wide)
		out.travel = travel
	out.burst = float(data.burst_radius)
	return out


## Whether the hit is a circle on the floor (round the caster or round a spot).
static func is_circle(shape: Dictionary) -> bool:
	return int(shape.kind) in [Kind.AREA, Kind.ZONE, Kind.RAIN, Kind.ORBIT]


## Whether the floor offset `at` (px from the caster, `dir` its facing as a unit vector) is inside the hit, with
## `slack` px to spare.
static func contains(shape: Dictionary, at: Vector2, dir: Vector2, slack := 0.0) -> bool:
	var fwd := at.dot(dir)
	var side := absf(at.dot(dir.orthogonal()))
	match int(shape.kind):
		Kind.NONE:
			return false
		Kind.AREA, Kind.RAIN, Kind.ORBIT, Kind.SEEK:
			return at.length() <= float(shape.far) + slack
		Kind.ZONE:
			if bool(shape.ground_cast):
				return at.length() <= float(shape.far) + slack
			return (at - dir * float(shape.ahead)).length() <= float(shape.radius) + slack
		Kind.SHOT:
			# A shot steers a little toward its prey (CombatSim.aim_target), so its reach is a distance.
			return at.length() <= float(shape.far) + slack and fwd >= -slack
	return fwd >= -slack and fwd <= float(shape.far) + slack and side <= float(shape.half) + slack


## Pulls the floor offset `at` (px from the caster) into the hit: where a picture that wants to land on a prey
## at `at` may land at most. A prey inside the hit keeps its spot.
static func clamp(shape: Dictionary, at: Vector2, dir: Vector2) -> Vector2:
	var d := at.length()
	var to := at / d if d > 0.001 else dir
	match int(shape.kind):
		Kind.NONE:
			return at
		Kind.AREA, Kind.RAIN, Kind.ORBIT:
			return to * minf(d, float(shape.radius) * AREA_SPOT_SHARE)
		Kind.SEEK:
			return to * minf(d, float(shape.far))
		Kind.ZONE:
			if bool(shape.ground_cast):
				return to * minf(d, float(shape.ahead)) if at.dot(dir) > 0.0 else dir * float(shape.ahead)
			return dir * float(shape.ahead)
		Kind.SHOT:
			if at.dot(dir) <= 0.0:
				return dir * float(shape.ahead)
			return to * clampf(d, float(shape.ahead), float(shape.ahead) + float(shape.travel))
	var fwd := clampf(at.dot(dir), minf(float(shape.far), float(shape.radius)), float(shape.far))
	var side := clampf(at.dot(dir.orthogonal()), -float(shape.half), float(shape.half))
	return dir * fwd + dir.orthogonal() * side


## Where the hit's centre is when it starts, as a floor offset from the caster (px).
static func center(shape: Dictionary, dir: Vector2) -> Vector2:
	return dir * float(shape.ahead)
