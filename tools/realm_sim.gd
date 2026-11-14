extends SceneTree
## The realm's money rule (docs/specs realm-map-step-1 requirement 11, step 2 requirement 6): a Kingdom holding `land`
## territories (the first ones the map offers, plain land first) fights one siege a day costing `lo` to `hi` gold and
## collects once a day. Prints gold per day, then step 2: income and upgrade payback by stage (Keep level 1 to 5),
## a kept realm against a neglected one over `days` days, and a week away.
##   godot --headless --path . --script res://tools/realm_sim.gd -- land=3 lo=300 hi=800 days=14 keep=3
## Target (Proposed): a held, kept realm earns more a day than a day's war costs at every stage, each Yield level pays
## itself back in about four days, and Fort and Garrison cost less than the land they protect earns in a week.

const R: RealmConfig = preload("res://data/kingdom/realm_config.tres")
const K: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
const C: CastleConfig = preload("res://data/kingdom/castle_config.tres")
const DAY := 86400
const HOUR := 3600


func _init() -> void:
	var o := {"land": 3, "lo": 300, "hi": 800, "days": 14, "keep": 3}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2 and o.has(kv[0]):
			o[kv[0]] = maxi(int(kv[1]), 0)
	_step_one(o)
	_stages(o)
	_kept_vs_neglected(o)
	quit(0)


## Takes `count` territories the way a Kingdom grows: plain pay first, always in reach.
func _grow(s: RealmState, count: int, at: int) -> void:
	while s.held_count() < count:
		var pick := -1
		for t in R.territory_count():
			if s.can_attack(t, 99, R) == "" and (pick < 0 or R.pay_of(t) < R.pay_of(pick)):
				pick = t
		if pick < 0:
			break
		s.begin_attack(pick, 99, R)
		s.end_attack(true, at, R)


func _step_one(o: Dictionary) -> void:
	var s := RealmState.new()
	var treasury := 0
	var at := 0
	_grow(s, int(o.land), at)
	print("holding %d territories, %d gold an hour" % [s.held_count(), s.pay_per_hour(R)])
	var siege := (int(o.lo) + int(o.hi)) / 2
	for day in range(1, 4):
		at += DAY
		var earned := s.collect(at, R)
		treasury += earned - siege
		print("day %d: earned %d, siege %d, net %d, treasury %d" % [day, earned, siege, earned - siege, treasury])


## Per stage (Keep level L holds 2 + L territories, every track at level L): gold a day, goods a day, the cost and
## payback of the next Yield level, and what Fort and Garrison at L cost against a week of the land they protect.
func _stages(o: Dictionary) -> void:
	print("\nstage (Keep L): land, gold/day plain -> with Yield L, goods/day, Yield L payback days, Fort+Garrison L cost vs a week's pay of the land, rule")
	for level in range(1, 6):
		var s := RealmState.new()
		_grow(s, R.land_limit(level), 0)
		var base := 0
		var upgraded := 0
		var goods := 0
		var plain := 0
		for t in s.held:
			base += R.pay_of(int(t)) * 24
			upgraded += R.pay_with(int(t), level, false) * 24
			plain = maxi(plain, R.pay_of(int(t)) * 24)
			for g in R.yield_goods(int(t), level).values():
				goods += int(g) * 24
		# the Yield level reached at this stage, on a plain territory (the worst case for payback)
		var cost := R.track_cost("yield", level)
		var worth := int(cost.get("gold", 0)) + int(cost.get("timber", 0))
		var gain := R.pay_with(0, level, false) * 24 - R.pay_with(0, level - 1, false) * 24
		var payback := float(worth) / float(maxi(gain, 1))
		var wall := 0
		for track in ["fort", "garrison"]:
			var c := R.track_cost(track, level)
			wall += int(c.get("gold", 0)) + int(c.get("timber", 0)) + int(c.get("stone", 0)) + int(c.get("food", 0))
		var week := plain * 7
		var ok_money := base > int(o.hi) and payback <= 4.5
		print("L%d: %2d land, %5d -> %5d, %4d, %.1f days, %5d vs %5d, %s" % [level, s.held_count(), base, upgraded, goods, payback, wall, week, "ok" if ok_money else "CHECK"])


## A real Kingdom for `days` days: the kept realm buys upgrades each day (walls and garrison toward the neighbours'
## threat, then Yield), the neglected one never does. Both fight a siege a day. Then each is left for a week.
func _kept_vs_neglected(o: Dictionary) -> void:
	var siege := (int(o.lo) + int(o.hi)) / 2
	var days := int(o.days)
	print("\n%d days, Keep %d, %d land, siege %d a day; treasury / land held at the end of each day" % [days, int(o.keep), R.land_limit(int(o.keep)), siege])
	var kept := _start(o)
	var lazy := _start(o)
	var line := ""
	for day in range(1, days + 1):
		var at := day * DAY
		for k in [kept, lazy]:
			k.realm_collect("sim", at, R, K, C)
			k.treasury = maxi(k.treasury - siege, 0)
		_tend(kept, at)
		line += "d%d %d/%d vs %d/%d" % [day, kept.treasury, kept.map.held_count(), lazy.treasury, lazy.map.held_count()]
		line += "\n" if day % 3 == 0 else ", "
	print(line.strip_edges())
	print("after %d days: kept holds %d, neglected holds %d; kept treasury %d, neglected %d" % [days, kept.map.held_count(), lazy.map.held_count(), kept.treasury, lazy.treasury])
	# a week away: nobody collects or plays, only the walls and the clock
	var away_at := days * DAY + 7 * DAY
	kept.realm_settle(away_at, R, C)
	lazy.realm_settle(away_at, R, C)
	print("a week away: kept holds %d (Hold %s), neglected holds %d" % [kept.map.held_count(), _holds(kept), lazy.map.held_count()])
	print("kept tracks ", kept.map.tracks, " governors ", kept.map.governors.keys())
	var chests := kept.map.waiting()
	print("the kept realm's chests wait with %d gold; raids beaten/lost while away: %s" % [chests, _raid_count(kept)])


func _start(o: Dictionary) -> KingdomState:
	var k := KingdomState.new()
	k.buildings["keep"] = int(o.keep)
	for b in ["farm", "lumber_camp", "quarry", "storehouse"]:
		k.buildings[b] = int(o.keep)
	k.treasury = 2500
	k.sworn = {"a": [JSON.stringify({"name": "A1"}), JSON.stringify({"name": "A2"})], "b": [JSON.stringify({"name": "B1"}), JSON.stringify({"name": "B2"})]}
	k.goods = {"food": 400, "timber": 400, "stone": 400}
	k.realm_settle(0, R, C)
	_grow(k.map, R.land_limit(int(o.keep)), 0)
	return k


## The Steward's rule, simply: Yield first (it pays back in days), then the border land with the thinnest defence gets
## a governor, then the Fort or Garrison it lacks, never spending below two sieges of reserve.
func _tend(k: KingdomState, at: int) -> void:
	var cap := maxi(k.keep_level(), 1)
	var reserve := 1100
	var guard := 0
	while guard < 200:
		guard += 1
		var done := false
		var worst := -1
		var low := 1 << 30
		for t in k.map.held:
			var need := R.strength_of(_neighbour_threat(k.map, int(t)))
			var key := k.map.hold_of(int(t)) + (0 if int(k.map.raid.get("territory", -1)) == int(t) else 1000)
			if need > 0 and k.map.defence_of(int(t), R) < need and key < low:
				low = key
				worst = int(t)
		if worst >= 0:
			if not k.map.governors.has(worst) and _post(k, worst, at):
				done = true
			else:
				var track := "fort" if k.map.track_level(worst, "fort") <= k.map.track_level(worst, "garrison") else "garrison"
				if _buy(k, worst, track, at, reserve):
					done = true
		for t in k.map.held:
			if not done and k.map.track_level(int(t), "yield") < cap and _buy(k, int(t), "yield", at, reserve):
				done = true
		if not done:
			break


func _buy(k: KingdomState, t: int, track: String, at: int, reserve: int) -> bool:
	var next := k.map.track_level(t, track) + 1
	if int(R.track_cost(track, next).get("gold", 0)) + reserve > k.treasury:
		return false
	return k.realm_upgrade(t, track, "sim", at, R, K, C) == ""


## Stations a free sworn fighter (two members, two each) on `t`.
func _post(k: KingdomState, t: int, at: int) -> bool:
	for m in ["a", "b"]:
		for c in k.sworn_of(m):
			if k.realm_govern(t, m, c, at, R, C) == "":
				return true
	return false


func _neighbour_threat(s: RealmState, t: int) -> int:
	var worst := 0
	for n in R.neighbours_of(t):
		if not s.is_held(int(n)):
			worst = maxi(worst, R.threat_of(int(n)))
	return mini(worst, 5)


func _holds(k: KingdomState) -> String:
	var parts: Array[String] = []
	for t in k.map.held:
		parts.append(str(k.map.hold_of(int(t))))
	return "/".join(parts)


func _raid_count(k: KingdomState) -> String:
	var beaten := 0
	var lost := 0
	for e in k.map.news:
		beaten += 1 if e.kind == "beaten" else 0
		lost += 1 if e.kind == "lost_raid" else 0
	return "%d/%d" % [beaten, lost]
