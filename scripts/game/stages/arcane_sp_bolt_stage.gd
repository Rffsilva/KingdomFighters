extends ArcaneStage
## The arcane Specials that fly down the line (Arcane Bolt, Glyph Bolt, Ink Bolt, Magic Missile, Spark, Spell
## Card, Arcane Orb, Arcane Lance, Force Push, Chain Lightning, Arcane Beam, Prism Lance, Glacier-like shots,
## Vine Whip): a small rune ring spins in under the caster in the startup, the shot is a bold named motif drawn
## through the live projectile at chest height with a light pool on the floor under it and a short ink trail,
## and a ring on the floor where it first hits. Beams are a band from the chest to the head; the prism fans
## three colours; chain lightning is a jagged bolt; the vine is a wavy line that wraps the head.
## Variant keys: shape (a sp_motif kind, or beam, prism, chain, vine), size (px), trail (ticks of tail).

const LOOK := &"arcane_sp_bolt"
const AFTER_TICKS := 60
const SIZE_DEFAULT := 13.0
const TRAIL_LEN := 120.0
const TRAIL_WIDTH := 5.0
const HEAD_LIFT := 0.55
const POOL_SHARE := 1.6
const BEAM_FADE := 10
const BEAM_WIDTH_SHARE := 3.4
const PRISM_FAN := 0.2
const PRISM_BANDS := 3
const VINE_WAVES := 3
const TRAIL_BALLS := 9
const VINE_AMP := 20.0
const VINE_W0 := 9.0
const VINE_W1 := 18.0
const PUSH_DUST := 7
const HIT_SIZE := 110.0
const LINGER_TICKS := 44.0
const BOLT_SCALE := 1.9
const TRAIL_TUBE_SHARE := 1.1
const IMPACT_TICKS := 36
const IMPACT_SPIKES := 9
const IMPACT_LEN := 2.6
const CHAIN_FORKS := 3
const CHAIN_JUMP := 90.0
const DRAW_CAP_SP := 60
## The impact burst reaches at most the hit's radius plus this (px).
const IMPACT_MARGIN := 30.0
## A shot's picture is at most this much wider than the hit's radius (px), and how many px of width one unit of
## `s` draws for each shape (a motif is boosted by SP_MOTIF_BOOST, a chain forks out four times, a beam is a tube).
const SHOT_MARGIN := 44.0
const SHOT_WIDTH := {&"chain": 4.2, &"beam": 1.8, &"prism": 1.6, &"vine": 1.0, &"lance": 1.4, &"spark": 5.3, &"missile": 4.8, &"ink": 4.2}
const SHOT_WIDTH_MOTIF := 3.4
## Shapes that gather in the hand through the startup (a growing motif held ahead of the chest), how far ahead (px).
const CHARGE_SHAPES := [&"orb", &"lance", &"card"]
const CHARGE_AHEAD := 34.0
## A card's light pool is cut to this share (a flat white card glared over the dummy).
const CARD_GLARE := 0.35
## The Arcane Lance: its length behind and ahead of its head (times size), its width (share of size), its tip ball.
const LANCE_BACK := 6.0
const LANCE_FRONT := 2.0
const LANCE_WIDTH := 2.6
const LANCE_TIP := 1.2


func after_ticks() -> int:
	return AFTER_TICKS


func draw_cap() -> int:
	return DRAW_CAP_SP


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	sp_flourish(run, feet, al)


func _shape(run: Dictionary) -> StringName:
	return StringName(vk(run, "shape", &"orb"))


func draw_air(run: Dictionary, al: float) -> void:
	var shape := _shape(run)
	var size: float = float(vk(run, "size", SIZE_DEFAULT))
	var chest := sp_chest(run)
	var shots := []
	for p in live(run):
		var s := size
		if p.action.projectile != null and shape in [&"beam", &"prism", &"wall", &"lance"]:
			s = maxf(size, float(p.action.projectile.radius) * 0.7)
		shots.append([to_screen(p.pos), sp_dir(p), s, al])
	if shots.is_empty() and int(run.hit_tick) >= 0:
		# The shot has landed: its head stays on the target a beat, fading, so the flight and the hit read.
		var u := float(tick() - int(run.hit_tick)) / LINGER_TICKS
		if u < 1.0:
			var at := to_screen(run.hit_pos)
			var dd := (at - to_screen(run.pos))
			shots.append([at, dd.normalized() if dd.length() > 1.0 else Vector2.RIGHT, size, al * (1.0 - u)])
	for sh in shots:
		var foot: Vector2 = sh[0]
		var d: Vector2 = sh[1]
		var s: float = _fit(run, sh[2] * BOLT_SCALE, shape)
		var a: float = sh[3]
		var head: Vector2 = foot - Vector2(0, SP_CHEST * HEAD_LIFT)
		light_pool(foot, s * POOL_SHARE, run.colors[0], a * (CARD_GLARE if shape == &"card" else 1.0))
		match shape:
			&"beam":
				_beam(chest, head, s, run, a)
			&"prism":
				_prism(chest, head, s, run, a)
			&"chain":
				_chain(chest, head, s, run, a)
				drop_shadow(foot, SP_CHEST * HEAD_LIFT, s * 1.2, a)
				solid_ball(head, s * 1.8, Color(run.colors[0], 1.0), a)
			&"vine":
				_vine(chest, head, run, a)
			&"lance":
				_lance(head, d, s, run, a)
				drop_shadow(foot, SP_CHEST * HEAD_LIFT, s * 1.2, a)
			_:
				_trail(head, d, s, run, a)
				sp_motif(shape, head, s, d, run.colors, a, tick() - int(run.start), int(run.seed))
	if shots.is_empty() and int(run.hit_tick) < 0 and shape in CHARGE_SHAPES:
		_charge(run, shape, size, al)
	_impact(run, al)


## A shot's size kept to what it hits: its drawn width stays within the hit's radius plus SHOT_MARGIN.
func _fit(run: Dictionary, s: float, shape: StringName) -> float:
	var width := hit_radius(run, 0.0)
	if width <= 0.0:
		return s
	return minf(s, (width + SHOT_MARGIN) / float(SHOT_WIDTH.get(shape, SHOT_WIDTH_MOTIF)))


## The shot gathering ahead of the hand through the startup: grows from nothing to its flying size.
func _charge(run: Dictionary, shape: StringName, size: float, al: float) -> void:
	var a: ActionData = run.action
	if int(run.ended) >= 0 or int(run.at) >= a.startup + 2:
		return
	var g := ease_out(startup_share(run))
	var d := screen_dir(int(run.facing)).normalized()
	var at := sp_chest(run) + d * CHARGE_AHEAD * g
	var s := _fit(run, size * BOLT_SCALE, shape) * g
	if shape == &"lance":
		_lance(at, d, s, run, al)
	else:
		sp_motif(shape, at, s, d, run.colors, al * g, tick() - int(run.start), int(run.seed))


## A long bright spear: a wide glow tube, a pale core, a tip ball and a head flare, pointing along `d`.
func _lance(head: Vector2, d: Vector2, s: float, run: Dictionary, al: float) -> void:
	light_tube(head - d * s * LANCE_BACK, head + d * s * LANCE_FRONT, s * LANCE_WIDTH, Color(run.colors[0], 1.0), Color(run.colors[1], 1.0), al, SP_CHEST)
	light_tube(head - d * s * LANCE_BACK * 0.8, head + d * s * LANCE_FRONT, s * LANCE_WIDTH * 0.35, Color(style().bone, 1.0), Color(style().bone, 1.0), al)
	solid_ball(head + d * s * LANCE_FRONT, s * LANCE_TIP, Color(run.colors[1], 1.0), al)
	facet(head, s * 3.0, Color(run.colors[0], 0.3 * al))


func _trail(head: Vector2, d: Vector2, s: float, run: Dictionary, al: float) -> void:
	var tail_len := float(vk(run, "trail", TRAIL_LEN))
	if tail_len <= 0.0 or shape_has_own_tail(_shape(run)):
		return
	light_tube(head - d * tail_len, head - d * s * 0.5, s * TRAIL_TUBE_SHARE, Color(run.colors[0], 1.0), Color(run.colors[1], 1.0), al * 0.85)
	ball_chain(head - d * tail_len * 0.6, head - d * s, TRAIL_BALLS, maxf(2.5, s * 0.3), maxf(5.0, s * 0.8), Color(run.colors[0], 1.0), al)


## Motifs that draw their own tail (a spark's bolt, an ink blob's drips).
func shape_has_own_tail(shape: StringName) -> bool:
	return shape in [&"spark", &"ink"]


func _beam(from: Vector2, to: Vector2, s: float, run: Dictionary, al: float) -> void:
	if from.distance_to(to) < 2.0:
		return
	light_tube(from, to, s * BEAM_WIDTH_SHARE, Color(run.colors[0], 1.0), Color(run.colors[1], 1.0), al, SP_CHEST)
	solid_ball(to, s * 1.6, Color(run.colors[1], 1.0), al)
	facet(to, s * 2.6, Color(run.colors[0], 0.3 * al))


func _prism(from: Vector2, to: Vector2, s: float, run: Dictionary, al: float) -> void:
	var base := (to - from)
	var cols := [run.colors[0], run.colors[1], style().type_colors(&"holy")[0]]
	for k in PRISM_BANDS:
		var off := (float(k) - 1.0) * PRISM_FAN
		var end := from + base.rotated(off)
		light_tube(from, end, maxf(8.0, s * 1.1), Color(cols[k], 1.0), Color(run.colors[1], 1.0), al)
	solid_ball(to, s * 0.8, Color(run.colors[1], 1.0), al)


func _vine(from: Vector2, to: Vector2, run: Dictionary, al: float) -> void:
	var pts := PackedVector2Array()
	var n := 14
	var side := (to - from).normalized().orthogonal()
	var t := float(tick() - int(run.start))
	for k in n + 1:
		var u := float(k) / n
		pts.append(from.lerp(to, u) + side * sin(u * TAU * VINE_WAVES + t * 0.4) * VINE_AMP * u)
	for k in pts.size() - 1:
		var w := lerpf(VINE_W0, VINE_W1, float(k) / pts.size())
		light_tube(pts[k], pts[k + 1], w, Color(run.colors[0], 1.0), Color(run.colors[1], 1.0), al, SP_CHEST * 0.5)
	for k in range(2, pts.size(), 3):
		solid_ball(pts[k], VINE_W1 * 0.5, Color(run.colors[1], 1.0), al, false)
	solid_ball(to, VINE_W1 * 1.1, Color(run.colors[0], 1.0), al)
	sp_motif(&"leaf", to, 16.0, side, run.colors, al, int(t), int(run.seed))
	sp_motif(&"leaf", to + side * 30.0, 12.0, side, run.colors, al, int(t) + 9, int(run.seed) + 3)


## A forked bright bolt: a wide glow, a white core, forks off it, and a second arc that jumps on past the target.
func _chain(from: Vector2, to: Vector2, s: float, run: Dictionary, a: float) -> void:
	var sd := int(run.seed) + tick() / 2
	bolt(from, to, Color(run.colors[0], 0.6 * a), s * 2.4, sd + 7)
	bolt(from, to, Color(run.colors[1], a), s * 0.9, sd)
	bolt(from, to, Color(style().bone, a), maxf(2.0, s * 0.3), sd + 3)
	var side := (to - from).normalized().orthogonal()
	for k in CHAIN_FORKS:
		var u := 0.25 + 0.2 * k
		var o := from.lerp(to, u)
		bolt(o, o + side * s * (4.0 if k % 2 == 0 else -4.0) + (to - from).normalized() * s * 2.0, Color(run.colors[1], 0.9 * a), maxf(2.0, s * 0.4), sd + 11 * k)
	var jump := to + (to - from).normalized() * CHAIN_JUMP + side * s * 2.0
	bolt(to, jump, Color(run.colors[0], 0.7 * a), s * 1.6, sd + 5)
	bolt(to, jump, Color(style().bone, a), maxf(2.0, s * 0.3), sd + 9)
	solid_ball(jump, s * 1.0, Color(run.colors[0], 1.0), a * 0.8)


## The hit: a bright core, a burst of solid spikes, a floor wave and a stain, for a good while.
func _impact(run: Dictionary, al: float) -> void:
	if int(run.hit_tick) < 0:
		return
	var u := float(tick() - int(run.hit_tick)) / IMPACT_TICKS
	if u > 1.0:
		return
	var size := float(vk(run, "size", SIZE_DEFAULT))
	var at := to_screen(run.hit_pos)
	var c := at - Vector2(0, SP_CHEST * 0.7)
	var e := ease_out(u)
	var fade := 1.0 - u
	var reach := minf(HIT_SIZE, hit_radius(run, HIT_SIZE * 0.5) + IMPACT_MARGIN)
	var rs := reach / HIT_SIZE
	floor_wave(at, reach * (0.45 + 0.55 * e), SP_HIT_WAVE_W * 0.6 * rs, SP_HIT_WAVE_H * 0.6 * rs, Color(run.colors[0], 1.0), al * fade)
	wash(at, reach * 0.9, Color(run.colors[0], 0.35 * fade * al))
	var len_px := minf(size * BOLT_SCALE * IMPACT_LEN, reach) * (0.4 + 0.6 * e)
	for k in IMPACT_SPIKES:
		var ang := TAU * k / IMPACT_SPIKES + noise(int(run.seed), k) * 0.4
		var dir := Vector2.from_angle(ang)
		var l := len_px * (0.7 + 0.5 * noise(int(run.seed) + 3, k))
		solid_blade(c + dir * l * 0.15, c + dir * l, size * BOLT_SCALE * 0.6 * fade + 2.0, Color(run.colors[k % 2], 1.0), al * minf(1.0, fade * 1.6))
	solid_ball(c, size * BOLT_SCALE * (1.0 - 0.5 * u), Color(run.colors[1], 1.0), al * minf(1.0, fade * 1.8))
	light(c, HIT_SIZE, Color(run.colors[0], 1.0)) if int(run.hit_tick) == tick() else null
