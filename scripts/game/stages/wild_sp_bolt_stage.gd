extends "res://scripts/game/stages/wild_parts.gd"
## The round bolts (Specials of the wild group: Bloodfire, Brand, Cinder Spit, Crown Fire, Dawn Breath, Violet Ember,
## Sentence, Skull Bolt, Drifting Soul, Hex Bolt, Ink Blot, Scale Hex, Fuse Toss, Ki Wave, Pack Leader, Soul
## Lantern): a small emblem swells at the hand through the startup (a closing ring on the floor), then rides each
## live projectile at chest height with echoes behind it and a shadow on the floor below, and bursts into its own
## shards where it lands. The variant's `mode` is the emblem (wild_parts `emblem`).

const LOOK := &"wild_sp_bolt"
## The projectile lives up to this long (ticks) after the cast ends.
const AFTER_TICKS := 150
## The emblem's turn speed (radians a tick) and the echoes behind it.
const SPIN := 0.2
const ECHOES := 3
const ECHO_GAP := 14.0
## The shadow's width as a share of the emblem and its darkness.
const SHADOW_SHARE := 0.9
## The burst's size (share of the emblem), its pieces.
const BURST_SHARE := 2.4
## The bolt's size boost, the target-side emblem's hold and fade (ticks after the burst), its size over the bolt.
const BOLT_BOOST := 1.45
const HOLD_TICKS := 34
const FADE_TICKS := 22
const HIT_SHARE := 1.8
const HIT_LIFT := 30.0
const BURST_PIECES := 7
## The ink splat (Ink Blot): a flat blot on the floor with this many radiating teardrops (their length and width as
## shares of its size), and the small dome standing in its middle (share of the size).
const SPLAT_DROPS := 7
const SPLAT_LEN := 1.0
const SPLAT_WIDE := 0.2
const SPLAT_DOME := 0.4
## The splat is this much larger than the other bolts' hold, and its darkening of the run colour.
const SPLAT_SIZE := 1.5
const SPLAT_DARKEN := 0.05


func after_ticks() -> int:
	return AFTER_TICKS


func _kind(run: Dictionary) -> StringName:
	var m := mode(run)
	return m if m != &"" else &"orb"


## The burst's size: its ring never spreads past the hit's radius plus a little.
func _burst_size(run: Dictionary) -> float:
	return minf(float(run.get("last_size", 20.0)) * BURST_SHARE, (hit_radius(run, 40.0) + SP_BURST_PAD) / SP_BURST_RING)


## The largest the emblem may be drawn where it struck: it stays within the hit's radius.
func _fit_size(run: Dictionary) -> float:
	return (hit_radius(run, 40.0) + SP_SHOT_FIT) / SP_EMBLEM_EXTENT


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	gather_ring(run, feet, al)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	gather_over(run, feet, _kind(run), al)


func draw_floor(run: Dictionary, al: float) -> void:
	for s in shots(run):
		drop_shadow(s.foot, SP_SHOT_LIFT, s.size * SHADOW_SHARE * 1.4, al * 0.9)
	var hit := impact(run, HOLD_TICKS + FADE_TICKS)
	if not hit.is_empty():
		var size := _burst_size(run)
		burst(_kind(run), hit.foot, int(hit.age), run.colors, size, al, &"ring")
		var hold := 1.0 - clampf(float(int(hit.age) - HOLD_TICKS) / FADE_TICKS, 0.0, 1.0)
		if hold > 0.01 and _kind(run) == &"inkblot":
			_splat(run, hit.foot, minf(float(run.get("last_size", 20.0)) * HIT_SHARE, _fit_size(run)) * SPLAT_SIZE, al * hold)
		elif hold > 0.01:
			var sz := minf(float(run.get("last_size", 20.0)) * HIT_SHARE, _fit_size(run))
			floor_ring(hit.foot, sz * 0.9, Color(run.colors[0], 0.9 * al * hold), 4.0)
			drop_shadow(hit.foot, HIT_LIFT, sz * 1.2, al * hold)


func draw_air(run: Dictionary, al: float) -> void:
	var kind := _kind(run)
	for s in shots(run):
		var c: Vector2 = s.foot - Vector2(0, SP_SHOT_LIFT)
		var turn := tick() * SPIN + float(run.seed)
		var sz := minf(s.size * BOLT_BOOST, float(s.fit))
		echoes(kind, c, s.dir, sz, run.colors, al, turn, count(ECHOES), ECHO_GAP, float(s.tail))
		emblem(kind, c, sz, run.colors, al, s.dir, turn, false)
	var hit := impact(run, HOLD_TICKS + FADE_TICKS)
	if not hit.is_empty():
		var size := _burst_size(run)
		var hold := 1.0 - clampf(float(int(hit.age) - HOLD_TICKS) / FADE_TICKS, 0.0, 1.0)
		var settle := ease_out(minf(float(hit.age) / 4.0, 1.0))
		if kind == &"inkblot":
			solid_ball(hit.foot - Vector2(0, float(run.get("last_size", 20.0)) * SPLAT_DOME), float(run.get("last_size", 20.0)) * SPLAT_DOME,
				(run.colors[0] as Color).darkened(SPLAT_DARKEN), al * hold)
			return
		emblem(kind, hit.foot - Vector2(0, HIT_LIFT), minf(float(run.get("last_size", 20.0)) * HIT_SHARE, _fit_size(run)) * (1.15 - 0.15 * settle), run.colors, al * hold, run.get("last_dir", Vector2.RIGHT), tick() * SPIN, false)
		burst(kind, hit.foot, int(hit.age), run.colors, size, al, &"pieces", BURST_PIECES)


## A clean splat on the floor: a wide pit with teardrops thrown out round it.
func _splat(run: Dictionary, at: Vector2, size: float, al: float) -> void:
	var blot: Color = (run.colors[0] as Color).darkened(SPLAT_DARKEN)
	floor_pit(at, size * 0.55, size * 0.55 * ArenaView.Y_SCALE, 3.0, blot, al)
	for k in SPLAT_DROPS:
		var ang := TAU * k / SPLAT_DROPS + noise(k, int(run.seed) + 7) * 0.5
		var long := size * SPLAT_LEN * (0.75 + 0.5 * noise(k, int(run.seed) + 11))
		var dir := Vector2.from_angle(ang)
		var a := at + Vector2(dir.x, dir.y * ArenaView.Y_SCALE) * size * 0.3
		var b := at + Vector2(dir.x, dir.y * ArenaView.Y_SCALE) * long
		floor_crack(PackedVector2Array([a, b]), size * SPLAT_WIDE, 2.0, blot, al, 0.0)
		floor_pit(b, size * 0.1, size * 0.1 * ArenaView.Y_SCALE, 2.0, blot, al)
