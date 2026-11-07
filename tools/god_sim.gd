extends SceneTree
## A bot plays a god's fight in the Open World, headless, and prints how long each phase took, to check
## `RaceGod.target_seconds_solo` against the Health the generator solved (docs/design/open-world.md, "The six gods").
## The bot is a sample character of the region's top level that walks to the nearest hostile that is not the god's
## scenery and lets the Combat options fire every attack (`AutoFlags.ALL`); it never dodges or reads a telegraph, so
## it is kept alive (heal=1, the default) and the numbers are the god's time to kill at the bot's damage while the
## mechanics let it hit. A phase that stalls (the bot cannot do what the phase asks) is reported as "stalled" after
## `stall` seconds and skipped by lifting the phase's floor. Run with:
##   godot --headless --path . --script res://tools/god_sim.gd -- region=7 archetype=barbarian level=30 seconds=1800
## `region` is the god's arena in WorldRun.ALL or its id (`sky_roost`, `hoard_arena`, ...; `last` is the last arena in the list). `preset=` is a file of data/presets (default barbarian_greatmaul; `none` for a sample character of `archetype` and `level`). `heal=0` lets the bot die (the god's retries then count).

func _init() -> void:
	var region_no := -1
	var archetype := "barbarian"
	var level := -1
	var seconds := 1800
	var stall := 420
	var heal := true
	var seed_value := 5
	var preset := "barbarian_greatmaul"
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() != 2:
			continue
		match kv[0]:
			"region": region_no = _find(kv[1])
			"archetype": archetype = kv[1]
			"level": level = int(kv[1])
			"preset": preset = kv[1] if kv[1] != "none" else ""
			"seconds": seconds = int(kv[1])
			"stall": stall = int(kv[1])
			"heal": heal = kv[1] != "0"
			"seed": seed_value = int(kv[1])
	if region_no < 0:
		region_no = _last_god()
	var region: WorldRegion = WorldRun.ALL[region_no]
	if region.god == null:
		printerr("region %d is not a god's arena" % region_no)
		quit(1)
		return
	if level < 0:
		level = _zone_top(region)
	var map := WorldGenerator.generate_arena(region, seed_value, 1, level)
	var config: SimConfig = (load("res://data/sim_config.tres") as SimConfig).duplicate()
	config.walls = map.wall_rects()
	config.arena_half_width = map.half_px
	config.arena_half_height = map.half_px
	config.free_attack_stamina = true
	var sim := CombatSim.new(config, seed_value)
	# A level 30 preset (tier 3 or 4 gear, a spread that meets every requirement) by file name, else a sample character.
	var stats: FighterStats
	if preset != "":
		stats = (load("res://data/presets/%s.tres" % preset) as FighterStats).duplicate()
	else:
		stats = SurvivorCards.sample_character(StringName(archetype), level).fighter_stats()
	stats.refill_on_ko = false
	var p := sim.add_fighter(stats, map.spawn, 2)
	var runner := WorldRunner.new(map, sim, [p] as Array[int], level)
	var god_slot := -1
	var input := SimInput.new()
	input.auto_flags = AutoFlags.ALL
	var phase_at := {}
	var phase := 0
	var phase_started := 0
	var beaten := false
	var dealt := 0
	var last_hp := 0
	var stalled: Array[int] = []
	var open_ticks := 0
	var near_ticks := 0
	for t in seconds * 60:
		if god_slot < 0 and not runner.camps.is_empty() and not runner.camps[0].slots.is_empty():
			god_slot = runner.camps[0].slots[0]
			last_hp = sim.fighters[god_slot].health_milli
		var me := sim.fighters[p]
		input.move_dir = _toward(sim, p, _target(sim, p, god_slot))
		runner.step()
		sim.step([input] as Array[SimInput])
		if heal:
			me.health_milli = me.max_health() * 1000
		if god_slot >= 0:
			var hp := sim.fighters[god_slot].health_milli
			dealt += maxi(0, last_hp - hp)
			last_hp = hp
			if not sim.fighters[god_slot].is_invulnerable():
				open_ticks += 1
				var gap := (sim.fighters[god_slot].pos - me.pos) / CombatSim.UNITS_PER_PX
				if gap.length() < 140.0 + sim.fighters[god_slot].stats.radius():
					near_ticks += 1
		for e in runner.events:
			if e.type == "phase_start":
				print("  before it: %d damage dealt, %d s in reach and open" % [dealt / 1000, near_ticks / 60])
				phase = int(e.phase)
				phase_at[phase] = t
				phase_started = t
				print("phase %d begins at %s" % [phase, _clock(t)])
			elif e.type == "god_beaten":
				beaten = true
		if beaten or runner.failed:
			print("%s at %s" % ["the god falls" if beaten else "the outing failed", _clock(t)])
			break
		if phase > 0 and t - phase_started > stall * 60 and not stalled.has(phase):
			stalled.append(phase)
			print("phase %d stalled after %d s: the bot cannot do what it asks" % [phase, stall])
			break
	var god_hp := 0
	if god_slot >= 0:
		god_hp = sim.fighters[god_slot].max_health()
	print("player: %s level %d, god Health %d, damage dealt %d (%d%% of a full bar)" % [
		archetype, level, god_hp, dealt / 1000, dealt / maxi(1, god_hp * 10)])
	print("open to hits %d s, of which %d s in reach: the bot deals %d damage a second there (the generator assumes a number: ASSUMED_DPS in its tools/gen_*_bosses.py)" % [
		open_ticks / 60, near_ticks / 60, dealt / 1000 * 60 / maxi(1, near_ticks)])
	print("target: %d s solo (%s); phases seen: %s" % [region.god.target_seconds_solo, "met" if beaten else "NOT met", phase_at.keys()])
	quit(0 if beaten else 2)


## The top level of the zone whose gate opens onto `arena`.
static func _zone_top(arena: WorldRegion) -> int:
	for r in WorldRun.ALL:
		if r.arena == arena:
			return r.levels.y
	return 30


## A region by its number in WorldRun.ALL, its id (`sky_roost`) or `last`.
static func _find(text: String) -> int:
	if text.is_valid_int():
		return int(text)
	for i in WorldRun.ALL.size():
		if String(WorldRun.ALL[i].id) == text:
			return i
	return _last_god()


static func _last_god() -> int:
	var out := -1
	for i in WorldRun.ALL.size():
		if WorldRun.ALL[i].god != null:
			out = i
	return out


static func _clock(t: int) -> String:
	return "%d:%02d" % [t / 3600, (t / 60) % 60]


## What the bot goes for: the nearest living hostile that is not the god (rods, brood, eggs), else the god.
static func _target(sim: CombatSim, p: int, god_slot: int) -> int:
	var me := sim.fighters[p]
	# While he can be hurt, he is the target (the helpers left standing are nearer, and a person goes to him).
	if god_slot >= 0 and not sim.fighters[god_slot].is_invulnerable():
		return god_slot
	var best := god_slot
	var best_d := 3000 * 3000
	for i in sim.fighters.size():
		if i == p or i == god_slot:
			continue
		var f := sim.fighters[i]
		if f.stats.team == me.stats.team or f.status == FighterState.Status.KO or f.lies_dead():
			continue
		var d := (f.pos - me.pos) / CombatSim.UNITS_PER_PX
		var dd := d.x * d.x + d.y * d.y
		if dd < best_d:
			best_d = dd
			best = i
	return best


## The direction toward the god, or none when close.
static func _toward(sim: CombatSim, p: int, god_slot: int) -> int:
	if god_slot < 0:
		return Facing.NONE
	var me := sim.fighters[p]
	var g := sim.fighters[god_slot]
	var d := (g.pos - me.pos) / CombatSim.UNITS_PER_PX
	if d.length() < 90.0 + g.stats.radius() or g.stats.team == me.stats.team:
		return Facing.NONE
	return Facing.from_offset(d.x, d.y)
