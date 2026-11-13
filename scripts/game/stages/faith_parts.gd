extends SkillStage
## The faith group's shared parts (Cleric and Crusader stages, 2026-11-12): what every faith stage reads
## (its caster's index, its live projectiles, where a ground cast lands, its variant) and the motifs they
## draw (columns of light, wings, halos, crosses, suns, flames, chains, clouds). Every faith stage extends
## this file; nothing else does. View only, deterministic from sim ticks, colours from the run or ArtStyle.

## A column of light: its share of width at the top (it flares down), its floor oval, the core stripe's share.
const COLUMN_TOP_SHARE := 0.55
const COLUMN_CORE_SHARE := 0.32
## Feathers in a wing, and how long the longest is as a share of the span.
const WING_FEATHERS := 7
const WING_FEATHER_SHARE := 0.5
## Ticks a remembered spot (a pillar that struck) stays in `marks`.
const MARK_KEEP := 600


## Every variant table is keyed by the chain's first Skill id; a stage reads its own with `variant`.
func variant(run: Dictionary, table: Dictionary) -> Dictionary:
	var head: StringName = run.chain[0] if not (run.chain as Array).is_empty() else &""
	return table.get(head, table.get(&"", {}))


## Adds the keys every faith stage reads: the caster's index (`me`), the head action, the ground cast's
## first guess (`spot`), and the remembered strikes (`marks`).
func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	run.me = i
	run.head = f.action
	run.marks = {}
	run.spot = _guess_spot(sim, f, f.action)
	begin(run, sim, i, f)


## A stage's own start (after the shared keys are in).
func begin(_run: Dictionary, _sim: CombatSim, _i: int, _f: FighterState) -> void:
	pass


## Where a projectile of `a` (a ground cast or not) would appear now: its ground cast target, else the spot
## its spawn distance ahead.
func _guess_spot(sim: CombatSim, f: FighterState, a: ActionData) -> Vector2i:
	if a == null or a.projectile == null:
		return f.pos
	var data := a.projectile
	if sim.is_ground_cast(a):
		var t := sim.ground_cast_target(f, data.spawn_distance)
		if t != null:
			return t.pos
	return f.pos + Facing.VECTORS[f.facing] * data.spawn_distance * CombatSim.UNITS_PER_PX / Facing.SCALE


## The run's live projectiles (its caster's, of an action of its chain).
func projs(run: Dictionary) -> Array:
	var out := []
	var me := int(run.get("me", -1))
	for p in v.sim.projectiles:
		if p.owner == me and p.action != null and p.action.id in run.chain:
			out.append(p)
	return out


## Keeps `run.spot` on the spot its ground cast lands on: the live projectile once it is out, the target
## while it gathers. Returns the screen point.
func track_spot(run: Dictionary, f: FighterState) -> Vector2:
	var live := projs(run)
	if not live.is_empty():
		run.spot = (live[0] as ProjectileState).pos
	elif f != null and not ended(run) and f.action != null and f.action.projectile != null \
			and int(run.at) < f.action.startup:
		run.spot = _guess_spot(v.sim, f, f.action)
	return to_screen(run.spot)


## Remembers each projectile of the run as it appears (`marks`: key -> {pos, born, id}) so a stage can keep
## drawing a strike after its projectile is gone. Returns the marks.
func note_marks(run: Dictionary) -> Dictionary:
	var marks: Dictionary = run.marks
	for p in projs(run):
		var ps: ProjectileState = p
		var born := tick() - (ps.action.projectile.lifetime - ps.ticks_left)
		var key := "%s:%d:%d" % [ps.action.id, born, ps.angle]
		if not marks.has(key):
			marks[key] = {"pos": ps.pos, "born": born, "id": ps.action.id}
	return marks


## The action of the run's chain with this id (the head when not found).
func part_action(run: Dictionary, id: StringName) -> ActionData:
	var a: ActionData = run.head
	while a != null:
		if a.id == id:
			return a
		a = a.next_action
	return run.head


## The head action's startup (the peak of the run, in run ticks).
func peak_tick(run: Dictionary) -> int:
	return (run.head as ActionData).startup


## 0..1 through the head's startup, 1 after (works through the after too).
func gather(run: Dictionary) -> float:
	return clampf(float(run_tick(run) + 1) / maxf(peak_tick(run), 1.0), 0.0, 1.0)


## Ticks since the peak (negative before it).
func since_peak(run: Dictionary) -> int:
	return run_tick(run) - peak_tick(run)


## Ticks the run's lasting projectile lives (0 without one).
func zone_life(run: Dictionary) -> int:
	var a: ActionData = run.head
	return a.projectile.lifetime if a != null and a.projectile != null else 0


## 1 while a lasting zone is on, fading over `fade` ticks once its time is up (a stage's own after).
func zone_alpha(run: Dictionary, fade: int) -> float:
	var left := peak_tick(run) + zone_life(run) - run_tick(run)
	return clampf(float(left + fade) / maxf(fade, 1.0), 0.0, 1.0)


## The caster's feet now (screen), or where it stood last.
func feet_of(run: Dictionary) -> Vector2:
	var me := int(run.get("me", -1))
	if not ended(run) and me >= 0 and me < v.sim.fighters.size():
		return to_screen(v.sim.fighters[me].pos)
	return to_screen(run.pos)


# --- Motifs ---

## A column's flare and body opacity (a pillar of light is see-through).
const COLUMN_FLARE := 0.3
const COLUMN_BODY := 0.55

## A column of light standing on `base`, `height` tall and `width` wide at the floor, opening at the top;
## `u` 0..1 grows it down from the sky. An inked body in the glow, a core stripe, a floor oval.
func column(base: Vector2, height: float, width: float, colors: Array, al: float, u := 1.0) -> void:
	if al <= 0.01 or u <= 0.0:
		return
	var top := base - Vector2(0, height)
	var bottom := top.lerp(base, clampf(u, 0.0, 1.0))
	# The flare where it opens at the top, then a solid pillar of light: lit left, shaded right, a cap and a foot.
	var tw := width * (1.0 + COLUMN_TOP_SHARE)
	v.draw_colored_polygon(PackedVector2Array([top + Vector2(-tw * 0.5, 0), top + Vector2(tw * 0.5, 0),
		bottom + Vector2(width * 0.5, 0), bottom + Vector2(-width * 0.5, 0)]), Color(colors[0], COLUMN_FLARE * al))
	solid_pillar(bottom, bottom.y - top.y, width, Color(colors[0], COLUMN_BODY), al)
	var cw := width * COLUMN_CORE_SHARE
	v.draw_colored_polygon(PackedVector2Array([top + Vector2(-cw * 0.7, 0), top + Vector2(cw * 0.7, 0),
		bottom + Vector2(cw * 0.5, 0), bottom + Vector2(-cw * 0.5, 0)]), Color(colors[1], 0.85 * al))
	if u >= 1.0:
		floor_oval(base, width * 0.75, colors, al)



## An inked oval on the floor at `c` (a column's foot, a landing).
func floor_oval(c: Vector2, r: float, colors: Array, al: float) -> void:
	v.draw_set_transform(c, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	v._facet(Vector2.ZERO, r, Color(colors[0], 0.45 * al))
	v._facet(Vector2.ZERO, r * 0.55, Color(colors[1], 0.7 * al))
	v._arc(Vector2.ZERO, r, 0.0, TAU, 24, Color(ArenaView.STYLE.ink, 0.6 * al), 3.0)
	v.draw_set_transform(Vector2.ZERO)


## A wing from `root` spreading to the side `side` (+1 right, -1 left), `span` px; `open` 0..1 unfurls it;
## `lift` turns it up (radians). Feathers as inked blades in the glow with core tips.
func wing(root: Vector2, side: float, span: float, open: float, lift: float, colors: Array, al: float,
		feathers := WING_FEATHERS) -> void:
	if al <= 0.01 or open <= 0.0:
		return
	var spread := lerpf(0.15, 1.0, clampf(open, 0.0, 1.0))
	for k in feathers:
		var u := float(k) / maxf(feathers - 1, 1)
		# From up and out (the leading edge) to down and in, fanning with `open`.
		var ang := (-1.1 + 1.5 * u) * spread - lift
		var dir := Vector2(cos(ang) * side, sin(ang))
		var length := span * (1.0 - 0.45 * u) * (0.6 + 0.4 * spread)
		var tip := root + dir * length
		var w := span * 0.09 * (1.0 - 0.3 * u)
		var o := dir.orthogonal() * w
		var blade := PackedVector2Array([root + o * 0.6, tip.lerp(root, 0.25) + o, tip, tip.lerp(root, 0.25) - o, root - o * 0.6])
		inked_thick(blade, Color(colors[0].lerp(colors[1], 0.35 * u), 0.9 * al), 2.0)
		v.draw_line(root, tip.lerp(root, 0.15), Color(colors[1], 0.8 * al), 1.5)


## A halo: a tilted ring `r` wide at `c` (inked band, glow, core).
func halo(c: Vector2, r: float, colors: Array, al: float, squash := 0.35, width := 4.0) -> void:
	if al <= 0.01:
		return
	solid_ring(c, r, width, Color(colors[0], 1.0), al, RING_PART_BOTH, 0.0, squash)
	v.draw_polyline(_ell_arc(c, r, r * squash, 0.0, PI, 12), Color(colors[1], al), maxf(1.0, width * 0.35))



## An upright latin cross centred at `c`, `size` tall, arms `arm` share of it; `turn` radians.
func cross(c: Vector2, size: float, colors: Array, al: float, turn := 0.0, squash := 1.0, arm := 0.62) -> void:
	if al <= 0.01:
		return
	var w := size * 0.13
	var bar := size * 0.3  # The crossbar's height above the centre.
	var half := size * arm * 0.5
	var raw := [Vector2(-w, -size * 0.5), Vector2(w, -size * 0.5), Vector2(w, -bar - w), Vector2(half, -bar - w),
		Vector2(half, -bar + w), Vector2(w, -bar + w), Vector2(w, size * 0.5), Vector2(-w, size * 0.5),
		Vector2(-w, -bar + w), Vector2(-half, -bar + w), Vector2(-half, -bar - w), Vector2(-w, -bar - w)]
	var pts := PackedVector2Array()
	for p in raw:
		var q: Vector2 = (p as Vector2).rotated(turn)
		pts.append(c + Vector2(q.x, q.y * squash))
	inked_thick(pts, Color(colors[0], al), 3.0)
	var core := Color(colors[1], al)
	var a := c + Vector2(Vector2(0, -size * 0.42).rotated(turn).x, Vector2(0, -size * 0.42).rotated(turn).y * squash)
	var b := c + Vector2(Vector2(0, size * 0.42).rotated(turn).x, Vector2(0, size * 0.42).rotated(turn).y * squash)
	v.draw_line(a, b, core, maxf(1.5, w * 0.6))


## A sun: a disc of radius `r` with `rays` inked triangular rays out to `r * reach`, turned by `turn`.
func sun(c: Vector2, r: float, rays: int, reach: float, colors: Array, al: float, turn := 0.0) -> void:
	if al <= 0.01 or r <= 0.5:
		return
	for k in rays:
		var ang := turn + TAU * k / rays
		var d := Vector2.from_angle(ang)
		var o := d.orthogonal() * r * 0.22
		var long := reach if k % 2 == 0 else lerpf(1.0, reach, 0.6)
		inked_thick(PackedVector2Array([c + d * r * 0.9 + o, c + d * r * long, c + d * r * 0.9 - o]), Color(colors[0], al), 2.0)
	v._facet(c, r, Color(colors[0], al))
	v._arc(c, r, 0.0, TAU, 24, Color(ArenaView.STYLE.ink, 0.7 * al), 3.0)
	v._facet(c, r * 0.62, Color(colors[1], al))


## A tongue of fire at `base` (the view's own flame), `h` tall.
func flame(base: Vector2, h: float, colors: Array, al: float, seed: int) -> void:
	if al > 0.01 and h > 1.0:
		v._draw_flame(base, h, colors, al, seed)


## A chain of `links` inked oval links from a to b.
func chain(a: Vector2, b: Vector2, colors: Array, al: float, links: int, size := 9.0) -> void:
	if al <= 0.01 or links <= 0:
		return
	var along := (b - a)
	var ang := along.angle()
	for k in links:
		var c := a.lerp(b, (k + 0.5) / links)
		var turned := k % 2 == 1
		v.draw_set_transform(c, ang, Vector2(1.0, 0.35 if turned else 0.6))
		v._arc(Vector2.ZERO, size, 0.0, TAU, 12, Color(ArenaView.STYLE.ink, 0.85 * al), size * 0.6)
		v._arc(Vector2.ZERO, size, 0.0, TAU, 12, Color(colors[0] if not turned else colors[1], al), size * 0.3)
		v.draw_set_transform(Vector2.ZERO)


## A ring of cloud puffs `r` wide at `c` in the sky (an opening heaven); `open` 0..1 parts it.
func cloud_ring(c: Vector2, r: float, open: float, colors: Array, al: float, puffs := 12) -> void:
	if al <= 0.01:
		return
	var ink := ArenaView.STYLE.ink
	var dark := ArenaView.STYLE.stone_light.lerp(colors[0], 0.25)
	for k in puffs:
		var ang := TAU * k / puffs
		var p := c + Vector2(cos(ang), sin(ang) * 0.32) * r * (0.6 + 0.4 * open)
		var pr := r * 0.2 * (0.8 + 0.4 * noise(k, 61))
		v._facet(p, pr + 3.0, Color(ink, 0.7 * al))
		v._facet(p, pr, Color(dark, 0.95 * al))
		v._facet(p + Vector2(0, -pr * 0.3), pr * 0.55, Color(colors[0].lerp(colors[1], 0.5), 0.7 * al))


## A floor polygon: `pts` are flat offsets from `c`, squashed by the camera.
func floor_poly(c: Vector2, pts: PackedVector2Array, fill: Color, width := 3.0) -> void:
	var out := PackedVector2Array()
	for p in pts:
		out.append(ground(c, p))
	inked(out, fill, width)


## Light motes rising over a floor disc (decorative: counted).
func motes(c: Vector2, r: float, n: int, rise: float, colors: Array, al: float, seed: int) -> void:
	for k in count(n):
		var life := fmod(tick() * 0.02 + noise(k, seed), 1.0)
		var ang := TAU * noise(k, seed + 7)
		var p := ground(c, Vector2.from_angle(ang) * r * sqrt(noise(k, seed + 9))) - Vector2(0, life * rise)
		v._facet(p, 3.0, Color(colors[1], al * (1.0 - life)))


## A floor ring (inked) at `c` with radius `r` and band `width`.
func floor_ring(c: Vector2, r: float, colors: Array, al: float, width := 4.0) -> void:
	solid_ring(c, r, width, Color(colors[0], 1.0), al)
	v.draw_polyline(_ell_arc(c, r, r * ArenaView.Y_SCALE, 0.0, PI, 12), Color(colors[1], 0.7 * al), maxf(1.0, width * 0.35))



## A cast shadow (or light pool ring) on the floor at `foot`, `r` wide; its reach is SHADOW_REACH of r.
const SHADOW_REACH := 0.9
func shadow(foot: Vector2, r: float, al: float, tint := Color(0, 0, 0, 0)) -> void:
	if al <= 0.01 or r <= 0.5:
		return
	cast(foot, r, r * SHADOW_REACH, al)
	if tint.a > 0.0:
		v.draw_set_transform(foot, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
		v._arc(Vector2.ZERO, r, 0.0, TAU, 16, Color(tint, tint.a * al), 2.0)
		v.draw_set_transform(Vector2.ZERO)



# --- Layers (perspective, 2026-11-12): every faith stage draws in three spaces ---
# floor_layer: marks squashed on the floor, under every fighter.
# stand_layer: upright things with a foot on the floor; `front` true for those whose foot is nearer the camera
#   than the caster's (`is_front`), drawn over its body; the rest under it.
# sky_layer: things in the air (each with a shadow or light pool under it, drawn by the floor layer).
# The hooks below route them while the Skill runs and through its after (after its end the floor and the back
# standing pieces go under every fighter, the front ones over; with Reduced effects the after floor is not
# called, so they go in the air pass instead and only the shapes stay).

func floor_layer(_run: Dictionary, _al: float) -> void:
	pass


func stand_layer(_run: Dictionary, _al: float, _front: bool) -> void:
	pass


func sky_layer(_run: Dictionary, _al: float) -> void:
	pass


## Whether a standing piece with its foot at `foot` (screen) is in front of the caster.
func is_front(run: Dictionary, foot: Vector2) -> bool:
	return foot.y >= feet_of(run).y


## A stage that sorts its standing pieces against every fighter itself returns true: its stand_layer is then
## called once a frame from `standing` (front true) and draws each piece through `stand(foot, drawer)`, never
## from the under, over, after floor or air hooks.
func stands_itself() -> bool:
	return false


func standing(run: Dictionary, al: float) -> void:
	if stands_itself():
		stand_layer(run, al, true)


func draw_under(run: Dictionary, _f: FighterState, _feet: Vector2, al: float) -> void:
	floor_layer(run, al)
	if not stands_itself():
		stand_layer(run, al, false)


func draw_over(run: Dictionary, _f: FighterState, _feet: Vector2, al: float) -> void:
	if not stands_itself():
		stand_layer(run, al, true)


func draw_after_floor(run: Dictionary, al: float) -> void:
	floor_layer(run, al)
	if not stands_itself():
		stand_layer(run, al, false)


func draw_air(run: Dictionary, al: float) -> void:
	if ended(run):
		if reduced():
			floor_layer(run, al)
			if not stands_itself():
				stand_layer(run, al, false)
		if not stands_itself():
			stand_layer(run, al, true)
	sky_layer(run, al)


## A big inked tongue of fire standing on `base`, `h` tall and `w` wide, flickering with the tick (the view's
## own flame stops at ArenaView.FLAME_MAX; a stage's great fires use this): glow body, core, a dark ink edge.
func tongue(base: Vector2, h: float, w: float, colors: Array, al: float, seed: int) -> void:
	if al <= 0.01 or h <= 1.0:
		return
	var tt := tick() + seed * 7
	var height := h * (1.0 + 0.12 * sin(tt * 0.4 + seed * 1.7))
	var sway := sin(tt * 0.25 + seed) * w * 0.35
	for layer in 2:
		var k := 1.0 if layer == 0 else 0.55
		var hw := w * 0.5 * k
		var hh := height * (0.6 + 0.4 * k)
		var pts := PackedVector2Array()
		for n in 5:
			var a := PI * n / 4.0
			pts.append(base + Vector2(cos(a) * hw, sin(a) * hw * 0.3))
		# A teardrop: a round belly low down, the sides drawing in to a swaying tip, licking as they go.
		for n in range(1, 8):
			var u := n / 7.0
			pts.append(base + Vector2(-hw * pow(1.0 - u, 0.7) * (1.0 + 0.5 * sin(PI * u * 0.9)) + sway * u * u
				- sin(tt * 0.5 + u * 5.0 + seed) * hw * 0.15 * u, -hh * u))
		for n in range(6, 0, -1):
			var u := n / 7.0
			pts.append(base + Vector2(hw * pow(1.0 - u, 0.7) * (1.0 + 0.5 * sin(PI * u * 0.9)) + sway * u * u
				+ sin(tt * 0.5 + u * 4.0 + seed) * hw * 0.2 * u, -hh * u))
		if layer == 0:
			inked(pts, Color(colors[0], 0.9 * al), 2.5)
		else:
			v.draw_colored_polygon(pts, Color(colors[1], 0.9 * al))


# --- Small emblems for the Specials (faith_sp_*; 2026-11-13): quick, bold, a fighter's size or less ---

## A heart of `r` radius inked in the glow with a core heart inside.
func heart(c: Vector2, r: float, colors: Array, al: float) -> void:
	if al <= 0.01 or r <= 0.5:
		return
	var pts := PackedVector2Array()
	for k in 20:
		var t := TAU * k / 20.0
		var x := 16.0 * pow(sin(t), 3.0)
		var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		pts.append(c + Vector2(x, y) * r / 16.0)
	inked_thick(pts, Color(colors[0], al), 3.0)
	var inner := PackedVector2Array()
	for p in pts:
		inner.append(c + (p - c) * 0.5 + Vector2(0, -r * 0.05))
	v.draw_colored_polygon(inner, Color(colors[1], 0.9 * al))


## A kite shield `h` tall with a cross on it.
func shield(c: Vector2, h: float, colors: Array, al: float) -> void:
	if al <= 0.01 or h <= 1.0:
		return
	var w := h * 0.36
	var pts := PackedVector2Array([c + Vector2(-w, -h * 0.5), c + Vector2(w, -h * 0.5), c + Vector2(w, -h * 0.05),
		c + Vector2(w * 0.55, h * 0.3), c + Vector2(0, h * 0.5), c + Vector2(-w * 0.55, h * 0.3), c + Vector2(-w, -h * 0.05)])
	inked_thick(pts, Color(colors[0], al), 3.0)
	v.draw_line(c + Vector2(0, -h * 0.38), c + Vector2(0, h * 0.34), Color(colors[1], al), maxf(2.0, h * 0.09))
	v.draw_line(c + Vector2(-w * 0.6, -h * 0.12), c + Vector2(w * 0.6, -h * 0.12), Color(colors[1], al), maxf(2.0, h * 0.09))


## An open book `w` wide; `open` 0..1 spreads its covers. Pages in bone, a ribbon in the core colour.
func book(c: Vector2, w: float, colors: Array, al: float, open := 1.0) -> void:
	if al <= 0.01 or w <= 1.0:
		return
	var half := w * 0.5 * clampf(open, 0.15, 1.0)
	var h := w * 0.38
	for side in [-1.0, 1.0]:
		var pts := PackedVector2Array([c, c + Vector2(side * half, -h * 0.35), c + Vector2(side * half, h * 0.45), c + Vector2(0, h * 0.7)])
		inked_thick(pts, Color(ArenaView.STYLE.bone, al), 2.5)
		v.draw_line(c + Vector2(side * half * 0.15, -h * 0.05), c + Vector2(side * half * 0.85, -h * 0.18), Color(colors[0], 0.8 * al), 2.0)
		v.draw_line(c + Vector2(side * half * 0.15, h * 0.2), c + Vector2(side * half * 0.85, h * 0.1), Color(colors[0], 0.8 * al), 2.0)
	v.draw_line(c, c + Vector2(0, h * 0.7), Color(colors[1], al), 3.0)


## A bell `h` tall hanging from `c` (its top), swung `swing` radians; a clapper, a lip.
func bell(c: Vector2, h: float, colors: Array, al: float, swing := 0.0) -> void:
	if al <= 0.01 or h <= 1.0:
		return
	var s := sin(swing)
	var w := h * 0.42
	var cos_s := cos(swing)
	var pts := PackedVector2Array()
	for k in 11:
		var u := float(k) / 10.0
		var half := w * (0.12 + 0.62 * sin(clampf(u * 2.5, 0.0, 1.0) * PI * 0.5) + 0.26 * pow(u, 3.0))
		pts.append(Vector2(-half, h * u))
	for k in range(10, -1, -1):
		var u := float(k) / 10.0
		var half := w * (0.12 + 0.62 * sin(clampf(u * 2.5, 0.0, 1.0) * PI * 0.5) + 0.26 * pow(u, 3.0))
		pts.append(Vector2(half, h * u))
	var out := PackedVector2Array()
	for p in pts:
		out.append(c + Vector2(p.x * cos_s - p.y * s * 0.6, p.y * cos_s + p.x * s * 0.2))
	inked_thick(out, Color(colors[0], al), 4.0)
	var lip := c + Vector2(-s * h * 0.6, h * cos_s)
	# A crown loop on top, a bold flared lip band and a hanging clapper so it reads as a bell, not a cone.
	v.draw_arc(c + Vector2(0, -h * 0.05), h * 0.1, PI, TAU, 10, Color(style().ink, al), 6.0)
	v.draw_arc(c + Vector2(0, -h * 0.05), h * 0.1, PI, TAU, 10, Color(colors[1], al), 3.0)
	v.draw_line(lip + Vector2(-w, 0), lip + Vector2(w, 0), Color(style().ink, al), 9.0)
	v.draw_line(lip + Vector2(-w, 0), lip + Vector2(w, 0), Color(colors[1], al), 5.0)
	v.draw_circle(lip + Vector2(0, h * 0.1), h * 0.09, Color(style().ink, al))
	v.draw_circle(lip + Vector2(0, h * 0.1), h * 0.06, Color(colors[1], al))
	v.draw_line(c + Vector2(-w * 0.35, h * 0.2), c + Vector2(-w * 0.45, h * 0.8), Color(colors[1], 0.7 * al), 3.0)
	v._facet(lip + Vector2(0, h * 0.12), h * 0.1, Color(colors[1], al))


## A feather of `length` from `c` along `ang`: an inked blade with a core quill.
func feather(c: Vector2, length: float, ang: float, colors: Array, al: float) -> void:
	if al <= 0.01 or length <= 1.0:
		return
	var d := Vector2.from_angle(ang)
	var o := d.orthogonal() * length * 0.26
	var tip := c + d * length
	inked_thick(PackedVector2Array([c, c + d * length * 0.45 + o, tip, c + d * length * 0.45 - o]), Color(colors[0], 0.95 * al), 3.0)
	v.draw_line(c, tip, Color(colors[1], al), 2.5)


## A music note `s` tall (a head, a stem, a flag).
func note(c: Vector2, s: float, colors: Array, al: float) -> void:
	if al <= 0.01:
		return
	v._facet(c, s * 0.2, Color(ArenaView.STYLE.ink, al))
	v._facet(c, s * 0.14, Color(colors[1], al))
	var top := c + Vector2(s * 0.16, -s)
	band_line(c + Vector2(s * 0.16, 0), top, Color(colors[0], al), 2.5, 2.0)
	band_line(top, top + Vector2(s * 0.35, s * 0.3), Color(colors[0], al), 2.5, 2.0)


## An open hand (palm and four fingers) `s` tall pointing along `ang` (a shove, a clap).
func palm(c: Vector2, s: float, ang: float, colors: Array, al: float) -> void:
	if al <= 0.01 or s <= 1.0:
		return
	var d := Vector2.from_angle(ang)
	var o := d.orthogonal()
	var base := PackedVector2Array([c - d * s * 0.3 + o * s * 0.28, c + d * s * 0.1 + o * s * 0.3,
		c + d * s * 0.1 - o * s * 0.3, c - d * s * 0.3 - o * s * 0.28])
	inked_thick(base, Color(colors[0], al), 2.5)
	for k in 4:
		var side := (float(k) - 1.5) * s * 0.17
		var len := s * (0.55 if k == 1 or k == 2 else 0.45)
		var f0 := c + d * s * 0.08 + o * side
		inked_thick(PackedVector2Array([f0 + o * s * 0.07, f0 + d * len + o * s * 0.05, f0 + d * len - o * s * 0.05, f0 - o * s * 0.07]),
			Color(colors[0], al), 2.0)
	v._facet(c - d * s * 0.05, s * 0.12, Color(colors[1], al))


## A lotus of `r` radius opened `open` 0..1: petals fanned up from `c`.
func lotus(c: Vector2, r: float, colors: Array, al: float, open := 1.0) -> void:
	if al <= 0.01 or r <= 1.0:
		return
	for k in 7:
		var u := float(k) / 6.0 - 0.5
		var ang := -PI * 0.5 + u * PI * 0.9 * clampf(open, 0.2, 1.0)
		feather(c, r * (1.0 - 0.35 * absf(u)), ang, colors, al)


## A wavering wisp of smoke or incense rising from `base`, `h` tall.
func wisp(base: Vector2, h: float, colors: Array, al: float, seed: int) -> void:
	if al <= 0.01 or h <= 1.0:
		return
	var pts := PackedVector2Array()
	for k in 7:
		var u := float(k) / 6.0
		pts.append(base + Vector2(sin(tick() * 0.12 + seed * 1.3 + u * 4.0) * 7.0 * u, -h * u))
	band_polyline(pts, Color(colors[1], 0.7 * al), 3.0, 2.0, 0.4)


## A burst of `n` small spikes round `c` from `r0` to `r1` (screen space).
func spikes(c: Vector2, r0: float, r1: float, n: int, colors: Array, al: float, turn := 0.0) -> void:
	for k in n:
		var d := Vector2.from_angle(turn + TAU * k / n)
		band_line(c + d * r0, c + d * r1, Color(colors[1], al), 3.0, 2.0)


## The run's ground strike (a Special's pillar, bell, rune or fire that lands on one spot): the spot is
## tracked through the startup and then kept; its age counts from the head's startup (not from the live
## projectile, which a short strike may have left between two frames). One {foot (screen), r (the
## projectile's radius px), age (ticks since it landed, -1 before), life (its lifetime), id, k, warn (0 once
## landed, else 0..1 through the startup)}; none for a Skill without a projectile.
func ground_strikes(run: Dictionary) -> Array:
	var head: ActionData = run.head
	if head == null or head.projectile == null:
		return []
	var me := int(run.get("me", -1))
	var f: FighterState = v.sim.fighters[me] if me >= 0 and me < v.sim.fighters.size() else null
	var foot := track_spot(run, f)
	var age := since_peak(run)
	return [{"foot": foot, "r": float(head.projectile.radius), "age": age if age >= 0 else -1,
		"life": head.projectile.lifetime, "id": head.id, "k": 0, "warn": startup_share(run) if age < 0 else 0.0}]
