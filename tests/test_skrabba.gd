extends SceneTree
## Headless tests for the goblins' god fight in the Great Midden (SkrabbaFight, RaceGod, docs/design/goblin-lands.md
## section 5): the arena map, the rest and the five phases (carts, geysers and larvae, hands, plates and coins, the
## lullaby ring), the floor under her Health, the checkpoints, the win and the determinism. Run with:
##   godot --headless --path . --script res://tests/test_skrabba.gd

const ARENA: WorldRegion = preload("res://data/world/regions/hoard_arena.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")

var _failures: Array[String] = []


func _init() -> void:
	_test_map()
	_test_rest_and_offering()
	_test_floor()
	_test_pit()
	_test_hands()
	_test_hoard()
	_test_heart()
	_test_checkpoints()
	_test_win()
	_test_determinism()
	if _failures.is_empty():
		print("test_skrabba: all passed")
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL: " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)


func _world(seed_value := 3) -> Dictionary:
	var map := WorldGenerator.generate_arena(ARENA, seed_value, 1, 3)
	var config: SimConfig = CONFIG.duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_px
	config.arena_half_height = map.half_px
	var sim := CombatSim.new(config, seed_value)
	var player: FighterStats = BASE.duplicate()
	player.refill_on_ko = false
	var p := sim.add_fighter(player, map.spawn, 2)
	var runner := WorldRunner.new(map, sim, [p] as Array[int], 3)
	var w := {"map": map, "sim": sim, "runner": runner, "p": p}
	_tick(w, 3)
	return w


func _tick(w: Dictionary, n := 1, heal := true) -> void:
	var idle: Array[SimInput] = [SimInput.new()]
	for i in n:
		w.runner.step()
		w.sim.step(idle)
		if heal:
			w.sim.fighters[w.p].health_milli = w.sim.fighters[w.p].max_health() * 1000


func _fight(w: Dictionary) -> SkrabbaFight:
	return w.runner.god_fight()


## Skips the rest and runs `phase`'s opening.
func _start(w: Dictionary, phase: int) -> SkrabbaFight:
	var f := _fight(w)
	if f.phase_no != phase:
		f._begin(phase, 1)
	else:
		f.rest = 1
	_tick(w, 2)
	return f


func _boss(w: Dictionary) -> FighterState:
	return w.sim.fighters[w.runner.camps[0].slots[0]]


func _test_map() -> void:
	var map := WorldGenerator.generate_arena(ARENA, 3, 1, 3)
	_check(map.arena and map.camps.size() == 1 and map.camps[0].has("god"), "the arena is one yard with a god")
	_check(map.camps[0].spawns[0].unit == &"goblin_skrabba", "the god is Skrabba")
	_check(map.bounds().has_point(map.spawn) and map.bounds().has_point(map.camps[0].center), "spawn and god are in the arena")
	var unit: UnitData = load("res://data/units/goblin_skrabba.tres")
	_check(unit.category == UnitData.Category.BOSS and unit.size_percent >= 300, "she is a giant Boss")
	_check(unit.health_percent > 5000, "her Health is scaled for a long fight (%d%%)" % unit.health_percent)
	var w := _world()
	_check(_fight(w) != null and _fight(w).phase_no == 1, "the fight begins at phase 1")
	_check(w.map.mast.x > 50000, "the zone's landmarks are far off the arena map")


func _test_rest_and_offering() -> void:
	var w := _world()
	var f := _fight(w)
	_check(f.rest > 0 and _boss(w).is_invulnerable(), "she rests, untouchable, before phase 1")
	_check(_boss(w).dormant, "and does nothing")
	f = _start(w, 1)
	_check(f.rest == 0 and not _boss(w).dormant, "then she wakes")
	_tick(w, 10)
	_check(f.carts.size() == 1, "a cart rolls in")
	var start: Vector2i = f.carts[0].pos
	_tick(w, 60)
	_check(f.carts.is_empty() or f.carts[0].pos != start, "it moves toward her")
	# Break a wheel: intercepted.
	w.sim.hazard_hit(f.carts[0].slot, 999999)
	var broke := false
	for i in 3:
		_tick(w, 1)
		for e in w.runner.events:
			if e.type == "cart_broken":
				broke = true
	_check(broke and f.intercepted == 1, "a broken cart is intercepted")
	# Let a cart arrive: she eats it and is healed 3%.
	var boss := _boss(w)
	boss.health_milli = boss.max_health() * 1000 * 90 / 100
	f.carts.append({"slot": w.runner.add_minion(0, &"offering_cart", f.center + Vector2i(200, 0)), "pos": f.center + Vector2i(200, 0)})
	var before := boss.health_milli
	_tick(w, 40)
	_check(f.delivered == 1 and boss.health_milli > before, "an eaten cart heals her")
	f.delivered = 4
	f.carts.append({"slot": w.runner.add_minion(0, &"offering_cart", f.center + Vector2i(200, 0)), "pos": f.center + Vector2i(200, 0)})
	_tick(w, 40)
	_check(f.phase_no == 2 and f.rest > 0, "five carts eaten: phase 2 after a rest")
	_check(w.sim.fighters[w.p].health_milli == w.sim.fighters[w.p].max_health() * 1000, "the rest heals the party")


func _test_floor() -> void:
	var w := _world()
	var f := _start(w, 1)
	var boss := _boss(w)
	boss.health_milli = 1000
	_tick(w, 3)
	_check(boss.status != FighterState.Status.KO and boss.health_milli >= f.floor_milli(boss), "she cannot fall below her phase's floor")
	_check(f.phase_no == 2, "reaching it ends phase 1")


func _test_pit() -> void:
	var w := _world()
	var f := _start(w, 2)
	_tick(w, god_geyser_every(f) + 2)
	_check(f.geysers.size() > 0, "geysers are marked")
	for g in f.geysers:
		_check(not f.on_lane(g.pos), "a geyser never erupts on a plank")
	var spot: Vector2i = f.geysers[0].pos
	w.sim.fighters[w.p].pos = spot * CombatSim.UNITS_PER_PX
	var hurt := 0
	for i in f.god.geyser_telegraph + 5:
		_tick(w, 1, false)
		for e in w.runner.events:
			if e.type == "field_hurt" and e.fighter == w.p:
				hurt += 1
	_check(hurt >= 1, "a player standing on a geyser is hurt")
	f.larvae.clear()
	_tick(w, f.god.larva_every)
	_check(f.larvae.size() > 0, "larvae crawl out")
	var larva: Dictionary = f.larvae[0]
	larva.ticks = 2
	w.sim.fighters[w.p].pos = larva.pos * CombatSim.UNITS_PER_PX
	var burst := false
	for i in 5:
		_tick(w, 1, false)
		for e in w.runner.events:
			if e.type == "larva_burst":
				burst = true
	_check(burst, "a larva bursts when its fuse is out")


func god_geyser_every(f: SkrabbaFight) -> int:
	return f.god.geyser_every


func _test_hands() -> void:
	var w := _world()
	var f := _start(w, 3)
	_check(f.hand_list.size() == 6, "six hands rise")
	var struck := false
	var warned := 0
	var landed := 0
	for i in 400:
		_tick(w, 1)
		for e in w.runner.events:
			if e.type == "hand_strike":
				struck = true
			elif e.type == "strike_warn":
				warned += 1
				_check(e.has("kind") and e.has("pos") and e.ticks > 0, "a warning carries its kind, place and time")
			elif e.type == "strike":
				landed += 1
	_check(struck and f.strikes.size() >= 0, "the hands strike")
	# Every blow is announced once, as it is called (the sound thread's wind-up cue), and lands after.
	_check(warned > 0 and warned >= landed, "each blow is warned before it lands (%d warned, %d landed)" % [warned, landed])
	var kinds := {}
	for h in f.hand_list:
		kinds[h.kind] = true
	_check(kinds.size() == 3, "slam, sweep and clap")
	# A hand that is broken stops its pattern.
	var h: Dictionary = f.hand_list[0]
	w.sim.hazard_hit(h.slot, 999999)
	h.timer = 1
	var before := 0
	for e in f.strikes:
		before += 1
	f.strikes.clear()
	_tick(w, 3)
	var from_broken := false
	for e in w.runner.events:
		if e.type == "hand_strike" and e.slot == h.slot:
			from_broken = true
	_check(not from_broken and before >= 0, "a broken hand's pattern stops")
	for hand in f.hand_list:
		w.sim.hazard_hit(hand.slot, 999999)
	_tick(w, 3)
	_check(f.phase_no == 4, "all six hands down: phase 4")


func _test_hoard() -> void:
	var w := _world()
	var f := _start(w, 4)
	_check(f.plate_list.size() == 6, "six plates")
	_tick(w, 3)
	_check(_boss(w).is_invulnerable(), "she is plated and untouchable")
	var glint: Dictionary = {}
	var other: Dictionary = {}
	for p in f.plate_list:
		if p.order == f.plate_next:
			glint = p
		elif other.is_empty():
			other = p
	_check(w.sim.fighters[other.slot].is_invulnerable(), "only the glinting plate can be broken")
	_check(not w.sim.fighters[glint.slot].is_invulnerable(), "the glinting plate can")
	# Coins: Shiny.
	f.coins.append(w.sim.fighters[w.p].pos / CombatSim.UNITS_PER_PX)
	_tick(w, 2)
	_check(f.shiny.has(w.p), "a coin makes you Shiny")
	var b: BuffData = w.sim.fighters[w.p].buff
	_check(b != null and b.id == &"shiny", "Shiny is a buff")
	f.phase_ticks = f.god.shiny_hunt_every - 1
	_tick(w, 1)
	var hunted := false
	for st in f.strikes:
		if st.kind == &"hunt":
			hunted = true
	_check(hunted, "her slams hunt the Shiny")
	# Break them in order.
	for order in 6:
		for p in f.plate_list:
			if p.order == order:
				w.sim.fighters[p.slot].parry_immunity_ticks = 0
				w.sim.hazard_hit(p.slot, 999999)
		_tick(w, 3)
	_check(f.phase_no == 5, "all plates broken: phase 5")


func _test_heart() -> void:
	var w := _world()
	var f := _start(w, 5)
	_check(f.singing and w.sim.config.arena_half_width == f.god.arena_start_px, "the lullaby plays and the arena is whole")
	_tick(w, 3)
	_check(not _boss(w).is_invulnerable(), "she is hurt while the lullaby plays")
	# A player outside the ring is slowed.
	w.sim.fighters[w.p].pos = (f.ring + Vector2i(f.god.ring_px + 200, 0)) * CombatSim.UNITS_PER_PX
	var slowed := false
	for i in 25:
		_tick(w, 1)
		var st = w.sim.fighters[w.p].status_effect
		if st != null and st.id == &"slowed":
			slowed = true
		w.sim.fighters[w.p].pos = (f.ring + Vector2i(f.god.ring_px + 200, 0)) * CombatSim.UNITS_PER_PX
	_check(slowed, "outside the ring of light you fall asleep (slowed)")
	f.phase_ticks = f.god.lullaby_ticks + 5
	_tick(w, 2)
	_check(not f.singing and _boss(w).is_invulnerable(), "when the song stops she is untouchable")
	var half: int = w.sim.config.arena_half_width
	f.phase_ticks = f.god.shrink_ticks
	_tick(w, 2)
	_check(w.sim.config.arena_half_width < half and w.sim.config.arena_half_width == f.god.arena_end_px, "the arena shrinks")


func _test_checkpoints() -> void:
	var w := _world()
	var f := _start(w, 2)
	var boss := _boss(w)
	boss.health_milli = boss.max_health() * 1000 * 70 / 100
	f.start_health = boss.health_milli
	boss.health_milli = boss.max_health() * 1000 * 61 / 100
	var me: FighterState = w.sim.fighters[w.p]
	me.health_milli = 0
	me.status = FighterState.Status.KO
	var cp := false
	for i in 3:
		_tick(w, 1, false)
		for e in w.runner.events:
			if e.type == "checkpoint":
				cp = true
	_check(cp and f.retries_left == f.god.retries - 1, "a wipe is a checkpoint")
	_check(f.phase_no == 2 and f.rest > 0, "the phase starts again after a rest")
	_check(boss.health_milli == f.start_health, "she is back to her Health at the phase's start")
	_check(w.sim.fighters[w.p].status != FighterState.Status.KO and not w.runner.failed, "and everyone stands")
	f.retries_left = 0
	var me2: FighterState = w.sim.fighters[w.p]
	me2.health_milli = 0
	me2.status = FighterState.Status.KO
	var fell := false
	for i in 3:
		_tick(w, 1, false)
		for e in w.runner.events:
			if e.type == "fell":
				fell = true
	_check(fell and w.runner.failed, "with no retries left the run is lost")


func _test_win() -> void:
	var w := _world()
	var f := _start(w, 5)
	_boss(w).health_milli = 1
	w.sim.hazard_hit(w.runner.camps[0].slots[0], 999999)
	var god_beaten := false
	var boss_beaten := false
	for i in 5:
		_tick(w, 1)
		for e in w.runner.events:
			god_beaten = god_beaten or e.type == "god_beaten"
			boss_beaten = boss_beaten or e.type == "boss_beaten"
	_check(god_beaten and boss_beaten, "she falls: god_beaten")
	_check(w.runner.camps[0].chest == WorldRunner.Chest.READY, "her chest is ready")
	_check(w.runner.xp > 0, "and she gave XP")
	var loot := WorldLoot.god_chest(ARENA, load("res://data/loot/chest_config.tres"), load("res://data/loot/gear_pool.tres"), 4, &"barbarian", 9)
	var rare := false
	for piece in loot.gear:
		rare = rare or int(piece.rarity) >= 2
	_check(not loot.gear.is_empty() and rare, "the god's chest holds a Rare")
	_check(f != null, "sanity")


func _test_determinism() -> void:
	var a := _world(8)
	var b := _world(8)
	_start(a, 3)
	_start(b, 3)
	_tick(a, 600)
	_tick(b, 600)
	_check(a.runner.checksum() == b.runner.checksum(), "two runs agree")
