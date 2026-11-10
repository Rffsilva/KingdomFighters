class_name SoundBank
extends RefCounted
## The game's sound effects, read from audio/sfx.bank (rendered by
## tools/gen_audio.py: mono samples, 16-bit since bank version 2 and 8-bit
## before, no imports needed). The sounds
## are chosen by category, see SoundMap.

const PATH := "res://audio/sfx.bank"
const MAGIC := "KFSB"
const HEADER_SIZE := 12

var mix_rate := 22050
var _streams := {}
var _takes := {}


## Reads a bank file. A missing or broken one gives an empty bank (the game
## then plays in silence rather than failing).
static func load_file(path := PATH) -> SoundBank:
	var bank := SoundBank.new()
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return bank
	var bytes := file.get_buffer(file.get_length())
	if bytes.size() < HEADER_SIZE or bytes.slice(0, 4).get_string_from_ascii() != MAGIC:
		return bank
	var version := bytes.decode_u16(4)
	bank.mix_rate = bytes.decode_u32(6)
	var count := bytes.decode_u16(10)
	var entries := []
	var at := HEADER_SIZE
	for i in count:
		var name_size := bytes.decode_u8(at)
		var sound_name := bytes.slice(at + 1, at + 1 + name_size).get_string_from_ascii()
		at += 1 + name_size
		entries.append([sound_name, bytes.decode_u32(at), bytes.decode_u32(at + 4)])
		at += 8
	for entry in entries:
		var stream := AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS if version >= 2 else AudioStreamWAV.FORMAT_8_BITS
		stream.mix_rate = bank.mix_rate
		stream.stereo = false
		stream.data = bytes.slice(at + entry[1], at + entry[1] + entry[2])
		bank._streams[StringName(entry[0])] = stream
	return bank


func has(sound_name: StringName) -> bool:
	return _streams.has(sound_name)


## How many takes a sound has: itself plus every `<name>_2`, `<name>_3`... in the bank (the impacts heard
## most are rendered several times, tools/audio/sfx_lib.py TAKES).
func takes(sound_name: StringName) -> int:
	if _takes.has(sound_name):
		return _takes[sound_name]
	var n := 1
	while _streams.has(take_name(sound_name, n + 1)):
		n += 1
	_takes[sound_name] = n
	return n


## The name of take `take` of a sound (take 1 is the sound itself).
static func take_name(sound_name: StringName, take: int) -> StringName:
	return sound_name if take <= 1 else StringName("%s_%d" % [sound_name, take])


func stream(sound_name: StringName) -> AudioStreamWAV:
	return _streams.get(sound_name)


func names() -> Array:
	var out := _streams.keys()
	out.sort()
	return out


func length_seconds(sound_name: StringName) -> float:
	var s: AudioStreamWAV = _streams.get(sound_name)
	return s.get_length() if s else 0.0
