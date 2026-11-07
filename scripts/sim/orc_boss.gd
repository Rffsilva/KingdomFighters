class_name OrcBoss
extends FieldBoss
## The signature mechanic of one field boss of the Warcamp marches (docs/design/orc-lands.md), run by WorldRunner once
## a tick while the boss's yard is awake. The boss itself is an ordinary Boss unit (data/units/orc_*.tres); what no
## other boss does lives here:
##   brakka: Rally Banner (his banner stands at one of four posts; every orc near it hits harder and faster; stand at
##           its post for three seconds and it is cut down, he is marked for ten seconds and it rises at the far post);
##   urzha:  Drum Chant (every beat of the chant stacks a buff on her; at six beats the yard shakes, hurting whoever is
##           not standing at a living drum; hits on a drum take a beat off, three break it);
##   gorrek: Blood Bond (two brothers share one life: when one falls the other has five seconds to follow, or the
##           first gets up again at half Health);
##   hakka:  Escort Rage (his rage grows with the Health his five escorts have lost, and the escorts feed his Barrier,
##           so every escort killed costs a price).
## Integer math, DungeonRng, no engine time. Numbers Proposed (the CONSTANTS below).

# Brakka
const POST_RING := 260
const RALLY_RADIUS := 380
const CUT_RADIUS := 150
const CUT_TICKS := 180
const DOWN_TICKS := 600
const FELLED_MARK_PERCENT := 30
const MAX_GUARDS := 6
# Urzha
const DRUMS := 4
const DRUM_RING := 300
const DRUM_HITS := 3
const DRUM_RAISE := 1500
const CHANT_EVERY := 300
const CHANT_MAX := 6
const SLAM_TELEGRAPH := 120
const SLAM_PERCENT := 45
const SHELTER_PX := 150
# Gorrek
const BOND_TICKS := 300
const REVIVE_PERCENT := 50
# Hakka
const ESCORTS := 5
const ESCORT_RING := 210
const RAGE_MAX := 5

## Brakka: the banner's post (0 to 3), &"up" | &"down", the cut so far, ticks of a felled banner.
var banner_post := 0
var banner := &"up"
var cut := 0
var banner_ticks := 0
## Urzha: [{slot, pos, hits, up, out_ticks}], the chant's stacks and beat, &"idle" | &"slam", the slam's countdown.
var drums: Array[Dictionary] = []
var stacks := 0
var beat := CHANT_EVERY
var slam := &"idle"
var slam_ticks := 0
var slams_done := 0
## Gorrek: the twin's slot, &"idle" | &"bonded" | &"done", the fallen brother and the ticks he has left.
var twin := -1
var bond := &"idle"
var fallen := -1
var bond_ticks := 0
var revivals := 0
## Hakka: his escorts' slots and his rage (0 to 5).
var escorts: Array[int] = []
var rage := 0
var _rallied: BuffData
var _chant: Array[BuffData] = []
var _blood_bond: BuffData
var _rage: Array[BuffData] = []


func _init(run: WorldRunner, camp_index: int, boss_slot: int) -> void:
	super(run, camp_index, boss_slot)
	match id:
		&"brakka":
			_rallied = load("res://data/bosses/brakka/rallied.tres")
		&"urzha":
			for n in range(1, 4):
				_chant.append(load("res://data/bosses/urzha/chant_%d.tres" % n))
			for k in DRUMS:
				var at := _ring(center, k, DRUMS, DRUM_RING)
				drums.append({"slot": runner.add_minion(camp, &"war_drum", at), "pos": at, "hits": 0, "up": true, "out_ticks": 0})
		&"gorrek":
			_blood_bond = load("res://data/bosses/gorrek/blood_bond.tres")
			twin = runner.add_minion(camp, &"orc_twin", center + Vector2i(150, 0), &"boss")
		&"hakka":
			for n in range(1, RAGE_MAX + 1):
				_rage.append(load("res://data/bosses/hakka/rage_%d.tres" % n))
			for k in ESCORTS:
				escorts.append(runner.add_minion(camp, &"orc_escort", _ring(center, k, ESCORTS, ESCORT_RING), &"champion"))


func step() -> void:
	tick += 1
	var f := _boss()
	match id:
		&"brakka":
			if f.status == FighterState.Status.KO:
				done = true
				return
			_brakka(f)
		&"urzha":
			if f.status == FighterState.Status.KO:
				done = true
				return
			_urzha(f)
		&"gorrek":
			_gorrek()
		&"hakka":
			if f.status == FighterState.Status.KO:
				done = true
				return
			_hakka(f)


func yard_won() -> bool:
	if id == &"gorrek":
		return bond == &"done"
	return true


func holds(slot: int) -> bool:
	return id == &"gorrek" and bond != &"done" and (slot == boss or slot == twin)


# --- Brakka: Rally Banner ---

## Where the banner stands now (pixels).
func banner_at() -> Vector2i:
	return _ring(center, banner_post * 2 + 1, 8, POST_RING)


func _brakka(f: FighterState) -> void:
	_call_guards()
	if banner == &"down":
		banner_ticks -= 1
		if banner_ticks <= 0:
			banner = &"up"
			cut = 0
			banner_post = (banner_post + 2) % 4
			runner.events.append({"type": "banner_up", "camp": camp, "pos": banner_at(),
				"say": "Brakka's banner rises again at the far post."})
		return
	var at := banner_at()
	if tick % 30 == 0:
		for s in runner.camps[camp].slots:
			if runner._alive(s) and _dist_sq(_px(s), at) <= RALLY_RADIUS * RALLY_RADIUS:
				sim.apply_buff(sim.fighters[s], _rallied)
	var held := false
	for p in _living_players():
		if _dist_sq(_px(p), at) <= CUT_RADIUS * CUT_RADIUS:
			held = true
			break
	cut = cut + 1 if held else maxi(0, cut - 2)
	if cut >= CUT_TICKS:
		banner = &"down"
		banner_ticks = DOWN_TICKS
		cut = 0
		sim.mark(f, FELLED_MARK_PERCENT, DOWN_TICKS)
		runner.events.append({"type": "banner_cut", "camp": camp, "pos": at,
			"say": "The banner falls! Brakka reels: hit him now."})


## The guards Brakka calls (the sim's `summon` event) come in beside him.
func _call_guards() -> void:
	for e in sim.events:
		if e.type != "summon" or e.fighter != boss:
			continue
		for k in int(e.count):
			if _alive_minions(&"orc_guard") >= MAX_GUARDS:
				break
			runner.add_minion(camp, &"orc_guard", _ring(_px(boss), k + tick % 7, 7, 100))


# --- Urzha: Drum Chant ---

func living_drums() -> int:
	var n := 0
	for d in drums:
		if d.up:
			n += 1
	return n


func _urzha(f: FighterState) -> void:
	for e in sim.events:
		if e.type != "hit":
			continue
		for d in drums:
			if d.up and e.target == d.slot:
				d.hits += 1
				stacks = maxi(0, stacks - 1)
				runner.events.append({"type": "drum_hit", "camp": camp, "slot": d.slot, "hits": d.hits})
				if d.hits >= DRUM_HITS:
					d.up = false
					d.out_ticks = 0
					sim.hazard_hit(d.slot, 999999)
					runner.events.append({"type": "drum_broken", "camp": camp, "slot": d.slot, "left": living_drums(),
						"say": "A war drum splits. The chant falters."})
	for d in drums:
		if not d.up:
			d.out_ticks += 1
			if d.out_ticks >= DRUM_RAISE:
				runner.relight(camp, d.slot, &"war_drum", d.pos)
				d.up = true
				d.hits = 0
				runner.events.append({"type": "drum_raised", "camp": camp, "slot": d.slot})
	match slam:
		&"idle":
			beat -= 1
			if beat <= 0:
				beat = CHANT_EVERY
				if living_drums() > 0:
					stacks = mini(CHANT_MAX, stacks + maxi(1, living_drums() / 2))
					runner.events.append({"type": "chant_beat", "camp": camp, "stacks": stacks})
			if stacks > 0 and tick % 30 == 0:
				sim.apply_buff(f, _chant[clampi((stacks + 1) / 2 - 1, 0, 2)])
			if stacks >= CHANT_MAX and not _living_players().is_empty():
				slam = &"slam"
				slam_ticks = SLAM_TELEGRAPH
				f.clear_action()
				f.status = FighterState.Status.FREE
				f.dormant = true
				runner.events.append({"type": "chant_slam_start", "camp": camp,
					"say": "The chant peaks! Get to a drum!"})
		&"slam":
			slam_ticks -= 1
			f.dormant = true
			f.parry_immunity_ticks = 3
			if slam_ticks <= 0:
				for p in _living_players():
					if not _sheltered(_px(p)):
						_hurt(p, SLAM_PERCENT)
				slam = &"idle"
				stacks = 0
				slams_done += 1
				f.dormant = false
				f.parry_immunity_ticks = 0
				f.ai_cooldown = 60
				runner.events.append({"type": "chant_slam", "camp": camp, "pos": _px(boss)})


## Whether pixel `at` stands at a living drum (the slam does not reach it).
func _sheltered(at: Vector2i) -> bool:
	for d in drums:
		if d.up and _dist_sq(at, d.pos) <= SHELTER_PX * SHELTER_PX:
			return true
	return false


func sheltered(at: Vector2i) -> bool:
	return _sheltered(at)


# --- Gorrek: Blood Bond ---

func _dead(slot: int) -> bool:
	return sim.fighters[slot].status == FighterState.Status.KO


func _gorrek() -> void:
	if bond == &"done" or twin < 0:
		done = bond == &"done"
		return
	var a := _dead(boss)
	var b := _dead(twin)
	match bond:
		&"idle":
			if a and b:
				bond = &"done"
			elif a or b:
				fallen = boss if a else twin
				bond = &"bonded"
				bond_ticks = BOND_TICKS
				runner.events.append({"type": "bond_start", "camp": camp, "fallen": fallen,
					"say": "One brother falls. Kill the other within five seconds!"})
		&"bonded":
			var other := twin if fallen == boss else boss
			if _dead(other):
				bond = &"done"
				done = true
				runner.events.append({"type": "bond_cut", "camp": camp, "pos": _px(other),
					"say": "Both brothers are down."})
				return
			bond_ticks -= 1
			if bond_ticks % 30 == 0:
				sim.apply_buff(sim.fighters[other], _blood_bond)
			if bond_ticks <= 0:
				runner.revive(fallen, REVIVE_PERCENT)
				revivals += 1
				runner.events.append({"type": "bond_revive", "camp": camp, "fallen": fallen, "pos": _px(fallen),
					"say": "The fallen brother gets up again!"})
				fallen = -1
				bond = &"idle"


# --- Hakka: Escort Rage ---

func _hakka(f: FighterState) -> void:
	if tick % 10 != 0:
		return
	var now := 0
	var full := 0
	for s in escorts:
		var e := sim.fighters[s]
		full += e.max_health()
		now += e.health_milli / 1000 if e.status != FighterState.Status.KO else 0
	var lost_percent := 0 if full <= 0 else 100 - now * 100 / full
	var level := clampi(lost_percent * RAGE_MAX / 100, 0, RAGE_MAX)
	if level != rage:
		rage = level
		runner.events.append({"type": "rage", "camp": camp, "rage": rage})
	if rage > 0 and tick % 30 == 0:
		sim.apply_buff(f, _rage[rage - 1])


func checksum() -> int:
	var parts: Array[String] = [str(id), str(tick), str(banner), str(banner_post), str(cut), str(stacks), str(slam),
		str(bond), str(fallen), str(bond_ticks), str(revivals), str(rage)]
	for d in drums:
		parts.append("%d%d" % [d.hits, int(d.up)])
	return ("|".join(parts)).hash()
