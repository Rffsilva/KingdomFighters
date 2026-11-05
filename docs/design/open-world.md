# Open World (proposal, 2026-11-05)

Status: **Proposed, nothing built.** Ricardo asked for a design proposal ("Make a design proposal for the open world"). The courtyard's south wall already has a shut **Open World gate** (built 2026-11-04, `CourtyardLayout.open_world_open`, see [todo.md](../todo.md)). Everything below is Claude's suggestion; the decisions that are Ricardo's are at the end.

## 1. The idea in one paragraph

Beyond the castle's south gate lies **the Marches**: six **regions**, one per dungeon theme, in level order (Crypt lands 1-5, Graveyard 6-10, Warcamp 11-15, Troll Caverns 16-20, Ember Forge 21-25, Dragon's Roost 26-30). A region is one open map where soldiers of its race roam and camp, a **Race Fighter** leads each big camp, landmarks heal and reveal the map, the region's **dungeon gate** stands in it, and gates lead to the next region. You go out alone or with a party of up to 4, explore at your own pace, fight when you choose, and come home through a waypoint or the castle gate. It is the calm, wandering counterpart of the dungeon (a corridor with a chest) and of Survivors (a 20 minute storm).

Why it fits: it reuses what exists (the dungeon sim and live floor, the co-op descent netcode, Survivors' open field, Race Fighters, dormant monsters, the chest roller) and fills a hole in the loop: today every outing has a fixed shape (dungeon, Survivors, Duel). Nothing lets you walk, look around and meet things.

## 2. Design rules it must keep

- **Zero configuration.** One button, "Go": the gate sends you to the region that matches your level. No settings, no loadout step, no quest needed. Depth is opt-in: bounties, hard camps, a region picker.
- **Sim rules.** Integer math, `RefCounted`, no engine time (CLAUDE.md). The world is generated from a seed like a dungeon (`WorldGenerator.generate(region, seed, party_size, monster_level)` with `DungeonRng`), so every machine builds the same map and Online sends a handful of numbers, not a map.
- **Symmetric combat, rollback ready.** A zone is just a `CombatSim` with walls, teams and spawns. No player-only shortcuts.
- **Web performance first** (section 5) and the **5 EUR a month** server budget.

## 3. Shape of the world

### 3.1 Three options considered

| Option | What it is | For | Against |
|---|---|---|---|
| **A. One seamless map** | A huge continuous world streamed in chunks | Feels like Diablo's open land | Streaming inside a deterministic rollback sim, far too many fighters, monsters without pathfinding get lost; the single-threaded web build cannot hold it |
| **B. Linked zones** (recommended) | Each region is one 6000 x 6000 px map (Survivors' field size) with gates to the next; one zone simulated at a time | Costs the same as a dungeon floor, seeded and deterministic, easy to test | A load at each gate (hidden behind a short walk-through) |
| **C. Node map** | A world map of places you pick | Cheapest | Not an open world; no wandering |

Recommendation: **B**. It looks open while the sim only ever holds one zone.

### 3.2 A region

A region is `WorldRegion` data next to `DungeonTheme` (`data/world/regions/<theme>.tres`): race, level band, look (reuse `DungeonLook` floor colors, dressing and music) and POI counts. Its map is a 5 x 5 lattice of 1200 px cells, generated from the seed:

- **Outpost** (arrival point): a safe ring, the region's waypoint, a Quartermaster selling the courtyard stalls' potions. No monsters inside.
- **Camps** (4 to 6): sleeping packs on the dungeon's dormant rules (`FighterState.dormant`), 5 to 8 soldiers of the race, ranks by the region's band. The 2 biggest have a **Race Fighter** at the heart (24 exist, 4 per race) and a **camp chest**.
- **Patrols** (3 to 4): small groups that walk a loop between camps and wake on sight (a patrol's loop is a list of points the AI follows while no one is in range).
- **Landmarks** (2): a **Shrine** (heals and refills once per visit) and a **Watchtower** (reveals the region's camps on the minimap).
- **Dungeon gate** (1): the entrance to that region's dungeon, handing off to the existing `DungeonRun` with the character's floor progress (the Gatekeeper's floor rules unchanged). The Gatekeeper stays in the courtyard.
- **Region gates** (1 or 2): to the next region up in level, and back down.
- **Obstacles**: lakes, rock fields and tree walls as a few fat rectangles in `SimConfig.walls` (monsters have no pathfinding, so walls stay sparse; the wall lookup grid keeps the cost low).

### 3.3 Going out and coming back

- The Open World gate opens a menu with a single **Go** (last region remembered, or the one matching your level the first time). Under **Advanced**, a region picker for regions you have reached. A new player never opens Advanced.
- **Opening** (Proposed): CLOSED until level 5 or the main quest chain reaches it (`StopReveal`), so the first hour stays simple.
- **Region progress** (Proposed): region 1 is open; region N+1 opens when that character has beaten region N's dungeon boss (the existing `dungeon_floors` data, so no new progress save). The world is a second road beside the dungeons, not a way around them.
- **Waypoints** (each outpost and region gate) are remembered per character (one small new field on the sheet: waypoints seen). Leaving at an outpost returns you to the courtyard; coming back puts you at the last outpost you used.
- An **expedition** has no timer. It ends when you leave by a waypoint or the castle road, or everyone falls.

## 4. What you do there (all optional)

- **Fight camps.** The core loop: see a banner (rank icons show what sleeps there), wake it, win, open the chest.
- **Bounties** (board at each outpost, 3 at a time, no setup): "clear this camp", "beat the Race Fighter", "light the tower". Paid in gold and a jewel.
- **Wandering event** (one per region, seeded): a Race Fighter ambush that finds the party after some minutes in the zone. Gives rhythm without a timer.
- **Hard camps** (red banner, opt-in by walking up): +2 monster levels, better chest. Never hard by surprise.
- **Quest credit.** The Skill quest counters ([skill-quests.md](skill-quests.md), `SuperTally`) count here at the **full** rate (Survivors counts 1/4 because its monsters are weak; here they are dungeon strength). Race kills also count for the two race Skills (100 and 500 kills). No new Skills in v1.
- **Guidance.** `QuestGuide` gets a target kind (next camp, tower or gate) and `Tips` one line told once ("A banner marks a camp; step close to wake it").

## 5. Performance (the web build is the limit)

Facts from earlier work: about **0.2 ms per fighter per tick** on a release server, a **16.7 ms** tick budget, idle monsters cost as much as awake ones (hence dormancy), `snapshot()` plus `save_state` about 16 ms for 54 fighters (the rollback cost), browser single threaded.

1. **Spawn by proximity.** A camp's soldiers exist only while a player is within 1500 px and are removed (the camp resets and sleeps) after 20 s with no player within 2200 px. A cleared camp stays cleared (flags in the zone state).
2. **Hard cap of 40 fighters** in the sim, players included, at most 25 awake; a camp that would exceed it waits.
3. **No streaming, no huge textures.** The floor is drawn live from the seed like the dungeon (`ArenaView.live_floor`); dressing is seeded art. A zone change is a new sim, not a streamed chunk.
4. **Patrols are 3 to 4 groups of 2 to 3**, not a crowd.
5. **Targets**: worst tick (4 players, 40 fighters) under 8 ms on the server bench (`tools/server_bench.gd` gets a `world` mode); F3 (`PerfReadout`) shows it in play.

## 6. Online and co-op

- **Expedition parties, not a shared persistent world** (recommended). The party standing at the Open World gate (yard rules like the gate hall and the Survive yard) goes out together, up to **4**, in one game on the descent's rollback netcode (a `WorldGame` on the machinery of `DungeonGame` and `PartySession`). Late join, reconnect and continue copy the descent's rules (4 fixed seats, checkpoint every 15 s). Monsters scale with the party like dungeons (`party_scale`, 35% more soldiers per camp).
- **Why not a persistent shared world:** it needs a server sim running all the time with per-region state saved, which the 5 EUR budget cannot carry, and the game's multiplayer is deterministic client-side with the server relaying inputs.
- **The party moves as one.** A region gate takes everyone alive within 600 px and rings the others for 10 seconds (they are carried along when it ends). Nobody is ever alone in another zone, so there is one sim per party and no cross-zone sync.
- **Falling.** Reuse the **tombstone** (5 hits from a teammate). If everyone falls, or you are alone: you wake at the last outpost keeping the gold you picked up, losing unopened camp chests (Proposed).
- **8 players later.** Rollback cost grows with players; 4 first, 8 only after the F3 and server `lag:` numbers.

## 7. Loot, bosses and crafting

- **Camp chests** use `ChestRoller` with a small config (`data/loot/world_chest_config.tres`): gear up to **Uncommon** (1 attribute), **Rare** only from Race Fighter camps and the wandering event.
- **Jewels of Upgrade and Shuffle** (built 2026-11-05) weigh about double here (Proposed): the world is where you farm crafting material, which feeds the Blacksmith's Attributes tab.
- **Gold and potions** drop from camps and are taken by walking over them.
- **Boss uniques stay in the dungeons.** The 18 uniques ([boss-uniques.md](boss-uniques.md)) are rare, even per archetype and tied to each boss's signature mechanic; a second source before all bosses are redesigned would break the even ledger. The world shows the way to a boss (its dungeon gate, a banner with its face), it does not drop the unique.
- Bosses are never stunned or moved and appear only in dungeon rooms, so the zone sim needs no boss code; Race Fighters are ordinary fighters.
- **XP**: `XpRules` as in a dungeon (rank times monster level, split by the party), no end-chest bonus. A balance pass comes later on request.
- **Loot flow**: unchanged. `RunLoot` pays when you leave and the courtyard shows the summary.

## 8. What changes in existing systems

Per [dependency-map.md](../dependency-map.md) (re-read at build time): the `open_world` stop and `StopReveal`; `QuestGuide` and `Tips`; the Glossary (new part **The Marches**); `RunLoot` and `SuperTally` (a new source); `DungeonRun` (a world dungeon gate starts a run and returns to the world); the server (`Gateway`, a `WorldKeeper` like `SurvivorKeeper`, seats and checkpoints); `StateCodec`/`StateUtil` for new sim state (camp flags, patrol points, spawn timers: ints and arrays only); saves (waypoints seen, and the server vault); the Tour (one closing card); the mobile layout (minimap and tower reveal on touch); music (reuse the theme tracks); tests; `docs/todo.md`; CLAUDE.md.

## 9. Build order (if approved)

Each stage is a playable PR.

1. **Zone slice (solo, Crypt lands only):** `WorldRegion`, `WorldGenerator`, a `world.gd` scene on the dungeon's live floor, outpost, 4 camps, proximity spawn and despawn, camp chests, the gate opening it. Tests: `tests/test_world_generator.gd` (same seed same map, every POI reachable, no camp inside a wall), `tests/test_world_run.gd`.
2. Landmarks, patrols, Race Fighter camps, wandering event, bounties.
3. Gates and waypoints: region 2 (Graveyard lands), the dungeon gate hand-off, gating by dungeon boss.
4. Online party of 4: `WorldGame`, seats, late join, checkpoints, tombstones, bench `world` mode.
5. Quest credit, guidance, Glossary, Tour card, tips, mobile check.
6. Regions 3 to 6 (data plus looks; the generator is shared).
7. Balance pass (on request); 8 players if the numbers allow.

Art: terrain, trees, rocks and tents exist in the dressing; new are a camp banner, tower, shrine and waypoint (`tools/lowpoly/props.py`) and the Open World gate's open look.

## 10. Decisions for Ricardo

1. **Shape**: linked zones (B, recommended), one seamless map (A), or a node map (C)?
2. **Social model**: expedition parties of up to 4 (recommended), or a persistent shared world (does not fit 5 EUR)?
3. **Progress gate**: region N+1 opens when region N's dungeon boss is beaten (recommended), or by level only?
4. **Falling**: wake at the last outpost keeping picked-up gold, losing unopened camp chests (recommended), or lose nothing, or more?
5. **Boss uniques**: dungeons only (recommended), or a world source later?
6. **Jewel weight**: about double the dungeon's for Upgrade and Shuffle (recommended)?
7. **First build**: Crypt lands only, solo, as a slice (recommended), or straight to Online?
8. **New Skills from the world**: none in v1 (recommended), or a "Wayfarer" theme designed with it?
9. **Party size**: 4 now, 8 only after the lag numbers (recommended)?
