class_name DragonkinBoss
extends FieldBoss
## The signature mechanic of one Cinder Spine field boss (docs/design/dragonkin-lands.md, section 3), run by
## WorldRunner once a tick while the boss's yard is awake. Like the Scrapmoor's, each boss is an ordinary Boss unit
## (data/units/dragonkin_*.tres, tools/gen_dragonkin_bosses.py); what no other boss does lives here:
##   skaldrake:   Shadow Drop. He rises out of sight and drops shadows on the party; each shadow grows, locks and
##                then crashes down. He lands on a telegraphed spot and is marked (hit harder) while he catches his breath.
##   emberquill:  Cinder Breath. Telegraphed cones of fire; every cone leaves fire on the ground that burns for
##                twenty-five seconds, so the yard fills up and the party must keep routing round it.
##   ossuun:      Egg Clutch. He lays eggs all fight; an egg that is not broken hatches into a wyrmling that feeds his
##                Barrier (his `ward_unit`) and bites.
##   vael:        Frostbound. Standing still builds Frost until you are rooted; moving too fast cracks the ice under
##                you. Walk, never stop, never sprint.
## Integer math, DungeonRng, no engine time. Numbers Proposed (the CONSTANTS below).

# Skaldrake
const GROUND_TICKS := 780
const GROUND_TICKS_ENRAGED := 540
const RISE_TICKS := 60
const AIR_TICKS := 480
const DROP_EVERY := 80
const SHADOW_TICKS := 80
## A shadow follows its prey until this many ticks are left, then locks.
const SHADOW_LOCK := 36
const SHADOW_RADIUS := 95
const SHADOW_PERCENT := 16
const SHADOW_SPEED := 5
const LAND_TICKS := 90
const CRASH_RADIUS := 210
const CRASH_PERCENT := 26
const EXPOSED_TICKS := 300
const EXPOSED_MARK_PERCENT := 40
const MAX_SHADOWS := 10
# Emberquill
const BREATH_EVERY := 320
const BREATH_EVERY_ENRAGED := 220
const BREATH_AIM := 72
const BREATH_LEN := 560
const BREATH_BASE := 50
## The cone's width grows by this many thousandths of the distance on each side.
const BREATH_FLARE := 340
const BREATH_PERCENT := 22
const FIRE_PATCHES := 5
const FIRE_RADIUS := 70
const FIRE_TICKS := 1500
const FIRE_EVERY := 30
const FIRE_PERCENT := 3
const MAX_FIRES := 16
# Ossuun
const START_EGGS := 4
const EGG_RING := 330
const HATCH_TICKS := 1500
const LAY_EVERY := 840
const MAX_EGGS := 6
const MAX_WYRMLINGS := 8
# Vael
const FROST_MAX := 300
const FROST_STILL := 2
const FROST_DECAY := 3
const FROST_AFTER := 90
const FROST_PERCENT := 12
const ROOT_EVERY := 30
const CRACK_MAX := 240
## Pixels a tick (|dx| + |dy|) above which a player is moving too fast for the ice: a walk is 4 to 6, a dodge far more.
const FAST_PX := 8
const CRACK_ADD := 6
const HOLE_TICKS := 300
const HOLE_RADIUS := 85
const HOLE_PERCENT := 5
const HOLE_EVERY := 30
const MAX_HOLES := 10

## Skaldrake: &"ground" | &"rise" | &"air" | &"land" | &"exposed"; the phase's timer is `timer` (FieldBoss).
## {pos, ticks, prey}: shadows on the ground; {pos, ticks}: his landing.
var shadows: Array[Dictionary] = []
var landing: Array[Dictionary] = []
var drops := 0
var _last_landing := Vector2i.ZERO
## Emberquill: the cone being aimed {dir, ticks} (view), the fire on the ground {pos, ticks}.
var cones: Array[Dictionary] = []
var fires_on: Array[Dictionary] = []
var breaths := 0
## Ossuun: {slot, pos, ticks}.
var eggs: Array[Dictionary] = []
var laid := 0
var _wyrmlings := 0
## Vael: per player Frost and Crack meters; the holes in the ice {pos, ticks}.
var frost := {}
var crack := {}
var holes: Array[Dictionary] = []
var _frozen := {}


func _init(run: WorldRunner, camp_index: int, boss_slot: int) -> void:
	super(run, camp_index, boss_slot)
	_rng = DungeonRng.new(run.map.seed_value * 307 + camp_index * 41 + 9)
	match id:
		&"skaldrake":
			phase = &"ground"
			timer = GROUND_TICKS
		&"emberquill":
			timer = BREATH_EVERY
		&"ossuun":
			timer = LAY_EVERY
			for k in START_EGGS:
				_lay_egg(k * 2 + 1, START_EGGS * 2, HATCH_TICKS - k * 120)


func step() -> void:
	tick += 1
	var f := _boss()
	if f.status == FighterState.Status.KO:
		if not done:
			runner.events.append({"type": "boss_music", "camp": camp, "music": [runner.map.region.music]})
		done = true
		return
	if tick == 1:
		# Every boss has its own music (WorldRegion.boss_music); the zone's dungeon track stands in until it is composed.
		runner.events.append({"type": "boss_music", "camp": camp, "music": [runner.map.region.boss_music.get(id, &"boss"), &"boss"]})
	match id:
		&"skaldrake":
			_skaldrake(f)
		&"emberquill":
			_emberquill(f)
		&"ossuun":
			_ossuun(f)
		&"vael":
			_vael(f)


func _percent(f: FighterState) -> int:
	return f.health_milli * 100 / maxi(1, f.max_health() * 1000)


# --- Skaldrake: Shadow Drop ---

## True while he is out of reach in the sky (the view hides his body and draws his shadow).
func airborne() -> bool:
	return id == &"skaldrake" and (phase == &"rise" or phase == &"air" or phase == &"land")


func _skaldrake(f: FighterState) -> void:
	_shadows()
	timer -= 1
	match phase:
		&"ground":
			f.dormant = false
			if timer <= 0 and not _living_players().is_empty():
				phase = &"rise"
				timer = RISE_TICKS
				_sky(f)
				runner.events.append({"type": "drake_rise", "camp": camp, "pos": _px(boss), "say": "Skaldrake climbs out of sight. Watch the ground."})
		&"rise":
			_sky(f)
			if timer <= 0:
				phase = &"air"
				timer = AIR_TICKS
				drops = 0
		&"air":
			_sky(f)
			if (AIR_TICKS - timer) % DROP_EVERY == 10:
				_drop_shadows()
			if timer <= 0:
				_pick_landing(f)
		&"land":
			_sky(f)
			if landing.is_empty():
				_crash(f)
		&"exposed":
			if timer <= 0:
				phase = &"ground"
				timer = GROUND_TICKS_ENRAGED if _percent(f) < 40 else GROUND_TICKS


## He is up in the sky: nothing touches him and he does nothing.
func _sky(f: FighterState) -> void:
	f.clear_action()
	f.status = FighterState.Status.FREE
	f.boss_queue.clear()
	f.dormant = true
	f.parry_immunity_ticks = 3


func _drop_shadows() -> void:
	var enraged := _percent(_boss()) < 40
	for p in _living_players():
		if shadows.size() >= MAX_SHADOWS:
			break
		shadows.append({"pos": _px(p), "ticks": SHADOW_TICKS, "prey": p})
		if enraged and shadows.size() < MAX_SHADOWS:
			shadows.append({"pos": _ring(_px(p), drops, 6, 140), "ticks": SHADOW_TICKS + 20, "prey": p})
	drops += 1
	runner.events.append({"type": "shadows", "camp": camp})


func _shadows() -> void:
	for i in range(shadows.size() - 1, -1, -1):
		var s: Dictionary = shadows[i]
		s.ticks -= 1
		if s.ticks > SHADOW_LOCK and s.prey >= 0 and sim.fighters[s.prey].status != FighterState.Status.KO:
			s.pos = _toward(s.pos, _px(s.prey), SHADOW_SPEED)
		if s.ticks <= 0:
			for p in _living_players():
				if _dist_sq(_px(p), s.pos) <= SHADOW_RADIUS * SHADOW_RADIUS:
					_hurt(p, SHADOW_PERCENT)
			runner.events.append({"type": "shadow_land", "camp": camp, "pos": s.pos})
			shadows.remove_at(i)
	for i in range(landing.size() - 1, -1, -1):
		landing[i].ticks -= 1
		if landing[i].ticks <= 0:
			landing.remove_at(i)


func _pick_landing(f: FighterState) -> void:
	var near := _nearest_player()
	var at := _px(boss) if near < 0 else _px(near)
	if _dist_sq(at, center) > (radius - 120) * (radius - 120):
		at = _toward(center, at, radius - 120)
	landing.append({"pos": at, "ticks": LAND_TICKS})
	_last_landing = at
	phase = &"land"
	timer = LAND_TICKS
	runner.events.append({"type": "drake_dive", "camp": camp, "pos": at})


func _crash(f: FighterState) -> void:
	# He comes down where the landing was marked.
	f.pos = _last_landing * PX
	for p in _living_players():
		if _dist_sq(_px(p), _last_landing) <= CRASH_RADIUS * CRASH_RADIUS:
			_hurt(p, CRASH_PERCENT)
	phase = &"exposed"
	timer = EXPOSED_TICKS
	f.dormant = false
	f.parry_immunity_ticks = 0
	f.ai_cooldown = 60
	sim.mark(f, EXPOSED_MARK_PERCENT, EXPOSED_TICKS)
	runner.events.append({"type": "drake_crash", "camp": camp, "pos": _last_landing, "say": "Skaldrake crashes down! Hit him while he catches his breath."})
	shadows.clear()


# --- Emberquill: Cinder Breath ---

func _emberquill(f: FighterState) -> void:
	_fires()
	var enraged := _percent(f) < 50
	if cones.is_empty():
		timer -= 1
		if timer <= 0 and not _living_players().is_empty() and not f.dormant:
			_aim_breath(f, enraged)
		return
	for i in range(cones.size() - 1, -1, -1):
		cones[i].ticks -= 1
	if cones[0].ticks <= 0:
		_breathe(f)
		timer = BREATH_EVERY_ENRAGED if enraged else BREATH_EVERY


func _aim_breath(f: FighterState, enraged: bool) -> void:
	var near := _nearest_player()
	if near < 0:
		return
	var d := _line_to(_px(boss), _px(near))
	f.clear_action()
	f.status = FighterState.Status.FREE
	f.boss_queue.clear()
	f.ai_cooldown = BREATH_AIM + 60
	f.facing = Facing.from_offset(d.x, d.y)
	cones.append({"dir": d, "ticks": BREATH_AIM})
	if enraged:
		# A second cone, turned a good way to one side.
		cones.append({"dir": _turn(d, 1), "ticks": BREATH_AIM})
	runner.events.append({"type": "breath_aim", "camp": camp, "pos": _px(boss), "dir": d, "say": "Emberquill draws breath: get out of the cone."})


## `d` (thousandths) turned about 35 degrees to the left (k = 1) or right (k = -1).
func _turn(d: Vector2i, k: int) -> Vector2i:
	# cos 35 = 0.819, sin 35 = 0.574
	return Vector2i((d.x * 819 - k * d.y * 574) / 1000, (d.y * 819 + k * d.x * 574) / 1000)


func _breathe(f: FighterState) -> void:
	breaths += 1
	var from := _px(boss)
	for cone in cones:
		for p in _living_players():
			if in_cone(from, cone.dir, _px(p)):
				_hurt(p, BREATH_PERCENT)
		for j in FIRE_PATCHES:
			var dist := 110 + j * 100
			var at := from + Vector2i(cone.dir.x * dist / 1000, cone.dir.y * dist / 1000)
			if _dist_sq(at, center) <= (radius + 80) * (radius + 80):
				if fires_on.size() >= MAX_FIRES:
					fires_on.remove_at(0)
				fires_on.append({"pos": at, "ticks": FIRE_TICKS})
	runner.events.append({"type": "breath", "camp": camp, "pos": from, "dir": cones[0].dir})
	cones.clear()


## Whether pixel `at` lies in the cone breathed from `from` along `dir` (thousandths).
static func in_cone(from: Vector2i, dir: Vector2i, at: Vector2i) -> bool:
	var d := at - from
	var along := (d.x * dir.x + d.y * dir.y) / 1000
	if along <= 0 or along > BREATH_LEN:
		return false
	var across := absi(d.x * dir.y - d.y * dir.x) / 1000
	return across <= BREATH_BASE + along * BREATH_FLARE / 1000


func _fires() -> void:
	for i in range(fires_on.size() - 1, -1, -1):
		fires_on[i].ticks -= 1
		if fires_on[i].ticks <= 0:
			fires_on.remove_at(i)
	if tick % FIRE_EVERY != 0:
		return
	for p in _living_players():
		for fire in fires_on:
			if _dist_sq(_px(p), fire.pos) <= FIRE_RADIUS * FIRE_RADIUS:
				_hurt(p, FIRE_PERCENT)
				break


# --- Ossuun: Egg Clutch ---

func _lay_egg(k: int, n: int, ticks: int) -> void:
	var at := _ring(center, k, n, EGG_RING)
	var slot := runner.add_minion(camp, &"dragon_egg", at)
	eggs.append({"slot": slot, "pos": at, "ticks": ticks})
	laid += 1


func _ossuun(f: FighterState) -> void:
	_summon_wyrmlings()
	timer -= 1
	if timer <= 0:
		timer = LAY_EVERY
		if eggs.size() < MAX_EGGS and not f.dormant:
			_lay_egg((laid * 3 + 1) % 9, 9, HATCH_TICKS)
			runner.events.append({"type": "egg_laid", "camp": camp})
	for i in range(eggs.size() - 1, -1, -1):
		var egg: Dictionary = eggs[i]
		var ef := sim.fighters[egg.slot]
		if ef.status == FighterState.Status.KO:
			runner.events.append({"type": "egg_broken", "camp": camp, "pos": egg.pos})
			eggs.remove_at(i)
			continue
		egg.ticks -= 1
		if egg.ticks <= 0:
			runner._counted[egg.slot] = true
			sim.hazard_hit(egg.slot, 999999)
			if _alive_minions(&"wyrmling") < MAX_WYRMLINGS:
				runner.add_minion(camp, &"wyrmling", egg.pos)
			runner.events.append({"type": "egg_hatch", "camp": camp, "pos": egg.pos, "say": "An egg hatches! Break the eggs early."})
			eggs.remove_at(i)


## Wyrmlings the boss called (the sim's `summon` event) come in beside him.
func _summon_wyrmlings() -> void:
	for e in sim.events:
		if e.type != "summon" or e.fighter != boss:
			continue
		for k in int(e.count):
			if _alive_minions(&"wyrmling") >= MAX_WYRMLINGS:
				break
			runner.add_minion(camp, &"wyrmling", _ring(_px(boss), k + tick % 7, 7, 100))


# --- Vael: Frostbound ---

func _vael(f: FighterState) -> void:
	_track_still()
	_holes()
	for p in runner.players:
		if sim.fighters[p].status == FighterState.Status.KO:
			frost[p] = 0
			crack[p] = 0
			continue
		var at := _px(p)
		var step_px: int = absi(at.x - _last_at(p).x) + absi(at.y - _last_at(p).y)
		_last_pos[p] = at
		var cold := int(frost.get(p, 0))
		if int(_still.get(p, 0)) >= 20:
			cold += FROST_STILL
		else:
			cold = maxi(0, cold - FROST_DECAY)
		var cracked := int(crack.get(p, 0))
		if step_px > FAST_PX:
			cracked += CRACK_ADD
		else:
			cracked = maxi(0, cracked - 1)
		if cold >= FROST_MAX:
			cold = FROST_AFTER
			_hurt(p, FROST_PERCENT)
			sim.apply_status(sim.fighters[p], _rooted)
			runner.events.append({"type": "frozen", "camp": camp, "fighter": p, "say": "Frozen! Keep walking: stand still and the cold takes you."})
		if cracked >= CRACK_MAX:
			cracked = 0
			if holes.size() >= MAX_HOLES:
				holes.remove_at(0)
			holes.append({"pos": at, "ticks": HOLE_TICKS})
			runner.events.append({"type": "ice_crack", "camp": camp, "pos": at, "fighter": p, "say": "The ice cracks under you! Not so fast."})
		frost[p] = cold
		crack[p] = cracked


var _last_pos := {}


func _last_at(p: int) -> Vector2i:
	return _last_pos.get(p, _px(p))


func _holes() -> void:
	for i in range(holes.size() - 1, -1, -1):
		holes[i].ticks -= 1
		if holes[i].ticks <= 0:
			holes.remove_at(i)
	if tick % HOLE_EVERY != 0:
		return
	for p in _living_players():
		for h in holes:
			if _dist_sq(_px(p), h.pos) <= HOLE_RADIUS * HOLE_RADIUS:
				_hurt(p, HOLE_PERCENT)
				sim.apply_status(sim.fighters[p], _slowed)
				break


func checksum() -> int:
	var parts: Array[String] = [str(id), str(phase), str(timer), str(tick), str(shadows.size()), str(landing.size()),
		str(fires_on.size()), str(cones.size()), str(eggs.size()), str(laid), str(holes.size()), str(drops), str(breaths)]
	for k in frost:
		parts.append("%d:%d:%d" % [k, int(frost[k]), int(crack.get(k, 0))])
	return ("|".join(parts)).hash()
