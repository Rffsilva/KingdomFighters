class_name RealmDesk
extends RefCounted
## The realm map's one door for the screens (docs/design/realm.md): the Kingdom's realm on the device (solo, in the
## account's save) or on the game server (Online), behind the same methods. Rules are KingdomState's and
## RealmState's; this only asks, keeps the last answer and saves. Answers come to `done` callbacks (at once on the
## device, when the server answers Online).

const REALM: RealmConfig = preload("res://data/kingdom/realm_config.tres")
const KINGDOM: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const BATTLES: BattleConfig = preload("res://data/battles/battle_config.tres")
const CASTLE: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const LOCAL_MEMBER := "you"

## The passive tree ranks the game server last told this player Online ({passive id: rank}); KingdomDues.my_ranks.
static var online_ranks: Dictionary = {}
## The courtyard buildings' levels the game server last told this player Online ({building id: level}); KingdomDues.my_yard.
static var online_yard: Dictionary = {}
## The castle's building levels the same way ({building id: level}); the courtyard draws the Barracks and Walls from them.
static var online_buildings: Dictionary = {}

## The server's Kingdom code, "" for the device's own.
var kingdom_code := ""
var account_path := ""
## Sends an op to the server and calls `done` with the answer (VaultSync.service().request by default).
var request: Callable = Callable()
var clock: Callable = func() -> int: return int(Time.get_unix_time_from_system())
var _state := KingdomState.new()
var _known := false
## This member's id on the server, as the last answer said (the device's own member solo).
var _member := ""


## The desk for the Kingdom the player is in, found the way the castle screens find it: the throne room's Kingdom
## code (Online) or the device's account (solo).
static func current() -> RealmDesk:
	var room = load("res://scripts/game/throne_room.gd")
	var desk := RealmDesk.new()
	desk.kingdom_code = str(room.kingdom)
	desk.account_path = str(room.account_path)
	return desk


## Marches on the territory whose attack just began: plays the siege (Battle.start_attack) with the Kingdom's army and
## settles the land, the dead and the spoils when it is over, then goes back to `return_to`.
static func march(desk: RealmDesk, kit: Dictionary, tree: SceneTree, return_to := "res://scenes/throne_room.tscn") -> void:
	var with: Dictionary = kit.duplicate()
	var state: KingdomState = desk._kingdom()
	if desk.is_online():
		with["army"] = state.army.duplicate()
	var battle = load("res://scripts/game/battle.gd")
	battle.start_attack(with, settler(desk), tree, return_to)
	if desk.is_online():
		BattleSetup.castle_state = state


## Rides out to the raided territory whose defence just began: plays the siege (Battle.start_defence_of) with the
## Kingdom's army beside the land's fort, garrison and governor, and settles the raid when it is over.
static func hold(desk: RealmDesk, kit: Dictionary, tree: SceneTree, return_to := "res://scenes/throne_room.tscn") -> void:
	var with: Dictionary = kit.duplicate()
	var state: KingdomState = desk._kingdom()
	if desk.is_online():
		with["army"] = state.army.duplicate()
	var battle = load("res://scripts/game/battle.gd")
	battle.start_defence_of(with, defender(desk), tree, return_to)
	if desk.is_online():
		BattleSetup.castle_state = state


## What the siege calls when it is over (`on_done(won, lost, spoils)`): the desk settles the attack.
static func settler(desk: RealmDesk) -> Callable:
	return func(won: bool, lost: Dictionary, _spoils: int):
		desk.settle_attack(won, lost, func(_paid): pass)


## What the siege calls when a played defence is over (`on_done(won, lost, spoils)`): the desk settles the defence.
static func defender(desk: RealmDesk) -> Callable:
	return func(won: bool, lost: Dictionary, _spoils: int):
		desk.settle_defence(won, lost, func(_paid): pass)


func is_online() -> bool:
	return kingdom_code != ""


## The realm as last known (the device's is read from the save the first time).
func realm() -> RealmState:
	return _kingdom().map


func config() -> RealmConfig:
	return REALM


## The Keep's level, which sets the land limit.
func keep_level() -> int:
	return _kingdom().keep_level()


## Brings the realm up to date; `done` gets no argument.
func refresh(done: Callable) -> void:
	if not is_online():
		var account := _load()
		account.realm.realm_settle(_now(), REALM, CASTLE)
		AccountStore.save(account, account_path)
		_state = account.realm
		_known = true
		done.call()
		return
	_ask({"op": "realm_map"}, func(_a): done.call())


## Opens every chest into the treasury; `done` gets the gold.
func collect(done: Callable) -> void:
	if not is_online():
		var account := _load()
		var gold := account.realm.realm_collect(LOCAL_MEMBER, _now(), REALM, KINGDOM, CASTLE)
		AccountStore.save(account, account_path)
		_state = account.realm
		_known = true
		done.call(gold)
		return
	_ask({"op": "realm_collect"}, func(a: Dictionary): done.call(int(a.get("gold", 0))))


## Begins the Kingdom's attack on `territory`; `done` gets a reason ("" when it started) and the defender kit.
func begin_attack(territory: int, done: Callable) -> void:
	if not is_online():
		var account := _load()
		var why := account.realm.realm_begin_attack(territory, _now(), REALM)
		AccountStore.save(account, account_path)
		_state = account.realm
		_known = true
		done.call(why, REALM.defender_kit(territory) if why == "" else {})
		return
	_ask({"op": "realm_attack", "territory": territory}, func(a: Dictionary):
		if a.get("ok", false):
			done.call("", a.get("kit", {}))
		else:
			done.call(str(a.get("error", "unreachable")), {}))


## Ends the open attack with the result; `done` gets what was paid ({spoils, renown, repair, levels, lost, territory},
## plus "won"; empty when no attack was open).
func settle_attack(won: bool, lost: Dictionary, done: Callable) -> void:
	if not is_online():
		var account := _load()
		var paid := account.realm.realm_settle_attack(won, lost, LOCAL_MEMBER, _now(), REALM, KINGDOM, BATTLES, account.realm.tree_ranks())
		paid["won"] = won and not paid.is_empty()
		AccountStore.save(account, account_path)
		_state = account.realm
		_known = true
		done.call(paid)
		return
	_ask({"op": "realm_settle_attack", "won": won, "lost": lost}, func(a: Dictionary):
		var paid: Dictionary = a.get("paid", {}) if a.get("ok", false) else {}
		paid["won"] = bool(a.get("won", false))
		done.call(paid))


## Buys the next level of `track` ("yield", "fort", "garrison") for `territory`; `done` gets a reason ("" when bought;
## KingdomState.realm_upgrade's: not_held, track, max, keep, gold, goods; "unreachable" when the server is not there).
func upgrade(territory: int, track: String, done: Callable) -> void:
	if not is_online():
		var account := _load()
		var why := account.realm.realm_upgrade(territory, track, LOCAL_MEMBER, _now(), REALM, KINGDOM, CASTLE)
		_keep_solo(account)
		done.call(why)
		return
	_ask({"op": "realm_upgrade", "territory": territory, "track": track}, func(a: Dictionary): done.call(_reason(a)))


## Stations the sworn fighter `code` as governor of `territory`; `done` gets a reason ("" when done: not_held,
## not_sworn, taken, busy).
func govern(territory: int, code: String, done: Callable) -> void:
	if not is_online():
		var account := _load()
		var why := account.realm.realm_govern(territory, KingdomDues.LOCAL_MEMBER, code, _now(), REALM, CASTLE)
		_keep_solo(account)
		done.call(why)
		return
	_ask({"op": "realm_govern", "territory": territory, "code": code}, func(a: Dictionary): done.call(_reason(a)))


## Sends the governor of `territory` home; `done` gets a reason ("" when done: not_held, none, not_yours).
func ungovern(territory: int, done: Callable) -> void:
	if not is_online():
		var account := _load()
		var why := account.realm.realm_ungovern(territory, KingdomDues.LOCAL_MEMBER, _now(), REALM, CASTLE)
		_keep_solo(account)
		done.call(why)
		return
	_ask({"op": "realm_ungovern", "territory": territory}, func(a: Dictionary): done.call(_reason(a)))


## Locks the raid in the air for a played defence; `done` gets a reason ("" when it started, "no_raid" when none can
## be played) and the defence kit (RealmState.begin_defence; the server's adds the castle's).
func begin_defence(done: Callable) -> void:
	if not is_online():
		var account := _load()
		var kit := account.realm.realm_begin_defence(_now(), REALM, CASTLE)
		_keep_solo(account)
		done.call("" if not kit.is_empty() else "no_raid", kit)
		return
	_ask({"op": "realm_defend"}, func(a: Dictionary):
		if a.get("ok", false):
			done.call("", a.get("kit", {}))
		else:
			done.call(str(a.get("error", "unreachable")), {}))


## Ends the played defence; `done` gets what was paid (apply_battle's, plus territory, won and land_lost; empty when
## no defence was begun).
func settle_defence(won: bool, lost: Dictionary, done: Callable) -> void:
	if not is_online():
		var account := _load()
		var paid := account.realm.realm_settle_defence(won, lost, LOCAL_MEMBER, _now(), REALM, KINGDOM, BATTLES, CASTLE, account.realm.tree_ranks())
		_keep_solo(account)
		done.call(paid)
		return
	_ask({"op": "realm_settle_defence", "won": won, "lost": lost}, func(a: Dictionary):
		var paid: Dictionary = a.get("paid", {}) if a.get("ok", false) else {}
		if not paid.is_empty():
			paid["won"] = bool(a.get("won", false))
		done.call(paid))


## This member's sworn fighters, for the governor picker: [{code, name, level}], in the order they were sworn.
func sworn_fighters() -> Array:
	var out: Array = []
	for code in _kingdom().sworn_of(_member_id()):
		var json := JSON.new()
		var data: Dictionary = json.data if json.parse(str(code)) == OK and json.data is Dictionary else {}
		out.append({"code": str(code), "name": str(data.get("name", "")), "level": int(data.get("level", 1))})
	return out


## The Kingdom's gold and goods as last known: {gold, food, timber, stone}.
func stores() -> Dictionary:
	var k := _kingdom()
	var out := {"gold": k.treasury}
	for good in CastleConfig.GOODS:
		out[str(good)] = k.goods_of(good)
	return out


## The raid in the air as last known ({} for none): RealmState.raid.
func raid() -> Dictionary:
	return _kingdom().map.raid.duplicate()


# --- The castle's passive tree (docs/design/castle-management.md, section 5) ---

## The Kingdom's ranks as last known: {passive id: rank}.
func tree_ranks() -> Dictionary:
	return _kingdom().tree_ranks()


## Points waiting to be spent.
func tree_points() -> int:
	return _kingdom().tree_points()


## Puts one point into `passive` (admins; a solo Kingdom's member is one); `done` gets the reason it failed ("" when it worked).
func tree_buy(passive: StringName, done: Callable) -> void:
	if not is_online():
		var account := _load()
		var why := account.realm.tree_buy(passive)
		_keep_solo(account)
		done.call(why)
		return
	_ask({"op": "realm_tree_buy", "passive": str(passive)}, func(a: Dictionary): done.call(_reason(a)))


## Takes every point back; `done` gets no argument.
func tree_refund(done: Callable) -> void:
	if not is_online():
		var account := _load()
		account.realm.tree_refund()
		_keep_solo(account)
		done.call()
		return
	_ask({"op": "realm_tree_refund"}, func(_a): done.call())


## Spends the waiting points evenly; `done` gets the ranks bought.
func tree_recommend(done: Callable) -> void:
	if not is_online():
		var account := _load()
		var n := account.realm.tree_recommend()
		_keep_solo(account)
		done.call(n)
		return
	_ask({"op": "realm_tree_recommend"}, func(_a): done.call(0))


# --- The courtyard's buildings (docs/design/castle-management.md, section 4) ---

## The levels as last known: {building id: level} (a stop not listed is at 1).
func yard() -> Dictionary:
	return _kingdom().yard.duplicate()


## Orders the next level of courtyard building `id` (admins); `done` gets the reason it failed ("" when it worked).
func yard_build(id: StringName, done: Callable) -> void:
	if not is_online():
		var account := _load()
		var why := account.realm.yard_build(LOCAL_MEMBER, id, _now(), KINGDOM, CASTLE)
		_keep_solo(account)
		done.call(why)
		return
	_ask({"op": "realm_yard_build", "building": str(id)}, func(a: Dictionary): done.call(_reason(a)))


func _member_id() -> String:
	return _member if is_online() else KingdomDues.LOCAL_MEMBER


func _keep_solo(account: AccountChest) -> void:
	AccountStore.save(account, account_path)
	_state = account.realm
	_known = true


## The reason an answer carries: "reason", or its error ("unreachable" when the server did not answer).
func _reason(a: Dictionary) -> String:
	if not a.get("ok", false):
		return str(a.get("error", "unreachable"))
	return str(a.get("reason", ""))


func _kingdom() -> KingdomState:
	if not _known and not is_online():
		_state = _load().realm
		_known = true
	return _state


func _load() -> AccountChest:
	return AccountStore.load_saved(account_path)


## The clock the realm is settled by (the map's countdowns read it).
func now_seconds() -> int:
	return _now()


func _now() -> int:
	return int(clock.call())


## Asks the server about this Kingdom; keeps the realm that comes back.
func _ask(op: Dictionary, done: Callable) -> void:
	op["kingdom"] = kingdom_code
	var take := func(a: Dictionary):
		if a.get("ok", false) and a.get("realm") is Dictionary:
			_state = KingdomState.from_dict(a.realm)
			_known = true
			_member = str(a.get("member", _member))
			KingdomDues.note_online(_state)
		done.call(a)
	if request.is_valid():
		request.call(op, take)
		return
	var sync := VaultSync.service()
	if sync == null:
		take.call({"ok": false, "error": "unreachable"})
	else:
		sync.request(op, take)
