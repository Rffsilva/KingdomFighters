# Loot Drops

What drops in a dungeon, where and how often. **Baselines decided 2026-10-25**: the structure is decided, every number below is a starting point that will be tweaked, so each one lives in data (the dungeon theme or a loot table resource), never in code. **Built (2026-10-25): potions and the gold coin burst** (see [Built](#built)). The chest is next, after gear tiers and jewels exist.

The gear itself (tiers, rarity, +levels, jewels of power, chance and chaos) comes from the itemization design: items have **no stats, only gem slots**, and always drop at **+0**. See [equipment-and-loot.md](equipment-and-loot.md).

## Rules
- **Soldiers drop no gear** (grunts, champions, elites, fighters). Mini-bosses drop only gold and potions.
- **Gear, jewels and gems come only from the end chest**, one per player (see [overview.md](overview.md#game-loop)).
- **Floor drops are gold and potions only**, picked up by walking over them.
- Every drop is decided from the dungeon seed, the player slot or the enemy's id, with `DungeonRng` (integer math), so every machine agrees.

## The end chest
Each player's chest rolls on the tables below, by the dungeon level (Easy counts):

| Roll | Count | What it can be |
|---|---|---|
| Gear | 3 | Weapon 40%, armor piece 60%. 60% from the player's own archetype (its weapon families and armor sets), 40% from any archetype |
| Jewel | 2 | Power 75%, Chance 25%. From level 3: Power 65%, Chance 25%, Chaos 10% |
| Gem | 1 | Small 70%, medium 25%, large 5% |
| Gold | 1 lump | 100 gold x dungeon level, spilling out as coins when the chest breaks |
| Boss room bonus | level 4 | If the optional boss room was cleared: +2 gear rolls in every chest, at least Uncommon |

Each gear roll picks a tier (numbered 1 to 4 since 2026-10-25: tier 1 needs an archetype's 6 starting points), then a rarity (independent). Rarity only sets gem slots (Normal 0, Uncommon 1, Rare 3); legendary is left for later.

| Dungeon level | Tier 1 | Tier 2 | Tier 3 | Tier 4 | Normal | Uncommon | Rare |
|---|---|---|---|---|---|---|---|
| 1 | 75% | 25% | 0% | 0% | 80% | 18% | 2% |
| 2 | 35% | 45% | 20% | 0% | 65% | 28% | 7% |
| 3 | 10% | 30% | 45% | 15% | 50% | 36% | 14% |
| 4 | 0% | 15% | 50% | 35% | 35% | 42% | 23% |

## Difficulty
Each player's own mode (see [overview.md](overview.md#death-and-difficulty)): **Easy** as above. **Medium**: +1 gear roll, +1 jewel roll, gold x1.5. **Hardcore**: +2 gear rolls, +2 jewel rolls, gold x2, and 10 points of rarity weight move from Normal to Rare.

## Gold
- **On the floor**: a mini-boss's coin burst (see [dungeons.md](dungeons.md)); the chest's lump also flies out as coins when it breaks, for feel. Soldiers drop no gold.
- **One pool, full share**: the party's floor gold is one pool, and every player receives the whole pool when they break their chest.
- **Account-wide wallet.** Gold pays for Prime, Enchant and Salvage now; crafting and upgrading gear later (a deep system, not designed).
- Sounds: `gold_drop` and `gold_pickup` exist.

## Storage
New items go to the **account-wide chest** (shared by the 3 characters). The **kingdom chest** is where players move items to share them. If the account chest is full, the extra items turn into gold by tier and rarity.

## Potions (first to build)
| Question | Baseline |
|---|---|
| Kinds | Health (red) and Mana (blue). Stamina refills fast on its own: no potion |
| Effect | On pickup, no stored potions, no button. Health restores 25% of max Health, Mana 40% of max Mana |
| Full resource | Not picked up while that resource is full, so it waits for a teammate |
| Drop chance | Grunt 5%, Champion 15%, Elite 40%, Fighter 100%, mini-boss 2 guaranteed. A drop is Health 65% or Mana 35% |
| Despawn | After 20 seconds, blinking for the last 5. At most 6 on the floor; the oldest vanishes first |
| Co-op | The first player to walk over it who needs it takes it; only that player is healed |
| Sound | A new soft bottle pickup sound, in the style of `gold_pickup` |

## Built
Potions and the coin burst (2026-10-25). The sim keeps `CombatSim.pickups` (`PickupState`: kind, position, value, age) and a shared `gold` pool, both in the saved state for rollback. A fighter that dies calls `_drop_loot`: its `FighterStats.drop_potions` always drop, its unit adds one more by `UnitData.potion_drop_percent` (Grunt 5, Champion 15, Elite 40, Fighter 100), and `drop_coins` coins worth `coin_value` each spill out (a mini-boss; the dungeon's spawn `drop` fills these when dungeons are playable). Every other number is in `data/loot_config.tres` (`LootConfig`): potion split and amounts, life, blink, floor limit, scatter, the delay before a pickup can be taken, and the pickup radius. Pickups are decided with the sim's integer generator, so every machine agrees. Computer-controlled fighters, KO'd ones and online replicas don't pick up.

The view draws them (`ArenaView._draw_pickups`: tossed from the dead fighter's spot, potions blink before they go), shows the party's gold under the weapon line of the HUD, and floats a `+N` for a potion. Sounds: `gold_drop` for the burst, `gold_pickup` (rising pitch in a run, as `SoundPlayer.coin`) and the new `potion_pickup`. The Training Room's menu has **Dummy drops**: Off (the default, so training is unchanged), By unit, or Mini-boss (10 coins worth 8 and 2 potions). Test: `tests/test_loot.gd`.

## Not built yet
The chest (needs gear tiers, +levels and jewels), the chest-breaking reveal, the account and kingdom chests, what gold buys, the gold wallet, dropping in a playable dungeon, and in the Online courtyard.
