extends SceneTree
## The realm's money rule (docs/specs realm-map-step-1, requirement 11): a Kingdom holding `land` territories (the
## pay of the first ones the map offers, plain land first) fights one siege a day costing `lo` to `hi` gold in
## soldiers and collects once a day. Prints gold per day.
##   godot --headless --path . --script res://tools/realm_sim.gd -- land=3 lo=300 hi=800 days=7
## Target (Proposed): a plain territory pays about 600 a day against a siege of 300 to 800, so a Kingdom that holds
## its limit and fights once a day ends each day richer.

const R: RealmConfig = preload("res://data/kingdom/realm_config.tres")
const DAY := 86400


func _init() -> void:
	var o := {"land": 3, "lo": 300, "hi": 800, "days": 7}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2 and o.has(kv[0]):
			o[kv[0]] = maxi(int(kv[1]), 0)
	var s := RealmState.new()
	var treasury := 0
	var at := 0
	# take land in reach, plain kinds first, until `land` is held (the Keep is as high as it needs to be)
	while s.held_count() < int(o.land):
		var pick := -1
		for t in R.territory_count():
			if s.can_attack(t, 99, R) == "" and (pick < 0 or R.pay_of(t) < R.pay_of(pick)):
				pick = t
		if pick < 0:
			break
		s.begin_attack(pick, 99, R)
		s.end_attack(true, at, R)
	print("holding %d territories, %d gold an hour" % [s.held_count(), s.pay_per_hour(R)])
	var siege := (int(o.lo) + int(o.hi)) / 2
	for day in range(1, int(o.days) + 1):
		at += DAY
		var earned := s.collect(at, R)
		treasury += earned - siege
		print("day %d: earned %d, siege %d, net %d, treasury %d" % [day, earned, siege, earned - siege, treasury])
	var worst := int(o.hi)
	var plain := R.pay_per_hour * 24
	print("a plain territory earns %d a day against a siege of %d to %d (worst case net %d)" % [plain, o.lo, o.hi, plain - worst])
	quit(0)
