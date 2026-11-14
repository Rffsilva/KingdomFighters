class_name KingdomDues
extends RefCounted
## Hands a character's earned Renown in to its Kingdom (docs/design/kingdom.md): XP past the highest level, field
## bosses and gods add to `CharacterSheet.renown_owed` wherever they happen, and the courtyard pays it in on
## arrival. In a Kingdom on the game server the server keeps the Renown (`realm_renown`); otherwise the device does.

const CONFIG: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const CASTLE: CastleConfig = preload("res://data/kingdom/castle_config.tres")
## The member key of the player on their own device.
const LOCAL_MEMBER := "me"


## Pays what `sheet` owes into the device's Kingdom. Returns {renown, levels, level}: what was paid, the Kingdom
## levels it gained and the level now. The caller saves the account and the roster.
static func pay_local(sheet: CharacterSheet, account: AccountChest) -> Dictionary:
	var owed := sheet.renown_owed
	var levels := 0
	if owed > 0:
		levels = account.realm.add_renown(owed, CONFIG)
		sheet.renown_owed = 0
	return {"renown": owed, "levels": levels, "level": account.realm.level(CONFIG), "points": account.realm.tree_points()}


## The Kingdom's passive tree ranks, which every member's rolls read: the device's own Kingdom solo, the ones the game
## server last told Online (RealmDesk keeps them). Empty when nothing is known: no passive then changes anything.
static func my_ranks(account: AccountChest) -> Dictionary:
	var room = load("res://scripts/game/courtyard.gd")
	if str(room.castle_kingdom) != "":
		return RealmDesk.online_ranks.duplicate()
	return account.realm.tree_ranks() if account != null else {}


## The courtyard buildings' levels every member's stops read ({building id: level}; a missing one is level 1): the device's
## own Kingdom solo, the ones the game server last told Online. Empty when nothing is known: every stop is as it always was.
static func my_yard(account: AccountChest) -> Dictionary:
	var room = load("res://scripts/game/courtyard.gd")
	if str(room.castle_kingdom) != "":
		return RealmDesk.online_yard.duplicate()
	return account.realm.yard.duplicate() if account != null else {}


## Keeps what the game server last said about the Kingdom's tree, courtyard buildings and castle, for the stops to read.
static func note_online(state: KingdomState) -> void:
	RealmDesk.online_ranks = state.tree_ranks()
	RealmDesk.online_yard = state.yard.duplicate()
	RealmDesk.online_buildings = state.buildings.duplicate()
	YardPerks.set_from(RealmDesk.online_yard)


## The perk of courtyard building `id` in the units CastleEffects.yard_perk gives, for the levels `yard`.
static func perk(yard: Dictionary, id: StringName) -> int:
	return CastleEffects.yard_perk_at(yard, id, CASTLE)


## The Training yard's tenths of a percent more XP for this member (0 with none).
static func xp_tenths(account: AccountChest) -> int:
	return perk(my_yard(account), &"training_yard")


## Pays what `sheet` owes into Kingdom `code` on the game server through `request` (op, done). `done` gets the
## same dictionary as pay_local once the server has it; a failed request keeps the debt for the next arrival.
static func pay_remote(sheet: CharacterSheet, code: String, request: Callable, done: Callable) -> void:
	var owed := sheet.renown_owed
	if owed <= 0 or code == "" or not request.is_valid():
		return
	request.call({"op": "realm_renown", "kingdom": code, "amount": mini(owed, CONFIG.report_cap)}, func(a: Dictionary):
		if not a.get("ok", false):
			return
		var before := sheet.renown_owed
		sheet.renown_owed = maxi(before - mini(owed, CONFIG.report_cap), 0)
		var state := KingdomState.from_dict(a.get("realm", {}))
		note_online(state)
		var now := state.level(CONFIG)
		var was := KingdomState.new()
		was.renown = maxi(state.renown - mini(owed, CONFIG.report_cap), 0)
		done.call({"renown": mini(owed, CONFIG.report_cap), "levels": now - was.level(CONFIG), "level": now,
			"points": state.tree_points()}))


## The line the courtyard says after a payment ("" when nothing was paid).
static func line(paid: Dictionary) -> String:
	if int(paid.get("renown", 0)) <= 0:
		return ""
	var tip := Tips.take(&"tree_point") if int(paid.get("points", 0)) > 0 else ""
	var said := "+%d Renown for your Kingdom." % int(paid.renown)
	if int(paid.get("levels", 0)) > 0:
		said = "Your Kingdom reached level %d. A reward waits for every member at the Kingdom Bank." % int(paid.level)
	return said if tip == "" else said + " " + tip


## The goods the waiting loot entries (RunLoot.take) carry home, added up: {good: amount}.
static func cart_of(entries: Array, ranks: Dictionary = {}) -> Dictionary:
	var total := {}
	for e in entries:
		var loot: Variant = e.get("loot")
		if loot is ChestLoot:
			for good in loot.cart:
				total[good] = int(total.get(good, 0)) + int(loot.cart[good])
	return CASTLE.clamp_cart(PassiveEffects.cart(ranks, total))


## The depths of the chests those entries hold, added up (each point speeds the castle's running order).
static func depth_of(entries: Array) -> int:
	var total := 0
	for e in entries:
		var loot: Variant = e.get("loot")
		if loot is ChestLoot and not loot.cart.is_empty():
			total += loot.depth
	return total


## Pays a cart into the device's Kingdom. Returns what was stored ({good: amount}; the Storehouse's room is the limit).
## The caller saves the account.
static func pay_cart_local(account: AccountChest, cart: Dictionary, at: int, depth := 0) -> Dictionary:
	if cart.is_empty():
		return {}
	return account.realm.add_cart(LOCAL_MEMBER, cart, depth, at, CASTLE)


## Pays a cart into Kingdom `code` on the game server (`realm_cart`); `done` gets what was stored.
static func pay_cart_remote(cart: Dictionary, code: String, request: Callable, done: Callable, depth := 0) -> void:
	if cart.is_empty() or code == "" or not request.is_valid():
		return
	request.call({"op": "realm_cart", "kingdom": code, "cart": cart, "depth": depth}, func(a: Dictionary):
		if a.get("ok", false):
			done.call(a.get("stored", {})))


## A sworn fighter's saved code is renewed when its player walks in with it, so a siege uses its current gear and
## level: on the device's roll, or through `realm_swear` with `refresh` in Kingdom `code` on the game server. Does
## nothing for a fighter that is not sworn in. `account_path` is the device's account file.
static func refresh_oath(sheet: CharacterSheet, code: String, account_path: String) -> void:
	if sheet == null:
		return
	if code == "":
		var account := AccountStore.load_saved(account_path)
		if account.realm.refresh_sworn(LOCAL_MEMBER, sheet.to_code()):
			AccountStore.save(account, account_path)
		return
	var sync := VaultSync.service()
	if sync != null:
		sync.request({"op": "realm_swear", "kingdom": code, "code": sheet.to_code(), "refresh": true}, func(_a): pass)
