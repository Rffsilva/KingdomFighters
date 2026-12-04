extends SceneTree
## Headless test for TradeDesk (docs/design/trades.md, Trades step 1), the door the work yards use: on the device (a solo
## Kingdom in the account's save) and Online (a request into ServerState), batched strokes, paid, levels, the timer shift
## and the week. Run with:
##   godot --headless --path . --script res://tests/test_trade_desk.gd

const BASE_RULES: ServerRules = preload("res://data/server_rules.tres")
const T: TradeConfig = preload("res://data/kingdom/trade_config.tres")
const C: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const PATH := "user://test_trade_desk_account.json"
const DIR := "user://test_trade_desk_server"

var _failures: Array[String] = []
## The start of this real week plus a little: the device's fight Renown is tallied by the real clock, the same week.
var _clock := [int(Time.get_unix_time_from_system()) / 604800 * 604800 + 5000]


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _initialize() -> void:
	_test_device()
	_test_online()
	if _failures.is_empty():
		print("test_trade_desk: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


func _desk() -> TradeDesk:
	var desk := TradeDesk.new()
	desk.account_path = PATH
	desk.clock = func() -> int: return _clock[0]
	return desk


func _record(desk: TradeDesk) -> Array:
	var got := []
	desk.paid.connect(func(yard: StringName, result: Dictionary): got.append({"yard": yard, "result": result}))
	return got


func _sum(got: Array, key: String) -> int:
	var total := 0
	for g in got:
		total += int(g.result[key])
	return total


func _test_device() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	var desk := _desk()
	_check(not desk.is_online() and desk.yards() == [&"work_farm", &"work_lumber", &"work_quarry", &"work_build", &"work_pond", &"work_stall", &"work_bench", &"work_forge"], "eight yards, on the device")
	_check(desk.trade_of(&"work_farm") == &"field_hand" and desk.trade_of(&"work_build") == &"builder" and desk.trade_of(&"mars") == &"", "the trade of a yard")
	_check(desk.level(&"field_hand") == 1 and desk.level_progress(&"field_hand") == Vector2i(0, 150), "a new family is level 1")
	var p := desk.preview(&"work_farm")
	_check(p.good == "food" and p.micro == 20000 and p.per_stroke == 0 and p.others == 0 and p.order_name == "" and p.order_left == 0, "the farm's preview: food, 0.02 a stroke, no friends, no order")
	_check(desk.preview(&"work_build").good == "" and desk.preview(&"work_build").per_stroke == 4, "the scaffold's stroke takes 4 seconds off")
	var got := _record(desk)
	var before := int(C.starting_goods["food"])
	# 300 strokes, two seconds apart, reported every report_seconds and at flush.
	for i in 300:
		desk.stroke(&"work_farm", false)
		_clock[0] += 2
	desk.flush()
	_check(_sum(got, "goods") == 6 and got.size() >= 25 and got.size() <= 31, "ten minutes of strokes pay six food in about thirty reports")
	_check(_sum(got, "xp") == 300 and _sum(got, "renown") > 0, "...and XP and Renown")
	var level_ups := got.filter(func(g): return g.result.level_up)
	_check(level_ups.size() == 1 and desk.level(&"field_hand") == 2 and desk.level_progress(&"field_hand") == Vector2i(150, 300), "the family reached level 2 once")
	var saved := AccountStore.load_saved(PATH)
	_check(saved.realm.goods_of(&"food") == before + 6 and saved.trades.get("field_hand", 0) == 300, "the Kingdom's stores and the family's XP are saved")
	var n := got.size()
	desk.flush()
	_check(got.size() == n, "a flush with nothing waiting sends nothing")
	# Clean strokes pay more; a change of yard flushes the batch.
	got.clear()
	for i in 10:
		desk.stroke(&"work_lumber", true)
	desk.stroke(&"work_quarry", false)
	_check(got.size() == 1 and got[0].yard == &"work_lumber" and got[0].result.strokes == 10, "changing yard reports the strokes so far")
	desk.flush()
	_check(got.size() == 2 and got[1].yard == &"work_quarry", "...and the new yard's strokes after")
	got.clear()
	desk.stroke(&"mars", true)
	desk.flush()
	_check(got.is_empty(), "an unknown yard is ignored")
	# The week and the fight Renown.
	var sheet := CharacterSheet.new()
	sheet.renown_owed = 321
	var account := AccountStore.load_saved(PATH)
	KingdomDues.pay_local(sheet, account)
	AccountStore.save(account, PATH)
	var rows := _desk().week()
	_check(rows.size() == 1 and rows[0].name == "You" and rows[0].renown == 321 and rows[0].goods > 0 and rows[0].built == 0, "This week: one row, Renown from fights, goods gathered")
	# The timer shift.
	var shifter := _desk()
	var sgot := _record(shifter)
	_check(shifter.shift().yard == &"", "no shift to begin with")
	shifter.shift_start(&"work_quarry")
	var s: Dictionary = shifter.shift()
	_check(s.yard == &"work_quarry" and s.started == _clock[0] and s.ends == _clock[0] + 8 * 3600 and s.waiting == 0, "a shift runs up to 8 hours")
	_clock[0] += 3600
	_check(shifter.shift().waiting == 3600, "an hour is waiting")
	shifter.refresh()
	_check(sgot.size() == 1 and sgot[0].yard == &"work_quarry" and sgot[0].result.xp == 180 and shifter.shift().waiting == 0 and shifter.shift().yard == &"work_quarry", "a look pays the hour at 10% and the shift goes on")
	var stored := AccountStore.load_saved(PATH)
	_check(stored.trades.get("field_hand", 0) == 300 + 10 + 1 + 180 - 1 or stored.trades.get("field_hand", 0) > 480, "the shift's XP is the family's")
	_clock[0] += 600
	shifter.shift_stop()
	_check(sgot.size() == 2 and sgot[1].result.strokes == 300 and shifter.shift().yard == &"", "stopping pays and ends the shift")
	shifter.shift_start(&"work_farm")
	_clock[0] += 120
	var worker := _desk()
	var wgot := _record(worker)
	worker.stroke(&"work_lumber", false)
	worker.flush()
	_check(wgot.size() == 2 and wgot[0].yard == &"work_farm" and wgot[0].result.strokes == 60 and wgot[1].yard == &"work_lumber" and worker.shift().yard == &"", "hands-on work pays the shift and ends it")
	worker.shift_start(&"work_farm")
	worker.shift_start(&"work_quarry")
	_check(wgot.size() == 2 and worker.shift().yard == &"work_quarry", "a new shift replaces the old one")
	_clock[0] += 20 * 3600
	var late := _desk()
	var lgot := _record(late)
	late.refresh()
	_check(lgot.size() == 1 and lgot[0].result.strokes == 8 * 3600 / T.stroke_seconds and late.shift().yard == &"", "a shift left overnight is paid to its end only, when looked at")
	# The builder: time off the running order.
	var builder_account := AccountStore.load_saved(PATH)
	builder_account.realm.orders.append({"kind": "castle", "id": "farm", "level": 4, "plot": -1, "base": 900, "start": _clock[0] - 10,
		"end": _clock[0] + 5000, "paid": {"timber": 0, "stone": 0, "gold": 0}})
	AccountStore.save(builder_account, PATH)
	var hammer := _desk()
	var hgot := _record(hammer)
	var order := hammer.preview(&"work_build")
	_check(order.order_name == "Farm 4" and order.order_left == 5000, "the preview names the running order")
	for i in 5:
		hammer.stroke(&"work_build", false)
	hammer.flush()
	_check(hgot[0].result.seconds == 20 and hammer.preview(&"work_build").order_left == 4980 and hammer.level(&"builder") == 1 and hammer.level_progress(&"builder") == Vector2i(5, 150), "five strokes take 20 seconds off")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func _test_online() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for old in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + old))
	var rules: ServerRules = BASE_RULES.duplicate()
	rules.password_rounds = 20
	var server := ServerState.new(SaveStore.new(DIR), rules)
	server.kingdoms.clock = func() -> int: return _clock[0]
	var ask := func(op: Dictionary) -> Dictionary:
		var got := [{}]
		server.handle(op, func(a: Dictionary): got[0] = a)
		return got[0]
	var ann: Dictionary = ask.call({"op": "register", "email": "a@x.com", "name": "Ann", "password": "longpassword", "invite": server.ensure_bootstrap()})
	var bob: Dictionary = ask.call({"op": "register", "email": "b@x.com", "name": "Bob", "password": "longpassword",
		"invite": ask.call({"op": "make_access", "token": ann.token}).token})
	var code: String = ask.call({"op": "create_kingdom", "token": ann.token, "name": "Ember"}).code
	ask.call({"op": "join", "token": bob.token, "invite": ask.call({"op": "make_invite", "token": ann.token, "kingdom": code}).token})
	var make := func(token: String) -> TradeDesk:
		var desk := TradeDesk.new()
		desk.kingdom_code = code
		desk.clock = func() -> int: return _clock[0]
		desk.request = func(op: Dictionary, done: Callable):
			op["token"] = token
			server.handle(op, done)
		return desk
	var a: TradeDesk = make.call(ann.token)
	var b: TradeDesk = make.call(bob.token)
	_check(a.is_online() and a.level(&"field_hand") == 1, "an Online desk")
	var agot := _record(a)
	var bgot := _record(b)
	a.refresh()
	b.refresh()
	_check(a.shift().yard == &"" and a.week().is_empty(), "nothing yet this week")
	_clock[0] += 30
	for i in 15:
		a.stroke(&"work_farm", i % 3 == 0)
	_check(agot.is_empty(), "strokes wait for the report")
	_clock[0] += T.report_seconds
	a.stroke(&"work_farm", false)
	_check(agot.size() == 1 and agot[0].yard == &"work_farm" and agot[0].result.strokes == 16 and agot[0].result.xp == 16 and agot[0].result.renown > 0, "the report goes to the server and is paid")
	_check(a.level_progress(&"field_hand") == Vector2i(16, 150) and a.week().size() == 1 and a.week()[0].name == "Ann", "the family's XP and the week come back")
	_clock[0] += 20
	b.stroke(&"work_farm", false)
	b.flush()
	_check(bgot.size() == 1 and b.preview(&"work_farm").others == 1, "Ann worked the farm a moment ago: Bob has one friend")
	_check(bgot[0].result.renown > 0 and b.week().size() == 2, "...and the week has both")
	# The shift Online.
	a.shift_start(&"work_lumber")
	_check(a.shift().yard == &"work_lumber" and a.shift().ends == _clock[0] + 8 * 3600, "a shift Online")
	_clock[0] += 3600
	agot.clear()
	a.refresh()
	_check(agot.size() == 1 and agot[0].yard == &"work_lumber" and agot[0].result.xp == 180, "a look pays the shift")
	_clock[0] += 60
	a.shift_stop()
	_check(agot.size() == 2 and a.shift().yard == &"", "stop pays and ends")
	var other: TradeDesk = make.call(ann.token)
	other.refresh()
	_check(other.level_progress(&"field_hand").x == 16 + 180 + 30 or other.level(&"field_hand") >= 2, "another device of the account sees the same family XP")
