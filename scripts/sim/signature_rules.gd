class_name SignatureRules
extends RefCounted
## The signature Unique of a weapon family (docs/design/weapon-customization.md, "Signature Uniques", decided 2026-12-09,
## numbers Proposed): one rule each that no other family has. Held Uniques (a beam, a flurry, verses), stuck knives, the
## Scourge's heal, the back stab, the root on the last enemy a charge reached, the blink behind a target and the pages'
## guard. Every number is a field of the action or the zone (ActionData "Signature Uniques", ProjectileData.guard_percent);
## the rules are the same for every fighter that holds the weapon (a monster too), integer math only. The rules that reuse
## older blocks (zones, chain jumps, piercing shots, the carry, the drag, line zones) are plain data.


## Called when `f` starts action `a` (CombatSim._start_action).
static func on_start(sim: CombatSim, f: FighterState, a: ActionData) -> void:
	f.sig_ticks = 0
	f.sig_verses = 1 if a.sig_verse_max > 0 else 0
	# Started without Y held (auto combat, the AI): the hold lasts a fixed time instead of the button.
	f.sig_auto = not f.defense_held
	f.sig_serial = -1
	f.sig_done = -1
	if a.sig_blink_range > 0:
		_blink(sim, f, a)
	if a.sig_chain_max > 0:
		f.sig_chain = f.sig_chain + 1 if f.sig_chain_ticks > 0 and f.sig_chain < a.sig_chain_max else 1
		f.sig_chain_ticks = a.sig_chain_ticks
	if a.sig_leap:
		_leap(sim, f, a)


## The Unique of `f` waits on its active frames (a beam, a flurry) or on the last tick of its startup (verses) while Y is
## held. True: the action stays this tick.
static func holds(sim: CombatSim, f: FighterState) -> bool:
	var a := f.action
	if a.sig_charge:
		return _charge_holds(f, a)
	if a.sig_verse_max > 0:
		return _verse_holds(sim, f, a)
	if f.action_tick != a.startup + 1 or f.sig_ticks >= a.sig_hold_max:
		return false
	f.sig_ticks += 1
	if _released(f, a):
		return false
	var drain := a.sig_hold_stamina * 1000 / CombatSim.TICKS_PER_SECOND
	if not sim.stamina_free(f):
		if f.stamina_milli < drain:
			return false
		f.stamina_milli -= drain
	if a.sig_hold_beat > 0 and f.sig_ticks % a.sig_hold_beat == 0:
		f.connected_with.clear()
	return true


## Whether the hold is over: Y let go (or, started without Y, the fixed time passed).
static func _released(f: FighterState, a: ActionData) -> bool:
	if f.sig_auto:
		return f.sig_ticks > a.sig_hold_min
	return not f.defense_held


static func _verse_holds(sim: CombatSim, f: FighterState, a: ActionData) -> bool:
	if f.action_tick != a.startup - 1 or f.sig_ticks >= a.sig_hold_max or f.sig_verses >= a.sig_verse_max:
		return false
	f.sig_ticks += 1
	if _released(f, a):
		return false
	if f.sig_ticks % maxi(1, a.sig_verse_ticks) == 0:
		var pay := a.sig_verse_stamina * 1000
		if not sim.stamina_free(f):
			if f.stamina_milli < pay:
				return false
			f.stamina_milli -= pay
		f.sig_verses += 1
		sim.events.append({"type": "verse", "fighter": sim.fighters.find(f), "verses": f.sig_verses})
		if f.sig_verses >= a.sig_verse_max:
			return false
	return true


## Percent of the damage of `a` that Recitation's verses give.
static func verse_percent(f: FighterState, a: ActionData) -> int:
	if f.action != a:
		return 100
	if a.sig_charge and a.sig_hold_max > 0:
		return 100 + a.sig_charge_percent * mini(f.sig_ticks, a.sig_hold_max) / a.sig_hold_max
	if a.sig_verse_max <= 0:
		return 100
	return 100 + a.sig_verse_percent * f.sig_verses


## The damage of a hit of `a` by `f` on `t` (after armor and the other bonuses): grown by the knives stuck in `t` and by a
## back hit. Each is its own factor, so a back hit is a double whatever else the hit carries.
static func damage(sim: CombatSim, f: FighterState, t: FighterState, a: ActionData, damage_milli: int) -> int:
	if a.sig_dist_range > 0 and CombatSim.hostile(f, t):
		var gap := clampi(sim.gap_px(f, t), 0, a.sig_dist_range)
		damage_milli = damage_milli * (a.sig_dist_near + (a.sig_dist_far - a.sig_dist_near) * gap / a.sig_dist_range) / 100
	if a.sig_low_percent > 0 and CombatSim.hostile(f, t):
		var max_milli := maxi(1, t.max_health() * 1000)
		var lost := clampi(max_milli - t.health_milli, 0, max_milli)
		damage_milli = damage_milli * (100 * max_milli + a.sig_low_percent * lost) / (100 * max_milli)
	if a.sig_crowd_percent > 0 and CombatSim.hostile(f, t):
		damage_milli = damage_milli * (100 + mini(a.sig_crowd_max, (_crowd(sim, f, a) - 1) * a.sig_crowd_percent)) / 100
	if t.sig_shatter_by >= 0 and _shatters(sim, f, t, a):
		damage_milli = damage_milli * (100 + t.sig_shatter_percent) / 100
	if a.sig_knife_percent > 0 and t.knife_ticks > 0:
		damage_milli = damage_milli * (100 + t.knife_count * a.sig_knife_percent) / 100
	if a.sig_back_percent > 0 and faces_away(t, f):
		damage_milli = damage_milli * (100 + a.sig_back_percent) / 100
	return damage_milli


## The enemies in the circle of `a` round `f`.
static func _crowd(sim: CombatSim, f: FighterState, a: ActionData) -> int:
	var n := 0
	for o in sim.fighters:
		if o != f and not o.lies_dead() and o.health_milli > 0 and CombatSim.hostile(f, o) and sim.gap_px(f, o) <= a.area_radius:
			n += 1
	return n


## Gives `f` Stamina back (never past the bar).
static func refund(f: FighterState, milli: int) -> void:
	f.stamina_milli = mini(f.max_stamina() * 1000, f.stamina_milli + milli)


## Reaper's Hook: an enemy that dies while marked drops a Health orb.
static func on_ko(sim: CombatSim, t: FighterState) -> void:
	if t.reap_ticks > 0:
		t.reap_ticks = 0
		sim._add_pickup(PickupState.Kind.HEALTH_POTION, t.pos, 0, sim.config.loot.potion_scatter_px, sim.config.loot.potion_ready_ticks, sim.config.loot.potion_life_ticks)
		sim.events.append({"type": "drop", "kind": &"potion", "pos": t.pos})


## Whether `t` faces away from `f`: `f` stands behind it (by facing, not by timing).
static func faces_away(t: FighterState, f: FighterState) -> bool:
	var d := f.pos - t.pos
	var dir := Facing.VECTORS[t.facing]
	return d.x * dir.x + d.y * dir.y < 0


## After a hit of `a` by `f` (index `fi`) on `t` that dealt `damage_milli`.
static func after_hit(sim: CombatSim, f: FighterState, fi: int, t: FighterState, a: ActionData, damage_milli: int) -> void:
	if not CombatSim.hostile(f, t):
		return
	if a.sig_knife_max > 0 and t.health_milli > 0:
		t.knife_count = mini(a.sig_knife_max, t.knife_count + 1)
		t.knife_ticks = a.sig_knife_seconds * CombatSim.TICKS_PER_SECOND
		sim.events.append({"type": "knife", "target": sim.fighters.find(t), "knives": t.knife_count})
	if a.sig_mana_back > 0 and damage_milli > 0:
		sim.gain_mana(f, a.sig_mana_back * 1000)
	if a.sig_hit_refund > 0 and f.sig_ticks < a.sig_hit_refund_max:
		f.sig_ticks += 1
		refund(f, a.sig_hit_refund * 1000)
	if a.sig_heal_percent > 0 and f.sig_ticks < a.sig_heal_max and not f.stats.replica:
		f.sig_ticks += 1
		sim._mend(f, f, f.max_health() * 1000 * a.sig_heal_percent / 100)
	if a.sig_kill_refund and t.health_milli <= 0:
		refund(f, a.stamina_cost * 1000)
	if a.sig_taunt_ticks > 0 and t.health_milli > 0:
		sim._taunt(t, fi, a.sig_taunt_ticks)
	if a.sig_reap_ticks > 0 and t.health_milli > 0:
		t.reap_ticks = a.sig_reap_ticks
	if a.sig_hop_px > 0 and t.health_milli > 0:
		sim._push_by(f, (sim._push_facing(f, t) + 4) % Facing.COUNT, a.sig_hop_px, 10)
	if a.sig_scourge_percent > 0 and damage_milli > 0 and not f.stats.replica:
		_scourge(sim, f, fi, a, damage_milli * a.sig_scourge_percent / 100)
	_after_hit_last(sim, f, fi, t, a)


## Half the damage (or whatever `amount_milli` is) heals the most hurt ally within range, the user when nobody is hurt
## more (an ally who stands at full Health is hurt least; the user keeps a tie).
static func _scourge(sim: CombatSim, f: FighterState, fi: int, a: ActionData, amount_milli: int) -> void:
	var best := fi
	var best_share := f.health_milli * 1000 / maxi(1, f.max_health() * 1000)
	for j in sim.fighters.size():
		var o := sim.fighters[j]
		if j == fi or sim._unhealable(f, o) or sim.gap_px(f, o) > a.sig_scourge_range:
			continue
		var share := o.health_milli * 1000 / maxi(1, o.max_health() * 1000)
		if share < best_share:
			best = j
			best_share = share
	var healed := sim._mend(f, sim.fighters[best], amount_milli)
	if healed > 0:
		sim.events.append({"type": "heal", "target": best, "amount": (healed + 500) / 1000, "healer": fi, "action": a.id})


## Once a tick: stuck knives wear off.
static func tick(f: FighterState) -> void:
	if f.reap_ticks > 0:
		f.reap_ticks -= 1
	f.sig_ward_ticks = maxi(0, f.sig_ward_ticks - 1)
	f.sig_thorn_ticks = maxi(0, f.sig_thorn_ticks - 1)
	if f.sig_chain_ticks > 0:
		f.sig_chain_ticks -= 1
		if f.sig_chain_ticks == 0:
			f.sig_chain = 0
	if f.sig_bind_ticks > 0:
		f.sig_bind_ticks -= 1
		if f.sig_bind_ticks == 0:
			f.sig_bind_with = -1
	if f.sig_shatter_by >= 0 and (f.status_effect == null or f.status_effect.id != &"chilled" or f.status_ticks <= 0):
		f.sig_shatter_by = -1
		f.sig_shatter_percent = 0
	if f.knife_ticks > 0:
		f.knife_ticks -= 1
		if f.knife_ticks == 0:
			f.knife_count = 0


## Once per action, when a charge's movement ends: the last enemy it hit is Rooted (never a boss: apply_status refuses).
static func effects(sim: CombatSim) -> void:
	for f in sim.fighters:
		var a := f.action
		if f.stats.replica or f.status != FighterState.Status.ACTION or a == null or a.sig_root_last == null \
				or f.sig_serial == f.action_serial or f.action_tick < a.move_start + a.move_frames:
			continue
		f.sig_serial = f.action_serial
		if f.connected_with.is_empty():
			continue
		var t := sim.fighters[f.connected_with[f.connected_with.size() - 1]]
		if t.health_milli > 0 and not t.lies_dead() and CombatSim.hostile(f, t):
			sim.apply_status(t, a.sig_root_last)


## Blink Slash: `f` appears behind the nearest enemy within `sig_blink_range` px (edge to edge), facing it.
static func _blink(sim: CombatSim, f: FighterState, a: ActionData) -> void:
	var best: FighterState = null
	var best_gap := 0
	for t in sim.fighters:
		if t == f or t.stats.replica or t.lies_dead() or t.status == FighterState.Status.KO or t.health_milli <= 0 \
				or not CombatSim.can_strike(f, t):
			continue
		var gap := sim.gap_px(f, t)
		if gap > a.sig_blink_range or (best != null and gap >= best_gap):
			continue
		best = t
		best_gap = gap
	if best == null:
		return
	var back: Vector2i = Facing.VECTORS[best.facing]
	var spot := best.pos - back * ((f.stats.radius() + best.stats.radius() + sim.config.blink_gap_px) * CombatSim.UNITS_PER_PX) / Facing.SCALE
	var hw := sim.config.arena_half_width * CombatSim.UNITS_PER_PX
	var hh := sim.config.arena_half_height * CombatSim.UNITS_PER_PX
	f.pos = Vector2i(clampi(spot.x, -hw, hw), clampi(spot.y, -hh, hh))
	var d := best.pos - f.pos
	var face := Facing.from_offset(d.x, d.y)
	if face != Facing.NONE:
		f.facing = face
	sim.events.append({"type": "blink", "fighter": sim.fighters.find(f), "pos": f.pos})


## The best percent of damage the pages (ProjectileData.guard_percent) round `t` take off: zones of `t`'s side that
## `t` stands in.
static func pages(sim: CombatSim, t: FighterState) -> int:
	var best := 0
	for p in sim.projectiles:
		var data := p.action.projectile
		if data.guard_percent <= best:
			continue
		var owner := sim.fighters[p.owner]
		if owner.lies_dead() or (owner != t and CombatSim.hostile(owner, t)):
			continue
		var d := t.pos - p.pos
		var reach := (data.radius + t.stats.radius()) * CombatSim.UNITS_PER_PX
		if d.x * d.x + d.y * d.y <= reach * reach:
			best = data.guard_percent
	return best


# --- The last fifteen Uniques (Bundle S3b, 2026-12-09) ---

## Ground Breaker: the swing is wound up while Y is held, on the last tick of its startup (`sig_hold_max` ticks at most;
## started without Y, `sig_hold_min`). No Stamina but the cost.
static func _charge_holds(f: FighterState, a: ActionData) -> bool:
	if f.action_tick != a.startup - 1 or f.sig_ticks >= a.sig_hold_max:
		return false
	f.sig_ticks += 1
	return not _released(f, a)


## The px Ground Breaker's quake has grown by with the hold so far.
static func charge_radius(f: FighterState) -> int:
	var a := f.action
	if a == null or not a.sig_charge or a.sig_hold_max <= 0:
		return 0
	return a.sig_charge_radius * mini(f.sig_ticks, a.sig_hold_max) / a.sig_hold_max


## Slides `t` to `dest` over `frames` ticks (never a boss, nor a body standing its ground).
static func slide(sim: CombatSim, t: FighterState, dest: Vector2i, frames: int) -> void:
	if BossRules.is_boss(t) or sim._standing(t):
		return
	var hw := sim.config.arena_half_width * CombatSim.UNITS_PER_PX
	var hh := sim.config.arena_half_height * CombatSim.UNITS_PER_PX
	t.push_total = Vector2i(clampi(dest.x, -hw, hw), clampi(dest.y, -hh, hh)) - t.pos
	t.push_frames = maxi(1, frames)
	t.push_done = 0


## The unique action id of fighter `fi` (what the events of a delayed effect name).
static func _unique_id(sim: CombatSim, fi: int) -> StringName:
	var u := sim.weapon_of(sim.fighters[fi]).unique_action()
	return u.id if u != null else &"signature"


## Damage that is not a hit of its own (a thorn, a bond, a cut, a landing): `amount_milli` to `t`, shown as a hit.
static func _hurt(sim: CombatSim, by: int, t: FighterState, ti: int, amount_milli: int, action_id: StringName) -> void:
	if amount_milli <= 0 or t.health_milli <= 0 or t.lies_dead() or t.status == FighterState.Status.KO:
		return
	var absorbed := sim._take_damage(t, amount_milli, false)
	if by >= 0 and by < sim.fighters.size():
		sim.add_threat(t, by, sim.threat_of_hit(amount_milli, 0))
	sim.events.append({"type": "hit", "attacker": by, "target": ti, "action": action_id, "poise": 0, "gauge": false,
		"damage": (amount_milli + 500) / 1000, "lightning": false, "hitstop": 0, "melee": false, "barrier": (absorbed + 500) / 1000})
	sim._check_ko(t, ti)


## Whether a Combo hit of `f` (action `a`) on the Chilled `t` shatters (Frost Nova's mark).
static func _shatters(sim: CombatSim, f: FighterState, t: FighterState, a: ActionData) -> bool:
	if t.sig_shatter_by != sim.fighters.find(f) or t.status_effect == null or t.status_ticks <= 0 \
			or t.status_effect.id != &"chilled":
		return false
	var w := sim.weapon_of(f)
	return a == w.light_attack or a == w.medium_attack or a == w.heavy_attack


## Consecrate: the next hit of an enemy on a warded `t` deals nothing and breaks the ward.
static func ward(sim: CombatSim, f: FighterState, t: FighterState, damage_milli: int) -> int:
	if t.sig_ward_ticks <= 0 or damage_milli <= 0 or not CombatSim.hostile(f, t):
		return damage_milli
	t.sig_ward_ticks = 0
	sim.events.append({"type": "ward_break", "target": sim.fighters.find(t)})
	return 0


## The Unique button: while Javelin's spear stays where it landed, the Unique plays `sig_follow` (the leap to it).
static func press(sim: CombatSim, f: FighterState, a: ActionData) -> ActionData:
	if a != null and a.sig_follow != null and marker_of(sim, f, a.sig_marker) != null:
		return a.sig_follow
	return a


## The marker (a stuck spear) of `f` that action `marker_action` left, null with none.
static func marker_of(sim: CombatSim, f: FighterState, marker_action: ActionData) -> ProjectileState:
	var me := sim.fighters.find(f)
	for p in sim.projectiles:
		if p.owner == me and p.action == marker_action and p.action.projectile.marker:
			return p
	return null


## Javelin's leap: the user slides to its stuck spear over the action's startup, and the spear is gone.
static func _leap(sim: CombatSim, f: FighterState, a: ActionData) -> void:
	var m: ProjectileState = null
	var me := sim.fighters.find(f)
	for p in sim.projectiles:
		if p.owner == me and p.action.projectile.marker:
			m = p
	if m == null:
		return
	f.push_total = m.pos - f.pos
	f.push_frames = maxi(1, a.startup)
	f.push_done = 0
	sim.events.append({"type": "leap", "fighter": me, "from": f.pos, "to": m.pos})
	sim.projectiles.erase(m)


## Javelin: a projectile of an action with a marker that has ended leaves the marker where it ended (once per owner: an older
## one goes). `kept` is the list of the projectiles that stay this tick; the marker joins it.
static func landed(sim: CombatSim, p: ProjectileState, kept: Array[ProjectileState]) -> void:
	var a := p.action
	if a.sig_marker == null or a.sig_marker.projectile == null:
		return
	var owner := sim.fighters[p.owner]
	if owner.lies_dead() or owner.stats.replica:
		return
	for q in kept:
		if q.owner == p.owner and q.action == a.sig_marker:
			kept.erase(q)
			break
	var hw := sim.config.arena_half_width * CombatSim.UNITS_PER_PX
	var hh := sim.config.arena_half_height * CombatSim.UNITS_PER_PX
	var m := ProjectileState.new()
	m.owner = p.owner
	m.action = a.sig_marker
	m.action_serial = p.action_serial
	m.pos = Vector2i(clampi(p.pos.x, -hw, hw), clampi(p.pos.y, -hh, hh))
	m.facing = p.facing
	m.ticks_left = a.sig_marker.projectile.lifetime
	m.hits_left = 0
	kept.append(m)
	sim.events.append({"type": "stuck", "fighter": p.owner, "pos": m.pos})


## Dawn Step: the Unique pressed again cancels what is left of the step, up to `sig_chain_max` steps in a row.
static func again(f: FighterState, a: ActionData) -> bool:
	return a.sig_chain_max > 0 and f.action == a and f.sig_chain_ticks > 0 and f.sig_chain < a.sig_chain_max \
		and f.action_tick > a.startup


## Gravity Well: every `heal_interval` ticks the zone `p` pulls the enemies standing in it toward its centre.
static func well(sim: CombatSim, p: ProjectileState, data: ProjectileData) -> void:
	if data.pull_px <= 0 or (data.lifetime + p.life_extra - p.ticks_left) % maxi(1, data.heal_interval) != 0:
		return
	var owner := sim.fighters[p.owner]
	if owner.lies_dead():
		return
	for t in sim.fighters:
		if t == owner or t.stats.replica or t.lies_dead() or t.status == FighterState.Status.KO or t.health_milli <= 0 \
				or not CombatSim.hostile(owner, t) or not sim.projectile_touches(p, t):
			continue
		var d := p.pos - t.pos
		var dist := CombatSim.isqrt(d.x * d.x + d.y * d.y)
		var step := mini(data.pull_px * CombatSim.UNITS_PER_PX, dist)
		if step > 0:
			slide(sim, t, t.pos + d * step / dist, data.pull_frames)


## After a hit of `a` by `f` on the hostile `t` (the rules of the last fifteen Uniques).
static func _after_hit_last(sim: CombatSim, f: FighterState, fi: int, t: FighterState, a: ActionData) -> void:
	var ti := sim.fighters.find(t)
	# Frost Nova: the Chill it puts on is marked for the user's next Combo hit; a Combo hit on a marked Chill ends it.
	if a.sig_shatter_percent > 0:
		t.sig_shatter_by = fi
		t.sig_shatter_percent = a.sig_shatter_percent
	elif t.sig_shatter_by >= 0 and _shatters(sim, f, t, a):
		t.status_effect = null
		t.status_ticks = 0
		t.sig_shatter_by = -1
		t.sig_shatter_percent = 0
		sim.events.append({"type": "shatter", "attacker": fi, "target": ti})
	# Shadow Step: the thrown knife's target and the user swap places.
	if a.sig_swap and t.health_milli > 0 and not BossRules.is_boss(t) and not t.stats.replica and not sim._standing(t) \
			and f.status != FighterState.Status.KO:
		var from := f.pos
		f.pos = t.pos
		t.pos = from
		t.push_done = t.push_frames
		sim.events.append({"type": "swap", "fighter": fi, "target": ti, "from": from, "to": f.pos})
	# Gloam Dash: the enemy is cut again later.
	if a.sig_cut_ticks > 0 and t.health_milli > 0:
		t.sig_cut_ticks = a.sig_cut_ticks
		t.sig_cut_by = fi
		t.sig_cut_milli = sim.hit_damage_milli(f, a, true) * a.sig_cut_percent / 100
	# Verse of Binding: the target and the nearest other enemy are bound.
	if a.sig_bind_ticks > 0 and t.health_milli > 0:
		_bind(sim, f, fi, t, ti, a)
	# Halberd Hook: the first enemy hit is thrown behind the user.
	if a.sig_hook_px > 0 and f.sig_done != f.action_serial and t.health_milli > 0 and not BossRules.is_boss(t) \
			and not t.stats.replica and not sim._standing(t):
		f.sig_done = f.action_serial
		var back: Vector2i = Facing.VECTORS[(f.facing + 4) % Facing.COUNT]
		slide(sim, t, f.pos + back * (a.sig_hook_px * CombatSim.UNITS_PER_PX) / Facing.SCALE, 14)
		t.sig_slam_ticks = 15
		t.sig_slam_by = fi
		t.sig_slam_milli = sim.hit_damage_milli(f, a, true) * a.sig_hook_percent / 100
		t.sig_slam_radius = a.sig_hook_radius
	# Sun Palm: the enemy knocked back is watched for a wall or another enemy.
	if a.sig_crash_percent > 0 and a.shoves and t.health_milli > 0 and not BossRules.is_boss(t) and t.push_frames > 0:
		t.sig_crash_ticks = t.push_frames + 3
		t.sig_crash_by = fi
		t.sig_crash_milli = sim.hit_damage_milli(f, a, true) * a.sig_crash_percent / 100
		t.sig_crash_dest = t.pos + t.push_total


## Verse of Binding: `t` and the nearest other enemy within `sig_bind_range` px of it (edge to edge) are bound to each other.
static func _bind(sim: CombatSim, f: FighterState, fi: int, t: FighterState, ti: int, a: ActionData) -> void:
	var best := -1
	var best_gap := 0
	for j in sim.fighters.size():
		var o := sim.fighters[j]
		if o == t or o.stats.replica or o.lies_dead() or o.status == FighterState.Status.KO or o.health_milli <= 0 \
				or not CombatSim.hostile(f, o):
			continue
		var gap := sim.gap_px(t, o)
		if gap <= a.sig_bind_range and (best < 0 or gap < best_gap):
			best = j
			best_gap = gap
	if best < 0:
		return
	_unbind(sim, t)
	_unbind(sim, sim.fighters[best])
	t.sig_bind_ticks = a.sig_bind_ticks
	t.sig_bind_with = best
	t.sig_bind_percent = a.sig_bind_percent
	var o := sim.fighters[best]
	o.sig_bind_ticks = a.sig_bind_ticks
	o.sig_bind_with = ti
	o.sig_bind_percent = a.sig_bind_percent
	sim.events.append({"type": "bind", "attacker": fi, "target": ti, "other": best})


## Ends `t`'s bond (and its partner's, when they point at each other).
static func _unbind(sim: CombatSim, t: FighterState) -> void:
	if t.sig_bind_with >= 0 and t.sig_bind_with < sim.fighters.size():
		var o := sim.fighters[t.sig_bind_with]
		if o.sig_bind_with == sim.fighters.find(t):
			o.sig_bind_ticks = 0
			o.sig_bind_with = -1
	t.sig_bind_ticks = 0
	t.sig_bind_with = -1


## After a hit of `f` (index `fi`, action `a`) on `t` (index `ti`) that dealt `damage_milli`: the thorns round the user of
## Thorn Burst send damage back, and the Verse of Binding shares it with the partner (a share is not a hit: it never loops).
static func on_struck(sim: CombatSim, f: FighterState, fi: int, t: FighterState, ti: int, a: ActionData, damage_milli: int) -> void:
	if not CombatSim.hostile(f, t):
		return
	if t.sig_thorn_ticks > 0 and f.health_milli > 0 and f.status != FighterState.Status.KO:
		var back := sim.after_defense_milli(t.sig_thorn_milli, f)
		if back > 0:
			sim._take_damage(f, back)
			sim.events.append({"type": "thorns", "attacker": fi, "target": ti, "damage": (back + 500) / 1000})
			sim._check_ko(f, fi)
	if t.sig_bind_ticks > 0 and t.sig_bind_with >= 0 and damage_milli > 0:
		var o := sim.fighters[t.sig_bind_with]
		if o.sig_bind_ticks > 0 and o.sig_bind_with == ti:
			_hurt(sim, fi, o, t.sig_bind_with, damage_milli * t.sig_bind_percent / 100, a.id)


## Once per action on its first active frame (Consecrate's ward, Lash Pull, Thorn Burst's thorns, Holy Word's cleanse), and
## the delayed hits (a cut, a landing, a crash).
static func effects_last(sim: CombatSim) -> void:
	for i in sim.fighters.size():
		var f := sim.fighters[i]
		var a := f.action
		if not f.stats.replica and f.status == FighterState.Status.ACTION and a != null and f.hitstop_ticks == 0 \
				and f.sig_done != f.action_serial and f.action_tick >= a.startup:
			if a.sig_ward_ticks > 0:
				f.sig_done = f.action_serial
				_ward(sim, f, i, a)
			elif a.sig_pull_range > 0:
				f.sig_done = f.action_serial
				_lash_pull(sim, f, i, a)
			elif a.sig_thorn_ticks > 0:
				f.sig_done = f.action_serial
				f.sig_thorn_ticks = a.sig_thorn_ticks
				f.sig_thorn_milli = sim.hit_damage_milli(f, a, true) * a.sig_thorn_percent / 100
				sim.events.append({"type": "thorn_up", "fighter": i, "ticks": a.sig_thorn_ticks})
			elif a.sig_cleanse_percent > 0:
				f.sig_done = f.action_serial
				_cleanse(sim, f, i, a)
	for j in sim.fighters.size():
		var t := sim.fighters[j]
		if t.sig_cut_ticks > 0:
			t.sig_cut_ticks -= 1
			if t.sig_cut_ticks == 0 and t.sig_cut_by >= 0:
				_hurt(sim, t.sig_cut_by, t, j, sim.after_defense_milli(t.sig_cut_milli, t), _unique_id(sim, t.sig_cut_by))
		if t.sig_slam_ticks > 0:
			t.sig_slam_ticks -= 1
			if t.sig_slam_ticks == 0:
				_slam(sim, t, j)
		if t.sig_crash_ticks > 0:
			_crash(sim, t, j)


## Consecrate: the nearest ally within range (the user when none) is warded.
static func _ward(sim: CombatSim, f: FighterState, fi: int, a: ActionData) -> void:
	var best := fi
	var best_gap := 0
	var found := false
	for j in sim.fighters.size():
		var o := sim.fighters[j]
		if j == fi or sim._unhealable(f, o):
			continue
		var gap := sim.gap_px(f, o)
		if gap <= a.sig_ward_range and (not found or gap < best_gap):
			best = j
			best_gap = gap
			found = true
	sim.fighters[best].sig_ward_ticks = a.sig_ward_ticks
	sim.events.append({"type": "ward", "fighter": fi, "target": best, "ticks": a.sig_ward_ticks})


## Lash Pull: the most hurt ally within range in front is pulled to the user's side; with none hurt, the nearest enemy there.
static func _lash_pull(sim: CombatSim, f: FighterState, fi: int, a: ActionData) -> void:
	var ally := -1
	var ally_share := 1000
	var foe := -1
	var foe_gap := 0
	for j in sim.fighters.size():
		var o := sim.fighters[j]
		if j == fi or o.stats.replica or o.lies_dead() or o.status == FighterState.Status.KO or o.health_milli <= 0 \
				or sim.gap_px(f, o) > a.sig_pull_range or sim._aim_score(f, o, f.facing) < sim.config.aim_assist_cone_cos:
			continue
		if CombatSim.hostile(f, o):
			var gap := sim.gap_px(f, o)
			if foe < 0 or gap < foe_gap:
				foe = j
				foe_gap = gap
		else:
			var share := o.health_milli * 1000 / maxi(1, o.max_health() * 1000)
			if share < ally_share:
				ally = j
				ally_share = share
	var pulled := ally if ally >= 0 else foe
	if pulled < 0:
		return
	var t := sim.fighters[pulled]
	var side := Vector2i(-Facing.VECTORS[f.facing].y, Facing.VECTORS[f.facing].x)
	var ahead: Vector2i = Facing.VECTORS[f.facing]
	var gap_units := (f.stats.radius() + t.stats.radius() + 10) * CombatSim.UNITS_PER_PX
	var spot := f.pos + (side if ally >= 0 else ahead) * gap_units / Facing.SCALE
	slide(sim, t, spot, 10)
	sim.events.append({"type": "pull", "fighter": fi, "target": pulled, "ally": ally >= 0})


## Holy Word: Slowed, Rooted and Burning come off the allies in range (the user too); each effect removed heals them.
static func _cleanse(sim: CombatSim, f: FighterState, fi: int, a: ActionData) -> void:
	for j in sim.fighters.size():
		var o := sim.fighters[j]
		if (j != fi and sim._unhealable(f, o)) or o.stats.replica or o.lies_dead() or o.health_milli <= 0 \
				or sim.gap_px(f, o) > a.area_radius:
			continue
		var s := o.status_effect
		if s == null or o.status_ticks <= 0 or not (s.id == &"slowed" or s.id == &"burning" or s.rooted):
			continue
		o.status_effect = null
		o.status_ticks = 0
		var healed := sim._mend(f, o, o.max_health() * 1000 * a.sig_cleanse_percent / 100)
		sim.events.append({"type": "cleanse", "fighter": fi, "target": j})
		if healed > 0:
			sim.events.append({"type": "heal", "target": j, "amount": (healed + 500) / 1000, "healer": fi, "action": a.id})


## Halberd Hook: the thrown enemy `t` has landed: it and every enemy of the thrower within the radius take the landing.
static func _slam(sim: CombatSim, t: FighterState, ti: int) -> void:
	var by := t.sig_slam_by
	if by < 0 or by >= sim.fighters.size():
		return
	var thrower := sim.fighters[by]
	var reach := t.sig_slam_radius * CombatSim.UNITS_PER_PX
	sim.events.append({"type": "slam", "attacker": by, "pos": t.pos, "radius": t.sig_slam_radius})
	for j in sim.fighters.size():
		var o := sim.fighters[j]
		if o.stats.replica or o.lies_dead() or o.health_milli <= 0 or not CombatSim.hostile(thrower, o):
			continue
		var d := o.pos - t.pos
		if j == ti or d.x * d.x + d.y * d.y <= (reach + o.stats.radius() * CombatSim.UNITS_PER_PX) * (reach + o.stats.radius() * CombatSim.UNITS_PER_PX):
			_hurt(sim, by, o, j, sim.after_defense_milli(t.sig_slam_milli, o), _unique_id(sim, by))


## Sun Palm: the knocked enemy `t` meets another enemy of the Monk (both take the bonus) or ends short of where the knock
## should have taken it, which is a wall (it takes the bonus).
static func _crash(sim: CombatSim, t: FighterState, ti: int) -> void:
	t.sig_crash_ticks -= 1
	var by := t.sig_crash_by
	if by < 0 or by >= sim.fighters.size() or t.health_milli <= 0 or t.lies_dead():
		t.sig_crash_ticks = 0
		return
	var thrower := sim.fighters[by]
	for j in sim.fighters.size():
		var o := sim.fighters[j]
		if o == t or j == by or o.stats.replica or o.lies_dead() or o.health_milli <= 0 or not CombatSim.hostile(thrower, o):
			continue
		var reach := (t.stats.radius() + o.stats.radius() + 4) * CombatSim.UNITS_PER_PX
		var d := o.pos - t.pos
		if d.x * d.x + d.y * d.y <= reach * reach:
			t.sig_crash_ticks = 0
			sim.events.append({"type": "crash", "attacker": by, "target": ti, "other": j, "pos": t.pos})
			_hurt(sim, by, t, ti, sim.after_defense_milli(t.sig_crash_milli, t), _unique_id(sim, by))
			_hurt(sim, by, o, j, sim.after_defense_milli(t.sig_crash_milli, o), _unique_id(sim, by))
			return
	if t.push_done >= t.push_frames or t.sig_crash_ticks <= 0:
		t.sig_crash_ticks = 0
		var off := t.pos - t.sig_crash_dest
		var near := 10 * CombatSim.UNITS_PER_PX
		if off.x * off.x + off.y * off.y > near * near:
			sim.events.append({"type": "crash", "attacker": by, "target": ti, "other": -1, "pos": t.pos})
			_hurt(sim, by, t, ti, sim.after_defense_milli(t.sig_crash_milli, t), _unique_id(sim, by))


## The part of a fighter's state these rules add to the checksum (only while something runs).
static func snapshot(f: FighterState) -> String:
	if f.sig_ward_ticks <= 0 and f.sig_thorn_ticks <= 0 and f.sig_shatter_by < 0 and f.sig_cut_ticks <= 0 and f.sig_bind_ticks <= 0 \
			and f.sig_slam_ticks <= 0 and f.sig_crash_ticks <= 0 and f.sig_chain_ticks <= 0:
		return ""
	return "|S%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d" % [f.sig_ward_ticks, f.sig_thorn_ticks, f.sig_thorn_milli, f.sig_shatter_by,
		f.sig_cut_ticks, f.sig_cut_by, f.sig_bind_ticks, f.sig_bind_with, f.sig_slam_ticks, f.sig_crash_ticks, f.sig_chain,
		f.sig_chain_ticks, f.sig_cut_milli, f.sig_slam_milli]
