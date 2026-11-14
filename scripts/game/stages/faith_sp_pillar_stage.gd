extends "res://scripts/game/stages/faith_parts.gd"
## What the Cleric calls down on a spot, as a Special (Special motif, 2026-11-13; the small cousins of the
## faith pillar Supers): a sigil warns on the floor through the startup, then the thing lands once and holds
## for the life of its projectile: a column of light (narrow, dawn with a rising sun, judgment with halos,
## smite with fire at its foot), a great bell dropping, a sunlit page unfolding, a ring of praying hands, a
## lotus with a bolt of lightning. One column is about a fighter's width and twice its height.
## Perspective: sigil, light pool and scorch on the floor; the columns, bell, page, lotus and hands stand on
## their foot and sort with the fighters (`stand`); the bolt is in the air.

const LOOK := &"faith_sp_pillar"
const AFTER_TICKS := 40
const COLUMN_HEIGHT := 210.0
const WIDTH_SHARE := 1.7
const DROP_TICKS := 4
const FADE_TICKS := 16
const SIGIL_SHARE := 1.1
const SCORCH_ALPHA := 0.6
const BELL_HEIGHT := 117.0
const BELL_FALL := 150.0
const PAGE_SIZE := 81.0
const HANDS := 8
const HAND_SIZE := 58.0
const LOTUS_SIZE := 80.0
const FIRE_TONGUES := 5
const HALOS := 2
## The lotus's bolt width, the cross's spin per tick.
const BOLT_WIDTH := 12.0
## The cross's forecast: a ghost column and cross rising over the warning, its share of the full height and its alpha.
const FORECAST_HEIGHT := 0.8
const FORECAST_ALPHA := 0.45
const CROSS_TURN := 0.03

## Per Special: form.
## The plain pillar's width share and the pool of light at its foot (share of the reach).
const PLAIN_WIDTH := 1.15
const PLAIN_POOL := 1.5
const VARIANTS := {
	&"column_of_judgment": {"form": &"judgment"},
	&"holy_pillar": {"form": &"plain"},
	&"pillar_of_dawn": {"form": &"dawn"},
	&"pillar_of_judgment": {"form": &"cross"},
	&"judgment_smite": {"form": &"smite"},
	&"bell_of_judgment": {"form": &"bell"},
	&"sunlit_page": {"form": &"page"},
	&"thousand_prayers": {"form": &"hands"},
	&"storm_lotus": {"form": &"lotus"},
}


func after_ticks() -> int:
	return AFTER_TICKS


func _form(run: Dictionary) -> StringName:
	return variant(run, VARIANTS).get("form", &"plain")


func _live(s: Dictionary) -> float:
	var age := int(s.age)
	if age < 0:
		return 0.0
	return clampf(float(int(s.life) - age + FADE_TICKS) / FADE_TICKS, 0.0, 1.0)


func floor_layer(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	for s in ground_strikes(run):
		var foot: Vector2 = s.foot
		var r: float = maxf(float(s.r), 18.0) * SIGIL_SHARE
		var live := _live(s)
		if int(s.age) < 0:
			var p := float(s.warn)
			wash(foot, r, Color(colors[0], 0.2 * al * p))
			floor_ring(foot, r * (1.5 - 0.5 * p), colors, al * (0.4 + 0.6 * p), 3.0)
			continue
		if live > 0.0:
			light_pool(foot, r, colors[0], al * live)
		floor_ring(foot, r, colors, al * maxf(live, SCORCH_ALPHA), 4.0)
		if _form(run) == &"hands":
			floor_ring(foot, r * 1.7, colors, al * maxf(live, SCORCH_ALPHA) * 0.7, 2.5)


func stands_itself() -> bool:
	return true


func stand_layer(run: Dictionary, al: float, _front: bool) -> void:
	var form := _form(run)
	var colors: Array = run.colors
	for s in ground_strikes(run):
		var age := int(s.age)
		var live := _live(s)
		if age < 0 and form == &"cross":
			var wp := float(s.warn)
			var wfoot: Vector2 = s.foot
			var wr: float = maxf(float(s.r), 18.0)
			if wp > 0.0:
				stand(wfoot, func():
					column(wfoot, COLUMN_HEIGHT * FORECAST_HEIGHT, wr * WIDTH_SHARE * 0.6, colors, al * FORECAST_ALPHA * wp, wp)
					cross(wfoot - Vector2(0, COLUMN_HEIGHT * FORECAST_HEIGHT + 22.0), 30.0 * wp, colors, al * FORECAST_ALPHA * wp, tick() * CROSS_TURN))
			continue
		if age < 0 or live <= 0.0:
			continue
		var foot: Vector2 = s.foot
		var r: float = maxf(float(s.r), 18.0)
		var drop := clampf(float(age + 1) / DROP_TICKS, 0.0, 1.0)
		var a := al * live
		var k := int(s.k)
		stand(foot, func():
			_piece(form, foot, r, drop, age, a, colors, k, int(run.seed)))


func _piece(form: StringName, foot: Vector2, r: float, drop: float, age: int, a: float, colors: Array, k: int, seed: int) -> void:
	shadow(foot, r * 0.8, a)
	var w := r * WIDTH_SHARE
	match form:
		&"plain", &"cross", &"dawn", &"smite", &"judgment":
			if form == &"dawn":
				# A low sun rises behind the column's foot.
				sun(foot - Vector2(0, 18.0 * drop), r * 0.9, 12, 1.7, colors, a * 0.8, tick() * 0.03)
			if form == &"plain":
				# A bright pool of light at the pillar's foot, and a full-width column.
				light_pool(foot, r * PLAIN_POOL, colors[0], a * 0.9)
				wash(foot - Vector2(0, 8.0), r * PLAIN_POOL * 0.6, Color(colors[1], 0.3 * a))
			column(foot, COLUMN_HEIGHT, w * (PLAIN_WIDTH if form == &"plain" else 1.0), colors, a, drop)
			if form == &"cross":
				cross(foot - Vector2(0, COLUMN_HEIGHT + 22.0 * drop), 40.0 * drop, colors, a, tick() * CROSS_TURN)
			elif form == &"smite":
				for n in FIRE_TONGUES:
					var d := float(n) / (FIRE_TONGUES - 1) - 0.5
					tongue(foot + Vector2(d * w * 1.3, -2.0), 40.0 * drop, 20.0, colors, a, n)
			elif form == &"judgment":
				for n in HALOS:
					var rise := fmod(float(age) * 0.04 + float(n) / HALOS, 1.0)
					halo(foot - Vector2(0, 14.0 + rise * COLUMN_HEIGHT * 0.8), w * (1.4 - 0.4 * rise), colors, a * sin(rise * PI), 0.3, 3.0)
		&"bell":
			var fall := ease_in(clampf(float(age + 1) / 4.0, 0.0, 1.0))
			var y := lerpf(BELL_FALL, 0.0, fall)
			bell(foot - Vector2(0, BELL_HEIGHT + y), BELL_HEIGHT, colors, a, 0.25 * sin(float(age) * 0.7) * fall, foot)
			if age >= 3:
				floor_wave(foot, r * (1.0 + 0.04 * age), 6.0, 6.0, Color(colors[1], 1.0), a * 0.8)
		&"page":
			column(foot, COLUMN_HEIGHT * 0.8, w * 0.7, colors, a * 0.7, drop)
			var open := ease_out(float(age + 1) / 8.0)
			book(foot - Vector2(0, PAGE_SIZE * 0.6), PAGE_SIZE * 1.6, colors, a, open)
			sun(foot - Vector2(0, PAGE_SIZE * 1.3), PAGE_SIZE * 0.2, 8, 1.8, colors, a, tick() * 0.05)
		&"hands":
			for n in HANDS:
				var ang := TAU * n / HANDS + PI / HANDS
				var p := ground(foot, Vector2.from_angle(ang) * r * 1.35)
				var clap := 0.5 + 0.5 * sin(float(age) * 0.5 + n)
				var pulled := lerpf(1.0, 0.0, clap) * 6.0
				palm(p - Vector2(0, 2.0 + pulled), HAND_SIZE, -PI * 0.5 + (0.3 if cos(ang) > 0 else -0.3), colors, a)
		&"lotus":
			lotus(foot, LOTUS_SIZE * drop, colors, a, ease_out(float(age + 1) / 6.0))
			if age < 8:
				var top := foot - Vector2(0, 190.0)
				var wob := Vector2(sin(tick() * 0.9) * 10.0, 0)
				var zig := [top, top + Vector2(14, 40) + wob, foot - Vector2(12, 90) - wob, foot + Vector2(8, -40), foot]
				for n in zig.size() - 1:
					solid_blade(zig[n], zig[n + 1], BOLT_WIDTH, Color(colors[1], 1.0), a)
