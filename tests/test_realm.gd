extends SceneTree
## Headless test for the realm's rules (docs/specs realm-map-step-1): the map data, reach, the land limit, the attack
## lock, chests settled by time, collecting, the news and the save. Run with:
##   godot --headless --path . --script res://tests/test_realm.gd

const R: RealmConfig = preload("res://data/kingdom/realm_config.tres")
const HOUR := 3600

var _failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _initialize() -> void:
	_test_config()
	_test_reach()
	_test_attack()
	_test_chests()
	_test_news()
	_test_save()
	if _failures.is_empty():
		print("test_realm: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: ", f)
		quit(1)


## Takes `t` the way a siege does.
func _take(s: RealmState, t: int, keep: int, at: int) -> void:
	_check(s.begin_attack(t, keep, R) == "", "begin %d" % t)
	s.end_attack(true, at, R)


func _test_config() -> void:
	_check(R.territory_count() == 36, "36 territories")
	_check(R.lands.size() == 6 and R.land_races.size() == 6, "six lands")
	_check(R.lands == ["scrapmoor", "barrowfields", "warcamp", "deepmoss", "ember_marches", "cinderspine"], "land order")
	var seen := {}
	for i in 36:
		var t := R.territory(i)
		_check(int(t.id) == i, "id %d" % i)
		_check(R.land_of(i) == R.lands[i / 6], "land of %d" % i)
		_check((R.kind_of(i) == "capital") == (i % 6 == 5), "capital is index 5 of %d" % i)
		_check(R.threat_of(i) >= 1 and R.threat_of(i) <= 5, "threat range %d" % i)
		_check(not R.is_capital(i) or R.threat_of(i) == 5, "capital threat 5")
		_check(t.pos is Vector2i and t.pos.x >= 0 and t.pos.x <= 1600 and t.pos.y >= 0 and t.pos.y <= 900, "pos in map %d" % i)
		for n in R.neighbours_of(i):
			_check(R.neighbours_of(int(n)).has(i), "symmetric %d-%d" % [i, n])
			_check(int(n) != i, "no self neighbour")
		seen[R.kind_of(i)] = true
	for k in ["farmland", "forest", "hills", "market_town", "shrine", "capital"]:
		_check(seen.has(k), "kind " + k)
	# connected
	var reached := {0: true}
	var queue := [0]
	while not queue.is_empty():
		var u: int = queue.pop_back()
		for n in R.neighbours_of(u):
			if not reached.has(int(n)):
				reached[int(n)] = true
				queue.append(int(n))
	_check(reached.size() == 36, "the map is connected")
	var rim_threat := 0
	for t in R.home_touches:
		rim_threat = maxi(rim_threat, R.threat_of(int(t)))
	_check(rim_threat == 1 and not R.home_touches.is_empty(), "the home site touches the rim (threat 1)")
	_check(R.pay_of(0) == 25 and R.pay_of(3) == 50 and R.pay_of(5) == 100, "pay 25, market town 50, capital 100")
	_check(R.chest_hours == 24 and R.chest_cap(0) == 600, "chest holds 24 hours")
	_check(R.land_limit(0) == 2 and R.land_limit(1) == 3 and R.land_limit(10) == 12, "land limit 2 + Keep")


func _test_reach() -> void:
	var s := RealmState.new()
	var far := 17
	_check(s.can_attack(far, 1, R) == "not_adjacent", "far land not reachable")
	var near := int(R.home_touches[0])
	_check(s.can_attack(near, 1, R) == "", "home site reaches its land")
	_check(s.can_attack(-1, 1, R) == "not_adjacent" and s.can_attack(99, 1, R) == "not_adjacent", "bad ids")
	_take(s, near, 1, 100)
	var next := -1
	for n in R.neighbours_of(near):
		if not R.home_touches.has(int(n)):
			next = int(n)
			break
	_check(next >= 0 and s.can_attack(next, 5, R) == "", "held land reaches its neighbours")
	_check(s.can_attack(near, 5, R) == "own", "own")


func _test_attack() -> void:
	var s := RealmState.new()
	var a := int(R.home_touches[0])
	var b := int(R.home_touches[1])
	_check(s.begin_attack(a, 1, R) == "", "begin")
	_check(s.attacking == a, "locked")
	_check(s.can_attack(b, 1, R) == "attacking", "one attack at a time")
	_check(s.end_attack(false, 50, R) == a and s.attacking == -1 and not s.is_held(a), "a loss keeps the land")
	_check(s.news.is_empty(), "a loss logs nothing")
	_check(s.end_attack(true, 50, R) == -1, "no attack, nothing ended")
	_check(s.begin_attack(a, 1, R) == "", "begin again")
	_check(s.end_attack(true, 60, R) == a and s.is_held(a) and s.held_count() == 1, "a win takes the land")
	# the land limit: Keep 1 holds 3
	_take(s, b, 1, 70)
	var c := -1
	for h in [a, b]:
		for n in R.neighbours_of(h):
			if not s.is_held(int(n)):
				c = int(n)
	_take(s, c, 1, 80)
	_check(s.held_count() == 3, "three at Keep 1")
	var d := -1
	for n in R.neighbours_of(c):
		if not s.is_held(int(n)):
			d = int(n)
	_check(s.can_attack(d, 1, R) == "limit", "limit at Keep 1")
	_check(s.can_attack(d, 2, R) == "", "Keep 2 lifts it")


func _test_chests() -> void:
	var s := RealmState.new()
	var a := int(R.home_touches[0])
	_take(s, a, 1, 1000)
	_check(s.waiting() == 0, "a new chest is empty")
	s.settle(1000 + HOUR, R)
	_check(s.waiting() == 25, "25 gold after an hour")
	s.settle(1000 + HOUR + 1800, R)
	_check(s.waiting() == 37, "half an hour more, whole gold")
	s.settle(1000 + 100 * HOUR, R)
	_check(s.waiting() == R.chest_cap(a), "the chest stops at 24 hours")
	# a market town pays double
	var t := RealmState.new()
	t.held = [3]
	t.chest_at[3] = 0
	t.settle(HOUR, R)
	_check(t.waiting() == 50, "market town 50 an hour")
	t.held.append(5)
	t.chest_at[5] = 0
	t.settle(2 * HOUR, R)
	_check(int(t.chest_gold[5]) == 200 and t.pay_per_hour(R) == 150, "capital 100 an hour")
	# collecting
	var gold := s.collect(1000 + 100 * HOUR, R)
	_check(gold == 600 and s.waiting() == 0, "collect takes it all")
	_check(s.collect(1000 + 100 * HOUR, R) == 0, "nothing twice")
	# settling in small steps equals one big step
	var u := RealmState.new()
	u.held = [0]
	u.chest_at[0] = 0
	for i in range(1, 11):
		u.settle(i * 1000, R)
	_check(int(u.chest_gold[0]) == 25 * 10000 / HOUR, "small steps lose no gold")


func _test_news() -> void:
	var s := RealmState.new()
	var a := int(R.home_touches[0])
	_take(s, a, 1, 10)
	s.collect(10 + 2 * HOUR, R)
	_check(s.news.size() == 2 and s.news[0].kind == "taken" and s.news[0].territory == a and s.news[0].at == 10, "taken logged")
	_check(s.news[1].kind == "collected" and s.news[1].gold == 50, "collected logged")
	for i in 40:
		s.collect(10 + (3 + i) * HOUR, R)
	_check(s.news.size() == 30, "news capped at 30")
	_check(s.news.back().kind == "collected", "newest last")


func _test_save() -> void:
	var s := RealmState.new()
	var a := int(R.home_touches[0])
	_take(s, a, 1, 5)
	s.settle(5 + 3 * HOUR, R)
	s.begin_attack(int(R.home_touches[1]), 1, R)
	var d := s.to_dict()
	var back := RealmState.from_dict(JSON.parse_string(JSON.stringify(d)))
	_check(back.held == s.held and back.waiting() == s.waiting() and back.attacking == s.attacking, "round trip through JSON")
	_check(back.news == s.news or back.news.size() == s.news.size(), "news kept")
	back.settle(5 + 5 * HOUR, R)
	_check(back.waiting() == 125, "the clock carries on after loading")
	_check(RealmState.from_dict({}).held.is_empty(), "empty save")
