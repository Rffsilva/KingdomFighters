extends ArcaneStage
## The arcane growths that stand up out of the floor (Glacier Spikes, Bramble Snare, Overgrowth, Storm of
## Leaves): every piece stands with a foot on the floor, a contact shadow and a rise from nothing, sorted
## against the fighters. Glacier Spikes: ice spikes erupt one after another along the floor behind the live
## shot, growing taller toward the caster's end of the line. Bramble Snare: a ring of thorns shoots up round the
## target and leans inward. Overgrowth: a thicket of tall thorns and vines fills the spot. Storm of Leaves:
## leaves whirl round the spot at several heights. Spikes and thorns hold through the Skill's zone.
## Variant keys: kind (ice, snare, thicket, leaves), pieces.

const LOOK := &"arcane_sp_growth"
const AFTER_TICKS := 300
const RADIUS_DEFAULT := 60.0
const RISE_TICKS := 8
const PIECES_DEFAULT := 14
const SPIKE_SIZE := 19.0
const MIN_R := 52.0
const HOLD_TICKS := 120
const VINE_LOOPS := 2
const VINE_W := 9.0
const VINE_STEP := 22.0
const LINE_PIECES := 9
const LINE_LEN := 260.0
const FADE_TICKS := 30
const LEAF_RINGS := 3
const LEAF_SIZE := 16.0
const DRAW_CAP_SP := 90
## The snare's thorns and vines stand on a ring this share of the hit's radius (the thorns have a width of their own).
const SNARE_RING := 0.6


func after_ticks() -> int:
	return AFTER_TICKS


func draw_cap() -> int:
	return DRAW_CAP_SP


func _kind(run: Dictionary) -> StringName:
	return StringName(vk(run, "kind", &"snare"))


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	sp_flourish(run, feet, al)


func standing(run: Dictionary, al: float) -> void:
	var kind := _kind(run)
	var t := tick() - int(run.start)
	var live_p := live(run)
	if kind == &"ice":
		_ice(run, live_p, al, t)
		return
	var r := hit_radius(run, maxf(zone_radius(run, RADIUS_DEFAULT), MIN_R))
	var spot: Vector2
	var age: int
	var a: float
	if not live_p.is_empty():
		var p: ProjectileState = live_p[0]
		spot = to_screen(p.pos)
		age = p.action.projectile.lifetime - p.ticks_left
		a = al * clampf(life_left(p) * 10.0, 0.0, 1.0)
	elif int(run.hit_tick) >= 0 and tick() - int(run.hit_tick) < HOLD_TICKS:
		# The shot was spent on the target: the growth stays there a while, then withers.
		spot = to_screen(run.hit_pos)
		age = tick() - int(run.hit_tick)
		a = al * clampf(float(HOLD_TICKS - (tick() - int(run.hit_tick))) / FADE_TICKS, 0.0, 1.0)
	else:
		return
	var n := count(int(vk(run, "pieces", PIECES_DEFAULT)))
	for k in n:
		var ang := TAU * k / n + noise(k, 5) * 0.4
		var rad := r * (SNARE_RING if kind == &"snare" else (0.25 + 0.7 * noise(k, 11)))
		var foot := ground(spot, Vector2.from_angle(ang) * rad)
		var grow := clampf(float(age - k) / RISE_TICKS, 0.0, 1.0)
		if kind == &"leaves":
			continue
		stand(foot, func(): _stalk(run, foot, k, grow, a, kind, t))
	if kind == &"snare":
		# Thorny vine loops coil round the prey: the far half sorts behind the fighters, the near half in front.
		var rise := clampf(float(age) / RISE_TICKS, 0.0, 1.0)
		for part in [RING_PART_FAR, RING_PART_NEAR]:
			var dy := -2.0 if part == RING_PART_FAR else 2.0
			stand(spot + Vector2(0, dy), func():
				for q in VINE_LOOPS:
					var y := 6.0 + VINE_STEP * q * rise
					solid_loop(spot - Vector2(0, y), r * SNARE_RING, r * SNARE_RING * ArenaView.Y_SCALE * 0.6, sin(float(t) * 0.1 + q) * 0.1,
						VINE_W * (1.0 - 0.2 * q), Color(run.colors[0] if q == 0 else run.colors[1], 1.0), a, part))


func _stalk(run: Dictionary, foot: Vector2, k: int, grow: float, a: float, kind: StringName, t: int) -> void:
	var size := SPIKE_SIZE * (1.0 if kind == &"snare" else 1.4) * grow
	var lean := (0.0 if kind == &"snare" else 0.0)
	sp_motif(&"thorn", foot, size * (0.9 + 0.4 * noise(k, 7)), Vector2.UP, run.colors, a, t, k)
	if kind == &"thicket":
		var top := foot - Vector2(0, size * 2.0)
		solid_blade(foot, top + Vector2(sin(t * 0.05 + k) * 5.0 + lean, 0), 4.0, Color(run.colors[1], 1.0), a)


func _ice(run: Dictionary, live_p: Array, al: float, t: int) -> void:
	var feet := to_screen(run.origin)
	var dir := screen_dir(int(run.facing)).normalized()
	var dist: float = float(run.get("last_dist", 0.0))
	if not live_p.is_empty():
		dist = (to_screen(live_p[0].pos) - feet).length()
		run["last_dist"] = dist
		dir = sp_dir(live_p[0])
		run["last_dir"] = dir
	elif run.has("last_dir"):
		dir = run["last_dir"]
	else:
		return
	var fade := 1.0 if not ended(run) else clampf(1.0 - float(since_end(run)) / FADE_TICKS, 0.0, 1.0)
	var spacing := LINE_LEN / LINE_PIECES
	for k in LINE_PIECES:
		var off := spacing * (k + 1)
		if off > dist:
			break
		var u := float(k + 1) / LINE_PIECES
		var foot := feet + dir * off
		var grow := clampf((dist - off) / spacing * 0.5 + 0.1, 0.0, 1.0) if not ended(run) else 1.0
		var a := al * fade
		stand(foot, func(): _spike(run, foot, u, grow, a, t, k))


func _spike(run: Dictionary, foot: Vector2, u: float, grow: float, a: float, t: int, k: int) -> void:
	sp_motif(&"icicle", foot, SPIKE_SIZE * (0.8 + 0.8 * (1.0 - u * 0.5)) * grow, Vector2.UP, run.colors, a, t, k)


func draw_air(run: Dictionary, al: float) -> void:
	if _kind(run) != &"leaves":
		return
	var live_p := live(run)
	if live_p.is_empty():
		return
	var p: ProjectileState = live_p[0]
	var spot := to_screen(p.pos)
	var r := hit_radius(run, zone_radius(run, RADIUS_DEFAULT))
	var t := tick() - int(run.start)
	var a: float = al * clampf(life_left(p) * 10.0, 0.0, 1.0)
	light_pool(spot, r * 0.5, run.colors[0], a)
	var n := count(int(vk(run, "pieces", PIECES_DEFAULT)))
	for k in n:
		var ring := k % LEAF_RINGS
		var ang := TAU * k / n + t * (0.07 + 0.02 * ring)
		var rad := r * (0.35 + 0.22 * ring)
		var at := ground(spot, Vector2.from_angle(ang) * rad) - Vector2(0, 14.0 + 16.0 * ring + 4.0 * sin(t * 0.2 + k))
		facet(at, LEAF_SIZE * 2.2, Color(run.colors[0], 0.2 * a))
		sp_motif(&"leaf", at, LEAF_SIZE, Vector2.RIGHT, run.colors, a, t, k)
