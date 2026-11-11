# Survivor mode

Decided 2026-11-01. Ricardo: "do the best survivors type game you can with the assets and philosophy we described until now", after describing it as: keep the whole game, but fight like a survivors game, with every attack, Unique and stat still there, used automatically when enemies are in range; the player only moves, and keeps the dash and the parry. Every number here is **Proposed**: Claude picked them, Ricardo hasn't confirmed them.

**Survivor mode** is reached through the **Survive door** in the keep's wall (the Arena door until 2026-11-01; its handler, the Warden, starts a run with the character you play). Leaving a run brings you back to the courtyard by that door. The game is still Kingdom Fighters, and the main menu is unchanged.

- **The wave Arena is retired** (2026-11-01, Ricardo: "arena should be now called survive"): no door leads to it, and its code and tests were removed the same day (thread "Remove the retired wave Arena"; see [arena.md](arena.md)). The party machinery stayed for Survivors.
- **Online mode** (built 2026-11-01, Ricardo: "implement it, take your best assumptions"): the Warden's menu in the Survive yard takes the party standing there (up to 4) onto the field together, or lets a player join a run in progress or continue the kept one. It reuses the removed Arena party's machinery: `SurvivorGame` (`scripts/net/survivor_game.gd`) is the deterministic game the `PartySession` rolls back, `OnlineSurvivors` the player's side of it, `survivors_party.gd` the scene (it extends the solo one), the run is a `theme` 101 (`SurvivorGame.SURVIVOR_KIND`, `WorldLink.is_party_theme`) in the Survivors slot (`DungeonSaves` kind `survivor`) and the Survive yard, and the server's `SurvivorKeeper` (`survivor_keeper.gd`) pays and keeps it. Ricardo doesn't mind cheating, so each player's game is trusted. Tests: `test_survivor_game`, `test_online_survivors`.
  - **Seats**: the sim's first 4 fighters are the seats; the horde follows. `SurvivorRun` takes `players` and `seated`: the ring forms around a living player drawn from the party, a shard flies to the nearest living player, and a monster left far from every player is recycled.
  - **The party scales the run**: each extra player makes the field hold 60% more monsters (`party_alive_percent`), every run level cost 50% more shards (`party_shard_percent`, shards are shared), and the monsters get the dungeon's party scaling (more Health and poise, `party_scale`). Numbers Proposed.
  - **Falling**: a fallen player stays down (the camera follows a teammate) and **gets up at the start of the next act** beside a teammate; the run ends when all are down. A player who joins late gets fresh cards (the run's picks of someone who left are gone).
  - **Cards pause the game online until everyone chose** (2026-11-04, Ricardo; numbers Proposed): each player has their own hand of 3 at the bottom of the screen; **left / right** (keys, D-pad, stick) highlight a card and **Interact** (E, Enter, A) picks it, like the solo cards; LB / RB / LT, the keys 1 2 3 or a click still pick too. While any seated player holds a hand the sim and the run stand still (a level earned meanwhile deals its hand at once). A hand left alone for **15 seconds** (`SurvivorGame.PICK_TICKS`; also a player who dropped out or is away, until their seat is vacated) picks its **first card** by itself, so nobody can hold the party up. The pick travels in the input (`SimInput.pick`, 2 more bits of `NetInput`), so every game picks alike; the cards' state, the timers and the game's own `frame` (seats sit and get up on it, since `sim.tick` stands still) are saved with the game, so rollbacks and late joiners work. Presses in the first 20 ticks of a hand are ignored (`CardNav`). Solo Survivors pauses too, with no timer, and uses the same keys. The hand sits 12 px above the screen's bottom edge (`test_online_survivors` checks it is on screen). `tests/test_survivor_game.gd`.
  - **Rewards**: kills' XP is shared evenly between the players, gold too; a run that lasts 5 minutes (or is won) rolls each player a chest; the server pays through `SurvivorKeeper` ("SURVIVE|xp|chest xp|chest level|boss|gold"; no server: the player's own roster and Armory). The quest counters (`survivors_runs`, `survivors_best_seconds`) only count solo runs for now.
- **Quests**: the three Arena quests of the main chain are now Survivor mode goals (same ids): last 2 minutes, last 5 minutes, last 7 minutes in one run (`survivors_best_seconds`).

The dungeons, Versus, Training Room and Tutorial are unchanged.

## The run

- **Pick a character** (the Characters screen's banners). They bring their level, stats, weapons, armor, gems and Skills.
- **The field** is open ground with no walls, 6000 x 6000 px. Its floor takes the look of the current act's dungeon.
- **20 minutes in 6 acts**, one per dungeon theme, in order: the Crypt (Goblins), the Graveyard (Skeletons), the Warcamp (Orcs), the Troll Caverns (Trolls), the Ember Forge (Demons) and the Dragon's Roost (Dragonkin). Each act brings its race, its floor colors and its music, and lasts 3 min 20 s. At its end **one of the theme's three bosses** comes and the next act's race takes over. At 20:00 the Dragon's Roost's boss is the **last boss**; killing it wins the run (the horde keeps coming until then).
- **Monsters come in a ring just off screen** (760 to 920 px away) and never stop. The number alive grows from 14 to 50 over the run (Grunts fill it, 2 a frame at most). From 1:00, every 45 seconds a pack of 2 Champions comes (one more every 2 acts), and every minute an Elite (two from act 4). A **Race Fighter** of the act's race comes mid-act, 2 levels under the others. A monster left more than 1150 px away (not a boss or Fighter) is moved back into the ring.
- **A horde is many and weak**: each rank's Health and damage are a percent of the same monster in a dungeon: Grunts 40% Health and 50% damage, Champions 65% / 65%, Elites 70% / 60%, Race Fighters 70% / 60%, bosses 100% / 80%. Bosses keep their phases, summons (8 at most) and Ward.
- **Monster level** = the character's level − 3 + 1 per 100 seconds played, plus the theme's offset for the rank (Grunts −2, Elites +2, bosses +3), between 1 and 30. A level 10 character meets level 5 Grunts at the start and level 17 ones at the end.
- A fallen monster's slot in the sim is reused once its corpse has faded (2.5 s), so a run never holds more fighters than the field needs.

## Controls: you move, the kit fights

- **Automatic** (`AutoCombat`, `scripts/sim/auto_combat.gd`): every tick, a fighter on auto combat looks at the nearest opponent within 460 px:
  1. a **Special** whose Mana is there and whose range reaches it (in slot order). Self buffs and heals with no reach go off when an opponent comes within 160 px; a heal only when below 70% Health;
  2. else the **Unique**, once its cooldown is over;
  3. else the **Combo**, while the target is in its reach (it keeps chaining).
  - **Range** is the move's real reach: a projectile's flight (speed x lifetime + where it spawns), a ground cast's spell range, an orbit's radius, a seeker's search range, an area's radius, else the hit's reach; plus any forward movement of the move.
  - The attack turns toward the target. **You keep walking while it plays**, at 70% speed (moves that carry the fighter, such as lunges, still carry it).
- **Manual**: the dash (A) and the parry or off hand block (B), and the **Super** and **Ultimate** on their usual buttons once the gauge allows. Pressing one of these skips the automatic attack for that tick. Since 2026-11-01 (Ricardo) **they cancel whatever the kit is doing** (`CombatSim.is_auto_cancel`: the auto attacks are always playing, so a parry could never come out), and **you walk through a Super or Ultimate** like any attack, at 70% speed.
- **Stamina is normal again** (2026-11-01, Ricardo, after Combo hits became free everywhere): the Combo costs none, Specials cost Mana only, and the **Unique costs its Stamina** like anywhere else. Auto combat only fires the Unique while `auto_unique_reserve_percent` (30%) of the max Stamina stays left, so the dash and the parry always have some. (`SimConfig.free_attack_stamina`, free attacks plus a Unique cooldown of its Stamina cost x 6 frames, was the first version; the flag stays for tests but the run no longer sets it.)
- `SimConfig.auto_combat` turns auto combat on. The run turns it on; no other mode does. The sim works it all out from its own state, so it stays deterministic.

## Growing in the run

- Every kill drops a **soul shard**: 1 for a Grunt, 3 for a Champion, 8 for an Elite, 25 for a Fighter, 60 for a boss. Shards fly to the player (600 px a second) once they come within the **pull radius** (90 px) and are taken on touch. At most 300 lie on the field; past that a new one joins the last.
- **Run levels**: level n needs 4 + 3n shards (7, 10, 13, ...). That is about 30 levels in a full run.
- Each run level pauses the game on **3 cards**; you pick 1. A kind is drawn first (empower 7, upgrade 3, stat 3, Magnet 1, Second Breath 1, against each other), then one of its cards; a draw never shows the same Skill axis or stat twice. **No more cards teach new Specials** (2026-11-01: Mana runs dry, so the run grows the Skills you have):
  - **Empower a Skill** (Specials, Super and Ultimate you carry, and the weapon's **Combo** (all its hits) and **Unique**; they take no Cost or Heal cards, and Spread widens a swing's cone): one card per axis of the star chart, only for axes the Skill has, a few times each (`SurvivorCards.EMPOWER`, baked into the Skill like an upgrade, `SkillUpgrades.apply_fx` keys `damage`, `startup` / `recovery`, `range`, `span`, `hitstun`, `poise`, `duration`, `knock`, `cost`, `heal`): Power +15% damage, Haste (1 frame sooner, 2 less recovery), Reach +15% (reach, shot speed, seek), Spread +15% area, Stagger +4 hitstun, Breaker (poise one step), Lingering +25% (shots, zones, statuses), Impact +30% knockback, Efficient -15% Mana, Vital +20% heal.
  - **Upgrade a Skill** you carry (the next node of its upgrade tree: tier I, tier II, then a Mutation; `SkillUpgrades`).
  - **Train a stat**: +4 in a stat **the character already has points in** (the usual stat rules, diminishing returns included).
  - **Boons** (built 2026-11-01, numbers Proposed, `SurvivorCards.BOONS`, up to 5 each): **Fleet Foot** +8% movement speed, **Broad Strokes** +10% radius on every area attack (`FighterStats.run_area_percent`, read by `CombatSim.area_radius_of`), **Quickening** +15% Mana regeneration and Super gauge gain (`run_recovery_percent`). Weight 3 against the other kinds.
  - **Evolve a Skill** (built 2026-11-01, weight 2): a carried Skill with its upgrade tree finished, 3 Empower cards on it and a stat card taken in a stat it needs (any stat for a Skill that needs none) offers an Evolve card once: +50% damage, +20% range, +20% area, -20% Mana cost, baked in like the other cards (`SurvivorCards.EVOLVE_FX`, `can_evolve`).
  - **Magnet**: +40 px pull radius (5 at most). **Second Breath**: heal 50% of max Health (offered below 70% Health).
  - The cards are drawn from the run's own seeded random numbers. Your Health keeps its share of the max when stats change it.
- Nothing from the run's cards stays on the character: they last for the run only.

## What a run gives

- **Character XP**: every kill's XP as in the dungeons (rank x level, the level difference adjusted), at 15% because there are so many kills (a level 25 character earned about 4 levels in 5 minutes at 35%); the Trainer spends the levels.
- **Gold**: Champions drop 1 coin, Elites 3, Race Fighters 5, bosses 12, each worth 2 x their level. Potions drop as everywhere (by the unit type's chance).
- **The chest**: a run that lasts 5 minutes or more rolls a chest into the Armory when it ends (`ChestRoller`: the tier by the monster level reached, the depth 1 plus each act boss that fell, 4 at most, since 2026-11-11, see [loot-drops.md](loot-drops.md#one-loot-level-2026-11-11); won runs roll it as a cleared dungeon). Falling earlier gives XP and gold only.
- The character keeps a count of runs (`survivors_runs`) and its longest run (`survivors_best_seconds`) in its quest flags, for quests to come.

## Numbers

Every knob lives in `data/survivors/survivor_config.tres` (`SurvivorConfig`). The rules are in `SurvivorRun` (`scripts/sim/survivor_run.gd`, integers only), the cards in `SurvivorCards` (`scripts/game/survivor_cards.gd`). The scene is `scripts/game/survivors.gd`.

- **Tuning**: `godot --headless --path . --script res://tools/survivor_sim.gd -- archetype=wizard level=10 seconds=600` plays a run with a sample character that steps away from monsters that get close, never dashes or parries, and takes the first card each level; it prints kills, run level, Health and ms a frame every 30 seconds. The bot walks at a living Fighter or Boss (`chase=0` turns it off). Balance pass (2026-11-01): Race Fighters deal 40% damage (was 60%) and Skills 250%; at level 10 all four archetypes reach the act 1 boss, level 30 Barbarian and Ranger still fall to the first Fighter. First pass (2026-11-01, level 10, that bot): the Barbarian and Wizard beat act 1's boss and fall in act 2; the Ranger and Cleric fall to the mid-act Race Fighter. A player who dashes and parries does better.
- **Load**: `tools/survivor_bench.gd -- 80` times a sim frame with N soldiers chasing the player (desktop: 20 at 0.7 ms, 40 at 1.6 ms, 80 at 4.3 ms). A level 10 run stays under 2 ms a frame on desktop, a level 25 one about 3.2 ms (more Skills in flight); the web build is slower and not measured yet.
- **Screenshots**: `godot --path . --script res://tools/survivor_shots.gd -- archetype=wizard level=10 out=DIR` (needs a window).

## Later

- Character portraits on the cards for stat cards; a run summary page with damage per Skill.

> **2026-11-01:** auto combat is no longer Survivor mode's own: the Combo, Unique, Specials, Super and Ultimate are automated by the account's **Combat options** in every mode (the Survivor preset is what a run did before). See [combat-options.md](combat-options.md).


## Continue
(Built 2026-11-02, streamlining idea 16.) A solo run is kept on the device in `user://survivor_run.dat` (`SurvivorSave`): the sim, the run director and the cards as a `StateCodec` text, the same pieces an Online party's checkpoint holds. It is saved every 10 seconds, when the pause menu opens, from the pause menu's **Save and go to the courtyard**, and when the window closes; a run that ends (won, fell, left) clears it. The main menu shows **Continue** first while a run is kept (it opens the run at once), and the Warden's door resumes a kept run of that character instead of starting a new one (**Leave the run** abandons it). The horde is rebuilt from the run's recipes. Online parties keep their own checkpoint.
