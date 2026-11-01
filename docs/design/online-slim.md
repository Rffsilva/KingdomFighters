# Slim Online: where the cost of monsters really is (2026-11-01, Proposed)

Ricardo (2026-11-01): "The online scales pretty poorly with the amount of monsters; rewrite the engine and Online to rely on the client as much as possible and make the slimmest possible server." He has said before that he does not care about cheating (see [server.md](server.md#the-device-is-trusted)).

## Audit: what the server does per monster

**Nothing.** Read from the code (`DungeonReferee`, `SurvivorKeeper`, `Gateway`, `ServerCourtyard`, `WorldLink`):

| Mode | Who simulates monsters | What the server does | Cost grows with monsters? |
|---|---|---|---|
| Dungeon descent | every player's browser (`DungeonGame` in `PartySession`, rollback) | relays the `Q|` input packets; `DungeonReferee.trusting` plays no copy; stores a checkpoint text every 15 s; pays what the games report | No (packets carry inputs and a few places per tick; a checkpoint is a few KB zstd) |
| Survivors party | every player's browser (`SurvivorGame`) | same, `SurvivorKeeper` | No |
| Courtyard | the server, but it holds only players | `ServerCourtyard` steps a sim of the party's own fighters | No (no monsters there) |

So a rewrite to "client authoritative, slim server" would change nothing for monsters: the server already is that. Wire per party is inputs only (about the same at 10 or 400 monsters). The checkpoint stays small because `StateCodec` compresses it (measured 2.5 KB at 25 monsters, 7 KB at 400).

## What does scale with monsters: the browser's CPU

Every client plays the whole game, and rollback netcode adds to that a state save every 3 frames, and on a late input a load plus replay of up to `max_predict` (8) frames. Measured with `tools/online_cost.gd` and `tools/survivor_bench.gd` (desktop headless; the web build is several times slower):

| Monsters | Step before | Step after (this PR) | Save | Load |
|---|---|---|---|---|
| 100 | 17.3 ms | 12.2 ms | 3.8 ms | 2.6 ms |
| 200 | 56 ms | ~22 ms | 9.8 ms | 4.9 ms |
| 400 | 198 ms | ~49 ms | 15 ms | 10 ms |

Budget is 16.6 ms a tick. Two things made the step **superlinear** (so a horde fell off a cliff, not a slope):

1. `EnemyAi._slots_full` walked every fighter for every monster, every tick (n squared). Now one list of slot holders per team per step (`CombatSim.slot_holders`). Same results (dungeon checksum sum unchanged).
2. `_separate_fighters` tested every pair. Now fighters in a crowd (24+) are bucketed in cells and tested only against the cells around them, in fighter order. Same results unless a fighter is pushed over 2 body widths in one tick.

## Options for the architecture

- **A. Keep it (rollback, server relays), cut the client cost.** The server is already minimal. Work: sim speed (above), cheaper saves, fewer/shallower rollbacks. Risk: low. Monsters never travel the wire.
- **B. Host-of-sim: one player's browser runs the game, the others get snapshots.** Bandwidth then grows with visible monsters, the host's lag becomes everyone's, and joiners/leavers/host migration need work. Not slimmer than A; it only saves the other three players' CPU.
- **C. Lockstep (inputs only, no rollback).** Removes saves, loads and replays (about 1.5 times cheaper at 400 monsters, and no spikes), but every press waits for the slowest player's input: a flat input delay of about 100 to 150 ms for everyone, and a stall when one connection hiccups. The 2026-11-01 rule that a player's own character never rewinds would need a local-prediction layer to feel right.
- **D. Server runs monsters.** Moves the cost onto the 5 EUR box, the opposite of the goal.

**Recommendation: A**, then consider C only for Survivors if spikes remain after the stages below.

## Stages

1. (built, #641) Audit, `tools/online_cost.gd`, the two sim fixes, this doc.
2. (built) **Adaptive input delay** (`PartySession.heavy_step_ms`, on in `OnlineDescent` and `OnlineSurvivors` at 6 ms): when frames are heavy and the game runs further ahead of the real inputs than the delay, this player's delay grows by one (to 6, at most every 90 ticks, never back). A longer delay means fewer rollbacks, and each rollback replays heavy frames. Newcomers still assume the session's base delay. Proposed numbers. Test: `test_a_heavy_game_lengthens_the_delay_and_stays_in_step`.
3. (built) **Server proof**: `tools/online_cost.gd` plays a two player party over `PartySession` with 0 to 400 monsters: the wire stays at 73 bytes a tick whatever the count, and a checkpoint is 1 to 7 KB. The server (relay, checkpoints, payouts) holds no monsters, so its cost cannot depend on them.
4. Open: more sim cuts at 200+ monsters (AI think, `_advance_timers`, input handling are each 7 to 15 ms at 400; saves 22 ms at 400), and a real web build measurement (F3 readout, `lag:` lines). Lockstep for Survivors only if spikes remain.
5. Saves: nothing changes on disk or in the vault, so no character is wiped.
