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
const BULL_FROM := -20.0
const BULL_TO := 190.0
const BULL_LIFT := 46.0
const BULL_SIZE := 0.6
## The creature kit's bull and bear charging (rollout): their length in fighter heights, the gait (cycles a tick), and where the bear
## runs ahead of the caster; the bear's paw print is left behind it on the floor.
const BULL_LEN := 1.9
const BEAR_LEN := 1.8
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
	var s := EMBLEM * sp_size(run)
	var lead_at := LEAD
	var lift := LEAD_LIFT
	if run.v == &"bull":
		# The bull runs forward each tick, past the caster and on, low over the floor, not stuck on the bars.
		var run_u := clampf(float(int(run.at) - a.startup * 0.4) / maxf(float(a.startup + a.active), 1.0), 0.0, 1.0)
		lead_at = lerpf(BULL_FROM, BULL_TO, ease_out(run_u))
		lift = BULL_LIFT
		s *= BULL_SIZE
	var c := feet + dir * lead_at - Vector2(0, lift)
	var colors: Array = run.colors
	var st := style()
	drop_shadow(feet + dir * lead_at, lift, 44.0, al)
	if run.v == &"bull" and int(run.at) >= a.startup:
		dust(feet + dir * (lead_at - 50.0), 50.0, fmod(float(tick()) / 12.0, 1.0), al, tick() / 12, 5)
	speed_lines(c, dir, 5, 60.0, 34.0, al, colors, int(run.seed) + 1)
	speed_lines(c, dir, 3, 30.0, 26.0, al, colors, int(run.seed))
	match run.v:
		&"wedge", &"shoulder":
			for k in CHEVRONS if run.v == &"wedge" else 2:
				var p := c - dir * k * CHEVRON_GAP
				var o := dir.orthogonal() * s * 0.4
				var tip := p + dir * s * 0.2
				solid_blade(p - dir * s * 0.2 + o, tip, CHEV_W, lit_tone(colors[0]), al)
				solid_blade(p - dir * s * 0.2 - o, tip, CHEV_W, lit_tone(colors[0]), al)
			if run.v == &"shoulder" and int(run.hit_tick) >= 0:
				floor_arc(to_screen(run.hit_pos), 30.0 + 40.0 * burst_u(run), 0.0, TAU, Color(colors[1], al * burst_fade(run)), 4.0)
		&"rocks":
			for k in STONES:
				var wob := sin(float(tick()) * 0.5 + k * 2.0) * 9.0
				rock(c - dir * (k * 24.0 + 6.0) + Vector2(0, wob), s * (0.3 - 0.04 * k), k + int(run.seed), al, colors[0])
			dust(feet, 40.0, fmod(float(tick()) / 9.0, 1.0), al, tick() / 9, 4)
		&"paw":
			# A great paw print pressed into the floor under the lead: a raised pad, four toe pads, claws.
			var pg := feet + dir * LEAD * BEAR_PAW_BACK
			var bear_at := feet + dir * BEAR_LEAD
			var bearx := 1.0 if dir.x >= 0.0 else -1.0
			StageCreatures.quadruped(self, bear_at, bearx, BEAR_LEN, &"bear", Color(colors[0], 1.0), al, float(tick()) * BEAST_STRIDE)
			s *= 0.55
			var pad_c := Color(st.bone.lerp(colors[0], 0.5), 1.0)
			floor_plate(pg, s * 0.34, s * 0.34 * ArenaView.Y_SCALE, 6.0, pad_c, al)
			for k in 4:
				var p := pg + Vector2((k - 1.5) * s * 0.3, -s * 0.3 * ArenaView.Y_SCALE - (0.1 if k % 3 != 0 else 0.0) * s)
				floor_plate(p, s * 0.12, s * 0.12 * ArenaView.Y_SCALE, 5.0, pad_c, al)
				solid_spike(p + Vector2(0, -2.0), s * 0.2, s * 0.08, colors[1], al)
		&"lunge":
			band_line(c - dir * s * 0.7, c + dir * s * 0.6, Color(st.wood_light, al), 5.0, 3.0, 0.8)
			inked(PackedVector2Array([c + dir * s * 0.55 + dir.orthogonal() * 7.0, c + dir * s * 0.9, c + dir * s * 0.55 - dir.orthogonal() * 7.0]), Color(st.bone, al), 2.5)
			for k in CLAWS:
				var o := dir.orthogonal() * (k - 1) * CLAW_GAP
				band_line(c + o - dir * s * 0.5 - Vector2(0, 10), c + o - dir * s * 0.1 + Vector2(0, 10), Color(colors[1], 0.9 * al), 3.0, 3.0, 0.6)
		&"bull":
			var bull_at := feet + dir * lead_at
			var bsx := 1.0 if dir.x >= 0.0 else -1.0
			StageCreatures.quadruped(self, bull_at, bsx, BULL_LEN, &"bull", Color(colors[0], 1.0), al, float(tick()) * BEAST_STRIDE)
		&"holy":
			wash(c, s * HOLY_WASH, Color(colors[1], HOLY_WASH_ALPHA * al))
			spiked_ball(c, s * HOLY_BALL, 8, lit_tone(st.stone_light.lerp(colors[0], 0.35)), al)
		&"skull":
			skull(c - Vector2(0, 8), s * SKULL_SPLIT, al, true, feet + dir * LEAD)
		&"decree":
			laurel(c, s * 0.5, PI * 0.15, PI * 0.85, 6, colors, al, ArenaView.Y_SCALE)
			laurel(c, s * 0.5, PI * 1.15, PI * 1.85, 6, colors, al, ArenaView.Y_SCALE)
		&"gambit":
			if part(run) == 0:
				blade(c - dir * s * 0.3, dir, s * 0.9, 12.0, colors, al)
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
