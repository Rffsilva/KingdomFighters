extends HuntStage
## Blink strikes through the prey from several sides (The Final Hunt and its shot, Vanishing Assault's three
## stabs, Hidden Blade Barrage and its finish, Final Contract). The Final Hunt: the hunter fades and nine cuts
## cross the prey one a hit into a nine-pointed star, a reticle locks for the last shot, the star stays cut in
## the floor. Vanishing Assault: a puff of smoke where the hunter vanishes, each stab draws one side of a
## triangle round the prey, three daggers stand in the floor at its corners. Hidden Blade Barrage: blades
## thrust in at the prey from every side like a closing urchin, then one wide cut; thrust marks ring the floor.
## Final Contract: a contract unrolls over the hunter and its seal is pressed; one cut runs through the prey and
## the seal stamps on it, then lies on the floor.
## Spaces: the star, triangle, thrust marks and seal decal on the floor; the daggers standing in it; cuts and
## thrusts at chest height through the prey; the scroll over the hunter's head.

const LOOK := &"hunt_blink"
const AFTER_TICKS := 120
## What stays round the caster itself (a cast mark, the scroll, a vanish): within this many px.
const NEAR_CAP := 55.0
## Cuts: half their length through the prey, their width.
const CUT_THICK := 4.0
const FLASH_R := 60.0
const CUT_HALF := 130.0
const CUT_WIDTH := 20.0
## Ticks a cut stays bright before it dims to a scar.
const CUT_BRIGHT := 8
## The Final Hunt: cuts in the star, the reticle's size.
const STAR_CUTS := 7
## When the first cut is made (ticks from the run's start) and the ticks between cuts: the Final Hunt's rehits,
## Vanishing Assault's stabs.
const STAR_START := 4
const STAR_EVERY := 4
const STAB_EVERY := 10
const RETICLE := 66.0
## Vanishing Assault: the triangle's radius round the prey; a smoke puff's size and puffs.
const TRIANGLE := 100.0
const SMOKE := 80.0
const TRI_THIN := 0.7
const X_ARM := 120.0
const X_TICKS := 18.0
const GHOST_H := 100.0
const SMOKE_PUFFS := 6
## Vanishing Assault: the afterimage's opacity and the slash lines' half length where the hunter vanished.
const VANISH_GHOST := 0.55
const VANISH_SLASH := 90.0
## Hidden Blade Barrage: thrusts drawn at once, how far out they start, their length.
const THRUSTS := 12
const THRUST_FROM := 120.0
const THRUST_LENGTH := 110.0
## Final Contract: the scroll's width and height over the head; the seal's radius.
const SCROLL_W := 190.0
const SCROLL_H := 150.0
## The scroll stands on the floor this many px below the hunter's feet line, the seal's thickness and its drop height.
const SCROLL_FOOT := 34.0
const SEAL_THICK := 9.0
const SEAL_DROP := 110.0
const SCROLL_LIFT := 44.0
const SCROLL_SIDE := 120.0
const SEAL := 40.0
## How much of the hunter shows while it blinks.
const BLINK_ALPHA := 0.25
const MARK_DEPTH := 3.0
const MARK_GLOW := 0.8
const SEAL_TILT := 0.7
const SCROLL_THICK := 16.0
const SCROLL_D := 150.0
const SEAL_H := 26.0
## Final Contract: ticks the scroll takes to fade after the cut, the stamped seal's size and its plate's opacity.
const SCROLL_FADE := 8.0
const STAMP_SIZE := 1.9
const STAMP_PLATE := 0.5


func after_ticks() -> int:
	return AFTER_TICKS


## Keeps the shared projectile look (SkillStage.keep_projectiles): The Final Hunt's shot flies with its shared head: the stage draws the reticle, not the shot.
func keep_projectiles() -> bool:
	return true


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super(run, sim, i, f)
	run.smoke = []


func body_alpha(run: Dictionary, _f: FighterState) -> float:
	var a: ActionData = run.action
	var at := int(run.at)
	if a.move_frames > 0 and at >= a.move_start and at < a.move_start + a.move_frames + 1:
		return BLINK_ALPHA
	return 1.0


func ghost(_f: FighterState, colors: Array) -> Dictionary:
	return {"color": Color(style().ink.lerp(colors[0], 0.5), 0.55 * yield_share()), "every": 3, "most": 5, "life": 14}


func draw_under(run: Dictionary, _f: FighterState, _feet: Vector2, al: float) -> void:
	_floor(run, al)
	reach_mark(run, al)
	move_streak(run, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	_floor(run, al)


## Angle of cut k of the run (a star for the Final Hunt, a triangle's sides for Vanishing Assault).
func _cut_angle(run: Dictionary, k: int) -> float:
	match kind(run):
		&"star":
			return PI * 4.0 * k / STAR_CUTS + 0.2
		&"triangle":
			return TAU * k / 3.0 + PI * 0.5
		_:
			return float(int(run.facing)) * TAU / 8.0


## The cuts made so far: [angle, tick it was made (from the run's start)].
func _cuts(run: Dictionary) -> Array:
	var out := []
	var a: ActionData = run.action
	var since := int(run.at) - a.startup
	match kind(run):
		&"star":
			var made := STAR_CUTS if part(run) > 0 or ended(run) else clampi(since / maxi(a.rehit_interval, 1) + 1, 0, STAR_CUTS)
			for k in made:
				out.append(k)
		&"triangle":
			var made := part(run) + (1 if since >= 0 else 0)
			if ended(run):
				made = 3
			for k in mini(made, 3):
				out.append(k)
		&"contract":
			if since >= 0 or ended(run):
				out.append(0)
	return out


func _cut_line(run: Dictionary, k: int, prey: Vector2) -> Array:
	var c := chest(prey)
	match kind(run):
		&"triangle":
			var p1 := c + Vector2.from_angle(_cut_angle(run, k)) * mark_r(run, TRIANGLE) * Vector2(1.0, ArenaView.Y_SCALE)
			var p2 := c + Vector2.from_angle(_cut_angle(run, k + 1)) * mark_r(run, TRIANGLE) * Vector2(1.0, ArenaView.Y_SCALE)
			return [p1 + (p1 - p2) * 0.25, p2 + (p2 - p1) * 0.25]
		&"contract":
			var d := ground(Vector2.ZERO, sim_dir(int(run.facing))).normalized()
			var half := minf(CUT_HALF * 1.8, hit_radius(run, CUT_HALF * 1.8))
			return [c - d * half, c + d * half]
		_:
			var d := Vector2.from_angle(_cut_angle(run, k))
			var half := mark_r(run, CUT_HALF)
			return [c - d * half, c + d * half]


func draw_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var prey := prey_feet(run)
	var a: ActionData = run.action
	var at := int(run.at)
	var t := run_tick(run)
	var since := at - a.startup
	var end_fade := (1.0 - clampf(float(since_end(run)) / 30.0, 0.0, 1.0)) if ended(run) else 1.0
	# The cuts: bright as they are made, then a thin scar hanging a while.
	var cuts := _cuts(run)
	for k in cuts:
		var ln := _cut_line(run, k, prey)
		var made := _made_tick(run, k)
		var fresh := 1.0 - clampf(float(t - made) / CUT_BRIGHT, 0.0, 1.0)
		var w := CUT_WIDTH * (0.4 + 0.6 * fresh)
		var thick := w * CUT_THICK * (TRI_THIN if kind(run) == &"triangle" else 1.0)
		cut_crescent(ln[0], ln[1], thick, Color(colors[0], 1.0), al * end_fade * (0.5 + 0.5 * fresh))
		if kind(run) == &"triangle":
			band_line(ln[0], ln[1], Color(lit_tone(Color(colors[1], 1.0)), 0.9 * al * end_fade), 6.0, 3.0, 0.7)
			var xf := 1.0 - clampf(float(t - made) / X_TICKS, 0.0, 1.0)
			if xf > 0.0:
				var cc := chest(prey)
				var dd: Vector2 = ((ln[1] as Vector2) - (ln[0] as Vector2)).normalized()
				for sg in [-1.0, 1.0]:
					var arm: Vector2 = dd.rotated(0.9 * float(sg)) * mark_r(run, X_ARM) * (0.6 + 0.4 * (1.0 - xf))
					bold_blade(cc - arm, cc + arm, 26.0, colors, al * end_fade * minf(1.0, xf * 2.0), false)
		if fresh > 0.0:
			band_line(ln[0], ln[1], Color(lit_tone(Color(colors[1], 1.0)), al * fresh), w * 0.7, 0.0, 0.0)
			knife(ln[1], ((ln[1] as Vector2) - ln[0]).normalized(), mark_r(run, 100.0), colors, al * fresh, true)
			impact(chest(prey), prey, mark_r(run, FLASH_R), colors, al * end_fade, 1.0 - fresh, k)
	match kind(run):
		&"star":
			pass
		&"triangle":
			# Smoke where the hunter vanishes, at the start of each stab.
			if not ended(run) and at < 4:
				var key := "%d" % part(run)
				var smoke: Array = run.smoke
				if not smoke.any(func(s): return s[0] == key):
					smoke.append([key, to_screen(run.pos), v.sim.tick])
			for s in run.smoke:
				var u := clampf(float(v.sim.tick - int(s[2])) / 24.0, 0.0, 1.0)
				if u < 1.0:
					# The hunter's dark shape fades where it vanished, three slash lines tearing through the spot.
					figure(s[1], GHOST_H, Color(style().void_color.lerp(Color(colors[1], 1.0), 0.2), VANISH_GHOST * (1.0 - u) * al), Color(lit_tone(Color(colors[0], 1.0)), (1.0 - u) * al), 0.0)
					var hc: Vector2 = (s[1] as Vector2) - Vector2(0, GHOST_H * 0.5)
					for q in 3:
						var sd := Vector2.from_angle(-0.5 + 0.5 * float(q) + 0.2 * noise(q, int(s[2])))
						var reach := minf(VANISH_SLASH, NEAR_CAP) * (0.6 + 0.4 * minf(1.0, u * 4.0))
						band_line(hc - sd * reach, hc + sd * reach, Color(lit_tone(Color(colors[1], 1.0)), 0.9 * (1.0 - u) * al), 6.0, 0.0, 0.0)
		&"barrage":
			if part(run) == 0 and not ended(run) and since >= -2:
				for n in count(THRUSTS):
					var cycle := fposmod(float(since + n * 2) / 6.0, 1.0)
					var ang := TAU * noise(n, int(run.seed) + since / 6)
					var d := Vector2(cos(ang), sin(ang) * ArenaView.Y_SCALE)
					var tl := mark_r(run, THRUST_LENGTH)
					var tip := chest(prey) + d * lerpf(mark_r(run, THRUST_FROM), 18.0, ease_in(cycle))
					bold_trail(tip + d * tl * 0.3, -d, tl * 1.4, 16.0, colors, 0.8 * al)
					knife(tip, -d, tl * 0.7, colors, al * (1.0 - cycle * 0.5), true)
					if cycle > 0.8:
						impact(chest(prey), prey, mark_r(run, FLASH_R * 0.6), colors, al, 0.5, n)
			if part(run) == 1 and not ended(run) and since >= 0:
				var u := clampf(float(since + 1) / 6.0, 0.0, 1.0)
				var d := ground(Vector2.ZERO, sim_dir(int(run.facing))).normalized()
				moon_plane(chest(prey), d.rotated(-0.6), mark_r(run, CUT_HALF * 1.2) * ease_out(u), 0.25, Color(colors[0], 1.0), al * (1.0 - u * 0.6), CHEST_LIFT)
		&"contract":
			_contract(run, prey, colors, al * end_fade, since)


## The tick (from the run's start) cut k was made.
func _made_tick(run: Dictionary, k: int) -> int:
	match kind(run):
		&"star":
			return STAR_START + k * STAR_EVERY
		&"triangle":
			return STAR_START + k * STAB_EVERY
	return CUT_BRIGHT


## The lock-on laid on the floor under the prey: four corner brackets turning, thick and glowing.
func _reticle(c: Vector2, size: float, colors: Array, al: float, turn: float) -> void:
	for n in 4:
		var a0 := PI * 0.25 + PI * 0.5 * n + turn
		var sq := Vector2(1.0, ArenaView.Y_SCALE)
		var corner := Vector2.from_angle(a0) * size * sq
		var d1 := Vector2.from_angle(a0 + PI * 0.75) * size * 0.45 * sq
		var d2 := Vector2.from_angle(a0 - PI * 0.75) * size * 0.45 * sq
		floor_crack(PackedVector2Array([c + corner + d1, c + corner, c + corner + d2]), 5.0, MARK_DEPTH, Color(colors[0], 1.0), al, MARK_GLOW)


func _smoke(at: Vector2, s: float, colors: Array, al: float, seed: int) -> void:
	cloud(at - Vector2(0, s * 0.7), at, s, Color(style().ink.lerp(colors[0], 0.1), 1.0), 0.9 * al, seed, 6)


## Final Contract: the scroll unrolls over the hunter and its seal is pressed; at the cut the seal flies to
## the prey and stamps on it.
func _contract(run: Dictionary, prey: Vector2, colors: Array, al: float, since: int) -> void:
	var a: ActionData = run.action
	var home := to_screen(run.origin) + Vector2(0.0, SCROLL_FOOT * 0.5)
	var unroll := ease_out(float(int(run.at) + 1) / a.startup) if not ended(run) else 1.0
	var scroll_al := al * (1.0 - clampf(float(since) / SCROLL_FADE, 0.0, 1.0)) if since >= 0 or ended(run) else al
	if ended(run):
		scroll_al = 0.0
	if scroll_al > 0.01:
		# A scroll lying open on the floor: a paper slab with thick wooden rollers, lines of writing and a wax seal.
		var w := minf(SCROLL_W, NEAR_CAP * 2.0) * unroll
		var paper := Color(style().bone, 1.0)
		cast(home, w * 0.4, SCROLL_THICK * 2.0, scroll_al)
		solid_box(home, w, SCROLL_D, SCROLL_THICK, paper, scroll_al, 0.0)
		light_pool(home, minf(SCROLL_W * 0.9, NEAR_CAP), Color(colors[0], 1.0), 0.5 * scroll_al)
		for sd in [-1.0, 1.0]:
			var roll := ground(home, Vector2(w * 0.5 * float(sd), 0.0))
			solid_pillar(roll + Vector2(0, SCROLL_D * ArenaView.Y_SCALE * 0.5), SCROLL_D * ArenaView.Y_SCALE + 14.0, 18.0, Color(style().wood_light, scroll_al), 1.0)
		for n in int(5 * unroll):
			var y := (float(n) - 2.0) * 12.0 * ArenaView.Y_SCALE - SCROLL_THICK
			v.draw_line(home + Vector2(-w * 0.38, y), home + Vector2(w * (0.38 - 0.18 * float(n % 2)), y), Color(style().ink, 0.75 * scroll_al), 3.0)
		# The wax seal: a thick lit cylinder on the paper.
		var wax := Color(colors[0], 1.0)
		var seal_c := home + Vector2(w * 0.3, 8.0)
		cast(seal_c, 14.0, 30.0, scroll_al)
		solid_post(seal_c, SEAL_H, SEAL * 1.1, wax, scroll_al)
		v.draw_line(seal_c + Vector2(-9, -SEAL_H - 4), seal_c + Vector2(9, -SEAL_H + 6), Color(style().ink, scroll_al), 5.0)
		v.draw_line(seal_c + Vector2(9, -SEAL_H - 4), seal_c + Vector2(-9, -SEAL_H + 6), Color(style().ink, scroll_al), 5.0)
	# The cut: blades lunge from the scroll through the prey and the seal is stamped, a thick wax plate, on the floor under it.
	if since >= 0 or ended(run):
		var pf := prey_feet(run)
		var age := float(since) if not ended(run) else float(a.active + since_end(run) + 4)
		var u := clampf(age / 8.0, 0.0, 1.0)
		var fade := 1.0 - clampf((age - 14.0) / 40.0, 0.0, 1.0)
		var c := chest(prey)
		var d := (c - home).normalized()
		for k in 2:
			var tip := home.lerp(c + d * minf(80.0, hit_radius(run, 80.0)), ease_out(u)) + d.orthogonal() * (float(k) - 0.5) * 30.0
			bold_trail(tip, d, 200.0 * u, 26.0, colors, al * fade)
			bold_blade(tip - d * 120.0, tip + d * 40.0, 24.0, colors, al * fade)
		if u >= 1.0 or ended(run):
			var press := ease_out(clampf((age - 6.0) / 6.0, 0.0, 1.0))
			_seal(pf + Vector2(0, 4), mark_r(run, SEAL * STAMP_SIZE) * (0.7 + 0.3 * press), colors, al * fade * press, true)
			solid_ring(pf, mark_r(run, 92.0), 11.0, Color(lit_tone(Color(colors[1], 1.0)), 1.0), al * fade * press)
			light_pool(pf, mark_r(run, 130.0), Color(colors[0], 1.0), al * fade)
			impact(c, pf, mark_r(run, FLASH_R * 1.1), colors, al, clampf((age - 8.0) / 24.0, 0.0, 1.0), 2)


func _seal(c: Vector2, r: float, colors: Array, al: float, on_floor := false) -> void:
	if al <= 0.01:
		return
	var x := r * 0.35
	if on_floor:
		var k := ArenaView.Y_SCALE
		floor_plate(c, r * 1.1, r * 1.1 * k, 6.0, Color(colors[1], 1.0), al * STAMP_PLATE)
		floor_plate(c, r, r * k, 6.0, Color(colors[0], 1.0), al * STAMP_PLATE)
		for sg in [-1.0, 1.0]:
			floor_crack(PackedVector2Array([c + Vector2(-x * 1.4, -x * 1.4 * k * sg), c + Vector2(x * 1.4, x * 1.4 * k * sg)]), 9.0, MARK_DEPTH * 2.0, Color(style().ink, 1.0), al, 0.2)
		return
	drop_shadow(c + Vector2(0, SCROLL_LIFT * 0.5), SCROLL_LIFT * 0.5, r, al)
	var wax := Color(colors[0], 1.0)
	solid_disc(c + Vector2(0, SEAL_THICK), r, acos(SEAL_TILT), shade_tone(wax), al)
	solid_disc(c, r, acos(SEAL_TILT), wax, al)
	solid_disc(c, r * 0.72, acos(SEAL_TILT), lit_tone(wax), al * 0.7)
	v.draw_line(c + Vector2(-x, -x * SEAL_TILT), c + Vector2(x, x * SEAL_TILT), Color(style().ink, al), 7.0)
	v.draw_line(c + Vector2(x, -x * SEAL_TILT), c + Vector2(-x, x * SEAL_TILT), Color(style().ink, al), 7.0)


func _floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var prey := prey_feet(run)
	var cuts := _cuts(run)
	match kind(run):
		&"star":
			# The star cut into the floor under the prey.
			for k in cuts:
				var d := Vector2.from_angle(_cut_angle(run, k))
				floor_crack(PackedVector2Array([ground(prey, -d * mark_r(run, CUT_HALF) * 0.8), ground(prey, d * mark_r(run, CUT_HALF) * 0.8)]), 8.0, MARK_DEPTH, Color(colors[0], 1.0), 0.7 * al, MARK_GLOW)
			var a: ActionData = run.action
			if part(run) == 1 or (ended(run) and since_end(run) < 20):
				var lock := ease_out(float(int(run.at) + 1) / 6.0) if not ended(run) else 1.0
				_reticle(prey, mark_r(run, RETICLE) * (1.6 - 0.6 * lock), colors, al * ((1.0 - clampf(float(since_end(run)) / 30.0, 0.0, 1.0)) if ended(run) else 1.0), lock * PI * 0.25)
		&"triangle":
			if cuts.size() >= 3 or ended(run):
				for k in 3:
					var foot := ground(prey, Vector2.from_angle(_cut_angle(run, k)) * mark_r(run, TRIANGLE))
					var lean := (prey - foot).normalized().x * 0.6
					stuck(foot, lean, 80.0, colors, al, &"needle")
		&"barrage":
			if part(run) == 1 or ended(run):
				for n in 16:
					var d := Vector2.from_angle(TAU * n / 16.0)
					floor_crack(PackedVector2Array([ground(prey, d * mark_r(run, 60.0)), ground(prey, d * mark_r(run, 100.0))]), 8.0, MARK_DEPTH, Color(colors[0], 1.0), 0.8 * al, MARK_GLOW)
		&"contract":
			if ended(run):
				_seal(prey + Vector2(0, 4), mark_r(run, SEAL * 1.8), colors, al * 0.85, true)
