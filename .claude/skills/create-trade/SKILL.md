---
name: create-trade
description: Add or change a Trade (a hands-on non-combat job in the castle such as Field hand, Builder, Cook, Angler, Merchant, Armourer, Smith) - its yard, numbers, pay rule, timer shift, server op, work mode look, tests and docs. Use whenever a work yard, a trade, its pay or the "This week" page gains or changes an entry.
---

# Create or change a Trade

Design: [docs/design/trades.md](../../../docs/design/trades.md) (Ricardo's decisions of 2026-12-03 are law). Use with `add-anything`, `create-castle-building` (the Kingdom's rules) and `create-ui`.

## Rules that never bend
- A trade pays the Kingdom (goods, order time, Renown), never a private stash, never a new currency, never a number of the combat sim.
- Hands-on work pays best; the timer shift is a small share (`shift_percent`). Open from level 1. Nobody has to work.
- A trade level is the family's (`AccountChest.trades`, the vault Online), 1 to 20 by use, the same step every level.

## Where each thing lives
| What | Where |
|---|---|
| Numbers | `tools/gen_trade_config.py` -> `data/kingdom/trade_config.tres` (`TradeConfig`); never hand edit the `.tres` |
| Rules, integer math, `at` passed in | `KingdomState`: `work_stroke`, `shift_start`, `shift_settle`, `shift_of`, `tally` |
| Server | `ServerState.realm_op`: `realm_work` (clamped by the clock), `realm_shift`; trade XP in the account's vault |
| The one interface the game uses | `scripts/game/trade_desk.gd` (`TradeDesk`: device solo, server Online) |
| The yard | a spot in `CourtyardLayout.spots()` (`work_*`, painted by `courtyard_yards.gd`, inside the walls, all in the **Work yards** quarter (north-west) since 2026-12-04; the Cook's `hearth` and `feast` stand before the Cookhouse there, `courtyard_hearth.gd`; a new yard's rect must lie inside the quarter's rect in `CourtyardLayout.quarters`) |
| An army perk (siege kits) | `KingdomState.siege_kits`, read where each siege builds its gate and archers (solo, Online, the server's `attack_kit` and outpost kit) |
| A pay perk (feasts) | `FeastEffects`, added to the same perks sums as `PassiveEffects` at every mode's pay point, device and server keepers |
| Working | `scripts/game/work_mode.gd`, driven by `courtyard.gd`; the shift button is the courtyard's |
| Credit | ledger kind `work`, the throne's "This week" tab (`throne_menu.gd`, `TradeDesk.week()`) |
| Teaching | tip `first_work`, Glossary part "Trades" (it needs an icon and a group in `glossary_view.gd`) |
| Tests | `test_trades_step3`, `test_trades`, `test_trades_server`, `test_trade_desk`, `test_work_mode`, `test_cook`, `test_courtyard` (its spot id list) |

## Steps
1. Numbers in the generator, regenerate. Set pay from a target ("ten minutes of work is one chest's cart"), not by feel.
2. The rule in `KingdomState`, then the server op, then `TradeDesk`. The game side never reads the state itself.
3. The yard spot (every gap over 50 px, `test_courtyard`'s flood fill), its look, the work mode's picture.
4. Tests, then the ones `tools/tests_for_changes.py` names. One contact sheet with `tools/courtyard_shots.gd`.
5. Docs: the design doc's Built note, `docs/status.md`, `docs/todo.md`.

## Gotchas
- Compute pay in millionths and divide last, or per-stroke rounding loses goods; show pay per minute, a per-stroke number is often 0.
- An attack input lunges the courtyard fighter: the courtyard pins the worker to the spot where the work began.
- Other players' work pose is not sent over the wire; the friend bonus counts members who reported work at the yard in the last minute.
- `TradeDesk.shift().waiting` is seconds worked so far, not a pay amount.
- A new spot must not overlap another spot's area once each is grown by half of `reach`.
- `TradeDesk.has_yard` includes the hearth while `yards()` lists only the four outdoor yards.
- Tests share `user://` when run side by side: a test that saves an account sets its own `account_path`.
- Yards sit in the Work yards quarter (`CourtyardLayout.quarters`, grow its rect if needed) unless the job belongs to another quarter (the Merchant's stall is in the Market). Keep a spot clear of tall rooftops in front of it.
- `data/kingdom/courtyard.tres` holds no layout values: a rect change is only in `courtyard_layout.gd`.
- A trade that makes a held good (the Armourer's kits, the Smith's steel) copies the bench pattern: a fill counter (`forge_fill`), a cap in TradeConfig, strokes stop with a picture on no goods or a full rack, and the shift spends goods too. Spending it Online asks the server first (`realm_temper_use`) and never falls back to gold silently.
- `AccountStore` saves `realm` only when `work` is non-empty: tests seed held goods through real strokes, not by setting the field.

## The shared castle (2026-12-07)
A trade's work must show in the courtyard of the new client where every member sees it ([shared-castle.md](../../../docs/design/shared-castle.md)): give a new yard a sign in `next/src/modes/castle_signs.ts` (state in, `Sign` out, a spot in `SIGN_AT`), its drawing in `next/src/client/sign_art.ts`, a line in the design doc's table, and a check in `next/test/online/shared_castle.test.ts`. Gotchas: the ledger writes a yard by `TradeConfig.name_of` ("The woodyard"), not the spot's name; a sign stands off the yard's own rect and off where workers stand (left under the yard); look with `node tools/shared_castle_shots.mjs <dir>`.
