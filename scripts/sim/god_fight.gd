class_name GodFight
extends FieldBoss
## What every race's god fight shares (docs/design/open-world.md, "The six gods"): five phases with a mechanic each,
## a rest between them (everyone healed), checkpoints (the whole party falling starts the phase again, a few times),
## a Health floor per phase so they come in order, telegraphed blows (`strikes`) and the arena that can shrink. A god
## extends this and fills in the hooks:
##   `_arm()`            what phase `phase_no` sets up when its rest is over;
##   `_run_phase(f)`     one tick of the phase;
##   `_phase_finished()` whether the phase's own goal is met (it also ends when the Health drops to its end);
##   `_reset_phase()`    forget what the phase left (helpers are put away before it is called).
## Every number is on RaceGod (data/world/gods/<god>.tres). Integer math, seeded, deterministic.

const LEASH := 150

var god: RaceGod
var phase_no := 0
var rest := 0
var retries_left := 0
var phase_ticks := 0
var start_health := 0
## {kind, pos, aim, ticks, radius, percent, warned}: blows that land when `ticks` runs out.
var strikes: Array[Dictionary] = []


func _init(run: WorldRunner, camp_index: int, boss_slot: int) -> void:
	super(run, camp_index, boss_slot)
	god = run.map.region.god
	retries_left = god.retries


func step() -> void:
	tick += 1
	var f := _boss()
	if f.status == FighterState.Status.KO:
		done = true
		return
	_anchor(f)
	if rest > 0:
		f.dormant = true
		f.parry_immunity_ticks = 3
		rest -= 1
		if rest == 0:
			f.dormant = false
			f.parry_immunity_ticks = 0
			_arm()
			runner.events.append({"type": "phase_start", "camp": camp, "phase": phase_no})
		return
	phase_ticks += 1
	_run_phase(f)
	_strikes()
	_hold_floor(f)
	_maybe_end(f)


# --- Hooks ---

func _arm() -> void:
	pass


func _run_phase(_f: FighterState) -> void:
	pass


func _phase_finished() -> bool:
	return false


func _reset_phase() -> void:
	pass


# --- The fight's frame ---

func _anchor(f: FighterState) -> void:
	var at := _px(boss)
	if _dist_sq(at, center) > LEASH * LEASH:
		f.pos = _toward(at, center, 3) * PX


## The Health, in thousandths, the god cannot fall below in this phase.
func floor_milli(f: FighterState) -> int:
	if phase_no >= 5 or phase_no < 1:
		return 0
	return f.max_health() * 1000 * god.phase_ends[phase_no - 1] / 100


func _hold_floor(f: FighterState) -> void:
	var low := floor_milli(f)
	if low > 0 and f.health_milli < low:
		f.health_milli = low


func _percent(f: FighterState) -> int:
	return f.health_milli * 100 / maxi(1, f.max_health() * 1000)


## Phase `n` starts after `rest_ticks` of rest: the party is healed now.
func _begin(n: int, rest_ticks: int) -> void:
	phase_no = n
	rest = rest_ticks
	phase_ticks = 0
	_clear_helpers()
	start_health = _boss().health_milli
	for p in runner.players:
		var f := sim.fighters[p]
		if f.status != FighterState.Status.KO:
			f.health_milli = f.max_health() * 1000
	runner.events.append({"type": "phase_rest", "camp": camp, "phase": n})


## Puts away whatever the last phase called, then forgets its state.
func _clear_helpers() -> void:
	for s in runner.camps[camp].slots:
		if s != boss and runner._alive(s):
			runner._counted[s] = true
			sim.fighters[s].parry_immunity_ticks = 0
			sim.hazard_hit(s, 999999)
	strikes.clear()
	_reset_phase()
	_arena(god.arena_start_px)


func _arena(half: int) -> void:
	sim.config.arena_half_width = half
	sim.config.arena_half_height = half


func _maybe_end(f: FighterState) -> void:
	if phase_no < 5 and (_phase_finished() or _percent(f) <= god.phase_ends[phase_no - 1]):
		var done_no := phase_no
		runner.events.append({"type": "phase_done", "camp": camp, "phase": done_no})
		_begin(done_no + 1, god.rest_ticks)


## The whole party is down: the phase starts again with everyone at full Health, while retries last.
func on_wipe() -> bool:
	if retries_left <= 0:
		return false
	retries_left -= 1
	runner.stand_party_up()
	var f := _boss()
	f.health_milli = start_health
	_begin(phase_no, god.checkpoint_rest_ticks)
	runner.events.append({"type": "checkpoint", "camp": camp, "phase": phase_no, "retries": retries_left})
	return true


# --- Blows and the people they hit ---

## Telegraphed blows land when their time runs out.
func _strikes() -> void:
	for i in range(strikes.size() - 1, -1, -1):
		if not strikes[i].get("warned", false):
			# A blow just called: the view gives its warning (a sound; the sim is unchanged by it).
			strikes[i].warned = true
			runner.events.append({"type": "strike_warn", "camp": camp, "pos": strikes[i].pos, "kind": strikes[i].kind,
				"ticks": strikes[i].ticks})
		strikes[i].ticks -= 1
		if strikes[i].ticks <= 0:
			_burst(strikes[i].pos, strikes[i].radius, strikes[i].percent)
			runner.events.append({"type": "strike", "camp": camp, "pos": strikes[i].pos, "kind": strikes[i].kind})
			strikes.remove_at(i)


func _burst(at: Vector2i, radius: int, percent: int) -> void:
	for p in _living_players():
		if _dist_sq(_px(p), at) <= radius * radius:
			_hurt(p, percent)


func _nearest_to(at: Vector2i) -> int:
	var best := -1
	var best_d := -1
	for p in _living_players():
		var d := _dist_sq(_px(p), at)
		if best_d < 0 or d < best_d:
			best = p
			best_d = d
	return best
