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
const GATE_AHEAD := 90.0
const GATE_RADIUS := {4: 70.0, 5: 92.0}
## A beast emblem's half size by rung, how high it stands over the gate at the end of the startup, how far
## apart beasts stand, ticks of the leap, its arc's height and how far it flies with no familiar to go to.
const BEAST_SIZE := {4: 46.0, 5: 60.0}
const RISE_HEIGHT := 70.0
const BEAST_SPREAD := 0.95
const LEAP_TICKS := 24
const LEAP_ARC := 80.0
const LEAP_DEFAULT := 220.0
## Standing pieces of the gate: trees, lanterns, shelves (heights in px); the moon over the gate.
const TREE_HEIGHT := 110.0
const TREES := 6
const LANTERN_HEIGHT := 70.0
const LANTERNS := 4
const SHELF_HEIGHT := 120.0
const SHELF_WIDTH := 46.0
const MOON_HEIGHT := 230.0
const MOON_RADIUS := 34.0
## The rift: how many jagged points, how deep the jags go.
const RIFT_POINTS := 14
const RIFT_JAG := 0.35
## The book gate: a page's width as a share of the gate radius.
const BOOK_SHARE := 0.62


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
	return float(GATE_RADIUS.get(int(run.rung), 70.0))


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
		var size: float = float(BEAST_SIZE.get(int(run.rung), 34.0)) * float(vk(run, "size", 1.0))
		for k in kinds.size():
			shadow(_beast_foot(run, k, kinds.size()), size * 0.7 * ease_out(startup_share(run)), al)
	if &"moon" in vk(run, "extra", []):
		light_pool(c, _radius(run) * 1.3, Color(style().bone), al)
	match gate:
		&"circle":
			v._draw_rune(c, r, colors, al, tick())
			var pts := PackedVector2Array()
			for k in 5:
				pts.append(Vector2.from_angle(-PI * 0.5 + TAU * (k * 2 % 5) / 5.0 + tick() * 0.01) * r * 0.95)
			var star := floor_poly(c, pts)
			star.append(star[0])
			band_polyline(star, Color(colors[0], al), 3.0)
		&"book":
			floor_arc(c, r, 0.0, TAU, Color(colors[0], al), 3.0)
			# The book lies open on the floor, its pages squashed with it.
			var w := r * BOOK_SHARE
			for side: float in [-1.0, 1.0]:
				var pg := floor_poly(c, PackedVector2Array([Vector2(0, -w * 0.8), Vector2(side * w, -w * 0.9),
					Vector2(side * w, w * 0.8), Vector2(0, w * 0.9)]))
				inked(pg, Color(style().bone, al), 3.0)
				for n in 4:
					var y := -w * 0.55 + w * 0.36 * n
					band_line(ground(c, Vector2(side * w * 0.15, y)), ground(c, Vector2(side * w * 0.8, y - 4.0)),
						Color(colors[0], al), 2.0, 1.0, 0.4)
		&"grove":
			floor_arc(c, r, 0.0, TAU, Color(colors[0], al), 4.0)
			for k in 7:
				var d := Vector2.from_angle(TAU * k / 7.0 + 0.3)
				var root := PackedVector2Array([ground(c, d * r * 0.2), ground(c, d.rotated(0.25) * r * 0.6),
					ground(c, d.rotated(-0.1) * r * 1.05)])
				band_polyline(root, Color(colors[1], al), 3.0)
		&"night":
			v.draw_set_transform(c, 0.0, Vector2(1.0, ArenaView.Y_SCALE))
			v.draw_circle(Vector2.ZERO, r, Color(style().void_color, 0.75 * al))
			v.draw_set_transform(Vector2.ZERO)
			floor_arc(c, r, 0.0, TAU, Color(colors[0], al), 3.0)
			floor_arc(c, r * 0.7, tick() * 0.02, tick() * 0.02 + PI * 1.2, Color(colors[1], 0.7 * al), 1.5, 2.0)
		&"rift":
			var pts := PackedVector2Array()
			for k in RIFT_POINTS:
				var ang := TAU * k / RIFT_POINTS
				var jag := 1.0 - RIFT_JAG * noise(int(run.seed) + k, 9) * float(k % 2)
				pts.append(Vector2.from_angle(ang) * r * jag * Vector2(1.0, 0.6))
			var rift := floor_poly(c, pts)
			inked(rift, Color(style().void_color, 0.9 * al), 4.0)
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
					shadow(foot, 16.0, al)
					band_line(foot, foot - Vector2(0, h * 0.55), Color(ink.lerp(colors[0], 0.3), al), 7.0)
					var crown := PackedVector2Array([foot - Vector2(0, h), foot + Vector2(h * 0.24, -h * 0.4),
						foot + Vector2(-h * 0.24, -h * 0.4)])
					inked(crown, Color(ink.lerp(colors[0], 0.5), 0.95 * al), 3.0)
			&"lanterns":
				for k in LANTERNS:
					var d := Vector2.from_angle(TAU * (k + 0.25) / LANTERNS)
					var foot := ground(c, d * r * 1.1)
					if behind(foot, feet) != back:
						continue
					var h := LANTERN_HEIGHT * o
					shadow(foot, 10.0, al)
					band_line(foot, foot - Vector2(0, h), Color(ink.lerp(colors[0], 0.35), al), 4.0)
					var top := foot - Vector2(0, h)
					var lamp := PackedVector2Array([top + Vector2(-9, 0), top + Vector2(9, 0), top + Vector2(7, 18),
						top + Vector2(-7, 18)])
					facet(top + Vector2(0, 9), 16.0, Color(colors[0], 0.3 * al))
					inked(lamp, Color(colors[1], al), 2.5)
			&"shelves":
				# Two bookcases stand behind the gate, left and right.
				for side: float in [-1.0, 1.0]:
					var foot := ground(c, Vector2(side * r * 0.9, -r * 0.7))
					if behind(foot, feet) != back:
						continue
					var h := SHELF_HEIGHT * o
					shadow(foot, SHELF_WIDTH * 0.8, al)
					var box := PackedVector2Array([foot + Vector2(-SHELF_WIDTH * 0.5, 0), foot + Vector2(SHELF_WIDTH * 0.5, 0),
						foot + Vector2(SHELF_WIDTH * 0.5, -h), foot + Vector2(-SHELF_WIDTH * 0.5, -h)])
					inked(box, Color(ink.lerp(colors[0], 0.35), al), 3.0)
					for n in 4:
						var y := -h * (0.2 + 0.22 * n)
						v.draw_line(foot + Vector2(-SHELF_WIDTH * 0.42, y), foot + Vector2(SHELF_WIDTH * 0.42, y),
							Color(colors[1], al), 2.0)
						for b in 4:
							var x := -SHELF_WIDTH * 0.36 + SHELF_WIDTH * 0.24 * b
							v.draw_line(foot + Vector2(x, y), foot + Vector2(x, y - h * 0.16), Color(colors[0], al), 4.0)
			&"perch", &"bench":
				var foot := ground(c, Vector2(0, -r * 0.35))
				if behind(foot, feet) != back:
					continue
				var h := RISE_HEIGHT * o
				var w := r * 1.1
				shadow(foot, w * 0.6, al)
				if StringName(extra) == &"bench":
					# The judge's bench: a raised desk, and a gavel standing on it.
					var desk := PackedVector2Array([foot + Vector2(-w * 0.5, 0), foot + Vector2(w * 0.5, 0),
						foot + Vector2(w * 0.5, -h * 0.75), foot + Vector2(-w * 0.5, -h * 0.75)])
					inked(desk, Color(ink.lerp(colors[0], 0.4), al), 3.0)
					v.draw_line(foot + Vector2(-w * 0.45, -h * 0.6), foot + Vector2(w * 0.45, -h * 0.6), Color(colors[1], al), 2.0)
					var g := foot + Vector2(w * 0.32, -h * 0.75)
					band_line(g, g + Vector2(-14, -26), Color(colors[1], al), 4.0)
					inked(PackedVector2Array([g + Vector2(-26, -34), g + Vector2(-6, -18), g + Vector2(-1, -24),
						g + Vector2(-21, -40)]), Color(colors[0], al), 2.5)
				else:
					# The perch: a forked branch on two posts.
					for side: float in [-1.0, 1.0]:
						band_line(foot + Vector2(side * w * 0.4, 0), foot + Vector2(side * w * 0.4, -h), Color(ink.lerp(colors[0], 0.4), al), 5.0)
					band_line(foot + Vector2(-w * 0.55, -h), foot + Vector2(w * 0.55, -h - 6.0), Color(ink.lerp(colors[0], 0.5), al), 7.0)


func _moon(run: Dictionary, al: float) -> void:
	if not (&"moon" in vk(run, "extra", [])):
		return
	var c := _gate(run)
	var o := _open(run)
	var spot := c - Vector2(0, MOON_HEIGHT)
	var r := MOON_RADIUS * (0.6 + 0.4 * o)
	facet(spot, r * 1.6, Color(style().bone, 0.18 * al))
	v.draw_circle(spot, r + 3.0, Color(style().ink, 0.8 * al))
	v.draw_circle(spot, r, Color(style().bone, al))
	v.draw_circle(spot + Vector2(r * 0.35, -r * 0.1), r * 0.25, Color(style().grace_pale.darkened(0.15), al))


# --- The beasts ---

func _beasts(run: Dictionary, al: float) -> void:
	var kinds: Array = vk(run, "beasts", [&"wolf"])
	var c := _gate(run)
	var a: ActionData = run.action
	var colors: Array = run.colors
	var size: float = float(BEAST_SIZE.get(int(run.rung), 34.0)) * float(vk(run, "size", 1.0))
	var at := at_now(run)
	var rise := ease_out(startup_share(run)) if int(run.ended) < 0 else 1.0
	var since_loose := at - a.startup
	var targets := live(run)
	var dir_x := 1.0 if screen_dir(int(run.facing)).x >= 0.0 else -1.0
	var n := kinds.size()
	for k in n:
		var kind := StringName(kinds[k])
		var foot := _beast_foot(run, k, n)
		var perch := foot - Vector2(0, (RISE_HEIGHT + size) * rise)
		if since_loose < 0:
			# Rising out of the gate, standing over it (its shadow is on the floor, in _floor).
			stand(foot, func(): beast(kind, perch, size * (0.4 + 0.6 * rise), dir_x, colors, al * rise))
			continue
		var u := clampf(float(since_loose) / LEAP_TICKS, 0.0, 1.0)
		if u >= 1.0:
			continue
		var to := foot + screen_dir(int(run.facing)) * Vector2(1.0, ArenaView.Y_SCALE) * LEAP_DEFAULT
		if targets.size() > 0:
			to = to_screen(targets[k % targets.size()].pos)
		var ground_pt := foot.lerp(to, ease_out(u))
		var height := (RISE_HEIGHT + size) * (1.0 - u) + LEAP_ARC * sin(PI * u)
		var face := 1.0 if to.x >= foot.x else -1.0
		stand(ground_pt, func():
			shadow(ground_pt, size * 0.7 * (1.0 - 0.4 * u), al)
			beast(kind, ground_pt - Vector2(0, height), size * (1.0 - 0.45 * u), face, colors, al * (1.0 - u * u),
				-0.3 * face * sin(PI * u)))
		if since_loose == 0 and k == 0:
			light(c, _radius(run) * 2.0, colors[0])


## Where beast k of n stands on the gate (screen, floor).
func _beast_foot(run: Dictionary, k: int, n: int) -> Vector2:
	var spread := (float(k) - (n - 1) * 0.5) * BEAST_SPREAD * _radius(run) * 2.0 / maxf(n, 1)
	return ground(_gate(run), Vector2(spread, (k % 2) * 14.0))
