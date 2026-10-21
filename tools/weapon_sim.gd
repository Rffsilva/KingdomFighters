extends SceneTree
## Weapon attack battle test: plays every weapon's move set against every other
## one, AI vs AI, with weapon attacks only (no Skills, no Super gauge), and
## times how fast each clears a pack of mobs. Headless.
##   godot --headless --path . --script res://tools/weapon_sim.gd -- 10
## The argument after `--` is the rounds per duel matchup (default 10). Then,
## as key=value: `part=2/4` plays only every 4th matchup starting at the 2nd
## (to split the run over several processes; each prints REC lines that
## tools/weapon_sim_sum.py adds up), `clear=0` skips the mob pack.
## Every weapon is set to the same base damage (BASE_DAMAGE, two-handed +20%
## as in the family table, docs/content/weapon-classes.md) and both fighters
## have no stats and no armor, so only the move sets differ: their frame data,
## reach, area, hitstun, damage percents and push (see tools/weapon_chart.py).
## Weapons that share a move set are played once.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const AI_PROFILE: AiProfile = preload("res://data/ai/versus.tres")
const BASE_DAMAGE := 15
const TWO_HANDED_PERCENT := 120
const LEVEL := 30
const START_POS := [Vector2i(-120, 0), Vector2i(120, 0)]
const START_FACING := [0, 4]
const MAX_TICKS := 99 * CombatSim.TICKS_PER_SECOND
## The mob pack: this many fighters that stand still, with this much Health,
## spread around a point in front of the attacker.
const MOBS := 6
const MOB_HEALTH := 60
const MOB_SPREAD := 70


func _init() -> void:
	var rounds := 10
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		rounds = int(args[0])
	var part := 0
	var parts := 1
	var clear := true
	for arg in args.slice(1):
		var kv: PackedStringArray = arg.split("=")
		match kv[0]:
			"part":
				part = int(kv[1].split("/")[0]) - 1
				parts = int(kv[1].split("/")[1])
			"clear": clear = kv[1] != "0"
	var weapons := _move_sets()
	var record := {}
	var lengths := {}
	for w in weapons:
		record[w.display_name] = [0, 0]
		lengths[w.display_name] = 0
	var matchup := -1
	for a in weapons.size():
		for b in range(a + 1, weapons.size()):
			matchup += 1
			if matchup % parts != part:
				continue
			var wins := [0, 0]
			for r in rounds:
				var result := _duel(weapons[a], weapons[b], r)
				if result[0] >= 0:
					wins[result[0]] += 1
				for k in 2:
					lengths[[weapons[a], weapons[b]][k].display_name] += result[1]
			for k in 2:
				var n: String = [weapons[a], weapons[b]][k].display_name
				record[n] = [record[n][0] + wins[k], record[n][1] + rounds]
	for n in record:
		print("REC duel\t%s\t%d\t%d\t%d" % [n, record[n][0], record[n][1], lengths[n]])
	print("Weapon attack duels (base damage %d, no stats, no Skills), %d rounds per matchup:" % [BASE_DAMAGE, rounds])
	var names: Array = record.keys()
	names.sort_custom(func(x, y): return record[x][0] * record[y][1] > record[y][0] * record[x][1])
	for n in names:
		print("  %-26s %3d%%  (%d of %d), mean round %.1fs" % [n, 100 * record[n][0] / maxi(1, record[n][1]),
			record[n][0], record[n][1], lengths[n] / float(maxi(1, record[n][1])) / CombatSim.TICKS_PER_SECOND])
	if not clear:
		quit(0)
		return
	print("")
	print("Mob pack (%d mobs, %d Health each, standing still): seconds to clear" % [MOBS, MOB_HEALTH])
	var clears := []
	for w in weapons:
		clears.append([w.display_name, _clear(w)])
	clears.sort_custom(func(x, y): return x[1] < y[1])
	for c in clears:
		print("REC clear\t%s\t%d" % c)
		print("  %-26s %s" % [c[0], "%.1fs" % (c[1] / float(CombatSim.TICKS_PER_SECOND)) if c[1] < MAX_TICKS else "not cleared"])
	quit(0)


## One weapon per move set, with BASE_DAMAGE, named after every weapon that uses the set.
func _move_sets() -> Array[WeaponData]:
	var out: Array[WeaponData] = []
	var by_light := {}
	var dir := DirAccess.open("res://data/weapons")
	var folders := dir.get_directories()
	folders.sort()
	for d in folders:
		var path := "res://data/weapons/%s/%s.tres" % [d, d]
		if d == "training_dummy" or not ResourceLoader.exists(path):
			continue
		var w: WeaponData = load(path)
		var key := w.light_attack.resource_path
		if by_light.has(key):
			by_light[key].display_name += ", " + w.display_name
			continue
		var copy: WeaponData = w.duplicate()
		copy.damage = BASE_DAMAGE * (TWO_HANDED_PERCENT if w.two_handed else 100) / 100
		by_light[key] = copy
		out.append(copy)
	return out


func _fighter(w: WeaponData) -> FighterStats:
	var f: FighterStats = PLAYER.duplicate()
	f.display_name = w.display_name
	f.weapon = w
	f.off_hand = null
	f.weapon_2 = null
	f.off_hand_2 = null
	f.specials = []
	f.supers = []
	f.ultimate = null
	f.specials_2 = []
	f.supers_2 = []
	f.ultimate_2 = null
	f.level = LEVEL
	f.refill_on_ko = false
	return f


func _think(sim: CombatSim, i: int) -> SimInput:
	var f := sim.fighters[i]
	f.stats.ai = AI_PROFILE
	var input := EnemyAi.think(sim, i)
	f.stats.ai = null
	input.super_1 = false
	input.super_2 = false
	input.ultimate = false
	return input


## [winner index or -1 on a draw, ticks].
func _duel(a: WeaponData, b: WeaponData, r: int) -> Array:
	var sim := CombatSim.new(CONFIG, 3000 + r)
	sim.add_fighter(_fighter(a), START_POS[0], START_FACING[0])
	sim.add_fighter(_fighter(b), START_POS[1], START_FACING[1])
	var ticks := 0
	while ticks < MAX_TICKS:
		var inputs: Array[SimInput] = [_think(sim, 0), _think(sim, 1)]
		sim.step(inputs)
		ticks += 1
		if sim.fighters[0].health_milli == 0 or sim.fighters[1].health_milli == 0:
			break
	var h0 := sim.fighters[0].health_milli
	var h1 := sim.fighters[1].health_milli
	return [-1 if h0 == h1 else (0 if h0 > h1 else 1), ticks]


## Ticks the weapon takes to KO the whole mob pack.
func _clear(w: WeaponData) -> int:
	var sim := CombatSim.new(CONFIG, 77)
	sim.add_fighter(_fighter(w), Vector2i(-200, 0), 0)
	for k in MOBS:
		var mob: FighterStats = _fighter(w)
		mob.level = 1
		mob.max_health = MOB_HEALTH
		mob.health_regen_per_second = 0
		var angle := TAU * k / MOBS
		sim.add_fighter(mob, Vector2i(int(cos(angle) * MOB_SPREAD), int(sin(angle) * MOB_SPREAD)), 4)
	var ticks := 0
	while ticks < MAX_TICKS:
		var inputs: Array[SimInput] = [_think(sim, 0)]
		for k in MOBS:
			inputs.append(SimInput.new())
		sim.step(inputs)
		ticks += 1
		var alive := false
		for k in MOBS:
			if sim.fighters[k + 1].status != FighterState.Status.KO:
				alive = true
		if not alive:
			break
	return ticks
