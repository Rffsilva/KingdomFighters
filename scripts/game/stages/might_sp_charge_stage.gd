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
const FURROW := 11.0
const LEAD := 80.0
const LEAD_LIFT := 84.0
const EMBLEM := 62.0
const CHEVRONS := 3
const CHEVRON_GAP := 14.0
const STONES := 3
const CLAWS := 3
const CLAW_GAP := 13.0
const FLAMES := 3
const FLAME_SIZE := 30.0
const SWING := 0.25
const BLADES := 4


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
	if int(run.at) < a.startup and part(run) == 0:
		floor_arc(feet, 36.0 * (1.4 - 0.4 * startup_share(run)), 0.0, TAU, Color(colors[0], al * startup_share(run)), 3.0)


func draw_over(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	if int(run.at) < a.startup * 0.4 and part(run) == 0:
		return
	var dir := ahead(run)
	var s := EMBLEM * sp_size(run)
	var c := feet + dir * LEAD - Vector2(0, LEAD_LIFT)
	var colors: Array = run.colors
	var st := style()
	shadow(feet + dir * LEAD, 22.0, al)
	speed_lines(c, dir, 3, 30.0, 26.0, al, colors, int(run.seed))
	match run.v:
		&"wedge", &"shoulder":
			for k in CHEVRONS if run.v == &"wedge" else 2:
				var p := c - dir * k * CHEVRON_GAP
				var o := dir.orthogonal() * s * 0.4
				var pts := PackedVector2Array([p - dir * s * 0.2 + o, p + dir * s * 0.2, p - dir * s * 0.2 - o])
				v.draw_polyline(pts, Color(st.ink, 0.8 * al), 9.0)
				v.draw_polyline(pts, Color(colors[0], al), 5.0)
			if run.v == &"shoulder" and int(run.hit_tick) >= 0:
				floor_arc(to_screen(run.hit_pos), 30.0 + 40.0 * burst_u(run), 0.0, TAU, Color(colors[1], al * burst_fade(run)), 4.0)
		&"rocks":
			for k in STONES:
				var wob := sin(float(tick()) * 0.5 + k * 2.0) * 9.0
				rock(c - dir * (k * 24.0 + 6.0) + Vector2(0, wob), s * (0.3 - 0.04 * k), k + int(run.seed), al, colors[0])
			dust(feet, 40.0, fmod(float(tick()) / 9.0, 1.0), al, tick() / 9, 4)
		&"paw":
			v.draw_circle(c, s * 0.34, Color(st.ink, al))
			v.draw_circle(c, s * 0.28, Color(st.bone.lerp(colors[0], 0.5), al))
			for k in 4:
				var p := c + Vector2((k - 1.5) * s * 0.26, -s * 0.34 - (0.06 if k % 3 != 0 else 0.0) * s)
				v.draw_circle(p, s * 0.14, Color(st.ink, al))
				v.draw_circle(p, s * 0.1, Color(st.bone.lerp(colors[0], 0.5), al))
				band_line(p, p + Vector2(0, -s * 0.12), Color(colors[1], al), 2.0, 2.0)
		&"lunge":
			band_line(c - dir * s * 0.7, c + dir * s * 0.6, Color(st.wood_light, al), 5.0, 3.0, 0.8)
			inked(PackedVector2Array([c + dir * s * 0.55 + dir.orthogonal() * 7.0, c + dir * s * 0.9, c + dir * s * 0.55 - dir.orthogonal() * 7.0]), Color(st.bone, al), 2.5)
			for k in CLAWS:
				var o := dir.orthogonal() * (k - 1) * CLAW_GAP
				band_line(c + o - dir * s * 0.5 - Vector2(0, 10), c + o - dir * s * 0.1 + Vector2(0, 10), Color(colors[1], 0.9 * al), 3.0, 3.0, 0.6)
		&"bull":
			horns(c - Vector2(0, 4), s * 1.1, st.bone, al)
			var face := c + Vector2(0, 8)
			v.draw_circle(face, s * 0.3, Color(st.ink, al))
			v.draw_circle(face, s * 0.25, Color(st.stone_light.lerp(colors[0], 0.45), al))
			for sd in [-1.0, 1.0]:
				v.draw_line(face + Vector2(sd * s * 0.15, -s * 0.1), face + Vector2(sd * s * 0.05, -s * 0.04), Color(st.bone, al), 4.0)
			for sd in [-1.0, 1.0]:
				v.draw_circle(face + Vector2(sd * s * 0.06, s * 0.1), s * 0.03, Color(st.ink, al))
		&"holy":
			star(c, s * 0.4, 4, Color(colors[0], al), Color(st.bone, al), tick() * 0.05)
		&"skull":
			skull(c - Vector2(0, 8), s * 0.8, al, true)
		&"decree":
			laurel(c, s * 0.5, PI * 0.15, PI * 0.85, 6, colors, al, 0.9)
			laurel(c, s * 0.5, PI * 1.15, PI * 1.85, 6, colors, al, 0.9)
		&"gambit":
			if part(run) == 0:
				blade(c - dir * s * 0.3, dir, s * 0.9, 12.0, colors, al)
			else:
				each_round(BLADES, float(tick()) * 0.3, func(ang: float, k: int) -> void:
					var p := ground(feet, Vector2.from_angle(ang) * 44.0) - Vector2(0, 40.0)
					blade(p, Vector2.from_angle(ang + PI * 0.5) * Vector2(1, ArenaView.Y_SCALE).normalized(), s * 0.5, 9.0, colors, al * (0.5 if k % 2 else 1.0)))
		&"march":
			var ang := float(tick()) * SWING
			var ball := c - dir * 6.0 + Vector2(cos(ang), sin(ang)) * s * 0.55
			chain_line(c - dir * 6.0, ball, 3, colors, al)
			spiked_ball(ball, s * 0.2, 6, st.stone_light.lerp(colors[0], 0.25), al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var origin := to_screen(run.origin)
	var feet := to_screen(run.pos)
	band_line(origin, feet, Color(style().ink, 0.3 * al), FURROW, 0.0, 0.0)
