extends ArcaneStage
## The arcane steps (Blink, Blink Nova, Flame Stride, Thorn Carpet, Umbral Step, Margin Notes): the Skill moves
## the caster, so the picture is the path from where it began to where it is. Blink opens an upright doorway
## ring (a foot, a shadow) where it left and another where it came out, a streak between; Blink Nova adds a
## floor nova at the landing. Flame Stride lays a carpet of standing flames along the path; Thorn Carpet
## stands thorns along it; Umbral Step sinks into a dark pool and rises from another, the body fading between;
## Margin Notes scribbles a line of glyphs on the floor along the walk. The carpets fade in the after.
## Variant keys: kind (blink, nova, flame, thorn, umbral, notes), pieces (along the path).

const LOOK := &"arcane_sp_step"
const AFTER_TICKS := 70
## The path ends this far inside the hit's far end.
const END_PULL := 40.0
const DOOR_W := 30.0
const DOOR_H := 72.0
const PIECES_DEFAULT := 9
const PIECE_SIZE := 15.0
const NOTE_SIZE := 30.0
const THORN_BOOST := 1.3
const CARPET_GLOW := 0.06
const POOL_R := 40.0
const STREAK_WIDTH := 5.0
const NOVA_TICKS := 14
const NOVA_R := 64.0
const GLYPH_SIZE := 24.0
const BODY_MIN := 0.2
const DRAW_CAP_SP := 70
const DOOR_SQUASH := 2.0
const POOL_DEPTH := 6.0


func after_ticks() -> int:
	return AFTER_TICKS


func draw_cap() -> int:
	return DRAW_CAP_SP


func _kind(run: Dictionary) -> StringName:
	return StringName(vk(run, "kind", &"blink"))


func ghost(_f: FighterState, colors: Array) -> Dictionary:
	return {"color": Color(style().ink.lerp(colors[0], 0.5), 0.5 * yield_share()), "every": 2, "most": 4, "life": 10}


func body_alpha(run: Dictionary, _f: FighterState) -> float:
	if _kind(run) != &"umbral" or ended(run):
		return 1.0
	var a: ActionData = run.action
	var u := clampf(float(int(run.at) - a.startup) / maxf(a.active, 1.0), 0.0, 1.0)
	return lerpf(1.0, BODY_MIN, sin(u * PI))


func _fade(run: Dictionary) -> float:
	return 1.0 if not ended(run) else clampf(1.0 - float(since_end(run)) / AFTER_TICKS, 0.0, 1.0)


func _path(run: Dictionary) -> Array:
	# Where the caster came out is pulled into the hit: a picture never lands past where the step reaches.
	return [to_screen(run.origin), _pulled(run, hit_spot_world(run, run.pos))]


## The path's far end pulled in so the picture there (a pool, a door) ends about where the hit does, not a whole piece past it.
func _pulled(run: Dictionary, world: Vector2i) -> Vector2:
	if int(hit(run).kind) == HitShape.Kind.NONE:
		return to_screen(world)
	var at := Vector2(world - run.origin) / CombatSim.UNITS_PER_PX
	var dir := hit_dir(run)
	var over := at.dot(dir) - (hit_far(run) - END_PULL)
	if over > 0.0:
		at -= dir * over
	return to_screen(run.origin + Vector2i(at * CombatSim.UNITS_PER_PX))


func draw_floor(run: Dictionary, al: float) -> void:
	var ends := _path(run)
	var from: Vector2 = ends[0]
	var to: Vector2 = ends[1]
	var fade := _fade(run) * al
	match _kind(run):
		&"umbral":
			for e in [from, to]:
				floor_pit(e, POOL_R, POOL_R * ArenaView.Y_SCALE, POOL_DEPTH, style().ink.lerp(run.colors[0], 0.2), fade)
				solid_ring(e, POOL_R, 3.0, Color(run.colors[0], 1.0), fade)
		&"notes":
			var n := count(int(vk(run, "pieces", PIECES_DEFAULT)))
			for k in n:
				var at := from.lerp(to, float(k + 1) / (n + 1))
				floor_glyph(at, GLYPH_SIZE, int(run.seed) + k, Color(run.colors[0], fade), fade)
			band_line(from, to, Color(run.colors[1], 0.5 * fade), 2.0, 1.0, 0.4)
		&"nova":
			if _landing(run):
				var u := clampf(float(at_now(run)) / NOVA_TICKS, 0.0, 1.0)
				floor_wave(to, hit_radius(run, NOVA_R) * (0.3 + 0.7 * ease_out(u)), 15.0, 10.0, Color(run.colors[0], 1.0), fade * (1.0 - 0.5 * u))
				floor_arc(to, hit_radius(run, NOVA_R) * 0.5, 0.0, TAU, Color(run.colors[1], fade * (1.0 - u)), 2.0, 2.0)


## The nova's follow-up is running (the landing).
func _landing(run: Dictionary) -> bool:
	return (run.action as ActionData).area_radius > 0


func standing(run: Dictionary, al: float) -> void:
	var ends := _path(run)
	var from: Vector2 = ends[0]
	var to: Vector2 = ends[1]
	var fade := _fade(run) * al
	var kind := _kind(run)
	if kind == &"blink" or kind == &"nova":
		for e in [from, to]:
			var foot: Vector2 = e
			stand(foot, func(): _door(foot, run, fade))
		return
	if kind == &"notes":
		var m := count(int(vk(run, "pieces", PIECES_DEFAULT)))
		for k in m:
			var foot2 := from.lerp(to, float(k + 1) / (m + 1))
			var kk := k
			var grow2 := clampf(float(tick() - int(run.start) - k * 2) / 8.0, 0.0, 1.0)
			stand(foot2, func():
				contact_shadow(foot2, NOTE_SIZE * 0.6, fade)
				facet(foot2 - Vector2(0, NOTE_SIZE), NOTE_SIZE * 1.6, Color(run.colors[0], 0.25 * fade * grow2))
				rune_tablet(foot2 - Vector2(0, NOTE_SIZE * (0.9 + 0.2 * sin(tick() * 0.15 + kk))), NOTE_SIZE * grow2, int(run.seed) + kk, Color(run.colors[1], 1.0), fade, 0.5 * sin(tick() * 0.05 + kk)))
		return
	if kind != &"flame" and kind != &"thorn":
		return
	var n := count(int(vk(run, "pieces", PIECES_DEFAULT)))
	for k in n:
		var foot := from.lerp(to, float(k + 1) / (n + 1))
		stand(foot, func(): _piece(kind, foot, k, run, fade))


func _door(foot: Vector2, run: Dictionary, al: float) -> void:
	upright_ring(foot, screen_dir(int(run.facing)), DOOR_H, DOOR_W / DOOR_H * DOOR_SQUASH, 5.0, Color(run.colors[0], 1.0),
		Color(run.colors[1], 0.5), al)


func _piece(kind: StringName, foot: Vector2, k: int, run: Dictionary, al: float) -> void:
	contact_shadow(foot, PIECE_SIZE, al)
	var t := tick() - int(run.start)
	var grow := clampf(float(t - k * 2) / 8.0, 0.0, 1.0)
	if kind == &"thorn":
		facet(foot, PIECE_SIZE * 3.0, Color(run.colors[0], CARPET_GLOW * al))
	if kind == &"flame":
		sp_motif(&"mote", foot - Vector2(0, PIECE_SIZE * 1.5 * grow), PIECE_SIZE * grow, Vector2.UP, run.colors, al, t + k * 5, k)
	else:
		sp_motif(&"thorn", foot, PIECE_SIZE * THORN_BOOST * grow, Vector2.UP, run.colors, al, t, k)


func draw_air(run: Dictionary, al: float) -> void:
	var kind := _kind(run)
	if kind == &"blink" or kind == &"nova" or kind == &"umbral":
		var ends := _path(run)
		var from: Vector2 = ends[0] - Vector2(0, SP_CHEST)
		var to: Vector2 = ends[1] - Vector2(0, SP_CHEST)
		var fade := _fade(run) * clampf(1.0 - float(since_end(run)) / 12.0, 0.0, 1.0) * al
		light_tube(from, to, STREAK_WIDTH * 1.4, Color(run.colors[0], 1.0), Color(run.colors[1], 1.0), 0.8 * fade, SP_CHEST)
