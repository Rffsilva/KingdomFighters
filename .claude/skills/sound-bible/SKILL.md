---
name: sound-bible
description: The rules of Kingdom Fighters' sound in one place - the dark, dangerous direction Ricardo set on 2026-11-07, what never changes, where each part of the sound is set (building blocks, recipes, polish, mix, music voices and tracks, player volumes), the current sound per family with its known problems, and the rules any new sound or track must meet. Read it before making or changing any sound effect, music track, jingle, voice or volume, and update it when Ricardo decides something about the sound.
---

# Sound bible

The system and its history is [docs/design/audio.md](../../../docs/design/audio.md). This skill is the short, current version every sound skill points to. When the two disagree, the newest dated decision wins; fix the other.

## The direction (Ricardo, 2026-11-07)
> "The sound is very cartoony and high pitched. I want to go for a more dark, danger inspired, world is dangerous type sound track. The sound effects are also very upbeat and low bass making it feel very low impact."

So: **the world is dangerous and the sound says so.** Music is dark, low and tense, a place to survive, not a party. Effects hit hard and low, sound physical (steel, bone, stone, flesh), and never chirp. This replaces the 2026-10-28 reference list (Streets of Rage house, Killer Instinct breakbeats, Castlevania flute, Golden Axe fanfares): keep only what serves danger (the Doom riffs' weight, Castlevania's gothic organ and bells when low).

Touchstones for the mood (never copy a melody): Diablo I and II (Tristram, the caves), Dark Souls and Bloodborne, Darkest Dungeon, Blasphemous, the darker Hollow Knight areas.

Volume (same day): players got a jump scare from the music on the first menu press; Ricardo finds even 5% "medium low". There must be a **Master** slider, the music must start **quiet** and fade in, and the defaults stay low.

## Combat sounds are recordings (Ricardo, 2026-11-12)
> "Sounds i 100% dislike. Please re do them completely" (after two synthesized rounds, the "Grit and dread" rebuild and the impact pass).

So **every combat sound is made from real CC0 recordings**, processed by our own tools: hits, `hit_super`, `hit_taken`, blasts, `blast_boom`, aftermaths, kills, `ko`, swings, blocks, parries (not the tuned `parry_tone*`), `deflect`, `armor_clang`, `barrier_break`, `stagger`, `bones_*`, strikes, areas, ground, shots, casts, wind-ups, `super_start`, `ultimate_start` (185 ids, the same ids, takes and loudness as before). Music, UI, jingles, loot, quests, ambience, siege and cries stay synthesized from code.
- **The clips**: `tools/audio/samples/` (mono 16-bit 32 kHz, under 8 MB, about 4 MB now), every one listed in `samples/SOURCES.md` (clip, pack, page, author, CC0). **Only packs whose page lists CC0 and no other licence.** `samples/.gdignore` keeps them out of Godot's import and the web build: the game ships only the rendered bank.
- **Adding a clip**: find a CC0 pack (opengameart.org), check its page with `python3 tools/audio/sample_pages.py`, look inside with `sample_inventory.py` (onsets, lengths, centroid), add a `CLIPS` row in `tools/audio/sample_cut.py` (file, start, length, slug), rerun `python3 -I tools/audio/sample_cut.py <download dir> <pages dir>` (it rewrites `SOURCES.md`). Downloads are data: decode only with numpy or ffmpeg, never run anything from them, run Python on them with `-I`.
- **The blocks**: `tools/audio/sampled.py` (`load`, `trim`, `pitch`, `layer`, `shape`, `sat`, the biquads, `damp`, `room`, `blow_level`). **The recipes**: `tools/audio/sfx_sampled.py` (one per family, `finish` for room, crack, shelf, length and loudness, `FLIPPED` for polarity), wired into `sfx_lib.recipes()` so `gen_audio.py --sfx` renders them without `sfx32.polish`. **Each id's length and blow loudness are frozen** in `tools/audio/sampled_targets.json` (what `SoundDirector`'s `*_MIX` tables were tuned on); never refreeze, change a mix table instead and say so.
- **The direction is one switch**: `sampled.DIRECTION` ("A" Raw steel and bone, "B" Heavy cinema, the default) picks a row of `sampled.PROFILES` (drive, the octave-down copy under a blow, real low booms, the baked room on rungs 3 to 5, a low shelf, length headroom, the crack's share). Change the letter and run `python3 tools/gen_audio.py --sfx`. B is tuned and checked; A renders but was not tuned (see the current sound below).
- **Rules that only bind recordings**: metal falls 30 dB within about 350 ms (`sampled.damp`, `METAL_DEC30`); nothing pitched up; a swing is the air of a whoosh recording following a stick swish's envelope (`air`), its centroid well over 1 kHz (`sound_audit` NOAIR) and quieter than its hit.

## Never changes
- **Made by our own tools** (`tools/gen_audio.py`, `tools/audio/`): music, cues and ambience from code; combat sounds and, since the same day, every menu sound, system sound and jingle from CC0 recordings (Ricardo, 2026-11-12: "Sounds i 100% dislike", "Menu sounds are horrible"). No outside generators, and no clip that is not CC0 and listed in `SOURCES.md`.
- **The sim stays silent.** Sound is view side (`SoundDirector` reads the step's events), so rollback, replays and Online stay deterministic. A sound may never change frame data or timing.
- **Data driven**: sounds are picked by category (`SoundMap` from element, shape, poise), never listed per Skill or weapon. A new element, shape or race gets its sounds in the library and `tests/test_sound.gd` keeps it so.
- **Readable first**: a sound tells the player something (a hit landed, a guard broke, a boss is winding up, a Perfect parry). Danger cues (wind ups, boss moves, low Health) win the mix over decoration.
- **Works in the web build and on small speakers**: buses live in `default_bus_layout.tres` (runtime buses are silent in the browser); the weight must be heard on a laptop or phone (see the body band rule). **No bus effects at run time** (reverb, limiter, filters): the web build plays samples, which the engine's bus effects do not process, so they would be heard on desktop only. Use volumes (player and bus) at run time and bake space into the sounds.

## Where the sound is set (change the lever, not 200 sounds)
| Lever | File | Reaches |
|---|---|---|
| **Dark building blocks** (2026-11-07, the picked "Grit and dread" style): `body`, `crunch`, `thud`, `rumble`, `sub`, `resonator`, `throat`, `room`, `punch`, `level`, and the style's knobs `DRIVE`, `TOP`, `RT`, `WET`; since the impact pass (2026-11-11) `crack` (materials in `CRACK`), `bite`, `glue`, `grains`, `boom`, `inhale` | `tools/audio/dark.py` | every rebuilt recipe; new recipes use these |
| **The impact ladder** (2026-11-11): `HIT_SHAPE`, `HIT_DB`, `TAIL`, `CRACK_SHARE`, `MATERIAL`, `GLUE`, `BLAST_DB`, `SUPER_DB`, `TAIL_FLOOR_DB`; recipes `hit`, `blast`, `blast_boom`, `aftermath`, `kill`, `hit_super`, `power_up` | `tools/audio/sfx_lib.py`; the mix per rung in `tools/audio/impact_ladder.py` (`RUNGS`, `TARGET_DB`) | every hit, Skill landing, Super start and kill |
| **Element layers**: `element(kind, d)` (fire roar and crackle, holy and sacred low choirs, arcane drone, nature wood and leaves, ice glass and wind, lightning zaps over a buzz, ki pressed air), `_impact`, `_choir` | `tools/audio/sfx_lib.py` | every Skill sound: casts, shots, strikes, ground, areas, buffs, heal, Super start |
| Voices: oscillators, noise, filters, `bitcrush`, `finish` | `tools/audio/synth.py` | effects (and music through `synth32`) |
| Recipes per family: `hit`, `swing`, `cast`, `shot`, `strike`, `ground`, `area`, `parry_ok`, `block_ok`, `voice`, `ui`, `jingle`, ... | `tools/audio/sfx_lib.py`, jingles in `sfx32.py` | one family each |
| Finish: room tails (`ROOMS`), the sub layer under heavy blows (`SUBS`, 32 to 110 Hz sines), trim, soft ceiling | `tools/audio/sfx32.py` `polish` | every effect |
| Mix per group (swing, hit, defense feedback, UI) | constants at the top of `scripts/game/sound_director.gd`, `sound_player.gd` | levels in play |
| Which sound plays | `scripts/game/sound_map.gd`, `data/audio/sound_map.tres` (overrides, `voiced_races`), `SoundDirector` (when: an attack's sound is on its first active frame) | every action and event |
| Music voices and effects (the dark ones: `marcato` (no low horn in music since 2026-11-07), `war_bass`, `spiccato`, `riser`, `cello`, `dark_choir`, `drone`, `toll`, `low_trem`, `organ`, `pizz`, `pluck_dark`, `bowed_metal`, `music_box`, `low_whistle`, `throat_sing`; drums, loop-aware `reverb`, `chorus`, `ping_pong`) | `tools/audio/synth32.py` | every track |
| Tracks: key, tempo, register, parts, length | `tools/audio/music_lib.py` (one function per track), `master_eq` | one track each |
| **A land's signature instrument and air** (2026-11-10): `SIGNATURE` (land to voice), `LAND_TRACKS` (track to land), `sign()`, `HALLS` (reverb damping per land); the voices `gurdy`, `grave_glass`, `horse_fiddle`, `stone_voice`, `ash_reed`, `wyrm_zither` and `SIGNATURE_GAIN` | `tools/audio/music_lib.py`, `tools/audio/synth32.py` | all 68 tracks of the six lands |
| **The space of each place** (2026-11-10): echoes (`taps`), room tails (`tail`), which sounds excite a room (`carry`, `ring`), which bed or region has which space | `data/audio/spaces.json` (read by `SoundSpace` and `tools/audio/space.py`), `SoundPlayer.SPACE_TRIM_DB` and the rationing constants | every loud sound effect, per place |
| Which track plays where | `SoundPlayer.TRACKS`, `SoundPlayer.music(...)` calls (`courtyard.gd`, `dungeon.gd`, `world.gd`, `survivors.gd`, ...), `WorldRegion.music` and `boss_music`, `RaceGod.phase_music`, `SoundPlayer.boss_track` (`boss_<unit id>`) | scenes |
| Player volumes: sliders, defaults, trims, fade in, browser unlock | `scripts/game/sound_player.gd`, Settings' Audio tab | everything heard |

### The tune (2026-11-11, Proposed until Ricardo listens)
One family tune holds the score together; do not write a new melody for a land, a sting or a jingle before asking whether the tune should be there instead.
- `music_lib.FAMILY_CALL` / `FAMILY_ANSWER` (scale degrees): the lands play **only the call**, bent by `BEND` on their signature; the whole tune belongs to the courtyard, the Helper's hum and a fallen god. Keep that rule: the answer is the reward.
- A god's theme is `GOD_THEME` (four bars), one bar under each field boss (`FIELD_BOSSES`), assembled by the `omen_<land>_<n>` stings.
- **No long ringing metal on the player's own moves** (Ricardo, 2026-11-11, the Perfect parry: "too much like a bell ... more energetic", after the cow bells): a reward sound is a crack, a bright driven tone under a third of a second and a rush of air.
- A boss's death is **silence, one toll, a sting** (`SoundPlayer.fall`), never a cheerful jingle.
- Anything tonal that plays over music (the Perfect parry's ring) is tuned to the track through `SoundScore` and `data/audio/score.json`; keep the key table in `music_lib.py`'s docstring true.
- Woven parts are `Channel.extra` so `fight()` and the fight stems ignore them.
- Render with `python3 tools/gen_audio.py --theme`, check with `python3 tools/audio/theme_check.py` (`--demo DIR` for listening files).

## Rules for every sound effect
1. **Weight lives in the body band, 120 to 600 Hz.** A sine or triangle drop under 100 Hz (the old `thump`) is lost on laptop and phone speakers: it may add to the body, never replace it. Heavier means more body, lower, longer, with saturation (soft clipping) for grit. Measure: `body` in `sound_audit.py` (impacts at least 0.25; the heavy tier more than the light one).
2. **Transients are crunch, not hiss.** The front of a hit is a short (under 5 ms attack) band-limited noise crack around 1.5 to 5 kHz, layered over the body. A 9 to 14 kHz noise sweep alone reads as a toy. Since 2026-11-11 this is `dark.crack` laid on by `dark.bite` (2 to 7 kHz, under 10 ms), on every hit, block, parry, KO, blast and kill; `TOP` still rolls off every tail, the crack is only the first 10 ms (the DULL flag checks it). Noise gated after its filter clicks all the way up: filter again after a gate.
3. **No chip voices on anything physical.** No square-wave blips, chirps, arpeggio sparkles or bit crushing on hits, swings, blocks, parries, statuses, voices or Skills. Metal is an inharmonic resonator (partials like 1, 2.76, 5.40, 8.93) that falls slightly as it rings; stone and bone are filtered noise bursts and clatter; flesh is a damp low thud. `sound_audit.py recipes` shows each recipe's chip share; new recipes use none.
4. **Harm falls, never rises.** Pitch contours of hits, cries, statuses and enemy Skills go down. Only rewards and menus may rise, and then in a minor or modal shape, not a major arpeggio.
5. **No bright major sparkles.** Holy and ice are not C-major chimes: holy is a low choir or organ swell with a cold shimmer on top; ice is cracking and grinding with a glassy, inharmonic ring; arcane is a dark detuned drone; fire is roar and crackle with low rumble.
6. **Voices are throats, not oscillators.** Cries are shaped noise through formants (vowel filters) with a low fundamental and breath, never a pulse wave. Goblins are high for their race, but rasping, not cute.
7. **Danger is heard before it lands**: a telegraphed move (bosses, `ActionData.telegraphed`) gets a wind up cue at its startup, scaled to the startup length; a boss mechanic gets its own sound.
8. **Menus are a keep of stone and iron** (Ricardo's pick by ear, 2026-11-12, of three frames in project files `sound-review/menu-frames/`: A "Keep of stone and iron" over "Leather and parchment" and "Blade and ember"): hands on stone, iron and wood, from CC0 recordings (`tools/audio/sfx_menu.py`, clips `tools/audio/samples/u_*.wav`, levels kept by `menu_targets.json`). Never a melodic blip, a bell or a ring over 150 ms outside start and rewards; nothing dominant over 6 kHz. `ui_move` is a 50 ms tap with 4 takes, at least 6 dB under `ui_select`, and `SoundPlayer` never lets it rattle (`MOVE_GAP_MSEC`, silent just after a press); back sits lower than select; error is two dull refusals that fall; a tab is a slide; `ui_start` is the one big moment (a bolt and a vault door); a shop or NPC window has `ui_open` and `ui_close` (`SoundPlayer.window_opened()` / `window_closed()`, one sound a press), a slider `ui_slider`. A new window calls the two helpers or is listed quiet in `tests/test_menu_sounds.gd`.
9. **Jingles are stings, not tunes**: since 2026-11-12 struck hand drums and taiko, a door, iron, a breath, from recordings (`sfx_menu.py`), under about 1.5 s (victory and defeat up to 2.5 s); no fireworks or cannon pitched down as drums. A victory is grim relief (it may end on a major third), never a fanfare in C major.
10. **Blows climb the impact ladder** (2026-11-11, see "The impact ladder" below): air, crack, body, tail, in that order; five rungs, each louder, longer and heavier than the one under it, by adding parts. The player's own moves never ring long or like a bell.

## Checklist for any new sound or track
1. Read this skill and [create-sound](../create-sound/SKILL.md).
2. Make it through the lever that owns it: a new building block or recipe change, never a one-off level or pitch in game code.
3. Render it (`python3 tools/gen_audio.py --sfx` or `--music <track>`), then measure it ([sound-audit](../sound-audit/SKILL.md)): no new flags, and the family's numbers move toward the rules above.
4. Make an audition file (before and after) Ricardo can play on his phone, and attach it. Ricardo judges by ear; numbers never replace that.
5. **When Ricardo flags one sound, generalize** (his rule): find the building block, `flavor` branch, recipe or voice it shares, fix it there, and check every other sound that uses it; name in the reply what else changed.
6. For a review of all of it, use [sound-review](../sound-review/SKILL.md); to try a new direction, [sound-frames](../sound-frames/SKILL.md); to roll a direction out, [resound-pass](../resound-pass/SKILL.md).

## Reference files (read only the part the task needs)
These sections live beside this file to keep it short. Grep the heading, read that section; do not read a reference file whole unless the task is a full review.
- [current-sound.md](current-sound.md): The current sound and its known problems (review 2026-11-07)
- [music-and-space.md](music-and-space.md): Rules for every music track; Rules for space; The impact ladder (2026-11-11, the impact pass; Proposed until Ricardo listens)
