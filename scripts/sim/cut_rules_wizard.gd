class_name CutRulesWizard
extends RefCounted
## The Wizard's set bonuses (docs/content/gear-sets-uniques-spec.md, step 4): Fire (+Spell damage, Burning spreads when
## a Burning enemy dies), Frost force (a Barrier for hitting a Slowed or Rooted enemy), Summoner (one more familiar).
## Every number is in tools/data/cuts.json. Integer math, the same for every fighter.


## Fire, 2 pieces: the percent more a Spell (Intelligence school) hit deals.
static func more_percent(sim: CombatSim, f: FighterState, a: ActionData) -> int:
	if not f.stats.has_cut_armor():
		return 0
	var pct := f.stats.cut_rule(&"wizard_fire_spell")
	return pct if pct > 0 and sim.school_stat_of_action(f, a) == &"intelligence" else 0


## Frost force, 4 pieces: a hit on a Slowed or Rooted enemy gives `f` a Barrier of a share of its Health, with a rest.
static func after_hit(sim: CombatSim, f: FighterState, t: FighterState, _a: ActionData) -> void:
	if not f.stats.has_cut_armor() or not CombatSim.hostile(f, t):
		return
	var pct := f.stats.cut_rule(&"wizard_frost_barrier", 0)
	if pct <= 0 or t.status_effect == null or t.status_ticks <= 0:
		return
	if not (t.status_effect.rooted or t.status_effect.id == &"slowed"):
		return
	if sim.tick - f.wizard_barrier_at < f.stats.cut_rule(&"wizard_frost_barrier", 1) * CombatSim.TICKS_PER_SECOND:
		return
	f.wizard_barrier_at = sim.tick
	f.barrier_milli += f.max_health() * 10 * pct


## Fire, 4 pieces: a Burning enemy that dies sets the enemies near it Burning (when an enemy of it wears the bonus).
static func on_ko(sim: CombatSim, t: FighterState) -> void:
	if t.status_effect == null or t.status_ticks <= 0 or t.status_effect.id != &"burning":
		return
	var reach := 0
	for c in sim.fighters:
		if c != t and c.health_milli > 0 and CombatSim.hostile(c, t) and c.stats.has_cut_armor():
			reach = maxi(reach, c.stats.cut_rule(&"wizard_fire_spread"))
	if reach <= 0:
		return
	reach *= CombatSim.UNITS_PER_PX
	for e in sim.fighters:
		if e == t or e.health_milli <= 0 or e.lies_dead() or e.status == FighterState.Status.KO or e.stats.team != t.stats.team:
			continue
		var d := e.pos - t.pos
		if d.x * d.x + d.y * d.y <= reach * reach:
			sim.apply_status(e, CombatSim.BURNING)


## Summoner, 4 pieces: the familiars `f` may keep out on top of the usual number.
static func extra_familiars(f: FighterState) -> int:
	return f.stats.cut_rule(&"wizard_summoner_extra") if f.stats.has_cut_armor() else 0
