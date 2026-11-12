---
name: create-sound
description: How to make one new sound effect, jingle, cry, ambience or music track for Kingdom Fighters in the game's own pipeline (recipes in tools/audio rendered by gen_audio.py into the bank and the .ogg tracks) and hook it into the game (SoundMap, SoundDirector, SoundPlayer, the gallery, tests, docs), following the dark direction of the sound bible. Use whenever something new needs a sound or a track, or a sound is replaced.
---

# Create a sound

Read [sound-bible](../sound-bible/SKILL.md) first: the direction and the rules every sound must meet. The system is described in [docs/design/audio.md](../../../docs/design/audio.md).

## A sound effect
1. **Does it need its own sound?** Weapon attacks and Skills are sounded by their data (`SoundMap`: element, shape, poise). Only a new element, effect shape, race, event or station needs a recipe.
2. **Recipe**. **A combat sound** (a hit, blast, aftermath, kill, swing, block, parry, strike, area, ground, shot, cast, wind-up or Super start: anything a blow or a Skill makes) **is made from CC0 recordings since 2026-11-12**: a recipe in `tools/audio/sfx_sampled.py`, listed in its `recipes()`, layered from clips in `tools/audio/samples/` with the blocks of `sampled.py` (a new clip: the sound bible's "Combat sounds are recordings", `sample_cut.py` and `SOURCES.md`), its length and blow loudness added to `sampled_targets.json` by hand (copy a sibling's: the director's mix is tuned on them), and the direction's differences read from `sampled.profile()`, never hard-coded. Everything else: a function in `tools/audio/sfx_lib.py`, listed in `recipes()`, built from the building blocks at the top of the file (and new ones there if a family needs them: a block used by one sound is a recipe, not a block). Follow the bible's effect rules: body in 120 to 600 Hz, a crunch transient, falling pitch on harm, no chip voices (`pulse`, `blip`, `arp_up`, `bitcrush`) on anything physical, resonators for metal, formant noise for throats. Deterministic: noise is seeded by the sound's name.
3. **Finish**: `sfx32.polish` adds the room tail and sub layer by prefix rules (`ROOMS`, `SUBS` tables); add a rule there for a new family rather than finishing by hand.
4. **Render**: `python3 tools/gen_audio.py --sfx` (rewrites `audio/sfx.bank` and `docs/content/sound-list.md`).
5. **Measure and listen**: `python3 tools/sound_audit.py sfx --all | grep <name>` (no flags for its kind), `python3 tools/sound_audit.py audition <file>.mp3 --names <name>` for Ricardo.
6. **Play it**: from data through `SoundMap` (an element, shape or `hit_overrides` / `status_sounds` entry in `data/audio/sound_map.tres`), from a sim event in `SoundDirector._event_cues`, or from a scene with `SoundPlayer.sfx(&"name", volume)`. Never from `scripts/sim/`. Levels per group are `SoundDirector`'s constants; don't stack a level in the recipe.
7. **Test and gallery**: `tests/test_sound.gd` (elements, shapes, races, levels) covers category sounds; a name a scene plays must exist in the bank (`grep` it, the bank has no fallback). The Settings Sound gallery lists every bank sound by itself.

## A sound for a system, a warning or a world one-shot
Systems and warnings live in `tools/audio/sfx_world.py` (built from `dark.py` and the element layers, level with `dk.level`; a reward ends on a bare third or a toll, never a major fanfare; nothing rises in pitch: the audit flags CHEERY). Hook it:
- a **system** (an NPC counter, a reward, a pickup): `SoundPlayer.sfx(&"name")` where it happens (`test_scenes_play_only_bank_sounds` finds a name that is not in the bank; a name picked at run time, like a sting by rarity, needs its own test line);
- a **warning for a boss mechanic**: a row in `WorldCues.EVENTS` (the runner's event type) or `WorldCues.STRIKES` (a god strike kind: the sim sends `strike_warn` when a blow is called) with the sound, volume and pitch; a long wind-up reuses `windup_s/m/l`, a new family gets a `cue_*` in `sfx_world.cue()`. `test_sound` fails for a god strike kind that has no row;
- a **one-shot of something drawn** (`amb_*`): `AmbienceEmitters.add(pos_px, &"amb_x", every_ticks, volume)` from the scene that draws the thing, or `add_anywhere` for a drip. They are quiet by themselves (-20 to -26 dB) and fade with distance;
- an **ambience bed**: a branch in `tools/audio/ambience.py` `bed()` and its name in `BEDS` and `SoundPlayer.BEDS`; keep every slow movement a whole number of cycles per loop (`_cyc`) and every filter on the tiled loop (`_filter`), then `python3 tools/gen_audio.py --ambience <name>`; it plays from the scene's `_ready` with `SoundPlayer.ambience(SoundPlayer.bed_for(id, theme))`.

## A cry for a race
`voice()` / `_beast_voice()` in `sfx_lib.py` (pain and death), the race in `voiced_races` (`data/audio/sound_map.tres`); `test_sound` fails until it exists. Throats are formant-filtered noise with a low fundamental, never a pulse wave; a bigger body is pitched down by `SoundMap.voice_pitch`.

## A jingle or sting
`jingle()` in `tools/audio/sfx32.py` with the music voices (`synth32`): low strings, drums, choir, minor or modal; no major fanfares (bible rule 9). Short: 1 to 3 seconds. The music ducks under it (`SoundPlayer.duck_music`).

## A music track
1. A function in `tools/audio/music_lib.py`, listed in `_build()`, and a line in the module docstring's table (`name  key mode, bpm. ...`: `sound_audit.py music` reads the key from it). Bars are 16 steps (12 for a waltz or a 6/8: build inside `with bar_of(12):` and pass `steps=12` to the Track). Write melodies in scale degrees with `dmel(bars, tonic, mode)`: a plain degree follows the mode (`MODES`: aeolian, phrygian, dorian, harmonic, locrian, phrygian_dom), an altered one (`b2`, `#4`) is against the major scale, `'` is an octave up, `,` down; each bar adds up to 16. Build the track from sections with `arrange(plan, sections)` (each section: `chords`, `drums`, `parts`); `pulse`, `pad`, `hold_roots`, `beat_arps`, `octaves` make the accompaniment. Give drum-heavy tracks `drum_low=0.2` (the drums' weight goes to the band phones play).
2. Follow the bible's music rules: minor or darker modes, the lead's median at or under E5, dark low voices, tempo by use, sections and at least 2.5 minutes of loop, drones and space; and rules 8 to 12 (2026-11-11): no struck voice out of tune (a pitched hit is the drum bars' `a`, a handpan in the track's key; never `bell` or `anvil`), beds under the tune (a new held voice gets a line in `music_lib.BED`), not muffled, and drums: write the track's own drum part, the shared frame drum and shaker are added by `percuss` on the beat.
3. `python3 tools/gen_audio.py --music <name>` (brought to the loudness target), then `python3 tools/sound_audit.py music` (no BRIGHTKEY, SHRILL or BRIGHTLEAD), `python3 tools/sound_audit.py mix <name>` (exit 0) and `python3 tools/audio/music_stats.py` (seam under 0.1).
4. Hook it: `SoundPlayer.TRACKS` (with its gallery line), the scene's `SoundPlayer.music(&"name")` (a dungeon theme's track is named by its id, a region by `WorldRegion.music`). `test_sound` fails when a region's music or boss hook or a god's phase names a track that is missing or unlisted.
5. Gotcha: long audio must be stream playback on web; sample playback decodes the whole file into memory (a 55 MB buffer for one track, 2026-11-12). `SoundPlayer._music_player()`, `_bed_player()` and `_tune` already set `PLAYBACK_TYPE_STREAM`; any new player for a track, bed or other long audio must too (`test_long_audio_streams`).

## A land's track (signature and air, 2026-11-10)
A track whose name starts with one of `music_lib.LAND_TRACKS` belongs to that land: `sign()` gives the part you wrote for `s32.marcato` (or, with no marcato, `s32.cello`) to the land's signature instrument and sets the hall's damping (`HALLS`). So write a land's lead for `marcato` and it comes out on the right voice; to place the signature yourself, give a channel the voice (`s32.gurdy`, ...) and `sign()` leaves the track alone. Name a new boss theme so `land_of` finds it, or add its name to `LAND_TRACKS`. Then `python3 tools/sound_audit.py lands` (exit 0: no NOSIGN, no BORROWED).

**A new signature voice** (a new land): a function in `synth32.py` beside the six, dark (under about 2.6 kHz), with a character the others lack (how the note starts, how it is held, what noise is in it); a plucked voice must pluck again while a long note is held; no struck voice with out-of-tune partials (it reads as cow bells: Ricardo, 2026-11-10). Add it to `SIGNATURE_GAIN` at 1.0, run `python3 tools/audio/signature_check.py` and write in the gain it prints (a little under for a plucked voice); add the land to `SIGNATURE`, `HALLS` and `LAND_TRACKS`; `signature_check.py --demo out.mp3` is the listening file. Rerender every track of the land (four jobs side by side: `python3 tools/gen_audio.py --music a b c &`).

## The tune, a sting, a camp tune (2026-11-11)
1. Read "The tune" in [sound-bible](../sound-bible/SKILL.md) and "One tune through the whole game" in [audio.md](../../../docs/design/audio.md).
2. **A boss that falls** plays `SoundPlayer.fall(SoundScore.sting(land, is_god, braziers_lit))` from its scene, before the scene asks for the next music (which then waits for the sting). No file to add for a dungeon or Survive boss: the land's `fall_<land>` is used.
3. **A new land**: rows in `BEND`, `LAND_OCTAVE`, `LAND_AREA`, `GOD_THEME`, `FIELD_BOSSES`, `CAMP_BPM` and `WEAVE_BARS` (bars where the area track sits on its tonic and the lead rests), then `python3 tools/gen_audio.py --music <its tracks>` and `--theme`; a camp purpose for its musician in `WorldAlive`.
4. **A new one-shot or looped tune that is not music**: build it like `_sting` / the camp tunes (returned by `stings()` / `tunes()`), so `--theme` renders it into `audio/theme/` and `theme_check.py` knows it. One-shots play through `SoundPlayer.fall`, loops by distance through `SoundPlayer.tune(name, volume)`.
5. `python3 tools/audio/theme_check.py` (exit 0), `tests/test_sound.gd`, and a listening file with `--demo`.

## The space of a place (2026-11-10)
`data/audio/spaces.json`: a new ambience bed goes in `beds`, a new open world region in `regions` (`test_space` fails without it; a god's arena is the `hall` by itself), a new family of loud sounds in `carry` (and `ring` when it is steel). A new space is a row in `spaces` (`taps` and a `tail` or null), then `python3 tools/gen_audio.py --space` and commit `audio/space/` with its `.import` files (run `godot --headless --path . --import`). A scene whose place is not its bed's calls `SoundPlayer.space(...)` after `SoundPlayer.ambience(...)` (the bed sets the space, so the order matters). Listen: `python3 tools/sound_audit.py space out.mp3 --names hit_blunt_h,parry_ok`.

## A boss or god theme
Every boss has its own theme from its personality (Ricardo, 2026-11-07), 60 to 96 s; a god's is godlike, 2:30 or more.
- Read the boss's music brief (the region's design doc: barrowfields.md, ember-marches.md, orc-lands.md; or bosses.md for its nature) and turn each idea into a part: an instrument for its nature, a rhythm for its mechanic, a section for its phases.
- A **dungeon boss**: `theme(name, bpm, key, mode, mel, chords, lead, drums, colors, plan)` in `_dungeon_bosses()`, named `boss_<unit id>`; `SoundPlayer.boss_track` finds it for the boss room (`dungeon.gd`) and Survive's last boss. A **field boss**: a track function, named in its region's `boss_music` (boss id to track). A **god**: the region's `music` and `boss_music` for the god's unit, or one track per phase in `RaceGod.phase_music`.
- Godlike: a full choir (`dark_choir` low and `choir` high), horns doubled with `octaves()`, an organ, great drums, a long hall (`rt60` 4 or more).
- Dynamic parts of a brief (a voice more at a Health threshold, music stopping on a mechanic) cannot be switched yet: write the loop so it has them as sections, and note the rest in docs/todo.md ("Boss music layers").
- **Fight music drives** (Ricardo, 2026-11-07: "more bass, more adrenaline", no "trumpet vibe"): every boss and god track goes through `fight()` (`_fights` does it for any track named `boss`, `boss_*`, `ember_*` but `ember_forge`, `gorthak_*`; name a new one so, or call `fight` yourself). Pick its ostinato in `FIGHT_STYLE` (drive, gallop, pound, stomp; a 6/8 is six), add a god to `GODS`. Write the theme with quiet bars (an intro, a breath) and full bars: the layer builds from them. No brass leads: `marcato` for low strings, `cello`, `dark_choir`.
- Mind the download: each 75 s theme is about 0.5 MB.
5. A 60 second excerpt for Ricardo: `ffmpeg -t 60 -i audio/music/<name>.ogg <file>.mp3`.

## Before calling it done
Run the [add-anything](../add-anything/SKILL.md) sound line, commit `audio/` and `docs/content/sound-list.md`, update audio.md's tables, and attach the listening file to the reply.

- A hit, blast, aftermath, kill or Super start belongs to the impact ladder's rungs: see [impact-pass](../impact-pass/SKILL.md).
