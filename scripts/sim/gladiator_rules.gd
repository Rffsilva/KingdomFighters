class_name GladiatorRules
extends RefCounted
## The rules the Gladiator's Skill trees add (docs/content/skill-tree-capstones-spec.md, "Gladiator"), kept out of
## CombatSim so parallel class work merges cleanly. Integer math only; every number is a field of the action or of
## SimConfig, every state a FighterState `glad_*` variable (StateUtil copies them). All of it is symmetric: any
## fighter's Skill can carry these fields, and a boss is never stunned or moved by them.

## The slot number a Super's press-again uses (the Specials are 0 to 2).
const SUPER_SLOT := 3
const SLOWED: BuffData = preload("res://data/statuses/slowed.tres")


## The checksum text of the Gladiator state (only asked for when FighterState.glad_active()).
static func snapshot(f: FighterState) -> String:
	return "|G%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d" % [f.glad_hop_tick, f.glad_open_ticks,
		f.glad_open_serial, f.glad_recast_ticks, f.glad_recast_slot, f.glad_recast_target, f.glad_juggle,
		f.glad_juggle_left, f.glad_soft_ticks, f.glad_soft_percent, f.glad_soft_by, f.glad_thumb_ticks,
		f.glad_thumb_target, f.glad_thumb_slot, f.glad_dash_px, f.glad_ext_count, f.glad_along_tick,
		f.glad_done_serial, f.glad_recast_pos.x, f.glad_recast_pos.y, f.glad_thumb_mana] \
		+ "|%d|%d|%d|%d|%d|%d|%d|%d|%d" % [f.glad_arena_ticks, f.glad_arena_pos.x, f.glad_arena_pos.y,
		f.glad_arena_radius, f.glad_pit_ticks, f.glad_pit_target, f.glad_pit_percent, f.glad_dance_mask, f.glad_kill_count]


# --- Starting a Skill ---

## Called when `f` starts action `a` (CombatSim._start_action).
static func on_start(sim: CombatSim, f: FighterState, a: ActionData) -> void:
	f.glad_hop_tick = -1
	f.glad_dash_px = 0
	f.glad_ext_count = 0
	f.glad_along_tick = -1
	f.glad_done_serial = -1
	f.glad_encore_tick = -1
	f.glad_dance_mask = 0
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
	if f.stats.replica:
		return
	if a.recast != null and a.recast_on_start and a.recast_seconds > 0:
		_arm_recast(sim, f, a, -1, f.pos)
	# Arena Quake: the sand rises as a wall.
	if a.arena_px > 0 and a.arena_seconds > 0:
		sim._rubble_ring(f.pos, a.arena_px, a.arena_seconds)
		f.glad_arena_ticks = a.arena_seconds * CombatSim.TICKS_PER_SECOND
		f.glad_arena_pos = f.pos
		f.glad_arena_radius = a.arena_px / 2
		f.glad_arena_sand = a.sand_percent
		f.glad_arena_games = a.games_percent
		if a.pit_percent > 0:
			_pit(sim, f, a)


## Pit Fight: the strongest enemy inside the wall stays, every other enemy (never a boss) is thrown out of it.
static func _pit(sim: CombatSim, f: FighterState, a: ActionData) -> void:
	var fi := sim.fighters.find(f)
	var inside := (a.arena_px / 2) * CombatSim.UNITS_PER_PX
	var best := -1
	var best_hp := -1
	for j in sim.fighters.size():
		var t := sim.fighters[j]
		if j == fi or t.lies_dead() or t.stats.replica or t.health_milli <= 0 or not CombatSim.hostile(f, t):
			continue
		var d := t.pos - f.pos
		if d.x * d.x + d.y * d.y <= inside * inside and t.max_health() > best_hp:
			best = j
			best_hp = t.max_health()
	if best < 0:
		return
	f.glad_pit_target = best
	f.glad_pit_ticks = a.arena_seconds * CombatSim.TICKS_PER_SECOND
	f.glad_pit_percent = a.pit_percent
	for j in sim.fighters.size():
		var t := sim.fighters[j]
		if j == fi or j == best or t.lies_dead() or t.stats.replica or t.health_milli <= 0 or not CombatSim.hostile(f, t) \
				or BossRules.is_boss(t):
			continue
		var d := t.pos - f.pos
		if d.x * d.x + d.y * d.y <= inside * inside:
			var away := CombatSim.unit_toward(f.pos, t.pos)
			if away == Vector2i.ZERO:
				away = Vector2i(Facing.SCALE, 0)
			t.pos = f.pos + away * (a.arena_px / 2 + sim.config.glad_pit_push_px) * CombatSim.UNITS_PER_PX / Facing.SCALE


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


## A Skill's projectile has just been made at `p.pos` (CombatSim, where the shot is fired): Forest of Spears rings the
## place with rubble.
static func on_shot(sim: CombatSim, f: FighterState, p: ProjectileState) -> void:
	var a := f.action
	if a != null and a.pen_px > 0 and not f.stats.replica:
		sim._rubble_ring(p.pos, a.pen_px, a.pen_seconds)


# --- Hits ---

## The damage of a hit of `a` by `f` on `t`, after the ordinary rules: a Duel's softened enemy, an Arena Floor, a Pit, the
## emperor's verdict.
static func damage(sim: CombatSim, f: FighterState, fi: int, t: FighterState, ti: int, a: ActionData,
		damage_milli: int) -> int:
	damage_milli = cut_damage(sim, f, fi, t, ti, a, damage_milli)
	var more := 0
	if f.glad_soft_ticks > 0 and ti != f.glad_soft_by:
		damage_milli = damage_milli * (100 - f.glad_soft_percent) / 100
	for p in sim.projectiles:
		if p.owner == fi and p.action.floor_percent > more:
			var d := f.pos - p.pos
			var reach := p.action.projectile.radius * CombatSim.UNITS_PER_PX
			if d.x * d.x + d.y * d.y <= reach * reach:
				more = p.action.floor_percent
	if a.verdict_percent > 0 and t.health_milli > 0 and t.health_milli * 2 < t.max_health() * 1000:
		more += a.verdict_percent
		sim.events.append({"type": "thumb", "owner": fi, "target": ti, "down": true})
	if f.glad_pit_ticks > 0 and f.glad_pit_target == ti:
		more += f.glad_pit_percent
	elif t.glad_pit_ticks > 0 and t.glad_pit_target == fi:
		more += t.glad_pit_percent
	return damage_milli * (100 + more) / 100


## After a hit landed (CombatSim._apply_results, before the target's death is checked). `damage_milli` is the hit's own
## damage after defense, `r` its result row, `results` the list this hit may add more hits to.
static func after_hit(sim: CombatSim, f: FighterState, fi: int, t: FighterState, ti: int, a: ActionData,
		_damage_milli: int, r: Dictionary, results: Array[Dictionary]) -> void:
	cut_after_hit(sim, f, fi, t, r)
	if not CombatSim.hostile(f, t):
		return
	var extra: bool = r.has("no_chain")
	# Juggle: a hit on a lifted enemy keeps it up (before the lift of this very hit is given).
	if t.glad_juggle > 0 and t.health_milli > 0 and sim.is_stunned(t) and t.glad_juggle_left > 0:
		var add := mini(t.glad_juggle, t.glad_juggle_left)
		t.stun_ticks += add
		t.glad_juggle_left -= add
	if t.health_milli <= 0:
		on_kill(sim, f, fi, t, ti, a, results)
		return
	# Thumbs Down: the last blow of the show fells a non-boss under half Health and goes on to the next enemy.
	if a.fell and not BossRules.is_boss(t) and t.health_milli * 2 < t.max_health() * 1000:
		sim._take_damage(t, t.health_milli)
		sim.events.append({"type": "thumb", "owner": fi, "target": ti, "down": true, "fell": true})
		on_kill(sim, f, fi, t, ti, a, results)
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


## `f` felled enemy `t` with `a`: Mercy goes on a little farther, a felled enemy throws off its weapon (Spinning Titan),
## the show goes on (Ave Imperator), a Crowd's Champion titan lasts longer, the Games give the party Super.
static func on_kill(sim: CombatSim, f: FighterState, fi: int, t: FighterState, _ti: int, a: ActionData,
		results: Array[Dictionary]) -> void:
	if a.mercy_px > 0 and f.status == FighterState.Status.ACTION and f.action == a and f.glad_ext_count < sim.config.glad_extend_max:
		f.glad_ext_count += 1
		f.glad_dash_px += a.mercy_px
		if a.move_distance > 0 and a.move_frames > 0:
			f.action_tick = maxi(a.startup, f.action_tick - maxi(1, a.mercy_px * a.move_frames / a.move_distance))
	if a.felled_percent > 0 and a.felled_radius > 0:
		area_hit(sim, results, fi, f, t.pos, a.felled_radius, a, a.felled_percent, sim.fighters.find(t))
	if a.fell:
		_next_show(sim, results, fi, f, t, a)
	if f.buff != null and f.buff.glad_kill_seconds > 0 and f.glad_kill_count < sim.config.glad_kill_extend_max:
		f.glad_kill_count += 1
		f.buff_ticks += f.buff.glad_kill_seconds * CombatSim.TICKS_PER_SECOND
	for g in sim.fighters:
		if g.glad_arena_ticks <= 0 or g.glad_arena_games <= 0 or g.stats.replica or not CombatSim.hostile(g, t):
			continue
		var d := t.pos - g.glad_arena_pos
		var reach := g.glad_arena_radius * CombatSim.UNITS_PER_PX
		if d.x * d.x + d.y * d.y > reach * reach:
			continue
		for h in sim.fighters:
			if h.stats.replica or h.lies_dead() or h.status == FighterState.Status.KO or CombatSim.hostile(g, h):
				continue
			h.super_milli = mini(sim.super_max_milli(h), h.super_milli + g.glad_arena_games * sim.config.super_bar_size * 10)


## The show goes on: the nearest other enemy near `t` takes the whole blow.
static func _next_show(sim: CombatSim, results: Array[Dictionary], fi: int, f: FighterState, t: FighterState,
		a: ActionData) -> void:
	var reach := sim.config.glad_follow_up_px * CombatSim.UNITS_PER_PX
	var best := -1
	var best_d := 0
	for j in sim.fighters.size():
		var o := sim.fighters[j]
		if j == fi or o == t or o.lies_dead() or o.health_milli <= 0 or o.stats.replica or not CombatSim.can_strike(f, o):
			continue
		var d := o.pos - t.pos
		var d2 := d.x * d.x + d.y * d.y
		if d2 <= reach * reach and (best < 0 or d2 < best_d):
			best = j
			best_d = d2
	if best < 0:
		return
	var o := sim.fighters[best]
	var away := Facing.from_offset(o.pos.x - t.pos.x, o.pos.y - t.pos.y)
	results.append({"type": sim._defense_type(o, t.pos), "attacker": fi, "target": best, "action": a, "poise": int(a.poise),
		"facing": away if away != Facing.NONE else f.facing, "melee": false, "damage_milli": sim.hit_damage_milli(f, a, false),
		"serial": f.action_serial, "no_chain": true})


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
	cut_tick(f)
	f.glad_open_ticks = maxi(0, f.glad_open_ticks - 1)
	f.glad_recast_ticks = maxi(0, f.glad_recast_ticks - 1)
	if f.buff == null:
		f.glad_kill_count = 0
	if f.glad_soft_ticks > 0:
		f.glad_soft_ticks -= 1
		if f.glad_soft_ticks == 0:
			f.glad_soft_percent = 0
			f.glad_soft_by = -1
	if f.glad_juggle > 0 and not sim.is_stunned(f):
		f.glad_juggle = 0
		f.glad_juggle_left = 0
	if f.glad_pit_ticks > 0:
		f.glad_pit_ticks -= 1
		if f.glad_pit_ticks == 0:
			f.glad_pit_target = -1
			f.glad_pit_percent = 0
	if f.glad_arena_ticks > 0:
		f.glad_arena_ticks -= 1
		# Sandstorm: the sand slows and Marks every enemy inside.
		if f.glad_arena_sand > 0 and f.glad_arena_ticks % sim.config.glad_sand_beat_ticks == 0 and not f.stats.replica:
			var reach := f.glad_arena_radius * CombatSim.UNITS_PER_PX
			for o in sim.fighters:
				if o == f or o.stats.replica or o.lies_dead() or o.health_milli <= 0 or not CombatSim.hostile(f, o):
					continue
				var d := o.pos - f.glad_arena_pos
				if d.x * d.x + d.y * d.y <= reach * reach:
					sim.apply_status(o, SLOWED)
					sim.mark(o, f.glad_arena_sand, sim.config.glad_sand_mark_frames)
		if f.glad_arena_ticks == 0:
			f.glad_arena_sand = 0
			f.glad_arena_games = 0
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


## Effects that hit (CombatSim._resolve_hits, next to the Wizard's): blades along the way, the giant spear, the dance.
## Hits go on `results`.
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
		if a.giant_percent > 0 and f.glad_done_serial != f.action_serial and f.action_tick >= a.startup:
			f.glad_done_serial = f.action_serial
			var best := -1
			var best_hp := -1
			var reach := sim.config.glad_giant_range_px * CombatSim.UNITS_PER_PX
			for j in sim.fighters.size():
				var t := sim.fighters[j]
				if j == i or t.lies_dead() or t.stats.replica or t.health_milli <= 0 or not CombatSim.can_strike(f, t):
					continue
				var d := t.pos - f.pos
				if d.x * d.x + d.y * d.y <= reach * reach and t.max_health() > best_hp:
					best = j
					best_hp = t.max_health()
			if best >= 0:
				area_hit(sim, results, i, f, sim.fighters[best].pos, sim.config.glad_giant_radius_px, a, a.giant_percent, -1)
		if a.dance_count > 0 and f.glad_ext_count < a.dance_count and f.action_tick >= a.startup \
				and (f.action_tick - a.startup) % sim.config.glad_dance_gap == 0 and f.glad_along_tick != f.action_tick:
			f.glad_along_tick = f.action_tick
			_dance_step(sim, results, i, f, a)


## One leap of a Spear Dance: to the nearest enemy not yet visited, a blow there.
static func _dance_step(sim: CombatSim, results: Array[Dictionary], i: int, f: FighterState, a: ActionData) -> void:
	var best := -1
	var best_d := 0
	var reach := sim.config.glad_dance_range_px * CombatSim.UNITS_PER_PX
	for j in sim.fighters.size():
		var t := sim.fighters[j]
		if j == i or j >= 62 or (f.glad_dance_mask >> j) & 1 == 1 or t.lies_dead() or t.stats.replica or t.health_milli <= 0 \
				or not CombatSim.can_strike(f, t):
			continue
		var d := t.pos - f.pos
		var d2 := d.x * d.x + d.y * d.y
		if d2 <= reach * reach and (best < 0 or d2 < best_d):
			best = j
			best_d = d2
	if best < 0:
		f.glad_ext_count = a.dance_count
		return
	var t := sim.fighters[best]
	f.glad_dance_mask |= 1 << best
	f.glad_ext_count += 1
	var toward := CombatSim.unit_toward(f.pos, t.pos)
	var face := Facing.from_offset(t.pos.x - f.pos.x, t.pos.y - f.pos.y)
	if face != Facing.NONE:
		f.facing = face
	f.pos = t.pos - toward * sim.config.glad_leap_stop_px * CombatSim.UNITS_PER_PX / Facing.SCALE
	area_hit(sim, results, i, f, t.pos, sim.config.glad_dance_radius_px, a, a.dance_percent, -1)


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


# --- Set bonuses (docs/content/gear-sets-uniques-spec.md: champion, skirmisher, showman) ---

## `damage_milli` of a hit of `a` by `f` (fighter `fi`) on `t` (fighter `ti`) with the set bonuses: Ranged damage, the
## Showman's Melee and Ranged damage and its follow-up on a thrown-at enemy, and the Champion's softening of an enemy
## it challenged or taunted (what that enemy deals to the Champion).
static func cut_damage(sim: CombatSim, f: FighterState, fi: int, t: FighterState, ti: int, a: ActionData,
		damage_milli: int) -> int:
	if t.stats.has_cut_armor() and CombatSim.hostile(f, t):
		var soften := t.stats.cut_rule(&"gladiator_champion_soften")
		if soften > 0 and ((f.taunt_ticks > 0 and f.taunt_by == ti) or (f.glad_soft_ticks > 0 and f.glad_soft_by == ti)):
			damage_milli = damage_milli * (100 - soften) / 100
	if not f.stats.has_cut_armor():
		return damage_milli
	var ranged := f.stats.cut_rule(&"gladiator_ranged_damage")
	var show := f.stats.cut_rule(&"gladiator_showman_damage")
	var follow := f.stats.cut_rule(&"gladiator_showman_follow", 1)
	if ranged <= 0 and show <= 0 and follow <= 0:
		return damage_milli
	var kind := DruidRules.kind_of(sim, f, a)
	var more := 0
	if kind == DruidRules.KIND_RANGED:
		more += ranged + show
	elif kind == DruidRules.KIND_MELEE:
		more += show
		if follow > 0 and t.gladiator_throw_ticks > 0 and t.gladiator_throw_by == fi:
			more += follow
	return damage_milli * (100 + more) / 100


## After a hit landed (CombatSim._apply_results): a thrown hit (one a projectile carried) marks the enemy for the
## Showman's follow-up, and on a Marked enemy gives the Skirmisher a dodge charge back.
static func cut_after_hit(sim: CombatSim, f: FighterState, fi: int, t: FighterState, r: Dictionary) -> void:
	if not r.has("projectile") or r.melee or not CombatSim.hostile(f, t) or not f.stats.has_cut_armor():
		return
	var window := f.stats.cut_rule(&"gladiator_showman_follow", 0)
	if window > 0:
		t.gladiator_throw_ticks = window * CombatSim.TICKS_PER_SECOND
		t.gladiator_throw_by = fi
	var rest := f.stats.cut_rule(&"gladiator_skirmish_dodge")
	if rest > 0 and t.mark_ticks > 0 and f.gladiator_dodge_rest <= 0 and f.stamina_milli < f.max_stamina() * 1000:
		sim.gain_stamina(f, sim.dodge_cost_milli(f))
		f.gladiator_dodge_rest = rest * CombatSim.TICKS_PER_SECOND


## One tick of the set bonuses' timers.
static func cut_tick(f: FighterState) -> void:
	f.gladiator_dodge_rest = maxi(0, f.gladiator_dodge_rest - 1)
	if f.gladiator_throw_ticks > 0:
		f.gladiator_throw_ticks -= 1
		if f.gladiator_throw_ticks == 0:
			f.gladiator_throw_by = -1


## The checksum text of the set-bonus state.
static func cut_snapshot(f: FighterState) -> String:
	if f.gladiator_dodge_rest > 0 or f.gladiator_throw_ticks > 0:
		return "|Y%d|%d|%d" % [f.gladiator_dodge_rest, f.gladiator_throw_ticks, f.gladiator_throw_by]
	return ""
