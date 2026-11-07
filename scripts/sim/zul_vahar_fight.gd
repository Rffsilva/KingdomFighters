class_name ZulVaharFight
extends GodFight
## The demons' god fight (docs/design/ember-marches.md, section 3), run by WorldRunner in the Throne of Cinders: five
## clauses with a rule set and a job each, a rest between them (everyone healed) and checkpoints (the whole party falling
## starts the phase again, a few times). He cannot fall below the end of his phase's Health, so the clauses come in
## order. Every number is on ZulGod (data/world/gods/zul_vahar.tres). Integer math, seeded, deterministic.
##   1 No dodging: gavel lines cross the arena; a dodge costs Health; walk the gaps or parry.
##   2 The burning floor: two hands of fire turn about him like a clock; dodge through them.
##   3 The debt: no healing at all; collectors run for the weakest player and steal; break them first.
##   4 The pylons: four pylons mend him; stand on one to cut it, the rest of the party strikes.
##   5 The final judgement: one hand of the clock, collectors, and the court changes its rule every 15 seconds.

const TURN_FULL := 360000

var zul: ZulGod
var broken := 0
## {pos, horizontal, ticks, half}: gavel lines that land when `ticks` runs out (the line crosses the whole arena).
var lanes: Array[Dictionary] = []
## {slot, pos}: the collectors on their way.
var collectors: Array[Dictionary] = []
var collected := 0
## The clock: the angle of the first hand, in thousandths of a degree; the hit cooldowns per player.
var clock := 0
var _rehit := {}
## {pos, cut (ticks left), touch (ticks a player has stood in its ring)}.
var pylon_list: Array[Dictionary] = []
## The rule now read out (&"" for none), its state (&"idle" | &"warn" | &"hold"), ticks left, and who breached it.
var rule := &""
var rule_state := &"idle"
var rule_left := 0
var rules_read := 0
var breached := {}
var _was_dodging := {}
var _last_health := {}
var _heal_acc := 0


func _init(run: WorldRunner, camp_index: int, boss_slot: int) -> void:
	super(run, camp_index, boss_slot)
	zul = god as ZulGod
	_begin(1, god.rest_ticks)


func _begin(n: int, rest_ticks: int) -> void:
	super(n, rest_ticks)
	_remember_health()


func step() -> void:
	if rest > 0:
		_remember_health()
	super()


func _arm() -> void:
	match phase_no:
		2:
			clock = _rng.range_int(0, TURN_FULL - 1)
		4:
			for k in zul.pylons:
				pylon_list.append({"pos": _ring(center, k, zul.pylons, zul.pylon_ring_px), "cut": 0, "touch": 0})
		5:
			clock = _rng.range_int(0, TURN_FULL - 1)
			rule_left = zul.rule_every


func _run_phase(f: FighterState) -> void:
	match phase_no:
		1:
			_lanes(f)
			_police(ClauseRules.DODGE)
		2:
			_clock(f, zul.clock_hands, true)
		3:
			_debt(f)
		4:
			_pylons(f)
		5:
			_judgement(f)
	_lane_strikes()


func _phase_finished() -> bool:
	if phase_no >= 5:
		return false
	var limit: int = [zul.phase_1_ticks, zul.phase_2_ticks, zul.phase_3_ticks, zul.phase_4_ticks][phase_no - 1]
	return phase_ticks >= limit


func _reset_phase() -> void:
	lanes.clear()
	collectors.clear()
	pylon_list.clear()
	breached.clear()
	_rehit.clear()
	rule = &""
	rule_state = &"idle"
	rule_left = 0


# --- Rules ---

## Every player who breaks `clause` pays the breach. A dodge is one breach however long it lasts.
func _police(clause: StringName) -> void:
	for p in _living_players():
		var f := sim.fighters[p]
		var was: bool = _was_dodging.get(p, false)
		if ClauseRules.broken(f, clause, was) and clause == ClauseRules.DODGE:
			_hurt(p, zul.breach_percent)
			broken += 1
			runner.events.append({"type": "clause_broken", "camp": camp, "fighter": p, "rule": clause})
		_was_dodging[p] = ClauseRules.dodging(f)


## Health may not rise: whatever mends a player is undone at once (regeneration, potions, lifesteal, heals).
func _no_healing() -> void:
	for p in _living_players():
		var f := sim.fighters[p]
		var last: int = _last_health.get(p, f.health_milli)
		if f.health_milli > last:
			f.health_milli = last
			if tick % 60 == 0:
				runner.events.append({"type": "heal_denied", "camp": camp, "fighter": p})
		_last_health[p] = f.health_milli


func _remember_health() -> void:
	for p in runner.players:
		_last_health[p] = sim.fighters[p].health_milli
		_was_dodging[p] = false


# --- 1 No Dodging ---

func _lanes(_f: FighterState) -> void:
	if phase_ticks % zul.lanes_every == 1:
		var span := sim.config.arena_half_width
		var horizontal := _rng.range_int(0, 1) == 1
		var gap := _rng.range_int(-span / 2, span / 2)
		for k in zul.lanes_per_wave:
			# Lanes evenly across the arena with one wide gap (where the gap would be, there is no lane).
			var offset := -span + (k * 2 + 1) * span / zul.lanes_per_wave
			if absi(offset - gap) < 260:
				offset += 520 if offset <= gap else -520
			offset = clampi(offset, -span + zul.lane_half, span - zul.lane_half)
			var at := center + (Vector2i(0, offset) if horizontal else Vector2i(offset, 0))
			lanes.append({"pos": at, "horizontal": horizontal, "ticks": zul.lane_telegraph, "half": zul.lane_half})
		runner.events.append({"type": "lanes", "camp": camp})


func _lane_strikes() -> void:
	for i in range(lanes.size() - 1, -1, -1):
		lanes[i].ticks -= 1
		if lanes[i].ticks <= 0:
			for p in _living_players():
				var d: Vector2i = _px(p) - lanes[i].pos
				if (absi(d.y) if lanes[i].horizontal else absi(d.x)) <= lanes[i].half:
					_hurt(p, zul.lane_percent)
			runner.events.append({"type": "lane_struck", "camp": camp, "pos": lanes[i].pos})
			lanes.remove_at(i)


# --- 2 The Burning Floor (and the clock of the last clause) ---

## The hands turn: `speed_up` makes the turn faster as the phase goes on.
func _clock(_f: FighterState, count: int, speed_up: bool) -> void:
	var turn := zul.turn_ticks
	if speed_up:
		var limit := zul.phase_2_ticks
		turn = turn * 100 / (100 + zul.turn_speedup_percent * mini(phase_ticks, limit) / limit)
	clock = (clock + TURN_FULL / maxi(1, turn)) % TURN_FULL
	if phase_ticks < zul.hand_grace:
		return
	for p in _rehit.keys():
		_rehit[p] -= 1
		if _rehit[p] <= 0:
			_rehit.erase(p)
	for h in count:
		var tip := hand_tip(h, count)
		for p in _living_players():
			if _rehit.has(p):
				continue
			if _segment_dist_sq(_px(p), center, tip) <= zul.hand_half_px * zul.hand_half_px:
				_rehit[p] = zul.hand_rehit
				_hurt(p, zul.burn_percent)
				runner.events.append({"type": "hand_burn", "camp": camp, "fighter": p})


## The far end of hand `h` of `count`, in pixels.
func hand_tip(h: int, count: int) -> Vector2i:
	var a := (clock + TURN_FULL * h / count) % TURN_FULL * ORBIT / TURN_FULL
	return center + Vector2i(CombatSim.ORBIT_COS[a] * zul.hand_len_px / 1000,
		CombatSim.ORBIT_COS[(a + ORBIT * 3 / 4) % ORBIT] * zul.hand_len_px / 1000)


## The squared distance from point `p` to the segment `a` to `b`.
static func _segment_dist_sq(p: Vector2i, a: Vector2i, b: Vector2i) -> int:
	var ab := b - a
	var len2 := maxi(1, ab.x * ab.x + ab.y * ab.y)
	var t := clampi((p - a).x * ab.x + (p - a).y * ab.y, 0, len2)
	var near := a + Vector2i(ab.x * t / len2, ab.y * t / len2)
	var d := p - near
	return d.x * d.x + d.y * d.y


# --- 3 The Debt ---

func _debt(f: FighterState) -> void:
	_no_healing()
	_collectors(f, zul.collector_max)


func _collectors(f: FighterState, cap: int) -> void:
	if phase_ticks % zul.collector_every == 1 and collectors.size() < cap:
		var from := _ring(center, (collected + collectors.size() + phase_ticks / zul.collector_every) % 8, 8,
			sim.config.arena_half_width - 150)
		collectors.append({"slot": runner.add_minion(camp, &"collector", from), "pos": from})
		runner.events.append({"type": "collector_in", "camp": camp, "pos": from, "say": "A collector comes for the weakest of you!"})
	for i in range(collectors.size() - 1, -1, -1):
		var c: Dictionary = collectors[i]
		var cf := sim.fighters[c.slot]
		if cf.status == FighterState.Status.KO:
			runner.events.append({"type": "collector_broken", "camp": camp, "pos": c.pos})
			collectors.remove_at(i)
			continue
		var prey := _weakest()
		if prey >= 0:
			c.pos = _toward(c.pos, _px(prey), zul.collector_speed)
			cf.pos = c.pos * PX
			if _dist_sq(c.pos, _px(prey)) <= zul.collector_grab_px * zul.collector_grab_px:
				_hurt(prey, zul.collector_percent)
				sim.heal(f, f.max_health() * 1000 * zul.collector_heal_percent / 100)
				collected += 1
				runner.events.append({"type": "collected", "camp": camp, "fighter": prey})
				runner._counted[c.slot] = true
				sim.hazard_hit(c.slot, 999999)
				collectors.remove_at(i)


## The living player with the least Health (a share of their own maximum).
func _weakest() -> int:
	var best := -1
	var best_share := -1
	for p in _living_players():
		var f := sim.fighters[p]
		var share := f.health_milli * 1000 / maxi(1, f.max_health() * 1000)
		if best_share < 0 or share < best_share:
			best = p
			best_share = share
	return best


# --- 4 The Pylons ---

func _pylons(f: FighterState) -> void:
	var feeding := 0
	for py in pylon_list:
		if py.cut > 0:
			py.cut -= 1
			continue
		feeding += 1
		var held := false
		for p in _living_players():
			if _dist_sq(_px(p), py.pos) <= zul.pylon_cut_px * zul.pylon_cut_px:
				held = true
				break
		py.touch = py.touch + 1 if held else 0
		if py.touch >= zul.pylon_hold:
			py.cut = zul.pylon_cut_ticks
			py.touch = 0
			runner.events.append({"type": "pylon_cut", "camp": camp, "pos": py.pos, "say": "A pylon is cut."})
	if feeding > 0:
		_heal_acc += f.max_health() * zul.pylon_heal_ppm * feeding
		var whole := _heal_acc / 60000
		_heal_acc -= whole * 60000
		if whole > 0:
			sim.heal(f, whole)


func pylons_feeding() -> int:
	var n := 0
	for py in pylon_list:
		if py.cut <= 0:
			n += 1
	return n


# --- 5 The Final Judgement ---

func _judgement(f: FighterState) -> void:
	_clock(f, zul.final_hands, false)
	_collectors(f, zul.final_collector_max)
	match rule_state:
		&"idle":
			rule_left -= 1
			if rule_left <= 0:
				var rules: Array[StringName] = [ClauseRules.DODGE, ClauseRules.HEAL, ClauseRules.DEFEND, ClauseRules.ATTACK]
				rule = rules[rules_read % rules.size()]
				rules_read += 1
				rule_state = &"warn"
				rule_left = zul.rule_warn
				breached.clear()
				runner.events.append({"type": "rule_read", "camp": camp, "rule": rule, "say": ClauseRules.LINES[rule]})
		&"warn":
			rule_left -= 1
			_remember_health()
			if rule_left <= 0:
				rule_state = &"hold"
				rule_left = zul.rule_hold_short if rule == ClauseRules.ATTACK else zul.rule_hold
		_:
			rule_left -= 1
			if rule == ClauseRules.HEAL:
				_no_healing()
			else:
				for p in _living_players():
					var pf := sim.fighters[p]
					var was: bool = _was_dodging.get(p, false)
					if not breached.has(p) and ClauseRules.broken(pf, rule, was):
						breached[p] = true
						_hurt(p, zul.breach_percent)
						broken += 1
						runner.events.append({"type": "clause_broken", "camp": camp, "fighter": p, "rule": rule})
					_was_dodging[p] = ClauseRules.dodging(pf)
			if rule_left <= 0:
				rule_state = &"idle"
				rule_left = zul.rule_every
				rule = &""


func checksum() -> int:
	var parts: Array[String] = [str(phase_no), str(rest), str(retries_left), str(broken), str(lanes.size()),
		str(collectors.size()), str(collected), str(clock), str(pylons_feeding()), str(rule), str(rule_state),
		str(rule_left), str(tick)]
	return ("|".join(parts)).hash()
