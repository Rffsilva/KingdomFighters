class_name ShieldRules
extends RefCounted
## The twelve Uniques of the shield families (Bundle S4, 2026-12-09, numbers Proposed; docs/design/weapon-customization.md,
## "The shield Uniques"): a rule each that no other family has, for the War Hammer, the Bloodsand Axe, the Censer Flail and
## the Thornroot Cudgel. Every number is a field of the action or the zone (ActionData "Shield Uniques",
## ProjectileData.refill_percent and edge_root); the rules are the same for a monster that holds the weapon, integer math only.
## A boss is never moved, rooted or pulled (the hit, the status and the push rules refuse it as before).


# --- Starting an action ---

## `f` starts action `a` (CombatSim._start_action, once its cost is paid).
static func on_start(sim: CombatSim, f: FighterState, a: ActionData) -> void:
	f.barrier_gifts = 0
	# Briar Lash: an enemy under the thorns that starts an attack takes them.
	if f.briar_ticks > 0 and a.kind == ActionData.Kind.ATTACK and f.briar_milli > 0:
		var fi := sim.fighters.find(f)
		SignatureRules._hurt(sim, f.briar_by, f, fi, sim.after_defense_milli(f.briar_milli, f), &"briar_thorns")
	# Arena Charge: all the Stamina left goes into the charge (what it cost counts too).
	if a.sig_spend_damage > 0:
		if sim.stamina_free(f):
			f.spent_stamina = f.max_stamina()
		else:
			f.spent_stamina = (f.paid_stamina_milli + f.stamina_milli) / 1000
			f.stamina_milli = 0


# --- Damage and poise ---

## The damage of a hit of `a` by `f` on `t`: Skull Splitter grows with the hits the shield blocked lately, Arena Charge with
## the Stamina it spent, and an enemy under Arena Cleave deals less to everyone but the Gladiator.
static func damage(sim: CombatSim, f: FighterState, t: FighterState, a: ActionData, damage_milli: int) -> int:
	if a.sig_block_percent > 0:
		damage_milli = damage_milli * (100 + a.sig_block_percent * blocks_lately(sim, f, a)) / 100
	if a.sig_spend_damage > 0:
		damage_milli = damage_milli * (100 + f.spent_stamina * a.sig_spend_damage) / 100
	if f.weak_ticks > 0 and sim.fighters.find(t) != f.weak_by:
		damage_milli = damage_milli * (100 - f.weak_percent) / 100
	return damage_milli


## The hits `f`'s shield blocked in the last `a.sig_block_ticks` ticks, at most `a.sig_block_max`.
static func blocks_lately(sim: CombatSim, f: FighterState, a: ActionData) -> int:
	var n := 0
	for tick in f.block_log:
		if sim.tick - tick <= a.sig_block_ticks:
			n += 1
	return mini(n, a.sig_block_max)


## The knockback (px) of `a` by `f`: Arena Charge adds some for each Stamina point it spent.
static func push_px(f: FighterState, a: ActionData) -> int:
	return a.push_distance + (f.spent_stamina * a.sig_spend_push if a.sig_spend_damage > 0 else 0)


## The poise damage a hit does to `t`: the Earthshaker's quake three times, and a bar under Gut Hook fills faster (nobody
## without a poise bar has the rule to fill).
static func poise_taken(sim: CombatSim, a: ActionData, t: FighterState, poise_damage: int) -> int:
	if a.sig_poise_percent > 0:
		poise_damage = poise_damage * a.sig_poise_percent / 100
	if t.poise_fill_ticks > 0 and sim.poise_max_of(t) > 0:
		poise_damage = poise_damage * t.poise_fill_percent / 100
	return poise_damage


# --- Blocks ---

## Whether `t` blocks without paying Stamina: the Hammer Rush's charge, a blessed shield.
static func free_block(t: FighterState) -> bool:
	return charging(t) or (t.bless_hits > 0 and t.bless_ticks > 0)


## Whether `t` can pay `cost_milli` for a block (a free one always can).
static func can_block(t: FighterState, cost_milli: int) -> bool:
	return free_block(t) or t.stamina_milli >= cost_milli


## What a block of `t` costs now: the charge never pays, a blessed shield spends one of its hits.
static func block_cost_milli(t: FighterState, cost_milli: int) -> int:
	if charging(t):
		return 0
	if t.bless_hits > 0 and t.bless_ticks > 0:
		t.bless_hits -= 1
		return 0
	return cost_milli


## A hit `t` blocked is remembered for Skull Splitter (only the latest few).
static func on_block(sim: CombatSim, t: FighterState) -> void:
	t.block_log.append(sim.tick)
	while t.block_log.size() > 6:
		t.block_log.remove_at(0)


## Whether `t`'s guard goes on after a block (a held Block, a Hammer Rush) instead of ending in blockstun.
static func keeps_guard(t: FighterState) -> bool:
	return t.defense_held or charging(t)


## Hammer Rush: in the startup and active frames of the charge.
static func charging(t: FighterState) -> bool:
	return t.status == FighterState.Status.ACTION and t.action != null and t.action.sig_guard_charge \
			and t.action_tick < t.action.startup + t.action.active


## Hammer Rush: whether a hit from `from_pos` meets the front (the facing and the direction on each side) of the charge.
static func charge_guards(t: FighterState, from_pos: Vector2i) -> bool:
	if not charging(t):
		return false
	var d := from_pos - t.pos
	var dir := Facing.from_offset(d.x, d.y)
	if dir == Facing.NONE:
		return true
	var steps := absi(dir - t.facing) % Facing.COUNT
	return mini(steps, Facing.COUNT - steps) <= 1


# --- After a hit ---

## After a hit of `a` by `f` (index `fi`) on the hostile `t` that dealt `damage_milli`.
static func after_hit(sim: CombatSim, f: FighterState, fi: int, t: FighterState, a: ActionData, damage_milli: int) -> void:
	if not CombatSim.hostile(f, t):
		return
	var alive := t.health_milli > 0
	if a.sig_weak_ticks > 0 and alive:
		t.weak_ticks = a.sig_weak_ticks
		t.weak_percent = a.sig_weak_percent
		t.weak_by = fi
		sim.events.append({"type": "weaken", "target": sim.fighters.find(t), "ticks": a.sig_weak_ticks})
	if a.sig_poise_fill > 0 and alive and sim.poise_max_of(t) > 0:
		t.poise_fill_ticks = a.sig_poise_fill_ticks
		t.poise_fill_percent = a.sig_poise_fill
	if a.sig_bless_hits > 0 and damage_milli > 0 and not f.stats.replica:
		f.bless_hits = a.sig_bless_hits
		f.bless_ticks = a.sig_bless_ticks
		sim.events.append({"type": "bless", "fighter": fi, "hits": a.sig_bless_hits})
	if a.sig_briar_ticks > 0 and alive:
		t.briar_ticks = a.sig_briar_ticks
		t.briar_milli = sim.hit_damage_milli(f, a, true) * a.sig_briar_percent / 100
		t.briar_by = fi
		sim.events.append({"type": "briar", "target": sim.fighters.find(t), "ticks": a.sig_briar_ticks})
	if a.sig_barrier_percent > 0 and f.barrier_gifts < a.sig_barrier_max and not f.stats.replica:
		f.barrier_gifts += 1
		var gift := f.max_health() * 10 * a.sig_barrier_percent
		var cap := maxi(f.max_barrier() * 1000, gift * a.sig_barrier_max)
		f.barrier_milli = mini(cap, f.barrier_milli + gift)
		sim.events.append({"type": "barrier_gift", "fighter": fi, "amount": (gift + 500) / 1000})


# --- Chain Hook ---

## On the first active frame of a Chain Hook the user is chained to the nearest ally in range.
static func effects(sim: CombatSim) -> void:
	for i in sim.fighters.size():
		var f := sim.fighters[i]
		var a := f.action
		if f.stats.replica or f.status != FighterState.Status.ACTION or a == null or a.sig_link_ticks <= 0 \
				or f.hitstop_ticks != 0 or f.sig_done == f.action_serial or f.action_tick < a.startup:
			continue
		f.sig_done = f.action_serial
		var best := -1
		var best_gap := 0
		for j in sim.fighters.size():
			var o := sim.fighters[j]
			if j == i or o.lies_dead() or o.health_milli <= 0 or o.status == FighterState.Status.KO or CombatSim.hostile(f, o):
				continue
			var gap := sim.gap_px(f, o)
			if gap <= a.sig_link_range and (best < 0 or gap < best_gap):
				best = j
				best_gap = gap
		if best >= 0:
			var o := sim.fighters[best]
			o.link_ticks = a.sig_link_ticks
			o.link_with = i
			o.link_percent = a.sig_link_percent
			sim.events.append({"type": "link", "fighter": i, "ally": best, "ticks": a.sig_link_ticks})


## A chained ally `t` takes `damage_milli`: the link's share goes to the Crusader instead.
static func link(sim: CombatSim, t: FighterState, damage_milli: int) -> int:
	if t.link_ticks <= 0 or t.link_with < 0 or damage_milli <= 0:
		return damage_milli
	var c := sim.fighters[t.link_with]
	var ti := sim.fighters.find(t)
	if c == t or c.lies_dead() or c.health_milli <= 0 or c.status == FighterState.Status.KO \
			or (c.link_ticks > 0 and c.link_with == ti):
		return damage_milli
	var share := damage_milli * t.link_percent / 100
	sim._take_damage(c, share)
	sim.events.append({"type": "link_share", "fighter": t.link_with, "ally": ti, "amount": (share + 500) / 1000})
	sim._check_ko(c, t.link_with)
	return damage_milli - share


# --- Zones ---

## Orbiting Censer: the best percent a Stamina refill of `f` runs at, from the incense of a side it is not hostile to.
static func refill_percent(sim: CombatSim, f: FighterState) -> int:
	var best := 100
	for p in sim.projectiles:
		var data := p.action.projectile
		if data.refill_percent <= best:
			continue
		var owner := sim.fighters[p.owner]
		if owner.lies_dead() or (owner != f and CombatSim.hostile(owner, f)):
			continue
		if sim.projectile_touches(p, f):
			best = data.refill_percent
	return best


## Bramble Ring: an enemy that crosses the edge of the ring (in or out) is Rooted, once each (apply_status refuses a boss).
static func rings(sim: CombatSim) -> void:
	for p in sim.projectiles:
		var data := p.action.projectile
		if data.edge_root == null:
			continue
		var owner := sim.fighters[p.owner]
		for j in sim.fighters.size():
			var t := sim.fighters[j]
			var inside := t.health_milli > 0 and not t.lies_dead() and sim.projectile_touches(p, t)
			var was := p.edge_in.has(j)
			if inside and not was:
				p.edge_in.append(j)
			elif was and not inside:
				p.edge_in.erase(j)
			if not p.edge_ready or inside == was or p.edge_done.has(j):
				continue
			if t.lies_dead() or t.health_milli <= 0 or not CombatSim.hostile(owner, t):
				continue
			p.edge_done.append(j)
			sim.apply_status(t, data.edge_root)
			sim.events.append({"type": "ring_root", "fighter": p.owner, "target": j})
		p.edge_ready = true


# --- Time ---

## Once a tick: the marks and blessings wear off.
static func tick(f: FighterState) -> void:
	if f.weak_ticks > 0:
		f.weak_ticks -= 1
		if f.weak_ticks == 0:
			f.weak_percent = 0
			f.weak_by = -1
	if f.poise_fill_ticks > 0:
		f.poise_fill_ticks -= 1
		if f.poise_fill_ticks == 0:
			f.poise_fill_percent = 0
	if f.bless_ticks > 0:
		f.bless_ticks -= 1
		if f.bless_ticks == 0:
			f.bless_hits = 0
	if f.link_ticks > 0:
		f.link_ticks -= 1
		if f.link_ticks == 0:
			f.link_with = -1
			f.link_percent = 0
	if f.briar_ticks > 0:
		f.briar_ticks -= 1
		if f.briar_ticks == 0:
			f.briar_milli = 0
			f.briar_by = -1
