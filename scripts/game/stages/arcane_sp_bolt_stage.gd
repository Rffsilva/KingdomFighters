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
const HEAD_LIFT := 0.9
const POOL_SHARE := 1.6
const BEAM_FADE := 10
const BEAM_WIDTH_SHARE := 3.4
const PRISM_FAN := 0.2
const PRISM_BANDS := 3
const VINE_WAVES := 3
const TRAIL_BALLS := 9
const VINE_AMP := 14.0
const HIT_SIZE := 110.0
const LINGER_TICKS := 14.0
const DRAW_CAP_SP := 60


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
		var s: float = sh[2]
		var a: float = sh[3]
		var head: Vector2 = foot - Vector2(0, SP_CHEST * HEAD_LIFT)
		light_pool(foot, s * POOL_SHARE, run.colors[0], a)
		match shape:
			&"beam":
				_beam(chest, head, s, run, a)
			&"prism":
				_prism(chest, head, s, run, a)
			&"chain":
				bolt(chest, head, Color(run.colors[1], a), 7.0, int(run.seed) + tick() / 2)
				bolt(chest, head, Color(run.colors[0], 0.9 * a), 18.0, int(run.seed) + 7 + tick() / 2)
				drop_shadow(foot, SP_CHEST * HEAD_LIFT, s * 1.2, a)
				solid_ball(head, s * 1.8, Color(run.colors[0], 1.0), a)
			&"vine":
				_vine(chest, head, run, a)
			_:
				_trail(head, d, s, run, a)
				sp_motif(shape, head, s, d, run.colors, a, tick() - int(run.start), int(run.seed))
	sp_hit_ring(run, al, HIT_SIZE)


func _trail(head: Vector2, d: Vector2, s: float, run: Dictionary, al: float) -> void:
	var tail_len := float(vk(run, "trail", TRAIL_LEN))
	if tail_len <= 0.0 or shape_has_own_tail(_shape(run)):
		return
	ball_chain(head - d * tail_len, head - d * s, TRAIL_BALLS, maxf(2.5, s * 0.3), maxf(5.0, s * 0.8), Color(run.colors[0], 1.0), al)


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
	for k in pts.size():
		solid_ball(pts[k], lerpf(5.0, 9.0, float(k) / pts.size()), Color(run.colors[0], 1.0), al, false)
	sp_motif(&"leaf", to, 12.0, side, run.colors, al, int(t), int(run.seed))
