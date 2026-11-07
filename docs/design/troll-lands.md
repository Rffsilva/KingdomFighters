# The Deepmoss: the troll lands and Ulgrim, the Mountain (built 2026-11-07, numbers Proposed)

Ricardo, 2026-11-07: "Build the troll god region", one race per PR, with the same pattern as the Scrapmoor ([goblin-lands.md](goblin-lands.md), [open-world.md](open-world.md)). The Deepmoss is the second zone of the Open World (levels 16 to 20, the Troll Caverns' range): a wet, mossy highland of standing stones, boulder fields and bogs, where trolls live in camps of rock and tarred timber. Four field bosses each hold a yard with a mechanic no other boss has; four beaten open the **Mountain's Heart**, where **Ulgrim, the Mountain** fights in five phases. **A boss is never stunned and never moved** (boss rules); every number below is Proposed and lives in a Python generator or a resource, never in the sim's code.

## 1. The zone
`data/world/regions/deepmoss.tres` (from `tools/gen_troll_lands.py`): a `WorldRegion` with its own palette (moss, mud, water, reeds, rocks and midden kinds stay the ground's names, recolored cold grey-green), `folk = false` (no goblin civilians), a `boss_music` per camp and five camp purposes (Troll feast, Bog still, Boulder yard, Grease pit, Cave mouth). The generator, the runner, the painter (`TrollView`) and the registry (`WorldRun.ALL`, last entry; the Online region number is its index) share the Scrapmoor's machinery. Trolls regenerate (their passive), so soldiers' camps are fought in bursts.

## 2. The four field bosses (`TrollBoss extends FieldBoss`)
Each yard camp is a boss, its pack and a **mechanic that changes how you fight there**. Slow, telegraphed, heavy hitting.

| Boss | Mechanic | What you do |
|---|---|---|
| **Mossback** (moss troll, club) | **Moss patches**: 3 patches at the start, one more grows every 6 s (max 6); a patch within 280 px heals him 0.5% Health a second and shows motes flowing to him | Trample or burn patches (stand on one 1.5 s to kill it) and pull him off them |
| **Boulderchin** (sling) | **Boulder volleys**: every 9 s he hurls boulders at every player (marked 1.25 s ahead); a boulder stays as **cover**; a rock between him and you stops the next volley, and takes 4 hits to break; his stock (5) empties, then he is exposed 40% harder for a while | Hide behind boulders, break them to rebuild the field, strike when his stock is empty |
| **Greasetooth** (ladle) | **Gas and cauldron**: his cauldron builds a toxic cloud that grows to a radius; grease blobs light it; the cloud is a damage field | Smother the cauldron (hit it) to shrink the cloud and fight him outside the gas |
| **Stalagmaw** (pick) | **Cave-ins**: marked ceiling spots fall as stalactites in patterns (`pattern_cells`); fallen rubble stays 8 s as cover and blocks his charges; below 50% Health he enrages | Read the patterns, use the rubble, kill him before the enrage stacks |

Helpers (`moss_patch`, `troll_boulder`, `troll_cauldron`, `grease_blob`) are `WorldRunner.HELPERS`-style units (`TrollBoss.HELPERS`), so they count as no kill. Tests: `tests/test_troll_lands.gd`.

## 3. The god: Ulgrim, the Mountain (`UlgrimFight extends GodFight`, `UlgrimGod extends RaceGod`)
The arena is his body (the Mountain's Heart, `ulgrim_arena.tres`, `data/world/gods/ulgrim.tres`). Five phases with a rest and a checkpoint between them (the Skrabba pattern: a fall during the fight returns you to the phase's checkpoint), a floor of Health per phase, and a view that draws him as a mountain face with phase-colored eyes (`TrollView`).
1. **The Heave**: the floor is 3 x 3 slabs; lines of slabs are marked, then heave and hurt whoever stands on them; his rubble spray is stopped by a risen slab.
2. **The Walls Close**: the walls close in and crush the rim; quake lines cross the middle.
3. **The Slope**: the floor tilts and drifts you toward a gutter; boulders roll down marked lanes; walk against the drift.
4. **The Four Quarters**: the floor splits in four; raised quarters are safe, sunk ones hurt; they flip after a warning.
5. **The Mountain Stands**: all of it together; his **Heart** opens in windows (armored between) and only then takes full damage; the walls come in again while it is open. Beating it wins the fight and pays the god's chest.

## 4. Music: one track per boss and god (briefs for the sound thread; Ricardo 2026-11-07)
Each boss and god has its own track inspired by its personality and theme, in the **Dread** direction (dark, dangerous, low register, slow tempo; see the `sound-bible` skill). The hook is data: `TrollBoss.MUSIC` and the god's `music` field name the track (`boss_mossback`, `boss_boulderchin`, `boss_greasetooth`, `boss_stalagmaw`, `boss_ulgrim`); `world.gd` `_boss_music(camp, waking)` plays it when the yard wakes, and returns to the zone's track when it is cleared or reset. Until a track is composed the name falls back to the generic boss track. Phase changes may switch a layer, not the track.
- **boss_mossback**: slow, damp and patient, a big gentle brute that heals itself. Bowed low strings, a bog-wet bass drone, a breathing, pulsing sub; wooden clacks on the club swing. Sweet, sick minor thirds. Phase change (patches grow to 6): add a choir pad that swells with the patch count.
- **boss_boulderchin**: lumbering and proud, a thrower. Deep pitched drums like rolling stone, a sling-whistle rising glissando before each volley, sparse bass hits. Heavy, regular 6/8 stomp. Emptied stock: the beat drops out, only the drone.
- **boss_greasetooth**: grotesque cook, greedy and wheezing. A detuned, off-key low accordion or bowed saw, bubbling bass pulses, sizzling noise, ladle on iron as percussion. Mood: nauseating, queasy swing. The cloud's growth adds a rising, choking drone.
- **boss_stalagmaw**: a cave beast, hungry and cornered. Resonant cave reverb, scraped metal and stone knocks, a low brass growl, irregular, nervous pulses that match the cave-in patterns. At the enrage the tempo doubles and a distorted low guitar or sub grind enters.
- **boss_ulgrim**: a god of stone, ancient, indifferent, slow. Minor, a huge cathedral drone at the lowest register, a stone choir (male voices, tubas, contrabass, bell tolls at a very slow pulse), sub rumbles. One layer per phase: 1 the heartbeat; 2 closing walls: grinding noise and a rising pitch; 3 the slope: a tilted, falling figure; 4 four quarters: four voices, each quarter a note, flipping in time; 5 the Heart opens: the whole choir, a heartbeat drum, a bell on each of his strikes.

## 5. Not built
Listed in [todo.md](../todo.md): Ulgrim's trophy Skill and unique; the actual music tracks; troll folk art; the Deepmoss's own models for the bosses (armor and weapons borrow the Troll Caverns' bosses' looks); a bot simulation to tune Health; an Online play test; gating the Deepmoss by the Scrapmoor's god; quests and bounties for the zone.
