extends SceneTree
## Headless test for the Steward's advice (RealmAdvice, realm map step 2): the single best thing to do now, in order,
## and that it changes nothing. Run with:
##   godot --headless --path . --script res://tests/test_realm_advice.gd

const CFG: RealmConfig = preload("res://data/kingdom/realm_config.tres")
const HOUR := 3600
const RICH := {"gold": 100000, "food": 500, "timber": 500, "stone": 500}
const POOR := {"gold": 0, "food": 0, "timber": 0, "stone": 0}

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _initialize() -> void:
	_test_order()
	_test_defend()
	_test_collect()
	_test_walls()
	_test_yield()
	_test_attack_and_order()
	_test_helpers()
	if _failures.is_empty():
		print("test_realm_advice: OK")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


## A realm holding `ids` (all Hold 60, chests empty) and, when given, a raid on `raided` landing in 8 hours.
func _realm(ids: Array, raided := -1) -> RealmState:
	var r := RealmState.new()
	for id in ids:
		r.held.append(int(id))
		r.chest_gold[int(id)] = 0
		r.chest_at[int(id)] = 0
		r.hold[int(id)] = 60
	if raided >= 0:
		r.raid = {"territory": raided, "from": 1, "threat": CFG.threat_of(raided), "strength": CFG.strength_of(CFG.threat_of(raided)),
			"announced_at": 0, "lands_at": 8 * HOUR, "begun_at": -1}
	return r


func _best(r: RealmState, keep: int, stores: Dictionary, now := 0) -> Dictionary:
	return RealmAdvice.best(r, CFG, keep, stores, now)


func _test_order() -> void:
	var r := _realm([0, 4])
	r.set_track(0, "fort", 1)
	r.set_track(4, "fort", 1)
	var before := r.to_dict()
	var a := _best(r, 4, RICH)
	_check(r.to_dict() == before, "the advice changes nothing")
	_check(["kind", "territory", "track", "line", "button"].all(func(k): return a.has(k)), "an answer has kind, territory, track, line and button")
	# Everything in order: nothing to do, a line says so.
	var calm := _best(r, 0, POOR)
	_check(calm.kind == "none" and calm.line == "The realm is in order." and calm.button == "", "all held, walls up, nothing to spend: the realm is in order")


func _test_defend() -> void:
	var r := _realm([0, 4], 0)
	var a := _best(r, 4, RICH)
	_check(a.kind == "defend" and a.territory == 0, "a raid that the land would not hold against: defend it")
	_check(a.line.contains("Farmland in Scrapmoor") and a.line.contains("8 h 0 m"), "...and the line names the land and the time")
	r.set_track(0, "fort", 1)
	_check(_best(r, 4, RICH).kind != "defend", "a land that holds itself needs no defending")
	r.set_track(0, "fort", 0)
	r.raid.lands_at = 100
	_check(_best(r, 4, RICH, 200).kind != "defend", "a raid that has landed cannot be defended")
	r.raid.lands_at = 8 * HOUR
	r.raid.begun_at = 50
	_check(_best(r, 4, RICH, 60).kind != "defend", "nor one already being played")
	r.raid.begun_at = -1
	r.chest_gold[0] = CFG.chest_cap(0)
	_check(_best(r, 4, RICH).kind == "defend", "defending comes before collecting")


func _test_collect() -> void:
	var r := _realm([0, 4])
	r.set_track(0, "fort", 1)
	r.set_track(4, "fort", 1)
	var cap := CFG.chest_cap(0) + CFG.chest_cap(4)
	r.chest_gold[0] = cap / 2
	_check(_best(r, 4, RICH).kind != "collect", "chests half full are not enough")
	r.chest_gold[0] = cap / 2 + 1
	var a := _best(r, 4, RICH)
	_check(a.kind == "collect" and a.button == "Collect", "over half full: collect")
	r.set_track(4, "fort", 0)
	_check(_best(r, 4, RICH).kind == "collect", "collecting comes before building walls")


func _test_walls() -> void:
	# 0 has no defence, 4 has a garrison of 1: the weakest border land is 0.
	var r := _realm([0, 4])
	r.set_track(4, "garrison", 1)
	var a := _best(r, 4, RICH)
	_check(a.kind in ["fort", "garrison"] and a.territory == 0 and a.track == a.kind, "walls go to the weakest border land")
	_check(a.kind == "fort", "...Fort first when it buys as much defence for the gold")
	# Inner land is never advised: 0 touches 1, 4 and 5; hold them all except the home side.
	var inner := _realm([0, 1, 4, 5, 3, 2])
	var b := _best(inner, 5, RICH)
	_check(b.territory != 0 or b.kind not in ["fort", "garrison"], "inner land (all its neighbours held) is not walled")
	# The Keep caps a track: at Keep 1 a land with Fort 1 on threat 2 land is walled with Garrison instead.
	var k := _realm([0, 1])
	k.set_track(0, "fort", 1)
	k.set_track(1, "fort", 1)
	var c := _best(k, 1, RICH)
	_check(c.kind == "garrison" and c.territory == 1, "the Keep caps Fort: the Garrison is advised")
	# Nothing can be bought: save for it, never "in order".
	var d := _best(k, 1, POOR)
	_check(d.kind == "save" and d.territory == 1 and d.button != "", "a weak border that cannot be walled yet is saved for, not called in order")
	# Gold short but goods fine also saves.
	var e := _best(r, 4, {"gold": 100, "food": 500, "timber": 500, "stone": 500})
	_check(e.kind == "save", "too little gold: save")


func _test_yield() -> void:
	var r := _realm([0, 3])
	r.set_track(0, "fort", 1)
	r.set_track(3, "fort", 1)
	var a := _best(r, 4, RICH)
	_check(a.kind == "yield" and a.territory == 3 and a.track == "yield", "the Yield that pays most more is raised: the market town")
	_check(a.line.contains("gold more an hour"), "...with the gain in the line")
	var gain: int = RealmAdvice.gives(r, CFG, 3, "yield").gold
	_check(gain == CFG.pay_with(3, 1, false) - CFG.pay_with(3, 0, false) and gain > RealmAdvice.gives(r, CFG, 0, "yield").gold, "gives() reads the sim's numbers")
	_check(RealmAdvice.gives(r, CFG, 0, "yield").goods == {"food": 3}, "farmland's first Yield makes Food")
	# Not affordable: the next thing is taking land.
	var poor := _best(r, 4, {"gold": 450, "food": 500, "timber": 500, "stone": 500})
	_check(poor.kind != "yield", "a Yield that cannot be paid is not advised")


func _test_attack_and_order() -> void:
	var r := _realm([0])
	r.set_track(0, "fort", 1)
	var a := _best(r, 4, POOR)
	_check(a.kind == "attack" and a.territory == 4 and a.button == "Open card", "with the realm walled and nothing to spend: take the easiest land (threat 1)")
	_check(CFG.threat_of(a.territory) == 1, "...the easiest in reach")
	var limit := _best(r, 0, POOR)
	_check(limit.kind == "attack", "under the land limit (2 at Keep 0) land can still be taken")
	var full := _realm([0, 4])
	full.set_track(0, "fort", 1)
	full.set_track(4, "fort", 1)
	_check(_best(full, 0, POOR).kind == "none", "at the land limit there is nothing to take")
	r.attacking = 4
	_check(_best(r, 4, POOR).kind != "attack", "a fight on already: nothing to take")


func _test_helpers() -> void:
	_check(RealmAdvice.time_text(5 * HOUR + 12 * 60) == "5 h 12 m", "time text: hours and minutes")
	_check(RealmAdvice.time_text(12 * 60) == "12 m" and RealmAdvice.time_text(20) == "under a minute" and RealmAdvice.time_text(-5) == "under a minute", "time text: minutes, then under a minute")
	var r := _realm([0])
	_check(RealmAdvice.upgrade_reason(r, CFG, 4, RICH, 0, "yield") == "", "affordable: no reason")
	_check(RealmAdvice.upgrade_reason(r, CFG, 4, POOR, 0, "yield") == "gold", "gold first")
	_check(RealmAdvice.upgrade_reason(r, CFG, 4, {"gold": 10000, "timber": 0}, 0, "yield") == "goods" and RealmAdvice.short_good(r, CFG, {"gold": 10000, "timber": 0}, 0, "yield") == "timber", "goods, and which")
	_check(RealmAdvice.upgrade_reason(r, CFG, 4, RICH, 9, "yield") == "not_held" and RealmAdvice.upgrade_reason(r, CFG, 4, RICH, 0, "moat") == "track", "not held, unknown track")
	r.set_track(0, "fort", 5)
	_check(RealmAdvice.upgrade_reason(r, CFG, 9, RICH, 0, "fort") == "max", "max")
	r.set_track(0, "fort", 2)
	_check(RealmAdvice.upgrade_reason(r, CFG, 2, RICH, 0, "fort") == "keep", "the Keep caps")
	_check(RealmAdvice.holds_itself(r, CFG, 0), "Fort 2 holds threat 1 land")
