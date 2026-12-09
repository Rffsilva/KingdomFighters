class_name CrusaderRules
extends RefCounted
## The rules the Crusader's Skill trees add (docs/content/skill-tree-capstones-spec.md, "Crusader"), kept out of
## CombatSim so parallel class work merges cleanly. Integer math only; every number is a field of the action or of
## SimConfig, every state a FighterState variable (StateUtil copies them). All of it is symmetric: any fighter's Skill
## can carry these fields, and a boss is never moved or stunned by them (statuses go through CombatSim.apply_status).

const BURNING: BuffData = preload("res://data/statuses/burning.tres")


## Called when `f` starts action `a` (CombatSim._start_action): the timers a Skill opens.
static func on_start(_sim: CombatSim, f: FighterState, a: ActionData) -> void:
	f.loop_count = 0
	if a.blow_more_percent > 0 and a.blow_more_seconds > 0:
		f.blow_more_ticks = a.blow_more_seconds * CombatSim.TICKS_PER_SECOND
		f.blow_more_percent = a.blow_more_percent
	if a.kindle_px > 0 and a.kindle_seconds > 0:
		f.kindle_ticks = a.kindle_seconds * CombatSim.TICKS_PER_SECOND
		f.kindle_px = a.kindle_px
	if a.martyr_seconds > 0:
		f.martyr_ticks = a.martyr_seconds * CombatSim.TICKS_PER_SECOND
	if a.reckon_percent > 0:
		f.reckon_on = true
		f.reckon_last = f.health_milli
		f.reckon_milli = 0
		f.reckon_bonus = 0
		f.reckon_percent = a.reckon_percent


## One tick of the timers (CombatSim._advance_timers): the next-blow bonus, the kindling, the Martyr's rise, the
## Reckoning's tally and the chain that holds an enemy.
static func tick(sim: CombatSim, f: FighterState) -> void:
	cut_tick(f)
	f.blow_more_ticks = maxi(0, f.blow_more_ticks - 1)
	if f.blow_more_ticks == 0:
		f.blow_more_percent = 0
	f.kindle_ticks = maxi(0, f.kindle_ticks - 1)
	if f.kindle_ticks == 0:
		f.kindle_px = 0
	f.martyr_ticks = maxi(0, f.martyr_ticks - 1)
	if f.reckon_on:
		if f.action != null and f.status == FighterState.Status.ACTION and f.action.reckon_percent > 0:
			f.reckon_milli += maxi(0, f.reckon_last - f.health_milli)
			f.reckon_last = f.health_milli
		else:
			# The stance is over: what it took rides on the blow that answers it.
			f.reckon_on = false
			f.reckon_bonus = f.reckon_milli * f.reckon_percent / 100
			f.reckon_milli = 0
	elif f.reckon_bonus > 0 and f.status != FighterState.Status.ACTION:
		f.reckon_bonus = 0
	if f.tether_ticks > 0:
		_pull(sim, f)


## A chained enemy goes no farther than SimConfig.tether_leash_px from whoever chained it.
static func _pull(sim: CombatSim, f: FighterState) -> void:
	f.tether_ticks -= 1
	var owner_ok := f.tether_to >= 0 and f.tether_to < sim.fighters.size()
	if f.tether_ticks <= 0 or not owner_ok or BossRules.is_boss(f):
		f.tether_ticks = 0
		f.tether_to = -1
		return
	var owner := sim.fighters[f.tether_to]
	if owner.lies_dead() or owner.health_milli <= 0:
		f.tether_ticks = 0
		f.tether_to = -1
		return
	var leash := sim.config.tether_leash_px * CombatSim.UNITS_PER_PX
	var d := owner.pos - f.pos
	if d.x * d.x + d.y * d.y <= leash * leash:
		return
	f.pos += CombatSim.unit_toward(f.pos, owner.pos) * sim.config.tether_pull_px * CombatSim.UNITS_PER_PX / Facing.SCALE


## The extra percent a hit of `a` by `f` on `t` does: more on a target under Judged (holy damage only), and the
## next-blow bonus on a Combo or Unique (spent by it).
static func more_percent(f: FighterState, t: FighterState, a: ActionData) -> int:
	var more := 0
	if t.status_effect != null and t.status_ticks > 0 and t.status_effect.holy_taken_percent > 0 \
			and (a.required_class == ActionData.WeaponClass.HOLY or (a.part2 != null and a.part2.required_class == ActionData.WeaponClass.HOLY)):
		more += t.status_effect.holy_taken_percent
	if f.blow_more_ticks > 0 and not a.is_special and not a.is_gauge_move and CombatSim.hostile(f, t):
		more += f.blow_more_percent
		f.blow_more_ticks = 0
		f.blow_more_percent = 0
	return more


## After a hit landed (before the target's death is checked): mends, the chain, the Reckoning's blow, the kindling.
## `damage_milli` is the hit's own damage after defense.
static func after_hit(sim: CombatSim, f: FighterState, fi: int, t: FighterState, ti: int, a: ActionData,
		_damage_milli: int, r: Dictionary) -> void:
	if not CombatSim.hostile(f, t) or f.health_milli <= 0:
		return
	if a.hit_heal > 0:
		sim.heal(f, sim.skill_heal_milli(f, a, a.hit_heal))
	if a.blow_heal > 0:
		var j := _nearest_ally(sim, f, fi)
		if j >= 0:
			var healed := sim.heal(sim.fighters[j], sim.skill_heal_milli(f, a, a.blow_heal))
			sim.add_heal_threat(fi, healed)
	if a.heal_per_hit > 0 and a.heal > 0 and a.heal_radius > 0:
		sim._heal_allies(fi, f.pos, a.heal_radius, sim.skill_heal_milli(f, a, a.heal) * a.heal_per_hit / 100, true)
	if a.tether_seconds > 0 and t.health_milli > 0 and not BossRules.is_boss(t):
		t.tether_ticks = a.tether_seconds * CombatSim.TICKS_PER_SECOND
		t.tether_to = fi
	if t.health_milli <= 0:
		return
	if a.yank_px > 0:
		sim._push_by(t, r.facing, -a.yank_px, maxi(1, a.push_frames))
	if f.reckon_bonus > 0 and f.status == FighterState.Status.ACTION:
		var bite := sim.after_defense_milli(f.reckon_bonus, t)
		f.reckon_bonus = 0
		sim._take_damage(t, bite)
		sim.add_threat(t, fi, sim.threat_of_hit(bite, 0))
		sim.events.append({"type": "echo", "attacker": fi, "target": ti, "damage": (bite + 500) / 1000})
	if f.kindle_ticks > 0 and not a.is_special and not a.is_gauge_move and t.status_effect != null \
			and t.status_ticks > 0 and t.status_effect.id == BURNING.id:
		var reach := f.kindle_px * CombatSim.UNITS_PER_PX
		for o in sim.fighters:
			if o == t or o.stats.replica or o.lies_dead() or o.health_milli <= 0 or not CombatSim.hostile(f, o):
				continue
			var d := o.pos - t.pos
			if d.x * d.x + d.y * d.y <= reach * reach:
				sim.apply_status(o, BURNING)


## The living ally nearest to fighter `fi`, or -1.
static func _nearest_ally(sim: CombatSim, f: FighterState, fi: int) -> int:
	var best := -1
	var best_d := 0
	for j in sim.fighters.size():
		var t := sim.fighters[j]
		if j == fi or sim._unhealable(f, t):
			continue
		var d := (t.pos - f.pos).length_squared()
		if best == -1 or d < best_d:
			best = j
			best_d = d
	return best


## Whether fighter `j` must be skipped by the melee hit of `f` (fighter `i`): the Skill hits only its nearest
## `max_targets` enemies.
static func over_cap(sim: CombatSim, f: FighterState, j: int) -> bool:
	var cap := f.action.max_targets
	if cap <= 0:
		return false
	var taken := f.connected_with.size()
	if taken >= cap:
		return true
	var dj := (sim.fighters[j].pos - f.pos).length_squared()
	var nearer := 0
	for k in sim.fighters.size():
		var o := sim.fighters[k]
		if k == j or o == f or f.connected_with.has(k) or o.stats.replica or o.lies_dead() \
				or not CombatSim.can_strike(f, o) or not sim.hitbox_contains(f, o):
			continue
		var d := (o.pos - f.pos).length_squared()
		if d < dj or (d == dj and k < j):
			nearer += 1
	return taken + nearer >= cap


## The radius a heal of `a` by `f` reaches: the whole field for a wearer of an Ascension, else the Skill's own.
static func heal_radius(sim: CombatSim, f: FighterState, a: ActionData) -> int:
	if f.buff != null and f.buff.heal_field and a.heal > 0:
		return sim.config.field_heal_px
	return a.heal_radius


## The radius of a healing zone of `owner`: the whole field for a wearer of an Ascension.
static func zone_radius(sim: CombatSim, owner: FighterState, radius: int) -> int:
	return sim.config.field_heal_px if owner.buff != null and owner.buff.heal_field else radius


## A zone's buffs (ProjectileData.pulse_buff, pulse_status): every heal_interval ticks on its owner, or on the owner
## and the allies standing in it. A buff is only put on a fighter that wears none (or this one), so it never
## replaces another Skill's.
static func pulse(sim: CombatSim, p: ProjectileState, data: ProjectileData) -> void:
	if data.pulse_buff == null and data.pulse_status == null:
		return
	if (data.lifetime - p.ticks_left) % maxi(1, data.heal_interval) != 0:
		return
	var owner := sim.fighters[p.owner]
	if owner.lies_dead():
		return
	for j in sim.fighters.size():
		var t := sim.fighters[j]
		if t.stats.replica or t.lies_dead() or t.status == FighterState.Status.KO or t.health_milli <= 0:
			continue
		if data.pulse_who == 2:
			if j == p.owner or not CombatSim.hostile(owner, t):
				continue
		elif j != p.owner and (data.pulse_who == 0 or CombatSim.hostile(owner, t)):
			continue
		if not sim.projectile_touches(p, t):
			continue
		if data.pulse_buff != null and (t.buff == null or t.buff.id == data.pulse_buff.id):
			sim.apply_buff(t, data.pulse_buff)
		if data.pulse_status != null:
			sim.apply_status(t, data.pulse_status)


## Once per action: the ring round a zone (ActionData.ring_zone_px) when its cast ends, and the zone planted where the
## movement ends (after_zone_at_end).
static func effects(sim: CombatSim) -> void:
	for i in sim.fighters.size():
		var f := sim.fighters[i]
		var a := f.action
		if f.stats.replica or f.status != FighterState.Status.ACTION or a == null or f.hitstop_ticks > 0:
			continue
		if f.crus_start_serial != f.action_serial and a.ring_zone_px > 0 and f.action_tick >= a.startup:
			f.crus_start_serial = f.action_serial
			var at := f.pos
			for p in sim.projectiles:
				if p.owner == i and p.action_serial == f.action_serial:
					at = p.pos
					break
			sim._rubble_ring(at, a.ring_zone_px, a.ring_zone_seconds)
		if f.crus_end_serial != f.action_serial and a.after_zone_at_end and a.after_zone != null \
				and a.after_zone.projectile != null and f.action_tick >= a.move_start + a.move_frames:
			f.crus_end_serial = f.action_serial
			sim._leave_zone(i, f)


## The movement of a Skill that leaps to an ally (leap_ally) or comes back (charge_back): [distance, heading].
static func motion(sim: CombatSim, f: FighterState, a: ActionData, distance: int, heading: Vector2i) -> Array:
	if not a.leap_ally:
		return [distance, heading]
	if f.leap_serial != f.action_serial:
		f.leap_serial = f.action_serial
		f.cru_leap_px = 0
		var best := -1
		var best_d := 0
		for j in sim.fighters.size():
			var t := sim.fighters[j]
			if t == f or sim._unhealable(f, t):
				continue
			var d := (t.pos - f.pos).length_squared()
			var reach := sim.config.leap_ally_px * CombatSim.UNITS_PER_PX
			if d <= reach * reach and (best == -1 or d < best_d):
				best = j
				best_d = d
		if best >= 0:
			f.leap_dir = CombatSim.unit_toward(f.pos, sim.fighters[best].pos)
			f.cru_leap_px = maxi(0, CombatSim.isqrt(best_d) / CombatSim.UNITS_PER_PX - 20)
	if f.cru_leap_px > 0:
		return [f.cru_leap_px, f.leap_dir]
	return [distance, heading]


## The k-th share of a movement of `total` over the Skill's move frames: a Skill that comes back (charge_back) goes
## out over the first half and returns over the second.
static func step(total: Vector2i, k: int, a: ActionData) -> Vector2i:
	if not a.charge_back or a.move_frames < 2:
		return CombatSim._spread(total, k, a.move_frames)
	var half := a.move_frames / 2
	if k < half:
		return CombatSim._spread(total, k, half)
	return -CombatSim._spread(total, mini(k - half, half - 1), half)


## When a Skill's active frames end (CombatSim._advance_timers): a Hundred Blows begins them again while the user pays
## its Mana, up to SimConfig.loop_cap turns.
static func loop(sim: CombatSim, f: FighterState) -> void:
	var a := f.action
	if a == null or a.loop_mana <= 0 or f.action_tick != a.startup + a.active or f.loop_count >= sim.config.loop_cap:
		return
	if f.mana_milli < a.loop_mana * 1000:
		return
	f.mana_milli -= a.loop_mana * 1000
	f.loop_count += 1
	f.action_tick = a.startup
	f.moved_on_tick = a.startup - 1


## A fighter that would fall (CombatSim._check_ko): a Martyr rises once at half Health, and an enemy that dies inside a
## Pyre's zone bursts and mends the party. True when `t` was saved.
static func on_ko(sim: CombatSim, t: FighterState, index: int) -> bool:
	if t.martyr_ticks > 0 and t.health_milli <= 0 and t.status != FighterState.Status.KO:
		t.martyr_ticks = 0
		t.health_milli = t.max_health() * 10 * sim.config.martyr_health_percent
		sim.events.append({"type": "martyr", "target": index})
		return true
	for p in sim.projectiles:
		var a := p.action
		if a == null or a.pyre_percent <= 0 or p.owner == index or p.owner >= sim.fighters.size():
			continue
		var owner := sim.fighters[p.owner]
		if owner.stats.replica or not CombatSim.hostile(owner, t) or not sim.projectile_touches(p, t):
			continue
		_burst(sim, p, owner, t)
		return false
	return false


## A Pyre's burst on the fighter `dead` that fell inside the zone `p`: the zone's damage in a small ring, and a heal
## for the whole party.
static func _burst(sim: CombatSim, p: ProjectileState, owner: FighterState, dead: FighterState) -> void:
	var a := p.action
	var reach := sim.config.pyre_radius_px * CombatSim.UNITS_PER_PX
	sim.events.append({"type": "burst", "owner": p.owner, "pos": dead.pos, "radius": sim.config.pyre_radius_px, "action": a.id})
	var damage := sim.after_defense_milli(maxi(p.damage_milli, 1) * a.pyre_percent / 100, dead)
	for j in sim.fighters.size():
		var o := sim.fighters[j]
		if o == dead or o.stats.replica or o.lies_dead() or o.health_milli <= 0 or not CombatSim.can_strike(owner, o) \
				or o.is_invulnerable():
			continue
		var d := o.pos - dead.pos
		if d.x * d.x + d.y * d.y > reach * reach:
			continue
		var hit := sim.after_defense_milli(maxi(p.damage_milli, 1) * a.pyre_percent / 100, o)
		sim._take_damage(o, hit, true)
		sim.add_threat(o, p.owner, hit)
		sim.events.append({"type": "hit", "attacker": p.owner, "target": j, "action": a.id, "poise": 0, "gauge": false,
			"damage": (hit + 500) / 1000, "lightning": false, "hitstop": 0, "melee": false, "barrier": 0})
		sim._check_ko(o, j)
	if damage >= 0 and a.pyre_heal > 0:
		sim._heal_allies(p.owner, dead.pos, sim.config.field_heal_px, sim.skill_heal_milli(owner, a, a.pyre_heal), true)


## The text this class's state adds to a fighter's snapshot (empty when none of it runs).
static func snapshot(f: FighterState) -> String:
	return _capstone_snapshot(f) + cut_snapshot(f) + DruidRules.cut_snapshot(f) + GladiatorRules.cut_snapshot(f)


static func _capstone_snapshot(f: FighterState) -> String:
	if f.blow_more_ticks > 0 or f.kindle_ticks > 0 or f.reckon_on or f.reckon_bonus > 0 or f.tether_ticks > 0 \
			or f.martyr_ticks > 0 or f.loop_count > 0:
		return "|c%d|%d|%d|%d|%d|%d|%d|%d|%d|%d" % [f.blow_more_ticks, f.blow_more_percent, f.kindle_ticks,
			int(f.reckon_on), f.reckon_milli, f.reckon_bonus, f.tether_ticks, f.tether_to, f.martyr_ticks, f.loop_count]
	return ""


# --- Set bonuses (docs/content/gear-sets-uniques-spec.md: templar, chaplain, zeal) ---

## The extra percent a hit of `a` by `f` does from set bonuses (CombatSim._apply_results): the Zeal's Melee and
## Incantation damage, and the next Melee hit after a heal.
static func cut_more(sim: CombatSim, f: FighterState, a: ActionData) -> int:
	if not f.stats.has_cut_armor():
		return 0
	var flat := f.stats.cut_rule(&"crusader_zeal_damage")
	var swap := f.stats.cut_rule(&"crusader_zeal_swap")
	if flat <= 0 and swap <= 0:
		return 0
	var kind := DruidRules.kind_of(sim, f, a)
	var more := 0
	if kind == DruidRules.KIND_MELEE or kind == DruidRules.KIND_INCANTATION:
		more += flat
	if swap > 0 and kind == DruidRules.KIND_MELEE:
		# One bonus per Skill: every target of the same blow gets it.
		if f.crusader_zeal_hit_serial == f.action_serial:
			more += swap
		elif f.crusader_zeal_melee:
			f.crusader_zeal_melee = false
			f.crusader_zeal_hit_serial = f.action_serial
			more += swap
		f.crusader_zeal_heal = true
	return more


## A Block by `t` (fighter `ti`) (CombatSim._apply_results): the allies near it take less damage for a while.
static func on_block(sim: CombatSim, t: FighterState, ti: int) -> void:
	var percent := t.stats.cut_rule(&"crusader_templar_ward", 0)
	if percent <= 0:
		return
	var ticks := t.stats.cut_rule(&"crusader_templar_ward", 1) * CombatSim.TICKS_PER_SECOND
	var reach := t.stats.cut_rule(&"crusader_templar_ward", 2) * CombatSim.UNITS_PER_PX
	for j in sim.fighters.size():
		var o := sim.fighters[j]
		if j == ti or o.lies_dead() or o.health_milli <= 0 or CombatSim.hostile(t, o):
			continue
		var d := o.pos - t.pos
		if d.x * d.x + d.y * d.y <= reach * reach:
			o.crusader_ward_ticks = ticks
			o.crusader_ward_percent = percent


## `t`'s damage taken (CombatSim.after_defense_milli) cut by the Templar's ward.
static func ward(t: FighterState, damage_milli: int) -> int:
	if t.crusader_ward_ticks <= 0:
		return damage_milli
	return damage_milli * (100 - t.crusader_ward_percent) / 100


## One tick of the set bonuses' timers.
static func cut_tick(f: FighterState) -> void:
	if f.crusader_ward_ticks > 0:
		f.crusader_ward_ticks -= 1
		if f.crusader_ward_ticks == 0:
			f.crusader_ward_percent = 0


## A heal of `amount_milli` by `healer` (CombatSim._mend): the Zeal's next heal is stronger.
static func mend_amount(healer: FighterState, amount_milli: int) -> int:
	var swap := healer.stats.cut_rule(&"crusader_zeal_swap")
	if swap <= 0:
		return amount_milli
	if healer.action_serial == healer.crusader_zeal_serial:
		return amount_milli * (100 + swap) / 100
	if healer.crusader_zeal_heal:
		healer.crusader_zeal_heal = false
		healer.crusader_zeal_serial = healer.action_serial
		return amount_milli * (100 + swap) / 100
	return amount_milli


## `healer` healed `t` for `healed_milli` (CombatSim._mend): the Chaplain heals itself for a share of what it gave an
## ally, and the Zeal's next Melee hit is made ready.
static func on_mend(sim: CombatSim, healer: FighterState, t: FighterState, healed_milli: int) -> void:
	var echo := healer.stats.cut_rule(&"crusader_chaplain_echo")
	if echo > 0 and healed_milli > 0 and t != healer:
		sim.heal(healer, healed_milli * echo / 100)
	if healed_milli > 0 and healer.stats.cut_rule(&"crusader_zeal_swap") > 0:
		healer.crusader_zeal_melee = true


## The checksum text of the set-bonus state.
static func cut_snapshot(f: FighterState) -> String:
	if f.crusader_ward_ticks > 0 or f.crusader_zeal_heal or f.crusader_zeal_melee or f.crusader_zeal_serial >= 0 \
			or f.crusader_zeal_hit_serial >= 0:
		return "|C%d|%d|%d|%d|%d|%d" % [f.crusader_ward_ticks, f.crusader_ward_percent, int(f.crusader_zeal_heal),
			int(f.crusader_zeal_melee), f.crusader_zeal_serial, f.crusader_zeal_hit_serial]
	return ""
