class_name FieldBoss
extends RefCounted
## The signature mechanic of one Scrapmoor field boss (docs/design/goblin-lands.md, section 4), run by WorldRunner
## once a tick while the boss's yard is awake. The boss itself is an ordinary Boss unit (data/units/goblin_*.tres);
## what no other boss does lives here, and only here:
##   snaggle: Burrow (she goes under and erupts where the player who stood still longest was) and piglets that burst
##            into mud patches that slow;
##   fenwick: Minefield (trap plates that stay for the whole fight; he holds his ground behind them);
##   gutrot:  Siege Charge (the throne charges in a line; a post jams it: a wheel breaks and he can be hit harder);
##   mazka:   Snuff the Fires (six ritual fires, three hits each; while one burns she is shielded and fast).
## Integer math, DungeonRng, no engine time. Numbers Proposed (WorldRegion.field_*, the CONSTANTS below).

const ORBIT := CombatSim.ORBIT_STEPS
const PX := CombatSim.UNITS_PER_PX

# Snaggle
const BURROW_EVERY := 660
const BURROW_EVERY_ENRAGED := 440
const HUMP_TICKS := 150
## The hump stops following its prey this many ticks before it erupts (the bell).
const BELL_TICKS := 30
const ERUPT_RADIUS := 110
const ERUPT_PERCENT := 16
const STILL_PX := 3
const MUD_TICKS := 600
const MUD_RADIUS := 90
const MAX_PIGLETS := 6
# Fenwick
const PLATES := 10
const PLATE_RADIUS := 40
const PLATE_REARM := 240
const SPIKE_PERCENT := 12
const BOUNCE_PX := 180
const LEASH_PX := 80
# Gutrot
const CHARGE_EVERY := 420
const AIM_TICKS := 60
const LOCK_TICKS := 30
const CHARGE_SPEEDS: Array[int] = [0, 8, 11, 14]
const CHARGE_RANGE := 900
const CHARGE_RADIUS := 70
const CHARGE_PERCENT := 20
const POST_REACH := 56
const JAM_TICKS := 240
const JAM_MARK_PERCENT := 50
const STUCK_MARK_PERCENT := 25
const RECOVER_TICKS := 90
# Mazka
const FIRES := 6
const FIRE_RING := 300
const FIRE_HITS := 3
const RELIGHT_TICKS := 1200

var id: StringName
var runner: WorldRunner
var sim: CombatSim
var camp := 0
var boss := -1
var center := Vector2i.ZERO
var radius := 520
var _rng: DungeonRng
var tick := 0
## Snaggle: &"idle" | &"burrowed"; the hump's place (view); mud patches [{pos, ticks}].
var phase := &"idle"
var timer := 0
var hump := Vector2i.ZERO
var prey := -1
var mud: Array[Dictionary] = []
var _still := {}
var _last := {}
## Fenwick: [{pos, kind (&"spike" | &"net" | &"bounce"), rearm}].
var plates: Array[Dictionary] = []
## Gutrot: wheels left, the charge's line, how far it has gone, who it hit.
var wheels := 3
var dir := Vector2i.ZERO
var travelled := 0
var _hit := {}
var posts: Array[Rect2i] = []
## Mazka: [{slot, pos, hits, lit, out_ticks}].
var fires: Array[Dictionary] = []
var _fury: BuffData
var _slowed: BuffData
var _rooted: BuffData
## Set once the boss is down.
var done := false


func _init(run: WorldRunner, camp_index: int, boss_slot: int) -> void:
	runner = run
	sim = run.sim
	camp = camp_index
	boss = boss_slot
	var c: Dictionary = run.map.camps[camp_index]
	id = c.boss
	center = c.center
	radius = int(c.radius)
	_rng = DungeonRng.new(run.map.seed_value * 211 + camp_index * 37 + 5)
	_slowed = load("res://data/statuses/slowed.tres")
	_rooted = load("res://data/statuses/rooted.tres")
	match id:
		&"gutrot":
			for o in run.map.obstacles:
				if o.kind == &"post" and o.get("camp", -1) == camp_index:
					posts.append(o.rect)
			timer = CHARGE_EVERY
		&"snaggle":
			timer = BURROW_EVERY
		&"fenwick":
			_lay_plates()
		&"mazka":
			_fury = load("res://data/bosses/mazka/fire_fury.tres")
			_light_fires()


## Whether the yard is won now that the boss is down (Gorrek's twin must fall too), and whether the fall of `slot`
## is held back from the count (it may still get up).
func yard_won() -> bool:
	return true


func holds(_slot: int) -> bool:
	return false


func _boss() -> FighterState:
	return sim.fighters[boss]


func _px(slot: int) -> Vector2i:
	return sim.fighters[slot].pos / PX


func _ring(at: Vector2i, k: int, n: int, r: int) -> Vector2i:
	# (a place past the last of the ring is the next lap: Snaggle's piglets come in at `k + tick % 7` of 7)
	var a := (k % n) * ORBIT / n
	return at + Vector2i(CombatSim.ORBIT_COS[a] * r / 1000, CombatSim.ORBIT_COS[(a + ORBIT * 3 / 4) % ORBIT] * r / 1000)


func _toward(from: Vector2i, to: Vector2i, speed: int) -> Vector2i:
	var d := to - from
	var len2 := d.x * d.x + d.y * d.y
	if len2 <= speed * speed:
		return to
	var len := CombatSim.isqrt(len2)
	return from + Vector2i(d.x * speed / maxi(len, 1), d.y * speed / maxi(len, 1))


func _dist_sq(a: Vector2i, b: Vector2i) -> int:
	var d := a - b
	return d.x * d.x + d.y * d.y


func _living_players() -> Array[int]:
	var out: Array[int] = []
	for p in runner.players:
		if sim.fighters[p].status != FighterState.Status.KO:
			out.append(p)
	return out


func _hurt(slot: int, percent: int) -> void:
	var f := sim.fighters[slot]
	sim.hazard_hit(slot, maxi(1, f.max_health() * percent / 100))
	runner.events.append({"type": "field_hurt", "camp": camp, "fighter": slot})


## One tick. The boss is alive and its yard is awake.
func step() -> void:
	tick += 1
	var f := _boss()
	if f.status == FighterState.Status.KO:
		done = true
		return
	match id:
		&"snaggle":
			_snaggle(f)
		&"fenwick":
			_fenwick(f)
		&"gutrot":
			_gutrot(f)
		&"mazka":
			_mazka(f)


# --- Snaggle: Burrow, piglets and mud ---

func _snaggle(f: FighterState) -> void:
	_track_still()
	_summons()
	_mud()
	if f.dormant and phase == &"idle":
		return
	var enraged := f.health_milli * 100 < f.max_health() * 1000 * 35
	match phase:
		&"idle":
			timer -= 1
			if timer <= 0 and not _living_players().is_empty():
				_go_under(f)
		&"burrowed":
			timer -= 1
			if timer > BELL_TICKS:
				hump = _toward(hump, _px(prey), 7)
			elif timer == BELL_TICKS:
				runner.events.append({"type": "burrow_bell", "camp": camp, "pos": hump})
			# Under the mud: nothing hits her and she does nothing; the hump (view) is where she is.
			f.pos = hump * PX
			f.dormant = true
			f.parry_immunity_ticks = 3
			if timer <= 0:
				_erupt(f, BURROW_EVERY_ENRAGED if enraged else BURROW_EVERY)


func _track_still() -> void:
	for p in runner.players:
		var at := _px(p)
		var last: Vector2i = _last.get(p, at)
		if absi(at.x - last.x) <= STILL_PX and absi(at.y - last.y) <= STILL_PX:
			_still[p] = int(_still.get(p, 0)) + 1
		else:
			_still[p] = 0
		_last[p] = at


## The player who stood still longest (the first on a tie).
func still_longest() -> int:
	var best := -1
	var best_t := -1
	for p in _living_players():
		var t := int(_still.get(p, 0))
		if t > best_t:
			best = p
			best_t = t
	return best


func _go_under(f: FighterState) -> void:
	prey = still_longest()
	hump = _px(boss)
	phase = &"burrowed"
	timer = HUMP_TICKS
	f.clear_action()
	f.status = FighterState.Status.FREE
	f.boss_queue.clear()
	f.dormant = true
	f.parry_immunity_ticks = 3
	runner.events.append({"type": "burrow_start", "camp": camp, "pos": hump, "prey": prey})


func _erupt(f: FighterState, next_every: int) -> void:
	phase = &"idle"
	timer = next_every
	f.pos = hump * PX
	f.ai_cooldown = 90
	f.dormant = false
	f.parry_immunity_ticks = 0
	for p in _living_players():
		if _dist_sq(_px(p), hump) <= ERUPT_RADIUS * ERUPT_RADIUS:
			_hurt(p, ERUPT_PERCENT)
	runner.events.append({"type": "burrow_erupt", "camp": camp, "pos": hump})


## Piglets the boss called (the sim's `summon` event) come in beside her.
func _summons() -> void:
	for e in sim.events:
		if e.type != "summon" or e.fighter != boss:
			continue
		for k in int(e.count):
			if _alive_minions(&"piglet") >= MAX_PIGLETS:
				break
			runner.add_minion(camp, &"piglet", _ring(_px(boss), k + tick % 7, 7, 90))


func _alive_minions(unit_id: StringName) -> int:
	var n := 0
	for s in runner.camps[camp].slots:
		if s != boss and runner.recipes.has(s) and runner.recipes[s].rank == unit_id and runner._alive(s):
			n += 1
	return n


## A piglet that fell leaves mud; whoever stands in it is slowed.
func _mud() -> void:
	for s in runner.camps[camp].slots:
		if runner.recipes.has(s) and runner.recipes[s].rank == &"piglet" and sim.fighters[s].status == FighterState.Status.KO \
				and not runner.recipes[s].get("mud", false):
			runner.recipes[s]["mud"] = true
			mud.append({"pos": _px(s), "ticks": MUD_TICKS})
			runner.events.append({"type": "mud", "camp": camp, "pos": _px(s)})
	for i in range(mud.size() - 1, -1, -1):
		mud[i].ticks -= 1
		if mud[i].ticks <= 0:
			mud.remove_at(i)
	if tick % 20 == 0:
		for m in mud:
			for p in _living_players():
				if _dist_sq(_px(p), m.pos) <= MUD_RADIUS * MUD_RADIUS:
					sim.apply_status(sim.fighters[p], _slowed)


# --- Fenwick: Minefield ---

func _lay_plates() -> void:
	var kinds: Array[StringName] = [&"spike", &"net", &"bounce"]
	for k in PLATES:
		var r := 140 + (k % 3) * 90 + _rng.range_int(-20, 20)
		plates.append({"pos": _ring(center, k * 7 % PLATES, PLATES, r), "kind": kinds[k % 3], "rearm": 0})


func _fenwick(f: FighterState) -> void:
	# He holds his ground: pulled back to his platform if he wanders.
	var at := _px(boss)
	if _dist_sq(at, center) > LEASH_PX * LEASH_PX:
		f.pos = _toward(at, center, 3) * PX
	for p in plates:
		p.rearm = maxi(0, p.rearm - 1)
	var walkers: Array[int] = []
	walkers.append_array(_living_players())
	walkers.append(boss)
	for s in runner.camps[camp].slots:
		if s != boss and runner._alive(s):
			walkers.append(s)
	for p in plates:
		if p.rearm > 0:
			continue
		for s in walkers:
			if _dist_sq(_px(s), p.pos) <= PLATE_RADIUS * PLATE_RADIUS:
				_spring_plate(p, s)
				break


func _spring_plate(p: Dictionary, s: int) -> void:
	p.rearm = PLATE_REARM
	var target := sim.fighters[s]
	var is_boss := s == boss
	match p.kind:
		&"spike":
			_hurt(s, 4 if is_boss else SPIKE_PERCENT)
		&"net":
			if not is_boss:
				sim.apply_status(target, _rooted)
		&"bounce":
			if not is_boss:
				var away: Vector2i = _px(s) - p.pos
				var from := _px(s)
				var len := maxi(1, CombatSim.isqrt(away.x * away.x + away.y * away.y))
				if sim.owner_net and target.stats.replica:
					# Another player's fighter: its own machine moves it (a note), here its owner's picture is the truth.
					if sim.owner_push_sink.is_valid():
						sim.owner_push_sink.call(s, away.x * BOUNCE_PX / len, away.y * BOUNCE_PX / len)
				else:
					target.pos = (from + Vector2i(away.x * BOUNCE_PX / len, away.y * BOUNCE_PX / len)) * PX
	runner.events.append({"type": "plate", "camp": camp, "kind": p.kind, "pos": p.pos, "fighter": s})


# --- Gutrot: Siege Charge ---

func _gutrot(f: FighterState) -> void:
	match phase:
		&"idle":
			if wheels > 0:
				timer -= 1
				if timer <= 0 and not _living_players().is_empty():
					_aim(f)
			elif f.mark_ticks <= 0:
				# No wheels left: he never charges again and is easier to hit for good.
				f.mark_percent = STUCK_MARK_PERCENT
				f.mark_ticks = 60000
		&"aim":
			timer -= 1
			f.dormant = true
			if timer > LOCK_TICKS:
				dir = _line_to(_px(boss), _px(_nearest_player()))
			if timer <= 0:
				phase = &"charge"
				travelled = 0
				_hit.clear()
		&"charge":
			_charge(f)
		&"jam", &"recover":
			timer -= 1
			f.dormant = true
			if timer <= 0:
				phase = &"idle"
				timer = CHARGE_EVERY
				f.dormant = false
				f.ai_cooldown = 30


func _nearest_player() -> int:
	var best := runner.players[0]
	var best_d := -1
	for p in _living_players():
		var d := _dist_sq(_px(p), _px(boss))
		if best_d < 0 or d < best_d:
			best = p
			best_d = d
	return best


## A unit-ish vector (x, y in thousandths) from `a` to `b`.
func _line_to(a: Vector2i, b: Vector2i) -> Vector2i:
	var d := b - a
	var len := maxi(1, CombatSim.isqrt(d.x * d.x + d.y * d.y))
	return Vector2i(d.x * 1000 / len, d.y * 1000 / len)


func _aim(f: FighterState) -> void:
	phase = &"aim"
	timer = AIM_TICKS
	dir = _line_to(_px(boss), _px(_nearest_player()))
	f.clear_action()
	f.status = FighterState.Status.FREE
	f.dormant = true
	runner.events.append({"type": "charge_aim", "camp": camp, "pos": _px(boss)})


func _charge(f: FighterState) -> void:
	var speed: int = CHARGE_SPEEDS[clampi(wheels, 0, 3)]
	var at := _px(boss)
	var next := at + Vector2i(dir.x * speed / 1000, dir.y * speed / 1000)
	if speed > 0 and dir.x != 0 and absi(dir.x * speed) < 1000 and absi(dir.y * speed) < 1000:
		next = at + Vector2i(signi(dir.x), signi(dir.y))
	for post in posts:
		if post.grow(POST_REACH).has_point(next):
			_jam(f)
			return
	var out := _dist_sq(next, center) > (radius - 60) * (radius - 60)
	travelled += speed
	if out or travelled >= CHARGE_RANGE or speed == 0:
		phase = &"recover"
		timer = RECOVER_TICKS
		runner.events.append({"type": "charge_end", "camp": camp, "pos": at})
		return
	f.pos = next * PX
	f.facing = Facing.from_offset(dir.x, dir.y)
	for p in _living_players():
		if not _hit.has(p) and _dist_sq(_px(p), next) <= CHARGE_RADIUS * CHARGE_RADIUS:
			_hit[p] = true
			_hurt(p, CHARGE_PERCENT)
	runner.events.append({"type": "charge_step", "camp": camp, "pos": next})


func _jam(f: FighterState) -> void:
	wheels -= 1
	phase = &"jam"
	timer = JAM_TICKS
	sim.mark(f, JAM_MARK_PERCENT, JAM_TICKS)
	runner.events.append({"type": "jam", "camp": camp, "pos": _px(boss), "wheels": wheels})


# --- Mazka: Snuff the Fires ---

func _light_fires() -> void:
	for k in FIRES:
		var at := _ring(center, k, FIRES, FIRE_RING)
		var slot := runner.add_minion(camp, &"ritual_fire", at)
		fires.append({"slot": slot, "pos": at, "hits": 0, "lit": true, "out_ticks": 0})


func lit_count() -> int:
	var n := 0
	for fire in fires:
		if fire.lit:
			n += 1
	return n


func _mazka(f: FighterState) -> void:
	for e in sim.events:
		if e.type != "hit":
			continue
		for fire in fires:
			if fire.lit and e.target == fire.slot:
				fire.hits += 1
				runner.events.append({"type": "fire_hit", "camp": camp, "slot": fire.slot, "hits": fire.hits})
				if fire.hits >= FIRE_HITS:
					_snuff(fire)
	for fire in fires:
		if not fire.lit:
			fire.out_ticks += 1
	if tick % RELIGHT_TICKS == 0:
		_relight_one()
	if lit_count() > 0 and tick % 30 == 0 and _fury != null:
		sim.apply_buff(f, _fury)


func _snuff(fire: Dictionary) -> void:
	fire.lit = false
	fire.out_ticks = 0
	sim.hazard_hit(fire.slot, 999999)
	runner.events.append({"type": "fire_out", "camp": camp, "slot": fire.slot, "left": lit_count()})
	if lit_count() == 0:
		runner.events.append({"type": "fires_out", "camp": camp})


## The fire that has been out longest burns again.
func _relight_one() -> void:
	var best := -1
	for k in fires.size():
		if not fires[k].lit and (best < 0 or fires[k].out_ticks > fires[best].out_ticks):
			best = k
	if best < 0:
		return
	var fire: Dictionary = fires[best]
	runner.relight(camp, fire.slot, &"ritual_fire", fire.pos)
	fire.lit = true
	fire.hits = 0
	runner.events.append({"type": "fire_relit", "camp": camp, "slot": fire.slot})


func checksum() -> int:
	var parts: Array[String] = [str(id), str(phase), str(timer), str(wheels), str(hump), str(tick)]
	for p in plates:
		parts.append("%d" % p.rearm)
	for fire in fires:
		parts.append("%d%d" % [int(fire.lit), fire.hits])
	parts.append(str(mud.size()))
	return ("|".join(parts)).hash()
