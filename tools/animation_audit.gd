extends SceneTree
## Compares every melee weapon attack's hitbox with where the weapon is drawn, at facing E.
## For each attack it prints the hitbox's far end (px from the fighter's center) and the
## weapon head's forward reach and height (px above the feet) in the first and last active frame,
## and flags a weapon that is drawn short of or beyond its hitbox, or raised high in the strike.
##   godot --headless --path . --script res://tools/animation_audit.gd -- [weapon=<id>] [all=1] [facings=1]
##   ... -- movesets=1 [family=<id>] [all=1] [facings=1]   (the Weapon Master's extra Combo enders and Uniques)
##   ... -- skills=1 [weapon=<id>] [projectiles=1] [facings=1] [all=1]   (the melee Skills instead of the weapon attacks)
## Needs no display. See tests/test_animation_hitbox.gd for the rules the data must keep.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const RIG: SpriteRig = preload("res://art/human/rig.tres")
const FEET := Vector2(100, 100)
const Y_SCALE := 0.8
## The weapon head must come within these percents of the hitbox's far end in the active frames.
const SHORT_PERCENT := 75
const LONG_PERCENT := 135
## Px the weapon head may stray from the box (or cone) sideways.
const SIDE_SLACK := 30
## A move whose hitbox reaches no more than this past the body.
const BODY_ONLY_REACH := 4
## A Skill's hitbox does not depend on the weapon in hand: it passes when one of these reaches it.
const SKILL_WEAPONS := ["fists", "rusted_sword", "spear", "bone_halberd", "greatmaul"]
## Px the drawing may move relative to the sim in one tick (the step into a strike, a hop).
const MAX_JUMP := 16.0
## Recovery frames a move needs for its step-in to ease out (shorter ones are chain links).
const MIN_EASE_RECOVERY := 6
## Blasts a caster fires from the weapon's tip: the effect, not the wand, fills the box. The dummy's strike is not a player move.
const BLASTS := [&"wand_heavy", &"staff_heavy", &"dummy_strike"]
## Px a hand may be past a projectile's spawn point.
const SPAWN_SLACK := 40

var painter := CharacterPainter.new(RIG)


func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if args.has("skills"):
		_print_skills(args)
		quit()
		return
	if args.has("movesets"):
		_print_move_sets(args)
		quit()
		return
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
		var facings: Array = range(8) if args.has("facings") else [0]
		for row in audit_weapon(load(path), painter, facings):
			if args.has("all") or not row.flags.is_empty():
				print("%-20s %-28s %-2s SF%2d AF%2d  hitbox %3d  tip fwd %4d -> %4d (best %4d) side %3d  z %3d -> %3d  %s" % [
					id, row.action, Facing.NAMES[row.facing], row.startup, row.active, row.length,
					row.first_fwd, row.last_fwd, row.best_fwd, row.side, row.first_z, row.last_z, " ".join(row.flags)])
	quit()


func _print_move_sets(args: Dictionary) -> void:
	var skipped: Array = []
	var rows := move_set_rows(painter, range(8) if args.has("facings") else [0], args.get("family", ""), skipped)
	var failed := 0
	for row in rows:
		if row.flags.is_empty():
			if args.has("all"):
				print("PASS %-20s %-34s %-6s %-30s %-2s margin %4d" % [row.family, row.action, row.kind, row.motion, Facing.NAMES[row.facing], row.miss])
			continue
		failed += 1
		print("FAIL %-20s %-34s %-6s %-30s %-2s miss %4d  SF%2d AF%2d hitbox %3d  tip fwd %4d -> %4d side %3d  %s" % [
			row.family, row.action, row.kind, row.motion, Facing.NAMES[row.facing], row.miss, row.startup, row.active, row.length,
			row.first_fwd, row.best_fwd, row.side, " ".join(row.flags)])
	for sk in skipped:
		if args.has("all"):
			print("SKIP %-20s %-34s %-6s %-30s (%s: not a melee box, nothing to compare)" % [sk.family, sk.action, sk.kind, sk.motion, sk.reason])
	print("move sets: %d skipped (area, projectile), %d moves audited, %d pass, %d fail" % [skipped.size(), rows.size(), rows.size() - failed, failed])


## One row per extra move of every weapon family's WeaponMoveSet (the 2nd and 3rd Combo ender and the 2nd and
## 3rd Unique; the first of each is the family's own move, audited with the weapon), per facing, drawn with the
## family's weapon in hand. Rows add family, kind ("ender" / "unique"), motion (the rig motion the move borrows)
## and weapon. Moves with no melee hitbox of their own (area, projectile) have no row.
static func move_set_rows(painter_in: CharacterPainter = null, facings: Array = [0], only_family := "", skipped: Array = []) -> Array:
	var painter := painter_in if painter_in else CharacterPainter.new(RIG)
	var index: WeaponMoveIndex = load("res://data/weapon_moves/index.tres")
	var weapons: Array = []
	var dir := DirAccess.open("res://data/weapons")
	for d in dir.get_directories():
		var path := "res://data/weapons/%s/%s.tres" % [d, d]
		if ResourceLoader.exists(path):
			weapons.append(load(path))
	var rows: Array = []
	for ms: WeaponMoveSet in index.sets:
		if only_family != "" and String(ms.family) != only_family:
			continue
		var w: WeaponData = null
		for c: WeaponData in weapons:
			if ms.fits(c):
				w = c
				break
		if w == null:
			continue
		for kind in ["ender", "unique"]:
			var moves: Array = ms.enders if kind == "ender" else ms.uniques
			for i in range(1, moves.size()):
				var a: ActionData = moves[i]
				if a == null or not a.has_melee_hitbox() or a.area_radius > 0 or a.projectile != null:
					if a != null:
						skipped.append({"family": String(ms.family), "action": a.id, "kind": kind,
							"motion": RIG.attack_motions.get(a.id, RIG.default_motion),
							"reason": "area" if a.area_radius > 0 else ("projectile" if a.projectile != null else "no melee hitbox")})
					continue
				for facing: int in facings:
					var row := audit_action(w, a, facing, painter)
					row.family = String(ms.family)
					row.kind = kind
					row.motion = RIG.attack_motions.get(a.id, RIG.default_motion)
					row.weapon = String(w.id)
					rows.append(row)
	return rows


func _print_skills(args: Dictionary) -> void:
	var id: String = args.get("weapon", "fists")
	var weapon: WeaponData = load("res://data/weapons/%s/%s.tres" % [id, id])
	# Without weapon=<id>: the best of SKILL_WEAPONS.
	for row in skill_rows([weapon] if args.has("weapon") else SKILL_WEAPONS, painter, args.has("projectiles"),
			range(8) if args.has("facings") else [0]):
		if args.has("all") or not row.flags.is_empty():
			print("%-34s %-4s %-14s SF%2d AF%2d  hitbox %3d  reached %4d -> %4d  %s" % [
				row.action, Facing.NAMES[row.facing], row.motion, row.startup, row.active, row.length,
				row.first_fwd, row.best_fwd, " ".join(row.flags)])


## Every melee Skill (Specials and Supers) facing east (or each of `facings`), with `weapon` in hand; with
## `projectiles` the ones that fire a projectile too, against its spawn point.
static func skill_rows(weapons: Array, painter: CharacterPainter, projectiles := false, facings: Array = [0]) -> Array:
	var rows: Array = []
	for folder in ["specials", "supers"]:
		var d := DirAccess.open("res://data/" + folder)
		var files := Array(d.get_files())
		files.sort()
		for fn: String in files:
			if not fn.ends_with(".tres"):
				continue
			var a = load("res://data/%s/%s" % [folder, fn])
			if a is ActionData and a.kind == ActionData.Kind.ATTACK and a.area_radius <= 0 \
					and RIG.attack_motions.get(a.id, "") != "dash":
				for facing: int in facings:
					if a.projectile == null and a.has_melee_hitbox():
						rows.append(_longest(a, weapons, painter, -1, facing))
					elif projectiles and a.projectile != null and not a.has_melee_hitbox():
						rows.append(_longest(a, weapons, painter, a.projectile, facing))
	return rows


## One row per melee attack of `w` (the Combo's three hits and the Unique) and per facing in
## `facings` (default: east only). `fwd` and `side` are measured along and across the sim's facing,
## so a diagonal facing is checked the way the hitbox is cast.
static func audit_weapon(w: WeaponData, painter_in: CharacterPainter = null, facings: Array = [0]) -> Array:
	var painter := painter_in if painter_in else CharacterPainter.new(RIG)
	var rows: Array = []
	if w.is_shield or w.family_id() in RIG.books or w.family_id() in RIG.off_hand_held:
		return rows
	for facing: int in facings:
		for a: ActionData in [w.light_attack, w.medium_attack, w.heavy_attack, w.unique]:
			if a == null or not a.has_melee_hitbox() or a.area_radius > 0 or a.projectile != null:
				continue
			rows.append(audit_action(w, a, facing, painter))
	return rows


static func audit_action(w: WeaponData, a: ActionData, facing: int, painter: CharacterPainter) -> Dictionary:
	var stats: FighterStats = PLAYER.duplicate()
	stats.weapon = w
	stats.off_hand = null
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(stats, Vector2i.ZERO, facing)
	var f: FighterState = sim.fighters[0]
	for t in 30:
		sim.step([SimInput.new()] as Array[SimInput])
		painter.simulate(f, FEET, Y_SCALE, 0, sim.tick)
	sim._enter_action(f, a)
	var length := f.stats.radius() + f.stats.scaled(a.reach)
	var half := f.stats.scaled(a.half_width)
	var cone := sim.cone_percent_of(a)
	var row := {"action": a.id, "facing": facing, "startup": a.startup, "active": a.active,
		"length": length, "flags": []}
	var first := Vector3.ZERO
	var last := Vector3.ZERO
	var best := -9999.0
	var worst_side := 0.0 # the weapon head's distance off the facing line when the hit lands
	for t in a.startup + a.active:
		var tip := tip_of(painter, f, sim.tick + t + 1, w)
		if t == a.startup:
			first = tip
		last = tip
		if t >= a.startup:
			best = maxf(best, tip.x)
		# The hit lands on the first active frame, so that is where the weapon must be in the box.
		if t == a.startup:
			worst_side = absf(tip.y)
		sim.step([SimInput.new()] as Array[SimInput])
	row.first_fwd = int(first.x)
	row.last_fwd = int(last.x)
	row.first_z = int(first.z)
	row.last_z = int(last.z)
	row.best_fwd = int(best)
	row.side = int(worst_side)
	row.jump = max_jump(a, w, facing, painter)
	if row.jump > MAX_JUMP:
		row.flags.append("JUMP")
	# A box that is no more than the body (a punch from inside the guard) has nothing to reach past.
	# A punch whose fist stops at the body's edge has nothing to reach past either.
	var reaches := a.reach > BODY_ONLY_REACH and not a.id in BLASTS and not (a.reach <= f.stats.radius() and best >= f.stats.radius() - 4)
	if best < length * SHORT_PERCENT / 100.0 and reaches:
		row.flags.append("SHORT")
	elif best > length * LONG_PERCENT / 100.0:
		row.flags.append("LONG")
	# The weapon is where the hit is the moment the hit can land, not swung there later.
	# (A lash cracks out after the hit lands on the screen's chain, so its first frame is not held to it.)
	if first.x < length * SHORT_PERCENT / 100.0 and not row.flags.has("SHORT") and reaches \
			and not RIG.dangling.has(w.family_id()):
		row.flags.append("LATE")
	# A weapon drawn well off to the side of the box (and its cone) at its far end.
	var allowed := maxf(half, best * cone / 100.0) + SIDE_SLACK
	# A lash's tip is a swinging chain drawn on the screen, so its side offset is not a box edge.
	if worst_side > allowed and not RIG.dangling.has(w.family_id()):
		row.flags.append("SIDE")
	# How far the weapon is from the hit area, in px: the worst of the shortfalls and excesses against
	# each rule's tolerance. Above 0 is a fail by that many px; below 0 is the margin to spare.
	var miss := -9999.0
	if reaches:
		miss = maxf(miss, length * SHORT_PERCENT / 100.0 - best)
		if not RIG.dangling.has(w.family_id()):
			miss = maxf(miss, length * SHORT_PERCENT / 100.0 - first.x)
	miss = maxf(miss, best - length * LONG_PERCENT / 100.0)
	if not RIG.dangling.has(w.family_id()):
		miss = maxf(miss, worst_side - allowed)
	miss = maxf(miss, row.jump - MAX_JUMP)
	row.miss = int(roundf(miss))
	return row


## The weapon head in the pose the painter draws at `tick`: x forward and y to the right of the
## fighter's facing (px from its center, on the floor), z above the feet.
static func tip_of(painter: CharacterPainter, f: FighterState, tick: int, w: WeaponData) -> Vector3:
	var posed: Dictionary = painter._posed(f, FEET, Y_SCALE, 0, tick)
	var facing: int = posed.facing
	painter._dir = painter.DIRECTIONS[facing][0]
	painter._mirror = -1.0 if painter.DIRECTIONS[facing][1] else 1.0
	for arm: Dictionary in posed.arms:
		if painter._held_in(f, arm.side) != w:
			continue
		if RIG.dangling.has(w.family_id()) and arm.has("chain"):
			return _chain_tip(arm, painter, posed, facing)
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
		# The fighter's step into the strike moves the whole drawing (screen offset, undone on the floor).
		var step: Vector2 = posed.feet - FEET
		var ground := Vector2(tip.x, tip.y) + Vector2(step.x, step.y / Y_SCALE)
		var fwd: Vector3 = arm.forward_3d
		var forward := Vector2(fwd.x, fwd.y)
		var right := Vector2(-forward.y, forward.x)
		return Vector3(ground.dot(forward), ground.dot(right), tip.z)
	return Vector3.ZERO


## The end of a whip's or flail's drawn chain, as tip_of reports a weapon head. The chain is a
## screen space line from the hand, so its tip is taken as the hand's floor position plus the
## chain's screen offset with the squash undone.
static func _chain_tip(arm: Dictionary, painter: CharacterPainter, posed: Dictionary, facing: int) -> Vector3:
	var chain: PackedVector2Array = arm.chain
	var delta: Vector2 = chain[chain.size() - 1] - arm.shoulder
	var step: Vector2 = posed.feet - FEET
	var ground := Vector2(arm.shoulder_3d.x, arm.shoulder_3d.y) + Vector2(delta.x, delta.y / Y_SCALE) \
		+ Vector2(step.x, step.y / Y_SCALE)
	var fwd: Vector3 = arm.forward_3d
	var forward := Vector2(fwd.x, fwd.y)
	var right := Vector2(-forward.y, forward.x)
	return Vector3(ground.dot(forward), ground.dot(right), arm.shoulder_3d.z)


## The farthest point the fighter's hands and kicking foot reach (px forward of the center,
## along the facing) during the active frames of the melee Skill `a`, bare handed or with the
## weapon the Skill asks for in hand. Compared with the hitbox like a weapon attack.
static func audit_skill(a: ActionData, facing: int, painter: CharacterPainter, weapon: WeaponData,
		spawn := -1) -> Dictionary:
	var stats: FighterStats = PLAYER.duplicate()
	stats.weapon = weapon
	stats.off_hand = null
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(stats, Vector2i.ZERO, facing)
	var f: FighterState = sim.fighters[0]
	for t in 30:
		sim.step([SimInput.new()] as Array[SimInput])
		painter.simulate(f, FEET, Y_SCALE, 0, sim.tick)
	sim._enter_action(f, a)
	var length := f.stats.radius() + f.stats.scaled(a.reach)
	if spawn >= 0:
		length = spawn
	var row := {"action": a.id, "facing": facing, "startup": a.startup, "active": a.active,
		"length": length, "flags": [], "projectile": spawn >= 0, "motion": RIG.attack_motions.get(a.id, RIG.default_motion)}
	var first := -9999.0
	var best := -9999.0
	for t in a.startup + a.active:
		var tick: int = sim.tick + t + 1
		var posed: Dictionary = painter._posed(f, FEET, Y_SCALE, 0, tick)
		var reached := -9999.0
		for arm: Dictionary in posed.arms:
			var fwd: Vector3 = arm.forward_3d
			var hand: Vector3 = arm.shoulder_3d + arm.reach_3d
			reached = maxf(reached, Vector2(hand.x, hand.y).dot(Vector2(fwd.x, fwd.y)))
		if not painter._motion_of(f).get("unarmed", false):
			reached = maxf(reached, tip_of(painter, f, tick, weapon).x)
		var lean: float = painter._motion_of(f).get("lean", 0.0)
		reached = maxf(reached, lean * 0.5)
		var kick: Dictionary = painter._kick_leg(f, posed.facing, FEET, Y_SCALE)
		if not kick.is_empty():
			# The foot's distance along the facing on the floor: its height above the floor
			# doesn't count and the screen's y is squashed by Y_SCALE (facing the camera the
			# screen length of a kick is much shorter than the distance it covers).
			var flat: Vector2 = kick.foot - kick.hip
			var along := Vector2(flat.x, (flat.y + kick.lift) / Y_SCALE)
			reached = maxf(reached, along.dot(Vector2(Facing.VECTORS[posed.facing]) / Facing.SCALE))
		var step: Vector2 = posed.feet - FEET
		var fv := Vector2(Facing.VECTORS[posed.facing]) / Facing.SCALE
		reached += Vector2(step.x, step.y / Y_SCALE).dot(fv)
		if t == a.startup:
			first = reached
		if t >= a.startup:
			best = maxf(best, reached)
		sim.step([SimInput.new()] as Array[SimInput])
	row.first_fwd = int(first)
	row.best_fwd = int(best)
	row.jump = max_jump(a, weapon, facing, painter)
	# A chain link with (almost) no recovery hands over to its next move, so the step-in has no frames
	# to ease out in: reported only for moves that end.
	if row.jump > MAX_JUMP and a.recovery >= MIN_EASE_RECOVERY \
			and not painter._motion_of(f).has("hop"):
		row.flags.append("JUMP")
	# A Skill's hitbox does not depend on the weapon in hand, so only a limb that stops short of it
	# is a mismatch; a longer weapon simply reaches past it. A projectile's spawn point is a spot,
	# so there the hand must be near it either way.
	# A box that is no more than the body has nothing to reach past; a move that backs away hits behind its step.
	if best < length * SHORT_PERCENT / 100.0 and (a.reach > BODY_ONLY_REACH or spawn >= 0) and a.move_distance >= 0:
		row.flags.append("SHORT")
	elif spawn >= 0 and best > length + SPAWN_SLACK:
		row.flags.append("LONG")
	return row


## The largest change in one tick of where the fighter is drawn relative to where it stands (the step
## into a strike, a hop), over the whole action: a pop here is the drawing jumping ahead of the sim.
static func max_jump(a: ActionData, w: WeaponData, facing: int, painter: CharacterPainter) -> float:
	var stats: FighterStats = PLAYER.duplicate()
	stats.weapon = w
	stats.off_hand = null
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(stats, Vector2i.ZERO, facing)
	var f: FighterState = sim.fighters[0]
	for t in 30:
		sim.step([SimInput.new()] as Array[SimInput])
		painter.simulate(f, FEET, Y_SCALE, 0, sim.tick)
	sim._enter_action(f, a)
	var previous := Vector2.ZERO
	var worst := 0.0
	for t in a.startup + a.active + a.recovery + 2:
		var posed: Dictionary = painter._posed(f, FEET, Y_SCALE, 0, sim.tick + t + 1)
		var offset: Vector2 = posed.feet - FEET
		if t > 0:
			worst = maxf(worst, (offset - previous).length())
		previous = offset
		sim.step([SimInput.new()] as Array[SimInput])
	return worst


## The farthest the strike step-in draws the fighter ahead of where it stands (px), over the action.
static func max_step(a: ActionData, w: WeaponData, facing: int, painter: CharacterPainter) -> float:
	var stats: FighterStats = PLAYER.duplicate()
	stats.weapon = w
	stats.off_hand = null
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(stats, Vector2i.ZERO, facing)
	var f: FighterState = sim.fighters[0]
	for t in 30:
		sim.step([SimInput.new()] as Array[SimInput])
		painter.simulate(f, FEET, Y_SCALE, 0, sim.tick)
	sim._enter_action(f, a)
	var worst := 0.0
	var fv := Vector2(Facing.VECTORS[facing]) / Facing.SCALE
	for t in a.startup + a.active + a.recovery + 2:
		var posed: Dictionary = painter._posed(f, FEET, Y_SCALE, 0, sim.tick + t + 1)
		var offset: Vector2 = posed.feet - FEET
		worst = maxf(worst, Vector2(offset.x, offset.y / Y_SCALE).dot(fv))
		sim.step([SimInput.new()] as Array[SimInput])
	return worst


## The Skill's row with the weapon (of `weapons`, ids or resources) that gets the head of it closest to its box.
static func _longest(a: ActionData, weapons: Array, painter: CharacterPainter, spawn, facing := 0) -> Dictionary:
	var best := {}
	for w in weapons:
		var weapon: WeaponData = w if w is WeaponData else load("res://data/weapons/%s/%s.tres" % [w, w])
		# A projectile's spawn is measured with the weapon's own offset (the hand it leaves from).
		var row := audit_skill(a, facing, painter, weapon, spawn if spawn is int else CombatSim.spawn_distance_of(weapon_stats(weapon), spawn))
		if best.is_empty() or row.best_fwd > best.best_fwd:
			best = row
	return best


## A fighter carrying `weapon`, for the spawn distance of its projectiles.
static func weapon_stats(weapon: WeaponData) -> FighterStats:
	var stats: FighterStats = PLAYER.duplicate()
	stats.weapon = weapon
	return stats
