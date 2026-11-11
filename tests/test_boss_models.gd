extends SceneTree
## Every boss has a model of its own (Ricardo 2026-11-07, "all bosses should be unique"): no two bosses share an armor
## piece's art or a weapon's art, every one of those has its art on disk, and every boss has a body folder of its own
## (art/human/<unit id>/, tools/lowpoly/boss_bodies.py and troll_boss_bodies.py) . Run with:
##   godot --headless --path . --script res://tests/test_boss_models.gd

var _failures: Array[String] = []


func _init() -> void:
	var seen := {}
	var count := 0
	for file in DirAccess.get_files_at("res://data/units"):
		if not file.ends_with(".tres"):
			continue
		var u: UnitData = load("res://data/units/" + file)
		if u == null or u.category != UnitData.Category.BOSS:
			continue
		count += 1
		var id := String(u.id)
		_check(ResourceLoader.exists("res://art/human/%s/arm.png" % id) or ResourceLoader.exists("res://art/human/%s/arm_skin.png" % id),
			"%s has no body of its own (art/human/%s)" % [id, id])
		_check(ResourceLoader.exists("res://art/human/%s/body_S.png" % id), "%s has no body_S" % id)
		for slot in ["helm", "gloves", "chest", "pants"]:
			var piece: ArmorData = u.get(slot)
			if piece == null:
				continue
			var art := String(piece.art_folder())
			_claim(seen, "armor:" + art, id)
			_check(DirAccess.dir_exists_absolute("res://art/armor/%s" % art), "%s: no art for %s" % [id, art])
		# A build of its own (art review 2026-11-10): no two bosses of a race stand with the same width and height.
		var build: Dictionary = CharacterPainter.boss_build(u)
		_check(not build.is_empty(), "%s has no build in data/boss_builds.json" % id)
		if not build.is_empty():
			var w0: float = build.get("width", 1.0)
			var h0: float = build.get("height", 1.0)
			_check(w0 >= 0.8 and w0 <= 1.45 and h0 >= 0.85 and h0 <= 1.2, "%s: build out of range" % id)
			_check(not CharacterPainter.boss_stance(u).is_empty(), "%s has no stance in data/boss_builds.json" % id)
			_check((CharacterPainter._boss_hold(u).get("pose", Vector3.ZERO) as Vector3) != Vector3.ZERO, "%s: its stance has no weapon hold" % id)
			if id != "orc_twin":
				_claim(seen, "build:%s:%.2f:%.2f" % [id.get_slice("_", 0), w0, h0], id)
		if u.weapon != null:
			var w := String(u.weapon.id)
			_claim(seen, "weapon:" + w, id)
			# Skrabba fights with her hands, which the scene draws as units of their own (skrabba_hand): she holds nothing.
			if not ["hoard_mother_hands"].has(w):
				_check(DirAccess.dir_exists_absolute("res://art/weapons/%s" % w), "%s: no art for weapon %s" % [id, w])
	_check(count >= 45, "found the bosses (%d)" % count)
	# Race Fighters and mini-bosses are not the crowd either (2026-11-11): a frame of its own for each Fighter, no
	# two of a race alike, and a bigger one for a soldier that guards a side room's gold.
	var frames := {}
	var fighters := 0
	for race in ["goblin", "skeleton", "orc", "troll", "demon", "dragonkin"]:
		for f in RaceFighters.of_race(StringName(race)):
			fighters += 1
			var stats := FighterStats.new()
			stats.race_fighter = f.id
			var frame: Dictionary = CharacterPainter.side_build(stats)
			_check(not frame.is_empty(), "%s has no frame in data/boss_builds.json" % f.id)
			if not frame.is_empty():
				var fw: float = frame.get("width", 1.0)
				var fh: float = frame.get("height", 1.0)
				_check(fw >= 0.85 and fw <= 1.2 and fh >= 0.9 and fh <= 1.12, "%s: frame out of range" % f.id)
				_claim(frames, "frame:%s:%.2f:%.2f" % [race, fw, fh], String(f.id))
	_check(fighters == 24, "found the Race Fighters (%d)" % fighters)
	var guard := FighterStats.new()
	guard.unit = load("res://data/units/champion.tres")
	_check(CharacterPainter.side_build(guard).is_empty() and not CharacterPainter.is_mini_boss(guard), "a Champion of the crowd keeps its rank's frame")
	guard.drop_coins = 10
	var big: Dictionary = CharacterPainter.side_build(guard)
	_check(CharacterPainter.is_mini_boss(guard) and big.get("width", 1.0) > 1.0 and big.get("height", 1.0) > 1.0, "a mini-boss stands bigger")
	if _failures.is_empty():
		print("test_boss_models: all passed (%d bosses)" % count)
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _claim(seen: Dictionary, key: String, id: String) -> void:
	if seen.has(key):
		_failures.append("%s and %s share %s" % [seen[key], id, key])
	else:
		seen[key] = id


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
