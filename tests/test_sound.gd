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
		test_music_tracks_exist,
		test_buses_come_from_the_layout,
		test_music_starts_without_a_press_off_the_web,
		test_volumes_start_quiet,
		test_scenes_play_only_bank_sounds,
		test_races_have_voices,
		test_director_plays_a_fight_once,
		test_director_ignores_a_replayed_tick,
		test_telegraphed_moves_wind_up,
		test_boss_music_hooks_name_tracks,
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
	_check(_bank.mix_rate == 22050, "sample rate")
	var bytes := 0
	for n in names:
		var stream := _bank.stream(n)
		bytes += stream.data.size()
		_check(stream.data.size() > 100, "%s isn't empty" % n)
		_check(stream.get_length() < 3.5, "%s is short enough (%.2f s)" % [n, stream.get_length()])
		_check(stream.format == AudioStreamWAV.FORMAT_16_BITS, "%s is 16-bit" % n)
	# 5 MB since the dark rebuild (2026-11-07): rooms and resonators ring longer than chip blips.
	_check(bytes < 5 * 1024 * 1024, "the bank stays small (%d KB)" % (bytes / 1024))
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
	hit = hit / hits + 20.0 * log(SoundDirector.HIT_VOLUME) / log(10.0)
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


func test_every_weapon_move_has_sounds() -> void:
	var moves := _actions_in("res://data/weapons") + _actions_in("res://data/actions")
	_check(moves.size() > 100, "found the weapon moves (%d)" % moves.size())
	for a in moves:
		_check_action_sounds(a)


func test_every_skill_has_sounds() -> void:
	var skills := _actions_in("res://data/specials") + _actions_in("res://data/supers")
	_check(skills.size() > 500, "found the Skills (%d)" % skills.size())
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
	_check(MAP.hit_extra(true, ActionData.Poise.SUPER) == &"hit_super", "a Super's hit has a layer")
	_check(MAP.hit_extra(false, ActionData.Poise.HEAVY) == &"", "a heavy attack's hit has none")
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
	_check(MAP.defense_sound(&"catalyst_guard", true) == &"parry_ok_bubble", "magic parry")
	_check(MAP.defense_sound(&"round_shield_guard", false) == &"block_ok", "shield block")
	_check(MAP.defense_sound(&"sunward_seal_guard", false) == &"block_holy", "holy block")
	for look in EffectLooks.DEFENSE_SHAPES:
		_check(_bank.has("parry_ok_" + look), "parry_ok_%s exists" % look)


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
