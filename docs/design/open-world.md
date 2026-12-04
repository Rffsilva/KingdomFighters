# Open World (proposal, 2026-11-05)

Status: **Proposed; build order stages 1 and 2 built 2026-11-05 for the Scrapmoor (solo, see [goblin-lands.md](goblin-lands.md) section 8); the dragonkin region (Cinder Spine and Sky Roost, [dragonkin-lands.md](dragonkin-lands.md)) was built 2026-11-07; the rest is not built.** Ricardo asked for a design proposal ("Make a design proposal for the open world"). The courtyard's south wall already has a shut **Open World gate** (built 2026-11-04, `CourtyardLayout.open_world_open`, see [todo.md](../todo.md)). The first region is designed in [goblin-lands.md](goblin-lands.md) (the Scrapmoor and its god Skrabba). Updated 2026-11-05 with the field bosses, braziers and gods (section 7b). Everything below is Claude's suggestion; the decisions that are Ricardo's are at the end.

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

**The shape since 2026-12-03 (Ricardo: the land "feels super small and square only map is an horrible design"; built, numbers Proposed).** A land is a **fixed, branching map**, the same every time (`WorldRegion.layout_seed`; camps, hard camps, the ambush and dressing still come from the outing's seed):
- 12000 x 12000 px (`half_px` 6000, `cells` 10, cells of 1200 px): about four times the old area. Only the carved cells are walkable (`WorldMap.open_cells`, `is_open`); the rest is the land's own wild country (water and reeds, a tree line or cliffs by theme), solid, as `wild` obstacles in row runs.
- **The castle gate** at the south edge (`map.gate`) is the only way in and out: Interact there returns to the castle. There is no waypoint flag; in a god's arena the way out is the portal behind the party. The safe ring, the Quartermaster and the board stand just inside the gate.
- A **trunk** leads north to the **central clearing** (`hub`, 2 x 2 cells) that holds the god's portal (`hoard_gate`) and the four braziers.
- **Four branches** of 4 to 5 cells leave the clearing, each with 2 to 3 camps and **a field boss's yard at its tip** (`map.branches`, tip last, in `boss_camps` order). **Spurs** of 1 to 2 cells hold the dungeon mouth, the spring and the beacon.
- **The boss's flame** (Ricardo's pick): a beaten boss leaves its flame in its yard (`map.flames`). Interact there carries every living player within 600 px to that boss's lit brazier in the clearing, and Interact at a lit brazier carries them back; never while that yard is awake. A sim input (`SimInput.flame`, `NetInput.FLAME_BIT`, `WorldRunner.ride_flame`), so parties agree.
- **The full map** (N, pad Back, tap the minimap): the cells seen so far, fog on the rest (the beacon lifts it), the gate, clearing, lit braziers, camps and bosses seen.
- Monsters have no pathfinding, so a path is a whole cell wide and loose obstacles on it are few; patrols walk along the branches.

The older lattice notes below describe what a land holds; where they say waypoint or outpost corner, the lines above win.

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
- **Waypoints** (each outpost and region gate) are remembered per character (one small new field on the sheet: waypoints seen). **Built 2026-11-13** without a new field: walking out into a land sets the quest flags `world_seen_<land>` and `world_last` (`WorldRun.note_visit`, `seen`, `last_zone`); the gate's land picker opens on the last land used, across sessions. Leaving at an outpost returns you to the courtyard; coming back puts you at the last outpost you used.
- An **expedition** has no timer. It ends when you leave by a waypoint or the castle road, or everyone falls.

### 3.4 The land picker (built 2026-11-11, Ricardo's pick from the gameplay review)
Go used to pick the land by level alone, so a land below the character (its braziers, god, unique, trophy Skill and title) could never be visited again. Now the gate asks which land once a second one is open (`WorldGate`, `WorldRun.open_zones` / `is_open` / `go(sheet, zone)`): a tile per land in the order of their levels, with its dungeon's emblem, its levels, its braziers lit and a star when its god has fallen. A land opens at the first level of its band, so monsters (the character's level clamped into the band) are never above the character; a land above it is shown locked with the level it opens at. The land that suits the character is focused (or the last one picked), so Interact then A still does what Go did, and a character with one land open never sees the window. Online the party at the gate goes to the land the presser picks; the press after leaving through a gate of braziers goes to that land's god (`OnlineOuting.arena_zone`). No numbers changed. `tests/test_land_picker.gd`, shot `tools/icon_shots.gd -- world_gate`.

## 4. What you do there (all optional)

- **Fight camps.** The core loop: see a banner (rank icons show what sleeps there), wake it, win, open the chest.
- **Bounties** (board at each outpost, 3 at a time, no setup): "clear this camp", "beat the Race Fighter", "light the tower". Paid in gold and a jewel.
- **Wandering event** (one per region, seeded): a Race Fighter ambush that finds the party after some minutes in the zone. Gives rhythm without a timer. **Built 2026-11-13** (numbers Proposed): `WorldMap.ambush` names the Race Fighter and the angle it comes from (a random stream of its own, so a map is the same as before); `WorldRunner` spawns it awake `WorldRegion.ambush_distance_px` (700) from the nearest player `ambush_after_ticks` (14400, four minutes) into the outing, never while someone stands in the outpost's ring; it counts as a Fighter beaten; a fall of the party, or leaving it `despawn_ticks` behind, puts it away and it is due again after the same time. The state is saved and checksummed for rollback. The scene says "<Fighter> ambushes you!".
- **Hard camps** (red banner, opt-in by walking up): +2 monster levels, better chest. Never hard by surprise. **Built 2026-11-13** (numbers Proposed): `WorldRegion.hard_camps` (1) ordinary camps of a map are marked `hard` (boss yards never); their soldiers are `hard_level_bonus` (2) levels up, their chest is `hard_chest_depth_bonus` (1) deeper with `hard_chest_gear_bonus` (1) more gear. They sleep like any camp and wake only by walking up; a tall red banner (`hard_banner` decor) and a larger minimap dot show them from afar. Online the server pays a hard chest as a plain one for now.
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

**Owner netcode (2026-12-03, step 8a).** An outing plays on `OwnerSession` by default (`WorldGame` has the `owner_*` contract): the host decides camps, bosses, gods, hazards that hurt others (relayed to the victim's machine), kills and pay; each machine its own fighter and chests; late join, a leaver and the host leaving work as in dungeons. `?kf_net=rollback` keeps `PartySession`. Realm attacks are sieges and stay on PartySession. See [online-combat.md](online-combat.md#party-netcode-the-owner-decides-proposed).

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

## 7b. Field bosses, the braziers and the gods (added 2026-11-05, Ricardo)

Ricardo: "4 new bosses per each race. Once you kill all 4 you get access to a special arena where you fight one of the gods for the race. A god battle is an epic battle against something even bigger than a boss, full of mechanics, about 10 to 15 minutes. You can track them by adding 4 braziers next to the portal to the god arena."

### The shape
- **6 races, 4 new bosses each = 24 field bosses**, living in the race's region of the Marches (one lair each, placed by the generator, not hidden: a banner and a lit path). They are new bosses, apart from the 18 dungeon bosses, and follow every rule in [boss-uniques.md](boss-uniques.md): a signature mechanic no other boss has, slow, telegraphed and heavy, **never stunned or moved**.
- **The god portal** stands in the region's outpost-side clearing (or beside the region's dungeon gate), with **4 braziers** beside it. Each field boss killed lights one brazier (a flame in the boss's color). With 4 lit the portal opens. Players see their progress from the outpost without any menu.
- **God arena**: a separate zone (its own seeded map, no camps, no patrols) holding one god. Same sim rules as a zone, so the perf cap is easy: god, a few summons at a time, up to 4 players.
- **Progress is per character** (like `dungeon_floors`): the braziers lit are a small set on the sheet (`world_bosses`: ids killed). In a party, a boss kill lights the brazier for every character present at the death (so a friend who joins late is not locked out of what the party did, and nobody has to repeat bosses to bring others). The portal opens for each character with all 4.
- **A boss can be fought again** after it dies (it returns on the next expedition; camps reset too), so the braziers are a record, not a one-off chance. The god also repeats.
  - **As built (2026-11-05 to 07):** camps, patrols, chests and bounties are new each outing, but a beaten field boss stays beaten (its yard quiet, its chest opened, its brazier lit) until the **Timeline Manager** (built 2026-11-07, Ricardo) rewinds it: a courtyard NPC west of the Open World gate whose hourglass rewinds one boss's yard and whose great clock rewinds a whole region (every boss stands again and the gate of the braziers shuts). Free (Proposed); quest counters and the god's flag are kept. `WorldTimeline` (rules), `TimelineManager` (his page), `tests/test_timeline.gd`.
- **Zero config**: nothing to set. The braziers explain themselves; a Tips line (once) says "Four flames open the gate".

### The 24 field bosses (sketches, each signature mechanic still to be checked against all 42 bosses)
Names are placeholders. One archetype slot each keeps the boss ledger even (see Decisions).

| Race | Boss | Signature mechanic (sketch) |
|---|---|---|
| Goblins (Crypt lands) | **Snaggle the Pit Queen** | Digs: vanishes underground and erupts under the player who has stood still longest |
| | **Old Fenwick Trapwright** | Sets trap fields that stay for the fight; the room becomes a minefield you must read |
| | **Gutrot the Cart Baron** | Rides a siege cart that charges in lines and can be sidestepped into walls to damage it |
| | **Mazka Flamecaller** | Lights braziers in the arena that empower him unless you snuff them with hits |
| Skeletons (Graveyard lands) | **Hollow Choir** | Four skulls sing in turn; the song decides which element hurts it |
| | **Knell the Gravedigger** | Digs graves that raise a Champion each; filling a grave (hitting it) cancels the rise |
| | **Sir Marrow-and-Wren** | Duelist who mirrors the player's last attack type and punishes repeats |
| | **The Bone Cartographer** | Redraws the arena floor into safe and deadly tiles, flipping on a beat |
| Orcs (Warcamp lands) | **Throg Skullbanner** | Rally banner: soldiers near it hit harder; carry the banner to a corner and cut it |
| | **Urzha Warchanter** | Chant stacks a buff that ends in a mass slam; interrupt by hitting the drum totems |
| | **Gorrek Cleaver-Twin** | Splits into two half-Health twins that must die within 5 s of each other |
| | **Bloodrage Hakka** | Bloodrage scales with Health lost by his *allies*, so kill escorts last |
| Trolls (Caverns lands) | **Mossback** | Regrowth: heals through moss patches; burn or cut the patches to stop it |
| | **Boulderchin** | Throws and re-collects boulders that become cover for a while |
| | **Old Greasetooth** | Poison cauldron in the room's center that fills a gas level; dodge to keep it low |
| | **Stalagmaw** | Ceiling collapses in a pattern shown on the floor one beat early |
| Demons (Ember Forge lands) | **Cinderwick** | Contracts: marks a player; if the mark dies he gains power (marked player must survive) |
| | **Lady Brimstone** | Lava tide that rises and falls on a clock; safe ground shifts |
| | **Ashen Magistrate** | Judgement: names a rule (don't move, don't attack) that all players must keep for 3 s |
| | **Forgeborn Axel** | Anvil phases: you reforge his armor by timed hits or it doubles his defense |
| Dragonkin (Dragon's Roost lands) | **Skaldrake** | Aerial: flies over the arena and drops shadows to dodge; lands for the damage window |
| | **Emberquill** | Breath cones that leave fire the whole party must route around |
| | **Wyrm-Priest Ossuun** | Egg clutch: hatchlings grow into adds unless eggs are broken early |
| | **Glacial Vael** | Frostbound arena: standing still builds Frost, moving too fast cracks the ice |

### The six gods
A god is the race's deity, **bigger than a boss**: a large model, an arena that changes, **5 phases**, a fight of **10 to 15 minutes** for a party that plays well (Proposed target: 12 for 4 players, 15 for a solo player; Health is scaled so it holds: `RaceGod.target_seconds`, checked with a bot sim like `balance_sim`). Same boss rules (never stunned or moved).

| Race | God | Core idea |
|---|---|---|
| Goblins | **Grubb, the Mother of Mud** | The arena is a bog: the floor is the enemy (mud slows, geysers erupt), phases flood and drain it |
| Skeletons | **Morwen, the Hollow Queen** | Death and rebirth: she "dies" at each phase and returns with a rule changed |
| Orcs | **Gor'Thak, the Red Maw** | War god: waves of the camp's army come in formation; you break formations to open his hit window |
| Trolls (built 2026-11-07, [troll-lands.md](troll-lands.md)) | **Ulgrim, the Mountain** | The arena itself is his body: platforms rise, walls close, the room is a puzzle in motion |
| Demons | **Zul'Vahar, the Ember Crown** | Contracts and trials: each phase is a rule set (no healing, no dodging, burning floor) |
| Dragonkin | **Aurelion, the Sky-Father** | Three-dimensional pacing: dives, storms and a phase fought *on* his wing |

Fight structure (every god): **5 phases of about 2 to 3 minutes**, each with its own mechanic and a visible arena change; **a short rest between phases** (shrine, 15 s) so the 10 to 15 minutes are a rhythm, not a wall; **an enrage-free design** (the fight gets harder by pattern, never by a hidden timer); **phase checkpoints** (Proposed): if the whole party falls, you restart *at the beginning of the phase you died in* with full Health, up to 3 retries per entry, so a 12 minute fight is not lost to one mistake; after the retries the run ends. That also keeps web sessions fair.

### Rewards and meaning (Proposed, Ricardo to decide)
- First kill of a god: a **trophy Skill** (like the existing boss trophies: a Skill made of the god's moves, `data/supers/trophies/` pattern) and a title. Every kill: a god chest (Rare gear guaranteed, double jewel weights) and a **god unique** (see Decisions).
- Field bosses drop the world chest's best roll (always Uncommon at least, a Rare chance) and the brazier. They do **not** drop the 18-slot dungeon uniques (the ledger stays even); a second set is the question below.

### Cost and scope honesty
This is the largest part of the proposal: 24 bosses plus 6 gods is more boss content than the 18 dungeon bosses took, each with models, moves, tests and a unique-mechanic check. So the build order separates it: the world ships with **one race's 4 bosses and its god** first (goblins), then the other races follow as content PRs.

## 8. What changes in existing systems

Per [dependency-map.md](../dependency-map.md) (re-read at build time): the `open_world` stop and `StopReveal`; `QuestGuide` and `Tips`; the Glossary (new part **The Marches**); `RunLoot` and `SuperTally` (a new source); `DungeonRun` (a world dungeon gate starts a run and returns to the world); the server (`Gateway`, a `WorldKeeper` like `SurvivorKeeper`, seats and checkpoints); `StateCodec`/`StateUtil` for new sim state (camp flags, patrol points, spawn timers: ints and arrays only); saves (waypoints seen, and the server vault); the Tour (one closing card); the mobile layout (minimap and tower reveal on touch); music (reuse the theme tracks); tests; `docs/todo.md`; CLAUDE.md.

## 9. Build order (if approved)

Each stage is a playable PR. (2026-11-07: the orcs' region, field bosses and god are built, see [orc-lands.md](orc-lands.md); the shared plumbing is `GodFight`, `WorldRun.ALL` and `WorldRegion.boss_script`, and the skill `create-world-region` is the checklist for each next race.) The field bosses and gods are content stages on top (7 below).

1. **Zone slice (solo, Crypt lands only):** `WorldRegion`, `WorldGenerator`, a `world.gd` scene on the dungeon's live floor, outpost, 4 camps, proximity spawn and despawn, camp chests, the gate opening it. Tests: `tests/test_world_generator.gd` (same seed same map, every POI reachable, no camp inside a wall), `tests/test_world_run.gd`.
2. Landmarks, patrols, Race Fighter camps, wandering event, bounties.
3. Gates and waypoints: region 2 (Graveyard lands), the dungeon gate hand-off, gating by dungeon boss.
4. Online party of 4: `WorldGame`, seats, late join, checkpoints, tombstones, bench `world` mode.
5. Quest credit, guidance, Glossary, Tour card, tips, mobile check.
6. Regions 3 to 6 (data plus looks; the generator is shared).
7. **Field bosses and gods**: braziers, portal and god arena machinery (`WorldRegion.bosses`, `RaceGod`, phase checkpoints, `world_bosses` on the sheet, tests), then the goblins' 4 bosses and Grubb, then one race per PR.
8. Balance pass (on request); 8 players if the numbers allow.

Camps also hold a god's shrine (two a map, from the region's `decor`, built 2026-11-12, [races.md](races.md#a-mark-of-each-god-on-its-races-soldiers-built-2026-11-12-ricardo)), and the Ember Marches' civilians are demons. Art: terrain, trees, rocks and tents exist in the dressing; new are a camp banner, tower, shrine and waypoint (`tools/lowpoly/props.py`) and the Open World gate's open look.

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
10. **Field boss drops**: no dungeon uniques (recommended), or a second unique set (24 + 6 more; the even-per-archetype ledger would need extending)?
11. **God rewards**: trophy Skill on first kill plus a god chest, and one god unique each (6 more uniques)? Recommended: trophy Skill and chest in v1, god uniques later.
12. **Phase checkpoints** for the god fight (restart at the phase, 3 retries) as recommended, or a full restart?
13. **First content**: goblins only (4 bosses + Grubb) with the slice, then one race per PR (recommended)?
14. **Names and mechanics**: the 24 boss and 6 god sketches are placeholders; OK to refine them one race at a time when each is built?
