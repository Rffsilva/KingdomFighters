extends SceneTree
## Balance check: plays Versus rounds AI vs AI with the presets, headless, and
## prints how long rounds last and how much Super gauge each side builds.
## Run with:
##   godot --headless --path . --script res://tools/balance_sim.gd
## Optional arguments after `--`: rounds per matchup (default 40), e.g.
##   godot --headless --path . --script res://tools/balance_sim.gd -- 100
## More options after the rounds, as key=value: `set=1` starts both sides on
## weapon set 2, `only=Monk` plays only that preset's matchups, `passive=0`
## skips the blowouts, `gauge=0` turns Supers and Ultimates off, `level=15`
## plays the presets at that level (their stats scaled down to the points that
## level has, same gear). It ends with
## each preset's duel win rate and the average damage a fighter deals and takes
## in a duel round (weapon attacks and Specials: the damage that fills the
## Super gauge), which sets the gauge coefficients (see sim_config.gd).
## The AI never casts Specials, so this tool adds that on top of it: when the
## AI is free and pressing nothing, it casts a random affordable Special now
## and then (SPECIAL_PERCENT per tick), as a player would.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
## The Versus AI (see versus.gd).
const AI_PROFILE: AiProfile = preload("res://data/ai/versus.tres")
const Versus := preload("res://scripts/game/versus.gd")
const START_POS := [Vector2i(-120, 0), Vector2i(120, 0)]
const START_FACING := [0, 4]
## Rounds that go past this are cut (a 99 second round timer).
const MAX_TICKS := 99 * CombatSim.TICKS_PER_SECOND
## Chance per free tick to cast a Special the fighter can afford.
const SPECIAL_PERCENT := 10

var _rng := RandomNumberGenerator.new()
## The weapon set both sides start every round with (0 or 1).
var _start_set := 0
## Duel wins and rounds per preset name, for the summary.
var _record := {}
## False with `gauge=0`: nobody casts Supers or Ultimates.
var _use_gauge := true
## The presets' level with `level=`, 0 to keep theirs.
var _level := 0
## Duel totals for the summary: gauge-filling damage dealt by round winners and
## by losers (losers' includes timeouts' lower-Health side), and fighter rounds.
var _dealt := [0, 0]
var _duel_rounds := 0
var _built_bars := 0.0


func _init() -> void:
	var rounds := 40
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		rounds = int(args[0])
	var only := ""
	var blowouts := true
	for arg in args.slice(1):
		var kv: PackedStringArray = arg.split("=")
		match kv[0]:
			"set": _start_set = clampi(int(kv[1]), 0, 1)
			"only": only = kv[1]
			"passive": blowouts = kv[1] != "0"
			"gauge": _use_gauge = kv[1] != "0"
			"level": _level = int(kv[1])
	var presets := CATALOG.presets
	var rules := CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	for p in presets:
		var f := _fighter(p)
		var s := CombatSim.new(CONFIG, 1)
		s.add_fighter(f, Vector2i.ZERO, 0)
		var st := s.fighters[0]
		print("%s: Health %d, Mana %d (+%.1f/s), Stamina %d (+%.1f/s), defense %d, Barrier %d, gauge %.1f bars" % [
			p.display_name, st.max_health(), st.max_mana(), rules.mana_regen_milli_per_second(f) / 1000.0,
			st.max_stamina(), rules.stamina_regen_milli_per_second(f) / 1000.0, f.total_defense(),
			f.max_barrier(), s.super_max_milli(st) / float(CONFIG.super_bar_size * 1000)])
	print("")
	for a in presets.size():
		for b in range(a, presets.size()):
			if only == "" or only in [presets[a].display_name, presets[b].display_name]:
				_matchup(presets[a], presets[b], rounds)
	# Blowouts: against a fighter that never blocks or fights back.
	for a in presets.size():
		for b in presets.size():
			if blowouts and (only == "" or only in [presets[a].display_name, presets[b].display_name]):
				_matchup(presets[a], presets[b], rounds, true)
	print("")
	print("Duel win rates (mirrors left out):")
	var names: Array = _record.keys()
	names.sort_custom(func(x, y): return _record[x][0] * _record[y][1] > _record[y][0] * _record[x][1])
	for n in names:
		print("  %-10s %3d%%  (%d of %d)" % [n, 100 * _record[n][0] / maxi(1, _record[n][1]), _record[n][0], _record[n][1]])
	# Every point one fighter deals, the other takes: on average over all
	# fighters, dealt and taken are the same number.
	var per_round: float = (_dealt[0] + _dealt[1]) / float(maxi(1, 2 * _duel_rounds))
	print("")
	print("Duels (mirrors in): %d rounds. Gauge-filling damage per fighter per round: %.0f dealt, %.0f taken" % [
		_duel_rounds, per_round, per_round])
	print("  round winners deal %.0f and take %.0f" % [
		_dealt[0] / float(maxi(1, _duel_rounds)), _dealt[1] / float(maxi(1, _duel_rounds))])
	print("  gauge built per fighter per round: %.2f bars (with the presets' Spirit)" % [
		_built_bars / maxi(1, 2 * _duel_rounds)])
	quit(0)


func _fighter(p: FighterStats) -> FighterStats:
	var f: FighterStats = PLAYER.duplicate()
	Versus.dress(f, p)
	if _level > 0 and _level < f.level:
		# Scale every stat down to the points the level has.
		for stat in ["strength", "intelligence", "precision", "spirit", "dexterity", "endurance", "carry_weight"]:
			f.set(stat, f.get(stat) * (_level - 1) / maxi(1, f.level - 1))
		f.level = _level
	f.refill_on_ko = false
	return f


## The AI's input for fighter `i`, plus a Special now and then.
func _think(sim: CombatSim, i: int) -> SimInput:
	var f := sim.fighters[i]
	f.stats.ai = AI_PROFILE
	var input := EnemyAi.think(sim, i)
	f.stats.ai = null
	if not _use_gauge:
		input.super_1 = false
		input.super_2 = false
		input.ultimate = false
	var busy := (input.light_attack or input.medium_attack or input.heavy_attack or input.defense
		or input.dodge or input.super_1 or input.super_2 or input.ultimate)
	if busy or f.status != FighterState.Status.FREE or _rng.randi_range(0, 99) >= SPECIAL_PERCENT:
		return input
	var specials := f.specials()
	var k := _rng.randi_range(0, specials.size() - 1)
	if k < 0 or specials[k] == null or not sim.can_start(f, specials[k]):
		return input
	# Nobody casts a heal at full Health.
	if specials[k].heal > 0 and f.health_milli >= f.max_health() * 1000:
		return input
	var t := sim.fighters[1 - i]
	# A projectile only flies in 8 directions: wait until the target is on one.
	if EnemyAi._line_up(f, t, specials[k]) != Facing.NONE:
		return input
	input.move_dir = Facing.from_offset(t.pos.x - f.pos.x, t.pos.y - f.pos.y)
	match k:
		0: input.special_x = true
		1: input.special_b = true
		2: input.special_y = true
	return input


## Plays `rounds` rounds of `a` against `b` (each from an empty gauge) and
## prints the round length and the gauge each side built. A `passive` `b`
## stands still and presses nothing.
func _matchup(a: FighterStats, b: FighterStats, rounds: int, passive := false) -> void:
	var lengths: Array[int] = []
	var wins := [0, 0]
	var timeouts := 0
	var bars := [0.0, 0.0]
	var health_left := [0.0, 0.0]
	# Damage dealt by weapon attacks, Specials and Supers / Ultimates.
	var by_source := [[0, 0, 0], [0, 0, 0]]
	for r in rounds:
		var round_dealt := [0, 0]
		var sim := CombatSim.new(CONFIG, 1000 + r)
		sim.add_fighter(_fighter(a), START_POS[0], START_FACING[0])
		sim.add_fighter(_fighter(b), START_POS[1], START_FACING[1])
		for k in 2:
			sim.fighters[k].weapon_set = _start_set
		# Track the gauge built, not what is left after spending it.
		var built := [0, 0]
		var last := [0, 0]
		var ticks := 0
		_rng.seed = 5000 + r
		while ticks < MAX_TICKS:
			var inputs: Array[SimInput] = []
			for k in 2:
				inputs.append(SimInput.new() if passive and k == 1 else _think(sim, k))
			sim.step(inputs)
			ticks += 1
			for e in sim.events:
				if e.type == "hit":
					var f := sim.fighters[e.attacker]
					var src := _source(sim, f, e.action)
					by_source[e.attacker][src] += e.damage
					if src < 2:
						round_dealt[e.attacker] += e.damage
			for k in 2:
				var g := sim.fighters[k].super_milli
				if g > last[k]:
					built[k] += g - last[k]
				last[k] = g
			if sim.fighters[0].health_milli == 0 or sim.fighters[1].health_milli == 0:
				break
		lengths.append(ticks)
		if ticks >= MAX_TICKS:
			timeouts += 1
		if not passive:
			# The winner has more Health left (KO or timeout).
			var w: int = 0 if sim.fighters[0].health_milli * sim.fighters[1].max_health() >= sim.fighters[1].health_milli * sim.fighters[0].max_health() else 1
			_dealt[0] += round_dealt[w]
			_dealt[1] += round_dealt[1 - w]
			_duel_rounds += 1
			_built_bars += (built[0] + built[1]) / float(CONFIG.super_bar_size * 1000)
		for k in 2:
			var f := sim.fighters[k]
			bars[k] += built[k] / float(CONFIG.super_bar_size * 1000)
			health_left[k] += f.health_milli / float(f.max_health() * 1000)
			if f.health_milli > 0 and sim.fighters[1 - k].health_milli == 0:
				wins[k] += 1
	if not passive and a != b:
		for k in 2:
			var n: String = [a, b][k].display_name
			var rec: Array = _record.get(n, [0, 0])
			_record[n] = [rec[0] + wins[k], rec[1] + rounds]
	lengths.sort()
	var total := 0
	for t in lengths:
		total += t
	var sec := func(t: int) -> String: return "%.1f" % (t / float(CombatSim.TICKS_PER_SECOND))
	print("%s vs %s%s (%d rounds): mean %ss, median %ss, min %ss, max %ss, timeouts %d" % [
		a.display_name, "passive " if passive else "", b.display_name, rounds, sec.call(total / rounds),
		sec.call(lengths[rounds / 2]), sec.call(lengths[0]), sec.call(lengths[-1]), timeouts])
	print("  wins %d / %d, health left %.0f%% / %.0f%%, gauge built per round %.2f / %.2f bars" % [
		wins[0], wins[1], 100.0 * health_left[0] / rounds, 100.0 * health_left[1] / rounds,
		bars[0] / rounds, bars[1] / rounds])
	for k in 2:
		var total_k: int = by_source[k][0] + by_source[k][1] + by_source[k][2]
		print("  %s damage: %d%% weapon, %d%% Specials, %d%% Supers and Ultimates" % [
			[a, b][k].display_name, 100 * by_source[k][0] / maxi(1, total_k),
			100 * by_source[k][1] / maxi(1, total_k), 100 * by_source[k][2] / maxi(1, total_k)])


## 0 = weapon attack, 1 = Special, 2 = Super or Ultimate, for the action with
## id `id` of fighter `f`.
func _source(sim: CombatSim, f: FighterState, id: StringName) -> int:
	for a in f.specials():
		if a and a.id == id:
			return 1
	var w := sim.weapon_of(f)
	for a in [w.light_attack, w.medium_attack, w.heavy_attack, w.defense]:
		if a and a.id == id:
			return 0
	return 2
