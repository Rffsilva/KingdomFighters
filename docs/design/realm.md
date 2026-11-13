# The realm

## Where it lives
- One realm per Kingdom, shared by its members; the enemy is the races only. Rules: `scripts/sim/realm_state.gd`, numbers `data/kingdom/realm_config.tres` (`RealmConfig`, defender kits by threat, 30 minute attack timeout).
- `KingdomState.map` owns the `RealmState` (saved as "map"; old saves load empty). Collected gold goes to the treasury, ledger kind `realm`; the Keep's level (castle) sets the land limit.
- Server ops (any member, `ServerState.realm_op`): `realm_map`, `realm_collect` (answers `gold`), `realm_attack` (`territory`; answers `kit`), `realm_settle_attack` (`won`, `lost`; answers `paid`, `won`).
- Screens use `RealmDesk.current()` (`scripts/game/realm_desk.gd`): solo in the account save, Online through the server, same methods.
- Tests: `test_realm`, `test_realm_kingdom`, `test_realm_server`, `test_realm_desk`.
