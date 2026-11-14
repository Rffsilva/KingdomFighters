extends ArcaneStage
## The arcane bursts around the caster (Arcane Nova, Repulse, Black Frost, Chapter and Verse, and its wisp):
## the true reach lies on the floor as a ring, and one bold shape goes out of the caster through the active
## frames. Arcane Nova: an eight pointed star of rays flares out to the ring. Repulse: chevrons march outward
## and a second ring chases the first. Black Frost: ice spikes stand up round the ring, dark frost between.
## Chapter and Verse: pages fly out of an opening book and settle on the ring. The shapes fade in under half
## a second. The wisp that Chapter and Verse sends out keeps its own look.
## Variant keys: kind (nova, repulse, frost, pages), pieces.

const LOOK := &"arcane_sp_burst"
const AFTER_TICKS := 44
const BURST_TICKS := 28.0
const RAYS := 8
const CHEVRONS := 10
const SPIKES := 8
const PAGES := 7
const REACH_DEFAULT := 64.0
const RING_W := 12.0
const RAY_W := 8.0
const WAVE_W := 14.0
const WAVE_H := 9.0
const ICICLE := 18.0
const BOOK_SIZE := 32.0
const PAGE_SIZE := 26.0
const SPARKS := 12
const SPARK_W := 16.0
const FLASH_U := 0.35
const FLASH_R := 60.0
const SHELL_H := 0.55
const DRAW_CAP_SP := 70


func after_ticks() -> int:
	return AFTER_TICKS


func draw_cap() -> int:
	return DRAW_CAP_SP


func keep_projectiles() -> bool:
	return true


func _kind(run: Dictionary) -> StringName:
	return StringName(vk(run, "kind", &"nova"))


func _reach(run: Dictionary) -> float:
	return float(run.reach) if float(run.reach) > 0.0 else REACH_DEFAULT


## 0..1 through the burst (from the start of the area's action), or -1 before it.
func _u(run: Dictionary) -> float:
	var a: ActionData = run.action
	if a.area_radius <= 0:
		return -1.0
	var t := float(at_now(run) - a.startup)
	return clampf(t / BURST_TICKS, 0.0, 1.0) if t >= 0.0 else -1.0


func draw_under(run: Dictionary, _f: FighterState, feet: Vector2, al: float) -> void:
	sp_flourish(run, feet, al)
	var u := _u(run)
	if u < 0.0:
		return
	_floor(run, feet, u, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var u := _u(run)
	if u >= 0.0:
		_floor(run, to_screen(run.pos), u, al)


func _floor(run: Dictionary, feet: Vector2, u: float, al: float) -> void:
	var r := _reach(run)
	var e := ease_out(u)
	var fade := al * (1.0 - u * u * u * u)
	var colors: Array = run.colors
	solid_ring(feet, r, RING_W, Color(colors[0], 1.0), fade)
	solid_ring(feet, r * 0.82, RING_W * 0.6, Color(colors[1], 1.0), fade * 0.8)
	match _kind(run):
		&"nova":
			for k in RAYS:
				var d := Vector2.from_angle(TAU * k / RAYS + 0.2)
				var long := r * (1.0 if k % 2 == 0 else 0.62)
				band_line(ground(feet, d * r * 0.15 * e), ground(feet, d * long * e), Color(colors[1], fade), RAY_W if k % 2 == 0 else RAY_W * 0.6, 2.0, 0.5)
			floor_wave(feet, r * 0.6 * e, WAVE_W, WAVE_H, Color(colors[1], 1.0), fade)
		&"repulse":
			floor_wave(feet, r * e * 0.7, WAVE_W * 1.6, WAVE_H * 1.4, Color(colors[1], 1.0), fade)
			for k in count(CHEVRONS):
				var d2 := Vector2.from_angle(TAU * k / CHEVRONS)
				var rr := r * (0.3 + 0.6 * e)
				var tip := ground(feet, d2 * (rr + 10.0))
				band_line(ground(feet, d2.rotated(0.14) * rr), tip, Color(colors[1], fade), RAY_W, 2.0, 0.5)
				band_line(ground(feet, d2.rotated(-0.14) * rr), tip, Color(colors[1], fade), RAY_W, 2.0, 0.5)
		&"frost":
			wash(feet, r * e, Color(colors[0], 0.4 * fade))
			floor_wave(feet, r * 0.5 * e, WAVE_W, WAVE_H, Color(colors[1], 1.0), fade)
		&"pages":
			solid_ring(feet, r * 0.55 * e, RING_W * 0.8, Color(colors[1], 1.0), 0.9 * fade)
			wash(feet, r * 0.7 * e, Color(colors[0], 0.3 * fade))


func standing(run: Dictionary, al: float) -> void:
	var u := _u(run)
	if u < 0.0 or _kind(run) != &"frost":
		return
	var feet := to_screen(run.pos)
	var r := _reach(run)
	for k in count(SPIKES):
		var foot := ground(feet, Vector2.from_angle(TAU * (k + 0.5) / SPIKES) * r * 0.9)
		var a := al * (1.0 - u * u)
		var grow := ease_out(u * 3.0)
		stand(foot, func(): _spike(run, foot, k, grow, a))


func _spike(run: Dictionary, foot: Vector2, k: int, grow: float, a: float) -> void:
	sp_motif(&"icicle", foot, ICICLE * grow * (0.8 + 0.4 * noise(k, 3)), Vector2.UP, run.colors, a, 0, k)


## The wave in the air: an expanding see-through dome at the reach with sparks flying out of it, lit, with a floor glow.
func _wave(run: Dictionary, al: float) -> void:
	var u := _u(run)
	if u < 0.0:
		return
	var feet := to_screen(run.pos)
	var r := _reach(run)
	var e := ease_out(u)
	var fade := al * (1.0 - u * u)
	var colors: Array = run.colors
	light_pool(feet, r * 1.1 * e, colors[0], fade)
	if u < FLASH_U:
		var fl := 1.0 - u / FLASH_U
		var core := feet - Vector2(0, SP_CHEST)
		wash(core, FLASH_R * 2.0, Color(colors[0], 0.45 * fl * al))
		solid_ball(core, FLASH_R * (0.4 + 0.6 * fl), Color(colors[1], 1.0).lerp(style().bone, 0.4), al * fl, false)
	solid_shell(feet - Vector2(0, 4.0), r * e, r * e * SHELL_H, Color(colors[0], 1.0), fade, true)
	for k in count(SPARKS):
		var d := Vector2.from_angle(TAU * k / SPARKS + noise(k, 5) * 0.3)
		var from := ground(feet, d * r * e * 0.7) - Vector2(0, SP_CHEST * 0.5 * (1.0 - u))
		var to := ground(feet, d * r * e * (1.05 + 0.2 * noise(k, 7))) - Vector2(0, SP_CHEST * 0.4 * (1.0 - u) + 6.0)
		solid_blade(from, to, SPARK_W * (1.0 - u * 0.5), Color(colors[k % 2], 1.0), fade)


func draw_air(run: Dictionary, al: float) -> void:
	if _kind(run) != &"pages":
		_wave(run, al)
		return
	var feet := to_screen(run.pos)
	var chest := feet - Vector2(0, SP_CHEST)
	var a: ActionData = run.action
	var t := float(at_now(run))
	if a.area_radius <= 0 or t < float(a.startup) * 0.0:
		# The book opens in the startup.
		var open := startup_share(run)
		drop_shadow(feet, SP_CHEST, 40.0 * open, al)
		book(chest, BOOK_SIZE, open, run.colors, al * (0.4 + 0.6 * open), 3)
		return
	var u := _u(run)
	if u < 0.0 or u >= 1.0:
		return
	var r := _reach(run)
	for k in count(PAGES):
		var d := Vector2.from_angle(TAU * k / PAGES + 0.3)
		var land := ground(feet, d * r * 0.9)
		var at := chest.lerp(land, ease_out(u)) - Vector2(0, sin(u * PI) * 20.0)
		drop_shadow(ground(feet, d * r * 0.9 * ease_out(u)), feet.y - at.y + sin(u * PI) * 0.0, PAGE_SIZE, al * (1.0 - u * u))
		page(at, PAGE_SIZE, u * 6.0 + k, run.colors, al * (1.0 - u * u))
