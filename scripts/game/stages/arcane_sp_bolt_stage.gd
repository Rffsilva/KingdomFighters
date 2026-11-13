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
const SIZE_DEFAULT := 11.0
const TRAIL_LEN := 46.0
const TRAIL_WIDTH := 5.0
const HEAD_LIFT := 0.9
const POOL_SHARE := 1.6
const BEAM_FADE := 10
const BEAM_WIDTH_SHARE := 1.6
const PRISM_FAN := 0.2
const PRISM_BANDS := 3
const VINE_WAVES := 3
const VINE_AMP := 9.0
const HIT_SIZE := 38.0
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
	for p in live(run):
		var d := sp_dir(p)
		var head: Vector2 = to_screen(p.pos) - Vector2(0, SP_CHEST * HEAD_LIFT)
		var s := size
		if p.action.projectile != null and shape in [&"beam", &"prism", &"wall", &"lance"]:
			s = maxf(size, float(p.action.projectile.radius) * 0.7)
		light_pool(to_screen(p.pos), s * POOL_SHARE, run.colors[0], al)
		match shape:
			&"beam":
				_beam(chest, head, s, run, al)
			&"prism":
				_prism(chest, head, s, run, al)
			&"chain":
				bolt(chest, head, Color(run.colors[1], al), 4.0, int(run.seed) + tick() / 2)
				bolt(chest, head, Color(run.colors[0], 0.6 * al), 8.0, int(run.seed) + 7 + tick() / 2)
				facet(head, s * 1.2, Color(run.colors[0], al))
			&"vine":
				_vine(chest, head, run, al)
			_:
				_trail(head, d, s, run, al)
				sp_motif(shape, head, s, d, run.colors, al, tick() - int(run.start), int(run.seed))
	sp_hit_ring(run, al, HIT_SIZE)


func _trail(head: Vector2, d: Vector2, s: float, run: Dictionary, al: float) -> void:
	var tail_len := float(vk(run, "trail", TRAIL_LEN))
	if tail_len <= 0.0 or shape_has_own_tail(_shape(run)):
		return
	var pts := PackedVector2Array([head - d * tail_len, head - d * tail_len * 0.5, head - d * s])
	band_polyline(pts, Color(run.colors[0], 0.55 * al), maxf(2.0, s * 0.5), 2.0, 0.5)


## Motifs that draw their own tail (a spark's bolt, an ink blob's drips).
func shape_has_own_tail(shape: StringName) -> bool:
	return shape in [&"spark", &"ink"]


func _beam(from: Vector2, to: Vector2, s: float, run: Dictionary, al: float) -> void:
	if from.distance_to(to) < 2.0:
		return
	var side := (to - from).normalized().orthogonal() * s * BEAM_WIDTH_SHARE * 0.5
	inked(PackedVector2Array([from + side * 0.5, to + side, to - side, from - side * 0.5]), Color(run.colors[0], 0.85 * al), 3.0)
	v.draw_line(from, to, Color(run.colors[1], al), maxf(2.0, s * 0.5))
	facet(to, s * 0.9, Color(run.colors[1], al))


func _prism(from: Vector2, to: Vector2, s: float, run: Dictionary, al: float) -> void:
	var base := (to - from)
	var cols := [run.colors[0], run.colors[1], style().type_colors(&"holy")[0]]
	for k in PRISM_BANDS:
		var off := (float(k) - 1.0) * PRISM_FAN
		var end := from + base.rotated(off)
		band_line(from, end, Color(cols[k], 0.9 * al), maxf(3.0, s * 0.5), 2.0, 0.5)
	facet(to, s * 0.8, Color(run.colors[1], al))


func _vine(from: Vector2, to: Vector2, run: Dictionary, al: float) -> void:
	var pts := PackedVector2Array()
	var n := 14
	var side := (to - from).normalized().orthogonal()
	var t := float(tick() - int(run.start))
	for k in n + 1:
		var u := float(k) / n
		pts.append(from.lerp(to, u) + side * sin(u * TAU * VINE_WAVES + t * 0.4) * VINE_AMP * u)
	band_polyline(pts, Color(run.colors[0], al), 5.0)
	sp_motif(&"leaf", to, 8.0, side, run.colors, al, int(t), int(run.seed))
