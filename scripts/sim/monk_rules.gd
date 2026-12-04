class_name MonkRules
extends RefCounted
## The rules the Monk's Skill trees add (docs/content/skill-tree-capstones-spec.md, "Monk"), kept out of CombatSim so
## parallel class work merges cleanly. Integer math only; every number is a field of the action or of SimConfig, every
## state a FighterState variable (StateUtil copies them). Symmetric: any fighter's Skill can carry these fields, and a
## boss is never moved by them.

const BURNING: BuffData = preload("res://data/statuses/burning.tres")


## When `f` starts action `a`: the window it opens (Offering, Smoke, Toll).
static func on_start(sim: CombatSim, f: FighterState, a: ActionData) -> void:
	if a.mnk_window_mode > 0 and a.mnk_window_seconds > 0:
		f.mnk_mode = a.mnk_window_mode
		f.mnk_ticks = a.mnk_window_seconds * CombatSim.TICKS_PER_SECOND
		f.mnk_amount = a.mnk_window_amount
		f.mnk_ring = a
		f.mnk_feed = 0
		f.mnk_rebirth_used = false
	elif f.mnk_mode == 4 and f.mnk_ticks > 0 and f.mnk_ring != null and a.kind == ActionData.Kind.DODGE:
		# Under the Black Moon a Dodge leaves a crescent that cuts and Marks.
		_ring(sim, f, sim.fighters.find(f), f.mnk_ring, sim.config.mnk_crescent_px, sim.config.mnk_crescent_percent, true)


static func tick(sim: CombatSim, f: FighterState) -> void:
	f.mnk_bell_ticks = maxi(0, f.mnk_bell_ticks - 1)
	if f.monk_ward_ticks > 0:
		f.monk_ward_ticks -= 1
		if f.monk_ward_ticks == 0:
			f.monk_ward_percent = 0
	if f.mnk_ticks > 0:
		f.mnk_ticks -= 1
		if f.mnk_ticks == 0:
			if f.mnk_mode == 5 and f.mnk_ring != null and f.mnk_ring.mnk_nirvana:
				# Nirvana: the wheel bursts and mends the party to the brim.
				for t in sim.fighters:
					if not sim._unhealable(f, t):
						sim.heal(t, t.max_health() * 1000)
				sim.events.append({"type": "burst", "owner": sim.fighters.find(f), "pos": f.pos,
					"radius": sim.config.mnk_inside_px, "action": f.mnk_ring.id})
			f.mnk_mode = 0
			f.mnk_amount = 0
			f.mnk_ring = null


## The extra percent a hit by `f` does on `t`: more on a Marked enemy while the wearer's buff says so (Vault of Heaven).
static func more_percent(f: FighterState, t: FighterState) -> int:
	var more := cut_more(f, t)
	if f.buff != null and f.buff.mnk_marked_more_percent > 0 and t.mark_ticks > 0 and CombatSim.hostile(f, t):
		more += f.buff.mnk_marked_more_percent
	return more


## After a hit of `a` by `f` landed: the second blow on a Marked enemy, the window's mends.
static func after_hit(sim: CombatSim, f: FighterState, fi: int, t: FighterState, ti: int, a: ActionData,
		damage_milli: int, r: Dictionary) -> void:
	_karma(sim, f, fi, damage_milli)
	if not CombatSim.hostile(f, t) or f.health_milli <= 0:
		return
	cut_after_hit(sim, f, ti, t, damage_milli, r)
	if a.mnk_rain > 0 and t.mark_ticks > 0:
		sim._heal_allies(fi, f.pos, sim.config.field_heal_px, sim.skill_heal_milli(f, a, a.mnk_rain), true)
	_bell(sim, f, fi, a)
	if a.mnk_twice_marked and t.mark_ticks > 0 and t.health_milli > 0:
		sim._take_damage(t, damage_milli)
		sim.add_threat(t, fi, sim.threat_of_hit(damage_milli, 0))
		sim.events.append({"type": "echo", "attacker": fi, "target": ti, "damage": (damage_milli + 500) / 1000})
	if f.mnk_ticks <= 0:
		return
	if f.mnk_mode == 1 and t.status_effect != null and t.status_ticks > 0 and t.status_effect.id == BURNING.id:
		sim.heal(f, f.mnk_amount * 1000)
	elif f.mnk_mode == 2:
		sim._heal_allies(fi, f.pos, sim.config.mnk_smoke_px, f.mnk_amount * 1000, true)


## `f` just Marked `t`: a Toll rings its ring again (an area hit round the user and the Skill's heal).
static func on_mark(sim: CombatSim, f: FighterState, fi: int, _t: FighterState) -> void:
	if f.mnk_mode != 3 or f.mnk_ticks <= 0 or f.mnk_ring == null or f.health_milli <= 0:
		return
	_ring(sim, f, fi, f.mnk_ring, sim.config.mnk_toll_ring_px, 100, false)


## An area hit of `percent` of `a`'s damage in `radius_px` round `f`, and the Skill's own heal (a Toll); `mark`: the
## Skill's Mark falls on whoever it hits (the Black Moon's crescent).
static func _ring(sim: CombatSim, f: FighterState, fi: int, a: ActionData, radius_px: int, percent: int, mark: bool) -> void:
	var reach := radius_px * CombatSim.UNITS_PER_PX
	var base := sim.hit_damage_milli(f, a, false) * percent / 100
	sim.events.append({"type": "burst", "owner": fi, "pos": f.pos, "radius": radius_px, "action": a.id})
	for j in sim.fighters.size():
		var o := sim.fighters[j]
		if o.stats.replica or o.lies_dead() or o.health_milli <= 0 or not CombatSim.can_strike(f, o) or o.is_invulnerable():
			continue
		var d := o.pos - f.pos
		if d.x * d.x + d.y * d.y > reach * reach:
			continue
		var hit := sim.after_defense_milli(base, o)
		sim._take_damage(o, hit, true)
		sim.add_threat(o, fi, sim.threat_of_hit(hit, 0))
		sim.events.append({"type": "hit", "attacker": fi, "target": j, "action": a.id, "poise": 0, "gauge": false,
			"damage": (hit + 500) / 1000, "lightning": false, "hitstop": 0, "melee": false, "barrier": 0})
		if mark and a.mark_percent > 0 and o.health_milli > 0:
			sim.mark(o, a.mark_percent, a.mark_frames, a.mark_heal_percent)
		sim._check_ko(o, j)
	if not mark and a.heal > 0:
		sim._heal_allies(fi, f.pos, maxi(a.heal_radius, a.area_radius), sim.skill_heal_milli(f, a, a.heal), true)


## The Temple of Dawn's bell: an attack of `f` while its temple stands rings a wave that knocks the enemies inside away.
static func _bell(sim: CombatSim, f: FighterState, fi: int, a: ActionData) -> void:
	if f.mnk_bell_ticks > 0 or a.mnk_bell_px > 0:
		return
	for p in sim.projectiles:
		if p.owner != fi or p.action.mnk_bell_px <= 0 or p.ticks_left <= 0:
			continue
		f.mnk_bell_ticks = sim.config.mnk_bell_cooldown_ticks
		sim.events.append({"type": "burst", "owner": fi, "pos": p.pos, "radius": p.action.projectile.radius, "action": p.action.id})
		for j in sim.fighters.size():
			var o := sim.fighters[j]
			if o.stats.replica or o.lies_dead() or o.health_milli <= 0 or not CombatSim.can_strike(f, o) or not sim.projectile_touches(p, o):
				continue
			var d := o.pos - p.pos
			var away := Facing.from_offset(d.x, d.y)
			sim._push_by(o, away if away != Facing.NONE else f.facing, p.action.mnk_bell_px, 10)
		return


## Karma (Samsara's capstone): the damage an enemy of the wheel's owner deals inside the wheel comes back on it.
static func _karma(sim: CombatSim, f: FighterState, fi: int, damage_milli: int) -> void:
	for oi in sim.fighters.size():
		var o := sim.fighters[oi]
		if o.mnk_mode != 5 or o.mnk_ticks <= 0 or o.mnk_ring == null or o.mnk_ring.mnk_karma <= 0:
			continue
		if not CombatSim.hostile(o, f) or f.health_milli <= 0 or not _inside(sim, o, f):
			continue
		var back := damage_milli * o.mnk_ring.mnk_karma / 100
		sim._take_damage(f, back)
		sim.events.append({"type": "echo", "attacker": oi, "target": fi, "damage": (back + 500) / 1000})
		sim._check_ko(f, fi)


## Whether `t` stands inside the wheel of `o` (SimConfig.mnk_inside_px, wider by every enemy it was fed).
static func _inside(sim: CombatSim, o: FighterState, t: FighterState) -> bool:
	var reach := (sim.config.mnk_inside_px + o.mnk_feed * sim.config.mnk_feed_px) * CombatSim.UNITS_PER_PX
	var d := t.pos - o.pos
	return d.x * d.x + d.y * d.y <= reach * reach


## A fighter that would fall (CombatSim._check_ko): an enemy that dies inside Samsara's wheel feeds it (wider, longer);
## an ally who falls inside rises once (Rebirth); an enemy that dies in a Gate of Life puts the Mark of Life on those
## near it. True when `t` was saved.
static func on_ko(sim: CombatSim, t: FighterState, index: int) -> bool:
	for p in sim.projectiles:
		if p.action == null or p.action.mnk_gate <= 0 or p.owner >= sim.fighters.size() or p.owner == index:
			continue
		var owner := sim.fighters[p.owner]
		if owner.stats.replica or not CombatSim.hostile(owner, t) or not sim.projectile_touches(p, t):
			continue
		var reach := sim.config.mnk_gate_px * CombatSim.UNITS_PER_PX
		for o in sim.fighters:
			if o == t or o.stats.replica or o.lies_dead() or o.health_milli <= 0 or not CombatSim.hostile(owner, o):
				continue
			var d := o.pos - t.pos
			if d.x * d.x + d.y * d.y <= reach * reach:
				sim.mark(o, 10, 300, p.action.mnk_gate)
	for oi in sim.fighters.size():
		var o := sim.fighters[oi]
		if o.mnk_mode != 5 or o.mnk_ticks <= 0 or o.mnk_ring == null or o.stats.replica or o.lies_dead():
			continue
		if CombatSim.hostile(o, t):
			if _inside(sim, o, t):
				o.mnk_feed += 1
				o.mnk_ticks += sim.config.mnk_feed_ticks
				for p in sim.projectiles:
					if p.owner == oi and p.action == o.mnk_ring:
						p.ticks_left += sim.config.mnk_feed_ticks
		elif o.mnk_ring.mnk_rebirth and not o.mnk_rebirth_used and t.status != FighterState.Status.KO \
				and not BossRules.is_boss(t) and _inside(sim, o, t):
			o.mnk_rebirth_used = true
			t.health_milli = t.max_health() * 10 * sim.config.mnk_rebirth_percent
			sim.events.append({"type": "martyr", "target": index})
			return true
	return false


## Once per action (CombatSim._resolve_hits): the ally Tether pulls in, and the Wheel's flashes on to the Marks of Life.
static func effects(sim: CombatSim) -> void:
	for i in sim.fighters.size():
		var f := sim.fighters[i]
		var a := f.action
		if f.stats.replica or f.status != FighterState.Status.ACTION or a == null or f.hitstop_ticks > 0:
			continue
		if a.mnk_ally_pull and f.mnk_wheel_serial != f.action_serial and f.action_tick >= a.startup:
			f.mnk_wheel_serial = f.action_serial
			_pull_ally(sim, f, a)
		if a.mnk_step and f.mnk_wheel_serial != f.action_serial and f.action_tick >= a.startup:
			for p in sim.projectiles:
				if p.owner == i and p.action_serial == f.action_serial:
					f.mnk_wheel_serial = f.action_serial
					f.pos = p.pos
					break
		if a.mnk_wheel > 0 and f.mnk_wheel_serial != f.action_serial and f.action_tick >= a.move_start + a.move_frames:
			f.mnk_wheel_serial = f.action_serial
			_wheel(sim, f, i, a)


## The Tide: every projectile of a Skill with `mnk_tide_px` pulls the enemies it touches toward its middle (or the
## nearest enemy that bears the Mark of Life); a boss is never moved.
static func tide(sim: CombatSim) -> void:
	for p in sim.projectiles:
		var a := p.action
		if a == null or a.mnk_tide_px <= 0 or p.owner >= sim.fighters.size() or p.ticks_left <= 0:
			continue
		var owner := sim.fighters[p.owner]
		if owner.stats.replica:
			continue
		for t in sim.fighters:
			if t == owner or t.stats.replica or t.lies_dead() or t.health_milli <= 0 or not CombatSim.hostile(owner, t) \
					or BossRules.is_boss(t) or not sim.projectile_touches(p, t):
				continue
			var goal := p.pos
			if a.mnk_tide_mark:
				var best_d := -1
				for o in sim.fighters:
					if o == t or o.stats.replica or o.lies_dead() or o.mark_ticks <= 0 or o.mark_heal_percent <= 0 \
							or not CombatSim.hostile(owner, o):
						continue
					var dd := (o.pos - t.pos).length_squared()
					if best_d < 0 or dd < best_d:
						best_d = dd
						goal = o.pos
			var d := goal - t.pos
			var stop := sim.config.mnk_tide_stop_px * CombatSim.UNITS_PER_PX
			if d.x * d.x + d.y * d.y <= stop * stop:
				continue
			t.pos += CombatSim.unit_toward(t.pos, goal) * a.mnk_tide_px * CombatSim.UNITS_PER_PX / Facing.SCALE


static func _pull_ally(sim: CombatSim, f: FighterState, a: ActionData) -> void:
	var best := -1
	var best_d := 0
	var reach := sim.config.mnk_tether_px * CombatSim.UNITS_PER_PX
	for j in sim.fighters.size():
		var t := sim.fighters[j]
		if t == f or sim._unhealable(f, t):
			continue
		var d := (t.pos - f.pos).length_squared()
		if d <= reach * reach and (best == -1 or d < best_d):
			best = j
			best_d = d
	if best < 0:
		return
	var ally := sim.fighters[best]
	ally.pos = f.pos + Facing.VECTORS[f.facing] * 60 * CombatSim.UNITS_PER_PX / Facing.SCALE
	sim.heal(ally, sim.skill_heal_milli(f, a, maxi(a.heal, 10)))


## The user flashes on to up to `a.mnk_wheel` more enemies that bear the Mark of Life, the nearest first, each hit for
## SimConfig.mnk_wheel_percent of the Skill's damage; every hit on the mark mends the user as it does for any blow.
static func _wheel(sim: CombatSim, f: FighterState, fi: int, a: ActionData) -> void:
	var reach := sim.config.mnk_wheel_range_px * CombatSim.UNITS_PER_PX
	var done := 0
	var seen: Array[int] = []
	while done < a.mnk_wheel:
		var best := -1
		var best_d := 0
		for j in sim.fighters.size():
			var t := sim.fighters[j]
			if seen.has(j) or t.stats.replica or t.lies_dead() or t.health_milli <= 0 or not CombatSim.can_strike(f, t) \
					or t.mark_ticks <= 0 or t.mark_heal_percent <= 0:
				continue
			var d := (t.pos - f.pos).length_squared()
			if d <= reach * reach and (best == -1 or d < best_d):
				best = j
				best_d = d
		if best < 0:
			return
		seen.append(best)
		var t := sim.fighters[best]
		f.pos = t.pos - Facing.VECTORS[f.facing] * 30 * CombatSim.UNITS_PER_PX / Facing.SCALE
		var hit := sim.after_defense_milli(sim.hit_damage_milli(f, a, false) * sim.config.mnk_wheel_percent / 100, t)
		sim._take_damage(t, hit, true)
		sim.add_threat(t, fi, sim.threat_of_hit(hit, 0))
		sim.heal(f, hit * t.mark_heal_percent / 100 * (100 + f.stats.cut_rule(&"monk_life_more")) / 100)
		sim.events.append({"type": "hit", "attacker": fi, "target": best, "action": a.id, "poise": 0, "gauge": false,
			"damage": (hit + 500) / 1000, "lightning": false, "hitstop": 0, "melee": false, "barrier": 0})
		sim._check_ko(t, best)
		done += 1


## The text this class's state adds to a fighter's snapshot (empty when none of it runs).
static func snapshot(f: FighterState) -> String:
	if f.mnk_ticks > 0 or f.mnk_wheel_serial >= 0 or f.mnk_bell_ticks > 0:
		return "|m%d|%d|%d|%d|%d|%d|%d" % [f.mnk_mode, f.mnk_ticks, f.mnk_amount, f.mnk_wheel_serial, f.mnk_feed,
			f.mnk_bell_ticks, int(f.mnk_rebirth_used)]
	return ""


# --- Set bonuses of the Monk's cuts (docs/content/gear-sets-uniques-spec.md) ---

## The extra percent a hit of `f` on `t` does (MonkRules.more_percent): Reaper's +damage to a Marked target, Wheel's
## +damage.
static func cut_more(f: FighterState, t: FighterState) -> int:
	if not f.stats.has_cut_armor() or not CombatSim.hostile(f, t):
		return 0
	var more := f.stats.cut_rule(&"monk_wheel_lines")
	if t.mark_ticks > 0:
		more += f.stats.cut_rule(&"monk_marked_more")
	return more


## After a hit of `f` on `t` landed (MonkRules.after_hit): Reaper's arc pays Mana when it has hit enough enemies, Wheel's
## Mark of Life heals more.
static func cut_after_hit(sim: CombatSim, f: FighterState, ti: int, t: FighterState, damage_milli: int, r: Dictionary) -> void:
	var need := f.stats.cut_rule(&"monk_arc_mana", 0)
	if need > 0 and r.melee:
		if f.monk_arc_serial != f.action_serial:
			f.monk_arc_serial = f.action_serial
			f.monk_arc_targets.clear()
		if f.monk_arc_targets.size() < need and not f.monk_arc_targets.has(ti):
			f.monk_arc_targets.append(ti)
			if f.monk_arc_targets.size() == need:
				sim.gain_mana(f, f.stats.cut_rule(&"monk_arc_mana", 1) * 1000)
	var life := f.stats.cut_rule(&"monk_life_more")
	if life > 0 and t.mark_ticks > 0 and t.mark_heal_percent > 0:
		sim.heal(f, damage_milli * t.mark_heal_percent / 100 * life / 100)


## A heal of `healer` of `amount_milli` (CombatSim._mend): Wheel's +healing.
static func cut_heal(healer: FighterState, amount_milli: int) -> int:
	var more := healer.stats.cut_rule(&"monk_wheel_lines")
	return amount_milli * (100 + more) / 100 if more > 0 else amount_milli


## `healer` healed `t` (CombatSim._mend): Abbot's ally takes less damage for a few seconds.
static func cut_healed(healer: FighterState, t: FighterState, amount_milli: int) -> void:
	var percent := healer.stats.cut_rule(&"monk_heal_ward", 0)
	if percent <= 0 or amount_milli <= 0 or t.stats.replica or t.lies_dead() or t.health_milli <= 0:
		return
	if percent >= t.monk_ward_percent or t.monk_ward_ticks <= 0:
		t.monk_ward_percent = percent
		t.monk_ward_ticks = healer.stats.cut_rule(&"monk_heal_ward", 1) * CombatSim.TICKS_PER_SECOND


## `damage_milli` to `t` less what Abbot's ward takes off (CombatSim.after_defense_milli).
static func cut_ward(t: FighterState, damage_milli: int) -> int:
	if t.monk_ward_ticks <= 0 or t.monk_ward_percent <= 0:
		return damage_milli
	return damage_milli * (100 - t.monk_ward_percent) / 100


static func cut_snapshot(f: FighterState) -> String:
	if f.monk_arc_serial >= 0 or f.monk_ward_ticks > 0:
		return "|mc%d|%s|%d|%d" % [f.monk_arc_serial, f.monk_arc_targets, f.monk_ward_percent, f.monk_ward_ticks]
	return ""
