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
The arena is his body (the Mountain's Heart, `ulgrim_arena.tres`, `data/world/gods/ulgrim.tres`). Five phases with a rest and a checkpoint between them (the Skrabba pattern: a fall during the fight returns you to the phase's checkpoint), a floor of Health per phase, and a view that draws him as the capped Cave Toad (`TrollView`), in a cavern of indigo mushroom caps and cyan crystal columns whose glow takes the phase's colour, standing on his two flanks where the fight's camera shows them and sorted by depth with the fighters, like the risen slabs (`TrollView.god_props`, `CAVERN`, 2026-11-12; first a row far behind him that the fight never showed; a mountain face before the redesign).
1. **The Heave**: the floor is 3 x 3 slabs; lines of slabs are marked, then heave and hurt whoever stands on them; his rubble spray is stopped by a risen slab.
2. **The Walls Close**: the walls close in and crush the rim; quake lines cross the middle.
3. **The Slope**: the floor tilts and drifts you toward a gutter; boulders roll down marked lanes; walk against the drift.
4. **The Four Quarters**: the floor splits in four; raised quarters are safe, sunk ones hurt; they flip after a warning.
5. **The Mountain Stands**: all of it together; his **Heart** opens in windows (armored between) and only then takes full damage; the walls come in again while it is open. Beating it wins the fight and pays the god's chest.

**His look (2026-11-12, Ricardo: "the troll boss is really out of place. We need to 100% revamp it", then "c with mix of mushroom hat from D" and the crystal back):** Ulgrim is not a troll and not a mountain with a face: he is the old thing in the deep that the trolls worship and copy, a huge sleepy cavern toad under a great indigo mushroom cap with a glowing cyan brim, a cyan crystal ridge down his back, gold heavy-lidded eyes and a pale belly, hung with troll-made rope, bone charms, hide and cairn stones. Parts: `ulgrim_peak`, `ulgrim_cliff`, `ulgrim_cairns`, `ulgrim_foothills` (`troll_boss_armor.py`), body in `troll_boss_bodies.py`; build `squat` with `fused_head` and `ground_drop` in `data/boss_builds.json`. View only; the fight is unchanged (the arena view still draws the mountain face).

## 4. Music: one track per boss and god (briefs for the sound thread; Ricardo 2026-11-07)
Each boss and god has its own track inspired by its personality and theme, in the **Dread** direction (dark, dangerous, low register, slow tempo; see the `sound-bible` skill). The hook is data: `TrollBoss.MUSIC` and the god's `music` field name the track (`boss_mossback`, `boss_boulderchin`, `boss_greasetooth`, `boss_stalagmaw`, `boss_ulgrim`); `world.gd` `_boss_music(camp, waking)` plays it when the yard wakes, and returns to the zone's track when it is cleared or reset. **Composed 2026-11-07** (`music_lib.py`, all through `fight()`: Mossback `stomp`, Boulderchin a 6/8 stomp, Greasetooth a 6/8 swing, Stalagmaw `gallop`; Ulgrim is five movements `ulgrim_1` to `ulgrim_5` in `RaceGod.phase_music`, like Gor'Thak). Layers that follow a mechanic (the patch count, the stock running out, the enrage) are sections of the loop, not live switches.
- **boss_mossback**: slow, damp and patient, a big gentle brute that heals itself. Bowed low strings, a bog-wet bass drone, a breathing, pulsing sub; wooden clacks on the club swing. Sweet, sick minor thirds. Phase change (patches grow to 6): add a choir pad that swells with the patch count.
- **boss_boulderchin**: lumbering and proud, a thrower. Deep pitched drums like rolling stone, a sling-whistle rising glissando before each volley, sparse bass hits. Heavy, regular 6/8 stomp. Emptied stock: the beat drops out, only the drone.
- **boss_greasetooth**: grotesque cook, greedy and wheezing. A detuned, off-key low accordion or bowed saw, bubbling bass pulses, sizzling noise, ladle on iron as percussion. Mood: nauseating, queasy swing. The cloud's growth adds a rising, choking drone.
- **boss_stalagmaw**: a cave beast, hungry and cornered. Resonant cave reverb, scraped metal and stone knocks, a low brass growl, irregular, nervous pulses that match the cave-in patterns. At the enrage the tempo doubles and a distorted low guitar or sub grind enters.
- **boss_ulgrim**: a god of stone, ancient, indifferent, slow. Minor, a huge cathedral drone at the lowest register, a stone choir (male voices, tubas, contrabass, bell tolls at a very slow pulse), sub rumbles. One layer per phase: 1 the heartbeat; 2 closing walls: grinding noise and a rising pitch; 3 the slope: a tilted, falling figure; 4 four quarters: four voices, each quarter a note, flipping in time; 5 the Heart opens: the whole choir, a heartbeat drum, a bell on each of his strikes.

## 5. Polish built (2026-11-07, second pass)
- **Trophy Skills**: each of the five trolls' signature moves is a player Skill learned by beating them (Spore Cloud, Rock Hurl, Grease Slop, Rubble Spit, Mountain Slam; `tools/gen_trophy_skills.gd`, `data/skill_quests.json`).
- **Title**: beating Ulgrim gives the title **Mountain-Breaker** (`RaceGod.title`, `WorldRun.title_of`).
- **Names**: the Deepmoss's camps and bosses have their own names in the bounty board (`WorldRegion.purpose_names`, `boss_names`).
- **Health tuned with the bot sim** (`tools/god_sim.gd -- region=ulgrim_arena`): the bot (level 20 barbarian, never falls, never dodges) beats him in 7:03 dealing 246 a second while it is in reach (61% of the time); a person at about half that lands near the 15 minute target (`target_seconds_solo`), so his Health stays at 62994. The sim found a real bug: the troll race's regeneration (1% of Health a second) outhealed any player on a god's Health, so `UnitData.race_regen` is off for Ulgrim (the field trolls keep it).
- **Online**: `tests/test_world_game.gd` now runs Mossback's yard and Ulgrim's fight through the rollback netcode with lag and loss: peers agree. It found two rollback bugs, both fixed: `WorldSnap` put the saved dictionaries of a typed array back without copying them (a boss that changes a patch in place corrupted its own saved state), and a rollback kept the sim events of the frame it came from (`WorldGame.save` / `load` now carry the events).

## 6. Not built
Ulgrim's unique is built (Cairn Gauntlets, [boss-uniques.md](boss-uniques.md)) and the five themes are composed (section 4). Listed in [todo.md](../todo.md): troll folk art; a play check by Ricardo; gating the Deepmoss by the Scrapmoor's god; quests for the zone.

## 7. Models (built 2026-11-07)

Each of the five has an armor set of its own (4 pieces, `tools/lowpoly/troll_boss_armor.py`, wired by `PIECES` in `tools/gen_troll_lands.py`, icons rendered by `gen_item_icons.py`) and a weapon of its own (`troll_boss_weapons.py`): Mossback a bark crown with a bird's nest, shelf fungus and a moss cape; Boulderchin a rock brow and jaw with a breastplate of stacked boulders; Greasetooth a dented copper pot, a tallow apron and pots on his belt; Stalagmaw pale stalagmite teeth, a limestone ribcage and blue cave crystal; Ulgrim a snow-capped peak for a brow, cliff strata for a chest, cairn shoulders and fists and glowing amber ore. They wear the troll body; a body of their own (`race_bodies.py`) is not built. Shots: `art_shots.gd arena race=troll unit=troll_<boss>`.

## 8. Uniques and folk (built 2026-11-07)
Ulgrim drops the Cairn Gauntlets (Monk) and each field boss one piece of pants (see [boss-uniques.md](boss-uniques.md)); the camps have troll civilians of their own (`civilian_figure = troll`, cry "Hrmph!", cast figures `troll` and `troll_kid`, jobs by camp purpose in `WorldAlive._make_civilians`).


## Bodies of their own (built 2026-11-07)

Each troll boss draws a body of its own under its armor: `tools/lowpoly/troll_boss_bodies.py` builds five variants of the troll body and arm on the same sizes (Mossback a moss hump and mushrooms, Boulderchin rock slabs and a stone fist, Greasetooth a tallow-slick belly with drips, Stalagmaw limestone spikes and a blue crystal, Ulgrim, since 2026-11-12, the capped Cave Toad of his own body, see section 3). The files are `art/human/<unit id>/`, rendered with `python3 tools/gen_lowpoly_art.py bossbodies`; `CharacterPainter._unit_body_folder` draws a unit's folder when it exists, so any boss of an own body race can get one the same way.
