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
	if a.sig_blink_range > 0:
		_blink(sim, f, a)


## The Unique of `f` waits on its active frames (a beam, a flurry) or on the last tick of its startup (verses) while Y is
## held. True: the action stays this tick.
static func holds(sim: CombatSim, f: FighterState) -> bool:
	var a := f.action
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
	if a.sig_verse_max <= 0 or f.action != a:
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
