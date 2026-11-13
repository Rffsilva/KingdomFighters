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
## Grimoire: the book's page width, its foot behind the caster, the pages flying round.
const GRIMOIRE_PAGE := 62.0
const GRIMOIRE_BACK := 26.0
const FLYING_PAGES := 8
## Archmage: the sigil's height, the mantle's glyphs and radius.
const SIGIL := 46.0
const MANTLE_GLYPHS := 10
const MANTLE_RADIUS := 44.0
## Time Slip: cogs (count, radius), the dial under the feet.
const COGS := 3
const COG := 30.0
const DIAL := 70.0
## Scripture: rings of text (count, radius, rise between), glyphs a ring, the tablet.
const TEXT_RINGS := 3
const TEXT_RADIUS := 52.0
const TEXT_RISE := 30.0
const TEXT_GLYPHS := 12
const TABLET := 34.0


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
			shadow(foot, GRIMOIRE_PAGE * 1.4 * g, al)
			book(foot - Vector2(0, GRIMOIRE_PAGE * 0.8 * g + 10.0), GRIMOIRE_PAGE * g, g, colors, al, 5)
		&"archmage":
			_mantle(run, feet, al, false)
		&"slip":
			dial(feet, DIAL * g, -tick() * 0.25, -tick() * 1.6, colors, al)
			for k in COGS:
				var foot := feet + Vector2((k - 1) * COG * 1.6, -14.0)
				var at := foot - Vector2(0, COG * (1.2 + 0.9 * (k % 2)) * g + 30.0)
				_cog(at, COG * (0.8 + 0.3 * (k % 2)) * g, tick() * 0.08 * (1.0 if k % 2 == 0 else -1.2), colors, al)
		&"scripture":
			_text_rings(run, feet, al, false)


func draw_over(run: Dictionary, f: FighterState, feet: Vector2, al: float) -> void:
	match _kind(run):
		&"archmage":
			_mantle(run, feet, al, true)
			_sigil(feet - Vector2(0, head_top(f) + 14.0), _grow(run), run.colors, al)
		&"scripture":
			_text_rings(run, feet, al, true)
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
				shadow(foot, 6.0, al)
				var p := foot - Vector2(sin(tick() * 0.1 + k) * 8.0 * (1.0 - u), h)
				v.draw_colored_polygon(lune(p, 9.0, Vector2.from_angle(k + tick() * 0.02 * (1.0 - u)), 0.3), Color(colors[1], al))
		&"grimoire":
			for k in FLYING_PAGES:
				var foot := ground(c, Vector2.from_angle(TAU * k / FLYING_PAGES + 0.3) * (60.0 + 30.0 * noise(k, 157)))
				var h := (1.0 - u) * 50.0
				shadow(foot, 8.0, al)
				page(foot - Vector2(0, h + 6.0), 18.0, k * 0.7, colors, al)
		&"slip":
			for k in 6:
				var d := screen_dir(int(run.facing))
				var p := c - d * (30.0 + 20.0 * k) + Vector2(0, -20.0 - 9.0 * k)
				band_line(p, p - d * 50.0 * (1.0 - u), Color(colors[1], al * (1.0 - u)), 2.0)
		_:
			floor_arc(c, 60.0, 0.0, TAU, Color(colors[0], al * 0.6), 2.0)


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
			var mid := root.lerp(tip, 0.5) + Vector2(0, 12.0)
			inked(PackedVector2Array([root, mid + Vector2(-side * 10.0, -20.0), tip, mid + Vector2(side * 6.0, 14.0)]),
				Color(colors[0].lerp(colors[1], 0.3 * u), al), 2.5)
			v.draw_line(root, tip, Color(colors[1], al), 1.5)


## A crown of standing runes over the head, round a squashed ring.
func _crown(c: Vector2, g: float, run: Dictionary, al: float) -> void:
	var colors: Array = run.colors
	v.draw_set_transform(c, 0.0, Vector2(1.0, 0.35))
	v._arc(Vector2.ZERO, CROWN_RADIUS * g, 0.0, TAU, 20, Color(style().ink, 0.7 * al), 6.0)
	v._arc(Vector2.ZERO, CROWN_RADIUS * g, 0.0, TAU, 20, Color(colors[0], al), 3.0)
	v.draw_set_transform(Vector2.ZERO)
	for k in CROWN_RUNES:
		var ang := TAU * k / CROWN_RUNES + tick() * 0.03
		var p := c + Vector2(cos(ang) * CROWN_RADIUS * g, sin(ang) * CROWN_RADIUS * g * 0.35 - 10.0 * g)
		glyph(p, 14.0 * g, k, colors[1] if sin(ang) > 0.0 else colors[0], al)


# --- Living Grimoire ---

func _pages(run: Dictionary, feet: Vector2, al: float) -> void:
	var g := _grow(run)
	for k in count(FLYING_PAGES):
		var ang := tick() * 0.06 + TAU * k / FLYING_PAGES
		var foot := ground(feet, Vector2.from_angle(ang) * 70.0 * g)
		if behind(foot, feet):
			continue
		shadow(foot, 8.0, al)
		page(foot - Vector2(0, 40.0 + 14.0 * sin(tick() * 0.1 + k)), 20.0 * g, ang, run.colors, al)


# --- Archmage ---

## The archmage's pointed sigil: a tall inked triangle with a brim and a star.
func _sigil(c: Vector2, g: float, colors: Array, al: float) -> void:
	if g <= 0.02:
		return
	var h := SIGIL * g
	inked(PackedVector2Array([c + Vector2(-h * 0.45, 0), c + Vector2(h * 0.1, -h), c + Vector2(h * 0.45, 0)]), Color(colors[0], al), 3.0)
	inked(PackedVector2Array([c + Vector2(-h * 0.75, 2), c + Vector2(h * 0.75, 2), c + Vector2(h * 0.6, 8), c + Vector2(-h * 0.6, 8)]),
		Color(colors[0].darkened(0.3), al), 2.5)
	star(c + Vector2(0, -h * 0.45), h * 0.18, 5, Color(colors[1], al), Color(style().bone, al), tick() * 0.05, 2.0)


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
		glyph(p, 14.0 * g, k + 30, run.colors[1] if front else run.colors[0], al)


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
		pts.append(c + Vector2.from_angle(ang) * out)
	inked(pts, Color(colors[0], al), 2.5)
	v.draw_circle(c, r * 0.35, Color(style().ink, 0.8 * al))
	v.draw_circle(c, r * 0.22, Color(colors[1], al))


# --- Scripture ---

func _text_rings(run: Dictionary, feet: Vector2, al: float, front: bool) -> void:
	var g := _grow(run)
	var colors: Array = run.colors
	for l in TEXT_RINGS:
		var mid := feet - Vector2(0, 10.0 + TEXT_RISE * l)
		var r := TEXT_RADIUS * g * (1.0 - 0.12 * l)
		var turn := tick() * 0.05 * (1.0 if l % 2 == 0 else -1.0)
		for part in halves(turn, turn + TAU, front):
			v.draw_set_transform(mid, 0.0, Vector2(1.0, ArenaView.Y_SCALE * 0.5))
			v._arc(Vector2.ZERO, r, part[0], part[1], 20, Color(colors[0], 0.6 * al), 3.0)
			v.draw_set_transform(Vector2.ZERO)
		for k in TEXT_GLYPHS:
			var ang := turn + TAU * k / TEXT_GLYPHS
			if (sin(ang) >= 0.0) != front:
				continue
			glyph(mid + Vector2(cos(ang) * r, sin(ang) * r * ArenaView.Y_SCALE * 0.5), 12.0 * g, k + l * 13,
				colors[1] if front else colors[0], al)


## A stone tablet over the head: rounded top, lines of text.
func _tablet(c: Vector2, g: float, colors: Array, al: float) -> void:
	if g <= 0.02:
		return
	var w := TABLET * g
	var pts := PackedVector2Array()
	for k in 9:
		pts.append(c + Vector2(-w * 0.5, -w) + Vector2(w * 0.5, 0) + Vector2.from_angle(PI + PI * k / 8.0) * w * 0.5)
	pts.append(c + Vector2(w * 0.5, 0))
	pts.append(c + Vector2(-w * 0.5, 0))
	inked(pts, Color(style().bone, al), 3.0)
	for n in 3:
		v.draw_line(c + Vector2(-w * 0.32, -w * (0.75 - 0.22 * n)), c + Vector2(w * 0.32, -w * (0.75 - 0.22 * n)), Color(colors[0], al), 2.0)
