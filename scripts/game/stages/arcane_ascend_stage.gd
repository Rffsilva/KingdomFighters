extends ArcaneStage
## The arcane buffs and forms, the moment of casting (Archon, Living Grimoire, Archmage, Time Slip,
## Scripture): an emblem takes shape round the caster through the startup and strikes with its burst.
## Archon: two great wings of light unfold behind the body and a crown of runes rises over the head; feathers
## drift down after. Living Grimoire: a giant book rises open behind the caster, standing on the floor, and
## its pages fly out round them; they settle on the floor after. Archmage: a blast ring, then a pointed sigil
## over the head and a mantle of glyphs turning at the shoulders. Time Slip: cogs turn behind the caster, a
## clock dial races under its feet and its hands blur; speed streaks trail after. Scripture: rings of holy
## text turn round the body at three heights (back half behind it, front half in front) under a stone tablet.
## Variant keys: kind (archon, grimoire, archmage, slip, scripture).

const LOOK := &"arcane_ascend"
const AFTER_TICKS := 100
## The burst ring at the active frames: ticks and reach (times the area, or this with none).
const BURST_TICKS := 16
const BURST_REACH := 1.25
const BURST_DEFAULT := 110.0
## Archon: wing span and height, feathers on a wing, the crown's runes, its height over the head.
const WING_SPAN := 175.0
const WING_HEIGHT := 90.0
const FEATHERS := 6
const CROWN_RUNES := 7
const CROWN_RADIUS := 30.0
const CROWN_LIFT := 42.0
const CROWN_FLAT := 0.35
## Grimoire: the book's page width, its foot behind the caster, the pages flying round.
const GRIMOIRE_PAGE := 62.0
const GRIMOIRE_BACK := 26.0
const FLYING_PAGES := 8
## Archmage: the sigil's height, the mantle's glyphs and radius.
const SIGIL := 46.0
const MANTLE_GLYPHS := 10
const MANTLE_RADIUS := 80.0
## Time Slip: cogs (count, radius), the dial under the feet.
const COGS := 3
const COG := 30.0
## A cog lies tilted toward the camera by this squash and is this thick (px).
const COG_TILT := 0.6
const COG_THICK := 6.0
const DIAL := 70.0
## Scripture: rings of text (count, radius, rise between), glyphs a ring, the tablet.
const TEXT_RINGS := 3
const TEXT_RADIUS := 85.0
const TEXT_RISE := 30.0
const TEXT_GLYPHS := 12
const TABLET := 34.0
## The Super's own floor: the circle's radius, the pillar of light's height and width, the floating rings' radius and lifts.
const CIRCLE_R := 120.0
const PILLAR_H := 190.0
const PILLAR_W := 46.0
const RING_LIFTS := [70.0, 120.0, 170.0]
const RING_R := 60.0
const COLUMNS := 4
const COLUMN_H := 160.0
const COLUMN_R := 100.0
const COLUMN_W := 22.0
const GHOSTS := 5
const GHOST_H := 70.0
const TICK_R := 130.0


func after_ticks() -> int:
	return AFTER_TICKS


func _kind(run: Dictionary) -> StringName:
	return StringName(vk(run, "kind", &"archon"))


func _grow(run: Dictionary) -> float:
	return ease_out(startup_share(run))


func _caster(run: Dictionary) -> FighterState:
	return v.sim.fighters[int(run.caster)]


func draw_under(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	var g := _grow(run)
	var colors: Array = run.colors
	_burst(run, feet, al)
	match _kind(run):
		&"archon":
			light_pool(feet, WING_SPAN * 0.7 * g, colors[0], al)
			_wings(feet - Vector2(0, head_top(f) * 0.6), g, colors, al)
		&"grimoire":
			var foot := feet - Vector2(0, GRIMOIRE_BACK)
			drop_shadow(foot, GRIMOIRE_PAGE * 0.8 * g + 10.0, GRIMOIRE_PAGE * 1.4 * g, al)
			book(foot - Vector2(0, GRIMOIRE_PAGE * 0.8 * g + 10.0), GRIMOIRE_PAGE * g, g, colors, al, 5)
		&"archmage":
			seal_circle(feet, CIRCLE_R * g, colors, al, tick(), 0, 6)
			_pillar(feet, g, colors, al)
			_mantle(run, feet, al, false)
		&"slip":
			solid_ring(feet, TICK_R * g, 9.0, Color(colors[0], 1.0), al)
			floor_wave(feet, TICK_R * 0.7 * g, 12.0, 8.0, Color(colors[1], 1.0), al * 0.7)
			_ghosts(run, g, colors, al)
			dial(feet, DIAL * 1.5 * g, -tick() * 0.25, -tick() * 1.6, colors, al)
			for k in COGS:
				var foot := feet + Vector2((k - 1) * COG * 1.6, -14.0)
				var at := foot - Vector2(0, COG * (1.2 + 0.9 * (k % 2)) * g + 30.0)
				_cog(at, COG * (0.8 + 0.3 * (k % 2)) * g, tick() * 0.08 * (1.0 if k % 2 == 0 else -1.2), colors, al)
		&"scripture":
			seal_circle(feet, CIRCLE_R * 0.9 * g, colors, al, tick(), 8, 0)
			_pillar(feet, g * 0.8, colors, al)
			_text_rings(run, feet, al, false)
			_columns(feet, g, colors, al, true)


## A pillar of light standing on the circle: wide and pale at the foot, clear at the top, a bright core.
func _pillar(feet: Vector2, g: float, colors: Array, al: float) -> void:
	var h := PILLAR_H * g
	var w := PILLAR_W * g
	var lo := Color(colors[1], 0.5 * al)
	var hi := Color(colors[0], 0.03 * al)
	v.draw_polygon(PackedVector2Array([feet + Vector2(-w, 0), feet + Vector2(w, 0), feet + Vector2(w * 0.7, -h), feet + Vector2(-w * 0.7, -h)]),
		PackedColorArray([lo, lo, hi, hi]))
	v.draw_polygon(PackedVector2Array([feet + Vector2(-w * 0.35, 0), feet + Vector2(w * 0.35, 0), feet + Vector2(w * 0.25, -h), feet + Vector2(-w * 0.25, -h)]),
		PackedColorArray([Color(colors[1], 0.7 * al), Color(colors[1], 0.7 * al), hi, hi]))


## Scroll columns standing round the caster: stone posts with a glowing rune plate, the far ones behind, the near ones in front.
func _columns(feet: Vector2, g: float, colors: Array, al: float, back: bool) -> void:
	for k in COLUMNS:
		var ang := TAU * (k + 0.5) / COLUMNS
		var foot := ground(feet, Vector2.from_angle(ang) * COLUMN_R * g)
		if (foot.y < feet.y) != back:
			continue
		var h := COLUMN_H * g
		cast(foot, COLUMN_W, h, al)
		solid_post(foot, h, COLUMN_W * g, style().stone_light.lerp(colors[0], 0.3), al)
		rune_tablet(foot - Vector2(0, h * 0.55), COLUMN_W * 1.3 * g, k + 50, colors[1], al, ang)
		solid_ball(foot - Vector2(0, h), COLUMN_W * 0.7 * g, Color(colors[1], 1.0), al)


## Afterimages of the caster along the way it stepped: translucent figures fading toward the start.
func _ghosts(run: Dictionary, g: float, colors: Array, al: float) -> void:
	if not run.has("origin"):
		return
	var from := to_screen(run.origin)
	var to := to_screen(run.pos)
	for k in GHOSTS:
		var u := float(k) / GHOSTS
		var foot := from.lerp(to, u)
		var a := al * (0.25 + 0.45 * u) * g
		cast(foot, 14.0, GHOST_H, a * 0.5)
		solid_post(foot, GHOST_H, 20.0, Color(colors[0], 1.0), a)
		solid_ball(foot - Vector2(0, GHOST_H + 8.0), 11.0, Color(colors[1], 1.0), a)


func draw_over(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	match _kind(run):
		&"archmage":
			_mantle(run, feet, al, true)
			_float_rings(feet, _grow(run), run.colors, al)
			_sigil(feet - Vector2(0, head_top(f) + 14.0), _grow(run), run.colors, al)
		&"scripture":
			_text_rings(run, feet, al, true)
			_columns(feet, _grow(run), run.colors, al, false)
			_tablet(feet - Vector2(0, head_top(f) + 26.0), _grow(run), run.colors, al)
		&"archon":
			_crown(feet - Vector2(0, head_top(f) + CROWN_LIFT), _grow(run), run, al)
		&"grimoire":
			_pages(run, feet, al)


func draw_after_floor(run: Dictionary, al: float) -> void:
	var c := to_screen(run.pos)
	var colors: Array = run.colors
	var u := clampf(float(since_end(run)) / 40.0, 0.0, 1.0)
	match _kind(run):
		&"archon":
			# Feathers drift down to the floor, each over its own shadow.
			for k in 10:
				var foot := ground(c, Vector2.from_angle(TAU * noise(int(run.seed), k + 151)) * (40.0 + 90.0 * noise(k, 153)))
				var h := (1.0 - u) * (60.0 + 60.0 * noise(k, 155))
				drop_shadow(foot, h, 8.0, al)
				var p := foot - Vector2(sin(tick() * 0.1 + k) * 8.0 * (1.0 - u), h)
				var fd := Vector2.from_angle(k + tick() * 0.02 * (1.0 - u)) * 9.0
				solid_blade(p - fd, p + fd, 6.0, Color(colors[1], 1.0), al)
		&"grimoire":
			for k in FLYING_PAGES:
				var foot := ground(c, Vector2.from_angle(TAU * k / FLYING_PAGES + 0.3) * (60.0 + 30.0 * noise(k, 157)))
				var h := (1.0 - u) * 50.0
				drop_shadow(foot, h + 6.0, 10.0, al)
				page(foot - Vector2(0, h + 6.0), 18.0, k * 0.7, colors, al)
		&"slip":
			for k in 6:
				var d := screen_dir(int(run.facing))
				var p := c - d * (30.0 + 20.0 * k) + Vector2(0, -20.0 - 9.0 * k)
				band_line(p, p - d * 50.0 * (1.0 - u), Color(colors[1], al * (1.0 - u)), 2.0)
		_:
			solid_ring(c, 60.0, 3.0, Color(colors[0], 1.0), al * 0.6)


func _burst(run: Dictionary, feet: Vector2, al: float) -> void:
	var a: ActionData = run.action
	var since := int(run.at) - a.startup
	if since < 0 or since >= BURST_TICKS:
		return
	var u := float(since) / BURST_TICKS
	var r := (float(run.reach) if float(run.reach) > 0.0 else BURST_DEFAULT) * BURST_REACH * ease_out(u)
	ring(feet, r, run.colors, al * (1.0 - u), 5.0)
	if since == 0:
		light(feet, r * 2.0 + 120.0, run.colors[0])


## Spell rings floating one above the other over the caster, each a different size and turn.
func _float_rings(feet: Vector2, g: float, colors: Array, al: float) -> void:
	for l in RING_LIFTS.size():
		var r := RING_R * g * (1.0 - 0.2 * l)
		var c := feet - Vector2(0, float(RING_LIFTS[l]) * g)
		solid_loop(c, r, r * ArenaView.Y_SCALE * 0.6, 0.0, 5.0, Color(colors[l % 2], 1.0), al)
		var ang := tick() * 0.06 * (1.0 if l % 2 == 0 else -1.0) + l
		solid_ball(c + Vector2(cos(ang) * r, sin(ang) * r * ArenaView.Y_SCALE * 0.6), 5.0 * g, Color(colors[1], 1.0), al, false)


# --- Archon ---

## Two great wings behind the body from the shoulders `c`: feathered fans, inked.
func _wings(c: Vector2, g: float, colors: Array, al: float) -> void:
	for side: float in [-1.0, 1.0]:
		for k in FEATHERS:
			var u := float(k) / (FEATHERS - 1)
			var ang := lerpf(-PI * 0.42, PI * 0.08, u)
			var wing_len := WING_SPAN * g * (1.0 - 0.35 * u)
			var tip := c + Vector2(cos(ang) * side, sin(ang)) * wing_len
			var root := c + Vector2(side * 8.0, -WING_HEIGHT * 0.1 * u)
			solid_blade(root, tip, 20.0 - 5.0 * u, Color(colors[0].lerp(colors[1], 0.3 * u), 1.0), al)


## A crown of standing runes over the head, round a squashed ring.
func _crown(c: Vector2, g: float, run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	var r := CROWN_RADIUS * g
	solid_loop(c, r, r * CROWN_FLAT, 0.0, 4.0, Color(colors[0], 1.0), al, RING_PART_FAR)
	var order := range(CROWN_RUNES)
	order.sort_custom(func(x, y): return sin(TAU * x / CROWN_RUNES + tick() * 0.03) < sin(TAU * y / CROWN_RUNES + tick() * 0.03))
	for k: int in order:
		var ang := TAU * k / CROWN_RUNES + tick() * 0.03
		var p := c + Vector2(cos(ang) * r, sin(ang) * r * CROWN_FLAT)
		solid_spike(p, 16.0 * g, 7.0, Color(colors[1] if sin(ang) > 0.0 else colors[0], 1.0), al)
	solid_loop(c, r, r * CROWN_FLAT, 0.0, 4.0, Color(colors[0], 1.0), al, RING_PART_NEAR)


# --- Living Grimoire ---

func _pages(run: Dictionary, feet: Vector2, al: float) -> void:
	var g := _grow(run)
	for k in count(FLYING_PAGES):
		var ang := tick() * 0.06 + TAU * k / FLYING_PAGES
		var foot := ground(feet, Vector2.from_angle(ang) * 70.0 * g)
		if behind(foot, feet):
			continue
		drop_shadow(foot, 40.0, 10.0, al)
		page(foot - Vector2(0, 40.0 + 14.0 * sin(tick() * 0.1 + k)), 20.0 * g, ang, run.colors, al)


# --- Archmage ---

## The archmage's pointed sigil: a tall inked triangle with a brim and a star.
func _sigil(c: Vector2, g: float, colors: Array, al: float) -> void:
	if g <= 0.02:
		return
	var h := SIGIL * g
	solid_pillar(c + Vector2(0, 8.0), 6.0, h * 1.5, Color(colors[0].darkened(0.3), 1.0), al)
	solid_cone(c + Vector2(0, 2.0), h, h * 0.95, Color(colors[0], 1.0), al, h * 0.1)
	star_solid(c + Vector2(0, -h * 0.45), h * 0.2, 5, tick() * 0.05, colors, al)


## A mantle of glyphs turning at the shoulders: `front` draws those in front of the body.
func _mantle(run: Dictionary, feet: Vector2, al: float, front: bool) -> void:
	var g := _grow(run)
	var f := _caster(run)
	var mid := feet - Vector2(0, head_top(f) * 0.62)
	for k in MANTLE_GLYPHS:
		var ang := tick() * 0.05 + TAU * k / MANTLE_GLYPHS
		if (sin(ang) >= 0.0) != front:
			continue
		var p := mid + Vector2(cos(ang) * MANTLE_RADIUS * g, sin(ang) * MANTLE_RADIUS * g * 0.35)
		rune_tablet(p, 24.0 * g, k + 30, run.colors[1] if front else run.colors[0], al, ang)


# --- Time Slip ---

## A cog: an inked toothed wheel at `c`, radius r, turned `turn`.
func _cog(c: Vector2, r: float, turn: float, colors: Array, al: float) -> void:
	if r <= 1.0:
		return
	var pts := PackedVector2Array()
	var teeth := 10
	for k in teeth * 4:
		var ang := turn + TAU * k / (teeth * 4)
		var out := r if (k % 4) in [1, 2] else r * 0.78
		pts.append(c + Vector2(cos(ang) * out, sin(ang) * out * COG_TILT))
	thick(pts, Vector2(0, COG_THICK), Color(colors[0], 1.0), al, 2.5)
	solid_ball(c, r * 0.3, Color(colors[1], 1.0), al, false)


# --- Scripture ---

func _text_rings(run: Dictionary, feet: Vector2, al: float, front: bool) -> void:
	var g := _grow(run)
	var colors: Array = run.colors
	for l in TEXT_RINGS:
		var mid := feet - Vector2(0, 10.0 + TEXT_RISE * l)
		var r := TEXT_RADIUS * g * (1.0 - 0.12 * l)
		var turn := tick() * 0.05 * (1.0 if l % 2 == 0 else -1.0)
		solid_loop(mid, r, r * ArenaView.Y_SCALE * 0.5, 0.0, 3.0, Color(colors[0], 1.0), 0.8 * al, RING_PART_NEAR if front else RING_PART_FAR)
		for k in TEXT_GLYPHS:
			var ang := turn + TAU * k / TEXT_GLYPHS
			if (sin(ang) >= 0.0) != front:
				continue
			rune_tablet(mid + Vector2(cos(ang) * r, sin(ang) * r * ArenaView.Y_SCALE * 0.5), 20.0 * g, k + l * 13,
				colors[1] if front else colors[0], al, ang)


## A stone tablet over the head: rounded top, lines of text.
func _tablet(c: Vector2, g: float, colors: Array, al: float) -> void:
	if g <= 0.02:
		return
	var w := TABLET * g
	solid_box(c + Vector2(0, w * 0.2), w, w * 0.35, w * 1.2, style().stone_light.lerp(colors[0], 0.2), al, tick() * 0.02)
	for n in 3:
		v.draw_line(c + Vector2(-w * 0.32, -w * (0.55 - 0.22 * n)), c + Vector2(w * 0.32, -w * (0.55 - 0.22 * n)), Color(colors[0], al), 2.0)
