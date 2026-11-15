extends "res://scripts/game/stages/might_parts.gd"
## The spear Supers: Avalanche Spear and Arena Impaler. Variants (VARIANTS in group_might.gd):
## - `avalanche`: the rush drives a lance wedge ahead with a pile of rocks shoved before it on the floor and a
##   furrow behind; the Quake throws stone spires up round the caster; the furrow and a ring of rubble stay.
## - `impaler`: a long pike shaft runs from the caster's hands through the prey; the Lift raises the pike and
##   the prey high; the Hurl flings the prey off on an arc of blood; a blood trail stays.

const LOOK := &"might_lance"
const AFTER_TICKS := 120
## Avalanche: the wedge's length and width, rocks shoved ahead, their size; the Quake's spires and height.
const WEDGE := 190.0
const WEDGE_W := 120.0
## The wedge's thickness and the impaler's head size (share of the base 22 px).
const WEDGE_THICK := 34.0
const HEAD_SIZE := 44.0
const PILE := 5
const PILE_ROCK := 16.0
const SPIRES := 7
const SPIRE_H := 120.0
## Impaler: shaft width, how far the Lift raises the prey, the Hurl's arc height and length, blood drops.
const SHAFT_W := 24.0
const LIFT := 90.0
const HURL_H := 120.0
const HURL_LEN := 260.0
const DROPS := 9
## The lift's turn (radians) at most, and its sideways reach at most this many times the hit's half width.
const LIFT_TURN := 0.9
## The prey the pike runs through is held this far (px) inside the hit's far end: the head reaches past it.
const PIKE_INSET := 70.0
const LIFT_PER_HALF := 1.2


func after_ticks() -> int:
	return AFTER_TICKS


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super.start(run, sim, i, f)
	if run.v == &"impaler":
		lock_prey(run, sim, i, f, 320.0)


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if run.v == &"avalanche":
		_furrow(run, feet, al)
	elif part(run) == 0 and int(run.at) < run.action.startup:
		var u := startup_share(run)
		ring(prey_feet(run, 200.0), 50.0 * (1.4 - 0.4 * u), [style().health, run.colors[1]], al * u, 3.0)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if run.v == &"avalanche":
		if part(run) == 0:
			_wedge(run, feet, al)
		else:
			_spires(run, feet, al)
	else:
		_pike(run, feet, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var st := style()
	var feet := to_screen(run.pos)
	if run.v == &"avalanche":
		floor_crack(PackedVector2Array([to_screen(run.origin), feet]), 22.0, 8.0, st.ink, al * 0.6, 0.0)
		for k in count(SPIRES):
			var d := Vector2.from_angle(TAU * (k + 0.5) / SPIRES)
			var pr := 12.0 + 6.0 * noise(k, 2)
			floor_pit(ground(feet, d * 80.0), pr, pr * ArenaView.Y_SCALE, 4.0, st.stone_dark, al)
		return
	var from := ground(feet, flat_dir(run) * 70.0)
	for k in count(DROPS):
		var c := from + ahead(run) * (HURL_LEN * float(k) / DROPS) + Vector2(0, 6.0 * (noise(k, 7) - 0.5))
		var br := 9.0 - 0.6 * k
		floor_pit(c, br, br * ArenaView.Y_SCALE, 2.0, st.health.darkened(0.3), al)


# --- Avalanche Spear ---

## The furrow the rush ploughs from the start, and the Quake's ring and cracks under the caster.
func _furrow(run: Dictionary, feet: Vector2, al: float) -> void:
	var origin := to_screen(run.origin)
	if part(run) == 0:
		if origin.distance_to(feet) > 6.0:
			band_line(origin, feet, Color(style().stone_dark, 0.8 * al), 18.0, 3.0, 0.6)
			dust(feet, 50.0, 0.5, al * 0.7, int(run.seed) + int(run.at) / 4, 5)
		return
	var reach := maxf(float(run.reach), 80.0)
	if int(run.at) < run.action.startup:
		ring(feet, reach * (1.3 - 0.3 * startup_share(run)), run.colors, al * startup_share(run), 4.0)
		return
	var hit := clampf(float(since_active(run)) / 16.0, 0.0, 1.0)
	ring(feet, reach * (0.4 + 0.8 * ease_out(hit)), run.colors, al * (1.0 - hit), 8.0)
	for k in 5:
		var d := Vector2.from_angle(TAU * (k + noise(k, 9)) / 5.0)
		crack(feet, d * 24.0, d, reach, 5.0, [style().stone_dark, run.colors[0]], al, k + int(run.seed),
			ease_out(hit * 2.0), false)


## The lance wedge driven ahead at chest height, rocks shoved before it on the floor.
func _wedge(run: Dictionary, feet: Vector2, al: float) -> void:
	if int(run.at) < run.action.startup - 4:
		return
	var d := ahead(run)
	var chest := feet - Vector2(0, ArenaView.RIG.hip_height + 10.0)
	var len := WEDGE * size_of(run)
	var side := d.orthogonal() * WEDGE_W * 0.5 * size_of(run)
	var st := style()
	var o := d.orthogonal()
	var stone := lit_tone(st.stone_light.lerp(run.colors[0], 0.45))
	cast(feet + d * len * 0.5, side.length(), WEDGE_THICK + ArenaView.RIG.hip_height, al)
	thick(PackedVector2Array([chest + d * len, chest + o * side.length() * 0.9 + d * len * 0.25, chest + o * side.length() * 0.55,
		chest - o * side.length() * 0.55, chest - o * side.length() * 0.9 + d * len * 0.25]), side_vec(WEDGE_THICK), stone, al, INK_HEAVY)
	v.draw_line(chest, chest + d * len, Color(lit_tone(run.colors[1]), al), 4.0)
	for k in count(PILE):
		var off := Vector2(len * (0.7 + 0.25 * noise(k, 1)), (noise(k, 2) - 0.5) * 90.0)
		var foot := ground(feet, flat_dir(run) * off.x + flat_dir(run).orthogonal() * off.y)
		var r := PILE_ROCK * (0.7 + 0.6 * noise(k, 3)) * size_of(run)
		shadow(foot, r, al)
		rock(foot - Vector2(0, r * 0.7), r, k + int(run.seed), al, st.stone_light)


## Stone spires thrown up round the caster by the Quake, front ones over the caster.
func _spires(run: Dictionary, feet: Vector2, al: float) -> void:
	if int(run.at) < run.action.startup:
		return
	var u := clampf(float(since_active(run)) / 10.0, 0.0, 1.0)
	var fade := clampf(1.0 - float(since_active(run) - 20) / 12.0, 0.0, 1.0)
	var reach := maxf(float(run.reach), 80.0) * 0.8
	var st := style()
	for k in count(SPIRES):
		var ang := TAU * (k + 0.5) / SPIRES
		var base := ground(feet, Vector2.from_angle(ang) * reach)
		shadow(base, 16.0, al * fade)
		spire(base, SPIRE_H * size_of(run) * ease_out(u) * (0.7 + 0.5 * noise(k, 5)), 26.0, al * fade,
			st.stone_light, (noise(k, 6) - 0.5) * 0.4)


# --- Arena Impaler ---

## The pike: from the caster's hands through the prey's chest; raised high in the Lift; thrown out in the Hurl.
func _pike(run: Dictionary, feet: Vector2, al: float) -> void:
	var p := part(run)
	var a: ActionData = run.action
	var hands := feet - Vector2(0, ArenaView.RIG.shoulder_height)
	var st := style()
	var prey := hit_inset(run, prey_feet(run, 200.0), PIKE_INSET)
	var chest := prey - Vector2(0, ArenaView.RIG.hip_height + 10.0)
	var d := (chest - hands).normalized()
	if p == 0:
		if int(run.hit_tick) < 0:
			if int(run.at) >= a.startup:
				var u := clampf(float(since_active(run)) / maxf(a.active, 1), 0.0, 1.0)
				_shaft(hands, hands.lerp(chest + d * 40.0, ease_out(u)), run, al)
			return
		_shaft(hands, chest + d * 50.0, run, al)
		_bleed(chest, run, al, 3)
		return
	if p == 1:
		var u := ease_out(startup_share(run)) if int(run.at) < a.startup else 1.0
		# The lift turns the pike up and aside, but never further sideways than the hit is wide.
		var span := maxf((chest - hands).length(), 1.0)
		var turn := minf(LIFT_TURN, asin(clampf(hit_half(run, span) * LIFT_PER_HALF / span, 0.0, 1.0)))
		var top := hands + (chest - hands).rotated(-turn * u * signf(d.x if absf(d.x) > 0.05 else 1.0)) \
			- Vector2(0, LIFT * u)
		_shaft(hands, top + (top - hands).normalized() * 50.0, run, al)
		shadow(prey, 30.0, al)
		_bleed(top, run, al, 4)
		return
	# The Hurl: the pike sweeps forward, an arc of blood follows the prey away.
	var since := since_active(run)
	if since < 0:
		_shaft(hands, hands - Vector2(0, 150.0), run, al)
		return
	var u := clampf(float(since) / 14.0, 0.0, 1.0)
	var fade := 1.0 - u * u
	var start := ground(feet, flat_dir(run) * 70.0) - Vector2(0, LIFT)
	var pts := PackedVector2Array()
	for n in 10:
		var q := float(n) / 9.0 * ease_out(u)
		pts.append(start + ahead(run) * HURL_LEN * q - Vector2(0, HURL_H * 4.0 * q * (1.0 - q)) + Vector2(0, LIFT * q))
	band_polyline(pts, Color(st.health, al * fade), 6.0, 3.0, 0.6)
	_shaft(hands, hands + ahead(run) * 120.0 - Vector2(0, 40.0), run, al * fade)


func _shaft(a: Vector2, b: Vector2, run: Dictionary, al: float) -> void:
	var st := style()
	bar(a, b, SHAFT_W * 1.4, st.wood_light, al)
	var d := (b - a).normalized()
	var s := HEAD_SIZE * size_of(run)
	solid_blade(b - d * 2.0, b + d * s * 1.4, s * 0.8, st.stone_light.lerp(run.colors[0], 0.2), al)


func _bleed(c: Vector2, run: Dictionary, al: float, n: int) -> void:
	for k in n:
		var t := (tick() + k * 7) % 20
		solid_ball(c + Vector2((noise(k, int(run.seed)) - 0.5) * 20.0, t * 2.5), 3.5, style().health, al * (1.0 - t / 20.0), false)
