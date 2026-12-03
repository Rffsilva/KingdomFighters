class_name TradeDesk
extends RefCounted
## The trades' one door for the game side (docs/design/trades.md, Trades step 1): the work yards of the courtyard, on the
## device (a solo Kingdom, in the account's save) or on the game server (Online), behind the same methods, made like
## RealmDesk. Rules are KingdomState's (`work_stroke`, `shift_*`, `tally`); this batches the strokes, asks, keeps the last
## answer and saves. Nothing here touches the combat sim.

## A batch of strokes was paid: `result` {goods, seconds, renown, xp, level_up} (plus good, strokes). Also a timer shift settled.
signal paid(yard: StringName, result: Dictionary)

const TRADE: TradeConfig = preload("res://data/kingdom/trade_config.tres")
const KINGDOM: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const CASTLE: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const LOCAL_NAME := "You"

## The account's trade XP the game server last told this player Online ({trade id: xp}); RealmDesk feeds it from every answer.
static var online_trades: Dictionary = {}

## The server's Kingdom code, "" for the device's own.
var kingdom_code := ""
var account_path := ""
## Sends an op to the server and calls `done` with the answer (VaultSync.service().request by default).
var request: Callable = Callable()
var clock: Callable = func() -> int: return int(Time.get_unix_time_from_system())
var _state := KingdomState.new()
var _known := false
var _trades := {}
var _others := 0
## The yard and the clock of the last report that came back (the friends it counted are shown while they are fresh).
var _others_yard := &""
var _others_at := 0
var _member := ""
## The strokes not yet reported: {yard, strokes, clean, since}.
var _batch := {"yard": &"", "strokes": 0, "clean": 0, "since": 0}


## The desk for the Kingdom the player is in (the courtyard's Kingdom code Online, else the device's account).
static func current() -> TradeDesk:
	var room = load("res://scripts/game/courtyard.gd")
	var desk := TradeDesk.new()
	desk.kingdom_code = str(room.castle_kingdom)
	desk.account_path = str(room.account_path)
	return desk


func is_online() -> bool:
	return kingdom_code != ""


## The work yards in display order (the courtyard's spots).
func yards() -> Array[StringName]:
	return TradeConfig.YARDS.duplicate()


## The trade that works `yard` (&"" for an unknown one).
func trade_of(yard: StringName) -> StringName:
	return TRADE.trade_of(yard)


## The family's level in `trade` (1 to 20).
func level(trade: StringName) -> int:
	return TRADE.level_of(_xp(trade))


## (XP into the level, XP the level needs) for the trade's level bar.
func level_progress(trade: StringName) -> Vector2i:
	return TRADE.progress(_xp(trade))


## What a stroke at `yard` pays now: {good, per_stroke, others, order_name, order_left, micro, per_minute}. `good` is the
## good's id ("" for the scaffold, which takes time off the order); `per_stroke` is whole units of it (or seconds off the
## order) and often 0 at low levels, so `micro` (millionths per stroke) and `per_minute` (units a minute of plain
## strokes) say it exactly. `others` is the friends at the yard (Online), `order_name` and `order_left` (seconds) the running order.
func preview(yard: StringName) -> Dictionary:
	var trade := TRADE.trade_of(yard)
	var good := TRADE.good_of(yard)
	var state := _kingdom()
	var others := _others if (_others_yard == yard and _now() - _others_at <= TRADE.party_window_seconds) or _batch.yard == yard else 0
	var mult := TRADE.multiplier(level(trade), others)
	var micro := TRADE.good_micro(good, state.yard_level(yard, TRADE), CASTLE) if good != &"" else TRADE.seconds_micro()
	micro = micro * mult / 100
	var out := {"good": str(good), "per_stroke": micro / 1000000, "micro": micro, "per_minute": micro * (60 / maxi(TRADE.stroke_seconds, 1)) / 1000000,
		"others": others, "order_name": "", "order_left": 0}
	var at := _now()
	var running := -1
	for i in state.orders.size():
		if int(state.orders[i].end) > 0 and (running < 0 or int(state.orders[i].end) < int(state.orders[running].end)):
			running = i
	if running >= 0:
		var o: Dictionary = state.orders[running]
		out.order_name = "%s %d" % [state.order_name(str(o.kind), StringName(str(o.id)), CASTLE), int(o.level)]
		out.order_left = state.order_left(o, at, CASTLE)
	return out


## One stroke of work at `yard`, `clean` when the second press was inside the window. Strokes are batched and sent
## every `report_seconds` (or when the yard changes); `paid` says what came of them.
func stroke(yard: StringName, clean: bool) -> void:
	if not TRADE.has_yard(yard):
		return
	if int(_batch.strokes) > 0 and _batch.yard != yard:
		flush()
	var now := _now()
	if int(_batch.strokes) == 0:
		_batch = {"yard": yard, "strokes": 0, "clean": 0, "since": now}
	_batch.strokes = int(_batch.strokes) + 1
	_batch.clean = int(_batch.clean) + (1 if clean else 0)
	if now - int(_batch.since) >= TRADE.report_seconds:
		flush()


## Reports the batched strokes now (the work stops, the courtyard closes).
func flush() -> void:
	var strokes := int(_batch.strokes)
	if strokes <= 0:
		return
	var yard := StringName(str(_batch.yard))
	var clean := int(_batch.clean)
	_batch = {"yard": &"", "strokes": 0, "clean": 0, "since": 0}
	if not is_online():
		_work_local(yard, strokes, clean)
		return
	_ask({"op": "realm_work", "yard": str(yard), "strokes": strokes, "clean": clean}, func(a: Dictionary):
		_others_yard = yard
		_others_at = _now()
		_emit_online_shift(a.get("shift", {}) if a.get("ok", false) else {})
		if a.get("ok", false) and a.get("paid") is Dictionary:
			paid.emit(yard, _result(a.paid)))


## The member's timer shift: {yard (&"" for none), started, ends, waiting (seconds run and not yet paid)}.
func shift() -> Dictionary:
	var s := _kingdom().shift_of(_member_id())
	if s.is_empty():
		return {"yard": &"", "started": 0, "ends": 0, "waiting": 0}
	return {"yard": StringName(str(s.yard)), "started": int(s.start), "ends": int(s.ends),
		"waiting": maxi(mini(_now(), int(s.ends)) - int(s.start), 0)}


## Leaves a hand at `yard`: a timer shift of up to 8 hours that pays 10% of the hands-on rate when the member next looks
## (a shift already running is paid and ended first).
func shift_start(yard: StringName) -> void:
	if not TRADE.has_yard(yard):
		return
	flush()
	if not is_online():
		var account := _load()
		var old := _shift_local(account, false)
		account.realm.shift_start(KingdomDues.LOCAL_MEMBER, yard, _now(), _level_in(account, TRADE.trade_of(yard)), CASTLE, KINGDOM, TRADE, LOCAL_NAME)
		_keep_local(account)
		_emit_shift(old)
		return
	_ask({"op": "realm_shift", "yard": str(yard)}, func(a: Dictionary): _emit_online_shift(a))


## Ends the shift and pays what it has run.
func shift_stop() -> void:
	if not is_online():
		var account := _load()
		var old := _shift_local(account, true)
		_keep_local(account)
		_emit_shift(old)
		return
	_ask({"op": "realm_shift", "stop": true}, func(a: Dictionary): _emit_online_shift(a))


## Pays what the shift has run so far without ending it, and reads the Kingdom and the family's XP (call it when the member
## looks: the courtyard's arrival, the work menu). `done` (optional) gets no argument.
func refresh(done := Callable()) -> void:
	if not is_online():
		var account := _load()
		var old := _shift_local(account, false)
		_keep_local(account)
		_emit_shift(old)
		if done.is_valid():
			done.call()
		return
	_ask({"op": "realm_shift", "collect": true}, func(a: Dictionary):
		_emit_online_shift(a)
		if done.is_valid():
			done.call())


## This week's rows at the throne: [{name, renown, goods, built}], one per member who did something this week.
func week() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row in _kingdom().tally(_now() / TRADE.week_seconds):
		out.append({"name": str(row.name), "renown": int(row.renown), "goods": int(row.goods), "built": int(row.built)})
	return out


# --- The device ---

func _work_local(yard: StringName, strokes: int, clean: int) -> void:
	var account := _load()
	var trade := TRADE.trade_of(yard)
	var at := _now()
	var shifted := _shift_local(account, true)
	var xp0 := int(account.trades.get(str(trade), 0))
	var res := account.realm.work_stroke(KingdomDues.LOCAL_MEMBER, yard, strokes, clean, TRADE.level_of(xp0), 0, at, CASTLE, KINGDOM, TRADE, LOCAL_NAME)
	account.trades[str(trade)] = xp0 + int(res.xp)
	res["level_up"] = TRADE.level_of(xp0 + int(res.xp)) > TRADE.level_of(xp0)
	_keep_local(account)
	_emit_shift(shifted)
	paid.emit(yard, _result(res))


## Pays the member's shift on the device (ended when `stop`); {} with none, else {yard, result}. Adds the XP to `account`.
func _shift_local(account: AccountChest, stop: bool) -> Dictionary:
	var shift_now := account.realm.shift_of(KingdomDues.LOCAL_MEMBER)
	if shift_now.is_empty():
		return {}
	var yard := StringName(str(shift_now.yard))
	var trade := TRADE.trade_of(yard)
	var xp0 := int(account.trades.get(str(trade), 0))
	var res := account.realm.shift_settle(KingdomDues.LOCAL_MEMBER, _now(), TRADE.level_of(xp0), CASTLE, KINGDOM, TRADE, LOCAL_NAME, stop)
	if res.is_empty():
		return {}
	account.trades[str(trade)] = xp0 + int(res.xp)
	res["level_up"] = TRADE.level_of(xp0 + int(res.xp)) > TRADE.level_of(xp0)
	return {"yard": yard, "result": res}


func _emit_shift(settled: Dictionary) -> void:
	if not settled.is_empty():
		paid.emit(settled.yard, _result(settled.result))


## A server answer's settled shift: the answer itself (realm_shift's "paid") or a shift's paid dictionary.
func _emit_online_shift(a: Dictionary) -> void:
	var settled: Variant = a if a.has("yard") and not a.has("ok") else a.get("paid", {})
	if settled is Dictionary and not settled.is_empty():
		paid.emit(StringName(str(settled.get("yard", ""))), _result(settled))


func _level_in(account: AccountChest, trade: StringName) -> int:
	return TRADE.level_of(int(account.trades.get(str(trade), 0)))


func _keep_local(account: AccountChest) -> void:
	AccountStore.save(account, account_path)
	_state = account.realm
	_trades = account.trades.duplicate()
	_known = true


func _load() -> AccountChest:
	return AccountStore.load_saved(account_path)


# --- Shared ---

func _result(r: Dictionary) -> Dictionary:
	return {"goods": int(r.get("goods", 0)), "seconds": int(r.get("seconds", 0)), "renown": int(r.get("renown", 0)),
		"xp": int(r.get("xp", 0)), "level_up": bool(r.get("level_up", false)), "good": str(r.get("good", "")), "strokes": int(r.get("strokes", 0))}


func _xp(trade: StringName) -> int:
	if is_online():
		return int((_trades if not _trades.is_empty() else online_trades).get(str(trade), 0))
	if not _known:
		_kingdom()
	return int(_trades.get(str(trade), 0))


func _member_id() -> String:
	return _member if is_online() else KingdomDues.LOCAL_MEMBER


func _kingdom() -> KingdomState:
	if not _known and not is_online():
		var account := _load()
		_state = account.realm
		_trades = account.trades.duplicate()
		_known = true
	return _state


func _now() -> int:
	return int(clock.call())


## Asks the server about this Kingdom; keeps the realm and the family's trade XP that come back.
func _ask(op: Dictionary, done: Callable) -> void:
	op["kingdom"] = kingdom_code
	var take := func(a: Dictionary):
		if a.get("ok", false) and a.get("realm") is Dictionary:
			_state = KingdomState.from_dict(a.realm)
			_known = true
			_member = str(a.get("member", _member))
			_trades = AccountStore.clean_trades(a.get("trades", {}))
			online_trades = _trades.duplicate()
			_others = int(a.get("others", _others))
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
