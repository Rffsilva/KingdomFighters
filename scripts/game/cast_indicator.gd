class_name CastIndicator
extends RefCounted
## The cast indicator (docs/design/roles-and-stats.md rule 6): while a Skill button is held past
## SimConfig.cast_tap_ticks the view draws where the Skill will go, from the Skill's data. View only: it reads
## the sim, never changes it. `describe` gives the shape; ArenaView draws it in the ArtStyle colors.

const SHAPE_LINE := &"line"
const SHAPE_CIRCLE := &"circle"
const SHAPE_CONE := &"cone"
const SHAPE_ARROW := &"arrow"
const SHAPE_RING := &"ring"


## The Skill on button `k` of `f` (0 LB, 1 RB, 2 RT, 3 LT), or null.
static func skill_of(f: FighterState, k: int) -> ActionData:
	if k != 2:
		var specials := f.specials()
		var at := 2 if k == 3 else k
		return specials[at] if at < specials.size() else null
	var supers := f.supers()
	return supers[0] if not supers.is_empty() else null


## Whether button `k` shows its indicator now: held past the tap.
static func showing(sim: CombatSim, f: FighterState, k: int) -> bool:
	return f.cast_hold[k] > sim.config.cast_tap_ticks and skill_of(f, k) != null


## {shape, dir (Facing), length / radius (px), center (Facing offset px: where a circle sits), target (fighter
## index a ring is on)} for the Skill on button `k`; {} when there is none.
static func describe(sim: CombatSim, f: FighterState, k: int) -> Dictionary:
	var a := skill_of(f, k)
	if a == null:
		return {}
	var dir := f.cast_aim if f.cast_aim != Facing.NONE else f.facing
	var held := f.cast_aim
	if a.heal > 0 and a.heal_radius <= 0 and a.projectile == null:
		var who := sim.heal_target_of(f, a, held)
		return {"shape": SHAPE_RING, "dir": dir, "target": who if who >= 0 else sim.fighters.find(f)}
	if a.heal_radius > 0:
		return {"shape": SHAPE_CIRCLE, "dir": dir, "radius": a.heal_radius, "center": 0}
	var p := a.projectile
	if p != null:
		if p.speed > 0:
			return {"shape": SHAPE_LINE, "dir": dir, "length": p.speed * p.lifetime / CombatSim.TICKS_PER_SECOND}
		return {"shape": SHAPE_CIRCLE, "dir": dir, "radius": maxi(p.burst_radius, p.radius), "center": p.spawn_distance}
	if a.area_radius > 0:
		return {"shape": SHAPE_CIRCLE, "dir": dir, "radius": a.area_radius, "center": 0}
	if a.move_distance > 0 and a.reach <= 0:
		return {"shape": SHAPE_ARROW, "dir": dir, "length": a.move_distance}
	if a.cone_percent > 0:
		return {"shape": SHAPE_CONE, "dir": dir, "length": a.reach, "cone": a.cone_percent}
	if a.reach > 0:
		return {"shape": SHAPE_LINE, "dir": dir, "length": a.reach}
	return {"shape": SHAPE_RING, "dir": dir, "target": sim.fighters.find(f)}
