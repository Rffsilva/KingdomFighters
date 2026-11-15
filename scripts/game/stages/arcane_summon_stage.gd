extends ArcaneStage
## The arcane summons (Apocalypse Dragon, the owls, the packs, the night parade, the serpents, the
## Summoning Circle): a gate opens on the floor ahead of the caster through the startup (a magic circle, an
## open book with its shelves, a grove of trees, a night pool with lanterns, a rift in the stone) and the
## summoned beasts rise out of it as great emblems standing on it; when the familiars are loosed the emblems
## leap from the gate toward them, their shadows running across the floor; the gate closes in the after.
## Variant keys (group_arcane.gd VARIANTS): gate, beasts (kinds in order), extra (moon, perch, bench,
## lanterns, shelves, trees), size (times the rung's size).

const LOOK := &"arcane_summon"
const AFTER_TICKS := 80
## The gate's back and front standing halves sort this many px behind and in front of its centre.
const GATE_SORT := 2.0
## The gate: its centre this far ahead of the caster, its radius by rung.
const GATE_AHEAD := 45.0
## The gate and the beasts stay within the hit's half width plus this many px.
const GATE_SIDE_EXTRA := 14.0
const BEAST_SIDE_EXTRA := 0.0
## Beasts spread along the facing (the hit is long), and only this share of the spread sideways.
const SIDE_SPREAD_SHARE := 0.3
const GATE_RADIUS := {4: 56.0, 5: 66.0}
## A beast emblem's half size by rung, how high it stands over the gate at the end of the startup, how far
## apart beasts stand, ticks of the leap, its arc's height and how far it flies with no familiar to go to.
const BEAST_SIZE := {4: 42.0, 5: 50.0}
const RISE_HEIGHT := 40.0
const BEAST_SPREAD := 1.3
const LEAP_TICKS := 24
const LEAP_ARC := 80.0
const LEAP_DEFAULT := 220.0
## Standing pieces of the gate: trees, lanterns, shelves (heights in px); the moon over the gate.
## A landed beast: how high its centre stands (share of its size) and how big it stays (share).
const STAY_LIFT := 0.7
const STAY_SHARE := 0.8
## Creature kit (rollout): a ground beast's hover over the gate while it rises, a flier's hover over its familiar, how far
## the beasts stagger back and in depth on the target, how deep they stand on the gate.
const PERCH_LIFT := 12.0
const FLIER_STAY_LIFT := 18.0
const LAND_BACK := 0.35
const LAND_DEPTH := 0.7
const GATE_DEPTH := 0.45
## A serpent beast: path points, S waves, how it climbs at the head, its width (share of size), how high it rears rising and standing.
const WYRM_POINTS := 14
const WYRM_WAVES := 2.0
const WYRM_REAR_POW := 2.4
const WYRM_WIDTH := 0.38
const WYRM_RISE := 1.5
const WYRM_REAR_STAY := 2.7
## A standing serpent's tail sits this share of the way from its gate toward the target, so the body coils there and the neck rises over it.
## A dragon's body is this many times a serpent's width and rears this share as high (a big winged body, not a thin neck).
const DRAGON_WIDTH := 1.3
const WING_SPREAD := 2.4
const WING_SIDE_EXTRA := 0.0
const DRAGON_REAR := 0.5
const WYRM_TAIL_SHARE := 0.6
## How much of the standing neck is the climb (px share of size).
const WYRM_STAND_CLIMB := 1.0
const TREE_HEIGHT := 110.0
const TREES := 6
const LANTERN_HEIGHT := 70.0
const LANTERNS := 4
const SHELF_HEIGHT := 120.0
const SHELF_WIDTH := 46.0
const MOON_HEIGHT := 200.0
const MOON_TINT := 0.35
const MOON_RADIUS := 56.0
## The rift: how many jagged points, how deep the jags go.
const RIFT_POINTS := 14
const RIFT_JAG := 0.35
## The book gate: a page's width as a share of the gate radius, the cover's and a page's thickness (px).
const BOOK_SHARE := 0.62
const BOOK_DEPTH := 5.0
const PAGE_DEPTH := 2.5
## A grove root's rise off the floor, the night pool's depth, the rift's depth (px).
const ROOT_RISE := 3.0
const POOL_DEPTH := 10.0
const RIFT_DEPTH := 14.0
## Standing pieces: a tree's crown layers, the lantern box, the shelf's depth.
const TREE_TIERS := 3
const LAMP_SIZE := 16.0
const SHELF_DEPTH := 16.0


func after_ticks() -> int:
	return AFTER_TICKS


## Keeps the shared projectile look (SkillStage.keep_projectiles): the familiars keep their own models: the emblems leap toward them, not over them.
func keep_projectiles() -> bool:
	return true


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super.start(run, sim, i, f)
	var dir := Vector2(Facing.VECTORS[f.facing]) / Facing.SCALE
	run.gate = f.pos + Vector2i(dir * GATE_AHEAD * CombatSim.UNITS_PER_PX)


func _gate(run: Dictionary) -> Vector2:
	return to_screen(run.gate)


func _radius(run: Dictionary) -> float:
	var r := float(GATE_RADIUS.get(int(run.rung), 70.0))
	if int(hit(run).kind) != HitShape.Kind.NONE:
		r = minf(r, hit_half(run) + GATE_SIDE_EXTRA)
	return r


## A beast emblem's half size, no wider than the hit plus the free margin.
func _beast_size(run: Dictionary) -> float:
	var s: float = float(BEAST_SIZE.get(int(run.rung), 34.0)) * float(vk(run, "size", 1.0))
	if int(hit(run).kind) != HitShape.Kind.NONE:
		s = minf(s, hit_half(run) + BEAST_SIDE_EXTRA)
	return s


## 0 to 1: the gate opening through the startup, 1 open, then closing through the after.
func _open(run: Dictionary) -> float:
	if int(run.ended) >= 0:
		return clampf(1.0 - float(since_end(run)) / float(AFTER_TICKS - AFTER_FADE + 10), 0.0, 1.0)
	return ease_out(startup_share(run))


func draw_floor(run: Dictionary, al: float) -> void:
	_floor(run, al)


## The gate's standing pieces (back and front halves) and the beasts sort with every fighter.
func standing(run: Dictionary, al: float) -> void:
	if int(run.ended) < 0:
		var c := _gate(run)
		var feet := to_screen(run.pos)
		stand(c - Vector2(0, GATE_SORT), func(): _standing(run, feet, al, true))
		stand(c + Vector2(0, GATE_SORT), func(): _standing(run, feet, al, false))
	_beasts(run, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	_floor(run, al)


func draw_air(run: Dictionary, al: float) -> void:
	_moon(run, al)


# --- The gate on the floor ---

func _floor(run: Dictionary, al: float) -> void:
	var c := _gate(run)
	var r := _radius(run) * _open(run)
	if r < 2.0:
		return
	var colors: Array = run.colors
	var gate: StringName = vk(run, "gate", &"circle")
	wash(c, r * 1.15, Color(colors[0], 0.2 * al))
	if int(run.ended) < 0 and int(run.at) < (run.action as ActionData).startup:
		var kinds: Array = vk(run, "beasts", [&"wolf"])
		var size: float = _beast_size(run)
		for k in kinds.size():
			shadow(_beast_foot(run, k, kinds.size()), size * 0.7 * ease_out(startup_share(run)), al)
	if &"moon" in vk(run, "extra", []):
		light_pool(c, _radius(run) * 1.3, Color(style().bone), al)
	match gate:
		&"circle":
			seal_circle(c, r, colors, al, tick(), 0, 5)
		&"book":
			seal_circle(c, r, colors, al, tick(), 0, 0)
			# The book lies open on the plate: a cover slab, two page slabs with an edge, text on them.
			var w := r * BOOK_SHARE
			var cover := style().ink.lerp(colors[0], 0.7)
			var rim := PackedVector2Array([Vector2(-w - 6, -w * 0.9 - 6), Vector2(w + 6, -w * 0.9 - 6), Vector2(w + 6, w * 0.9 + 6),
				Vector2(-w - 6, w * 0.9 + 6)])
			thick(floor_poly(c - Vector2(0, SEAL_PLATE), rim), Vector2(0, BOOK_DEPTH), cover, al)
			for side: float in [-1.0, 1.0]:
				var top := c - Vector2(0, SEAL_PLATE + BOOK_DEPTH)
				var pg := floor_poly(top, PackedVector2Array([Vector2(side * 2.0, -w * 0.8), Vector2(side * w, -w * 0.9),
					Vector2(side * w, w * 0.8), Vector2(side * 2.0, w * 0.9)]))
				thick(pg, Vector2(0, PAGE_DEPTH), style().bone if side < 0.0 else style().bone.lerp(shade_tone(style().bone), 0.4), al, 2.0)
				for n in 4:
					var y := -w * 0.55 + w * 0.36 * n
					band_line(ground(top, Vector2(side * w * 0.15, y)), ground(top, Vector2(side * w * 0.8, y - 4.0)),
						Color(colors[0], al), 2.0, 1.0, 0.4)
		&"grove":
			solid_ring(c, r, 5.0, Color(colors[0], 1.0), al)
			for k in 7:
				var d := Vector2.from_angle(TAU * k / 7.0 + 0.3)
				var root := PackedVector2Array([ground(c, d * r * 0.2), ground(c, d.rotated(0.25) * r * 0.6),
					ground(c, d.rotated(-0.1) * r * 1.05)])
				# A root: a raised cord with its shadow under it and a lit top.
				v.draw_polyline(root, Color(style().ink, 0.5 * al), 6.0)
				var up := PackedVector2Array()
				for q in root:
					up.append(q - Vector2(0, ROOT_RISE))
				band_polyline(up, Color(style().ink.lerp(colors[1], 0.55), al), 4.0)
				v.draw_polyline(up, Color(lit_tone(colors[1]), 0.7 * al), 1.5)
		&"night":
			floor_pit(c, r, r * ArenaView.Y_SCALE, POOL_DEPTH, style().void_color.lerp(colors[0], 0.5), al)
			solid_ring(c, r, 4.0, Color(colors[0], 1.0), al)
			floor_arc(c, r * 0.7, tick() * 0.02, tick() * 0.02 + PI * 1.2, Color(colors[1], 0.7 * al), 1.5, 2.0)
		&"rift":
			var pts := PackedVector2Array()
			for k in RIFT_POINTS:
				var ang := TAU * k / RIFT_POINTS
				var jag := 1.0 - RIFT_JAG * noise(int(run.seed) + k, 9) * float(k % 2)
				pts.append(Vector2.from_angle(ang) * r * jag * Vector2(1.0, 0.6))
			var rift := floor_poly(c, pts)
			# A cut in the stone: a lit wall on the far side, the void below it, a bright lip.
			inked(rift, Color(style().ink.lerp(colors[0], 0.55), al), 4.0)
			var low := PackedVector2Array()
			for q in rift:
				low.append(q + Vector2(0, RIFT_DEPTH))
			for part in Geometry2D.intersect_polygons(rift, low):
				v.draw_colored_polygon(part, Color(style().void_color.lerp(colors[0], 0.35), 0.8 * al))
			var lip := rift.duplicate()
			lip.append(rift[0])
			v.draw_polyline(lip, Color(colors[0], al), 2.5)
			for k in 5:
				var d := Vector2.from_angle(TAU * k / 5.0 + 0.4)
				band_line(ground(c, d * r * 0.95), ground(c, d * r * 1.45), Color(colors[0], 0.8 * al), 2.0)


# --- Standing pieces (trees, lanterns, shelves, perch, bench): back ones under the caster, front ones over ---

func _standing(run: Dictionary, feet: Vector2, al: float, back: bool) -> void:
	var c := _gate(run)
	var r := _radius(run)
	var o := _open(run)
	if o <= 0.02:
		return
	var colors: Array = run.colors
	var ink: Color = style().ink
	for extra in vk(run, "extra", []):
		match StringName(extra):
			&"trees":
				for k in TREES:
					var d := Vector2.from_angle(TAU * (k + 0.5) / TREES)
					var foot := ground(c, d * r * 1.15)
					if behind(foot, feet) != back:
						continue
					var h := TREE_HEIGHT * o * (0.8 + 0.4 * noise(k, 21))
					cast(foot, h * 0.3, h, al)
					solid_post(foot, h * 0.5, 9.0, Color(ink.lerp(colors[0], 0.3), 1.0), al)
					for tier in TREE_TIERS:
						var tf := float(tier) / TREE_TIERS
						solid_cone(foot - Vector2(0, h * (0.25 + 0.25 * tf)), h * (0.5 - 0.12 * tf), h * (0.5 - 0.14 * tf),
							Color(ink.lerp(colors[0], 0.5 + 0.1 * tf), 1.0), al)
			&"lanterns":
				for k in LANTERNS:
					var d := Vector2.from_angle(TAU * (k + 0.25) / LANTERNS)
					var foot := ground(c, d * r * 1.1)
					if behind(foot, feet) != back:
						continue
					var h := LANTERN_HEIGHT * o
					cast(foot, 8.0, h + LAMP_SIZE, al)
					solid_post(foot, h, 5.0, Color(ink.lerp(colors[0], 0.35), 1.0), al)
					var top := foot - Vector2(0, h)
					facet(top - Vector2(0, LAMP_SIZE * 0.5), LAMP_SIZE * 1.6, Color(colors[0], 0.3 * al))
					solid_box(top, LAMP_SIZE, LAMP_SIZE, LAMP_SIZE, Color(colors[1], 1.0), al)
			&"shelves":
				# Two bookcases stand behind the gate, left and right.
				for side: float in [-1.0, 1.0]:
					var foot := ground(c, Vector2(side * r * 0.9, -r * 0.7))
					if behind(foot, feet) != back:
						continue
					var h := SHELF_HEIGHT * o
					cast(foot, SHELF_WIDTH * 0.8, h, al)
					solid_box(foot, SHELF_WIDTH, SHELF_DEPTH, h, ink.lerp(colors[0], 0.35), al)
					var face := foot + Vector2(0, SHELF_DEPTH * ArenaView.Y_SCALE * 0.5)
					for n in 4:
						var y := -h * (0.2 + 0.22 * n)
						v.draw_line(face + Vector2(-SHELF_WIDTH * 0.42, y), face + Vector2(SHELF_WIDTH * 0.42, y),
							Color(colors[1], al), 2.0)
						for b in 4:
							var x := -SHELF_WIDTH * 0.36 + SHELF_WIDTH * 0.24 * b
							v.draw_line(face + Vector2(x, y), face + Vector2(x, y - h * 0.16), Color(colors[0], al), 4.0)
			&"perch", &"bench":
				var foot := ground(c, Vector2(0, -r * 0.35))
				if behind(foot, feet) != back:
					continue
				var h := RISE_HEIGHT * o
				var w := r * 1.1
				cast(foot, w * 0.6, h, al)
				if StringName(extra) == &"bench":
					# The judge's bench: a raised desk, and a gavel standing on it.
					solid_box(foot, w, w * 0.3, h * 0.75, ink.lerp(colors[0], 0.4), al)
					v.draw_line(foot + Vector2(-w * 0.45, -h * 0.5), foot + Vector2(w * 0.45, -h * 0.5), Color(colors[1], al), 2.0)
					var g := foot + Vector2(w * 0.32, -h * 0.75)
					solid_post(g, 26.0, 4.0, Color(colors[1], 1.0), al)
					solid_box(g - Vector2(0, 26.0), 18.0, 8.0, 10.0, Color(colors[0], 1.0), al, 0.5)
				else:
					# The perch: a forked branch on two posts.
					for side: float in [-1.0, 1.0]:
						solid_post(foot + Vector2(side * w * 0.4, 0), h, 6.0, ink.lerp(colors[0], 0.4), al)
					solid_blade(foot + Vector2(-w * 0.55, -h), foot + Vector2(w * 0.55, -h - 6.0), 8.0, ink.lerp(colors[0], 0.5), al)


func _moon(run: Dictionary, al: float) -> void:
	if not (&"moon" in vk(run, "extra", [])):
		return
	var c := _gate(run)
	var o := _open(run)
	var spot := c - Vector2(0, MOON_HEIGHT)
	var r := MOON_RADIUS * (0.6 + 0.4 * o)
	drop_shadow(c, MOON_HEIGHT, r * 1.2, al)
	# A beam of moonlight down to the gate.
	var bw := r * 0.9
	v.draw_polygon(PackedVector2Array([spot + Vector2(-bw * 0.4, 0), spot + Vector2(bw * 0.4, 0), c + Vector2(bw, 0), c + Vector2(-bw, 0)]),
		PackedColorArray([Color(style().bone, 0.3 * al), Color(style().bone, 0.3 * al), Color(style().bone, 0.04 * al), Color(style().bone, 0.04 * al)]))
	facet(spot, r * 1.6, Color(style().bone, 0.18 * al))
	solid_ball(spot, r, style().bone.lerp(run.colors[0], MOON_TINT), al)
	solid_ball(spot + Vector2(-r * 0.15, r * 0.1), r * 0.3, style().bone.lerp(run.colors[0], 0.5), al * 0.5, false)
	solid_ball(spot + Vector2(r * 0.35, -r * 0.1), r * 0.25, style().grace_pale.darkened(0.15), al, false)


# --- The beasts ---

## A serpent beast's path: tail on the gate, head where it rears; `bend` px of S sideways, `rear` px the last stretch climbs.
func _wyrm_path(tail: Vector2, head: Vector2, bend: float, rear: float, phase: float) -> PackedVector2Array:
	var span := head - tail
	var side := span.orthogonal().normalized() if span.length() > 1.0 else Vector2.RIGHT
	var pts := PackedVector2Array()
	for i in WYRM_POINTS + 1:
		var u := float(i) / WYRM_POINTS
		var wave := sin(u * PI * WYRM_WAVES + phase) * bend * sin(u * PI)
		pts.append(tail + span * u + side * wave - Vector2(0, rear * pow(u, WYRM_REAR_POW)))
	return pts


func _beasts(run: Dictionary, al: float) -> void:
	var kinds: Array = vk(run, "beasts", [&"wolf"])
	var c := _gate(run)
	var a: ActionData = run.action
	var colors: Array = run.colors
	var size: float = _beast_size(run)
	var at := at_now(run)
	var rise := ease_out(startup_share(run)) if int(run.ended) < 0 else 1.0
	var since_loose := at - a.startup
	var targets := live(run)
	var dir_x := 1.0 if screen_dir(int(run.facing)).x >= 0.0 else -1.0
	var n := kinds.size()
	var t := tick()
	for k in n:
		var kind := StringName(kinds[k])
		var foot := _beast_foot(run, k, n)
		var flier: bool = _is_flier(kind)
		var snake: bool = ArcaneStage.KIT_SERPENT.has(kind)
		var perch := foot - Vector2(0, (RISE_HEIGHT + size) * rise if flier else PERCH_LIFT * rise)
		var phase := float(k) * 1.7
		if since_loose < 0:
			# Rising out of the gate, standing over it (its shadow is on the floor, in _floor).
			if snake:
				var head := foot - Vector2(0, size * WYRM_RISE * rise)
				stand(foot, func(): StageCreatures.serpent(self, _wyrm_path(foot, head, size * 0.3, 0.0, phase + float(t) * 0.1),
					size * _wyrm_width(run, kind, size) * (0.4 + 0.6 * rise), ArcaneStage.KIT_SERPENT[kind], Color(colors[0], 1.0), al * rise))
			else:
				stand(foot, func(): beast(kind, perch, size * (0.5 + 0.5 * rise), dir_x, colors, al * rise, t + k * 7, Vector2.INF if flier else foot))
			continue
		var u := clampf(float(since_loose) / LEAP_TICKS, 0.0, 1.0)
		var to := foot + screen_dir(int(run.facing)) * Vector2(1.0, ArenaView.Y_SCALE) * minf(LEAP_DEFAULT, hit_far(run, LEAP_DEFAULT))
		if targets.size() > 0:
			to = hit_spot(run, targets[k % targets.size()].pos)
		# Beasts stagger in depth on the target so they do not stack into one mass.
		to += Vector2(-dir_x * size * LAND_BACK * float(k), (float(k) - (n - 1) * 0.5) * size * LAND_DEPTH)
		var face := 1.0 if to.x >= foot.x else -1.0
		if u >= 1.0:
			# The summoned beast stands where it landed (on its familiar) for as long as the Skill lasts.
			if targets.is_empty():
				continue
			var stay := al * _open(run)
			var bob := sin(float(t) * 0.2 + k) * 3.0
			if snake:
				var head2 := to - Vector2(0, size * WYRM_REAR_STAY * (DRAGON_REAR if kind == &"dragon" else 1.0) + bob)
				var tail2 := foot.lerp(to, WYRM_TAIL_SHARE)
				stand(to, func():
					cast(to, size * 0.6, size, stay * 0.8)
					StageCreatures.serpent(self, _wyrm_path(tail2, head2, size * 0.3, size * WYRM_STAND_CLIMB, phase + float(t) * 0.1),
						size * _wyrm_width(run, kind, size), ArcaneStage.KIT_SERPENT[kind], Color(colors[0], 1.0), stay))
			elif flier:
				var lift := size * STAY_LIFT + bob + FLIER_STAY_LIFT
				stand(to, func():
					drop_shadow(to, lift, size, stay)
					beast(kind, to - Vector2(0, lift), size * STAY_SHARE, face, colors, stay, t + k * 7, to))
			else:
				stand(to, func(): beast(kind, to, size * STAY_SHARE, face, colors, stay, t + k * 7, to + Vector2(0, bob * 0.3)))
			continue
		var ground_pt := foot.lerp(to, ease_out(u))
		var hop := LEAP_ARC * sin(PI * u)
		if snake:
			var head3 := ground_pt - Vector2(0, hop * 0.6 + size * ((WYRM_REAR_STAY * (DRAGON_REAR if kind == &"dragon" else 1.0)) * u + WYRM_RISE * (1.0 - u)))
			var tail3 := foot.lerp(ground_pt, WYRM_TAIL_SHARE * u)
			stand(ground_pt, func(): StageCreatures.serpent(self, _wyrm_path(tail3, head3, size * 0.3, size * WYRM_STAND_CLIMB * u, phase + float(t) * 0.15),
				size * _wyrm_width(run, kind, size), ArcaneStage.KIT_SERPENT[kind], Color(colors[0], 1.0), al))
		else:
			var height := ((RISE_HEIGHT + size) * (1.0 - u) if flier else 0.0) + hop
			stand(ground_pt, func():
				drop_shadow(ground_pt, height, size * 0.9, al)
				beast(kind, ground_pt - Vector2(0, height), size, face, colors, al, t + k * 7,
					Vector2.INF if flier else ground_pt))
		if since_loose == 0 and k == 0:
			light(c, _radius(run) * 2.0, colors[0])


func _wyrm_width(run: Dictionary, kind: StringName, size: float) -> float:
	var w := WYRM_WIDTH * (DRAGON_WIDTH if kind == &"dragon" else 1.0)
	if kind == &"dragon" and int(hit(run).kind) != HitShape.Kind.NONE:
		# The wings are about WING_SPREAD widths wide each side: they stay inside the hit's width.
		w = minf(w, (hit_half(run) + WING_SIDE_EXTRA) / (WING_SPREAD * size))
	return w


func _is_flier(kind: StringName) -> bool:
	return ArcaneStage.KIT_BIRD.has(kind)


## Where beast k of n stands on the gate (screen, floor): spread across it and staggered in depth.
func _beast_foot(run: Dictionary, k: int, n: int) -> Vector2:
	var spread := (float(k) - (n - 1) * 0.5) * BEAST_SPREAD * _radius(run) * 2.0 / maxf(n, 1)
	var depth := 0.0 if n < 2 else (float(k % 2) * 2.0 - 1.0) * _radius(run) * GATE_DEPTH
	var d := hit_dir(run)
	return ground(_gate(run), d * spread + d.orthogonal() * depth * SIDE_SPREAD_SHARE)
