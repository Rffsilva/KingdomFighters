extends "res://scripts/game/stages/might_parts.gd"
## The ground waves: Earthsplitter, Tectonic Slam and Earthshaper. The weapon is driven into the floor in the
## wind-up (a crater and cracks at the caster's feet), then the wave's path is torn open behind the projectile's
## head, from the caster to wherever it is. Variants (VARIANTS in group_might.gd):
## - `split`: one deep jagged fissure glowing red inside, slabs lifting along its lips; the scar stays.
## - `tectonic`: three cracks fan out, plates tilting up between them; the cracks stay.
## - `spikes`: a row of stone spires bursts up behind the head and sinks again; their stumps stay.

const LOOK := &"might_fissure"
const AFTER_TICKS := 150
## The wind-up crater at the feet and its cracks.
const SLAM_R := 70.0
## The fissure's width, its jag (px), how often it zigs (px), slabs along its lips.
const SPLIT_W := 58.0
const JAG := 30.0
const ZIG := 34.0
const LIP_EVERY := 38.0
## A lip slab's size and lift; a tectonic plate's size and lift; the tectonic cracks' width; the glow wash along the path.
const LIP_SLAB := 36.0
const LIP_LIFT := 34.0
const PLATE_SIZE := 44.0
const PLATE_LIFT := 40.0
const CRACK_W := 16.0
const GLOW_R := 80.0
## The fan's spread (radians) and plates between the cracks.
const FAN := 0.32
const PLATE_EVERY := 56.0
## Spires: how often along the path, their height and width, ticks they stand before sinking.
const SPIKE_EVERY := 44.0
const SPIKE_H := 170.0
const SPIKE_W := 50.0
const SPIKE_STAND := 18
## Every width of the wave (fissure, jag, glow, slabs, spires, the fan's spread) is at most this many times the hit's half width.
const WIDTH_PER_HALF := 1.0
const SPLIT_PER_HALF := 0.75
## The slam crater's depth (share of its radius) and the split's depth (share of its width).
const PIT_DEPTH := 0.3
const SPLIT_DEPTH := 0.8


func after_ticks() -> int:
	return AFTER_TICKS


func _half(run: Dictionary, per: float, cap: float) -> float:
	return minf(cap, maxf(hit_half(run, cap) * per, 12.0))


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super.start(run, sim, i, f)
	run.lane = []


## The lane so far: the caster's front foot, the head and how far it has run (flat px), and the head's age.
func _lane(run: Dictionary) -> Dictionary:
	var feet := to_screen(run.origin)
	var s := shot(run)
	var head: Vector2 = s.pos if s.seen else ground(feet, flat_dir(run) * 30.0)
	var start := ground(feet, flat_dir(run) * 26.0)
	var flat_len := Vector2(head.x - start.x, (head.y - start.y) / ArenaView.Y_SCALE).length()
	return {"start": start, "head": head, "len": flat_len, "seen": s.seen, "alive": s.alive, "age": s.age}


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	_slam(run, feet, al)
	_path(run, al, true)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if run.v == &"spikes":
		_spikes(run, feet, al, false)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var l := _lane(run)
	_path(run, al, l.alive)
	if run.v == &"spikes":
		_spike_row(run, Vector2.ZERO, al)


func draw_air(run: Dictionary, al: float) -> void:
	# After the caster's action, the wave still runs: keep tearing the floor (under nothing: it is the air
	# layer, so only the head's burst is drawn here).
	if not ended(run):
		return
	var l := _lane(run)
	if l.alive:
		dust(l.head, 30.0, fmod(float(tick()) / 6.0, 1.0), al, tick() / 6, 4)


## The weapon driven into the floor through the wind-up: a crater and short cracks at the caster's feet.
func _slam(run: Dictionary, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var colors: Array = run.colors
	var at := int(run.at)
	var front := ground(feet, flat_dir(run) * 26.0)
	var slam := _half(run, WIDTH_PER_HALF, SLAM_R)
	if at < a.startup:
		var u := startup_share(run)
		ring(front, slam * (1.5 - 0.5 * u), colors, al * u, 3.0)
		return
	var since := since_active(run)
	var u := clampf(float(since) / 14.0, 0.0, 1.0)
	floor_pit(front, slam * 0.6, slam * 0.6 * ArenaView.Y_SCALE, slam * PIT_DEPTH, style().void_color, al)
	ring(front, slam * (0.6 + 1.0 * ease_out(u)), colors, al * (1.0 - u), 6.0)
	dust(front, slam * 1.4, u, al, int(run.seed), 7)


## The torn path behind the head; `live` while the wave runs (with lifting pieces), else the scar left.
func _path(run: Dictionary, al: float, live: bool) -> void:
	var l := _lane(run)
	if not l.seen and live:
		return
	var colors: Array = run.colors
	var dir := flat_dir(run)
	var length: float = l.len
	if length < 4.0:
		return
	var st := style()
	var split_w := _half(run, SPLIT_PER_HALF, SPLIT_W)
	var jag_w := _half(run, SPLIT_PER_HALF, JAG)
	var wide := _half(run, WIDTH_PER_HALF, GLOW_R)
	var fan := minf(FAN, hit_half(run, 100.0) * WIDTH_PER_HALF / maxf(length, 1.0))
	match run.v:
		&"split":
			var red := [st.health, st.parry_aura_core]
			var pts := PackedVector2Array()
			var n := maxi(2, int(length / ZIG))
			for k in n + 1:
				var u := float(k) / n
				var jag := (noise(int(run.seed), k) - 0.5) * 2.0 * jag_w * (0.0 if k == 0 else 1.0)
				pts.append(ground(l.start, dir * length * u + dir.orthogonal() * jag))
			floor_crack(pts, split_w * (1.0 if live else 0.7) + 6.0, split_w * SPLIT_DEPTH, st.void_color, al, 0.0)
			v.draw_polyline(pts, Color(red[0], al * (1.0 if live else 0.5)), split_w * 0.55)
			v.draw_polyline(pts, Color(lit_tone(red[1]), al * (0.9 if live else 0.3)), split_w * 0.18)
			if live:
				wash(l.head, wide, Color(red[0], 0.35 * al))
			if live:
				for k in int(length / LIP_EVERY):
					var u := (k + 0.5) * LIP_EVERY / length
					var near := clampf(1.0 - (length - u * length) / 120.0, 0.0, 1.0)
					for sgn in [-1.0, 1.0]:
						var c := ground(l.start, dir * length * u + dir.orthogonal() * sgn * (split_w + 8.0))
						slab(c, minf(LIP_SLAB, wide * 0.6), dir.angle() + 0.3 * sgn, LIP_LIFT * near, al, colors[0])
		&"tectonic":
			for k in 3:
				var d := dir.rotated((k - 1) * fan)
				crack(l.start, Vector2.ZERO, d, length, (CRACK_W if live else CRACK_W * 0.5), colors, al * (1.0 if live else 0.7),
					int(run.seed) + k * 17, 1.0, live)
			if live:
				for k in int(length / PLATE_EVERY):
					var u := (k + 0.6) * PLATE_EVERY / length
					var near := clampf(1.0 - (length - u * length) / 140.0, 0.0, 1.0)
					for sgn in [-1.0, 1.0]:
						var d := dir.rotated(sgn * fan * 0.5)
						slab(ground(l.start, d * length * u), minf(PLATE_SIZE + 12.0 * u, wide * 0.6), d.angle(), PLATE_LIFT * near * (0.5 + 0.5 * u), al, colors[0])
		_:
			if live:
				floor_crack(PackedVector2Array([l.start, l.head]), 10.0, 6.0, st.ink.lerp(colors[0], 0.3), al * 0.7)
			else:
				for k in int(length / SPIKE_EVERY):
					var c := ground(l.start, dir * (k + 1) * SPIKE_EVERY)
					rock(c, 9.0, k + 40, al, colors[0])


## Spires burst up behind the head and sink again, all in front of the caster.
func _spikes(run: Dictionary, feet: Vector2, al: float, _back: bool) -> void:
	_spike_row(run, feet, al)


func _spike_row(run: Dictionary, _feet: Vector2, al: float) -> void:
	var l := _lane(run)
	if not l.seen:
		return
	var dir := flat_dir(run)
	var length: float = l.len
	var speed := 6.0
	if run.action.projectile != null:
		speed = float(run.action.projectile.speed) / 60.0
	var sz := size_of(run)
	for k in int(length / SPIKE_EVERY):
		var at := (k + 1) * SPIKE_EVERY
		# Ticks since the head passed this spot.
		var since := (length - at) / maxf(speed, 1.0) + (0.0 if l.alive else float(tick() - int(run.get("shot_end", tick()))))
		var rise := ease_out(clampf(since / 4.0, 0.0, 1.0))
		var sink := clampf((since - SPIKE_STAND) / 10.0, 0.0, 1.0)
		var h := SPIKE_H * sz * rise * (1.0 - sink) * (0.75 + 0.5 * noise(k, int(run.seed)))
		if h < 2.0:
			continue
		var foot := ground(l.start, dir * at + dir.orthogonal() * (noise(k, 3) - 0.5) * minf(24.0, _half(run, 0.5, 24.0)))
		shadow(foot, minf(SPIKE_W, _half(run, WIDTH_PER_HALF, SPIKE_W)) * 0.5, al)
		spire(foot, h, minf(SPIKE_W * sz, _half(run, WIDTH_PER_HALF, SPIKE_W)), al, run.colors[0], (noise(k, 5) - 0.5) * h * 0.4)
