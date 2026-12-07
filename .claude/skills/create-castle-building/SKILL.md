---
name: create-castle-building
description: Add or change something the Kingdom builds or buys - a castle building, an estate outbuilding, a passive of the Great Tree, a station in the keep's great hall - with its numbers, state, effects, server op, screen, Steward advice, tests and docs. Use whenever castle management, the passive tree or a Kingdom-wide perk gains or changes an entry.
---

# Create a castle building, outbuilding or passive

Design: [docs/design/castle-management.md](../../../docs/design/castle-management.md), [castle.md](../../../docs/design/castle.md), [kingdom.md](../../../docs/design/kingdom.md). Use with `add-anything` and `controller-menus`.

## The rules that never bend
- Nothing here is needed to reach level 30. Courtyard stops have no levels (removed 2026-12-03, old levels refunded on load): a perk at a stop is a Great Tree passive. There are no Ages: gates are Keep levels. The Steward is one script, `RealmAdvice` (`best_order` for the castle). Any member may order buildings and outbuildings, swap at the market and buy passives; cancel, clear a plot and tree refund stay admin-only.
- **No power**: no passive, perk or building changes damage, Health, defence, speed or any number of the combat sim. Only prices, pay, drops, odds at a stop, and time.
- Everything is the **Kingdom's** and every member gains it. Admins order and spend; every member can read.
- Being away is never punished; no upkeep.

## Where each thing lives
| What | Where |
|---|---|
| Numbers (never typed in code or text) | `tools/gen_castle_config.py` -> `data/kingdom/castle_config.tres`; `tools/gen_passive_tree.py` -> `data/kingdom/passive_tree.tres` |
| State, integer math, time passed in as an argument | `scripts/sim/kingdom_state.gd`: `buildings`, `orders`, `estate`, `tree`; saved in `to_dict`, old saves load at the default |
| Effects, read-only | `CastleEffects` (buildings, estate), `PassiveEffects` (the tree). Callers never read the state themselves |
| A stop reading the Kingdom | `KingdomDues.my_ranks` and its neighbours (device Kingdom solo, the server's Online) |
| Server | `ServerState.realm_op` (admin check, the server's own state, never a device's numbers) |
| Screens | `castle_table.gd` (Castle, Estate pages), `great_tree.gd`, on `castle_menu.gd` |
| Advice | `realm_advice.gd` (the one Steward: `best_order` for the castle table, `best` for the map): a new thing to buy needs a line here so the Steward's button can pick it |
| Pace | `tools/castle_sim.gd`: run it and put the days in the design doc's Built note |

## Steps
1. Add the entry to the generator, regenerate, never hand edit the `.tres`.
2. State and its `*_problem` reason strings, then the effect in `CastleEffects` or `PassiveEffects`. Where a building perk and a passive touch the same thing they add, capped at 50 percent.
3. Hook the effect where the roll or price is made, on the device and in the server's keeper for it (Online chests are rolled by server keepers that must be handed the Kingdom's ranks and levels).
4. Server op, the page's tile (picture, pips, one number, cost as icons), the Steward's advice, Glossary, a tip if it is a first.
5. Tests: state, gates, cost, the effect, the cap, the server op; then the tests `tools/tests_for_changes.py` names.
6. Docs: the design doc's Built note, `docs/status.md`, `docs/todo.md`.

## Gotchas
- After a new `class_name`, run `godot --headless --path . --import` twice.
- A Kingdom whose only data is a new field is not saved unless `AccountStore`'s write condition knows the field.
- Do not name `KingdomDues` from `account_store.gd` or `vault_merge.gd`: cyclic reference.
- A texture drawn from `_draw` in these menus renders white; use a `TextureRect`.
- A new page on the castle table changes the page count `test_castle_table_orders` checks.
- A passive must change an odds table or a price, not add a random call that shifts later rolls.
- The art budget is nearly full: courtyard looks are drawn procedurally in the courtyard's painter, icons are glyphs.
- A stop's growth that stands behind its figure goes in its own prop at the footprint's back edge (_draw_growth_back), so the figure and table draw over it; tall roofs near another stop can overlap it (check the Marshal above the School of arms).

## The castle as one place (2026-11-14): gotchas
- A station inside the keep is a courtyard spot (`throne`, `table`, `map`, `roll`, `tree` in `CourtyardLayout.great_hall()`), never a scene; the hall's doors are shut below level 10.
- A fighter's body radius is 24, so every gap (doors, stairs, between buildings) must be wider than 50 px or the flood fill in `test_courtyard` fails.
- A building must stand clear of the towers between it and the camera, or the tower hides it.
- See the open hall with `tools/courtyard_shots.gd level=30` (the default is level 5).
- A new worktree: copy `.godot` from the main checkout instead of re-importing; a quick parse check is `godot --check-only --script <file>`.

## The courtyard's quarters (2026-12-04)
The courtyard is six quarters around a square ([castle.md](../../../docs/design/castle.md#the-courtyard-in-quarters-built-2026-12-04-positions-proposed)): put a new stop in the quarter of its job, with its rect inside that quarter's rect in `CourtyardLayout.quarters`, its spawn inside the spot's area and 24 px clear of walls, and no solid building touching another (`tests/test_courtyard.gd` checks all of it). The hearth and the feast table are in the Work yards, not the great hall.

## The shared castle (2026-12-07)
State a member adds to should be visible in the courtyard, with the member's name: see `create-trade`, section "The shared castle" (`next/src/modes/castle_signs.ts`), and [shared-castle.md](../../../docs/design/shared-castle.md). A thing worth a trophy or a board line is a deed: `KingdomState.note_deed` (kinds in `DEED_KINDS`), told to the Online Kingdom with `realm_deed`.
