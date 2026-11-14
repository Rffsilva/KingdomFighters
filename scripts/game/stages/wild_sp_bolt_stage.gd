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


func after_ticks() -> int:
	return AFTER_TICKS


func _kind(run: Dictionary) -> StringName:
	var m := mode(run)
	return m if m != &"" else &"orb"


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	gather_ring(run, feet, al)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	gather_over(run, feet, _kind(run), al)


func draw_floor(run: Dictionary, al: float) -> void:
	for s in shots(run):
		drop_shadow(s.foot, SP_SHOT_LIFT, s.size * SHADOW_SHARE * 1.4, al * 0.9)
	var hit := impact(run, HOLD_TICKS + FADE_TICKS)
	if not hit.is_empty():
		var size: float = float(run.get("last_size", 20.0)) * BURST_SHARE
		burst(_kind(run), hit.foot, int(hit.age), run.colors, size, al, &"ring")
		var hold := 1.0 - clampf(float(int(hit.age) - HOLD_TICKS) / FADE_TICKS, 0.0, 1.0)
		if hold > 0.01:
			var sz: float = float(run.get("last_size", 20.0)) * HIT_SHARE
			floor_ring(hit.foot, sz * 0.9, Color(run.colors[0], 0.9 * al * hold), 4.0)
			drop_shadow(hit.foot, HIT_LIFT, sz * 1.2, al * hold)


func draw_air(run: Dictionary, al: float) -> void:
	var kind := _kind(run)
	for s in shots(run):
		var c: Vector2 = s.foot - Vector2(0, SP_SHOT_LIFT)
		var turn := tick() * SPIN + float(run.seed)
		echoes(kind, c, s.dir, s.size * BOLT_BOOST, run.colors, al, turn, count(ECHOES), ECHO_GAP)
		emblem(kind, c, s.size * BOLT_BOOST, run.colors, al, s.dir, turn, false)
	var hit := impact(run, HOLD_TICKS + FADE_TICKS)
	if not hit.is_empty():
		var size: float = float(run.get("last_size", 20.0)) * BURST_SHARE
		var hold := 1.0 - clampf(float(int(hit.age) - HOLD_TICKS) / FADE_TICKS, 0.0, 1.0)
		var settle := ease_out(minf(float(hit.age) / 4.0, 1.0))
		emblem(kind, hit.foot - Vector2(0, HIT_LIFT), float(run.get("last_size", 20.0)) * HIT_SHARE * (1.15 - 0.15 * settle), run.colors, al * hold, run.get("last_dir", Vector2.RIGHT), tick() * SPIN, false)
		burst(kind, hit.foot, int(hit.age), run.colors, size, al, &"pieces", BURST_PIECES)
