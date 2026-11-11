# The Bloodfields: the orc lands and their god (built 2026-11-07, numbers Proposed)

Ricardo's brief (2026-11-07): build the orc region from [open-world.md](open-world.md): its four field bosses and the god Gor'Thak's five phase fight, one race per PR, bosses that feel epic and powerful, each boss with its own music inspired by its personality. Built on the Scrapmoor's pattern ([goblin-lands.md](goblin-lands.md)); the region plumbing every race shares is in PR #797 (`GodFight`, `WorldRun.ALL`, `WorldRegion.boss_script`).

## The region

**The Bloodfields**: the orcs' marches (`data/world/regions/warcamp.tres`), theme Warcamp, levels 11 to 15, a 6000 px map made from a seed like the Scrapmoor. Red clay, ash grass, bone fields and blood pools (the palette is data); the same ground kinds as the goblins' map under other colors. Five camps of orcs, none of them a goblin joke: the **warband** (banners and tents), the **blood pit** (a fighting ring), the **war forge**, the **drum hall** and the **wolf pen** (a Race Fighter leads it). Patrols, Quartermaster, bounty board, Beacon Mast, Soak Spring and the **Warcamp's mouth** (the dungeon gate) come from the shared generator. Go starts here for characters of level 11 and up (`WorldRun.zone_for`). The **War Gate** (the gate of the four braziers) opens the Red Maw. The graveyard region (levels 6 to 10) is another thread's: until it exists, levels 6 to 10 still go to the Scrapmoor.

## The four field bosses

Each has a signature mechanic no other boss has, in `OrcBoss` (`scripts/sim/orc_boss.gd`); each is slow, telegraphed, heavy hitting and never stunned or moved. Each has a model of its own (built 2026-11-07, `tools/lowpoly/orc_boss_armor.py` and `orc_boss_weapons.py`: Brakka's skull harness and banner pole, Urzha's drum rig and chant sticks, Gorrek's and his twin's mirrored plate and cleavers, Hakka's rage plate and axes, Gor'Thak's red maw armor and maul, a helm for each formation type); the catapult and war drum stay drawn objects.

| Boss | Mechanic | How a party wins it |
|---|---|---|
| **Brakka Skullbanner** | **Rally Banner.** His banner stands at one of four posts. Every orc of his side within 380 px hits harder and faster (Rallied). | Stand at the post for three seconds and the banner falls: Brakka is marked (takes 30% more) for ten seconds, and the banner rises at the far post. His guards (he calls two at a time, six at most) are rallied too, so cut the banner while they are few. |
| **Urzha Warchanter** | **Drum Chant.** Four war drums. Each chant beat (every 5 s) stacks a buff on her (at most 6); at six the yard shakes: 45% of Health to everyone not standing at a living drum. | Stand at a drum when the chant peaks (a gold ring shows each shelter). Hitting a drum takes a beat off; three hits break it (it is raised again after 25 s). Breaking drums slows the chant but removes the shelters. |
| **Gorrek Cleaver-Twin** | **Blood Bond.** Two brothers share one life. When one falls the other is bonded (faster, harder, a red cord shows) and has five seconds to follow; if he does not, the first gets up at half Health. | Bring both to low Health together and finish them within the window. The yard is won only when both are down; the kill and its XP count once. |
| **Bloodrage Hakka** | **Escort Rage.** Five escorts. Each point of Health they lose feeds his rage (five levels of damage and speed), and while they stand they feed his Barrier. | Choose which to pay: kill the escorts early and face a raging Hakka with no Barrier, or leave them and break through the Barrier. |

Every brazier lights from the boss's fall (flame colors orange, blue, green, red); four open the **War Gate**. Rewards follow the Scrapmoor's (two gear and two jewels in the yard's chest).

## Gor'Thak, the Red Maw

The god of the orcs, the **Horned Maw** (2026-11-11, Ricardo): a black maned war beast on shod hooves with a jawless bull skull under wide bone horns and the red fanged maw down his chest, wearing crude red iron the orcs forged in copy of him (horn collars, a split breastplate round the maw, pauldrons with bone horns and iron fangs, a banner); the orcs' own horned helms and jaw plates imitate him (`orc_boss_armor.py`, `boss_bodies.py`; `orc_gorthak`, 340% size, `GorthakFight`, `data/world/gods/gorthak.tres`, the arena `warcamp_arena.tres`). **He cannot be hurt while his army stands in formation.** Break a formation (kill enough of it) and the **Maw opens**: a ten second window in which he can be hurt (a red flare about him; a dome of shields while he is guarded). Five phases of about two to three minutes, a rest between them (everyone healed, 15 s), checkpoints (a wipe starts the phase again, three times), a floor under his Health per phase so they come in order, 15 minutes for a solo player.

1. **The Shield Wall.** A row of five shieldbearers marches on him from a random edge; it hurts whoever stands against it. Kill three before it locks shields round him (he heals 3%).
2. **The Pike Square.** Four pikes ring a standard that drifts toward the nearest player and stabs in four telegraphed lines. Fell the standard.
3. **The Siege Line.** Three catapults on the rim throw boulders at a shown ring. Break all three; a new line rises after the window.
4. **The Wolf Charge.** A line of riders; the lane is shown first, then they charge (gaps are wide enough to dodge), then they rally at the far edge. Kill three while they rally.
5. **The Red Tide.** Four short walls close in from every side. Break one before the tide reaches him (it crushes everyone near for 35%), then strike. He has no floor: the window ends him.

## Music briefs (Ricardo 2026-11-07: every boss has its own music, inspired by its personality, in the dark "Dread" style)

The sound thread composes; each track is a hook in data (`WorldRegion.boss_music` per boss id, `RaceGod.phase_music` per phase). Until a track exists the hook plays the shared `boss` track. The brief for each, as a starting point:

- **Brakka Skullbanner** (a one-eyed standard bearer who keeps a dead tribe's pride): a slow marching dirge on low war horns and a snare that never quite resolves, a lone tin whistle for the dead tribe. The beat tightens while the banner stands and thins out, nearly silent but for the whistle, while it lies felled.
- **Urzha Warchanter** (a shaman whose drumming is the fight): hand drums and bone rattles from the first bar; each chant beat adds a layer, a throat singer joins at six, and the slam is one long hit of every drum at once and a held breath after.
- **Gorrek Cleaver-Twin** (two brothers, one life): two interlocked melodies, a call and its mirror, on low strings and blades struck together; when one brother falls one line stops mid-phrase and the other plays alone, faster and out of tune, until it ends or the first line returns.
- **Bloodrage Hakka** (a berserker who is fed by pain): a pulse of heavy breathing and a distorted war drum that speeds up and thickens with his rage; no melody until the rage peaks, then a scream of brass.
- **Gor'Thak, the Red Maw** (a war god; armies march from his mouth): a huge, slow, ritual war theme in five movements, one per phase: a shield wall's rhythmic stamping and a deep horn; pikes as a staccato march; siege thuds and a groaning choir; a stampede of drums for the wolves; a final movement that stops the march in a roar and lets one voice, an orc chant, rise from the Maw as the tide closes. The window is a held chord that opens when the Maw opens.

## Built, and what is left

Built: the region and its generator purposes, `OrcBoss` (four mechanics), `GorthakFight`, the units and kits (`tools/gen_orc_field_bosses.py`), their motions (`tools/gen_boss_motions.py`), the view (`OrcYards`), the tests (`tests/test_orc_bosses.gd`, `tests/test_gorthak.gd`). **Polish (2026-11-07):** the four field bosses' trophy Skills and Gor'Thak's (Bloodfire) exist (#810); the music is composed and plays through `WorldRegion.boss_music` and `RaceGod.phase_music` (#818, #822); the god's chest is the shared god chest; his title is **Maw-Breaker** (`RaceGod.title`); the bounty board is the Warband's (`board_name`, `boss_names`, `purpose_names`), and no goblin civilians live in the orc lands.

**Bot sim (`tools/god_sim.gd`, region `warcamp_arena`):** a level 30 Greatmaul Barbarian that never dodges, kept alive, deals about 207 damage a second in reach and beats Gor'Thak in 16:37 (phases begin at 0:15, 3:43, 5:33, 9:40 and 14:59), against the 15 minute solo target. It found two problems, fixed: the formations' helpers had 360% Health and the wall locked in five seconds, so phase 1 could not be won (helpers are now 100% to 250%, `WALL_SPEED` 1), and the riders rallied for five seconds, too short to reach them (`LANE_REST` 480). His Health stays as solved from 70 damage a second: the time is set by the mechanics (reaching the formations), not by the bar.

Gor'Thak's chest rolls his unique, the Red Maw Gauntlets (Line Breaker, [boss-uniques.md](boss-uniques.md)); the catapults and war drums are low-poly models too (`prop_catapult_*`, `prop_war_drum*`, `tools/lowpoly/props.py`). The four field bosses roll uniques too (Skullbanner Helm, Warchanter's Greaves, Cleaver-Twin's Gauntlets, Hakka's Feast Plate; [boss-uniques.md](boss-uniques.md)). The orc lands have no civilians, so no unique for them: uniques drop only from bosses. Left, in docs/todo.md: a run in the Online game, and play-testing the numbers by a person.

## Orc folk (built 2026-11-07)
The camps and the outpost have civilians of their own, orcs (`WorldRegion.civilian_figure = orc`, children `orc_kid`, cry "Hrk!", figures in `data/kingdom/npc_cast.json`), view only (`WorldAlive._make_civilians`): they tend the warband's fire, lay bets in the blood pit, beat iron and light fuses at the war forge, keep the drums, and watch the wolf pen; at the outpost two children chase a hoop, one washes and one drums. They run for their tents when a player comes within 500 px. `tests/test_orc_bosses.gd`.
