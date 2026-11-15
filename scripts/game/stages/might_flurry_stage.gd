extends "res://scripts/game/stages/might_parts.gd"
## The flurries on one enemy: Bone Crusher, Templar Storm and Hundred Cuts. Everything happens round the prey.
## Variants (VARIANTS in group_might.gd):
## - `bones`: a great bone hangs over the prey (over its shadow); each blow of the chain cracks it, the
##   Finisher snaps it in two and the halves fly apart.
## - `templar`: spiked flail heads swing in on their chains from every side, one at each hit; the Blast bursts
##   a holy cross over the prey.
## - `cuts`: a cut line slashes across the prey at every hit and they pile up round it; the throw sends a
##   spinning axe after it; the tally of cuts stays scored on the floor.

const LOOK := &"might_flurry"
const AFTER_TICKS := 110
## The bone: length, knob size, height over the prey's feet; how far the halves fly.
const BONE := 150.0
const KNOB := 36.0
const BONE_LIFT := 56.0
const SNAP_FLY := 70.0
## The flail heads: size, chain length, ticks a strike shows.
const FLAIL := 58.0
const CHAIN := 110.0
const STRIKE_TICKS := 5
## Links in a flail's chain and how far it sags.
const CHAIN_LINKS := 6
const CHAIN_SAG := 10.0
## The cross of the Blast: size and ticks.
const CROSS := 130.0
const TEMPLAR_LIGHT := 110.0
const CROSS_TICKS := 16
## Cuts: the most kept, their length; the thrown axe's size.
const CUTS_MAX := 30
const CUT_LEN := 190.0
## A cut's width fresh and old, and the red flash behind the cuts.
const CUT_W := 34.0
const CUT_W_OLD := 18.0
const CUT_FLASH := 90.0
## The bone's hit stars: size and the bone's tint toward the style's bone.
const HIT_STAR := 46.0
const AXE_SIZE := 70.0
## Every picture round the prey is at most this many times the hit's half width: the bone's length, the flail heads' reach,
## a flail head, the cross, a cut's length, the startup ring (px per half width).
const BONE_PER_HALF := 3.0
const CHAIN_PER_HALF := 0.85
const FLAIL_PER_HALF := 0.5
const CROSS_PER_HALF := 1.2
const CUT_PER_HALF := 3.0
const RING_PER_HALF := 0.8


## `per` times the hit's half width, at most `cap`.
func _cap(run: Dictionary, per: float, cap: float) -> float:
	return minf(cap, hit_half(run, cap) * per)


func after_ticks() -> int:
	return AFTER_TICKS


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super.start(run, sim, i, f)
	lock_prey(run, sim, i, f, 200.0)


## The prey's spot, held `PREY_INSET` px inside the hit's far end so what is drawn round it stays in the hit.
const PREY_INSET := 28.0
func _prey(run: Dictionary) -> Vector2:
	return hit_inset(run, prey_feet(run, 50.0), PREY_INSET)


func _chest(run: Dictionary) -> Vector2:
	return _prey(run) - Vector2(0, ArenaView.RIG.hip_height + 12.0)


func draw_under(run: Dictionary, _f: FighterState, _feet: Vector2, al: float) -> void:
	var prey := _prey(run)
	var a: ActionData = run.action
	if part(run) == 0 and int(run.at) < a.startup:
		var u := startup_share(run)
		ring(prey, _cap(run, RING_PER_HALF, 54.0) * (1.4 - 0.4 * u), run.colors, al * u, 3.0)
	if run.v == &"templar" and part(run) == 1 and int(run.at) >= a.startup:
		var u := clampf(float(since_active(run)) / CROSS_TICKS, 0.0, 1.0)
		ring(prey, _cap(run, CROSS_PER_HALF, CROSS) * (0.6 + 1.2 * ease_out(u)), [style().grace, style().grace_pale], al * (1.0 - u), 6.0)


func draw_air(run: Dictionary, al: float) -> void:
	match run.v:
		&"bones":
			_bone(run, al)
		&"templar":
			_flails(run, al)
		_:
			_cuts(run, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var prey := _prey(run)
	if run.v == &"cuts":
		for k in 6:
			var x := -40.0 + 16.0 * k
			floor_crack(PackedVector2Array([ground(prey, Vector2(x, -22)), ground(prey, Vector2(x + (24.0 if k == 5 else 6.0), 22))]),
				4.0, 3.0, style().ink.lerp(style().health, 0.4), al)
	else:
		dust(prey, 50.0, 0.6, al, 3, 6)


# --- Bone Crusher ---

func _bone(run: Dictionary, al: float) -> void:
	var prey := _prey(run)
	var p := part(run)
	var a: ActionData = run.action
	var hit_now := int(run.at) >= a.startup
	var cracks := p + (1 if hit_now else 0)
	var snap := 0.0
	if p == 2 and hit_now:
		snap = clampf(float(since_active(run)) / 18.0, 0.0, 1.0)
	elif ended(run):
		snap = 1.0
	var fade := 1.0 - snap * snap
	if fade <= 0.01:
		return
	var c := prey - Vector2(0, BONE_LIFT)
	var len := _cap(run, BONE_PER_HALF, BONE * size_of(run))
	var fly := SNAP_FLY * len / BONE
	var shake := (2.0 if hit_now and since_active(run) < 4 else 0.0) * sin(tick() * 2.0)
	drop_shadow(prey, BONE_LIFT, len * 0.5, al * fade)
	var st := style()
	var knob := KNOB * len / BONE
	for half in [-1.0, 1.0]:
		var off := Vector2(half * fly * ease_out(snap), -30.0 * sin(PI * snap) + 60.0 * snap * snap)
		var turn: float = half * snap * 1.2
		var mid := c + off + Vector2(shake, 0)
		var x0: float = half * len * 0.5
		var inner := Vector2(0 if snap > 0.0 else -half * 2.0, 0.0)
		var shaft := PackedVector2Array([inner + Vector2(0, -knob * 0.45), Vector2(x0, -knob * 0.45), Vector2(x0, knob * 0.45),
			inner + Vector2(0, knob * 0.45)])
		for k in shaft.size():
			shaft[k] = mid + shaft[k].rotated(turn)
		thick(shaft, side_vec(knob * 0.5), st.bone.darkened(0.12), al * fade, INK)
		for sgn in [-1.0, 1.0]:
			solid_ball(mid + Vector2(x0, sgn * knob * 0.5).rotated(turn), knob * 0.62, st.bone.darkened(0.12), al * fade)
	if hit_now and snap <= 0.0:
		var since_hit := since_active(run)
		var every := maxi(a.rehit_interval, 1)
		var t_hit := since_hit % every if since_hit >= 0 else 99
		if t_hit < 5:
			star(prey - Vector2(0, BONE_LIFT * 0.5), minf(HIT_STAR, len * 0.3) * (0.6 + 0.4 * ease_out(float(t_hit) / 4.0)), 7,
				Color(st.bone, al), Color(st.health, al), p, INK_FINE)
	# The cracks so far, red at the heart.
	for k in mini(cracks, 3):
		var x := (k - 1) * len * 0.18
		var pts := PackedVector2Array([c + Vector2(x - 4, -knob * 0.45), c + Vector2(x + 5, -3), c + Vector2(x - 3, 3),
			c + Vector2(x + 4, knob * 0.45)])
		v.draw_polyline(pts, Color(st.ink, al * fade), 3.0)
	if snap > 0.0 and snap < 0.6:
		shards(prey - Vector2(0, BONE_LIFT * 0.6), len * 0.27, [st.bone, st.health], snap / 0.6, al, 6, 2.0, 40.0, 0.35)


# --- Templar Storm ---

func _flails(run: Dictionary, al: float) -> void:
	var a: ActionData = run.action
	var chest := _chest(run)
	var st := style()
	var chain := _cap(run, CHAIN_PER_HALF, CHAIN)
	var flail := _cap(run, FLAIL_PER_HALF, FLAIL)
	if part(run) == 0:
		var since := since_active(run)
		if since < 0 or ended(run):
			return
		var every := maxi(a.rehit_interval, 1)
		for back in 2:
			var n := since / every - back
			if n < 0:
				continue
			var t := since - n * every
			var u := clampf(float(t) / STRIKE_TICKS, 0.0, 1.0)
			if back == 1 and u >= 1.0 and t > every + 2:
				continue
			var ang := TAU * noise(n, int(run.seed))
			var dir := Vector2(cos(ang), sin(ang) * 0.7)
			var head := chest + dir * (chain * (1.0 - ease_in(u)) + flail)
			var hand := chest + dir * (chain + flail)
			var fade := 1.0 if t < every else clampf(1.0 - float(t - every) / 4.0, 0.0, 1.0)
			if u >= 1.0 and t < every:
				wash(chest, minf(TEMPLAR_LIGHT, chain + flail), Color(st.grace, 0.4 * al))
			chain_line(hand, head, CHAIN_LINKS, [st.stone_light, st.stone_light], al * fade, CHAIN_SAG)
			_spiked(head, flail * size_of(run), run.colors, al * fade, n)
			if u >= 1.0 and t < every:
				star(chest + dir * flail, minf(26.0, flail * 0.5), 6, Color(run.colors[0], al), Color(run.colors[1], al), n, INK_FINE)
		return
	# The Blast: a holy cross bursting over the prey.
	var since := since_active(run)
	if since < -2 or ended(run):
		return
	var u := clampf(float(since + 2) / CROSS_TICKS, 0.0, 1.0)
	var s := _cap(run, CROSS_PER_HALF, CROSS * size_of(run)) * (0.5 + 0.5 * ease_out(u))
	var t2 := s * 0.22
	var holy := [st.grace, st.grace_pale]
	# The cross stands over the prey as a solid: a post and an arm of blocks, with a shadow along the light.
	var foot := chest + Vector2(0, ArenaView.RIG.hip_height + 12.0)
	var glow := Color(holy[0], 1.0)
	cast(foot, t2, s * 0.9, al * (1.0 - u * u))
	solid_box(foot, t2 * 2.0, t2 * 2.0, s * 1.3, glow, al * (1.0 - u * u))
	solid_box(foot - Vector2(0, s * 0.85), s * 1.1, t2 * 2.0, t2 * 2.0, glow, al * (1.0 - u * u))
	facet(chest, t2 * 1.2, Color(holy[1], al * (1.0 - u)))
	if since == 0:
		light(chest, 200.0, holy[0])


## A spiked flail head: an iron ball with eight spikes, the far spikes behind it.
func _spiked(c: Vector2, r: float, colors: Array, al: float, _seed: int) -> void:
	spiked_ball(c, r, 8, style().stone_light.lerp(colors[0], 0.25), al)


# --- Hundred Cuts ---

func _cuts(run: Dictionary, al: float) -> void:
	var chest := _chest(run)
	var a: ActionData = run.action
	var st := style()
	var cut_len := _cap(run, CUT_PER_HALF, CUT_LEN)
	var cut_w := cut_len / CUT_LEN
	if part(run) == 0 and not ended(run):
		var since := since_active(run)
		if since < 0:
			return
		var every := maxi(a.rehit_interval, 1)
		var n := mini(since / every + 1, CUTS_MAX)
		for k in n:
			var ang := TAU * noise(k, int(run.seed))
			var d := Vector2.from_angle(ang)
			var fresh := k == n - 1
			var u := clampf(float(since - k * every) / 3.0, 0.0, 1.0)
			var a2 := chest - d * cut_len * 0.5
			var tip := a2 + d * cut_len * ease_out(u)
			solid_blade(a2, tip, (CUT_W if fresh else CUT_W_OLD) * cut_w, lit_tone(st.bone if fresh else st.health), al * (1.0 if fresh else 0.85))
			if fresh and u >= 1.0:
				star(chest + d * cut_len * 0.35, 30.0 * cut_w, 6, Color(st.health, al), Color(st.bone, al), k, INK_FINE)
		wash(chest, CUT_FLASH * cut_w, Color(st.health, 0.35 * al))
		return
	# The throw: the cuts fall away and a spinning axe flies after the prey.
	var s := shot(run)
	if s.seen and s.alive:
		var head: Vector2 = s.pos - Vector2(0, ArenaView.RIG.shoulder_height)
		drop_shadow(s.pos, ArenaView.RIG.shoulder_height, 30.0, al)
		var spin := float(s.age) * 0.9
		axe(head, Vector2.from_angle(spin), AXE_SIZE * size_of(run), run.colors, al, spin * 0.7)
		v.draw_line(head - ahead(run) * 60.0, head, Color(run.colors[1], 0.5 * al), 4.0)
