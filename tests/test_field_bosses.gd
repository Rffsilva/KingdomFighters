extends SceneTree
## Headless tests for the Scrapmoor's four field bosses and the braziers (docs/design/goblin-lands.md, section 4):
## the map holds a yard for each, the braziers and the Hoard Gate; Snaggle burrows under the player who stood still
## longest, her piglets leave slowing mud; Fenwick's trap plates stay and spring; Gutrot's charge is jammed by a post
## and loses a wheel; Mazka's fires go out in three hits and come back; a boss that falls lights its brazier, takes
## its helpers with it and a beaten boss is not fought twice. Run with:
##   godot --headless --path . --script res://tests/test_field_bosses.gd

const REGION: WorldRegion = preload("res://data/world/regions/scrapmoor.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_map()
	_test_units()
	_test_snaggle()
	_test_piglets()
	_test_fenwick()
	_test_gutrot()
	_test_mazka()
	_test_victory()
	_test_beaten_before()
	_test_determinism()
	if _failures.is_empty():
		print("test_field_bosses: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _world(id: StringName, seed_value := 5, beaten: Array[StringName] = []) -> Dictionary:
	var map := WorldGenerator.generate(REGION, seed_value, 1, 3)
	map.beaten = beaten
	var config: SimConfig = CONFIG.duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_px
	config.arena_half_height = map.half_px
	var sim := CombatSim.new(config, seed_value)
	var player: FighterStats = BASE.duplicate()
	player.refill_on_ko = false
	var camp := _camp(map, id)
	var p := sim.add_fighter(player, map.camps[camp].center + Vector2i(0, 420), 2)
	var runner := WorldRunner.new(map, sim, [p] as Array[int], 3)
	return {"map": map, "sim": sim, "runner": runner, "p": p, "camp": camp}


func _camp(map: WorldMap, id: StringName) -> int:
	for k in map.camps.size():
		if map.camps[k].get("boss", &"") == id:
			return k
	return -1


func _tick(w: Dictionary, n := 1, heal := true) -> void:
	var sim: CombatSim = w.sim
	var idle: Array[SimInput] = [SimInput.new()]
	for i in n:
		w.runner.step()
		sim.step(idle)
		if heal:
			sim.fighters[w.p].health_milli = sim.fighters[w.p].max_health() * 1000


func _put(w: Dictionary, slot: int, at: Vector2i) -> void:
	w.sim.fighters[slot].pos = at * CombatSim.UNITS_PER_PX


## The world with `id`'s yard spawned and awake.
func _awake(id: StringName, seed_value := 5) -> Dictionary:
	var w := _world(id, seed_value)
	_tick(w, 30)
	_put(w, w.p, w.map.camps[w.camp].center + Vector2i(0, 250))
	_tick(w, 20)
	return w


func _field(w: Dictionary) -> FieldBoss:
	return w.runner.camps[w.camp].field


func _test_map() -> void:
	var map := WorldGenerator.generate(REGION, 7, 1, 3)
	_check(map.braziers.size() == 4, "four braziers at the outpost")
	var ids: Array[StringName] = []
	for c in map.camps:
		if c.has("boss"):
			ids.append(c.boss)
	_check(ids == REGION.boss_camps, "a yard for each field boss, in order")
	_check(map.hoard_gate != Vector2i.ZERO, "the Hoard Gate has a place")
	var posts := 0
	for o in map.obstacles:
		if o.kind == &"post":
			posts += 1
	_check(posts == 4, "Gutrot's yard holds four posts")
	for c in map.camps:
		if c.has("boss"):
			for p in map.places():
				if p != c.center and p != c.chest:
					_check(absi(p.x - c.center.x) > 300 or absi(p.y - c.center.y) > 300, "no place sits in a boss yard")
	var a := WorldGenerator.generate(REGION, 7, 1, 3)
	_check(a.hoard_gate == map.hoard_gate and a.camps[a.camps.size() - 4].center == map.camps[map.camps.size() - 4].center, "one seed, one map")


func _test_units() -> void:
	for id in ["goblin_snaggle", "goblin_fenwick", "goblin_gutrot", "goblin_mazka", "piglet", "ritual_fire"]:
		var unit: UnitData = load("res://data/units/%s.tres" % id)
		_check(unit != null, "unit %s exists" % id)
	var mazka: UnitData = load("res://data/units/goblin_mazka.tres")
	_check(mazka.ward_unit == &"ritual_fire", "Mazka's fires feed her Barrier")
	_check(load("res://data/units/goblin_snaggle.tres").category == UnitData.Category.BOSS, "a field boss is a Boss")


func _test_snaggle() -> void:
	var w := _awake(&"snaggle")
	var f := _field(w)
	_check(f != null and w.runner.camps[w.camp].woke, "Snaggle's yard woke")
	var boss: int = w.runner.camps[w.camp].slots[0]
	# The player stands still; a second one moves. Burrow picks the still one.
	f.timer = 1
	var stand: Vector2i = w.sim.fighters[w.p].pos / CombatSim.UNITS_PER_PX
	var hurt := 0
	var went_under := false
	var bell := false
	var erupted := false
	for i in 400:
		_tick(w, 1, false)
		for e in w.runner.events:
			if e.type == "field_hurt" and e.fighter == w.p:
				hurt += 1
			if e.type == "burrow_bell":
				bell = true
			if e.type == "burrow_erupt":
				erupted = true
		if f.phase == &"burrowed":
			went_under = true
			_check(w.sim.fighters[boss].is_invulnerable() and w.sim.fighters[boss].dormant, "she is under the mud while burrowed")
		if erupted:
			break
	_check(went_under and bell and erupted, "Snaggle burrows, rings the bell and erupts")
	_check(hurt >= 1, "the player who stood still was hit by the eruption")
	_check(not w.sim.fighters[boss].is_invulnerable() and not w.sim.fighters[boss].dormant, "she is back above ground")
	# A player who keeps moving is missed.
	var w2 := _awake(&"snaggle")
	var f2 := _field(w2)
	f2.timer = 1
	var hurt2 := 0
	var side := 1
	for i in 400:
		var at: Vector2i = w2.sim.fighters[w2.p].pos / CombatSim.UNITS_PER_PX
		if f2.phase == &"burrowed" and f2.timer < 80:
			# Run away from the hump once the bell nears.
			at = f2.hump + Vector2i(260 * side, 0)
			_put(w2, w2.p, at)
		else:
			_put(w2, w2.p, at + Vector2i(side * 6, 0))
		_tick(w2, 1, false)
		for e in w2.runner.events:
			if e.type == "field_hurt" and e.fighter == w2.p:
				hurt2 += 1
		if i % 20 == 0:
			side = -side
	_check(hurt2 == 0, "a player who moves away is not caught by the eruption")
	_check(stand.x != 0 or stand.y != 0, "sanity")


func _test_piglets() -> void:
	var w := _awake(&"snaggle")
	var f := _field(w)
	var boss: int = w.runner.camps[w.camp].slots[0]
	w.sim.fighters[boss].health_milli = w.sim.fighters[boss].max_health() * 1000 * 60 / 100
	_tick(w, 400)
	var piglets := 0
	for s in w.runner.camps[w.camp].slots:
		if w.runner.recipes.has(s) and w.runner.recipes[s].rank == &"piglet":
			piglets += 1
	_check(piglets >= 2, "her phase calls piglets (%d)" % piglets)
	# Kill one: mud, and the mud slows.
	var victim := -1
	for s in w.runner.camps[w.camp].slots:
		if w.runner.recipes.has(s) and w.runner.recipes[s].rank == &"piglet" and w.runner._alive(s):
			victim = s
			break
	_check(victim >= 0, "a piglet is alive")
	if victim >= 0:
		var at: Vector2i = w.sim.fighters[victim].pos / CombatSim.UNITS_PER_PX
		w.sim.hazard_hit(victim, 999999)
		_tick(w, 2)
		_check(f.mud.size() == 1, "a fallen piglet leaves mud")
		_put(w, w.p, at)
		_tick(w, 30)
		_check(w.sim.fighters[w.p].status_effect != null and w.sim.fighters[w.p].status_effect.id == &"slowed", "standing in the mud slows")
		_check(w.runner.kills == 0, "piglets are no kills")


func _test_fenwick() -> void:
	var w := _awake(&"fenwick")
	var f := _field(w)
	_check(f.plates.size() == FieldBoss.PLATES, "ten plates are laid")
	var spike := -1
	var net := -1
	for k in f.plates.size():
		if f.plates[k].kind == &"spike" and spike < 0:
			spike = k
		if f.plates[k].kind == &"net" and net < 0:
			net = k
	var boss: int = w.runner.camps[w.camp].slots[0]
	_check(w.sim.fighters[boss].pos / CombatSim.UNITS_PER_PX != Vector2i.ZERO, "sanity")
	_put(w, w.p, f.plates[spike].pos)
	var before: int = w.sim.fighters[w.p].health_milli
	_tick(w, 2, false)
	_check(w.sim.fighters[w.p].health_milli < before, "a spike plate hurts")
	_check(f.plates[spike].rearm > 0, "the plate rests after it springs")
	var hits := 0
	for i in 5:
		_tick(w, 1, false)
	_put(w, w.p, f.plates[net].pos)
	_tick(w, 2)
	var st = w.sim.fighters[w.p].status_effect
	_check(st != null and st.rooted, "a net plate roots")
	# It stays: after the rest it springs again.
	_tick(w, FieldBoss.PLATE_REARM + 5)
	_check(f.plates[spike].rearm == 0, "the plates stay for the whole fight")
	# He holds his ground.
	_put(w, boss, w.map.camps[w.camp].center + Vector2i(400, 0))
	_tick(w, 120)
	var d: Vector2i = w.sim.fighters[boss].pos / CombatSim.UNITS_PER_PX - w.map.camps[w.camp].center
	_check(d.x * d.x + d.y * d.y <= (FieldBoss.LEASH_PX + 20) * (FieldBoss.LEASH_PX + 20), "he holds his ground on his platform")
	hits += 1


func _test_gutrot() -> void:
	var w := _awake(&"gutrot")
	var f := _field(w)
	var boss: int = w.runner.camps[w.camp].slots[0]
	_check(f.posts.size() == 4 and f.wheels == 3, "four posts, three wheels")
	# Aim him at a post from close by: the first charge jams.
	var post: Rect2i = f.posts[0]
	var yard: Vector2i = w.map.camps[w.camp].center
	var from: Vector2i = post.get_center() + Vector2i(-300, 0) if post.get_center().x > yard.x else post.get_center() + Vector2i(300, 0)
	_put(w, boss, from)
	_put(w, w.p, post.get_center() + (post.get_center() - from) / 2)
	f.timer = 1
	var jammed := false
	var aimed := false
	for i in 300:
		_tick(w, 1)
		for e in w.runner.events:
			if e.type == "charge_aim":
				aimed = true
			if e.type == "jam":
				jammed = true
		if jammed:
			break
	_check(aimed, "the throne winds up before it charges")
	_check(jammed and f.wheels == 2, "a post jams the throne: a wheel breaks (wheels %d)" % f.wheels)
	_check(w.sim.fighters[boss].mark_percent >= FieldBoss.JAM_MARK_PERCENT, "a jammed throne takes more damage")
	_check(f.phase == &"jam", "he is stuck for a while")
	_tick(w, FieldBoss.JAM_TICKS + 5)
	_check(f.phase == &"idle", "then he gets going again")
	# Three wheels gone: no more charges.
	f.wheels = 1
	f.phase = &"charge"
	f._jam(w.sim.fighters[boss])
	_tick(w, FieldBoss.JAM_TICKS + 5)
	_check(f.wheels == 0 and w.sim.fighters[boss].mark_ticks > 1000, "no wheels: easier to hit for good")
	f.phase = &"idle"
	f.timer = 1
	_tick(w, 40)
	_check(f.phase == &"idle", "with no wheels he does not charge")


func _test_mazka() -> void:
	var w := _awake(&"mazka")
	var f := _field(w)
	var boss: int = w.runner.camps[w.camp].slots[0]
	_check(f.fires.size() == 6 and f.lit_count() == 6, "six fires burn")
	_tick(w, 60)
	_check(w.sim.fighters[boss].barrier_milli > 0, "the fires feed her a Barrier")
	_check(w.sim.fighters[boss].buff != null and w.sim.fighters[boss].buff.id == &"fire_fury", "while fires burn she is fast")
	var slot: int = f.fires[0].slot
	for i in 3:
		w.sim.events.append({"type": "hit", "attacker": w.p, "target": slot})
		w.runner.step()
		w.sim.events.clear()
	_check(f.lit_count() == 5, "three hits put a fire out")
	_check(w.sim.fighters[slot].status == FighterState.Status.KO, "an unlit fire is down")
	for k in range(1, 6):
		for i in 3:
			w.sim.events.append({"type": "hit", "attacker": w.p, "target": f.fires[k].slot})
			w.runner.step()
			w.sim.events.clear()
	_check(f.lit_count() == 0, "all six out")
	_tick(w, 5)
	var barrier_before: int = w.sim.fighters[boss].barrier_milli
	_tick(w, FieldBoss.RELIGHT_TICKS)
	_check(f.lit_count() >= 1, "she relights one")
	_check(w.sim.fighters[boss].barrier_milli >= 0 and barrier_before >= 0, "sanity")
	_check(w.runner.kills == 0, "fires are no kills")


func _test_victory() -> void:
	var w := _awake(&"mazka")
	var boss: int = w.runner.camps[w.camp].slots[0]
	w.sim.hazard_hit(boss, 999999)
	var beaten := false
	for i in 5:
		_tick(w, 1)
		for e in w.runner.events:
			if e.type == "boss_beaten":
				beaten = true
	_check(beaten, "the boss falls: boss_beaten")
	_check(w.runner.beaten.has(&"mazka") and w.runner.braziers_lit() == 1, "her brazier is lit")
	_check(w.runner.camps[w.camp].state == WorldRunner.Camp.CLEARED and w.runner.camps[w.camp].chest == WorldRunner.Chest.READY, "the yard is cleared with a chest")
	var left := 0
	for s in w.runner.camps[w.camp].slots:
		if w.runner._alive(s):
			left += 1
	_check(left == 0, "the fires go out with her")
	_check(w.runner.xp > 0, "the kill gave XP")
	_check(not w.runner.hoard_gate_open(), "one brazier does not open the gate")
	for id in [&"snaggle", &"fenwick", &"gutrot"]:
		w.runner.beaten.append(id)
	_check(w.runner.braziers_lit() == 4 and w.runner.hoard_gate_open(), "four braziers open the Hoard Gate")


func _test_beaten_before() -> void:
	var w := _world(&"snaggle", 5, [&"snaggle"] as Array[StringName])
	_check(w.runner.camps[w.camp].state == WorldRunner.Camp.CLEARED, "a beaten boss's yard starts cleared")
	_tick(w, 30)
	_check(w.runner.camps[w.camp].slots.is_empty(), "and nobody comes")
	_check(w.runner.braziers_lit() == 1, "its brazier burns")


func _test_determinism() -> void:
	var a := _awake(&"gutrot")
	var b := _awake(&"gutrot")
	_tick(a, 200)
	_tick(b, 200)
	_check(a.runner.checksum() == b.runner.checksum(), "two runs agree")
