class_name ClericRules
extends RefCounted
## The rules the Cleric's five Supers add (docs/content/skill-tree-capstones-spec.md, "Cleric Supers"), kept out of
## CombatSim so parallel class work merges cleanly. Integer math only; every number is a field of the action, of the
## status or of SimConfig, every state a FighterState variable (StateUtil copies them). All of it is symmetric: any
## fighter's Skill can carry these fields; a boss is never moved or stunned by them. Allies that are another player's
## fighter on this screen (a replica) are left to their owner's machine, as every heal and buff is.


## One tick of the timers (CombatSim._advance_timers).
static func tick(f: FighterState) -> void:
	f.clr_life_ticks = maxi(0, f.clr_life_ticks - 1)


## The Skill's hold keeps `f` (fighter `index`) in the air (CombatSim._advance_timers, where a held Skill waits): the held
## direction flies it, allies it passes are mended, and the feather tile (`trail_action`) is laid.
static func hover(sim: CombatSim, f: FighterState, index: int) -> void:
	var a := f.action
	if not a.clr_hover or f.stats.replica:
		return
	var held := f.held_dir
	if held >= 0 and held < Facing.VECTORS.size():
		var hw := sim.config.arena_half_width * CombatSim.UNITS_PER_PX
		var hh := sim.config.arena_half_height * CombatSim.UNITS_PER_PX
		var to := f.pos + Facing.VECTORS[held] * sim.config.clr_hover_px * CombatSim.UNITS_PER_PX / Facing.SCALE
		f.pos = Vector2i(clampi(to.x, -hw, hw), clampi(to.y, -hh, hh))
	if f.hold_count <= 1:
		f.clr_hover_ticks = 0
	f.clr_hover_ticks += 1
	if f.clr_hover_ticks % maxi(1, sim.config.clr_hover_every) != 0:
		return
	if a.clr_hover_heal > 0:
		sim._heal_allies(index, f.pos, sim.config.clr_hover_mend_px, sim.skill_heal_milli(f, a, a.clr_hover_heal), false)
	var tile := a.trail_action
	if tile != null and tile.projectile != null:
		var p := ProjectileState.new()
		p.owner = index
		p.action = tile
		p.action_serial = -1
		p.facing = f.facing
		p.poise = int(tile.poise)
		p.damage_milli = sim.hit_damage_milli(f, tile, false)
		p.ticks_left = tile.projectile.lifetime
		p.hits_left = tile.projectile.max_hits
		p.pos = f.pos
		sim.projectiles.append(p)


## Once, when the active frames of `f`'s (fighter `index`) Skill begin (CombatSim, beside the other on-active rules):
## the fallen rise, the wounded ally is carried, the angel is set over an ally, the Second Life stands, the gift is given.
static func on_active(sim: CombatSim, index: int, f: FighterState) -> void:
	var a := f.action
	f.clr_hover_ticks = 0
	if a == null or f.stats.replica:
		return
	if a.clr_rise_percent > 0:
		_rise(sim, index, f, a)
	if a.clr_carry_percent > 0:
		_carry(sim, index, f, a)
	if a.clr_angel_buff != null:
		var j := wounded_ally(sim, index, f, true)
		var t := sim.fighters[j]
		if t.buff == null or t.buff.id == a.clr_angel_buff.id:
			sim.apply_buff(t, a.clr_angel_buff)
		sim.events.append({"type": "clr_angel", "fighter": index, "target": j})
	if a.clr_life_seconds > 0:
		f.clr_life_ticks = a.clr_life_seconds * CombatSim.TICKS_PER_SECOND
	if a.clr_gift:
		_gift(sim, index, f)


## Fallen allies (tombstones) within `clr_rise_px` of the user stand up at `clr_rise_percent` of their Health.
static func _rise(sim: CombatSim, index: int, f: FighterState, a: ActionData) -> void:
	var reach := a.clr_rise_px * CombatSim.UNITS_PER_PX
	for j in sim.fighters.size():
		var t := sim.fighters[j]
		if j == index or t.stats.replica or not t.is_tombstone() or CombatSim.hostile(f, t):
			continue
		var d := t.pos - f.pos
		if d.x * d.x + d.y * d.y > reach * reach:
			continue
		t.tombstone_hits_left = 0
		sim._stand_up(t, t.max_health() * 10 * a.clr_rise_percent)
		t.parry_immunity_ticks = sim.config.revive_grace_ticks
		sim.events.append({"type": "revive", "attacker": index, "target": j, "pos": t.pos})


## The living ally of `f` within SimConfig.clr_ally_range_px with the lowest Health share (`or_self`: the user when nobody
## else is hurt more). -1 when there is none and `or_self` is off.
static func wounded_ally(sim: CombatSim, index: int, f: FighterState, or_self: bool) -> int:
	var best := index if or_self else -1
	var best_share := f.health_milli * 1000 / maxi(1, f.max_health()) if or_self else 1 << 30
	var reach := sim.config.clr_ally_range_px * CombatSim.UNITS_PER_PX
	for j in sim.fighters.size():
		var t := sim.fighters[j]
		if j == index or t.stats.replica or t.lies_dead() or t.status == FighterState.Status.KO or t.health_milli <= 0 \
				or CombatSim.hostile(f, t):
			continue
		var d := t.pos - f.pos
		if d.x * d.x + d.y * d.y > reach * reach:
			continue
		var share := t.health_milli * 1000 / maxi(1, t.max_health())
		if share < best_share:
			best = j
			best_share = share
	return best


## Carry: the most wounded ally is set down beside the user, mended and warded.
static func _carry(sim: CombatSim, index: int, f: FighterState, a: ActionData) -> void:
	var j := wounded_ally(sim, index, f, false)
	if j < 0:
		return
	var t := sim.fighters[j]
	t.pos = f.pos + Facing.VECTORS[f.facing] * 40 * CombatSim.UNITS_PER_PX / Facing.SCALE
	var healed := sim.heal(t, sim.skill_heal_milli(f, a, a.heal) * a.clr_carry_percent / 100)
	sim.add_heal_threat(index, healed)
	sim.events.append({"type": "heal", "target": j, "amount": (healed + 500) / 1000, "healer": index, "action": a.id})
	if a.clr_carry_buff != null and (t.buff == null or t.buff.id == a.clr_carry_buff.id):
		sim.apply_buff(t, a.clr_carry_buff)
	sim.events.append({"type": "clr_carry", "fighter": index, "target": j})


## Martyr's Gift: the user drops to 1 Health, every ally standing is healed to the brim and gains Super.
static func _gift(sim: CombatSim, index: int, f: FighterState) -> void:
	f.health_milli = mini(f.health_milli, 1000)
	for j in sim.fighters.size():
		var t := sim.fighters[j]
		if j == index or t.stats.replica or t.lies_dead() or t.status == FighterState.Status.KO or t.health_milli <= 0 \
				or CombatSim.hostile(f, t):
			continue
		sim.heal(t, t.max_health() * 1000)
		t.super_milli = mini(sim.super_max_milli(t), t.super_milli + sim.config.clr_gift_super_milli)
	sim.events.append({"type": "clr_gift", "fighter": index})


## The extra percent a hit of `a` by `f` does: Verdict, in proportion to the Health `f`'s side has lost.
static func more_percent(sim: CombatSim, f: FighterState, t: FighterState, a: ActionData) -> int:
	if a.clr_verdict_percent <= 0 or not CombatSim.hostile(f, t):
		return 0
	var max_sum := 0
	var cur_sum := 0
	for x in sim.fighters:
		if x != f and CombatSim.hostile(f, x):
			continue
		max_sum += x.max_health()
		cur_sum += clampi(x.health_milli, 0, x.max_health() * 1000) / 1000
	if max_sum <= 0:
		return 0
	return a.clr_verdict_percent * (max_sum - cur_sum) / max_sum


## A fighter that would fall (CombatSim._check_ko): a Second Life keeps the first ally to fall at half Health, and a
## Judged enemy that falls mends everyone on the other side (Absolution). True when `t` was saved.
static func on_ko(sim: CombatSim, t: FighterState, index: int) -> bool:
	if t.status != FighterState.Status.KO and t.health_milli <= 0:
		for j in sim.fighters.size():
			var c := sim.fighters[j]
			if c.clr_life_ticks <= 0 or (j != index and CombatSim.hostile(c, t)):
				continue
			c.clr_life_ticks = 0
			t.health_milli = t.max_health() * 10 * sim.config.clr_life_health_percent
			sim.events.append({"type": "clr_second_life", "fighter": j, "target": index})
			return true
	if t.status_effect != null and t.status_ticks > 0 and t.status_effect.clr_absolve_percent > 0:
		var share := t.status_effect.clr_absolve_percent
		for j in sim.fighters.size():
			var x := sim.fighters[j]
			if j == index or x.stats.replica or x.lies_dead() or x.status == FighterState.Status.KO or x.health_milli <= 0 \
					or not CombatSim.hostile(t, x):
				continue
			sim.heal(x, x.max_health() * 10 * share)
		sim.events.append({"type": "clr_absolution", "target": index})
	return false


## Whether `t` stands under a Fortress (cannot be Slowed, Rooted or Stunned), and whether status `s` is such a control.
static func no_control(t: FighterState) -> bool:
	return t.buff != null and t.buff.clr_no_control


static func steady(t: FighterState, s: BuffData) -> bool:
	return no_control(t) and (s.rooted or s.move_speed_percent < 100 or s.id == &"stunned" or s.id == &"staggered")


## Cathedral: a zone with `clr_shot_wall` destroys the moving shots of its owner's enemies that fly into it.
static func shot_wall(sim: CombatSim) -> void:
	var walls: Array[ProjectileState] = []
	for p in sim.projectiles:
		if p.action != null and p.action.clr_shot_wall and p.action.projectile != null:
			walls.append(p)
	if walls.is_empty():
		return
	var kept: Array[ProjectileState] = []
	for q in sim.projectiles:
		var stopped := false
		if q.action != null and q.action.projectile != null and q.action.projectile.speed > 0 and not q.action.clr_shot_wall:
			for w in walls:
				if w.owner >= sim.fighters.size() or q.owner >= sim.fighters.size() \
						or not CombatSim.hostile(sim.fighters[w.owner], sim.fighters[q.owner]):
					continue
				var reach := (w.action.projectile.radius + q.action.projectile.radius) * CombatSim.UNITS_PER_PX
				var d := q.pos - w.pos
				if d.x * d.x + d.y * d.y <= reach * reach:
					stopped = true
					sim.events.append({"type": "clr_shot_stopped", "owner": q.owner, "pos": q.pos})
					break
		if not stopped:
			kept.append(q)
	sim.projectiles = kept


static func snapshot(f: FighterState) -> String:
	return "" if f.clr_life_ticks <= 0 and f.clr_hover_ticks <= 0 else "|C%d|%d" % [f.clr_life_ticks, f.clr_hover_ticks]
