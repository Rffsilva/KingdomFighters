# Trades: helping the Kingdom beyond fighting (decided 2026-12-03, steps 1 to 3 built 2026-12-03 and 2026-12-04, numbers Proposed)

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
| **Field hand** | The threshing floor, woodyard and stoneyard inside the walls, where the estate's carts unload | Reap, chop or break a node; a second press at the right moment is a clean cut and pays more | Food, Timber or Stone into the stores, more with the building's level; the Storehouse is the only limit | `KingdomState.goods`, building levels, the cart rule |
| **Builder** | The site of the running order | Hammer in a simple rhythm | Time off the running order, as a chest does | `KingdomState.orders`, the chest speed-up (`add_cart`, `speed_up`) |
| **Cook** (step 2) | A kitchen hearth before the Cookhouse in the Work yards (in the great hall until 2026-12-04) | Turn Food into a feast on the hall table; friends eat before going out | One pay perk for the whole party for one run: gold, XP, goods in carts or Renown (Proposed +10%, pick one). A higher level opens more dishes, not stronger ones | Food, `PassiveEffects`-style pay perks |

Second wave (all four built 2026-12-04): **Angler** (fish from the castle pier, Food without a Farm), **Smith** (built as tempered steel for a free Recut, never new gear or power), **Armourer** (Timber and Stone into arrows and siege gear for one siege, Battles only), **Merchant** (carts between held market towns on the realm map).

**Proposed pace** (to check with `tools/castle_sim.gd` and the pacing sim): ten minutes of field work is about one dungeon chest's cart, ten minutes of hammering about one chest's time off an order, an hour of any trade about an hour of level 30 fighting in Renown. The timer fallback pays a tenth of that for up to 8 hours.

## Together, and credit
- **Work parties**: the per-friend bonus above; in an Online Kingdom members already see each other in the one courtyard.
- **Fighters and workers in one evening**: the feast makes the fighters' run pay more, the fighters' carts feed the builders.
- **"This week" at the throne**: one row per member with pictures for Renown from fights, goods gathered, time built and feasts cooked; the ledger gains a work line.

## Architecture notes (for the build)
Work rules are integer rules beside `KingdomState`, never in the combat sim; the courtyard's own sim walks the worker to the spot. The server settles work by the clock like production (a rate cap per member, no held connection). Trade levels are saved with the account. The Farm, Lumber camp and Quarry are only castle table pieces today, so their work spots are new courtyard places outside the walls.

## Step 1 built (2026-12-03, numbers Proposed, nothing seen by Ricardo yet)
- **Yards** (courtyard spots from level 1, inside the walls because the land outside is not walkable): `work_farm` the threshing floor and `work_lumber` the woodyard in the Work yards quarter, north-west (all four yards and the Cookhouse stand together since 2026-12-04; the bailey positions that follow are the old ones), `work_quarry` the stoneyard and `work_build` the scaffold in the west lower bailey; painted by `courtyard_yards.gd`.
- **Working** (`work_mode.gd`): Interact starts, a stroke every 2 s with a closing ring, a second press inside the last 500 ms is a clean stroke (150%); moving or Dodge stops. The plate shows the pay per minute, the trade's level bar, friends as heads, and the running order at the scaffold.
- **Trades**: `field_hand` (the three yards) and `builder`, level 1 to 20, 1 XP a stroke, level L at 150 x L x (L-1) / 2 XP (level 20 after about 16 hours), +5% a level, kept in `AccountChest.trades` and the server's vault.
- **Pay** (`TradeConfig`, `data/kingdom/trade_config.tres`, `tools/gen_trade_config.py`): 300 strokes (10 minutes) of field work pay one depth 2 dungeon cart of the yard's good at the building's level (level 0 pays as 1); a hammer stroke takes 4 s off the running order; work pays Renown at 200000 an hour (a guess from the Deep's Depth 1, 47628 a clear, about five clears an hour); +20% per other member who reported work at the yard in the last 60 s (Online).
- **Timer shift** ("leave a hand", the courtyard's button, Unique at a yard): one per member, up to 8 hours, 10% of the hands-on rate, paid when the member next arrives.
- **Credit**: ledger kind `work` per session; the throne's second tab **This week** (Renown from fights, goods gathered, time built, per member).
- **Open from level 1**: the great hall's doors (`CourtyardLayout.OPEN_LEVEL` 1); the Marshal stays level 10.
- **Server**: `realm_work` (at most 1 stroke a second, 120 s a report), `realm_shift`. `TradeDesk` is the one interface the game side uses.
- **Not built**: other players' work pose over the wire; the Glossary part "Trades" has no numbers yet; the second wave.
- Tests: `test_trades`, `test_trades_server`, `test_trade_desk`, `test_work_mode`. Skill `create-trade`.

## Step 2 built: the Cook (2026-12-03, Ricardo "Ok go on please", numbers Proposed, spec project files `specs/trades-step-2-cook.md`)
- **The hearth** (spot `hearth` before the Cookhouse in the Work yards, `courtyard_hearth.gd`): WorkMode with a stir; each stroke takes Food from the stores and fills the pot. A pot is 60 strokes (2 minutes) and costs what about 4 minutes of Farm work gathers (3 Food at Farm level 0 or 1). No Food or a full table stops it, each with its own picture. Special 1 (Q, or a tap) picks the dish.
- **Dishes** (one per pot, opened by Cook level, never stronger): Stew L1 chest gold +10%, Pie L5 goods in carts +10%, Roast L10 run XP +10%, Honey cake L15 run Renown +10%.
- **Feasts**: a full pot is a feast of 4 servings on the long table (spot `feast`), at most 3 waiting, never spoiling. Interact eats one: the member is **fed** with that dish (`KingdomState.fed`), shown as a mark on the XP bar, used up by the next run's pay (solo when the courtyard pays the run, Online at the end chest).
- **Where it pays** (`FeastEffects`, beside the passive tree's perks): chest gold and carts in dungeons, Survivor and the Open World; XP in dungeons, Survivor, the Open World and sieges; Renown from XP past 30 and from field bosses and gods. Not wired: siege gold paid by the server.
- Trade `cook` (family level, the step 1 rules), timer shift at the hearth (10%, spends Food), "This week" gains Feasts, server ops `realm_work` with `dish` and `realm_eat`, tip `first_feast`. Test `test_cook`.

## Step 3 built: Angler, Merchant, Armourer (2026-12-04, Ricardo "Add the 3 suggestions", numbers Proposed, spec project files `specs/trades-step-3.md`)
- **Angler** (`angler`, yard `work_pond`, a fish pond in the Work yards): Food at the level 1 Farm's rate whatever the Farm's level (6 Food per 10 minutes).
- **Merchant** (`merchant`, yard `work_stall`, a stall in the Market quarter): treasury gold, 600 an hour plus 600 for each held market town (a capital counts as 2), and Renown at the work rate.
- **Armourer** (`armourer`, yard `work_bench`, Work yards): 300 strokes and 4 Timber and 3 Stone make a siege kit (`KingdomState.siege_kits`, at most 3). The next siege uses every waiting kit: +10% gate strength each in a defence or raid defence, +10% archer damage each in any siege. Army only; read by every siege path (solo, Online, the server's party sieges, attacks and raid defences). A kit mark on the Marshal's page and a line in the siege's feed.
- All three: family levels, timer shift, party bonus, "This week" gains gold and kits columns, tips, Glossary. Test `test_trades_step3`.

## Step 4 built: the Smith (2026-12-04, Ricardo "finish all that is ongoing", numbers Proposed, spec project files `specs/trades-step-4-smith.md`)
- **Smith** (`smith`, yard `work_forge`, a forge in the Work yards south of the Stoneyard): 300 strokes and 4 Timber and 3 Stone make one **tempered steel** (`KingdomState` steel, at most 5, filled like the Armourer's bench).
- Steel is spent at the Celestial Blacksmith: one steel pays a **Recut** (change a piece's cut) instead of gold. Never new gear, never more power; uniques are refused and keep the steel. Online the server answers `realm_temper_use` first; a refused answer shows "No tempered steel left" and the gold button comes back (no silent gold).
- Family level, timer shift (spends goods too), party bonus, "This week" Steel column, tip `first_forge`, Glossary line. Test `test_smith`.
- Also fixed: the Cook's gold dish now pays on the server's siege spoils too.

## Left out on purpose
New materials or currencies; energy meters and daily limits; anything that raises damage, Health or defence; timed missions for sworn fighters; trading between Kingdoms (needs the global realm); Kingdom wars (parked).
