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
## The dish the cook picked for the next pot (&"" for the pot's own).
var _dish := &""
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
	var out: Array[StringName] = TradeConfig.YARDS.duplicate()
	out.append_array(TradeConfig.EXTRA_YARDS)
	return out


## A feast was eaten (the member is fed) or a pot became a feast: the view redraws the table and the fed mark.
signal feast_changed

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
	if yard == TradeConfig.HEARTH:
		return _hearth_preview()
	if yard == TradeConfig.STALL:
		return _stall_preview()
	if yard == TradeConfig.BENCH:
		return _bench_preview()
	if yard == TradeConfig.FORGE:
		return _forge_preview()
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
	var op := {"op": "realm_work", "yard": str(yard), "strokes": strokes, "clean": clean}
	if yard == TradeConfig.HEARTH and _dish != &"":
		op["dish"] = str(_dish)
	_ask(op, func(a: Dictionary):
		_others_yard = yard
		_others_at = _now()
		_emit_online_shift(a.get("shift", {}) if a.get("ok", false) else {})
		if a.get("ok", false) and a.get("paid") is Dictionary:
			paid.emit(yard, _result(a.paid))
			if int(a.paid.get("feasts", 0)) > 0:
				feast_changed.emit())


## The hearth's plate (Trades step 2): {good "food", dish, dish_name, pot_percent (0 to 99), food (in the stores), food_per_pot
## (units, rounded up), blocked ("", "food" or "table"), others, per_minute (percent of a pot a minute of plain strokes fills)}.
func _hearth_preview() -> Dictionary:
	var state := _kingdom()
	var cook := level(TradeConfig.COOK)
	var mult := TRADE.multiplier(cook, _others if _others_yard == TradeConfig.HEARTH and _now() - _others_at <= TRADE.party_window_seconds else 0)
	var dish := _dish if _dish != &"" and TRADE.dish_level(_dish) <= cook else state.pot_dish(TRADE)
	if int(state.pot.get("filled", 0)) > 0:
		dish = state.pot_dish(TRADE)
	var per_pot := TRADE.pot_food_micro(state.building_level(CastleConfig.producer_of(&"food")), CASTLE)
	return {"good": "food", "dish": str(dish), "dish_name": TRADE.dish_name(dish), "per_stroke": 0, "micro": 0, "others": 0,
		"pot_percent": int(state.pot.get("filled", 0)) * 100 / TRADE.pot_full(), "food": state.goods_of(&"food"),
		"food_per_pot": (per_pot + 999999) / 1000000, "blocked": state.cook_blocked(_member_id(), CASTLE, TRADE),
		"per_minute": mult * 60 / maxi(TRADE.stroke_seconds, 1) * 100 / maxi(TRADE.pot_strokes, 1) / 100, "order_name": "", "order_left": 0}


## The stall's plate (Trades step 3): {good "", gold, per_minute (gold a minute of plain strokes), towns (market towns held, a
## capital as two), others}. Gold goes to the treasury, so it is not a good.
func _stall_preview() -> Dictionary:
	var state := _kingdom()
	var others := _others if _others_yard == TradeConfig.STALL and _now() - _others_at <= TRADE.party_window_seconds else 0
	var mult := TRADE.multiplier(level(TradeConfig.MERCHANT), others)
	var towns := state.market_towns()
	var per_hour := (TRADE.merchant_base_per_hour + TRADE.merchant_per_town_per_hour * towns) * mult / 100
	return {"good": "", "gold": true, "per_stroke": 0, "micro": per_hour * 1000000 / TRADE.strokes_per_hour(), "per_minute": per_hour / 60,
		"towns": towns, "others": others, "order_name": "", "order_left": 0}


## The bench's plate (Trades step 3): {good "", kit_percent (0 to 99), kits (waiting), cap, timber, stone (a kit's cost in units, rounded
## up), blocked ("", "goods" or "rack"), others}.
func _bench_preview() -> Dictionary:
	var state := _kingdom()
	var others := _others if _others_yard == TradeConfig.BENCH and _now() - _others_at <= TRADE.party_window_seconds else 0
	var cost_t := TRADE.kit_cost_micro(&"timber", state.building_level(CastleConfig.producer_of(&"timber")), CASTLE)
	var cost_s := TRADE.kit_cost_micro(&"stone", state.building_level(CastleConfig.producer_of(&"stone")), CASTLE)
	return {"good": "", "bench": true, "per_stroke": 0, "micro": 0, "per_minute": 0, "others": others,
		"kit_percent": state.bench_fill * 100 / TRADE.kit_full(), "kits": state.siege_kits, "cap": TRADE.siege_kit_cap,
		"timber": (cost_t + 999999) / 1000000, "stone": (cost_s + 999999) / 1000000,
		"blocked": state.bench_blocked(_member_id(), CASTLE, TRADE), "order_name": "", "order_left": 0}


## The forge's plate (Trades step 4), the bench's keys with steel: {kit_percent, kits (steel waiting), cap, timber, stone (a steel's
## cost in units, rounded up), blocked ("", "goods" or "rack"), others}.
func _forge_preview() -> Dictionary:
	var state := _kingdom()
	var others := _others if _others_yard == TradeConfig.FORGE and _now() - _others_at <= TRADE.party_window_seconds else 0
	var cost_t := TRADE.temper_cost_micro(&"timber", state.building_level(CastleConfig.producer_of(&"timber")), CASTLE)
	var cost_s := TRADE.temper_cost_micro(&"stone", state.building_level(CastleConfig.producer_of(&"stone")), CASTLE)
	return {"good": "", "forge": true, "per_stroke": 0, "micro": 0, "per_minute": 0, "others": others,
		"kit_percent": state.forge_fill * 100 / TRADE.temper_full(), "kits": state.tempered, "cap": TRADE.tempered_cap,
		"timber": (cost_t + 999999) / 1000000, "stone": (cost_s + 999999) / 1000000,
		"blocked": state.forge_blocked(_member_id(), CASTLE, TRADE), "order_name": "", "order_left": 0}


## The tempered steel the Kingdom holds (the Celestial Blacksmith's Recut spends one; Online it is the last view read).
func steel() -> int:
	return _kingdom().tempered


## Spends one tempered steel on a free Recut: `done` gets true when one was taken. On the device it takes it from the saved
## account; Online the server takes it (realm_temper_use) and answers ok or none.
func use_steel(done := Callable()) -> void:
	if not is_online():
		var account := _load()
		var ok := account.realm.use_tempered()
		if ok:
			_keep_local(account)
		if done.is_valid():
			done.call(ok)
		return
	_ask({"op": "realm_temper_use"}, func(a: Dictionary):
		if done.is_valid():
			done.call(bool(a.get("ok", false))))


## The siege kits waiting for the next siege (the Marshal's page and the siege's first line show them).
func kits() -> int:
	return _kingdom().siege_kits


## The dishes in order: [{id, name, kind, percent, level, open}], `open` for the cook's level now.
func dishes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var cook := level(TradeConfig.COOK)
	for d in TradeConfig.DISHES:
		out.append({"id": d, "name": TRADE.dish_name(d), "kind": TRADE.dish_kind(d), "percent": TRADE.dish_percent(d),
			"level": TRADE.dish_level(d), "open": TRADE.dish_level(d) <= cook})
	return out


## The cook picks `dish` for the next pot (one pick a pot: the running pot keeps its own). False when the dish is not open yet.
func pick_dish(dish: StringName) -> bool:
	if not TRADE.dish_known(dish) or TRADE.dish_level(dish) > level(TradeConfig.COOK):
		return false
	_dish = dish
	return true


## The dish the next stroke cooks.
func picked() -> StringName:
	return StringName(str(_hearth_preview().dish))


## The feasts on the long table: [{dish, servings, cook}], the oldest first.
func feasts() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for f in _kingdom().feasts:
		out.append({"dish": str(f.dish), "servings": int(f.servings), "cook": str(f.cook)})
	return out


## The dish the member is fed with (&"" when none).
func fed() -> StringName:
	if not is_online():
		return AccountStore.load_saved(account_path).realm.fed_of(KingdomDues.LOCAL_MEMBER)
	return _kingdom().fed_of(_member_id())


## Eats one serving at the long table: the member is fed with the oldest feast's dish. Calls `done` with whether it worked.
func eat(done := Callable()) -> void:
	if not is_online():
		var account := _load()
		var why := account.realm.eat(KingdomDues.LOCAL_MEMBER)
		if why == "":
			_keep_local(account)
			feast_changed.emit()
		if done.is_valid():
			done.call(why == "")
		return
	_ask({"op": "realm_eat"}, func(a: Dictionary):
		if a.get("ok", false):
			feast_changed.emit()
		if done.is_valid():
			done.call(bool(a.get("ok", false))))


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


## This week's rows at the throne: [{name, renown, goods, built, feasts, gold, kits, steel}], one per member who did something this week.
func week() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row in _kingdom().tally(_now() / TRADE.week_seconds):
		out.append({"name": str(row.name), "renown": int(row.renown), "goods": int(row.goods), "built": int(row.built), "feasts": int(row.get("feasts", 0)),
			"gold": int(row.get("gold", 0)), "kits": int(row.get("kits", 0)), "steel": int(row.get("steel", 0))})
	return out


# --- The device ---

func _work_local(yard: StringName, strokes: int, clean: int) -> void:
	var account := _load()
	var trade := TRADE.trade_of(yard)
	var at := _now()
	var shifted := _shift_local(account, true)
	var xp0 := int(account.trades.get(str(trade), 0))
	if yard == TradeConfig.HEARTH and _dish != &"":
		account.realm.pick_dish(_dish, TRADE.level_of(xp0), LOCAL_NAME, TRADE)
	var res := account.realm.work_stroke(KingdomDues.LOCAL_MEMBER, yard, strokes, clean, TRADE.level_of(xp0), 0, at, CASTLE, KINGDOM, TRADE, LOCAL_NAME)
	account.trades[str(trade)] = xp0 + int(res.xp)
	res["level_up"] = TRADE.level_of(xp0 + int(res.xp)) > TRADE.level_of(xp0)
	_keep_local(account)
	_emit_shift(shifted)
	paid.emit(yard, _result(res))
	if int(res.get("feasts", 0)) > 0:
		feast_changed.emit()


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
		"xp": int(r.get("xp", 0)), "level_up": bool(r.get("level_up", false)), "good": str(r.get("good", "")), "strokes": int(r.get("strokes", 0)),
		"food": int(r.get("food", 0)), "feasts": int(r.get("feasts", 0)), "gold": int(r.get("gold", 0)), "kits": int(r.get("kits", 0)), "steel": int(r.get("steel", 0)),
		"timber": int(r.get("timber", 0)), "stone": int(r.get("stone", 0))}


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
			KingdomDues.online_member = _member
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
