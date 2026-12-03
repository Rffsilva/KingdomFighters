# The Kingdom's own progression

Built 2026-11-11 (Ricardo: everything that grows besides a character belongs to the Kingdom; he picked "Kingdom foundation first", with the defaults that everyone hires soldiers and the Armory stays personal; since 2026-12-03 every member builds too, see below). Every number is **Proposed**. Design page: https://claude.ai/artifact/3jtLhDQKPYrY9KFkR1q4H8

## What is built
- **Renown.** A fighter below level 30 also gives the Kingdom Renown equal to `renown_share_percent` (**Proposed** 10) of the XP it earns, without losing any XP (2026-12-03: a new friend adds from level 1; a level 5 fighter earning 1000 XP reports 100 Renown). XP a character earns at level 30 is no longer lost: all of it (`xp_renown_percent`, 100) becomes Renown. A field boss gives 1500, a god 6000. The character holds it as `renown_owed` and the courtyard pays it in when the character arrives ("+N Renown for your Kingdom." or the level up line). A failed Online payment keeps the debt for the next arrival.
- **Kingdom level.** 1 to 30; leaving level L costs 27000 x L Renown. Shown in the courtyard as a crown emblem and a number at the right end of the XP bar, and on the Bank's Treasury page with a bar.
- **Level reward.** Each level pays every member one jewel, a pick of two kinds (`reward_choices`, drawn by level from `reward_kinds`), taken at the Treasury page. A member who joins later still has every unclaimed level waiting, one after the other.
- **Treasury.** Members give gold from their purse (100, 1000, 10000). It never goes back to a purse and nothing spends it yet. The page says what it is for.
- **Ledger.** The last 40 lines: who, gift, spend or income, amount, what, when.
- **Solo and Online are the same rules.** Solo: saved in the device's account (`AccountChest.realm`, key `realm`). Online Kingdom: kept by the server per Kingdom code, shared by every member, and gone with the Kingdom.
- **Who may do what (2026-12-03, Proposed rule).** Every member gives, hires, orders a castle building or an estate outbuilding, swaps goods at the Market and buys a Great Tree passive. Only admins call off an order, clear an estate plot, take tree points back or use Recommended, and manage membership. A solo Kingdom's member is its admin.
- **The Kingdom never gives a fighter power.** Its perks are conveniences (prices, goods, time, slots, rolls); Barracks, Walls and the Watchtower strengthen the army in Battles only, never a fighter.
- Nothing here is needed to reach level 30 and no quest waits on it.

## Where it lives
| What | Where |
|---|---|
| Every number | `KingdomConfig`, `data/kingdom/kingdom_config.tres` |
| Treasury, Renown, ledger, claims (integer math) | `scripts/sim/kingdom_state.gd` (`KingdomState`) |
| XP past the highest level | `XpRules.spill`, `CharacterSheet.gain_xp`, `renown_owed`, `earn_renown` (not sent in `to_code`) |
| Field boss and god Renown | `world.gd` `_boss_beaten` |
| Paying on arrival | `KingdomDues` (`pay_local`, `pay_remote`, `line`), `courtyard.gd` `_pay_kingdom_dues` |
| The level chip | `XpBar.show_kingdom`, `courtyard.gd` `kingdom_level` |
| Device save | `AccountChest.realm`, `AccountStore` |
| Server | `ServerState.realm`, `realm_op`: `realm_get`, `realm_give` (`no_gold`), `realm_renown` (cap `report_cap`), `realm_claim` (`no_reward`); file `realm_<code>` |
| The page | `kingdom_bank.gd`, tab **Treasury** (`TREASURY_TAB`, `give`, `claim`, `ledger_line`) |
| Text | Glossary, part "The Kingdom" (numbers read from `KingdomConfig`) |
| Tests and shots | `tests/test_kingdom.gd`; `tools/icon_shots.gd -- kingdom_bank out.png tab=1`, `tools/courtyard_shots.gd -- at=x,y out.png kingdom=<renown>` |

## Not built
A Kingdom Armory and anything listed in [todo.md](../todo.md). Soldiers and hiring, the castle and its buildings, the Deep and Battles are built (see [castle.md](castle.md), [battles.md](battles.md)).
