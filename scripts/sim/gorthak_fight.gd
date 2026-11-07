class_name GorthakFight
extends GodFight
## The orcs' god fight (docs/design/orc-lands.md), run by WorldRunner in the Red Maw: Gor'Thak, the war god, cannot be
## hurt while his army stands in formation. Break a formation (kill enough of it) and the Maw opens: a window of
## `WINDOW_TICKS` in which he can be hurt. Five phases, a different formation each, with the rests and checkpoints of
## every god (GodFight). Integer math, seeded, deterministic.
##   1 The Shield Wall: a row of five shieldbearers marches on him; kill three before it locks shields (he heals).
##   2 The Pike Square: four pikes ring a standard that drifts toward you and stabs in four lines; fell the standard.
##   3 The Siege Line: three catapults on the rim throw boulders where a ring shows; break all three.
##   4 The Wolf Charge: a line of riders charges across the arena along a lane that is shown first, then rallies at
##     the far edge; kill three while they rally.
##   5 The Red Tide: four short walls close in from every side; break one before they crush, and he falls for good.

const WINDOW_TICKS := 600
# 1 Shield Wall
const WALL_MEMBERS := 5
const WALL_BREAK := 3
const WALL_SPACING := 100
const WALL_SPEED := 1
const WALL_EVERY := 600
const WALL_MAX := 2
const WALL_CONTACT_PX := 70
const WALL_PERCENT := 8
const WALL_LOCK_PX := 280
const WALL_HEAL_PERCENT := 3
# 2 Pike Square
const PIKES := 4
const SQUARE_RING := 120
const PIKE_EVERY := 240
const PIKE_TELEGRAPH := 60
const PIKE_PERCENT := 10
const SQUARE_RESPAWN := 300
# 3 Siege Line
const CATAPULTS := 3
const CATAPULT_EVERY := 300
const CATAPULT_TELEGRAPH := 90
const BOULDER_RADIUS := 110
const BOULDER_PERCENT := 14
const BATTERY_RESPAWN := 180
# 4 Wolf Charge
const RIDERS := 5
const RIDER_BREAK := 3
const RIDER_SPACING := 220
const LANE_AIM := 90
const LANE_SPEED := 8
const LANE_REST := 480
const LANE_CONTACT_PX := 60
const LANE_PERCENT := 14
const LANE_RESPAWN := 240
# 5 Red Tide
const TIDE_MEMBERS := 3
const TIDE_BREAK := 2
const TIDE_SPACING := 150
const TIDE_SPEED := 1
const TIDE_EVERY := 1500
const TIDE_CRUSH_PX := 320
const TIDE_CRUSH_PERCENT := 35
const TIDE_CONTACT_PERCENT := 6

## {kind, members: Array[int], pos, dir (thousandths), state, timer, hit: {player: true}, size, breaks (kills needed),
## order (a stable number)}. The formations that stand on the field now.
var formations: Array[Dictionary] = []
## Ticks of the open window left (the Maw is open and he can be hurt), and how many windows were opened.
var window := 0
var windows_opened := 0
var heals := 0
var _next_spawn := 0
var _order := 0


func _init(run: WorldRunner, camp_index: int, boss_slot: int) -> void:
	super(run, camp_index, boss_slot)
	_begin(1, god.rest_ticks)


# --- The frame ---

func _arm() -> void:
	_next_spawn = 120


func _reset_phase() -> void:
	formations.clear()
	window = 0


func _run_phase(f: FighterState) -> void:
	if window > 0:
		window -= 1
		if window == 0:
			runner.events.append({"type": "window_closed", "camp": camp, "say": "The Maw closes."})
	if window == 0:
		f.parry_immunity_ticks = 3
	else:
		f.parry_immunity_ticks = 0
	match phase_no:
		1:
			_shield_wall(f)
		2:
			_pike_square()
		3:
			_siege_line()
		4:
			_wolf_charge()
		5:
			_red_tide()
	for fm in formations:
		_place_members(fm)


func _open(why: String) -> void:
	window = WINDOW_TICKS
	windows_opened += 1
	runner.events.append({"type": "window_open", "camp": camp, "say": why})


# --- Formations ---

## An edge point of the arena, 0 north, 1 east, 2 south, 3 west, and the direction (thousandths) toward the middle.
func _edge(side: int) -> Vector2i:
	var r := sim.config.arena_half_width - 220
	match side:
		0:
			return center + Vector2i(0, -r)
		1:
			return center + Vector2i(r, 0)
		2:
			return center + Vector2i(0, r)
	return center + Vector2i(-r, 0)


func _toward_center(p: Vector2i) -> Vector2i:
	return _line_to(p, center)


func _form(kind: StringName, unit: StringName, pos: Vector2i, dir: Vector2i, offsets: Array[Vector2i], breaks: int,
		lead := &"") -> Dictionary:
	var members: Array[int] = []
	for k in offsets.size():
		members.append(runner.add_minion(camp, lead if k == 0 and lead != &"" else unit, pos + offsets[k], &"champion"))
	_order += 1
	var fm := {"kind": kind, "members": members, "pos": pos, "dir": dir, "state": &"go", "timer": 0, "hit": {},
		"size": members.size(), "breaks": breaks, "offsets": offsets, "order": _order}
	formations.append(fm)
	runner.events.append({"type": "formation_in", "camp": camp, "kind": kind, "pos": pos})
	return fm


## A row across `dir`, `n` members `gap` apart.
func _row(dir: Vector2i, n: int, gap: int) -> Array[Vector2i]:
	var perp := Vector2i(-dir.y, dir.x)
	var out: Array[Vector2i] = []
	for k in n:
		out.append(perp * ((k - (n - 1) / 2) * gap) / 1000)
	return out


func _alive_members(fm: Dictionary) -> int:
	var n := 0
	for s in fm.members:
		if runner._alive(s):
			n += 1
	return n


func _fallen(fm: Dictionary) -> int:
	return int(fm.size) - _alive_members(fm)


func _place_members(fm: Dictionary) -> void:
	for k in fm.members.size():
		var s: int = fm.members[k]
		if runner._alive(s):
			sim.fighters[s].pos = (fm.pos + fm.offsets[k]) * PX
			sim.fighters[s].dormant = false


## The formation is gone: whoever is left of it is put away.
func _dissolve(fm: Dictionary) -> void:
	for s in fm.members:
		if runner._alive(s):
			runner._counted[s] = true
			sim.hazard_hit(s, 999999)
	formations.erase(fm)


func _kinds(kind: StringName) -> int:
	var n := 0
	for fm in formations:
		if fm.kind == kind:
			n += 1
	return n


func _break(fm: Dictionary, why: String) -> void:
	runner.events.append({"type": "formation_broken", "camp": camp, "kind": fm.kind, "pos": fm.pos})
	_dissolve(fm)
	_open(why)


# --- 1 The Shield Wall ---

func _shield_wall(f: FighterState) -> void:
	_next_spawn -= 1
	if _next_spawn <= 0 and _kinds(&"wall") < WALL_MAX:
		_next_spawn = WALL_EVERY
		var side := _rng.range_int(0, 3)
		var at := _edge(side)
		var dir := _toward_center(at)
		_form(&"wall", &"orc_shieldbearer", at, dir, _row(dir, WALL_MEMBERS, WALL_SPACING), WALL_BREAK)
	for i in range(formations.size() - 1, -1, -1):
		var fm: Dictionary = formations[i]
		fm.pos += Vector2i(fm.dir.x * WALL_SPEED / 1000, fm.dir.y * WALL_SPEED / 1000)
		_contact(fm, WALL_CONTACT_PX, WALL_PERCENT, true)
		if _fallen(fm) >= fm.breaks:
			_break(fm, "The wall breaks! The Maw is open: strike now.")
		elif _dist_sq(fm.pos, center) <= WALL_LOCK_PX * WALL_LOCK_PX:
			sim.heal(f, f.max_health() * 1000 * WALL_HEAL_PERCENT / 100)
			heals += 1
			runner.events.append({"type": "formation_locked", "camp": camp, "pos": fm.pos,
				"say": "The shields lock round Gor'Thak. He heals."})
			_dissolve(fm)


## A formation hurts whoever stands against a living member (every half second with `often`, else once a pass).
func _contact(fm: Dictionary, reach: int, percent: int, often: bool) -> void:
	if (tick % 30 != 0) and often:
		return
	for p in _living_players():
		if not often and fm.hit.has(p):
			continue
		for s in fm.members:
			if runner._alive(s) and _dist_sq(_px(p), _px(s)) <= reach * reach:
				_hurt(p, percent)
				fm.hit[p] = true
				break


# --- 2 The Pike Square ---

func _pike_square() -> void:
	_next_spawn -= 1
	if _next_spawn <= 0 and formations.is_empty():
		_next_spawn = SQUARE_RESPAWN
		var at := _edge(_rng.range_int(0, 3))
		var offsets: Array[Vector2i] = [Vector2i.ZERO]
		for k in PIKES:
			offsets.append(_ring(Vector2i.ZERO, k * 2 + 1, 8, SQUARE_RING))
		# The first member is the standard bearer: its own unit.
		_form(&"square", &"orc_pikeman", at, Vector2i.ZERO, offsets, 1, &"orc_standard")
	for i in range(formations.size() - 1, -1, -1):
		var fm: Dictionary = formations[i]
		if not runner._alive(fm.members[0]):
			_break(fm, "The standard falls! The square breaks and the Maw opens.")
			continue
		var prey := _nearest_to(fm.pos)
		if prey >= 0:
			fm.pos = _toward(fm.pos, _px(prey), 1)
		fm.timer += 1
		if fm.timer % PIKE_EVERY == 0:
			for k in range(1, fm.members.size()):
				var from: Vector2i = fm.pos + fm.offsets[k]
				var out := _line_to(fm.pos, from)
				for j in 3:
					var at: Vector2i = from + Vector2i(out.x * 90 * (j + 1) / 1000, out.y * 90 * (j + 1) / 1000)
					strikes.append({"kind": &"pike", "pos": at, "aim": at, "ticks": PIKE_TELEGRAPH + j * 6,
						"radius": 50, "percent": PIKE_PERCENT})
			runner.events.append({"type": "pikes", "camp": camp, "pos": fm.pos})
		_contact(fm, 60, 6, true)


# --- 3 The Siege Line ---

func _siege_line() -> void:
	_next_spawn -= 1
	if _next_spawn <= 0 and formations.is_empty():
		_next_spawn = BATTERY_RESPAWN
		var side := _rng.range_int(0, 3)
		var at := _edge(side)
		var dir := _toward_center(at)
		var fm := _form(&"battery", &"orc_catapult", at, Vector2i.ZERO, _row(dir, CATAPULTS, 420), CATAPULTS)
		fm.timer = CATAPULT_EVERY
	for i in range(formations.size() - 1, -1, -1):
		var fm: Dictionary = formations[i]
		if _alive_members(fm) == 0:
			_break(fm, "The catapults are down! The Maw opens.")
			continue
		fm.timer -= 1
		if fm.timer <= 0:
			fm.timer = CATAPULT_EVERY
			for s in fm.members:
				var prey := _nearest_to(_px(s))
				if runner._alive(s) and prey >= 0:
					strikes.append({"kind": &"boulder", "pos": _px(prey), "aim": _px(prey), "ticks": CATAPULT_TELEGRAPH,
						"radius": BOULDER_RADIUS, "percent": BOULDER_PERCENT, "from": _px(s)})
			runner.events.append({"type": "boulders", "camp": camp})


# --- 4 The Wolf Charge ---

func _wolf_charge() -> void:
	_next_spawn -= 1
	if _next_spawn <= 0 and formations.is_empty():
		_next_spawn = LANE_RESPAWN
		var side := _rng.range_int(0, 3)
		var at := _edge(side)
		var dir := _toward_center(at)
		var fm := _form(&"charge", &"orc_wolfrider", at, dir, _row(dir, RIDERS, RIDER_SPACING), RIDER_BREAK)
		fm.state = &"rest"
		fm.timer = LANE_REST
	for i in range(formations.size() - 1, -1, -1):
		var fm: Dictionary = formations[i]
		if _fallen(fm) >= fm.breaks:
			_break(fm, "The riders scatter! The Maw opens.")
			continue
		fm.timer -= 1
		match fm.state:
			&"rest":
				if fm.timer <= 0:
					fm.state = &"aim"
					fm.timer = LANE_AIM
					fm.hit.clear()
					runner.events.append({"type": "rider_aim", "camp": camp, "pos": fm.pos, "dir": fm.dir})
			&"aim":
				if fm.timer <= 0:
					fm.state = &"go"
			&"go":
				fm.pos += Vector2i(fm.dir.x * LANE_SPEED / 1000, fm.dir.y * LANE_SPEED / 1000)
				_contact(fm, LANE_CONTACT_PX, LANE_PERCENT, false)
				if _dist_sq(fm.pos, center) > (sim.config.arena_half_width - 120) * (sim.config.arena_half_width - 120) \
						and _dot(fm.pos - center, fm.dir) > 0:
					fm.state = &"rest"
					fm.timer = LANE_REST
					fm.dir = Vector2i(-fm.dir.x, -fm.dir.y)
					runner.events.append({"type": "rider_end", "camp": camp, "pos": fm.pos})


func _dot(a: Vector2i, b: Vector2i) -> int:
	return a.x * b.x + a.y * b.y


# --- 5 The Red Tide ---

func _red_tide() -> void:
	_next_spawn -= 1
	if _next_spawn <= 0 and formations.is_empty():
		_next_spawn = TIDE_EVERY
		for side in 4:
			var at := _edge(side)
			var dir := _toward_center(at)
			_form(&"tide", &"orc_shieldbearer", at, dir, _row(dir, TIDE_MEMBERS, TIDE_SPACING), TIDE_BREAK)
	var broke := false
	for fm in formations.duplicate():
		fm.pos += Vector2i(fm.dir.x * TIDE_SPEED / 1000, fm.dir.y * TIDE_SPEED / 1000)
		_contact(fm, WALL_CONTACT_PX, TIDE_CONTACT_PERCENT, true)
		if _fallen(fm) >= fm.breaks:
			runner.events.append({"type": "formation_broken", "camp": camp, "kind": fm.kind, "pos": fm.pos})
			_dissolve(fm)
			broke = true
	if broke:
		_open("A wall of the tide breaks! The Maw opens.")
		return
	for fm in formations:
		if _dist_sq(fm.pos, center) <= TIDE_CRUSH_PX * TIDE_CRUSH_PX:
			# The tide closes: it crushes everyone near him and falls back.
			_burst(center, 520, TIDE_CRUSH_PERCENT)
			runner.events.append({"type": "tide_crush", "camp": camp, "pos": center,
				"say": "The Red Tide closes on Gor'Thak and crushes all near!"})
			for other in formations.duplicate():
				_dissolve(other)
			_next_spawn = 240
			return


func _phase_finished() -> bool:
	return false


func checksum() -> int:
	var parts: Array[String] = [str(phase_no), str(rest), str(retries_left), str(window), str(windows_opened),
		str(heals), str(formations.size()), str(_next_spawn), str(tick)]
	for fm in formations:
		parts.append("%s%s%s" % [fm.pos, fm.state, _alive_members(fm)])
	return ("|".join(parts)).hash()
