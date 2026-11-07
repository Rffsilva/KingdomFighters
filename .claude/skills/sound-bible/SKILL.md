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

## Never changes
- **Made from code** by our own tools (`tools/gen_audio.py`, `tools/audio/`). No recordings or outside generators in the pipeline (a change to this is Ricardo's call: ask first).
- **The sim stays silent.** Sound is view side (`SoundDirector` reads the step's events), so rollback, replays and Online stay deterministic. A sound may never change frame data or timing.
- **Data driven**: sounds are picked by category (`SoundMap` from element, shape, poise), never listed per Skill or weapon. A new element, shape or race gets its sounds in the library and `tests/test_sound.gd` keeps it so.
- **Readable first**: a sound tells the player something (a hit landed, a guard broke, a boss is winding up, a Perfect parry). Danger cues (wind ups, boss moves, low Health) win the mix over decoration.
- **Works in the web build and on small speakers**: buses live in `default_bus_layout.tres` (runtime buses are silent in the browser); the weight must be heard on a laptop or phone (see the body band rule).

## Where the sound is set (change the lever, not 200 sounds)
| Lever | File | Reaches |
|---|---|---|
| **Dark building blocks** (2026-11-07, the picked "Grit and dread" style): `body`, `crunch`, `thud`, `rumble`, `sub`, `resonator`, `throat`, `room`, `punch`, `level`, and the style's knobs `DRIVE`, `TOP`, `RT`, `WET` | `tools/audio/dark.py` | every rebuilt recipe (hits so far); new recipes use these |
| **Element layers**: `element(kind, d)` (fire roar and crackle, holy and sacred low choirs, arcane drone, nature wood and leaves, ice glass and wind, lightning zaps over a buzz, ki pressed air), `_impact`, `_choir` | `tools/audio/sfx_lib.py` | every Skill sound: casts, shots, strikes, ground, areas, buffs, heal, Super start |
| Voices: oscillators, noise, filters, `bitcrush`, `finish` | `tools/audio/synth.py` | effects (and music through `synth32`) |
| Recipes per family: `hit`, `swing`, `cast`, `shot`, `strike`, `ground`, `area`, `parry_ok`, `block_ok`, `voice`, `ui`, `jingle`, ... | `tools/audio/sfx_lib.py`, jingles in `sfx32.py` | one family each |
| Finish: room tails (`ROOMS`), the sub layer under heavy blows (`SUBS`, 32 to 110 Hz sines), trim, soft ceiling | `tools/audio/sfx32.py` `polish` | every effect |
| Mix per group (swing, hit, defense feedback, UI) | constants at the top of `scripts/game/sound_director.gd`, `sound_player.gd` | levels in play |
| Which sound plays | `scripts/game/sound_map.gd`, `data/audio/sound_map.tres` (overrides, `voiced_races`), `SoundDirector` (when: an attack's sound is on its first active frame) | every action and event |
| Music voices and effects (the dark ones: `marcato` (no low horn in music since 2026-11-07), `war_bass`, `spiccato`, `riser`, `cello`, `dark_choir`, `drone`, `toll`, `low_trem`, `organ`, `pizz`, `pluck_dark`, `bowed_metal`, `music_box`, `low_whistle`, `throat_sing`; drums, loop-aware `reverb`, `chorus`, `ping_pong`) | `tools/audio/synth32.py` | every track |
| Tracks: key, tempo, register, parts, length | `tools/audio/music_lib.py` (one function per track), `master_eq` | one track each |
| Which track plays where | `SoundPlayer.TRACKS`, `SoundPlayer.music(...)` calls (`courtyard.gd`, `dungeon.gd`, `world.gd`, `survivors.gd`, ...), `WorldRegion.music` and `boss_music`, `RaceGod.phase_music`, `SoundPlayer.boss_track` (`boss_<unit id>`) | scenes |
| Player volumes: sliders, defaults, trims, fade in, browser unlock | `scripts/game/sound_player.gd`, Settings' Audio tab | everything heard |

## Rules for every sound effect
1. **Weight lives in the body band, 120 to 600 Hz.** A sine or triangle drop under 100 Hz (the old `thump`) is lost on laptop and phone speakers: it may add to the body, never replace it. Heavier means more body, lower, longer, with saturation (soft clipping) for grit. Measure: `body` in `sound_audit.py` (impacts at least 0.25; the heavy tier more than the light one).
2. **Transients are crunch, not hiss.** The front of a hit is a short (under 5 ms attack) band-limited noise crack around 1.5 to 5 kHz, layered over the body. A 9 to 14 kHz noise sweep alone reads as a toy.
3. **No chip voices on anything physical.** No square-wave blips, chirps, arpeggio sparkles or bit crushing on hits, swings, blocks, parries, statuses, voices or Skills. Metal is an inharmonic resonator (partials like 1, 2.76, 5.40, 8.93) that falls slightly as it rings; stone and bone are filtered noise bursts and clatter; flesh is a damp low thud. `sound_audit.py recipes` shows each recipe's chip share; new recipes use none.
4. **Harm falls, never rises.** Pitch contours of hits, cries, statuses and enemy Skills go down. Only rewards and menus may rise, and then in a minor or modal shape, not a major arpeggio.
5. **No bright major sparkles.** Holy and ice are not C-major chimes: holy is a low choir or organ swell with a cold shimmer on top; ice is cracking and grinding with a glassy, inharmonic ring; arcane is a dark detuned drone; fire is roar and crackle with low rumble.
6. **Voices are throats, not oscillators.** Cries are shaped noise through formants (vowel filters) with a low fundamental and breath, never a pulse wave. Goblins are high for their race, but rasping, not cute.
7. **Danger is heard before it lands**: a telegraphed move (bosses, `ActionData.telegraphed`) gets a wind up cue at its startup, scaled to the startup length; a boss mechanic gets its own sound.
8. **Menus are quiet and low**: soft wooden or metal clicks, felt more than heard; never a melodic blip; back sits lower than select.
9. **Jingles are stings, not tunes**: low brass, drums, choir, minor or modal. A victory is grim relief (it may end on a major third), never a fanfare in C major.

## Rules for every music track
1. **Minor or darker modes** (aeolian, phrygian, dorian, harmonic minor). No major or mixolydian keys, the courtyard included: it is a haven, so make it melancholy and warm (a hearth in a cold world), not cheerful.
2. **Low register**: the lead's median at or under E5, its top at or under A5 (`sound_audit.py music`: no SHRILL). Leads are cello, low strings (`marcato`), no brass (Ricardo 2026-11-07: "too much trumpet vibe"), low choir, organ, a lone voice, distorted low guitar. No flute, tin whistle, glockenspiel, steel or nylon plucks, electric piano, bells or supersaw leads (no BRIGHTLEAD); bells only as low tolling.
3. **Tempo**: exploration 60 to 100 bpm; fights 100 to 140 with heavy, sparse percussion (war drums, taiko, timpani, low toms). No house grooves, breakbeats, slap bass or four on the floor.
4. **Space and dread**: drones, pedal tones, dissonance (minor seconds, tritones), silence. A long loop: at least 2.5 minutes with sections (A, B, a breakdown), so a 20 minute run does not hear the same 40 seconds 30 times. The open world may leave gaps of ambience between plays.
5. **Loudness**: every track at the same target (`TARGET_LUFS` in `gen_audio.py`, now -14.7), checked with `music_stats.py`. Tracks sit under the effects.

## The current sound and its known problems (review 2026-11-07)

**Picked 2026-11-07:** effects "Grit and dread", music "Dread" (frames in project files `sound-review/frames/`, their scripts beside them). **Rebuilt so far:** every `hit_*` and `hit_super` (body share 0.7 to 0.96, sub under 0.1 except `hit_super`, no flags; loudness by tier in `sfx_lib.HIT_DB`; no `SUBS` layer under hits any more); every `swing_*` (`dark.swish`, a noise band sliding down, under the hits by `SWING_DB`) and the defense and feedback sounds (`guard_raise`, `block_*`, `parry_*`, `deflect`, `armor_clang`, `barrier_*`, `thorns_hit`, `stagger`, `dot_tick`, `dodge`, `evade`, `swap`, `ko`), each leveled to its old loudness so the `SoundDirector` mix holds; every race's `pain_*` and `death_*` (`dark.throat` per race in `sfx_lib.VOICES`, darker for bigger races by `VOICE_TOP`; demons sing two voices, dragonkin hiss first, skeletons are bones and a hollow wind) and `bones_*`; every Skill sound from `element` layers (strikes and bursts land at once: they play when the thing appears), the Super start a dark choir swelling into a blow. Then statuses, gold, potions, chests, gates, the Blacksmith, the menus (wood and stone knocks, a deep toll for start) and the jingles (`sfx32.jingle`: low horns, dark choir, timpani; a win ends on a bare major third). Telegraphed moves wind up (`windup_*`, `SoundDirector.windup_sound`). **Every effect is rebuilt (2026-11-07): the chip blocks are deleted and `sound_audit.py recipes` reads 0% chip voices.** Rooms are in the recipes; `sfx32.ROOMS` and `SUBS` only touch the jingles and the gem sounds' polish. The bank's cap is 5 MB (`test_bank_has_the_sounds`). Every boss gets a theme from its personality, and the gods' music is godlike (Ricardo, 2026-11-07).

Measured by `tools/sound_audit.py`; full table in `/mnt/project-files/sound-review/2026-11-07/catalog.md`.
- **Effects are built from chip voices**: 163 of 425 voice calls in `sfx_lib.py` are square waves, blips, arpeggios or bit crushing (38%); UI, gold, heal and the gate chime are 100% chip, voices 60%, parries 58%.
- ~~**Heavy hits have the least punch you can hear**~~ (fixed 2026-11-07 for hits, blocks, parries and the KO): `hit_*_h` puts 68% of its energy under 100 Hz and only 17% in the body band (light hits: 30%). On a laptop the heavy hit is a hiss and nothing. Same for `block_ok` (sub 71%, body 14%) and `hit_super`. The levers: `thump` (a triangle drop from G2 to G1, 98 to 49 Hz), the `SUBS` layer in `sfx32.py` (sines from about 100 down to 32 to 45 Hz) and `hit`'s high `crack` (noise sweeping 9 to 3.5 kHz), with `bitcrush` on heavy hits.
- **Pitched pings in hits**: medium and heavy hits carry a tone around 1 to 1.1 kHz from `flavor`'s blips; parries, chest, gold and blink sit at 2 to 2.3 kHz with a high share of energy above 2.5 kHz.
- **Major sparkles**: `flavor` builds holy (C6 G6 E7), ice (E7 C7 G6 E6 C6), sacred (root, fifth, octave) and arcane (E5 B5 G5 E6) as arpeggios; the Perfect parry ends on a rising major chime; the victory, round win and level up jingles are C and G major arpeggios.
- **Cries are square waves**: human pain is a pulse wave at A4, goblins a pulse screech at E5 with a 28 Hz wobble.
- ~~**No wind up cues**~~ (fixed 2026-11-07): telegraphed moves with 14+ ticks of startup and the mechanics that are not actions (`WorldCues`) warn first.
- **Music (rewritten 2026-11-07, #814 to #819)**: all 13 area and dungeon tracks in dark modes, 2:20 to 2:40 loops, low horn / cello / low whistle / dark choir leads (no audit flags; the Scrapmoor has two near-silent stretches); a theme for each of the 34 bosses (field bosses by their regions' briefs in `WorldRegion.boss_music`, dungeon bosses as `boss_<unit id>` through `SoundPlayer.boss_track`) and godlike gods (`boss_morwen`, `ember_zulvahar`, `boss_skrabba`, Gor'Thak's `gorthak_1` to `_5` per phase). Known problems: nothing has been heard by Ricardo yet (listening files in project files `sound-review/passes/7` to `13`); the briefs' Health-driven layers are not possible yet (a todo); the music is about 37 MB of the web download; troll and dragonkin gods have no music until they are built. **Ricardo's first listen (2026-11-07): "too much trumpet vibe", wants more bass and adrenaline for bosses, the gods "flat"**: the horn became `marcato` everywhere and every boss and god theme gets the fight layer (`fight()`: double time under 90 bpm, a bass ostinato, a war-drum backbone, risers and builds). Accepted the same day ("sounds way better"). Fight music rule: **a boss theme drives** (a bass ostinato in 8ths or 16ths, at least ~100 bpm of pulse, builds into its full sections); no brass leads. Levers for the whole score: `fight()`, `OSTINATO`, `BACKBONE`, `FIGHT_STYLE`, `HIGH_LIFT` (air, off), `LOW_CUT` (the low shelf), `Track.drum_low` (drums under 90 Hz), the voices in `synth32`.
- **Volume (fixed 2026-11-07)**: a Master slider; sliders follow loudness (`VOLUME_CURVE` 2: half is -12 dB); music 10 dB under the effects (`MUSIC_TRIM_DB`), on by default at 30% (about -31 dB with the Master at 80%), the first track fading in over 4 s. Keep new defaults at or under that level; `test_volumes_start_quiet` checks it.
- **Silent no more (2026-11-07)**: the systems have sounds (`tools/audio/sfx_world.py`: stings by rarity, quest, Skill learned, Weapon Master, book, Quartermaster, bounties, tombstone), `ui_back` and `ui_start` are hooked, the field bosses' and gods' mechanics warn before they land (`WorldCues`), nine ambience beds play on their own bus (`tools/audio/ambience.py`) with one-shots from drawn things (`AmbienceEmitters`), swings and hits spread a little (`SoundDirector`), and the effects are 32 kHz with the music widened (`music_lib.widen`). Still to hear: all of it, on real speakers and headphones.

## Checklist for any new sound or track
1. Read this skill and [create-sound](../create-sound/SKILL.md).
2. Make it through the lever that owns it: a new building block or recipe change, never a one-off level or pitch in game code.
3. Render it (`python3 tools/gen_audio.py --sfx` or `--music <track>`), then measure it ([sound-audit](../sound-audit/SKILL.md)): no new flags, and the family's numbers move toward the rules above.
4. Make an audition file (before and after) Ricardo can play on his phone, and attach it. Ricardo judges by ear; numbers never replace that.
5. **When Ricardo flags one sound, generalize** (his rule): find the building block, `flavor` branch, recipe or voice it shares, fix it there, and check every other sound that uses it; name in the reply what else changed.
6. For a review of all of it, use [sound-review](../sound-review/SKILL.md); to try a new direction, [sound-frames](../sound-frames/SKILL.md); to roll a direction out, [resound-pass](../resound-pass/SKILL.md).
