extends SceneTree
## Every weapon's 3 hit Combo connects (2026-10-31): a target standing at a
## normal spacing is hit by hit 1, 2 and 3 in a row, whichever way the
## fighters face (all 8 facings), after the forward steps and the pushback of
## the hits before. Run with:
##   godot --headless --path . --script res://tests/test_combo_chain.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")

## Gaps (body edge to body edge) the target starts at: close, and far enough
## that hit 1 has to step in.
const GAPS := [10, 40, 55]
## Ticks after a hit lands that the player presses Combo again: early and late in the chain window.
const DELAYS := [1, 4, 8]
## Degrees the target stands off the facing's line (the Combo cone is 22).
const OFFSETS := [0, -20, 20]
## The soldiers' bows keep a ranged Combo; they are not a chain of strikes.
const SKIP := ["training_dummy", "bone_bow", "scrap_bow", "orc_hornbow", "troll_stakebow", "demon_hellbow", "drake_recurve"]

var _failures: Array[String] = []


func _init() -> void:
	var checked := 0
	var dirs := DirAccess.get_directories_at("res://data/weapons")
	dirs.sort()
	for id in dirs:
		var path := "res://data/weapons/%s/%s.tres" % [id, id]
		if id in SKIP or not ResourceLoader.exists(path):
			continue
		var w: WeaponData = load(path)
		if w.is_off_hand():
			continue
		for facing in Facing.COUNT:
			for gap in GAPS:
				for off in OFFSETS:
					for delay in DELAYS:
						checked += 1
						var hits := _chain_hits(w, facing, gap, off, delay)
						_check(hits == 3, "%s facing %s gap %d, %d deg off the line, pressed %d ticks after the hit: %d of 3 Combo hits connected" % [
							id, Facing.NAMES[facing], gap, off, delay, hits])
	var monk: FighterStats = load("res://data/presets/monk_dawnfist_wraps.tres")
	for rank in [FighterStats.Rank.NORMAL, FighterStats.Rank.CHAMPION, FighterStats.Rank.ELITE]:
		for facing in Facing.COUNT:
			for off in OFFSETS:
				var hits := _chain_hits(monk.weapon, facing, 10, off, 4, monk, rank)
				_check(hits == 3, "monk preset facing %s %d deg rank %d: %d of 3" % [Facing.NAMES[facing], off, rank, hits])
	_check(checked > 20 * 8, "the test covers the weapons (%d chains)" % checked)
	if _failures.is_empty():
		print("test_combo_chain: all passed (%d chains)" % checked)
		quit(0)
	else:
		for message in _failures:
			printerr("FAIL: ", message)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)


## Presses Combo, then again `delay` ticks after each hit, and returns how many hits landed on the target.
func _chain_hits(w: WeaponData, facing: int, gap: int, off_deg := 0, delay := 4, preset: FighterStats = null, rank := FighterStats.Rank.NORMAL) -> int:
	var sim := CombatSim.new(CONFIG)
	var player: FighterStats = (preset if preset else PLAYER).duplicate()
	player.weapon = w
	player.off_hand = null
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.rank = rank
	dummy.ai_attack_interval = 0
	var v := Facing.VECTORS[facing]
	if off_deg != 0:
		var r := Vector2(v).rotated(deg_to_rad(off_deg))
		v = Vector2i(roundi(r.x), roundi(r.y))
	var dist := PLAYER.body_radius + DUMMY.body_radius + gap
	var pos := Vector2i(v.x * dist / Facing.SCALE, v.y * dist / Facing.SCALE)
	sim.add_fighter(player, Vector2i(0, 0), facing)
	sim.add_fighter(dummy, pos, (facing + 4) % 8)
	var hits := 0
	var last_hit := -99
	for t in 240:
		var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
		inputs[0].normal = t == 0 or (hits > 0 and t == last_hit + delay)
		sim.step(inputs)
		for e in sim.events:
			if e.type == "hit" and e.get("target", -1) == 1 and e.get("attacker", -1) == 0:
				hits += 1
				last_hit = t
		if hits >= 3:
			break
	return hits
