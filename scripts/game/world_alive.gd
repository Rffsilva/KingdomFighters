class_name WorldAlive
extends RefCounted
## The Open World's life (docs/design/goblin-lands.md, section 2): frogs that hop away,
## dragonflies, crows that scatter, rats and pigs, goblin civilians who go about their camp's work and hide in
## their tents when a player comes near, camp idles over the sleeping soldiers, barks when a camp wakes, fireflies,
## rain in some seeds and a slow dusk. Everything is the VIEW's: drawn from the map's seed and the frame count,
## never sim state, no collision, no targeting, nothing rolled back, so it costs the rollback nothing and cannot
## desync. A cap keeps the web build fast (`cap` things near the player, fewer with Reduced effects).

## Things updated and drawn at once.
const CAP := 60
const CAP_REDUCED := 24
## Things further than this from the player sleep (pixels).
const ACTIVE_PX := 1500
## A civilian runs for its tent when a player comes this close, and comes out once they are this far for a while.
const FLEE_PX := 500
const BACK_PX := 750
const BACK_TICKS := 150
const BARKS: Array[String] = ["Yoink!", "Shinies!", "Oi! Oi!", "Get 'em!", "Not the stew!", "Intruder!", "Mine!"]
const CROWS_MAX := 8
## A camp's musician (2026-11-11): one of the folk of a cook's, ossuary's, stew pit's, warband's or
## hatchery's camp sits practising the land's tune on the land's own instrument (the family's call as
## that land bends it: SoundScore.camp_tune). It is heard from MUSIC_PX away, louder the nearer, and
## stops dead when the musician sees you and runs (FLEE_PX); it starts again once they dare come back.
const MUSICIAN: StringName = &"play"
const MUSIC_PX := 1400.0
const MUSIC_GAIN := 1.8

var map: WorldMap
var reduced := false
var things: Array[Dictionary] = []
## The player's position (pixels) and the frame, set by `update`.
var player := Vector2.ZERO
var frame := 0
## Speech bubbles and startled marks: {pos, text, ttl}.
var bubbles: Array[Dictionary] = []
## The slots drawn this frame: indexes into `things`, nearest first.
var _active: Array[int] = []
var _slot_props: Array[Dictionary] = []
var _rng: DungeonRng
## The hour (0 dawn .. 1 night) the outing starts at; it drifts a little.
var dusk_base := 0.4
var rainy := false
## The night: the hour rises by this much a frame (about 15 minutes from dusk to night), the dark starts at
## NIGHT_FROM and is at most NIGHT_MAX of a near black blue.
const NIGHT_PER_FRAME := 0.0000125
const NIGHT_FROM := 0.55
const NIGHT_MAX := 0.42
## The scene light's ambient color by the hour (SceneLight): day, dusk (at NIGHT_FROM), full night,
## and a god's arena, which has no night.
const LIGHT_DAY := Color(0.93, 0.91, 0.87)
const LIGHT_DUSK := Color(0.86, 0.74, 0.68)
const LIGHT_NIGHT := Color(0.46, 0.52, 0.74)
const LIGHT_ARENA := Color(0.8, 0.79, 0.84)
## A god's arena with a light of its own (by region id): the Great Midden is a pit at dusk, lit by its lanterns.
const LIGHT_ARENAS := {
	&"hoard_arena": Color(0.6, 0.55, 0.58),
	&"hollow_arena": Color(0.56, 0.6, 0.72),
	&"ember_arena": Color(0.68, 0.52, 0.5),
	&"warcamp_arena": Color(0.7, 0.62, 0.58),
	&"ulgrim_arena": Color(0.52, 0.62, 0.64),
}
const LIGHT_DAY_UNTIL := 0.3
## True when a SceneLight shows the night (the dark veil is then not drawn).
var lit := false


func _init(world: WorldMap, reduced_effects := false) -> void:
	map = world
	reduced = reduced_effects
	_rng = DungeonRng.new(world.seed_value * 7 + 3)
	dusk_base = 0.25 + 0.5 * float(_rng.range_int(0, 100)) / 100.0
	rainy = _rng.range_int(0, 3) == 0
	_make_things()


func cap() -> int:
	return CAP_REDUCED if reduced else CAP


# --- Making the world's life from the seed ---

func _spot_on(kinds: Array, tries := 60) -> Vector2:
	for i in tries:
		var p := Vector2i(_rng.range_int(-map.half_px + 150, map.half_px - 150), _rng.range_int(-map.half_px + 150, map.half_px - 150))
		if map.ground_at(p) in kinds and not _blocked(p):
			return Vector2(p)
	return Vector2.INF


func _blocked(p: Vector2i) -> bool:
	for o in map.obstacles:
		if o.rect.grow(30).has_point(p):
			return true
	for q in map.places():
		if absi(q.x - p.x) < 260 and absi(q.y - p.y) < 260:
			return true
	return false


func _add(kind: StringName, pos: Vector2, extra := {}) -> void:
	var t := {"kind": kind, "home": pos, "pos": pos, "state": &"idle", "t": 0, "seed": _rng.next_int() & 0xFFFF,
		"hide": Vector2.INF, "away": 0, "face": 1.0}
	t.merge(extra, true)
	things.append(t)


func _make_things() -> void:
	# The other regions have their own life (the Cinder Spine's: embers, ash and wings passing over, `_weather`).
	if map.region.theme == &"crypt":
		_make_critters()
	if map.region.civilians:
		_make_civilians()
	_make_folk()


func _make_critters() -> void:
	for i in 36:
		var p := _spot_on([&"water", &"reeds", &"mud"])
		if p.is_finite():
			_add(&"frog", p)
	for i in 22:
		var p := _spot_on([&"water", &"reeds"])
		if p.is_finite():
			_add(&"fly", p)
	for o in map.obstacles:
		if o.kind in [&"wagon", &"crates"] and things.filter(func(t): return t.kind == &"crow").size() < CROWS_MAX:
			_add(&"crow", Vector2(o.rect.get_center().x, o.rect.position.y + 6))
	for i in 10:
		var p := _spot_on([&"midden", &"mud", &"rocks"])
		if p.is_finite():
			_add(&"rat", p)
	for i in 3:
		var p := _spot_on([&"moss"])
		if p.is_finite():
			_add(&"chicken", p)


## The folk of a region that has civilians (`WorldRegion.civilians`): the region's own race (`civilian_figure`),
## at work in each camp by its purpose and at the outpost's edge.
func _make_civilians() -> void:
	# The Ember Marches' imps (the goblin figure in the zone's red palette) keep no pigs.
	var ember := map.region.theme == &"ember_forge"
	for camp in map.camps:
		var tent := _tent_of(camp.id)
		var center: Vector2i = camp.center
		match camp.purpose:
			&"cook":
				_add(&"goblin", Vector2(center) + Vector2(60, 20), {"job": &"stir", "hide": tent})
				_add(&"goblin", Vector2(center) + Vector2(-100, -20), {"job": MUSICIAN, "hide": tent})
			&"gambling":
				for k in 3:
					_add(&"goblin", Vector2(center) + Vector2(-50 + k * 50.0, 50), {"job": &"dice", "hide": tent})
			&"smithy":
				_add(&"goblin", Vector2(center) + Vector2(-40, 20), {"job": &"hammer", "hide": tent})
			&"bomb_shed":
				_add(&"goblin", Vector2(center) + Vector2(70, 40), {"job": &"fuse", "hide": tent})
			&"pig_pen":
				for k in (0 if ember else 3):
					_add(&"pig", Vector2(center) + Vector2(-60 + k * 55.0, -10 + (k % 2) * 40.0), {"pen": Vector2(center)})
				_add(&"goblin", Vector2(center) + Vector2(100, 40), {"job": &"sit", "hide": tent})
			# The skeletons' camps (the Barrowfields): bones sorted, vigils kept, gallows built, graves dug.
			&"ossuary":
				_add(&"goblin", Vector2(center) + Vector2(60, 20), {"job": MUSICIAN, "hide": tent})
				_add(&"goblin", Vector2(center) + Vector2(-90, 30), {"job": &"dig", "hide": tent})
			&"vigil", &"reliquary":
				for k in 2:
					_add(&"goblin", Vector2(center) + Vector2(-40 + k * 80.0, 40), {"job": &"pray", "hide": tent})
			&"gallows":
				_add(&"goblin", Vector2(center) + Vector2(-50, 30), {"job": &"hammer", "hide": tent})
			&"charnel":
				for k in 2:
					_add(&"goblin", Vector2(center) + Vector2(-60 + k * 110.0, 30), {"job": &"dig", "hide": tent})
			# The trolls' camps (the Deepmoss): a stew stirred, a toll counted, stone cut, moss tended, bones gnawed.
			&"stew_pit":
				_add(&"goblin", Vector2(center) + Vector2(60, 20), {"job": &"stir", "hide": tent})
				_add(&"goblin", Vector2(center) + Vector2(-100, -20), {"job": MUSICIAN, "hide": tent})
			&"toll_bridge":
				for k in 2:
					_add(&"goblin", Vector2(center) + Vector2(-40 + k * 80.0, 50), {"job": &"dice", "hide": tent})
			&"quarry":
				for k in 2:
					_add(&"goblin", Vector2(center) + Vector2(-60 + k * 110.0, 30), {"job": &"hammer", "hide": tent})
			&"moss_farm":
				_add(&"goblin", Vector2(center) + Vector2(-60, 30), {"job": &"dig", "hide": tent})
				_add(&"goblin", Vector2(center) + Vector2(70, 40), {"job": &"sit", "hide": tent})
			&"bone_den":
				_add(&"goblin", Vector2(center) + Vector2(-50, 30), {"job": &"sit", "hide": tent})
			# The orcs' camps (the Bloodfields): fires tended, bets laid in the pit, iron beaten, drums kept, wolves watched.
			&"warband":
				_add(&"goblin", Vector2(center) + Vector2(60, 20), {"job": &"stir", "hide": tent})
				_add(&"goblin", Vector2(center) + Vector2(-100, -20), {"job": MUSICIAN, "hide": tent})
			&"blood_pit":
				for k in 2:
					_add(&"goblin", Vector2(center) + Vector2(-40 + k * 80.0, 50), {"job": &"dice", "hide": tent})
			&"war_forge":
				_add(&"goblin", Vector2(center) + Vector2(-40, 20), {"job": &"hammer", "hide": tent})
				_add(&"goblin", Vector2(center) + Vector2(70, 30), {"job": &"fuse", "hide": tent})
			&"drum_hall":
				_add(&"goblin", Vector2(center) + Vector2(70, 30), {"job": &"drum", "hide": tent})
			&"wolf_pen":
				_add(&"goblin", Vector2(center) + Vector2(100, 40), {"job": &"sit", "hide": tent})
			# The dragonkin's camps (the Cinder Spine): a clutch tended, scales hammered, a hoard counted, a sun prayed to, a cave kept.
			&"hatchery":
				_add(&"goblin", Vector2(center) + Vector2(-50, 30), {"job": MUSICIAN, "hide": tent})
			&"frost_cave":
				_add(&"goblin", Vector2(center) + Vector2(-50, 30), {"job": &"sit", "hide": tent})
			&"scale_forge":
				_add(&"goblin", Vector2(center) + Vector2(-40, 20), {"job": &"hammer", "hide": tent})
			&"hoard_cairn":
				for k in 2:
					_add(&"goblin", Vector2(center) + Vector2(-40 + k * 80.0, 50), {"job": &"dice", "hide": tent})
			&"sun_shrine":
				for k in 2:
					_add(&"goblin", Vector2(center) + Vector2(-40 + k * 80.0, 40), {"job": &"pray", "hide": tent})
	# The outpost's edge: children chasing a hoop, a washer at a tub, a drummer.
	var o := Vector2(map.outpost)
	_add(&"goblin", o + Vector2(-250, 120), {"job": &"hoop", "hide": o + Vector2(-300, 60), "kid": true})
	_add(&"goblin", o + Vector2(-230, 140), {"job": &"hoop", "hide": o + Vector2(-300, 60), "kid": true, "lag": 40})
	_add(&"goblin", o + Vector2(260, 100), {"job": &"wash", "hide": o + Vector2(320, 40)})
	_add(&"goblin", o + Vector2(200, -200), {"job": &"drum", "hide": o + Vector2(260, -240)})


## The Kingdom's folk who keep every land's outpost with the Quartermaster (to-do sweep 2026-11-12, "Civilians"):
## a farrier at his anvil, a healer at a cot and a farmer at a hay bale. Humans on the player's side: they never
## flee, they glance at the player now and then (`NpcMotion`) and play their tool's move in their act window.
## Spots are offsets from the outpost's center, inside its ring of carts (`FOLK`).
const FOLK := [
	[&"folk_farrier", Vector2(-200, 110), &"anvil"],
	[&"folk_healer", Vector2(-20, 165), &"cot"],
	[&"folk_farmer", Vector2(250, 160), &"hay"],
]


func _make_folk() -> void:
	var o := Vector2(map.outpost)
	for f in FOLK:
		_add(&"folk", o + f[1], {"who": f[0], "prop": f[2]})


func _tent_of(camp_id: int) -> Vector2:
	for d in map.decor:
		if d.camp == camp_id and d.kind == &"tent":
			return Vector2(d.pos)
	return Vector2(map.camps[camp_id].center)


## How loud the nearest musician still playing is heard at the player (0 none, 1 full): SoundPlayer.tune.
func music_heard() -> float:
	var best := 0.0
	for t in things:
		if t.kind == &"goblin" and t.get("job", &"") == MUSICIAN and t.state == &"idle":
			best = maxf(best, SoundScore.heard(t.pos.distance_to(player), MUSIC_PX))
	return minf(best * MUSIC_GAIN, 1.0)


# --- Each frame ---

## Moves the life: the player stands at `player_px`, `tick` is the sim's frame.
func update(player_px: Vector2, tick: int) -> void:
	player = player_px
	frame = tick
	# Everything within reach of the player, nearest first, up to the cap.
	var near: Array = []
	for i in things.size():
		var d: float = things[i].pos.distance_to(player)
		if d < ACTIVE_PX:
			near.append([d, i])
	near.sort_custom(func(a, b): return a[0] < b[0])
	_active.clear()
	for k in mini(near.size(), cap()):
		_active.append(near[k][1])
	for i in _active:
		_step(things[i])
	var k := 0
	while k < bubbles.size():
		bubbles[k].ttl -= 1
		if bubbles[k].ttl <= 0:
			bubbles.remove_at(k)
		else:
			k += 1
	for j in _slot_props.size():
		var prop := _slot_props[j]
		prop.y = things[_active[j]].pos.y * CombatSim.UNITS_PER_PX if j < _active.size() else -(1 << 30)


func _step(t: Dictionary) -> void:
	var d: float = t.pos.distance_to(player)
	var kind: StringName = t.kind
	t.t += 1
	match kind:
		&"frog":
			if t.state == &"idle" and d < 220.0:
				var away: Vector2 = (t.pos - player).normalized()
				t.target = t.pos + away * 150.0
				t.state = &"hop"
				t.t = 0
				t.from = t.pos
			elif t.state == &"hop":
				t.pos = t.from.lerp(t.target, minf(t.t / 24.0, 1.0))
				if t.t >= 24:
					t.state = &"idle"
					t.home = t.pos
			elif t.t % 240 == t.seed % 240 and d < 600.0:
				t.state = &"croak"
				t.t = 0
			elif t.state == &"croak" and t.t > 20:
				t.state = &"idle"
		&"fly":
			var a: float = frame * 0.03 + t.seed
			t.pos = t.home + Vector2(cos(a) * 60.0, sin(a * 2.0) * 30.0)
		&"crow":
			if t.state == &"idle" and d < 320.0:
				t.state = &"fly"
				t.t = 0
				t.face = 1.0 if t.pos.x > player.x else -1.0
			elif t.state == &"fly":
				t.pos.x += t.face * 5.0
				t.pos.y -= 1.2
				if t.t > 120:
					t.state = &"away"
					t.t = 0
			elif t.state == &"away" and t.t > 700:
				t.pos = t.home
				t.state = &"idle"
		&"rat":
			if t.state == &"idle" and (d < 240.0 or t.t % 300 == t.seed % 300):
				var dir: Vector2 = Vector2(cos(t.seed), sin(t.seed)).normalized() if d >= 240.0 else (t.pos - player).normalized()
				t.target = t.pos + dir * 110.0
				t.from = t.pos
				t.state = &"dart"
				t.t = 0
			elif t.state == &"dart":
				t.pos = t.from.lerp(t.target, minf(t.t / 20.0, 1.0))
				if t.t >= 20:
					t.state = &"idle"
					t.t = 0
		&"pig":
			var a: float = frame * 0.01 + t.seed
			t.pos = t.home + Vector2(sin(a) * 40.0, cos(a * 1.3) * 22.0)
			t.face = 1.0 if cos(a) > 0.0 else -1.0
		&"chicken":
			if t.t % 200 == t.seed % 200:
				t.target = t.home + Vector2(_rng.range_int(-60, 60), _rng.range_int(-30, 30))
			if t.has("target"):
				t.pos = t.pos.lerp(t.target, 0.02)
		&"goblin":
			_step_goblin(t, d)


func _step_goblin(t: Dictionary, d: float) -> void:
	match t.state:
		&"idle":
			if t.job == &"hoop":
				var a: float = (frame - int(t.get("lag", 0))) * 0.03
				t.pos = t.home + Vector2(cos(a) * 90.0, sin(a) * 40.0)
				t.face = 1.0 if -sin(a) > 0.0 else -1.0
			if d < FLEE_PX and t.hide.is_finite():
				t.state = &"flee"
				t.t = 0
				bubbles.append({"pos": t.pos + Vector2(0, -56), "text": map.region.civilian_cry, "ttl": 50})
		&"flee":
			var to: Vector2 = t.hide - t.pos
			if to.length() < 12.0:
				t.state = &"hidden"
				t.away = 0
			else:
				t.pos += to.normalized() * 4.5
				t.face = 1.0 if to.x > 0.0 else -1.0
		&"hidden":
			t.away = t.away + 1 if d > BACK_PX else 0
			if t.away > BACK_TICKS:
				t.state = &"back"
		&"back":
			var to: Vector2 = t.home - t.pos
			if to.length() < 8.0:
				t.state = &"idle"
			else:
				t.pos += to.normalized() * 2.0


## A camp woke: one of its soldiers barks, and a "!" jumps over each sleeper.
func camp_woke(camp: int, soldiers: Array[Vector2]) -> void:
	for s in soldiers:
		bubbles.append({"pos": s + Vector2(0, -70), "text": "!", "ttl": 40})
	if not soldiers.is_empty():
		bubbles.append({"pos": soldiers[0] + Vector2(0, -92), "text": BARKS[(camp * 3 + frame) % BARKS.size()], "ttl": 110})


# --- Drawing ---

## One prop per slot, kept in depth order by `update`: the things walk among the fighters.
func props(painter: RefCounted) -> Array[Dictionary]:
	_slot_props.clear()
	var out: Array[Dictionary] = []
	for j in cap():
		var slot := j
		var prop := {"y": -(1 << 30), "draw": func(canvas): _draw_slot(canvas, painter, slot)}
		_slot_props.append(prop)
		out.append(prop)
	return out


func _draw_slot(canvas: CanvasItem, p: RefCounted, slot: int) -> void:
	if slot >= _active.size():
		return
	var t := things[_active[slot]]
	var s: Vector2 = p.at(t.pos)
	if not p._vis(s, 80.0):
		return
	match t.kind:
		&"frog":
			var lift := sin(minf(t.t / 24.0, 1.0) * PI) * 22.0 if t.state == &"hop" else 0.0
			var body: Color = p.c(&"goblin").lightened(0.1)
			p._ellipse(canvas, s + Vector2(0, -6 - lift), 7.0, 5.0 + (1.5 if t.state == &"croak" else 0.0), body)
			canvas.draw_circle(s + Vector2(-3, -11 - lift), 2.0, p.c(&"bone"))
			canvas.draw_circle(s + Vector2(3, -11 - lift), 2.0, p.c(&"bone"))
		&"fly":
			var flap := sin(frame * 0.9 + t.seed) * 3.0
			canvas.draw_line(s + Vector2(-5, -30), s + Vector2(5, -30), p.c(&"ink"), 2.0)
			canvas.draw_line(s + Vector2(0, -30), s + Vector2(-4, -34 + flap), Color(p.c(&"bone"), 0.7), 2.0)
			canvas.draw_line(s + Vector2(0, -30), s + Vector2(4, -34 - flap), Color(p.c(&"bone"), 0.7), 2.0)
		&"crow":
			var lift: float = 24.0 + (t.t * 0.5 if t.state == &"fly" else 0.0)
			var y: float = -34.0 if t.state == &"idle" else -lift
			p._ellipse(canvas, s + Vector2(0, y), 8.0, 6.0, p.c(&"ink"))
			if t.state == &"fly" or t.state == &"away":
				var w := sin(frame * 0.5) * 8.0
				p._poly(canvas, [s + Vector2(-3, y), s + Vector2(-16, y - 6 - w), s + Vector2(-2, y - 3)], p.c(&"ink"), false)
				p._poly(canvas, [s + Vector2(3, y), s + Vector2(16, y - 6 + w), s + Vector2(2, y - 3)], p.c(&"ink"), false)
			else:
				p._poly(canvas, [s + Vector2(6, y), s + Vector2(12, y + 1), s + Vector2(6, y + 2)], p.c(&"fire"), false)
		&"rat":
			p._ellipse(canvas, s + Vector2(0, -4), 7.0, 3.5, p.c(&"hide_dark"))
			canvas.draw_line(s + Vector2(-7, -4), s + Vector2(-14, -2 + sin(frame * 0.4) * 2.0), p.c(&"hide_dark"), 1.5)
		&"chicken":
			p._ellipse(canvas, s + Vector2(0, -9), 8.0, 7.0, p.c(&"bone"))
			p._poly(canvas, [s + Vector2(7, -12), s + Vector2(13, -10), s + Vector2(7, -9)], p.c(&"fire"), false)
		&"pig":
			var f: float = t.face
			p._shadow(canvas, s, 22.0)
			p._ellipse(canvas, s + Vector2(0, -14), 20.0, 13.0, Color(0.85, 0.6, 0.55))
			p._ellipse(canvas, s + Vector2(f * 18.0, -16), 8.0, 7.0, Color(0.88, 0.64, 0.6))
			canvas.draw_circle(s + Vector2(f * 24.0, -15), 2.0, p.c(&"ink"))
			canvas.draw_line(s + Vector2(-f * 20.0, -16), s + Vector2(-f * 26.0, -20), Color(0.8, 0.5, 0.5), 2.0)
		&"goblin":
			_draw_goblin(canvas, p, t, s)
		&"folk":
			_draw_folk(canvas, p, t, s)


## One of the outpost's folk (`FOLK`) and the thing it works at: the prop stands on the side away from the camera's
## right, the figure looks about, glances at the player and works its act (`NpcMotion` rows of the same id).
func _draw_folk(canvas: CanvasItem, p: RefCounted, t: Dictionary, s: Vector2) -> void:
	var who: StringName = t.who
	var me: Vector2 = p.at(player)
	var toward := NpcMotion.idle_facing(who, frame)
	if NpcMotion.glancing(who, frame, s.distance_to(me)):
		toward = NpcMotion.facing_index(s, me)
	var act := NpcMotion.act_repeating(who, frame)
	var behind: bool = t.prop == &"hay"
	if behind:
		_draw_folk_prop(canvas, p, t.prop, s)
	p._shadow(canvas, s, 16.0)
	p.figures.draw(canvas, who, s, toward, act, frame)
	if not behind:
		_draw_folk_prop(canvas, p, t.prop, s)


func _draw_folk_prop(canvas: CanvasItem, p: RefCounted, prop: StringName, s: Vector2) -> void:
	match prop:
		&"anvil":
			var a := s + Vector2(30, 10)
			p._shadow(canvas, a, 18.0)
			p._box(canvas, a, 16.0, 10.0, 12.0, p.c(&"wood_dark"), p.c(&"wood"))
			p._box(canvas, a + Vector2(0, -12), 26.0, 10.0, 8.0, p.c(&"iron"), p.c(&"iron").lightened(0.25))
		&"cot":
			var a := s + Vector2(-44, 14)
			p._shadow(canvas, a, 30.0)
			p._box(canvas, a, 54.0, 20.0, 10.0, p.c(&"wood_dark"), p.c(&"bone"))
			p._ellipse(canvas, a + Vector2(-18, -14), 7.0, 5.0, p.c(&"bone").lightened(0.2))
		&"hay":
			var a := s + Vector2(36, -6)
			p._shadow(canvas, a, 26.0)
			p._box(canvas, a, 34.0, 20.0, 18.0, p.c(&"gold").darkened(0.35), p.c(&"gold").darkened(0.15))


func _draw_goblin(canvas: CanvasItem, p: RefCounted, t: Dictionary, s: Vector2) -> void:
	if t.state == &"hidden":
		return
	var f: float = t.face
	var scale := 0.7 if t.get("kid", false) else 1.0
	var run: bool = t.state in [&"flee", &"back"] or t.job == &"hoop"
	var bob := absf(sin(frame * (0.5 if run else 0.07) + t.seed)) * (4.0 if run else 1.0)
	var skin: Color = p.c(&"goblin")
	p._shadow(canvas, s, 14.0 * scale)
	# A low-poly goblin (depth pass 2026-11-07): the soldiers' own body and head,
	# facing where it goes, walking when it runs.
	var who: StringName = map.region.civilian_figure
	if t.get("kid", false):
		who = StringName(String(who) + "_kid")
	p.figures.draw_as(canvas, who, s - Vector2(0, bob * 0.5), 0 if f > 0.0 else 4, frame + int(t.seed) if run else 0, frame, &"" if t.get("kid", false) else t.job, int(t.seed))
	match t.job:
		&"stir":
			var a := frame * 0.15
			canvas.draw_line(s + Vector2(8, -18) * scale, s + Vector2(24 + cos(a) * 6.0, -4 + sin(a) * 3.0) * scale, p.c(&"wood"), 3.0)
		&"hammer":
			var swing := sin(frame * 0.2) * 0.5 + 0.5
			canvas.draw_line(s + Vector2(8, -22), s + Vector2(22, -40 + swing * 30.0), p.c(&"wood"), 3.0)
			p._ellipse(canvas, s + Vector2(22, -40 + swing * 30.0), 6.0, 4.0, p.c(&"iron"))
		&"drum":
			p._box(canvas, s + Vector2(16, 0), 22.0, 16.0, 8.0, p.c(&"wood"), p.c(&"hide"))
			if (frame / 12) % 3 != 2:
				canvas.draw_line(s + Vector2(8, -22), s + Vector2(14, -18 + (frame / 12) % 2 * 5.0), p.c(&"bone"), 2.0)
		&"wash":
			p._ellipse(canvas, s + Vector2(14, -3), 14.0, 6.0, p.c(&"water"))
			canvas.draw_line(s + Vector2(6, -16), s + Vector2(14, -4 + sin(frame * 0.2) * 2.0), skin, 3.0)
		&"hoop":
			var a := frame * 0.03 - int(t.get("lag", 0)) * 0.03 + 0.5
			p._ellipse(canvas, s + Vector2(f * 22.0, -10), 7.0, 10.0, Color(0, 0, 0, 0), false)
			canvas.draw_arc(s + Vector2(f * 22.0, -10), 8.0, 0.0, TAU, 10, p.c(&"rust"), 2.0)
		&"dice":
			if (frame / 40 + t.seed) % 4 == 0:
				canvas.draw_line(s + Vector2(8, -24), s + Vector2(16, -44 - bob), skin, 3.0)
		&"dig":
			var swing := sin(frame * 0.12) * 0.5 + 0.5
			canvas.draw_line(s + Vector2(8, -20), s + Vector2(20, -2 + swing * 6.0), p.c(&"wood"), 3.0)
			p._ellipse(canvas, s + Vector2(22, 0 + swing * 6.0), 6.0, 3.0, p.c(&"iron"))
		&"pray":
			# A candle held low; the flame gutters.
			canvas.draw_line(s + Vector2(10, -14), s + Vector2(10, -22), p.c(&"bone"), 3.0)
			canvas.draw_circle(s + Vector2(10 + sin(frame * 0.2 + t.seed) * 1.0, -26), 2.5, p.c(&"fire"))
		MUSICIAN:
			_draw_musician(canvas, p, t, s)
		&"fuse":
			if (frame / 3) % 3 == 0:
				canvas.draw_circle(s + Vector2(12, -8), 2.5, p.c(&"fire"))


## A musician at work (only while it sits and plays): the land's instrument in its hands and the notes
## it sends up, so the eye finds where the tune comes from. The trolls sing, so theirs is only notes;
## the skeletons rub glasses on a board; the others bow or pluck a box with a neck.
func _draw_musician(canvas: CanvasItem, p: RefCounted, t: Dictionary, s: Vector2) -> void:
	if t.state != &"idle":
		return
	var who: StringName = map.region.civilian_figure
	var sway := sin(frame * 0.09 + t.seed)
	if who == &"skeleton":
		p._box(canvas, s + Vector2(18, 0), 26.0, 12.0, 10.0, p.c(&"wood"), p.c(&"hide"))
		for k in 3:
			p._ellipse(canvas, s + Vector2(9 + k * 9.0, -12), 3.5, 2.0, p.c(&"bone"))
		canvas.draw_line(s + Vector2(6, -22), s + Vector2(18 + sway * 8.0, -13), p.c(&"bone"), 2.0)
	elif who != &"troll":
		# The box on the knee, its neck up past the shoulder, the bow (or the plucking hand) across it.
		p._ellipse(canvas, s + Vector2(12, -14), 7.0, 9.0, p.c(&"wood"))
		canvas.draw_line(s + Vector2(12, -20), s + Vector2(20, -42), p.c(&"wood"), 3.0)
		canvas.draw_line(s + Vector2(-2 + sway * 6.0, -20), s + Vector2(24 + sway * 6.0, -12), p.c(&"bone"), 2.0)
	# Notes drifting up and fading: one every NOTE_EVERY frames, three in the air.
	for k in 3:
		var age := fposmod(frame + t.seed * 7.0 + k * NOTE_EVERY, NOTE_EVERY * 3.0) / (NOTE_EVERY * 3.0)
		var at := s + Vector2(18.0 + sin(age * 6.0 + k) * 8.0, -52.0 - age * 46.0)
		var ink := Color(p.c(&"bone"), (1.0 - age) * 0.85)
		canvas.draw_circle(at, 3.0, ink)
		canvas.draw_line(at + Vector2(2.5, 0), at + Vector2(2.5, -9), ink, 1.5)


const NOTE_EVERY := 40.0


## The camp idles over sleeping soldiers, speech bubbles, fireflies, rain and the dusk; drawn over everything.
func draw_air(canvas: CanvasItem, p: RefCounted) -> void:
	var runner: WorldRunner = p.runner
	for k in runner.camps.size():
		var run: Dictionary = runner.camps[k]
		if run.state != WorldRunner.Camp.SPAWNED:
			continue
		for slot in run.slots:
			var f := runner.sim.fighters[slot]
			if not f.dormant or f.status == FighterState.Status.KO:
				continue
			var s: Vector2 = p.at(Vector2(f.pos / CombatSim.UNITS_PER_PX))
			if p._vis(s, 60.0):
				_idle_glyph(canvas, p, map.camps[k].purpose, s + Vector2(0, -78), slot)
	for b in bubbles:
		var s: Vector2 = p.at(b.pos)
		if not p._vis(s, 60.0):
			continue
		var rise: float = (110 - b.ttl) * 0.2 if b.text.length() > 1 else absf(sin(b.ttl * 0.3)) * 8.0
		var font := ThemeDB.fallback_font
		var width := font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 14.0
		var rect := Rect2(s + Vector2(-width / 2.0, -rise - 14.0), Vector2(width, 22.0))
		canvas.draw_rect(rect, Color(p.c(&"bone"), 0.95))
		canvas.draw_rect(rect, p.c(&"ink"), false, 2.0)
		canvas.draw_string(font, rect.position + Vector2(7, 16), b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, p.c(&"ink"))
	if reduced:
		return
	_weather(canvas, p)


## The sleeping soldiers' idle, by camp purpose: zzz, steam, dice, sparks.
func _idle_glyph(canvas: CanvasItem, p: RefCounted, purpose: StringName, at: Vector2, slot: int) -> void:
	var t := float((frame + slot * 23) % 120) / 120.0
	match purpose:
		&"cook":
			for i in 2:
				var u := fmod(t + i * 0.5, 1.0)
				canvas.draw_circle(at + Vector2(sin(u * 6.0) * 5.0 + i * 8.0, -u * 22.0), 3.0 + u * 3.0, Color(p.c(&"smoke"), 0.5 * (1.0 - u)))
		&"gambling":
			var roll := (frame / 10 + slot) % 6
			p._box(canvas, at + Vector2(0, -2), 12.0, 12.0, 4.0, p.c(&"bone"), p.c(&"bone").lightened(0.1))
			canvas.draw_circle(at + Vector2(0, -8), 1.5 + roll * 0.2, p.c(&"ink"))
		&"smithy":
			if (frame / 6 + slot) % 4 == 0:
				for i in 3:
					canvas.draw_line(at, at + Vector2((i - 1) * 8.0, -10.0 - i % 2 * 5.0), p.c(&"fire"), 2.0)
		&"ossuary", &"charnel":
			# Bone dust drifts up off the heap.
			for i in 3:
				var u := fmod(t + i * 0.33, 1.0)
				canvas.draw_circle(at + Vector2(sin(u * 5.0 + i) * 6.0, -u * 24.0), 1.8, Color(p.c(&"bone"), 0.7 * (1.0 - u)))
		&"vigil", &"reliquary":
			# A candle's flame, leaning with the draught.
			var lean := sin(float(frame + slot * 17) * 0.09) * 2.0
			canvas.draw_line(at, at + Vector2(lean, -10.0), p.c(&"flame_orange"), 2.5)
			canvas.draw_circle(at + Vector2(lean, -11.0), 2.5, Color(p.c(&"flame_orange"), 0.85))
		&"gallows":
			# The rope sways.
			var sway := sin(float(frame + slot * 29) * 0.05) * 5.0
			canvas.draw_line(at + Vector2(0, -24.0), at + Vector2(sway, -4.0), p.c(&"wood"), 2.0)
		_:
			var font := ThemeDB.fallback_font
			for i in 3:
				var u := fmod(t + i * 0.33, 1.0)
				canvas.draw_string(font, at + Vector2(i * 7.0 + 4.0, -u * 26.0), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 12 + i * 3,
					Color(p.c(&"bone"), 1.0 - u))


## The hour now: 0 dawn .. 1 night.
func hour() -> float:
	return minf(dusk_base + 0.12 * sin(frame * 0.0008) + float(frame) * NIGHT_PER_FRAME, 1.0)


## The scene light's ambient color now: bright by day, warm at dusk, a blue night the fires and
## the player's own light stand out in.
func ambient() -> Color:
	if map.arena:
		return LIGHT_ARENAS.get(map.region.id, LIGHT_ARENA)
	var h := hour()
	if h <= NIGHT_FROM:
		return LIGHT_DAY.lerp(LIGHT_DUSK, clampf((h - LIGHT_DAY_UNTIL) / (NIGHT_FROM - LIGHT_DAY_UNTIL), 0.0, 1.0))
	return LIGHT_DUSK.lerp(LIGHT_NIGHT, (h - NIGHT_FROM) / (1.0 - NIGHT_FROM))


## Fireflies at dusk near the player, rain in a rainy seed, and the dusk's warm tint.
func _weather(canvas: CanvasItem, p: RefCounted) -> void:
	var hour := hour()
	var glow := clampf((hour - 0.3) * 2.0, 0.0, 1.0)
	canvas.draw_rect(Rect2(-20, -20, 1320, 760), Color(p.c(&"dusk"), 0.05 + 0.1 * hour))
	if not map.arena and not lit:
		# A real night: the longer the outing, the darker, but never so dark that a fight cannot be read.
		var dark := clampf((hour - NIGHT_FROM) / (1.0 - NIGHT_FROM), 0.0, 1.0) * NIGHT_MAX
		if dark > 0.01:
			canvas.draw_rect(Rect2(-20, -20, 1320, 760), Color(0.02, 0.03, 0.1, dark))
	if glow > 0.05:
		for i in 14:
			var base := Vector2(fmod(i * 197.0, 1280.0), fmod(i * 331.0, 620.0) + 60.0)
			var pos := base + Vector2(sin(frame * 0.013 + i) * 40.0, cos(frame * 0.017 + i * 2.0) * 26.0)
			var blink := 0.5 + 0.5 * sin(frame * 0.05 + i * 1.7)
			canvas.draw_circle(pos, 6.0, Color(p.c(&"firefly"), 0.12 * blink * glow))
			canvas.draw_circle(pos, 1.8, Color(p.c(&"firefly"), 0.9 * blink * glow))
	if map.region.theme == &"dragons_roost":
		DragonkinPainter.sky_life(canvas, p, frame, map.seed_value, reduced)
	if rainy:
		for i in 60:
			var x := fmod(i * 97.0 + frame * 6.0, 1340.0) - 30.0
			var y := fmod(i * 61.0 + frame * 16.0, 780.0) - 30.0
			canvas.draw_line(Vector2(x, y), Vector2(x - 6.0, y + 16.0), Color(p.c(&"bone"), 0.22), 1.5)
