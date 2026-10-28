extends SceneTree
## Compares every melee weapon attack's hitbox with where the weapon is drawn, at facing E.
## For each attack it prints the hitbox's far end (px from the fighter's center) and the
## weapon head's forward reach and height (px above the feet) in the first and last active frame,
## and flags a weapon that is drawn short of or beyond its hitbox, or raised high in the strike.
##   godot --headless --path . --script res://tools/animation_audit.gd -- [weapon=<id>] [all=1] [csv=1]
## Needs no display. See tests/test_animation_hitbox.gd for the rules the data must keep.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const RIG: SpriteRig = preload("res://art/human/rig.tres")
const FEET := Vector2(100, 100)
const Y_SCALE := 0.8
## The weapon head must come within these percents of the hitbox's far end in the active frames.
const SHORT_PERCENT := 75
const LONG_PERCENT := 135

var painter := CharacterPainter.new(RIG)


func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var dir := DirAccess.open("res://data/weapons")
	var ids: Array = []
	for d in dir.get_directories():
		ids.append(d)
	ids.sort()
	for id in ids:
		if args.has("weapon") and args.weapon != id:
			continue
		var path := "res://data/weapons/%s/%s.tres" % [id, id]
		if not ResourceLoader.exists(path):
			continue
		for row in audit_weapon(load(path)):
			if args.has("all") or not row.flags.is_empty():
				print("%-20s %-28s SF%2d AF%2d  hitbox %3d  tip fwd %4d -> %4d (best %4d)  z %3d -> %3d  %s" % [
					id, row.action, row.startup, row.active, row.length,
					row.first_fwd, row.last_fwd, row.best_fwd, row.first_z, row.last_z, " ".join(row.flags)])
	quit()


## One row per melee attack of `w` (the Combo's three hits and the Unique).
static func audit_weapon(w: WeaponData, painter_in: CharacterPainter = null) -> Array:
	var painter := painter_in if painter_in else CharacterPainter.new(RIG)
	var rows: Array = []
	if w.is_shield or w.family_id() in RIG.books or w.family_id() in RIG.off_hand_held \
			or RIG.dangling.has(w.family_id()):
		return rows
	for a: ActionData in [w.light_attack, w.medium_attack, w.heavy_attack, w.unique]:
		if a == null or not a.has_melee_hitbox() or a.area_radius > 0 or a.projectile != null:
			continue
		var stats: FighterStats = PLAYER.duplicate()
		stats.weapon = w
		stats.off_hand = null
		var sim := CombatSim.new(CONFIG, 1)
		sim.add_fighter(stats, Vector2i.ZERO, 0)
		var f: FighterState = sim.fighters[0]
		for t in 30:
			sim.step([SimInput.new()] as Array[SimInput])
			painter.simulate(f, FEET, Y_SCALE, 0, sim.tick)
		sim._enter_action(f, a)
		var row := {"action": a.id, "startup": a.startup, "active": a.active,
			"length": f.stats.radius() + f.stats.scaled(a.reach), "flags": []}
		var first := Vector2.ZERO
		var last := Vector2.ZERO
		var best := -9999.0
		for t in a.startup + a.active:
			var tip := tip_of(painter, f, sim.tick + t + 1, w)
			if t == a.startup:
				first = tip
			last = tip
			if t >= a.startup:
				best = maxf(best, tip.x)
			sim.step([SimInput.new()] as Array[SimInput])
		row.first_fwd = int(first.x)
		row.last_fwd = int(last.x)
		row.first_z = int(first.y)
		row.last_z = int(last.y)
		row.best_fwd = int(best)
		if best < row.length * SHORT_PERCENT / 100.0:
			row.flags.append("SHORT")
		elif best > row.length * LONG_PERCENT / 100.0:
			row.flags.append("LONG")
		# The weapon is where the hit is the moment the hit can land, not swung there later.
		if first.x < row.length * SHORT_PERCENT / 100.0 and not row.flags.has("SHORT"):
			row.flags.append("LATE")
		rows.append(row)
	return rows


## The weapon head (forward px from the fighter's center, height px above the feet) in the
## pose the painter draws at `tick`.
static func tip_of(painter: CharacterPainter, f: FighterState, tick: int, w: WeaponData) -> Vector2:
	var posed: Dictionary = painter._posed(f, FEET, Y_SCALE, 0, tick)
	for arm: Dictionary in posed.arms:
		if painter._held_in(f, arm.side) != w:
			continue
		var tex: Texture2D = painter._texture(painter._facing_art(w))
		var behind := float(RIG.grip_behind.get(w.family_id(), 0.0))
		var length := (tex.get_height() * (1.0 - behind) if tex else 0.0) * RIG.art_scale
		var gripped: bool = painter._grips_with_both_hands(f)
		var aim: Vector3 = arm.weapon_3d
		if gripped:
			var motion: Dictionary = painter._motion_of(f)
			aim = (aim + arm.forward_3d * RIG.two_hand_level * float(motion.get("wrist", 1.0))).normalized()
		var tip: Vector3 = arm.shoulder_3d + arm.reach_3d * (RIG.two_hand_main_reach if gripped else 1.0) * 0.85 \
			+ aim * length
		# The fighter's step into the strike moves the whole drawing.
		return Vector2(tip.x + (posed.feet.x - FEET.x), tip.z)
	return Vector2.ZERO
