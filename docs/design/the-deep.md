# The Deep (step 1: the climb, built 2026-11-11, numbers Proposed)

The endgame for a level 30 character. Ricardo approved the spec and chose "Go with your answers" on 2026-11-11: a 12 minute clock, a theme drawn at random, and Medium and Hardcore off the Gatekeeper.

## What it is

- It opens at level 30 once the Dragon's Roost third floor is beaten (`DeepConfig.open_level`, `open_theme`, `open_floor`). The Gatekeeper then lists the Deep after the six dungeons.
- A run at **Depth D** (1 to 10) is one boss floor of a theme drawn from the seed (`DeepConfig.theme_index`), the theme's last floor, with the monsters at level 30 + D (`DeepConfig.base_level`). The player's own level stops at 30.
- A **sand clock** of 12 minutes (`clock_ticks`) runs from the start and shows on the HUD as an hourglass and a time; it turns red in the last 2 minutes (`clock_warn_ticks`). It stops at the boss's death or at a fall.
- Clearing **in time** opens the next Depth (`CharacterSheet.deep_open`, up to `last_depth`). Clearing late still pays and counts as a cleared Depth (`deep_best`) but opens nothing.
- From Depth 6 every pack holds an Elite and one Grunt in three is a Champion (`elite_from_depth`, `champion_every`).
- Every fifth Depth (5 and 10) the boss room also holds a Race Fighter (`fighter_every`).

## Pay

- Gold is 100 x the monsters' level, as in every chest.
- Depths 5 and 10 roll one more jewel (`jewel_roll_depths`, `extra_jewel_rolls`) and double the unique's chance (`unique_every`, `unique_chance_percent`).
- A character's first clear of each Depth adds a Jewel of Chaos (`first_clear_jewel`, `first_clear_jewels`), in time or late.
- The best Depth shows on the character's slot banner ("Deep N") and beside the Kingdom chip on the courtyard's bar as an hourglass and a number.

Measured with `tools/pacing_sim.gd` (a level 30 character, mean of 6 themes x 5 seeds):

| Depth | Monster level | Kill XP | Chest XP | Renown | Gold | Jewel rolls | Unique chance |
|---|---|---|---|---|---|---|---|
| 1 | 31 | 30925 | 17050 | 47975 | 3100 | 3 | 10% |
| 5 | 35 | 45176 | 26250 | 71426 | 3500 | 4 | 20% |
| 10 | 40 | 60538 | 30000 | 90538 | 4000 | 4 | 20% |

XP past level 30 becomes Renown for the Kingdom ([kingdom.md](kingdom.md)).

## How it is built

- **The Depth is read from the monster level.** A normal run never goes past 30, so `DungeonRun.depth` is `DeepConfig.depth_of(monster_level)` and an Online setup (the `S|` and `G|` texts, the checkpoints) carries nothing new. The host redraws the theme from the seed (`WorldLink._start_descent`).
- **The generator** applies the Deep in `DungeonGenerator._deepen` with its own random streams, so a depth 0 map is unchanged.
- **Scaling past 30.** `StatRules.levels_past_first` stopped at level 30, so `FighterStats.deep_levels` carries the levels past it for Deep monsters only: Health, Mana, Stamina, carry capacity and damage. A Race Fighter's gear and stat points still stop at 30.
- **The clock** is sim state (`DungeonRunner.ticks`, `clear_ticks`, `clock_limit`), saved, loaded and checksummed, so rollback and checkpoints agree.
- **Online.** The party plays the lowest open Depth among its members (`DeepRules.party_depth`; a character's text carries its open Depth). The server pays through `DungeonRewards.deep_clear`, capped by the vault's open Depth so a client cannot claim one it has not opened. A chest forgotten or closed at the Gatekeeper counts as late.
- **Tunables** all live in `data/dungeons/deep_config.tres` (`DeepConfig`).

## Not built (steps 2 and 3)

Curses, a roaming Race Fighter, Depths past 10, a Kingdom board and a weekly seed. See [todo.md](../todo.md).

Tests: `tests/test_deep.gd`, `tests/test_online_descent.gd` (`test_the_deep_online`).
