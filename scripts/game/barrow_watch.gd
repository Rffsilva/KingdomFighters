class_name BarrowWatch
extends RefCounted
## The Barrowfields' warnings the sim has no event for (polish round 6, 2026-11-11), read from the mechanics' state
## each tick the view sees; the sim is never changed. WorldCues plays the warnings that come as events.
##   Knell:       a grave stirs a beat before its Champion rises (cue_grave_stir).
##   Marrow:      the plume settles on the kind of attack you last used: from now on the same kind is parried (cue_plume_arm).
##   Morwen:      in the Black Veil (and the Hollow Crown) you step out of the light: lost, slowed and hurt (cue_morwen_veil).
## Each check runs once a mechanic tick, so a frozen yard (asleep, a menu, a rollback replay) never repeats a cue.

## A grave stirs this many ticks before it rises (BarrowBoss.GRAVE_TICKS counts down to the rise).
const GRAVE_STIR_TICKS := 90
## The stir's volume, before the distance falloff (WorldCues.falloff).
const GRAVE_STIR_VOLUME := 1.0
const PLUME_ARM_VOLUME := 0.8
## Stepping out of the light warns at this volume, at most once in VEIL_LOST_GAP ticks (an edge walked along is not a drum roll).
const VEIL_LOST_VOLUME := 0.55
const VEIL_LOST_GAP := 120

## Per camp: the mechanic's tick last read.
var _last_tick := {}
var _lit := true
var _veil_quiet := 0


## The cues to play this tick as [{sound, volume, pitch}], for the player `me`.
func step(runner: WorldRunner, sim: CombatSim, me: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if me < 0 or me >= sim.fighters.size():
		return out
	var listener := Vector2i(sim.fighters[me].pos / CombatSim.UNITS_PER_PX)
	for k in runner.camps.size():
		var f = runner.camps[k].field
		if f == null or not (f is BarrowBoss or f is MorwenFight):
			continue
		if int(_last_tick.get(k, -1)) == f.tick:
			continue
		_last_tick[k] = f.tick
		if f is BarrowBoss:
			_field(f, me, listener, out)
		else:
			_veil(f, listener, out)
	return out


func _field(f: BarrowBoss, me: int, listener: Vector2i, out: Array[Dictionary]) -> void:
	match f.id:
		&"knell":
			for g in f.graves:
				if int(g.ticks) == GRAVE_STIR_TICKS:
					out.append({"sound": &"cue_grave_stir", "pitch": 1.0,
						"volume": GRAVE_STIR_VOLUME * WorldCues.falloff(Vector2(Vector2i(g.pos) - listener))})
		&"marrow":
			# BarrowBoss._marrow parries a hit whose kind repeats after more than COMBO_GAP ticks: this is the first such tick.
			if f.kind_ticks.has(me) and f.tick - int(f.kind_ticks[me]) == BarrowBoss.COMBO_GAP + 1:
				out.append({"sound": &"cue_plume_arm", "volume": PLUME_ARM_VOLUME, "pitch": 1.0})


func _veil(f: MorwenFight, listener: Vector2i, out: Array[Dictionary]) -> void:
	if _veil_quiet > 0:
		_veil_quiet -= 1
	if not f.veiled or f.rest > 0:
		_lit = true
		return
	var lit := f.lit(listener)
	if _lit and not lit and _veil_quiet == 0:
		out.append({"sound": &"cue_morwen_veil", "volume": VEIL_LOST_VOLUME, "pitch": 1.0})
		_veil_quiet = VEIL_LOST_GAP
	_lit = lit
