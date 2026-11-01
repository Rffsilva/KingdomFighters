# The Arena (waves)

> **Retired 2026-11-01**: the Arena door became the **Survive** door into Survivor mode ([survivors.md](survivors.md)); nothing leads to the wave Arena below any more. The Duel Pit (at the end) is unchanged.

Decided by Ricardo 2026-10-27, built the same day (`scripts/game/arena.gd`, rules in `scripts/sim/arena_waves.gd`, numbers in `data/arena/arena_config.tres`, test `tests/test_arena.gd`). It replaced the 2026-10-25 duel pit. The Arena door in the Kingdom courtyard is open.

## What it is
The Arena is where you fight mobs again. Waves of soldiers come into a pit one after another.
- **5 waves make a round**; the 5th wave of a round is the **hard wave**.
- **Round 1**: grunts and champions; the hard wave brings **an Elite per player**.
- **Round 2**: all soldier types (grunt, champion, elite); the hard wave brings **a Fighter per player**.
- **The hard wave's cue** (built 2026-10-27): its banner is red, the screen edges pulse red for a moment and `jingle_hard_wave` plays in place of the normal wave jingle. Dungeon bosses pulse the edges the same way when they call soldiers (2026-10-28).
- **Round 3**: all soldiers **plus a Fighter per player in every wave**; the hard wave is **a boss**.
- At the end of each round you decide: **go on**, or **walk out**. **You only get a chest if you walk out** (decided 2026-10-27): one chest, rolled as a dungeon of level = the last round cleared (better tiers and rarity the deeper you got, the boss bonus once you cleared 3 rounds). Falling gives no chest (kill XP is kept).
- **Endless** (decided 2026-10-27): rounds go in cycles of 3 (round 1, 2 and 3 rules over and over), and **every cycle is harder**.
- When you start, you pick a **race** and a **monster level** (the character's level by default). The loot gets better every round.

## How it plays (Proposed, Claude's readings of the rest)
- A wave: `base_count` (4) soldiers, +1 per wave, +60% per extra player; the champion share in round 1 grows from 0% to 40%; from round 2 the grunt / champion / elite weights shift toward elites (`soldier_weights`). The hard wave is half a wave of escort plus the special units.
- Levels: the monster level plus the rank offset the dungeons use (grunt -2, champion 0, elite +2, fighter 0, boss +3), plus 1 per round after the first.
- Races: Goblin and Skeleton (the races with soldier gear and bosses, the Crypt's and the Graveyard's). Bosses come from that race's dungeon theme and call their soldiers as in the dungeons.
- A fresh wave starts 150 ticks after the last falls; the first after 120. Soldiers drop potions as usual.
- **Harder cycles** (Proposed numbers, `ArenaConfig`): each cycle past the first makes every wave +25% bigger, the monsters +2 levels (and +1 level per round on top, as before), brings +1 Fighter per player to each ordinary wave of its 3rd round, and one more boss per 2 cycles at that round's hard wave.
- **Rewards**: kills give XP as in a dungeon (split by party size), kept whatever happens. Going on heals you fully (`round_heal_percent`). Walking out opens the chest (`ChestRoller`): gear, jewels, a gem and gold to the Armory, its XP to the character.
- **Falling** ends the run with no chest. Esc is the same as falling. Levels earned are picked at the Trainer.

## The Duel Pit
Dueling is PvP and the Arena is PvE, so the **Duel Pit door** in the keep wall between the Arena and the Dungeon is the **player vs player** place (reworked 2026-10-27, Ricardo's streamlining round 2): always open in Kingdom mode, best of 3 against a **second player** on their own gamepad (two gamepads: P1 and P2 each on one; one gamepad: P1 on the keyboard, P2 on the pad) who plays the chosen archetype preset at the chosen level (`duel_pit.gd`, test `test_duel_pit.gd`); no XP and no loot (it could be farmed). **AI opponents are gone from Kingdom mode**: the Versus mode plays any empty side by the AI. **The exit**: Esc, Start or the touch Menu button cancels a duel in progress (back to the menu, no result; a line at the top of the screen says so) and Esc or "Step back" on the menu leaves for the courtyard. Online players duel on the Online courtyard's dueling ground (the Duel Pit door there says so). Proposed reading: the Duel Pit stays as the duel place and only its AI rival moved out.

## The Arena online (built 2026-10-28, numbers Proposed)
Online mode has a real **Arena party**: up to 4 players standing in the Arena's yard go into the pit together when one speaks to the Arena Master (race, soldiers' level, Enter the pit), and a player can join a pit in progress or continue the kept Arena from the same menu. It is the co-op descent's twin: one deterministic game (`ArenaGame`: the pit's `CombatSim` plus `ArenaWaves`, 4 seats) on rollback netcode through the room's host (`OnlineArena`, `PartySession`), with a newcomer handed the game as text; the run is a "descent" whose setup has `theme = ArenaGame.ARENA_KIND` (100) and `level` = the race's index (`WorldLink.request_arena`, `is_arena_setup`), so no new protocol. **Rounds**: after a round the party has `ArenaGame.DECISION_TICKS` (15 s) to decide, then the next round starts by itself; a player who walks out in that time (Menu, Walk out of the Arena) opens the chest of the last round cleared, one who walks out at any other time forfeits it (the kills' XP is kept), a player who falls stays down and the run ends when the party has fallen. **Server**: through the game server an `ArenaKeeper` (the Gateway's, instead of a `DungeonReferee`) trusts the players' games (Ricardo does not mind cheating): it keeps the game every 15 s as the Kingdom's Arena slot (`DungeonSaves` kind `arena`, one per Kingdom, closed by the idle close like the dungeon's), pays the kills' XP ("ARENA|kill xp|chest xp|chest level|rounds|Fighters beaten") and the chest, and answers with the chest reveal; in a peer to peer room the XP and the chest go to the player's own roster and Armory. Scene `arena_party.gd`, menu `arena_desk.gd`, tests `test_arena_party.gd`, `test_online_arena_world.gd`, `test_arena_gate_server.gd`.

## Not built yet
Medium and Hardcore modes in the Online Arena (Easy only), the Online Arena's kept slot on the Arena Master's menu shows names but not the round, a best-round record, art and sound for the hard wave. See [../todo.md](../todo.md).
