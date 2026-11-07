# Audio

Sound effects and music in the style of the **32 and 64-bit consoles** (PlayStation, Saturn, N64), with the influences of the 8 and 16 bit days kept: the NES Castlevania games, Streets of Rage and Golden Axe, plus **Doom** (heavy metal riffs, double kick) and **Killer Instinct** (fast electronic rock, breakbeats) for upbeat, energetic fights. Everything is **made from code**: band-limited and detuned oscillators, FM, plucked strings, a choir, brass and strings, sampled-style drums, a chorus, a ping-pong echo and a room reverb. No recordings, no copied melodies; every tune is composed for this game. (Requested 2026-10-24 as 8-bit; moved to 32/64-bit on 2026-10-28, see [decisions.md](../decisions.md).)

## Direction (2026-11-07, Ricardo)

**Dark and dangerous: the world is dangerous and the sound says so.** Ricardo found the sound "very cartoony and high pitched" and the effects "very upbeat and low bass making it feel very low impact". The rules for every new or changed sound and track are the [sound-bible](../../.claude/skills/sound-bible/SKILL.md) skill (it supersedes the 32/64-bit references below where they disagree); `python3 tools/sound_audit.py` measures them (per sound: brightness, body, sub, pitch, rising contour, attack; per track: key, dark and bright degrees, the lead's register and voices; per recipe: the share of chip voices) and makes listening files. The catalog review of 2026-11-07 (every sound with a verdict) is in project files `sound-review/2026-11-07/catalog.md`. Volumes (built 2026-11-07): a Master slider, sliders that follow loudness, and quiet music on by default with a slow fade in (see Settings below).

**Picked 2026-11-07: "Grit and dread" effects and "Dread" music** (from two sound frames each, project files `sound-review/frames/`). Effects are made of the dark building blocks in `tools/audio/dark.py` (a driven low body whose harmonics land in the 120 to 600 Hz band, a crunch rolled off at 3 kHz, a flesh thud, a long rumble and a little sub under heavy blows, metal resonators, formant throats, a stone-hall room); the rollout goes one family per PR, **every hit first** (2026-11-07: `hit_<type>_<l|m|h>` keep their names, each element adds a dark layer instead of a chime: a fire roar and crackle, a low choir and cold shimmer for holy and sacred, a detuned drone for arcane, glass for ice, crackling zaps for lightning, wood for nature; loudness by tier in `HIT_DB`), then **every swing and the defense sounds** (2026-11-07: swings are air sliding down at the weapon's weight, `dark.swish`, under the hits; blocks are a driven body on wood or steel, parries steel rings that fall, the Perfect parry two blades in a dark interval with a rumble, the Barrier glassy and cold, the KO a body going down in the hall). The bank's size cap is 5 MB since then. Music goes to dark modes, a low choir, low horns, drones and distant taiko, and **every boss gets its own theme from its personality, the gods a godlike one** (Ricardo, 2026-11-07).

## How it works

- **The sim stays silent.** `scripts/sim/` never plays anything; the view reads what the sim did and plays sounds, so rollback netcode, replays and replicas stay deterministic. `ArenaView.on_step` (called once after each step the game takes, by every mode) hands the step to a `SoundDirector`.
- **`SoundDirector`** (`scripts/game/sound_director.gd`) turns a step into *cues*: a weapon attack or Skill makes its sound as it comes out (its first active frame, when the swing or projectile appears), parries, dodges and weapon swaps as they start, Supers and Ultimates add a flash as they start, and the sim's events (hit, block, parry, evade, KO, status, damage over time, stagger, heal) each make theirs. Each action is played once by its serial number and each tick once, so a rollback that replays frames makes no second sound. Fighters off screen are quieter (fading over 400 px), so a crowded Online courtyard stays calm.
- **`SoundMap`** (`scripts/game/sound_map.gd`, data in `data/audio/sound_map.tres`) picks the sound from the action's data. **No Skill or weapon is listed by hand**: a new one has a sound the moment it exists, and a test fails if it doesn't.
- **`SoundPlayer`** (autoload `GameSound`, `scripts/game/sound_player.gd`) plays them: a pool of 24 players on the SFX bus, one looping track at a time on the Music bus (crossfaded, so a track carries across scenes), menu sounds on every button, slider and tab, and the saved volumes.
- **`SoundBank`** (`scripts/game/sound_bank.gd`) reads `audio/sfx.bank`, one file of 16-bit mono samples at 22050 Hz (bank version 2; version 1 was 8-bit; no import step, about 4.1 MB; capped at 5 MB). Music is `audio/music/*.ogg`: thirteen stereo tracks (the Scrapmoor's added 2026-11-05: D mixolydian, 104 bpm, tin whistle, plucked strings, a drum with a limp), Vorbis quality 1, about 4.7 MB in all.

## Which sound an action makes

| Action | Sound | Chosen by |
|---|---|---|
| Weapon swing, melee Skill | `swing_<kind>_<l\|m\|h>` | kind: the weapon's (`weapon_swings` in the map: Fists and Dawnfist Wraps punch, the Penitent Lash cracks), the hit's flash (fist, palm, kick, knee, crash), else the element (slash, blunt, pierce, or an element: arcane, holy, fire, nature, ice, sacred, lightning, ki); weight: the action's poise |
| Projectile | `shot_<shape>` (arrow, thrown blades, axes, spinning discs, spears, chains, boulders, beams, tornadoes, crescents, ki, roars, missiles) or `cast_<type>` | the projectile shape (`EffectLooks`), else the element |
| Strike from the sky or below | `strike_<shape>` (pillar, rune, arrow rain, meteor, lightning, flames, thorns, clap) | the projectile shape (speed 0) |
| Ground shape | `ground_<shape>` (roots, fissure, stampede, crawl rune) | the projectile shape |
| Area around the user | `area_<shape>` (19 shapes: quake, nova, spin, frost...) | the area shape |
| Heal, buff, dash | `heal`, `buff_<power\|haste\|ward\|nature\|arcane>`, `dash`, `blink` | what the action does, then its element |
| Super, Ultimate | `super_start` / `ultimate_start` on top, and `hit_super` on its hits | gauge cost |
| Hit | `hit_<type>_<l\|m\|h>` | the element (every type of the art style has one) and the poise of the hit |
| Parry that worked | `parry_ok_<plain\|flash\|bubble\|holy>` | the parry's look (every parry is plain now; the others stay for blocks) |
| Perfect parry, deflect | `parry_perfect`, `deflect` | own sounds (2026-10-30): clang, boom, shockwave and rising chime; a ricochet zing |
| Block | `block_ok`, `block_holy` | the shield or the Seal |
| Dodge, evade, weapon swap | `dodge`, `evade`, `swap` | |
| Magic weight | every `cast_<school>`, `hit_<school>_<tier>` and spell strike (pillar, rune, meteor, lightning, flames, thorns) | built with a low layer (`weighty()` in `tools/audio/sfx_lib.py`): a detuned low voice, a sub drop and a rumble under the bright notes, brought back to the old loudness so magic is heavier, not louder |
| Race voice | `pain_<race>` on a Super or Ultimate hit and `death_<race>` on a KO (it starts 0.14 s into the sound so the blow doesn't cover it), on top of the impact and `ko` | the target's race (`voiced_races` in the map; human grunt, goblin screech); a bigger body plays it lower (`SoundMap.voice_pitch`). Weapon attacks make no cry. A new race needs its voice in `tools/audio/sfx_lib.py`: `test_sound.gd` fails until it has one |
| KO, status effects, damage over time, stagger | `ko`, `status_<burn\|poison\|bleed\|slow\|root\|stun\|generic>`, `dot_tick`, `stagger` | |
| Menus | `ui_move` (focus), `ui_select` (press), `ui_back`, `ui_tab`, `ui_error`, `ui_start` | every button, slider and tab bar gets them as it enters the tree |
| Gold | `gold_drop` (a burst of coins spilling out, e.g. a mini-boss dying), `gold_pickup` (the coin blip; `SoundPlayer.coin(streak)` lifts a run of pickups up to an octave) | `potion_pickup` (a cork pop and two soft glugs) is played by the Health and Mana potions. Gold and potions play in the Training Room's mini-boss dummy and in the dungeon ([dungeons.md](dungeons.md)) |
| Dungeon chests | (`lever_pull`, `gate_open` and `gate_chime` are no longer played: the dungeon has no doors) `chest_open` (a crack, coins and a rising chime) | Played by `dungeon.gd` when the chest is broken; the Level up jingle `jingle_levelup` plays when XP earns a level |
| Gemsmith | `gem_enchant` (a click and a rising chime), `gem_prime` (a hammer blow, a ring and a low glow), `gem_salvage` (a crack, a crumble and gem pings), `gem_combine` (three pings and a chord) | played by the Gemsmith when the action works (`GemSmith.enchant`, `prime`, `salvage`, `combine`) |
| Celestial Blacksmith | `gem_upgrade` (a tap, a rising run and a held chord), `gem_upgrade_fail` (a dull tap and a falling pair of notes), `gem_destroyed` (a heavy crack, a crumble and a low dying tone), `gem_merge` (three pings falling in on one note, an anvil blow and a rising chord) | played by the Celestial Blacksmith after a try (`CelestialBlacksmith.upgrade`, built 2026-10-28: they were in the bank but never played): Success, a failure that stays or goes back, a piece destroyed by Chaos; and after a Merge (`merge`) |
| Defenses and feedback | `barrier_hit`, `barrier_break` (a hit the Barrier took, and the one that broke it), `armor_clang` (a hit on armor), `thorns_hit` (a short briar sting on whoever hit a Thorns wearer, from the `thorns` event); `jingle_hard_wave` (the Arena's hard wave begins) | `SoundDirector` reads the hit event's Barrier share and the target's armor; `arena.gd` |
| Levels and event sounds (2026-10-28) | A measured mix: swings are played at `SoundDirector.SWING_VOLUME` (0.7), hits at `HIT_VOLUME` (1.15), the quiet defense feedback (Barrier, armor, thorns, stagger, burn tick) is brought up, `ui_error` is played at 0.6 and `ui_tab` at 1.5. A boss phase change plays a low `area_roar`, a spike hit `strike_thorns`, a tombstone a low `bones_rise`, a waking monster or a reinforcement a soft `area_roar`, a dash attack `dash` | The review of 2026-10-28 measured every sound: swings averaged 3 dB louder than hits and the defense sounds sat 6 to 12 dB under a swing. `tests/test_sound.gd` (`test_combat_levels`) keeps a swing under a hit and the feedback within 6 dB of a swing. No footsteps (decided: not wanted yet). The new events reuse sounds already in the bank |
| Match | `jingle_fight` (round start), `jingle_round_win`, `jingle_victory`, `jingle_defeat`, `jingle_levelup` | Versus and Online Versus |

Skills of one category sound alike but not the same: a Skill's sound is moved up or down by up to 3 semitones from its id (the same every time; weapon attacks keep theirs). `pitch_overrides`, `start_overrides`, `hit_overrides` and `status_sounds` in `data/audio/sound_map.tres` tune the exceptions. The full list with lengths is [sound-list.md](../content/sound-list.md).

## Music

Twelve stereo tracks (32 kHz, built 2026-10-28), every one brought to the same loudness, **-14.7 LUFS** (what the 8-bit tracks measured, so the Music slider's default needs no retuning; `OGG_QUALITY` and `TARGET_LUFS` in `tools/gen_audio.py`).

| Track | Plays in | Style |
|---|---|---|
| `title` | Main menu, Kingdom's slots, Versus select, the Online lobbies | D minor, 96 bpm: a brass fanfare over timpani, a marching theme, strings and a choir answer, then rock guitar over the full band (Golden Axe's mood) |
| `courtyard` | The castle courtyard, solo and online | G major, 80 bpm: nylon guitar arpeggios, flute, strings, bells (Castlevania's calm) |
| `battle` | Versus, Online Versus, the Duel Pit | E minor, 150 bpm: a supersaw theme over a pumping synth bass, off-beat guitar punches and a breakbeat with ghost snares (Killer Instinct) |
| `training` | The Training Room and the Tutorial | A minor, 120 bpm: a house groove, electric piano stabs, a slap bass, a synth hook with a ping-pong echo (Streets of Rage) |
| `arena` | The Arena's waves | E minor, 165 bpm: palm-muted galloping riffs on a low E, double kick, a screaming lead (Doom) |
| `boss` | A dungeon's boss room, from the moment the room wakes (`boss_wakes` event) until the dungeon is cleared | D minor, 140 bpm: racing strings, brass hits, a riff, a choir, timpani |
| `crypt` | A run in the Crypt | D minor, 84 bpm: tolling bells, a drone, a harp-like arpeggio, a distant choir, heartbeat toms |
| `graveyard` | A run in the Graveyard | E minor, 72 bpm: a high flute, bell plucks, a ghostly choir, sparse toms |
| `warcamp` | A run in the Warcamp (Orcs) | A minor, 112 bpm: war drums and floor toms, low horns calling, a stomping riff |
| `troll_caverns` | A run in the Troll Caverns | C minor, 76 bpm: a deep drone, heartbeat toms, bells dripping in the dark, doom chords late |
| `ember_forge` | A run in the Ember Forge (Demons) | F# minor, 132 bpm: four on the floor, anvil hits, a sequenced saw arp, a grinding bass (industrial, Doom) |
| `dragons_roost` | A run in the Dragon's Roost (Dragonkin) | B minor, 128 bpm: racing strings, heroic brass, a choir, galloping guitars, timpani under a double kick |

A dungeon plays the track named after its theme id (`dungeon.gd` `_theme_track`, a theme without a file plays `battle`). The music of a fight ducks under the round and match jingles. A track is a few lines of note patterns in `tools/audio/music_lib.py`; the voices (`strings`, `brass`, `horn`, `flute`, `choir`, `nylon`, `guitar_dist`, `supersaw`, `ep`, `bell`, `timpani`, the basses, the sampled-style drums) and effects (`chorus`, `reverb`, `ping_pong`) are in `tools/audio/synth32.py`; the master tone (`master_eq`: a low shelf and some air) is in `music_lib.py`.

**Checking without ears:** `python3 tools/audio/music_stats.py [--png DIR]` prints each track's loudness (LUFS), loudness range, peak, bass / mid / high energy, stereo correlation and loop seam, and the bank's levels; `--png` writes log-frequency spectrograms.

## Settings and the browser

- **Settings** has a **Master**, a **Music** and a **Sound effects** slider (steps of 5%, built 2026-11-07). The sliders follow loudness, not amplitude: a bus gets the slider's value squared (`SoundPlayer.VOLUME_CURVE`), so half a slider is -12 dB and the bottom of a slider is really quiet. Music sits 10 dB under the effects at equal settings (`MUSIC_TRIM_DB`) and the session's first track fades in over 4 seconds (`FIRST_FADE`). Defaults: Master 80%, Music 30% (about -31 dB, quieter than 5% of the old scale, which Ricardo found "medium low"), Sound effects 90%. History: Music started at 60%, then 25% (2026-10-28), then muted (2026-11-01) because the first menu press gave players a jump scare; a settings file from before version 2 that has the music at 0% gets the new default. Saved to `user://audio.cfg` (browser storage on the web build) and a **Sound gallery** page (also a button on the Info screen): every track and every sound in a list, played when picked.
- Browsers keep audio locked until the page gets a key, click, tap or gamepad press. In the web build, music asked for earlier waits for the first one (`SoundPlayer.unlocked`). On desktop nothing is locked: the title music starts with the menu (it waited for a press until 2026-10-25). Mobile counts a tap as that first press.
- The **Music** and **SFX** buses are declared in `default_bus_layout.tres`. A bus added at run time (`AudioServer.add_bus`) works on desktop but plays silently in the web build, which was why the first release had no sound in the browser; keep new buses in the layout.
- The export filter (`export_presets.cfg`) names `audio/*.bank`, since the bank is a plain file and not an imported resource; `tools/check_web_export.gd` (run by the deploy) checks it shipped.

## The 32/64-bit sound effects (2026-10-28)

`tools/audio/synth.py` has `MODERN` on: band-limited (polyBLEP) pulses and saws, a smooth triangle, interpolated noise and no bit crushing. `tools/audio/sfx32.py` finishes every sound (`polish`): a **room tail** on the big ones (jingles, Skills that fall from the sky or burst around the user, chest, gems, KO), a **low layer** under heavy blows and Supers, a trimmed silent end and a soft ceiling. The six **jingles** are played by brass, strings, horn, timpani, nylon guitar, bells and a choir. Sound names and categories did not change, so `SoundMap` and the Skill and weapon data need nothing. The per-group levels are still the `SoundDirector`'s volumes (see "Levels and event sounds" above); `test_combat_levels` reads the bank's 16-bit samples.

## Making and changing sounds

- `python3 tools/gen_audio.py` renders the bank, the music (about 90 s) and `docs/content/sound-list.md`. `--sfx` or `--music [track]` do half; `--preview DIR` also writes an audition sheet per group of sounds (`.wav`, one after the other) and a spectrogram `.png` of each, plus `index.txt`; `--list` prints the names.
- A sound is a recipe in `tools/audio/sfx_lib.py` built from the voices in `tools/audio/synth.py`, then finished by `sfx32.polish`. Rendering is deterministic (noise is seeded by the sound's name).
- A new **element**, **projectile or area shape** needs its sounds in the library: `tests/test_sound.gd` checks that every element of the art style, every shape the arena can draw, and every weapon attack and Skill in `data/` resolves to a sound in the bank.
- A new **track**: add a function to `tools/audio/music_lib.py`, list it in `_build()` and in `SoundPlayer.TRACKS` (a dungeon theme's track is named by its id), then ask for it with `SoundPlayer.music(&"name")` in the scene's `_ready`.
