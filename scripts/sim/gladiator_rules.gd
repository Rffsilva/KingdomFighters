class_name GladiatorRules
extends RefCounted
## The rules the Gladiator's Skill trees add (docs/content/skill-tree-capstones-spec.md, "Gladiator"), kept out of
## CombatSim so parallel class work merges cleanly. Integer math only; every number is a field of the action or of
## SimConfig, every state a FighterState `glad_*` variable (StateUtil copies them). All of it is symmetric: any
## fighter's Skill can carry these fields, and a boss is never stunned or moved by them.


## The checksum text of the Gladiator state (only asked for when FighterState.glad_active()).
static func snapshot(_f: FighterState) -> String:
	return "|G"


## After a hit landed (CombatSim._apply_results, before the target's death is checked). `damage_milli` is the hit's own
## damage after defense, `r` its result row, `results` the list this hit may add more hits to.
static func after_hit(sim: CombatSim, f: FighterState, _fi: int, t: FighterState, ti: int, a: ActionData,
		_damage_milli: int, _r: Dictionary, _results: Array[Dictionary]) -> void:
	if not CombatSim.hostile(f, t) or t.health_milli <= 0:
		return
	if a.lift_frames > 0:
		lift(sim, t, ti, a.lift_frames)


## Puts `t` in the air: held like a stun for `frames` (never a boss, nobody already stunned or still immune).
static func lift(sim: CombatSim, t: FighterState, index: int, frames: int) -> bool:
	if BossRules.is_boss(t) or t.stun_immunity_ticks > 0 or sim.is_stunned(t) or t.status == FighterState.Status.KO:
		return false
	sim._interrupt(t, index)
	t.clear_action()
	t.buffered = null
	t.buffer_ticks = 0
	t.status = FighterState.Status.HITSTUN
	t.stunned = true
	t.stun_ticks = frames
	t.poise_milli = 0
	sim.events.append({"type": "status", "target": index, "status": &"stunned"})
	return true
