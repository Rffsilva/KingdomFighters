class_name UlgrimFight
extends GodFight
## The trolls' god fight (docs/design/troll-lands.md, section 5), run by WorldRunner in the Mountain's Heart: the arena is
## Ulgrim's body, so the room itself is the puzzle. Five phases (numbers on UlgrimGod, data/world/gods/ulgrim.tres):
##   1 The Heave: lines of slabs are marked, then heave up (hurting what stands on them); his rubble spray is stopped
##     by a risen slab between him and you.
##   2 The Walls Close: the arena closes round the middle and opens again; stand at a wall as it moves and it crushes;
##     quake lines run across the narrow floor.
##   3 The Slope: the floor tilts and drifts everyone toward a gutter that hurts; the way it tilts turns, shown first;
##     boulders roll down the slope along lanes marked first.
##   4 The Four Quarters: two opposite quarters of the floor sink (hurt and slow), then the other two, shown first;
##     stalactites fall on the raised quarters so no one camps.
##   5 The Mountain Stands: he breathes in cycles: armored while the slabs heave and the rubble flies, then his Heart
##     opens for a window while the walls close in. The last Health.
## Integer math, seeded, deterministic.

## {pos, state (0 down, 1 marked, 2 risen), ticks}: nine slabs in rows; the middle one (4) is his.
var slabs: Array[Dictionary] = []
## {pos, ticks}: rubble coming down.
var rocks: Array[Dictionary] = []
var _heave_timer := 0
var _spray_timer := 0
var _quake_timer := 0
## The slope: the way it drifts now (unit step) and next, ticks to the turn.
var slope_dir := Vector2i(1, 0)
var slope_next := Vector2i(1, 0)
var slope_timer := 0
## {pos, dir, ticks, hit}: boulders on the slope; ticks above 0 is the warning.
var rollers: Array[Dictionary] = []
var _roll_timer := 0
## The four quarters: bit k is the quarter k (x, y) sunk now; the mask after the flip.
var sunk_mask := 0
var next_mask := 0
var quarter_timer := 0
var quarter_warn := false
var _fall_timer := 0
## Phase 5: his Heart is open.
var open := false
var wall_half := 1500
var _slow_ticks := 0

const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]


func _init(run: WorldRunner, camp_index: int, boss_slot: int) -> void:
	super(run, camp_index, boss_slot)
	_begin(1, god.rest_ticks)


func is_god() -> bool:
	return true


func _u() -> UlgrimGod:
	return god as UlgrimGod


func _arm() -> void:
	var u := _u()
	slabs.clear()
	for r in 3:
		for c in 3:
			slabs.append({"pos": center + Vector2i((c - 1) * u.slab_gap, (r - 1) * u.slab_gap), "state": 0, "ticks": 0})
	_heave_timer = u.heave_every / 2
	_spray_timer = u.spray_every / 2
	_quake_timer = u.quake_every
	wall_half = u.arena_start_px
	match phase_no:
		3:
			slope_dir = DIRS[_rng.range_int(0, 3)]
			slope_next = slope_dir
			slope_timer = u.slope_every
			_roll_timer = u.roll_every
		4:
			sunk_mask = 0b1001
			next_mask = 0b0110
			quarter_timer = u.quarter_every
			_fall_timer = u.fall_every
		5:
			open = false


func _reset_phase() -> void:
	slabs.clear()
	rocks.clear()
	rollers.clear()
	sunk_mask = 0
	next_mask = 0
	quarter_warn = false
	open = false
	wall_half = god.arena_start_px


func _phase_finished() -> bool:
	return phase_no < 5 and phase_ticks >= _u().phase_ticks_max


func _run_phase(f: FighterState) -> void:
	var u := _u()
	match phase_no:
		1:
			_heave()
			_spray(u.spray_every)
		2:
			_walls(u.wall_cycle)
			_quakes(u.quake_every)
		3:
			_slope(f)
		4:
			_quarters()
		5:
			_breath(f)
	_rocks()


# --- Slabs, rubble and quakes (1 and 5) ---

func _heave() -> void:
	var u := _u()
	_heave_timer -= 1
	if _heave_timer <= 0:
		_heave_timer = u.heave_every
		var line := _rng.range_int(0, 2)
		var by_row := _rng.chance(50)
		for i in 9:
			if i == 4:
				continue
			if (i / 3 if by_row else i % 3) == line:
				slabs[i].state = 1
				slabs[i].ticks = u.heave_warn
		runner.events.append({"type": "heave_warn", "camp": camp})
	for s in slabs:
		if s.state == 0:
			continue
		s.ticks -= 1
		if s.ticks > 0:
			continue
		if s.state == 1:
			s.state = 2
			s.ticks = u.rise_ticks
			for p in _living_players():
				if _on_slab(_px(p), s.pos):
					_hurt(p, u.heave_percent)
			runner.events.append({"type": "heave", "camp": camp, "pos": s.pos})
		else:
			s.state = 0


func _on_slab(at: Vector2i, slab: Vector2i) -> bool:
	var h := _u().slab_half
	return absi(at.x - slab.x) <= h and absi(at.y - slab.y) <= h


## True when a risen slab stands between him and `at` (the blow is stopped), `at` itself not on that slab.
func covered(at: Vector2i) -> bool:
	var from := _px(boss)
	var h := _u().slab_half
	for s in slabs:
		if s.state != 2 or _on_slab(at, s.pos):
			continue
		var d := at - from
		var len2 := maxi(1, d.x * d.x + d.y * d.y)
		var t: int = ((s.pos.x - from.x) * d.x + (s.pos.y - from.y) * d.y) * 1000 / len2
		if t <= 0 or t >= 1000:
			continue
		var closest := from + Vector2i(d.x * t / 1000, d.y * t / 1000)
		if absi(closest.x - s.pos.x) <= h and absi(closest.y - s.pos.y) <= h:
			return true
	return false


func _spray(every: int) -> void:
	var u := _u()
	_spray_timer -= 1
	if _spray_timer <= 0:
		_spray_timer = every
		for p in _living_players():
			rocks.append({"pos": _px(p), "ticks": u.spray_warn})
		runner.events.append({"type": "spray", "camp": camp})


func _rocks() -> void:
	var u := _u()
	for i in range(rocks.size() - 1, -1, -1):
		rocks[i].ticks -= 1
		if rocks[i].ticks <= 0:
			var blocked := covered(rocks[i].pos)
			if not blocked:
				_burst(rocks[i].pos, u.spray_radius, u.spray_percent)
			runner.events.append({"type": "rock", "camp": camp, "pos": rocks[i].pos, "blocked": blocked})
			rocks.remove_at(i)


## A line of blows from him toward the nearest player.
func _quakes(every: int) -> void:
	var u := _u()
	_quake_timer -= 1
	if _quake_timer > 0:
		return
	_quake_timer = every
	var prey := _nearest_to(_px(boss))
	if prey < 0:
		return
	var aim := _px(prey)
	for j in 6:
		strikes.append({"kind": &"quake", "pos": _toward(_px(boss), aim, 170 * (j + 1)), "aim": aim,
			"ticks": u.quake_warn + j * 5, "radius": u.quake_radius, "percent": u.quake_percent})
	runner.events.append({"type": "quake_line", "camp": camp})


# --- 2 The Walls Close ---

func _walls(cycle: int) -> void:
	var u := _u()
	var t := phase_ticks % cycle
	var start := u.arena_start_px
	var half := start
	var moving := false
	if t >= u.wall_close_at:
		moving = true
		var c := t - u.wall_close_at
		if c < u.wall_close_ticks:
			half = start - (start - u.wall_min_px) * c / u.wall_close_ticks
		elif c < u.wall_close_ticks + u.wall_hold_ticks:
			half = u.wall_min_px
		else:
			var o := c - u.wall_close_ticks - u.wall_hold_ticks
			var span := maxi(1, cycle - u.wall_close_at - u.wall_close_ticks - u.wall_hold_ticks)
			half = u.wall_min_px + (start - u.wall_min_px) * o / span
	wall_half = half
	_arena(half)
	if moving and phase_ticks % 30 == 0:
		_crush(half)


func _crush(half: int) -> void:
	var u := _u()
	for p in _living_players():
		var at := _px(p)
		if half - maxi(absi(at.x), absi(at.y)) <= u.crush_px:
			_hurt(p, u.crush_percent)
			runner.events.append({"type": "crush", "camp": camp, "fighter": p})


# --- 3 The Slope ---

func _slope(_f: FighterState) -> void:
	var u := _u()
	slope_timer -= 1
	if slope_timer == u.slope_warn:
		var k := DIRS.find(slope_dir)
		slope_next = DIRS[(k + 1 + _rng.range_int(0, 2)) % 4]
		runner.events.append({"type": "slope_warn", "camp": camp})
	if slope_timer <= 0:
		slope_dir = slope_next
		slope_timer = u.slope_every
		runner.events.append({"type": "slope_turn", "camp": camp})
	for p in _living_players():
		var f := sim.fighters[p]
		f.pos += Vector2i(slope_dir.x, slope_dir.y) * u.drift_px * PX
		var at := _px(p)
		var along := at.x * slope_dir.x + at.y * slope_dir.y
		if along >= god.arena_start_px - u.gutter_px and phase_ticks % 30 == 0:
			sim.apply_status(f, _slowed)
			_hurt(p, u.gutter_percent)
	_roll_timer -= 1
	if _roll_timer <= 0:
		_roll_timer = u.roll_every
		var prey := _nearest_to(_px(boss))
		if prey >= 0:
			var at := _px(prey)
			var start := Vector2i(at.x, at.y)
			var back := god.arena_start_px
			start = Vector2i(-slope_dir.x * back + (at.x if slope_dir.x == 0 else 0), -slope_dir.y * back + (at.y if slope_dir.y == 0 else 0))
			rollers.append({"pos": start, "dir": slope_dir, "ticks": u.roll_warn, "hit": {}})
	for i in range(rollers.size() - 1, -1, -1):
		var r: Dictionary = rollers[i]
		if r.ticks > 0:
			r.ticks -= 1
			continue
		r.pos += r.dir * u.roll_speed
		for p in _living_players():
			if not r.hit.has(p) and _dist_sq(_px(p), r.pos) <= u.roll_radius * u.roll_radius:
				r.hit[p] = true
				_hurt(p, u.roll_percent)
		if absi(r.pos.x) > god.arena_start_px + 100 or absi(r.pos.y) > god.arena_start_px + 100:
			rollers.remove_at(i)


# --- 4 The Four Quarters ---

## The quarter of pixel `at` round his middle: bit 0 east, bit 1 south.
func quarter_of(at: Vector2i) -> int:
	return (1 if at.x >= center.x else 0) + (2 if at.y >= center.y else 0)


func is_sunk(at: Vector2i) -> bool:
	if _dist_sq(at, center) <= _u().safe_px * _u().safe_px:
		return false
	return sunk_mask & (1 << quarter_of(at)) != 0


func _quarters() -> void:
	var u := _u()
	quarter_timer -= 1
	quarter_warn = quarter_timer <= u.quarter_warn
	if quarter_timer <= 0:
		sunk_mask = next_mask
		next_mask = 0b1111 ^ sunk_mask
		quarter_timer = u.quarter_every
		quarter_warn = false
		runner.events.append({"type": "quarters_flip", "camp": camp})
	if phase_ticks % 30 == 0:
		for p in _living_players():
			if is_sunk(_px(p)):
				sim.apply_status(sim.fighters[p], _slowed)
				_hurt(p, u.sunk_percent)
	_fall_timer -= 1
	if _fall_timer <= 0:
		_fall_timer = u.fall_every
		for p in _living_players():
			if not is_sunk(_px(p)) and _rng.chance(60):
				strikes.append({"kind": &"fall", "pos": _px(p), "aim": _px(p), "ticks": u.fall_warn,
					"radius": u.fall_radius, "percent": u.fall_percent})


# --- 5 The Mountain Stands ---

func _breath(f: FighterState) -> void:
	var u := _u()
	var t := phase_ticks % u.breath_cycle
	open = t >= u.armored_ticks
	if not open:
		f.parry_immunity_ticks = 3
		_heave()
		_spray(u.spray_every * 2 / 3)
		wall_half = u.arena_start_px
		_arena(wall_half)
	else:
		var c := t - u.armored_ticks
		var span := maxi(1, u.breath_cycle - u.armored_ticks)
		wall_half = u.arena_start_px - (u.arena_start_px - u.breath_min_px) * c / span
		_arena(wall_half)
		_quakes(200)
		if phase_ticks % 30 == 0:
			_crush(wall_half)


func checksum() -> int:
	var parts: Array[String] = [str(phase_no), str(rest), str(retries_left), str(slope_dir), str(sunk_mask),
		str(slabs.size()), str(rocks.size()), str(rollers.size()), str(strikes.size()), str(open), str(wall_half), str(tick)]
	for s in slabs:
		parts.append("%d%d" % [s.state, s.ticks])
	return ("|".join(parts)).hash()
