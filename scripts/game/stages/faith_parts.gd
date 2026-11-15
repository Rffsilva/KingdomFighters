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
	# A guess at the target is pulled into the hit; once the projectile is out its own spot stands.
	return to_screen(run.spot) if not live.is_empty() else hit_spot(run, run.spot)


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
	# A frame can miss a short projectile (a slow machine): the hit's own spot stands in for it.
	if marks.is_empty() and int(run.hit_tick) >= 0:
		marks["hit"] = {"pos": run.hit_pos, "born": int(run.hit_tick), "id": (run.head as ActionData).id}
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


## Flights (Specials that throw: the sim's projectile lives only a few ticks, so the view keeps a flight of its own).
## A flight is {born, start (screen, the hand), from (screen ground), end (screen ground), dir}; `end` follows the live
## projectile and stays where it was last seen. Returns the run's flights, oldest first.
const FLIGHT_HAND := 40.0
const FLIGHT_REACH := 170.0
const FLIGHT_SEEK := 420.0
func note_flights(run: Dictionary) -> Array:
	if not run.has("flights"):
		run["flights"] = {}
	var fl: Dictionary = run["flights"]
	for p in projs(run):
		var ps: ProjectileState = p
		var born := tick() - (ps.action.projectile.lifetime - ps.ticks_left)
		var key := "%s:%d:%d" % [ps.action.id, born, ps.angle]
		var at := to_screen(ps.pos)
		if not fl.has(key):
			var d := screen_dir(ps.facing)
			var foot := feet_of(run)
			fl[key] = {"born": born, "from": foot + d * 14.0, "dir": d, "end": at}
		fl[key]["end"] = at
	if fl.is_empty() and not run.get("synth", false) and since_peak(run) >= 0:
		# The sim's projectile hit (or is gone) before the stage saw it: fly a head toward the target anyway.
		run["synth"] = true
		var me := int(run.get("me", -1))
		var d := screen_dir(int(run.facing))
		var foot := feet_of(run)
		var end := foot + d * minf(FLIGHT_REACH, hit_far(run, FLIGHT_REACH))
		if me >= 0 and me < v.sim.fighters.size():
			var j := prey(v.sim, me, v.sim.fighters[me], FLIGHT_SEEK)
			if j >= 0:
				end = hit_spot(run, v.sim.fighters[j].pos)
		fl["synth"] = {"born": int(run.start) + peak_tick(run), "from": foot + d * 14.0, "dir": (end - foot).normalized() if end.distance_to(foot) > 1.0 else d, "end": end}
	return fl.values()


## 0..1 the flight's travel, `fly` ticks long; ticks since it landed (negative while flying).
func flight_u(f: Dictionary, fly: int) -> float:
	return clampf(float(tick() - int(f.born)) / float(maxi(fly, 1)), 0.0, 1.0)


func flight_since(f: Dictionary, fly: int) -> int:
	return tick() - int(f.born) - fly


## The ground point of a flight at `u`.
func flight_ground(f: Dictionary, u: float) -> Vector2:
	return (f["from"] as Vector2).lerp(f["end"], ease_out(u))

# --- Motifs ---

## A column's flare and body opacity (a pillar of light is see-through).
const COLUMN_FLARE := 0.3
const COLUMN_BODY := 0.8

## Column: where the wall narrows (share of the width, share of the height), the core's share of the radius and its
## flare, its opacity.
const COLUMN_WAIST := 0.92
const COLUMN_WAIST_AT := 0.7
const COLUMN_CORE_FLARE := 1.15
const COLUMN_CORE_ALPHA := 0.85
## Light pool: how high its plate rises, its opacity, the glowing heart's share and opacity.
const OVAL_RISE := 3.0
const OVAL_ALPHA := 0.55
const OVAL_CORE := 0.55
const OVAL_CORE_ALPHA := 0.7
## Wings: the share of their spread they keep when seen edge on, a feather's width and the joint ball (shares of span).
const WING_MIN_SPAN := 0.8
const WING_FEATHER_WIDTH := 0.27
## The leading-edge bone (share of the span: out, up), its width, how far `lift` raises it, the feather rows, their
## length (share of the span) and its drop per row, taper along the wing, outward lean, tone steps.
const WING_BONE := [Vector2(0.0, 0.0), Vector2(0.2, 0.3), Vector2(0.45, 0.42), Vector2(0.72, 0.34), Vector2(1.0, 0.16)]
const WING_BONE_W := 0.055
const WING_LIFT := 0.5
const WING_ROWS := 3
const WING_ROW_LEN := 0.78
const WING_ROW_STEP := 0.16
const WING_TAPER := 0.25
const WING_LEAN := 0.35
const WING_ROW_DARK := 0.12
const WING_ROW_MIX := 0.5
## How much lighter a feather is drawn than its row tone.
const LEAF_LIGHT := 0.1
const WING_JOINT := 0.06
## Halo wobble (radians, per tick).
const HALO_WOBBLE := 0.12
const HALO_WOBBLE_PACE := 0.07
## Shield: turn per tick, the narrowest face (share), thickness (share of height).
const SHIELD_TURN := 0.05
const SHIELD_MIN_FACE := 0.45
const SHIELD_DEPTH := 0.34
## How narrow the swaying shield gets (share of its width).
const SHIELD_SWAY := 0.55
## Book: depth and thickness (shares of the width), how far the pages fan up, the sway.
const BOOK_DEPTH := 0.7
const BOOK_THICK := 0.07
const BOOK_FAN := 0.12
const BOOK_TURN := 0.05
const BOOK_SWAY := 0.5
## Bell (shares of its height): lip radius, the profile of the wall (radius share of the lip, height share),
## the opening swing, the clapper's throw, drop and radius, the crown loop's rise, the rings with seams.
const BELL_RATIO := 0.62
const BELL_PROFILE := [Vector2(1.0, 0.0), Vector2(0.94, 0.04), Vector2(0.72, 0.1), Vector2(0.58, 0.2), Vector2(0.52, 0.32),
	Vector2(0.5, 0.48), Vector2(0.5, 0.62), Vector2(0.48, 0.74), Vector2(0.44, 0.85), Vector2(0.38, 0.94), Vector2(0.32, 1.0)]
const BELL_SEAMS := [2, 6]
const BELL_OPEN := 0.2
const BELL_SAT := 1.3
const BELL_THROW := 0.3
const BELL_CLAPPER_DROP := 0.62
const BELL_CLAPPER_R := 0.11
const BELL_LOOP_RISE := 0.16
## The ankh's turn per tick.
const ANKH_TURN := 0.03
## The cross: beam thickness (share of its height), the crossbar's height over the foot (share), how far it sways.
## The heart's thickness (share of its radius).
const HEART_DEPTH := 0.5
## How much of the glow colour a heavenly cloud takes (the rest is white).
const CLOUD_TINT := 0.35
const CROSS_BEAM := 0.21
const CROSS_BAR_AT := 0.58
const CROSS_SWAY := 0.35
const CROSS_YAW_MIN := 0.55
const CROSS_YAW_PACE := 6.0
const CROSS_DEPTH := 0.16
const HEART_STEPS := 14
const PALM_RISE := 0.26
const LOCK_DEPTH := 0.38
## Floor plates' rise; seal walls: segments, opacity, top edge opacity and width.
const FLOOR_POLY_RISE := 2.5
const SEAL_WALL_SEGMENTS := 10
const SEAL_WALL_ALPHA := 0.3
const SEAL_WALL_TOP_ALPHA := 0.85
const SEAL_WALL_TOP_W := 2.0
## Lotus petals; wisp puffs; chain link flattening (flat links, edge links).
const LOTUS_PETALS := 8
const WISP_PUFFS := 5
## Flames: the layers' widths (outer, body, core), the red of the outer tongue, how far the inner layers lean toward
## the light, the floor pool's size and alpha; a `flame`'s width (share of its height).
const TONGUE_LAYERS := [1.0, 0.7, 0.4]
const TONGUE_RED := 0.45
const TONGUE_PUSH := 0.12
const TONGUE_POOL := 1.4
const TONGUE_LICK_MIN_W := 22.0
const TONGUE_LICK_AT := 0.42
const TONGUE_LICK_H := 0.6
const TONGUE_LICK_W := 0.7
const TONGUE_POOL_ALPHA := 0.5
const FLAME_WIDTH := 0.5
const CHAIN_FLAT := 0.6
const CHAIN_EDGE := 0.2

## A column of light standing on `base`, `height` tall and `width` wide at the floor, opening at the top;
## `u` 0..1 grows it down from the sky. A volume (`solid_lathe`: an elliptical foot, a flared wall lit left and
## shaded right, a lit cap), a brighter core inside it and a light pool on the floor under it.
func column(base: Vector2, height: float, width: float, colors: Array, al: float, u := 1.0) -> void:
	if al <= 0.01 or u <= 0.0 or height <= 1.0:
		return
	var top := base - Vector2(0, height)
	var bottom := top.lerp(base, clampf(u, 0.0, 1.0))
	var h := bottom.y - top.y
	var wb := width * 0.5
	var wt := wb * (1.0 + COLUMN_TOP_SHARE)
	if u >= 1.0:
		floor_oval(base, width * 0.75, colors, al)
	solid_lathe(bottom, [Vector2(wb, 0.0), Vector2(wb * COLUMN_WAIST, h * COLUMN_WAIST_AT), Vector2(wt, h)],
		Color(colors[0], COLUMN_BODY), al, Vector2.ZERO, 0.0, false, true)
	var cr := wb * COLUMN_CORE_SHARE * 2.0
	solid_lathe(bottom, [Vector2(cr, 0.0), Vector2(cr * COLUMN_CORE_FLARE, h)], Color(colors[1], COLUMN_CORE_ALPHA), al,
		Vector2.ZERO, 0.0, false, true)


## A light pool on the floor at `c` (a column's foot, a landing): a raised lit plate, a glowing heart, an inked rim.
func floor_oval(c: Vector2, r: float, colors: Array, al: float) -> void:
	floor_plate(c, r, r * ArenaView.Y_SCALE, OVAL_RISE, Color(colors[0], OVAL_ALPHA), al)
	v.draw_set_transform(c - Vector2(0, OVAL_RISE), 0.0, Vector2(1.0, ArenaView.Y_SCALE))
	v._facet(Vector2.ZERO, r * OVAL_CORE, Color(colors[1], OVAL_CORE_ALPHA * al))
	v.draw_set_transform(Vector2.ZERO)


## A wing from `root` spreading to the side `side` (+1 right, -1 left), `span` px; `open` 0..1 unfurls it;
## `lift` turns it up (radians). A plane that follows the facing `dir` (screen): its feathers are blades with a lit
## and a shaded facet on a bone along the leading edge; turned edge-on it keeps WING_MIN_SPAN of its spread.
func wing(root: Vector2, side: float, span: float, open: float, lift: float, colors: Array, al: float,
		feathers := WING_FEATHERS, dir := Vector2.DOWN) -> void:
	if al <= 0.01 or open <= 0.0:
		return
	var sp := turn_span(dir)
	var sx := 1.0 if sp.x >= 0.0 else -1.0
	var plane := Vector2(side * maxf(absf(sp.x), WING_MIN_SPAN), sp.y * side * sx)
	var spread := lerpf(0.2, 1.0, clampf(open, 0.0, 1.0))
	var st := style()
	# The leading edge: a bone curving up from the shoulder to the wrist and out to the tip.
	var path := []
	for k in WING_BONE.size():
		var p: Vector2 = WING_BONE[k]
		var u := float(k) / (WING_BONE.size() - 1)
		path.append(root + plane * (p.x * span * spread) - Vector2(0, (p.y * (0.5 + 0.5 * spread) + lift * WING_LIFT * u) * span))
	var rows := [colors[0].darkened(WING_ROW_DARK), colors[0], colors[0].lerp(colors[1], WING_ROW_MIX).lightened(0.12)]
	for r in WING_ROWS:
		var n := count(maxi(feathers - r, 3)) if r > 0 else count(feathers)
		for k in n:
			var u := (float(k) + 0.5) / n
			var at := _wing_at(path, u * 0.92 + 0.08)
			var len := span * (WING_ROW_LEN - WING_ROW_STEP * r) * (1.0 - WING_TAPER * u) * (0.55 + 0.45 * spread)
			var tip: Vector2 = at + plane * len * (WING_LEAN * (0.4 + u)) + Vector2(0, len)
			_leaf(at, tip, span * WING_FEATHER_WIDTH * (1.0 - 0.12 * r), Color(rows[r], 0.97), al)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for k in path.size():
		var along: Vector2 = (path[mini(k + 1, path.size() - 1)] - path[maxi(k - 1, 0)]).normalized()
		var half := span * WING_BONE_W * (1.0 - 0.7 * float(k) / (path.size() - 1))
		left.append(path[k] + along.orthogonal() * half)
		right.append(path[k] - along.orthogonal() * half)
	right.reverse()
	left.append_array(right)
	thick(left, side_vec(span * WING_BONE_W), st.bone.lerp(colors[1], 0.3), al, 2.0)
	solid_ball(root, span * WING_JOINT, Color(colors[1], 1.0), al)


## A broad feather from `at` to `tip`, `w` wide: a leaf with a blunt tip, lit and shaded planes, a little depth.
func _leaf(at: Vector2, tip: Vector2, w: float, col: Color, al: float) -> void:
	var d := tip - at
	var o := d.orthogonal().normalized()
	var pts := PackedVector2Array([at + o * w * 0.4, at + d * 0.5 + o * w * 0.55, tip + o * w * 0.28, tip - o * w * 0.28,
		at + d * 0.5 - o * w * 0.55, at - o * w * 0.4])
	thick(pts, side_vec(maxf(1.5, w * 0.12)), col.lightened(LEAF_LIGHT), al, minf(1.5, w * 0.08), true)


## The point `u` (0..1) of the way along a polyline.
func _wing_at(path: Array, u: float) -> Vector2:
	var f := clampf(u, 0.0, 1.0) * (path.size() - 1)
	var i := mini(int(f), path.size() - 2)
	return (path[i] as Vector2).lerp(path[i + 1], f - i)


## An ankh in the air, turning on its axis: a post and a crossbar (boxes) under a loop (a tilted ring), `h` tall with
## its middle at `c`; its drop shadow lands on `ground_at`.
func ankh(c: Vector2, h: float, colors: Array, al: float, ground_at: Vector2) -> void:
	if al <= 0.01:
		return
	var w := h * 0.12
	var yaw := tick() * ANKH_TURN
	var col := Color(colors[0], 1.0)
	var foot := c + Vector2(0, h * 0.5)
	drop_shadow(ground_at, ground_at.y - foot.y, h * 0.5, al)
	var bar := foot - Vector2(0, h * 0.6)
	solid_box(foot, w * 2.0, w * 2.0, h * 0.95, col, al, yaw)
	solid_box(bar, h * 0.64, w * 1.6, w * 1.6, col, al, yaw)
	solid_loop(bar - Vector2(0, h * 0.22), h * 0.19, h * 0.23, 0.0, w * 1.1, col, al)
	# Rim light: a bright bevel down the post and along the bar, a glow where the arms meet.
	var lit := Color(colors[1], 0.9 * al)
	v.draw_line(foot + Vector2(-w * 0.7, -4.0), bar + Vector2(-w * 0.7, 0.0), lit, maxf(2.0, w * 0.35))
	v.draw_line(bar + Vector2(-h * 0.3, -w * 0.4), bar + Vector2(h * 0.3, -w * 0.4), lit, maxf(2.0, w * 0.3))
	v._facet(bar, w * 1.3, Color(colors[1], 0.7 * al))


## A halo: a tilted loop `r` wide at `c` (`solid_loop`: far half thin and dim behind, near half thick and bright
## in front, with a lit edge); `squash` tilts it, `part` splits it round a head (RING_PART_FAR / _NEAR).
func halo(c: Vector2, r: float, colors: Array, al: float, squash := 0.35, width := 4.0, part := RING_PART_BOTH) -> void:
	if al <= 0.01:
		return
	var rot := sin(tick() * HALO_WOBBLE_PACE) * HALO_WOBBLE
	solid_loop(c, r, r * clampf(squash, 0.15, 1.0), rot, width, Color(colors[0], 1.0), al, part)
	if part != RING_PART_FAR:
		solid_loop(c, r * 0.92, r * 0.92 * clampf(squash, 0.15, 1.0), rot, maxf(1.0, width * 0.35), Color(colors[1], 0.8), al,
			RING_PART_NEAR)


## An upright latin cross standing `size` tall with its middle at `c`, turning on its axis by `turn` radians: two
## boxes, the post and the crossbar, lit left and shaded right, with a glowing core on the crossbar's face.
## A hanging cross gets `ground` (the floor point under it) for its drop shadow.
func cross(c: Vector2, size: float, colors: Array, al: float, turn := 0.0, _squash := 1.0, arm := 0.62,
		ground_at := Vector2.INF) -> void:
	if al <= 0.01 or size <= 1.0:
		return
	var w := size * CROSS_BEAM
	var yaw := lerpf(CROSS_YAW_MIN, 1.0, 0.5 + 0.5 * cos(turn * CROSS_YAW_PACE))
	if ground_at.is_finite():
		drop_shadow(ground_at, ground_at.y - (c.y + size * 0.5), size * 0.5, al)
	v._facet(c, size * 0.6, Color(colors[1], 0.22 * al))
	var top := -size * 0.5
	var bar := top + size * (1.0 - CROSS_BAR_AT) - w * 0.5
	var hw := w * 0.5 * yaw
	var ah := size * arm * 0.5 * yaw
	var pts := PackedVector2Array([Vector2(-hw, top), Vector2(hw, top), Vector2(hw, bar), Vector2(ah, bar), Vector2(ah, bar + w),
		Vector2(hw, bar + w), Vector2(hw, -top), Vector2(-hw, -top), Vector2(-hw, bar + w), Vector2(-ah, bar + w),
		Vector2(-ah, bar), Vector2(-hw, bar)])
	for i in pts.size():
		pts[i] += c
	var base := Color(colors[0], 1.0)
	thick(pts, side_vec(size * CROSS_DEPTH), base, al, 2.5, true)
	# A bright bevel down the lit edge of the post and a glowing core where the bars meet.
	v.draw_line(c + Vector2(-hw * 0.6, top + 3.0), c + Vector2(-hw * 0.6, -top - 3.0), Color(lit_tone(base), 0.9 * al), maxf(1.5, w * 0.12))
	v.draw_line(c + Vector2(-ah + 3.0, bar + w * 0.25), c + Vector2(ah - 3.0, bar + w * 0.25), Color(lit_tone(base), 0.9 * al), maxf(1.5, w * 0.12))
	v._facet(c + Vector2(0, bar + w * 0.5), w * 0.32, Color(colors[1], 0.95 * al))


## A sun: a ball of radius `r` with `rays` blade rays in a floor-parallel ring (an ellipse of rays) out to
## `r * reach`, turning by `turn`; the rays behind the ball go under it, the ones in front over it.
func sun(c: Vector2, r: float, rays: int, reach: float, colors: Array, al: float, turn := 0.0) -> void:
	if al <= 0.01 or r <= 0.5:
		return
	for pass_near in 2:
		for k in rays:
			var ang := turn + TAU * k / rays
			if (sin(ang) >= 0.0) != (pass_near == 1):
				continue
			var d := Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE)
			var long := reach if k % 2 == 0 else lerpf(1.0, reach, 0.6)
			solid_blade(c + d * r * 0.8, c + d * r * long, r * 0.3, Color(colors[0], 1.0), al * (1.0 if pass_near == 1 else 0.85))
		if pass_near == 0:
			solid_ball(c, r, Color(colors[0], 1.0), al)
			v._facet(c + light_dir() * r * 0.1, r * 0.55, Color(colors[1], 0.9 * al))


## A tongue of fire at `base` (the view's own flame), `h` tall.
func flame(base: Vector2, h: float, colors: Array, al: float, seed: int) -> void:
	if al > 0.01 and h > 1.0:
		tongue(base, h, h * FLAME_WIDTH, colors, al, seed)


## A chain of `links` from a to b: flat links lying on the floor plane (tilted loops) alternate with links
## standing edge-on, each a ring with a far and a near half, and a drop shadow under the middle when it hangs.
func chain(a: Vector2, b: Vector2, colors: Array, al: float, links: int, size := 9.0) -> void:
	if al <= 0.01 or links <= 0:
		return
	var ang := (b - a).angle()
	for k in links:
		var c := a.lerp(b, (k + 0.5) / links)
		var edge := k % 2 == 1
		var ry := size * (CHAIN_EDGE if edge else CHAIN_FLAT)
		solid_loop(c, size, ry, ang, maxf(2.5, size * 0.34), Color(colors[1] if edge else colors[0], 1.0), al)


## A ring of cloud puffs `r` wide at `c` in the sky (an opening heaven); `open` 0..1 parts it. Each puff is a
## shaded ball, the far ones first.
func cloud_ring(c: Vector2, r: float, open: float, colors: Array, al: float, puffs := 12, base := Color(1, 1, 1), fill := 0) -> void:
	if al <= 0.01:
		return
	var dark := base.lerp(colors[0], CLOUD_TINT)
	var order := []
	for k in puffs:
		order.append(k)
	order.sort_custom(func(x, y): return sin(TAU * x / puffs) < sin(TAU * y / puffs))
	for k: int in order:
		var ang: float = TAU * k / puffs
		var p := c + Vector2(cos(ang), sin(ang) * 0.32) * r * (0.6 + 0.4 * open)
		var pr := r * 0.2 * (0.8 + 0.4 * noise(k, 61))
		solid_ball(p, pr, Color(dark, 0.97), al)
	for k in fill:
		var ang := TAU * (k + 0.5) / maxi(fill, 1) + 0.4
		var p := c + Vector2(cos(ang), sin(ang) * 0.3) * r * 0.35
		solid_ball(p, r * 0.28 * (0.85 + 0.3 * noise(k, 67)), Color(dark, 0.97), al)


## A floor polygon: `pts` are flat offsets from `c`, squashed by the camera; a raised plate (its top lifted by
## FLOOR_POLY_RISE with a shaded side face and an ink edge), not a decal.
func floor_poly(c: Vector2, pts: PackedVector2Array, fill: Color, _width := 3.0) -> void:
	var out := PackedVector2Array()
	for p in pts:
		out.append(ground(c, p) - Vector2(0, FLOOR_POLY_RISE))
	thick(out, Vector2(0, FLOOR_POLY_RISE), Color(fill, 1.0), fill.a)


## Glowing walls rising from a seal's line: short upright translucent quads along the near arc of the ellipse of
## radius `r` at `c`, `height` tall, with a bright top edge, so a magic circle stands up out of the floor.
func seal_walls(c: Vector2, r: float, height: float, colors: Array, al: float, from := 0.0, to := PI) -> void:
	if al <= 0.01 or r < 4.0 or height < 1.0:
		return
	var n := SEAL_WALL_SEGMENTS
	var top := PackedVector2Array()
	for k in n:
		var a0 := lerpf(from, to, float(k) / n)
		var a1 := lerpf(from, to, float(k + 1) / n)
		var p0 := c + Vector2(cos(a0) * r, sin(a0) * r * ArenaView.Y_SCALE)
		var p1 := c + Vector2(cos(a1) * r, sin(a1) * r * ArenaView.Y_SCALE)
		var fade := 0.6 + 0.4 * sin(a0)
		v.draw_colored_polygon(PackedVector2Array([p0, p1, p1 - Vector2(0, height), p0 - Vector2(0, height)]),
			Color(colors[0], SEAL_WALL_ALPHA * al * fade))
		top.append(p0 - Vector2(0, height))
		if k == n - 1:
			top.append(p1 - Vector2(0, height))
	v.draw_polyline(top, Color(colors[1], SEAL_WALL_TOP_ALPHA * al), SEAL_WALL_TOP_W)


## Light motes rising over a floor disc (decorative: counted).
func motes(c: Vector2, r: float, n: int, rise: float, colors: Array, al: float, seed: int) -> void:
	for k in count(n):
		var life := fmod(tick() * 0.02 + noise(k, seed), 1.0)
		var ang := TAU * noise(k, seed + 7)
		var p := ground(c, Vector2.from_angle(ang) * r * sqrt(noise(k, seed + 9))) - Vector2(0, life * rise)
		solid_ball(p, 3.0, Color(colors[1], 1.0), al * (1.0 - life), false)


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
	# A light pool under it, then the lobes: side licks first (lower), the main tongue last.
	light_pool(base, w * TONGUE_POOL, colors[0], al * TONGUE_POOL_ALPHA)
	if w >= TONGUE_LICK_MIN_W and not reduced():
		for side in [-1.0, 1.0]:
			_tongue_lobe(base + Vector2(side * w * TONGUE_LICK_AT, -1.0), h * TONGUE_LICK_H, w * TONGUE_LICK_W, colors, al, seed + int(side) * 5)
	_tongue_lobe(base, h, w, colors, al, seed)


func _tongue_lobe(base: Vector2, h: float, w: float, colors: Array, al: float, seed: int) -> void:
	var tt := tick() + seed * 7
	var height := h * (1.0 + 0.12 * sin(tt * 0.4 + seed * 1.7))
	var sway := sin(tt * 0.25 + seed) * w * 0.35
	# Three layers: a dark red outer tongue, the orange body, a yellow-white core pushed toward the light.
	for layer in 3:
		var k: float = TONGUE_LAYERS[layer]
		var hw := w * 0.5 * k
		var hh := height * (0.6 + 0.4 * k)
		var pts := PackedVector2Array()
		for n in 5:
			var a := PI * n / 4.0
			pts.append(base + Vector2(cos(a) * hw, sin(a) * hw * 0.3))
		for n in range(1, 8):
			var u := n / 7.0
			pts.append(base + Vector2(-hw * pow(1.0 - u, 0.7) * (1.0 + 0.5 * sin(PI * u * 0.9)) + sway * u * u
				- sin(tt * 0.5 + u * 5.0 + seed) * hw * 0.15 * u, -hh * u))
		for n in range(6, 0, -1):
			var u := n / 7.0
			pts.append(base + Vector2(hw * pow(1.0 - u, 0.7) * (1.0 + 0.5 * sin(PI * u * 0.9)) + sway * u * u
				+ sin(tt * 0.5 + u * 4.0 + seed) * hw * 0.2 * u, -hh * u))
		if layer > 0:
			for i in pts.size():
				pts[i] += Vector2(light_dir().x * w * TONGUE_PUSH * (layer - 0.5), 0.0)
		match layer:
			0:
				inked(pts, Color(colors[0].lerp(Color(0.6, 0.05, 0.05), TONGUE_RED), al), 2.5)
			1:
				v.draw_colored_polygon(pts, Color(colors[0].lightened(0.15), 0.97 * al))
			_:
				v.draw_colored_polygon(pts, Color(colors[1].lerp(Color(1, 0.97, 0.7), 0.6).lightened(0.15), 0.97 * al))


# --- Small emblems for the Specials (faith_sp_*; 2026-11-13): quick, bold, a fighter's size or less ---

## An emblem's perch (round 5): the emblem stands BESIDE the caster (never over the head and its bars), hovering
## over a lit pedestal ring with a faint shaft of light down to it, a glow behind it and a cast shadow. Returns
## where the emblem's middle goes. `side` is -1 or +1 (which side of the caster), `size` the emblem's height.
const PERCH_SIDE := 92.0
const PERCH_HOVER := 62.0
const PERCH_RING := 0.62
const PERCH_SHAFT := 0.1
const PERCH_GLOW := 0.8
func perch(c: Vector2, side: float, size: float, colors: Array, al: float, hover := PERCH_HOVER, side_px := PERCH_SIDE) -> Vector2:
	var foot := c + Vector2(side * side_px, 6.0)
	var at := foot - Vector2(0, hover + size * 0.5)
	light_pool(foot, size * 1.1, colors[0], al * 0.9)
	floor_oval(foot, size * PERCH_RING, colors, al * 0.85)
	floor_ring(foot, size * PERCH_RING, colors, al, 5.0)
	solid_pillar(foot, hover + size * 0.3, size * PERCH_SHAFT, Color(colors[1], 0.22), al)
	wash(at, size * PERCH_GLOW, Color(colors[1], 0.2 * al))
	drop_shadow(foot, hover + size * 0.5, size * 0.8, al)
	return at


## A heart of `r` radius: two balls and a point, a blade, turned toward the camera by a glow core. A hanging heart
## gets `ground_at` for its drop shadow.
func heart(c: Vector2, r: float, colors: Array, al: float, ground_at := Vector2.INF) -> void:
	if al <= 0.01 or r <= 0.5:
		return
	if ground_at.is_finite():
		drop_shadow(ground_at, ground_at.y - c.y, r * 1.2, al)
	var pts := PackedVector2Array()
	for n in HEART_STEPS * 2:
		var t := TAU * n / (HEART_STEPS * 2)
		# The classic heart curve, scaled to `r`, point down.
		var x := 16.0 * pow(sin(t), 3.0)
		var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		pts.append(c + Vector2(x, y) * r / 17.0)
	var base := Color(colors[0], 1.0)
	thick(pts, side_vec(r * HEART_DEPTH), base, al, 2.5, true)
	v._facet(c + Vector2(-r * 0.35, -r * 0.35), r * 0.24, Color(colors[1], 0.85 * al))


## A padlock `s` tall with its middle at `c`: a box body with a keyhole, a shackle loop over it.
func lock(c: Vector2, s: float, colors: Array, al: float, ground_at := Vector2.INF) -> void:
	if al <= 0.01:
		return
	if ground_at.is_finite():
		drop_shadow(ground_at, ground_at.y - c.y, s * 0.5, al)
	var body := c + Vector2(0, s * 0.45)
	var hw := s * 0.4
	var hh := s * 0.3
	var base := Color(colors[0], 1.0)
	solid_loop(c - Vector2(0, s * 0.3), s * 0.3, s * 0.34, 0.0, s * 0.14, Color(colors[1], 1.0), al)
	var pts := PackedVector2Array([body + Vector2(-hw, -hh), body + Vector2(hw, -hh), body + Vector2(hw, hh), body + Vector2(-hw, hh)])
	thick(pts, side_vec(s * LOCK_DEPTH), base, al, 2.5, true)
	v.draw_line(body + Vector2(-hw + 3.0, -hh + 3.0), body + Vector2(hw - 3.0, -hh + 3.0), Color(lit_tone(base), 0.9 * al), 2.0)
	v._facet(body - Vector2(0, s * 0.04), s * 0.09, Color(style().ink, 0.9 * al))
	v.draw_line(body - Vector2(0, s * 0.04), body + Vector2(0, s * 0.14), Color(style().ink, 0.9 * al), maxf(2.0, s * 0.06))


## A kite shield `h` tall with a cross on it: a slab (`thick`) that turns on its axis, so its face and its edge
## alternate, with a rim shine.
func shield(c: Vector2, h: float, colors: Array, al: float, ground_at := Vector2.INF) -> void:
	if al <= 0.01 or h <= 1.0:
		return
	if ground_at.is_finite():
		drop_shadow(ground_at, ground_at.y - c.y, h * 0.5, al)
	var yaw := tick() * SHIELD_TURN
	var k := lerpf(SHIELD_SWAY, 1.0, 0.5 + 0.5 * cos(yaw))
	var w := h * 0.4 * k
	var pts := PackedVector2Array([c + Vector2(-w, -h * 0.5), c + Vector2(w, -h * 0.5), c + Vector2(w, -h * 0.05),
		c + Vector2(w * 0.55, h * 0.3), c + Vector2(0, h * 0.5), c + Vector2(-w * 0.55, h * 0.3), c + Vector2(-w, -h * 0.05)])
	var base := Color(colors[0], 1.0)
	# A thick slab, curved (a ridge down the middle): the left half lit, the right half shaded, a bright rim.
	thick(pts, side_vec(maxf(h * SHIELD_DEPTH, 4.0)), base, al, 2.5, false)
	var lit := PackedVector2Array([c + Vector2(-w, -h * 0.5), c + Vector2(0, -h * 0.46), c + Vector2(0, h * 0.5),
		c + Vector2(-w * 0.55, h * 0.3), c + Vector2(-w, -h * 0.05)])
	var dark := PackedVector2Array([c + Vector2(0, -h * 0.46), c + Vector2(w, -h * 0.5), c + Vector2(w, -h * 0.05),
		c + Vector2(w * 0.55, h * 0.3), c + Vector2(0, h * 0.5)])
	v.draw_colored_polygon(lit, Color(lit_tone(base), al))
	v.draw_colored_polygon(dark, Color(shade_tone(base), al))
	var rim := pts + PackedVector2Array([pts[0]])
	v.draw_polyline(rim, Color(colors[1], al), maxf(2.0, h * 0.04))
	var bar := maxf(2.0, h * 0.08)
	v.draw_line(c + Vector2(0, -h * 0.4), c + Vector2(0, h * 0.34), Color(colors[1], al), bar)
	v.draw_line(c + Vector2(-w * 0.6, -h * 0.18), c + Vector2(w * 0.6, -h * 0.18), Color(colors[1], al), bar)
	solid_ball(c + Vector2(0, -h * 0.1), h * 0.1, Color(colors[1], 1.0), al)


## An open book `w` wide lying tilted on its cover: a box for the cover, the pages as two lit faces that fan
## off the spine (their lit edges up), the spine ribbon in the core colour. `open` 0..1 spreads the covers.
func book(c: Vector2, w: float, colors: Array, al: float, open := 1.0, ground_at := Vector2.INF) -> void:
	if al <= 0.01 or w <= 1.0:
		return
	if ground_at.is_finite():
		drop_shadow(ground_at, ground_at.y - c.y, w * 0.45, al)
	var half := w * 0.5 * clampf(open, 0.15, 1.0)
	var depth := w * BOOK_DEPTH
	var thickness := w * BOOK_THICK
	var yaw := sin(tick() * BOOK_TURN) * BOOK_SWAY
	solid_box(c + Vector2(0, thickness), half * 2.0 + w * 0.06, depth + w * 0.06, thickness, Color(colors[0], 1.0), al, yaw)
	var pages := Color(style().bone, 1.0)
	for side in [-1.0, 1.0]:
		var lift := Vector2(0, -thickness - w * BOOK_FAN * clampf(open, 0.0, 1.0))
		var quad := PackedVector2Array()
		for p in [Vector2(0, -0.5), Vector2(side, -0.5), Vector2(side, 0.5), Vector2(0, 0.5)]:
			var q := Vector2(p.x * half, p.y * depth).rotated(yaw)
			var up := lift if absf(p.x) > 0.5 else Vector2.ZERO
			quad.append(c + Vector2(q.x, q.y * ArenaView.Y_SCALE) + up + Vector2(0, thickness))
		var tone := lit_tone(pages) if side < 0.0 else pages
		v.draw_colored_polygon(quad, Color(tone, al))
		v.draw_polyline(quad, Color(style().ink, 0.8 * al), 2.0)
		for line in 2:
			var t := 0.3 + 0.35 * line
			v.draw_line(quad[0].lerp(quad[3], t).lerp(quad[1].lerp(quad[2], t), 0.18),
				quad[0].lerp(quad[3], t).lerp(quad[1].lerp(quad[2], t), 0.82), Color(colors[0], 0.7 * al), 1.5)
	v.draw_line(c + Vector2(0, thickness - w * 0.02), c + Vector2(0, thickness + depth * ArenaView.Y_SCALE * 0.5), Color(colors[1], al), 3.0)


## A bell `h` tall hanging from `c` (its crown), swung `swing` radians: the lathe build of the Judgment Bell (a body
## of revolution with a bright lip over a dark mouth, lit crown, loop and clapper). A bright saturated build: the
## glow itself is the base, the lit side climbs above it. `ground_at` is the floor point for the drop shadow.
func bell(c: Vector2, h: float, colors: Array, al: float, swing := 0.0, ground_at := Vector2.INF) -> void:
	if al <= 0.01 or h <= 1.0:
		return
	var br := h * BELL_RATIO
	var s := sin(swing)
	var foot := c + Vector2(s * h, h)
	if ground_at.is_finite():
		drop_shadow(ground_at, ground_at.y - foot.y, br * 1.6, al)
	var glow: Color = colors[0]
	var base := Color.from_hsv(glow.h, minf(glow.s * BELL_SAT, 1.0), glow.v)
	var profile := []
	for p in BELL_PROFILE:
		profile.append(Vector2(p.x * br, p.y * h))
	var open := BELL_OPEN * clampf(s * 3.0, -1.0, 1.0)
	solid_ball(foot + Vector2(-s * BELL_THROW * h, h * BELL_CLAPPER_DROP), h * BELL_CLAPPER_R, base, al)
	solid_lathe(foot, profile, base, al, Vector2(-s, open * 0.6), open, true, true, BELL_SEAMS)
	solid_pillar(c + Vector2(0, 1), h * BELL_LOOP_RISE * 0.6, h * 0.07, base, al)
	solid_loop(c - Vector2(0, h * BELL_LOOP_RISE), h * 0.13, h * 0.17, swing * 1.5, maxf(2.5, h * 0.06),
		Color(colors[1], 1.0).lerp(base, 0.35), al)


## A feather of `length` from `c` along `ang`: a blade with a lit and a shaded facet and a core quill.
func feather(c: Vector2, length: float, ang: float, colors: Array, al: float) -> void:
	if al <= 0.01 or length <= 1.0:
		return
	var d := Vector2.from_angle(ang)
	solid_blade(c, c + d * length, length * 0.46, Color(colors[0], 1.0), al)
	band_line(c, c + d * length * 0.92, Color(colors[1], al), 2.0, 1.5, 0.5)


## A music note `s` tall: a ball head, a post for the stem and a blade for the flag, with a drop shadow when it
## floats over `ground_at`.
func note(c: Vector2, s: float, colors: Array, al: float, ground_at := Vector2.INF) -> void:
	if al <= 0.01:
		return
	if ground_at.is_finite():
		drop_shadow(ground_at, ground_at.y - c.y, s * 0.4, al)
	var stem := Color(colors[0], 1.0)
	solid_post(c + Vector2(s * 0.16, 0), s, maxf(3.0, s * 0.12), stem, al)
	var top := c + Vector2(s * 0.16, -s)
	solid_blade(top, top + Vector2(s * 0.38, s * 0.34), s * 0.16, stem, al)
	solid_ball(c, s * 0.2, Color(colors[1], 1.0), al)


## An open hand `s` long pointing along `ang` (screen): a box palm lying flat with four blade fingers fanned
## along the same floor direction, lit on top, the thumb off to one side.
func palm(c: Vector2, s: float, ang: float, colors: Array, al: float, ground_at := Vector2.INF) -> void:
	if al <= 0.01 or s <= 1.0:
		return
	if ground_at.is_finite():
		drop_shadow(ground_at, ground_at.y - c.y, s * 0.5, al)
	var d := Vector2.from_angle(ang)
	var fd := Vector2(d.x, d.y / ArenaView.Y_SCALE).normalized()
	var across := fd.orthogonal()
	var col := Color(colors[0], 1.0)
	var rise := s * PALM_RISE
	solid_box(c + Vector2(0, rise), s * 0.4, s * 0.56, rise, col, al, fd.angle())
	var lift := Vector2(0, -rise)
	var order := [0, 3, 1, 2]
	for k in order:
		var side := (float(k) - 1.5) * s * 0.17
		var len := s * (0.58 if k == 1 or k == 2 else 0.46)
		var f0 := c + lift + _flat(fd * s * 0.18 + across * side)
		var mid := f0 + _flat(fd * len * 0.5)
		solid_box(mid + Vector2(0, rise * 0.7), len, s * 0.15, rise * 0.8, col, al, fd.angle())
		solid_ball(f0 + _flat(fd * len) + Vector2(0, rise * 0.1), s * 0.075, col, al, false)
	var thumb := c + lift + _flat(fd * -s * 0.02 + across * s * 0.3)
	solid_box(thumb + _flat(fd * s * 0.1 + across * s * 0.09) + Vector2(0, rise * 0.7), s * 0.3, s * 0.15, rise * 0.8, col, al, (fd + across * 0.6).angle())


## A lotus of `r` radius opened `open` 0..1 standing on `c`: petals as blades round a floor ellipse leaning out and
## up, the far ones first.
func lotus(c: Vector2, r: float, colors: Array, al: float, open := 1.0) -> void:
	if al <= 0.01 or r <= 1.0:
		return
	var o := clampf(open, 0.2, 1.0)
	for near in 2:
		for k in LOTUS_PETALS:
			var ang := TAU * k / LOTUS_PETALS
			if (sin(ang) >= 0.0) != (near == 1):
				continue
			var d := Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE)
			var root := c + d * r * 0.2
			var tip: Vector2 = c + d * r * (0.25 + 0.6 * o) - Vector2(0, r * (1.0 - 0.35 * o) * (0.8 + 0.2 * noise(k, 17)))
			solid_blade(root, tip, r * 0.36, Color(colors[0], 1.0).lerp(Color(colors[1], 1.0), 0.25 * near), al)


## A wavering wisp of smoke or incense rising from `base`, `h` tall: soft balls that grow and fade as they climb.
func wisp(base: Vector2, h: float, colors: Array, al: float, seed: int) -> void:
	if al <= 0.01 or h <= 1.0:
		return
	for k in WISP_PUFFS:
		var u := float(k) / (WISP_PUFFS - 1)
		var p := base + Vector2(sin(tick() * 0.12 + seed * 1.3 + u * 4.0) * 7.0 * u, -h * u)
		solid_ball(p, 2.5 + 3.5 * u, Color(colors[1], 0.8 * (1.0 - 0.5 * u)), al, false)


## A burst of `n` small blade spikes round `c` from `r0` to `r1`, in a floor-parallel ring.
func spikes(c: Vector2, r0: float, r1: float, n: int, colors: Array, al: float, turn := 0.0) -> void:
	for near in 2:
		for k in n:
			var ang := turn + TAU * k / n
			if (sin(ang) >= 0.0) != (near == 1):
				continue
			var d := Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE)
			solid_blade(c + d * r0, c + d * r1, maxf(3.0, (r1 - r0) * 0.3), Color(colors[1], 1.0), al)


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


## A floor-plane screen offset: x as it is, y squashed by the camera.
func _flat(p: Vector2) -> Vector2:
	return Vector2(p.x, p.y * ArenaView.Y_SCALE)


## A jagged strip through `pts` (screen points), `width` wide at the top and thinner toward the end: one inked
## polygon (`ink`) or a plain bright core. For bolts, lashes and rays of light.
func bolt_strip(pts: Array, width: float, col: Color, al: float, ink := true) -> void:
	if al <= 0.01 or pts.size() < 2:
		return
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in pts.size():
		var d: Vector2 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var w := width * 0.5 * (1.0 - 0.6 * float(i) / (pts.size() - 1))
		left.append(pts[i] + d.orthogonal() * w)
		right.append(pts[i] - d.orthogonal() * w)
	right.reverse()
	left.append_array(right)
	if ink:
		inked(left, Color(col, al), 2.5)
	else:
		v.draw_colored_polygon(left, Color(col, al))


## A bank of cloud: a flat dark belly, two rows of big overlapping shaded puffs above it (the upper row lighter),
## `w` wide at `c` (the belly's middle), `base` the cloud's tone, a glow in the belly (the run's core colour).
func cloud_bank(c: Vector2, w: float, open: float, base: Color, colors: Array, al: float, puffs := 9, puff := 0.15) -> void:
	if al <= 0.01 or open <= 0.01:
		return
	var dark := base.lerp(Color(colors[0]), CLOUD_TINT)
	var half := w * 0.5 * (0.6 + 0.4 * open)
	var pr := w * puff
	for row in 2:
		var n := puffs - row * 3
		for k in n:
			var t := (float(k) + 0.5) / n
			var hump := 1.0 - pow(absf(t - 0.5) * 2.0, 2.0)
			var x := lerpf(-half, half, t) * (1.0 - 0.2 * row)
			var size := pr * (0.7 + 0.5 * hump) * (0.9 + 0.2 * noise(k + row * 9, 61))
			var y := -row * pr * 0.8 - size * 0.4
			var tone := dark.lerp(Color(colors[1]), 0.05 + 0.25 * row)
			solid_ball(c + Vector2(x, y), size, Color(tone, 1.0), al)
	var belly := PackedVector2Array([c + Vector2(-half * 1.05, -pr * 0.55), c + Vector2(half * 1.05, -pr * 0.55),
		c + Vector2(half * 0.95, pr * 0.05), c + Vector2(-half * 0.95, pr * 0.05)])
	v.draw_colored_polygon(belly, Color(dark.darkened(0.12), al))
	v._facet(c + Vector2(0, -pr * 0.25), half * 0.55, Color(colors[1], 0.4 * al * open))
