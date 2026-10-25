# Dungeons

Procedurally generated maps where the party fights from the **start room** to the **chest room** at the end, one chest per player (see [overview.md](overview.md#game-loop): no loot on the floor, no interact button). This page covers the **map generator** (built 2026-10-24) and **playing** a dungeon (built 2026-10-25, solo): the courtyard's Dungeon door, the monsters, locked rooms, gates, kills' XP, the end chest and the Level up pages.

Add maps and themes with the **create-dungeon** skill (`.claude/skills/create-dungeon/SKILL.md`).

## Levels (decided 2026-10-24)
Each dungeon theme has 4 difficulty levels. The first theme is the **Crypt**, full of **goblins** (see [races.md](races.md): the race is `data/races/goblin.tres`, a rank is a unit type in `data/units/`); the second is the **Graveyard**, full of **skeletons** (see [The Graveyard](#the-graveyard-built-2026-10-25)).

| Level | Rooms hold | At the end | Extras |
|---|---|---|---|
| 1 | Grunts only | A **Champion** | no mini-boss, no gates |
| 2 | Grunts and Champions | An **Elite** | 1 mini-boss (a Champion), 1 gate |
| 3 | Grunts, Champions and Elites | A **Fighter** at the monster level | 1 mini-boss (an Elite), 1 gate |
| 4 | As level 3 | A **boss** of the race instead of the Fighter: it guards the chest room | 2 mini-bosses, 2 gates |

A spawn's `rank` is a unit type id (`grunt`, `champion`, `elite`, `fighter`, `boss`) and its `unit` is `<race>_<rank>` (`goblin_grunt`). The final boss (decided 2026-10-25: a level 4 dungeon always ends with one, in the chest room, no optional room) is drawn, one per seed, from the theme's `bosses`: the Crypt's are built (2026-10-25: `goblin_warlord`, `goblin_hexmaster`, `goblin_bomb_king`, see [bosses.md](bosses.md): slow, telegraphed and heavy hitting, with phases, soldiers that run in when it calls them and a drop of gold and potions); the Graveyard's are built too (the Bone King, the Lich and the Grave Knight). Enemy levels are the **monster level** (chosen apart from the dungeon level, see [experience.md](experience.md)) plus an offset per rank, and it **defaults to the average of the players' levels**, which they can change (decided 2026-10-25) (**Proposed**: grunt -2, champion 0, elite +2, fighter 0, boss +3, kept between 1 and 30).

## The map
- **Rooms on a lattice** (**Proposed** numbers): a 4 × 3 lattice of 22 × 18 tile cells, one room per cell (9 × 7 to 16 × 12 tiles), 8 to 12 rooms, 64 px tiles, so a map is 88 × 54 tiles. Corridors are 3 tiles wide and bend once, between touching cells. The tree grows from the start room in the left column; the chest room is the deepest leaf on a main path of at least 5 rooms; the rest are side rooms and dead ends. 25% of touching, unlinked rooms get a **loop** corridor (never the start or chest room).
- **Walls** are the tiles within 2 of any floor, merged into rectangles (`DungeonMap.wall_rects()` → `SimConfig.walls`); the world is centered on the origin like the arena.
- **Room kinds**: `start` (4 start tiles, no enemies), `combat`, `ambush` (the enemies appear when a player steps in), `trap` (rows of timed spikes and a few enemies), `rest` (a spring, no enemies, at most 1), `mini_boss` (the deepest side rooms), `chest` (the end guard in the middle with escorts, and the chests along the wall opposite the entrance; on level 4 the guard is the boss, alone, and the room is the boss room: `DungeonMap.boss_room == chest_room`). Room locks: ambush, mini-boss and chest rooms lock their doors until their enemies die; combat rooms 50% of the time. There is **no treasure room** (no loot during a mission); the chests are the only reward.
- **Gates and switches**: a gate closes a main-path corridor; a **lever** (attacked) or **floor plate** (stepped on) in a room reachable before the gate opens it, in a side room when there is one. A gate can't be bypassed by a loop. No keys.
- **Enemies**: 3 to 5 per combat room, 4 to 6 per ambush, 2 to 3 per trap room, a mini-boss with 2 to 3 escorts; ranks drawn by the level's weights. Each extra player adds **35%** more enemies per room.
- **Gold from mini-bosses** (decided 2026-10-25): a mini-boss drops a **burst of gold coins** when it dies, like Sonic's rings, and the party takes them by **walking over them** (no button). The gold is **shared by the whole party**: it is a way to get some extra loot for doing the optional rooms. In the map, the mini-boss's spawn has `drop {kind: gold, coins, value}`. **Proposed** numbers: 8 to 12 coins, each worth 5 plus 1 per level of the mini-boss; it doesn't scale with the party (one shared pool), and level 1 has no mini-boss, so no gold. What gold buys isn't designed yet. This is the one exception to "no items on the floor" in the overview.
- **Chests**: `party_size` chests (1 to 4), slot = player (the player's color). What drops is in [loot-drops.md](loot-drops.md) (baselines, 2026-10-25).
- **Minimap**: not data; the rooms, their links and the floor grid are enough to draw one.

## The Graveyard (built 2026-10-25)
Ricardo: "create a new dungeon called the graveyard. this will have the skeleton enemies in it." A second theme next to the Crypt (which stays goblin): `data/dungeons/themes/graveyard.tres` with the same four levels as the Crypt (grunts and a Champion; then Elites, a Fighter, a boss room on level 4), its monsters the **Skeletons** (`skeleton_grunt`, `skeleton_champion`, ...), who get up again from a pile of bones unless a hit breaks it (see [races.md](races.md#skeletons)). A pile counts as a living monster, so a locked room stays locked until every pile is broken or the bones are finished off, and the chest room's clear waits for them too.

**Proposed** (Claude's picks, to tweak): the level rules are the Crypt's, untouched; the room kinds lean to fights (combat 50, ambush 25, trap 15, rest 10, against the Crypt's more even mix); the boss room draws from three **placeholder** bosses (`skeleton_bone_king`, `skeleton_lich`, `skeleton_grave_knight`) until the skeleton bosses exist. A theme can carry a look: `art/style/dungeon_looks.tres` (`DungeonLook`, found by `DungeonLooks.look_of(theme id)`) gives its floor and wall colors and its decoration, drawn by `DungeonPainter`: the Graveyard has mossy floor tiles, iron fence walls instead of brick and small graves scattered over the floor of every room but the start room. A theme with no look keeps the Crypt's stone and brick. The Gatekeeper lists it with a gravestone emblem (`art/icons/menu/dungeon_graveyard.png`).

![Graveyard level 3, a locked room](../screenshots/dungeons/graveyard_locked_room.png)
![Graveyard level 4, seed 7](../screenshots/dungeons/graveyard_4_seed7.png)

## Seeds and determinism
`DungeonGenerator.generate(theme, level, seed, party_size, monster_level)` gives the same `DungeonMap` on every machine: integer math and `DungeonRng` (xorshift32), never the engine's generator, floats or time. Online co-op sends those five numbers. The layout depends only on theme, level and seed (a party of 1 and a party of 4 walk the same rooms); enemies and chests also depend on the party. If a layout can't be built (no deep enough leaf, no gate that a loop doesn't bypass), the next try is drawn (`attempt` in the map; no theme needs more than a dozen).

## Data
- `data/dungeons/themes/<theme>.tres` (`DungeonTheme`: race, bosses, sizes, room weights, enemy counts, trap numbers) and `data/dungeons/themes/<theme>/level_<n>.tres` (`DungeonLevel`: rank weights, end rank and escorts, mini-bosses, boss room, gates); the coin numbers are on the theme (`mini_boss_coins`, `coin_value_*`).
- A generated map is a `DungeonMap` resource (`scripts/sim/dungeon_map.gd` documents every field); `data/dungeons/samples/` holds the Crypt's and the Graveyard's four levels (seed 7, party 2 at level 10) as examples, and `test_dungeons.gd` checks they still match the generator.
- Previews (PNG, rooms by kind, white border = locked, enemies by rank): `python3 tools/dungeon_preview.py crypt 4 7 --party 2 --mlevel 10` writes `docs/screenshots/dungeons/crypt_4_seed7.png`; `--save` also writes the `.tres`.

![Crypt level 4, seed 7](../screenshots/dungeons/crypt_4_seed7.png)

## Playing a dungeon (built 2026-10-25, solo)
The courtyard's **Dungeon door** leads down a stair to the **gate hall**, the staging area, a walled hall east of the castle (the same world, so Online mode shows everyone standing in it). In it, the **Gatekeeper** stands behind his lectern in front of the great gate; using the lectern opens his menu (`dungeon_gate.gd`):

- **Dungeon** (the Crypt or the Graveyard) and **Level** (1 to 4, the layout and which ranks appear).
- **Monster level** (the level of the monsters), apart from the dungeon level: suggested as the party's average (`XpRules.suggested_monster_level`), changeable with - and +, and "Party's level" brings the suggestion back (decided 2026-10-25, see [experience.md](experience.md)).
- **In the staging area**: everyone standing in the hall goes down together (4 at most); **Descend** starts the run with a fresh seed.

![The gate hall](../screenshots/dungeons/gate_hall.png)
![The Gatekeeper's menu](../screenshots/dungeons/gatekeeper_menu.png)

A descent is a `DungeonRun` (theme, level, monster level, seed, party) that the dungeon scene plays (`dungeon.gd`, drawn by `dungeon_painter.gd`): the map's walls are `SimConfig.walls` and the camera scrolls both ways (`ArenaView.scroll_vertical`; the floor is drawn live, only what is on screen, `ArenaView.live_floor`). The whole fight kit works. `DungeonRunner` (`scripts/sim/`, integer math) runs the rules each tick:

- **Teams**: players are team 1, monsters team 2 (`FighterStats.team`, `CombatSim.hostile`; team 0 is everyone against everyone, as in Versus). Monsters are soldiers of the theme's race (goblins, skeletons) of the map's units and levels with their gear (`monster_stats`), and a mini-boss drops its map `drop` (coins, value, potions).
- **Sleeping monsters** (`FighterState.dormant`): the idle ones stand still until a player walks into their room, so nothing chases through walls (there is no pathfinding). An **ambush** room's and the boss's spawns arrive on entry.
- **Locked rooms** shut their doors (`CombatSim.doors`, solid like walls, in the saved state) once a player is inside and none stands in a doorway (56 px), and open when the room's monsters are dead.
- **Spikes** rise on their cycle and hurt whoever stands on them for **12% of their Health** (`trap_damage_percent`), at most once every 45 ticks (`trap_hit_gap_ticks`), a "hazard" event (`CombatSim.hazard_hit`).
- **Gates, levers and plates** (built 2026-10-25): a gate (`gate` feature) starts shut and solid like a locked room's doors (`CombatSim.doors`, drawn as thick iron bars with a gold edge). A **floor plate** opens its gate when a living player stands on its tile; a **lever** when a living player's attack is in its active frames within `DungeonTheme.lever_reach_px` (110 px) of it (a melee swing or a Special; a projectile doesn't pull it yet). Either opens its gate **for good**, and only that one (`DungeonRunner.gates`, `switched`, the `gate_opened` event; the view says "A lever clunks. A gate opens." with the `lever_pull` and `gate_open` sounds). The runner recomputes the sim's shut doors from the locked rooms and the closed gates every tick, so the two never fight over a door.
- **XP**: `DungeonRunner` turns every kill into XP as it happens (`XpRules`, see [experience.md](experience.md)): the rank's pool times the monster's level (x3 for a mini-boss, the spawn with a `drop`), split by the party, times the player's level difference and mode (Easy for now). A skeleton counts once its bones are broken. Kill XP is kept whatever happens (a fall, Leave the dungeon); it is added to the character when the dungeon ends, when the chest is broken and when leaving (`dungeon.gd`'s `_bank_xp`), and saved at once.
- **The end**: the chest room's monsters dead clears the dungeon; every player down fails it. The party's **gold is kept if the dungeon is cleared** and lost if the character falls (confirmed 2026-10-25; it is paid into the account's gold, the Gemsmith's). Esc opens the menu (Resume, Controls, Leave the dungeon).
- **The end chest** (built 2026-10-25): once the dungeon is cleared each player's chest (slot = player) glows (a ring on the floor) and **Use by it breaks it open** (`DungeonRunner.open_chest`, within `chest_reach_px`, 90 px): `ChestRoller` rolls it from the dungeon seed and slot at the dungeon level (Easy; the boss's extra rolls, always on level 4 since the chests open only once it is dead), the loot goes to the account chest (`AccountChest.receive`, saved at once; a piece that doesn't fit is sold for gold) and the chest's XP (125 x monster level x dungeon level, not shared) to the character. First a **warning** if the account chest has fewer than 3 free places (`ChestConfig.warn_free_slots`: "Break the chest" or "Not yet"), then a **reveal** (`chest_reveal.gd`): the gear, jewels and gems as tiles with the focused one's name, the gold (and what was sold), the XP and any level gained. Use anywhere else after a clear says where the chest is, and a second Use within 4 seconds leaves without it.
- **After the run**: Use (away from an unopened chest, or by an opened one) goes back up to the gate hall, by the **Level up pages** when the XP earned levels (see [progression.md](progression.md)). The overlay shows the gold kept, the XP and the levels to pick.

![A gate, shut](../screenshots/dungeons/gate_shut.png)
![A lever, pulled](../screenshots/dungeons/lever_pulled.png)
![The chest waits](../screenshots/dungeons/chest_waiting.png)
![The chest's warning](../screenshots/dungeons/chest_warning.png)
![What the chest held](../screenshots/dungeons/chest_loot.png)

![A locked room](../screenshots/dungeons/run_locked_room.png)

Tools: `tools/dungeon_shots.gd` takes these screenshots under `xvfb-run` (its header has the command). Tests: `tests/test_dungeon_run.gd` (gates, XP, chests and the scene), `tests/test_level_up.gd`.

## Set dressing (built 2026-10-25)
Each theme has a **dressing set** in its `DungeonLook` (`art/style/dungeon_looks.tres`, written by `python3 tools/gen_dungeon_looks.py`): a list of `DungeonProp`s (`scripts/game/dungeon_prop.gd`: kind, `every` = one tile in this many, the room kinds it appears in, two colors, an optional light) drawn by `scripts/game/dungeon_dressing.gd`. Three placements: **floor** decals (bones, bone piles, rubble, puddles, blood, cracks, moss, coffins, candles, flowers, weeds, mushrooms, graves, drifting mist; the first matching prop in the list wins a tile, so room-specific entries go first), **wall** art on the faces that look onto the floor (torches and lanterns that flicker and throw a soft pool of light on the floor, banners, carved plaques, cracks, chains, vines, cobwebs) and **room** pieces (rugs in the start, chest, boss, mini-boss and rest rooms). Rooms read differently: traps hold bones and chains, ambush rooms blood, rest rooms candles and flowers, the chest and boss rooms rugs and coffins. Placement is a pure integer hash of the dungeon's seed and the tile, computed once per run, so the same seed looks the same for everyone; it is **art only** (no collision, nothing in the sim, floor decals skip feature tiles and rugs skip rooms with spikes, levers, plates or gates, glow is faint so fights stay readable). The Crypt is stone, torchlit, with ragged banners; the Graveyard is a mossy yard with lanterns on the fence, graves, mist, flowers and mushrooms. A new theme adds an entry in `tools/gen_dungeon_looks.py` (its prop kinds are the lists in `DungeonDressing`). Test: `tests/test_dungeon_dressing.gd`. Screenshots (before | after): `docs/screenshots/dungeons/dressing/`, made with `tools/dungeon_shots.gd -- dungeon out.png theme=<id> room=<kind>`.

![Crypt, a combat room](../screenshots/dungeons/dressing/crypt_combat_before_after.png)

![Graveyard, a trap room](../screenshots/dungeons/dressing/graveyard_trap_before_after.png)

## Not built yet
The other themes (caves, flooded ruins, frozen keep: each needs its race), the goblin and skeleton bosses (placeholders now; the boss room's boss stands in as an Elite), the boss room's reward beyond its extra rolls, what gold buys, difficulty modes (a run is Easy), a projectile pulling a lever, and a daily seed. See [../todo.md](../todo.md).

**Co-op descents (built 2026-10-25)**: in Online mode the Gatekeeper takes everyone standing in the gate hall (4 at most) down into one dungeon, played by every player's game at once on rollback netcode through the room's host: `DungeonGame` (map, sim and runner as one deterministic game), `PartySession` (rollback for N players), `OnlineDescent` (the party's setup). Each player has their own fighter, chest, XP and the whole gold pool; a player who leaves is out at the frame the host saw. How it works and the messages: [online.md](online.md#co-op-descents-built-2026-10-25). Tests: `tests/test_descent.gd`, `tests/test_online_descent.gd`.

**Tombstones (built 2026-10-25, Proposed numbers)**: in a co-op descent (two or more players) a fallen player lies as a **tombstone** where they fell (`FighterStats.tombstone`, set by `DungeonGame`). Their teammates' attacks, projectiles and bombs hit it (`CombatSim.can_strike`; monsters never do and ignore it; it doesn't block movement); every hit counts once per attack and cracks the stone, and the 5th (`SimConfig.tombstone_hits`) breaks it: the player gets up on the spot with 30% of their Health (`revive_health_percent`) and 2 seconds of invulnerability (`revive_grace_ticks`). The run is lost only when every player is down (a tombstone doesn't count as alive); a solo descent has no tombstone, a fall ends it. Events `tombstone`, `tombstone_hit`, `revive`; drawn by `ArenaView._draw_tombstone`, sounds reuse the bones' (`bones_broken`, `bones_rise`). The server referee runs the same `DungeonGame`, so it follows revives with no change. Test: `tests/test_tombstone.gd`.

**Minimap and Gatekeeper lines (built 2026-10-25)**: the run's top right corner draws a minimap (`scripts/game/dungeon_minimap.gd`): the floor tiles within 6 tiles of where the player has walked, the player's dot, and the gates and the end chest once seen. The Gatekeeper says a line about the chosen level (`DungeonTheme.gatekeeper_lines`, data in the theme's `.tres`). Test: `tests/test_dungeon_run.gd`.

**Music, staging count and the daily seed (built 2026-10-25)**: a run plays its theme's track (`crypt` or `graveyard`, else `battle`); the gate hall shows "In the staging area: N of 4"; the Gatekeeper's **Today's seed** plays `DungeonRun.daily_seed(day)` so everyone gets the same dungeon that UTC day.
