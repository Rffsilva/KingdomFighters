class_name GladiatorRules
extends RefCounted
## The rules the Gladiator's Skill trees add (docs/content/skill-tree-capstones-spec.md, "Gladiator"), kept out of
## CombatSim so parallel class work merges cleanly. Integer math only; every number is a field of the action or of
## SimConfig, every state a FighterState `glad_*` variable (StateUtil copies them). All of it is symmetric: any
## fighter's Skill can carry these fields, and a boss is never stunned or moved by them.

## The slot number a Super's press-again uses (the Specials are 0 to 2).
const SUPER_SLOT := 3


## The checksum text of the Gladiator state (only asked for when FighterState.glad_active()).
static func snapshot(f: FighterState) -> String:
	return "|G%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d" % [f.glad_hop_tick, f.glad_open_ticks,
		f.glad_open_serial, f.glad_recast_ticks, f.glad_recast_slot, f.glad_recast_target, f.glad_juggle,
		f.glad_juggle_left, f.glad_soft_ticks, f.glad_soft_percent, f.glad_soft_by, f.glad_thumb_ticks,
		f.glad_thumb_target, f.glad_thumb_slot, f.glad_dash_px, f.glad_ext_count, f.glad_along_tick,
		f.glad_done_serial, f.glad_recast_pos.x, f.glad_recast_pos.y, f.glad_thumb_mana]


# --- Starting a Skill ---

## Called when `f` starts action `a` (CombatSim._start_action).
static func on_start(sim: CombatSim, f: FighterState, a: ActionData) -> void:
	f.glad_hop_tick = -1
	f.glad_dash_px = 0
	f.glad_ext_count = 0
	f.glad_along_tick = -1
	f.glad_done_serial = -1
	f.glad_encore_tick = -1
	# A press-again that was taken is spent.
	if f.glad_recast_ticks > 0:
		var owner := _recast_owner(f)
		if owner != null and owner.recast == a:
			f.glad_recast_ticks = 0
			if a.leap_to:
				_start_leap(sim, f)
	# Opening Act: the next Skill that throws something flies at three enemies.
	if a.opening_seconds > 0:
		f.glad_open_ticks = a.opening_seconds * CombatSim.TICKS_PER_SECOND
		f.glad_open_percent = a.opening_percent
	elif f.glad_open_ticks > 0 and a.is_special and a.projectile != null and a.shots < 2 and a.projectile.speed > 0:
		f.glad_open_ticks = 0
		f.glad_open_serial = f.action_serial
	if a.recast != null and a.recast_on_start and a.recast_seconds > 0:
		_arm_recast(sim, f, a, -1, f.pos)


## The Skill whose press-again `f` has armed.
static func _recast_owner(f: FighterState) -> ActionData:
	var list := f.supers() if f.glad_recast_slot == SUPER_SLOT else f.specials()
	var k := 0 if f.glad_recast_slot == SUPER_SLOT else f.glad_recast_slot
	return list[k] if k >= 0 and k < list.size() else null


static func _arm_recast(sim: CombatSim, f: FighterState, a: ActionData, target: int, at: Vector2i) -> void:
	var slot := SUPER_SLOT if a.is_gauge_move else sim.special_slot(f, a)
	if slot < 0:
		return
	f.glad_recast_slot = slot
	f.glad_recast_ticks = a.recast_seconds * CombatSim.TICKS_PER_SECOND
	f.glad_recast_target = target
	f.glad_recast_pos = at


## A leap recast: from where the user stands to just short of the enemy the Skill hit.
static func _start_leap(sim: CombatSim, f: FighterState) -> void:
	var to := f.glad_recast_pos
	var k := f.glad_recast_target
	if k >= 0 and k < sim.fighters.size() and sim.fighters[k].health_milli > 0 and not sim.fighters[k].lies_dead():
		to = sim.fighters[k].pos
	var stop := sim.config.glad_leap_stop_px * CombatSim.UNITS_PER_PX
	var away := CombatSim.unit_toward(to, f.pos)
	f.glad_leap_from = f.pos
	f.glad_leap_to = to + away * stop / Facing.SCALE if (to - f.pos).length_squared() > stop * stop else f.pos


## The button press: while a press-again is armed on `slot`, the button plays the Skill's `recast`.
static func press(f: FighterState, slot: int, a: ActionData) -> ActionData:
	if f.glad_recast_ticks > 0 and f.glad_recast_slot == slot and a != null and a.recast != null:
		return a.recast
	return a


## The shots a Skill fires: three at the next throw after Opening Act, else its own.
static func shots(f: FighterState, a: ActionData) -> int:
	return 3 if f.glad_open_serial == f.action_serial and a.shots < 3 else a.shots


static func shot_percent(f: FighterState, a: ActionData) -> int:
	return f.glad_open_percent if f.glad_open_serial == f.action_serial and a.shots < 3 else a.shot_percent


# --- Hits ---

## The damage of a hit of `a` by `f` on `t`, after the ordinary rules: a Duel's softened enemy, an Arena Floor, a Pit.
static func damage(sim: CombatSim, f: FighterState, fi: int, t: FighterState, ti: int, a: ActionData,
		damage_milli: int) -> int:
	var more := 0
	if f.glad_soft_ticks > 0 and ti != f.glad_soft_by:
		damage_milli = damage_milli * (100 - f.glad_soft_percent) / 100
	if sim.projectiles.size() > 0:
		for p in sim.projectiles:
			if p.owner == fi and p.action.floor_percent > 0 and p.action.floor_percent > more:
				var d := f.pos - p.pos
				var reach := p.action.projectile.radius * CombatSim.UNITS_PER_PX
				if d.x * d.x + d.y * d.y <= reach * reach:
					more = p.action.floor_percent
	return damage_milli * (100 + more) / 100


## After a hit landed (CombatSim._apply_results, before the target's death is checked). `damage_milli` is the hit's own
## damage after defense, `r` its result row, `results` the list this hit may add more hits to.
static func after_hit(sim: CombatSim, f: FighterState, fi: int, t: FighterState, ti: int, a: ActionData,
		damage_milli: int, r: Dictionary, results: Array[Dictionary]) -> void:
	if not CombatSim.hostile(f, t):
		return
	var extra: bool = r.has("no_chain")
	# Juggle: a hit on a lifted enemy keeps it up (before the lift of this very hit is given).
	if t.glad_juggle > 0 and t.health_milli > 0 and sim.is_stunned(t) and t.glad_juggle_left > 0:
		var add := mini(t.glad_juggle, t.glad_juggle_left)
		t.stun_ticks += add
		t.glad_juggle_left -= add
	if t.health_milli <= 0:
		on_kill(sim, f, a)
		return
	if a.lift_frames > 0 and lift(sim, t, ti, a.lift_frames) and a.juggle_frames > 0:
		t.glad_juggle = a.juggle_frames
		t.glad_juggle_left = sim.config.glad_juggle_cap_frames
	if extra:
		return
	if a.volley_count > 0 and a.volley_percent > 0:
		var bite := sim.after_defense_milli(sim.hit_damage_milli(f, a, false) * a.volley_percent / 100, t)
		for _k in a.volley_count:
			if t.health_milli <= 0:
				break
			sim._take_damage(t, bite)
			sim.add_threat(t, fi, sim.threat_of_hit(bite, 0))
			sim.events.append({"type": "echo", "attacker": fi, "target": ti, "damage": (bite + 500) / 1000})
	if a.drag_px > 0:
		drag(sim, f, t, a.drag_px)
	if a.soften_percent > 0 and a.soften_seconds > 0:
		t.glad_soft_ticks = a.soften_seconds * CombatSim.TICKS_PER_SECOND
		t.glad_soft_percent = a.soften_percent
		t.glad_soft_by = fi
	if a.mark_spread_px > 0 and a.mark_percent > 0:
		var reach := a.mark_spread_px * CombatSim.UNITS_PER_PX
		for o in sim.fighters:
			if o == t or o == f or o.stats.replica or o.lies_dead() or o.health_milli <= 0 or not CombatSim.hostile(f, o):
				continue
			var d := o.pos - t.pos
			if d.x * d.x + d.y * d.y <= reach * reach:
				sim.mark(o, a.mark_percent, a.mark_frames)
	if a.thumbs_seconds > 0 and f.glad_thumb_target != ti:
		f.glad_thumb_ticks = a.thumbs_seconds * CombatSim.TICKS_PER_SECOND
		f.glad_thumb_target = ti
		f.glad_thumb_slot = sim.special_slot(f, a)
		f.glad_thumb_mana = f.paid_mana_milli
	if a.recast != null and not a.recast_on_start and a.recast_seconds > 0:
		_arm_recast(sim, f, a, ti, t.pos)
	if a.encore_frames > 0 and f.status == FighterState.Status.ACTION and f.action == a and f.glad_ext_count < a.encore_max \
			and f.glad_encore_tick != sim.tick:
		f.glad_encore_tick = sim.tick
		if f.action_tick - a.encore_frames >= a.startup:
			f.glad_ext_count += 1
			f.action_tick -= a.encore_frames
			f.rehit_tick = -1


## `f` felled an enemy with `a`: Mercy goes on a little farther.
static func on_kill(sim: CombatSim, f: FighterState, a: ActionData) -> void:
	if a.mercy_px > 0 and f.status == FighterState.Status.ACTION and f.action == a and f.glad_ext_count < sim.config.glad_extend_max:
		f.glad_ext_count += 1
		f.glad_dash_px += a.mercy_px
		if a.move_distance > 0 and a.move_frames > 0:
			f.action_tick = maxi(a.startup, f.action_tick - maxi(1, a.mercy_px * a.move_frames / a.move_distance))


## Puts `t` in the air: held like a stun for `frames` (never a boss, nobody already stunned or still immune).
static func lift(sim: CombatSim, t: FighterState, index: int, frames: int) -> bool:
	if BossRules.is_boss(t) or t.stun_immunity_ticks > 0 or sim.is_stunned(t) or t.status == FighterState.Status.KO:
		return false
	sim._interrupt(t, index)
	t.clear_action()
	t.buffered = null
	t.buffer_ticks = 0
	t.status = FighterState.Status.HITSTUN
	t.stunned = true
	t.stun_ticks = frames
	t.poise_milli = 0
	sim.events.append({"type": "status", "target": index, "status": &"stunned"})
	return true


## Pulls `t` up to `px` toward `f`, never closer than SimConfig.glad_drag_stop_px (never a boss: _push_by).
static func drag(sim: CombatSim, f: FighterState, t: FighterState, px: int) -> void:
	var d := f.pos - t.pos
	var dist := CombatSim.isqrt(d.x * d.x + d.y * d.y) / CombatSim.UNITS_PER_PX
	var step := mini(px, dist - sim.config.glad_drag_stop_px)
	if step > 4:
		sim._push_by(t, Facing.from_offset(d.x, d.y), step, sim.config.glad_drag_frames)


# --- Every tick ---

## One tick of the timers (CombatSim._advance_timers) for fighter `f` (index `index`).
static func tick(sim: CombatSim, f: FighterState, index: int) -> void:
	f.glad_open_ticks = maxi(0, f.glad_open_ticks - 1)
	f.glad_recast_ticks = maxi(0, f.glad_recast_ticks - 1)
	if f.glad_soft_ticks > 0:
		f.glad_soft_ticks -= 1
		if f.glad_soft_ticks == 0:
			f.glad_soft_percent = 0
			f.glad_soft_by = -1
	if f.glad_juggle > 0 and not sim.is_stunned(f):
		f.glad_juggle = 0
		f.glad_juggle_left = 0
	if f.glad_thumb_ticks > 0:
		f.glad_thumb_ticks -= 1
		var k := f.glad_thumb_target
		var gone := k < 0 or k >= sim.fighters.size() or sim.fighters[k].health_milli <= 0 or sim.fighters[k].lies_dead()
		if gone:
			if f.glad_thumb_slot >= 0 and f.glad_thumb_slot < f.special_cd.size():
				f.special_cd[f.glad_thumb_slot] = 0
			sim.gain_mana(f, f.glad_thumb_mana)
			sim.events.append({"type": "thumb", "owner": index, "target": k, "down": true})
			f.glad_thumb_ticks = 0
		if f.glad_thumb_ticks == 0:
			f.glad_thumb_target = -1
	var a := f.action
	if f.stats.replica or a == null or f.status != FighterState.Status.ACTION:
		f.glad_dash_px = 0
		return
	# Hit and Run: when the movement is over the user hops back.
	if a.hop_px > 0 and a.move_frames > 0 and f.hitstop_ticks == 0:
		var from := a.move_start + a.move_frames
		var n := sim.config.glad_hop_frames
		var k := f.action_tick - from
		if k >= 0 and k < n and f.glad_hop_tick != f.action_tick:
			f.glad_hop_tick = f.action_tick
			var total: Vector2i = -Facing.VECTORS[f.facing] * a.hop_px * CombatSim.UNITS_PER_PX / Facing.SCALE
			f.pos += CombatSim._spread(total, k, n)
	# A leap: from where the user stood to the enemy, over the startup.
	if a.leap_to and f.action_tick < a.startup and f.hitstop_ticks == 0:
		f.pos = f.glad_leap_from + (f.glad_leap_to - f.glad_leap_from) * (f.action_tick + 1) / maxi(1, a.startup)
	# Mercy: the dash goes on.
	if f.glad_dash_px > 0:
		var step := mini(f.glad_dash_px, 20)
		f.pos += Facing.VECTORS[f.facing] * step * CombatSim.UNITS_PER_PX / Facing.SCALE
		f.glad_dash_px -= step


## Effects that hit (CombatSim._resolve_hits, next to the Wizard's): blades along the way. Hits go on `results`.
static func effects(sim: CombatSim, results: Array[Dictionary]) -> void:
	for i in sim.fighters.size():
		var f := sim.fighters[i]
		var a := f.action
		if f.stats.replica or f.status != FighterState.Status.ACTION or a == null or f.hitstop_ticks > 0:
			continue
		if a.along_count > 0 and a.move_frames > 0 and f.action_tick > a.move_start \
				and f.action_tick <= a.move_start + a.move_frames and f.glad_along_tick != f.action_tick:
			var gap := maxi(1, a.move_frames / a.along_count)
			if (f.action_tick - a.move_start) % gap == 0:
				f.glad_along_tick = f.action_tick
				area_hit(sim, results, i, f, f.pos, a.along_radius, a, a.along_percent, -1)


## A hit of `percent` of `a`'s damage on every enemy within `radius_px` of `at` for fighter `i`, but not `skip`.
static func area_hit(sim: CombatSim, results: Array[Dictionary], i: int, f: FighterState, at: Vector2i, radius_px: int,
		a: ActionData, percent: int, skip: int) -> void:
	var damage_milli := sim.hit_damage_milli(f, a, false) * percent / 100
	sim.events.append({"type": "burst", "owner": i, "pos": at, "radius": radius_px, "action": a.id})
	for j in sim.fighters.size():
		var t := sim.fighters[j]
		if j == i or j == skip or t.lies_dead() or t.stats.replica or not CombatSim.can_strike(f, t):
			continue
		var d := t.pos - at
		var reach := (radius_px + t.stats.radius()) * CombatSim.UNITS_PER_PX
		if d.x * d.x + d.y * d.y > reach * reach or t.is_bones() or t.is_tombstone():
			continue
		if t.is_invulnerable() or t.airborne_ticks > 0:
			sim.events.append({"type": "evade", "attacker": i, "target": j})
			continue
		var away := Facing.from_offset(d.x, d.y)
		results.append({"type": sim._defense_type(t, at), "attacker": i, "target": j, "action": a, "poise": int(a.poise),
			"facing": away if away != Facing.NONE else f.facing, "melee": false, "damage_milli": damage_milli,
			"serial": f.action_serial, "no_chain": true})
