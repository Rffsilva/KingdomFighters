extends "res://scripts/game/stages/faith_parts.gd"
## Blows dealt in person (Flagellant's Fury, Zealot's Fury, Divine Verdict, Crusade), their follow-ups too.
## - whip: every rehit a fresh lash curls out in front at chest height and fades; the Final Lash cracks out long
##   with a snap at its tip and leaves a burning welt on the floor.
## - zealot: every rehit a blow lands as an inked star of the archetype's flame somewhere in front; the finisher
##   lands one great star with flames leaping on the floor under it.
## - verdict: as the caster lunges a great sword hangs point down in the air over the spot ahead, its shadow
##   under it; the burst drives it into the floor and a ring runs out to the reach; the sword stays a moment.
## - crusade: a banner with a cross streams on a pole over the charging caster and a trail of fire runs along
##   its path; where it smites, a cross of light stands up for a moment.
## Perspective: welts, shadows, rings and the fire trail on the floor; the stuck sword, the cross, the banner
## and the flames stand on their foot and sort with the caster; lashes and stars ride at chest height in front
## (over the caster when they are nearer the camera than it, under it when further).

const LOOK := &"faith_strike"
const AFTER_TICKS := 90
## Chest height of blows, the cone they land in (half angle) and the reach past the data's.
const CHEST := 34.0
const CONE := 0.7
## Whip: lash life and length (share of reach), the final lash's extra length.
const LASH_TICKS := 14
const LASH_SHARE := 1.0
const FINAL_EXTRA := 1.0
## Zealot: star life and size; the finisher's star.
const STAR_TICKS := 14
const STAR_SIZE := 70.0
const FINAL_STAR := 110.0
## Verdict: the sword's length and how high it hangs, ticks it holds after.
const SWORD := 190.0
const SWORD_HANG := 220.0
const SWORD_HOLD := 50
## Crusade: banner size and pole height; fires on the trail; the smite cross.
const POLE := 150.0
const BANNER_W := 56.0
const BANNER_H := 62.0
const TRAIL_FIRES := 8
const SMITE_CROSS := 130.0
const SMITE_TICKS := 24
## A lash's width, the banner cloth's thickness, the cross's spin per tick.
const LASH_WIDTH := 30.0
const LASH_SWAY := 0.12
## The aura round the caster for the whole move: flames (zealot) or a gold halo (whip), their size and count.
const AURA_R := 82.0
const AURA_MIN := 30.0
## A blow's far end is this much short of the hit's (the target's body).
const BODY_INSET := 20.0
const AURA_FLAMES := 7
const AURA_FLAME_H := 56.0
const AURA_LIGHT := 1.0
const WHIP_POOL := 78.0
const AURA_HALO := 52.0
## The flail's head at a lash's tip, and the flash it throws.
const FLAIL_HEAD := 17.0
const FLAIL_FLASH := 44.0
const LASH_THICK := 11.0
## Floor plate under a landed blow (px), the flames of a trail, the zealot trail count.
const PLATE_R := 70.0
const TRAIL_FLAME := 56.0
const WAVE_BAND := 12.0
const WAVE_RISE := 6.0
const BANNER_DEPTH := 4.0
const CROSS_TURN := 0.03

## Per Super: form (whip, zealot, verdict, crusade).
const VARIANTS := {
	&"flagellants_fury": {"form": &"whip"},
	&"zealots_fury": {"form": &"zealot"},
	&"divine_verdict": {"form": &"verdict"},
	&"crusade": {"form": &"crusade"},
}


func after_ticks() -> int:
	return AFTER_TICKS


func _form(run: Dictionary) -> StringName:
	return variant(run, VARIANTS).get("form", &"whip")


func _dir(run: Dictionary) -> Vector2:
	return Vector2(Facing.VECTORS[int(run.facing)]) / Facing.SCALE


func _is_finisher(run: Dictionary) -> bool:
	return (run.action as ActionData) != (run.head as ActionData)


## Reach of the run's current action in px (its data, at least a body's width).
## How far the blow reaches: the hit's own length, so a lash or a star ends where it lands.
func _reach(run: Dictionary) -> float:
	var a: ActionData = run.action
	return maxf(hit_far(run, float(a.reach) + 30.0) - BODY_INSET, 40.0)


## The aura round the caster: the Skill's radius, but never past what it hits plus a little, and at least AURA_MIN.
func _aura_r(run: Dictionary) -> float:
	return minf(AURA_R, maxf(AURA_MIN, hit_half(run, AURA_R) - 20.0))


func ghost(_f: FighterState, colors: Array) -> Dictionary:
	return {"color": Color(colors[0], 0.5 * yield_share()), "every": 2, "most": 5, "life": 12}


func floor_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var feet := feet_of(run)
	var d := _dir(run)
	match _form(run):
		&"whip":
			if _is_finisher(run) or ended(run):
				var at := int(run.at) if not ended(run) else 99
				var a: ActionData = run.action
				if ended(run) or at >= a.startup:
					var tip := ground(to_screen(run.pos), d * _reach(run) * FINAL_EXTRA)
					var base := ground(to_screen(run.pos), d * 30.0)
					floor_crack(PackedVector2Array([base, tip]), 7.0, FLOOR_POLY_RISE, Color(ArenaView.STYLE.ink.lerp(colors[0], 0.5), 1.0), 0.8 * al, 0.5)
		&"zealot":
			var from := to_screen(run.origin)
			if from.distance_to(feet) > 10.0:
				floor_crack(PackedVector2Array([from, feet]), 14.0, FLOOR_POLY_RISE, Color(colors[0], 1.0), 0.6 * al, 1.0)
		&"verdict":
			var spot := ground(to_screen(run.origin), d * (float((run.head as ActionData).move_distance) + 60.0))
			if not _is_finisher(run) and not ended(run):
				shadow(spot, 26.0 * gather(run), al)
			else:
				var t := run_tick(run) - int(run.part_start) if not ended(run) else 99
				var u := clampf(float(t) / 16.0, 0.0, 1.0)
				if not ended(run):
					floor_ring(feet, float(run.reach) * ease_out(u), colors, al * (1.0 - u), 6.0)
				shadow(spot, 18.0, al)
				floor_oval(spot, PLATE_R, colors, al * (1.0 - u * 0.5))
				floor_wave(spot, float(run.reach) * 0.6 * ease_out(u), WAVE_BAND, WAVE_RISE, Color(colors[0], 1.0), al * (1.0 - u))
				# Cracks from where the sword went in.
				for k in 5:
					var cd := Vector2.from_angle(TAU * k / 5.0 + 0.4)
					floor_crack(PackedVector2Array([spot, ground(spot, cd * 40.0)]), 3.0, FLOOR_POLY_RISE, Color(colors[0], 1.0), al, 0.8)
		&"crusade":
			var from := to_screen(run.origin)
			var to := feet
			if from.distance_to(to) > 10.0:
				floor_crack(PackedVector2Array([from, to]), 11.0, FLOOR_POLY_RISE, Color(colors[0], 1.0), 0.6 * al, 1.0)


func stand_layer(run: Dictionary, al: float, front: bool) -> void:
	var colors: Array = run.colors
	var feet := feet_of(run)
	var d := _dir(run)
	var a: ActionData = run.action
	var at := int(run.at)
	match _form(run):
		&"whip", &"zealot":
			if ended(run):
				return
			_aura(run, feet, colors, al, front)
			if _form(run) == &"zealot" and not front:
				var from := to_screen(run.origin)
				for k in TRAIL_FIRES:
					var fu := (k + 0.5) / TRAIL_FIRES
					var foot := from.lerp(feet, fu)
					if foot.distance_to(feet) < 20.0:
						continue
					tongue(foot, TRAIL_FLAME * (0.6 + 0.6 * noise(k, 3)), 30.0, colors, al, k)
			var tip_side := ground(feet, d * 40.0)
			if is_front(run, tip_side) != front:
				return
			var whip := _form(run) == &"whip"
			if not _is_finisher(run):
				var every := maxi(a.rehit_interval, 2)
				var since := at - a.startup
				if since < 0:
					return
				for k in range(maxi(0, since / every - 2), since / every + 1):
					var t := since - k * every
					var life := LASH_TICKS if whip else STAR_TICKS
					if t < 0 or t >= life:
						continue
					var u := float(t) / life
					var ang := (noise(k, int(run.seed)) * 2.0 - 1.0) * CONE
					var dd := d.rotated(ang)
					if whip:
						_lash(feet - Vector2(0, CHEST), dd, _reach(run) * LASH_SHARE * ease_out(u * 2.0), k, colors, al * (1.0 - u))
						var lt := ground(feet, dd * _reach(run) * LASH_SHARE * ease_out(u * 2.0)) - Vector2(0, CHEST)
						pass
					else:
						var spot := ground(feet, dd * _reach(run) * (0.6 + 0.6 * noise(k, 5))) - Vector2(0, CHEST)
						solid_ball(spot, STAR_SIZE * 0.35 * (1.0 + 0.4 * u), Color(colors[0], 1.0), al * (1.0 - u))
						sun(spot, STAR_SIZE * 0.4 * (1.0 + 0.4 * u), 6, 2.4, colors, al * (1.0 - u), float(k))
						tongue(ground(feet, dd * _reach(run) * (0.6 + 0.6 * noise(k, 5))), STAR_SIZE * 0.9 * (1.0 - u), STAR_SIZE * 0.5, colors, al * (1.0 - u), k)
			else:
				var t := at - a.startup
				if t < 0:
					return
				var u := clampf(float(t) / 12.0, 0.0, 1.0)
				if whip:
					_lash(feet - Vector2(0, CHEST), d, _reach(run) * FINAL_EXTRA * ease_out(u * 2.0), 7, colors, al * (1.0 - 0.5 * u))
					if u > 0.3:
						var tip := ground(feet, d * _reach(run) * FINAL_EXTRA) - Vector2(0, CHEST)
						sun(tip, 7.0 * (1.0 - u * 0.5), 4, 2.4, colors, al * (1.0 - u), u)
				else:
					var spot := ground(feet, d * _reach(run)) - Vector2(0, CHEST)
					sun(spot, FINAL_STAR * 0.4 * (0.6 + 0.4 * ease_out(u)), 8, 2.2, colors, al * (1.0 - u), u)
					for k in 5:
						var foot := ground(feet, d * _reach(run) + d.orthogonal() * (k - 2) * 16.0)
						tongue(foot, 46.0 * (1.0 - u), 22.0, colors, al * (1.0 - u), k)
		&"verdict":
			var spot := ground(to_screen(run.origin), d * (float((run.head as ActionData).move_distance) + 60.0))
			if is_front(run, spot) != front:
				return
			if not (_is_finisher(run) or ended(run)):
				var lift := SWORD_HANG * (1.0 - ease_in(gather(run)))
				drop_shadow(spot, lift + SWORD, 40.0, al * gather(run))
				_sword(spot - Vector2(0, lift), colors, al * ease_out(gather(run) * 1.5), false)
				return
			var t := run_tick(run) - int(run.part_start) if not ended(run) else SWORD_HOLD
			var hold := clampf(1.0 - float(t - SWORD_HOLD) / 30.0, 0.0, 1.0) if not ended(run) else clampf(1.0 - float(tick() - int(run.ended)) / 40.0, 0.0, 1.0)
			_sword(spot + Vector2(0, 10), colors, al * hold)
		&"crusade":
			if ended(run):
				return
			if not front:
				var from := to_screen(run.origin)
				for k in TRAIL_FIRES:
					var u := (k + 0.5) / TRAIL_FIRES
					var foot := from.lerp(feet, u)
					if foot.distance_to(feet) < 20.0:
						continue
					tongue(foot, TRAIL_FLAME * (0.6 + 0.6 * noise(k, 3)), 30.0, colors, al, k)
				_banner(run, feet, colors, al)
			if int(run.hit_tick) >= 0:
				var hit := to_screen(run.hit_pos)
				var t := tick() - int(run.hit_tick)
				if t < SMITE_TICKS and is_front(run, hit) == front:
					var u := float(t) / SMITE_TICKS
					column(hit, SMITE_CROSS * 1.6, minf(30.0, _smite(run)), colors, al * (1.0 - u))
					cross(hit - Vector2(0, SMITE_CROSS * 0.8), minf(SMITE_CROSS, _smite(run) * 2.0) * (0.8 + 0.2 * u), colors, al * (1.0 - u), tick() * CROSS_TURN)


## What the caster wears while the blows fall: a ring of flames round the feet (the zealot), or a gold halo wheeling
## round the body with a light pool (the whip), the far half behind the body and the near half in front.
## Half the width a smite's cross may have: the hit's half width plus a margin.
func _smite(run: Dictionary) -> float:
	return hit_half(run, SMITE_CROSS) + 20.0


func _aura(run: Dictionary, feet: Vector2, colors: Array, al: float, front: bool) -> void:
	if _form(run) == &"zealot":
		if not front:
			light_pool(feet, _aura_r(run) * 1.2, colors[0], al * 0.9)
		for k in AURA_FLAMES:
			var ang := TAU * k / AURA_FLAMES + tick() * 0.05
			var foot := feet + Vector2(cos(ang) * _aura_r(run), sin(ang) * _aura_r(run) * ArenaView.Y_SCALE)
			if (sin(ang) >= 0.0) != front:
				continue
			tongue(foot, AURA_FLAME_H * (0.8 + 0.4 * noise(k, 9)), 34.0, colors, al, k + 60)
	else:
		if not front:
			# A modest lit pool with a bright rim, not a disc across the whole fight.
			light_pool(feet, _aura_r(run) * 1.2, colors[0], al * 0.45)
			floor_ring(feet, _aura_r(run),  colors, al * 0.8, 5.0)
		halo(feet - Vector2(0, 30.0), minf(AURA_HALO, _aura_r(run) * 1.2), colors, al, 0.45, 6.0, RING_PART_NEAR if front else RING_PART_FAR)


## A lash: a curling whip line out along `dir` from `hand`, `length` long (curls one way or the other by k).
func _lash(hand: Vector2, dir: Vector2, length: float, k: int, colors: Array, al: float) -> void:
	if al <= 0.01 or length < 4.0:
		return
	var flat := Vector2(dir.x, dir.y * ArenaView.Y_SCALE).normalized()
	var side := flat.orthogonal() * (1.0 if k % 2 == 0 else -1.0)
	var pts := PackedVector2Array()
	for n in 10:
		var t := n / 9.0
		pts.append(hand + flat * length * t + side * sin(t * PI * 1.5) * length * LASH_SWAY)
	# A bold chain lash: a thick bright band with ink, links across it, a flail head at the tip with a flash.
	var bright := Color(colors[0], 1.0).lightened(0.2)
	v.draw_polyline(pts, Color(style().ink, 0.9 * al), LASH_THICK + 4.0)
	v.draw_polyline(pts, Color(bright, al), LASH_THICK)
	v.draw_polyline(pts, Color(colors[1], al), LASH_THICK * 0.35)
	for n in range(1, pts.size() - 1):
		var tang := (pts[n + 1] - pts[n - 1]).normalized().orthogonal() * LASH_THICK * 0.8
		v.draw_line(pts[n] - tang, pts[n] + tang, Color(style().ink, 0.8 * al), 2.0)
	var tip := pts[pts.size() - 1]
	wash(tip, FLAIL_FLASH, Color(colors[1], 0.45 * al))
	sun(tip, FLAIL_HEAD, 8, 1.9, colors, al, float(k))



## A great sword of light stuck point down in the floor at `foot`.
func _sword(foot: Vector2, colors: Array, al: float, grounded := true) -> void:
	if al <= 0.01:
		return
	var top := foot - Vector2(0, SWORD)
	var guard := top + Vector2(0, SWORD * 0.3)
	if grounded:
		cast(foot, 14.0, SWORD, al)
	solid_blade(guard, foot, 34.0, Color(colors[0], 1.0), al)
	solid_box(guard + Vector2(0, 4.0), 96.0, 16.0, 14.0, Color(colors[0], 1.0), al)
	solid_post(guard - Vector2(0, 4.0), SWORD * 0.3, 12.0, Color(ArenaView.STYLE.wood_light, 1.0), al)
	solid_ball(top, 12.0, Color(colors[1], 1.0), al)


## The crusade's banner: a pole held over the caster, a cloth with a cross streaming behind.
func _banner(run: Dictionary, feet: Vector2, colors: Array, al: float) -> void:
	var d := _dir(run)
	var flat := Vector2(d.x, d.y * ArenaView.Y_SCALE).normalized()
	var base := feet - Vector2(0, 20) - flat * 10.0
	var top := base - Vector2(0, POLE)
	cast(base, 3.0, POLE, al)
	solid_post(base, POLE, 10.0, Color(ArenaView.STYLE.wood_light, 1.0), al)
	var back := -flat
	var wave := sin(tick() * 0.5) * 6.0
	var cloth := PackedVector2Array([top, top + back * BANNER_W + Vector2(0, wave), top + back * BANNER_W * 0.85 + Vector2(0, BANNER_H * 0.5 + wave),
		top + back * BANNER_W + Vector2(0, BANNER_H + wave), top + Vector2(0, BANNER_H)])
	thick(cloth, side_vec(BANNER_DEPTH), Color(colors[0], 1.0), al)
	cross(top + back * BANNER_W * 0.45 + Vector2(0, BANNER_H * 0.5 + wave * 0.5), BANNER_H * 0.75, [colors[1], colors[1]], al, tick() * CROSS_TURN)
	solid_ball(top - Vector2(0, 4), 5.0, Color(ArenaView.STYLE.grace, 1.0), al)
