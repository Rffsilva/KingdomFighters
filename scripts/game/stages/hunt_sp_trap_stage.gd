extends HuntStage
## Marks the hunter leaves on the ground (Caltrop Ring, Hunting Ground, Venom Trap, Wire Trap, Poison Cloud,
## Hoarfrost Sigil, Arrow Rain, Kunai Rain): a piece is drawn on every live projectile's floor point, as long as
## the zone lives (a caltrop of four spikes, a toothed trap with poison bubbles, a post with wire, a cloud of
## puffs, a frost sigil lying flat, arrows or kunai falling onto their point with a growing shadow). Spaces: the
## sigil and the trap's jaws flat on the floor; caltrops, posts and stuck arrows standing with a foot; the cloud
## and falling things in the air over a floor point with a shadow.

const LOOK := &"hunt_sp_trap"
const AFTER_TICKS := 100
## The zone the view keeps where the sim spawns none (its planted projectile is gone at once): ticks it stays, ticks it fades,
## and how far ahead of the caster it lies with no prey.
const ZONE_LIFE := 96
const ZONE_FADE := 24
const ZONE_AHEAD := 150.0
const MAX_PIECES := 14
const WISPS := 4
const CRYSTALS := 7
const CRYSTAL_H := 74.0
const WIRE_W := 5.0
const CALTROP_RING := 7
const CALTROP_REACH := 70.0
const WIRE_RADIUS := 46.0
const LAND_TICKS := 14
const CALTROP := 40.0
const JAW_RADIUS := 42.0
const TEETH := 6
const BUBBLES := 6
const POST_HEIGHT := 52.0
const CLOUD_PUFFS := 7
const CLOUD_RADIUS := 50.0
const SIGIL_RADIUS := 88.0
const FALL_HEIGHT := 150.0
const FALL_TICKS := 16
const FALL_LENGTH := 150.0
const RING_W := 5.0
const TOOTH_H := 30.0
const TOOTH_W := 12.0
const PLATE_H := 3.0
const CALTROP_LEAN := 0.5
const POST_W := 9.0
## Rain: how many arrows fall into a zone, how wide it is, the ticks between arrows, how long the zone and its stuck
## arrows stay in the view (the sim's volley is gone in 20 ticks), the stuck arrows' length.
const RAIN_ARROWS := 10
const RAIN_RADIUS := 92.0
const RAIN_STAGGER := 2
const RAIN_LIFE := 110
const RAIN_STUCK := 84.0


func after_ticks() -> int:
	return AFTER_TICKS


## The rain zones the view keeps: {at (screen), born (tick)} for every sim volley seen, so the arrows stay after it.
## The zone's pieces: [{at (screen floor point), age (ticks)}], the sim's live projectiles or, with none, the one the
## view keeps at the prey's feet (or ahead of the caster) from the first hit or the active frames on.
func _pieces(run: Dictionary) -> Array:
	var out := []
	for p in shots(run):
		out.append({"at": to_screen((p as ProjectileState).pos), "age": age_of(p as ProjectileState)})
	if not out.is_empty():
		return out
	if not run.has("zone"):
		if int(run.hit_tick) >= 0:
			run["zone"] = {"at": to_screen(run.hit_pos), "born": int(run.hit_tick)}
		elif not ended(run) and since_active(run) >= 0:
			run["zone"] = {"at": hit_center(run), "born": v.sim.tick}
	if run.has("zone"):
		var z: Dictionary = run["zone"]
		var age: int = v.sim.tick - int(z.born)
		if age >= 0 and age <= ZONE_LIFE:
			out.append({"at": z.at, "age": age, "fade": clampf(float(ZONE_LIFE - age) / ZONE_FADE, 0.0, 1.0)})
	return out


func _zones(run: Dictionary) -> Array:
	if not run.has("zones"):
		run["zones"] = {}
	var zs: Dictionary = run["zones"]
	for p in _pieces(run):
		var born: int = v.sim.tick - int(p.age)
		if not zs.has(born):
			zs[born] = {"at": p.at, "born": born}
	return zs.values()


## A zone piece's radius: the hit's own where there is one (the picture is as big as what it hits), else `base`.
func _zr(run: Dictionary, base: float) -> float:
	return hit_radius(run, base)


func _rain_floor(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	for z in _zones(run):
		var age: int = v.sim.tick - int(z.born)
		if age > RAIN_LIFE:
			continue
		var fade := clampf(1.0 - float(age - RAIN_LIFE + 30) / 30.0, 0.0, 1.0)
		var at: Vector2 = z.at
		light_pool(at, _zr(run, RAIN_RADIUS) * 1.3, Color(colors[0], 1.0), 0.8 * al * fade)
		solid_ring(at, _zr(run, RAIN_RADIUS), RING_W * 1.4, Color(colors[1], 1.0), 0.95 * al * fade)
		solid_ring(at, _zr(run, RAIN_RADIUS) * 0.6, RING_W, Color(colors[0], 1.0), 0.8 * al * fade)


func _rain_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var kunai: bool = variant(run).get("missile", &"arrow") == &"kunai"
	var order := []
	for z in _zones(run):
		var age: int = v.sim.tick - int(z.born)
		if age > RAIN_LIFE:
			continue
		var fade := clampf(1.0 - float(age - RAIN_LIFE + 30) / 30.0, 0.0, 1.0)
		for j in count(RAIN_ARROWS):
			var land: Vector2 = (z.at as Vector2) + ground(Vector2.ZERO, Vector2.from_angle(TAU * noise(j, int(run.seed)) + j) * _zr(run, RAIN_RADIUS) * (0.2 + 0.8 * sqrt(noise(j, int(run.seed) + 9))))
			order.append([land, age - j * RAIN_STAGGER, fade, j])
	order.sort_custom(func(a, b) -> bool: return a[0].y < b[0].y)
	for o in order:
		var land: Vector2 = o[0]
		var a: int = o[1]
		var fade: float = o[2]
		if a < 0:
			continue
		var u := clampf(float(a) / FALL_TICKS, 0.0, 1.0)
		if u < 1.0:
			var h := FALL_HEIGHT * 1.6 * (1.0 - u * u)
			var head := land - Vector2(0, h)
			drop_shadow(land, h, 24.0, al * u)
			bold_trail(head, Vector2(0, -1), FALL_LENGTH * 1.2, 16.0, colors, al * 0.8)
			if kunai:
				knife(head + Vector2(0, FALL_LENGTH * 0.6), Vector2(0, 1), FALL_LENGTH * 0.8, colors, al, true)
			else:
				arrow(head + Vector2(0, FALL_LENGTH), Vector2(0, 1), FALL_LENGTH, colors, al, 8.0)
		else:
			if a - FALL_TICKS < LAND_TICKS:
				impact(land - Vector2(0, 10.0), land, 30.0, colors, al, float(a - FALL_TICKS) / LAND_TICKS, int(o[3]))
			stuck(land, 0.2 * (noise(int(o[3]), 1) - 0.5), RAIN_STUCK, colors, al * fade, &"needle" if kunai else &"arrow")


func draw_under(run: Dictionary, _f: FighterState, _feet: Vector2, al: float) -> void:
	_floor(run, al)


## The floor marks go on after the cast is over, for as long as the zone's projectiles live.
func draw_after_floor(run: Dictionary, al: float) -> void:
	_floor(run, al)


func _floor(run: Dictionary, al_in: float) -> void:
	var colors: Array = run.colors
	var kind_of := kind(run)
	if kind_of == &"fall":
		_rain_floor(run, al_in)
		return
	var n := 0
	for p in _pieces(run):
		if n >= count(MAX_PIECES):
			break
		var at: Vector2 = p.at
		var al: float = al_in * float(p.get("fade", 1.0))
		n += 1
		match kind_of:
			&"sigil":
				var spin := int(p.age) * 0.03
				var sig := _zr(run, SIGIL_RADIUS)
				floor_plate(at, sig * 1.12, sig * 1.12 * ArenaView.Y_SCALE, PLATE_H, Color(colors[1], 1.0).lerp(style().ink, 0.25), 0.9 * al)
				floor_zone(at, sig * 1.15, colors, al)
				snowflake(at, sig, spin, colors, al, ArenaView.Y_SCALE, 6.0)
				for ci in CRYSTALS:
					var ca := TAU * ci / CRYSTALS + 0.4
					var foot := ground(at, Vector2.from_angle(ca) * sig * 0.85)
					var rise := clampf(float(int(p.age)) / 20.0, 0.1, 1.0)
					cast(foot, 6.0, CRYSTAL_H * rise, al)
					solid_spike(foot, CRYSTAL_H * rise * (0.7 + 0.5 * noise(ci, 8)), 22.0, Color(colors[1], al), 1.0, 0.0)
			&"jaws":
				var jaw := _zr(run, JAW_RADIUS)
				floor_pit(at, jaw, jaw * ArenaView.Y_SCALE, 4.0, Color(colors[1], 1.0), al)
				solid_ring(at, jaw, RING_W, Color(colors[1], 1.0), 0.8 * al)
				var order := []
				for t in TEETH:
					order.append(TAU * t / TEETH)
				order.sort_custom(func(x: float, y: float) -> bool: return sin(x) < sin(y))
				for ang in order:
					var base := ground(at, Vector2.from_angle(ang) * jaw)
					solid_spike(base, TOOTH_H, TOOTH_W, Color(style().arrowhead, al), 1.0, -cos(ang) * 0.35 * TOOTH_H)
					cast(base, TOOTH_W * 0.4, TOOTH_H, al)
			&"fall":
				solid_ring(at, _zr(run, 44.0), RING_W, Color(colors[1], 1.0), 0.9 * al)
				light_pool(at, _zr(run, 40.0), Color(colors[0], 1.0), 0.8 * al)
			&"cloud":
				light_pool(at, _zr(run, CLOUD_RADIUS) * 1.5, Color(colors[0], 1.0), 0.9 * al)
			&"caltrops":
				floor_zone(at, _zr(run, CALTROP_REACH * 1.2), colors, al * clampf(float(int(p.age)) / 8.0 + 0.3, 0.0, 1.0))


func draw_air(run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var kind_of := kind(run)
	if kind_of == &"fall":
		_rain_air(run, al)
		return
	var n := 0
	var posts := []
	var al_in := al
	for p in _pieces(run):
		if n >= count(MAX_PIECES):
			break
		n += 1
		var at: Vector2 = p.at
		var age: int = p.age
		al = al_in * float(p.get("fade", 1.0))
		match kind_of:
			&"caltrops":
				var ring_pts := []
				for k in CALTROP_RING:
					ring_pts.append(ground(at, Vector2.from_angle(TAU * k / CALTROP_RING + 0.3) * _zr(run, CALTROP_REACH)) if k > 0 else at)
				ring_pts.sort_custom(func(x: Vector2, y: Vector2) -> bool: return x.y < y.y)
				for cp: Vector2 in ring_pts:
					cast(cp, CALTROP * 0.5, CALTROP, al)
					for k in 3:
						solid_spike(cp, CALTROP, 14.0, Color(lit_tone(style().arrowhead), al), 1.0, (k - 1) * CALTROP_LEAN * CALTROP)
					solid_ball(cp - Vector2(0, CALTROP * 0.9), 8.0, Color(colors[0], al), 1.0, false)
			&"jaws":
				cloud(at - Vector2(0, 18.0), at, _zr(run, JAW_RADIUS) * 0.9, Color(colors[0], 1.0), 0.7 * al, n, 5)
				for b in BUBBLES:
					var u := fposmod(float(age) * 0.02 + float(b) / BUBBLES, 1.0)
					var c := at + Vector2((noise(b, 1) - 0.5) * 50.0, -10.0 - 56.0 * u)
					solid_ball(c, 7.0 * (1.0 - u * 0.4), Color(colors[0], al * (1.0 - u)))
			&"wire":
				for k in 4:
					var pa := ground(at, Vector2.from_angle(TAU * k / 4.0 + 0.4) * _zr(run, WIRE_RADIUS))
					cast(pa, POST_W * 0.6, POST_HEIGHT, al)
					posts.append(pa)
					solid_post(pa, POST_HEIGHT, POST_W, Color(style().wood_light, al))
					solid_ball(pa - Vector2(0, POST_HEIGHT), 6.0, Color(colors[0], al), 1.0, false)
			&"cloud":
				cloud(at - Vector2(0, 22.0), at, _zr(run, CLOUD_RADIUS), Color(colors[0], 1.0), 0.66 * al, n * 3, CLOUD_PUFFS)
				for w in WISPS:
					var wu := fposmod(float(age) * 0.015 + float(w) / WISPS, 1.0)
					solid_ball(at + Vector2((noise(w, n) - 0.5) * _zr(run, CLOUD_RADIUS) * 1.2, -40.0 - 50.0 * wu), 9.0 * (1.0 - wu * 0.5), Color(colors[1], al * (1.0 - wu)), 1.0, false)
			&"fall":
				var u := clampf(float(age) / FALL_TICKS, 0.0, 1.0)
				if u < 1.0:
					var head := at - Vector2(0, FALL_HEIGHT * (1.0 - u * u))
					drop_shadow(at, FALL_HEIGHT * (1.0 - u * u), 26.0, al * u)
					var down := Vector2(0, 1)
					if variant(run).get("missile", &"arrow") == &"kunai":
						knife(head + down * FALL_LENGTH * 0.6, down, FALL_LENGTH * 0.7, colors, al, true)
						bold_trail(head, -down, FALL_LENGTH * 1.4, 12.0, colors, al * 0.7)
					else:
						bold_trail(head, -down, FALL_LENGTH * 1.3, 14.0, colors, al * 0.7)
						arrow(head + down * FALL_LENGTH, down, FALL_LENGTH, colors, al, 8.0)
				else:
					if age - FALL_TICKS < LAND_TICKS:
						impact(at - Vector2(0, 12.0), at, 34.0, colors, al, float(age - FALL_TICKS) / LAND_TICKS, n)
					stuck(at, 0.15 * (noise(n, 1) - 0.5), 70.0, colors, al * clampf(1.0 - float(age - FALL_TICKS) / 120.0, 0.0, 1.0))
	if kind_of == &"wire" and posts.size() > 1:
		for k in posts.size():
			var a: Vector2 = posts[k] - Vector2(0, POST_HEIGHT * 0.9)
			var b: Vector2 = posts[(k + 1) % posts.size()] - Vector2(0, POST_HEIGHT * 0.9)
			band_line(a, b, Color(colors[0], 0.95 * al), WIRE_W, 3.0, 0.7)
			v.draw_line(a, b, Color(lit_tone(Color(colors[0], 1.0)), al), 1.5)
