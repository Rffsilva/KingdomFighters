# Castle management and the passive tree (designed 2026-11-14, built 2026-11-14, every number Proposed)

Ricardo, 2026-11-11: castle management comes after Battles: "upgrading the castle, farms and buildings", the Travian, Age of Empires and Civilization loop, on the Kingdom's treasury and Renown, with the courtyard's stops as buildings with levels. He chose "Design it now" on 2026-11-14. **Built the same day; each part below says so.**

It stands on [the castle, step 1](castle.md) (the great hall, Food / Timber / Stone, eight buildings of ten levels, instant building, sworn fighters), [the Kingdom](kingdom.md) (treasury, Renown, Kingdom level) and [Battles](battles.md). The realm map's step 2 ([realm.md](realm.md), project files `specs/realm-map-step-2.md`: territory Yield, Fort, Garrison, governors, Hold, raids, the Steward's advice) was built the same day; this design does not repeat it, see [How it fits the realm map](#how-it-fits-the-realm-map-step-2).

## The idea in one paragraph
Today the castle is a list: eight buildings, press Build, done. Castle management makes it a place that grows while you play and while you are away. Orders take time and wait in a queue (Travian). The Keep's levels become three **Ages** that change how the whole castle looks and what it may build (Age of Empires). Outside the walls lies **the estate**, six plots for eight possible outbuildings, so a Kingdom chooses what kind of Kingdom it is (Civilization). And the people in the courtyard get **houses that grow**: the Celestial Blacksmith's forge, the Bank, the Trainer's yard and others gain levels that give every member a small perk and a bigger building to look at. And at level 30 each player spends the XP they keep earning on **the castle's passive tree**: never more power, only play that pays better.

## The loop
1. **Play** (dungeons, lands, the Deep, Survivor runs, sieges): chests bring carts of goods home, gold goes to the treasury by gift and from held land, XP past level 30 becomes Renown.
2. **Order** at the castle table: put up to three orders in the queue. The goods and gold are paid when the order is placed.
3. **Wait or play**: the crew works by the clock, also while everyone is away. Every chest a member opens takes time off the running order, so playing is the fast way.
4. **Return**: the order is done, production is up, the next Age is nearer, the courtyard looks richer.
5. Renown raises the Kingdom's level, which opens the next Keep level, which opens everything else. Gold is the treasury's sink; goods are the daily rhythm.

## The five parts

### 1. Build time and the queue
- Levels **1 to 3 of a castle building stay instant**, and so does level 1 of anything new: a new Kingdom still builds its first evening at once.
- From there a level takes time (Proposed):

| Castle building level | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|
| Time | 15 min | 30 min | 1 h | 2 h | 4 h | 8 h | 12 h |

| Outbuilding or courtyard building level | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| Time | at once | 30 min | 2 h | 6 h | 12 h |

- **One crew** works one order at a time; **three more orders wait** behind it. A **second crew** comes with the Citadel Age (Keep 8).
- An order is paid when placed. Called off before the crew starts it, it pays everything back; called off under way, half.
- **Playing speeds it up**: each chest opened by a member takes `10 min x the chest's depth` off the running order (depth 1 a Survivor run to 4 a god, the cart rule's own scale). A night of play finishes a day's order.
- Settled lazily from the clock, in integer math, on the device and on the server, like production today: no held connection, no server sim ([server.md](server.md), the server as a shared cloud save).
- Being away is never punished: a queue only ever finishes.

**Built 2026-11-14 (parts 1 to 3, numbers Proposed).** `KingdomState.orders` (kind, id, level, plot, base seconds, start, end, paid) settled by `settle_orders` from the clock every `KingdomState` call takes (`settle` calls it); `order_castle`, `order_cancel`, `add_cart` (the chest speed-up, depth sum clamped by `chest_depth_cap`; the cut goes to the running order that ends first and never past now), `speed_up`; `CastleConfig` (`castle_seconds`, `outbuilding_seconds`, `queue_size`, `second_crew_keep`, `chest_seconds_per_depth`, `cancel_running_refund_percent`) written by `tools/gen_castle_config.py` (`TIME_SCALE` shortens every time). Calling off an order also calls off the later levels of the same building. Server ops `realm_build` (now an order), `realm_order_cancel`, `realm_cart` with `depth`; the table's queue is `castle_table.gd` and `order_tile.gd`; a scaffold is drawn on `BuildingPiece`. `ChestLoot.depth` carries the chest's depth home (`KingdomDues.depth_of`). Tests: `tests/test_castle_orders.gd`, `tests/test_castle_table_orders.gd`.

### 2. Ages
The Keep's three looks become named Ages. Reaching one is a moment (a fanfare, the castle table's model and the courtyard's keep and walls change, a line in the ledger).

| Age | Keep | Opens |
|---|---|---|
| **Fort** (timber) | 1 to 3 | the eight castle buildings, estate plots 1 and 2 (Keep 2 and 3), courtyard buildings to level 1 |
| **Castle** (stone) | 4 to 7 | estate plots 3 and 4 (Keep 4 and 6), outbuildings and courtyard buildings to levels 2 and 3 |
| **Citadel** | 8 to 10 | estate plots 5 and 6 (Keep 8 and 10), levels 4 and 5, the second crew |

The rule underneath is one line: an outbuilding or courtyard building of level L needs **Keep 2L**. The Kingdom's level still caps the Keep (Keep 10 needs Kingdom level 22), so Renown is what turns the Ages.

**Built 2026-11-14.** `CastleConfig.age_of` / `age_name` / `plot_needs` / `out_needs` (the rule "outbuilding level L needs Keep 2L"); `KingdomState.age()`; a Keep that crosses into a new Age writes a ledger line (kind `order`) and the table plays `jingle_levelup` with the Age's name; the emblem is the Keep in that Age's look (`castle_table.gd` `AgeBadge`), no new big art.

### 3. The estate (farm buildings)
The land outside the walls, on the castle table as a second page and drawn round the castle model. **Six plots, eight outbuildings, five levels each.** A Kingdom cannot have them all, which is the choice.

| Outbuilding | Per level | At level 5 |
|---|---|---|
| **Mill** | +10% Food from the Farm | +50% |
| **Sawmill** | +10% Timber from the Lumber camp | +50% |
| **Stonemason** | +10% Stone from the Quarry | +50% |
| **Granary** | +15% room in the Storehouse | +75% |
| **Market** | swap one good for another: 2 for 1 at level 1, a better rate each level | 5 for 4 |
| **Stables** | +10% goods in every cart a chest brings home | +50% |
| **Workshop** | orders take 8% less time | 40% less |
| **Infirmary** | 10% of the soldiers who fell in a **won** siege come back | 50% |

- Cost per level (Proposed): gold 500, 1500, 4000, 10000, 25000, with Timber and Stone as a producer of twice the level (111 / 74 up to 15230 / 10153).
- A plot can be cleared: the outbuilding is gone and half its goods come back. So a choice is never a trap.
- Buildings still make no gold. The Market only swaps goods; gold comes from land and from play.
- Kinds of Kingdom this makes: a builder (Mill, Sawmill, Stonemason, Granary, Workshop), a war Kingdom (Infirmary, Mill for hiring food, Stables), a Kingdom of players who are rarely on (Granary, Workshop, Market).

**Built 2026-11-14.** `KingdomState.estate` (six plots, `{id, level}` or `{}`), `estate_build`, `estate_clear` (half the timber and stone back, no gold; refused while an order is on the plot), `swap` (the Market: `market_batch` units a time at the Market's rate); one of each outbuilding. Costs: gold 500 to 25000, timber and stone as a producer of level 2L (`tools/gen_castle_config.py`). Effects only through `CastleEffects` (production, storage, cart, order time, swap rate, Infirmary added to the passive tree's field surgeons and capped at `fallen_cap_percent`). Server ops `realm_estate_build`, `realm_estate_clear`, `realm_swap` (admins). The Estate page (`castle_table.gd`, `estate_plot.gd`), the Steward at the table (`castle_advice.gd`: the Keep, the default estate, the castle furthest behind, then outbuilding levels; one press places orders until the queue is full, Online one a press), icons `art/icons/castle/<outbuilding>.png` (`tools/lowpoly/castle_table.py`). Test: `tests/test_estate.gd`. `tools/castle_sim.gd` (`mode=all` raises every building to the Keep's level; `mode=steward`), solo at one hour a day with 4 chests an hour at depth 2: Keep 5 on day 10 and Keep 10 on day 101 with every building raised (day 95 following the Steward, who ends with all six default outbuildings at level 5); a login once a day with no play: days 21 and 143; four members: days 4 and 57. Goods, not build time, are the brake (the crew's queue added no days), so no time was shortened. The realm map's urgent things are not shown at the table (the Steward there only orders); the courtyard buildings (part 4) are not built.

### 4. The courtyard's stops as buildings
Six stops become buildings with **five levels**. Level 1 is the stop exactly as it is today, free and already standing. A level adds a perk for **every member** and, at levels 3 and 5, a bigger building in the courtyard (three looks, like the castle's).

| Building | Stop today | Perk per level above 1 | At level 5 |
|---|---|---|---|
| **Forge** | Celestial Blacksmith | upgrade gold cost -5% | -20% |
| **Vault** | Kingdom Bank | +10 shared Bank slots | +40 |
| **Training yard** | Trainer | +2.5% XP for characters under level 30 | +10% |
| **School of arms** | Weapon Master | +5% weapon mastery earned | +20% |
| **Library** | Skill book | +5% Skill quest progress | +20% |
| **Dice table** | Gambler | Gambler's price -5% | -20% |

- Cost per level 2 to 5 (Proposed): gold 2000, 6000, 18000, 50000 (76000 for one building, 456000 for all six: this is the treasury's long sink), with Timber and Stone as an outbuilding of the same level.
- Bought at the castle table (a third page), by admins, through the same queue. In the courtyard the stop's own menu shows its level and perk as a picture and a number; nothing is bought there.
- **No perk touches combat**: every number in the sim stays as it is. A building's perk is a discount or a faster meter, never more than a fifth. Luck (upgrade chances, drops) is the passive tree's, below.
- The Marshal's yard and the Gatekeeper's gate are already the Barracks and the Walls and gate; they gain the courtyard look by those buildings' level, no new numbers. The Helper, Herald, Wardrobe, Armory, Timeline Manager and the doors have no levels.
- In an Online Kingdom every member sees the same courtyard. A character visiting keeps their own Kingdom's perks.

**Built 2026-11-14 (part 4, numbers Proposed).** `KingdomState.yard` ({building id: level 2 to 5}, a stop not listed is at 1; old saves load at 1), orders of kind `yard` in the one queue (`yard_problem`, `yard_build`; level L needs Keep 2L; times as an outbuilding's: `CastleConfig.yard_build_seconds`), `CastleConfig.yard_buildings` / `yard_cost` / `perk_cap_percent` written by `tools/gen_castle_config.py` (perk stored in tenths of a percent, the Vault's in slots), server op `realm_yard_build` (admins). Perks reach the game through `CastleEffects` only (`forge_percent`, `vault_slots`, `training_tenths`, `school_percent`, `library_percent`, `dice_percent`, and `less_total` / `more_total` which add a building and a passive tree rank and cap the sum at `perk_cap_percent`): the Forge in `GearUpgrade.insurance_cost` (the upgrade's only gold), the Vault in the Bank's capacity (`AccountChest.kingdom_free_slots`, `KingdomBank`, the server's `bank_move`, `VaultMerge`), the Training yard in `CharacterSheet.gain_xp` (device, with `KingdomDues.xp_tenths`) and in `DungeonRewards.grant` (server, `ServerState.xp_tenths`, never a device's), the School of arms and the Library in `YardPerks` (read when the account loads and when the server answers; used by `WeaponMastery.note_events` and `SkillQuests.add`, the part short of a whole point carried), the Dice table in `Gambler.price`. Devices read the levels through `KingdomDues.my_yard` (Online: `RealmDesk.online_yard`, kept by `KingdomDues.note_online`). The Courtyard page (`castle_table.gd`, `YardTile`, `YardBadge`) is the castle table's third tab; each stop's menu header shows the badge (`MenuHeader.show_yard`). The look: `CourtyardPainter._draw_growth` draws a plinth, banner and trade sign beside the stop at levels 3-4 and a second banner, a lamp and gilded plinths at 5, from what the painter already draws; the Marshal's yard and the Gatekeeper's gate grow the same way from the Barracks and Walls levels (`CastleArt.stage_of`). The pictures are the stops' existing emblems (no new art). The Steward (`CastleAdvice`) recommends a courtyard order once every castle building is level with the Keep, and names the realm map's urgent thing (a raid that would win, chests over half full: `RealmAdvice`) first, its button opening the map. Test: `tests/test_courtyard_buildings.gd`. `tools/castle_sim.gd` prints the gold in total (castle 254222 for eight buildings to level 10, courtyard 456000): the Steward's Keep 10 moves from day 95 to day 111 at one hour a day once it also buys the six stops. Where a perk and a passive rank meet (Forge and Fair premium, Dice table and the Gambler's price) they add, at most 50 percent.

**Leftovers built 2026-11-14 (bundle C4, view and wiring only).** *Quick study Online*: the server's Survivor keeper decides it from the Kingdom's ranks (`PassiveEffects.quick_study(ranks, seed)`, the same call solo) and sends `quick` in the `CHEST|` reply; the quest count is a device save with no server step, so the device bumps `survivors_runs` (once, and once more when `quick`) when that reply arrives, never from its own copy of the ranks. *School of arms* has its own glyph (`tools/lowpoly/menu_glyphs.py` `stop_school_of_arms`, crossed training swords over a shield); the six stops' icons are now all different files. *Training yard in previews*: `CharacterSheet.xp_with_bonus` is the one place the bonus is worked out, `gain_xp` pays it and the end screens (`xp_paid` in the Dungeon, Open World, Battle, Survivors and its party), the XP bar's waiting XP and the loot summary show it (`tests/test_courtyard_buildings.gd`, yard at level 3). *Bigger growth*: look 2 (levels 3 and 4) draws behind the figure a timber wall on a stone base course, a shingled lean-to roof on two posts and a second work piece per stop (Forge: second anvil and chimney; Training yard: straw dummies and weapon rack; School: practice weapon racks and pennant line; Library: shelves and a reading lamp; Dice table: striped awning and lantern string); the Vault gets a barred-window annex and a strongbox stack. Look 3 (level 5): stone wall, red tiled roof with a gold fascia, two banners. All drawn in the painter (`_draw_growth_back`, `_draw_growth_roof`, `_draw_growth_piece`, `_draw_vault_growth`, constants `GROWTH_*`), a few polygons per stop and only when on screen. *Throne room door*: `_draw_throne_door` has a taller block, a wider arched and lit doorway with two torches and a hanging sign (crown, THRONE ROOM) on a post to the left, clear of the Duel Pit's sign and the CLOSED board; the interact rect is unchanged.

### 5. The castle's passive tree (Ricardo, 2026-11-14)
Ricardo: "New level 30 functionalities. Players can spend experience accumulated on the castle passive tree. The tree should support all play styles or have a tree per play style. No passives should increase power directly. So no more damage or alike. They should focus on making gameplay more efficient. Cheaper troops. Less repair costs. More rare drops, more gold drops. Better chances at the gambler and the blacksmith. Better jewel drop chance."

- **Where**: a fifth station in the keep's great hall (a courtyard spot `tree`), the **Great Tree** tapestry behind the throne. It shows once the Kingdom has a point or the account has a level 30 character.
- **Points come from Renown** (Ricardo, 2026-11-14: "Just keep renown and tie it to the tree unlocks. No need for additional XP then."): there is no second meter. Renown raises the Kingdom's level ([kingdom.md](kingdom.md)) and every Kingdom level gained gives **5 points** (Proposed; the tree is full near Kingdom level 26). The Renown is not spent.
- **Whose** (Ricardo, 2026-11-14: "Everyone in the kingdom gets the benefits from the tree yes."): **one tree per Kingdom**. Every member gains what it holds. Any member buys a point (2026-12-03, Proposed); admins refund and use Recommended; every member can read the tree. A solo Kingdom's member is its admin.
- **One tree, five branches, one per way of playing.** Five passives a branch, five ranks a passive, one point a rank: 25 points fill a branch, 125 the tree. A branch's passives open top to bottom, each needing three ranks in the one above.
- **The rule**: no passive raises damage, Health, defence, speed or any number in the sim. A passive only makes play pay better or cost less.

| Branch | For | Passives (per rank, at rank 5) |
|---|---|---|
| **Delver** | Dungeons, the Deep | Rare or better in chests +3% (+15%) · jewel drop chance +5% (+25%) · gold in chests +5% (+25%) · goods in dungeon carts +4% (+20%, the old potion passive, same id `delver_potion`, now "Pack mule") · sand added to the Deep's clock pay +4% (+20%) |
| **Wanderer** | The six lands, field bosses, gods | camp chest gold +5% (+25%) · Renown from field bosses and gods +5% (+25%) · a boss's unique drop chance +2% (+10%) · carts of goods +6% (+30%) · jewel drop chance from field bosses +5% (+25%) |
| **Survivor** | Survivor runs | coins +6% (+30%) · the run's gold lump +5% (+25%) · the chest's rarity roll +3% (+15%) · Skill quest progress from a run +5% (+25%) · the chest comes 20 s sooner (100 s) |
| **Warlord** | Battles, the realm | troops 4% cheaper in gold (20%) · 6% less Food to hire (30%) · gate repairs 8% cheaper (40%) · siege spoils +5% (+25%) · 4% of the fallen return after a won siege (20%) |
| **Artisan** | Blacksmith, Gambler | upgrade success +1% on the steps that can fail (+5%) · Chaos insurance 6% cheaper (30%) · the Gambler's rarity roll +3% (+15%) · the Gambler 4% cheaper (20%) · a failed upgrade gives back 10% of its gold (50%) |

- **Refund**: an admin can take all points back and spend them again at any time, free.
- **Zero configuration**: a point is never needed for anything. The tree has a **Recommended** button that spreads the waiting points evenly over the branches, and a waiting point shows as a leaf on the throne room door.
- **Pictures**: each passive is an icon with its rank as pips and one number; the branch is drawn in its mode's colour.
- **Against the buildings**: a courtyard building's perk is the Kingdom's, bought with gold and goods, and about price. A passive is also the Kingdom's, bought with the points its level gives, and mostly about luck and pay. Where both touch one thing (the Gambler's price, the fallen who return) they add, and the sum is capped at half.
- **Server**: the ranks are kept in the Kingdom's state; drop and price rolls the server makes read them there, never from a device.
- Numbers are guesses until `tools/pacing_sim` says how many points a week of level 30 play gives; the aim is a first branch in about a month of regular play and the whole tree as a long chase.
- **Built (2026-11-14, the Kingdom's one tree)**: `PassiveTreeConfig` (`data/kingdom/passive_tree.tres`, written by `tools/gen_passive_tree.py`), `KingdomState.tree` and `tree_*`, `PassiveEffects` (read-only, like `CastleEffects`), the Great Tree station (`great_tree.gd`, `passive_piece.gd`, tapestry and door leaf in `throne_room_painter.gd`), `RealmDesk.tree_*` and the server ops `realm_tree_buy`, `realm_tree_refund`, `realm_tree_recommend` (admins). Tests: `tests/test_passive_tree.gd`, `tests/test_great_tree.gd`. Wired: delver rare, jewel, gold, sand (Deep gold); wanderer camp gold, renown, unique, cart, boss jewel; survivor coins, lump, rarity, quest (seeded extra count), chest sooner; warlord gold, food, repair, spoils, fallen; artisan success, insurance, gambler rarity, gambler price, salvage (the insurance premium). Not wired: delver potion (no potion shop; the Quartermaster's restock is priced inside the sim). Online server rolls read the Kingdom's ranks for dungeon chests and hires and sieges; Online world and Survivor chests are paid by keepers that do not know the Kingdom yet, so they roll without perks.
- **Wired since part 4**: the Delver's potion passive had nothing to discount (there is no potion shop) and the Delver already has gold in chests, so it became **Pack mule**, +4% goods in the carts of dungeon chests per rank (`PassiveEffects.dungeon_perks` "cart"); the id `delver_potion` is kept because a save may hold it. Online land and Survivor chests now roll with the Kingdom's ranks and pay its Training yard (`WorldKeeper` and `SurvivorKeeper` carry the Kingdom's code, set by the Gateway; the survivor coins and the chest perks, the Wanderer's camp gold, boss jewel and unique are read on the server). Not wired: the Survivor passive "Quick study" on the server (the run's quest count is the device's). Two readings taken in the build: the Deep passive raises the Deep's gold pay, and the Artisan's gold back returns a share of the Chaos insurance paid on a failed try. See [todo.md](../todo.md).

## Zero configuration, optional depth
- Nothing here is needed to reach level 30 and no quest waits on it. Every stop works at level 1 as it does today; a Kingdom that never opens the castle table loses nothing it has now.
- **The Steward's advice** (the one line and one button the realm map's step 2 brings) also stands at the castle table: it names the single best order and places it. A player who only presses it gets a full queue and a sensible estate. Steward's default estate: Mill, Sawmill, Stonemason, Granary, Stables, Workshop.
- Pictures over text: every perk is an icon and a number, every cost is icons, a running order is a scaffold on the building with a ring that fills.
- Who may do what (2026-12-03, Proposed): every member orders buildings and outbuildings, swaps at the Market and buys passives; admins call off orders, clear plots, refund the tree. No passive and no building gives a fighter power: Barracks, Walls and the Watchtower strengthen the army in Battles only, never a fighter.
- No upkeep, nothing decays, nobody raids the castle's buildings.

## How it fits the realm map, step 2
| Realm map step 2 owns | Castle management owns |
|---|---|
| Territory tracks (Yield, Fort, Garrison), governors, Hold, raids | The queue, Ages, the estate, the courtyard buildings |
| Goods and Renown paid by a territory's kind into the Kingdom's stores | Where those goods go: the Storehouse (and Granary) cap, the Market to swap a surplus |
| The Steward's advice at the map | The same advice at the castle table, one advisor for both, the map's urgent things first |
| Territory upgrades bought at once at the territory's card | Castle orders through the queue (territory upgrades do not use the crew) |

Shared rules, unchanged: the Keep's level caps a territory track and the land limit; goods and treasury are the Kingdom's; costs are paid once. With Yield paying Timber and Stone from land, the castle's own producers stop being the only source, so the estate's Sawmill and Stonemason are a choice, not a must.

## Where the numbers would live
`data/kingdom/castle_config.tres` (`CastleConfig`, written by `tools/gen_castle_config.py`): build times, the queue's size, the chest speed-up, Ages, plots by Keep level, outbuildings and courtyard buildings with their costs and perks. State in `KingdomState` (`orders`, `estate`, `yard`), settled by the clock. Perks reach the rest of the game through `CastleEffects` only. `tools/castle_sim.gd` grows to play the queue and the estate and must be run before the numbers are trusted: the gold totals above are guesses against a realm that pays about 600 gold a day per territory.

## Build steps (each its own PR, after the green light)
1. **Queue and Ages**: build time, the queue, the chest speed-up, the Age moments, the Steward's advice at the table. No new art beyond a scaffold and the Age fanfare.
2. **The estate**: plots, eight outbuildings, the table's second page, icons and table pieces.
3. **The passive tree**: the meter, points, the station and its screen, the five branches wired into chests, hires, repairs, the Blacksmith and the Gambler, on the device and the server. It can be built first: it needs none of the other parts.
4. **Courtyard buildings**: six stops with levels, perks through `CastleEffects`, the courtyard's looks. The art budget is nearly full (158 of 160 MB on 2026-11-12), so the looks are drawn from parts already in the courtyard or the budget is raised first.

## Open questions for Ricardo (1 to 4 answered 2026-11-14 as recommended: timed orders, the estate as a choice, small Kingdom-wide perks, the tree first)
1. **Build time or instant?** The design moves from instant to timed orders with a queue. It is the heart of the Travian loop and the reason to come back, but it is the one thing here that makes the castle slower than today. The other parts work without it.
2. **The estate as a choice** (six plots for eight outbuildings) or simply eight more buildings everyone ends up owning?
3. **The courtyard perks**: are small Kingdom-wide discounts and faster meters right (XP under 30, upgrade cost, mastery, Skill quests), or should a courtyard building only change how the stop looks?
4. **Order**: queue and Ages first, as above, or the courtyard buildings first because they are what a player sees?
5. **The passive tree: each member's own or the Kingdom's?** Answered: the Kingdom's, everyone benefits.
6. **Does the XP count twice?** Answered: there is only Renown; the Kingdom's level gives the points.

## Not in this design
Trading between Kingdoms, attacking another Kingdom's castle, villagers or population, a research tree, roles beyond admin and member, new courtyard stops (chapel, tavern), upkeep.
