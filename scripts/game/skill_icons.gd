class_name SkillIcons
extends RefCounted
## Where the icons of Skills are (Specials and Supers; docs/design/
## item-icons.md). A Skill has no art of its own: it is drawn as the shape of
## its effect (art/icons/skills/<shape>.png, greys made by tools/gen_item_icons.py)
## recolored with its element's colors, the way the arena draws it, so every
## Skill, old or new, has an icon from its effect look alone. A Skill with no
## shape (a heal, a dash, a buff, a weapon strike) takes the glyph of what it
## is: Heal, Dash, its buff's main effect, or the kind of motion it plays.

const LOOKS: EffectLooks = preload("res://art/style/effects.tres")
const RIG: SpriteRig = preload("res://art/human/rig.tres")
const GLYPH_DIR := "res://art/icons/skills/"
const STATUS_DIR := "res://art/icons/status/"
const MARK_DIR := "res://art/icons/skills/marks/"
## The stats a Skill can need, in the order of the `requires_*` fields, and the
## file of each one's mark.
const STAT_MARKS: Array[String] = ["stat_str", "stat_int", "stat_pre", "stat_spi", "stat_dex"]
## The corner marks on a glyph (of its 96 px): the status a Skill inflicts at
## the bottom right, the stat it needs most at the top right.
const MARK_SIZE := 34
const MARK_STATUS_AT := Vector2i(77, 77)
const MARK_STAT_AT := Vector2i(77, 19)
const MARK_BACK := Color(0.08, 0.08, 0.08)
## Icons drawn under SMALL_BELOW px (the fight HUD's Skill bar, the Training
## Room's drop-downs) carry only the status mark, larger, at MARK_SIZE_SMALL:
## two 34 px marks shrink to about 12 px there and read as noise.
const SMALL_BELOW := 48
const SIDE_HUD := 36
const MARK_SIZE_SMALL := 52
const MARK_STATUS_AT_SMALL := Vector2i(70, 70)
const SHADER: Shader = preload("res://art/ui/skill_icon.gdshader")
const BuffIcons := preload("res://scripts/game/buff_icons.gd")

## BIG_SUPER: a Super of 2 or more bars (the old Ultimates), framed in red.
enum Kind { SPECIAL, SUPER, BIG_SUPER }

## Skills with no shape take a glyph from the motion they play: the first
## entry whose word is in the motion's name. Others take their weapon type's.
const MOTION_GLYPHS := [["kick", &"kick"], ["knee", &"knee"], ["somersault", &"kick"], ["headbutt", &"crash"],
	["charge", &"dash"], ["dash", &"dash"], ["throw", &"throw"], ["knife", &"throw"], ["bow", &"volley"],
	["shot", &"volley"], ["aim", &"volley"], ["barrage", &"volley"], ["sweep", &"sweep"], ["spin", &"spin"],
	["thrust", &"thrust"], ["lunge", &"thrust"], ["stab", &"thrust"], ["jab", &"thrust"], ["smite", &"smash"],
	["smash", &"smash"], ["slam", &"smash"], ["crush", &"smash"], ["knock", &"smash"], ["bash", &"smash"],
	["club", &"smash"], ["mace", &"smash"], ["hammer", &"smash"], ["maul", &"smash"], ["star_", &"smash"],
	["punch", &"fist"], ["haymaker", &"fist"], ["uppercut", &"fist"], ["straight", &"fist"], ["palm", &"palm"],
	["slap", &"fist"], ["grab", &"fist"], ["clap", &"clap"], ["slash", &"slash"], ["cut", &"slash"],
	["chop", &"slash"], ["hack", &"slash"], ["cleave", &"slash"], ["reap", &"slash"], ["whip", &"slash"],
	["hook", &"slash"], ["brand", &"slash"], ["kris", &"thrust"]]
const CLASS_GLYPHS: Array[StringName] = [&"fist", &"slash", &"magic", &"holy", &"volley"]

static var _cache := {}
static var _materials := {}
static var _colored := {}


## The key of `a`'s glyph: a file of art/icons/skills/, or &"buff" for a
## Skill that only gives a buff (drawn with the buff's own icon).
static func glyph_key(a: ActionData) -> StringName:
	if a.heal > 0 and a.no_hitbox:
		return &"heal_wave" if a.heal_radius > 0 else &"heal"
	if a.projectile and a.projectile.familiar and a.projectile.familiar_look != &"":
		return StringName("familiar_%s" % a.projectile.familiar_look)
	if a.pass_through:
		return &"dash"
	var stage := a
	for n in 6:
		if stage == null:
			break
		if stage.projectile:
			return LOOKS.projectile_shape(stage.id, stage.projectile.speed)
		if stage.area_radius > 0:
			return LOOKS.area_shape(stage.id)
		if LOOKS.melee_shape(stage.id) != &"":
			return LOOKS.melee_shape(stage.id)
		stage = stage.next_action
	if a.self_buff and a.no_hitbox:
		return &"buff"
	var motion: String = RIG.attack_motions.get(a.id, "")
	for pair in MOTION_GLYPHS:
		if motion.contains(pair[0]):
			return pair[1]
	return CLASS_GLYPHS[a.required_class]


## The texture drawn for `a`: its glyph, or its buff's main effect icon.
## With `small` the stat mark is dropped and the status mark enlarged.
static func texture(a: ActionData, small := false) -> Texture2D:
	var key := glyph_key(a)
	if key == &"buff":
		return BuffIcons.ICONS[main_buff_effect(a.self_buff)]
	var path := GLYPH_DIR + "%s.png" % key
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	var base: Texture2D = _cache[path]
	var status := status_mark(a)
	var stat := -1 if small else main_stat(a)
	if base == null or (status == &"" and stat < 0):
		return base
	var marked := "%s|%s|%d|%s" % [key, status, stat, small]
	if not _cache.has(marked):
		_cache[marked] = _with_marks(base, status, stat, small)
	return _cache[marked]


## The status `a` puts on whoever it hits, if it has an icon (else &"").
static func status_mark(a: ActionData) -> StringName:
	if a.hit_status and status_texture(a.hit_status.id) != null:
		return a.hit_status.id
	return &""


## Which stat `a` needs most (an index into STAT_MARKS), or -1 for a Skill with
## no stat requirements.
static func main_stat(a: ActionData) -> int:
	var needs := [a.requires_strength, a.requires_intelligence, a.requires_dexterity, a.requires_spirit,
		a.requires_speed]
	var best := -1
	var most := 0
	for i in needs.size():
		if needs[i] > most:
			most = needs[i]
			best = i
	return best


## `base` with its corner marks laid on a dark disc each.
static func _with_marks(base: Texture2D, status: StringName, stat: int, small := false) -> Texture2D:
	var img: Image = base.get_image().duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	if status != &"":
		if small:
			_lay(img, status_texture(status), MARK_STATUS_AT_SMALL, MARK_SIZE_SMALL)
		else:
			_lay(img, status_texture(status), MARK_STATUS_AT)
	if stat >= 0:
		var path: String = MARK_DIR + STAT_MARKS[stat] + ".png"
		if ResourceLoader.exists(path):
			_lay(img, load(path), MARK_STAT_AT)
	return ImageTexture.create_from_image(img)


## A mark (shrunk to `size`) centered on `at` over a dark disc.
static func _lay(img: Image, mark: Texture2D, at: Vector2i, size := MARK_SIZE) -> void:
	var m: Image = mark.get_image().duplicate()
	if m.is_compressed():
		m.decompress()
	m.convert(Image.FORMAT_RGBA8)
	m.resize(size, size, Image.INTERPOLATE_LANCZOS)
	var r := size * 0.5 + 2.0
	for y in range(-int(r), int(r) + 1):
		for x in range(-int(r), int(r) + 1):
			var p := at + Vector2i(x, y)
			if x * x + y * y <= r * r and Rect2i(Vector2i.ZERO, img.get_size()).has_point(p):
				img.set_pixelv(p, MARK_BACK)
	img.blend_rect(m, Rect2i(Vector2i.ZERO, m.get_size()), at - m.get_size() / 2)


## Whether `a` is drawn with a buff icon (white silhouettes tinted, not a glyph).
static func is_buff_icon(a: ActionData) -> bool:
	return glyph_key(a) == &"buff"


## The BuffTiers effect `b` is about most (the biggest tier, boosts first).
static func main_buff_effect(b: BuffData) -> int:
	var tiers := BuffIcons.TIERS.tiers(b)
	var best := 0
	var best_tier := -99
	for effect in tiers:
		if absi(tiers[effect]) > best_tier:
			best = effect
			best_tier = absi(tiers[effect])
	return best


## The element of `a`: its own entry in the effect looks, else its next
## stage's, else Blunt's.
static func element(a: ActionData) -> StringName:
	var stage := a
	for n in 6:
		if stage == null:
			break
		if LOOKS.elements.has(stage.id):
			return LOOKS.elements[stage.id]
		stage = stage.next_action
	if a.self_buff and LOOKS.buff_types.has(a.self_buff.id):
		return LOOKS.buff_types[a.self_buff.id]
	return &"blunt"


## [glow, core] of `a`'s element from `style`.
static func colors(style: ArtStyle, a: ActionData) -> Array:
	return style.aura_colors(element(a))


## Special, Super (1 bar) or big Super (2 or more bars).
static func kind(a: ActionData) -> Kind:
	if a.super_cost >= 2 or a.cancels_anything:
		return Kind.BIG_SUPER
	return Kind.SUPER if a.super_cost >= 1 else Kind.SPECIAL


## The gauge bars a Skill costs, shown as pips: 0 for a Special.
static func bars(a: ActionData) -> int:
	return maxi(a.super_cost, 1) if kind(a) != Kind.SPECIAL else 0


## A material recoloring a glyph with `style`'s colors for element
## `type` (one per type, shared by every icon of it).
static func material(style: ArtStyle, type: StringName) -> ShaderMaterial:
	if not _materials.has(type):
		var c := style.aura_colors(type)
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("dark", Color(c[0]).darkened(0.8))
		m.set_shader_parameter("glow", c[0])
		m.set_shader_parameter("core", c[1])
		_materials[type] = m
	return _materials[type]


## `a`'s icon as one finished texture, recolored on the CPU (cached by glyph
## and element), for places that draw with draw_texture_rect and so can't
## use the material: the fight HUD's Skill bar.
## With `side` > 0 the icon is shrunk to that many px first, which keeps a menu
## that lists hundreds of Skills quick (each glyph and type pair is made once).
static func colored(style: ArtStyle, a: ActionData, side := 0) -> Texture2D:
	var small := is_small(side)
	var source := texture(a, small)
	if source == null:
		return null
	var type := element(a)
	return _recolor(style, source, type, "%s/%s/%s/%d/%d/%s" % [glyph_key(a), type, status_mark(a), main_stat(a), side, small], side)


## Whether an icon shrunk to `side` px (0 is full size) is too small for both
## corner marks.
static func is_small(side: int) -> bool:
	return side > 0 and side < SMALL_BELOW


## The glyph of status effect `id` (art/icons/status/), greys like a Skill's.
static func status_texture(id: StringName) -> Texture2D:
	var path := STATUS_DIR + "%s.png" % id
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _cache[path]


## Status effect `id`'s icon as a finished texture in its look's colors
## (EffectLooks.status_types), for draw_texture_rect.
static func status_colored(style: ArtStyle, id: StringName) -> Texture2D:
	var source := status_texture(id)
	if source == null:
		return null
	var type := LOOKS.status_type(id)
	return _recolor(style, source, type, "status/%s/%s/0" % [id, type])


## The material that colors status effect `id`'s glyph, for an ItemIcon.
static func status_material(style: ArtStyle, id: StringName) -> ShaderMaterial:
	return material(style, LOOKS.status_type(id))


static func _recolor(style: ArtStyle, source: Texture2D, type: StringName, key: String, side := 0) -> Texture2D:
	if _colored.has(key):
		return _colored[key]
	var c := style.aura_colors(type)
	var dark := Color(c[0]).darkened(0.8)
	var img: Image = source.get_image().duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	if side > 0:
		img.resize(side, side, Image.INTERPOLATE_LANCZOS)
	var ramp: Array[Color] = []
	for v in 256:
		var l := clampf(v / 255.0 / 0.7, 0.0, 1.0)
		ramp.append(dark.lerp(c[0], l / 0.5) if l < 0.5 else Color(c[0]).lerp(c[1], (l - 0.5) / 0.5))
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			if p.a > 0.0:
				var shade := ramp[int((p.r * 0.299 + p.g * 0.587 + p.b * 0.114) * 255.0)]
				img.set_pixel(x, y, Color(shade, p.a))
	var out := ImageTexture.create_from_image(img)
	_colored[key] = out
	return out
