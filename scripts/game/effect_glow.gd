class_name EffectGlow
extends Node2D

const ArenaView := preload("res://scripts/game/arena_view.gd")
## The light of the effects (art revamp, 2026-11-06, Ricardo: "Shall we tackle
## visual effects next"): drawn additively over the arena view, a soft glow
## around every spell, projectile, hit and burst, and a pool of its light on the
## floor under it, so effects light the scene instead of sitting on it as flat
## shapes. A white flash on a fighter that was just hit. View side only, it
## reads the view and the sim and changes neither. Off with Reduced effects.

## Glow strength by kind (alpha at full), and how far each reaches (times the
## thing's own radius, or px).
const PROJECTILE_CORE := 0.55
const PROJECTILE_CORE_REACH := 3.2
const PROJECTILE_POOL := 0.28
const PROJECTILE_POOL_REACH := 5.0
## A shot's glow reaches at most this many px past its own radius (a body radius and a little), so a big shot's glow stays about where it hits (hit-look audit).
const PROJECTILE_GLOW_PAD := 36.0
const PHYSICAL_SHARE := 0.25
const IMPACT_FLASH := 0.9
const IMPACT_REACH := 46.0
## How strong an impact's air glow is (of IMPACT_FLASH), the ticks its white heart fades over, and how
## bright that heart is from rung 3 up (where the inked burst and its own white core carry the hit).
const IMPACT_AIR := 0.45
const IMPACT_WHITE_TICKS := 10
const IMPACT_WHITE_BIG := 0.45
## The white heart holds at full for its first ticks, and its reach (of IMPACT_REACH): a Combo hit or an
## ender has no inked core of its own, so its heart is the bigger one.
const IMPACT_WHITE_HOLD := 3
const IMPACT_WHITE_REACH := 0.35
const IMPACT_WHITE_SMALL := 0.6
const BURST_POOL := 0.6
const SPARK_GLOW := 0.35
const AREA_POOL := 0.4
const ZONE_POOL := 0.15
const PARRY_GLOW := 0.8
const HIT_FLASH := 0.55
const HIT_FLASH_TICKS := 5
## Elements that are steel, not magic: their glow is cut to PHYSICAL_SHARE.
const PHYSICAL := [&"blunt", &"slash", &"pierce"]

var view: Node2D
## The floor layer (pools of light, drawn under the fighters) or the air layer
## (glows and flashes, drawn over everything): the view makes one of each.
var floor_layer := false
var _tex: Texture2D
## Fighter index -> ticks since it was hit (for the white flash).
var hit_flash := {}


func _init(arena_view: Node2D, on_floor := false) -> void:
	view = arena_view
	floor_layer = on_floor
	show_behind_parent = on_floor
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.45))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	_tex = t


## One tick passed (from the view's on_step).
func step() -> void:
	for k in hit_flash.keys():
		hit_flash[k] += 1
		if hit_flash[k] >= HIT_FLASH_TICKS:
			hit_flash.erase(k)


func _blob(c: Vector2, r: float, color: Color, alpha: float, flat := false) -> void:
	if alpha <= 0.01 or r <= 0.5 or flat != floor_layer:
		return
	var h := r * (ArenaView.Y_SCALE if flat else 1.0)
	draw_texture_rect(_tex, Rect2(c.x - r, c.y - h, r * 2.0, h * 2.0), false, Color(color, alpha))


func _draw() -> void:
	var v = view
	if v.sim == null or ViewSettings.reduced_effects_on():
		return
	var sim: CombatSim = v.sim
	var shoulder := float(ArenaView.RIG.shoulder_height)
	for p in sim.projectiles:
		var data := p.action.projectile
		var colors: Array = v._effect_colors(p.action.id)
		var share := PHYSICAL_SHARE if v.LOOKS.element(p.action.id) in PHYSICAL else 1.0
		var ground: Vector2 = v.to_screen(p.pos)
		var r := float(data.radius)
		if data.burst_radius > 0:
			_blob(ground, 18.0, colors[1], 0.3, true)
			continue
		if data.speed == 0:
			var age := data.lifetime - p.ticks_left
			var fade := clampf(minf(age / 8.0, p.ticks_left / 20.0), 0.0, 1.0)
			_blob(ground, r * 1.5, colors[0], ZONE_POOL * fade * share, true)
			continue
		var c := ground - Vector2(0, shoulder) if not data.familiar else ground - Vector2(0, shoulder * 1.2)
		_blob(c, minf(maxf(r, 6.0) * PROJECTILE_CORE_REACH, r + PROJECTILE_GLOW_PAD), colors[1], PROJECTILE_CORE * share)
		_blob(ground, minf(maxf(r, 6.0) * PROJECTILE_POOL_REACH, r + PROJECTILE_GLOW_PAD), colors[0], PROJECTILE_POOL * share, true)
	for f in sim.fighters:
		if f.status != FighterState.Status.ACTION or f.action.area_radius <= 0:
			continue
		var a := f.action
		var since := f.action_tick - a.startup
		var colors: Array = v._effect_colors(a.id)
		var full := float(sim.area_radius_of(f))
		var feet: Vector2 = v.to_screen(f.pos)
		if since < 0:
			var charge := float(f.action_tick) / float(maxi(a.startup, 1))
			_blob(feet, full * 0.6 * charge, colors[0], AREA_POOL * 0.5 * charge, true)
		elif since < a.active + 10:
			var alpha := 1.0 if since < a.active else 1.0 - float(since - a.active) / 10.0
			_blob(feet, full * 1.2, colors[0], AREA_POOL * alpha, true)
	for bu in v._bursts:
		var t := float(bu.age) / ArenaView.BURST_LIFE
		var ground: Vector2 = v.to_screen(bu.pos)
		_blob(ground, bu.radius * 1.4, bu.colors[0], BURST_POOL * (1.0 - t), true)
		_blob(ground - Vector2(0, 20), bu.radius * 0.7, bu.colors[1], BURST_POOL * (1.0 - t) * (1.0 - t))
	for im in v._impacts:
		var t := ArenaView.impact_t(im)
		var colors: Array = ArenaView.STYLE.type_colors(im.type)
		var ground: Vector2 = v.to_screen(im.pos)
		var center := ground - Vector2(0, v._painter.head_top() * 0.5)
		var size := sqrt(ArenaView.impact_size(im))
		var fade := (1.0 - t) * (1.0 - t)
		# The impact pass (2026-11-11): the burst is an inked shape, so its air glow is the element's
		# darker glow and the white heart lasts only IMPACT_WHITE_TICKS; a bright blob would wash it out.
		_blob(center, IMPACT_REACH * size * (0.6 + 0.6 * t), colors[0], IMPACT_FLASH * IMPACT_AIR * fade)
		if im.age < IMPACT_WHITE_TICKS:
			var heart := clampf(1.0 - float(im.age - IMPACT_WHITE_HOLD) / (IMPACT_WHITE_TICKS - IMPACT_WHITE_HOLD), 0.0, 1.0)
			var small: bool = ArenaView.impact_rung(im) <= ImpactWeight.RUNG_ENDER
			var share := 1.0 if small else IMPACT_WHITE_BIG
			var reach := IMPACT_WHITE_SMALL if small else IMPACT_WHITE_REACH
			# A staged Skill's hit: its stage owns the peak, so the heart is the Skill's glow, quieter.
			var staged: bool = im.get("staged", false)
			var white: Color = (im.colors[0] as Color) if staged and im.has("colors") else Color.WHITE
			_blob(center, IMPACT_REACH * reach * size, white,
				IMPACT_FLASH * share * heart * (ImpactFx.STAGED_CORE_ALPHA if staged else 1.0))
		_blob(ground, IMPACT_REACH * 1.4 * size, colors[0], IMPACT_FLASH * 0.4 * fade, true)
	for sp in v._sparks:
		var t := float(sp.age) / ArenaView.SPARK_LIFE
		var center: Vector2 = v.to_screen(sp.pos) - Vector2(0, v._painter.head_top() * 0.5)
		_blob(center, 30.0, sp.get("color", ArenaView.STYLE.iron.lightened(0.7)), SPARK_GLOW * (1.0 - t))
	for pp in v._perfect_parries:
		var t := float(pp.age) / ArenaView.PERFECT_PARRY_LIFE
		var ground: Vector2 = v.to_screen(pp.pos)
		_blob(ground - Vector2(0, shoulder), ArenaView.PERFECT_PARRY_REACH, ArenaView.STYLE.parry_flash,
			PARRY_GLOW * (1.0 - t) * (1.0 - t))
		_blob(ground, ArenaView.PERFECT_PARRY_REACH * 1.6, ArenaView.STYLE.parry_flash, PARRY_GLOW * 0.4 * (1.0 - t), true)
	# A fighter that was just hit flashes white over its body.
	for i in hit_flash:
		if i >= sim.fighters.size():
			continue
		var f: FighterState = sim.fighters[i]
		var feet: Vector2 = v.to_screen(f.pos)
		var top: float = v._head_top(f)
		var k := 1.0 - float(hit_flash[i]) / HIT_FLASH_TICKS
		_blob(feet - Vector2(0, top * 0.5), top * 0.55, Color.WHITE, HIT_FLASH * k)
