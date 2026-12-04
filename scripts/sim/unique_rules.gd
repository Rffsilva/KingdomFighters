class_name UniqueRules
extends RefCounted
## The reworked boss uniques of the gear review (docs/content/gear-sets-uniques-spec.md, step 5), kept out of
## CombatSim so parallel work merges cleanly: Rockhide, Cinder Quills, Wyrmwing's snare, Dirge, Passing Bell,
## Venom Hex, Slick, the Black Veil and Cairn's heal stones. Integer math only; every number is a `value` of the
## unique, every state a `unique_` FighterState variable (StateUtil copies them). Same rule for every fighter.

const SNARE: ActionData = preload("res://data/uniques/snare.tres")
const BURNING: BuffData = preload("res://data/statuses/burning.tres")
const SLOWED: BuffData = preload("res://data/statuses/slowed.tres")


static func has(f: FighterState, effect: StringName) -> bool:
	return f.unique_mask & Uniques.bit(effect) != 0


## A control Skill: a Special that waits on a cooldown (only Stun, Root, Slow, Knock back and Interrupt do).
static func is_control(a: ActionData) -> bool:
	return a.is_special and a.cooldown_ticks > 0


## The familiars fighter `i` has out now (Choirmaster's Mantle counts them).
static func familiars_of(sim: CombatSim, i: int) -> int:
	var n := 0
	for p in sim.projectiles:
		if p.owner == i and p.ticks_left > 1 and p.action != null and p.action.projectile != null and p.action.projectile.familiar:
			n += 1
	return n


## After a hit of `f` (fighter `index`) on the living enemy `t` with `a`: Rockhide after a control Skill, Cinder
## Quills on a Marked target, Dirge's harder Specials, Slick's slipped enemy taking more.
static func on_hit(sim: CombatSim, f: FighterState, index: int, t: FighterState, a: ActionData) -> void:
	if f.unique_mask == 0:
		return
	if has(f, Uniques.ROCKHIDE) and is_control(a):
		f.unique_rock_ticks = Uniques.value(f.stats, Uniques.ROCKHIDE, 1) * CombatSim.TICKS_PER_SECOND
	if has(f, Uniques.QUILL_BURN) and t.mark_ticks > 0:
		sim.apply_status(t, BURNING)
	var extra := 0
	if has(f, Uniques.DIRGE) and a.is_special:
		var n := mini(familiars_of(sim, index), Uniques.value(f.stats, Uniques.DIRGE, 1))
		extra += sim.hit_damage_milli(f, a, true) * n * Uniques.value(f.stats, Uniques.DIRGE, 0) / 100
	if has(f, Uniques.SLICK) and f.unique_slip_target >= 0 and f.unique_slip_target == sim.fighters.find(t):
		f.unique_slip_target = -1
		extra += sim.hit_damage_milli(f, a, true) * Uniques.value(f.stats, Uniques.SLICK, 0) / 100
	if extra > 0:
		sim._take_damage(t, sim.after_defense_milli(extra, t))
		sim._check_ko(t, sim.fighters.find(t))


## The wearer `t` was hit in melee by `f`: Slick makes `f` slip (slowed) and marks it for `t`'s next hit.
static func wearer_hit(sim: CombatSim, f: FighterState, t: FighterState, melee: bool) -> void:
	if has(t, Uniques.SLICK) and melee and f != t and f.status != FighterState.Status.KO and t.unique_slip_rest <= 0:
		t.unique_slip_rest = Uniques.value(t.stats, Uniques.SLICK, 1) * CombatSim.TICKS_PER_SECOND
		t.unique_slip_target = sim.fighters.find(f)
		sim.apply_status(f, SLOWED)
		sim.events.append({"type": "slick", "target": sim.fighters.find(f), "pos": f.pos})


## Damage `damage_milli` aimed at wearer `t`: the Black Veil lets a Shade of `t` take it and fade.
static func shade_takes(sim: CombatSim, t: FighterState, damage_milli: int) -> int:
	if not has(t, Uniques.BLACK_VEIL):
		return damage_milli
	var me := sim.fighters.find(t)
	var best: ProjectileState = null
	var best_d := 0
	for p in AssassinRules.shades_of(sim, me):
		if p.ticks_left <= 0:
			continue
		var d := p.pos - t.pos
		var dist := d.x * d.x + d.y * d.y
		if best == null or dist < best_d:
			best = p
			best_d = dist
	if best == null:
		return damage_milli
	best.ticks_left = 0
	sim.events.append({"type": "black_veil", "target": me, "pos": t.pos})
	return damage_milli * (100 - Uniques.value(t.stats, Uniques.BLACK_VEIL, 0)) / 100


## `healer` heals ally `t` (who had `health_before_milli` Health): Passing Bell slows the enemies near a badly
## hurt ally, Venom Hex lifts a status and gives Mana back, Cairn stacks a stone on the ally.
static func on_heal(sim: CombatSim, healer: FighterState, t: FighterState, health_before_milli: int) -> void:
	if healer.unique_mask == 0:
		return
	if has(healer, Uniques.DEATH_KNELL) and healer.unique_bell_rest <= 0 \
			and health_before_milli * 100 < t.max_health() * 1000 * Uniques.value(healer.stats, Uniques.DEATH_KNELL, 1):
		healer.unique_bell_rest = Uniques.value(healer.stats, Uniques.DEATH_KNELL, 2) * CombatSim.TICKS_PER_SECOND
		var reach := Uniques.value(healer.stats, Uniques.DEATH_KNELL, 0) * CombatSim.UNITS_PER_PX
		for e in sim.fighters:
			if e.lies_dead() or e.status == FighterState.Status.KO or not CombatSim.hostile(healer, e):
				continue
			var d := e.pos - t.pos
			if d.x * d.x + d.y * d.y <= reach * reach:
				sim.apply_status(e, SLOWED)
		sim.events.append({"type": "death_knell", "pos": t.pos, "radius": Uniques.value(healer.stats, Uniques.DEATH_KNELL, 0)})
	if has(healer, Uniques.VENOM_HEX) and healer.unique_mend_rest <= 0:
		healer.unique_mend_rest = Uniques.value(healer.stats, Uniques.VENOM_HEX, 1) * CombatSim.TICKS_PER_SECOND
		if t.status_effect != null and t.status_ticks > 0:
			t.status_effect = null
			t.status_ticks = 0
		sim.gain_mana(healer, healer.max_mana() * 10 * Uniques.value(healer.stats, Uniques.VENOM_HEX, 0))
	if has(healer, Uniques.CAIRN):
		t.cairn_stones = mini(Uniques.value(healer.stats, Uniques.CAIRN, 0), t.cairn_stones + 1)
		t.cairn_ticks = Uniques.value(healer.stats, Uniques.CAIRN, 1) * CombatSim.TICKS_PER_SECOND
		t.unique_stone_percent = Uniques.value(healer.stats, Uniques.CAIRN, 2)


## Every tick, for fighter `f` (number `index`): the rests and Rockhide run down; Wyrmwing's Dodge drops a snare
## where it took off.
static func tick(sim: CombatSim, f: FighterState, index: int) -> void:
	f.unique_rock_ticks = maxi(0, f.unique_rock_ticks - 1)
	f.unique_slip_rest = maxi(0, f.unique_slip_rest - 1)
	f.unique_mend_rest = maxi(0, f.unique_mend_rest - 1)
	f.unique_bell_rest = maxi(0, f.unique_bell_rest - 1)
	if f.cairn_ticks == 0:
		f.unique_stone_percent = 0
	if has(f, Uniques.WINGS) and f.status == FighterState.Status.ACTION and f.action != null \
			and f.action.kind == ActionData.Kind.DODGE and f.unique_snare_serial != f.action_serial:
		f.unique_snare_serial = f.action_serial
		var p := ProjectileState.new()
		p.owner = index
		p.action = SNARE
		p.action_serial = -1
		p.facing = f.facing
		p.poise = 1
		p.damage_milli = 0
		p.ticks_left = Uniques.value(f.stats, Uniques.WINGS, 1) * CombatSim.TICKS_PER_SECOND
		p.hits_left = SNARE.projectile.max_hits
		p.pos = f.pos
		sim.projectiles.append(p)
		sim.events.append({"type": "snare", "owner": index, "pos": p.pos})
