class_name CutRulesBarbarian
extends RefCounted
## The Barbarian's set bonuses (docs/content/gear-sets-uniques-spec.md, step 4): Wall (a cut of damage taken per enemy
## attacking you), Reaver (+Melee damage, hits on Bleeding enemies heal), Quake (a cracked ground that slows after a
## ground Skill). Every number is in tools/data/cuts.json, read through FighterStats.cut_rule. Integer math, the same
## for every fighter.

const CRACK: ActionData = preload("res://data/loot/quake_crack.tres")


## Reaver, 2 pieces: the percent more a Melee (Strength school) hit deals.
static func more_percent(sim: CombatSim, f: FighterState, a: ActionData) -> int:
	if not f.stats.has_cut_armor():
		return 0
	var pct := f.stats.cut_rule(&"barbarian_reaver_melee")
	return pct if pct > 0 and sim.school_stat_of_action(f, a) == &"strength" else 0


## Wall, 4 pieces: `damage_milli` taken by `t`, cut by a share for each enemy attacking it (up to a cap).
static func wall_guard(sim: CombatSim, t: FighterState, damage_milli: int) -> int:
	if not t.stats.has_cut_armor():
		return damage_milli
	var per := t.stats.cut_rule(&"barbarian_wall_guard", 0)
	if per <= 0:
		return damage_milli
	var me := sim.fighters.find(t)
	var n := 0
	for c in sim.fighters:
		if c != t and c.status == FighterState.Status.ACTION and c.threat_target == me and CombatSim.hostile(c, t):
			n += 1
	return damage_milli * (100 - mini(n * per, t.stats.cut_rule(&"barbarian_wall_guard", 1))) / 100


## Reaver, 4 pieces: a hit on a Bleeding enemy heals `f`. Quake, 4 pieces: a ground Skill (a Special that strikes
## the area round its user) leaves cracked ground that slows, once a cast.
static func after_hit(sim: CombatSim, f: FighterState, t: FighterState, a: ActionData, damage_milli: int) -> void:
	if not f.stats.has_cut_armor() or not CombatSim.hostile(f, t):
		return
	var leech := f.stats.cut_rule(&"barbarian_reaver_leech")
	if leech > 0 and t.status_effect != null and t.status_ticks > 0 and t.status_effect.id == &"bleeding":
		sim.heal(f, damage_milli * leech / 100)
	var seconds := f.stats.cut_rule(&"barbarian_quake_crack")
	if seconds > 0 and a.is_special and a.area_radius > 0 and f.barbarian_crack_serial != f.action_serial:
		f.barbarian_crack_serial = f.action_serial
		sim._spawn_tile(sim.fighters.find(f), f, CRACK, f.pos)
		sim.projectiles[sim.projectiles.size() - 1].ticks_left = seconds * CombatSim.TICKS_PER_SECOND
