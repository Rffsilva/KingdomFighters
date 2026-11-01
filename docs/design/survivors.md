# Kingdom Survivors

Decided 2026-11-01. Ricardo: "do the best survivors type game you can with the assets and philosophy we described until now", after describing it as: keep the whole game, but fight like a survivors game, with every attack, Unique and stat still there, used automatically when enemies are in range; the player only moves, and keeps the dash and the parry. Every number here is **Proposed**: Claude picked them, Ricardo hasn't confirmed them.

The Kingdom, dungeons, Arena, Versus, Training Room and Tutorial are unchanged. Survivors is a new mode, the first entry of the main menu (**Survive**).

## The run

- **Pick a character** (the Characters screen's banners). They bring their level, stats, weapons, armor, gems and Skills.
- **The field** is open ground with no walls, 6000 x 6000 px. Its floor takes the look of the current act's dungeon.
- **20 minutes in 6 acts**, one race each: Goblins, Skeletons, Orcs, Trolls, Demons, then Dragonkin. Each act lasts 3 min 20 s and ends with that race's boss. At 20:00 comes the **last boss** (Dragonkin); killing it wins the run.
- **Monsters come in a ring just off screen** and never stop. The number alive grows from 10 to 56 over the run. Every 30 seconds a pack of Champions comes, and every minute an Elite. A **Race Fighter** of the act's race shows up mid-act. A monster left more than 1100 px behind is moved back into the ring ahead of the player (nothing gets lost).
- **Monster level** = the character's level − 2 + 1 per 80 seconds played, between 1 and 30. A level 1 character meets level 1 to 15 monsters; a level 20 one meets level 18 to 30.

## Controls: you move, the kit fights

- **Automatic** (`AutoCombat`, `scripts/sim/auto_combat.gd`): every tick, a fighter on auto combat looks at the nearest opponent within 460 px:
  1. a **Special** whose Mana is there and whose range reaches it (in slot order). Self buffs and heals with no reach go off when an opponent comes within 160 px; a heal only when below 70% Health;
  2. else the **Unique**, once its cooldown is over;
  3. else the **Combo**, while the target is in its reach (it keeps chaining).
  - **Range** is the move's real reach: a projectile's flight (speed x lifetime + where it spawns), a ground cast's spell range, an orbit's radius, a seeker's search range, an area's radius, else the hit's reach; plus any forward movement of the move.
  - The attack turns toward the target. **You keep walking while it plays**, at 70% speed (moves that carry the fighter, such as lunges, still carry it).
- **Manual**: the dash (A) and the parry or off hand block (B), as before, and the **Super** and **Ultimate** on their usual buttons once the gauge allows. Pressing one of these skips the automatic attack for that tick.
- **Stamina is only for the dash and the block.** In a run, attacks and Skills cost no Stamina, and attacking never pauses its regeneration. The **Unique has a cooldown** instead: its Stamina cost x 6 frames (the Wand's Spark Burst 1.2 s, the War Hammer's Earthshaker 3.2 s, the Greatmaul's Colossus Crush 4 s).
- `SimConfig.auto_combat` and `SimConfig.free_attack_stamina` turn this on. The run turns both on; no other mode does. The sim works it all out from its own state, so it stays deterministic.

## Growing in the run

- Every kill drops a **soul shard**: 1 for a Grunt, 3 for a Champion, 8 for an Elite, 25 for a Fighter, 60 for a boss. Shards fly to the player once they come within the **pull radius** (90 px) and are taken on touch.
- **Run levels**: level n needs 4 + 3n shards (7, 10, 13, ...). That is about 30 levels in a full run.
- Each run level pauses the game on **3 cards**; you pick 1:
  - **Learn a Special** from the whole Special catalog (drawn like a level-up offer: tickets by the stats it needs, only ones your weapons can use). It joins the automatic rotation. You can carry at most 6 Specials.
  - **Upgrade a Skill** you carry (the next node of its upgrade tree: tier I, tier II, then a Mutation; `SkillUpgrades`).
  - **Train a stat**: +4 Strength, Intelligence, Precision, Spirit, Dexterity or Health (the usual stat rules, diminishing returns included).
  - **Magnet**: +40 px pull radius. **Second Breath**: heal 50% of max Health.
  - The cards are drawn from the run's own seeded random numbers. Your Health keeps its share of the max when stats change it.
- Nothing from the run's cards stays on the character: they last for the run only.

## What a run gives

- **Character XP**: every kill's XP as in the dungeons (rank x level, the level difference adjusted), at 35% because there are so many kills; the Trainer spends the levels.
- **Gold** from coins and potions on the floor, as everywhere.
- **The chest**: a run that lasts 5 minutes or more rolls a chest into the Armory when it ends (`ChestRoller` at the monster level reached; won runs roll it as a cleared dungeon). Falling earlier gives XP and gold only.
- The character keeps a count of runs (`survivors_runs`) and its longest run (`survivors_best_seconds`) in its quest flags, for quests to come.

## Numbers

Every knob lives in `data/survivors/survivor_config.tres` (`SurvivorConfig`). The rules are in `SurvivorRun` (`scripts/sim/survivor_run.gd`, integers only). The scene is `scripts/game/survivors.gd`.

## Later

- Online co-op runs (the director is deterministic; it would need its state saved for rollback, like `DungeonRunner`).
- Run-only boons that need sim hooks (move speed, area, cooldown cuts) and a weapon-evolution step like the genre's.
