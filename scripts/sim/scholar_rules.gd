class_name ScholarRules
extends RefCounted
## The rules the Scholar's Skill trees add (docs/content/skill-tree-capstones-spec.md, "Scholar"), kept out of CombatSim
## so parallel class work merges cleanly. Integer math only; every number is a field of the action or of SimConfig,
## every state a FighterState variable (StateUtil copies them). Symmetric: any fighter's Skill can carry these fields,
## and a boss is never stunned or moved by them (statuses go through CombatSim.apply_status).


## Whether action `a` has a second part that heals instead of hurting.
static func mends(a: ActionData) -> bool:
	return a.part2 != null and a.part2.sch_mends


## Called after a hit of `a` by fighter `i` (`f`) landed on `t` for `damage_milli`: a two-part Skill whose second part
## heals mends its ally(ies) (the part's own number, its kind, its stat); `sch_mend_hit_percent` mends the ally nearest
## the target; a status that mends whoever hits its bearer (Marginalia) mends `f`.
static func after_hit(sim: CombatSim, i: int, f: FighterState, t: FighterState, a: ActionData, damage_milli: int) -> void:
	if f.stats.replica or not CombatSim.hostile(f, t):
		return
	if t.status_effect != null and t.status_ticks > 0 and t.status_effect.sch_mend_on_hit_percent > 0 and f.health_milli > 0:
		_mend(sim, i, f, i, damage_milli * t.status_effect.sch_mend_on_hit_percent / 100, a)
	if a.sch_mend_hit_percent > 0:
		var near := _nearest_ally(sim, f, t.pos)
		if near != -1:
			_mend(sim, i, f, near, damage_milli * a.sch_mend_hit_percent / 100, a)
	if not mends(a):
		return
	var part := a.part2
	var amount := sim._part_damage_milli(f, a, part, false)
	if amount <= 0:
		return
	var who: Array[int] = []
	match part.sch_mend_who:
		0:
			var best := _nearest_ally(sim, f, t.pos)
			if best != -1:
				who.append(best)
		1:
			who.append(i)
		2:
			var worst := -1
			var worst_rate := 0
			var reach := sim.config.sch_mend_range_px * CombatSim.UNITS_PER_PX
			for k in sim.fighters.size():
				var c := sim.fighters[k]
				if sim._unhealable(f, c) or c.max_health() <= 0:
					continue
				var d := c.pos - f.pos
				if d.x * d.x + d.y * d.y > reach * reach:
					continue
				var rate := c.health_milli / c.max_health()
				if worst == -1 or rate < worst_rate:
					worst = k
					worst_rate = rate
			if worst != -1:
				who.append(worst)
		3, 4:
			var centre := f.pos if part.sch_mend_who == 3 else t.pos
			var radius := sim.config.sch_mend_range_px if part.sch_mend_who == 3 else sim.config.sch_mend_radius_px
			var reach2 := radius * CombatSim.UNITS_PER_PX
			for k in sim.fighters.size():
				var c := sim.fighters[k]
				if sim._unhealable(f, c):
					continue
				var d := c.pos - centre
				if d.x * d.x + d.y * d.y <= reach2 * reach2:
					who.append(k)
	for k in who:
		_mend(sim, i, f, k, amount, a)


## The index of the ally of `f` nearest `at` who can be healed: another fighter within SimConfig.sch_mend_range_px of
## the user, else the user, -1 when nobody can be healed.
static func _nearest_ally(sim: CombatSim, f: FighterState, at: Vector2i) -> int:
	var me := sim.fighters.find(f)
	var best := -1
	var best_d2 := 0
	var reach := sim.config.sch_mend_range_px * CombatSim.UNITS_PER_PX
	for k in sim.fighters.size():
		var c := sim.fighters[k]
		if k == me or sim._unhealable(f, c):
			continue
		var from_user := c.pos - f.pos
		if from_user.x * from_user.x + from_user.y * from_user.y > reach * reach:
			continue
		var d := c.pos - at
		var d2 := d.x * d.x + d.y * d.y
		if best == -1 or d2 < best_d2:
			best = k
			best_d2 = d2
	if best == -1 and not sim._unhealable(f, f):
		return me
	return best


## Heals fighter `k` by `amount_milli` for healer `i` through the ordinary heal path (threat and the event).
static func _mend(sim: CombatSim, i: int, f: FighterState, k: int, amount_milli: int, a: ActionData) -> void:
	if amount_milli <= 0 or k < 0 or k >= sim.fighters.size():
		return
	var before := sim.fighters[k].health_milli
	var healed := sim.heal(sim.fighters[k], amount_milli)
	if i >= 0 and i < sim.fighters.size():
		UniqueRules.on_heal(sim, sim.fighters[i], sim.fighters[k], before)
	cut_healed(sim, f, sim.fighters[k], amount_milli)
	if k != i:
		sim.add_heal_threat(i, healed)
	sim.events.append({"type": "heal", "target": k, "amount": (healed + 500) / 1000, "healer": i, "action": a.id})


## Percent more damage a hit of `a` by `f` does to `t`: a sentence (everyone's hits), an annotation (familiars' hits),
## a weak target under `sch_weak_percent`.
static func more_percent(sim: CombatSim, f: FighterState, t: FighterState, a: ActionData) -> int:
	if not CombatSim.hostile(f, t):
		return 0
	var more := 0
	if t.status_effect != null and t.status_ticks > 0:
		var s := t.status_effect
		more += s.sch_taken_more_percent
		if a.projectile != null and a.projectile.familiar:
			more += s.sch_familiar_more_percent
	if a.sch_weak_percent > 0 and t.health_milli * 100 < t.max_health() * 1000 * sim.config.sch_weak_health_percent:
		more += a.sch_weak_percent
	return more + cut_more(sim, f, t, a)


## Whether `f` cannot start `a`: a Special or a Super under a status that gags (Order in Court).
static func gagged(f: FighterState, a: ActionData) -> bool:
	if not (a.is_special or a.super_cost > 0) or f.status_effect == null or f.status_ticks <= 0:
		return false
	return f.status_effect.sch_no_skills


## The Skill as it is cast the second time under the book: a hymn, the other school (Magic and Holy swap, and with them
## Intelligence and Spirit). Any other Skill, and a cast that is not the hymn, is `a` itself.
static func as_hymn(f: FighterState, a: ActionData) -> ActionData:
	if not f.sch_hymn or not a.is_special or a.is_gauge_move:
		return a
	if a.required_class != ActionData.WeaponClass.MAGIC and a.required_class != ActionData.WeaponClass.HOLY:
		return a
	var h: ActionData = a.duplicate()
	h.required_class = ActionData.WeaponClass.HOLY if a.required_class == ActionData.WeaponClass.MAGIC else ActionData.WeaponClass.MAGIC
	h.requires_intelligence = a.requires_spirit
	h.requires_spirit = a.requires_intelligence
	return h


## The percent of a heal that burns enemies near whoever it heals: the Skill's own, or the book's while it is open.
static func burn_percent(f: FighterState, a: ActionData) -> int:
	return maxi(a.heal_burn_percent, f.sch_book_burn if f.sch_book_ticks > 0 else 0)


## `t` took `damage_milli`: it is kept for the last five seconds (the book's Unwritten).
static func note_damage(t: FighterState, damage_milli: int) -> void:
	t.sch_log[0] += damage_milli


## Called when `f` starts action `a` (CombatSim._start_action): the book opens, a Special under the book waits for its
## second cast, a hymn's verses begin.
static func on_start(sim: CombatSim, i: int, f: FighterState, a: ActionData) -> void:
	if a.sch_book > 0:
		f.sch_book_left = a.sch_book
		f.sch_book_ticks = a.sch_book_seconds * CombatSim.TICKS_PER_SECOND
		f.sch_book_burn = a.sch_book_burn_percent
		if a.sch_unwritten and not f.stats.replica:
			_unwrite(sim, i, f, a)
	elif a.is_special and not a.is_gauge_move and f.sch_book_left > 0 and f.sch_book_ticks > 0 and not f.sch_hymn:
		f.sch_book_left -= 1
		f.sch_again = a
	if a.sch_verses > 0:
		f.sch_verse_left = a.sch_verses
		f.sch_verse_n = 0
		f.sch_verse_ticks = a.startup + a.sch_verse_ticks
		f.sch_verse_action = a


## Unwritten: every ally within SimConfig.sch_mend_range_px of `f` is healed for the damage it took in the last five seconds.
static func _unwrite(sim: CombatSim, i: int, f: FighterState, a: ActionData) -> void:
	var reach := sim.config.sch_mend_range_px * CombatSim.UNITS_PER_PX
	for k in sim.fighters.size():
		var c := sim.fighters[k]
		if sim._unhealable(f, c):
			continue
		var d := c.pos - f.pos
		if d.x * d.x + d.y * d.y > reach * reach:
			continue
		var taken := 0
		for v in c.sch_log:
			taken += v
		_mend(sim, i, f, k, taken, a)
		for n in c.sch_log.size():
			c.sch_log[n] = 0


## One tick of the timers (CombatSim._advance_timers): the damage log, the book, the second cast of a Special under it.
static func tick(sim: CombatSim, i: int, f: FighterState) -> void:
	cut_tick(sim, f)
	f.sch_log_tick += 1
	if f.sch_log_tick >= CombatSim.TICKS_PER_SECOND:
		f.sch_log_tick = 0
		f.sch_log.pop_back()
		f.sch_log.push_front(0)
	if f.sch_book_ticks > 0:
		f.sch_book_ticks -= 1
		if f.sch_book_ticks == 0:
			f.sch_book_left = 0
			f.sch_book_burn = 0
			f.sch_again = null
	if f.sch_hymn and f.status != FighterState.Status.ACTION:
		f.sch_hymn = false
	if f.sch_again != null and not f.sch_hymn and f.status == FighterState.Status.FREE and not f.stats.replica:
		var a := f.sch_again
		f.sch_again = null
		# The second cast is free: what the start would pay is given back.
		var mana := f.mana_milli
		var cooldowns: Array = f.special_cd.duplicate()
		var gauge := f.super_milli
		f.sch_hymn = true
		sim._start_action(f, a, f.facing)
		f.mana_milli = mana
		f.super_milli = gauge
		f.special_cd.clear()
		f.special_cd.append_array(cooldowns)


## The verses (ActionData.sch_verses): each one hits every enemy within the user's reach and heals the allies there, then
## the next is wider; with `sch_canon_percent` each of the user's familiars sings it too, from where it is.
static func verses(sim: CombatSim, results: Array[Dictionary]) -> void:
	for i in sim.fighters.size():
		var f := sim.fighters[i]
		if f.sch_verse_left <= 0 or f.stats.replica:
			continue
		var a := f.sch_verse_action
		if a == null or f.lies_dead() or f.status == FighterState.Status.KO:
			f.sch_verse_left = 0
			continue
		f.sch_verse_ticks -= 1
		if f.sch_verse_ticks > 0:
			continue
		f.sch_verse_left -= 1
		f.sch_verse_n += 1
		f.sch_verse_ticks = maxi(1, a.sch_verse_ticks)
		var radius := a.area_radius + a.sch_verse_grow * f.sch_verse_n
		_sing(sim, results, i, f, a, f.pos, radius, a.sch_verse_percent)
		if a.sch_canon_percent > 0:
			var voices: Array[Vector2i] = []
			for p in sim.projectiles:
				if p.owner == i and p.action.projectile != null and p.action.projectile.familiar and p.ticks_left > 1:
					voices.append(p.pos)
			for at in voices:
				_sing(sim, results, i, f, a, at, radius, a.sch_canon_percent)


## One voice of a verse: a hit of `percent` of the Skill on every enemy within `radius` px of `at`, and its heal on
## every ally there (the user too).
static func _sing(sim: CombatSim, results: Array[Dictionary], i: int, f: FighterState, a: ActionData, at: Vector2i, radius: int, percent: int) -> void:
	sim.events.append({"type": "burst", "owner": i, "pos": at, "radius": radius, "action": a.id})
	if a.heal > 0:
		sim.events.append({"type": "heal_wave", "fighter": i, "pos": at, "radius": radius, "action": a.id})
		sim._heal_allies(i, at, radius, sim.skill_heal_milli(f, a, a.heal) * percent / 100, true)
	var damage_milli := sim.hit_damage_milli(f, a, false) * percent / 100
	if damage_milli <= 0:
		return
	for j in sim.fighters.size():
		var t := sim.fighters[j]
		if j == i or t.lies_dead() or t.stats.replica or not sim.can_strike(f, t):
			continue
		var d := t.pos - at
		var reach := (radius + t.stats.radius()) * CombatSim.UNITS_PER_PX
		if d.x * d.x + d.y * d.y > reach * reach or t.is_bones() or t.is_tombstone():
			continue
		if t.is_invulnerable() or t.airborne_ticks > 0:
			sim.events.append({"type": "evade", "attacker": i, "target": j})
			continue
		var away := Facing.from_offset(d.x, d.y)
		results.append({"type": sim._defense_type(t, at), "attacker": i, "target": j, "action": a, "poise": int(a.poise),
			"facing": away if away != Facing.NONE else f.facing, "melee": false, "damage_milli": damage_milli,
			"serial": -1, "no_chain": true})


## After the hits of a tick: a familiar with `sch_trail_every` lays its fire where it stands; an enemy that falls inside
## a zone with `sch_rise` rises as a spirit of its killer's side (the tile in `line_tile`).
static func passes(sim: CombatSim) -> void:
	var lay: Array = []
	for p in sim.projectiles:
		var a := p.action
		if a.sch_trail_every > 0 and a.trail_action != null and a.trail_action.projectile != null and p.ticks_left > 1:
			var age := a.projectile.lifetime - p.ticks_left
			if age > 0 and age % a.sch_trail_every == 0:
				lay.append([p.owner, a.trail_action, p.pos])
	for row in lay:
		var owner := sim.fighters[row[0]]
		if not owner.stats.replica and not owner.lies_dead():
			sim._spawn_tile(row[0], owner, row[1], row[2])
	var fallen: Array[int] = []
	for e in sim.events:
		if e.get("type", "") == "ko":
			fallen.append(int(e.target))
	for j in fallen:
		var victim := sim.fighters[j]
		for p in sim.projectiles:
			var a := p.action
			if not a.sch_rise or a.line_tile == null or a.line_tile.projectile == null or p.ticks_left <= 1:
				continue
			var owner := sim.fighters[p.owner]
			if owner.stats.replica or j == p.owner or not CombatSim.hostile(owner, victim):
				continue
			var d := victim.pos - p.pos
			var reach := (a.projectile.radius + victim.stats.radius()) * CombatSim.UNITS_PER_PX
			if d.x * d.x + d.y * d.y <= reach * reach:
				sim._spawn_tile(p.owner, owner, a.line_tile, victim.pos)
				sim.events.append({"type": "spirit_rises", "owner": p.owner, "pos": victim.pos})
				break


## A channel of a Skill with `sch_refire` (Vigil Light) fires the beam again at each pulse, straight ahead.
static func refire(sim: CombatSim, i: int, f: FighterState) -> void:
	var a := f.action
	if not a.sch_refire or a.projectile == null or a.projectile.motion != ProjectileData.Motion.STRAIGHT:
		return
	var data := a.projectile
	var p := ProjectileState.new()
	p.owner = i
	p.action = a
	p.action_serial = f.action_serial
	p.facing = f.facing
	p.poise = int(a.poise)
	p.damage_milli = sim.hit_damage_milli(f, a, false)
	p.ticks_left = data.lifetime
	p.hits_left = data.max_hits
	p.pos = f.pos + Facing.VECTORS[f.facing] * sim._spawn_px(f, data) * CombatSim.UNITS_PER_PX / Facing.SCALE
	sim.projectiles.append(p)


## The enemy the jury owl `p` hunts: the k-th nearest to its owner (k the owl's slot, wrapping), within the owl's seek range
## of the owner; null with none.
static func jury_prey(sim: CombatSim, p: ProjectileState) -> FighterState:
	var owner := sim.fighters[p.owner]
	var skip: Array[int] = []
	var order: Array[int] = []
	while true:
		var k := RangerRules.nearest_foe(sim, owner, owner.pos, p.action.projectile.seek_range, skip)
		if k < 0:
			break
		skip.append(k)
		order.append(k)
	if order.is_empty():
		return null
	return sim.fighters[order[p.hunt_slot % order.size()]]


# --- Set bonuses of the Scholar's cuts (docs/content/gear-sets-uniques-spec.md) ---

## A Spell: a Skill or attack of the Magic or Holy weapon class.
static func _spell(a: ActionData) -> bool:
	return a.required_class == ActionData.WeaponClass.MAGIC or a.required_class == ActionData.WeaponClass.HOLY


## The extra percent a Spell hit of `f` on `t` does (ScholarRules.more_percent): Sage's +Spell damage, and +Spell damage
## to an enemy standing in a ground zone (a glyph) of an ally of `f` who wears the 4 pieces.
static func cut_more(sim: CombatSim, f: FighterState, t: FighterState, a: ActionData) -> int:
	if not _spell(a):
		return 0
	var more := f.stats.cut_rule(&"scholar_spell_damage")
	var best := 0
	for p in sim.projectiles:
		var data := p.action.projectile
		if p.owner >= sim.fighters.size() or not data.is_zone():
			continue
		var owner := sim.fighters[p.owner]
		var value := owner.stats.cut_rule(&"scholar_glyph_more")
		if value <= best or owner.lies_dead() or CombatSim.hostile(owner, f) or not CombatSim.hostile(owner, t):
			continue
		var d := t.pos - p.pos
		var reach := (data.radius + t.stats.radius()) * CombatSim.UNITS_PER_PX
		if d.x * d.x + d.y * d.y <= reach * reach:
			best = value
	return more + best


## `healer` healed `t` for `amount_milli` (CombatSim._mend): Cantor leaves a mend of a share of it over a few seconds.
static func cut_healed(_sim: CombatSim, healer: FighterState, t: FighterState, amount_milli: int) -> void:
	var percent := healer.stats.cut_rule(&"scholar_mend_trail", 0)
	if percent <= 0 or amount_milli <= 0 or t.stats.replica or t.lies_dead() or t.health_milli <= 0:
		return
	var total := amount_milli * percent / 100
	if total >= t.scholar_mend_milli:
		t.scholar_mend_milli = total
		t.scholar_mend_ticks = healer.stats.cut_rule(&"scholar_mend_trail", 1) * CombatSim.TICKS_PER_SECOND


## One tick of the mend a heal left (ScholarRules.tick): an even share of what is left each tick.
static func cut_tick(sim: CombatSim, f: FighterState) -> void:
	if f.scholar_mend_ticks <= 0:
		return
	if f.lies_dead() or f.health_milli <= 0 or f.stats.replica:
		f.scholar_mend_milli = 0
		f.scholar_mend_ticks = 0
		return
	var chunk := f.scholar_mend_milli / f.scholar_mend_ticks
	f.scholar_mend_milli -= chunk
	f.scholar_mend_ticks -= 1
	sim.heal(f, chunk)


## A familiar's heal pulse (CombatSim._pulse_heal_zones): Illuminator's familiar also burns the nearest enemy for a
## share of the heal (after its armor).
static func cut_familiar_burn(sim: CombatSim, p: ProjectileState, owner: FighterState, data: ProjectileData) -> void:
	var percent := owner.stats.cut_rule(&"scholar_familiar_burn")
	if percent <= 0 or not data.familiar or data.heal_pulse <= 0:
		return
	var reach := sim.config.sch_mend_range_px * CombatSim.UNITS_PER_PX
	var best := -1
	var best_d := reach * reach
	for j in sim.fighters.size():
		var t := sim.fighters[j]
		if t.stats.replica or t.lies_dead() or t.health_milli <= 0 or not CombatSim.can_strike(owner, t) or t.is_invulnerable():
			continue
		var d := t.pos - p.pos
		var dist := d.x * d.x + d.y * d.y
		if dist <= best_d:
			best = j
			best_d = dist
	if best < 0:
		return
	var t := sim.fighters[best]
	var damage_milli := sim.after_defense_milli(sim.skill_heal_milli(owner, p.action, data.heal_pulse) * percent / 100, t)
	var absorbed := sim._take_damage(t, damage_milli, true)
	sim.add_threat(t, p.owner, damage_milli)
	sim.events.append({"type": "hit", "attacker": p.owner, "target": best, "action": p.action.id, "poise": 0, "gauge": false,
		"damage": (damage_milli + 500) / 1000, "lightning": false, "hitstop": 0, "melee": false, "barrier": (absorbed + 500) / 1000})
	sim._check_ko(t, best)


static func cut_snapshot(f: FighterState) -> String:
	if f.scholar_mend_ticks > 0:
		return "|sc%d|%d" % [f.scholar_mend_milli, f.scholar_mend_ticks]
	return ""
