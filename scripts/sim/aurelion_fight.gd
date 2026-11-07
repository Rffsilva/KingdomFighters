class_name AurelionFight
extends GodFight
## Aurelion, the Sky-Father's fight (docs/design/dragonkin-lands.md, section 4), run by WorldRunner on the Sky Roost:
## five phases with a mechanic each (GodFight gives the rests, the Health floors and the checkpoints). Every number is
## on AurelionGod (data/world/gods/aurelion.tres). Integer math, seeded, deterministic.
##   1 The Dive:     he rises out of sight and drops shadows, lands on a marked spot and is marked while he stands.
##   2 The Storm:    four storm rods; lightning arcs between the standing ones and bolts fall where you stand. Break the rods.
##   3 The Wing:     the fight is on his wing in a gale that pushes you to the rim; gusts are warned; his pinions strike in
##                   lines. Break the six pinions.
##   4 Brood and Beam: waves of wyrmlings while a sunbeam sweeps the roost and turns round on a warning.
##   5 The Last Sky: he alternates the sky (meteors, except inside the ring of light) and the ground (he stands, hurt
##                   him); the roost shrinks.

var ag: AurelionGod
## The sky: he is out of reach and the sky's blows fall.
var sky := false
var sky_timer := 0
var crashes := 0
## 1: {pos, ticks, prey}; the landing {pos, ticks}.
var shadows: Array[Dictionary] = []
var landing: Array[Dictionary] = []
var _land_at := Vector2i.ZERO
var _air_clock := 0
## 2: {slot, pos}; arcs {a, b, ticks}.
var rod_list: Array[Dictionary] = []
var arcs: Array[Dictionary] = []
## 3: {slot, pos, timer}; the wind (a unit vector in thousandths) and the gust left / warned.
var pinion_list: Array[Dictionary] = []
var wind := Vector2i(0, 1000)
var gust := 0
var gust_warn := 0
## 4: wyrmlings of the wave {slot}; waves called; the beam's angle (steps of the orbit), its direction and warmth.
var wave_slots: Array[int] = []
var waves_called := 0
var wave_clear := 0
var beam_step := 0
var beam_dir := 1
var beam_flip_in := 0
var _beam_hit := {}
var _beam_acc := 0
## 5: the ring of light.
var ring := Vector2i.ZERO


func _init(run: WorldRunner, camp_index: int, boss_slot: int) -> void:
	super(run, camp_index, boss_slot)
	ag = god as AurelionGod
	_begin(1, god.rest_ticks)


func airborne() -> bool:
	return sky and (phase_no == 1 or phase_no == 5) and rest == 0


# --- Hooks ---

func _arm() -> void:
	if phase_no >= 1 and phase_no <= ag.phase_music.size():
		runner.events.append({"type": "boss_music", "camp": camp, "music": [ag.phase_music[phase_no - 1], runner.map.region.music, &"boss"]})
	match phase_no:
		1, 5:
			_go_up()
		2:
			for k in ag.rods:
				var at := _ring(center, k, ag.rods, ag.rod_ring_px)
				rod_list.append({"slot": runner.add_minion(camp, &"storm_rod", at), "pos": at})
			timer = ag.arc_every
		3:
			for k in ag.pinions:
				var at := _ring(center, k, ag.pinions, ag.pinion_ring_px)
				pinion_list.append({"slot": runner.add_minion(camp, &"wing_pinion", at), "pos": at,
					"timer": ag.pinion_every * (k + 1) / ag.pinions})
			wind = Vector2i(0, 1000)
		4:
			beam_flip_in = ag.beam_flip_every
			_call_wave()
		5:
			ring = center


func _reset_phase() -> void:
	sky = false
	sky_timer = 0
	shadows.clear()
	landing.clear()
	rod_list.clear()
	arcs.clear()
	pinion_list.clear()
	gust = 0
	gust_warn = 0
	wave_slots.clear()
	waves_called = 0
	wave_clear = 0
	_beam_hit.clear()
	crashes = 0 if phase_no == 1 else crashes


func _phase_finished() -> bool:
	match phase_no:
		1:
			return crashes >= ag.dives_needed
		2:
			return _alive_of(rod_list) == 0
		3:
			return _alive_of(pinion_list) == 0
		4:
			return wave_clear >= ag.waves
	return false


func _run_phase(f: FighterState) -> void:
	match phase_no:
		1:
			_dive(f)
		2:
			_storm(f)
		3:
			_wing(f)
		4:
			_brood(f)
		5:
			_last_sky(f)


func _alive_of(list: Array[Dictionary]) -> int:
	var n := 0
	for e in list:
		if sim.fighters[e.slot].status != FighterState.Status.KO:
			n += 1
	return n


func _aim_at(from: Vector2i, to: Vector2i, dist: int) -> Vector2i:
	return from + Vector2i(_line_to(from, to).x * dist / 1000, _line_to(from, to).y * dist / 1000)


# --- 1 The Dive (and 5, the sky) ---

func _hover(f: FighterState) -> void:
	f.clear_action()
	f.status = FighterState.Status.FREE
	f.boss_queue.clear()
	f.dormant = true
	f.parry_immunity_ticks = 3


func _go_up() -> void:
	sky = true
	sky_timer = ag.air_ticks if phase_no == 1 else ag.sky_ticks
	_air_clock = 0
	runner.events.append({"type": "drake_rise", "camp": camp, "pos": _px(boss)})


## The cycle of the first phase: sky (shadows), the landing, the ground.
func _dive(f: FighterState) -> void:
	_shadows_tick()
	if sky:
		_hover(f)
		_air_clock += 1
		sky_timer -= 1
		if _air_clock % ag.drop_every == 10 and landing.is_empty():
			_drop()
		if sky_timer <= 0 and landing.is_empty():
			_dive_down()
	else:
		sky_timer -= 1
		if sky_timer <= 0:
			_go_up()


func _dive_down() -> void:
	var near2 := _nearest_player()
	_land_at = _px(near2) if near2 >= 0 else center
	if _dist_sq(_land_at, center) > (radius - 150) * (radius - 150):
		_land_at = _toward(center, _land_at, radius - 150)
	landing.append({"pos": _land_at, "ticks": ag.land_ticks})
	runner.events.append({"type": "drake_dive", "camp": camp, "pos": _land_at, "say": "Aurelion dives! Leave the gold ring."})


func _drop() -> void:
	for p in _living_players():
		shadows.append({"pos": _px(p), "ticks": ag.shadow_ticks, "prey": p})
	runner.events.append({"type": "shadows", "camp": camp})


func _shadows_tick() -> void:
	for i in range(shadows.size() - 1, -1, -1):
		var s: Dictionary = shadows[i]
		s.ticks -= 1
		if s.ticks > ag.shadow_lock and sim.fighters[s.prey].status != FighterState.Status.KO:
			s.pos = _toward(s.pos, _px(s.prey), 5)
		if s.ticks <= 0:
			_burst(s.pos, ag.shadow_radius, ag.shadow_percent)
			runner.events.append({"type": "shadow_land", "camp": camp, "pos": s.pos})
			shadows.remove_at(i)
	for i in range(landing.size() - 1, -1, -1):
		landing[i].ticks -= 1
		if landing[i].ticks <= 0:
			landing.remove_at(i)
			_crash()


func _crash() -> void:
	var f := _boss()
	f.pos = _land_at * PX
	_burst(_land_at, ag.crash_radius, ag.crash_percent)
	sky = false
	sky_timer = ag.ground_ticks if phase_no == 1 else ag.last_ground_ticks
	f.dormant = false
	f.parry_immunity_ticks = 0
	f.ai_cooldown = 60
	sim.mark(f, 40, 300)
	shadows.clear()
	if phase_no == 1:
		crashes += 1
	runner.events.append({"type": "drake_crash", "camp": camp, "pos": _land_at})


# --- 2 The Storm ---

func _storm(_f: FighterState) -> void:
	timer -= 1
	if timer <= 0:
		timer = ag.arc_every
		var n := rod_list.size()
		for k in n:
			var a: Dictionary = rod_list[k]
			var b: Dictionary = rod_list[(k + 1) % n]
			if sim.fighters[a.slot].status != FighterState.Status.KO and sim.fighters[b.slot].status != FighterState.Status.KO:
				arcs.append({"a": a.pos, "b": b.pos, "ticks": ag.arc_telegraph})
		runner.events.append({"type": "arcs", "camp": camp, "say": "Lightning arcs between the rods: stay off the lines."})
	for i in range(arcs.size() - 1, -1, -1):
		arcs[i].ticks -= 1
		if arcs[i].ticks <= 0:
			for p in _living_players():
				if _seg_dist_sq(_px(p), arcs[i].a, arcs[i].b) <= ag.arc_half_px * ag.arc_half_px:
					_hurt(p, ag.arc_percent)
			runner.events.append({"type": "arc_strike", "camp": camp, "a": arcs[i].a, "b": arcs[i].b})
			arcs.remove_at(i)
	if phase_ticks % ag.bolt_every == 0:
		for p in _living_players():
			strikes.append({"kind": &"bolt", "pos": _px(p), "aim": _px(p), "ticks": ag.arc_telegraph,
				"radius": ag.bolt_radius, "percent": ag.bolt_percent})


## The squared distance from pixel `p` to the segment a-b.
static func _seg_dist_sq(p: Vector2i, a: Vector2i, b: Vector2i) -> int:
	var ab := b - a
	var ap := p - a
	var len2 := maxi(1, ab.x * ab.x + ab.y * ab.y)
	var t := clampi((ap.x * ab.x + ap.y * ab.y) * 1000 / len2, 0, 1000)
	var c := a + Vector2i(ab.x * t / 1000, ab.y * t / 1000)
	var d := p - c
	return d.x * d.x + d.y * d.y


# --- 3 The Wing ---

func _wing(_f: FighterState) -> void:
	# The wind turns slowly; a gust is warned, then three times as strong.
	if phase_ticks % ag.gust_every == ag.gust_every - ag.gust_warn:
		gust_warn = ag.gust_warn
		var a := (phase_ticks / ag.gust_every * 3 + 1) % CombatSim.ORBIT_STEPS
		wind = Vector2i(CombatSim.ORBIT_COS[a], CombatSim.ORBIT_COS[(a + CombatSim.ORBIT_STEPS * 3 / 4) % CombatSim.ORBIT_STEPS])
		runner.events.append({"type": "gust_warn", "camp": camp, "say": "A gust is coming: dig in, and keep off the rim."})
	if gust_warn > 0:
		gust_warn -= 1
		if gust_warn == 0:
			gust = ag.gust_ticks
	var strength := ag.wind_px * (ag.gust_mult if gust > 0 else 1)
	if gust > 0:
		gust -= 1
	if phase_ticks % ag.wind_every == 0:
		for p in _living_players():
			var f := sim.fighters[p]
			f.pos += Vector2i(wind.x * strength / 1000, wind.y * strength / 1000) * PX
			if _dist_sq(_px(p), center) > (radius - ag.rim_px) * (radius - ag.rim_px) and phase_ticks % 60 < ag.wind_every:
				_hurt(p, ag.rim_percent)
	for pin in pinion_list:
		if sim.fighters[pin.slot].status == FighterState.Status.KO:
			continue
		pin.timer -= 1
		if pin.timer > 0:
			continue
		pin.timer = ag.pinion_every
		var prey := _nearest_to(pin.pos)
		if prey < 0:
			continue
		for j in 5:
			strikes.append({"kind": &"sweep", "pos": _toward(pin.pos, _px(prey), 140 * (j + 1)), "aim": _px(prey),
				"ticks": ag.pinion_telegraph + j * 6, "radius": 70, "percent": ag.pinion_percent})
		runner.events.append({"type": "hand_strike", "camp": camp, "slot": pin.slot, "kind": &"sweep"})


# --- 4 Brood and Beam ---

func _call_wave() -> void:
	waves_called += 1
	wave_slots.clear()
	for k in ag.wave_size:
		wave_slots.append(runner.add_minion(camp, &"wyrmling", _ring(center, k, ag.wave_size, 520)))
	runner.events.append({"type": "wave", "camp": camp, "wave": waves_called, "say": "Wave %d of the brood." % waves_called})


func _brood(_f: FighterState) -> void:
	var alive := 0
	for s in wave_slots:
		if sim.fighters[s].status != FighterState.Status.KO:
			alive += 1
	if alive == 0 and waves_called > wave_clear and not wave_slots.is_empty():
		wave_clear = waves_called
		if wave_clear < ag.waves:
			_call_wave()
	# The beam turns; on the warning it is thin and harmless, then it turns the other way.
	beam_flip_in -= 1
	if beam_flip_in <= 0:
		beam_dir = -beam_dir
		beam_flip_in = ag.beam_flip_every
		runner.events.append({"type": "beam_flip", "camp": camp, "say": "The sunbeam turns the other way!"})
	var warm := beam_flip_in > ag.beam_flip_every - ag.beam_flip_warn
	_beam_acc += ag.beam_deg_per_sec * CombatSim.ORBIT_STEPS
	var steps := _beam_acc / (360 * 60)
	_beam_acc -= steps * 360 * 60
	beam_step = posmod(beam_step + steps * beam_dir, CombatSim.ORBIT_STEPS)
	if warm:
		return
	var d := beam_vector()
	var tip := center + Vector2i(d.x * 2400 / 1000, d.y * 2400 / 1000)
	for p in _living_players():
		if tick - int(_beam_hit.get(p, -9999)) < ag.beam_gap:
			continue
		if _seg_dist_sq(_px(p), center, tip) <= ag.beam_half_px * ag.beam_half_px:
			_beam_hit[p] = tick
			_hurt(p, ag.beam_percent)


## The beam's direction, thousandths.
func beam_vector() -> Vector2i:
	return Vector2i(CombatSim.ORBIT_COS[beam_step], CombatSim.ORBIT_COS[(beam_step + CombatSim.ORBIT_STEPS * 3 / 4) % CombatSim.ORBIT_STEPS])


# --- 5 The Last Sky ---

func _last_sky(f: FighterState) -> void:
	var a := phase_ticks % ag.sun_ring_orbit_ticks * CombatSim.ORBIT_STEPS / ag.sun_ring_orbit_ticks
	ring = center + Vector2i(CombatSim.ORBIT_COS[a % CombatSim.ORBIT_STEPS] * ag.sun_ring_orbit_px / 1000,
		CombatSim.ORBIT_COS[(a + CombatSim.ORBIT_STEPS * 3 / 4) % CombatSim.ORBIT_STEPS] * ag.sun_ring_orbit_px / 1000 * 6 / 10)
	_arena(god.arena_start_px - (god.arena_start_px - god.arena_end_px) * mini(phase_ticks, god.shrink_ticks) / god.shrink_ticks)
	_shadows_tick()
	if sky:
		_hover(f)
		sky_timer -= 1
		if phase_ticks % ag.meteor_every == 0:
			for k in ag.meteors:
				var at := center + Vector2i(_rng.range_int(-1100, 1100), _rng.range_int(-800, 800))
				if _dist_sq(at, ring) > ag.sun_ring_px * ag.sun_ring_px:
					strikes.append({"kind": &"meteor", "pos": at, "aim": at, "ticks": 60,
						"radius": ag.meteor_radius, "percent": ag.meteor_percent})
		if sky_timer <= 0 and landing.is_empty():
			_dive_down()
	else:
		sky_timer -= 1
		if sky_timer <= 0:
			_go_up()


func checksum() -> int:
	var parts: Array[String] = [str(phase_no), str(rest), str(retries_left), str(int(sky)), str(sky_timer), str(crashes),
		str(shadows.size()), str(landing.size()), str(arcs.size()), str(gust), str(wave_clear), str(waves_called),
		str(beam_step), str(ring), str(tick)]
	return ("|".join(parts)).hash()
