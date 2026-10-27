# The Arena (waves)

Decided by Ricardo 2026-10-27, built the same day (`scripts/game/arena.gd`, rules in `scripts/sim/arena_waves.gd`, numbers in `data/arena/arena_config.tres`, test `tests/test_arena.gd`). It replaced the 2026-10-25 duel pit. The Arena door in the Kingdom courtyard is open.

## What it is
The Arena is where you fight mobs again. Waves of soldiers come into a pit one after another.
- **5 waves make a round**; the 5th wave of a round is the **hard wave**.
- **Round 1**: grunts and champions; the hard wave brings **an Elite per player**.
- **Round 2**: all soldier types (grunt, champion, elite); the hard wave brings **a Fighter per player**.
- **Round 3**: all soldiers **plus a Fighter per player in every wave**; the hard wave is **a boss**.
- At the end of each round you decide: **go on**, or **cash out**.
- When you start, you pick a **race** and a **monster level** (the character's level by default). The loot gets better every round.

## How it plays (Proposed, Claude's readings of the rest)
- A wave: `base_count` (4) soldiers, +1 per wave, +60% per extra player; the champion share in round 1 grows from 0% to 40%; from round 2 the grunt / champion / elite weights shift toward elites (`soldier_weights`). The hard wave is half a wave of escort plus the special units.
- Levels: the monster level plus the rank offset the dungeons use (grunt -2, champion 0, elite +2, fighter 0, boss +3), plus 1 per round after the first.
- Races: Goblin and Skeleton (the races with soldier gear and bosses, the Crypt's and the Graveyard's). Bosses come from that race's dungeon theme and call their soldiers as in the dungeons.
- A fresh wave starts 150 ticks after the last falls; the first after 120. Soldiers drop potions as usual.
- **Rewards**: kills give XP as in a dungeon (split by party size). A cleared round **opens its chest at once** (`ChestRoller`, as a dungeon of level = the round, with the boss room bonus from round 3): gear, jewels, a gem and gold go to the Armory, its XP to the character. Going on heals you fully (`round_heal_percent`).
- **Falling** ends the run; banked chests and kill XP are kept (the risk of going on is losing the next round's chest). Esc is the same as falling. Levels earned are picked at the Trainer.
- **Round 4 and up** repeat round 3: one more Fighter per player each round, monster level +1 per round, a boss every hard wave (one more per 3 rounds).

## Not built yet
Co-op / Online (party waves scale already but no party can enter), Medium and Hardcore modes, a best-round record, art and sound for the hard wave. See [../todo.md](../todo.md).
