class_name SoundPlayer
extends Node
## Plays the game's sound effects and music, loaded as the GameSound
## autoload. Everything is optional: with no bank, no music files or no audio
## device the game just stays silent.
## - Sound effects come from the SoundBank, through a pool of players on the
##   SFX bus (a hit and a swing can overlap; the same sound twice in a few
##   milliseconds plays once).
## - Music is one looping track at a time on the Music bus, crossfaded when
##   it changes; asking for the track already playing does nothing, so a
##   track carries across scenes.
## - Volumes (Music, SFX) are saved to user://audio.cfg.
## - Browsers keep audio locked until the player touches the page: music
##   asked for before the first key, click or tap waits for it.
## - Every button and slider in the game gets menu sounds (a blip on focus,
##   a chime on press), connected as it enters the tree.

const SAVE_PATH := "user://audio.cfg"
const POOL_SIZE := 24
const MUSIC_DIR := "res://audio/music/"
## The music tracks (files in audio/music/) and where each one plays.
const TRACKS := {
	&"title": "Title: the main menu, Kingdom and Versus select",
	&"courtyard": "Courtyard: the castle, solo and online",
	&"hall": "Hall: the throne room, slower and barer than the courtyard's tune",
	&"battle": "Battle: Versus, Online Versus and the Duel Pit",
	&"training": "Training: the Training Room and the Tutorial",
	&"arena": "Survive: the Survive field",
	&"siege": "Siege: defend the castle's gate (the Marshal's battles)",
	&"boss": "Boss: a dungeon's boss room",
	&"crypt": "Crypt: a run in the Crypt",
	&"graveyard": "Graveyard: a run in the Graveyard",
	&"warcamp": "Warcamp: a run in the Warcamp",
	&"scrapmoor": "Scrapmoor: the Open World's goblin lands",
	&"troll_caverns": "Troll Caverns: a run in the Troll Caverns",
	&"ember_forge": "Ember Forge: a run in the Ember Forge",
	&"dragons_roost": "Dragon's Roost: a run in the Dragon's Roost",
	&"boss_choir": "The Hollow Choir (Barrowfields)",
	&"boss_knell": "Knell (Barrowfields)",
	&"boss_marrow": "Sir Marrow-and-Wren (Barrowfields)",
	&"boss_cartographer": "The Bone Cartographer (Barrowfields)",
	&"ember_cinderwick": "Cinderwick (Ember Marches)",
	&"ember_brimstone": "Lady Brimstone (Ember Marches)",
	&"ember_magistrate": "The Ashen Magistrate (Ember Marches)",
	&"ember_axel": "Forgeborn Axel (Ember Marches)",
	&"boss_brakka": "Brakka Skullbanner (Bloodfields)",
	&"boss_urzha": "Urzha Warchanter (Bloodfields)",
	&"boss_gorrek": "Gorrek Cleaver-Twin (Bloodfields)",
	&"boss_hakka": "Bloodrage Hakka (Bloodfields)",
	&"boss_snaggle": "Snaggle the Pit Queen (Scrapmoor)",
	&"boss_fenwick": "Old Fenwick Trapwright (Scrapmoor)",
	&"boss_gutrot": "Gutrot the Cart Baron (Scrapmoor)",
	&"boss_mazka": "Mazka Flamecaller (Scrapmoor)",
	&"boss_skrabba": "Skrabba, goblin god of the hoard",
	&"boss_morwen": "Morwen, the Hollow Queen",
	&"ember_zulvahar": "Zul'Vahar, the Ember Crown",
	&"boss_skaldrake": "Skaldrake (Cinder Spine)",
	&"boss_emberquill": "Emberquill (Cinder Spine)",
	&"boss_ossuun": "Wyrm-Priest Ossuun (Cinder Spine)",
	&"boss_vael": "Glacial Vael (Cinder Spine)",
	&"boss_aurelion": "The Sky Roost (Aurelion asleep)",
	&"boss_aurelion_1": "Aurelion I: the dive",
	&"boss_aurelion_2": "Aurelion II: the storm",
	&"boss_aurelion_3": "Aurelion III: the wing",
	&"boss_aurelion_4": "Aurelion IV: brood and beam",
	&"boss_aurelion_5": "Aurelion V: the last sky",
	&"gorthak_1": "Gor'Thak I: the shield wall",
	&"gorthak_2": "Gor'Thak II: the pikes",
	&"gorthak_3": "Gor'Thak III: the siege",
	&"gorthak_4": "Gor'Thak IV: the wolves",
	&"gorthak_5": "Gor'Thak V: the Maw opens",
	&"boss_mossback": "Mossback (Deepmoss)",
	&"boss_boulderchin": "Boulderchin (Deepmoss)",
	&"boss_greasetooth": "Old Greasetooth (Deepmoss)",
	&"boss_stalagmaw": "Stalagmaw (Deepmoss)",
	&"ulgrim_1": "Ulgrim I: the Heave",
	&"ulgrim_2": "Ulgrim II: the walls close",
	&"ulgrim_3": "Ulgrim III: the slope",
	&"ulgrim_4": "Ulgrim IV: the four quarters",
	&"ulgrim_5": "Ulgrim V: the Mountain stands",
	&"boss_goblin_warlord": "Gruk Crown-of-Nails (Crypt)",
	&"boss_goblin_hexmaster": "Zhog the Hexmaster (Crypt)",
	&"boss_goblin_bomb_king": "Boom the Bomb King (Crypt)",
	&"boss_skeleton_bone_king": "The Bone King (Graveyard)",
	&"boss_skeleton_lich": "The Lich (Graveyard)",
	&"boss_skeleton_grave_knight": "The Grave Knight (Graveyard)",
	&"boss_orc_warchief": "Throk Bloodaxe (Warcamp)",
	&"boss_orc_bonecaller": "Grasha the Bonecaller (Warcamp)",
	&"boss_orc_siegebreaker": "Dukar Ironjaw (Warcamp)",
	&"boss_troll_mountain": "Mogrash the Mountain (Troll Caverns)",
	&"boss_troll_bog": "Murkgut the Bog Troll (Troll Caverns)",
	&"boss_troll_frost": "Frostgrim the Ice Troll (Troll Caverns)",
	&"boss_demon_forgelord": "Azrakul the Forgelord (Ember Forge)",
	&"boss_demon_ashwitch": "Vexara the Ashen Witch (Ember Forge)",
	&"boss_demon_pitwarden": "Malphas the Pit Warden (Ember Forge)",
	&"boss_dragonkin_wyrm": "The Elder Wyrm (Dragon's Roost)",
	&"boss_dragonkin_ember": "Skarn the Ember Drake (Dragon's Roost)",
	&"boss_dragonkin_frost": "Nyssara the Frost Wyrm (Dragon's Roost)",
}
## Adaptive music (2026-11-10): an area track with a fight stem (`<track>_fight.ogg`, exactly as long as
## the track: only its war drums and driving bass, tools/audio/music_lib.py `stems`) plays calm, with the
## stem silent under it in step; while a fight is on (`fighting`, told by the view each step blows land
## or a monster swings near the player) the stem comes in over FIGHT_IN seconds, and FIGHT_HOLD seconds
## after the last sign of the fight it leaves over FIGHT_OUT.
const FIGHT_SUFFIX := "_fight"
const FIGHT_IN := 0.7
const FIGHT_OUT := 5.0
const FIGHT_HOLD := 6.0
## The dip: under a boss's long wind-up the music and the ambience step back by DIP_DB (down over DIP_IN
## seconds, back over DIP_OUT once the blow is out), so the blow lands in a pocket of quiet.
const DIP_DB := -6.0
const DIP_IN := 0.12
const DIP_OUT := 0.7
const AMBIENCE_DIR := "res://audio/ambience/"
## The ambience beds (files in audio/ambience/, 24 second loops): one per place.
const BEDS: Array[StringName] = [&"courtyard", &"crypt", &"graveyard", &"warcamp", &"troll_caverns", &"ember_forge",
	&"dragons_roost", &"scrapmoor", &"scrapmoor_rain", &"siege"]
## Tracks of the places with no ambience bed: leaving a place for one of them fades the bed out.
const NO_AMBIENCE_TRACKS: Array[StringName] = [&"title", &"battle", &"training"]
const MUSIC_BUS := &"Music"
const AMBIENCE_BUS := &"Ambience"
const SFX_BUS := &"SFX"
## Music's own level relative to its volume setting, so it sits well under the
## effects at equal settings (2026-11-07: players got a jump scare from the
## menu music; Ricardo found even 5% of the old scale "medium low").
const MUSIC_TRIM_DB := -10.0
## The beds are rendered at about -30 dB; this puts them a little under the music at the default
## sliders (ambience is felt, not listened to).
const AMBIENCE_TRIM_DB := -12.0
## Sliders follow loudness, not amplitude: the gain is the slider's value to
## this power (2: half the slider is -12 dB, a quarter -24 dB), so the low end
## of a slider is really quiet instead of most of its range being loud.
const VOLUME_CURVE := 2.0
## Defaults: the Master at half and the music at 45% (Ricardo 2026-11-13: "start the volume at 50% master
## but increase the music volume by about 15%"; they were 80% and 30% since 2026-11-07, music on but quiet).
const DEFAULT_MASTER := 0.5
const DEFAULT_MUSIC := 0.45
## The defaults before 2026-11-13: a settings file that still holds them was never touched, and moves
## to the new ones.
const OLD_DEFAULT_MASTER := 0.8
const OLD_DEFAULT_MUSIC := 0.3
const DEFAULT_SFX := 0.9
const DEFAULT_AMBIENCE := 0.6
## Seconds the first track of a session fades in over, so the first menu
## press never starts music at full level.
const FIRST_FADE := 4.0
## The settings file's version: 2 is the loudness curve and the Master slider.
## A file from before keeps its effects level; its music, muted by the old
## default (0%), is moved to the new quiet default. 3 is the Master at half and louder music: a file
## from before that still holds the old defaults takes the new ones.
const SETTINGS_VERSION := 3
const MASTER_BUS := &"Master"
## The space of the place (SoundSpace, 2026-11-10): echoes are played from their own small pool, so a
## busy fight's echoes never take a player from the blows themselves; a sound echoes again only after
## ECHO_REPEAT_MSEC, at most ECHO_QUEUE echoes wait at once, and a tail starts at most every TAIL_MSEC
## (a louder blow may start one sooner). SPACE_TRIM_DB turns the whole space up or down.
const ECHO_POOL := 8
const TAIL_POOL := 4
const ECHO_REPEAT_MSEC := 140
const ECHO_QUEUE := 12
const TAIL_MSEC := 160
const SPACE_TRIM_DB := 0.0
## A boss's fall (2026-11-11): the music is cut over FALL_CUT seconds and a sting plays (SoundScore.sting:
## its file opens on a bar of silence and one toll); the music asked for meanwhile waits and comes back
## over FALL_RETURN seconds, FALL_OVERLAP_MSEC before the sting's hall has died away.
const FALL_CUT := 0.08
const FALL_RETURN := 3.5
const FALL_OVERLAP_MSEC := 1200
## The Perfect parry's tuned ring: the sounds `parry_ring_<streak>` are not in the bank, `play` turns
## them into the bank's tone at the pitch SoundScore.tone gives for the music playing.
const RING_PREFIX := "parry_ring_"
## A tune somebody plays in the world (a camp's musician, the Helper's hum): it stops over TUNE_CUT
## seconds when its player stops (or the scene stops asking for it for TUNE_WATCH_MSEC).
const TUNE_CUT := 0.1
const TUNE_WATCH_MSEC := 400
const TUNE_TRIM_DB := 0.0
## Most semitones a run of coin pickups climbs.
const COIN_STREAK_MAX := 12
## The same sound isn't started twice within this many milliseconds.
const REPEAT_MSEC := 30
## At most this many delayed sounds wait at once (a crowd's layers).
const DELAYED_QUEUE := 48
## A button doesn't blip for a focus in the frames right after it appeared
## (a menu opening on its first button).
const NEW_NODE_FRAMES := 4
## Menu sounds stay calm (2026-11-12, Proposed): a `ui_move` never follows another within this many
## milliseconds, so a held direction or a menu that rebuilds never rattles.
const MOVE_GAP_MSEC := 70
## A slider's tick has its own, shorter gap.
const SLIDER_GAP_MSEC := 50
## No `ui_move` in the frame of a press (`ui_select`, `ui_back`, `ui_open`, `ui_close`, `ui_tab`) or this
## many frames after it: the press wins, the focus a rebuilt menu grabs is not a step.
const PRESS_QUIET_FRAMES := 6
## The sounds that are a press.
const PRESS_SOUNDS: Array[StringName] = [&"ui_select", &"ui_back", &"ui_open", &"ui_close", &"ui_tab"]
## A `ui_back` is dropped when a window closed this many frames before it (one sound for one press).
const CLOSE_QUIET_FRAMES := 1

var bank: SoundBank
var master_volume := DEFAULT_MASTER
var music_volume := DEFAULT_MUSIC
var sfx_volume := DEFAULT_SFX
var ambience_volume := DEFAULT_AMBIENCE
var current_music := &""
var current_ambience := &""
## The space sounds are heard in now (a name in data/audio/spaces.json, &"" for dry): it follows the
## ambience bed's place unless a scene names it (`space`).
var current_space := &""
## Whether sound may start: always on desktop, in a browser once the player
## has pressed anything.
var unlocked := false

var _players: Array[AudioStreamPlayer] = []
var _next_player := 0
var _last_start := {}
## Sound -> the take played last (pick_take never repeats it).
var _last_take := {}
## Rate limits of the menu sounds (`ui_allowed`).
var _window_frame := -1000
var _last_move_msec := -100000
var _last_slider_msec := -100000
var _press_frame := -100000
var _close_frame := -100000
var _music: AudioStreamPlayer
var _fading: AudioStreamPlayer
var _wanted_music := &""
## The fight stem of the track playing (silent when it has none) and the one fading out with the old track.
var _stem: AudioStreamPlayer
var _stem_fading: AudioStreamPlayer
## How much of the stem sounds now (0 calm .. 1 fight), and when the fight was last seen (msec).
var fight_mix := 0.0
var _fight_seen := -1000000
## The dip now (dB, 0 none) and when it ends (msec).
var dip_db := 0.0
var _dip_until := 0
var _tween: Tween
var _bed: AudioStreamPlayer
var _bed_fading: AudioStreamPlayer
var _wanted_bed := &""
var _bed_tween: Tween
## The sting of a boss's fall, when it gives way to the music again (msec, 0: none) and the track waiting.
var _sting: AudioStreamPlayer
var _fall_until := 0
var _after_fall := &""
## The tune played in the world now (&"" none), its player and when a scene last asked for it.
var current_tune := &""
var _tune: AudioStreamPlayer
var _tune_seen := 0
var _tune_tween: Tween
var _echo_players: Array[AudioStreamPlayer] = []
var _tail_players: Array[AudioStreamPlayer] = []
## Echoes waiting: each {at (msec), stream, volume, pitch}.
var _echoes: Array[Dictionary] = []
var _last_echo := {}
## Sounds waiting for their delay (each {at (msec), sound, volume, pitch, from_ms}).
var _delayed: Array[Dictionary] = []
var _last_tail := -1000
var _last_tail_volume := 0.0
var _tails := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ContentPacks.the().pack_loaded.connect(_on_pack_loaded)
	bank = SoundBank.load_file()
	_make_bus(MUSIC_BUS)
	_make_bus(SFX_BUS)
	_make_bus(AMBIENCE_BUS)
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = SFX_BUS
		add_child(p)
		_players.append(p)
	for i in ECHO_POOL + TAIL_POOL:
		var p := AudioStreamPlayer.new()
		p.bus = SFX_BUS
		add_child(p)
		(_echo_players if i < ECHO_POOL else _tail_players).append(p)
	_music = _music_player()
	_fading = _music_player()
	_stem = _music_player()
	_stem_fading = _music_player()
	_sting = _music_player()
	_tune = _tune_player()
	_bed = _bed_player()
	_bed_fading = _bed_player()
	_load_settings()
	_apply_volumes()
	get_tree().node_added.connect(_on_node_added)
	if _needs_no_unlock():
		unlocked = true


## Only a browser keeps sound locked until the player touches the page. On
## desktop (and in tests and tools, which have nothing to hear) the music
## starts with the menu, before any press.
static func _needs_no_unlock() -> bool:
	return not OS.has_feature("web")


## The GameSound node, or null when the game runs without it (a test).
static func instance() -> SoundPlayer:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("GameSound") as SoundPlayer if tree else null


## `delay_ms` starts it that much later (shorter than a tick: the layers of a blow are staggered), `from_ms`
## starts it that far into the sound (a Super's inhale that must end where the blow begins).
static func sfx(sound: StringName, volume := 1.0, pitch := 1.0, delay_ms := 0, from_ms := 0) -> void:
	var p := instance()
	if p:
		p.play(sound, volume, pitch, delay_ms, from_ms)


## A shop or NPC window opened (the Armory, the Blacksmith, the Gatekeeper, the Helper, ...): its sound.
## Called by the window's `open`; small popups, confirm dialogs and pickers do not call it.
static func window_opened() -> void:
	var p := instance()
	if p:
		p.mark_window(Engine.get_process_frames())
	sfx(&"ui_open")


## A window closed: `ui_close`, and the `ui_back` of the same press is dropped (one sound a press).
static func window_closed() -> void:
	var p := instance()
	if p:
		p.mark_closed(Engine.get_process_frames())
	sfx(&"ui_close")


func mark_closed(frame: int) -> void:
	_close_frame = frame
	_window_frame = frame


## A window opened or closed in this frame: the button that did it stays silent (`_select`).
func mark_window(frame: int) -> void:
	_window_frame = frame


## A button's press, played at the end of its frame so that a button that opens or closes a window
## makes the window's sound alone (one sound a press).
func _select(frame: int) -> void:
	if frame != _window_frame:
		play(&"ui_select")


## Whether a menu sound may start now (`now` in ms, `frame` the process frame), and it notes it when it does:
## `ui_move` at most every `MOVE_GAP_MSEC` and never in or just after a press's frames, `ui_slider` at most
## every `SLIDER_GAP_MSEC`, `ui_back` not in the frame a window closed. Any other sound is always allowed.
func ui_allowed(sound: StringName, now: int, frame: int) -> bool:
	if sound == &"ui_move":
		if now - _last_move_msec < MOVE_GAP_MSEC or frame - _press_frame <= PRESS_QUIET_FRAMES:
			return false
		_last_move_msec = now
	elif sound == &"ui_slider":
		if now - _last_slider_msec < SLIDER_GAP_MSEC:
			return false
		_last_slider_msec = now
	elif sound in PRESS_SOUNDS:
		if sound == &"ui_back" and frame - _close_frame <= CLOSE_QUIET_FRAMES:
			return false
		_press_frame = frame
	return true


## The coin sound of picking gold up. In a run of coins taken one after the
## other, `streak` (0 for the first) lifts each a semitone, up to an octave.
static func coin(streak := 0) -> void:
	sfx(&"gold_pickup", 0.8, pow(2.0, mini(streak, COIN_STREAK_MAX) / 12.0))


## Starts a music track (a file in audio/music/) unless it's already playing.
## A dungeon or Survive boss's own theme (boss_<unit id>), or the shared
## boss track when it has none.
static func boss_track(unit_id: StringName) -> StringName:
	var track := StringName("boss_" + String(unit_id))
	return track if track in TRACKS else &"boss"


## A fight is on right now (the view calls it every step it sees one): the track's fight stem comes in.
static func fighting() -> void:
	var p := instance()
	if p:
		p._fight_seen = Time.get_ticks_msec()


## The music steps back for `seconds` (a boss winds up a heavy blow).
static func dip(seconds: float) -> void:
	var p := instance()
	if p:
		p._dip_until = maxi(p._dip_until, Time.get_ticks_msec() + int(seconds * 1000.0))


## The dip after `delta` seconds, moving toward DIP_DB while it is `on` and back to 0 after.
static func next_dip(db: float, on: bool, delta: float) -> float:
	return clampf(db + DIP_DB * delta / (DIP_IN if on else -DIP_OUT), DIP_DB, 0.0)


## Whether a track has a fight stem.
static func has_stem(track: StringName) -> bool:
	return ResourceLoader.exists(MUSIC_DIR + String(track) + FIGHT_SUFFIX + ".ogg")


## The stem's share after `delta` seconds: up fast while the fight is on, down slowly once it is over.
static func next_fight_mix(mix: float, on: bool, delta: float) -> float:
	return clampf(mix + delta / (FIGHT_IN if on else -FIGHT_OUT), 0.0, 1.0)


func _process(delta: float) -> void:
	var now := Time.get_ticks_msec()
	_play_delayed(now)
	_play_echoes(now)
	if _fall_until > 0 and now >= _fall_until:
		_end_fall()
	if current_tune != &"" and tune_dropped(now, _tune_seen):
		play_tune(&"", 0.0)
	var dipped := next_dip(dip_db, Time.get_ticks_msec() < _dip_until, delta)
	if dipped != dip_db:
		dip_db = dipped
		_apply_volumes()
	if _stem == null or not _stem.playing:
		fight_mix = 0.0
		return
	var on := Time.get_ticks_msec() - _fight_seen < int(FIGHT_HOLD * 1000.0)
	fight_mix = next_fight_mix(fight_mix, on, delta)
	_stem.volume_db = linear_to_db(maxf(fight_mix, 0.001))


## The track playing now (&"" none, or no sound node).
static func playing() -> StringName:
	var p := instance()
	return p.current_music if p else &""


static func music(track: StringName) -> void:
	var p := instance()
	if p:
		p.play_music(track)


## The ambience bed for a place: its own (a region's id) or its theme's, when the file exists.
static func bed_for(place: StringName, theme := &"") -> StringName:
	for name in [place, theme]:
		if name in BEDS:
			return name
	return &""


## Starts an ambience bed (a loop in audio/ambience/) on the Ambience bus, crossfaded; &"" fades it out.
static func ambience(bed: StringName) -> void:
	var p := instance()
	if p:
		p.play_ambience(bed)


func _input(event: InputEvent) -> void:
	# Backing out of a menu has its own sound (a lower knock than a press).
	if unlocked and event.is_action_pressed("ui_cancel") and not event.is_echo():
		sfx(&"ui_back")
	if unlocked:
		return
	var pressed: bool = (event is InputEventKey and event.pressed) \
		or (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventScreenTouch and event.pressed) \
		or (event is InputEventJoypadButton and event.pressed)
	if pressed:
		unlocked = true
		if _wanted_music != &"":
			var track := _wanted_music
			_wanted_music = &""
			play_music(track)
		if _wanted_bed != &"":
			var bed := _wanted_bed
			_wanted_bed = &""
			play_ambience(bed)


## Which take of a sound with `count` takes plays next: any but the `last` one played (0: none yet),
## chosen by `roll` (a random number).
static func pick_take(count: int, last: int, roll: int) -> int:
	if count <= 1:
		return 1
	if last < 1 or last > count:
		return 1 + absi(roll) % count
	var take := 1 + absi(roll) % (count - 1)
	return take if take < last else take + 1


func play(sound: StringName, volume := 1.0, pitch := 1.0, delay_ms := 0, from_ms := 0) -> void:
	if delay_ms > 0:
		if _delayed.size() < DELAYED_QUEUE:
			_delayed.append({"at": Time.get_ticks_msec() + delay_ms, "sound": sound, "volume": volume, "pitch": pitch,
				"from_ms": from_ms})
		return
	if not ui_allowed(sound, Time.get_ticks_msec(), Engine.get_process_frames()):
		return
	# The Perfect parry's ring is played in the key of the music playing.
	var cue := tuned(sound, pitch, current_music)
	sound = cue.sound
	pitch = cue.pitch
	if bank == null or not bank.has(sound) or volume <= 0.01:
		return
	var now := Time.get_ticks_msec()
	if now - _last_start.get(sound, -1000) < REPEAT_MSEC:
		return
	_last_start[sound] = now
	# A sound with several takes plays a different one each time.
	var takes := bank.takes(sound)
	var take := 1
	if takes > 1:
		take = pick_take(takes, _last_take.get(sound, 0), randi())
		_last_take[sound] = take
	var p := _free_player()
	p.stream = bank.stream(SoundBank.take_name(sound, take))
	p.volume_db = linear_to_db(volume)
	p.pitch_scale = pitch
	p.play(from_ms / 1000.0)
	_excite(sound, p.stream, volume, pitch, now)


## Names the space sounds are heard in (a scene whose place differs from its ambience bed's: the open
## world, a Survivor run). &"" is dry.
static func space(name: StringName) -> void:
	var p := instance()
	if p:
		p.current_space = name


## Which of the echoes waiting are due at `now` (indexes into `queue`, each entry has `at` in msec).
static func due_echoes(queue: Array[Dictionary], now: int) -> Array[int]:
	var out: Array[int] = []
	for i in queue.size():
		if int(queue[i].at) <= now:
			out.append(i)
	return out


## Whether a tail may start: none started within TAIL_MSEC, or this blow is clearly louder than that one.
static func tail_allowed(now: int, last: int, volume: float, last_volume: float) -> bool:
	return now - last >= TAIL_MSEC or volume > last_volume * 1.5


## The space answers a sound: its echoes are queued and its tail starts (SoundSpace.plan).
func _excite(sound: StringName, stream: AudioStream, volume: float, pitch: float, now: int) -> void:
	if current_space == &"":
		return
	var plan := SoundSpace.plan(current_space, sound, volume)
	var trim := db_to_linear(SPACE_TRIM_DB)
	if not plan.echoes.is_empty() and now - _last_echo.get(sound, -1000) >= ECHO_REPEAT_MSEC:
		_last_echo[sound] = now
		for echo: Array in plan.echoes:
			if _echoes.size() >= ECHO_QUEUE:
				break
			_echoes.append({"at": now + int(echo[0]), "stream": stream, "volume": float(echo[1]) * trim, "pitch": pitch})
	if plan.tail != &"" and tail_allowed(now, _last_tail, plan.tail_volume, _last_tail_volume):
		var tail := _tail_stream(plan.tail)
		if tail != null:
			_last_tail = now
			_last_tail_volume = plan.tail_volume
			_start(_tail_players, tail, plan.tail_volume * trim, 1.0)


func _play_delayed(now: int) -> void:
	if _delayed.is_empty():
		return
	var due := due_echoes(_delayed, now)
	var ready: Array[Dictionary] = []
	for i in due:
		ready.append(_delayed[i])
	due.reverse()
	for i in due:
		_delayed.remove_at(i)
	for d in ready:
		play(d.sound, d.volume, d.pitch, 0, d.from_ms)


func _play_echoes(now: int) -> void:
	if _echoes.is_empty():
		return
	var due := due_echoes(_echoes, now)
	due.reverse()
	for i in due:
		var e := _echoes[i]
		_echoes.remove_at(i)
		_start(_echo_players, e.stream, e.volume, e.pitch)


## Plays on the first free player of a pool (or the first one, when all are busy).
func _start(pool: Array[AudioStreamPlayer], stream: AudioStream, volume: float, pitch: float) -> void:
	if volume <= 0.01:
		return
	var p := pool[0]
	for q in pool:
		if not q.playing:
			p = q
			break
	p.stream = stream
	p.volume_db = linear_to_db(volume)
	p.pitch_scale = pitch
	p.play()


func _tail_stream(tail: StringName) -> AudioStream:
	if not _tails.has(tail):
		var path := SoundSpace.TAIL_DIR + String(tail) + ".ogg"
		_tails[tail] = load(path) if ResourceLoader.exists(path) else null
	return _tails[tail]


## The track asked for while its content pack was still on the way (ContentPacks): it starts on `pack_loaded`.
var _pending_pack_track: StringName = &""


var _pending_pack_bed: StringName = &""


func _on_pack_loaded(_id: StringName) -> void:
	var bed := _pending_pack_bed
	if bed != &"" and bed == current_ambience and _bed != null and not _bed.playing \
			and ResourceLoader.exists(AMBIENCE_DIR + String(bed) + ".ogg"):
		_pending_pack_bed = &""
		play_ambience(bed, 1.0)
	var track := _pending_pack_track
	if track == &"" or track != current_music or _music == null or _music.playing:
		return
	if ResourceLoader.exists(MUSIC_DIR + String(track) + ".ogg"):
		_pending_pack_track = &""
		play_music(track, 1.0)


func play_music(track: StringName, fade := 0.5) -> void:
	if _music == null:
		return
	# The menus and the training grounds have no place of their own: no ambience.
	if track in NO_AMBIENCE_TRACKS:
		current_space = &""
		if current_ambience != &"":
			stop_ambience()
	if falling():
		# A boss just fell: the sting plays alone, this track comes in after it.
		_after_fall = track
		return
	if track == current_music and (_music.playing or not unlocked):
		return
	if not unlocked:
		_wanted_music = track
		current_music = track
		return
	var path := MUSIC_DIR + String(track) + ".ogg"
	var stream := load(path) as AudioStreamOggVorbis if ResourceLoader.exists(path) else null
	current_music = track
	if stream == null:
		stop_music(fade)
		# Its pack has not come yet: the track starts when it lands (music never blocks).
		_pending_pack_track = track if ContentPacks.the().may_exist(path) else &""
		return
	_pending_pack_track = &""
	stream.loop = true
	# The first track of a session comes in slowly.
	if not _music.playing and not _fading.playing:
		fade = maxf(fade, FIRST_FADE)
	# The track playing fades out under the new one.
	if _tween:
		_tween.kill()
	var old := _music
	_music = _fading
	_fading = old
	_music.stream = stream
	_music.volume_db = -60.0
	# The fight stem starts with its track, silent, so the two stay in step; the old track's stem leaves with it.
	var old_stem := _stem
	_stem = _stem_fading
	_stem_fading = old_stem
	_stem.stop()
	fight_mix = 0.0
	var stem := load(path.trim_suffix(".ogg") + FIGHT_SUFFIX + ".ogg") as AudioStreamOggVorbis if has_stem(track) else null
	if stem != null:
		stem.loop = true
		_stem.stream = stem
		_stem.volume_db = -60.0
	_music.play()
	if stem != null:
		_stem.play()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(_music, "volume_db", 0.0, fade)
	if _stem_fading.playing:
		_tween.tween_property(_stem_fading, "volume_db", -60.0, minf(fade, 1.0))
	if _fading.playing:
		_tween.tween_property(_fading, "volume_db", -60.0, fade)
	_tween.chain().tween_callback(func():
		_fading.stop()
		_stem_fading.stop())


## A boss fell: the music stops at once, `sting` (a file in audio/theme/: silence, one toll, a tune)
## plays alone, and the track that was playing, or the one asked for while it plays, comes back after it.
static func fall(sting: StringName) -> void:
	var p := instance()
	if p:
		p.play_fall(sting)


## Whether a boss's sting has the stage (music asked for now waits for it).
func falling() -> bool:
	return _fall_until > 0


func play_fall(sting: StringName) -> void:
	if _music == null or not unlocked or not SoundScore.has(sting):
		return
	var stream := load(SoundScore.THEME_DIR + String(sting) + ".ogg") as AudioStreamOggVorbis
	if stream == null:
		return
	stream.loop = false
	var back := fall_back(_after_fall, current_music, falling())
	stop_music(FALL_CUT)
	_after_fall = back
	_sting.stream = stream
	_sting.volume_db = 0.0
	_sting.play()
	_fall_until = Time.get_ticks_msec() + maxi(int(stream.get_length() * 1000.0) - FALL_OVERLAP_MSEC, 1)


## The track that comes back after a sting: the one asked for while a sting already had the stage
## (`waiting`), else the one that was playing when the boss fell.
static func fall_back(waiting: StringName, was_playing: StringName, already_falling: bool) -> StringName:
	return waiting if already_falling else was_playing


## Whether a tune last asked for at `seen` (msec) has been dropped by its scene.
static func tune_dropped(now: int, seen: int) -> bool:
	return now - seen > TUNE_WATCH_MSEC


## The bank sound and pitch a cue plays as: a Perfect parry's ring (RING_PREFIX and the streak) becomes
## the bank's tone at the note of `track`'s key; anything else is itself.
static func tuned(sound: StringName, pitch: float, track: StringName) -> Dictionary:
	if not String(sound).begins_with(RING_PREFIX):
		return {"sound": sound, "pitch": pitch}
	var ring := SoundScore.tone(track, String(sound).trim_prefix(RING_PREFIX).to_int())
	return {"sound": ring.sound, "pitch": pitch * float(ring.pitch)}


func _end_fall() -> void:
	_fall_until = 0
	var track := _after_fall
	_after_fall = &""
	if track != &"":
		play_music(track, FALL_RETURN)


## A tune somebody plays in the world (a file in audio/theme/, looping), heard at `volume` (0..1, by
## how far its player is). A scene calls it every step while the tune should sound; &"" or 0 stops it,
## and so does not asking any more.
static func tune(name: StringName, volume: float) -> void:
	var p := instance()
	if p:
		p.play_tune(name, volume)


func play_tune(name: StringName, volume: float) -> void:
	if _tune == null:
		return
	if name == &"" or volume <= 0.01 or not unlocked:
		if current_tune != &"":
			current_tune = &""
			if _tune_tween:
				_tune_tween.kill()
			_tune_tween = create_tween()
			_tune_tween.tween_property(_tune, "volume_db", -60.0, TUNE_CUT)
			_tune_tween.tween_callback(_tune.stop)
		return
	_tune_seen = Time.get_ticks_msec()
	if name != current_tune:
		if not SoundScore.has(name):
			return
		var stream := load(SoundScore.THEME_DIR + String(name) + ".ogg") as AudioStreamOggVorbis
		if stream == null:
			return
		stream.loop = true
		if _tune_tween:
			_tune_tween.kill()
		current_tune = name
		_tune.stream = stream
		_tune.play()
	_tune.volume_db = linear_to_db(volume) + TUNE_TRIM_DB


## An ambience bed under the music; asking for the one already playing does nothing.
func play_ambience(bed: StringName, fade := 2.5) -> void:
	if _bed == null:
		return
	if bed == &"" or not bed in BEDS:
		stop_ambience(fade)
		return
	current_space = SoundSpace.for_bed(bed)
	if bed == current_ambience and (_bed.playing or not unlocked):
		return
	current_ambience = bed
	if not unlocked:
		_wanted_bed = bed
		return
	var path := AMBIENCE_DIR + String(bed) + ".ogg"
	var stream := load(path) as AudioStreamOggVorbis if ResourceLoader.exists(path) else null
	if stream == null:
		stop_ambience(fade)
		# Its pack has not come yet: the bed starts when it lands (sound never blocks).
		_pending_pack_bed = bed if ContentPacks.the().may_exist(path) else &""
		return
	_pending_pack_bed = &""
	stream.loop = true
	if _bed_tween:
		_bed_tween.kill()
	var old := _bed
	_bed = _bed_fading
	_bed_fading = old
	_bed.stream = stream
	_bed.volume_db = -60.0
	_bed.play()
	_bed_tween = create_tween().set_parallel(true)
	_bed_tween.tween_property(_bed, "volume_db", 0.0, fade)
	if _bed_fading.playing:
		_bed_tween.tween_property(_bed_fading, "volume_db", -60.0, fade)
		_bed_tween.chain().tween_callback(_bed_fading.stop)


func stop_ambience(fade := 2.0) -> void:
	if _bed == null:
		return
	current_ambience = &""
	current_space = &""
	_wanted_bed = &""
	if _bed_tween:
		_bed_tween.kill()
	_bed_tween = create_tween().set_parallel(true)
	for p in [_bed, _bed_fading]:
		if p.playing:
			_bed_tween.tween_property(p, "volume_db", -60.0, fade)
	_bed_tween.chain().tween_callback(func():
		_bed.stop()
		_bed_fading.stop())


func stop_music(fade := 0.5) -> void:
	if _music == null:
		return
	current_music = &""
	_wanted_music = &""
	_after_fall = &""
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	# The stem goes quiet through its own fade (_process would fight a tween on its volume).
	_fight_seen = -1000000
	for p in [_music, _fading, _stem_fading]:
		if p.playing:
			_tween.tween_property(p, "volume_db", -60.0, fade)
	_tween.chain().tween_callback(func():
		_music.stop()
		_fading.stop()
		_stem.stop()
		_stem_fading.stop())


## Lowers the music for `seconds` (a jingle plays over it).
func duck_music(seconds: float, to_db := -14.0) -> void:
	if _music == null:
		return
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_music, "volume_db", to_db, 0.15)
	_tween.tween_interval(seconds)
	_tween.tween_property(_music, "volume_db", 0.0, 0.8)


func set_master_volume(v: float) -> void:
	master_volume = clampf(v, 0.0, 1.0)
	_apply_volumes()
	_save_settings()


func set_music_volume(v: float) -> void:
	music_volume = clampf(v, 0.0, 1.0)
	_apply_volumes()
	_save_settings()


func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)
	_apply_volumes()
	_save_settings()


func set_ambience_volume(v: float) -> void:
	ambience_volume = clampf(v, 0.0, 1.0)
	_apply_volumes()
	_save_settings()


func _apply_volumes() -> void:
	_set_bus(MASTER_BUS, master_volume, 0.0)
	_set_bus(MUSIC_BUS, music_volume, MUSIC_TRIM_DB + dip_db)
	_set_bus(SFX_BUS, sfx_volume, 0.0)
	_set_bus(AMBIENCE_BUS, ambience_volume, AMBIENCE_TRIM_DB + dip_db)


## The bus level in dB for a slider value (0..1) and a trim.
static func slider_db(v: float, trim_db := 0.0) -> float:
	return linear_to_db(pow(maxf(v, 0.001), VOLUME_CURVE)) + trim_db


func _set_bus(bus: StringName, v: float, trim_db: float) -> void:
	var idx := AudioServer.get_bus_index(bus)
	if idx < 0:
		return
	AudioServer.set_bus_mute(idx, v <= 0.001)
	AudioServer.set_bus_volume_db(idx, slider_db(v, trim_db))


## The Music and SFX buses come from default_bus_layout.tres. A bus added here
## at run time works on desktop, but the web build plays it silently, so this
## is only a fallback for a project without the layout.
func _make_bus(bus: StringName) -> void:
	if AudioServer.get_bus_index(bus) >= 0:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus)
	AudioServer.set_bus_send(idx, &"Master")


## Long audio plays as a stream: on the web the default is sample playback,
## which decodes the whole file into memory (a 55 MB buffer for the title
## track) and phones kill the tab. Sound effects stay samples.
func _music_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = MUSIC_BUS
	p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(p)
	return p


func _tune_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = SFX_BUS
	p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(p)
	return p


func _bed_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = AMBIENCE_BUS
	p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(p)
	return p


func _free_player() -> AudioStreamPlayer:
	for k in POOL_SIZE:
		var p := _players[(_next_player + k) % POOL_SIZE]
		if not p.playing:
			_next_player = (_next_player + k + 1) % POOL_SIZE
			return p
	# All busy: take the one that has been playing the longest.
	var p := _players[_next_player]
	_next_player = (_next_player + 1) % POOL_SIZE
	return p


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		master_volume = clampf(float(cfg.get_value("audio", "master", DEFAULT_MASTER)), 0.0, 1.0)
		music_volume = clampf(float(cfg.get_value("audio", "music", DEFAULT_MUSIC)), 0.0, 1.0)
		sfx_volume = clampf(float(cfg.get_value("audio", "sfx", DEFAULT_SFX)), 0.0, 1.0)
		ambience_volume = clampf(float(cfg.get_value("audio", "ambience", DEFAULT_AMBIENCE)), 0.0, 1.0)
		var moved := moved_defaults(int(cfg.get_value("audio", "version", 1)), master_volume, music_volume)
		master_volume = moved[0]
		music_volume = moved[1]


## The Master and Music levels ([master, music]) a settings file of `version` should have now: a file from before the
## loudness curve had its music muted by the old default and gets today's; a file from before 2026-11-13
## that still holds the old defaults (never touched) moves to the new ones. A level the player set stays.
static func moved_defaults(version: int, master: float, music: float) -> Array[float]:
	if version < 2 and music <= 0.001:
		music = DEFAULT_MUSIC
	if version < 3:
		if is_equal_approx(master, OLD_DEFAULT_MASTER):
			master = DEFAULT_MASTER
		if is_equal_approx(music, OLD_DEFAULT_MUSIC):
			music = DEFAULT_MUSIC
	return [master, music]


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "version", SETTINGS_VERSION)
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("audio", "ambience", ambience_volume)
	cfg.save(SAVE_PATH)


# --- Menu sounds ---

func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		var born := Engine.get_process_frames()
		node.pressed.connect(func(): _select.call_deferred(Engine.get_process_frames()))
		node.focus_entered.connect(func():
			if Engine.get_process_frames() - born > NEW_NODE_FRAMES:
				sfx(&"ui_move"))
	elif node is Slider:
		var born := Engine.get_process_frames()
		node.value_changed.connect(func(_v):
			if Engine.get_process_frames() - born > NEW_NODE_FRAMES:
				sfx(&"ui_slider"))
	elif node is TabBar:
		node.tab_changed.connect(func(_i): sfx(&"ui_tab", 1.5))
