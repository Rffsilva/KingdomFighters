extends HuntStage
## Absolute Zero: through the startup a great snowflake draws itself on the floor round the caster arm by arm
## and rime creeps to the edge; at the peak a crown of ice spikes bursts up at the area's true reach and an
## inner ring after it, the cold breath rising; after, the spikes sink and a frozen plate of cracked ice with
## the snowflake on it stays a moment.
## Spaces: the snowflake, rime and cracks on the floor (squashed); the spikes standing on it, each with a foot
## and a shadow, those behind the caster under it and those in front over it.

const LOOK := &"hunt_frost"
const AFTER_TICKS := 120
## Spikes in the outer crown and the inner ring, their height (by the rung) and width at the foot.
const OUTER_SPIKES := 14
const INNER_SPIKES := 8
const SPIKE_HEIGHT := 80.0
const SPIKE_WIDTH := 22.0
## Ticks a spike takes to burst up; how much later the inner ring bursts; ticks the spikes take to sink.
const SPIKE_RISE := 3
const INNER_DELAY := 3
const SINK_TICKS := 60
## Cold motes rising through the peak.
const MOTES := 12
const MOTE_RISE := 120.0
## Cracks in the frozen plate after.
const CRACKS := 9


func after_ticks() -> int:
	return AFTER_TICKS


func draw_under(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	_floor(run, to_screen(run.origin), al)
	_spikes(run, to_screen(run.origin), feet, al, false)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	_spikes(run, to_screen(run.origin), feet, al, true)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var c := to_screen(run.origin)
	var r := _reach(run)
	var colors: Array = run.colors
	v.draw_colored_polygon(floor_disc(c, r * 0.95, 28), Color(colors[0], 0.22 * al))
	snowflake(c, r * 0.8, noise(int(run.seed), 1), colors, al * 0.7, ArenaView.Y_SCALE, 3.0)
	for k in CRACKS:
		var ang := TAU * (k + noise(k, int(run.seed))) / CRACKS
		var pts := PackedVector2Array()
		for n in 4:
			var d := r * (0.3 + 0.22 * n)
			pts.append(ground(c, Vector2.from_angle(ang + (noise(k, n + 5) - 0.5) * 0.4) * d))
		band_polyline(pts, Color(colors[1], 0.7 * al), 1.5, 2.0, 0.6)
	# The spikes sink into the ice.
	var u := clampf(float(since_end(run)) / SINK_TICKS, 0.0, 1.0)
	if u < 1.0:
		for k in OUTER_SPIKES:
			var foot := _spike_foot(c, r, k, OUTER_SPIKES, 0.0)
			_spike(foot, SPIKE_HEIGHT * scale_of(run) * (1.0 - u) * _tall(k), colors, al, k)


func draw_air(run: Dictionary, al: float) -> void:
	if ended(run):
		return
	var a: ActionData = run.action
	var at := int(run.at)
	var c := to_screen(run.origin)
	var r := _reach(run)
	var colors: Array = run.colors
	# Cold breath: motes of rime rising from the plate through the peak.
	if at >= a.startup:
		var u0 := float(at - a.startup)
		for k in count(MOTES):
			var u := fposmod(u0 / 24.0 + noise(k, 61), 1.0)
			var base := scatter(c, r, run, k + 40, 0.2)
			var p := base - Vector2(0, MOTE_RISE * u)
			star(p, 6.0 * (1.0 - u) + 2.0, 4, Color(colors[1], al * (1.0 - u)), Color(colors[1], al * (1.0 - u)), u * 2.0, 1.5)


func _reach(run: Dictionary) -> float:
	return maxf(float(run.reach), 60.0)


func _tall(k: int) -> float:
	return 0.7 + 0.5 * noise(k, 71)


func _spike_foot(c: Vector2, r: float, k: int, n: int, turn: float) -> Vector2:
	return ground(c, Vector2.from_angle(turn + TAU * (k + 0.3 * noise(k, 73)) / n) * r)


func _floor(run: Dictionary, c: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var at := int(run.at)
	var colors: Array = run.colors
	var r := _reach(run)
	var p := ease_out(float(at + 1) / a.startup)
	wash(c, r * p, Color(colors[0], 0.22 * al))
	v.draw_colored_polygon(floor_disc(c, r * p, 28), Color(colors[0], 0.16 * al))
	reach_ring(c, run, al * (0.5 + 0.5 * p))
	# The snowflake draws itself arm by arm (on the floor).
	snowflake(c, r * 0.85 * p, noise(int(run.seed), 1) + (1.0 - p) * 0.6, colors, al * minf(1.0, p * 1.5),
		ArenaView.Y_SCALE, 4.0)
	# Rime creeping out to the edge: short frost ticks round the rim.
	for k in 18:
		var ang := TAU * k / 18.0
		var tip := ground(c, Vector2.from_angle(ang) * r * p)
		var back := ground(c, Vector2.from_angle(ang) * r * p * 0.88)
		band_line(back, tip, Color(colors[1], al), 2.0, 2.0, 0.6)


## The ice spikes: the crown at the reach, then the inner ring; `front` draws only those in front of the
## caster (their foot lower on the screen than its feet).
func _spikes(run: Dictionary, c: Vector2, feet: Vector2, al: float, front: bool) -> void:
	var a: ActionData = run.action
	var since := int(run.at) - a.startup
	if since < 0:
		return
	var r := _reach(run)
	var colors: Array = run.colors
	var h := SPIKE_HEIGHT * scale_of(run)
	for ring_n in 2:
		var n := OUTER_SPIKES if ring_n == 0 else INNER_SPIKES
		var rise := ease_out(float(since + 2 - ring_n * INNER_DELAY) / SPIKE_RISE)
		if rise <= 0.0:
			continue
		for k in n:
			var foot := _spike_foot(c, r * (1.0 if ring_n == 0 else 0.55), k, n, 0.0 if ring_n == 0 else 0.3)
			if (foot.y > feet.y) != front:
				continue
			if since == 0 and k == 0 and ring_n == 0 and not front:
				light(c, r * 1.6, colors[0])
			_spike(foot, h * rise * _tall(k) * (1.0 if ring_n == 0 else 0.7), colors, al, k)


## One ice spike standing at `foot`, `h` tall: a shadow at its foot, a faceted shard, its lit side pale.
func _spike(foot: Vector2, h: float, colors: Array, al: float, k: int) -> void:
	if h < 2.0:
		return
	var w := SPIKE_WIDTH * clampf(h / SPIKE_HEIGHT, 0.5, 1.2)
	shadow(foot, w * 0.8, al)
	var lean := (noise(k, 79) - 0.5) * 0.25
	var tip := foot + Vector2(lean * h, -h)
	var left := foot + Vector2(-w * 0.5, 0)
	var right := foot + Vector2(w * 0.5, 0)
	var mid := foot + Vector2(lean * h * 0.4 + w * 0.08, -h * 0.4)
	v._inked(PackedVector2Array([left, mid, tip]), Color(colors[0], al), 2.5)
	v._inked(PackedVector2Array([mid, right, tip]), Color(colors[1], al), 2.5)
