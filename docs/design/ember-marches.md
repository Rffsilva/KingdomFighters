# The Ember Marches: the demon lands and their god (built 2026-11-07, numbers Proposed)

The second Open World zone after the Scrapmoor ([open-world.md](open-world.md), [goblin-lands.md](goblin-lands.md)): the Ember Forge's demons, levels 21 to 25. Same machinery (a seeded map, an outpost, camps that sleep until woken, four field bosses that light four braziers, a gate to the god's arena), a new region (`data/world/regions/ember_marches.tres`, its arena `ember_arena.tres`, both in `WorldRun.ALL`; Go picks the zone from level 21). The ground, camps and dressing are the Scrapmoor's, re-colored by the region's palette (ash, cinder, basalt, lava, slag); demon camp dressing is in docs/todo.md. Music: `ember_forge`.

Rule of every boss here ([bosses.md](bosses.md)): slow, telegraphed, heavy hitting, never stunned or moved, one signature mechanic no other boss has. Units are written by `tools/gen_demon_field_bosses.py`; their models (a set of four armor pieces and a weapon each, built 2026-11-07) are `tools/lowpoly/ember_boss_armor.py` and `ember_boss_weapons.py`; the mechanics are not data but `DemonBoss` (`scripts/sim/demon_boss.gd`) and `ZulVaharFight` (`scripts/sim/zul_vahar_fight.gd`, a `GodFight`), the rules they lay on players are `ClauseRules`; the view is `EmberPainter`. Tests: `tests/test_demon_bosses.gd`, `tests/test_zul_vahar.gd`. Shots: `tools/world_shots.gd` with `region=1`.

## The four field bosses

| Boss | Signature | How a party wins it |
|---|---|---|
| **Cinderwick the Contractor** (red flame) | **Contracts.** Every 14 s he names one player in a contract. | Land 8 blows on him within 10 s and the contract is paid (he is exposed +30% for 5 s). If it falls due the player takes 25% Health, and if the player dies he mends 4% and grows stronger (3 stacks: flat damage and speed). The contract burns the player 1% a second. Teaches *protect the marked one*. |
| **Lady Brimstone** (orange) | **Lava Tide.** The floor floods on a clock: 8 s ebb, 2.5 s warning, 5.5 s flood (5 s ebb under 40% Health). | Four stone islands; two glow in the warning and stay dry. Off them the flood burns 6% every half second. The lit pair is never the same twice. Teaches *move with the floor*. |
| **The Ashen Magistrate** (green) | **Judgement.** Every 12 s he reads a verdict and holds it for 3 s: stand still, lower your weapons (no attack) or put your guard down (no parry or block). | Whoever breaks it takes 14% Health, once. A court that keeps it is overruled: he is exposed for 5 s. Shown by a gavel over his head and a mark for the rule. Teaches *restraint*. |
| **Forgeborn Axel** (blue) | **Reforge.** His armor cools: 8 s cold (he takes half), then the anvil rings for 2.5 s. | Six blows in the window reforge it (he is open, +35%, for 5 s). Miss and the armor comes back twice as hard (a quarter damage) for the next cold. Teaches *burst on the beat*. |

Each lights one brazier; four open the Throne Gate (the god's arena). A yard's chest, the beaten-once memory and the helpers rules are the Scrapmoor's.

## The god: Zul'Vahar, the Ember Crown (the Throne of Cinders)

A demon king of black glass and ember, taller than the keep (size 340%), crowned in flame that is a contract with every soul it has burned. He does not shout; he reads the terms. Five clauses of 2 to 3 minutes each, a rest between (15 s, everyone healed), three retries per entry (the checkpoint rules of every god); Health tuned with the god bot sim (`GOD_DPS` in the generator); he cannot fall below the end of his clause, so they come in order. Every number is `ZulGod` (`data/world/gods/zul_vahar.tres`).

1. **No dodging.** Gavel lines (three lanes with a wide gap, telegraphed 1.2 s) cross the arena. A dodge costs 12% Health (one per dodge). Walk the gaps or parry. *Rule: no dodging.*
2. **The burning floor.** Two hands of fire turn about the throne like a clock (one turn in 12 s, 60% faster by the end); the first 2.5 s they are cold. Dodge through them; a burn costs 10%. *Route the clock.*
3. **The debt.** No healing at all (regeneration, potions, lifesteal: whatever mends is undone). Collectors (imps) run for the weakest player and take 20% and mend him 2%; break them first, three at most. *Rule: no healing; protect the weak.*
4. **The pylons.** Four pylons feed him (0.03% of his Health a second each). Stand in a pylon's ring for 2 s to cut it for 15 s while the rest of the party strikes. Solo: strike, then walk the circuit. *Roles: cutters and strikers.*
5. **The final judgement.** One hand of the clock keeps turning, collectors return (two at most), and the court changes its rule every 15 s: no dodging, no healing, no defending, no striking (3 s). Breaking one costs 12%, once. *All the lessons together.*

## Music briefs (for the sound thread; Ricardo 2026-11-07: each boss its own music, inspired by its personality, in the Dread style)

The hook is `WorldRegion.boss_music` (boss id to track): world.gd plays the track while the yard is awake when `audio/music/<track>.ogg` exists, and goes back to the zone's music when the boss falls. The tracks are written and merged (sound thread, #817 to #822); the briefs below are what they were made from.

- **`ember_cinderwick`: the clerk with a smile.** Personality: polite, precise, patient, cruel in small print. Low pizzicato strings and a harpsichord-like pluck on a slow waltz in 3, a muted brass motif that rises on the contract's naming (a clock-tick under the ten seconds), a sour major chord that curdles to minor when it falls due. At 66% and 33% one more voice joins the waltz, faster.
- **`ember_brimstone`: the duchess over the lake.** Personality: regal, bored, dangerous. A tolling cello and bowed metal over a deep, slow pulse like lava breathing; a high choir on the warning, a swell of low brass on the flood, near silence on the ebb so the island call is heard. Under 40% the pulse doubles.
- **`ember_magistrate`: the court in session.** Personality: grave, procedural, absolute. Sparse: a pipe organ drone, a wooden gavel knock on the beat, a low chant reading the clause. The music stops dead while a verdict holds (3 s of near silence is the tell), then the organ falls back in. Under 50% the knock is doubled.
- **`ember_axel`: the forge.** Personality: proud, loud, rhythmic. Industrial percussion on anvil, chain and bellows in a heavy 6/8, power chords low in the mix; the anvil rings on the beat of the window (a bright struck-metal hit, then the track opens up), cold bars are muffled. At 66% and 33% the tempo climbs.
- **`ember_zulvahar`: the reading of the terms.** Personality: ancient, patient, inevitable; a king who never raises his voice. One slow theme in a low choir and a detuned organ, rebuilt each clause: I a march with no dodging in it (stiff, square rhythm), II a ticking clock under rising strings, III a thin, starved texture with no warmth, IV pulsing drones, one per pylon that falls silent when cut, V every layer at once and the rule's name sung. The rests between clauses are a held chord, no beat. His fall: the choir ends mid-word.

## Not built (docs/todo.md)
Demon camp dressing and civilians (the zone re-uses the Scrapmoor's goblin camps in the demon palette; the camp and bounty names are demon: `purpose_names`, `boss_names`), (his title is Crown-Breaker; his Health comes from `tools/god_sim.gd region=ember_arena`: a bot that never dodges kills him in about 8 minutes, so a player takes longer).
