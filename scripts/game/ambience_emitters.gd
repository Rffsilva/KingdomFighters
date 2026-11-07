class_name AmbienceEmitters
extends RefCounted
## Small sounds from things the scene already draws (2026-11-07): a torch's crackle, the forge's hammer, a frog
## in the reeds, a drip in the crypt. View side only: the sim never knows. Each source has a place (pixels), a
## sound from the bank (`amb_*`), roughly how often it speaks and how loud; `update` returns the cues of a
## step, quieter the farther the source is from the listener and silent beyond `range_px`.

## Sources farther than this many pixels from the listener stay silent.
var range_px := 640.0
## A source is looked at this often (ticks); a sound is never started more than once per look.
const LOOK_EVERY := 6
## The sources: {pos (px, or Vector2.INF for "somewhere near you"), sound, every (ticks), volume, next (tick)}.
var sources: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _init(seed_value := 1) -> void:
	_rng.seed = seed_value


## A source at `pos` that speaks about every `every` ticks (a spread of half that either way).
func add(pos: Vector2, sound: StringName, every: int, volume := 1.0) -> void:
	sources.append({"pos": pos, "sound": sound, "every": every, "volume": volume,
		"next": _rng.randi_range(0, every)})


## A sound with no place: it comes from somewhere near the listener (a drip in a cave).
func add_anywhere(sound: StringName, every: int, volume := 1.0) -> void:
	add(Vector2.INF, sound, every, volume)


func update(listener_px: Vector2, tick: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if tick % LOOK_EVERY != 0:
		return out
	for s in sources:
		if tick < s.next:
			continue
		var share := 1.0
		if s.pos.is_finite():
			var d: float = s.pos.distance_to(listener_px)
			if d > range_px:
				# Out of earshot: the clock keeps running, nothing plays.
				s.next = tick + _gap(s.every)
				continue
			share = pow(1.0 - d / range_px, 1.5)
		s.next = tick + _gap(s.every)
		if share > 0.02:
			out.append({"sound": s.sound, "volume": s.volume * share, "pitch": _rng.randf_range(0.92, 1.08)})
	return out


func _gap(every: int) -> int:
	return maxi(1, int(every * _rng.randf_range(0.5, 1.5)))


## Plays the cues of `update` (one call from a scene's physics step).
func play(listener_px: Vector2, tick: int) -> void:
	for cue in update(listener_px, tick):
		SoundPlayer.sfx(cue.sound, cue.volume, cue.pitch)
