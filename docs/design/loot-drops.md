# Loot Drops

What drops in a dungeon, where and how often. **Baselines decided 2026-10-25**: the structure is decided, every number below is a starting point that will be tweaked, so each one lives in data (the dungeon theme or a loot table resource), never in code. **Built (2026-10-25): potions and the gold coin burst** (see [Built](#built)). **The chest's rolls and the account chest are built too** (2026-10-25, no reveal or screen yet).

The gear itself (tiers, rarity, +levels, jewels of power, chance and chaos) comes from the itemization design: items roll **attributes by rarity** (no gems or sockets since 2026-11-05), and always drop at **+0**. See [equipment-and-loot.md](equipment-and-loot.md).

## Race Fighters pay extra (decided 2026-10-28, numbers Proposed)
A named race Fighter drops 3 coins (3 gold a level each) and 2 potions on the floor, pays 150% of the Fighter rank's XP, and a floor that ends with one adds +1 gear and +1 jewel roll to every chest (never the Fighter's own gear, which would make drops archetype based). See [races.md](races.md#race-fighters-decided-and-built-2026-10-28-numbers-proposed).

## Rules
- **Soldiers drop no gear** (grunts, champions, elites, fighters). Mini-bosses drop only gold and potions.
- **Gear and jewels come only from the end chest**, one per player (see [overview.md](overview.md#game-loop)).
- **Floor drops are gold and potions only**, picked up by walking over them.
- Every drop is decided from the dungeon seed, the player slot or the enemy's id, with `DungeonRng` (integer math), so every machine agrees.
- **Each player's chest rolls alone** (decided 2026-10-25), from the dungeon seed and the player's slot: party size and teammates change nothing, and two players can find the same piece (the Kingdom Bank is where they share).
- **One loot level for every mode** (2026-11-11, Ricardo's pick from the gameplay review, numbers Proposed; it replaces "only the dungeon level moves the odds", 2026-10-25): **the gear's tier follows the monsters' level**, and the chest's **depth** (1 to 4) sets the rarity, the jewels and the gold's share. The same in dungeons, the lands and Survivor mode; the character's level still moves nothing. See [the table](#one-loot-level-2026-11-11).

## The exit gate and the loot summary (decided and built 2026-11-01, Proposed)
Ricardo: remove the chest at the end of a dungeon, add a giant gate; leaving through it (or finishing) lands you in the courtyard with a menu of all the loot you got, and this is the normal way to get loot in every mode. Built assumptions:
- **One path for every mode.** A dungeon's end chests became a **giant exit gate** along the last room's far wall (`DungeonPainter._draw_gate`; the players' spots keep their party-color rings, the sim's `chest` features and `ChestRoller` are unchanged). It is built of low-poly parts (two pillars and a lintel, `prop_exit_pillar` / `prop_exit_lintel` in `tools/lowpoly/props.py`) with a portcullis over a dark doorway; once the room's guard is dead the `gate_open` sound plays and the portcullis rises over 1.5 seconds (`DungeonPainter.OPEN_TICKS`, view only) leaving the doorway glowing. The Online Survivors party queues its loot summary too (it extends the solo scene), and a defeat or leaving early queues the kept XP. Use at the gate, Use anywhere after the clear, or Leave the dungeon, all leave through it. Survivor mode (a run of 10+ minutes or a win) and the Arena (walking out after a round) roll their loot the same way when they end.
- **The loot is paid when you leave** (gear to the Armory, overflow sold, gold, XP, as before), and the run pushes a summary on `RunLoot`; the **courtyard shows it on arrival** (`ChestReveal`, now "Loot from your run": tiles, gold, XP, levels, a line on how the run ended), one summary per run, world paused behind it offline. It opens with **Continue** focused (2026-11-04), so Interact (P / Enter / A) leaves at once; the tiles are a step up, their names on the focus line. Nothing is picked up mid-run; the run's loot is one pool, rolled once.
- **Death or leaving early:** no loot (as before), but the summary still shows the XP and gold the run kept, with a line saying the loot is lost.
- The Armory warning ("a piece that does not fit is sold") still shows at the dungeon gate when it is nearly full.
- **Online:** the server's `CHEST|` payout is the payout; the client queues the summary when the answer arrives, then goes up to the Online courtyard, which shows it. Unopened loot of a won dungeon still waits at the Gatekeeper.

## One loot level (2026-11-11)
Before, `ChestRoller` took one level. Dungeons passed the floor's dungeon level (2 to 4), so the Crypt's boss floor dropped mostly tier 3 and 4 that nobody there can wear for ten levels and the Dragon's Roost's first floor never dropped tier 4; the lands and Survivor runs passed the monsters' level (1 to 30), so from level 4 they always rolled the best row. Now a roll takes two:

- **The monsters' level sets the tier**, in bands of 5 levels (`ChestConfig.tier_weights`, `tier_band_levels`), the bands the dungeons and lands are made for. A tier needs 6 / 30 / 60 / 90 in its stat, which a character reaches at about level 1, 7, 15 and 22.

| Monsters | Tier 1 | Tier 2 | Tier 3 | Tier 4 |
|---|---|---|---|---|
| 1 to 5 | 75% | 25% | 0% | 0% |
| 6 to 10 | 30% | 55% | 15% | 0% |
| 11 to 15 | 5% | 40% | 45% | 10% |
| 16 to 20 | 0% | 20% | 50% | 30% |
| 21 to 25 | 0% | 5% | 45% | 50% |
| 26 to 30 | 0% | 0% | 35% | 65% |

- **The depth sets the rarity and the jewels** (the rows of the old table, unchanged) **and the gold's share**: a dungeon floor's level (2, 3, 4), a land's camp 2, field boss 3 and god 4 (`WorldRegion.chest_depth`, `boss_chest_depth`, `god_chest_depth`), a Survivor chest 1 plus each act boss that fell, 4 at most (`SurvivorConfig.chest_depth`).
- **The gold lump** is **100 x the monsters' level x the depth's share** (25%, 50%, 75%, 100%: `ChestConfig.depth_gold_percent`), (times 150% in Survivor mode and Battles, their own gold percent). It was 100 x the dungeon level (200 to 400 whatever the monsters), while a land's god paid 100 x the monsters' level; now a dungeon's boss floor, a god and a won Survivor run pay the same lump at the same level. A land's camp and field boss keep their share of the full lump (25% and 50%), so their gold is unchanged.

| A chest's gold | Before | After |
|---|---|---|
| Crypt floors 1, 2, 3 (monsters 1 to 5) | 200, 300, 400 | 50 to 250, 75 to 375, 100 to 500 |
| Warcamp floors (11 to 15) | 200, 300, 400 | 550 to 750, 825 to 1,125, 1,100 to 1,500 |
| Dragon's Roost floors (26 to 30) | 200, 300, 400 | 1,300 to 1,500, 1,950 to 2,250, 2,600 to 3,000 |
| A land's camp, field boss, god at level 30 | 750, 1,500, 3,000 | the same |
| Survivor chest at level 30 (with its own 150% gold) | 4,500 | 2,250 after one boss, 4,500 from three |

What changed for the lands and Survivor runs besides: a camp's chest rolls rarity and jewels at depth 2 and a field boss's at depth 3 (both rolled the deepest row before), and a Survivor run that ends after one boss rolls at depth 2. Online, the server rolls the same way (`DungeonRewards.chest(.., level, gear_level, ..)`, `gear_level` in the keepers' setups). `tools/pacing_sim.gd` prints the table for every place.

## The end chest (the rolls, now the run's loot)
Each player's chest rolls on the tables below, by its depth (a dungeon's level):

| Roll | Count | What it can be |
|---|---|---|
| Gear | 3, at every level | Weapon 40%, armor piece 60% (helm, gloves, chest and pants 15% each). 60% from the player's own archetype (its weapon families and armor sets, each family evenly), 40% from any archetype. **At least 1 of the 3 pieces is always the player's own archetype** (without that rule about 5% of chests would hold nothing usable) |
| Jewel | 2 | Levels 1 and 2: Power 75%, Chance 25%. Level 3: Power 65%, Chance 25%, Chaos 10%. Level 4: Power 55%, Chance 25%, Chaos 20% |
| Gold | 1 lump | 100 gold x the monsters' level x the depth's share ([one loot level](#one-loot-level-2026-11-11)) |
| Boss room bonus | level 4 | If the level's boss was killed (always, on level 4: the boss guards the chests): +2 gear rolls (at least Uncommon) and +1 jewel roll in every chest |

Each gear roll picks a tier (numbered 1 to 4 since 2026-10-25: tier 1 needs an archetype's 6 starting points), then a rarity, **independent of the tier** (a tier 1 Rare is a good find: 3 attributes on gear you can wear now). Rarity only sets gem slots (Normal 1, Uncommon 2, Rare 3 since 2026-10-27); legendary is left for later. Items drop with **empty** gem slots (decided 2026-10-25 with the gems: they are set at the Gemsmith). The tier's odds are in [one loot level](#one-loot-level-2026-11-11) since 2026-11-11 (they were columns of this table, by dungeon level); the rarity is set per depth:

| Depth | Normal | Uncommon | Rare |
|---|---|---|---|
| 1 | 80% | 18% | 2% |
| 2 | 65% | 28% | 7% |
| 3 | 50% | 36% | 14% |
| 4 | 35% | 42% | 23% |

**Gear you can use is likelier** (2026-10-27, Ricardo: "closer to skills drops"; **Proposed numbers**, `ChestConfig` group Usable gear). Like the Skill raffle ([SkillOffers](skills.md)), a chest leans toward what the character can wear now or soon. A gear roll picks the piece itself with a weight of its tier's weight in the table above times a percent: **300%** when the character's stats meet everything the piece requires, **150%** when they are short by at most **15** stat points added up (one more tier step is 30, so a tier 2 piece is "soon" at about Str 15), **100%** when further off. The tier table still decides what the dungeon level can drop; a piece of a tier at 0% never drops, usable or not. Archetype still comes first (60% own, one always own); a piece of another archetype's that happens to need the character's stat gets the same bonus. The character's stats, not its level, are what is read, so the roll stays a function of the seed, the slot and the sheet (the server and the client roll the same chest). 100/100/100 turns it off. `ChestRoller.roll(..., stats)`, `tests/test_chest.gd`.

What the odds mean: at depth 4 (3 gear rolls) a player finds at least one Rare in 54% of chests; among monsters of level 26 to 30 at least one tier 4 piece in 96%, and among monsters of level 1 to 5 the best case is a tier 2 piece, in 58%.

**Jewel pace.** With 2 jewel rolls a chest gives 1.5 Power jewels a run at levels 1 and 2, so +1 to +5 on one item costs about 3 runs of Power alone; +6 to +9 needs 4 Chance jewels at 0.5 a run, plus the failures; at level 3 a Chaos jewel takes about 5 runs (0.2 a run), at level 4 about 2.5 (0.4 a run, 0.6 with the boss room), and a +12 try needs at least 3 of them. Medium and Hardcore's extra jewel rolls help. Tune after playtests.

## Survivor mode's and Battles' own bonus
There are no difficulties (Ricardo, 2026-12-03: "delete difficulties as a concept"). A dungeon, the Deep and the Open World pay the plain chest above. **Survivor mode and Battles pay a bonus of their own**, each in its own config (`SurvivorConfig`, `BattleConfig`: `chest_extra_gear_rolls` 1, `chest_extra_jewel_rolls` 1, `chest_gold_percent` 150, `kill_xp_bonus_percent` 150), passed to `ChestRoller.roll` as `bonus` and to `XpRules.kill_xp` / `chest_xp` as `xp_percent`: +1 gear roll, +1 jewel roll, gold x1.5 and XP x1.5. The numbers are what the old Medium column paid, so nothing changed for players (`tests/test_no_difficulty.gd`).

## Gold
- **On the floor**: a mini-boss's coin burst (see [dungeons.md](dungeons.md)); the chest's lump also flies out as coins when it breaks, for feel. Soldiers drop no gold.
- **One pool, full share**: the party's floor gold is one pool, and every player receives the whole pool when they break their chest.
- **Account-wide wallet.** Gold pays the Gambler, Chaos insurance at the Celestial Blacksmith and the Quartermaster's refills (see [What gold buys](#what-gold-buys-built-2026-11-11-numbers-proposed)).
- Sounds: `gold_drop` and `gold_pickup` exist.

## What gold buys (built 2026-11-11, numbers Proposed)
Ricardo's pick from the gameplay review (option A). Before it, gold paid only the Quartermaster's refills and a level 30 account sat on gold it could not spend. Both sinks are opt-in: nothing here is needed to reach level 30.

### The Gambler
A courtyard NPC at a dice table by the road south (`CourtyardLayout.gambler`, stop `gambler`, opens at level 5 with the rest, `StopReveal`). The character picks a **slot** (main hand, off hand, helm, gloves, chest, pants), pays, and she picks the piece (`gambler.gd`, `ChestRoller.gamble`):

- **Price**: 100 gold x the character's level (`ChestConfig.gamble_gold_per_level`): 500 at level 5, 3000 at level 30. A chest's gold lump at depth 4 is 100 x the monsters' level, so a gamble costs about one full chest's gold.
- **The piece**: of the character's own archetype (a hybrid's off hand comes from any archetype, it has none of its own), its **tier** from the character's level the way a chest's follows its monsters (`tier_weights`), its **rarity** rolled at depth 2 (`gamble_depth`, a land's camp chest), with attributes by rarity as any drop.
- **Never a unique**: uniques and Legendaries come only from bosses.
- It goes to the Armory (a full Armory sells it, as a chest's overflow). The page shows what was won and where it went; the rarity's loot sting plays.

| Level | Price | Tier odds (1 / 2 / 3 / 4) |
|---|---|---|
| 5 | 500 | 75 / 25 / 0 / 0 |
| 10 | 1000 | 30 / 55 / 15 / 0 |
| 15 | 1500 | 5 / 40 / 45 / 10 |
| 20 | 2000 | 0 / 20 / 50 / 30 |
| 25 | 2500 | 0 / 5 / 45 / 50 |
| 30 | 3000 | 0 / 0 / 35 / 65 |

### Chaos insurance
At the Celestial Blacksmith, on the steps to +10, +11 and +12 (the Jewel of Chaos steps, where a failure destroys the piece), a checkbox **Insure for N gold** makes a failure keep the piece at its level. The jewels are spent either way and the gold is paid on every insured try, win or lose (`GearUpgrade.insurance_cost`, `upgrade(.., insured)`, results `SAVED` and `NO_GOLD`).

- **Price**: 1250 gold x the piece's tier x 1, 2, 3 for the step to +10, +11, +12 (`JewelTable.insurance_gold_per_tier`, `insurance_step_percent`). A tier 4 piece pays 5000, 10,000 and 15,000; a soldier's or boss's piece with no tier counts as tier 1.
- Off by default, and reset when another piece is picked. The uninsured gamble is unchanged.

## Storage
New items go to the **account-wide chest** (shared by the 5 characters), which holds **60 pieces** (decided 2026-10-25). The **Kingdom Bank** is a relatively big chest in the courtyard where players throw most of what they don't want, shared by the account's characters (decided 2026-10-25; **200 pieces**, built, see [below](#built-the-kingdom-chest)). Friends can't take from it in the Online courtyard yet (it lives in the player's own account).
- **Jewels stack in a pouch**: no slots, never overflow.
- **Overflow becomes gold, automatically.** A piece that doesn't fit is sold: **25 gold × tier × rarity** (Normal 1, Uncommon 2, Rare 4), so a tier 4 Rare is 400. The chest reveal warns before the chest is broken when fewer than 3 slots are free.
- **Duplicates** are allowed and never merged; an unwanted piece is Salvaged or sold. There is no other bad luck protection beyond the own-archetype piece.

## Potions (first to build)
| Question | Baseline |
|---|---|
| Kinds | Health (red) only: there is no Mana or Stamina (since 2026-11-26) |
| Effect | On pickup, no stored potions, no button. Health restores 25% of max Health |
| Full resource | Not picked up while that resource is full, so it waits for a teammate |
| Drop chance | Grunt 8%, Champion 20%, Elite 50%, Fighter 100%, mini-boss 2 guaranteed. A drop is a Health potion (the Mana share went with Mana, 2026-11-26) |
| Despawn | After 30 seconds, blinking for the last 6. At most 8 on the floor; the oldest vanishes first |
| Co-op | The first player to walk over it who needs it takes it; only that player is healed |
| Sound | A new soft bottle pickup sound, in the style of `gold_pickup` |

## Built
Potions and the coin burst (2026-10-25). The sim keeps `CombatSim.pickups` (`PickupState`: kind, position, value, age) and a shared `gold` pool, both in the saved state for rollback. A fighter that dies calls `_drop_loot`: its `FighterStats.drop_potions` always drop, its unit adds one more by `UnitData.potion_drop_percent` (Grunt 8, Champion 20, Elite 50, Fighter 100 since the 2026-11-06 tuning), and `drop_coins` coins worth `coin_value` each spill out (a mini-boss; the dungeon's spawn `drop` fills these when dungeons are playable). Every other number is in `data/loot_config.tres` (`LootConfig`): potion split and amounts, life, blink, floor limit, scatter, the delay before a pickup can be taken, and the pickup radius. Pickups are decided with the sim's integer generator, so every machine agrees. Computer-controlled fighters, KO'd ones and online replicas don't pick up.

The view draws them (`ArenaView._draw_pickups`: tossed from the dead fighter's spot, potions blink before they go), shows the party's gold under the weapon line of the HUD, and floats a `+N` for a potion. Sounds: `gold_drop` for the burst, `gold_pickup` (rising pitch in a run, as `SoundPlayer.coin`) and the new `potion_pickup`. The Training Room's menu has **Dummy drops**: Off (the default, so training is unchanged), By unit, or Mini-boss (10 coins worth 8 and 2 potions). Test: `tests/test_loot.gd`.

## Built: the chest's rolls
`ChestRoller.roll(config, pool, level, monster_level, archetype, seed, slot, boss_room_cleared)` (`scripts/sim/chest_roller.gd`) gives a `ChestLoot` (gear as `LootItem`: the item, its rarity and whose archetype's gear it is; jewels by kind, gems by code (kind and size, see [equipment-and-loot.md](archive/equipment-and-loot-retired.md#gems-and-crafting-history-gems-were-retired-into-attributes-on-2026-11-05-see-above)), the gold lump). It is integer math from `DungeonRng` seeded by the dungeon seed and the player's slot, so each chest rolls alone and every machine agrees. **Every number is in `data/loot/chest_config.tres`** (`ChestConfig`: rolls, odds per dungeon level as weights, Medium and Hardcore, the boss room, the Armory and overflow gold). The gear it draws from is `data/loot/gear_pool.tres` (`GearPool`: per archetype, every tier of its weapons and armor), written by `tools/gen_gear_tiers.py` along with the tiers themselves, so a new archetype's tiers join the pool when it is added there. Every archetype has its 4 tiers since 2026-10-25 (see [equipment-and-loot.md](equipment-and-loot.md#upgrade-levels-and-jewels)); if an archetype ever lacks the rolled tier, the nearest one it has drops (the lower on a tie). `AccountChest` (`account_chest.gd`) takes a `ChestLoot`: pieces up to the capacity, the rest sold for `ChestConfig.sale_value`, jewels and gems stacked, gold added to the wallet; `is_nearly_full` is the reveal's warning. Test: `tests/test_chest.gd`.

## Built: the Kingdom Bank

**Two storages, told apart (decided 2026-10-25, Ricardo: "there should be a chest that is something for your account, there should be a kingdom bank that is shared by the kingdom")**: the **Armory** is the account's chest (a timber pavilion, yours alone, shared by your characters); the **Kingdom Bank** (the old kingdom chest) is the Kingdom's: a stone strongroom with a teller's grille, a round vault door and a gold coin sign (`_draw_kingdom_bank`). In a Kingdom on the game server every member puts pieces in and takes them out of the same bank, kept by the server (`ServerState.bank_move`, ops `bank_get` / `bank_put` / `bank_take`, saved as `bank_<code>`, 200 pieces): the server moves the piece between the member's vault Armory and the bank, matching it by content, so a piece is only ever in one place and a client that is behind is refused (`not_found`) and syncs. The menu (`remote_kingdom`) asks through `VaultSync.request`. In Kingdom mode and rooms without accounts it is the local bank (`AccountChest.kingdom`). Pieces only, no gold (Ricardo's choice). Deleting a Kingdom hands its bank's pieces to the owner's Armory, past its limit if need be, so nothing is lost. The text below describes the menu.
Built 2026-10-25 (Ricardo: "a relatively big chest that we throw most of the things we don't want"). **Proposed**: 200 pieces, `ChestConfig.kingdom_capacity` in `data/loot/chest_config.tres`. It is a second list on the `AccountChest` (`kingdom`, saved as `"kingdom"` in `user://account.json`; saves from before it load with it empty), separate from the 150-piece Armory and never touched by a dungeon's loot.

**The Armory (decided 2026-10-25, Ricardo: "the account chest shouldn't exist, it should just go to your normal chest ... you should be able to equip anything from your chest ... lets call this chest the armory")**: the account chest and the characters' own chests became one chest, the **Armory**, on the account and shared by all its characters (`AccountChest.pieces`; `ChestConfig.armory_capacity`, 150 at first and 0 = no limit since 2026-10-25, Ricardo: "remove the limits of the armory"; the sale of pieces that don't fit below applies only if a limit is set again). The end chest's gear goes straight into it and is sold when it is full (`AccountChest.receive(loot, config)`; the server's `DungeonRewards.chest` does the same on the vault; the chest can't wait, so loot never "refuses"). Anything in it can be worn from the Armory menu (`gear_chest.gd`): the piece it replaces goes back in, and a full Armory refuses a swap that would leave more pieces than it has room for. A character's `owned` list now holds only what it wears. **Migration**: a save from before keeps every piece: `AccountChest.tuck_spares` moves what a character owns but doesn't wear into the Armory whenever the Armory, Gemsmith, Blacksmith or Kingdom Bank opens, and the server does the same to a vault when it loads or stores it (`AccountVault.tuck_spares`), even past the capacity (the Armory then takes nothing new until it is under it). Jewels, gems and gold stay on the account. The Armory has a **Kingdom Bank** button that swaps it for the Kingdom Bank's menu, where a press moves a piece between the Kingdom Bank and the Armory (a full chest refuses and the piece stays; what a character wears is taken off in the Armory first). `move_to_kingdom` and `move_to_account` move a piece between them.

It stands in the courtyard by the road south of the well square (east of the Celestial Blacksmith's counter until the organic layout of 2026-11-04; `CourtyardLayout.kingdom_bank`, spot `kingdom_bank`, a taller dark chest with pale bands), and opens `kingdom_bank.gd`, built on the Gemsmith's menu: the Kingdom Bank is always the left list (icon tiles, the Gemsmith's Sort and Show buttons from 13 pieces up) and the right list is the **Armory**. Pressing a tile moves that piece to the other side and keeps the focus in place so a run of moves is quick. **Overflow**: a full chest refuses the piece and it stays where it was; nothing is sold (only the dungeon's loot sells its overflow). A character that already holds the same plain piece keeps the one in the chest; putting away a worn piece takes it off. Sounds: `chest_open` on opening, `ui_select` on a move, `ui_error` on a refusal. Online: the spot only says to pick Kingdom (it is the player's own account); friends taking from it waits for the account's chests on the server (to-do: Chests in the Online courtyard). Test: `tests/test_kingdom_bank.gd`; screenshots: `tools/icon_shots.gd -- kingdom_bank out.png tab=0|1`, `tools/dungeon_shots.gd -- kingdom_bank out.png`.

## Questions decided 2026-10-25
Ricardo took Claude's recommendations on all nine open points: per-player rolls, 3 gear rolls at every level, the dungeon level as the only dial, 60% own archetype with one guaranteed own piece, the weapon and armor split, tier and rarity independent, duplicates allowed, the higher Chaos odds at level 4 with the boss room's jewel roll, and the pouch and 60-piece chest with gold overflow. All numbers stay tweakable data.

## Not built yet
The chest-breaking reveal and its warning, spawning the chests in a playable dungeon (and the boss room flag), and in the Online courtyard. Built since (2026-10-25, with the gems): the account chest, gem pouch and wallet are saved (`user://account.json`, `AccountStore`) and managed at the Gemsmith, (its Chest tab, which took and stored pieces, was removed when the Armory came, 2026-10-25); gem slots and the gems themselves are built, +levels are not.

