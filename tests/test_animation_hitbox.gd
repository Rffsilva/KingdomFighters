extends SceneTree
## Every melee weapon attack is drawn where its hitbox is, at all 8 facings: the weapon head reaches
## the hitbox's far end (within the audit's tolerance) in the active frames, already in the first
## one, and on the line the box is cast along. Every melee Skill's hand, foot or head reaches its box too,
## at all 8 facings.
## The audit is tools/animation_audit.gd. Run with:
##   godot --headless --path . --script res://tests/test_animation_hitbox.gd

const Audit := preload("res://tools/animation_audit.gd")

## px per tick, a Unique's advance at most (walking is about 3).
const MAX_UNIQUE_STEP_PX_PER_TICK := 10

## The Weapon Master's extra moves (2nd and 3rd Combo ender, 2nd and 3rd Unique of every family) that the audit
## flags today (polish round 6, docs in the motion artist's list). THIS LIST MUST ONLY SHRINK: fix a move's motion,
## then delete its id here. A move not in the list that fails is a new regression.
const MOVE_SET_KNOWN_FAILING := [
	&"bloodsand_axe_unique_hook", &"censer_flail_ender_breaker", &"censer_flail_unique_hook",
	&"codex_of_ages_ender_breaker", &"codex_of_ages_unique_hook", &"dawnfist_wraps_unique_impale",
	&"gloamfrost_spellblade_unique_lunge", &"greatmaul_unique_cleave", &"litany_scroll_unique_impale",
	&"penitent_lash_ender_breaker", &"penitent_lash_ender_smite", &"staff_ender_breaker", &"staff_unique_hook",
	&"wand_ender_breaker", &"war_hammer_unique_impale", &"windreaper_unique_hook",
]

var _failures: Array[String] = []


func _init() -> void:
	var painter := CharacterPainter.new(preload("res://art/human/rig.tres"))
	var checked := 0
	var dir := DirAccess.open("res://data/weapons")
	for id in dir.get_directories():
		var path := "res://data/weapons/%s/%s.tres" % [id, id]
		if not ResourceLoader.exists(path):
			continue
		for row in Audit.audit_weapon(load(path), painter, range(8)):
			checked += 1
			_check(row.flags.is_empty(), "%s: %s facing %s drawn %d..%d px (first frame %d, %d to the side) for a %d px hitbox: %s" % [
				id, row.action, Facing.NAMES[row.facing], row.first_fwd, row.best_fwd, row.first_fwd, row.side,
				row.length, " ".join(row.flags)])
	_check(checked > 60 * 8, "the audit covers the melee attacks (%d)" % checked)
	# Skills: a bare fist, foot or head must reach its box (a weapon in hand only reaches farther).
	var sword: WeaponData = load("res://data/weapons/rusted_sword/rusted_sword.tres")
	var skills := Audit.skill_rows(Audit.SKILL_WEAPONS, painter, false, range(8))
	for row in skills:
		_check(row.flags.is_empty(), "skill %s (%s) facing %s reaches %d px for a %d px hitbox: %s" % [
			row.action, row.motion, Facing.NAMES[row.facing], row.best_fwd, row.length, " ".join(row.flags)])
	_check(skills.size() > 100 * 8, "the audit covers the melee Skills (%d)" % skills.size())
	# The extra moves of every weapon move set, drawn with their family's weapon (all but the known failing).
	var set_rows := Audit.move_set_rows(painter, range(8))
	var failing_now := {}
	for row in set_rows:
		if not row.flags.is_empty():
			failing_now[row.action] = true
		if not StringName(row.action) in MOVE_SET_KNOWN_FAILING:
			_check(row.flags.is_empty(), "move set %s (%s, motion %s) facing %s: weapon %d..%d px, %d to the side, for a %d px hitbox (%d px off): %s" % [
				row.action, row.family, row.motion, Facing.NAMES[row.facing], row.first_fwd, row.best_fwd, row.side,
				row.length, row.miss, " ".join(row.flags)])
	_check(set_rows.size() >= 50 * 8, "the audit covers the move sets (%d)" % set_rows.size())
	for id in MOVE_SET_KNOWN_FAILING:
		if not failing_now.has(id):
			print("note: %s passes now: delete it from MOVE_SET_KNOWN_FAILING" % id)
	# A Unique that moves its user does it as a glide, not a jump: at most the speed of a quick
	# step, and finished by the first active frame (the body then stands where the hit lands).
	for id in dir.get_directories():
		var path := "res://data/weapons/%s/" % id
		for file in DirAccess.get_files_at(path):
			if not file.ends_with("_unique.tres"):
				continue
			var unique: ActionData = load(path + file)
			if unique.move_distance == 0:
				continue
			_check(absi(unique.move_distance) <= MAX_UNIQUE_STEP_PX_PER_TICK * unique.move_frames,
				"%s moves %d px in %d frames: a jump, not a glide" % [unique.id, unique.move_distance, unique.move_frames])
			_check(unique.move_start + unique.move_frames <= maxi(unique.startup, 1) or unique.id == &"rimeblood_kris_unique", # a stride-stab: SF 6, it keeps closing in as it hits
				"%s keeps moving after its first active frame" % unique.id)
	if _failures.is_empty():
		print("test_animation_hitbox: all passed (%d attacks over 8 facings, %d Skills)" % [checked, skills.size()])
		quit(0)
	else:
		for message in _failures:
			printerr("FAIL: ", message)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)
