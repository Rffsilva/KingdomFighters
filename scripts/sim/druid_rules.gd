class_name DruidRules
extends RefCounted
## The rules the Druid's Skill trees add (docs/content/skill-tree-capstones-spec.md, "Druid"), kept out of CombatSim so
## parallel class work merges cleanly. Integer math only; every number is a field of the action or of SimConfig, every
## state a FighterState variable (StateUtil copies them). All of it is symmetric: any fighter's Skill can carry these
## fields, and a boss is never stunned or moved by them (statuses go through CombatSim.apply_status).


## Called when `f` starts action `a` (CombatSim._start_action): the echo, the cast skip and the boost begin, the
## trample count and the barrage's schedule reset.
static func on_start(sim: CombatSim, f: FighterState, a: ActionData) -> void:
	f.trample_count = 0
	f.rehit_count = 0
	if a.self_status != null:
		sim.apply_status(f, a.self_status)
	f.rehit_next = a.startup + a.rehit_interval
	# Cat's Grace: the Skill after it that has a cast bar skips it (never the one that gave it).
	if f.snap_ticks > 0 and a.is_special and a.cast_shape == ActionData.CastShape.CAST and a.snap_next_seconds == 0:
		f.snap_ticks = 0
		f.action_tick = maxi(f.action_tick, a.startup - sim.config.snap_cast_frames)
	if a.snap_next_seconds > 0:
		f.snap_ticks = a.snap_next_seconds * CombatSim.TICKS_PER_SECOND
	if a.echo_seconds > 0 and (a.echo_percent > 0 or a.echo_hit_percent > 0):
		f.echo_ticks = a.echo_seconds * CombatSim.TICKS_PER_SECOND
		f.echo_milli = _echo_base(sim, f, a) * a.echo_percent / 100
		f.echo_hit_percent = a.echo_hit_percent
		f.echo_splash = a.echo_splash
		f.echo_need = a.echo_need
		f.echo_left = a.echo_hits
	if a.familiar_boost_seconds > 0 and a.familiar_boost_percent > 0:
		f.boost_ticks = a.familiar_boost_seconds * CombatSim.TICKS_PER_SECOND
		f.boost_percent = a.familiar_boost_percent


## What an echo is a percent of: the Skill's second part, else its trail's thorns when it deals none of its own,
## else its own hit.
static func _echo_base(sim: CombatSim, f: FighterState, a: ActionData) -> int:
	if a.part2 != null:
		return sim._part_damage_milli(f, a, a.part2, false)
	var own := sim.hit_damage_milli(f, a, false)
	if own <= 0 and a.trail_action != null:
		return sim.hit_damage_milli(f, a.trail_action, false)
	return own


## One tick of the timers (CombatSim._advance_timers).
static func tick(sim: CombatSim, f: FighterState, index: int) -> void:
	if f.venom_ticks > 0:
		f.venom_ticks -= 1
		if f.venom_ticks % sim.config.venom_beat_ticks == 0:
			sim._take_damage(f, f.venom_milli)
			sim.events.append({"type": "dot", "target": index, "damage": (f.venom_milli + 500) / 1000, "status": &"venom"})
			sim._check_ko(f, index)
		if f.venom_ticks == 0:
			f.venom_milli = 0
	if f.echo_ticks > 0:
		f.echo_ticks -= 1
		if f.echo_ticks == 0:
			f.echo_milli = 0
			f.echo_hit_percent = 0
			f.echo_splash = 0
			f.echo_need = &""
			f.echo_left = 0
	f.snap_ticks = maxi(0, f.snap_ticks - 1)
	if f.boost_ticks > 0:
		f.boost_ticks -= 1
		if f.boost_ticks == 0:
			f.boost_percent = 0


## Whether `t` is held: under Rooted.
static func held(t: FighterState) -> bool:
	return t.status_effect != null and t.status_ticks > 0 and t.status_effect.rooted


## The extra percent a hit of `a` by `f` on `t` does (CombatSim._apply_results): more on a held target, more for a
## boosted familiar. `r` is the hit's result row.
static func more_percent(f: FighterState, t: FighterState, a: ActionData, r: Dictionary) -> int:
	var more := 0
	if a.held_bonus_percent > 0 and held(t):
		more += a.held_bonus_percent
	if a.trample_damage_percent > 0:
		more += f.trample_count * a.trample_damage_percent
	if f.boost_ticks > 0 and a.projectile != null and a.projectile.familiar and r.has("projectile"):
		more += f.boost_percent
	return more


## After a hit landed (before the target's death is checked): the Wolf's bite status on a Combo or Unique, the echo,
## the trample count. `damage_milli` is the hit's own damage after defense.
static func after_hit(sim: CombatSim, f: FighterState, fi: int, t: FighterState, ti: int, a: ActionData,
		damage_milli: int, r: Dictionary) -> void:
	if not CombatSim.hostile(f, t) or t.health_milli <= 0:
		return
	if (a.trail_grow_percent > 0 or a.trample_damage_percent > 0) and r.melee:
		f.trample_count += 1
	if a.venom_seconds > 0 and a.venom_percent > 0 and damage_milli > 0:
		var beats := maxi(1, a.venom_seconds * CombatSim.TICKS_PER_SECOND / sim.config.venom_beat_ticks)
		t.venom_ticks = a.venom_seconds * CombatSim.TICKS_PER_SECOND
		t.venom_milli = damage_milli * a.venom_percent / 100 / beats
	if a.is_special or a.is_gauge_move:
		return
	if f.buff != null and f.buff.hit_status != null:
		sim.apply_status(t, f.buff.hit_status)
	if f.buff != null and f.buff.hit_taunt_ticks > 0:
		sim._taunt(t, fi, f.buff.hit_taunt_ticks)
	if f.buff != null and f.buff.chimera:
		# the Chimera: bear, wolf and cat in turn
		match f.chimera_count % 3:
			0:
				sim._taunt(t, fi, sim.config.chimera_taunt_ticks)
			1:
				sim.apply_status(t, load("res://data/statuses/bleeding.tres"))
			2:
				var cat := damage_milli * sim.config.chimera_bite_percent / 100
				sim._take_damage(t, cat)
				sim.events.append({"type": "echo", "attacker": fi, "target": ti, "damage": (cat + 500) / 1000})
		f.chimera_count += 1
	if f.echo_ticks <= 0 or (f.echo_need != &"" and (t.status_effect == null or t.status_ticks <= 0
			or t.status_effect.id != f.echo_need)):
		return
	var bite := sim.after_defense_milli(f.echo_milli, t) + damage_milli * f.echo_hit_percent / 100
	if bite <= 0:
		return
	sim._take_damage(t, bite)
	sim.add_threat(t, fi, sim.threat_of_hit(bite, 0))
	if f.echo_splash > 0:
		var reach := f.echo_splash * CombatSim.UNITS_PER_PX
		for o in sim.fighters:
			if o == t or o == f or o.stats.replica or o.lies_dead() or o.health_milli <= 0 or not CombatSim.hostile(f, o):
				continue
			var d := o.pos - t.pos
			if d.x * d.x + d.y * d.y <= reach * reach:
				sim._take_damage(o, bite / 2)
	sim.events.append({"type": "echo", "attacker": fi, "target": ti, "damage": (bite + 500) / 1000})
	if f.echo_left > 0:
		f.echo_left -= 1
		if f.echo_left == 0:
			f.echo_ticks = 0
			f.echo_milli = 0
			f.echo_hit_percent = 0


## A hit that put `status` on `t` (it was not under it before: `was_under`): every other enemy within the Skill's
## spread radius gets it too, for the Skill's share of its time.
static func spread(sim: CombatSim, f: FighterState, t: FighterState, a: ActionData, status: BuffData,
		was_under: bool) -> void:
	if a.spread_radius <= 0 or status == null or was_under or t.health_milli <= 0 or not CombatSim.hostile(f, t):
		return
	var reach := a.spread_radius * CombatSim.UNITS_PER_PX
	for o in sim.fighters:
		if o == t or o == f or o.stats.replica or o.lies_dead() or o.health_milli <= 0 or not CombatSim.hostile(f, o):
			continue
		var d := o.pos - t.pos
		if d.x * d.x + d.y * d.y <= reach * reach:
			sim.apply_status(o, status, a.spread_percent - 100)


## Whether the barrage of `f` (rehit_interval) swings again on this tick. Without a ramp the blows are evenly spaced;
## with `rehit_ramp` each comes that many frames sooner than the last (never under 2 frames apart).
static func rehit_due(f: FighterState, interval: int) -> bool:
	var a := f.action
	if a.rehit_ramp <= 0:
		return (f.action_tick - a.startup) % interval == 0
	if f.action_tick != f.rehit_next and f.action_tick != a.startup:
		return false
	if f.action_tick == a.startup:
		return true
	f.rehit_count += 1
	f.rehit_next = f.action_tick + maxi(2, interval - a.rehit_ramp * f.rehit_count)
	return true


## A trail tile's damage, grown for the enemies trampled so far.
static func trail_percent(f: FighterState, a: ActionData) -> int:
	return 100 + f.trample_count * a.trail_grow_percent
