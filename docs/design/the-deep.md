# The Deep (step 1 built 2026-11-11, steps 2 and 3 built 2026-11-13, numbers Proposed)

The endgame for a level 30 character. Ricardo approved the spec and chose "Go with your answers" on 2026-11-11: a 12 minute clock, a theme drawn at random, and one plain pay for every run (no difficulties).

## What it is

- It opens at level 30 once the Dragon's Roost third floor is beaten (`DeepConfig.open_level`, `open_theme`, `open_floor`). The Gatekeeper then lists the Deep after the six dungeons.
- A run at **Depth D** (1 to `last_depth`, 20 from step 4) is one boss floor of a theme drawn from the seed (`DeepConfig.theme_index`), the theme's last floor, with the monsters at level 30 + D (`DeepConfig.base_level`). The player's own level stops at 30.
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
- **Online.** The party plays the lowest open Depth among its members (`DeepRules.party_depth`; a character's text carries its open Depth). The server pays through `DungeonRewards.deep_clear`, capped by the vault's open Depth so a client cannot claim one it has not opened. A chest forgotten or closed at the Gatekeeper counts as late. On the owner's netcode (the default since 2026-12-03, `?kf_net=rollback` for the rollback one) the clock, the Depth and the curses are the host's: a guest's sand clock runs on its screen and is set right by every report of the host, and the clear time a player's chest request carries (`CHEST|...|clear ticks`) is the host's, which is what the weekly board posts.
- **Tunables** all live in `data/dungeons/deep_config.tres` (`DeepConfig`).

## Steps 2 and 3 (built 2026-11-13, numbers Proposed)

All in `DeepConfig`; every rule below is a number there and a check in `tests/test_deep.gd`.

- **Race Fighter chest rolls.** At Depths 5, 10, 15 and 20 the Race Fighter also counts as beaten for the chest (`fighter_chest_rolls`): the same gear and jewel roll a Fighter that guards a dungeon floor adds (`ChestConfig.fighter_*`).
- **Curses.** From Depth 4 (`curse_from_depth`) a Depth carries one curse, from Depth 14 (`second_curse_from_depth`) two different ones, drawn from the run's seed (`DeepConfig.curses`, so every machine agrees and an Online setup carries nothing new). The table is five parallel arrays (id, name, line, icon, percent): **Fury** (monsters hit 125% as hard), **Thick hide** (150% Health), **Drought** (no potions drop), **Fast sand** (the clock runs at 150%: 8 minutes), **Twin Elites** (every pack holds two Elites, even below Depth 6). They are `FighterStats.curse_damage_percent`, `curse_health_percent`, `curse_no_potions`, the runner's `clock_limit` and the generator's `_elite_pack`. A cursed Depth pays 25% more gold per curse and one more jewel roll per curse (`curse_gold_percent`, `curse_jewel_rolls`). The Gatekeeper's card shows each curse as an icon (a status glyph, a rank, the potion or the hourglass, from `curse_icons`) with its line under it; an Online card cannot (the host draws the seed) and says how many curses wait. The dungeon's opening line names them.
- **A roaming Race Fighter.** From Depth 8 (`roam_from_depth`) one more Race Fighter sleeps on a main-path room and walks the floor (`DungeonRunner._roam`): a loop over the floor tiles of the main path's rooms, there and back, at `roam_speed_px`, until a player is within `roam_sight_px`; then it hunts like any awake monster (`roamer_spotted`). It is no room's monster, so no room waits for its death; its kill pays like a Fighter's. Its position, leg and hunt flag are saved, loaded and checksummed with the runner. Like the Open World patrol, it is walked by the runner while dormant.
- **A theme preview on the Online gate card.** The host draws the theme, so the card shows the six themes a run may draw.

## Step 4: Depths past 10

The climb goes to Depth 20 (`last_depth`, Proposed) with the same rules: monsters at level 30 + Depth (cap `max_enemy_level` 55), Elite packs, a Race Fighter and the extra jewel roll every fifth Depth, two curses from Depth 14, the 12 minute clock. **No new first-clear jewel past Depth 10** (`first_clear_to_depth`); the best Depth shows on the banner as before.

## Step 5: this week's Depth

An optional run (Advanced, "This week's Depth") at the fixed Depth `weekly_depth` (5, Proposed; it needs that Depth open to every member of the party): the seed is one a week from the UTC calendar week (`DeepConfig.week_of`, `weekly_seed`; a week runs Monday to Sunday), by the host's clock, so the server's in an Online Kingdom. A clear in time keeps its time on the character (`CharacterSheet.weekly_week`, `weekly_ticks`, the best of the week; a new week forgets it), and in an Online Kingdom on the **Kingdom board**: the server keeps the best `board_size` (10) times of the week per Kingdom (`KingdomBook.boards`, `post_time`, `times_of`, saved with the Kingdoms; one entry a player). A copying referee takes the time from its own copy of the run; a trusting one (the default) takes the clear time in the player's chest request (before 2026-12-03 it took none, so no time reached the board), and the Gatekeeper's card asks for the board when it opens (`BOARD`) and lists the best three under the Deep's text. The setup tells the host with a `2` in the daily field of `S|`; a run is the week's by its Depth and seed.

## Not built

- A pad run at Depth 1 and 6, a party of two Online, and the curses and the roaming Fighter by hand (a hand check).
- **The 12 minute clock is not measured** (no bot plays a dungeon floor): the clock, Fast sand's 8 minutes and the Renown a Depth pays wait for a dungeon clear-time sim or a run.
- A theme and curse preview Online (the seed is the host's); the Kingdom board is for the weekly Depth only (no board for the Depths).

Tests: `tests/test_deep.gd`, `tests/test_online_descent.gd` (`test_the_deep_online`, both netcodes), `tests/test_owner_online.gd` (the clock and Depth on guests, every boss floor).
