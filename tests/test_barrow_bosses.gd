extends SceneTree
## Headless tests for the Barrowfields' four field bosses (docs/design/barrowfields.md, section 3): the region's map
## holds a yard for each; the Hollow Choir heals back a hit that is not the song's kind; Knell's graves are filled in
## three hits or raise a Champion; Sir Marrow-and-Wren parries a repeated kind after a pause and not a combo going on;
## the Cartographer's ink burns whoever stands on it and flickers before it flips; the whole is deterministic. Run with:
##   godot --headless --path . --script res://tests/test_barrow_bosses.gd

const REGION: WorldRegion = preload("res://data/world/regions/barrowfields.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_region()
	_test_units()
	_test_choir()
	_test_knell()
	_test_marrow()
	_test_cartographer()
	_test_uniques()
	_test_civilians()
	_test_victory()
	_test_determinism()
	_test_cues()
	if _failures.is_empty():
		print("test_barrow_bosses: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _world(id: StringName, seed_value := 5) -> Dictionary:
	var map := WorldGenerator.generate(REGION, seed_value, 1, 8)
	var config: SimConfig = CONFIG.duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_px
	config.arena_half_height = map.half_px
	var sim := CombatSim.new(config, seed_value)
	var player: FighterStats = BASE.duplicate()
	player.refill_on_ko = false
	var camp := _camp(map, id)
	var p := sim.add_fighter(player, map.camps[camp].center + Vector2i(0, 420), 2)
	var runner := WorldRunner.new(map, sim, [p] as Array[int], 8)
	return {"map": map, "sim": sim, "runner": runner, "p": p, "camp": camp}


func _camp(map: WorldMap, id: StringName) -> int:
	for k in map.camps.size():
		if map.camps[k].get("boss", &"") == id:
			return k
	return -1


func _tick(w: Dictionary, n := 1) -> void:
	var sim: CombatSim = w.sim
	var idle: Array[SimInput] = [SimInput.new()]
	for i in n:
		w.runner.step()
		sim.step(idle)
		sim.fighters[w.p].health_milli = sim.fighters[w.p].max_health() * 1000


func _put(w: Dictionary, slot: int, at: Vector2i) -> void:
	w.sim.fighters[slot].pos = at * CombatSim.UNITS_PER_PX


func _awake(id: StringName, seed_value := 5) -> Dictionary:
	var w := _world(id, seed_value)
	_tick(w, 30)
	_put(w, w.p, w.map.camps[w.camp].center + Vector2i(0, 250))
	_tick(w, 20)
	return w


func _field(w: Dictionary) -> BarrowBoss:
	return w.runner.camps[w.camp].field


func _boss(w: Dictionary) -> int:
	return w.runner.camps[w.camp].slots[0]


## A hit of `damage` on the boss, as the sim would report it, seen by the runner on its next step.
func _hit(w: Dictionary, damage := 100, action := &"x", gauge := false) -> void:
	w.sim.events.append({"type": "hit", "attacker": w.p, "target": _boss(w), "action": action, "damage": damage,
		"gauge": gauge, "poise": 0})
	w.runner.step()
	w.sim.events.clear()


func _test_region() -> void:
	var map := WorldGenerator.generate(REGION, 7, 1, 8)
	var ids: Array[StringName] = []
	for c in map.camps:
		if c.has("boss"):
			ids.append(c.boss)
			_check(String(c.spawns[0].unit).begins_with("skeleton_"), "a yard's boss is a skeleton")
	_check(ids == REGION.boss_camps, "a yard for each field boss, in order")
	_check(map.braziers.size() == 4, "four braziers")
	_check(WorldRun.zone_for(3).id == &"scrapmoor" and WorldRun.zone_for(6).id == &"barrowfields",
		"the Go button picks the region by level")
	_check(map.monster_level == 8, "monster level inside the band")
	# The camps and the board speak the skeletons' words, not the goblins'.
	for b in WorldBounties.roll(map):
		var t := WorldBounties.text(map, b)
		_check(not t.contains("a camp") and not t.contains("a field boss"), "the board names the place or the boss (%s)" % t)
	for id in REGION.boss_camps:
		_check(REGION.boss_names.has(id), "the board names %s" % id)
	for c in map.camps:
		if not c.has("boss"):
			_check(REGION.purpose_names.has(c.purpose), "a camp purpose has a name (%s)" % c.purpose)
	var w := _awake(&"choir")
	_check(_field(w) is BarrowBoss, "the region's own class runs the yard")


func _test_units() -> void:
	for id in ["skeleton_choir", "skeleton_knell", "skeleton_marrow", "skeleton_cartographer", "open_grave"]:
		_check(load("res://data/units/%s.tres" % id) != null, "unit %s exists" % id)
	_check(load("res://data/units/skeleton_knell.tres").category == UnitData.Category.BOSS, "a field boss is a Boss")
	for id in REGION.boss_camps:
		_check(REGION.boss_music.has(id), "boss %s has a music hook" % id)


func _test_choir() -> void:
	var w := _awake(&"choir")
	var f := _field(w)
	var boss := _boss(w)
	_check(f.skulls.size() == 4, "four skulls")
	var song_class: int = f.song_kind()
	var boss_f: FighterState = w.sim.fighters[boss]
	boss_f.health_milli = boss_f.max_health() * 500
	var before := boss_f.health_milli
	# The player's main hand is Melee; make the song Melee and then not.
	f.song = f.SONGS.find(w.sim.config.default_weapon.primary_type())
	boss_f.health_milli -= 100 * 1000
	_hit(w, 100)
	_check(boss_f.health_milli == before - 100 * 1000, "the song's own kind is not sung back")
	f.song = f.SONGS.find(ActionData.WeaponClass.HOLY if w.sim.config.default_weapon.primary_type() != ActionData.WeaponClass.HOLY else ActionData.WeaponClass.MAGIC)
	var mid := boss_f.health_milli
	boss_f.health_milli -= 100 * 1000
	_hit(w, 100)
	_check(boss_f.health_milli > mid - 100 * 1000 + 80 * 1000, "a wrong kind is healed back")
	_check(f.wrong_notes == 1, "the wrong note is counted")
	f.beat = 1
	var was: int = f.song_at
	w.runner.step()
	_check(f.song_at == (was + 1) % 4, "the next skull sings")
	_check(song_class >= 0, "a song names a kind")


func _test_knell() -> void:
	var w := _awake(&"knell")
	var f := _field(w)
	f.dig_in = 1
	w.runner.step()
	_check(f.graves.size() == 1, "he digs a grave")
	var slot: int = f.graves[0].slot
	for i in 3:
		w.sim.events.append({"type": "hit", "attacker": w.p, "target": slot})
		w.runner.step()
		w.sim.events.clear()
	_check(f.graves.is_empty(), "three hits fill a grave")
	_check(w.runner.kills == 0, "graves are no kills")
	f.dig_in = 1
	w.runner.step()
	_check(f.graves.size() == 1, "another grave")
	f.graves[0].ticks = 1
	w.runner.step()
	_check(f.graves.is_empty(), "the bell rings")
	var champions := 0
	for s in w.runner.camps[w.camp].slots:
		if w.runner.recipes.has(s) and w.runner.recipes[s].rank == &"champion" and w.runner._alive(s):
			champions += 1
	_check(champions == 1, "an unfilled grave raises a Champion")


func _test_marrow() -> void:
	var w := _awake(&"marrow")
	var f := _field(w)
	var boss_f: FighterState = w.sim.fighters[_boss(w)]
	var player: FighterState = w.sim.fighters[w.p]
	var combo := ActionData.new()
	combo.id = &"c"
	player.action = combo
	boss_f.health_milli = boss_f.max_health() * 500
	_hit(w, 50, &"c")
	_check(f.plume == BarrowBoss.KIND_COMBO and f.ripostes == 0, "the first hit sets the plume")
	_tick(w, 1)
	var h := boss_f.health_milli
	_hit(w, 50, &"c")
	_check(f.ripostes == 0, "a combo going on is not a repeat")
	f.tick += BarrowBoss.COMBO_GAP + 5
	player.action = combo
	boss_f.health_milli -= 50 * 1000
	h = boss_f.health_milli
	_hit(w, 50, &"c")
	_check(f.ripostes == 1, "the same kind after a pause is parried")
	_check(boss_f.health_milli >= h, "the parried hit is healed back")
	var special := ActionData.new()
	special.id = &"s"
	special.is_special = true
	player.action = special
	f.tick += BarrowBoss.COMBO_GAP + 5
	_hit(w, 50, &"s")
	_check(f.ripostes == 1 and f.plume == BarrowBoss.KIND_SPECIAL, "another kind goes through and changes the plume")


func _test_cartographer() -> void:
	var w := _awake(&"cartographer")
	var f := _field(w)
	_check(f.ink.size() == 25 and f.ink[12] == 0, "a 5 x 5 map whose middle is white")
	for n in BarrowBoss.PATTERNS:
		var ink := BarrowBoss._pattern_ink(n)
		var safe := ink.count(0)
		_check(safe >= 9 and safe <= 20, "pattern %d leaves room to stand" % n)
	# Stand on an inked tile and wait for the burn.
	var t := Vector2i(-1, -1)
	for y in 5:
		for x in 5:
			if f.ink[y * 5 + x] == 1 and t.x < 0:
				t = Vector2i(x, y)
	_put(w, w.p, f.tile_center(t))
	var p: FighterState = w.sim.fighters[w.p]
	w.runner.step()
	var w2 := w
	w2.sim.events.clear()
	var hurt := false
	for i in BarrowBoss.INK_EVERY + 2:
		w.runner.step()
		for e in w.runner.events:
			if e.type == "field_hurt":
				hurt = true
		w.sim.step([SimInput.new()] as Array[SimInput])
	_check(hurt, "ink burns whoever stands on it")
	_check(p != null, "sanity")
	f.beat = BarrowBoss.BEAT_WARN + 1
	w.runner.step()
	var warned := false
	for e in w.runner.events:
		if e.type == "ink_warn":
			warned = true
	_check(warned and f.warning(), "the next pattern flickers one beat early")
	var old: int = f.pattern
	f.beat = 1
	w.runner.step()
	_check(f.pattern != old, "the pattern flips on the beat")


func _test_victory() -> void:
	var w := _awake(&"knell")
	w.sim.hazard_hit(_boss(w), 999999)
	var beaten := false
	for i in 5:
		_tick(w, 1)
		for e in w.runner.events:
			if e.type == "boss_beaten":
				beaten = true
	_check(beaten and w.runner.beaten.has(&"knell") and w.runner.braziers_lit() == 1, "a fallen boss lights its brazier")


func _test_determinism() -> void:
	var sums: Array[int] = []
	for run in 2:
		var w := _awake(&"cartographer", 9)
		_tick(w, 700)
		sums.append(_field(w).checksum())
	_check(sums[0] == sums[1], "the same seed plays the same")


func _test_uniques() -> void:
	var config: ChestConfig = load("res://data/loot/chest_config.tres")
	var pool: GearPool = load("res://data/loot/gear_pool.tres")
	var pieces := {&"skeleton_choir": &"choirmasters_mantle", &"skeleton_knell": &"knells_tolling_gauntlets",
		&"skeleton_marrow": &"marrows_plume", &"skeleton_cartographer": &"cartographers_inked_vestments"}
	for boss in pieces:
		var sure := WorldLoot.camp_chest(REGION, config, pool, 8, &"wizard", 5, 1, false, null, true, boss, 100)
		_check(sure.unique_dropped and sure.unique_boss == boss, "%s's chest rolls its unique after enough misses" % boss)
		var found := false
		for piece in sure.gear:
			found = found or piece.item.unique_id == pieces[boss]
		_check(found, "%s drops %s" % [boss, pieces[boss]])
		var plain := WorldLoot.camp_chest(REGION, config, pool, 8, &"wizard", 5, 1, false, null, false, &"", 100)
		_check(not plain.unique_dropped, "a camp chest with no boss has no unique")


func _test_civilians() -> void:
	var map := WorldGenerator.generate(REGION, 7, 1, 8)
	var alive := WorldAlive.new(map)
	var folk := alive.things.filter(func(x): return x.kind == &"goblin")
	_check(REGION.civilians and REGION.civilian_figure == &"skeleton", "the Barrowfields have skeleton folk")
	_check(folk.size() >= map.camps.size(), "every camp has someone (%d)" % folk.size())
	var jobs := {}
	for x in folk:
		jobs[x.job] = true
	_check(jobs.has(&"dig") or jobs.has(&"pray") or jobs.has(&"sit"), "they do the camps' work")
	_check(alive.things.filter(func(x): return x.kind in [&"frog", &"fly", &"rat"]).is_empty(), "no Scrapmoor frogs or rats")
	var cast: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/kingdom/npc_cast.json"))
	_check(cast.has("skeleton") and cast.has("skeleton_kid"), "the figures are in the cast")


## The bosses' own cues (polish round 6): every event a mechanic reports has its Barrowfields cue, the Choir's coming
## song names its kind by ear (a cue a kind), and the warnings with no event (a grave stirring, the plume settling) are
## read from the state once a mechanic tick (BarrowWatch), never again while the yard stands still.
func _test_cues() -> void:
	var names := {}
	for k in BarrowBoss.SONGS.size():
		var c := WorldCues.cue({"type": &"song_warn", "camp": 0, "next": k})
		_check(String(c.get("sound", "")).begins_with("cue_song_"), "the song %d is sung (%s)" % [k, c])
		names[c.sound] = true
	_check(names.size() == BarrowBoss.SONGS.size(), "each kind of hit has a song of its own")
	var choir := _awake(&"choir")
	var first := WorldCues.woke_cue(_field(choir))
	_check(first.get("sound", &"") == WorldCues.VARIANTS[&"song_warn"][1][_field(choir).song], "the first song is sung as the yard wakes (%s)" % [first])
	_check(WorldCues.woke_cue(null).is_empty(), "a camp without a mechanic has no wake cue")
	for pair in [[&"wrong_note", &"cue_song_wrong"], [&"grave_dug", &"cue_grave_open"], [&"grave_filled", &"cue_grave_filled"],
			[&"grave_bell", &"cue_grave_rise"], [&"riposte", &"cue_plume_riposte"], [&"ink_warn", &"cue_ink_light"],
			[&"ink_flip", &"cue_ink_burn"]]:
		_check(WorldCues.cue({"type": pair[0], "camp": 0}).get("sound", &"") == pair[1], "%s plays %s" % pair)
	# Knell: a grave stirs GRAVE_STIR_TICKS before it rises.
	var w := _awake(&"knell")
	var f := _field(w)
	var watch := BarrowWatch.new()
	watch.step(w.runner, w.sim, w.p)
	f.dig_in = 1
	w.runner.step()
	f.graves[0].ticks = BarrowWatch.GRAVE_STIR_TICKS + 1
	w.runner.step()
	var heard := watch.step(w.runner, w.sim, w.p)
	_check(heard.size() == 1 and heard[0].sound == &"cue_grave_stir", "a grave stirs before it rises (%s)" % [heard])
	_check(watch.step(w.runner, w.sim, w.p).is_empty(), "a yard that stands still is not heard again")
	w.runner.step()
	_check(watch.step(w.runner, w.sim, w.p).is_empty(), "the stir is heard once")
	# Marrow: the plume settles on your kind of attack COMBO_GAP ticks after your last hit.
	w = _awake(&"marrow")
	f = _field(w)
	var combo := ActionData.new()
	combo.id = &"c"
	w.sim.fighters[w.p].action = combo
	watch = BarrowWatch.new()
	_hit(w, 50, &"c")
	watch.step(w.runner, w.sim, w.p)
	var armed := false
	for i in BarrowBoss.COMBO_GAP + 3:
		w.runner.step()
		for c in watch.step(w.runner, w.sim, w.p):
			armed = armed or c.sound == &"cue_plume_arm"
	_check(armed, "the plume settles on the kind you used")
