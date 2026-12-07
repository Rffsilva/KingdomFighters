class_name ServerState
extends RefCounted
## The game server's accounts, Kingdoms and invite links, and what players can
## ask of them (docs/design/server.md, phase 2). `handle` takes one request, a
## dictionary with an "op" (and a sign-in "token" for everything but logging
## in), and calls `reply` with a dictionary: {"ok": true, ...} or
## {"ok": false, "error": code}. Every change is saved at once through the
## SaveStore. Accounts are an email address and a password; a new account
## needs an invite link (`register`).
##
## The first account is made through a one-time invite link the server prints
## in its log when it starts with no accounts ("bootstrap invite").

## A Kingdom's member was removed (kicked, left) or the Kingdom deleted
## (account_id 0): the gateway drops them from the live room.
signal membership_ended(kingdom: String, account_id: int)
## An account was disabled.
signal account_disabled(account_id: int)

const BANK_CONFIG: ChestConfig = preload("res://data/loot/chest_config.tres")
const KINGDOM_CONFIG: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const BATTLE_CONFIG: BattleConfig = preload("res://data/battles/battle_config.tres")
const REALM_CONFIG: RealmConfig = preload("res://data/kingdom/realm_config.tres")
const CASTLE_CONFIG: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const TRADE_CONFIG: TradeConfig = preload("res://data/kingdom/trade_config.tres")

## The kinds of solo run an account keeps in progress (RunSync).
const RUN_KINDS := ["dungeon", "survivor"]
var rules: ServerRules
var accounts: AccountBook
var kingdoms: KingdomBook
var store: SaveStore
## Whether an account is in a Kingdom's room right now: (account_id, kingdom).
var is_online: Callable = func(_account: int, _kingdom: String) -> bool: return false
## Sends the password reset codes; no mail by default.
var mailer: Mailer = Mailer.new()
## Vaults read so far, by account id.
var _vaults := {}
## Kingdom banks read so far, by Kingdom code.
var _banks := {}
## Kingdoms' own things (KingdomState: treasury, ledger, Renown) read so far, by Kingdom code.
var _realms := {}
## Wrong passwords so far, by email: {count, until}.
var _failures := {}
## Wrong passwords so far, by network address: {count, until}.
var _address_failures := {}
## Reset codes sent, by email: {code: a Passwords record, until, sent}.
var _resets := {}


func _init(save_store: SaveStore, server_rules: ServerRules = null) -> void:
	store = save_store
	rules = server_rules if server_rules else ServerRules.new()
	accounts = AccountBook.new()
	kingdoms = KingdomBook.new(rules)
	accounts.load_dict(store.read("accounts"))
	kingdoms.load_dict(store.read("kingdoms"))


## The one-time link that creates the first account, or "" when accounts exist.
func ensure_bootstrap() -> String:
	if not accounts.is_empty():
		return ""
	for inv in kingdoms.invites.values():
		if inv.kingdom == "" and inv.by == 0 and inv.uses > 0 and inv.expires >= kingdoms.clock.call():
			return inv.token
	var made := kingdoms.make_invite("", 0)
	_save()
	return made.token


## The account's vault (see AccountVault), read once and kept.
func _vault(account_id: int) -> Dictionary:
	if not _vaults.has(account_id):
		var saved := store.read("vault_%d" % account_id)
		_vaults[account_id] = saved if saved.has("rev") else AccountVault.empty()
		AccountVault.reset_old_characters(_vaults[account_id])
		AccountVault.tuck_spares(_vaults[account_id])
	return _vaults[account_id]


## The character in `slot` of the account's vault, or null: what a dungeon
## run is built from, never what a client says it has.
func character_of(account_id: int, slot: int) -> CharacterSheet:
	var slots: Array = _vault(account_id).roster.get("slots", [])
	if slot < 0 or slot >= slots.size() or not slots[slot] is Dictionary:
		return null
	return CharacterSheet.from_dict(slots[slot])


## Changes the account's vault on the server's own say (a dungeon's rewards):
## `change` gets the vault's documents and returns what it likes; the new
## revision is saved, and a device that is behind takes it.
func grant(account_id: int, change: Callable) -> Variant:
	if not accounts.accounts.has(account_id):
		return null
	var current := _vault(account_id)
	store.write("vault_%d_before" % account_id, {"rev": current.rev, "roster": current.roster, "chest": current.chest})
	var answer: Variant = change.call(current)
	current.rev = int(current.rev) + 1
	store.write("vault_%d" % account_id, current)
	return answer


## A Kingdom's bank (docs/design/loot-drops.md, the Kingdom Bank): {"pieces":
## [...]}, the same piece dictionaries as the account chest's, read once and
## kept. Every member of the Kingdom can put in and take out, and the server
## is the only one who moves a piece, so two members can't take the same one.
func bank(code: String) -> Dictionary:
	if not _banks.has(code):
		var saved := store.read("bank_%s" % code)
		_banks[code] = saved if saved.get("pieces") is Array else {"pieces": []}
	return _banks[code]


## A Kingdom's own things besides its bank (docs/design/kingdom.md): the treasury with its ledger and Renown,
## read once and kept. Every member adds to them; the server is the only one who changes them.
func realm(code: String) -> KingdomState:
	if not _realms.has(code):
		_realms[code] = KingdomState.from_dict(store.read("realm_%s" % code))
	return _realms[code]


## The sieges begun and not yet reported, by "kingdom|member": {threat, at}. A result is paid only for a siege the
## server saw begin, at the threat it began at, and not sooner than BattleConfig.min_real_seconds after (kept in
## memory: a restart voids them, the member begins again).
var _sieges := {}
## The last work report of each member, by "kingdom|account": {yard, at} (kept in memory: the clamp and the work party).
var _work_seen := {}


func _save_realm(code: String) -> void:
	store.write("realm_%s" % code, realm(code).to_dict())


## The Kingdom's Great Tree Eager pupil in tenths of a percent more XP (0 for no Kingdom): read from the server's own state.
## With `account_id` it adds the Roast the member is fed with (Trades step 2).
func xp_tenths(code: String, account_id := 0) -> int:
	return PassiveEffects.xp_tenths(ranks_of(code, account_id)) if code != "" else 0


## The percent more Renown the member's Honey cake gives the run now paid (0 for none).
func renown_percent(code: String, account_id: int) -> int:
	return FeastEffects.percent(ranks_of(code, account_id), "renown") if code != "" else 0


## The Kingdom's tree ranks plus the dish `account_id` is fed with (key "_fed", read by FeastEffects), for the pay of a run.
func ranks_of(code: String, account_id: int) -> Dictionary:
	if code == "":
		return {}
	var state := realm(code)
	var ranks := state.tree_ranks()
	var dish := state.fed_of(str(account_id))
	if dish != &"":
		ranks[FeastEffects.KEY] = str(dish)
	return ranks


## A member's next run was paid: the dish they were fed with is used up. Returns it (&"" when none).
func use_fed(code: String, account_id: int) -> StringName:
	if code == "":
		return &""
	var dish := realm(code).use_fed(str(account_id))
	if dish != &"":
		_save_realm(code)
	return dish


func _realm_view(code: String, account_id: int) -> Dictionary:
	return {"ok": true, "realm": realm(code).to_dict(), "member": str(account_id), "admin": kingdoms.is_admin(code, account_id),
		"name": str(kingdoms.kingdoms.get(code, {}).get("name", "")), "trades": AccountStore.clean_trades(_vault(account_id).chest.get("trades", {}))}


## A member's request on the Kingdom's own things: "realm_get" reads them; "realm_give" moves `amount` gold from
## the member's purse (the vault's chest) to the treasury; "realm_renown" hands in the Renown a character earned;
## The passive tree (docs/design/castle-management.md, section 5): "realm_tree_buy" (`passive`; errors unknown, max, locked,
## points), the Kingdom's one tree: any member buys a passive; "realm_tree_refund" and "realm_tree_recommend" are admins only (not_admin); every member's rolls read its ranks.
## "realm_claim" takes jewel `kind` for the Kingdom level whose reward waits for this member. Answers the Kingdom's
## things, or an error: forbidden (not a member), invalid, no_gold, no_reward. The army (docs/design/battles.md):
## "realm_hire" hires `count` soldiers of `kind` with the treasury (errors unknown, full, archers, elite, gold),
## The castle (docs/design/castle.md): "realm_build" raises `building` one level (any member; cannot_build
## when the Keep, goods or gold fall short; levels from 4 up are orders for the crew: castle management, section 1),
## "realm_order_cancel" (`index`; admins), "realm_estate_build" (`plot`, `building`; any member; cannot_build), "realm_estate_clear"
## (`plot`; admins; errors empty, busy), "realm_swap" (`from`, `to`, `times`; any member; errors market, unknown, short, full), "realm_swear" / "realm_unswear" put a character `code` on the member's roll
## (errors level, limit, already, invalid), "realm_cart" brings a chest's goods home ({food, timber, stone}, clamped;
## answers "stored"; an optional `depth`, the sum of the chests' depths, takes ten minutes each off the running order, clamped); "realm_get" settles the goods up to the server's clock first.
## The shared castle (docs/design/shared-castle.md), any member: "realm_deed" (`kind` of KingdomState.DEED_KINDS, `what`) writes a deed (error invalid).
## Trades step 4, any member: "realm_temper_use" takes one tempered steel for a free Recut (error none when no steel waits).
## The realm map (docs/design/realm.md), any member: "realm_map" answers the realm settled to now ("map"), "realm_collect"
## opens every chest into the treasury ("gold"), "realm_attack" `territory` begins the Kingdom's one attack (errors from
## RealmState.can_attack: own, attacking, not_adjacent, limit) and answers the defender "kit" {race, threat, level,
## soldiers, leaders, walls, watchtower}, "realm_settle_attack" (`won`, `lost` by kind) ends it and answers "paid" (error
## no_attack); an attack open for RealmConfig.attack_timeout seconds ends as lost.
## Realm step 2, any member: "realm_upgrade" (`territory`, `track`; answers "reason": "" when done, else why not, with ok true), "realm_govern"
## (`territory`, `code`) and "realm_ungovern" (`territory`) answer "reason", "realm_defend" locks the raid in the air and
## answers "kit" (error no_raid), "realm_settle_defence" (`won`, `lost`) answers "paid" and "won" (error no_defence). Each
## settles the realm to now with the castle first and returns it.
## "realm_siege" says the member begins a siege at `threat` (locked above the open one), "realm_battle" reports it
## ended: `won` and the soldiers `lost` by kind; the pay is the config's, for the threat the siege began at, a win
## not sooner than BattleConfig.min_real_seconds (too_fast), and only after a "realm_siege" (no_siege). The answer
## carries "paid": {spoils, renown, repair, levels, lost}.
func realm_op(name: String, code: String, account: Dictionary, op: Dictionary) -> Dictionary:
	var id := int(account.id)
	if kingdoms.role_of(code, id) == "":
		return fail("forbidden")
	var state := realm(code)
	match name:
		"realm_give":
			var amount := int(op.get("amount", 0))
			if amount <= 0:
				return fail("invalid")
			if int(_vault(id).chest.get("gold", 0)) < amount:
				return fail("no_gold")
			grant(id, func(vault: Dictionary): vault.chest["gold"] = int(vault.chest.get("gold", 0)) - amount)
			state.give(str(account.name), amount, int(kingdoms.clock.call()), KINGDOM_CONFIG)
		"realm_renown":
			var amount := int(op.get("amount", 0))
			if amount <= 0:
				return fail("invalid")
			state.add_renown(amount, KINGDOM_CONFIG)
			state.tally_renown(str(id), str(account.name), mini(amount, KINGDOM_CONFIG.report_cap), int(kingdoms.clock.call()), TRADE_CONFIG)
		"realm_work":
			return _work_op(code, account, state, op)
		"realm_shift":
			return _shift_op(code, account, state, op)
		"realm_temper_use":
			# Trades step 4: the Celestial Blacksmith spends one tempered steel on a free Recut (any member).
			if not state.use_tempered():
				return fail("none")
		"realm_deed":
			# The shared castle: a member's deed (`kind`, `what`) for the castle to show; the name is the account's.
			if not state.note_deed(str(account.name), str(op.get("kind", "")), str(op.get("what", "")), int(kingdoms.clock.call()), KINGDOM_CONFIG):
				return fail("invalid")
		"realm_eat":
			# Trades step 2: one serving of the oldest feast on the long table; the member is fed with its dish.
			if state.eat(str(id)) != "":
				return fail("no_feast")
		"realm_tree_buy":
			var why := state.tree_buy(StringName(str(op.get("passive", ""))))
			if why != "":
				return fail(why)
		"realm_tree_refund":
			if not kingdoms.is_admin(code, id):
				return fail("not_admin")
			state.tree_refund()
		"realm_tree_recommend":
			if not kingdoms.is_admin(code, id):
				return fail("not_admin")
			state.tree_recommend()
		"realm_claim":
			var kind := int(op.get("kind", -1))
			if not state.claim(str(id), kind, KINGDOM_CONFIG):
				return fail("no_reward")
			grant(id, func(vault: Dictionary):
				var jewels: Array = vault.chest.get("jewels", [])
				while jewels.size() <= kind:
					jewels.append(0)
				jewels[kind] = int(jewels[kind]) + 1
				vault.chest["jewels"] = jewels)
		"realm_hire":
			var problem := state.hire(str(account.name), StringName(str(op.get("kind", ""))), int(op.get("count", 0)),
					int(kingdoms.clock.call()), KINGDOM_CONFIG, BATTLE_CONFIG, CASTLE_CONFIG, ranks_of(code, id))
			if problem != "":
				return fail(problem)
		"realm_build":
			var why := state.order_castle(str(account.name), StringName(str(op.get("building", ""))), int(kingdoms.clock.call()),
					KINGDOM_CONFIG, CASTLE_CONFIG)
			if why != "":
				return fail("cannot_build")
		"realm_order_cancel":
			if not kingdoms.is_admin(code, id):
				return fail("not_admin")
			if state.order_cancel(int(op.get("index", -1)), int(kingdoms.clock.call()), CASTLE_CONFIG) != "":
				return fail("invalid")
		"realm_estate_build":
			var why := state.estate_build(str(account.name), int(op.get("plot", -1)), StringName(str(op.get("building", ""))),
					int(kingdoms.clock.call()), KINGDOM_CONFIG, CASTLE_CONFIG)
			if why != "":
				return fail("cannot_build")
		"realm_estate_clear":
			if not kingdoms.is_admin(code, id):
				return fail("not_admin")
			var why := state.estate_clear(int(op.get("plot", -1)), int(kingdoms.clock.call()), CASTLE_CONFIG)
			if why != "":
				return fail(why)
		"realm_swap":
			var why := state.swap(StringName(str(op.get("from", ""))), StringName(str(op.get("to", ""))), int(op.get("times", 1)),
					int(kingdoms.clock.call()), CASTLE_CONFIG)
			if why != "":
				return fail(why)
		"realm_swear":
			var sheet := CharacterSheet.from_code(str(op.get("code", "")), AccountVault.rules())
			if sheet == null:
				return fail("invalid")
			if bool(op.get("refresh", false)):
				# A sworn fighter's oath renewed with its current code, in its place on the roll.
				if not state.refresh_sworn(str(id), str(op.code)):
					return fail("not_sworn")
			else:
				var oath := state.swear(str(id), str(op.code), sheet.level, CASTLE_CONFIG)
				if oath != "":
					return fail(oath)
		"realm_unswear":
			if not state.unswear(str(id), str(op.get("code", ""))):
				return fail("invalid")
		"realm_cart":
			var cart: Variant = op.get("cart", {})
			if not cart is Dictionary or cart.is_empty():
				return fail("invalid")
			var stored := state.add_cart(str(account.name), CASTLE_CONFIG.clamp_cart(cart), int(op.get("depth", 0)), int(kingdoms.clock.call()), CASTLE_CONFIG)
			_save_realm(code)
			var carted := _realm_view(code, id)
			carted["stored"] = stored
			return carted
		"realm_map":
			state.realm_settle(int(kingdoms.clock.call()), REALM_CONFIG)
			_save_realm(code)
			var mapped := _realm_view(code, id)
			mapped["map"] = state.map.to_dict()
			return mapped
		"realm_collect":
			var gold := state.realm_collect(str(account.name), int(kingdoms.clock.call()), REALM_CONFIG, KINGDOM_CONFIG)
			_save_realm(code)
			var collected := _realm_view(code, id)
			collected["gold"] = gold
			return collected
		"realm_attack":
			var land := int(op.get("territory", -1))
			var why := state.realm_begin_attack(land, int(kingdoms.clock.call()), REALM_CONFIG)
			_save_realm(code)
			if why != "":
				return fail(why)
			var solo_kit: Dictionary = REALM_CONFIG.defender_kit(land).duplicate()
			solo_kit["kits"] = state.use_kits()
			_save_realm(code)
			var attacked := _realm_view(code, id)
			attacked["kit"] = solo_kit
			attacked["territory"] = land
			return attacked
		"realm_settle_attack":
			var done := settle_attack(code, id, bool(op.get("won", false)), op.get("lost", {}))
			if not done.ok:
				return done
			var ended := _realm_view(code, id)
			ended["paid"] = done.paid
			ended["won"] = done.won
			return ended
		"realm_upgrade":
			var bought := state.realm_upgrade(int(op.get("territory", -1)), str(op.get("track", "")), str(account.name),
					int(kingdoms.clock.call()), REALM_CONFIG, KINGDOM_CONFIG, CASTLE_CONFIG)
			_save_realm(code)
			var upgraded := _realm_view(code, id)
			upgraded["reason"] = bought
			return upgraded
		"realm_govern", "realm_ungovern":
			var seat := int(op.get("territory", -1))
			var at := int(kingdoms.clock.call())
			var reason := state.realm_govern(seat, str(id), str(op.get("code", "")), at, REALM_CONFIG, CASTLE_CONFIG) \
					if name == "realm_govern" else state.realm_ungovern(seat, str(id), at, REALM_CONFIG, CASTLE_CONFIG)
			_save_realm(code)
			var governed := _realm_view(code, id)
			governed["reason"] = reason
			return governed
		"realm_defend":
			var kit := state.realm_begin_defence(int(kingdoms.clock.call()), REALM_CONFIG, CASTLE_CONFIG)
			_save_realm(code)
			if kit.is_empty():
				return fail("no_raid")
			var defending := _realm_view(code, id)
			defending["kit"] = kit
			return defending
		"realm_settle_defence":
			var fought := settle_defence(code, id, bool(op.get("won", false)), op.get("lost", {}))
			if not fought.ok:
				return fought
			var defended := _realm_view(code, id)
			defended["paid"] = fought.paid
			defended["won"] = fought.won
			return defended
		"realm_siege":
			var threat := int(op.get("threat", 0))
			if threat < 1 or threat > mini(state.siege_open, BATTLE_CONFIG.max_threat):
				return fail("locked")
			_sieges["%s|%d" % [code, id]] = {"threat": threat, "at": int(kingdoms.clock.call())}
			# The waiting siege kits are used by this siege (the player's game read them from the view it holds).
			if state.use_kits() > 0:
				_save_realm(code)
		"realm_battle":
			var key := "%s|%d" % [code, id]
			if not _sieges.has(key):
				return fail("no_siege")
			var begun: Dictionary = _sieges[key]
			var won := bool(op.get("won", false))
			if won and int(kingdoms.clock.call()) - int(begun.at) < BATTLE_CONFIG.min_real_seconds:
				return fail("too_fast")
			_sieges.erase(key)
			var paid := state.apply_battle({"won": won, "threat": begun.threat, "lost": op.get("lost", {})},
					str(account.name), int(kingdoms.clock.call()), KINGDOM_CONFIG, BATTLE_CONFIG, ranks_of(code, id))
			_save_realm(code)
			var view := _realm_view(code, id)
			view["paid"] = paid
			return view
	if name == "realm_get":
		state.settle(int(kingdoms.clock.call()), CASTLE_CONFIG)
	_save_realm(code)
	return _realm_view(code, id)


## The trade level of account `id` (from the trade XP in its vault, which only the server raises).
func trade_level(id: int, trade: StringName) -> int:
	return TRADE_CONFIG.level_of(int(AccountStore.clean_trades(_vault(id).chest.get("trades", {})).get(str(trade), 0)))


## Adds trade XP to the account's vault. Returns whether the trade's level rose.
func _add_trade_xp(id: int, trade: StringName, xp: int) -> bool:
	if xp <= 0 or trade == &"":
		return false
	var before := trade_level(id, trade)
	grant(id, func(vault: Dictionary):
		var trades: Dictionary = AccountStore.clean_trades(vault.chest.get("trades", {}))
		trades[str(trade)] = int(trades.get(str(trade), 0)) + xp
		vault.chest["trades"] = trades)
	return trade_level(id, trade) > before


## Pays the member's timer shift up to `now` (ended when `stop` or its time is up); {} with none.
func _pay_shift(account: Dictionary, state: KingdomState, now: int, stop: bool) -> Dictionary:
	var id := int(account.id)
	var shift := state.shift_of(str(id))
	if shift.is_empty():
		return {}
	var trade := TRADE_CONFIG.trade_of(StringName(str(shift.yard)))
	var paid := state.shift_settle(str(id), now, trade_level(id, trade), CASTLE_CONFIG, KINGDOM_CONFIG, TRADE_CONFIG, str(account.name), stop)
	if not paid.is_empty():
		paid["level_up"] = _add_trade_xp(id, trade, int(paid.xp))
		paid["yard"] = str(shift.yard)
	return paid


## "realm_work" (`yard`, `strokes`, `clean`): hands-on work. The strokes are clamped by the seconds since this member's last
## report (`max_strokes_per_second`, at most `max_report_seconds` of them), the work party is the other members who
## reported the same yard in the last `party_window_seconds`. Answers the view and "paid" {goods, good, seconds, renown, xp,
## strokes, level_up}, "others", "shift" (what a shift that ended paid).
func _work_op(code: String, account: Dictionary, state: KingdomState, op: Dictionary) -> Dictionary:
	var id := int(account.id)
	var yard := StringName(str(op.get("yard", "")))
	if not TRADE_CONFIG.has_yard(yard):
		return fail("invalid")
	var now := int(kingdoms.clock.call())
	var key := "%s|%d" % [code, id]
	var seen: Dictionary = _work_seen.get(key, {})
	var since := clampi(now - int(seen.get("at", now - TRADE_CONFIG.report_seconds)), 0, TRADE_CONFIG.max_report_seconds)
	var strokes := clampi(int(op.get("strokes", 0)), 0, since * TRADE_CONFIG.max_strokes_per_second)
	var others := 0
	for other in _work_seen:
		if str(other).begins_with(code + "|") and other != key and str(_work_seen[other].yard) == str(yard) \
				and now - int(_work_seen[other].at) <= TRADE_CONFIG.party_window_seconds:
			others += 1
	var shift_paid := _pay_shift(account, state, now, true)
	var trade := TRADE_CONFIG.trade_of(yard)
	var paid := {"goods": 0, "good": "", "seconds": 0, "renown": 0, "xp": 0, "strokes": 0, "level_up": false}
	if yard == TradeConfig.HEARTH and str(op.get("dish", "")) != "":
		state.pick_dish(StringName(str(op.dish)), trade_level(id, trade), str(account.name), TRADE_CONFIG)
	if strokes > 0:
		_work_seen[key] = {"yard": str(yard), "at": now}
		paid = state.work_stroke(str(id), yard, strokes, int(op.get("clean", 0)), trade_level(id, trade), others, now, CASTLE_CONFIG,
				KINGDOM_CONFIG, TRADE_CONFIG, str(account.name))
		paid["level_up"] = _add_trade_xp(id, trade, int(paid.xp))
	_save_realm(code)
	var view := _realm_view(code, id)
	view["paid"] = paid
	view["others"] = others
	view["shift"] = shift_paid
	return view


## "realm_shift" (`yard` starts a timer shift there, `stop` ends and pays it, `collect` only pays what has run so far):
## answers the view and "paid" (what was settled, {} for none) and "shift" {yard, start, ends} ({} for none).
func _shift_op(code: String, account: Dictionary, state: KingdomState, op: Dictionary) -> Dictionary:
	var id := int(account.id)
	var now := int(kingdoms.clock.call())
	var paid := {}
	if op.has("yard") and str(op.yard) != "":
		var yard := StringName(str(op.yard))
		if not TRADE_CONFIG.has_yard(yard):
			return fail("invalid")
		paid = _pay_shift(account, state, now, true)
		state.shift_start(str(id), yard, now, trade_level(id, TRADE_CONFIG.trade_of(yard)), CASTLE_CONFIG, KINGDOM_CONFIG, TRADE_CONFIG, str(account.name))
	else:
		paid = _pay_shift(account, state, now, bool(op.get("stop", false)))
	_save_realm(code)
	var view := _realm_view(code, id)
	view["paid"] = paid
	view["shift"] = state.shift_of(str(id))
	return view


## What an online siege starts from (docs/design/battles.md, Online lanes): the Kingdom's soldiers and the castle's
## effects as the Kingdom's own state has them, sent to every player's game with the start so all agree. Answers
## {"ok": true, "kit": {army, gate, bonus, archers, sworn: [codes], walls, tower}} or an error (locked: the threat is
## above the open one).
func siege_kit(code: String, threat: int) -> Dictionary:
	var state := realm(code)
	if threat < 1 or threat > mini(state.siege_open, BATTLE_CONFIG.max_threat):
		return fail("locked")
	return {"ok": true, "kit": _castle_kit(code)}


## The castle's part of a kit: the army, the gate, the soldier level bonus, wall archers, sworn fighters, Walls and
## Watchtower levels, as the Kingdom's own state has them now.
func _castle_kit(code: String) -> Dictionary:
	var state := realm(code)
	state.settle(int(kingdoms.clock.call()), CASTLE_CONFIG)
	var codes: Array = []
	var members: Array = state.sworn.keys()
	members.sort()
	for member in members:
		codes.append_array(state.sworn_of(str(member)))
	# The Armourer's waiting kits are used by the siege this kit starts (Trades step 3).
	var kits := state.use_kits()
	if kits > 0:
		_save_realm(code)
	return {"army": state.army.duplicate(), "gate": CastleEffects.gate_percent(state, CASTLE_CONFIG),
		"bonus": CastleEffects.soldier_level_bonus(state, CASTLE_CONFIG), "archers": CastleEffects.wall_archers(state, CASTLE_CONFIG),
		"sworn": codes, "walls": state.building_level(&"walls"), "tower": state.building_level(&"watchtower"), "kits": kits}


## A party's attack on `territory` begins (docs/design/realm.md, Friends in an attack): the Kingdom's one attack is
## locked (errors from RealmState.can_attack: own, attacking, not_adjacent, limit) and the kit is the castle's plus
## mode "attack" and the territory's defender. Answers {"ok": true, "kit", "threat"} or the error.
func attack_kit(code: String, territory: int) -> Dictionary:
	var state := realm(code)
	var why := state.realm_begin_attack(territory, int(kingdoms.clock.call()), REALM_CONFIG)
	_save_realm(code)
	if why != "":
		return fail(why)
	var kit := _castle_kit(code)
	kit["mode"] = "attack"
	kit["defender"] = REALM_CONFIG.defender_kit(territory)
	return {"ok": true, "kit": kit, "threat": REALM_CONFIG.threat_of(territory)}


## The party's attack ended, reported by account `account_id`: the realm's rule (realm_settle_attack: the dead leave
## the army, spoils on a win, the land taken), once; a win sooner than BattleConfig.min_real_seconds after the attack
## began counts as a loss. Answers {"ok": true, "paid", "won"} or no_attack when none is open.
func settle_attack(code: String, account_id: int, won: bool, lost: Variant) -> Dictionary:
	var state := realm(code)
	if state.map.attacking < 0:
		return fail("no_attack")
	var now := int(kingdoms.clock.call())
	var fought := won and now - state.map.attack_at >= BATTLE_CONFIG.min_real_seconds
	var who := str(accounts.accounts.get(account_id, {}).get("name", ""))
	var settled := state.realm_settle_attack(fought, lost if lost is Dictionary else {}, who, now, REALM_CONFIG, KINGDOM_CONFIG, BATTLE_CONFIG, ranks_of(code, account_id))
	_save_realm(code)
	return {"ok": true, "paid": settled, "won": fought}


## A party's defence of the raid in the air begins: the raid is locked (RealmState.begin_defence) and the kit is the
## castle's plus "outpost": {territory, threat, race, level, soldiers, fort, garrison, governor, lands_at}. Answers
## {"ok": true, "kit", "threat"} or no_raid.
func defence_kit(code: String) -> Dictionary:
	var state := realm(code)
	var outpost := state.realm_begin_defence(int(kingdoms.clock.call()), REALM_CONFIG, CASTLE_CONFIG)
	_save_realm(code)
	if outpost.is_empty():
		return fail("no_raid")
	var kit := _castle_kit(code)
	# The raid's own kit took them already (realm_begin_defence spends them into the outpost).
	kit["kits"] = int(outpost.get("kits", 0))
	kit["outpost"] = outpost
	return {"ok": true, "kit": kit, "threat": int(outpost.get("threat", 1))}


## The played defence ended, reported by account `account_id`: the realm's rule (realm_settle_defence: the dead leave
## the army, a win beats the raid and pays spoils, a loss is a lost raid), once; a win sooner than
## BattleConfig.min_real_seconds after the defence began counts as a loss. Answers {"ok": true, "paid", "won"} or
## no_defence when none is open.
func settle_defence(code: String, account_id: int, won: bool, lost: Variant) -> Dictionary:
	var state := realm(code)
	var now := int(kingdoms.clock.call())
	state.realm_settle(now, REALM_CONFIG, CASTLE_CONFIG)
	if state.map.raid.is_empty() or int(state.map.raid.begun_at) < 0:
		_save_realm(code)
		return fail("no_defence")
	var fought := won and now - int(state.map.raid.begun_at) >= BATTLE_CONFIG.min_real_seconds
	var who := str(accounts.accounts.get(account_id, {}).get("name", ""))
	var paid := state.realm_settle_defence(fought, lost if lost is Dictionary else {}, who, now, REALM_CONFIG, KINGDOM_CONFIG, BATTLE_CONFIG, CASTLE_CONFIG, ranks_of(code, account_id))
	_save_realm(code)
	if paid.is_empty():
		return fail("no_defence")
	return {"ok": true, "paid": paid, "won": fought}


## An online siege ended: the Kingdom is settled once, by the account `account_id` (the starter's, or the lowest seat
## still there) naming the party's result. The pay is the config's for the threat the siege began at; a win sooner than
## BattleConfig.min_real_seconds after `begun_at` counts as a loss (too_fast). The server does not run the sim, so it
## takes the result as told. Answers {"ok": true, "paid": {spoils, renown, repair, levels, lost}, "won"}.
func settle_siege(code: String, account_id: int, threat: int, begun_at: int, won: bool, lost: Variant) -> Dictionary:
	var state := realm(code)
	var now := int(kingdoms.clock.call())
	var counted := won and now - begun_at >= BATTLE_CONFIG.min_real_seconds
	var who := str(accounts.accounts.get(account_id, {}).get("name", ""))
	var paid := state.apply_battle({"won": counted, "threat": threat, "lost": lost}, who, now, KINGDOM_CONFIG, BATTLE_CONFIG, ranks_of(code, account_id))
	_save_realm(code)
	return {"ok": true, "paid": paid, "won": counted}


## A member puts a piece of their Armory (the vault's chest) in the bank
## (`putting`), or takes one out into their Armory. `piece` is what the client
## believes is there; it moves only if an equal piece is, so a client that is
## behind is refused ("not_found") and syncs its vault first. Answers {"ok":
## true, "pieces": the bank} or an error: forbidden (not a member), invalid,
## not_found, bank_full or armory_full.
func bank_move(code: String, account_id: int, putting: bool, piece: Variant) -> Dictionary:
	if kingdoms.role_of(code, account_id) == "":
		return fail("forbidden")
	var wanted := _clean_piece(piece)
	if wanted.is_empty():
		return fail("invalid")
	var held: Array = bank(code).pieces
	var armory: Array = _vault(account_id).chest.get("pieces", [])
	var from: Array = armory if putting else held
	var to: Array = held if putting else armory
	var at := _find_piece(from, wanted)
	if at < 0:
		return fail("not_found")
	if (to.size() >= BANK_CONFIG.kingdom_capacity + PassiveEffects.bank_slots(realm(code).tree_ranks())) if putting else not BANK_CONFIG.armory_has_room(to.size()):
		return fail("bank_full" if putting else "armory_full")
	grant(account_id, func(vault: Dictionary):
		vault.chest["pieces"] = armory
		to.append(from[at])
		from.remove_at(at))
	store.write("bank_%s" % code, bank(code))
	return {"ok": true, "pieces": held}


## A piece as the vault keeps it (what loads into a LootItem), or {}.
static func _clean_piece(piece: Variant) -> Dictionary:
	if not piece is Dictionary:
		return {}
	var loaded: Array[LootItem] = []
	AccountStore._pieces_from_array([piece], loaded)
	return AccountStore._pieces_to_array(loaded)[0] if not loaded.is_empty() else {}


static func _find_piece(list: Array, wanted: Dictionary) -> int:
	var key := JSON.stringify(wanted, "", true)
	for k in list.size():
		if list[k] is Dictionary and JSON.stringify(list[k], "", true) == key:
			return k
	return -1


## A deleted Kingdom's bank goes to its owner's Armory, even past the
## Armory's limit (nothing is lost; the Armory then takes nothing new until it
## is under it), and the bank is emptied.
func _return_bank(code: String, owner_id: int) -> void:
	var held: Array = bank(code).pieces
	if not held.is_empty():
		var pieces := held.duplicate()
		grant(owner_id, func(vault: Dictionary):
			var armory: Array = vault.chest.get("pieces", [])
			armory.append_array(pieces)
			vault.chest["pieces"] = armory)
		held.clear()
	store.write("bank_%s" % code, bank(code))
	# The Kingdom's treasury and Renown end with it.
	_realms.erase(code)
	store.write("realm_%s" % code, {})
	_banks.erase(code)


## An account is deleted for good: its sign-ins, memberships, invites, vault
## (characters and Armory) and the copy kept before it. What the Kingdoms share
## stays: pieces it put in a Kingdom's bank belong to the bank now. A Kingdom
## it owns is deleted first when `delete_owned` (its bank goes to
## `bank_heir`'s Armory), else the deletion is refused ("owns_kingdom").
func delete_account(target_id: int, delete_owned := false, bank_heir := 0) -> Dictionary:
	var account: Dictionary = accounts.accounts.get(target_id, {})
	if account.is_empty() or account.owner:
		return fail("forbidden")
	var owned := []
	for k in kingdoms.kingdoms.values():
		if k.owner == target_id:
			owned.append(k.code)
	if not owned.is_empty() and not delete_owned:
		return fail("owns_kingdom")
	for code in owned:
		kingdoms.delete(code, target_id)
		_return_bank(code, bank_heir)
		membership_ended.emit(code, 0)
	var left := kingdoms.remove_account(target_id)
	accounts.remove(target_id)
	_vaults.erase(target_id)
	store.remove("vault_%d" % target_id)
	store.remove("vault_%d_before" % target_id)
	_failures.erase(account.email)
	_resets.erase(account.email)
	account_disabled.emit(target_id)
	for code in left:
		membership_ended.emit(code, target_id)
	_save()
	return {"ok": true}


func _save() -> void:
	store.write("accounts", accounts.to_dict())
	store.write("kingdoms", kingdoms.to_dict())


## A tutorial note from a signed-in player, kept with the account's name and
## the time. Plain text only, bounded; an account keeps `feedback_per_account`
## notes at a time and the inbox `feedback_max` (the oldest go first).
func send_feedback(account: Dictionary, op: Dictionary) -> Dictionary:
	var text := str(op.get("text", "")).strip_edges().left(rules.feedback_text_max)
	if text == "":
		return fail("empty")
	var held: Array = store.read("feedback").get("notes", [])
	var mine := 0
	for n in held:
		if int(n.get("account", 0)) == int(account.id):
			mine += 1
	if mine >= rules.feedback_per_account:
		return fail("too_many")
	held.append({"account": int(account.id), "name": str(account.name), "at": int(kingdoms.clock.call()),
			"where": str(op.get("where", "")).strip_edges().left(rules.feedback_where_max), "text": text})
	while held.size() > rules.feedback_max:
		held.pop_front()
	store.write("feedback", {"notes": held})
	return {"ok": true}


static func fail(error: String) -> Dictionary:
	return {"ok": false, "error": error}


func _account(op: Dictionary) -> Dictionary:
	return accounts.account_for(str(op.get("token", "")), rules.session_days)


func _view(account: Dictionary) -> Dictionary:
	return {"id": account.id, "name": account.name, "owner": account.owner,
			"confirmed": bool(account.get("confirmed", false)), "mail": mailer.enabled()}


func handle(op: Dictionary, reply: Callable) -> void:
	var name := str(op.get("op", ""))
	match name:
		"register":
			reply.call(_register(op))
		"login":
			reply.call(_login(op))
		"recover":
			reply.call(_recover(op))
		"forgot":
			_forgot(op, reply)
		"reset":
			reply.call(_reset(op))
		"confirm":
			reply.call(_confirm(op))
		"invite_info":
			var info := kingdoms.invite_info(str(op.get("invite", "")))
			info["ok"] = true
			reply.call(info)
		_:
			var account := _account(op)
			if account.is_empty():
				reply.call(fail("bad_token"))
				return
			reply.call(_signed_in(name, op, account))


## The text of a request field with the length limit of names.
func _text(op: Dictionary, key: String) -> String:
	return str(op.get(key, ""))


func _register(op: Dictionary) -> Dictionary:
	var invite := _text(op, "invite")
	var info := kingdoms.invite_info(invite)
	if not info.get("valid", false):
		return fail("not_invited")
	# A Kingdom invite also makes an account (Proposed 2026-12-03): the account
	# joins that Kingdom in the same step, so a full Kingdom makes nothing.
	if info.type == "kingdom" and not kingdoms.has_room(info.kingdom):
		return fail("full")
	var email := AccountBook.clean_email(_text(op, "email"))
	if not AccountBook.is_email(email, rules.email_max):
		return fail("bad_email")
	if not accounts.find_email(email).is_empty():
		return fail("email_taken")
	var name := kingdoms.clean_name(_text(op, "name"))
	if name.is_empty():
		return fail("invalid_name")
	var password := _text(op, "password")
	if password.length() < rules.password_min:
		return fail("weak_password")
	var key := new_recovery_key()
	var account := accounts.create(email, name, Passwords.make(password, rules.password_rounds),
			Passwords.make(clean_secret(key), rules.password_rounds))
	kingdoms.redeem(invite, account.id)
	var token := accounts.open_session(account.id, rules.session_days)
	_send_confirmation(account)
	_save()
	var answer := {"ok": true, "token": token, "account": _view(account), "recovery_key": key}
	if info.type == "kingdom":
		answer["kingdom"] = info.kingdom
		answer["kingdom_name"] = info.kingdom_name
	return answer


## Mails the link that confirms the account's email (8 letters and digits,
## valid `confirm_hours`, one mail every `reset_resend_seconds`). False when
## nothing was sent: no mail set up, already confirmed, or sent a moment ago.
func _send_confirmation(account: Dictionary) -> bool:
	if not mailer.enabled() or account.get("confirmed", false):
		return false
	var now: int = kingdoms.clock.call()
	var earlier: Dictionary = account.get("confirm", {})
	if not earlier.is_empty() and int(earlier.sent) + rules.reset_resend_seconds > now:
		return false
	var code := new_recovery_key().replace("-", "").substr(0, 8)
	account.confirm = {"code": Passwords.make(code, rules.password_rounds), "until": now + rules.confirm_hours * 3600, "sent": now}
	mailer.send(account.email, "Confirm your Kingdom Fighters email", "Hello %s,\n\nOpen this link to confirm your email:\n%s?confirm=%d-%s\nIt works for %d hours. If you did not make an account, ignore this mail.\n" % [
			account.name, rules.web_url, account.id, code, rules.confirm_hours], func(_ok: bool): pass)
	return true


## Confirms an email with the id and code of the mailed link ("<id>-<code>").
func _confirm(op: Dictionary) -> Dictionary:
	var parts := _text(op, "link").split("-")
	var account: Dictionary = accounts.accounts.get(int(parts[0]), {}) if parts.size() == 2 else {}
	var from := _text(op, "_from")
	var key := str(account.get("email", ""))
	if _locked(key, from):
		return fail("locked")
	var pending: Dictionary = account.get("confirm", {})
	if account.is_empty() or pending.is_empty() or int(pending.until) < kingdoms.clock.call() \
			or not Passwords.check(clean_secret(parts[1]), pending.code):
		_wrong(key, from)
		return fail("bad_confirmation")
	account.confirmed = true
	account.confirm = {}
	_save()
	return {"ok": true}


## A recovery key: 16 letters and digits in groups of four (no look-alikes).
static func new_recovery_key() -> String:
	var letters := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var bytes := Crypto.new().generate_random_bytes(16)
	var out := ""
	for i in bytes.size():
		out += letters[bytes[i] % letters.length()]
		if i % 4 == 3 and i < bytes.size() - 1:
			out += "-"
	return out


## Keys and codes are compared in capitals without dashes or spaces.
static func clean_secret(text: String) -> String:
	return text.to_upper().replace("-", "").replace(" ", "")


## A wrong key or code counts like a wrong password. An email, and the network
## address the request came from (`_from`, set by the gateway), lock separately.
func _locked(email: String, from := "") -> bool:
	var now: int = kingdoms.clock.call()
	return _failures.get(email, {"until": 0}).until > now or (from != "" and _address_failures.get(from, {"until": 0}).until > now)


func _wrong(email: String, from := "") -> void:
	_failures[email] = _count_wrong(_failures.get(email, {"count": 0, "until": 0}), rules.login_tries)
	if from != "":
		_address_failures[from] = _count_wrong(_address_failures.get(from, {"count": 0, "until": 0}), rules.address_tries)


func _count_wrong(tries: Dictionary, limit: int) -> Dictionary:
	tries.count += 1
	if tries.count >= limit:
		return {"count": 0, "until": kingdoms.clock.call() + rules.login_lock_seconds}
	return tries


## A new password with the account's recovery key; the key is spent and a new
## one comes back.
func _recover(op: Dictionary) -> Dictionary:
	var email := AccountBook.clean_email(_text(op, "email"))
	if _locked(email, _text(op, "_from")):
		return fail("locked")
	var account := accounts.find_email(email)
	if account.is_empty() or not Passwords.check(clean_secret(_text(op, "key")), account.recovery):
		_wrong(email, _text(op, "_from"))
		return fail("bad_recovery")
	return _new_password(account, _text(op, "password"))


func _new_password(account: Dictionary, password: String) -> Dictionary:
	if password.length() < rules.password_min:
		return fail("weak_password")
	if account.disabled:
		return fail("disabled")
	var key := new_recovery_key()
	accounts.set_password(account.id, Passwords.make(password, rules.password_rounds), Passwords.make(clean_secret(key), rules.password_rounds))
	_failures.erase(account.email)
	_resets.erase(account.email)
	var token := accounts.open_session(account.id, rules.session_days)
	_save()
	return {"ok": true, "token": token, "account": _view(account), "recovery_key": key}


## Mails a reset code (8 letters and digits, valid `reset_minutes`, one mail
## every `reset_resend_seconds`). The answer is the same whether or not the
## address has an account, so it can't be used to find who plays.
func _forgot(op: Dictionary, reply: Callable) -> void:
	if not mailer.enabled():
		reply.call(fail("no_mail"))
		return
	var email := AccountBook.clean_email(_text(op, "email"))
	var account := accounts.find_email(email)
	var now: int = kingdoms.clock.call()
	var earlier: Dictionary = _resets.get(email, {})
	if account.is_empty() or account.disabled or (not earlier.is_empty() and earlier.sent + rules.reset_resend_seconds > now):
		reply.call({"ok": true})
		return
	var code := new_recovery_key().replace("-", "").substr(0, 8)
	_resets[email] = {"code": Passwords.make(code, rules.password_rounds), "until": now + rules.reset_minutes * 60, "sent": now}
	mailer.send(email, "Your Kingdom Fighters reset code", "Hello %s,\n\nYour reset code is %s\nIt works for %d minutes. If you did not ask for it, ignore this mail.\n" % [
			account.name, code, rules.reset_minutes], func(_ok: bool): pass)
	reply.call({"ok": true})


## A new password with the code from the mail.
func _reset(op: Dictionary) -> Dictionary:
	var email := AccountBook.clean_email(_text(op, "email"))
	if _locked(email, _text(op, "_from")):
		return fail("locked")
	var account := accounts.find_email(email)
	var pending: Dictionary = _resets.get(email, {})
	if account.is_empty() or pending.is_empty() or pending.until < kingdoms.clock.call() \
			or not Passwords.check(clean_secret(_text(op, "code")), pending.code):
		_wrong(email, _text(op, "_from"))
		return fail("bad_recovery")
	return _new_password(account, _text(op, "password"))


## Signs in with an email and a password, or resumes a saved token. After
## `login_tries` wrong passwords an email is locked for a while.
func _login(op: Dictionary) -> Dictionary:
	if _text(op, "token") != "":
		var resumed := _account(op)
		if resumed.is_empty():
			return fail("bad_token")
		return {"ok": true, "account": _view(resumed), "token": _text(op, "token")}
	var email := AccountBook.clean_email(_text(op, "email"))
	var from := _text(op, "_from")
	if _locked(email, from):
		return fail("locked")
	var account := accounts.find_email(email)
	if account.is_empty() or not Passwords.check(_text(op, "password"), account.password):
		_wrong(email, from)
		return fail("bad_login")
	if account.disabled:
		return fail("disabled")
	_failures.erase(email)
	var token := accounts.open_session(account.id, rules.session_days)
	_save()
	return {"ok": true, "token": token, "account": _view(account)}


func _signed_in(name: String, op: Dictionary, account: Dictionary) -> Dictionary:
	var id: int = account.id
	var code := str(op.get("kingdom", ""))
	match name:
		"resume":
			return {"ok": true, "account": _view(account)}
		"change_password":
			if not Passwords.check(_text(op, "old"), account.password):
				return fail("bad_login")
			if _text(op, "new").length() < rules.password_min:
				return fail("weak_password")
			accounts.set_password(id, Passwords.make(_text(op, "new"), rules.password_rounds))
			var token := accounts.open_session(id, rules.session_days)
			_save()
			return {"ok": true, "token": token}
		"vault_get":
			var held := _vault(id)
			return {"ok": true, "rev": held.rev, "roster": held.roster, "chest": held.chest,
					"settings": held.get("settings", {})}
		"vault_put":
			var current := _vault(id)
			var roster_in: Variant = op.get("roster", current.roster)
			var chest_in: Variant = op.get("chest", current.chest)
			if not roster_in is Dictionary or not chest_in is Dictionary:
				return fail("invalid_vault")
			if int(op.get("rev", -1)) != int(current.rev):
				return {"ok": false, "error": "stale", "rev": current.rev, "roster": current.roster, "chest": current.chest,
						"settings": current.get("settings", {})}
			if not AccountVault.fits(roster_in, chest_in):
				return fail("too_big")
			# The copy before this one stays too, for a client that wiped it.
			store.write("vault_%d_before" % id, {"rev": current.rev, "roster": current.roster, "chest": current.chest,
					"settings": current.get("settings", {})})
			var held_chest: Dictionary = current.chest
			if rules.vault_check:
				var allow := AccountVault.refilled(current.get("allow", {}), rules, kingdoms.clock.call())
				current.roster = AccountVault.limit_roster(current.roster, AccountVault.clean_roster(roster_in), allow)
				current.chest = AccountVault.limit_chest(current.chest, AccountVault.clean_chest(chest_in), allow)
				current.allow = allow
			else:
				# The device is trusted: what it saved is kept, only cleaned.
				current.roster = AccountVault.clean_roster(roster_in)
				current.chest = AccountVault.clean_chest(chest_in)
			current.chest = AccountVault.keep_trades(held_chest, current.chest, rules.vault_check)
			if op.has("settings"):
				current["settings"] = AccountVault.clean_settings(op.settings, current.get("settings", {}))
			AccountVault.tuck_spares(current)
			current.rev = int(current.rev) + 1
			store.write("vault_%d" % id, current)
			return {"ok": true, "rev": current.rev}
		"run_get":
			# The solo runs in progress this account keeps (RunSync): kind -> the run as text.
			var held_runs: Dictionary = store.read("runs_%d" % id)
			var out_runs := {}
			for kind in RUN_KINDS:
				out_runs[kind] = str(held_runs.get(kind, ""))
			return {"ok": true, "runs": out_runs}
		"run_put":
			var run_kind := _text(op, "kind")
			var run_text: Variant = op.get("text", "")
			if not RUN_KINDS.has(run_kind) or not run_text is String:
				return fail("invalid_run")
			if run_text.length() > rules.run_max_bytes:
				return fail("too_big")
			var kept_runs: Dictionary = store.read("runs_%d" % id)
			if run_text == "":
				kept_runs.erase(run_kind)
			else:
				kept_runs[run_kind] = run_text
			store.write("runs_%d" % id, kept_runs)
			return {"ok": true}
		"bank_get":
			if kingdoms.role_of(code, id) == "":
				return fail("forbidden")
			return {"ok": true, "pieces": bank(code).pieces}
		"bank_put", "bank_take":
			return bank_move(code, id, name == "bank_put", op.get("piece"))
		"realm_get", "realm_give", "realm_renown", "realm_tree_buy", "realm_tree_refund", "realm_tree_recommend", "realm_claim", "realm_hire", "realm_siege", "realm_battle", "realm_build", "realm_order_cancel", "realm_estate_build", "realm_estate_clear", "realm_swap", "realm_swear", "realm_unswear", "realm_cart", "realm_work", "realm_shift", "realm_eat", "realm_temper_use", "realm_deed", "realm_map", "realm_collect", "realm_attack", "realm_settle_attack", "realm_upgrade", "realm_govern", "realm_ungovern", "realm_defend", "realm_settle_defence":
			return realm_op(name, code, account, op)
		"send_confirmation":
			if not mailer.enabled():
				return fail("no_mail")
			if _send_confirmation(account):
				_save()
			return {"ok": true}
		"send_feedback":
			return send_feedback(account, op)
		"feedback_list":
			if not account.owner:
				return fail("forbidden")
			return {"ok": true, "notes": store.read("feedback").get("notes", [])}
		"logout":
			accounts.close_session(str(op.token))
			_save()
			return {"ok": true}
		"join":
			if kingdoms.invite_info(_text(op, "invite")).get("type", "") != "kingdom":
				return fail("bad_invite")
			var redeemed := kingdoms.redeem(_text(op, "invite"), id)
			if redeemed.ok:
				_save()
			return redeemed
		"make_access":
			if not account.owner:
				return fail("forbidden")
			var access := kingdoms.make_invite("", id)
			if access.ok:
				_save()
			return access
		"access_invites":
			if not account.owner:
				return fail("forbidden")
			return {"ok": true, "invites": kingdoms.open_access()}
		"revoke_access":
			if not account.owner:
				return fail("forbidden")
			var taken := kingdoms.revoke_access(_text(op, "invite"))
			if taken.ok:
				_save()
			return taken
		"accounts":
			if not account.owner:
				return fail("forbidden")
			var all := []
			for a in accounts.accounts.values():
				all.append({"id": a.id, "name": a.name, "email": a.email, "owner": a.owner, "disabled": a.disabled})
			return {"ok": true, "accounts": all}
		"kingdoms":
			return {"ok": true, "kingdoms": kingdoms.of_account(id)}
		"create_kingdom":
			var made := kingdoms.create(id, str(op.get("name", "")))
			if made.ok:
				_save()
			return made
		"delete_kingdom":
			var deleted := kingdoms.delete(code, id)
			if deleted.ok:
				_return_bank(code, id)
				membership_ended.emit(code, 0)
				_save()
			return deleted
		"members":
			if kingdoms.role_of(code, id) == "":
				return fail("forbidden")
			var out := []
			for m in kingdoms.members(code):
				var who: Dictionary = accounts.accounts.get(m.id, {})
				out.append({"id": m.id, "name": who.get("name", "?"), "role": m.role, "owner": m.owner,
						"online": is_online.call(m.id, code)})
			return {"ok": true, "members": out}
		"make_invite":
			if code == "":
				return fail("forbidden")
			var made_invite := kingdoms.make_invite(code, id)
			if made_invite.ok:
				_save()
			return made_invite
		"invites":
			return {"ok": true, "invites": kingdoms.open_invites(code, id)}
		"revoke_invite":
			var revoked := kingdoms.revoke_invite(str(op.get("invite", "")), id)
			if revoked.ok:
				_save()
			return revoked
		"kick":
			var target := int(op.get("account", 0))
			var kicked := kingdoms.kick(code, id, target)
			if kicked.ok:
				membership_ended.emit(code, target)
				_save()
			return kicked
		"set_role":
			var changed := kingdoms.set_role(code, id, int(op.get("account", 0)), str(op.get("role", "")))
			if changed.ok:
				_save()
			return changed
		"leave":
			var left := kingdoms.leave(code, id)
			if left.ok:
				membership_ended.emit(code, id)
				_save()
			return left
		"disable":
			if not account.owner:
				return fail("forbidden")
			var target_id := int(op.get("account", 0))
			if target_id == id or not accounts.accounts.has(target_id):
				return fail("forbidden")
			accounts.disable(target_id)
			account_disabled.emit(target_id)
			_save()
			return {"ok": true}
		"enable":
			if not account.owner:
				return fail("forbidden")
			var back_id := int(op.get("account", 0))
			if not accounts.accounts.has(back_id):
				return fail("forbidden")
			accounts.enable(back_id)
			_save()
			return {"ok": true}
		"delete_account":
			if not Passwords.check(_text(op, "password"), account.password):
				return fail("bad_login")
			return delete_account(id)
		"temp_password":
			if not account.owner:
				return fail("forbidden")
			var needy: Dictionary = accounts.accounts.get(int(op.get("account", 0)), {})
			if needy.is_empty() or needy.id == id:
				return fail("forbidden")
			var temp := KingdomBook.new_code()
			accounts.set_password(needy.id, Passwords.make(temp, rules.password_rounds))
			_failures.erase(needy.email)
			_resets.erase(needy.email)
			account_disabled.emit(needy.id)
			_save()
			return {"ok": true, "password": temp}
		"remove_account":
			if not account.owner:
				return fail("forbidden")
			var doomed := int(op.get("account", 0))
			if doomed == id:
				return fail("forbidden")
			return delete_account(doomed, true, id)
		"hand_over":
			if not account.owner:
				return fail("forbidden")
			var next_id := int(op.get("account", 0))
			if next_id == id or not accounts.accounts.has(next_id):
				return fail("forbidden")
			accounts.hand_over(id, next_id)
			_save()
			return {"ok": true}
	return fail("unknown_op")
