# The castle, step 1 (built 2026-11-12, numbers Proposed)

Ricardo, 2026-11-12, "Go with your answers". Spec: project files `specs/castle-step-1.md`. The Kingdom's seat: a throne room, since 2026-11-14 the great hall inside the keep of the one courtyard castle, three goods that grow in real time, eight buildings, and sworn fighters who lead the side lanes of a siege. All numbers are Proposed and live in `data/kingdom/castle_config.tres` (`CastleConfig`, made by `tools/gen_castle_config.py`); nothing here is needed to reach level 30.

## What is built
- **The great hall** (since 2026-11-14 a part of the courtyard, no scene of its own; before, `throne_room.gd`, `ThroneRoomLayout` and `data/kingdom/throne_room.tres`): the keep's great hall (`CourtyardLayout.great_hall()`), open from level 10 with the Marshal; below level 10 its doors are shut (a CLOSED board). The courtyard's own sim walks the character in, with no loading. The throne, castle table, map table, roll of fighters and Great Tree are courtyard spots (`throne`, `table`, `map`, `roll`, `tree`): Interact opens one. The Steward (NPC cast) looks up when you come near. Look: tall windows throw light shafts and braziers answer, one long banner, painted by `courtyard_keep.gd`.
- **Three stations**: the **throne** (`throne_menu.gd`: name, level, Renown, treasury and ledger, the reward to claim, who may do what), the **castle table** (`castle_table.gd`: the castle model, a piece for each building with its look by level, cost as icons, Build) and the **roll of fighters** (`roll_menu.gd`: swear in, the oath seal on a sworn fighter). All three stand on `castle_menu.gd`, which stands on the Kingdom Bank's menu.
- **Goods**: Food, Timber, Stone, the Kingdom's, shown as icons with numbers (`GoodIcons`). Farm, Lumber camp and Quarry make them by the hour, also while away, up to the Storehouse; every chest brings a cart home by the monsters' level (`RunLoot`, `KingdomDues`).
- **Buildings**: Keep, Farm, Lumber camp, Quarry, Storehouse, Barracks, Walls and gate, Watchtower, ten levels each, three looks (levels 1-3, 4-7, 8-10) and a plot of stakes and string. Levels 1 to 3 build at once and the rest take time in the crew's queue (castle management, [castle-management.md](castle-management.md)); buildings make no gold; the Keep caps the others and the Kingdom's level caps the Keep. `CastleEffects` is the one interface `BattleConfig` reads.
- **Hiring costs food** as well as gold, once, no upkeep.
- **Who may do what**: every member gives, hires and builds (2026-12-03, Proposed); admins also call off orders, clear estate plots and manage the roster; a solo Kingdom's member is its admin.
- **Sworn fighters**: 2 per member, level 10 or more, not locked; they lead the side lanes in a siege (AI, real gear and Skills).
- **State and server**: `KingdomState` (`goods`, `buildings`, `produced_at`, `sworn`, `settle`), server ops `realm_build`, `realm_swear`, `realm_unswear`, `realm_cart`.
- **Art** (`castle_art.gd`, `art/castle/`, `tools/gen_terrain_art.py castle`): the room's props and the table's pieces rendered from `tools/lowpoly/throne_room.py` and `castle_table.py`; the icons are `art/icons/castle/` (`tools/gen_item_icons.py castle`). The table in the room shows the Kingdom's real building levels (the device's, or the server's `realm_get` in an Online Kingdom).
- **Online presence in the hall** (built 2026-11-12, simplified 2026-11-14): the hall is part of the one courtyard, so members of an Online Kingdom see each other in it like anywhere else. There is no place field and no second sim on the server any more (`WorldLink`'s place code is removed). Details in [online.md](online.md#one-place-since-2026-11-14).
- **Sound**: the `hall` track, the `keep` space, `castle_door`, `castle_build_wood`, `_stone`, `_iron` (by building family, `CastleMenu.BUILD_FAMILY`), `castle_goods`, `castle_oath`.
- **Teaching**: Glossary part `castle`, the tip `throne_door`, a Kingdom tour card at the great hall, the "?" on each station.

## Rules
- Goods are never a character's. Treasury gold never returns to a purse. Production is settled lazily in integer math from the time every `KingdomState` call takes.
- Being away is never punished; what does not fit the Storehouse is lost, never held back.
- The sim stays symmetric and deterministic; the castle reaches battle only through `CastleEffects`.

## Where the numbers live
`data/kingdom/castle_config.tres`: buildings, cost curves, production, storage, cart sizes, the sworn limit, food to hire, gate percent, Barracks levels and gold percent, archers. The hall's floor plan is `CourtyardLayout.great_hall()` and its stations are courtyard spots. The Glossary part reads them; never type them in text.

## Not built
- Online lanes (Battles on three lanes with others): not built.
- Castle management: the queue and the estate are built (2026-11-14); the courtyard stops have no levels, their perks are Great Tree passives (2026-12-03): [castle-management.md](castle-management.md).
- More buildings (chapel, tavern), trading between Kingdoms, attacking other castles, a world map, roles beyond admin and member.

## Pace (measured 2026-11-12, Proposed)
`tools/castle_sim.gd` plays the rules day by day (one login a day, every building raised to the Keep's level before the next Keep level; gold and the Kingdom's level taken as never short). Solo at one hour a day: Keep 5 on day 10, Keep 10 on day 101. Four members at one hour each: days 4 and 57. A Kingdom that only collects once a day: days 21 and 141. The whole castle costs about 192000 gold and Keep 10 needs Kingdom level 22, which are the longer brakes. Storage is a day of production or enough room for the next level's dearest price, whichever is more. The knobs are at the top of `tools/gen_castle_config.py`.

## The courtyard in quarters (built 2026-12-04, positions Proposed)
Ricardo (2026-12-04): "The courtyard is looking super cluttered. Redo the entire layout. Take inspiration from the open world redesign. Each quarter should make sense as a grouping." He picked the six quarters and "remove the inner walls" on two cards. Spec: project files `specs/courtyard-quarters.md`; pictures in `courtyard-redo/`.

One open castle (the two ward walls and their stairs are gone, the castle is larger): you arrive in a round **square** with the well (Helper, Wardrobe), one road comes up from the south gatehouse, and one road leads to each quarter. `CourtyardLayout.quarters` holds each quarter's rect and ground, `quarter_at(p)` tells which one a point is in.

| Quarter | Where | What stands there |
|---|---|---|
| The Keep (the Kingdom) | north | throne and Steward, Great Tree, castle table, roll of fighters, map table, the Marshal |
| Work yards (Trades) | north-west | Cookhouse with the hearth and the long table, threshing floor, woodyard, stoneyard, scaffold |
| Friends' yard | north-east | the Herald's tower (Online), the tiltyard with its stands and the Pit Marshal |
| Fighters' row | west | training pen, Armory, Skill book, barracks with the Trainer, Weapon Master |
| Market | east | Smithy (Celestial Blacksmith), Tavern (Gambler), Kingdom Bank |
| The Gates | south | the Open World gatehouse, the Clock tower (Timeline), the Descent (dungeons), the sally port (Survive) |

Rules: a new stop goes into the quarter of its job (a new job that fits none is a question for Ricardo); every spot lies inside its quarter's rect, solid buildings never touch, no set dressing inside a quarter's ground, lamps only along roads (`test_courtyard`). Spot and spawn ids did not change.
