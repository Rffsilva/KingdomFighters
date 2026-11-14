# The castle, step 1 (built 2026-11-12, numbers Proposed)

Ricardo, 2026-11-12, "Go with your answers". Spec: project files `specs/castle-step-1.md`. The Kingdom's seat: a throne room behind the keep's door, three goods that grow in real time, eight buildings, and sworn fighters who lead the side lanes of a siege. All numbers are Proposed and live in `data/kingdom/castle_config.tres` (`CastleConfig`, made by `tools/gen_castle_config.py`); nothing here is needed to reach level 30.

## What is built
- **The throne room** (`throne_room.gd`, `ThroneRoomLayout`, `data/kingdom/throne_room.tres`): the door on the keep's steps, open from level 10 with the Marshal (a CLOSED board before). The hall's own sim walks the character; three stations, Interact opens one, the door leaves. The Steward (NPC cast) looks up when you come near. Look: the sample sheet's 1A, tall west windows throw light shafts and braziers answer, one long banner (1C). The light and the banner are two constants in `ThroneRoomPainter` (`LIGHT` `window` or `dusk`, `BANNER` `long` or `pair`); the choice is Proposed until Ricardo picks.
- **Three stations**: the **throne** (`throne_menu.gd`: name, level, Renown, treasury and ledger, the reward to claim, who may do what), the **castle table** (`castle_table.gd`: the castle model, a piece for each building with its look by level, cost as icons, Build) and the **roll of fighters** (`roll_menu.gd`: swear in, the oath seal on a sworn fighter). All three stand on `castle_menu.gd`, which stands on the Kingdom Bank's menu.
- **Goods**: Food, Timber, Stone, the Kingdom's, shown as icons with numbers (`GoodIcons`). Farm, Lumber camp and Quarry make them by the hour, also while away, up to the Storehouse; every chest brings a cart home by the monsters' level (`RunLoot`, `KingdomDues`).
- **Buildings**: Keep, Farm, Lumber camp, Quarry, Storehouse, Barracks, Walls and gate, Watchtower, ten levels each, three looks (levels 1-3, 4-7, 8-10) and a plot of stakes and string. Levels 1 to 3 build at once and the rest take time in the crew's queue (castle management, [castle-management.md](castle-management.md)); buildings make no gold; the Keep caps the others and the Kingdom's level caps the Keep. `CastleEffects` is the one interface `BattleConfig` reads.
- **Hiring costs food** as well as gold, once, no upkeep.
- **Who may do what**: every member gives and hires, admins build; a solo Kingdom's member is its admin.
- **Sworn fighters**: 2 per member, level 10 or more, not locked; they lead the side lanes in a siege (AI, real gear and Skills).
- **State and server**: `KingdomState` (`goods`, `buildings`, `produced_at`, `sworn`, `settle`), server ops `realm_build`, `realm_swear`, `realm_unswear`, `realm_cart`.
- **Art** (`castle_art.gd`, `art/castle/`, `tools/gen_terrain_art.py castle`): the room's props and the table's pieces rendered from `tools/lowpoly/throne_room.py` and `castle_table.py`; the icons are `art/icons/castle/` (`tools/gen_item_icons.py castle`). The table in the room shows the Kingdom's real building levels (the device's, or the server's `realm_get` in an Online Kingdom).
- **Online presence in the hall** (built 2026-11-12): members of an Online Kingdom see each other walk in the throne room. `WorldLink` has a *place* (`PLACE_COURTYARD` 0, the default and what a missing field means; `PLACE_HALL` 1) sent as an optional 7th field of the state packet; replicas (`OnlineWorld`) exist only for players of the same place, so hall and courtyard do not see each other. The Online courtyard hands its open link to the throne room (`ThroneRoom.online`) and gets it back through `OnlineMode.resume`, so no re-login and no dropped room. The server's `ServerCourtyard` keeps a second sim with the hall's walls for hall players. Details in [online.md](online.md#the-place-field-throne-room).
- **Sound**: the `hall` track, the `keep` space, `castle_door`, `castle_build_wood`, `_stone`, `_iron` (by building family, `CastleMenu.BUILD_FAMILY`), `castle_goods`, `castle_oath`.
- **Teaching**: Glossary part `castle`, the tip `throne_door`, a Kingdom tour card at the throne room, the "?" on each station.

## Rules
- Goods are never a character's. Treasury gold never returns to a purse. Production is settled lazily in integer math from the time every `KingdomState` call takes.
- Being away is never punished; what does not fit the Storehouse is lost, never held back.
- The sim stays symmetric and deterministic; the castle reaches battle only through `CastleEffects`.

## Where the numbers live
`data/kingdom/castle_config.tres`: buildings, cost curves, production, storage, cart sizes, the sworn limit, food to hire, gate percent, Barracks levels and gold percent, archers. The room's floor plan is `data/kingdom/throne_room.tres`. The Glossary part reads them; never type them in text.

## Not built
- Online lanes (Battles on three lanes with others): not built.
- Castle management: the queue, Ages and the estate are built (2026-11-14); courtyard buildings are designed, not built: [castle-management.md](castle-management.md).
- More buildings (chapel, tavern), trading between Kingdoms, attacking other castles, a world map, roles beyond admin and member.

## Pace (measured 2026-11-12, Proposed)
`tools/castle_sim.gd` plays the rules day by day (one login a day, every building raised to the Keep's level before the next Keep level; gold and the Kingdom's level taken as never short). Solo at one hour a day: Keep 5 on day 10, Keep 10 on day 101. Four members at one hour each: days 4 and 57. A Kingdom that only collects once a day: days 21 and 141. The whole castle costs about 192000 gold and Keep 10 needs Kingdom level 22, which are the longer brakes. Storage is a day of production or enough room for the next level's dearest price, whichever is more. The knobs are at the top of `tools/gen_castle_config.py`.
