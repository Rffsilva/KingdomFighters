extends "res://scripts/game/stages/wild_parts.gd"
## The trophy slams (Bog Quake, Pit Fire, Gate Crusher, Glacier Slam, Mountain Quake, Tomb Crash, Magma Crash,
## Powder Keg): a boss's floor slam in a player's hands. Through the startup the boss's weapon rises overhead
## (an axe, a hammer, fists, a bone halberd, a keg) with a ring closing on the floor; on the strike it comes down,
## cracks run out and the ring of its material stands up out of the floor (mud splashes, flame tongues, iron
## banded planks, ice spikes, heaved slabs, ribs of bone, glowing lava cracks, barrel staves under a smoke ring),
## the pieces behind the caster under its body and the rest over it; a decal of the material stays.

const LOOK := &"wild_slam"
const AFTER_TICKS := 130
## The weapon overhead: its height over the feet at the top of the wind-up and its size (px).
const RAISE := 110.0
const WEAPON := 64.0
## The raised weapon hangs this far behind the caster (px), so it clears the caster's health bar.
const WEAPON_SIDE := 40.0
## The weapon comes down onto the strike spot this share of the reach ahead of the caster, and its floor shadow
## (share of its size, opacity) stays under it while it is up.
const STRIKE_AHEAD := 0.55
## The weapon lands at least this far ahead of the caster (px), beside the prey, clear of the caster's bar.
const STRIKE_MIN := 95.0
## The wind-up share after which the weapon drops (the last stretch of the startup), so it is down when the hit lands.
const DROP_FROM := 0.75
const WEAPON_SHADOW := 0.7
const WEAPON_SHADOW_ALPHA := 0.35
## Pieces standing in the ring, their height and width (px), the ring they stand on (times the reach).
const PIECES := 12
const PIECE_H := 70.0
const PIECE_W := 34.0
const PIECE_RING := 0.75
## Ticks the pieces take to stand and how long they hold before sinking.
const RISE_TICKS := 6
const HOLD_TICKS := 30
## Pieces in front of the caster stand this share as high, so the fighter stays in view.
const FRONT_LOW := 0.55
## The weapon's fist and slab sizes (times the weapon size).
const BIG_FIST := 0.95
const SLAB_W := 0.9
## The molten glob of the magma slam (times the weapon size).
const MOLTEN_BALL := 0.5
## Ticks the weapon stays after the strike starts, and its fade.
const WEAPON_STAY := 5
const WEAPON_FADE := 3.0


func after_ticks() -> int:
	return AFTER_TICKS


func _reach(run: Dictionary) -> float:
	return maxf(float(run.reach), 90.0)


func _since(run: Dictionary) -> int:
	var a: ActionData = run.action
	return since_active(run) if int(run.ended) < 0 else a.active + a.recovery + since_end(run)


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	var colors: Array = run.colors
	var reach := _reach(run)
	var since := _since(run)
	var m := mode(run)
	if since < 0:
		var u := ease_out(startup_share(run))
		floor_ring(feet, reach * (1.4 - 0.4 * u), Color(colors[0], al * u), 3.0)
		wash(feet, reach, Color(colors[0], 0.12 * al * u))
		return
	var u := clampf(float(since) / 18.0, 0.0, 1.0)
	wash(feet, reach, Color(colors[0], 0.2 * al * (1.0 - u * 0.5)))
	floor_ring(feet, reach * 1.3 * ease_out(u), Color(colors[0], al * (1.0 - u)), 6.0)
	cracks(feet, reach, 8, int(run.seed), colors[1] if m == &"magma" or m == &"hellfire" else colors[0], al,
		ease_out(minf(u * 2.5, 1.0)))
	if m == &"keg":
		floor_ring(feet, reach * 0.9 * ease_out(u), Color(style().ink, 0.5 * al * (1.0 - u)), 14.0)
	if since == 0:
		light(feet, reach * 2.0, colors[0])
	_pieces(run, feet, al, false)


func draw_over(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	_pieces(run, feet, al, true)


func draw_air(run: Dictionary, al: float) -> void:
	_weapon(run, to_screen(run.pos), al)


## The pieces of the material standing in their ring: those behind the caster under it, the rest over.
func _pieces(run: Dictionary, feet: Vector2, al: float, front: bool) -> void:
	var since := _since(run)
	if since < 0 or int(run.ended) >= 0:
		return
	var colors: Array = run.colors
	var g := grand(run)
	var reach := _reach(run)
	var up := ease_out(clampf(float(since + 1) / RISE_TICKS, 0.0, 1.0)) * (1.0 - clampf(float(since - HOLD_TICKS) / 12.0, 0.0, 1.0))
	if up <= 0.01:
		return
	var m := mode(run)
	for k in count(PIECES):
		var ang := TAU * (k + 0.3 * noise(k, int(run.seed))) / PIECES
		var r := reach * PIECE_RING * (0.85 + 0.3 * noise(k, 11))
		var foot := ground(feet, Vector2.from_angle(ang) * r)
		if in_front(foot, feet) != front:
			continue
		var h := PIECE_H * g * up * (0.75 + 0.5 * noise(k, 13))
		if front and m != &"frost":
			h *= FRONT_LOW
		var w := PIECE_W * g
		var lean := cos(ang) * 12.0
		match m:
			&"mud":
				# A splash: a low mud mound with a bright wet lip, and a drop thrown up from it.
				v.draw_colored_polygon(ellipse_pts(foot, w * 0.75 * up), Color(style().dirt.darkened(0.15), 0.9 * al))
				solid_ball(foot - Vector2(0, h * 0.2), w * 0.5 * up, style().dirt.lightened(0.1), al)
				solid_ball(foot - Vector2(lean, h * 0.7), w * 0.26 * up, colors[0], al)
			&"hellfire", &"keg":
				flame(foot, h * 1.2, colors, al, int(run.seed) + k + tick() / 3)
				if m == &"keg" and k % 2 == 0:
					slab(foot, w * 0.5, h * 0.8, ang * 0.3, style().wood, al)
			&"gate":
				slab(foot, w * 0.8, h * 1.1, cos(ang) * 0.4, style().wood, al)
				solid_blade(foot - Vector2(w * 0.4, h * 0.5), foot + Vector2(w * 0.4, -h * 0.45), 5.0, style().iron.lightened(0.2), al)
			&"frost":
				crystal(foot, h * 1.3, w, colors, al, lean)
			&"stone":
				# Rubble: heaved chunks, low and faceted, never a wall round the caster.
				solid_rock(foot - Vector2(0, h * 0.2), w * 0.55 * (0.6 + 0.5 * up), k + 5, style().stone_light.lerp(colors[0], ROCK_TINT).lightened(ROCK_LIFT), al)
				if k % 2 == 0:
					solid_rock(foot + Vector2(w * 0.5, 4.0), w * 0.28, k + 9, style().stone_light.lerp(colors[0], ROCK_TINT).lightened(ROCK_LIFT * 0.6), al)
			&"bone":
				bone_spike(foot, h * 1.3, w * 0.7, al, lean * 2.0)
			&"magma":
				# A lava spout: a bright orange spike with a yellow core and a glowing pool under it.
				wash(foot, w * 1.1, Color(colors[1], 0.35 * al * up))
				spike(foot, h * 0.9, w * 0.9, colors[0], al, lean)
				solid_ball(foot - Vector2(lean * 0.5, h * 0.45), w * 0.3, colors[1], al, false)
			_:
				spike(foot, h, w, colors[0], al, lean)


## The boss's weapon raised overhead through the startup, brought down on the strike.
func _weapon(run: Dictionary, feet: Vector2, al: float) -> void:
	var since := _since(run)
	if since > WEAPON_STAY or int(run.ended) >= 0:
		return
	var colors: Array = run.colors
	var g := grand(run)
	var s := 1.0 if screen_dir(int(run.facing)).x >= 0.0 else -1.0
	var wind := startup_share(run)
	var lift := ease_out(wind) * (1.0 - clampf((wind - DROP_FROM) / (1.0 - DROP_FROM), 0.0, 1.0)) if since < 0 else 0.0
	var fade := al * (1.0 - clampf(float(since - 2) / WEAPON_FADE, 0.0, 1.0))
	var size := WEAPON * g
	# Raised over the caster, then brought down onto the spot it strikes (not hanging at the caster's chest).
	var strike := ground(feet, screen_dir(int(run.facing)) * maxf(_reach(run) * STRIKE_AHEAD, STRIKE_MIN))
	var raised := feet - Vector2(s * WEAPON_SIDE * g, 40.0 + RAISE * g)
	var c := strike.lerp(raised, lift) - Vector2(0, size * 0.5 * (1.0 - lift))
	contact_shadow(strike.lerp(feet, lift), size * WEAPON_SHADOW, fade * WEAPON_SHADOW_ALPHA / CONTACT_SHADOW_ALPHA)
	match StringName(variant(run).get("weapon", "fists")):
		&"axe":
			solid_blade(c + Vector2(0, size), c - Vector2(0, size * 0.6), 8.0, style().wood, fade)
			thick(lune(c - Vector2(s * size * 0.1, size * 0.5), size * 0.6, Vector2(s, 0), 0.4), side_vec(9.0), style().iron.lightened(0.25), fade, 3.0)
		&"hammer":
			if mode(run) == &"magma":
				# A glob of molten rock dropping onto the floor, a glow round it (the burst on the ground is the pieces).
				wash(c, size * 0.9, Color(colors[1], 0.3 * fade))
				solid_ball(c, size * MOLTEN_BALL, colors[0], fade)
				solid_ball(c - Vector2(0, size * 0.1), size * MOLTEN_BALL * 0.5, colors[1], fade, false)
			else:
				solid_blade(c + Vector2(0, size), c - Vector2(0, size * 0.5), 8.0, style().wood, fade)
				solid_box(c + Vector2(0, -size * 0.3), size * 1.2, size * 0.6, size * 0.6, style().iron.lerp(colors[0], 0.3), fade)
		&"halberd":
			solid_blade(c + Vector2(0, size * 1.2), c - Vector2(0, size), 7.0, style().bone, fade)
			thick(lune(c - Vector2(-s * size * 0.2, size * 0.7), size * 0.55, Vector2(-s, 0), 0.35), side_vec(8.0), style().bone, fade, 3.0)
		&"keg":
			var prof := [Vector2(size * 0.5, 0.0), Vector2(size * 0.62, size * 0.5), Vector2(size * 0.62, size * 0.8), Vector2(size * 0.5, size * 1.2)]
			solid_lathe(c + Vector2(0, size * 0.6), prof, style().wood, fade, Vector2.ZERO, 0.0, false, true)
			for k in 2:
				solid_loop(c + Vector2(0, size * (0.9 - 0.7 * k) - size * 0.3 + size * 0.0), size * 0.6, size * 0.6 * ArenaView.Y_SCALE, 0.0, 3.0,
					style().iron.lightened(0.2), fade, RING_PART_NEAR)
			flame(c - Vector2(0, size * 0.6), 16.0, colors, fade, tick())
		_:
			# One big fist (or the material's boulder for ice) coming down on its shadow.
			if mode(run) == &"frost":
				solid_rock(c, size * 1.0, int(run.seed) + 3, (colors[0] as Color).lightened(0.3), fade)
			else:
				fist(c, size * BIG_FIST, Vector2(s, 0), colors[0], fade)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var g := grand(run)
	var feet := to_screen(run.origin)
	var reach := _reach(run)
	var m := mode(run)
	var tone: Color = style().dirt if m == &"mud" else (colors[0] as Color).darkened(0.5)
	cracks(feet, reach * 0.8, 7, int(run.seed), tone, al * 0.6)
	for k in 6:
		var at := ground(feet, Vector2.from_angle(TAU * noise(k, int(run.seed) + 41)) * reach * 0.6 * noise(k, 43))
		match m:
			&"frost":
				crystal(at, 14.0 * g, 10.0 * g, colors, al * 0.7)
			&"bone":
				bone_spike(at, 14.0 * g, 7.0 * g, al * 0.7, 6.0)
			&"magma", &"hellfire", &"keg":
				floor_pit(at, 10.0 * g, 10.0 * g * ArenaView.Y_SCALE, 3.0, colors[1], 0.8 * al)
			_:
				floor_pit(at, 9.0 * g, 9.0 * g * ArenaView.Y_SCALE, 3.0, tone, 0.8 * al)
