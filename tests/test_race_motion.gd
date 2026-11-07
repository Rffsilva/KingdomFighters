extends SceneTree
## Every race's motion numbers (art only, art/style/races.tres) stay in a sane range, and the
## races that should move differently do: the monsters' share of the art revamp.

const LOOKS: RaceLooks = preload("res://art/style/races.tres")

func _initialize() -> void:
	var failures := 0
	for look in LOOKS.looks:
		var ok: bool = look.walk_bob_scale > 0.0 and look.walk_bob_scale <= 3.0 \
			and look.breathe_scale >= 0.0 and look.breathe_speed_scale > 0.0 \
			and look.lean_scale > 0.0 and look.windup_scale >= 1.0 and look.windup_scale <= 2.5 \
			and absf(look.hunch) <= 6.0 and look.skitter >= 0.0 and look.skitter <= 2.0 \
			and look.step_scale > 0.0 and look.step_scale <= 2.0 and look.rattle >= 0.0 and look.rattle <= 2.0
		if not ok:
			print("FAIL ", look.race_id, " motion numbers out of range")
			failures += 1
	# No two races share the same motion (a goblin must not stomp like a troll).
	var seen := {}
	for look in LOOKS.looks:
		var key := [look.walk_bob_scale, look.breathe_speed_scale, look.lean_scale, look.windup_scale,
			look.hunch, look.skitter]
		if seen.has(key):
			print("FAIL ", look.race_id, " moves like ", seen[key])
			failures += 1
		seen[key] = look.race_id
	var troll: RaceLook = null
	var goblin: RaceLook = null
	for look in LOOKS.looks:
		if look.race_id == &"troll":
			troll = look
		elif look.race_id == &"goblin":
			goblin = look
	if troll.walk_bob_scale <= goblin.walk_bob_scale * 1.3 and goblin.breathe_speed_scale <= troll.breathe_speed_scale:
		print("FAIL a troll should stomp harder and breathe slower than a goblin")
		failures += 1
	print("race motion: ", "ok" if failures == 0 else "%d failures" % failures)
	quit(1 if failures else 0)
