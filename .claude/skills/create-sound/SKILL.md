---
name: create-sound
description: How to make one new sound effect, jingle, cry, ambience or music track for Kingdom Fighters in the game's own pipeline (recipes in tools/audio rendered by gen_audio.py into the bank and the .ogg tracks) and hook it into the game (SoundMap, SoundDirector, SoundPlayer, the gallery, tests, docs), following the dark direction of the sound bible. Use whenever something new needs a sound or a track, or a sound is replaced.
---

# Create a sound

Read [sound-bible](../sound-bible/SKILL.md) first: the direction and the rules every sound must meet. The system is described in [docs/design/audio.md](../../../docs/design/audio.md).

## A sound effect
1. **Does it need its own sound?** Weapon attacks and Skills are sounded by their data (`SoundMap`: element, shape, poise). Only a new element, effect shape, race, event or station needs a recipe.
2. **Recipe**: a function in `tools/audio/sfx_lib.py`, listed in `recipes()`, built from the building blocks at the top of the file (and new ones there if a family needs them: a block used by one sound is a recipe, not a block). Follow the bible's effect rules: body in 120 to 600 Hz, a crunch transient, falling pitch on harm, no chip voices (`pulse`, `blip`, `arp_up`, `bitcrush`) on anything physical, resonators for metal, formant noise for throats. Deterministic: noise is seeded by the sound's name.
3. **Finish**: `sfx32.polish` adds the room tail and sub layer by prefix rules (`ROOMS`, `SUBS` tables); add a rule there for a new family rather than finishing by hand.
4. **Render**: `python3 tools/gen_audio.py --sfx` (rewrites `audio/sfx.bank` and `docs/content/sound-list.md`).
5. **Measure and listen**: `python3 tools/sound_audit.py sfx --all | grep <name>` (no flags for its kind), `python3 tools/sound_audit.py audition <file>.mp3 --names <name>` for Ricardo.
6. **Play it**: from data through `SoundMap` (an element, shape or `hit_overrides` / `status_sounds` entry in `data/audio/sound_map.tres`), from a sim event in `SoundDirector._event_cues`, or from a scene with `SoundPlayer.sfx(&"name", volume)`. Never from `scripts/sim/`. Levels per group are `SoundDirector`'s constants; don't stack a level in the recipe.
7. **Test and gallery**: `tests/test_sound.gd` (elements, shapes, races, levels) covers category sounds; a name a scene plays must exist in the bank (`grep` it, the bank has no fallback). The Settings Sound gallery lists every bank sound by itself.

## A cry for a race
`voice()` / `_beast_voice()` in `sfx_lib.py` (pain and death), the race in `voiced_races` (`data/audio/sound_map.tres`); `test_sound` fails until it exists. Throats are formant-filtered noise with a low fundamental, never a pulse wave; a bigger body is pitched down by `SoundMap.voice_pitch`.

## A jingle or sting
`jingle()` in `tools/audio/sfx32.py` with the music voices (`synth32`): low brass, drums, choir, minor or modal; no major fanfares (bible rule 9). Short: 1 to 3 seconds. The music ducks under it (`SoundPlayer.duck_music`).

## A music track
1. A function in `tools/audio/music_lib.py`, listed in `_build()`, and a line in the module docstring's table (`name  key mode, bpm. ...`: `sound_audit.py music` reads the key from it). Bars are 16 steps; melodies are `NOTE:steps` tokens that add up to 16.
2. Follow the bible's music rules: minor or darker modes, the lead's median at or under E5, dark low voices, tempo by use, sections and at least 2.5 minutes of loop, drones and space.
3. `python3 tools/gen_audio.py --music <name>` (brought to the loudness target), then `python3 tools/sound_audit.py music` (no BRIGHTKEY, SHRILL or BRIGHTLEAD) and `python3 tools/audio/music_stats.py` (seam under 0.1).
4. Hook it: `SoundPlayer.TRACKS` (with its gallery line), the scene's `SoundPlayer.music(&"name")` (a dungeon theme's track is named by its id, a region by `WorldRegion.music`).
5. A 60 second excerpt for Ricardo: `ffmpeg -t 60 -i audio/music/<name>.ogg <file>.mp3`.

## Before calling it done
Run the [add-anything](../add-anything/SKILL.md) sound line, commit `audio/` and `docs/content/sound-list.md`, update audio.md's tables, and attach the listening file to the reply.
