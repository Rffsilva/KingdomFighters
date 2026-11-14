extends "res://scripts/game/stages/wild_parts.gd"
## The Druid's grove areas (The World Tree, Gaia's Wrath, Rebirth of the Grove, Wrath of the Wild) and their
## roots. Tree: roots draw out over the floor, then a colossal trunk bursts up behind the caster with a canopy
## over the arena (its shade on the floor) and leaves falling; the roots stay coiled. Spikes: rings of wooden and
## stone spikes stand up outward in waves; stumps stay. Bloom: a giant flower opens on the floor, its petals
## blast out and pollen rises; petals lie. Maelstrom: thorned vines coil inward round a wide ring while leaves
## whirl in; a bramble ring stays.

const LOOK := &"wild_grove"
const AFTER_TICKS := 150
## Roots: how many run out over the floor, their width (px).
const ROOTS := 9
const ROOT_W := 7.0
## The tree: trunk height and width (px), how far behind the caster it stands, the canopy's clumps and size,
## leaves falling through the after.
## Roots: thickness (x ROOT_W), taper toward the tip, side depth (x width), crack width (px).
const ROOT_THICK := 2.2
const ROOT_TAPER := 0.8
const ROOT_DEPTH := 0.45
const ROOT_CRACK := 2.0
const TRUNK_H := 170.0
const TRUNK_W := 46.0
const TREE_BEHIND := 34.0
const CANOPY := 9
## The whole tree is drawn at this share so its crown stays inside the screen with a margin.
const TREE_SCALE := 0.5
const CLUMP := 46.0
const LEAVES := 14
## Spikes: rings of them, spikes a ring, height and width (px).
const SPIKE_RINGS := 3
const SPIKES_PER_RING := 9
const SPIKE_H := 58.0
const SPIKE_W := 22.0
## The bloom: petals, layers, the flower's size (times the reach), pollen motes.
const BLOOM_PETALS := 10
const BLOOM_SIZE := 0.62
const POLLEN := 12
## The maelstrom: vines, their turn, thorns a vine.
const VINES := 6
const VINE_TURN := 2.6
const THORNS := 6


func after_ticks() -> int:
	return AFTER_TICKS


func _reach(run: Dictionary) -> float:
	return maxf(float(run.reach), 90.0)


## 0 to 1 through the head's startup, 1 once it struck or in a follow-up.
func _grow(run: Dictionary) -> float:
	if part(run) != &"" or int(run.ended) >= 0:
		return 1.0
	return ease_out(startup_share(run))


## Ticks since the head struck (negative before).
func _since(run: Dictionary) -> int:
	if part(run) != &"" or int(run.ended) >= 0:
		return 99
	return since_active(run)


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var reach := _reach(run)
	wash(feet, reach, Color(colors[0], 0.16 * al * _grow(run)))
	reach_ring(feet, run, al * 0.7)
	match mode(run):
		&"tree":
			_roots(run, feet, al, _grow(run))
			wash(feet - Vector2(0, TREE_BEHIND), reach * 1.2, Color(style().ink, 0.2 * al * _grow(run)))
			_tree(run, feet, al)
		&"spikes":
			_roots(run, feet, al, _grow(run))
			_spikes(run, feet, al, false)
		&"bloom":
			_bloom(run, feet, al)
		&"maelstrom":
			_maelstrom(run, feet, al)
	var since := _since(run)
	if since == 0:
		light(feet, reach * 2.0, colors[0])


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if mode(run) == &"spikes":
		_spikes(run, feet, al, true)


func draw_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var feet := to_screen(run.origin)
	match mode(run):
		&"tree":
			if int(run.ended) >= 0:
				# Leaves drift down from where the canopy was.
				var t := since_end(run)
				for k in count(LEAVES):
					var u := fmod(float(t) / 90.0 + noise(k, 3), 1.0)
					var start := feet + Vector2((noise(k, int(run.seed)) - 0.5) * 300.0 * g * TREE_SCALE, -TRUNK_H * g * TREE_SCALE)
					var p := start + Vector2(sin(u * 8.0 + k) * 20.0, TRUNK_H * g * TREE_SCALE * u)
					drop_shadow(Vector2(p.x, feet.y), maxf(feet.y - p.y, 1.0), 9.0, al * (1.0 - u) * 0.6)
					plate(p, LEAF_PTS, 11.0, colors[0], al * (1.0 - u), u * 6.0 + k, plate_tilt(u * 10.0 + k))
		&"bloom":
			# Pollen rising off the flower.
			var t := run_tick(run)
			for k in count(POLLEN):
				var u := fmod(float(t) / 60.0 + noise(k, 5), 1.0)
				var p := ground(feet, Vector2.from_angle(TAU * noise(k, int(run.seed))) * _reach(run) * 0.6 * noise(k, 9)) \
					- Vector2(0, 140.0 * g * u)
				solid_ball(p, 4.5, colors[1], al * (1.0 - u), false)


# --- Roots ---

## Roots crawling out over the floor to the reach, `grow` 0 to 1.
func _roots(run: Dictionary, feet: Vector2, al: float, grow: float) -> void:
	var g := grand(run)
	var reach := _reach(run)
	var root_color: Color = style().wood.lerp(run.colors[0], 0.25)
	for k in ROOTS:
		var ang := TAU * (k + noise(k, int(run.seed)) * 0.5) / ROOTS
		var pts := PackedVector2Array()
		var steps := 6
		for s in steps + 1:
			var u := float(s) / steps
			if u > grow:
				break
			var bend := sin(u * 3.0 + k) * 0.25
			pts.append(ground(feet, Vector2.from_angle(ang + bend) * reach * (0.15 + 0.9 * u)))
		if pts.size() >= 2:
			# A thick tapered root crawling on the floor: a solid quad a segment, a crack of glow beside it.
			var edge := PackedVector2Array()
			for i in pts.size() - 1:
				var w0 := ROOT_W * g * ROOT_THICK * (1.0 - float(i) / (pts.size() - 1) * ROOT_TAPER)
				var w1 := ROOT_W * g * ROOT_THICK * (1.0 - float(i + 1) / (pts.size() - 1) * ROOT_TAPER)
				var dir := (pts[i + 1] - pts[i]).normalized()
				var nrm := dir.orthogonal()
				var quad := PackedVector2Array([pts[i] + nrm * w0 * 0.5, pts[i + 1] + nrm * w1 * 0.5,
					pts[i + 1] - nrm * w1 * 0.5, pts[i] - nrm * w0 * 0.5])
				thick(quad, Vector2(0, w0 * ROOT_DEPTH), root_color.lerp(style().wood, 0.0), al)
				solid_ball(pts[i], w0 * 0.5, root_color, al, false)
				edge.append(pts[i] + nrm * w0 * 0.15)
			floor_crack(edge, ROOT_CRACK, 2.0, style().ink, 0.7 * al, 0.2)


# --- The tree (The World Tree) ---

func _tree(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run) * TREE_SCALE
	var since := _since(run)
	if since < 0:
		return
	var rise := ease_out(clampf(float(since + 1) / 8.0, 0.0, 1.0))
	var foot := feet - Vector2(0, TREE_BEHIND * TREE_SCALE)
	var h := TRUNK_H * g * rise
	var w := TRUNK_W * g
	shadow(foot, w * 1.2, al)
	var wood: Color = style().wood
	# The trunk: a body of revolution flaring at its foot, a lit ridge of bark; roots cracking the floor round it.
	cracks(foot, w * 2.6, 6, int(run.seed), style().wood_dark, al * 0.8, rise)
	var tprof := [Vector2(w * 1.15, 0.0), Vector2(w * 0.6, h * 0.22), Vector2(w * 0.48, h * 0.6), Vector2(w * 0.42, h)]
	solid_lathe(foot, tprof, wood, al, Vector2.ZERO, 0.0, false, true)
	solid_blade(foot + Vector2(-w * 0.2, -4.0), foot + Vector2(w * 0.1, -h * 0.9), 5.0, style().wood_light, al)
	# Boughs and the canopy: clumps of leaves round the top, the far ones first.
	var top := foot - Vector2(0, h)
	var spots := []
	for k in CANOPY:
		var ang := PI + PI * float(k) / (CANOPY - 1)
		spots.append([top + Vector2(cos(ang) * 130.0 * g, sin(ang) * 60.0 * g + 20.0 * g) * rise, k])
	spots.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector2).y < (b[0] as Vector2).y)
	for e: Array in spots:
		var c: Vector2 = e[0]
		var r := CLUMP * g * rise * (0.8 + 0.4 * noise(int(e[1]), int(run.seed)))
		solid_blade(top + Vector2(0, 30.0 * g), c, 10.0 * g, wood, al)
		drop_shadow(Vector2(c.x, foot.y + 20.0), maxf(foot.y - c.y, 1.0), r * 1.2, al * 0.5)
		solid_ball(c, r, style().leaf.lerp(colors[0], 0.5), al)
		solid_ball(c - Vector2(r * 0.2, r * 0.25), r * 0.45, colors[0], al * 0.8, false)
	solid_ball(top, CLUMP * 1.3 * g * rise, style().leaf.lerp(colors[0], 0.5), al)


# --- Spikes (Gaia's Wrath) ---

## Rings of spikes standing out to the reach in waves: the ones behind the caster under it, the rest over.
func _spikes(run: Dictionary, feet: Vector2, al: float, front: bool) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var reach := _reach(run)
	var since := _since(run)
	if since < 0:
		return
	for ring in SPIKE_RINGS:
		var up := ease_out(clampf(float(since + 1 - ring * 3) / 5.0, 0.0, 1.0))
		if up <= 0.0:
			continue
		var r := reach * (0.4 + 0.3 * ring)
		for k in SPIKES_PER_RING:
			var ang := TAU * (k + 0.5 * ring) / SPIKES_PER_RING
			var foot := ground(feet, Vector2.from_angle(ang) * r)
			if in_front(foot, feet) != front:
				continue
			var stone := k % 2 == 0
			var fill: Color = style().stone_light if stone else style().wood.lerp(colors[0], 0.3)
			if ring == 0 and k % 2 == 0:
				cracks(foot, SPIKE_W * g * 1.5, 3, k + int(run.seed), colors[1], al * up, up)
			spike(foot, SPIKE_H * g * up * (1.0 - 0.15 * ring), SPIKE_W * g, fill, al, cos(ang) * 10.0)


# --- The bloom (Rebirth of the Grove) ---

func _bloom(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var reach := _reach(run)
	var open := _grow(run)
	var since := _since(run)
	var blast := 0.0 if since < 0 else ease_out(clampf(float(since) / 16.0, 0.0, 1.0))
	if int(run.ended) >= 0 or part(run) != &"":
		blast = 1.0
	for layer in 3:
		for near in [false, true]:
			for k in BLOOM_PETALS:
				var ang := TAU * (k + 0.5 * layer) / BLOOM_PETALS + layer * 0.15
				if (sin(ang) >= 0.0) != near:
					continue
				var dist := reach * BLOOM_SIZE * (0.5 - 0.15 * layer) * open + reach * 0.8 * blast * (1.0 - 0.3 * layer)
				var size := reach * BLOOM_SIZE * (0.55 - 0.13 * layer) * open
				var d := Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE)
				var tip := feet + d * dist
				solid_blade(feet + d * dist * 0.25, tip + Vector2(0, -size * 0.35 * (1.0 - blast)), size * 0.9,
					colors[layer % 2], al * (1.0 - blast * 0.6))
	solid_ball(feet - Vector2(0, 6.0 * open), 14.0 * open, style().grace, al)
	if since >= 0 and since < 16:
		floor_ring(feet, reach * 1.3 * blast, Color(colors[0], al * (1.0 - blast)), 6.0)


# --- The maelstrom (Wrath of the Wild) ---

func _maelstrom(run: Dictionary, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var reach := _reach(run)
	var grow := _grow(run)
	var spin := tick() * 0.06
	var vine: Color = style().leaf_dark.lerp(colors[0], 0.4)
	for k in VINES:
		var pts := PackedVector2Array()
		var steps := 12
		for s in steps + 1:
			var u := float(s) / steps
			if u > grow:
				break
			var ang := TAU * k / VINES + (1.0 - u) * VINE_TURN + spin
			pts.append(ground(feet, Vector2.from_angle(ang) * reach * lerpf(1.15, 0.2, u)))
		if pts.size() < 2:
			continue
		chain_blades(pts, 9.0 * g, vine, al)
		# Thorns standing off the vine.
		for n in range(1, mini(THORNS, pts.size() - 1)):
			var at := pts[n * (pts.size() - 1) / THORNS]
			spike(at, 16.0 * g, 9.0 * g, vine.lightened(0.2), al, 4.0)
	# Leaves whirling in.
	for k in count(10):
		var u := fmod(tick() * 0.02 + noise(k, int(run.seed)), 1.0)
		var ang := TAU * noise(k, 7) + u * 3.0 + spin
		var p := ground(feet, Vector2.from_angle(ang) * reach * (1.2 - u)) - Vector2(0, 30.0 * sin(u * PI))
		drop_shadow(Vector2(p.x, p.y + 30.0 * sin(u * PI)), 30.0 * sin(u * PI) + 1.0, 9.0 * g, al * sin(u * PI) * 0.6)
		plate(p, LEAF_PTS, 11.0 * g, colors[0], al * sin(u * PI), ang * 2.0, plate_tilt(u * 12.0 + k))


func draw_after_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var feet := to_screen(run.origin)
	var reach := _reach(run)
	match mode(run):
		&"tree", &"spikes":
			_roots(run, feet, al * 0.7, 1.0)
			if mode(run) == &"spikes":
				for k in SPIKES_PER_RING:
					var foot := ground(feet, Vector2.from_angle(TAU * k / SPIKES_PER_RING) * reach * 0.4)
					spike(foot, 14.0 * g, SPIKE_W * g, style().stone, al)
		&"bloom":
			for k in BLOOM_PETALS:
				var ang := TAU * k / BLOOM_PETALS + 0.3
				plate(ground(feet, Vector2.from_angle(ang) * reach * (0.8 + 0.3 * noise(k, 3))), LEAF_PTS, 16.0 * g, colors[0], 0.7 * al,
					ang * 3.0, ArenaView.Y_SCALE)
		_:
			floor_ring(feet, reach * 0.9, Color(style().leaf_dark, 0.7 * al), 6.0)
			floor_ring(feet, reach * 0.9, Color(colors[0], 0.5 * al), 2.0)
