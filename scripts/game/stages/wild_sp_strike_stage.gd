extends "res://scripts/game/stages/wild_parts.gd"
## The strikes at the target's spot (Axe Kick, Flying Knee, Headbutt, Tiger Knuckle, Somersault Kick, Dragon Punch,
## Ascending Dragon, Bulwark Bash, Twin Chop, Warden's Chain, Ember Breath): one bold named shape lands where the
## foe stands, with the caster's body doing the rest. A heel falls from above; a knee drives in; a head crashes
## with a spiked ring; a fist with three tiger claws; the arc of a flip with the foot at its top; a fist rising with
## a column of bolts; a serpent of lightning rising to a dragon's head; a shield thrust; two crossing chops; a chain
## cracking with a flame at its end; a cone of flames. The shape stays SP_IMPACT_TICKS and a ring marks the floor.

const LOOK := &"wild_sp_strike"
const AFTER_TICKS := 30
## How far to look for the foe and the strike height over the floor (px).
const SEEK_PX := 170.0
const BODY_HEIGHT := 44.0
## The heel's drop height, the flip's radius, the column's height, the serpent's height (px).
const HEEL_DROP := 120.0
const FLIP_R := 30.0
const COLUMN_H := 160.0
const SERPENT_H := 175.0
const SERPENT_W := 26.0
const SERPENT_SWAY := 18.0
## The cone: length, half width (px) and its flames.
const CONE_LEN := 190.0
const CONE_HALF := 70.0
const CONE_FLAMES := 6
## Shape size (px).
const SHAPE := 40.0
const SHAPE_MIN := 20.0
## The chain's tip stops this far short of the end of the reach (a body's radius).
const CHAIN_END := 20.0
## The heel's leg thickness and the flip's trail width and foot size, the dragon's body and head scale (px).
const LEG_W := 28.0
const FLIP_TRAIL := 22.0
const FLIP_FOOT := 14.0
const DRAGON_SCALE := 1.1
## The tiger knuckle: its fist (times SHAPE) lands this far below the strike point and this far short of it (px),
## beside the prey and clear of its health bar.
const TIGER_FIST := 0.6
const TIGER_SINK := 26.0
const TIGER_BESIDE := 22.0


func after_ticks() -> int:
	return AFTER_TICKS


func start(run: Dictionary, sim: CombatSim, i: int, f: FighterState) -> void:
	super.start(run, sim, i, f)
	lock_prey(run, sim, i, f, SEEK_PX, SP_AHEAD_PX)


func _spot(run: Dictionary, feet: Vector2) -> Vector2:
	if int(run.get("target", -1)) < 0 and mode(run) == &"chain":
		# The chain cracks out to the end of its reach.
		return ground(feet, hit_dir(run) * maxf(hit_far(run, SP_AHEAD_PX) - CHAIN_END, 0.0))
	return strike_spot(run, feet)


## The size of the shape that lands: its ring never spreads past what the blow hits.
func _shape(run: Dictionary) -> float:
	return clampf((hit_half(run, SHAPE) + SP_BURST_PAD) / SP_BURST_RING, SHAPE_MIN, SHAPE)


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	gather_ring(run, feet, al)


func draw_floor(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.pos)
	var s := since_strike(run)
	if s < 0 or s > SP_IMPACT_TICKS:
		return
	var spot := _spot(run, feet)
	var shp := _shape(run)
	burst(&"rock", spot, s, run.colors, shp, al, &"ring")
	var m := mode(run)
	if m == &"cone":
		var dir := screen_dir(int(run.facing))
		var side := dir.orthogonal() * CONE_HALF * ArenaView.Y_SCALE
		var tip := feet + dir * CONE_LEN
		v.draw_colored_polygon(PackedVector2Array([feet, tip + side, tip - side]), Color(run.colors[0], 0.3 * al * (1.0 - float(s) / SP_IMPACT_TICKS)))
	if m == &"heel" or m == &"palm":
		cracks(spot, shp * 1.6, 5, int(run.seed), run.colors[0], al * (1.0 - float(s) / SP_IMPACT_TICKS), ease_out(float(s) / 6.0))


func standing(run: Dictionary, al: float) -> void:
	if mode(run) != &"cone":
		return
	var s := since_strike(run)
	if s < 0 or s > SP_IMPACT_TICKS:
		return
	var feet := to_screen(run.pos)
	var dir := screen_dir(int(run.facing))
	var perp := dir.orthogonal()
	var colors: Array = run.colors
	var fade := 1.0 - float(s) / SP_IMPACT_TICKS
	for k in count(CONE_FLAMES):
		var u := (k + 1.0) / CONE_FLAMES
		var off := (noise(k, int(run.seed)) - 0.5) * 2.0 * CONE_HALF * u
		var fpos := feet + dir * CONE_LEN * u * ease_out(minf(float(s) / 4.0, 1.0)) + perp * off * ArenaView.Y_SCALE
		var seed := k + int(run.seed)
		stand(fpos, func() -> void:
			contact_shadow(fpos, 10.0, al * fade)
			flame(fpos, 40.0 + 22.0 * u, colors, al * fade, seed + tick() / 3))


## The hit's flash: a layered star at the foe over a lit wash, bright in the first ticks, with a pool on the floor.
const FLASH_R := 1.5
const FLASH_TICKS := 10
func _hit_flash(at: Vector2, s: int, colors: Array, al: float, shp: float) -> void:
	if s > FLASH_TICKS:
		return
	var u := ease_out(minf(float(s) / 3.0, 1.0))
	var fade := 1.0 - float(s) / FLASH_TICKS
	wash(at, shp * 2.2, Color(colors[1], 0.45 * al * fade))
	spark(at, shp * FLASH_R * u, 10, colors[0], colors[1], al * fade, 0.15)


func draw_air(run: Dictionary, al: float) -> void:
	var feet := to_screen(run.pos)
	var colors: Array = run.colors
	var dir := screen_dir(int(run.facing))
	var side := side_of(run)
	var s := since_strike(run)
	var w := wind_up(run)
	var spot := _spot(run, feet)
	var shp := _shape(run)
	var at := spot - Vector2(0, BODY_HEIGHT)
	var life := 1.0 - clampf(float(s) / SP_IMPACT_TICKS, 0.0, 1.0)
	if s > SP_IMPACT_TICKS:
		return
	if s >= 0 and mode(run) != &"cone":
		_hit_flash(at, s, colors, al * life, shp)
	match mode(run):
		&"heel":
			var drop := HEEL_DROP * (1.0 - ease_in(w)) if s < 0 else 0.0
			var heel := spot - Vector2(0, BODY_HEIGHT * 0.3 + drop)
			var hal := al * (1.0 if s < 0 else life)
			drop_shadow(spot, BODY_HEIGHT * 0.3 + drop, shp * 1.3, hal * 0.8)
			# A whole leg chopping down: the thigh from high above, the shin, the boot at the end.
			solid_blade(heel - Vector2(side * 14.0, HEEL_DROP * 0.9), heel, LEG_W, colors[0], hal)
			emblem(&"foot", heel, shp * 1.3, colors, hal, dir, 0.0, false)
		&"knee":
			var from := chest(feet)
			var k := ease_out(w) if s < 0 else 1.0
			var knee := from.lerp(at, k)
			solid_blade(from, knee, 24.0, colors[0], al * life)
			solid_ball(knee, 17.0, colors[0].lightened(0.2), al * life)
			if s >= 0:
				spark(at, shp * 0.9 * ease_out(minf(float(s) / 3.0, 1.0)), 8, colors[0], colors[1], al * life, 0.2)
		&"head":
			var k2 := ease_out(w) if s < 0 else 1.0
			var head := chest(feet).lerp(at, k2)
			solid_ball(head, 24.0, colors[0].lightened(0.15), al * life)
			if s >= 0:
				spark(at + dir * 8.0, shp * 1.6 * ease_out(minf(float(s) / 3.0, 1.0)), 10, colors[1], colors[0], al * life, 0.0)
		&"tiger":
			var k3 := ease_out(w) if s < 0 else 1.0
			var fist_at := (at + Vector2(0, TIGER_SINK) - dir * TIGER_BESIDE)
			emblem(&"fist", chest(feet).lerp(fist_at, k3), shp * TIGER_FIST, colors, al * life, dir)
			if s >= 0:
				for n in 3:
					var o := (n - 1) * 11.0
					var p0 := at + Vector2(-26.0 * side, -14.0 + o * 1.2)
					var p1 := at + Vector2(28.0 * side, 34.0 + o * 1.2)
					solid_blade(p0, p0.lerp(p1, ease_out(minf(float(s) / 3.0, 1.0))), 13.0, colors[1], al * life)
		&"flip":
			var span := w if s < 0 else 1.0
			var c0 := chest(feet) + Vector2(-side * 10.0, 0)
			blade_arc(c0, FLIP_R, -PI * 0.15 if side > 0 else PI * 1.15, -PI * 0.15 - PI * 0.95 * span if side > 0 else PI * 1.15 + PI * 0.95 * span,
				FLIP_TRAIL, colors[0], 0.95 * al * life, 0.6)
			var ang := (-PI * 0.15 - PI * 0.95 * span) if side > 0 else (PI * 1.15 + PI * 0.95 * span)
			var foot_p := c0 + Vector2.from_angle(ang) * FLIP_R
			drop_shadow(Vector2(foot_p.x, feet.y), maxf(feet.y - foot_p.y, 1.0), FLIP_FOOT * 1.4, al * life * 0.8)
			solid_blade(c0 + Vector2.from_angle(ang) * FLIP_R * 0.45, foot_p, FLIP_FOOT * 0.6, colors[0], al * life)
			emblem(&"foot", foot_p, FLIP_FOOT, colors, al * life, Vector2.from_angle(ang + PI * 0.5 * side), 0.0, false)
		&"dragon":
			var rise := ease_out(w) if s < 0 else 1.0
			var base := feet + dir * 20.0
			for n in 3:
				var hgt := COLUMN_H * rise * (0.25 + 0.25 * n)
				emblem(&"bolt", base - Vector2(0, hgt), (30.0 - 4.0 * n) * DRAGON_SCALE, colors, al * life * (1.0 - 0.2 * n), dir)
			emblem(&"fist", base - Vector2(0, COLUMN_H * rise * 0.25 + 10.0), 26.0 * DRAGON_SCALE, colors, al * life, dir)
			beast_head(&"dragon", base - Vector2(side * 10.0, COLUMN_H * rise * 0.95 + 36.0), 34.0 * DRAGON_SCALE, side, 0.5 * rise,
				Color(colors[0].lightened(0.15), al * life), colors[1], al * life, -PI * 0.35 * side)
		&"serpent":
			var rise2 := ease_out(w) if s < 0 else 1.0
			var pts := PackedVector2Array()
			var root := feet + dir * 10.0
			for n in 21:
				var u := float(n) / 20.0 * rise2
				pts.append(root + Vector2(sin(u * 7.0 + tick() * 0.1) * SERPENT_SWAY * u, -SERPENT_H * u))
			drop_shadow(root, 4.0, SERPENT_W * 2.0, al * life * 0.8)
			StageCreatures.serpent(self, pts, SERPENT_W, &"dragon", colors[0], al * life)
		&"bash":
			var k4 := ease_out(w) if s < 0 else 1.0
			emblem(&"shield", chest(feet).lerp(at, k4) , shp * 1.0, colors, al * life, dir)
		&"chop":
			for n in 2:
				var t0 := n * 6
				var su := clampf(float(s - t0) / 4.0, 0.0, 1.0)
				if s < t0 and s >= 0:
					su = 0.0
				if s < 0:
					su = 0.0
				var sx := side * (1.0 if n == 0 else -1.0)
				var a0 := at + Vector2(-52.0 * sx, -50.0)
				var a1 := at + Vector2(52.0 * sx, 44.0)
				if su > 0.0:
					solid_blade(a0, a0.lerp(a1, ease_out(su)), 17.0, colors[n % 2], al * life)
			if s < 0:
				emblem(&"blade", chest(feet) + Vector2(side * 14.0, -34.0 * w), 28.0, colors, al, dir, -PI * 0.3 * side)
		&"chain":
			var hand := chest(feet) + dir * 14.0
			var tipc := hand.lerp(at, ease_out(w) if s < 0 else 1.0)
			var linkn := 9
			for n in linkn:
				var u2 := (n + 0.5) / linkn
				var p := hand.lerp(tipc, u2) + Vector2(0, sin(u2 * PI) * -14.0)
				solid_ball(p, 8.0, style().iron.lightened(0.2), al * life, false)
			if s >= 0:
				emblem(&"flame", tipc, 26.0, colors, al * life)
		&"cone":
			if s < 0:
				emblem(&"flame", chest(feet) + dir * 26.0, 18.0 * w, colors, al * w)
