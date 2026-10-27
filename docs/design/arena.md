# The Arena (waves)

Decided by Ricardo 2026-10-27, built the same day (`scripts/game/arena.gd`, rules in `scripts/sim/arena_waves.gd`, numbers in `data/arena/arena_config.tres`, test `tests/test_arena.gd`). It replaced the 2026-10-25 duel pit. The Arena door in the Kingdom courtyard is open.

## What it is
The Arena is where you fight mobs again. Waves of soldiers come into a pit one after another.
- **5 waves make a round**; the 5th wave of a round is the **hard wave**.
- **Round 1**: grunts and champions; the hard wave brings **an Elite per player**.
- **Round 2**: all soldier types (grunt, champion, elite); the hard wave brings **a Fighter per player**.
- **The hard wave's cue** (built 2026-10-27): its banner is red, the screen edges pulse red for a moment and `jingle_hard_wave` plays in place of the normal wave jingle.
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
Dueling is PvP and the Arena is PvE, so the old duel pit (a best-of-3 against an AI rival of any archetype preset, `duel_pit.gd`, test `test_duel_pit.gd`, XP of a Fighter kill for a win, no loot) is its own place again: the **Duel Pit door** in the keep wall between the Arena and the Dungeon. Kingdom mode only, like the Arena. **Player vs player** (Ricardo, 2026-10-27: "the dueling arena was for player vs player, we can add AI as well"): the Opponent row picks the AI rival or a **second player** on their own gamepad (two gamepads: P1 and P2 each on one; one gamepad: P1 on the keyboard, P2 on the pad), who plays the chosen preset; a duel against a friend gives no XP (it could be farmed). Online players duel on the Online courtyard's dueling ground.

## Not built yet
Co-op / Online (party waves scale already but no party can enter), Medium and Hardcore modes, a best-round record, art and sound for the hard wave. See [../todo.md](../todo.md).
