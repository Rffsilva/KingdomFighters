# Trades: helping the Kingdom beyond fighting (decided 2026-12-03, not built, numbers Proposed)

Ricardo's pitch (2026-12-02): an online Kingdom you build with your friends, where people contribute in different ways. Until now every real contribution passed through combat: goods grow by the clock or come home in carts from chests, and a friend who does not fight can only press menu buttons. **Trades** are short, hands-on jobs inside the castle, in the spirit of classic WoW professions, that pay into what the Kingdom already has. Proposal page: https://claude.ai/artifact/UCTL4Lw5Nean5JvXCrEE5R

It stands on [the castle](castle.md) (goods, buildings, the Storehouse), [castle management](castle-management.md) (the order queue, the Great Tree's pay perks) and [the Kingdom](kingdom.md) (Renown, the ledger).

## Decided by Ricardo (2026-12-03, six cards)
1. **Hands-on, with a timer fallback.** A trade is worked by walking to its spot and pressing Interact with a little timing. A menu order does a slower version while the member is away; working by hand pays best.
2. **Build order**: the frame, Field hand and Builder first; Cook second; then one trade from the second wave.
3. **Work earns Renown** at about the rate of an hour of level 30 fighting.
4. **A trade level is the family's** (the account's), not one fighter's.
5. **Feasts give better pay only**, never power.
6. **Open from level 1**: the work spots and the great hall (closed below level 10 until now) open right after the tutorial.

## Rules every trade follows
- **One verb, one place**: a courtyard spot, Interact, the same on gamepad, keyboard and touch; three minutes on a phone is a useful session.
- **It pays the Kingdom**: goods to the stores, time off the order queue, Renown. No new currency or material.
- **Grows by use**, level 1 to 20, like a Skill; every level adds the same step (Proposed +5% to what the work pays). No diminishing returns.
- **Never power**: the Great Tree's rule. Nothing a trade makes changes a number in the combat sim.
- **Better together at any number**: each friend working the same spot adds the same bonus for everyone there (Proposed +20% each).
- **Nobody has to**: passive production and carts stay as they are. Zero configuration holds.

## The trades
| Trade | Where | What you do | What it pays | Built on |
|---|---|---|---|---|
| **Field hand** | The Farm, Lumber camp and Quarry, new courtyard spots on the land outside the walls | Reap, chop or break a node; a second press at the right moment is a clean cut and pays more | Food, Timber or Stone into the stores, more with the building's level; the Storehouse is the only limit | `KingdomState.goods`, building levels, the cart rule |
| **Builder** | The site of the running order | Hammer in a simple rhythm | Time off the running order, as a chest does | `KingdomState.orders`, the chest speed-up (`add_cart`, `speed_up`) |
| **Cook** (step 2) | A kitchen hearth in the great hall | Turn Food into a feast on the hall table; friends eat before going out | One pay perk for the whole party for one run: gold, XP, goods in carts or Renown (Proposed +10%, pick one). A higher level opens more dishes, not stronger ones | Food, `PassiveEffects`-style pay perks |

Second wave, to pick from: **Angler** (fish from the castle pier, Food without a Farm), **Smith** (crafting gear on top of attributes: waits for Ricardo's own crafting design), **Armourer** (Timber and Stone into arrows and siege gear for one siege, Battles only), **Merchant** (carts between held market towns on the realm map).

**Proposed pace** (to check with `tools/castle_sim.gd` and the pacing sim): ten minutes of field work is about one dungeon chest's cart, ten minutes of hammering about one chest's time off an order, an hour of any trade about an hour of level 30 fighting in Renown. The timer fallback pays a share of that (Proposed half).

## Together, and credit
- **Work parties**: the per-friend bonus above; in an Online Kingdom members already see each other in the one courtyard.
- **Fighters and workers in one evening**: the feast makes the fighters' run pay more, the fighters' carts feed the builders.
- **"This week" at the throne**: one row per member with pictures for Renown from fights, goods gathered, time built and feasts cooked; the ledger gains a work line.

## Architecture notes (for the build)
Work rules are integer rules beside `KingdomState`, never in the combat sim; the courtyard's own sim walks the worker to the spot. The server settles work by the clock like production (a rate cap per member, no held connection). Trade levels are saved with the account. The Farm, Lumber camp and Quarry are only castle table pieces today, so their work spots are new courtyard places outside the walls.

## Left out on purpose
New materials or currencies; energy meters and daily limits; anything that raises damage, Health or defence; timed missions for sworn fighters; trading between Kingdoms (needs the global realm); Kingdom wars (parked).
