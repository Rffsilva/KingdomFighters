# The Cinder Spine: the dragonkin lands and their god (built 2026-11-07, numbers Proposed)

Ricardo (2026-11-07): build the dragonkin region, its four field bosses and the god **Aurelion, the Sky-Father**; "bosses must feel epic and powerful"; **every boss has its own music**, inspired by its own personality, in the dark Dread direction. This is the Dragon's Roost lands of the [Open World](open-world.md): levels 26 to 30, the same machinery as the Scrapmoor ([goblin-lands.md](goblin-lands.md)), added as data and two controllers (`DragonkinBoss`, `AurelionFight`). The dungeon beside it is the Dragon's Roost; the names, mechanics and numbers below are Proposed.

## 1. What the land feels like
A mountain spine of **ash, basalt and glacier**: a dead black-grey waste with ember lichen, bone-white stones, drifts of ice near the frost cave and the gold glow of the old hoards. After the goblins' cheerful junk this land is **vast, cold and dangerous**: nothing here is small. Sky matters: wings pass over the screen and drop their shadow across the ground now and then, embers drift up, and the party is never quite sure what is above it (`DragonkinPainter.sky_life`, view only, Reduced effects thins it).

Palette (`data/world/regions/cinderspine.tres`): ash grey `moss`, basalt `mud`, glacier blue `water`, ember lichen `reeds`, bone stone `rocks`, a hoard-gold glow `midden`; the dragonkin teal, fire gold and flame red.

Camps (one each, in this order; the Race Fighter leads the sun shrine): **hatchery** (a clutch of eggs), **scale forge** (anvil and shed scales), **hoard cairn** (a pile of scales and coins), **sun shrine** (a rune stone that glows), **frost cave** (ice spires). Their decor is `DragonkinPainter.decor`; packs and names are on the region (`camp_packs`, `camp_decor`, `camp_names`). Soldiers are the dragonkin of the Dragon's Roost with the Drake Recurve archer, one to a pack. No civilians: the dragonkin do not keep small folk.

The **Sky Gate** (WorldRegion `gate_name`) opens on the **Sky Roost**, Aurelion's arena, once all four braziers burn.

## 2. The four field bosses (one mechanic each, built in `DragonkinBoss`)
Rules of every boss: slow, telegraphed, heavy hitting; never stunned or moved; a signature mechanic no other boss has. Each lights one brazier at the outpost; the chest holds two pieces of gear and two jewels; no dungeon uniques.

| Boss | Mechanic | How a party beats it |
|---|---|---|
| **Skaldrake the Storm Drake** | **Shadow Drop.** After 13 s on the ground (9 s below 40% Health) he climbs out of sight (untouchable, his body replaced by a great winged silhouette). Every 80 ticks a shadow falls on each player: it follows its prey, **locks** (the ring turns red) 36 ticks before it lands, then crashes (16% Health, 95 px). After 8 s he dives on a **marked landing** (26%, 210 px) and is marked (+40% damage taken) for 5 s while he catches his breath. | Walk, then step out when the ring locks; all attack while he is down. |
| **Emberquill the Cinder Mother** | **Cinder Breath.** Every 5 s (3.5 s below 50%) a **cone of fire** is aimed (72 ticks of warning, the cone drawn on the floor) at the nearest player and breathed (22%). Every cone **leaves five patches of fire for 25 s** (3% Health every half second); at most 16 burn at once, and below 50% she breathes two cones at once. The yard fills up. | Read the cone, leave it, and keep the party's route clear of old fire. |
| **Wyrm-Priest Ossuun** | **Egg Clutch.** Four eggs at the start, a new one every 14 s (six at most). An egg left whole hatches after 25 s into a **wyrmling** (eight at most; **living wyrmlings feed his Barrier**, `ward_unit`). Brood Call adds two wyrmlings more. | Break the eggs early; each egg is a short target. |
| **Glacial Vael** | **Frostbound.** The yard is ice. Standing still builds **Frost** (a blue ring round your feet): full, you are frozen (rooted, 12%). Moving too fast (a dodge, a dash: more than 8 px a tick) builds **Crack** (a red ring): full, the ice cracks under you into a hole that burns and slows for 5 s. A steady walk is always safe. | Keep walking; save the dodge for the Skills. |

Frame data for each boss's three weapon moves and two Skills is in `tools/gen_dragonkin_bosses.py`; looks are the dungeon dragonkin sets recolored (`tools/gen_dragonkin_art.py`: Skaldrake storm violet, Emberquill blazing orange, Ossuun venom green, Vael glacier white, Aurelion radiant gold-white) until models of their own are made. Health is solved from a 210 s fight for a solo player at an assumed 120 damage a second (`tools/gen_dragonkin_bosses.py`; a level 30 dragonkin gives 985 Health a percent).

## 3. The god: Aurelion, the Sky-Father (`AurelionFight`, `data/world/gods/aurelion.tres`)
Gold and white, a wingspan that covers the roost, size 380%, slow (35%). Five phases of about two to three minutes, a rest between them (everyone healed, 15 s), a Health floor per phase, phase checkpoints (the phase starts again, three retries), a fight of 12 to 15 minutes. Built on `GodFight` (the Skrabba machinery); every number is on `AurelionGod`. The arena is a round roost of dark stone ringed with gold, drawn by `DragonkinPainter.god_floor`.

1. **The Dive.** He rises out of sight; shadows fall (as Skaldrake's, bigger), he lands on a marked spot (crash 24%, 240 px) and stands for 10 s, marked. Phase 1 ends after three landings.
2. **The Storm.** Four **storm rods** stand on the roost; lightning **arcs between the standing rods** on a beat (telegraphed lines, 16%) and bolts fall where you stand. Break the rods: each broken rod removes its arcs. Ends when all four are down.
3. **The Wing.** You fight on his wing in a **gale** that pushes the whole party (stronger gusts, warned a second ahead) toward the rim, where the cliff burns. Six **pinions** send lines of blows; break them all. Ends when all six are down.
4. **Brood and Beam.** Three waves of four wyrmlings while a **sunbeam** sweeps the roost and turns the other way on a warning (the beam thins first). Clear the waves.
5. **The Last Sky.** The roost shrinks. He alternates the **sky** (untouchable; meteors fall everywhere except inside the orbiting **ring of light**) and the **ground** (he lands on a marked spot and fights; hit him). The last phase has no floor: he can fall.

A god's chest holds a Rare. Not built: his trophy Skill and title, a god unique (docs/todo.md).

## 4. Music: a brief for each boss (the sound thread composes)
Every boss and the god has its own track in the **Dread** direction ([sound-bible](../../.claude/skills/sound-bible/SKILL.md): minor or modal, low register, slow, heavy, silence between phrases, loops of 2.5 minutes or more). The hook is built: `WorldRegion.boss_music` (boss id to track) plays when a yard wakes and the zone's track returns when the boss falls; `AurelionGod.phase_music` changes the track with each phase; a track that does not exist yet falls back to `boss` (or the zone's), so nothing breaks while they are composed. Files go in `audio/music/<track>.ogg` by `tools/gen_audio.py`; the names are `boss_skaldrake`, `boss_emberquill`, `boss_ossuun`, `boss_vael`, `boss_aurelion` (the arena's) and `boss_aurelion_1` to `_5`.

| Track | Personality | Instruments and feel | Mood and changes |
|---|---|---|---|
| `boss_skaldrake` | A storm hunter: patient, then all at once. Mostly sky. | Wide low drone, distant thunder-drum rolls, a high bowed metal glide that **circles** (the shadow), brass stabs on the crash. Sparse. | Long dread while he is up, a **held silence** as a shadow locks, then a heavy hit on the landing; quicker pulse below 40%. |
| `boss_emberquill` | A hearth-mother who burns everything she loves. | Crackling low strings, bellows-like breathing bass, a warm detuned choir that sours, snare-like hot embers. | Slow and smouldering, swelling with each breath of the cone; a second, higher choir joins below 50%. |
| `boss_ossuun` | An old priest tending a clutch: soft, ritual, wrong. | Low chant (male, throat), bone rattles and egg-shell clicks, a slow pipe, a drum heartbeat that **speeds up as eggs near hatching**. | Hushed and ceremonial; the heartbeat quickens each hatch. |
| `boss_vael` | A drake frozen into a mountain: vast, slow, cold, listening. | Glass harmonics, ice-crack percussion, a very low sub swell, almost no melody; a held choir note. | Near stillness (stillness is the danger); a crack of percussion whenever the ice breaks. |
| `boss_aurelion` (zone-wide for the arena) and `boss_aurelion_1` to `_5` | A god: calm, ancient, certain. The most epic. | Full dread orchestra: sub brass, huge frame drums, a **solemn choir**, golden bell tones (the one bright color in the whole sound), organ. | 1 The Dive: wide and airy, the choir far off. 2 The Storm: thunder percussion, rods as ringing metal. 3 The Wing: a rushing wind bed under a driving ostinato. 4 Brood and Beam: a rising, pulsing sunbeam line over snapping rhythms. 5 The Last Sky: everything, then it strips to choir and bell when he lands, and returns when he rises. |

## 5. Rewards, Online and what is left
- Chests as the Scrapmoor's (`WorldLoot`); the Hoard-style god chest holds a Rare. Beating a boss sets `world_boss_<id>` on the character; the braziers are the character's.
- Online: the zone and the arena are entries of `WorldRun.ALL` (index 2 and 3), so a party goes out through the Open World gate by the shared plumbing (#797); the controllers keep all their state in script variables the rollback copies (`WorldSnap`).
- Not built: the trophy Skill and title for Aurelion, a god unique, models of their own for the four bosses and the god (recolors now), a boss-bar look for the god, the Quartermaster's and board's dragonkin wording, the dungeon's hand-off art, and a bot sim to tune the Health (docs/todo.md). The camps' civilians are not made.

Tests: `tests/test_dragonkin.gd` (map, units, each boss's mechanic, Aurelion's five phases, checkpoint, win, determinism). Shots: `tools/world_shots.gd` with `region=2` (the zone: `camp5` to `camp8` are the yards) or `region=3 god1` to `god5`.

## Music status (2026-11-07)

The briefs above are for the sound thread's own themes (`boss_skaldrake`, `boss_emberquill`, `boss_ossuun`, `boss_vael`, `boss_aurelion_1` to `5`). Until they exist the hooks point at the dragonkin dungeon bosses' themes (`boss_dragonkin_wyrm`, `_ember`, `_frost`) and the Sky Roost plays `dragons_roost`, because `tests/test_sound.gd` requires every hook to name a track that exists. Swap the names in `cinderspine.tres`, `sky_roost.tres` and `aurelion.tres` when the tracks are rendered.
