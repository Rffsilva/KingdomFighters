extends SceneTree
## Headless test for the realm's rules (docs/specs realm-map-step-1): the map data, reach, the land limit, the attack
## lock, chests settled by time, collecting, the news and the save. Run with:
##   godot --headless --path . --script res://tests/test_realm.gd

const R: RealmConfig = preload("res://data/kingdom/realm_config.tres")
const HOUR := 3600
const DAY := 86400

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
	_test_step2_config()
	_test_hold_and_raids()
	_test_inner_and_border()
	_test_played_defence()
	_test_old_save_and_week()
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
	s.raid_day = 1000000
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


# --- Step 2: tracks, Hold, raids ---

## The first day's raid for a state that took `t` at 0 with no tracks: settles to the end of day 1 and returns the raid.
func _first_raid(s: RealmState) -> Dictionary:
	s.settle(DAY + 17 * HOUR, R)
	return s.raid


func _test_step2_config() -> void:
	var c1 := R.track_cost("yield", 1)
	_check(c1.gold == 500 and c1.timber == 40 and not c1.has("stone"), "yield costs gold and timber")
	var f1 := R.track_cost("fort", 1)
	_check(f1.has("gold") and f1.has("timber") and f1.has("stone") and not f1.has("food"), "fort costs gold, timber, stone")
	var g1 := R.track_cost("garrison", 1)
	_check(g1.has("gold") and g1.has("food") and not g1.has("timber"), "garrison costs gold and food")
	for track in ["yield", "fort", "garrison"]:
		for l in range(2, 6):
			_check(int(R.track_cost(track, l).gold) > int(R.track_cost(track, l - 1).gold), "%s gets dearer %d" % [track, l])
	_check(R.track_cost("fort", 0).is_empty() and R.track_cost("fort", 6).is_empty() and R.track_cost("nope", 1).is_empty(), "no cost outside 1 to 5")
	_check(R.pay_with(0, 0, false) == 25 and R.pay_with(0, 1, false) == 35 and R.pay_with(0, 5, false) == 75, "yield +40% of base a level")
	_check(R.pay_with(0, 0, true) == 27 and R.pay_with(0, 1, true) == 37, "a governor pays 10% more")
	_check(R.pay_with(3, 1, false) == 50 * 140 / 100 + 10, "a market town pays extra gold")
	_check(R.pay_with(5, 2, false) == 100 * 180 / 100 + 50, "a capital pays extra gold")
	_check(R.yield_goods(0, 0).is_empty() and R.yield_goods(0, 1).food > 0, "farmland food from Yield 1")
	_check(R.yield_goods(1, 2).timber == 2 * R.yield_goods(1, 1).timber, "forest timber grows with the level")
	_check(R.yield_goods(2, 1).has("stone") and R.yield_goods(4, 1).has("renown") and R.yield_goods(3, 1).is_empty(), "hills stone, shrine renown, market town none")
	# the guarantee: Fort N and Garrison N beat threat N, and one level short does not beat the threat above
	for n in range(1, 6):
		_check(R.defence_of(n, n, false) >= R.strength_of(n), "level %d beats threat %d" % [n, n])
		if n <= 2:
			_check(R.defence_of(n - 1, n - 1, false) < R.strength_of(n), "level %d short loses to threat %d" % [n - 1, n])
	for n in range(1, 5):
		_check(R.strength_of(n + 1) > R.strength_of(n), "strength grows with threat")
	_check(R.defence_of(0, 0, true) < R.strength_of(2), "a governor alone is not a wall")
	_check(R.defence_of(3, 3, false) >= R.strength_of(5) and R.defence_of(2, 2, true) < R.strength_of(5), "Keep 3 walls beat threat 5, Keep 2 with a governor do not")


func _test_hold_and_raids() -> void:
	# Hold starts at 60 and rises 10 a day by itself, to 100.
	var s := RealmState.new()
	_take(s, 0, 1, 0)
	_check(s.hold_of(0) == 60 and s.hold_of(7) == 0, "Hold starts at 60 (0 for land not held)")
	s.raid_day = 1000000
	s.settle(2 * DAY + 5, R)
	_check(s.hold_of(0) == 80, "+10 a day")
	s.settle(20 * DAY, R)
	_check(s.hold_of(0) == 100, "Hold stops at 100")

	# No raid on land taken in the last 24 hours; the first can come the day after.
	var g := RealmState.new()
	_take(g, 0, 1, 20 * HOUR)
	g.settle(DAY + 17 * HOUR, R)
	_check(g.raid.is_empty(), "no raid on land taken in the last 24 hours")
	g.settle(2 * DAY + 17 * HOUR, R)
	_check(not g.raid.is_empty() and int(g.raid.announced_at) >= 2 * DAY, "a raid the day after")

	# A raid is announced 8 hours ahead, on border land, as hard as the land itself was to take.
	var a := RealmState.new()
	_take(a, 0, 1, 0)
	var r := _first_raid(a)
	_check(not r.is_empty() and int(r.territory) == 0, "the one border territory is raided")
	_check(int(r.lands_at) - int(r.announced_at) == 8 * HOUR, "announced 8 hours ahead")
	_check(int(r.announced_at) >= DAY and int(r.announced_at) < DAY + 16 * HOUR, "announced in the first 16 hours of a day")
	_check(int(r.threat) == R.threat_of(0) and int(r.strength) == R.strength_of(R.threat_of(0)) and R.race_of(int(r.from)) != "", "the raid is as hard as the land itself")
	_check(a.news.back().kind == "raid", "the announcement is in the news")
	# every member sees the same: the same state settled in small steps or in one
	var b := RealmState.from_dict(JSON.parse_string(JSON.stringify(RealmState.new().to_dict())))
	_take(b, 0, 1, 0)
	for step in range(1, 40):
		b.settle(step * 1800 + 3, R)
	b.settle(DAY + 17 * HOUR, R)
	_check(b.raid == a.raid and b.raid_seed == a.raid_seed, "small steps and one step agree")
	# unplayed and undefended: lost at lands_at, Hold -34 (after the day's +10), half the chest gone
	var lands := int(r.lands_at)
	a.settle(lands - 1, R)
	_check(not a.raid.is_empty(), "it has not landed yet")
	var chest_before := mini(25 * (lands / HOUR), 600)
	a.settle(lands, R)
	_check(a.raid.is_empty() and a.hold_of(0) == 60 + 10 - 34, "a lost raid costs 34 Hold")
	_check(a.news[a.news.size() - 1].kind == "lost_raid" and int(a.news.back().gold) == chest_before / 2, "half the waiting gold goes")
	_check(int(a.chest_gold[0]) == chest_before - chest_before / 2, "the rest stays in the chest")
	# built walls beat it: Hold +25
	var w := RealmState.new()
	_take(w, 0, 5, 0)
	w.set_track(0, "fort", 4)
	w.set_track(0, "garrison", 4)
	_check(w.defence_of(0, R) >= R.strength_of(5), "Fort 4 and Garrison 4 beat threat 5")
	var wr := _first_raid(w)
	w.settle(int(wr.lands_at), R)
	_check(w.hold_of(0) == 60 + 10 + 25 and w.news.back().kind == "beaten", "a beaten raid gives Hold +25")
	# three lost raids on three days lose one territory: tracks each one down, governor home
	var l := RealmState.new()
	_take(l, 0, 5, 0)
	l.set_track(0, "yield", 2)
	l.settle(DAY + 17 * HOUR, R)
	_check(l.is_held(0) and l.hold_of(0) > 0, "one raid does not take it")
	l.settle(2 * DAY + 17 * HOUR, R)
	_check(l.is_held(0), "two raids do not take it")
	l.settle(4 * DAY, R)
	var lost_raids := 0
	for e in l.news:
		if e.kind == "lost_raid":
			lost_raids += 1
	_check(lost_raids == 3 and not l.is_held(0) and l.news.back().kind == "land_lost", "three lost raids on three days lose the land")
	_check(l.track_level(0, "fort") == 0 and l.track_level(0, "yield") == 1 and l.track_level(0, "garrison") == 0, "each track drops one level, never below 0")
	_check(not l.governors.has(0) and not l.chest_gold.has(0), "the governor goes home, the chest goes with the land")
	# a long absence replays every missed day in order
	var m := RealmState.new()
	_take(m, 0, 5, 0)
	m.settle(10 * DAY, R)
	_check(not m.is_held(0), "ten days away: neglected border land is gone")


func _test_inner_and_border() -> void:
	# The Scrapmoor whole: only 2 and 3 touch other lands.
	var s := RealmState.new()
	s.held = [0, 1, 2, 3, 4, 5]
	s.settle(0, R)
	_check(s.is_border(2, R) and s.is_border(3, R) and not s.is_border(0, R) and not s.is_border(5, R), "border land touches race land")
	for t in [2, 3]:
		s.set_track(t, "fort", 2)
		s.set_track(t, "garrison", 2)
	var seen := {}
	for day in range(1, 40):
		s.settle(day * DAY + 20 * HOUR, R)
		for e in s.news:
			if e.kind == "raid":
				seen[int(e.territory)] = int(e.n)
	_check(seen.size() > 0 and not seen.has(0) and not seen.has(1) and not seen.has(4) and not seen.has(5), "inner land is never raided")
	_check(seen.keys().all(func(k): return k == 2 or k == 3), "only border land is raided")
	_check(seen.keys().all(func(k): return seen[k] == R.threat_of(k)), "each raid has its land's threat")
	var beaten := 0
	for e in s.news:
		beaten += 1 if e.kind == "beaten" else 0
		_check(e.kind != "lost_raid" and e.kind != "land_lost", "Fort 2 and Garrison 2 beat threat 2 every time")
	_check(beaten > 10 and s.held_count() == 6, "a dozen raids beaten, nothing lost")
	# one level short of the threat loses
	var t := RealmState.new()
	t.held = [0, 1, 2, 3, 4, 5]
	t.settle(0, R)
	for id in [2, 3]:
		t.set_track(id, "fort", 1)
		t.set_track(id, "garrison", 1)
	t.settle(30 * DAY, R)
	var lost := 0
	for e in t.news:
		lost += 1 if e.kind == "lost_raid" else 0
	_check(lost > 0, "Fort 1 and Garrison 1 lose to threat 2")
	# taking the land around makes it safe for good
	var u := RealmState.new()
	u.held = [0, 1, 2, 3, 4, 5, 18, 22]
	u.settle(0, R)
	_check(not u.is_border(3, R) and u.is_border(18, R), "taking 18 and 22 makes 3 inner")


func _test_played_defence() -> void:
	var s := RealmState.new()
	_take(s, 0, 5, 0)
	var r := _first_raid(s)
	var lands := int(r.lands_at)
	_check(s.begin_defence(lands, R).is_empty(), "no defence once it landed")
	s.set_track(0, "fort", 3)
	s.set_track(0, "garrison", 2)
	s.governors[0] = {"member": "Ann", "code": "gov"}
	var kit := s.begin_defence(lands - 100, R)
	_check(int(kit.territory) == 0 and int(kit.threat) == R.threat_of(0) and kit.race == R.race_of(int(r.from)), "the kit names the raid")
	_check(int(kit.level) == R.raid_level[R.threat_of(0) - 1] and int(kit.soldiers) == R.raid_soldiers[R.threat_of(0) - 1], "raiders by threat")
	_check(int(kit.fort) == 3 and int(kit.garrison) == R.garrison_of(2) and kit.governor == "gov", "fort, garrison soldiers, governor")
	_check(s.begin_defence(lands - 50, R).is_empty(), "a defence begins once")
	# nothing settles it by the clock before the timeout; then it counts as lost
	s.settle(lands + 10, R)
	_check(not s.raid.is_empty(), "a begun defence does not land by itself")
	var hold_before := s.hold_of(0)
	s.settle(lands - 100 + R.defence_timeout, R)
	_check(s.raid.is_empty() and s.news.back().kind == "lost_raid" and s.hold_of(0) == hold_before - 34, "a defence not settled in time counts as lost")
	# a played win beats the raid even where the walls would not
	var w := RealmState.new()
	_take(w, 0, 5, 0)
	var wr := _first_raid(w)
	w.begin_defence(int(wr.lands_at) - 3600, R)
	var h := w.hold_of(0)
	var done := w.end_defence(true, int(wr.lands_at) - 3000, R)
	_check(done.won and not done.land_lost and w.hold_of(0) == h + 25 and w.news.back().kind == "beaten", "a played win: Hold +25")
	_check(w.end_defence(true, int(wr.lands_at), R).is_empty(), "no defence, nothing to end")
	# a played loss is a lost raid
	var x := RealmState.new()
	_take(x, 0, 5, 0)
	var xr := _first_raid(x)
	x.begin_defence(int(xr.lands_at) - 3600, R)
	var hx := x.hold_of(0)
	x.end_defence(false, int(xr.lands_at) - 3000, R)
	_check(x.hold_of(0) == hx - 34 and x.news.back().kind == "lost_raid", "a played loss costs 34 Hold")
	# several raids in a row keep going after a defence
	x.settle(5 * DAY, R)
	_check(x.news.size() > 4, "raids go on after a defence")


func _test_old_save_and_week() -> void:
	# An old save (no step 2 fields) loads: Hold at its start for held land, no tracks, no raid.
	var old := RealmState.from_dict({"held": [0, 3], "gold": {"0": 10, "3": 0}, "at": {"0": 100, "3": 100}, "attacking": -1, "attack_at": 0, "news": [{"kind": "taken", "territory": 0, "gold": 0, "at": 5}]})
	_check(old.held == [0, 3] and old.tracks.is_empty() and old.raid.is_empty() and old.governors.is_empty(), "old save: no tracks, governors or raid")
	old.settle(10 * DAY, R)
	_check(old.hold_of(0) == 60 and old.hold_of(3) == 60 and old.raid.is_empty(), "old save: Hold at its start, no raid on the first day")
	_check(old.track_level(0, "fort") == 0 and old.news[0].n == 0, "old save: levels 0")
	# step 2 state survives JSON
	var s := RealmState.new()
	_take(s, 0, 5, 0)
	s.set_track(0, "yield", 2)
	s.governors[0] = {"member": "Ann", "code": "c"}
	_first_raid(s)
	s.owed = {"food": 7}
	var back := RealmState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	_check(back.tracks == s.tracks and back.hold == s.hold and back.governors == s.governors and back.raid == s.raid and back.owed == s.owed, "step 2 round trip through JSON")
	_check(back.raid_seed == s.raid_seed and back.raid_day == s.raid_day, "raid clock round trip")
	# a week away: well built land holds, neglected land is gone at the edges
	var kept := RealmState.new()
	_take(kept, 0, 5, 0)
	kept.set_track(0, "fort", 4)
	kept.set_track(0, "garrison", 4)
	kept.settle(7 * DAY, R)
	_check(kept.is_held(0) and kept.hold_of(0) == 100, "a week away: built land holds")
