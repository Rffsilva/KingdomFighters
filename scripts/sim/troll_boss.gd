class_name TrollBoss
extends FieldBoss
## The signature mechanic of one Deepmoss field boss (docs/design/troll-lands.md, section 3), run by WorldRunner while
## the boss's yard is awake. The boss is an ordinary Boss unit (data/units/troll_*.tres); what no other boss does is here:
##   mossback:    Regrowth: moss grows where he walks, and heals him while he stands near it; cut it (3 hits).
##   boulderchin: Boulders: he throws from a stock; a landed boulder is cover for 15 s, then rolls home; break them
##                (4 hits) and when his stock is empty he is hurt +40% and must walk to fetch one.
##   greasetooth: the Cauldron: a gas level that rises, poisons in a growing cloud and boils over at 100; hit the
##                cauldron to vent it, his Stir adds gas and two blobs.
##   stalagmaw:   Cave-in: the ceiling falls in patterns that show on the floor one beat early, and leave rubble.
## Integer math, DungeonRng, no engine time. Numbers Proposed (the CONSTANTS below).

const IDS: Array[StringName] = [&"mossback", &"boulderchin", &"greasetooth", &"stalagmaw"]
## What a yard brings besides the boss (they count as no kill and give no XP).
const HELPERS: Array[StringName] = [&"moss_patch", &"troll_boulder", &"troll_cauldron", &"grease_blob"]
## The music of each boss's yard (docs/design/troll-lands.md): its own track once the sound thread has composed it.
const MUSIC := {&"mossback": &"boss_mossback", &"boulderchin": &"boss_boulderchin", &"greasetooth": &"boss_greasetooth",
	&"stalagmaw": &"boss_stalagmaw"}

# Mossback
const PATCHES_AT_START := 3
const PATCH_MAX := 6
const GROW_EVERY := 360
const PATCH_RING := 300
const PATCH_HITS := 3
const HEAL_RADIUS := 280
const HEAL_EVERY := 30
## Tenths of a percent of his Health a patch heals every HEAL_EVERY ticks.
const HEAL_TENTHS := 5
# Boulderchin
const STOCK := 5
const VOLLEY_EVERY := 540
const VOLLEY_WARN := 75
const BOULDER_RADIUS := 100
const BOULDER_PERCENT := 20
const COVER_PX := 90
const REST_TICKS := 900
const ROLL_SPEED := 4
const ROLL_PERCENT := 10
const ROLL_RADIUS := 60
const BOULDER_HITS := 4
const EMPTY_MARK_PERCENT := 40
# Greasetooth
const GAS_EVERY := 40
const GAS_MAX := 100
const GAS_START := 25
const GAS_VENT := 3
const GAS_STIR := 12
const CLOUD_BASE := 120
const CLOUD_PER_LEVEL := 5
const CLOUD_EVERY := 30
const BOIL_RADIUS := 700
const BOIL_PERCENT := 30
const BOIL_RESET := 40
const MAX_BLOBS := 4
# Stalagmaw
const CAVEIN_EVERY := 480
const CAVEIN_WARN := 60
const CAVEIN_RADIUS := 80
const CAVEIN_PERCENT := 22
const RUBBLE_TICKS := 480
const RUBBLE_RADIUS := 70
const ENRAGE_PERCENT := 50

## Moss patches, boulders at rest, rubble: [{slot, pos, hits, ...}].
var patches: Array[Dictionary] = []
var gas := GAS_START
## Greasetooth: the cauldron's slot; the cloud's radius (view) and the boil-over's last tick.
var cauldron := -1
var cloud_px := 0
var boiled_at := -100
## Boulderchin: boulders in his hands, {slot, pos, ticks, rolling}; the volley's blows {pos, ticks}.
var stock := STOCK
var boulders: Array[Dictionary] = []
var throws: Array[Dictionary] = []
## Stalagmaw: {pos, ticks} blows to come; {pos, ticks} rubble on the floor.
var falls: Array[Dictionary] = []
var rubble: Array[Dictionary] = []
var pattern_no := 0
var _blob_hits := {}


func _init(run: WorldRunner, camp_index: int, boss_slot: int) -> void:
	super(run, camp_index, boss_slot)
	match id:
		&"mossback":
			timer = GROW_EVERY
			for k in PATCHES_AT_START:
				_grow(_ring(center, k, PATCHES_AT_START, PATCH_RING))
		&"boulderchin":
			timer = VOLLEY_EVERY
		&"greasetooth":
			cauldron = runner.add_minion(camp, &"troll_cauldron", center)
			timer = GAS_EVERY
		&"stalagmaw":
			timer = CAVEIN_EVERY


func step() -> void:
	tick += 1
	var f := _boss()
	if f.status == FighterState.Status.KO:
		done = true
		return
	match id:
		&"mossback":
			_mossback(f)
		&"boulderchin":
			_boulderchin(f)
		&"greasetooth":
			_greasetooth(f)
		&"stalagmaw":
			_stalagmaw(f)


func _say(text: String) -> void:
	runner.events.append({"type": "say", "say": text})


func _near_boss(at: Vector2i, px: int) -> bool:
	return _dist_sq(_px(boss), at) <= px * px


# --- Mossback: Regrowth ---

func _grow(at: Vector2i) -> void:
	var slot := runner.add_minion(camp, &"moss_patch", at)
	if slot < 0:
		return
	patches.append({"slot": slot, "pos": at, "hits": 0})
	runner.events.append({"type": "moss_grew", "camp": camp, "pos": at})


func _mossback(f: FighterState) -> void:
	for e in sim.events:
		if e.type != "hit":
			continue
		for i in range(patches.size() - 1, -1, -1):
			if e.target == patches[i].slot:
				patches[i].hits += 1
				if patches[i].hits >= PATCH_HITS:
					runner._counted[patches[i].slot] = true
					sim.hazard_hit(patches[i].slot, 999999)
					runner.events.append({"type": "moss_cut", "camp": camp, "pos": patches[i].pos})
					patches.remove_at(i)
	timer -= 1
	if timer <= 0:
		timer = GROW_EVERY
		if patches.size() < PATCH_MAX:
			_grow(_px(boss))
	if tick % HEAL_EVERY == 0:
		for p in patches:
			if _near_boss(p.pos, HEAL_RADIUS):
				sim.heal(f, f.max_health() * HEAL_TENTHS)
				runner.events.append({"type": "moss_heal", "camp": camp, "pos": p.pos})


# --- Boulderchin: Boulders ---

func _boulderchin(f: FighterState) -> void:
	# Hits break the boulders that lie at rest.
	for e in sim.events:
		if e.type != "hit":
			continue
		for i in range(boulders.size() - 1, -1, -1):
			if e.target == boulders[i].slot:
				boulders[i].hits += 1
				if boulders[i].hits >= BOULDER_HITS:
					_break_boulder(i)
	for i in range(boulders.size() - 1, -1, -1):
		var b: Dictionary = boulders[i]
		b.ticks -= 1
		if b.ticks <= 0 and not b.rolling:
			b.rolling = true
			b.hit.clear()
		if b.rolling:
			b.pos = _toward(b.pos, _px(boss), ROLL_SPEED)
			sim.fighters[b.slot].pos = b.pos * PX
			for p in _living_players():
				if not b.hit.has(p) and _dist_sq(_px(p), b.pos) <= ROLL_RADIUS * ROLL_RADIUS:
					b.hit[p] = true
					_hurt(p, ROLL_PERCENT)
			if _near_boss(b.pos, 90):
				stock += 1
				runner._counted[b.slot] = true
				sim.hazard_hit(b.slot, 999999)
				runner.events.append({"type": "boulder_home", "camp": camp, "pos": b.pos})
				boulders.remove_at(i)
	# Empty-handed he is hurt harder.
	if stock <= 0 and f.mark_ticks <= 5:
		sim.mark(f, EMPTY_MARK_PERCENT, 30)
	for i in range(throws.size() - 1, -1, -1):
		throws[i].ticks -= 1
		if throws[i].ticks <= 0:
			_land(throws[i].pos)
			throws.remove_at(i)
	timer -= 1
	if timer <= 0 and stock > 0 and not _living_players().is_empty():
		timer = VOLLEY_EVERY
		for p in _living_players():
			if stock - throws.size() <= 0:
				break
			throws.append({"pos": _px(p), "ticks": VOLLEY_WARN})
		runner.events.append({"type": "volley", "camp": camp})


func _break_boulder(i: int) -> void:
	runner._counted[boulders[i].slot] = true
	sim.hazard_hit(boulders[i].slot, 999999)
	runner.events.append({"type": "boulder_broken", "camp": camp, "pos": boulders[i].pos})
	boulders.remove_at(i)


## True when a resting boulder stands between him and `at`, near enough the line to shield it.
func covered(at: Vector2i) -> bool:
	var from := _px(boss)
	for b in boulders:
		if b.rolling or _dist_sq(b.pos, at) <= COVER_PX * COVER_PX:
			continue
		var d := at - from
		var len2 := maxi(1, d.x * d.x + d.y * d.y)
		var t: int = ((b.pos.x - from.x) * d.x + (b.pos.y - from.y) * d.y) * 1000 / len2
		if t <= 0 or t >= 1000:
			continue
		var closest := from + Vector2i(d.x * t / 1000, d.y * t / 1000)
		if _dist_sq(closest, b.pos) <= COVER_PX * COVER_PX:
			return true
	return false


func _land(at: Vector2i) -> void:
	stock -= 1
	var blocked := covered(at)
	if not blocked:
		for p in _living_players():
			if _dist_sq(_px(p), at) <= BOULDER_RADIUS * BOULDER_RADIUS:
				_hurt(p, BOULDER_PERCENT)
	runner.events.append({"type": "boulder_land", "camp": camp, "pos": at, "blocked": blocked})
	var slot := runner.add_minion(camp, &"troll_boulder", at)
	if slot >= 0:
		boulders.append({"slot": slot, "pos": at, "ticks": REST_TICKS, "rolling": false, "hits": 0, "hit": {}})


# --- Greasetooth: the Cauldron ---

func cloud_radius() -> int:
	return CLOUD_BASE + gas * CLOUD_PER_LEVEL


func _greasetooth(f: FighterState) -> void:
	# The cauldron cannot be destroyed: a hit on it vents gas.
	if cauldron >= 0:
		var c := sim.fighters[cauldron]
		for e in sim.events:
			if e.type == "hit" and e.target == cauldron:
				gas = maxi(0, gas - GAS_VENT)
				runner.events.append({"type": "vent", "camp": camp, "pos": center})
		c.health_milli = c.max_health() * 1000
		c.status = FighterState.Status.FREE
	# His Stir (a summon) adds gas; the blobs he calls burst on a hit into puddles that slow.
	for e in sim.events:
		if e.type == "summon" and e.fighter == boss:
			gas = mini(GAS_MAX, gas + GAS_STIR)
			for k in int(e.count):
				if _alive_blobs() >= MAX_BLOBS:
					break
				runner.add_minion(camp, &"grease_blob", _ring(_px(boss), k + tick % 5, 5, 90))
	timer -= 1
	if timer <= 0:
		timer = GAS_EVERY
		gas = mini(GAS_MAX, gas + 1)
	cloud_px = cloud_radius()
	if tick % CLOUD_EVERY == 0:
		for p in _living_players():
			if _dist_sq(_px(p), center) <= cloud_px * cloud_px:
				sim.apply_status(sim.fighters[p], _poisoned())
				_hurt(p, maxi(1, gas / 20))
	if gas >= GAS_MAX:
		boiled_at = tick
		gas = BOIL_RESET
		for p in _living_players():
			if _dist_sq(_px(p), center) <= BOIL_RADIUS * BOIL_RADIUS:
				_hurt(p, BOIL_PERCENT)
		runner.events.append({"type": "boil_over", "camp": camp, "pos": center})
		_say("The cauldron boils over!")


var _poison_status: BuffData


func _poisoned() -> BuffData:
	if _poison_status == null:
		_poison_status = load("res://data/statuses/poisoned.tres")
	return _poison_status


func _alive_blobs() -> int:
	var n := 0
	for s in runner.camps[camp].slots:
		if s != boss and runner.recipes.has(s) and runner.recipes[s].rank == &"grease_blob" and runner._alive(s):
			n += 1
	return n


# --- Stalagmaw: Cave-in ---

## The pattern's cells (pixels) for beat `n`: a ring, a cross, a spiral, the gaps of a ring.
func pattern_cells(n: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	match n % 4:
		0:
			for k in 8:
				out.append(_ring(center, k, 8, 300))
		1:
			out.append(center)
			for k in 4:
				out.append(_ring(center, k, 4, 160))
				out.append(_ring(center, k, 4, 320))
		2:
			for k in 9:
				out.append(_ring(center, k * 2 + n, 18, 120 + k * 36))
		_:
			for k in 8:
				out.append(_ring(center, k * 2 + 1, 16, 220))
				out.append(_ring(center, k, 8, 400))
	return out


func _stalagmaw(f: FighterState) -> void:
	timer -= 1
	if timer <= 0:
		timer = CAVEIN_EVERY
		var enraged := f.health_milli * 100 < f.max_health() * 1000 * ENRAGE_PERCENT
		for c in pattern_cells(pattern_no):
			falls.append({"pos": c, "ticks": CAVEIN_WARN})
		if enraged:
			for c in pattern_cells(pattern_no + 1):
				falls.append({"pos": c, "ticks": CAVEIN_WARN + 30})
		pattern_no += 1
		runner.events.append({"type": "cavein_warn", "camp": camp})
	for i in range(falls.size() - 1, -1, -1):
		falls[i].ticks -= 1
		if falls[i].ticks <= 0:
			for p in _living_players():
				if _dist_sq(_px(p), falls[i].pos) <= CAVEIN_RADIUS * CAVEIN_RADIUS:
					_hurt(p, CAVEIN_PERCENT)
			rubble.append({"pos": falls[i].pos, "ticks": RUBBLE_TICKS})
			runner.events.append({"type": "cavein", "camp": camp, "pos": falls[i].pos})
			falls.remove_at(i)
	for i in range(rubble.size() - 1, -1, -1):
		rubble[i].ticks -= 1
		if rubble[i].ticks <= 0:
			rubble.remove_at(i)
	if tick % 20 == 0:
		for r in rubble:
			for p in _living_players():
				if _dist_sq(_px(p), r.pos) <= RUBBLE_RADIUS * RUBBLE_RADIUS:
					sim.apply_status(sim.fighters[p], _slowed)


func checksum() -> int:
	var parts: Array[String] = [str(id), str(gas), str(stock), str(pattern_no), str(timer), str(tick),
		str(patches.size()), str(boulders.size()), str(throws.size()), str(falls.size()), str(rubble.size())]
	for p in patches:
		parts.append("%d" % p.hits)
	for b in boulders:
		parts.append("%d" % b.ticks)
	return ("|".join(parts)).hash()
