# The realm map, step 1 (built 2026-11-13, numbers Proposed)

Ricardo, 2026-11-13: "a flat map of the realm where you can attack or takeover territory. Each territory then can be upgraded and safeguarded. It will have attrition that you can manage from defending against other kingdoms. The kingdom management part needs to be really good. There should be gold earning from holding kingdoms: although you lose money in wars, you still win money overall." And: "There is no global server with multi kingdom yet. So shared map makes sense in the same server. All players share the same kingdom." Spec: project files `specs/realm-map-step-1.md` (approved, "Go with your answers").

## What is built
- **One map per Kingdom**, shared by all its members (a solo Kingdom is a Kingdom of one). The only enemy is the races.
- **The map table**: a fourth station in the throne room. The screen (`realm_map.gd`, `RealmMapPainter`) is the painted map of **36 territories**: six lands of six, the race's capital in the middle; the Kingdom's castle on an isle in the north-west sea (look below). Kinds: farmland, forest, hills, market town, shrine, capital.
- **Reach**: a territory that touches the castle or held land can be attacked. One attack at a time per Kingdom; an attack left unsettled for 30 minutes ends as lost.
- **Taking land** is an attack siege ([battles.md](battles.md), Attack sieges): the territory's threat (1 at the rim to 5 at a capital) sets the garrison. A win holds the land, the dead leave the army, spoils are paid as in a defence.
- **Gold**: 25 an hour per territory (market town x2, capital x4) into the territory's chest, up to 24 hours; Collect empties every chest into the treasury (ledger kind `realm`).
- **Land limit**: 2 + the Keep's level.
- **The money rule** (`tools/realm_sim.gd`): a plain territory earns 600 gold a day against 300 to 800 lost in an average won siege.
- Teaching: Glossary part "The realm", tip `map_table`, the tour's throne room card. Its own sounds since 2026-11-13: `realm_open`, `realm_move`, `realm_collect`, `realm_march` on the map, `attack_march`, `attack_ram`, `attack_taken`, `attack_repelled` in the siege.

## Friends in an attack (built 2026-11-13, numbers Proposed)
In an Online Kingdom, Attack on the map card marches the members standing round the throne room's map table together, up to three, into one rollback attack siege ([battles.md](battles.md), Attack sieges). The table's yard is the station grown by `ThroneRoomLayout.map_party_reach` (`map_yard()`), the same rule as the Marshal's yard, and only members whose place is the throne room count. Alone at the table is a party of one, through the same road.
- **Wire**: the siege request `S|103|0|threat|0|0` gains a seventh field, the territory (`WorldLink.request_attack`); older hosts read no territory and a request without one stays the Marshal's, which the hall refuses. The G start is unchanged (its kit carries `mode: "attack"` and `defender`, the monster level is the land's threat).
- **Server**: `WorldLink` refuses off the table, in the courtyard, during another siege, or when `ServerState.attack_kit` says why (`can_attack`: own, attacking, not_adjacent, limit); only then it begins the Kingdom's attack and builds the kit (the castle's plus the territory's `defender` from `RealmConfig`). `SiegeKeeper` settles once through `ServerState.settle_attack`, the realm's rule (the land, the dead leave the army, spoils; a win sooner than `min_real_seconds` counts as lost), and pays each player their own XP and chest. An attack everyone leaves without a word ends as lost. The solo ops `realm_attack` and `realm_settle_attack` are unchanged.
- **Client**: the throne room (Online) gives the map `party_start`; the party's players go to the battle scene and come back to the throne room with the room's link (`OnlineSiege.from_throne`), whose map asks the server afresh. On the device the solo road is as before.
- Tests: `test_realm_party_server`, `test_realm_party`.

## The look (built 2026-11-13, view only)
A hand-painted war map on the table, all drawn procedurally from a fixed seed (`RealmMapPainter`, no art files): a worn parchment sheet with grain on a wooden table, a sea with shallows and ripples, **one landmass with an irregular coast and bays**, the six lands sharing wandering borders (nearest-capital ground warped by noise), each in its own motif and its race's colour (`ArtStyle.realm_land_colors`): Scrapmoor junk fens, Barrowfields grave hills and dead trees, Warcamp steppe with tents, Deepmoss forest clumps and caves, Ember Marches lava pools and volcanoes, Cinderspine a mountain spine. Rivers run to the sea, a road follows every neighbour link, a compass rose, small ships, and the Kingdom's name on a ribbon in the title font.
- **Places** by kind, not tokens: a walled farm, a forest lodge, a hill quarry, a market town, a shrine, and the capital as its race's stronghold (goblin scrap fort, skeleton bone keep, orc palisade, troll boulder hall, demon obsidian citadel, dragonkin spire). The Kingdom's castle is a big drawn castle with a pier on its isle, a causeway to the first land.
- **Marks**: held land is tinted with the Kingdom's colour (its whole ground) and flies our banner; land we can attack has a soft pulsing outline of its ground; a coin stack shows when gold waits (1 to 3 by the amount); a fight is crossed swords, a red ground and a marching dashed line with an arrowhead from our nearest border. The cursor is a thick gold ring with studs and an arrow. Touch targets are 51 map units around a place's centre (at least as large as the flat map's).
- **Small life, cheap**: the banner's sway, drifting cloud shadows, the sea's edge and the march move in steps of 8 a second; all off with reduced effects (and while `FramePace` is switched off), and the map is drawn again only when a step passes. Two layers: the still ground is drawn once per size, the places and marks when something changes.
- The territory positions were moved up a little and the home site is now `(170, 115)` (the isle, touching territories 0 and 4); the neighbour graph is unchanged. `tools/realm_shots.gd` makes the contact sheet.

## Not built
- **Step 2**: upgrading and safeguarding (Yield, Fort, Garrison), governors, the Hold meter and attrition from the races striking back, announced attacks, kinds paying goods and Renown.
- **Step 3**: Kingdom against Kingdom on a global realm, capital bonuses, tribute, a season board.
- The map's own sounds.

## Where it lives
- One realm per Kingdom, shared by its members; the enemy is the races only. Rules: `scripts/sim/realm_state.gd`, numbers `data/kingdom/realm_config.tres` (`RealmConfig`, defender kits by threat, 30 minute attack timeout).
- `KingdomState.map` owns the `RealmState` (saved as "map"; old saves load empty). Collected gold goes to the treasury, ledger kind `realm`; the Keep's level (castle) sets the land limit.
- Server ops (any member, `ServerState.realm_op`): `realm_map`, `realm_collect` (answers `gold`), `realm_attack` (`territory`; answers `kit`), `realm_settle_attack` (`won`, `lost`; answers `paid`, `won`).
- Screens use `RealmDesk.current()` (`scripts/game/realm_desk.gd`): solo in the account save, Online through the server, same methods.
- The map starts the siege through `RealmDesk.march` (throne room, `attack_started`), and `RealmDesk.settler` settles it when the siege ends.
- Tests: `test_realm_map`, `test_realm`, `test_realm_kingdom`, `test_realm_server`, `test_realm_desk`.
