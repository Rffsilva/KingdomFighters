# Audio

Sound effects and music in the style of the golden era of 8 and 16 bit side scrollers: the NES Castlevania games, Streets of Rage and Golden Axe. Everything is **made from code**: square (pulse), triangle, noise and saw voices, FM for the bass, and 8-bit samples. No recordings, no copied melodies; every tune is composed for this game. (Requested 2026-10-24, see [decisions.md](../decisions.md).)

## How it works

- **The sim stays silent.** `scripts/sim/` never plays anything; the view reads what the sim did and plays sounds, so rollback netcode, replays and replicas stay deterministic. `ArenaView.on_step` (called once after each step the game takes, by every mode) hands the step to a `SoundDirector`.
- **`SoundDirector`** (`scripts/game/sound_director.gd`) turns a step into *cues*: a weapon attack or Skill makes its sound as it comes out (its first active frame, when the swing or projectile appears), parries, dodges and weapon swaps as they start, Supers and Ultimates add a flash as they start, and the sim's events (hit, block, parry, evade, KO, status, damage over time, stagger, heal) each make theirs. Each action is played once by its serial number and each tick once, so a rollback that replays frames makes no second sound. Fighters off screen are quieter (fading over 400 px), so a crowded Online courtyard stays calm.
- **`SoundMap`** (`scripts/game/sound_map.gd`, data in `data/audio/sound_map.tres`) picks the sound from the action's data. **No Skill or weapon is listed by hand**: a new one has a sound the moment it exists, and a test fails if it doesn't.
- **`SoundPlayer`** (autoload `GameSound`, `scripts/game/sound_player.gd`) plays them: a pool of 24 players on the SFX bus, one looping track at a time on the Music bus (crossfaded, so a track carries across scenes), menu sounds on every button, slider and tab, and the saved volumes.
- **`SoundBank`** (`scripts/game/sound_bank.gd`) reads `audio/sfx.bank`, one file of 8-bit samples (no import step, about 1.2 MB). Music is `audio/music/*.ogg` (six tracks, about 1.4 MB in all).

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
| Parry that worked | `parry_ok_<plain\|flash\|bubble\|holy>` | the parry's look: the improved parry flashes, the magic parry is a bubble |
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

| Track | Plays in | Style |
|---|---|---|
| `title` | Main menu, Kingdom's slots, Versus select, the Online lobbies | D minor, 96 bpm: a brass-like fanfare over a marching bass (Golden Axe's mood) |
| `courtyard` | The castle courtyard, solo and online | G major, 80 bpm: lute arpeggios, a flute melody |
| `battle` | Versus and Online Versus fights | E minor, 150 bpm: eighth-note bass, fast pulse runs, a B7 turn (Castlevania) |
| `training` | The Training Room and the Tutorial | A minor, 120 bpm: four on the floor, offbeat stabs, an FM slap bass (Streets of Rage) |
| `crypt` | A dungeon run in the Crypt (built 2026-10-25) | D minor, 84 bpm: a slow crawl, tolling bass, a sparse echoing pulse melody, a low pad |
| `graveyard` | A dungeon run in the Graveyard (built 2026-10-25) | E minor, 72 bpm: thin and eerie, a high flute-like melody, bell plucks, sparse toms |

The music of a fight ducks under the round and match jingles. A track is a few lines of note patterns in `tools/audio/music_lib.py`.

## Settings and the browser

- **Settings** has a **Music** and a **Sound effects** slider (steps of 5%; Music starts at 10% since 2026-10-28 (it was 60% and startled new players), Sound effects at 80%; saved to `user://audio.cfg`, so in the browser's storage on the web build) and a **Sound test** page: every track and every sound in a list, played when picked.
- Browsers keep audio locked until the page gets a key, click, tap or gamepad press. In the web build, music asked for earlier waits for the first one (`SoundPlayer.unlocked`). On desktop nothing is locked: the title music starts with the menu (it waited for a press until 2026-10-25). Mobile counts a tap as that first press.
- The **Music** and **SFX** buses are declared in `default_bus_layout.tres`. A bus added at run time (`AudioServer.add_bus`) works on desktop but plays silently in the web build, which was why the first release had no sound in the browser; keep new buses in the layout.
- The export filter (`export_presets.cfg`) names `audio/*.bank`, since the bank is a plain file and not an imported resource; `tools/check_web_export.gd` (run by the deploy) checks it shipped.

## Making and changing sounds

- `python3 tools/gen_audio.py` renders the bank, the music and `docs/content/sound-list.md`. `--sfx` or `--music [track]` do half; `--preview DIR` also writes an audition sheet per group of sounds (`.wav`, one after the other) and a spectrogram `.png` of each, plus `index.txt`; `--list` prints the names.
- A sound is a recipe in `tools/audio/sfx_lib.py` built from the voices in `tools/audio/synth.py`. Rendering is deterministic (noise is seeded by the sound's name).
- A new **element**, **projectile or area shape** needs its sounds in the library: `tests/test_sound.gd` checks that every element of the art style, every shape the arena can draw, and every weapon attack and Skill in `data/` resolves to a sound in the bank.
- A new **track**: add a function to `tools/audio/music_lib.py`, list it in `TRACKS` and in `SoundPlayer.TRACKS`, then ask for it with `SoundPlayer.music(&"name")` in the scene's `_ready`.
