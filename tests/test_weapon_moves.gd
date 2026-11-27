extends SceneTree
## Headless tests for weapon customization (2026-11-03,
## docs/design/weapon-customization.md): 3 Combo enders and 3 Uniques per
## weapon family, unlocked by weapon mastery and equipped at the Weapon Master;
## nothing picked plays as before.
## Run with: godot --headless --path . --script res://tests/test_weapon_moves.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")

var _failures: Array[String] = []


func _init() -> void:
	var tests: Array[Callable] = [
		test_every_family_has_a_move_set,
		test_defaults_are_the_weapons_own_moves,
		test_enders_keep_the_combo_box_and_chain,
		test_every_new_move_hits_a_dummy,
		test_new_combo_chain_still_lands_three_hits,
		test_moves_are_about_equally_strong,
		test_every_new_move_has_a_motion,
		test_new_moves_move_and_sound_on_their_own,
		test_mastery_ranks_unlock_in_order,
		test_picks_need_their_unlock,
		test_nothing_picked_keeps_the_weapon,
		test_bake_swaps_the_heavy_and_the_unique,
		test_hits_earn_mastery,
		test_recommended_takes_the_newest,
		test_picks_and_mastery_are_saved,
		test_weapon_master_is_a_courtyard_stop,
	]
	for t in tests:
		t.call()
	if _failures.is_empty():
		print("All %d tests passed." % tests.size())
		quit(0)
	else:
		for m in _failures:
			printerr("FAIL: ", m)
		quit(1)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)


## The 20 main hand families: the tier 2 weapon of each.
func _families() -> Array[WeaponData]:
	var out: Array[WeaponData] = []
	for w in CATALOG.weapons:
		if w.tier == 2 and w.unique != null and not w.soldier_unit:
			out.append(w)
	return out


func _new_moves(ms: WeaponMoveSet) -> Array[ActionData]:
	var out: Array[ActionData] = []
	for i in [1, 2]:
		out.append(ms.ender(i))
		out.append(ms.unique(i))
	return out


func _sheet_with(w: WeaponData, points := 0) -> CharacterSheet:
	var c := CharacterSheet.new()
	c.name = "Tester"
	c.weapons[0] = w
	c.weapons_chosen = true
	var ms := WeaponMastery.set_for(w)
	if ms and points > 0:
		c.weapon_mastery[String(ms.family)] = points
	return c


## A shield weapon's Y is the Block (trinity step 4b), so its Unique is tested on a copy without the shield.
func _sim_with(w: WeaponData, gap: int) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.weapon = w
	if w.shield:
		player.weapon = w.duplicate()
		player.weapon.shield = false
		player.weapon.defense = null
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	var d := player.body_radius + dummy.body_radius + gap
	sim.add_fighter(dummy, Vector2i(d, 0), 4)
	return sim


func test_every_family_has_a_move_set() -> void:
	var families := _families()
	_check(families.size() == 20, "20 families (got %d)" % families.size())
	var ids := {}
	var names := {}
	for w in families:
		var ms := WeaponMastery.set_for(w)
		_check(ms != null, "%s has a move set" % w.display_name)
		if ms == null:
			continue
		_check(ms.enders.size() == 3 and ms.uniques.size() == 3, "%s: 3 enders and 3 Uniques" % w.display_name)
		_check(ms.ender_purposes.size() == 3 and ms.unique_purposes.size() == 3, "%s: a purpose for each" % w.display_name)
		for a in _new_moves(ms):
			_check(a != null, "%s: every move loads" % w.display_name)
			if a == null:
				continue
			_check(not ids.has(a.id), "%s is a move of its own" % a.id)
			_check(not names.has(a.display_name), "%s: a name no other move has" % a.display_name)
			ids[a.id] = true
			names[a.display_name] = true


## Every tier of a family finds the same set; Fists and off hands find none.
func test_defaults_are_the_weapons_own_moves() -> void:
	for w in CATALOG.weapons:
		if w.soldier_unit or w.unique == null:
			continue
		var ms := WeaponMastery.set_for(w)
		if ms == null:
			continue
		_check(ms.ender(0) == w.heavy_attack, "%s: the first ender is its heavy" % w.display_name)
		_check(ms.unique(0) == w.unique, "%s: the first Unique is its Unique" % w.display_name)
	_check(WeaponMastery.set_for(CONFIG.default_weapon) == null, "the Fists have no move set")


func test_enders_keep_the_combo_box_and_chain() -> void:
	var sim := CombatSim.new(CONFIG)
	for w in _families():
		var ms := WeaponMastery.set_for(w)
		for i in [1, 2]:
			var e := ms.ender(i)
			var h := w.heavy_attack
			_check(e.reach == h.reach and e.half_width == h.half_width, "%s keeps the weapon's one box" % e.id)
			_check(sim.cone_percent_of(e) == sim.cone_percent_of(h), "%s keeps the Combo's cone" % e.id)
			_check(e.gatling_slot == h.gatling_slot, "%s is the chain's third hit" % e.id)
			_check(w.medium_attack.hitstun >= e.startup + 2,
				"%s: the medium's hitstun covers its startup (%d vs %d)" % [e.id, w.medium_attack.hitstun, e.startup])


func test_every_new_move_hits_a_dummy() -> void:
	for w in _families():
		var ms := WeaponMastery.set_for(w)
		for a in _new_moves(ms):
			var copy: WeaponData = w.duplicate()
			copy.unique = a
			var sim := _sim_with(copy, 20)
			var before := sim.fighters[1].health_milli
			for t in a.startup + a.active + a.recovery + 60:
				var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
				inputs[0].unique = t == 0
				sim.step(inputs)
			_check(sim.fighters[1].health_milli < before, "%s hits a dummy 20 px away" % a.id)


## With an ender equipped the Combo chain is still a true 3 hit combo.
func test_new_combo_chain_still_lands_three_hits() -> void:
	for w in _families():
		var ms := WeaponMastery.set_for(w)
		for i in [1, 2]:
			var copy: WeaponData = w.duplicate()
			copy.heavy_attack = ms.ender(i)
			var sim := _sim_with(copy, 10)
			var hits := 0
			var last := -99
			for t in 240:
				var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
				inputs[0].normal = t == 0 or (hits > 0 and t == last + 4)
				sim.step(inputs)
				for e in sim.events:
					if e.type == "hit" and e.get("target", -1) == 1 and e.get("attacker", -1) == 0:
						hits += 1
						last = t
				if hits >= 3:
					break
			_check(hits >= 3, "%s with %s: the chain lands 3 hits (%d)" % [w.display_name, ms.ender(i).id, hits])


## Equally strong, different purposes: damage per frame of each new move is
## within a band of its family default's (Proposed: 55% to 160%).
func test_moves_are_about_equally_strong() -> void:
	for w in _families():
		var ms := WeaponMastery.set_for(w)
		for kind in [&"ender", &"unique"]:
			var base: ActionData = ms.ender(0) if kind == &"ender" else ms.unique(0)
			var base_rate := _rate(base)
			for i in [1, 2]:
				var a: ActionData = ms.ender(i) if kind == &"ender" else ms.unique(i)
				var r := _rate(a) * 100.0 / maxf(base_rate, 0.001)
				_check(r >= 55.0 and r <= 160.0, "%s is about as strong as %s (%d%%)" % [a.id, base.id, int(r)])


func _rate(a: ActionData) -> float:
	var hits := 1
	if a.rehit_interval > 0:
		hits = maxi(1, a.active / a.rehit_interval)
	return float(a.damage_percent * hits) / float(a.startup + a.active + a.recovery)


func test_every_new_move_has_a_motion() -> void:
	var rig: Resource = load("res://art/human/rig.tres")
	for w in _families():
		for a in _new_moves(WeaponMastery.set_for(w)):
			var motion: String = rig.attack_motions.get(a.id, "")
			_check(motion != "" and rig.motions.has(motion), "%s has an arm motion (%s)" % [a.id, motion])


## Each new move has an arm motion of its own (not its heavy's or Unique's) that
## differs from the one it came from, and a sound of its own kind.
func test_new_moves_move_and_sound_on_their_own() -> void:
	var rig: Resource = load("res://art/human/rig.tres")
	var map: SoundMap = load("res://data/audio/sound_map.tres")
	for w in _families():
		var ms := WeaponMastery.set_for(w)
		for kind in [&"ender", &"unique"]:
			var base: ActionData = ms.ender(0) if kind == &"ender" else ms.unique(0)
			for i in range(1, 3):
				var a: ActionData = ms.ender(i) if kind == &"ender" else ms.unique(i)
				var motion: String = rig.attack_motions.get(a.id, "")
				_check(motion == "move_" + String(a.id), "%s has a motion of its own (%s)" % [a.id, motion])
				_check(rig.motions.get(motion, {}) != rig.motions.get(rig.attack_motions.get(base.id, ""), {}),
					"%s moves differently from %s" % [a.id, base.id])
				_check(SoundMap.move_kind(a.id) != &"" and map.pitch_for(a) != 1.0,
					"%s has a pitch of its kind" % a.id)
			_check(map.pitch_for(base) == 1.0, "%s keeps its pitch" % base.id)


func test_mastery_ranks_unlock_in_order() -> void:
	var w := _families()[0]
	var ms := WeaponMastery.set_for(w)
	_check(WeaponMastery.rank(_sheet_with(w), ms) == 0, "a new character has rank 0")
	_check(WeaponMastery.unlocked(_sheet_with(w), ms, &"ender", 0), "the defaults are always unlocked")
	_check(not WeaponMastery.unlocked(_sheet_with(w), ms, &"ender", 1), "the second ender waits for rank 1")
	var r1 := _sheet_with(w, WeaponMastery.RANKS[0])
	_check(WeaponMastery.rank(r1, ms) == 1, "rank 1 at %d points" % WeaponMastery.RANKS[0])
	_check(WeaponMastery.unlocked(r1, ms, &"ender", 1), "rank 1 unlocks the second ender")
	_check(not WeaponMastery.unlocked(r1, ms, &"unique", 1), "rank 1 does not unlock the second Unique")
	var top := _sheet_with(w, WeaponMastery.RANKS[-1])
	for i in 3:
		_check(WeaponMastery.unlocked(top, ms, &"ender", i) and WeaponMastery.unlocked(top, ms, &"unique", i),
			"the last rank unlocks everything (%d)" % i)


func test_picks_need_their_unlock() -> void:
	var w := _families()[0]
	var ms := WeaponMastery.set_for(w)
	var c := _sheet_with(w)
	_check(not WeaponMastery.pick(c, ms, &"unique", 2), "a locked Unique can't be picked")
	c.weapon_picks[String(ms.family)] = [2, 2]
	_check(str(WeaponMastery.picks(c, ms)) == str([0, 0]), "a saved pick that is locked plays the default")


func test_nothing_picked_keeps_the_weapon() -> void:
	var w := _families()[0]
	var c := _sheet_with(w, WeaponMastery.RANKS[-1])
	var s := c.to_preset(CATALOG.presets, BASE)
	_check(s.weapon == w, "nothing picked: the fighter holds the very weapon")


func test_bake_swaps_the_heavy_and_the_unique() -> void:
	for w in _families():
		var ms := WeaponMastery.set_for(w)
		var c := _sheet_with(w, WeaponMastery.RANKS[-1])
		WeaponMastery.pick(c, ms, &"ender", 2)
		WeaponMastery.pick(c, ms, &"unique", 1)
		var s := c.to_preset(CATALOG.presets, BASE)
		_check(s.weapon != w and s.weapon.id == w.id, "%s: a copy of the weapon" % w.display_name)
		_check(s.weapon.heavy_attack == ms.ender(2), "%s: the third hit is the picked ender" % w.display_name)
		_check(s.weapon.unique == ms.unique(1), "%s: Y is the picked Unique" % w.display_name)
		_check(s.weapon.light_attack == w.light_attack and s.weapon.medium_attack == w.medium_attack,
			"%s: the first two hits stay" % w.display_name)
		_check(c.weapons[0] == w, "%s: the worn weapon itself is unchanged" % w.display_name)
		# The sim plays the picked Unique on Y.
		var sim := _sim_with(s.weapon, 20)
		var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
		inputs[0].unique = true
		sim.step(inputs)
		_check(sim.fighters[0].action == ms.unique(1), "%s: Y starts %s" % [w.display_name, ms.unique(1).display_name])


func test_hits_earn_mastery() -> void:
	var w := _families()[0]
	var ms := WeaponMastery.set_for(w)
	var c := _sheet_with(w)
	var events: Array[Dictionary] = [
		{"type": "hit", "attacker": 0, "target": 1, "action": w.light_attack.id},
		{"type": "hit", "attacker": 0, "target": 2, "action": w.medium_attack.id},
		{"type": "hit", "attacker": 0, "target": 1, "action": w.unique.id},
		{"type": "hit", "attacker": 1, "target": 0, "action": w.light_attack.id},
		{"type": "block", "attacker": 0, "target": 1, "action": w.light_attack.id},
	]
	WeaponMastery.note_events(c, 0, events)
	_check(WeaponMastery.points(c, ms) == 2 * WeaponMastery.COMBO_POINTS + WeaponMastery.UNIQUE_POINTS,
		"two Combo hits and a Unique hit count, others' hits and blocks don't (%d)" % WeaponMastery.points(c, ms))
	c.weapon_mastery[String(ms.family)] = WeaponMastery.RANKS[0] - 1
	var up := WeaponMastery.note_events(c, 0, [events[0]] as Array[Dictionary])
	_check(up == 1, "a hit that reaches the next rank reports it")
	_check(WeaponMastery.rank_line(c).contains(ms.ender(1).display_name), "the rank line names the unlocked move")
	var fists := CharacterSheet.new()
	_check(WeaponMastery.note_events(fists, 0, events) == 0, "no weapon, nothing counts")


func test_recommended_takes_the_newest() -> void:
	var w := _families()[0]
	var ms := WeaponMastery.set_for(w)
	_check(str(WeaponMastery.recommended(_sheet_with(w), ms)) == str([0, 0]), "rank 0: the defaults")
	_check(str(WeaponMastery.recommended(_sheet_with(w, WeaponMastery.RANKS[1]), ms)) == str([1, 1]),
		"rank 2: the second ender and Unique")


func test_picks_and_mastery_are_saved() -> void:
	var w := _families()[0]
	var ms := WeaponMastery.set_for(w)
	var c := _sheet_with(w, WeaponMastery.RANKS[-1])
	WeaponMastery.pick(c, ms, &"ender", 1)
	WeaponMastery.pick(c, ms, &"unique", 2)
	var back := CharacterSheet.from_dict(c.to_dict())
	_check(str(WeaponMastery.picks(back, ms)) == str([1, 2]), "picks survive a save")
	_check(WeaponMastery.points(back, ms) == WeaponMastery.RANKS[-1], "mastery survives a save")
	var rules := StatRules.new()
	var sent := CharacterSheet.from_code(c.to_code(), rules)
	_check(sent != null and str(WeaponMastery.picks(sent, ms)) == str([1, 2]),
		"picks travel in the character code (Online builds the same fighter)")


func test_weapon_master_is_a_courtyard_stop() -> void:
	var layout: CourtyardLayout = load("res://data/kingdom/courtyard.tres")
	var found := false
	for s in layout.spots():
		if s.id == &"weapon_master":
			found = true
	_check(found, "the Weapon Master is a courtyard spot")
	var fresh := CharacterSheet.new()
	fresh.level = 1
	_check(not StopReveal.is_open(&"weapon_master", fresh), "a new character doesn't see him yet")
	fresh.level = 3
	_check(StopReveal.is_open(&"weapon_master", fresh), "level 3 opens him")
