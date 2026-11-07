class_name MorwenFight
extends GodFight
## The skeletons' god (docs/design/barrowfields.md, section 4), run by WorldRunner in the Hollow Court: five phases,
## each ending with her death (she falls to a heap of bones during the rest) and a rebirth with a rule changed. The
## frame (rests, checkpoints, the Health floor, telegraphed blows) is GodFight; the common numbers are on RaceGod
## (data/world/gods/morwen.tres), the mechanics' own are the CONSTANTS below. Integer math, seeded, deterministic.
##   1 The Clock:       a giant hand sweeps the court, blow after blow along it, a step at every hour.
##   2 The Court:       she raises Champions; while any stands her bones turn the blows aside (90% healed back).
##   3 The Black Veil:  the court goes dark; three lanterns drift, and whoever is out of the light is lost (slowed, hurt).
##   4 The Weeping:     ash rains in telegraphed blasts, one on each of you, more as it goes on.
##   5 The Hollow Crown: the court shrinks; two hands sweep, one lantern drifts, and the Court rises again.

# 1 The Clock
const HOUR_EVERY := 150
const HAND_BLOWS := 6
const HAND_STEP_PX := 170
const HAND_RADIUS := 100
const HAND_PERCENT := 14
const HAND_TELEGRAPH := 70
const HOURS := 12
# 2 The Court
const COURT_EVERY := 600
const COURT_RAISE := 2
const COURT_MAX := 6
const COURT_RING_PX := 480
const COURT_REFUND_PERCENT := 90
# 3 The Black Veil
const LANTERNS := 3
const LANTERN_RING_PX := 650
const LANTERN_ORBIT_TICKS := 2400
const LANTERN_PX := 280
const VEIL_PERCENT := 6
# 4 The Weeping
const RAIN_EVERY := 100
const RAIN_BASE := 4
const RAIN_MAX := 9
const RAIN_GROW_TICKS := 1200
const RAIN_RADIUS := 95
const RAIN_PERCENT := 14
const RAIN_TELEGRAPH := 60
# 5 The Hollow Crown
const CROWN_LANTERN_PX := 360

## The clock hand's angle (ORBIT steps) and the hour it points at.
var hand_a := 0
var hours := 0
var court_in := 0
## Lanterns in the veil: how many, and where each is now (pixels).
var lanterns: Array[Vector2i] = []
var lantern_px := LANTERN_PX
var veiled := false
var rain_n := 0


func _init(run: WorldRunner, camp_index: int, boss_slot: int) -> void:
	super(run, camp_index, boss_slot)
	_begin(1, god.rest_ticks)


func _run_phase(f: FighterState) -> void:
	match phase_no:
		1:
			_clock(1)
		2:
			_court(f)
		3:
			_veil()
		4:
			_weeping()
		5:
			_crown(f)


func _arm() -> void:
	hand_a = _rng.range_int(0, ORBIT - 1)
	hours = 0
	court_in = 60
	veiled = phase_no == 3 or phase_no == 5
	lantern_px = LANTERN_PX if phase_no == 3 else CROWN_LANTERN_PX
	_place_lanterns()


func _reset_phase() -> void:
	lanterns.clear()
	veiled = false
	rain_n = 0


func _phase_finished() -> bool:
	return false


## The shared helpers of the phases.

func _dir(a: int) -> Vector2i:
	return Vector2i(CombatSim.ORBIT_COS[a % ORBIT], CombatSim.ORBIT_COS[(a + ORBIT * 3 / 4) % ORBIT])


func _hits_on_boss() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in sim.events:
		if e.type == "hit" and e.target == boss and runner.players.has(int(e.attacker)):
			out.append({"attacker": int(e.attacker), "damage": int(e.get("damage", 0))})
	return out


func courtiers() -> int:
	var n := 0
	for s in runner.camps[camp].slots:
		if s != boss and runner.recipes.has(s) and runner.recipes[s].rank == &"champion" and sim.fighters[s].status != FighterState.Status.KO:
			n += 1
	return n


# --- 1 The Clock ---

## The hand turns one hour every HOUR_EVERY ticks and lays its line of blows along where it points (`hands` hands,
## half a turn apart).
func _clock(hands: int) -> void:
	if phase_ticks % HOUR_EVERY != 0:
		return
	hours += 1
	hand_a = (hand_a + ORBIT / HOURS) % ORBIT
	for h in hands:
		var d := _dir(hand_a + h * ORBIT / 2)
		for j in HAND_BLOWS:
			var at := center + d * (HAND_STEP_PX * (j + 1)) / 1000
			strikes.append({"kind": &"hand", "pos": at, "aim": at, "ticks": HAND_TELEGRAPH + j * 5,
				"radius": HAND_RADIUS, "percent": HAND_PERCENT})
	runner.events.append({"type": "hour", "camp": camp, "hours": hours})


# --- 2 The Court ---

func _court(f: FighterState) -> void:
	court_in -= 1
	if court_in <= 0:
		court_in = COURT_EVERY
		for k in COURT_RAISE:
			if courtiers() < COURT_MAX:
				var at := _ring(center, (hours + k * 3 + _rng.range_int(0, 7)) % 8, 8, COURT_RING_PX)
				runner.add_minion(camp, &"champion", at)
				hours += 1
		runner.events.append({"type": "court_raised", "camp": camp})
	if courtiers() > 0:
		for h in _hits_on_boss():
			sim.heal(f, h.damage * 1000 * COURT_REFUND_PERCENT / 100)
			runner.events.append({"type": "bones_turn", "camp": camp, "fighter": h.attacker})


# --- 3 The Black Veil ---

func _place_lanterns() -> void:
	lanterns.clear()
	var n := LANTERNS if phase_no == 3 else 1
	for k in n:
		lanterns.append(center)
	_move_lanterns(0)


func _move_lanterns(t: int) -> void:
	var n := lanterns.size()
	for k in n:
		var a := (t * ORBIT / LANTERN_ORBIT_TICKS + k * ORBIT / maxi(n, 1)) % ORBIT
		var ring := LANTERN_RING_PX if phase_no == 3 else LANTERN_RING_PX * 6 / 10
		lanterns[k] = center + _dir(a) * ring / 1000


## Whether pixel `at` stands in a lantern's light.
func lit(at: Vector2i) -> bool:
	for l in lanterns:
		if _dist_sq(at, l) <= lantern_px * lantern_px:
			return true
	return false


func _veil() -> void:
	_move_lanterns(phase_ticks)
	_lost()


func _lost() -> void:
	if phase_ticks % 20 != 0:
		return
	for p in _living_players():
		if not lit(_px(p)):
			sim.apply_status(sim.fighters[p], _slowed)
			if phase_ticks % 60 == 0:
				_hurt(p, VEIL_PERCENT)


# --- 4 The Weeping ---

func _weeping() -> void:
	if phase_ticks % RAIN_EVERY != 0:
		return
	var count := mini(RAIN_MAX, RAIN_BASE + phase_ticks / RAIN_GROW_TICKS)
	for p in _living_players():
		var at := _px(p)
		strikes.append({"kind": &"rain", "pos": at, "aim": at, "ticks": RAIN_TELEGRAPH, "radius": RAIN_RADIUS,
			"percent": RAIN_PERCENT})
		count -= 1
	var half := sim.config.arena_half_width - 150
	for k in maxi(count, 0):
		var at := center + Vector2i(_rng.range_int(-half, half), _rng.range_int(-half, half) * 6 / 10)
		strikes.append({"kind": &"rain", "pos": at, "aim": at, "ticks": RAIN_TELEGRAPH, "radius": RAIN_RADIUS,
			"percent": RAIN_PERCENT})
	rain_n += 1
	runner.events.append({"type": "rain", "camp": camp, "n": rain_n})


# --- 5 The Hollow Crown ---

func _crown(f: FighterState) -> void:
	var progress := mini(phase_ticks, god.shrink_ticks)
	_arena(god.arena_start_px - (god.arena_start_px - god.arena_end_px) * progress / god.shrink_ticks)
	_clock(2)
	_move_lanterns(phase_ticks)
	_lost()
	if phase_ticks % (COURT_EVERY * 2) == COURT_EVERY and courtiers() < COURT_MAX:
		var at := _ring(center, hours % 8, 8, COURT_RING_PX)
		runner.add_minion(camp, &"champion", at)
		runner.events.append({"type": "court_raised", "camp": camp})


func checksum() -> int:
	var parts: Array[String] = [str(phase_no), str(rest), str(retries_left), str(hand_a), str(hours), str(court_in),
		str(lanterns), str(rain_n), str(strikes.size()), str(tick)]
	return ("|".join(parts)).hash()
