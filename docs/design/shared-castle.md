# The shared castle

**Asked 2026-12-07** (Ricardo: "Do the 5 things you suggested", item 4: make the Kingdom visibly shared). **Built 2026-12-07 in the new client (`next/`) and both servers; every number and every choice below is Proposed.** The Godot client does not draw the signs (it is being retired).

The pitch is a Kingdom you build with friends. Until now a friend's work only moved numbers in a menu. Now the courtyard itself changes, where everyone walks, and it says who did it. That is the reason to come back together.

## The rule
The castle shows the Kingdom's state. Nothing here is a new system to learn, nothing gives power, and nothing needs a setting: a sign appears when its state exists and grows in at most four steps. Standing by a sign writes one line at the bottom of the screen: what it is, how much, and who last added to it.

## What the castle shows

| Work | What changes in the courtyard | Read from |
|---|---|---|
| Field hand | A grain store, a timber stack and cut stone beside the three yards, fuller the more the Kingdom holds | goods against storage |
| Angler | Fish on a drying rack by the pond, more the fresher the last catch (1 hour, 6 hours, 1 day, 3 days) | the ledger's last line at the pond |
| Cook | The long table laid with the feast that waits, with the cook's name | `feasts` |
| Merchant | Crates and cloth at the stall: one step per market town held, one more while someone traded in the last 3 days | realm map, ledger |
| Armourer | Shields and spears on a rack by the bench, one step per waiting siege kit | `siege_kits` |
| Smith | Bars of tempered steel on a table by the forge | `tempered` |
| Builder and the crew | Dressed stone, beams and the plan on an easel while an order runs, with its name and time left | `orders` |
| Fighting, bosses | Up to six trophies round the square: the boss's skull (horns for a beast), a god's golden mark, a dark crystal for a Depth, each with its name and the member who brought it | `deeds` |
| Sieges and land | A banner on the gate road for every land the Kingdom holds ground in, in the land's color, taller the more it holds; tents and spears by the barracks for the army | realm map, `army` |
| Everything | Two Kingdom standards at the keep's steps with the Kingdom's level | Renown |
| Everyone | **The deeds board** on the square: Interact opens the newest deeds, work, gifts and orders with names, and this week's contributions by member | `deeds`, ledger, the week's tally |
| Friends at work | A member on a timed shift, or seen at a yard in the last 3 minutes, stands at that yard with their name over their head | `work` |

## Deeds (new state)
`KingdomState.deeds` is a short list the Kingdom remembers (`KingdomConfig.deed_lines`, 40): `{who, kind, what, at, times}`. Kinds: `boss`, `god`, `deep`, `land`, `siege`. The same deed done again is one line that moves to the end under the newest name with its count raised. A won siege and a land taken write theirs inside the rules; a boss, a god and a Depth are written by the game when the chest is opened. Old saves have none.

Server op, any member: `realm_deed` (`kind`, `what`). The name is the account's, never the client's. Both servers have it (the Node server `next/server`, the Godot server `scripts/server/server_state.gd`).

## Which Kingdom the castle shows
- **Signed in to Online in this browser**: the courtyard (`kingdom.html`) shows the Online Kingdom, the last one entered (key `kf.next.kingdom.code`, written by the Online page), read from the server every 30 seconds. Yard work done in the courtyard is also told to it (`realm_work`), and so are deeds (`realm_deed`), so friends see them. The game still pays the player on the device as before (local first).
- **Not signed in**: the device's own Kingdom shows, so a solo player's castle fills the same way.

## Where it lives
- `next/src/modes/castle_signs.ts`: pure. A Kingdom state in, signs, workers, board lines and the week out. Positions in `SIGN_AT`.
- `next/src/client/sign_art.ts`: every sign drawn in code in the yards' style; `signs_view.ts` turns signs into props and figures.
- `next/src/modes/shared_kingdom.ts`: the feed to the Online Kingdom and `reportDeed`. `deeds_screen.ts`: the board's page.
- `next/src/modes/kingdom_mode.ts` refreshes the signs every 2 seconds and only redraws when what they show changed.
- Tests: `next/test/online/shared_castle.test.ts` (two members through the Node server), `tests/test_kingdom.gd` (deeds, the op). Shots: `node tools/shared_castle_shots.mjs <dir>` in `next/`.

## Not built
See [todo.md](../todo.md), section "The shared castle".
