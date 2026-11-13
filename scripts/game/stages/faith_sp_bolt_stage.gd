extends "res://scripts/game/stages/faith_parts.gd"
## What the Cleric and Crusader throw, as a Special (Special motif, 2026-11-13): the stage draws THROUGH each
## live projectile, so the player always sees where it is. A cathedral beam with arches along it, a hooked
## chain, a lance with a tether back to the hand, a pierce lance with a halo behind, a turning crystal
## shard, a spark, an ember trailing incense, a flame running low along the floor, and the Crusader's
## fireball. A glint gathers at the caster's hand through the startup.
## Perspective: each head flies a little over the floor with its shadow under it (the floor layer); the low
## flame stands on the floor; the beam and chain are lines from the caster's chest.

const LOOK := &"faith_sp_bolt"
const AFTER_TICKS := 6
const FLY_HEIGHT := 26.0
const HAND_HEIGHT := 40.0
const GLINT_RADIUS := 16.5
const CHEST := 44.0
## Heads: lance length, shard size, spark size, ember size, fireball size.
const LANCE := 108.0
const SHARD := 39.0
const SPARK := 24.0
const EMBER := 18.0
const FIREBALL := 33.0
const BEAM_WIDTH := 24.0
const ARCHES := 4
const CHAIN_LINKS := 9
const TRAIL := 4
## The projectile's drop shadow width, the beam's arch ring radius.
const SHADOW_SIZE := 22.0
const ARCH_R := 13.0

## Per Special: form.
const VARIANTS := {
	&"cathedral_beam": {"form": &"beam"},
	&"chains_of_penance": {"form": &"chain"},
	&"heavens_tether": {"form": &"tether"},
	&"radiant_lance": {"form": &"lance"},
	&"lumen_shard": {"form": &"shard"},
	&"holy_spark": {"form": &"spark"},
	&"ember_censer": {"form": &"censer"},
	&"saffron_ember": {"form": &"saffron"},
	&"fireball": {"form": &"fireball"},
}


func after_ticks() -> int:
	return AFTER_TICKS


func _form(run: Dictionary) -> StringName:
	return variant(run, VARIANTS).get("form", &"spark")


func _height(form: StringName) -> float:
	return 0.0 if form == &"saffron" else FLY_HEIGHT


func floor_layer(run: Dictionary, al: float) -> void:
	var form := _form(run)
	for p in projs(run):
		var at := to_screen((p as ProjectileState).pos)
		if _height(form) > 0.0:
			drop_shadow(at, _height(form), SHADOW_SIZE, al)
		else:
			shadow(at, 12.0, al * 0.8)
		if form == &"beam":
			var c := feet_of(run)
			floor_crack(PackedVector2Array([c, at]), 6.0, FLOOR_POLY_RISE, Color(run.colors[0], 1.0), 0.4 * al, 1.0)


func sky_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var form := _form(run)
	var c := feet_of(run)
	var live := projs(run)
	if live.is_empty():
		if not ended(run) and since_peak(run) < 0:
			var g := gather(run)
			var hand := c + screen_dir(int(run.facing)) * 14.0 - Vector2(0, HAND_HEIGHT)
			solid_ball(hand, GLINT_RADIUS * g, Color(colors[0], 1.0), al)
			v._facet(hand, GLINT_RADIUS * g * 0.5, Color(colors[1], al))
		return
	var k := 0
	for p in live:
		var ps: ProjectileState = p
		var d := screen_dir(ps.facing)
		var at := to_screen(ps.pos) - Vector2(0, _height(form))
		match form:
			&"beam":
				_beam(c - Vector2(0, CHEST), at, colors, al)
			&"chain":
				chain(c - Vector2(0, CHEST), at, colors, al, CHAIN_LINKS, 7.0)
				_hook(at, d, colors, al)
			&"tether":
				solid_blade(c - Vector2(0, CHEST), at, 4.0, Color(colors[1], 0.7), al)
				_lance(at, d, LANCE * 0.8, colors, al)
			&"lance":
				_lance(at, d, LANCE, colors, al)
				halo(at - d * LANCE * 0.8, 20.0, colors, al * 0.9, 0.5, 3.0)
			&"shard":
				_shard(at, d, colors, al, k)
			&"spark":
				_trail(at, d, colors, al, 4.0)
				sun(at, SPARK * 0.4, 4, 2.4, colors, al, tick() * 0.2)
			&"censer":
				for n in 3:
					wisp(at - d * (10.0 + n * 14.0), 24.0, colors, al * (1.0 - 0.25 * n), k * 3 + n)
				_ball(at, d, EMBER, colors, al)
			&"saffron":
				for n in 3:
					var back := at - d * (n * 14.0)
					tongue(back, (28.0 - 7.0 * n), 16.0, colors, al, n + k)
			&"fireball":
				_trail(at, d, colors, al, 8.0)
				_ball(at, d, FIREBALL, colors, al)
				for n in 4:
					var ang := tick() * 0.2 + TAU * n / 4.0
					solid_ball(at + Vector2.from_angle(ang) * Vector2(1.0, ArenaView.Y_SCALE + 0.3) * FIREBALL * 1.4, 3.0, Color(colors[1], 1.0), al * 0.8, false)
		k += 1


func _beam(a: Vector2, b: Vector2, colors: Array, al: float) -> void:
	solid_blade(a, b, BEAM_WIDTH, Color(colors[0], 0.9), al)
	solid_blade(a, b, BEAM_WIDTH * 0.35, Color(colors[1], 1.0), al)
	var n := (b - a).normalized()
	for k in ARCHES:
		var at := a.lerp(b, (k + 0.6) / (ARCHES + 0.4))
		solid_loop(at, ARCH_R, ARCH_R * 0.4, n.orthogonal().angle(), 2.5, Color(colors[1], 1.0), al)
	solid_ball(b, BEAM_WIDTH * 0.8, Color(colors[1], 1.0), al)


func _hook(at: Vector2, d: Vector2, colors: Array, al: float) -> void:
	solid_loop(at + d * 6.0, 10.0, 5.0, d.orthogonal().angle(), 4.0, Color(colors[0], 1.0), al)
	solid_ball(at, 5.0, Color(colors[1], 1.0), al)


func _lance(at: Vector2, d: Vector2, length: float, colors: Array, al: float) -> void:
	var o := d.orthogonal()
	var tail := at - d * length
	solid_blade(tail, at, 6.0, Color(colors[1], 1.0), al)
	solid_blade(at - d * 6.0, at + d * 18.0, 16.0, Color(colors[0], 1.0), al)
	solid_blade(at - d * length * 0.45 - o * 8.0, at - d * length * 0.45 + o * 8.0, 6.0, Color(colors[0], 1.0), al)


func _shard(at: Vector2, d: Vector2, colors: Array, al: float, k: int) -> void:
	_trail(at, d, colors, al, 5.0)
	var squeeze := 0.5 + 0.5 * absf(cos(tick() * 0.2 + k))
	solid_blade(at - d * SHARD * 0.5, at + d * SHARD, SHARD * 0.7 * squeeze, Color(colors[0], 1.0), al)


func _ball(at: Vector2, d: Vector2, r: float, colors: Array, al: float) -> void:
	solid_blade(at - d * r * 2.2, at - d * r * 0.3, r * 1.3, Color(colors[0], 0.6), al)
	solid_ball(at, r, Color(colors[0], 1.0), al)
	v._facet(at + light_dir() * r * 0.1, r * 0.5, Color(colors[1], al * 0.9))


func _trail(at: Vector2, d: Vector2, colors: Array, al: float, width: float) -> void:
	for n in TRAIL:
		var back := at - d * (n + 1) * 9.0
		solid_ball(back, width * (1.0 - 0.2 * n), Color(colors[1], 1.0), al * (0.7 - 0.15 * n), false)
