class_name SceneLight
extends Node2D
## The light of a scene (art slice 2026-11-10, Ricardo: "let you cook"): the
## world is dark and things light it. A small light map (the scene's ambient
## color plus a pool for every torch, player, spell, burst and hit) is
## multiplied over everything the view drew, so a room is dim between its
## torches, a fireball lights the floor and the fighters it passes and a heavy
## hit flashes the room; a faint wash of each light's own color is added on
## top, so torchlight is warm and frost is cold. The HUD is drawn above it
## (ArenaView's HUD twin). View side only: it reads the view and the sim and
## changes neither. Off with Reduced effects.

const ArenaView := preload("res://scripts/game/arena_view.gd")
const WASH_SHADER := preload("res://art/style/light_wash.gdshader")

## The light map is this many times smaller than the screen (it is soft, so it
## needs no detail), and reaches this far past the screen's edges (the view
## shakes).
const DOWNSCALE := 4.0
const MARGIN := 80.0
const SCREEN := Vector2(1280.0, 720.0)
## The light every player carries (a Diablo light radius): its reach in px and
## its strength. Monsters come out of the dark into it.
const CARRIED_REACH := 360.0
const CARRIED := Color(1.0, 0.94, 0.84, 0.8)
## How far a scene source (a torch) reaches past its drawn glow, and how much
## it flickers.
const SOURCE_REACH := 2.1
const SOURCE_FLICKER := 0.07
## Effects as lights: reach (times the thing's radius, or px) and strength.
const PROJECTILE_REACH := 9.0
const PROJECTILE_MIN := 110.0
const PROJECTILE_POWER := 0.9
const ZONE_REACH := 1.9
const ZONE_POWER := 0.55
const AREA_REACH := 1.8
const AREA_POWER := 0.9
const BURST_REACH := 3.0
const BURST_POWER := 1.0
const IMPACT_REACH := 150.0
const IMPACT_BIG := 1.7
const IMPACT_POWER := 0.75
const PARRY_REACH := 260.0
const PARRY_POWER := 1.0
## Steel throws little light.
const PHYSICAL_SHARE := 0.3
const PHYSICAL := [&"blunt", &"slash", &"pierce"]
## The mass of rock between rooms stays this share of the ambient light.
const OCCLUDER_SHARE := 0.8
## How much of each light's color is added over the scene.
const WASH := 0.22

var view: Node2D
## The scene's light with nothing lit.
var ambient := Color(0.5, 0.5, 0.6)
## Returns the scene's own lights: [{pos (screen px), radius, color, h (a seed)}]. A painter
## can also note a light as it draws its flame (ArenaView.note_light). The map tops out at
## white, so in daylight the lights fade by themselves.
var sources := Callable()
## Returns the screen rects no light reaches (wall tops).
var occluders := Callable()
var _viewport := SubViewport.new()
var _base := Node2D.new()
var _lights := Node2D.new()
var _masks := Node2D.new()
var _mul := Sprite2D.new()
var _wash := Sprite2D.new()
var _tex: Texture2D


func _init(arena_view: Node2D) -> void:
	view = arena_view
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.3, Color(1, 1, 1, 0.62))
	g.add_point(0.65, Color(1, 1, 1, 0.18))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	_tex = t


func _ready() -> void:
	_fit()
	_viewport.disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_lights.material = add
	for n in [_base, _lights, _masks]:
		n.scale = Vector2.ONE / DOWNSCALE
		n.position = Vector2(MARGIN, MARGIN) / DOWNSCALE
		_viewport.add_child(n)
	_base.draw.connect(_draw_base)
	_lights.draw.connect(_draw_lights)
	_masks.draw.connect(_draw_masks)
	var mul := CanvasItemMaterial.new()
	mul.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	var wash := ShaderMaterial.new()
	wash.shader = WASH_SHADER
	for s in [_mul, _wash]:
		s.centered = false
		s.texture = _viewport.get_texture()
		s.scale = Vector2(DOWNSCALE, DOWNSCALE)
		s.position = -Vector2(MARGIN, MARGIN)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(s)
	_mul.material = mul
	_wash.material = wash


## How much of the scene the light map covers: the screen, or more when the view is pulled back (a god's arena).
var seen := SCREEN


func _fit() -> void:
	if view != null and view.sim != null:
		seen = view.view_size().max(SCREEN)
	var size := Vector2i(((seen + Vector2(MARGIN, MARGIN) * 2.0) / DOWNSCALE).ceil())
	if _viewport.size != size:
		_viewport.size = size


## Whether the scene is lit now (not with Reduced effects).
func on() -> bool:
	return not ViewSettings.reduced_effects_on()


func _process(_delta: float) -> void:
	var lit := on() and view.sim != null
	_fit()
	visible = lit
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if lit else SubViewport.UPDATE_DISABLED
	if not lit:
		return
	(_wash.material as ShaderMaterial).set_shader_parameter("ambient", Vector3(ambient.r, ambient.g, ambient.b))
	(_wash.material as ShaderMaterial).set_shader_parameter("strength", WASH)
	_base.queue_redraw()
	_lights.queue_redraw()
	_masks.queue_redraw()


func _draw_base() -> void:
	_base.draw_rect(Rect2(-Vector2(MARGIN, MARGIN), seen + Vector2(MARGIN, MARGIN) * 2.0), Color(ambient, 1.0))


func _pool(c: Vector2, r: float, color: Color, power: float) -> void:
	if power <= 0.01 or r <= 1.0:
		return
	var h := r * ArenaView.Y_SCALE
	_lights.draw_texture_rect(_tex, Rect2(c.x - r, c.y - h, r * 2.0, h * 2.0), false, Color(color, power))


## A slow uneven flicker in -1 .. 1 from the tick and a seed.
static func flicker(tick: int, h: int) -> float:
	return sin(tick * 0.21 + h) * 0.6 + sin(tick * 0.57 + h * 1.7) * 0.4


func _draw_lights() -> void:
	var v = view
	var sim: CombatSim = v.sim
	if sim == null:
		return
	var scene: Array = v.frame_lights.duplicate()
	if sources.is_valid():
		scene.append_array(sources.call())
	for s in scene:
		var f := 1.0 + SOURCE_FLICKER * flicker(sim.tick, s.get("h", 0))
		_pool(s.pos, s.radius * SOURCE_REACH * f, s.color, 0.9 * f)
	for i in sim.fighters.size():
		var f: FighterState = sim.fighters[i]
		if f.stats.unit != null or f.status == FighterState.Status.KO:
			continue
		_pool(v.to_screen(f.pos), CARRIED_REACH, CARRIED, CARRIED.a)
	for p in sim.projectiles:
		var data := p.action.projectile
		var colors: Array = v._effect_colors(p.action.id)
		var share := PHYSICAL_SHARE if v.LOOKS.element(p.action.id) in PHYSICAL else 1.0
		var ground: Vector2 = v.to_screen(p.pos)
		var r := float(data.radius)
		if data.speed == 0:
			var age := data.lifetime - p.ticks_left
			var fade := clampf(minf(age / 8.0, p.ticks_left / 20.0), 0.0, 1.0)
			_pool(ground, maxf(r, 30.0) * ZONE_REACH, colors[0], ZONE_POWER * fade * share)
			continue
		_pool(ground, maxf(r * PROJECTILE_REACH, PROJECTILE_MIN), colors[0], PROJECTILE_POWER * share)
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
			_pool(feet, full * AREA_REACH * charge, colors[0], AREA_POWER * 0.6 * charge)
		elif since < a.active + 12:
			var alpha := 1.0 if since < a.active else 1.0 - float(since - a.active) / 12.0
			_pool(feet, full * AREA_REACH, colors[0], AREA_POWER * alpha)
	for bu in v._bursts:
		var t := float(bu.age) / ArenaView.BURST_LIFE
		_pool(v.to_screen(bu.pos), bu.radius * BURST_REACH, bu.colors[0], BURST_POWER * (1.0 - t))
	for im in v._impacts:
		var t := float(im.age) / ArenaView.IMPACT_LIFE
		var colors: Array = ArenaView.STYLE.type_colors(im.type)
		var share := PHYSICAL_SHARE * 2.0 if im.type in PHYSICAL else 1.0
		_pool(v.to_screen(im.pos), IMPACT_REACH * (IMPACT_BIG if im.big else 1.0), colors[1].lerp(Color.WHITE, 0.4),
			IMPACT_POWER * share * (1.0 - t) * (1.0 - t))
	for pp in v._perfect_parries:
		var t := float(pp.age) / ArenaView.PERFECT_PARRY_LIFE
		_pool(v.to_screen(pp.pos), PARRY_REACH, ArenaView.STYLE.parry_flash, PARRY_POWER * (1.0 - t))


func _draw_masks() -> void:
	if not occluders.is_valid():
		return
	var dark := Color(ambient.r * OCCLUDER_SHARE, ambient.g * OCCLUDER_SHARE, ambient.b * OCCLUDER_SHARE, 1.0)
	for rect in occluders.call():
		_masks.draw_rect(rect, dark)
