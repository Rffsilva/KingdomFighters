class_name AssassinRules
extends RefCounted
## The rules the Assassin's Skill trees add (docs/content/skill-tree-capstones-spec.md, "Assassin"), kept out of
## CombatSim so parallel class work merges cleanly. Integer math only; every number is a field of the action, the buff
## or SimConfig, every state a FighterState variable (StateUtil copies them). All of it is symmetric: any fighter's
## Skill can carry these fields, and a boss is never stunned or moved by them (statuses go through CombatSim.apply_status).


## The Shades (ProjectileData.shade) of fighter `i`, in the order they were made.
static func shades_of(sim: CombatSim, i: int) -> Array[ProjectileState]:
	var out: Array[ProjectileState] = []
	for p in sim.projectiles:
		if p.owner == i and p.action != null and p.action.projectile != null and p.action.projectile.shade:
			out.append(p)
	return out


## Whether `t` is under a status (poisoned, slowed, held, bleeding ...).
static func afflicted(t: FighterState) -> bool:
	return t.status_effect != null and t.status_ticks > 0


## Whether `p` (a hunter) goes for `t` first: it hunts enemies already under a status.
static func prey(p: ProjectileState, t: FighterState) -> bool:
	return p.action.projectile.asn_prey and afflicted(t)


## Every tick, after the Wizard's effects: what a Skill does on its first active frame (once per action): its tile (a
## Shade or a zone) where the user stands, the cut of every Shade, the copy window of Army of Me, and the copy of a
## Special started inside that window. Hits go on `results`.
static func effects(sim: CombatSim, results: Array[Dictionary]) -> void:
	for i in sim.fighters.size():
		var f := sim.fighters[i]
		var a := f.action
		if f.stats.replica or f.status != FighterState.Status.ACTION or a == null or f.hitstop_ticks > 0:
			continue
		if f.action_tick < a.startup or f.asn_serial == f.action_serial:
			continue
		f.asn_serial = f.action_serial
		if a.asn_where == 1 and a.companion != null:
			sim._spawn_tile(i, f, a.companion, f.pos)
		if a.asn_cut_percent > 0:
			_cut(sim, results, i, f, a, a.asn_cut_percent, a.asn_cut_radius, a.asn_cut_count)
		if f.asn_copy_ticks > 0 and a.is_special and a.asn_copy_seconds == 0:
			_cut(sim, results, i, f, a, f.asn_copy_percent, a.asn_cut_radius if a.asn_cut_radius > 0 else 90, 0)
		if a.asn_copy_seconds > 0:
			f.asn_copy_ticks = a.asn_copy_seconds * CombatSim.TICKS_PER_SECOND
			f.asn_copy_percent = a.asn_copy_percent


## Each Shade of `f` (the `count` nearest to it, 0: all) hits everyone within `radius` px of itself for `percent` of
## `a`'s damage, with `a`'s status.
static func _cut(sim: CombatSim, results: Array[Dictionary], i: int, f: FighterState, a: ActionData, percent: int,
		radius: int, count: int) -> void:
	var shades := shades_of(sim, i)
	if count > 0 and shades.size() > count:
		shades.sort_custom(func(x: ProjectileState, y: ProjectileState) -> bool:
			var dx := x.pos - f.pos
			var dy := y.pos - f.pos
			var ax := dx.x * dx.x + dx.y * dx.y
			var ay := dy.x * dy.x + dy.y * dy.y
			return ax < ay)
		shades = shades.slice(0, count)
	for p in shades:
		sim._area_hit(results, i, f, p.pos, maxi(radius, 40), a, percent * (100 + f.stats.cut_rule(&"assassin_shade_damage")) / 100)


## The projectiles of a Skill with a tile for its end that run out of time on this tick (before CombatSim ticks them
## down): CombatSim._expire_projectiles calls this first and `spawn_ended` after it has rebuilt its list.
static func ending(sim: CombatSim) -> Array[ProjectileState]:
	var out: Array[ProjectileState] = []
	for p in sim.projectiles:
		if p.ticks_left <= 1 and p.action.asn_where == 2 and p.action.companion != null and not sim.fighters[p.owner].stats.replica \
				and not sim.fighters[p.owner].lies_dead():
			out.append(p)
	return out


static func spawn_ended(sim: CombatSim, ended: Array[ProjectileState]) -> void:
	for p in ended:
		sim._spawn_tile(p.owner, sim.fighters[p.owner], p.action.companion, p.pos)




## One tick of the timers (CombatSim._advance_timers).
static func tick(f: FighterState) -> void:
	if f.status_ticks <= 0:
		f.assassin_slow_cut = 0
	f.asn_copy_ticks = maxi(0, f.asn_copy_ticks - 1)
	if f.asn_copy_ticks == 0:
		f.asn_copy_percent = 0
	if f.asn_contract_ticks > 0:
		f.asn_contract_ticks -= 1
		if f.asn_contract_ticks == 0:
			f.asn_contract_by = -1


## Whether a beast of `f` (a familiar or a Shade) stands on `t`.
static func beast_on(sim: CombatSim, i: int, t: FighterState) -> bool:
	var reach := sim.config.asn_beast_radius_px * CombatSim.UNITS_PER_PX
	for p in sim.projectiles:
		if p.owner != i or p.action == null or p.action.projectile == null:
			continue
		if not (p.action.projectile.familiar or p.action.projectile.shade):
			continue
		var d := t.pos - p.pos
		if d.x * d.x + d.y * d.y <= reach * reach:
			return true
	return false


## The extra percent a hit of `a` by `f` (index `fi`) on `t` does (CombatSim._apply_results): more on a target under a
## status, with a beast on it, the less Health the user has, for every afflicted enemy; and the wearer's edge.
static func more_percent(sim: CombatSim, f: FighterState, fi: int, t: FighterState, a: ActionData) -> int:
	var more := 0
	if a.asn_prey_percent > 0 and afflicted(t):
		more += a.asn_prey_percent
	if a.asn_beast_percent > 0 and beast_on(sim, fi, t):
		more += a.asn_beast_percent
	if a.asn_blood_percent > 0:
		var missing := 100 - f.health_milli * 100 / maxi(1, f.max_health() * 1000)
		more += clampi(missing, 0, 100) * a.asn_blood_percent / 100
	if a.asn_finale_percent > 0:
		var count := 0
		for o in sim.fighters:
			if o != f and not o.stats.replica and not o.lies_dead() and o.health_milli > 0 and CombatSim.hostile(f, o) and afflicted(o):
				count += 1
		more += count * a.asn_finale_percent
	if f.buff != null and f.buff_ticks > 0 and f.buff.asn_edge_percent > 0 and afflicted(t) \
			and (f.buff.asn_edge_need == &"" or t.status_effect.id == f.buff.asn_edge_need):
		more += f.buff.asn_edge_percent
	return more + cut_more(sim, f, t)


## After a hit landed (before the target's death is checked; `damage_milli` is the hit's own damage after defense):
## a contract on the target, Mana stolen, the Shade's second blade, the strike a second time. `r` is the hit's row.
static func after_hit(sim: CombatSim, f: FighterState, fi: int, t: FighterState, ti: int, a: ActionData,
		damage_milli: int, r: Dictionary) -> void:
	if not CombatSim.hostile(f, t):
		return
	cut_note_target(sim, f, t)
	if a.asn_contract_seconds > 0:
		t.asn_contract_ticks = a.asn_contract_seconds * CombatSim.TICKS_PER_SECOND
		t.asn_contract_by = fi
		t.asn_contract_left = a.asn_contract_pass
		t.asn_contract_mana_milli = 0 if a.is_gauge_move else sim.mana_cost_milli(f, a)
		t.asn_contract_slot = -1 if a.is_gauge_move else f.paid_cd_slot
		t.asn_contract_super_milli = sim.super_cost_milli(a, f) if a.is_gauge_move else 0
	if damage_milli <= 0 or t.health_milli <= 0:
		return
	if a.asn_steal_percent > 0:
		f.mana_milli = mini(f.max_mana() * 1000, f.mana_milli + damage_milli * a.asn_steal_percent / 100)
	if r.has("no_chain"):
		return
	if a.asn_blade_percent > 0 and not shades_of(sim, fi).is_empty():
		_bite(sim, fi, ti, t, damage_milli * a.asn_blade_percent / 100)
	if f.buff != null and f.buff_ticks > 0 and f.buff.asn_twice_percent > 0 and _is_knife_or_beast(a):
		_bite(sim, fi, ti, t, damage_milli * f.buff.asn_twice_percent / 100)


## Your knives (a Ranged Skill, a Combo or Unique hit) and your shadow beasts (a familiar, a Shade).
static func _is_knife_or_beast(a: ActionData) -> bool:
	if a.projectile != null and (a.projectile.familiar or a.projectile.shade):
		return true
	return a.required_class == ActionData.WeaponClass.RANGED or not (a.is_special or a.is_gauge_move)


## A second strike of `bite` (milli) on `t`, as an echo.
static func _bite(sim: CombatSim, fi: int, ti: int, t: FighterState, bite: int) -> void:
	if bite <= 0:
		return
	sim._take_damage(t, bite)
	sim.add_threat(t, fi, sim.threat_of_hit(bite, 0))
	sim.events.append({"type": "echo", "attacker": fi, "target": ti, "damage": (bite + 500) / 1000})


## `t` just fell (CombatSim._check_ko): a contract on it pays its maker back, and goes on to the nearest enemy when it can.
static func on_ko(sim: CombatSim, t: FighterState, ti: int) -> void:
	if t.asn_contract_ticks <= 0 or t.asn_contract_by < 0 or t.asn_contract_by >= sim.fighters.size():
		return
	var owner := sim.fighters[t.asn_contract_by]
	var by := t.asn_contract_by
	if owner.stats.replica or owner.lies_dead():
		return
	owner.mana_milli = mini(owner.max_mana() * 1000, owner.mana_milli + t.asn_contract_mana_milli)
	if t.asn_contract_slot >= 0 and t.asn_contract_slot < owner.special_cd.size():
		owner.special_cd[t.asn_contract_slot] = 0
	owner.super_milli = mini(sim.super_max_milli(owner), owner.super_milli + t.asn_contract_super_milli)
	sim.events.append({"type": "contract", "owner": by, "target": ti})
	if t.asn_contract_left > 0:
		var reach := sim.config.asn_pass_range_px * CombatSim.UNITS_PER_PX
		var best := -1
		var best_d := reach * reach
		for j in sim.fighters.size():
			var o := sim.fighters[j]
			if j == ti or o.stats.replica or o.lies_dead() or o.health_milli <= 0 or not CombatSim.hostile(owner, o):
				continue
			var d := o.pos - t.pos
			var dist := d.x * d.x + d.y * d.y
			if dist <= best_d:
				best = j
				best_d = dist
		if best >= 0:
			var next := sim.fighters[best]
			next.asn_contract_ticks = t.asn_contract_ticks
			next.asn_contract_by = by
			next.asn_contract_left = t.asn_contract_left - 1
			next.asn_contract_mana_milli = t.asn_contract_mana_milli / 2
			next.asn_contract_slot = t.asn_contract_slot
			next.asn_contract_super_milli = t.asn_contract_super_milli / 2
	t.asn_contract_ticks = 0
	t.asn_contract_by = -1


# --- Set bonuses of the Assassin's cuts (docs/content/gear-sets-uniques-spec.md) ---

## The extra percent the wearer's hit does (AssassinRules.more_percent): Blade, +damage to a Marked target and the
## first hit on a new target.
static func cut_more(sim: CombatSim, f: FighterState, t: FighterState) -> int:
	if not f.stats.has_cut_armor() or not CombatSim.hostile(f, t):
		return 0
	var more := 0
	if t.mark_ticks > 0:
		more += f.stats.cut_rule(&"assassin_marked_more")
	var first := f.stats.cut_rule(&"assassin_first_hit")
	if first > 0 and sim.fighters.find(t) != f.assassin_last_target:
		more += first
	return more


## `f` just hit `t` (after_hit): Blade remembers the target, so the next hit on another one is a first hit.
static func cut_note_target(sim: CombatSim, f: FighterState, t: FighterState) -> void:
	if f.stats.cut_rule(&"assassin_first_hit") > 0:
		f.assassin_last_target = sim.fighters.find(t)


## After `f` put `status` on `t` (a hit): Shadow lengthens a Slow and marks it with the damage it takes away.
static func cut_after_status(f: FighterState, t: FighterState, status: BuffData) -> void:
	if status == null or t.status_effect != status or t.status_ticks <= 0 or status.move_speed_percent >= 100 \
			or status.id == &"staggered":
		return
	var longer := f.stats.cut_rule(&"assassin_slow_longer")
	if longer > 0:
		t.status_ticks = t.status_ticks * (100 + longer) / 100
	t.assassin_slow_cut = f.stats.cut_rule(&"assassin_slow_weaken")


## The percent of its damage `f` still deals while a Shadow wearer's Slow holds it (100 otherwise).
static func cut_slow_percent(f: FighterState) -> int:
	if f.assassin_slow_cut <= 0 or f.status_ticks <= 0 or f.status_effect == null or f.status_effect.move_speed_percent >= 100:
		return 100
	return 100 - f.assassin_slow_cut


## Phantom: a Shade `p` (of `data`) made by `f` deals more and stays longer.
static func cut_shade(f: FighterState, data: ProjectileData, p: ProjectileState) -> void:
	if not data.shade or not f.stats.has_cut_armor():
		return
	p.damage_milli = p.damage_milli * (100 + f.stats.cut_rule(&"assassin_shade_damage")) / 100
	var extra := f.stats.cut_rule(&"assassin_shade_life") * CombatSim.TICKS_PER_SECOND
	p.ticks_left += extra
	p.life_extra += extra


static func cut_snapshot(f: FighterState) -> String:
	if f.assassin_last_target >= 0 or f.assassin_slow_cut > 0:
		return "|ac%d|%d" % [f.assassin_last_target, f.assassin_slow_cut]
	return ""
