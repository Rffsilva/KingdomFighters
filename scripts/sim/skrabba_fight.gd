class_name SkrabbaFight
extends FieldBoss
## The goblin god's fight (docs/design/goblin-lands.md, section 5), run by WorldRunner in the Great Midden: five
## phases with a mechanic each, a rest between them (everyone healed), and checkpoints (the whole party falling
## starts the phase again, a few times). She cannot fall below the end of her phase's Health, so the phases come in
## order. Every number is on RaceGod (data/world/gods/skrabba.tres). Integer math, seeded, deterministic.
##   1 The Offering: carts roll to her mouth, break their wheels before she eats them.
##   2 The Pit Opens: slime geysers erupt on a beat (never on the four plank lanes), bomb larvae burst unless broken.
##   3 Many Hands: six hands slam, sweep and clap in patterns; break a hand and its pattern stops.
##   4 The Hoard: she is plated; break the glinting plate, in order; coins make you Shiny (hits hurt more, her slams hunt you).
##   5 The Heart of the Heap: the arena shrinks; she is only hurt while the lullaby plays, and outside the ring of light
##     you fall asleep (slowed).

const LEASH := 150
const FAR := 1 << 28

var god: RaceGod
var phase_no := 0
var rest := 0
var retries_left := 0
var phase_ticks := 0
var start_health := 0
var delivered := 0
var intercepted := 0
## {slot, pos}.
var carts: Array[Dictionary] = []
## {pos, ticks}.
var geysers: Array[Dictionary] = []
## {slot, pos, ticks}.
var larvae: Array[Dictionary] = []
## {slot, pos, timer, kind}.
var hand_list: Array[Dictionary] = []
## {kind (&"slam" | &"sweep" | &"clap"), pos, aim, ticks, radius, percent}: strikes that land when `ticks` runs out.
var strikes: Array[Dictionary] = []
## {slot, pos, order}; `plate_next` is the order that glints now.
var plate_list: Array[Dictionary] = []
var plate_next := 0
var coins: Array[Vector2i] = []
var shiny := {}
var ring := Vector2i.ZERO
var singing := false
var _shiny_buff: BuffData
var _hunt_rng: DungeonRng


func _init(run: WorldRunner, camp_index: int, boss_slot: int) -> void:
	super(run, camp_index, boss_slot)
	god = run.map.region.god
	retries_left = god.retries
	_shiny_buff = load("res://data/bosses/skrabba/shiny.tres")
	_hunt_rng = DungeonRng.new(run.map.seed_value * 389 + 17)
	_begin(1, god.rest_ticks)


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
	match phase_no:
		1:
			_offering(f)
		2:
			_pit(f)
		3:
			_hands(f)
		4:
			_hoard(f)
		5:
			_heart(f)
	_strikes()
	_hold_floor(f)
	_maybe_end(f)


func _anchor(f: FighterState) -> void:
	var at := _px(boss)
	if _dist_sq(at, center) > LEASH * LEASH:
		f.pos = _toward(at, center, 3) * PX


## The Health, in thousandths, she cannot fall below in this phase.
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


# --- Phases begin and end ---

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


## What a phase sets up when its rest is over.
func _arm() -> void:
	match phase_no:
		3:
			for k in god.hands:
				var at := _ring(center, k, god.hands, god.hand_ring_px)
				hand_list.append({"slot": runner.add_minion(camp, &"skrabba_hand", at), "pos": at,
					"timer": god.hand_every * (k + 1) / god.hands, "kind": [&"slam", &"sweep", &"clap"][k % 3]})
		4:
			var order: Array = []
			for k in god.plates:
				order.append(k)
			order = _rng.shuffled(order)
			for k in god.plates:
				var at := _ring(center, k, god.plates, god.plate_ring_px)
				plate_list.append({"slot": runner.add_minion(camp, &"gold_plate", at), "pos": at, "order": order[k]})
			plate_next = 0
		5:
			ring = center
			singing = true


func _clear_helpers() -> void:
	for s in runner.camps[camp].slots:
		if s != boss and runner._alive(s):
			runner._counted[s] = true
			sim.fighters[s].parry_immunity_ticks = 0
			sim.hazard_hit(s, 999999)
	carts.clear()
	geysers.clear()
	larvae.clear()
	hand_list.clear()
	strikes.clear()
	plate_list.clear()
	coins.clear()
	shiny.clear()
	singing = false
	_arena(god.arena_start_px)


func _arena(half: int) -> void:
	sim.config.arena_half_width = half
	sim.config.arena_half_height = half


func _maybe_end(f: FighterState) -> void:
	var finished := false
	match phase_no:
		1:
			finished = delivered >= god.carts_to_eat
		2:
			finished = phase_ticks >= god.pit_ticks
		3:
			finished = _hands_left() == 0
		4:
			finished = plate_next >= god.plates
	if phase_no < 5 and (finished or _percent(f) <= god.phase_ends[phase_no - 1]):
		var done_no := phase_no
		runner.events.append({"type": "phase_done", "camp": camp, "phase": done_no})
		_begin(done_no + 1, god.rest_ticks)


# --- Wipe: the checkpoint ---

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


# --- 1 The Offering ---

func _offering(f: FighterState) -> void:
	if phase_ticks % god.cart_every == 1 and carts.size() < god.cart_max:
		var from := _ring(center, (delivered + intercepted + carts.size()) % 3 * 2 + 1, 8, runner.map.half_px - 150)
		carts.append({"slot": runner.add_minion(camp, &"offering_cart", from), "pos": from})
		runner.events.append({"type": "cart_in", "camp": camp, "pos": from})
	for i in range(carts.size() - 1, -1, -1):
		var cart: Dictionary = carts[i]
		var cf := sim.fighters[cart.slot]
		if cf.status == FighterState.Status.KO:
			intercepted += 1
			runner.events.append({"type": "cart_broken", "camp": camp, "pos": cart.pos})
			carts.remove_at(i)
			continue
		cart.pos = _toward(cart.pos, center, god.cart_speed)
		cf.pos = cart.pos * PX
		if _dist_sq(cart.pos, center) <= god.cart_mouth_px * god.cart_mouth_px:
			delivered += 1
			runner.events.append({"type": "cart_eaten", "camp": camp, "delivered": delivered})
			sim.heal(f, f.max_health() * 1000 * god.cart_heal_percent / 100)
			runner._counted[cart.slot] = true
			sim.hazard_hit(cart.slot, 999999)
			carts.remove_at(i)


# --- 2 The Pit Opens ---

func _pit(_f: FighterState) -> void:
	if phase_ticks % god.geyser_every == 0:
		for k in god.geysers:
			geysers.append({"pos": _geyser_spot(), "ticks": god.geyser_telegraph})
		runner.events.append({"type": "geysers", "camp": camp})
	for i in range(geysers.size() - 1, -1, -1):
		geysers[i].ticks -= 1
		if geysers[i].ticks <= 0:
			_burst(geysers[i].pos, god.geyser_radius, god.geyser_percent)
			runner.events.append({"type": "geyser", "camp": camp, "pos": geysers[i].pos})
			geysers.remove_at(i)
	if phase_ticks % god.larva_every == 0 and larvae.size() < god.larva_max:
		for k in 2:
			var at := _ring(center, k * 3 + phase_ticks / god.larva_every, 8, 220)
			larvae.append({"slot": runner.add_minion(camp, &"bomb_larva", at), "pos": at, "ticks": god.larva_fuse})
	for i in range(larvae.size() - 1, -1, -1):
		var larva: Dictionary = larvae[i]
		var lf := sim.fighters[larva.slot]
		if lf.status == FighterState.Status.KO:
			runner.events.append({"type": "larva_broken", "camp": camp, "pos": larva.pos})
			larvae.remove_at(i)
			continue
		larva.ticks -= 1
		var prey := _nearest_to(larva.pos)
		if prey >= 0:
			larva.pos = _toward(larva.pos, _px(prey), 1)
			lf.pos = larva.pos * PX
		if larva.ticks <= 0:
			_burst(larva.pos, god.larva_radius, god.larva_percent)
			runner.events.append({"type": "larva_burst", "camp": camp, "pos": larva.pos})
			runner._counted[larva.slot] = true
			sim.hazard_hit(larva.slot, 999999)
			larvae.remove_at(i)


## A spot in the pit that is not on a plank lane (the four lanes along the axes through her).
func _geyser_spot() -> Vector2i:
	var at := center
	for tries in 8:
		at = center + Vector2i(_rng.range_int(-1300, 1300), _rng.range_int(-1000, 1000))
		var d := at - center
		if absi(d.x) > god.lane_half_px and absi(d.y) > god.lane_half_px:
			return at
	return at


## True when pixel `at` stands on a plank lane.
func on_lane(at: Vector2i) -> bool:
	var d := at - center
	return absi(d.x) <= god.lane_half_px or absi(d.y) <= god.lane_half_px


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


# --- 3 Many Hands ---

func _hands_left() -> int:
	var n := 0
	for h in hand_list:
		if sim.fighters[h.slot].status != FighterState.Status.KO:
			n += 1
	return n


func _hands(_f: FighterState) -> void:
	for h in hand_list:
		if sim.fighters[h.slot].status == FighterState.Status.KO:
			continue
		h.timer -= 1
		if h.timer > 0:
			continue
		h.timer = god.hand_every
		var prey := _nearest_to(h.pos)
		if prey < 0:
			continue
		var aim := _px(prey)
		match h.kind:
			&"slam":
				strikes.append({"kind": &"slam", "pos": aim, "aim": aim, "ticks": god.hand_telegraph,
					"radius": god.hand_radius, "percent": god.hand_percent})
			&"clap":
				for sx in [-1, 1]:
					strikes.append({"kind": &"clap", "pos": aim + Vector2i(sx * 170, 0), "aim": aim,
						"ticks": god.hand_telegraph, "radius": god.hand_radius * 3 / 4, "percent": god.hand_percent})
			_:
				# A sweep: a line of blows from the hand toward the player.
				for j in 5:
					var at := _toward(h.pos, aim, 140 * (j + 1))
					strikes.append({"kind": &"sweep", "pos": at, "aim": aim, "ticks": god.hand_telegraph + j * 6,
						"radius": god.hand_radius * 2 / 3, "percent": god.hand_percent})
		runner.events.append({"type": "hand_strike", "camp": camp, "slot": h.slot, "kind": h.kind})


## Telegraphed blows land when their time runs out.
func _strikes() -> void:
	for i in range(strikes.size() - 1, -1, -1):
		strikes[i].ticks -= 1
		if strikes[i].ticks <= 0:
			_burst(strikes[i].pos, strikes[i].radius, strikes[i].percent)
			runner.events.append({"type": "strike", "camp": camp, "pos": strikes[i].pos, "kind": strikes[i].kind})
			strikes.remove_at(i)


# --- 4 The Hoard ---

func _hoard(f: FighterState) -> void:
	# She is plated while any plate stands; only the glinting plate can be broken.
	var glint := -1
	for k in plate_list.size():
		var plate: Dictionary = plate_list[k]
		if sim.fighters[plate.slot].status != FighterState.Status.KO:
			if plate.order == plate_next:
				glint = k
			else:
				sim.fighters[plate.slot].parry_immunity_ticks = 3
	if glint < 0 and plate_next < god.plates:
		# The glinting plate is already broken: the next one glints.
		plate_next += 1
		runner.events.append({"type": "plate_broken", "camp": camp, "next": plate_next})
		return
	if plate_next < god.plates:
		f.parry_immunity_ticks = 3
	# Coins: walking over one makes you Shiny.
	if phase_ticks % god.coin_every == 0 and coins.size() < god.coins_max:
		coins.append(center + Vector2i(_rng.range_int(-1100, 1100), _rng.range_int(-800, 800)))
	for i in range(coins.size() - 1, -1, -1):
		for p in _living_players():
			if _dist_sq(_px(p), coins[i]) <= god.coin_px * god.coin_px:
				shiny[p] = god.shiny_ticks
				sim.apply_buff(sim.fighters[p], _shiny_buff)
				runner.events.append({"type": "coin", "camp": camp, "pos": coins[i], "fighter": p})
				coins.remove_at(i)
				break
	for p in shiny.keys():
		shiny[p] -= 1
		if shiny[p] <= 0 or sim.fighters[p].status == FighterState.Status.KO:
			shiny.erase(p)
	# Her slams hunt the Shiny.
	if phase_ticks % god.shiny_hunt_every == 0:
		for p in shiny:
			strikes.append({"kind": &"hunt", "pos": _px(p), "aim": _px(p), "ticks": god.hand_telegraph,
				"radius": god.shiny_hunt_radius, "percent": god.shiny_hunt_percent})


# --- 5 The Heart of the Heap ---

func _heart(f: FighterState) -> void:
	var span := god.lullaby_ticks + god.silence_ticks
	singing = phase_ticks % span < god.lullaby_ticks
	var a := phase_ticks % god.ring_orbit_ticks * ORBIT / god.ring_orbit_ticks
	ring = center + Vector2i(CombatSim.ORBIT_COS[a % ORBIT] * god.ring_orbit_px / 1000,
		CombatSim.ORBIT_COS[(a + ORBIT * 3 / 4) % ORBIT] * god.ring_orbit_px / 1000 * 6 / 10)
	var progress := mini(phase_ticks, god.shrink_ticks)
	_arena(god.arena_start_px - (god.arena_start_px - god.arena_end_px) * progress / god.shrink_ticks)
	if not singing:
		f.parry_immunity_ticks = 3
		return
	if phase_ticks % 20 == 0:
		for p in _living_players():
			if _dist_sq(_px(p), ring) > god.ring_px * god.ring_px:
				sim.apply_status(sim.fighters[p], _slowed)
				if phase_ticks % 60 == 0:
					_hurt(p, god.dream_percent)


func checksum() -> int:
	var parts: Array[String] = [str(phase_no), str(rest), str(retries_left), str(delivered), str(intercepted),
		str(carts.size()), str(geysers.size()), str(larvae.size()), str(hand_list.size()), str(plate_next),
		str(coins.size()), str(ring), str(singing), str(tick)]
	return ("|".join(parts)).hash()
