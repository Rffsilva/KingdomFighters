extends SceneTree
## Tests for the sound effects: the bank (audio/sfx.bank, from
## tools/gen_audio.py), the rules that give every weapon attack and Skill a
## sound (SoundMap) and the director that turns sim steps into sounds.
## Run with: godot --headless --path . --script res://tests/test_sound.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const MAP: SoundMap = preload("res://data/audio/sound_map.tres")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const ChestReveal := preload("res://scripts/game/chest_reveal.gd")

var _failures: Array[String] = []
var _current := ""
var _bank: SoundBank


func _init() -> void:
	_bank = SoundBank.load_file()
	var tests: Array[Callable] = [
		test_bank_has_the_sounds,
		test_every_weapon_move_has_sounds,
		test_every_skill_has_sounds,
		test_data_names_real_sounds,
		test_every_element_has_sounds,
		test_every_effect_shape_has_a_sound,
		test_categories_pick_fitting_sounds,
		test_skills_of_a_category_differ_in_pitch,
		test_defense_sounds,
		test_combat_levels,
		test_events_without_a_sound_of_their_own,
		test_cast_and_control_sounds,
		test_music_tracks_exist,
		test_fight_stems,
		test_impact_takes,
		test_buses_come_from_the_layout,
		test_music_starts_without_a_press_off_the_web,
		test_volumes_start_quiet,
		test_long_audio_streams,
		test_scenes_play_only_bank_sounds,
		test_races_have_voices,
		test_director_plays_a_fight_once,
		test_director_ignores_a_replayed_tick,
		test_telegraphed_moves_wind_up,
		test_boss_music_hooks_name_tracks,
		test_silent_systems_have_sounds,
		test_world_cues,
		test_ambience,
		test_director_variety_and_chest_thud,
		test_tombstone_sounds,
		test_back_and_start_play,
		test_space,
		test_score,
		test_fall_and_tunes,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("All %d tests passed." % tests.size())
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		print("%d of %d checks failed." % [_failures.size(), tests.size()])
		quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


func test_bank_has_the_sounds() -> void:
	var names := _bank.names()
	_check(names.size() >= 150, "the bank has its sounds (%d)" % names.size())
	_check(_bank.mix_rate == 32000, "sample rate")
	var bytes := 0
	for n in names:
		var stream := _bank.stream(n)
		bytes += stream.data.size()
		_check(stream.data.size() > 100, "%s isn't empty" % n)
		_check(stream.get_length() < 3.5, "%s is short enough (%.2f s)" % [n, stream.get_length()])
		_check(stream.format == AudioStreamWAV.FORMAT_16_BITS, "%s is 16-bit" % n)
	# 5 MB since the dark rebuild (2026-11-07): rooms and resonators ring longer than chip blips; 9 MB at 32 kHz
	# with the sounds of the systems that were silent (the mastering pass, 2026-11-07).
	# 9.5 MB with the Barrowfields' own cues (polish round 6, 2026-11-11: eighteen short dry cues, about 530 KB).
	# 10.75 MB with the siege's sounds (Battles, 2026-11-11: horns, the gate, orders and stings, about 1.1 MB).
	# 11.5 MB with the castle's sounds (the castle, 2026-11-12: three build stings, goods, the oath, the door, about 680 KB).
	# Still 11.5 MB with the attack's and the realm map's eight sounds (2026-11-13, about 580 KB: the bank is 11.41 MB, so the next sounds need room).
	# 11.75 MB with the realm's raid sounds (step 2, 2026-11-14: realm_raid, realm_beaten, about 100 KB).
	# 12 MB with the fighters' effort voices on Supers (2026-11-14, seven short sounds, about 150 KB).
	_check(bytes < 12 * 1024 * 1024, "the bank stays small (%d KB)" % (bytes / 1024))
	for n in ["ui_move", "ui_select", "ko", "jingle_victory", "swing_fist_l", "hit_blunt_h", "gold_drop", "gold_pickup", "potion_pickup", "gem_upgrade", "gem_upgrade_fail", "gem_destroyed", "gate_open", "chest_open", "parry_perfect", "deflect"]:
		_check(_bank.has(n), "%s exists" % n)


## RMS of a sound in dB (full scale 0), from its 16 bit samples.
func _rms_db(sound: StringName) -> float:
	var data := _bank.stream(sound).data
	var count := data.size() / 2
	var sum := 0.0
	for i in count:
		var v := data.decode_s16(i * 2) / 32768.0
		sum += v * v
	return 10.0 * log(maxf(sum / maxf(count, 1), 1e-9)) / log(10.0)


## The mix: the average swing, after its trim, sits below the average hit, and the
## defense feedback (barrier, armor, thorns, stagger, burn tick) is within 6 dB of a swing.
func test_combat_levels() -> void:
	var swing := 0.0
	var swings := 0
	var hit := 0.0
	var hits := 0
	for n in _bank.names():
		if String(n).begins_with("swing_"):
			swing += _rms_db(n)
			swings += 1
		elif String(n).begins_with("hit_"):
			hit += _rms_db(n)
			hits += 1
	swing = swing / swings + 20.0 * log(SoundDirector.SWING_VOLUME) / log(10.0)
	hit = hit / hits + 20.0 * log(SoundDirector.HIT_MIX[0]) / log(10.0)
	_check(swing < hit, "a swing (%.1f dB) is quieter than a hit (%.1f dB)" % [swing, hit])
	var feedback := {&"barrier_hit": SoundDirector.BARRIER_VOLUME, &"armor_clang": SoundDirector.ARMOR_VOLUME,
		&"thorns_hit": SoundDirector.THORNS_VOLUME, &"stagger": SoundDirector.STAGGER_VOLUME,
		&"dot_tick": SoundDirector.DOT_VOLUME}
	for n in feedback:
		var level := _rms_db(n) + 20.0 * log(feedback[n]) / log(10.0)
		_check(level > swing - 6.0, "%s (%.1f dB) is within 6 dB of a swing (%.1f dB)" % [n, level, swing])


## Boss phases, spikes, tombstones, waking monsters, reinforcements and dash attacks have sounds.
func test_events_without_a_sound_of_their_own() -> void:
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(PLAYER, Vector2i(-100, 0), 0)
	sim.add_fighter(DUMMY, Vector2i(100, 0), 4)
	var director := SoundDirector.new()
	sim.step([SimInput.new()] as Array[SimInput])
	var events: Array[Dictionary] = [
		{"type": "boss_phase", "target": 1, "phase": 1, "action": &""},
		{"type": "hazard", "target": 1, "damage": 5},
		{"type": "tombstone", "target": 1, "pos": Vector2i(0, 0)},
		{"type": "fighter_wakes", "fighter": 1},
		{"type": "reinforcement", "room": 0, "fighter": 1},
		{"type": "dash_attack", "attacker": 0}]
	for e in events:
		var out: Array[Dictionary] = []
		director._event_cues(out, sim, e)
		_check(not out.is_empty(), "%s makes a sound" % e.type)
		for cue in out:
			_check(_bank.has(cue.sound), "%s plays a real sound (%s)" % [e.type, cue.sound])


## Casts and control (online combat, step 5): a cast hums as it starts and lets go as it ends, an Interrupt
## cracks, a stun thumps, all four in the bank and low in the mix.
func test_cast_and_control_sounds() -> void:
	for n in [&"cast_start", &"cast_release", &"interrupted", &"stunned"]:
		_check(_bank.has(n), "%s is in the bank" % n)
	_check(SoundDirector.CAST_VOLUME <= 0.7, "casts sit low in the mix")
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(PLAYER, Vector2i(-100, 0), 0)
	sim.add_fighter(DUMMY, Vector2i(100, 0), 4)
	sim.step([SimInput.new()] as Array[SimInput])
	var director := SoundDirector.new()
	var cast := ActionData.new()
	cast.kind = ActionData.Kind.ATTACK
	cast.is_special = true
	cast.cast_shape = ActionData.CastShape.CAST
	cast.startup = 40
	var f: FighterState = sim.fighters[0]
	f.status = FighterState.Status.ACTION
	f.action = cast
	f.action_tick = 0
	f.action_serial = 77
	_check(director.cues(sim, []).any(func(c): return c.sound == &"cast_start"), "a cast starts with its hum")
	f.action_tick = 40
	var released: Array[Dictionary] = []
	director._action_cues(released, 0, f)
	_check(released.any(func(c): return c.sound == &"cast_release"), "a cast ends with its release")
	for pair in [["interrupted", &"interrupted"], ["status", &"stunned"]]:
		var out: Array[Dictionary] = []
		var e := {"type": pair[0], "target": 1}
		if pair[0] == "status":
			e["status"] = &"stunned"
		director._event_cues(out, sim, e)
		_check(out.any(func(c): return c.sound == pair[1]), "%s plays %s" % [pair[0], pair[1]])


func test_every_weapon_move_has_sounds() -> void:
	var moves := _actions_in("res://data/weapons") + _actions_in("res://data/actions")
	_check(moves.size() > 100, "found the weapon moves (%d)" % moves.size())
	for a in moves:
		_check_action_sounds(a)


func test_every_skill_has_sounds() -> void:
	var skills := _actions_in("res://data/specials") + _actions_in("res://data/supers")
	_check(skills.size() > 300, "found the Skills (%d)" % skills.size())
	for a in skills:
		_check_action_sounds(a)


func _check_action_sounds(a: ActionData) -> void:
	var start := MAP.start_sound(a)
	_check(start != &"" and _bank.has(start), "%s starts with a sound (%s)" % [a.id, start])
	var hit := MAP.hit_sound(a.id, a.poise)
	_check(_bank.has(hit), "%s hits with a sound (%s)" % [a.id, hit])
	var extra := MAP.start_extra(a)
	_check(extra == &"" or _bank.has(extra), "%s extra sound %s" % [a.id, extra])
	var pitch := MAP.pitch_for(a)
	_check(pitch > 0.8 and pitch < 1.25, "%s pitch %f" % [a.id, pitch])


func test_data_names_real_sounds() -> void:
	for n in MAP.names_in_data():
		_check(_bank.has(n), "sound_map.tres names %s, which the bank lacks" % n)
	for n in SoundMap.FLYING_SOUNDS.values():
		_check(_bank.has(n), "flying shape sound %s" % n)


## A new element in the ArtStyle needs its sounds too.
func test_every_element_has_sounds() -> void:
	for type in STYLE.element_colors:
		for tier in ["l", "m", "h"]:
			_check(_bank.has("hit_%s_%s" % [type, tier]), "hit_%s_%s" % [type, tier])
		_check(_bank.has("cast_%s" % type), "cast_%s" % type)
		if not type in SoundMap.PLAIN_SWINGS:
			for tier in ["l", "m", "h"]:
				_check(_bank.has("swing_%s_%s" % [type, tier]), "swing_%s_%s" % [type, tier])


## Every shape the arena can draw has a sound: strikes, ground shapes, areas
## and the flying shapes (the rest cast).
func test_every_effect_shape_has_a_sound() -> void:
	for shape in EffectLooks.STRIKE_SHAPES:
		_check(_bank.has("strike_" + shape), "strike_" + shape)
	for shape in EffectLooks.GROUND_SHAPES:
		_check(_bank.has("ground_" + shape), "ground_" + shape)
	for shape in EffectLooks.AREA_SHAPES:
		_check(_bank.has("area_" + shape), "area_" + shape)
	for shape in EffectLooks.FLYING_SHAPES:
		var sound: StringName = SoundMap.FLYING_SOUNDS.get(shape, &"cast_blunt")
		_check(_bank.has(sound), "flying %s" % shape)
	for kind in ["fist", "kick", "whip", "slash", "blunt", "pierce"]:
		for tier in ["l", "m", "h"]:
			_check(_bank.has("swing_%s_%s" % [kind, tier]), "swing_%s_%s" % [kind, tier])


func test_categories_pick_fitting_sounds() -> void:
	var expect := {
		"res://data/weapons/fists/light.tres": &"swing_fist_l",
		"res://data/weapons/club/heavy.tres": &"swing_blunt_h",
		"res://data/weapons/hunting_bow/galewing_recurve_unique.tres": &"shot_arrow",
		"res://data/weapons/penitent_lash/light.tres": &"swing_whip_l",
		"res://data/specials/boulder_toss.tres": &"shot_boulder",
		"res://data/specials/earthquake.tres": &"area_quake",
		"res://data/supers/meteor.tres": &"strike_meteor",
	}
	for path in expect:
		var a := load(path) as ActionData
		_check(a != null, "%s loads" % path)
		if a:
			_check(MAP.start_sound(a) == expect[path], "%s sounds like %s, not %s" % [a.id, expect[path], MAP.start_sound(a)])
	# A hit sounds like its element and weight.
	_check(MAP.hit_sound(&"fireball", ActionData.Poise.LIGHT) == &"hit_fire_l", "fire hit")
	_check(MAP.hit_sound(&"hunting_bow_heavy", ActionData.Poise.HEAVY) == &"hit_pierce_h", "pierce hit")
	_check(MAP.hit_sound(&"fireball", ActionData.Poise.ULTIMATE) == &"hit_fire_h", "an Ultimate hits heavy")
	_check(MAP.hit_sound_for_rung(&"fireball", ActionData.Poise.LIGHT, 3) == &"hit_fire_h", "a Special hits heavy")
	_check(MAP.hit_sound_for_rung(&"fireball", ActionData.Poise.LIGHT, 1) == &"hit_fire_l", "a Combo hit keeps its weight")
	# Supers and Ultimates flash as they start; Specials and attacks don't.
	var ultimate := load("res://data/supers/rage_grab.tres") as ActionData
	if ultimate:
		_check(MAP.start_extra(ultimate) in [&"super_start", &"ultimate_start"], "Rage Grab flashes")
	_check(MAP.start_extra(load("res://data/weapons/fists/light.tres")) == &"", "a light attack doesn't flash")
	_check(MAP.status_sound(&"burning") == &"status_burn", "burning")
	_check(MAP.status_sound(&"something_new") == &"status_generic", "a new status has a sound")


## Skills of one category share a sound but not a pitch, so they don't all
## sound the same; attacks keep theirs.
func test_skills_of_a_category_differ_in_pitch() -> void:
	var fireball := load("res://data/specials/fireball.tres") as ActionData
	var light := load("res://data/weapons/fists/light.tres") as ActionData
	_check(MAP.pitch_for(light) == 1.0, "a weapon attack keeps its pitch")
	var pitches := {}
	for a in _actions_in("res://data/specials"):
		pitches[snappedf(MAP.pitch_for(a), 0.001)] = true
	_check(pitches.size() >= 5, "Specials spread over pitches (%d)" % pitches.size())
	_check(MAP.pitch_for(fireball) == MAP.pitch_for(fireball), "the same every time")


func test_defense_sounds() -> void:
	_check(MAP.defense_sound(&"fists_parry", true) == &"parry_ok_plain", "plain parry")
	_check(MAP.defense_sound(&"shield_guard", false) == &"block_ok", "shield block")
	for look in EffectLooks.DEFENSE_SHAPES:
		_check(_bank.has("parry_ok_" + look), "parry_ok_%s exists" % look)


## The impacts heard most have several takes, as loud as each other, and the same take never plays twice running.
func test_impact_takes() -> void:
	for kind in ["blunt", "slash", "pierce"]:
		for tier in ["l", "m", "h"]:
			var sound := StringName("hit_%s_%s" % [kind, tier])
			_check(_bank.takes(sound) >= 2, "%s has takes (%d)" % [sound, _bank.takes(sound)])
	_check(_bank.takes(&"block_ok") >= 2, "block_ok has takes")
	_check(_bank.takes(&"ui_select") == 1 and _bank.takes(&"no_such_sound") == 1, "a sound without takes has one")
	_check(SoundBank.take_name(&"hit_blunt_l", 1) == &"hit_blunt_l" and SoundBank.take_name(&"hit_blunt_l", 2) == &"hit_blunt_l_2", "take names")
	for n in _bank.names():
		var takes: int = _bank.takes(n)
		for take in range(2, takes + 1):
			var other := _bank.stream(SoundBank.take_name(n, take))
			_check(other.data != _bank.stream(n).data, "%s take %d is its own sound" % [n, take])
			_check(absf(_rms_db(SoundBank.take_name(n, take)) - _rms_db(n)) < 1.0, "%s take %d is as loud as take 1" % [n, take])
	for count in [2, 3]:
		var last := 0
		var seen := {}
		for roll in 40:
			var take := SoundPlayer.pick_take(count, last, roll * 7 + 3)
			_check(take >= 1 and take <= count and take != last, "take %d of %d after %d" % [take, count, last])
			seen[take] = true
			last = take
		_check(seen.size() == count, "every one of %d takes is played" % count)
	_check(SoundPlayer.pick_take(1, 0, 5) == 1, "one take is always itself")


## Adaptive music: every area track (a dungeon theme's, a land's) has a fight stem exactly as long as it,
## so the two loop in step; the stem comes in fast and leaves slowly; no boss theme has one (the fight
## is already written into it).
func test_fight_stems() -> void:
	var areas: Array[StringName] = [&"crypt", &"graveyard", &"warcamp", &"scrapmoor", &"troll_caverns", &"ember_forge", &"dragons_roost"]
	for file in DirAccess.get_files_at("res://data/world/regions"):
		var region := load("res://data/world/regions/" + file) as WorldRegion
		if region != null and region.god == null and not region.music in areas:
			areas.append(region.music)
	for track in areas:
		_check(SoundPlayer.has_stem(track), "%s has a fight stem" % track)
		var base := load("%s%s.ogg" % [SoundPlayer.MUSIC_DIR, track]) as AudioStreamOggVorbis
		var stem := load("%s%s%s.ogg" % [SoundPlayer.MUSIC_DIR, track, SoundPlayer.FIGHT_SUFFIX]) as AudioStreamOggVorbis
		if base != null and stem != null:
			_check(absf(base.get_length() - stem.get_length()) < 0.002, "%s and its stem are the same length (%.3f, %.3f)" % [track, base.get_length(), stem.get_length()])
	for track in SoundPlayer.TRACKS:
		if String(track).begins_with("boss"):
			_check(not SoundPlayer.has_stem(track), "%s has no stem" % track)
	_check(SoundPlayer.FIGHT_IN < SoundPlayer.FIGHT_OUT, "the stem comes in faster than it leaves")
	var mix := 0.0
	for k in 60:
		mix = SoundPlayer.next_fight_mix(mix, true, 1.0 / 60.0)
	_check(mix >= 0.999, "a second of fighting brings the stem all the way in (%.2f)" % mix)
	mix = SoundPlayer.next_fight_mix(mix, false, 1.0)
	_check(mix > 0.5 and mix < 1.0, "a second of calm only starts to take it out (%.2f)" % mix)
	# The dip under a boss's wind-up: down fast, never under DIP_DB, back to nothing.
	var db := 0.0
	for k in 30:
		db = SoundPlayer.next_dip(db, true, 1.0 / 60.0)
	_check(is_equal_approx(db, SoundPlayer.DIP_DB), "the dip reaches its depth (%.1f dB)" % db)
	for k in 120:
		db = SoundPlayer.next_dip(db, false, 1.0 / 60.0)
	_check(is_zero_approx(db), "the dip comes back (%.1f dB)" % db)
	_check(SoundPlayer.DIP_DB < 0.0 and SoundPlayer.DIP_DB >= -9.0, "the dip is a step back, not a mute")


## Every track the game asks for is a file that loads and is long enough to
## loop without being tiresome.
func test_music_tracks_exist() -> void:
	_check(SoundPlayer.TRACKS.size() >= 4, "the tracks are listed")
	for track in SoundPlayer.TRACKS:
		var path := "%s%s.ogg" % [SoundPlayer.MUSIC_DIR, track]
		var stream := load(path) as AudioStreamOggVorbis
		_check(stream != null, "%s loads" % path)
		if stream:
			_check(stream.get_length() > 20.0 and stream.get_length() < 240.0, "%s length %.1f s" % [track, stream.get_length()])
	# Every scene asks for a track that exists.
	for file in DirAccess.get_files_at("res://scripts/game"):
		if not file.ends_with(".gd"):
			continue
		var source := FileAccess.get_file_as_string("res://scripts/game/" + file)
		var at := source.find("SoundPlayer.music(&\"")
		while at >= 0:
			var from := at + 20
			var name := source.substr(from, source.find("\"", from) - from)
			_check(SoundPlayer.TRACKS.has(StringName(name)), "%s asks for the unknown track %s" % [file, name])
			at = source.find("SoundPlayer.music(&\"", from)


## On desktop the title music starts by itself; only a browser waits for a press.
func test_music_starts_without_a_press_off_the_web() -> void:
	_check(SoundPlayer._needs_no_unlock() == not OS.has_feature("web"), "only the web build locks sound")


## Long audio must be stream playback: on the web the default is sample playback,
## which decodes the whole file into memory and phones kill the tab. Sound
## effects stay samples (instant, no latency).
func test_long_audio_streams() -> void:
	# Built the way _ready builds them (the tree is busy while the test runs).
	var player := SoundPlayer.new()
	var long_audio := {
		"music": player._music_player(), "bed": player._bed_player(), "tune": player._tune_player(),
	}
	for key in long_audio:
		var p: AudioStreamPlayer = long_audio[key]
		_check(p != null and p.playback_type == AudioServer.PLAYBACK_TYPE_STREAM, "%s plays as a stream" % key)
	var sfx := AudioStreamPlayer.new()
	_check(sfx.playback_type != AudioServer.PLAYBACK_TYPE_STREAM, "a sound effect player is not a stream")
	sfx.free()
	player.free()


## Ricardo, 2026-11-07: the menu music gave players a jump scare, and even 5%
## of the old scale was "medium low". The defaults must be quieter than that,
## the sliders follow loudness (half a slider is about -12 dB), and the music
## sits well under the effects at equal settings.
func test_volumes_start_quiet() -> void:
	var old_five_percent := linear_to_db(0.05) - 2.0
	var music_default := SoundPlayer.slider_db(SoundPlayer.DEFAULT_MUSIC, SoundPlayer.MUSIC_TRIM_DB) \
		+ SoundPlayer.slider_db(SoundPlayer.DEFAULT_MASTER)
	_check(SoundPlayer.DEFAULT_MUSIC > 0.0, "music is on by default")
	_check(music_default < old_five_percent, "default music %.1f dB is under the old 5%% (%.1f dB)" % [music_default, old_five_percent])
	_check(absf(SoundPlayer.slider_db(0.5) + 12.04) < 0.1, "half a slider is -12 dB")
	_check(SoundPlayer.slider_db(1.0, SoundPlayer.MUSIC_TRIM_DB) <= SoundPlayer.slider_db(SoundPlayer.DEFAULT_SFX) - 8.0,
		"music at full sits well under the effects' default")
	_check(SoundPlayer.FIRST_FADE >= 2.0, "the first track fades in")
	var layout := FileAccess.get_file_as_string("res://scripts/game/audio_settings.gd")
	_check(layout.contains("set_master_volume"), "Settings has a Master slider")
	# Ricardo, 2026-11-13: the Master starts at half and the music 15 points up; a settings file that still
	# holds the old defaults moves with them, a level the player set stays.
	_check(is_equal_approx(SoundPlayer.DEFAULT_MASTER, 0.5), "the Master starts at 50%")
	_check(is_equal_approx(SoundPlayer.DEFAULT_MUSIC, 0.45), "the music starts at 45%")
	_check(SoundPlayer.moved_defaults(2, 0.8, 0.3) == [SoundPlayer.DEFAULT_MASTER, SoundPlayer.DEFAULT_MUSIC],
		"an untouched settings file takes the new defaults")
	_check(SoundPlayer.moved_defaults(2, 0.65, 0.1) == [0.65, 0.1], "a level the player set is kept")
	_check(SoundPlayer.moved_defaults(3, 0.8, 0.3) == [0.8, 0.3], "a new file set to the old numbers is kept")
	_check(SoundPlayer.moved_defaults(1, 0.8, 0.0)[1] == SoundPlayer.DEFAULT_MUSIC, "a file from before the curve gets its music back")


## Every sound a scene asks for by name is in the bank (it has no fallback:
## a missing name plays nothing).
func test_scenes_play_only_bank_sounds() -> void:
	var re := RegEx.create_from_string("SoundPlayer\\.sfx\\(&\"([a-z0-9_]+)\"")
	var dir := DirAccess.open("res://scripts/game")
	for file in dir.get_files():
		if not file.ends_with(".gd"):
			continue
		var text := FileAccess.get_file_as_string("res://scripts/game/" + file)
		for m in re.search_all(text):
			_check(_bank.has(StringName(m.get_string(1))), "%s plays %s, which is not in the bank" % [file, m.get_string(1)])


## The Music and SFX buses are in the project's bus layout. The web build
## plays a bus added at run time silently, so the game can't rely on making them.
func test_buses_come_from_the_layout() -> void:
	var layout := FileAccess.get_file_as_string("res://default_bus_layout.tres")
	_check(layout.contains("&\"%s\"" % SoundPlayer.MUSIC_BUS), "the layout names the Music bus")
	_check(layout.contains("&\"%s\"" % SoundPlayer.SFX_BUS), "the layout names the SFX bus")
	_check(AudioServer.get_bus_index(SoundPlayer.MUSIC_BUS) >= 0, "the Music bus exists")
	_check(AudioServer.get_bus_index(SoundPlayer.SFX_BUS) >= 0, "the SFX bus exists")


## Every race has its own cry for heavy hits and deaths; lighter hits make none.
func test_races_have_voices() -> void:
	for path in _files("res://data/races"):
		var race := load(path) as RaceData
		if race == null:
			continue
		_check(race.id in MAP.voiced_races, "%s has a voice (add it to voiced_races and tools/audio/sfx_lib.py)" % race.id)
		_check(_bank.has("pain_" + race.id) and _bank.has("death_" + race.id), "%s voice sounds exist" % race.id)
	_check(MAP.pain_sound(&"goblin", ActionData.Poise.SUPER) == &"pain_goblin", "goblins cry out on a Super")
	_check(MAP.pain_sound(&"goblin", ActionData.Poise.ULTIMATE) == &"pain_goblin", "and on an Ultimate")
	_check(MAP.pain_sound(&"goblin", ActionData.Poise.HEAVY) == &"", "not on a heavy attack")
	_check(MAP.pain_sound(&"human", ActionData.Poise.MEDIUM) == &"", "not on a medium hit")
	_check(MAP.pain_sound(&"ogre", ActionData.Poise.SUPER) == &"pain_human", "an unvoiced race cries like a human")
	_check(MAP.death_sound(&"goblin") == &"death_goblin", "goblin death")
	_check(MAP.voice_pitch(100) == 1.0 and MAP.voice_pitch(130) < 1.0 and MAP.voice_pitch(80) > 1.0, "bigger is lower")
	# The director gives the target's race the cry.
	var race := load("res://data/races/goblin.tres") as RaceData
	var sim := _fight()
	sim.fighters[1].stats = sim.fighters[1].stats.with_race(race, null)
	sim.step([SimInput.new(), SimInput.new()] as Array[SimInput])
	var hit := {"type": "hit", "attacker": 0, "target": 1, "action": &"fists_heavy", "poise": ActionData.Poise.SUPER, "gauge": true}
	var seen := SoundDirector.new().cues(sim, [hit, {"type": "ko", "target": 1}] as Array[Dictionary]).map(func(c): return c.sound)
	_check(&"pain_goblin" in seen and &"death_goblin" in seen and &"ko" in seen, "goblin cries: %s" % [seen])
	var light := hit.duplicate()
	light.poise = ActionData.Poise.HEAVY
	light.gauge = false
	seen = SoundDirector.new().cues(sim, [light] as Array[Dictionary]).map(func(c): return c.sound)
	_check(not &"pain_goblin" in seen, "a heavy attack makes no cry: %s" % [seen])


## Fists against a dummy: the swing sounds once, when it comes out, and the
## hit once, with the element and weight of the hit.
func test_director_plays_a_fight_once() -> void:
	var sim := _fight()
	var director := SoundDirector.new()
	var light := SimInput.new()
	light.normal = true
	var seen: Array[StringName] = []
	for i in 80:
		var inputs: Array[SimInput] = [light if i == 0 else SimInput.new(), SimInput.new()]
		sim.step(inputs)
		for cue in director.cues(sim, sim.events):
			seen.append(cue.sound)
			_check(_bank.has(cue.sound), "cue %s exists" % cue.sound)
	_check(seen.count(&"swing_fist_l") == 1, "one swing: %s" % [seen])
	_check(seen.count(&"hit_blunt_l") == 1, "one hit: %s" % [seen])
	_check(seen.find(&"swing_fist_l") < seen.find(&"hit_blunt_l"), "the swing comes first")


## A tick played twice (a rollback resimulating, or the view called again)
## makes no new sounds.
func test_director_ignores_a_replayed_tick() -> void:
	var sim := _fight()
	var director := SoundDirector.new()
	var light := SimInput.new()
	light.normal = true
	var total := 0
	for i in 60:
		var inputs: Array[SimInput] = [light if i == 0 else SimInput.new(), SimInput.new()]
		sim.step(inputs)
		total += director.cues(sim, sim.events).size()
		_check(director.cues(sim, sim.events).is_empty(), "no repeat on tick %d" % sim.tick)
	_check(total >= 2, "the fight made sounds (%d)" % total)
	# A new sim (a rematch) starts fresh.
	var again := _fight()
	again.step([light, SimInput.new()] as Array[SimInput])
	for i in 20:
		again.step([SimInput.new(), SimInput.new()] as Array[SimInput])
	var n := director.cues(again, again.events).size()
	_check(n >= 0, "a new sim is accepted")


## The player (Fists) 50 px from a standing dummy.
func _fight() -> CombatSim:
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(PLAYER.duplicate(), Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(50, 0), 4)
	return sim


func _actions_in(dir: String) -> Array[ActionData]:
	var found: Array[ActionData] = []
	for path in _files(dir):
		var a := load(path) as ActionData
		while a and not found.has(a):
			found.append(a)
			a = a.next_action
	return found


func _files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tres"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(d)))
	return out


## A boss's slow, telegraphed blow is heard as it winds up, by its startup;
## a quick or untelegraphed move has no wind-up.
func test_telegraphed_moves_wind_up() -> void:
	var a := ActionData.new()
	a.kind = ActionData.Kind.ATTACK
	a.startup = 40
	_check(SoundDirector.windup_sound(a) == &"", "untelegraphed: no wind-up")
	a.telegraphed = true
	_check(SoundDirector.windup_sound(a) == &"windup_m", "40 ticks: the medium wind-up (%s)" % SoundDirector.windup_sound(a))
	a.startup = 70
	_check(SoundDirector.windup_sound(a) == &"windup_l", "70 ticks: the long one")
	a.startup = 20
	_check(SoundDirector.windup_sound(a) == &"windup_s", "20 ticks: the short one")
	a.startup = 8
	_check(SoundDirector.windup_sound(a) == &"", "8 ticks: too quick to wind up")
	for n in [&"windup_s", &"windup_m", &"windup_l"]:
		_check(_bank.has(n), "%s is in the bank" % n)
	# The director plays it once, as the move starts.
	var sim := _fight()
	var director := SoundDirector.new()
	var f: FighterState = sim.fighters[1]
	var slow := a.duplicate()
	slow.startup = 40
	f.status = FighterState.Status.ACTION
	f.action = slow
	f.action_tick = 0
	f.action_serial = 99
	var heard := director.cues(sim, []).filter(func(c): return c.sound == &"windup_m")
	_check(heard.size() == 1, "the wind-up plays as the move starts (%d)" % heard.size())


## Every boss's music hook (a region's boss_music, a god's phase_music) names
## a track that exists and is listed (2026-11-07: a theme per boss).
func test_boss_music_hooks_name_tracks() -> void:
	var hooks := 0
	for file in _files("res://data/world/regions"):
		var region := load(file) as WorldRegion
		if region == null:
			continue
		hooks += region.boss_music.size()
		_check(region.music in SoundPlayer.TRACKS, "%s plays a listed track (%s)" % [file, region.music])
		for boss in region.boss_music:
			var track: StringName = region.boss_music[boss]
			_check(track in SoundPlayer.TRACKS, "%s's %s plays a listed track (%s)" % [file, boss, track])
			_check(ResourceLoader.exists("res://audio/music/%s.ogg" % track), "%s's %s track exists (%s)" % [file, boss, track])
	for file in _files("res://data/world/gods"):
		var god := load(file) as RaceGod
		if god == null:
			continue
		for track in god.phase_music:
			_check(track in SoundPlayer.TRACKS, "%s's phase music is a listed track (%s)" % [file, track])
	_check(hooks >= 16, "the field bosses have music hooks (%d)" % hooks)
	# Every dungeon boss has a theme of its own (boss_<unit id>).
	for id in [&"goblin_warlord", &"goblin_hexmaster", &"goblin_bomb_king", &"skeleton_bone_king", &"skeleton_lich",
			&"skeleton_grave_knight", &"orc_warchief", &"orc_bonecaller", &"orc_siegebreaker", &"troll_mountain", &"troll_bog",
			&"troll_frost", &"demon_forgelord", &"demon_ashwitch", &"demon_pitwarden", &"dragonkin_wyrm", &"dragonkin_ember", &"dragonkin_frost"]:
		_check(SoundPlayer.boss_track(id) != &"boss", "%s has a theme" % id)
		_check(ResourceLoader.exists("res://audio/music/boss_%s.ogg" % id), "%s's theme exists" % id)
	_check(SoundPlayer.boss_track(&"grunt") == &"boss", "a unit without a theme plays the boss track")


## The systems that were silent (2026-11-07) have sounds, and the names scenes pick at run time exist.
func test_silent_systems_have_sounds() -> void:
	for n in ["sting_normal", "sting_uncommon", "sting_rare", "sting_unique", "quest_done", "skill_learned", "skill_level_up", "weapon_equip",
			"book_open", "book_page", "quartermaster", "bounty_take", "bounty_paid", "jewel_shuffle", "tombstone_fall",
			"tombstone_hit", "tombstone_revive", "hit_taken", "ui_back", "ui_start"]:
		_check(_bank.has(n), "%s is in the bank" % n)
	for sting in ChestReveal.STING_NAMES:
		_check(_bank.has(sting), "%s is in the bank" % sting)
	# The sting follows the rarest piece of gear.
	var loot := ChestLoot.new()
	_check(ChestReveal.sting_for(loot) == &"sting_normal", "no gear: the plainest sting")
	for rarity in 4:
		var piece := LootItem.new()
		piece.rarity = rarity
		loot.gear = [piece]
		_check(ChestReveal.sting_for(loot) == ChestReveal.STING_NAMES[rarity], "rarity %d gets its sting" % rarity)
	# The sound names tables name real sounds, and the unique's is the longest and loudest of the four.
	_check(_bank.stream(&"sting_unique").get_length() > _bank.stream(&"sting_rare").get_length(), "the unique sting is the longest")
	_check(_bank.stream(&"sting_unique").get_length() > _bank.stream(&"sting_normal").get_length() * 2.0, "and much longer than the plainest")


## The boss mechanics' warnings: every table entry is a bank sound, every strike kind a god fight can call has
## one, a far warning is quieter, and the god fight reports a blow as it is called.
func test_world_cues() -> void:
	for type in WorldCues.EVENTS:
		_check(_bank.has(WorldCues.EVENTS[type][0]), "event %s plays %s" % [type, WorldCues.EVENTS[type][0]])
	for kind in WorldCues.STRIKES:
		_check(_bank.has(WorldCues.STRIKES[kind][0]), "strike %s plays %s" % [kind, WorldCues.STRIKES[kind][0]])
	var re := RegEx.create_from_string("strikes\\.append\\(\\{\"kind\": &\"([a-z_]+)\"")
	var found := 0
	for file in DirAccess.get_files_at("res://scripts/sim"):
		if file.ends_with("_fight.gd"):
			for m in re.search_all(FileAccess.get_file_as_string("res://scripts/sim/" + file)):
				found += 1
				_check(WorldCues.STRIKES.has(StringName(m.get_string(1))), "%s: strike kind %s has a warning" % [file, m.get_string(1)])
	_check(found >= 12, "the strike kinds were found (%d)" % found)
	# The mechanics named in the todo each have a cue.
	for type in [&"burrow_start", &"plate", &"charge_aim", &"fire_out"]:
		_check(WorldCues.EVENTS.has(type), "%s has a warning" % type)
	var near := WorldCues.cue({"type": &"burrow_start", "pos": Vector2i(100, 100)}, Vector2i(100, 100))
	var far := WorldCues.cue({"type": &"burrow_start", "pos": Vector2i(100, 100)}, Vector2i(1500, 100))
	_check(near.sound == &"cue_earth" and near.volume > far.volume, "a far warning is quieter (%s, %s)" % [near, far])
	_check(far.volume >= WorldCues.MIN_SHARE * 0.99, "but still heard")
	_check(WorldCues.cue({"type": &"nothing_here"}).is_empty(), "an unknown event has no warning")
	_check(WorldCues.cue({"type": &"strike_warn", "kind": &"slam", "pos": Vector2i.ZERO}).sound == &"windup_l", "a slam winds up long")
	_barrow_cues()


## The Barrowfields' own cues (polish round 6, 2026-11-11): every event their mechanics report has a cue unless it is
## deliberately silent, none is the shared bell, the songs, phases and state-read warnings are in the bank.
func _barrow_cues() -> void:
	# `song`: its warning already named it; `grave_hit`: the hit's own sound plays.
	var silent := ["song", "grave_hit"]
	var re := RegEx.create_from_string("\"type\": \"([a-z_]+)\"")
	for file in ["barrow_boss.gd", "morwen_fight.gd"]:
		for m in re.search_all(FileAccess.get_file_as_string("res://scripts/sim/" + file)):
			var type := m.get_string(1)
			if type in silent:
				continue
			_check(WorldCues.EVENTS.has(StringName(type)), "%s: %s has a cue" % [file, type])
			var sound: StringName = WorldCues.EVENTS.get(StringName(type), [&""])[0]
			_check(sound != &"cue_bell" and sound != &"cue_breath", "%s: %s has a cue of its own, not a shared one (%s)" % [file, type, sound])
	for type in WorldCues.VARIANTS:
		for sound in WorldCues.VARIANTS[type][1]:
			_check(_bank.has(sound), "%s plays %s" % [type, sound])
	for god in WorldCues.PHASE_CUES:
		for sound in WorldCues.PHASE_CUES[god]:
			_check(_bank.has(sound), "%s's phase cue %s" % [god, sound])
	_check(WorldCues.PHASE_CUES[&"morwen"].size() == 5, "Morwen's five phases each have a cue")
	for sound in [&"cue_grave_stir", &"cue_plume_arm", &"cue_morwen_veil"]:
		_check(_bank.has(sound), "BarrowWatch plays %s" % sound)
		_check(FileAccess.get_file_as_string("res://scripts/game/barrow_watch.gd").contains(String(sound)), "BarrowWatch names %s" % sound)
	# Short and dry: no Barrowfields cue rings on (Ricardo: no long ringing bells).
	for sound in _bank.names():
		if String(sound).begins_with("cue_song_") or String(sound).begins_with("cue_grave_") or String(sound).begins_with("cue_plume_") \
				or String(sound).begins_with("cue_ink_") or String(sound).begins_with("cue_morwen_"):
			_check(_bank.stream(sound).get_length() < 1.0, "%s is short (%.2f s)" % [sound, _bank.stream(sound).get_length()])


## The ambience beds: files, the bus, which place gets which bed, and the small sounds of drawn things.
func test_ambience() -> void:
	for bed in SoundPlayer.BEDS:
		_check(ResourceLoader.exists("%s%s.ogg" % [SoundPlayer.AMBIENCE_DIR, bed]), "the %s bed exists" % bed)
	var layout := FileAccess.get_file_as_string("res://default_bus_layout.tres")
	_check(layout.contains("&\"%s\"" % SoundPlayer.AMBIENCE_BUS), "the layout names the Ambience bus")
	_check(AudioServer.get_bus_index(SoundPlayer.AMBIENCE_BUS) >= 0, "the Ambience bus exists")
	# Every region and dungeon theme has a bed, by its id or its theme.
	for file in _files("res://data/world/regions"):
		var region := load(file) as WorldRegion
		if region != null:
			_check(SoundPlayer.bed_for(region.id, region.theme) != &"", "%s has a bed" % region.id)
	for theme in [&"crypt", &"graveyard", &"warcamp", &"troll_caverns", &"ember_forge", &"dragons_roost"]:
		_check(SoundPlayer.bed_for(theme) == theme, "%s has its bed" % theme)
	_check(SoundPlayer.bed_for(&"scrapmoor", &"crypt") == &"scrapmoor", "a region's own bed comes first")
	_check(SoundPlayer.bed_for(&"nowhere") == &"", "an unknown place has none")
	# The menus have none.
	for track in [&"title", &"battle", &"training"]:
		_check(track in SoundPlayer.NO_AMBIENCE_TRACKS, "%s fades the bed out" % track)
	# One-shots: near is louder than far, beyond the range is silent, "anywhere" plays, and a source speaks again.
	var e := AmbienceEmitters.new(3)
	e.add(Vector2(100, 0), &"amb_torch", 60)
	e.add_anywhere(&"amb_drip", 60)
	for s in e.sources:
		_check(_bank.has(s.sound), "%s is in the bank" % s.sound)
	for n in ["amb_torch", "amb_forge", "amb_crow", "amb_frog", "amb_rat", "amb_drip", "amb_stir", "amb_dice", "amb_drum", "amb_chant", "amb_fuse", "amb_pig", "amb_howl", "amb_dig", "amb_ember", "amb_bones", "amb_wyrm", "book_page"]:
		_check(_bank.has(n), "%s is in the bank" % n)
	var torches := 0
	var drips := 0
	var loudest := 0.0
	for tick in range(0, 3000, AmbienceEmitters.LOOK_EVERY):
		for cue in e.update(Vector2(0, 0), tick):
			if cue.sound == &"amb_torch":
				torches += 1
				loudest = maxf(loudest, cue.volume)
			else:
				drips += 1
	_check(torches >= 10 and drips >= 10, "sources speak again (%d, %d)" % [torches, drips])
	_check(loudest > 0.0 and loudest <= 1.0, "a torch near is heard (%.2f)" % loudest)
	var far := AmbienceEmitters.new(3)
	far.add(Vector2(5000, 0), &"amb_torch", 30)
	var heard := 0
	for tick in range(0, 3000, AmbienceEmitters.LOOK_EVERY):
		heard += far.update(Vector2.ZERO, tick).size()
	_check(heard == 0, "a source out of earshot is silent (%d)" % heard)


## Swings, hits and cries spread a little in pitch and volume; a hit on the fighter this screen plays also thuds.
func test_director_variety_and_chest_thud() -> void:
	var sim := _fight()
	sim.step([SimInput.new(), SimInput.new()] as Array[SimInput])
	var hurt := sim.fighters[1].max_health() / 2
	var hit := {"type": "hit", "attacker": 0, "target": 1, "action": &"fists_heavy", "poise": ActionData.Poise.HEAVY, "gauge": false, "damage": hurt}
	var director := SoundDirector.new()
	var pitches := {}
	var volumes := {}
	for i in 30:
		for c in director.cues(sim, [hit] as Array[Dictionary]):
			if String(c.sound).begins_with("hit_") and c.sound != &"hit_taken":
				pitches[snappedf(c.pitch, 0.001)] = true
				volumes[snappedf(c.volume, 0.001)] = true
				_check(absf(c.pitch - 1.0) <= SoundDirector.PITCH_SPREAD_PERCENT / 100.0 + 0.001, "pitch stays in its spread (%f)" % c.pitch)
		director = SoundDirector.new()
		director._tick = -1
		sim.tick += 1
	_check(pitches.size() > 5 and volumes.size() > 5, "a hit does not repeat itself (%d pitches)" % pitches.size())
	var exact := SoundDirector.new()
	exact.spread = false
	var cues := exact.cues(sim, [hit] as Array[Dictionary])
	for c in cues:
		if String(c.sound).begins_with("hit_"):
			_check(c.pitch == 1.0, "no spread: the exact pitch")
	# A hit on the fighter this screen plays thuds in the chest, bigger for a bigger share of Health; one on
	# another fighter does not.
	var mine := SoundDirector.new()
	mine.local_fighters = [1] as Array[int]
	mine.spread = false
	var thuds := mine.cues(sim, [hit] as Array[Dictionary]).filter(func(c): return c.sound == &"hit_taken")
	_check(thuds.size() == 1, "a hit on me thuds (%d)" % thuds.size())
	var small := hit.duplicate()
	small.damage = sim.fighters[1].max_health() * SoundDirector.HIT_TAKEN_MIN_PERCENT / 100 + 1
	sim.tick += 1
	var mine2 := SoundDirector.new()
	mine2.local_fighters = [1] as Array[int]
	mine2.spread = false
	var small_thuds := mine2.cues(sim, [small] as Array[Dictionary]).filter(func(c): return c.sound == &"hit_taken")
	_check(small_thuds.size() == 1 and small_thuds[0].volume < thuds[0].volume, "a small hit thuds softer")
	var tiny := hit.duplicate()
	tiny.damage = 1
	sim.tick += 1
	var mine3 := SoundDirector.new()
	mine3.local_fighters = [1] as Array[int]
	_check(mine3.cues(sim, [tiny] as Array[Dictionary]).filter(func(c): return c.sound == &"hit_taken").is_empty(), "a scratch makes no thud")
	sim.tick += 1
	var other := SoundDirector.new()
	other.local_fighters = [0] as Array[int]
	_check(other.cues(sim, [hit] as Array[Dictionary]).filter(func(c): return c.sound == &"hit_taken").is_empty(), "a hit on someone else makes no thud")
	_check(_rms_db(&"hit_taken") + 20.0 * log(SoundDirector.HIT_TAKEN_VOLUME) / log(10.0) > -16.0, "the thud is audible")


## A tombstone falls, is chipped and is broken with sounds of its own.
func test_tombstone_sounds() -> void:
	var sim := _fight()
	sim.step([SimInput.new(), SimInput.new()] as Array[SimInput])
	var director := SoundDirector.new()
	var seen: Array = []
	for e in [{"type": "tombstone", "target": 1, "pos": Vector2i.ZERO}, {"type": "tombstone_hit", "attacker": 0, "target": 1, "pos": Vector2i.ZERO},
			{"type": "revive", "attacker": 0, "target": 1, "pos": Vector2i.ZERO}]:
		var out: Array[Dictionary] = []
		director._event_cues(out, sim, e)
		for c in out:
			seen.append(c.sound)
	for n in [&"tombstone_fall", &"tombstone_hit", &"tombstone_revive"]:
		_check(n in seen, "%s plays (%s)" % [n, seen])


## Backing out of a menu and starting the game have their sounds (they never played before 2026-11-07).
func test_back_and_start_play() -> void:
	_check(FileAccess.get_file_as_string("res://scripts/game/sound_player.gd").contains("sfx(&\"ui_back\")"), "the player plays ui_back")
	_check(FileAccess.get_file_as_string("res://scripts/game/main_menu.gd").contains("sfx(&\"ui_start\")"), "the main menu plays ui_start")


## The space of each place (SoundSpace, data/audio/spaces.json): every ambience bed and every open world
## region has a space, every space's tails are rendered, blows carry and menus do not, steel gets the
## ringing tail, a cavern answers later and louder than a yard, and the echoes are rationed.
func test_space() -> void:
	var d := SoundSpace.data()
	_check(not SoundSpace.names().is_empty(), "the spaces are read")
	for bed in SoundPlayer.BEDS:
		_check(String(SoundSpace.for_bed(bed)) in d.spaces, "the bed %s has a space" % bed)
	_check(SoundSpace.for_bed(&"") == &"", "no bed is dry")
	var dir := DirAccess.open("res://data/world/regions")
	for file in dir.get_files():
		if not file.ends_with(".tres"):
			continue
		var region := load("res://data/world/regions/" + file) as WorldRegion
		var space := SoundSpace.for_region(region.id, region.god != null)
		_check(String(space) in d.spaces, "the region %s has a space (%s)" % [region.id, space])
		if region.god == null:
			_check(d.regions.has(String(region.id)), "the land %s names its own space" % region.id)
		else:
			_check(space == StringName(d.arena), "a god's arena (%s) is a hall" % region.id)
	_check(String(SoundSpace.open()) in d.spaces, "open ground is a space")
	for name: String in d.spaces:
		var sp: Dictionary = d.spaces[name]
		for tap: Array in sp.taps:
			_check(int(tap[0]) >= 30 and float(tap[1]) <= -9.0, "%s: an echo comes at least 30 ms later and 9 dB under" % name)
		if sp.tail != null:
			for kind in ["low", "ring"]:
				_check(ResourceLoader.exists("%s%s_%s.ogg" % [SoundSpace.TAIL_DIR, name, kind]), "%s has its %s tail" % [name, kind])
				_check(float(sp.tail[kind + "_db"]) <= -14.0, "%s: the %s tail sits well under the sound" % [name, kind])
	for prefix: String in d.carry:
		_check(_bank_has_prefix(prefix), "carry names sounds that exist (%s)" % prefix)
	for prefix: String in d.ring:
		_check(_bank_has_prefix(prefix), "ring names sounds that exist (%s)" % prefix)
	# What carries.
	_check(SoundSpace.carry_of(&"hit_blunt_h") > 0.9, "a heavy hit excites the room")
	_check(SoundSpace.carry_of(&"hit_taken") == 0.0, "the thud in your own chest does not")
	for dry: StringName in [&"ui_select", &"ui_move", &"gold_pickup", &"amb_drip", &"jingle_victory", &"swing_blunt_m"]:
		_check(SoundSpace.carry_of(dry) == 0.0, "%s stays dry" % dry)
	_check(SoundSpace.rings(&"parry_perfect") and not SoundSpace.rings(&"hit_blunt_m"), "steel rings, a blow does not")
	# The plan.
	var cave := SoundSpace.plan(&"cave", &"hit_blunt_h", 1.0)
	var yard := SoundSpace.plan(&"yard", &"hit_blunt_h", 1.0)
	_check(cave.echoes.size() > yard.echoes.size(), "a cavern answers more often than a yard")
	_check(cave.tail == &"cave_low" and cave.tail_volume > yard.tail_volume, "and its tail is louder (%.2f, %.2f)" % [cave.tail_volume, yard.tail_volume])
	_check(cave.tail_volume < 1.0, "a tail is never louder than the file (%.2f)" % cave.tail_volume)
	for echo: Array in cave.echoes:
		_check(float(echo[1]) < 0.4, "an echo is far under the blow (%.2f)" % float(echo[1]))
	_check(SoundSpace.plan(&"cave", &"parry_ok", 1.0).tail == &"cave_ring", "a parry in a cavern rings")
	_check(SoundSpace.plan(&"moor", &"hit_blunt_h", 1.0).tail == &"", "the open moor has no tail")
	_check(SoundSpace.plan(&"cave", &"ui_select", 1.0).echoes.is_empty(), "a menu click has no echo")
	_check(SoundSpace.plan(&"cave", &"hit_blunt_l", 0.1).echoes.is_empty(), "a far, quiet blow has no echo")
	_check(SoundSpace.plan(&"", &"hit_blunt_h", 1.0).echoes.is_empty() and SoundSpace.plan(&"nowhere", &"ko", 1.0).tail == &"", "no space, no answer")
	# The rationing.
	var queue: Array[Dictionary] = [{"at": 100}, {"at": 300}, {"at": 90}]
	_check(SoundPlayer.due_echoes(queue, 100) == [0, 2], "the echoes due play, the later one waits")
	_check(not SoundPlayer.tail_allowed(1000, 950, 0.3, 0.3), "a tail does not start on top of another")
	_check(SoundPlayer.tail_allowed(1000, 950, 0.6, 0.3), "unless the blow is clearly louder")
	_check(SoundPlayer.tail_allowed(1000, 1000 - SoundPlayer.TAIL_MSEC, 0.1, 0.9), "or the last one is old enough")
	# The player: a scene's bed names the space, a menu track is dry again.
	var player := SoundPlayer.new()
	player.current_space = SoundSpace.for_bed(&"troll_caverns")
	_check(player.current_space == &"cave", "the Troll Caverns are a cavern")
	player.free()


func _bank_has_prefix(prefix: String) -> bool:
	for name in _bank.names():
		if String(name).begins_with(prefix):
			return true
	return false


## The score's facts (SoundScore, 2026-11-11): every track has a land and a key, the Perfect parry's
## ring is a note of that key climbing with the streak, and every land has its stings and its camp tune.
func test_score() -> void:
	var d := SoundScore.data()
	_check(d.has("tracks"), "the score is read")
	for track: StringName in SoundPlayer.TRACKS:
		var entry: Dictionary = d.tracks.get(String(track), {})
		_check(entry.has("tonic") and entry.get("scale", []).size() == 7, "%s has a key in the score (gen_audio.py --theme)" % track)
	_check(SoundScore.land_of(&"scrapmoor") == &"goblin" and SoundScore.land_of(&"crypt") == &"goblin", "the goblins' tracks are the goblins'")
	_check(SoundScore.land_of(&"courtyard") == &"" and SoundScore.land_of(&"nothing") == &"", "the Kingdom's tracks belong to no land")
	_check(SoundScore.lands().size() == 6, "six lands have a voice")
	# The ring: the first Perfect parry rings the tonic, each one after a scale step higher, up to the octave.
	var aeolian: Array[int] = [0, 2, 3, 5, 7, 8, 10]
	var first := SoundScore.tone_semitones(9, aeolian, 1)
	_check(first == 0, "in A the first ring is the take's own note")
	var last := first
	for streak in range(2, SoundScore.TONE_STEPS + 1):
		var semis := SoundScore.tone_semitones(9, aeolian, streak)
		_check(semis > last, "ring %d is higher than ring %d" % [streak, streak - 1])
		_check(posmod(semis, 12) in aeolian, "ring %d is a note of the scale" % streak)
		last = semis
	_check(last == 12 and SoundScore.tone_semitones(9, aeolian, 10) == 12, "the streak climbs to the octave and rings there")
	for tonic in 12:
		_check(absi(SoundScore.tone_semitones(tonic, aeolian, 1)) <= SoundScore.TONE_BEND, "the tonic %d is at most a tritone from the take" % tonic)
	for track: StringName in SoundPlayer.TRACKS:
		for streak in [1, 4, 8, 10]:
			var ring := SoundScore.tone(track, streak)
			_check(_bank.has(ring.sound), "the ring %s is in the bank" % ring.sound)
			_check(ring.pitch > 0.69 and ring.pitch < 1.42, "%s: ring %d is bent no more than a tritone (%.2f)" % [track, streak, ring.pitch])
	_check(SoundScore.tone(&"", 1).pitch > 0.69, "with no music the ring falls back on a key")
	# The director rings it with the Perfect parry.
	_check(not _bank.has(StringName(SoundPlayer.RING_PREFIX + "1")), "the ring's cue is not a bank sound (SoundPlayer.play tunes it)")
	# Every land's files.
	for land in SoundScore.lands():
		_check(SoundScore.has(SoundScore.sting(land)), "%s has a boss's fall" % land)
		_check(SoundScore.has(SoundScore.sting(land, true)), "%s has its god's fall" % land)
		for lit in range(1, SoundScore.OMENS + 1):
			_check(SoundScore.has(SoundScore.sting(land, false, lit)), "%s has the omen of brazier %d" % [land, lit])
		_check(SoundScore.sting(land, false, 9) == SoundScore.sting(land, false, SoundScore.OMENS), "more braziers than four play the whole omen")
		_check(SoundScore.has(SoundScore.camp_tune(land)), "%s has a camp tune" % land)
	_check(SoundScore.has(SoundScore.LULLABY), "the Helper's lullaby exists")
	_check(SoundScore.sting(&"") == &"" and not SoundScore.has(&""), "no land, no sting")
	# Every region's music belongs to a land, so its bosses' falls find their sting.
	var dir := DirAccess.open("res://data/world/regions")
	for file in dir.get_files():
		if file.ends_with(".tres"):
			var region := load("res://data/world/regions/" + file) as WorldRegion
			_check(SoundScore.land_of(region.music) != &"", "the region %s plays a land's music (%s)" % [region.id, region.music])
			if region.civilians and region.god == null:
				var alive := WorldAlive.new(WorldGenerator.generate(region, 21, 1, 3))
				var players := 0
				for t in alive.things:
					if t.get("job", &"") == WorldAlive.MUSICIAN:
						players += 1
				_check(players > 0, "a camp of %s has a musician" % region.id)
	_check(is_equal_approx(SoundScore.heard(0.0, 100.0), 1.0) and SoundScore.heard(100.0, 100.0) == 0.0 and SoundScore.heard(300.0, 100.0) == 0.0, "a tune fades with distance")
	_check(SoundScore.heard(20.0, 100.0) > SoundScore.heard(60.0, 100.0), "nearer is louder")


## A boss's fall holds the music back until its sting is over, a tune stops when nobody asks for it,
## and a Perfect parry rings in the key of the music.
func test_fall_and_tunes() -> void:
	_check(SoundPlayer.fall_back(&"", &"crypt", false) == &"crypt", "after a sting the track that was playing comes back")
	_check(SoundPlayer.fall_back(&"courtyard", &"", true) == &"courtyard", "a second fall keeps the track already waiting")
	_check(not SoundPlayer.tune_dropped(1000, 1000 - SoundPlayer.TUNE_WATCH_MSEC), "a tune asked for a moment ago plays on")
	_check(SoundPlayer.tune_dropped(1000, 999 - SoundPlayer.TUNE_WATCH_MSEC), "a tune nobody asks for any more stops")
	# The ring: the director's cue is tuned by the player, anything else passes through.
	var plain := SoundPlayer.tuned(&"hit_blunt_h", 1.1, &"crypt")
	_check(plain.sound == &"hit_blunt_h" and is_equal_approx(plain.pitch, 1.1), "an ordinary sound is itself")
	var one := SoundPlayer.tuned(StringName(SoundPlayer.RING_PREFIX + "1"), 1.0, &"crypt")
	var five := SoundPlayer.tuned(StringName(SoundPlayer.RING_PREFIX + "5"), 1.0, &"crypt")
	_check(_bank.has(one.sound) and _bank.has(five.sound), "a ring is a tone of the bank")
	_check(five.sound != one.sound or five.pitch > one.pitch, "the fifth ring of a streak is higher than the first")
	var other := SoundPlayer.tuned(StringName(SoundPlayer.RING_PREFIX + "1"), 1.0, &"graveyard")
	_check(not is_equal_approx(other.pitch, one.pitch) or other.sound != one.sound, "another track's key, another note")
	# The director rings it with every Perfect parry, by the parrier's streak.
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(PLAYER, Vector2i(-100, 0), 0)
	sim.add_fighter(DUMMY, Vector2i(100, 0), 4)
	sim.fighters[1].perfect_streak = 3
	sim.step([SimInput.new()] as Array[SimInput])
	var cues := SoundDirector.new().cues(sim, [{"type": "parry", "perfect": true, "target": 1, "attacker": 0, "defense": 0}] as Array[Dictionary])
	var names: Array = cues.map(func(c): return c.sound)
	_check(&"parry_perfect" in names, "a Perfect parry clangs")
	_check(StringName(SoundPlayer.RING_PREFIX + "3") in names, "and rings the third note of its streak (%s)" % [names])
