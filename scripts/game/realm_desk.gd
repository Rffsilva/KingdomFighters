class_name RealmDesk
extends RefCounted
## The realm map's one door for the screens (docs/design/realm.md): the Kingdom's realm on the device (solo, in the
## account's save) or on the game server (Online), behind the same methods. Rules are KingdomState's and
## RealmState's; this only asks, keeps the last answer and saves. Answers come to `done` callbacks (at once on the
## device, when the server answers Online).

const REALM: RealmConfig = preload("res://data/kingdom/realm_config.tres")
const KINGDOM: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const BATTLES: BattleConfig = preload("res://data/battles/battle_config.tres")
const LOCAL_MEMBER := "you"

## The server's Kingdom code, "" for the device's own.
var kingdom_code := ""
var account_path := ""
## Sends an op to the server and calls `done` with the answer (VaultSync.service().request by default).
var request: Callable = Callable()
var clock: Callable = func() -> int: return int(Time.get_unix_time_from_system())
var _state := KingdomState.new()
var _known := false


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


## What the siege calls when it is over (`on_done(won, lost, spoils)`): the desk settles the attack.
static func settler(desk: RealmDesk) -> Callable:
	return func(won: bool, lost: Dictionary, _spoils: int):
		desk.settle_attack(won, lost, func(_paid): pass)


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
		account.realm.realm_settle(_now(), REALM)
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
		var gold := account.realm.realm_collect(LOCAL_MEMBER, _now(), REALM, KINGDOM)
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
		var paid := account.realm.realm_settle_attack(won, lost, LOCAL_MEMBER, _now(), REALM, KINGDOM, BATTLES)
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


func _kingdom() -> KingdomState:
	if not _known and not is_online():
		_state = _load().realm
		_known = true
	return _state


func _load() -> AccountChest:
	return AccountStore.load_saved(account_path)


func _now() -> int:
	return int(clock.call())


## Asks the server about this Kingdom; keeps the realm that comes back.
func _ask(op: Dictionary, done: Callable) -> void:
	op["kingdom"] = kingdom_code
	var take := func(a: Dictionary):
		if a.get("ok", false) and a.get("realm") is Dictionary:
			_state = KingdomState.from_dict(a.realm)
			_known = true
		done.call(a)
	if request.is_valid():
		request.call(op, take)
		return
	var sync := VaultSync.service()
	if sync == null:
		take.call({"ok": false, "error": "unreachable"})
	else:
		sync.request(op, take)
