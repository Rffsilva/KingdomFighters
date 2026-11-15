extends "res://scripts/game/stages/might_parts.gd"
## The Barbarian's and Gladiator's charging Specials (Arena Rush, Avalanche Charge, Bear Charge, Beast Lunge, Bull
## Rush, Crusader's Charge, Shoulder Charge, Skull Splitter, Emperor's Decree, Champion's Gambit, Iron March): a
## furrow is scored on the floor behind the charger and ONE emblem leads it at chest height over its shadow, a
## smaller cousin of the Supers' charges. Variants (VARIANTS in group_might.gd, `v`):
## - `wedge` Arena Rush: three chevrons pointing ahead; `rocks` Avalanche Charge: tumbling stones and dust;
## - `paw` Bear Charge: a great paw print with claws; `lunge` Beast Lunge: a spear and three claw rakes;
## - `bull` Bull Rush: horns; `holy` Crusader's Charge: flames left along the furrow; `shoulder`: a pauldron
##   of two chevrons that bursts into a ring on contact; `skull` Skull Splitter: a horned skull leaping;
## - `decree` Emperor's Decree: a laurel; `gambit` Champion's Gambit: a blade, and a ring of blades on the spin;
## - `march` Iron March: a swinging spiked ball on a chain.

const LOOK := &"might_sp_charge"
const AFTER_TICKS := 40
const FURROW := 22.0
const LEAD := 80.0
const LEAD_LIFT := 84.0
const EMBLEM := 90.0
const CHEVRONS := 3
const CHEVRON_GAP := 20.0
const CHEV_W := 30.0
const STONES := 3
const CLAWS := 3
const CLAW_GAP := 13.0
const FLAMES := 3
const FLAME_SIZE := 30.0
const SWING := 0.25
const BLADES := 4
## The gambit blades' ring radius and height over the floor.
const GAMBIT_RING := 44.0
const GAMBIT_LIFT := 40.0
## The bull: where it starts and ends ahead of the caster, its height over the floor, its size against the emblem.
const BULL_FROM := 40.0
const BULL_TO := 190.0
const BULL_LIFT := 46.0
const BULL_SIZE := 0.6
## The creature kit's bull and bear charging (rollout): their length in fighter heights, the gait (cycles a tick), and where the bear
## runs ahead of the caster; the bear's paw print is left behind it on the floor.
const BULL_LEN := 1.9
const BEAR_LEN := 2.6
const BEAST_STRIDE := 0.1
const BEAR_LEAD := 100.0
const BEAR_PAW_BACK := 0.9
## The Skull Splitter's skull against the emblem.
const SKULL_SPLIT := 0.55
## Crusader's Charge: the mace ball and the glow round it stay compact (shares of the emblem), so neither
## fighter is covered.
const HOLY_BALL := 0.17
const HOLY_WASH := 0.45
const HOLY_WASH_ALPHA := 0.2
## The emblem stands at most this share of the hit's far end ahead of the caster; a long creature (bull, bear) keeps its
## whole body inside the hit: `half` of its length past its lead at most.
const LEAD_SHARE := 0.7
## The emblem is at most this many times the hit's half width, and a creature's length in fighter heights is at most the *_FIT below.
const EMBLEM_PER_HALF := 3.4
const BULL_FIT := 1.5
const BEAR_FIT := 2.0
const BULL_HALF := 60.0
const BEAR_HALF := 85.0
## The bear's scale is at most this per px of the hit's half width.
const BEAR_PER_HALF := 0.03


func after_ticks() -> int:
	return AFTER_TICKS


func ghost(_f: FighterState, colors: Array) -> Dictionary:
	return {"color": Color(colors[0], 0.4 * yield_share()), "every": 3, "most": 3, "life": 10}


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var origin := to_screen(run.origin)
	var colors: Array = run.colors
	if part(run) == 0 and int(run.at) >= a.move_start and origin.distance_to(feet) > 8.0:
		band_line(origin, feet, Color(style().ink.lerp(colors[0], 0.3), 0.55 * al), FURROW * sp_size(run) * 1.4, 3.0, 0.4)
		if run.v == &"holy":
			for k in FLAMES:
				flame(origin.lerp(feet, (k + 0.5) / FLAMES), FLAME_SIZE * sp_size(run) * 1.4, colors, 0.9 * al, k + int(run.seed))
	if (run.v == &"wedge" or run.v == &"shoulder") and part(run) == 0 and int(run.at) >= a.move_start:
		_wake(run, feet, al)
	if run.v == &"gambit" and part(run) != 0:
		var sz := EMBLEM * sp_size(run)
		each_round(BLADES, float(tick()) * 0.3, func(ang: float, k: int) -> void:
			if not orbit_near(ang):
				_gambit_blade(feet, ang, k, sz, colors, al))
	if int(run.at) < a.startup and part(run) == 0:
		floor_arc(feet, 36.0 * (1.4 - 0.4 * startup_share(run)), 0.0, TAU, Color(colors[0], al * startup_share(run)), 3.0)


## One of the Champion's Gambit blades circling the caster: on the floor circle at `ang`, at waist height.
func _gambit_blade(feet: Vector2, ang: float, k: int, s: float, colors: Array, al: float) -> void:
	var p := ground(feet, Vector2.from_angle(ang) * GAMBIT_RING * orbit_scale(ang)) - Vector2(0, GAMBIT_LIFT)
	var dir := Vector2.from_angle(ang + PI * 0.5) * Vector2(1, ArenaView.Y_SCALE).normalized()
	blade(p, dir, s * 0.8 * orbit_scale(ang), 16.0, colors, al * (0.5 if k % 2 else 1.0))


func draw_over(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	if int(run.at) < a.startup * 0.4 and part(run) == 0:
		return
	var dir := ahead(run)
	var s := minf(EMBLEM * sp_size(run), hit_half(run, EMBLEM) * EMBLEM_PER_HALF)
	var far := hit_far(run, LEAD / LEAD_SHARE)
	var lead_at := minf(LEAD, far * LEAD_SHARE)
	var lift := LEAD_LIFT
	if run.v == &"bull":
		# The bull runs forward each tick, past the caster and on, low over the floor, not stuck on the bars.
		var run_u := clampf(float(int(run.at) - a.startup * 0.4) / maxf(float(a.startup + a.active), 1.0), 0.0, 1.0)
		lead_at = lerpf(BULL_FROM, minf(BULL_TO, maxf(far - BULL_HALF, BULL_FROM + 10.0)), ease_out(run_u))
		lift = BULL_LIFT
		s *= BULL_SIZE
	if run.v in [&"wedge", &"shoulder", &"gambit", &"decree", &"lunge"]:
		lift = LOW_LIFT
	var c := feet + dir * lead_at - Vector2(0, lift)
	var colors: Array = run.colors
	var st := style()
	drop_shadow(feet + dir * lead_at, lift, 44.0, al)
	if run.v == &"bull" and int(run.at) >= a.startup:
		dust(feet + dir * (lead_at - 20.0), 30.0, fmod(float(tick()) / 12.0, 1.0), al, tick() / 12, 5)
	speed_lines(c, dir, 5, 60.0, 34.0, al, colors, int(run.seed) + 1)
	speed_lines(c, dir, 3, 30.0, 26.0, al, colors, int(run.seed))
	match run.v:
		&"wedge", &"shoulder":
			# Big wedge blades streaking in behind the guard (the arrow pairs the charge had, larger and sharper).
			for k in 2:
				var wp := c - dir * (WEDGE_BACK + k * WEDGE_GAP)
				var wo := dir.orthogonal() * WEDGE_SPREAD
				var wlen := minf(WEDGE_LEN, maxf(far - lead_at - WEDGE_END_PAD, WEDGE_MIN))
				var wtip := wp + dir * wlen
				solid_blade(wp - dir * wlen * 0.4 + wo, wtip, WEDGE_W, lit_tone(colors[0]), al)
				solid_blade(wp - dir * wlen * 0.4 - wo, wtip, WEDGE_W, lit_tone(colors[0]), al)
			_shoulder_guard(c, dir, colors, al, minf(GUARD_R, hit_half(run, GUARD_R) * GUARD_PER_HALF))
			if run.v == &"shoulder" and int(run.hit_tick) >= 0:
				floor_arc(to_screen(run.hit_pos), 30.0 + 40.0 * burst_u(run), 0.0, TAU, Color(colors[1], al * burst_fade(run)), 4.0)
		&"rocks":
			_rubble_wave(run, feet, dir, colors, al)
		&"paw":
			# A great paw print pressed into the floor under the lead: a raised pad, four toe pads, claws.
			var bear_len := minf(minf(BEAR_LEN, BEAR_FIT), hit_half(run, BEAR_FIT / BEAR_PER_HALF) * BEAR_PER_HALF)
			var bear_at := feet + dir * minf(BEAR_LEAD, maxf(hit_far(run, BEAR_LEAD) - BEAR_HALF * bear_len / BEAR_FIT, 20.0))
			var bearx := 1.0 if dir.x >= 0.0 else -1.0
			StageCreatures.quadruped(self, bear_at, bearx, bear_len, &"bear", Color(colors[0], 1.0), al, float(tick()) * BEAST_STRIDE)
			# Two paw prints left behind it on the floor.
			var pad_c := Color(st.bone.lerp(colors[0], 0.5), 1.0)
			for k in 2:
				var pg := feet - dir * (20.0 + 22.0 * k)
				floor_plate(pg, 16.0, 16.0 * ArenaView.Y_SCALE, 4.0, pad_c, al * (1.0 - 0.3 * k))
				for q in 3:
					floor_plate(pg + Vector2((q - 1) * 11.0, -16.0 * ArenaView.Y_SCALE - 3.0), 5.0, 5.0 * ArenaView.Y_SCALE, 3.0, pad_c, al * (1.0 - 0.3 * k))
		&"lunge":
			_beast_spear(c, dir, s, colors, al)
		&"bull":
			var bull_at := feet + dir * lead_at
			var bsx := 1.0 if dir.x >= 0.0 else -1.0
			StageCreatures.quadruped(self, bull_at, bsx, minf(BULL_LEN, BULL_FIT), &"bull", Color(colors[0], 1.0), al, float(tick()) * BEAST_STRIDE)
		&"holy":
			wash(c, s * HOLY_WASH, Color(colors[1], HOLY_WASH_ALPHA * al))
			spiked_ball(c, s * HOLY_BALL, 8, lit_tone(st.stone_light.lerp(colors[0], 0.35)), al)
		&"skull":
			skull(c - Vector2(0, 8), s * SKULL_SPLIT, al, true, feet + dir * LEAD)
		&"decree":
			_decree(run, c, dir, colors, al)
		&"gambit":
			if part(run) == 0:
				_lance(c, dir, colors, al)
			else:
				each_round(BLADES, float(tick()) * 0.3, func(ang: float, k: int) -> void:
					if orbit_near(ang):
						_gambit_blade(feet, ang, k, s, colors, al))
		&"march":
			var ang := float(tick()) * SWING
			var ball := c - dir * 6.0 + Vector2(cos(ang), sin(ang)) * s * 0.55
			chain_line(c - dir * 6.0, ball, 3, colors, al, 8.0)
			drop_shadow(feet + dir * LEAD + (ball - c), LEAD_LIFT, 18.0, al)
			spiked_ball(ball, s * 0.2, 6, st.stone_light.lerp(colors[0], 0.25), al)


func draw_floor(run: Dictionary, al: float) -> void:
	if int(run.hit_tick) >= 0:
		sp_impact(to_screen(run.hit_pos), sp_radius(run, 0.7), burst_u(run), burst_fade(run) * al, run.colors)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var origin := to_screen(run.origin)
	var feet := to_screen(run.pos)
	band_line(origin, feet, Color(style().ink, 0.3 * al), FURROW, 0.0, 0.0)


## Round 5 pieces. Sizes are fixer-set in px (a fighter is 64 px tall) so they read at fight distance.
## The shoulder charges lead low (over the waist), clear of the health bars.
const LOW_LIFT := 50.0
const WAKE_PUFFS := 6
const WAKE_STEP := 8.0
const WAKE_CHEVRONS := 3
const WAKE_CHEV_GAP := 14.0
const WAKE_CHEV_ARM := 24.0
## The wedge blades: length, width, spread either side, first distance behind the guard and the gap between pairs (px).
const WEDGE_LEN := 110.0
## The wedge blades end this far short of the hit's far end, at least this long.
const WEDGE_END_PAD := 20.0
const WEDGE_MIN := 50.0
const WEDGE_W := 40.0
const WEDGE_SPREAD := 46.0
const WEDGE_BACK := 0.0
const WEDGE_GAP := 18.0
const GUARD_R := 38.0
const GUARD_SPIKES := 3
## The guard is at most this many times the hit's half width in radius.
const GUARD_PER_HALF := 1.2
const RUBBLE := 6
const RUBBLE_R := 26.0
const SPEAR_LEN := 150.0
const LANCE_LEN := 170.0
const DECREE_R := 70.0


## Arena Rush and Shoulder Charge: floor chevrons lying on the path behind the charger, and a dust wake rolling off it.
func _wake(run: Dictionary, feet: Vector2, al: float) -> void:
	var dir := ahead(run)
	var side := dir.orthogonal() * Vector2(1, 1)
	var colors: Array = run.colors
	for k in WAKE_CHEVRONS:
		var p := feet - dir * (20.0 + k * WAKE_CHEV_GAP)
		var pts := PackedVector2Array([p - dir * 14.0 + side * WAKE_CHEV_ARM * ArenaView.Y_SCALE * 1.5, p + dir * 12.0, p - dir * 14.0 - side * WAKE_CHEV_ARM * ArenaView.Y_SCALE * 1.5])
		var fade := al * (1.0 - 0.18 * k)
		v.draw_polyline(pts, Color(style().ink, 0.8 * fade), 11.0)
		v.draw_polyline(pts, Color(colors[0], fade), 6.0)
		v.draw_polyline(pts, Color(lit_tone(colors[1]), 0.9 * fade), 2.0)
	for k in count(WAKE_PUFFS):
		var u := fmod(float(tick()) / 16.0 + float(k) / WAKE_PUFFS, 1.0)
		var at := feet - dir * (16.0 + WAKE_STEP * k) + side * ((noise(k, int(run.seed)) - 0.5) * 36.0 * ArenaView.Y_SCALE * 2.0)
		cloud(at - Vector2(0, 6.0 + 14.0 * u), 36.0 + 20.0 * u, 20.0 + 10.0 * u, 3, Color(style().stone_light.lerp(style().bone, 0.45), 0.6), al * (1.0 - u), k + int(run.seed))


## A solid shoulder guard leading the charge: a steel dome, a lit rim plate and spikes ahead, over a shadow.
func _shoulder_guard(c: Vector2, dir: Vector2, colors: Array, al: float, guard_r := GUARD_R) -> void:
	var st := style()
	var steel := st.stone_light.lerp(st.bone, 0.3).lerp(colors[0], 0.25)
	var o := dir.orthogonal()
	solid_ball(c, guard_r * 1.15, steel, al)
	var plate := PackedVector2Array([c - dir * guard_r * 0.9 + o * guard_r * 1.1, c + dir * guard_r * 0.7 + o * guard_r * 0.7,
		c + dir * guard_r * 1.0, c + dir * guard_r * 0.7 - o * guard_r * 0.7, c - dir * guard_r * 0.9 - o * guard_r * 1.1])
	inked_thick(plate, Color(lit_tone(steel), al * 0.9), 3.0)
	for k in GUARD_SPIKES:
		var off := o * (k - 1) * guard_r * 0.7
		solid_blade(c + off + dir * guard_r * 0.6, c + off + dir * guard_r * 1.7, 12.0, st.bone, al)
	solid_ball(c - dir * 4.0, guard_r * 0.55, lit_tone(colors[1]), al * 0.8)


## Avalanche Charge: a rolling wave of boulders across the front with dust, each with a shadow.
func _rubble_wave(run: Dictionary, feet: Vector2, dir: Vector2, colors: Array, al: float) -> void:
	var o := dir.orthogonal()
	for k in RUBBLE:
		var row := k % 3
		var lane := (float(k) / (RUBBLE - 1) - 0.5) * 2.0
		var p := feet + dir * (30.0 + 44.0 * row) + o * lane * 46.0 * ArenaView.Y_SCALE * 1.6
		var hop := absf(sin(float(tick()) * 0.4 + k * 1.3)) * 14.0
		drop_shadow(p, hop, 36.0, al)
		rock(p - Vector2(0, hop + 14.0), RUBBLE_R * (1.0 - 0.1 * row), k + int(run.seed), al, colors[0])
	for k in count(4):
		dust(feet - dir * (10.0 + 30.0 * k), 50.0, fmod(float(tick()) / 12.0 + k * 0.25, 1.0), al, tick() / 12 + k, 5)


## Beast Lunge: a thick lit spear with a bone head, and a beast's claw glow lunging ahead of it.
func _beast_spear(c: Vector2, dir: Vector2, s: float, colors: Array, al: float) -> void:
	var st := style()
	var o := dir.orthogonal()
	var len := SPEAR_LEN
	solid_blade(c - dir * len * 0.5, c + dir * len * 0.35, 13.0, st.wood_light, al)
	solid_blade(c + dir * len * 0.3, c + dir * len * 0.75, 30.0, lit_tone(st.bone), al)
	for k in CLAWS:
		var off := o * (k - 1) * 20.0
		band_line(c + off - dir * len * 0.1, c + off + dir * len * 0.45, Color(lit_tone(colors[1]), 0.9 * al), 5.0, 3.0, 0.7)


## Champion's Gambit: a bold gold lance with a bright trail.
func _lance(c: Vector2, dir: Vector2, colors: Array, al: float) -> void:
	var st := style()
	var gold := lit_tone(st.grace.lerp(colors[1], 0.3))
	band_line(c - dir * LANCE_LEN * 0.9, c - dir * LANCE_LEN * 0.2, Color(gold, 0.6 * al), 18.0, 4.0, 0.4)
	solid_blade(c - dir * LANCE_LEN * 0.4, c + dir * LANCE_LEN * 0.4, 16.0, st.wood_light.lerp(gold, 0.3), al)
	solid_blade(c + dir * LANCE_LEN * 0.3, c + dir * LANCE_LEN * 0.8, 34.0, gold, al)
	solid_ball(c - dir * LANCE_LEN * 0.1, 15.0, gold, al)


## Emperor's Decree: a big gold laurel wreath facing forward with a sealed scroll slamming down in it.
func _decree(run: Dictionary, c: Vector2, dir: Vector2, colors: Array, al: float) -> void:
	var st := style()
	wash(c, DECREE_R * 1.5, Color(colors[1], 0.12 * al))
	laurel(c, DECREE_R, PI * 0.05, PI * 0.95, 9, colors, al, 1.0)
	laurel(c, DECREE_R, PI * 1.05, PI * 1.95, 9, colors, al, 1.0)
	solid_ball(c, 14.0, st.health, al)
