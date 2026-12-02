extends "res://scripts/game/stages/faith_parts.gd"
## What the Cleric and Crusader throw, as a Special (Special motif, 2026-11-13; round 2 fix): the sim's projectile
## lives only a few ticks, so the view flies a head of its own from the hand to where the projectile lands
## (FLY_TICKS), then plays a blast there (BLAST_TICKS). Each head is a bold solid at about a fighter's head or
## bigger with a trail three times as long: a cathedral beam with arches and a floor spill, a chain that wraps the
## target, a lance with a halo, a crystal shard, a spark with a four point flare, a censer swung on a chain, a
## flame running low along the floor, and the Crusader's fireball. A glint gathers at the hand through the startup.
## Perspective: each head flies a little over the floor with its shadow under it (the floor layer).

const LOOK := &"faith_sp_bolt"
const FLY_TICKS := 12
const BLAST_TICKS := 30
const AFTER_TICKS := FLY_TICKS + BLAST_TICKS
const FLY_HEIGHT := 36.0
const HAND_HEIGHT := 40.0
const GLINT_RADIUS := 22.0
const CHEST := 44.0
const HIP := 32.0
## Heads: lance length, shard length, spark size, ember size, fireball size.
const LANCE := 190.0
## How far behind the hand the lance's tail may reach (px).
const LANCE_BACK := 30.0
const SHARD := 84.0
const SPARK := 30.0
const EMBER := 28.0
const FIREBALL := 34.0
const BEAM_WIDTH := 64.0
const ARCHES := 5
const CHAIN_LINKS := 8
const LINK_SIZE := 30.0
const WRAP_LINKS := 8
const WRAP_R := 40.0
const TETHER_HEIGHT := 230.0
const TETHER_WIDTH := 26.0
const TRAIL_LEN := 3.0
## The projectile's drop shadow width, the beam's arch ring radius.
const SHADOW_SIZE := 40.0
const ARCH_R := 30.0
## The blast: its floor ring reach, the flash ball, flame count and height, ember pieces.
const BLAST_R := 64.0
const FLASH_R := 38.0
const BLAST_FLAMES := 6
const BLAST_FLAME_H := 58.0
const BLAST_SPARKS := 8
const FIRE_RED := Color(0.78, 0.16, 0.06)
const SCORCH := Color(0.2, 0.06, 0.03)
## The beam lasts this share of the blast.
const BEAM_HOLD := 0.8
## The picture is scaled so its blast reaches the hit's radius plus this (px) at most; never grown past 1.
const FIT_MARGIN := 30.0
const FIT_MIN := 0.3
var _k := 1.0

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


func draw_cap() -> int:
	return 240


func _form(run: Dictionary) -> StringName:
	return variant(run, VARIANTS).get("form", &"spark")


func _height(form: StringName) -> float:
	return 0.0 if form == &"saffron" else FLY_HEIGHT


## The flights worth drawing now: [flight, u, since the landing] (since < 0 while it flies).
func _live(run: Dictionary) -> Array:
	var out := []
	for f in note_flights(run):
		var s := flight_since(f, FLY_TICKS)
		if s < BLAST_TICKS:
			out.append([f, flight_u(f, FLY_TICKS), s])
	return out


func _set_fit(run: Dictionary) -> void:
	var r := hit_radius(run, 0.0)
	_k = 1.0 if r <= 0.0 else clampf((r + FIT_MARGIN) / BLAST_R, FIT_MIN, 1.0)


func floor_layer(run: Dictionary, al: float) -> void:
	_set_fit(run)
	var form := _form(run)
	var colors: Array = run.colors
	for e in _live(run):
		var f: Dictionary = e[0]
		var u: float = e[1]
		var s: int = e[2]
		var at := flight_ground(f, u)
		if s < 0:
			if _height(form) > 0.0:
				drop_shadow(at, _height(form), SHADOW_SIZE, al)
			else:
				shadow(at, 14.0, al * 0.8)
		else:
			var k := float(s) / BLAST_TICKS
			var fade := 1.0 - k
			var end: Vector2 = f.end
			floor_pit(end, (BLAST_R * _k) * 0.55, (BLAST_R * _k) * 0.55 * ArenaView.Y_SCALE, 4.0, Color(SCORCH if form == &"fireball" or form == &"saffron" or form == &"censer" else Color(colors[0]).darkened(0.55), 0.9), al * minf(1.0, fade * 2.0))
			floor_wave(end, (BLAST_R * _k) * ease_out(minf(1.0, k * 2.5)), 8.0, 5.0, Color(colors[0], 1.0), al * fade)
			light_pool(end, (BLAST_R * _k) * 1.3, Color(colors[1]), al * fade)
		if form == &"beam" and s < BLAST_TICKS * BEAM_HOLD:
			var c: Vector2 = f.from
			var a := 0.55 * al * (1.0 if s < 0 else 1.0 - float(s) / (BLAST_TICKS * BEAM_HOLD))
			floor_crack(PackedVector2Array([c, at]), 16.0, FLOOR_POLY_RISE, Color(colors[0], 1.0), a, 1.0)


func sky_layer(run: Dictionary, al: float) -> void:
	_set_fit(run)
	var colors: Array = run.colors
	var form := _form(run)
	var c := feet_of(run)
	var live := _live(run)
	if live.is_empty():
		if not ended(run) and since_peak(run) < 0:
			var g := gather(run)
			var hand := c + screen_dir(int(run.facing)) * 14.0 - Vector2(0, HAND_HEIGHT)
			solid_ball(hand, (GLINT_RADIUS * _k) * g, Color(colors[0], 1.0), al)
			v._facet(hand, (GLINT_RADIUS * _k) * g * 0.5, Color(colors[1], al))
			if form == &"fireball" or form == &"saffron" or form == &"censer":
				tongue(hand + Vector2(0, (GLINT_RADIUS * _k) * g * 0.4), (GLINT_RADIUS * _k) * 1.8 * g, (GLINT_RADIUS * _k) * g, colors, al, 3)
		return
	var k := 0
	for e in live:
		var f: Dictionary = e[0]
		var u: float = e[1]
		var s: int = e[2]
		var d: Vector2 = f.dir
		var g := flight_ground(f, u)
		var at := g - Vector2(0, _height(form))
		var hand: Vector2 = (f.from as Vector2) - Vector2(0, CHEST)
		if s < 0:
			_head(form, f, hand, at, d, colors, al, k, u)
		else:
			_blast(form, f, hand, d, colors, al, s)
		k += 1


func _head(form: StringName, f: Dictionary, hand: Vector2, at: Vector2, d: Vector2, colors: Array, al: float, k: int, u: float) -> void:
	match form:
		&"beam":
			_beam(hand, at, colors, al, 1.0)
		&"chain":
			chain(hand, at, colors, al, CHAIN_LINKS, (LINK_SIZE * _k))
			_hook(at, d, colors, al)
			light_pool(at, 40.0, colors[0], al * 0.5)
		&"tether":
			_tether(hand, f.end - Vector2(0, HIP) if u >= 1.0 else at, colors, al, u)
		&"lance":
			# The tail never trails behind the caster: at the start of the flight it is only as long as the flight so far.
			var tail := minf(LANCE, at.distance_to(hand) + LANCE_BACK)
			_lance(at, d, tail, colors, al)
			halo(at - d * tail * 0.8, 24.0, colors, al * 0.9, 0.5, 4.0)
		&"shard":
			_shard(at, d, colors, al, k)
		&"spark":
			_trail(at, d, colors, al, (SPARK * _k) * 0.7)
			sun(at, (SPARK * _k), 6, 2.4, colors, al, tick() * 0.2)
			halo(at, (SPARK * _k) * 1.6, colors, al * 0.9, 0.6, 4.0)
		&"censer":
			chain(hand, at, colors, al, 6, 12.0)
			for n in 4:
				wisp(at - d * (10.0 + n * 14.0), 30.0, colors, al * (1.0 - 0.2 * n), k * 3 + n)
			_censer(at, colors, al)
		&"saffron":
			for n in 4:
				var back := at - d * (n * 18.0)
				tongue(back, 40.0 - 7.0 * n, 26.0, colors, al, n + k)
		&"fireball":
			_fire_trail(at, d, (FIREBALL * _k), colors, al)
			_ball(at, (FIREBALL * _k), colors, al)
			for n in 4:
				var ang := tick() * 0.25 + TAU * n / 4.0
				solid_ball(at + Vector2.from_angle(ang) * Vector2(1.0, ArenaView.Y_SCALE + 0.3) * (FIREBALL * _k) * 1.5, 4.0, Color(colors[1], 1.0), al * 0.9, false)


## The blast where the head landed, `s` ticks ago.
func _blast(form: StringName, f: Dictionary, hand: Vector2, d: Vector2, colors: Array, al: float, s: int) -> void:
	var end: Vector2 = f.end
	var k := float(s) / BLAST_TICKS
	var fade := 1.0 - k
	var up := end - Vector2(0, HIP)
	match form:
		&"beam":
			if s < BLAST_TICKS * BEAM_HOLD:
				_beam(hand, up, colors, al * (1.0 - float(s) / (BLAST_TICKS * BEAM_HOLD)), 1.0)
		&"chain":
			if s < BLAST_TICKS * BEAM_HOLD:
				chain(hand, up, colors, al * fade, CHAIN_LINKS, (LINK_SIZE * _k))
			_wrap(end, colors, al * minf(1.0, fade * 1.6), s)
		&"tether":
			_tether(hand, up, colors, al * fade, 1.0)
		&"censer", &"fireball", &"saffron":
			for n in BLAST_FLAMES:
				var ang := TAU * n / BLAST_FLAMES + 0.5
				var base := end + Vector2.from_angle(ang) * Vector2(1.0, ArenaView.Y_SCALE) * (BLAST_R * _k) * 0.6 * minf(1.0, k * 4.0)
				tongue(base, (BLAST_FLAME_H * _k) * minf(1.0, 0.4 + k * 3.0) * fade, 28.0, colors, al * minf(1.0, fade * 2.0), n)
			_sparks(up, colors, al, k, (BLAST_R * _k) * 1.4)
		&"lance", &"shard", &"spark":
			_sparks(up, colors, al, k, (BLAST_R * _k) * 1.5)
			if form == &"shard":
				_shards(up, colors, al, k)
	var flash := (FLASH_R * _k) * (1.0 - k) * 1.3
	if k < 0.5:
		solid_ball(up, flash, Color(colors[1], 1.0), al * (1.0 - k * 2.0), false)
		sun(up, flash * 0.7, 4, 3.0, colors, al * (1.0 - k * 2.0), 0.0)


func _beam(a: Vector2, b: Vector2, colors: Array, al: float, w: float) -> void:
	var n := (b - a).normalized()
	solid_blade(b, a, BEAM_WIDTH * w, Color(colors[0], 0.9), al)
	solid_blade(a, b, BEAM_WIDTH * w * 0.4, Color(colors[1], 1.0), al)
	for k in ARCHES:
		var at := a.lerp(b, (k + 0.6) / (ARCHES + 0.4))
		var size := ARCH_R * (0.55 + 0.45 * (k + 0.6) / (ARCHES + 0.4)) * w
		solid_loop(at, size, size * 0.8, n.orthogonal().angle(), 3.5, Color(colors[1], 1.0), al)
	solid_ball(b, BEAM_WIDTH * 0.6 * w, Color(colors[1], 1.0), al)


func _hook(at: Vector2, d: Vector2, colors: Array, al: float) -> void:
	solid_loop(at + d * 8.0, 24.0, 12.0, d.orthogonal().angle(), 8.0, Color(colors[0], 1.0), al)
	solid_ball(at, 12.0, Color(colors[1], 1.0), al)


## Links lashed round the target at hip height, tightening, with a spark at each.
func _wrap(end: Vector2, colors: Array, al: float, s: int) -> void:
	var centre := end - Vector2(0, HIP)
	var r := (WRAP_R * _k) * (1.35 - 0.35 * minf(1.0, s / 6.0))
	# The shackle: a bold gold ring round the hips with a glow, then the lashed links over it.
	wash(centre, r * 2.2, Color(colors[1], 0.4 * al))
	halo(centre, r * 1.25, colors, al, 0.4, 10.0)
	light_pool(end, r * 1.8, colors[0], al * 0.8)
	for n in WRAP_LINKS:
		var ang := TAU * n / WRAP_LINKS + s * 0.05
		var p := centre + Vector2(cos(ang) * r, sin(ang) * r * ArenaView.Y_SCALE)
		var tangent := ang + PI * 0.5
		var near := sin(ang) >= 0.0
		solid_loop(p, (LINK_SIZE * _k), (LINK_SIZE * _k) * (0.35 if n % 2 == 0 else 0.7), tangent, 5.0, Color(colors[0] if near else colors[1], 1.0), al * (1.0 if near else 0.7))
		if n % 2 == 0:
			v._facet(p, 4.0, Color(colors[1], al))


func _tether(a: Vector2, b: Vector2, colors: Array, al: float, u: float) -> void:
	var top := b - Vector2(0, TETHER_HEIGHT * minf(1.0, u * 2.0))
	solid_pillar(b, b.y - top.y, TETHER_WIDTH, Color(colors[0], 0.9), al)
	solid_pillar(b, b.y - top.y, TETHER_WIDTH * 0.4, Color(colors[1], 1.0), al)
	solid_ball(top, TETHER_WIDTH * 0.7, Color(colors[1], 1.0), al)
	solid_blade(a, b, 6.0, Color(colors[1], 0.8), al)
	solid_ball(b, TETHER_WIDTH * 0.9, Color(colors[0], 1.0), al)


func _lance(at: Vector2, d: Vector2, length: float, colors: Array, al: float) -> void:
	var o := d.orthogonal()
	var tail := at - d * length
	solid_blade(tail, at, 22.0, Color(colors[0], 1.0), al)
	solid_blade(tail, at, 8.0, Color(colors[1], 1.0), al)
	solid_blade(at - d * 14.0, at + d * 40.0, 44.0, Color(colors[0], 1.0), al)
	solid_blade(at - d * 6.0, at + d * 28.0, 10.0, Color(colors[1], 1.0), al)
	solid_blade(at - d * length * 0.45 - o * 14.0, at - d * length * 0.45 + o * 14.0, 8.0, Color(colors[0], 1.0), al)


func _shard(at: Vector2, d: Vector2, colors: Array, al: float, k: int) -> void:
	_trail(at, d, colors, al, 9.0)
	var squeeze := 0.55 + 0.45 * absf(cos(tick() * 0.2 + k))
	solid_blade(at - d * SHARD * 0.5, at + d * SHARD * 0.9, SHARD * 0.6 * squeeze, Color(colors[0], 1.0), al)
	solid_blade(at + d * SHARD * 0.9, at - d * SHARD * 0.5, SHARD * 0.6 * squeeze, Color(colors[0].lightened(0.2), 1.0), al)
	solid_blade(at - d * SHARD * 0.1, at + d * SHARD * 0.6, SHARD * 0.18, Color(colors[1], 1.0), al)


func _shards(at: Vector2, colors: Array, al: float, k: float) -> void:
	for n in BLAST_SPARKS:
		var ang := TAU * n / BLAST_SPARKS + 0.3
		var dir := Vector2.from_angle(ang)
		var p := at + dir * (BLAST_R * _k) * 1.2 * ease_out(k) - Vector2(0, 30.0 * sin(PI * k))
		solid_blade(p, p + dir * 18.0, 11.0, Color(colors[0], 1.0), al * (1.0 - k))


func _censer(at: Vector2, colors: Array, al: float) -> void:
	solid_ball(at, (EMBER * _k), Color(colors[0].darkened(0.25), 1.0), al)
	solid_pillar(at + Vector2(0, (EMBER * _k) * 0.5), (EMBER * _k) * 0.7, (EMBER * _k) * 1.4, Color(colors[0], 1.0), al)
	for n in 3:
		v._facet(at + Vector2(sin(tick() * 0.3 + n * 2.1) * (EMBER * _k) * 0.5, (EMBER * _k) * 0.1 + n * 2.0), 3.5, Color(colors[1], al))


func _ball(at: Vector2, r: float, colors: Array, al: float) -> void:
	solid_ball(at, r, Color(colors[0], 1.0), al)
	solid_ball(at + light_dir() * r * 0.15, r * 0.55, Color(colors[1], 1.0), al, false)


func _fire_trail(at: Vector2, d: Vector2, r: float, colors: Array, al: float) -> void:
	solid_blade(at + d * r * 0.3, at - d * r * TRAIL_LEN, r * 1.9, FIRE_RED, al)
	solid_blade(at + d * r * 0.3, at - d * r * TRAIL_LEN * 0.75, r * 1.4, Color(colors[0], 1.0), al)
	solid_blade(at + d * r * 0.3, at - d * r * TRAIL_LEN * 0.5, r * 0.8, Color(colors[1], 1.0), al)


func _sparks(at: Vector2, colors: Array, al: float, k: float, reach: float) -> void:
	for n in BLAST_SPARKS:
		var ang := TAU * (n + 0.5) / BLAST_SPARKS
		var p := at + Vector2.from_angle(ang) * Vector2(1.0, 0.7) * reach * ease_out(minf(1.0, k * 1.6)) - Vector2(0, 14.0 * sin(PI * k))
		solid_ball(p, 5.0 * (1.0 - k), Color(colors[1], 1.0), al, false)


func _trail(at: Vector2, d: Vector2, colors: Array, al: float, width: float) -> void:
	solid_blade(at, at - d * width * 2.0 * TRAIL_LEN, width * 1.6, Color(colors[0], 0.7), al)
	solid_blade(at, at - d * width * 1.5 * TRAIL_LEN, width * 0.7, Color(colors[1], 0.9), al)
