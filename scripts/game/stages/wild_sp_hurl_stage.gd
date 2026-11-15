extends "res://scripts/game/stages/wild_parts.gd"
## The hurled things (Axe Toss, Femur Throw, Mountain Toss, Rock Hurl, Rubble Spit, Glacier Chunk, Rime Shard, Shard
## Spray, Spear of Bone): heavy and solid, so the thing is cocked overhead through the startup, then flies in an arc
## (rising then falling by how far through its life it is), spinning, with its shadow staying on the floor below
## and growing as it comes down; where it lands it breaks into pieces of itself and leaves a scuff on the floor.

const LOOK := &"wild_sp_hurl"
const AFTER_TICKS := 150
## Spin speed (radians a tick), arc height at its top (px) and the shadow's growth as it comes down.
const SPIN := 0.28
const ARC := 52.0
## The thing's size over its projectile (share).
const THING_BOOST := 1.8
const SHADOW_FROM := 0.6
## Overhead cock: height over the feet (px).
const COCK_SIDE := -16.0
const COCK_RAISE := 14.0
const COCK_SIZE := 16.0
## The landing's size (share of the thing) and its pieces.
const BURST_SHARE := 1.6
const BURST_PIECES := 7
const SCUFF_TICKS := 40


func after_ticks() -> int:
	return AFTER_TICKS


func _kind(run: Dictionary) -> StringName:
	var m := mode(run)
	return m if m != &"" else &"rock"


## The burst's size: its ring never spreads past the hit's radius plus a little.
func _burst_size(run: Dictionary) -> float:
	return minf(float(run.get("last_size", 20.0)) * BURST_SHARE, (hit_radius(run, 40.0) + SP_BURST_PAD) / SP_BURST_RING)


## The largest the thing may be drawn where it struck: its emblem stays within the hit's radius.
func _fit_size(run: Dictionary) -> float:
	return (hit_radius(run, 40.0) + SP_SHOT_FIT) / SP_EMBLEM_EXTENT


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	gather_ring(run, feet, al)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	if int(run.ended) >= 0 or int(run.at) >= (run.action as ActionData).startup:
		return
	var u := ease_out(startup_share(run))
	emblem(_kind(run), chest(feet) + Vector2(side_of(run) * COCK_SIDE * u, -COCK_RAISE * u), COCK_SIZE * u, run.colors, al * u,
		screen_dir(int(run.facing)), -0.6 * side_of(run))


func draw_floor(run: Dictionary, al: float) -> void:
	for s in shots(run):
		var rise := sin(PI * s.u)
		drop_shadow(s.foot, SP_SHOT_LIFT + ARC * rise, s.size * (SHADOW_FROM + 0.4 * (1.0 - rise)) * 1.4, al * 0.9)
	var hit := impact(run, SCUFF_TICKS)
	if hit.is_empty():
		landing_zone(run, al)
	else:
		var size := _burst_size(run)
		var age: int = hit.age
		burst(_kind(run), hit.foot, age, run.colors, size, al, &"ring")
		if age > SP_IMPACT_TICKS and not reduced():
			var fade := 1.0 - float(age - SP_IMPACT_TICKS) / SCUFF_TICKS
			v.draw_colored_polygon(ellipse_pts(hit.foot, size * 0.8, 10), Color(style().ink, 0.25 * al * fade))


func draw_air(run: Dictionary, al: float) -> void:
	var kind := _kind(run)
	for s in shots(run):
		var c: Vector2 = s.foot - Vector2(0, SP_SHOT_LIFT + ARC * sin(PI * s.u))
		var turn := tick() * SPIN * (1.0 if int(run.seed) % 2 == 0 else -1.0)
		if kind in [&"spear", &"shard", &"spray"]:
			turn = s.dir.angle()
		var sz := minf(s.size * THING_BOOST, float(s.fit))
		echoes(kind, c, s.dir, sz, run.colors, al, turn, count(2), 16.0, float(s.tail))
		emblem(kind, c, sz, run.colors, al, s.dir, turn, false)
	var hit := impact(run)
	if not hit.is_empty():
		var size := _burst_size(run)
		linger(kind, hit, minf(float(run.get("last_size", 20.0)) * THING_BOOST, _fit_size(run)), run.colors, al, run.get("last_dir", Vector2.RIGHT), tick() * SPIN)
		burst(kind, hit.foot, int(hit.age), run.colors, size, al, &"pieces", BURST_PIECES)
