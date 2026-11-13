extends "res://scripts/game/stages/faith_parts.gd"
## Judgment Bell, built as a solid in the room (Skill depth pass demo, 2026-11-13; Ricardo: "This is a 3 d game
## please make skills all 3d or at least 3d emulating"). A great bell hangs in the air over the caster: a body of
## revolution (`solid_lathe`: stacked ellipses, tone bands lit left / base / shaded right, a bright lip rim over a
## dark mouth, a lit crown cap, a loop on top) that swings on its crown like a pendulum, so its mouth tips toward
## the camera on one swing and away on the other, with a clapper ball hanging below the lip. Under it on the
## floor a soft drop shadow sized by its height. The toll is sound rings on the floor, low raised waves
## (`floor_wave`: a lit crest and a shaded trailing band, near half thick, far half thin) that run out to the
## true reach, with faint upright arcs of sound leaving the mouth. Same timing, reach and colours as the burst
## stage it replaces for this Skill (faith_sp_burst keeps the others); view only.

const LOOK := &"faith_sp_bell3d"
const AFTER_TICKS := 40
## The waves run out in this many ticks and fade over the next ones; the gather's ring (share of the reach).
const BURST_TICKS := 8
const FADE_TICKS := 26
const GATHER_RING := 0.4
const FALLBACK_REACH := 60.0
## The bell: height of its lip over the caster's feet, its lip radius and the profile of its wall as shares of a
## unit bell (radius share of the lip radius, height share of the bell's height), its height, the crown loop.
const LIP_HEIGHT := 170.0
const BELL_H := 58.0
const BELL_R := 36.0
const PROFILE := [Vector2(1.0, 0.0), Vector2(0.94, 0.04), Vector2(0.72, 0.1), Vector2(0.58, 0.2), Vector2(0.52, 0.32),
	Vector2(0.5, 0.48), Vector2(0.5, 0.62), Vector2(0.48, 0.74), Vector2(0.44, 0.85), Vector2(0.38, 0.94), Vector2(0.32, 1.0)]
## Which rings get a seam line: the lip band's top and the shoulder.
const SEAM_RINGS := [2, 6]
const LOOP_RX := 7.5
const LOOP_RY := 10.0
const LOOP_RISE := 9.0
const LOOP_W := 3.5
## The bell's colour: the glow pushed toward ink by this much so the lit side can climb above it.
const BELL_DEEP := 0.0
## The swing: peak angle (radians), its pace (per tick), how fast it dies after the peak (ticks), the mouth's
## opening swing, the clapper's lag and how far it hangs under the lip, its size.
const SWING := 0.34
const SWING_PACE := 0.5
const SWING_DIE := 34.0
const SWING_GATHER := 0.1
const OPEN_SWING := 0.2
const CLAPPER_DROP := 36.0
const CLAPPER_R := 6.5
const CLAPPER_THROW := 9.0
## The caster's shadow stand-in under the bell: the drop shadow's size and alpha.
const DROP_SIZE := 62.0
const DROP_ALPHA := 1.6
## The height the shadow is cast for (a hung bell's shadow stays readable: less than its real height).
const SHADOW_HEIGHT := 80.0
## The sound waves: how many follow the lead and how far behind (share of the lead's radius), their band
## width, their height, how their height falls as they travel.
const ECHOES := 2
const ECHO_BEHIND := 0.3
const WAVE_BAND := 7.0
const WAVE_HEIGHT := 7.0
const WAVE_FALL := 0.5
## The upright arcs of sound leaving the mouth: how many, the first one's radius and the step, how far they
## travel down, the stroke.
const SOUND_ARCS := 3
const SOUND_R := 18.0
const SOUND_STEP := 14.0
const SOUND_SPAN := 0.7
const SOUND_W := 2.5
const SOUND_PERIOD := 16

func after_ticks() -> int:
	return AFTER_TICKS


func _reach(run: Dictionary) -> float:
	var r := float(run.reach)
	if r <= 0.0:
		r = float((run.head as ActionData).area_radius)
	return r if r > 0.0 else FALLBACK_REACH


## 0..1 the wave's run out; negative before the peak.
func _u(run: Dictionary) -> float:
	var age := since_peak(run)
	return ease_out(float(age) / BURST_TICKS) if age >= 0 else -1.0


func _fade(run: Dictionary) -> float:
	var age := since_peak(run)
	if age < 0:
		return 1.0
	return clampf(1.0 - float(age - BURST_TICKS) / FADE_TICKS, 0.0, 1.0)


## The swing angle now: small while it gathers, struck at the peak, dying away after.
func _swing(run: Dictionary) -> float:
	var age := since_peak(run)
	if age < 0:
		return SWING_GATHER * gather(run) * sin(run_tick(run) * SWING_PACE)
	return SWING * exp(-float(age) / SWING_DIE) * sin(age * SWING_PACE + 0.9)


func floor_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var c := feet_of(run)
	var r := _reach(run)
	var u := _u(run)
	var g := gather(run)
	if u < 0.0:
		wash(c, r * GATHER_RING * g, Color(colors[0], 0.2 * al * g))
		solid_ring(c, r * GATHER_RING * g, 3.0, Color(colors[1], 1.0), 0.6 * al * g)
		_shadow(run, c, al * g)
		return
	var a := al * _fade(run)
	wash(c, r * u, Color(colors[0], 0.22 * a))
	for k in ECHOES + 1:
		var ru := r * u * (1.0 - ECHO_BEHIND * k)
		var travelled := ru / maxf(r, 1.0)
		var h := WAVE_HEIGHT * (1.0 - WAVE_FALL * travelled)
		floor_wave(c, ru, WAVE_BAND * (1.0 - 0.3 * k), h, Color(colors[0], 1.0), a * (1.0 - 0.28 * k))
	_shadow(run, c, a)


## The bell's drop shadow on the floor under it: smaller and fainter the higher it hangs.
func _shadow(_run: Dictionary, c: Vector2, al: float) -> void:
	drop_shadow(c, SHADOW_HEIGHT, DROP_SIZE, al * DROP_ALPHA)


func sky_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var c := feet_of(run)
	var u := _u(run)
	var g := gather(run)
	var life := ease_out(g) if u < 0.0 else _fade(run)
	if life <= 0.01:
		return
	var a := al * life
	var grow := 0.6 + 0.4 * ease_out(g)
	var bh := BELL_H * grow
	var br := BELL_R * grow
	var lip_h := LIP_HEIGHT
	var sw := _swing(run)
	var phase := sw / SWING if SWING > 0.0 else 0.0
	var open := OPEN_SWING * clampf(phase, -1.0, 1.0)
	var glow: Color = colors[0]
	var base := Color.from_hsv(glow.h, minf(glow.s * BELL_SAT, 1.0), glow.v).lerp(style().ink, BELL_DEEP)
	var top_h := lip_h + bh
	# The crown stays where it hangs; the lip swings under it.
	var lip_c := c + Vector2(sin(sw) * bh, 0.0)
	var foot := lip_c - Vector2(0, lip_h)
	var profile := []
	for p in PROFILE:
		profile.append(Vector2(p.x * br, p.y * bh))
	# Faint sound arcs leaving the mouth, travelling down and out.
	if u >= 0.0:
		for k in SOUND_ARCS:
			var t := fmod(float(since_peak(run) + k * SOUND_PERIOD / SOUND_ARCS), SOUND_PERIOD) / SOUND_PERIOD
			var rr := SOUND_R + SOUND_STEP * k + t * SOUND_STEP * 2.0
			var at := foot + Vector2(0, rr * 0.25)
			var arc_pts := _ell_arc(at, rr, rr * ArenaView.Y_SCALE * 0.7, PI * (0.5 - SOUND_SPAN * 0.5), PI * (0.5 + SOUND_SPAN * 0.5), 8)
			v.draw_polyline(arc_pts, Color(colors[1], 0.55 * a * (1.0 - t)), SOUND_W)
	# The clapper first: it hangs below the lip and the wall's rim passes over its top.
	var clap := foot + Vector2(-sin(sw) * CLAPPER_THROW * 2.0, CLAPPER_DROP * grow)
	solid_ball(clap, CLAPPER_R * grow, Color(colors[0], 1.0).lerp(style().ink, 0.3), a)
	solid_lathe(foot, profile, base, a, Vector2(-sin(sw), open * 0.6), open, true, true, SEAM_RINGS)
	# The crown loop: a small ring on the top, tilted a little.
	var top := foot + Vector2(-sin(sw) * bh, -bh)
	solid_pillar(top + Vector2(0, 1), LOOP_RISE * 0.6, 4.0, base, a)
	solid_loop(top - Vector2(0, LOOP_RISE), LOOP_RX, LOOP_RY, sw * 1.5, LOOP_W, Color(colors[1], 1.0).lerp(base, 0.35), a)
