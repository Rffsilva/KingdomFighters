# The realm map, step 1 (built 2026-11-13, numbers Proposed)

Ricardo, 2026-11-13: "a flat map of the realm where you can attack or takeover territory. Each territory then can be upgraded and safeguarded. It will have attrition that you can manage from defending against other kingdoms. The kingdom management part needs to be really good. There should be gold earning from holding kingdoms: although you lose money in wars, you still win money overall." And: "There is no global server with multi kingdom yet. So shared map makes sense in the same server. All players share the same kingdom." Spec: project files `specs/realm-map-step-1.md` (approved, "Go with your answers").

## What is built
- **One map per Kingdom**, shared by all its members (a solo Kingdom is a Kingdom of one). The only enemy is the races.
- **The map table**: a fourth station in the throne room. The screen (`realm_map.gd`, `RealmMapPainter`) is the flat map of **36 territories**: six lands of six, the race's capital in the middle; the Kingdom's castle on the rim. Kinds: farmland, forest, hills, market town, shrine, capital.
- **Reach**: a territory that touches the castle or held land can be attacked. One attack at a time per Kingdom; an attack left unsettled for 30 minutes ends as lost.
- **Taking land** is an attack siege ([battles.md](battles.md), Attack sieges): the territory's threat (1 at the rim to 5 at a capital) sets the garrison. A win holds the land, the dead leave the army, spoils are paid as in a defence.
- **Gold**: 25 an hour per territory (market town x2, capital x4) into the territory's chest, up to 24 hours; Collect empties every chest into the treasury (ledger kind `realm`).
- **Land limit**: 2 + the Keep's level.
- **The money rule** (`tools/realm_sim.gd`): a plain territory earns 600 gold a day against 300 to 800 lost in an average won siege.
- Teaching: Glossary part "The realm", tip `map_table`, the tour's throne room card. Sounds are existing ones (`gold_pickup`, the siege's), because the bank is at its cap.

## Not built
- **Friends in an attack**: the attack is played by the member who starts it. The sim and the netcode carry attacks for a party (`BattleGame`, `OnlineSiege`), the start from the throne room is not wired.
- **Step 2**: upgrading and safeguarding (Yield, Fort, Garrison), governors, the Hold meter and attrition from the races striking back, announced attacks, kinds paying goods and Renown.
- **Step 3**: Kingdom against Kingdom on a global realm, capital bonuses, tribute, a season board.
- The map's own sounds; a painted look for the map beyond the flat first pass.

## Where it lives
- One realm per Kingdom, shared by its members; the enemy is the races only. Rules: `scripts/sim/realm_state.gd`, numbers `data/kingdom/realm_config.tres` (`RealmConfig`, defender kits by threat, 30 minute attack timeout).
- `KingdomState.map` owns the `RealmState` (saved as "map"; old saves load empty). Collected gold goes to the treasury, ledger kind `realm`; the Keep's level (castle) sets the land limit.
- Server ops (any member, `ServerState.realm_op`): `realm_map`, `realm_collect` (answers `gold`), `realm_attack` (`territory`; answers `kit`), `realm_settle_attack` (`won`, `lost`; answers `paid`, `won`).
- Screens use `RealmDesk.current()` (`scripts/game/realm_desk.gd`): solo in the account save, Online through the server, same methods.
- The map starts the siege through `RealmDesk.march` (throne room, `attack_started`), and `RealmDesk.settler` settles it when the siege ends.
- Tests: `test_realm_map`, `test_realm`, `test_realm_kingdom`, `test_realm_server`, `test_realm_desk`.
