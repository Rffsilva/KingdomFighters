class_name SoundScore
extends RefCounted
## What the game knows of its own score (2026-11-11, data/audio/score.json, written by
## `tools/gen_audio.py --theme` from tools/audio/music_lib.py): the land and the key of every track.
## Three things hang on it:
## - the **tuned Perfect parry**: its ring is a note of the scale of the music playing, a step higher
##   with each Perfect parry of a streak (`tone`);
## - the **stings of a boss's fall** (`sting`: files in audio/theme/, a bar of silence and one toll baked
##   in front of the tune): the family's call on the land's own instrument for a dungeon or Survive boss,
##   the god's theme as far as the braziers have won it for a field boss, and the whole family tune, the
##   land asking and the Kingdom answering, for a god;
## - the **tunes people play in the world** (`camp_tune`, LULLABY): a camp's musician, the Helper's hum.
## View side only: the sim never knows.

const PATH := "res://data/audio/score.json"
const THEME_DIR := "res://audio/theme/"
## The note of the bank's `parry_tone` (MIDI; `parry_tone_hi` is an octave over it): sfx_lib.PARRY_TONE_MIDI.
const TONE_MIDI := 57
const TONE: StringName = &"parry_tone"
const TONE_HIGH: StringName = &"parry_tone_hi"
## A streak climbs one scale step a parry, up to the octave (this many steps), and rings there after.
const TONE_STEPS := 8
## A take is bent at most this many semitones up before the high take takes over.
const TONE_BEND := 6
## The key the ring falls back on with no music, or music the score does not know (D aeolian, the title's).
const DEFAULT_TONIC := 2
const DEFAULT_SCALE: Array[int] = [0, 2, 3, 5, 7, 8, 10]
## The Helper's hum.
const LULLABY: StringName = &"lullaby"
## Braziers a land has (a field boss's sting is the god's theme as far as they are lit).
const OMENS := 4

static var _data := {}
static var _loaded := false


static func data() -> Dictionary:
	if not _loaded:
		_loaded = true
		var text := FileAccess.get_file_as_string(PATH)
		var parsed: Variant = JSON.parse_string(text) if text != "" else null
		_data = parsed if parsed is Dictionary else {}
	return _data


## The land a track belongs to (&"goblin", ... or &"" for the Kingdom's own tracks and unknown ones).
static func land_of(track: StringName) -> StringName:
	var entry: Dictionary = data().get("tracks", {}).get(String(track), {})
	return StringName(String(entry.get("land", "")))


## The lands that have a voice of their own.
static func lands() -> Array[StringName]:
	var out: Array[StringName] = []
	for land: String in data().get("lands", {}):
		out.append(StringName(land))
	return out


## Semitones from TONE_MIDI to the ring of Perfect parry number `streak` (1 the first) in a key: the
## tonic nearest the take's own note, then one step of `scale` up per parry, held at the octave.
static func tone_semitones(tonic: int, scale: Array, streak: int) -> int:
	var base := posmod(tonic - TONE_MIDI + TONE_BEND, 12) - TONE_BEND
	var step := clampi(streak, 1, TONE_STEPS) - 1
	var size := maxi(scale.size(), 1)
	return base + int(scale[step % size]) + 12 * (step / size)


## The ring of Perfect parry number `streak` while `track` plays: {sound, pitch}.
static func tone(track: StringName, streak: int) -> Dictionary:
	var entry: Dictionary = data().get("tracks", {}).get(String(track), {})
	var semis := tone_semitones(int(entry.get("tonic", DEFAULT_TONIC)), entry.get("scale", DEFAULT_SCALE), streak)
	var sound := TONE
	if semis > TONE_BEND:
		sound = TONE_HIGH
		semis -= 12
	return {"sound": sound, "pitch": pow(2.0, semis / 12.0)}


## The sting of a boss's fall in `land`: a god's (`god`), a field boss's with `lit` braziers burning
## after it, or a dungeon or Survive boss's (`lit` 0). &"" when the land has none.
static func sting(land: StringName, god := false, lit := 0) -> StringName:
	if land == &"":
		return &""
	if god:
		return StringName("fall_god_%s" % land)
	if lit > 0:
		return StringName("omen_%s_%d" % [land, mini(lit, OMENS)])
	return StringName("fall_%s" % land)


## The tune a camp's musician plays in `land` (&"" when it has none).
static func camp_tune(land: StringName) -> StringName:
	return StringName("camp_%s" % land) if land != &"" else &""


static func has(file: StringName) -> bool:
	return file != &"" and ResourceLoader.exists(THEME_DIR + String(file) + ".ogg")


## How loud a tune played at `distance` pixels is heard (1 beside it, 0 from `range_px` on).
static func heard(distance: float, range_px: float) -> float:
	return pow(clampf(1.0 - distance / maxf(range_px, 1.0), 0.0, 1.0), 1.5)
