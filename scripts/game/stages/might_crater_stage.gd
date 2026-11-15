extends "res://scripts/game/stages/might_parts.gd"
## The great slams: Titan's Wrath, Arena Quake and the two Mountain Breakers. Variants (VARIANTS in
## group_might.gd):
## - `fists`: two giant fists fall out of the sky either side of the caster (their shadows grow as they near),
##   chevrons drag the floor in, they land in two knuckled craters that stay.
## - `ripples`: the halberd rises overhead and is driven upright into the sand ahead of the caster; three sand
##   waves roll out after one another to the reach and the sand sprays.
## - `pit`: the leap's arc is dotted on the floor; the landing opens a dark crater pit with a rocky rim; the
##   Aftershock flips a ring of slabs outward; the pit stays.
## - `peak`: a mountain peak bursts up round the caster at the slam (back spires behind it, front ones before
##   it), then shatters into shards; rubble stays.

const LOOK := &"might_crater"
const AFTER_TICKS := 140
## The fists: size, how high they fall from, how far out either side (share of the reach).
const FIST := 130.0
const FIST_FROM := 150.0
## The fists land on the target: this far ahead (share of the reach), side by side (px) and set back (px) so they stay above the health bars.
const WRATH_FWD := 0.45
## A fist's footprint (dent, landing ring, dust) is at most this share of the hit's radius, so it stays inside the hit.
const FOOT_SHARE := 0.5
const WRATH_SIDE := 48.0
const WRATH_SETBACK := 70.0
## Chevrons dragging in.
const CHEVRONS := 10
## The halberd: length and blade size; the ripples: waves and the ticks between them.
const HALBERD := 190.0
const HALBERD_BLADE := 120.0
const WAVES := 3
const HALBERD_SHAFT := 18.0
const WAVE_GAP := 6
const WAVE_TICKS := 22
## A sand wave's band width and how high it stands.
const WAVE_BAND := 28.0
const WAVE_RISE := 20.0
## The pit: its share of the reach, rim rocks; the leap arc's height and dots.
const PIT := 0.55
## How deep a fist dent and the crater are (px; the crater's is a share of its radius).
const DENT_DEPTH := 12.0
const PIT_DEPTH := 0.3
const RIM_ROCKS := 12
const LEAP_H := 120.0
const LEAP_DOTS := 12
## Aftershock slabs.
const SHOCK_SLABS := 12
const SHOCK_TICKS := 16
## The peak: spires, height, ticks it stands before it shatters, shards.
const PEAK_SPIRES := 7
const PEAK_H := 260.0
const PEAK_STAND := 14
const PEAK_SHARDS := 10


func after_ticks() -> int:
	return AFTER_TICKS


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	match run.v:
		&"fists":
			_fists_floor(run, feet, al)
		&"ripples":
			_ripples(run, feet, al)
			_halberd(run, feet, al, true)
		&"pit":
			_pit_floor(run, feet, al)
		_:
			_peak_floor(run, feet, al)
			_peak(run, feet, al, true)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	match run.v:
		&"ripples":
			_halberd(run, feet, al, false)
		&"peak":
			_peak(run, feet, al, false)
		&"pit":
			_shock_slabs(run, feet, al, false)


func draw_air(run: Dictionary, al: float) -> void:
	if run.v == &"fists":
		_fists_air(run, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var feet := hit_center(run)
	var reach := hit_radius(run, 90.0)
	var colors: Array = run.colors
	match run.v:
		&"fists":
			for sgn in [-1.0, 1.0]:
				_dent(_fist_foot(run, feet, sgn), _foot_size(run) * 0.6, colors, al)
		&"ripples":
			for k in WAVES:
				ring(feet, reach * (0.5 + 0.25 * k), [style().ink, style().grace_pale], al * 0.5, 3.0)
		&"pit":
			_pit(feet, reach * PIT, colors, al, int(run.seed))
		_:
			for k in 9:
				var p := ground(feet, Vector2.from_angle(TAU * noise(int(run.seed), k)) * reach * (0.3 + 0.6 * noise(k, 5)))
				shadow(p + Vector2(0, 3), 10.0, al)
				rock(p, 9.0 + 6.0 * noise(k, 6), k + 30, al, colors[0])


# --- Titan's Wrath ---

## Where a fist lands: left and right of the caster on screen, whatever it faces, so both read apart.
func _fist_foot(run: Dictionary, feet: Vector2, sgn: float) -> Vector2:
	var reach := hit_radius(run, 90.0)
	return ground(feet, flat_dir(run) * reach * WRATH_FWD) + Vector2(sgn * WRATH_SIDE, -WRATH_SETBACK)


func _foot_size(run: Dictionary) -> float:
	return minf(FIST, hit_radius(run, 90.0) * FOOT_SHARE)


func _fists_floor(run: Dictionary, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var reach := hit_radius(run, 90.0)
	var fs := _foot_size(run)
	var colors: Array = run.colors
	var u := startup_share(run)
	wash(feet, reach, Color(colors[0], 0.16 * al))
	reach_ring(feet, run, al)
	chevrons(feet, reach * 0.95, CHEVRONS, al, colors, tick() * 0.03, true)
	if int(run.at) >= a.startup:
		var hit := clampf(float(since_active(run)) / 14.0, 0.0, 1.0)
		for sgn in [-1.0, 1.0]:
			var foot := _fist_foot(run, feet, sgn)
			_dent(foot, fs * 0.6, colors, al)
			ring(foot, fs * (0.5 + 0.9 * ease_out(hit)), colors, al * (1.0 - hit), 6.0)
			dust(foot, fs * 0.9, hit, al, int(sgn) + 3, 6)
	elif u > 0.0:
		for sgn in [-1.0, 1.0]:
			ring(_fist_foot(run, feet, sgn), fs * 0.5 * (1.4 - 0.4 * u), colors, al * u, 3.0)


## Two fists falling out of the sky onto either side of the caster.
func _fists_air(run: Dictionary, al: float) -> void:
	var a: ActionData = run.action
	var feet := to_screen(run.pos)
	var at := int(run.at)
	if ended(run):
		return
	var sz := size_of(run)
	for sgn in [-1.0, 1.0]:
		var foot := _fist_foot(run, feet, sgn)
		var h: float
		var fade := 1.0
		if at < a.startup:
			h = FIST_FROM * (1.0 - ease_in(startup_share(run)))
		else:
			var since := since_active(run)
			h = 0.0
			fade = clampf(1.0 - float(since - 6) / 10.0, 0.0, 1.0)
		var near := 1.0 - h / FIST_FROM
		drop_shadow(foot, h + FIST * 0.32 * sz, FIST * 0.7, al * (0.4 + 0.6 * near))
		fist_front(foot - Vector2(0, h + FIST * 0.32 * sz), FIST * sz, style().stone_light.lerp(run.colors[0], 0.5), al * fade)


## A fist's dent on the floor: a knuckled hollow (a pit with a raised rim, four knuckle dents in its far wall).
func _dent(c: Vector2, size: float, colors: Array, al: float) -> void:
	floor_pit(c, size * 0.6, size * 0.45, DENT_DEPTH, style().ink.lerp(colors[0], 0.25), al)
	for k in 4:
		var x := -size * 0.36 + size * 0.24 * k
		floor_pit(c + Vector2(x, -size * 0.06), size * 0.09, size * 0.09 * ArenaView.Y_SCALE * 1.6, DENT_DEPTH * 0.5, style().void_color, al)


# --- Arena Quake ---

func _halberd_foot(run: Dictionary, feet: Vector2) -> Vector2:
	return ground(feet, flat_dir(run) * 30.0)


## The halberd: raised overhead through the wind-up, then driven upright into the sand.
func _halberd(run: Dictionary, feet: Vector2, al: float, back: bool) -> void:
	var a: ActionData = run.action
	var foot := _halberd_foot(run, feet)
	if behind(foot, feet) != back:
		return
	var at := int(run.at)
	var st := style()
	var sz := size_of(run)
	var length := HALBERD * sz
	var base: Vector2
	if at < a.startup:
		base = foot - Vector2(0, length * 0.9 * ease_out(startup_share(run)))
	else:
		var since := since_active(run)
		base = foot + Vector2(0, length * 0.1)
		if since >= 30 or ended(run):
			return
		shadow(foot, 12.0, al)
	var top := base - Vector2(0, length)
	solid_pillar(base, length, HALBERD_SHAFT, st.wood_light, al)
	var blade := PackedVector2Array([top + Vector2(0, length * 0.06), top + Vector2(HALBERD_BLADE * sz * 0.7, length * 0.02),
		top + Vector2(HALBERD_BLADE * sz * 0.85, length * 0.18), top + Vector2(HALBERD_BLADE * sz * 0.6, length * 0.3),
		top + Vector2(0, length * 0.24)])
	thick(blade, side_vec(HALBERD_BLADE * sz * 0.12), st.bone.lerp(run.colors[0], 0.3), al, INK)
	solid_blade(top, top - Vector2(0, HALBERD_BLADE * sz * 0.6), 9.0, st.bone, al)


## Three sand waves rolling out after one another.
func _ripples(run: Dictionary, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var reach := maxf(float(run.reach), 100.0)
	var sand := [style().grace_pale.lerp(run.colors[0], 0.35), style().grace_pale]
	var at := int(run.at)
	if at < a.startup:
		var u := startup_share(run)
		wash(feet, reach, Color(sand[0], 0.14 * al * u))
		reach_ring(feet, run, al * u)
		return
	var since := since_active(run)
	wash(feet, reach * 1.1, Color(sand[0], 0.2 * al * clampf(1.0 - since / 40.0, 0.0, 1.0)))
	for k in WAVES:
		var u := clampf(float(since - k * WAVE_GAP) / WAVE_TICKS, 0.0, 1.0)
		if u <= 0.0 or u >= 1.0:
			continue
		var r := reach * (0.2 + 0.95 * ease_out(u))
		# A wave: a raised band of sand, its crest lit.
		floor_wave(feet, r, WAVE_BAND * (1.0 - 0.4 * u), WAVE_RISE, sand[0], al * (1.0 - u))
		dust(feet, r, u, al * 0.7, k + 9, 8)


# --- Mountain Breaker (the crater pit) ---

func _pit_floor(run: Dictionary, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var colors: Array = run.colors
	var reach := hit_radius(run, 80.0)
	feet = hit_center(run)
	if part(run) == 0:
		var origin := to_screen(run.origin)
		var land := ground(origin, flat_dir(run) * float(a.move_distance))
		if int(run.at) < a.startup + a.active:
			# The leap: its path dotted on the floor, its arc dotted in the air above, the landing ring.
			for k in LEAP_DOTS:
				var u := (k + 0.5) / LEAP_DOTS
				var p := origin.lerp(land, u)
				facet(p, 3.0, Color(colors[0], 0.7 * al))
				var air := p - Vector2(0, LEAP_H * 4.0 * u * (1.0 - u))
				facet(air, 4.0, Color(colors[1], 0.8 * al))
			ring(land, reach * PIT * 1.2, colors, al, 3.0)
		if int(run.at) >= a.startup:
			_pit(feet, reach * PIT * ease_out(clampf(float(since_active(run) + 1) / 4.0, 0.0, 1.0)), colors, al, int(run.seed))
			_pit_burst(run, feet, reach, al, act_age(run))
		return
	# The Aftershock (the landing's burst keeps going: the leap's active frames are already counted).
	_pit_burst(run, feet, reach, al, run_tick(run) - int(run.part_start) + 4)
	_pit(feet, reach * 0.4, colors, al, int(run.seed))
	reach_ring(feet, run, al)
	_shock_slabs(run, feet, al, true)


## The landing of Mountain Sunderer: bright cracks splitting the floor, two huge rock wedges heaved up and leaning apart,
## a rim of light and chunks flying. `since` counts from the landing; the wedges sink back by PIT_BURST.
const PIT_BURST := 44
const PIT_CRACKS := 8
const PIT_WEDGE_H := 150.0
const PIT_WEDGE_W := 56.0
const PIT_CHUNKS := 9
const PIT_CHUNK_R := 15.0
const PIT_CHUNK_FLY := 120.0
func _pit_burst(run: Dictionary, feet: Vector2, reach: float, al: float, t: int) -> void:
	var su := clampf(float(t) / PIT_BURST, 0.0, 1.0)
	if t < 0 or su >= 1.0:
		return
	var colors: Array = run.colors
	var e := ease_out(minf(su * 2.5, 1.0))
	var fade := al * (1.0 - su * su)
	wash(feet, reach * 0.9, Color(colors[1], 0.35 * fade))
	solid_ring(feet, reach * PIT * (1.0 + 0.5 * e), 8.0, lit_tone(colors[1]), fade)
	for k in count(PIT_CRACKS):
		crack(feet, Vector2.ZERO, Vector2.from_angle(TAU * k / PIT_CRACKS + 0.3), reach * 1.1, 12.0, colors, fade, int(run.seed) + k, e, true)
	var up := sin(PI * minf(su * 1.6, 1.0))
	var side := flat_dir(run).orthogonal()
	for sgn in [-1.0, 1.0]:
		var base := ground(feet, side * sgn * reach * 0.22)
		cast(base, PIT_WEDGE_W * 0.5, PIT_WEDGE_H * up, fade)
		spire(base, PIT_WEDGE_H * up + 4.0, PIT_WEDGE_W, fade, colors[0], sgn * 26.0)
	for k in count(PIT_CHUNKS):
		var ang := TAU * k / PIT_CHUNKS + noise(int(run.seed), k)
		var at := ground(feet, Vector2.from_angle(ang) * reach * (0.3 + 0.8 * su * (0.6 + 0.4 * noise(k, 2))))
		rock(at - Vector2(0, sin(PI * su) * PIT_CHUNK_FLY * (0.5 + 0.5 * noise(k, 8))), PIT_CHUNK_R * (0.7 + 0.6 * noise(k, 6)), k, fade, lit_tone(colors[0]))


## A crater pit: a dark hollow with a lit far wall and rocks round its rim.
func _pit(c: Vector2, r: float, colors: Array, al: float, seed: int) -> void:
	if r < 2.0:
		return
	floor_pit(c, r, r * ArenaView.Y_SCALE, r * PIT_DEPTH, style().void_color.lerp(colors[0], 0.15), al)
	for k in RIM_ROCKS:
		var ang := TAU * (k + noise(seed, k) * 0.5) / RIM_ROCKS
		var p := ground(c, Vector2.from_angle(ang) * r * (1.05 + 0.12 * noise(k, seed)))
		rock(p, r * 0.16 * (0.7 + 0.5 * noise(k, 3)), k + seed, al, colors[0])


## The Aftershock's ring of slabs flipping outward (back ones under the caster, front ones over it).
func _shock_slabs(run: Dictionary, feet: Vector2, al: float, back: bool) -> void:
	if part(run) != 1:
		return
	var since := since_active(run)
	if since < -3:
		return
	var reach := hit_radius(run, 80.0)
	feet = hit_center(run)
	var u := clampf(float(since + 3) / SHOCK_TICKS, 0.0, 1.0)
	if back:
		ring(feet, reach * ease_out(u), run.colors, al * (1.0 - u), 7.0)
		dust(feet, reach, u, al, int(run.seed), 10)
	for k in count(SHOCK_SLABS):
		var ang := TAU * (k + 0.5 * noise(int(run.seed), k)) / SHOCK_SLABS
		var c := ground(feet, Vector2.from_angle(ang) * reach * (0.45 + 0.5 * ease_out(u)))
		if behind(c, feet) != back:
			continue
		slab(c, 30.0, ang + u * 2.0, 50.0 * sin(PI * u), al * (1.0 - u * u), run.colors[0])


# --- Mountain Breaker (the peak) ---

func _peak_floor(run: Dictionary, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var reach := hit_radius(run, 80.0)
	var colors: Array = run.colors
	if int(run.at) < a.startup:
		var origin := to_screen(run.origin)
		if origin.distance_to(feet) > 6.0:
			band_line(origin, feet, Color(style().ink.lerp(colors[0], 0.3), 0.6 * al), 14.0, 3.0, 0.4)
		ring(hit_center(run), reach * (1.2 - 0.2 * startup_share(run)), colors, al * startup_share(run), 3.0)
		return
	feet = hit_center(run)
	var since := since_active(run)
	var u := clampf(float(since) / 18.0, 0.0, 1.0)
	wash(feet, reach * 1.1, Color(colors[0], 0.2 * al * (1.0 - u)))
	ring(feet, reach * (0.6 + 0.5 * ease_out(u)), colors, al * (1.0 - u), 7.0)
	for k in 6:
		var d := Vector2.from_angle(TAU * (k + noise(int(run.seed), k)) / 6.0)
		crack(feet, d * reach * 0.2, d, reach * 0.8, 5.0, colors, al, k + int(run.seed), ease_out(u * 2.0))


## The peak: spires burst up round the caster, stand, then shatter into shards flying out.
func _peak(run: Dictionary, feet: Vector2, al: float, back: bool) -> void:
	var a: ActionData = run.action
	if int(run.at) < a.startup or ended(run):
		return
	var since := since_active(run)
	var rise := ease_out(clampf(float(since + 1) / 4.0, 0.0, 1.0))
	var sz := size_of(run)
	var reach := hit_radius(run, 80.0)
	feet = hit_center(run)
	if since < PEAK_STAND:
		for k in PEAK_SPIRES:
			var mid := k == 0
			var ang := TAU * (k + noise(int(run.seed), k) * 0.4) / (PEAK_SPIRES - 1)
			var foot := ground(feet, Vector2(0, -1) * 22.0) if mid else ground(feet, Vector2.from_angle(ang) * reach * (0.45 + 0.2 * noise(k, 3)))
			if behind(foot, feet) != back:
				continue
			var h := PEAK_H * sz * rise * (1.0 if mid else 0.45 + 0.3 * noise(k, 7))
			shadow(foot, (40.0 if mid else 20.0), al)
			spire(foot, h, (70.0 if mid else 36.0) * sz, al, run.colors[0], (0.0 if mid else cos(ang) * h * 0.3))
			if mid:
				# Snow on the peak's crown.
				var tip := foot - Vector2(0, h)
				solid_spike(tip + Vector2(0, h * 0.24), h * 0.24, h * 0.2, style().bone, al)
	elif not back:
		var u := clampf(float(since - PEAK_STAND) / 18.0, 0.0, 1.0)
		shards(feet, reach * 0.5, run.colors, u, al * (1.0 - u * 0.5), PEAK_SHARDS, 2.2, 90.0, 0.4)
