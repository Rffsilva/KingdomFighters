class_name RangerRules
extends RefCounted
## The rules of the Ranger's Skill tree capstones (docs/content/skill-tree-capstones-spec.md, "Ranger"): Mark riders, traps,
## shots that bounce, split or ramp, movement that hits or returns, echoes, a storm that steers, a held charge. Every
## number is a field of the action, the projectile or SimConfig. Plain functions of the sim, integer math only, the same
## for every fighter; the fields are set by SkillUpgrades._apply_ranger_fx on the baked copy of a Skill.

const UNITS := CombatSim.UNITS_PER_PX


## Whether `t` (fighter index `j`) is a live enemy of fighter `f` the sim may strike.
static func _foe(sim: CombatSim, f: FighterState, t: FighterState) -> bool:
	return (t != f and t.health_milli > 0 and not t.lies_dead() and t.status != FighterState.Status.KO and not t.stats.replica
		and CombatSim.can_strike(f, t) and not t.is_bones() and not t.is_tombstone())


## The nearest live enemy of `f` (not in `skip`, by index) within `range_px` of `from`, as an index; -1 for none.
static func nearest_foe(sim: CombatSim, f: FighterState, from: Vector2i, range_px: int, skip: Array[int]) -> int:
	var best := -1
	var best_d := 0
	for j in sim.fighters.size():
		var t := sim.fighters[j]
		if skip.has(j) or not _foe(sim, f, t):
			continue
		var d := t.pos - from
		var d2 := d.x * d.x + d.y * d.y
		var reach := (range_px + t.stats.radius()) * UNITS
		if d2 > reach * reach or (best >= 0 and d2 >= best_d):
			continue
		best = j
		best_d = d2
	return best


## A hit result of `f` (index `i`) on fighter `j` for `damage_milli`, applied by the hit loop like any other (no chain).
static func _result(sim: CombatSim, i: int, j: int, a: ActionData, damage_milli: int, from: Vector2i) -> Dictionary:
	var f := sim.fighters[i]
	var t := sim.fighters[j]
	var away := Facing.from_offset(t.pos.x - from.x, t.pos.y - from.y)
	return {"type": sim._defense_type(t, from), "attacker": i, "target": j, "action": a, "poise": int(a.poise),
		"facing": away if away != Facing.NONE else f.facing, "melee": false, "damage_milli": damage_milli,
		"serial": -1, "no_chain": true}


# --- A hit lands ---

## Called by the hit loop for every hit that lands (after the Mark, before the status): `r` the result, `f` the attacker
## (index `r.attacker`), `t` the target, `a` the action. Mark riders, the status the hit puts, bounces, splits, echoes.
static func after_hit(sim: CombatSim, r: Dictionary, f: FighterState, t: FighterState, a: ActionData) -> void:
	if r.has("no_chain") or t.stats.replica:
		return
	var i: int = r.attacker
	var j: int = r.target
	var alive := t.health_milli > 0
	if a.blur_shot != null:
		f.blur_action = a.blur_shot
	if a.mark_percent > 0 and alive and t.mark_ticks > 0:
		t.mark_owner = i
		t.mark_jump = a.mark_jump or t.mark_jump
		if a.mark_renew:
			t.mark_action = a
		if a.mark_single:
			for k in sim.fighters.size():
				var u := sim.fighters[k]
				if u != t and u.mark_owner == i and u.mark_ticks > 0:
					u.mark_ticks = 0
					u.mark_percent = 0
					u.mark_heal_percent = 0
					u.mark_jump = false
		if a.mark_spread > 0:
			var done: Array[int] = [j]
			for _n in a.mark_spread:
				var k := nearest_foe(sim, f, t.pos, sim.config.ranger_spread_radius_px, done)
				if k < 0:
					break
				done.append(k)
				var u := sim.fighters[k]
				sim.mark(u, a.mark_percent, a.mark_frames)
				u.mark_owner = i
				u.mark_jump = a.mark_jump
				sim.events.append({"type": "mark", "attacker": i, "target": k})
	if a.mark_deepen > 0 and alive and t.mark_ticks > 0:
		t.mark_percent = mini(sim.config.ranger_mark_cap, t.mark_percent + a.mark_deepen)
	# The status this hit puts: a stronger one on a Marked target (a Skill's own, set before the loop reads it).
	if a.marked_status != null and alive and t.mark_ticks > 0:
		r["status"] = a.marked_status
	if a.splash_status != null and alive and a.splash_radius > 0:
		for k in sim.fighters.size():
			var u := sim.fighters[k]
			if k == j or not _foe(sim, f, u):
				continue
			var d := u.pos - t.pos
			var reach := (a.splash_radius + u.stats.radius()) * UNITS
			if d.x * d.x + d.y * d.y <= reach * reach:
				sim.apply_status(u, a.splash_status)
	if a.strike_echo_percent > 0 and alive:
		f.echo_queue.append_array([j, sim.config.ranger_echo_delay_ticks, a.strike_echo_percent])
		f.echo_action = a
	if a.spread_strikes and j < 62:
		f.strike_mask |= 1 << j
	if r.has("projectile") and r.projectile != null:
		_projectile_hit(sim, r.projectile, f, i, t, j, a)


## A shot that hit `t`: it bounces on to the nearest enemy not yet hit, and splits behind the first enemy it hits.
static func _projectile_hit(sim: CombatSim, p: ProjectileState, f: FighterState, i: int, t: FighterState, j: int, a: ActionData) -> void:
	var data := a.projectile
	if data == null or data.motion != ProjectileData.Motion.STRAIGHT:
		return
	if a.bounce > 0 and not p.child:
		if p.bounces_left < 0:
			p.bounces_left = a.bounce
	if a.bounce > 0 and p.bounces_left > 0:
		var skip: Array[int] = [j]
		skip.append_array(p.struck)
		skip.append_array(p.ignored)
		var k := nearest_foe(sim, f, t.pos, sim.config.ranger_bounce_range_px, skip)
		if k >= 0:
			var q := sim._copy_shot(p)
			q.pos = t.pos
			q.dir = CombatSim.unit_toward(t.pos, sim.fighters[k].pos)
			q.facing = Facing.from_offset(q.dir.x, q.dir.y)
			q.ticks_left = data.lifetime
			q.hits_left = 1
			q.child = true
			q.bounces_left = p.bounces_left - 1
			q.ignored.append_array(skip)
			sim.projectiles.append(q)
		p.bounces_left = 0
	if a.split > 0 and not p.child and not p.split_done:
		p.split_done = true
		var base := CombatSim.projectile_heading(p)
		for n in a.split:
			var d := base
			# the first goes straight on, the others a fan step to each side
			var turns := (n + 1) / 2
			for _t in turns:
				d = sim._turned(d, 1 if n % 2 == 1 else -1)
			var q := sim._copy_shot(p)
			q.pos = t.pos
			q.dir = d
			q.facing = Facing.from_offset(d.x, d.y)
			q.ticks_left = data.lifetime
			q.hits_left = 1
			q.child = true
			q.damage_milli = p.damage_milli * sim.config.ranger_split_percent / 100
			q.ignored.append(j)
			sim.projectiles.append(q)


## A projectile result just made (`res`) for shooter `p.owner`: ramps its damage with the hits already landed, and puts
## the first-hit and last-hit statuses. `p.hits_left` is still the count before this hit.
static func shape_projectile_hit(sim: CombatSim, p: ProjectileState, res: Dictionary, t: FighterState) -> void:
	var a := p.action
	var data := a.projectile
	var so_far := data.max_hits - p.hits_left
	if a.ramp_percent > 0 and so_far > 0 and (not a.ramp_marked or t.mark_ticks > 0):
		res["damage_milli"] = int(res["damage_milli"]) * (100 + a.ramp_percent * so_far) / 100
	if a.first_status != null and so_far == 0 and p.struck.size() <= 1:
		res["status"] = a.first_status
	if a.last_status != null and p.hits_left == 1:
		res["status"] = a.last_status
	if a.pull_to_centre > 0:
		res["push_px"] = a.pull_to_centre
		var toward := Facing.from_offset(p.pos.x - t.pos.x, p.pos.y - t.pos.y)
		if toward != Facing.NONE:
			res["facing"] = toward


## `damage_milli` of a hit, or the target's whole Health when it is a Marked enemy under `fell_percent` of its Health
## (a boss never).
static func fell(r: Dictionary, t: FighterState, a: ActionData, damage_milli: int) -> int:
	if a.fell_percent <= 0 or t.mark_ticks <= 0 or BossRules.is_boss(t):
		return damage_milli
	if t.health_milli * 100 < t.max_health() * 1000 * a.fell_percent:
		return maxi(damage_milli, t.health_milli + t.barrier_milli + 1000)
	return damage_milli


# --- Movement ---

## At the first movement frame of `a` (before it moves `f`): records where it started, lets a second press return to the
## start (`step_back_seconds`), and sends a chain's strike to an enemy not yet struck (`spread_strikes`). True when the
## movement was done here.
static func motion(sim: CombatSim, f: FighterState, a: ActionData, first: int) -> bool:
	if first != 0:
		return false
	var end_tick := a.move_start + a.move_frames
	if a.step_back_seconds > 0:
		if f.step_ticks > 0:
			f.path_origin = f.pos
			f.pos = f.step_origin
			f.step_ticks = 0
			f.moved_on_tick = end_tick
			sim.events.append({"type": "blink", "fighter": sim.fighters.find(f), "pos": f.pos})
			return true
		f.step_origin = f.pos
		f.step_ticks = a.step_back_seconds * CombatSim.TICKS_PER_SECOND
	f.path_origin = f.pos
	if a.spread_strikes or a.home_strike:
		var skip: Array[int] = []
		for j in mini(62, sim.fighters.size()) if a.spread_strikes else 0:
			if (f.strike_mask >> j) & 1 == 1:
				skip.append(j)
		var k := nearest_foe(sim, f, f.pos, sim.config.ranger_strike_range_px, skip)
		if k >= 0:
			var t := sim.fighters[k]
			var dir := CombatSim.unit_toward(f.pos, t.pos)
			var gap := t.stats.radius() + f.stats.radius() + 6
			f.pos = t.pos - dir * gap * UNITS / Facing.SCALE
			f.facing = Facing.from_offset(dir.x, dir.y)
			f.moved_on_tick = end_tick
			sim.events.append({"type": "blink", "fighter": sim.fighters.find(f), "pos": f.pos})
			return true
	return false


## The tick a Skill's movement ends: enemies near its path are hit (`path_hit_percent`), and a chain dash goes on to a
## second enemy. Results go on the list the hit loop applies.
static func landings(sim: CombatSim, results: Array[Dictionary]) -> void:
	for i in sim.fighters.size():
		var f := sim.fighters[i]
		var a := f.action
		if (f.stats.replica or f.status != FighterState.Status.ACTION or a == null or a.move_frames <= 0
				or (a.path_hit_percent <= 0 and not a.chain_dash) or f.hitstop_ticks > 0
				or f.land_serial == f.action_serial or f.action_tick < a.move_start + a.move_frames):
			continue
		f.land_serial = f.action_serial
		var base := hit_base(sim, f, a)
		if a.path_hit_percent > 0:
			var damage_milli := sim.hit_damage_milli(f, base, false) * a.path_hit_percent / 100
			var a0 := f.path_origin
			var b0 := f.pos
			var reach_px := sim.config.ranger_path_radius_px
			for j in sim.fighters.size():
				var t := sim.fighters[j]
				if not _foe(sim, f, t):
					continue
				var reach := (reach_px + t.stats.radius()) * UNITS
				if _segment_d2(a0, b0, t.pos) > reach * reach:
					continue
				if t.is_invulnerable() or t.airborne_ticks > 0:
					sim.events.append({"type": "evade", "attacker": i, "target": j})
					continue
				results.append(_result(sim, i, j, a, damage_milli, a0))
		if a.chain_dash:
			var skip: Array[int] = []
			skip.append_array(f.connected_with)
			var k := nearest_foe(sim, f, f.pos, sim.config.ranger_chain_range_px, skip)
			if k >= 0:
				var t2 := sim.fighters[k]
				var dir := CombatSim.unit_toward(f.pos, t2.pos)
				var gap := t2.stats.radius() + f.stats.radius() + 6
				f.pos = t2.pos - dir * gap * UNITS / Facing.SCALE
				f.facing = Facing.from_offset(dir.x, dir.y)
				sim.events.append({"type": "blink", "fighter": i, "pos": f.pos})
				if not t2.is_invulnerable() and t2.airborne_ticks <= 0:
					results.append(_result(sim, i, k, a, sim.hit_damage_milli(f, base, false) * sim.config.ranger_chain_percent / 100, f.pos))


## The action a movement's hit is worked out from (the Skill itself).
static func hit_base(sim: CombatSim, f: FighterState, a: ActionData) -> ActionData:
	return a


## Squared distance (sim units) from point `p` to the segment `a`-`b`.
static func _segment_d2(a: Vector2i, b: Vector2i, p: Vector2i) -> int:
	var ab := b - a
	var ap := p - a
	var len2 := ab.x * ab.x + ab.y * ab.y
	var qx := a.x
	var qy := a.y
	if len2 > 0:
		var dot := ap.x * ab.x + ap.y * ab.y
		if dot > 0:
			if dot >= len2:
				qx = b.x
				qy = b.y
			else:
				# scalar math: a Vector2i product would overflow 32 bits
				qx = a.x + ab.x * dot / len2
				qy = a.y + ab.y * dot / len2
	var dx := p.x - qx
	var dy := p.y - qy
	return dx * dx + dy * dy


# --- Echoes, timers ---

## The afterimages' second strikes: every echo owed counts down and, at 0, hits its target again for its share.
static func echo_beats(sim: CombatSim, results: Array[Dictionary]) -> void:
	for i in sim.fighters.size():
		var f := sim.fighters[i]
		if f.echo_queue.is_empty() or f.stats.replica:
			continue
		var keep: Array[int] = []
		for n in range(0, f.echo_queue.size(), 3):
			var j := f.echo_queue[n]
			var ticks := f.echo_queue[n + 1] - 1
			if ticks > 0:
				keep.append_array([j, ticks, f.echo_queue[n + 2]])
				continue
			var t := sim.fighters[j]
			if f.echo_action == null or not _foe(sim, f, t) or t.is_invulnerable() or f.lies_dead():
				continue
			var damage_milli := sim.hit_damage_milli(f, f.echo_action, false) * f.echo_queue[n + 2] / 100
			sim.events.append({"type": "burst", "owner": i, "pos": t.pos, "radius": 40, "action": f.echo_action.id})
			results.append(_result(sim, i, j, f.echo_action, damage_milli, f.pos))
		f.echo_queue = keep


## Every tick, before the fighter's own timers: the step-back and unseen counters run down; a jumping Mark leaves a fighter
## that fell for the nearest enemy of whoever marked it.
static func timers(sim: CombatSim, f: FighterState, index: int) -> void:
	# a Combo attack fires its Blur arrows once, on the first tick at or past its startup (a speed-up can skip a frame)
	if f.status == FighterState.Status.ACTION and f.action != null and f.blur_serial != f.action_serial and f.action_tick >= f.action.startup:
		f.blur_serial = f.action_serial
		blur(sim, index, f)
	f.step_ticks = maxi(0, f.step_ticks - 1)
	f.unseen_ticks = maxi(0, f.unseen_ticks - 1)
	f.next_hit_ticks = maxi(0, f.next_hit_ticks - 1)
	if f.next_hit_ticks == 0:
		f.next_hit_percent = 0
	if not f.mark_jump and f.mark_action == null:
		return
	if f.health_milli > 0 and f.status != FighterState.Status.KO:
		return
	var jumps := f.mark_jump
	var renew := f.mark_action
	f.mark_jump = false
	f.mark_action = null
	var owner_i := f.mark_owner
	if owner_i < 0 or owner_i >= sim.fighters.size() or f.mark_ticks <= 0:
		return
	var owner := sim.fighters[owner_i]
	if renew != null and renew.contact_buff != null and owner.health_milli > 0:
		sim.apply_buff(owner, renew.contact_buff)
	if not jumps:
		return
	var k := nearest_foe(sim, owner, f.pos, sim.config.ranger_bounce_range_px * 2, [])
	if k < 0 or sim.fighters[k] == f:
		return
	var u := sim.fighters[k]
	sim.mark(u, f.mark_percent, f.mark_ticks, f.mark_heal_percent)
	u.mark_owner = owner_i
	u.mark_jump = true
	sim.events.append({"type": "mark", "attacker": owner_i, "target": k})


## The first active frame of `a`: the user is unseen for `unseen_seconds`.
static func on_active(sim: CombatSim, i: int, f: FighterState) -> void:
	if f.action.blur_shot != null:
		f.blur_action = f.action.blur_shot
	if f.action.unseen_seconds > 0:
		f.unseen_ticks = f.action.unseen_seconds * CombatSim.TICKS_PER_SECOND
	if f.action.stalk_percent > 0:
		f.next_hit_percent = f.action.stalk_percent
		f.next_hit_ticks = sim.config.ranger_stalk_ticks


# --- Held charge ---

## The cast_hold index of the button that started `f`'s Skill: RT for a Super, LB / RB / LT for a Special by slot.
static func hold_button(sim: CombatSim, f: FighterState) -> int:
	var a := f.action
	if a == null:
		return -1
	if a.is_gauge_move:
		return 2
	return CombatSim.CHANNEL_BUTTONS[clampi(sim.special_slot(f, a), 0, 2)]


## A held-charge Skill waits on the last tick of its startup while its button is held (up to `hold_ticks`). True: the
## action stays this tick.
static func holds(sim: CombatSim, f: FighterState) -> bool:
	var a := f.action
	if a.hold_ticks <= 0 or f.action_tick != a.startup - 1 or f.hold_count >= a.hold_ticks:
		return false
	var k := hold_button(sim, f)
	if k < 0 or f.cast_hold[k] <= 0:
		return false
	f.hold_count += 1
	return true


## `damage_milli` of the shot just made, grown by the charge held (and the charge spent).
static func charged(f: FighterState, damage_milli: int) -> int:
	var a := f.action
	if a.hold_ticks <= 0:
		return damage_milli
	var out := damage_milli * (100 + a.hold_percent * mini(f.hold_count, a.hold_ticks) / a.hold_ticks) / 100
	f.hold_count = 0
	return out


# --- Projectiles ---

## A planted storm moves with the user's held direction.
static func steer(sim: CombatSim, p: ProjectileState) -> void:
	var data := p.action.projectile
	if data.steer_speed <= 0 or data.speed != 0:
		return
	var held := sim.fighters[p.owner].held_dir
	if held < 0 or held >= Facing.VECTORS.size():
		return
	p.pos += Facing.VECTORS[held] * sim._units_per_tick(data.steer_speed) / Facing.SCALE
	var hw := sim.config.arena_half_width * UNITS
	var hh := sim.config.arena_half_height * UNITS
	p.pos = Vector2i(clampi(p.pos.x, -hw, hw), clampi(p.pos.y, -hh, hh))


## A shot with `wall_bounce` that left the arena turns back off the wall it crossed.
static func wall_bounces(sim: CombatSim) -> void:
	var hw := sim.config.arena_half_width * UNITS
	var hh := sim.config.arena_half_height * UNITS
	for p in sim.projectiles:
		var a := p.action
		if a.wall_bounce <= 0 or a.projectile == null or a.projectile.motion != ProjectileData.Motion.STRAIGHT or p.ticks_left <= 0:
			continue
		if absi(p.pos.x) <= hw and absi(p.pos.y) <= hh:
			continue
		if p.walls_left < 0:
			p.walls_left = a.wall_bounce
		if p.walls_left <= 0:
			continue
		p.walls_left -= 1
		var h := CombatSim.projectile_heading(p)
		if absi(p.pos.x) > hw:
			h.x = -h.x
		if absi(p.pos.y) > hh:
			h.y = -h.y
		p.dir = h
		p.facing = Facing.from_offset(h.x, h.y)
		p.pos = Vector2i(clampi(p.pos.x, -hw, hw), clampi(p.pos.y, -hh, hh))
		p.struck.clear()
		p.ignored.clear()
		p.ticks_left += a.projectile.lifetime / 2


## The k-th nearest enemy (k = the shot's slot, wrapping) within the shot's seek range, for a SEEK shot with
## `hunt_spread`; null when there is none.
static func spread_prey(sim: CombatSim, p: ProjectileState) -> FighterState:
	var owner := sim.fighters[p.owner]
	var reach := p.action.projectile.seek_range
	var skip: Array[int] = []
	var order: Array[int] = []
	while true:
		var k := nearest_foe(sim, owner, p.pos, reach, skip)
		if k < 0:
			break
		skip.append(k)
		order.append(k)
	if order.is_empty():
		return null
	return sim.fighters[order[p.hunt_slot % order.size()]]


## Blur: a Combo attack of `f` (index `i`) that starts while a buff with `combo_shots` lasts fires that many arrows (the Skill's
## `blur_shot` action), a fan step apart.
static func blur(sim: CombatSim, i: int, f: FighterState) -> void:
	var a := f.action
	if f.buff == null or f.buff.combo_shots <= 0 or f.blur_action == null or a.is_special or a.is_gauge_move \
			or a.kind != ActionData.Kind.ATTACK or a == f.blur_action:
		return
	var shot := f.blur_action
	var base: Vector2i = Facing.VECTORS[f.facing]
	for n in f.buff.combo_shots:
		var d := base
		for _t in (n + 1) / 2:
			d = sim._turned(d, 1 if n % 2 == 1 else -1)
		var q := ProjectileState.new()
		q.owner = i
		q.action = shot
		q.action_serial = -1
		q.dir = d
		q.facing = Facing.from_offset(d.x, d.y)
		q.poise = int(shot.poise)
		q.damage_milli = sim.hit_damage_milli(f, shot, false)
		q.ticks_left = shot.projectile.lifetime
		q.hits_left = shot.projectile.max_hits
		q.pos = f.pos + d * shot.projectile.spawn_distance * UNITS / Facing.SCALE
		sim.projectiles.append(q)


## The percent more the next hit of `f` deals (Stalker), spent by this hit.
static func take_stalk(f: FighterState) -> int:
	var percent := f.next_hit_percent
	f.next_hit_percent = 0
	f.next_hit_ticks = 0
	return percent


## Whether `f` is unseen: enemies pick no target of it (while another stands).
static func unseen(f: FighterState) -> bool:
	return f.unseen_ticks > 0


# --- Gear cut set bonuses (docs/content/gear-sets-uniques-spec.md, step 4: Hunter, Volley, Trapper) ---

## The percent more a hit of `a` by `f` on `t` deals: Hunter 2 pieces (on a Marked target), Volley 2 pieces (Ranged, the
## Dexterity school), Trapper 4 pieces (on an enemy standing in a ground zone of a Trapper, from everyone).
static func cut_more_percent(sim: CombatSim, f: FighterState, t: FighterState, a: ActionData) -> int:
	var more := 0
	if f.stats.has_cut_armor():
		if t.mark_ticks > 0:
			more += f.stats.cut_rule(&"ranger_hunter_marked")
		var ranged := f.stats.cut_rule(&"ranger_volley_ranged")
		if ranged > 0 and sim.school_stat_of_action(f, a) == &"dexterity":
			more += ranged
	for p in sim.projectiles:
		if not p.action.projectile.is_zone():
			continue
		var owner := sim.fighters[p.owner]
		var share := owner.stats.cut_rule(&"ranger_trapper_exposed") if owner.stats.has_cut_armor() else 0
		if share <= 0 or owner.lies_dead() or not CombatSim.hostile(owner, t):
			continue
		var d := t.pos - p.pos
		var reach := (p.action.projectile.radius + t.stats.radius()) * UNITS
		if d.x * d.x + d.y * d.y <= reach * reach:
			more += share
			break
	return more


## Volley, 4 pieces: every third shot Skill of `f` (first shot `p`, already out) fires one more shot at a share of its
## damage, a little to the side.
static func cut_volley(sim: CombatSim, f: FighterState, p: ProjectileState) -> void:
	if not f.stats.has_cut_armor() or not f.action.is_special or f.action.is_gauge_move:
		return
	var every := f.stats.cut_rule(&"ranger_volley_third", 0)
	var data := f.action.projectile
	if every <= 0 or data == null or data.speed <= 0 or data.familiar or data.is_zone():
		return
	f.ranger_volley_count += 1
	if f.ranger_volley_count % every != 0:
		return
	var q := sim._copy_shot(p)
	var heading := sim.projectile_heading(p)
	q.pos = p.pos + Vector2i(-heading.y, heading.x) * (24 * UNITS) / Facing.SCALE
	q.damage_milli = p.damage_milli * f.stats.cut_rule(&"ranger_volley_third", 1) / 100
	sim.projectiles.append(q)


## Hunter, 4 pieces: a Marked enemy that dies gives Mana back to each Hunter on the other side and passes its Mark to
## the nearest enemy of theirs within the bonus's range.
static func cut_on_ko(sim: CombatSim, t: FighterState) -> void:
	if t.mark_ticks <= 0:
		return
	var reach := 0
	for c in sim.fighters:
		if c != t and c.health_milli > 0 and CombatSim.hostile(c, t) and c.stats.has_cut_armor() and c.stats.cut_rule(&"ranger_hunter_pass", 0) > 0:
			sim.gain_mana(c, c.stats.cut_rule(&"ranger_hunter_pass", 0) * 1000)
			reach = maxi(reach, c.stats.cut_rule(&"ranger_hunter_pass", 1))
	if reach <= 0:
		return
	var best: FighterState = null
	var best_d := 0
	for e in sim.fighters:
		if e == t or e.health_milli <= 0 or e.lies_dead() or e.status == FighterState.Status.KO or e.stats.replica or e.stats.team != t.stats.team:
			continue
		var d := e.pos - t.pos
		var d2 := d.x * d.x + d.y * d.y
		if d2 <= reach * reach * UNITS * UNITS and (best == null or d2 < best_d):
			best = e
			best_d = d2
	if best != null:
		sim.mark(best, t.mark_percent, t.mark_ticks, t.mark_heal_percent)
