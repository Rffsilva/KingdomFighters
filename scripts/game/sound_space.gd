class_name SoundSpace
extends RefCounted
## The space of each place (2026-11-10): what a sound does after it is made, in a crypt, a cavern, on a
## mountain side or an open moor. The web build plays samples, which bus effects (a reverb) do not
## touch, so the space is made of two things that work everywhere:
## - echoes: the same sound again, later and quieter (a space's `taps`, each [milliseconds, dB]);
## - a tail: a baked wash of the room under the sound (audio/space/<space>_low.ogg under blows,
##   <space>_ring.ogg under steel; rendered by tools/audio/space.py).
## Every number is data (data/audio/spaces.json): the spaces, which bed or region has which, and how
## much each family of sounds excites a room (`carry`, by the start of the sound's name). SoundPlayer
## asks `plan` for every sound it plays and does what it says. View side only, like all sound.

const PATH := "res://data/audio/spaces.json"
const TAIL_DIR := "res://audio/space/"
## A sound quieter than this (after its carry) wakes no echo and no tail.
const MIN_VOLUME := 0.2

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
		_data = parsed if parsed is Dictionary else {"spaces": {}, "carry": {}, "ring": [], "beds": {}, "regions": {}}
	return _data


static func names() -> Array:
	return data().spaces.keys()


## The space an ambience bed's place has (&"" for none: the menus and the training grounds are dry).
static func for_bed(bed: StringName) -> StringName:
	return StringName(data().beds.get(String(bed), ""))


## The space of an open world region: a god's arena is a hall, a land has its own (or open ground).
static func for_region(region_id: StringName, is_arena: bool) -> StringName:
	var d := data()
	if is_arena:
		return StringName(d.get("arena", ""))
	return StringName(d.regions.get(String(region_id), d.get("open", "")))


## Open ground with nothing near (a Survivor run's field).
static func open() -> StringName:
	return StringName(data().get("open", ""))


## How much a sound excites a room: the longest start of its name in `carry` decides (0: not at all).
static func carry_of(sound: StringName) -> float:
	var text := String(sound)
	var best := ""
	var carry: Dictionary = data().carry
	for prefix: String in carry:
		if text.begins_with(prefix) and prefix.length() > best.length():
			best = prefix
	return float(carry[best]) if best != "" else 0.0


## Whether a sound's tail is the ringing one (steel) and not the room's body.
static func rings(sound: StringName) -> bool:
	var text := String(sound)
	for prefix: String in data().ring:
		if text.begins_with(prefix):
			return true
	return false


## The name of the tail a sound gets in a space (a file in audio/space/), &"" when the space has none.
static func tail_of(space: StringName, sound: StringName) -> StringName:
	var sp: Dictionary = data().spaces.get(String(space), {})
	if sp.get("tail") == null:
		return &""
	return StringName("%s_%s" % [space, "ring" if rings(sound) else "low"])


## What a sound played at `volume` does in `space`: `echoes` (each [milliseconds later, volume]) and
## the `tail` to play under it at `tail_volume` (&"" for none). Empty when the sound does not carry.
static func plan(space: StringName, sound: StringName, volume: float) -> Dictionary:
	var out := {"echoes": [], "tail": &"", "tail_volume": 0.0}
	var d := data()
	if not d.spaces.has(String(space)):
		return out
	var level := volume * carry_of(sound)
	if level < MIN_VOLUME:
		return out
	var sp: Dictionary = d.spaces[String(space)]
	for tap: Array in sp.get("taps", []):
		out.echoes.append([int(tap[0]), level * db_to_linear(float(tap[1]))])
	var tail := tail_of(space, sound)
	if tail != &"":
		var db := float(sp.tail["ring_db" if rings(sound) else "low_db"])
		out.tail = tail
		# The tail files sit at tail_rms_db; a typical blow in the bank at source_ref_db.
		out.tail_volume = level * db_to_linear(db + float(d.get("source_ref_db", -13.0)) - float(d.get("tail_rms_db", -22.0)))
	return out
