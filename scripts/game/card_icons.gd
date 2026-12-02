class_name CardIcons
extends RefCounted
## The picture of a Survivor mode run-level card (SurvivorCards), so each kind
## of card says what it does before its words are read
## (docs/design/survivors.md, docs/design/item-icons.md):
## - Empower: the glyph of its star chart axis in the axis's color, with the
##   Skill's own icon as a badge in the corner;
## - Skill upgrade and Evolve: the Skill's icon with an "up" chevron or a
##   crown in the top left corner;
## - stat: the stat's mark (Health has a heart of its own);
## - Magnet, the boons: a glyph each; Second Breath: the Health potion.
## The glyphs are greys in art/icons/cards/ (tools/lowpoly/card_glyphs.py,
## rendered by tools/gen_item_icons.py cards) recolored here.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const DIR := "res://art/icons/cards/"
## The element (or buff) color each card glyph is recolored with
## (ArtStyle.aura_colors): every Empower axis has a color of its own.
const TINTS := {
	"axis_damage": &"rage", "axis_cast": &"lightning", "axis_range": &"pierce", "axis_area": &"nature",
	"axis_hitstun": &"holy", "axis_poise": &"blunt", "axis_duration": &"ice", "axis_knock": &"slash",
	"axis_cost": &"arcane", "axis_heal": &"sacred",
	"boon_speed": &"ki", "boon_area": &"fire", "boon_recovery": &"arcane",
	"magnet": &"lightning", "stat_health": &"rage", "mark_up": &"holy", "mark_evolve": &"holy", "skill_point": &"holy",
}
## The Health stat's index in CharacterSheet.STAT_NAMES (it has no StatMarks mark).
const HEALTH_STAT := 5
## Where the corner pictures sit on a 96 px icon, and how big they are.
const MARK_AT := Vector2i(25, 25)
const MARK_SIZE := 48
const BADGE_AT := Vector2i(78, 78)
const BADGE_SIZE := 30
## How light a stat mark's greys make its color (StatMarks.icon's tint, kept
## at full size here: a card shows it as big as the other cards' icons).
const STAT_LIGHT := 1.6
const STAT_DARKEST := 0.35

static var _cache := {}


## The card's own glyph id: what tells this kind (and axis, boon or stat)
## apart from every other card. "" for a card kind with no picture.
static func glyph_of(card: Dictionary) -> String:
	match str(card.get("kind", "")):
		"empower":
			return "axis_%s" % card.get("axis", "")
		"upgrade":
			return "mark_up"
		"evolve":
			return "mark_evolve"
		"boon":
			return "boon_%s" % card.get("boon", "")
		"magnet":
			return "magnet"
		"heal":
			return "potion_health"
		"stat":
			var k := int(card.get("stat", -1))
			if k >= 0 and k < StatMarks.KEYS.size():
				return "stat_%s" % StatMarks.KEYS[k]
			return "stat_health" if k == HEALTH_STAT else ""
	return ""


## Whether `id` (a glyph_of) is a file of art/icons/cards/.
static func has_glyph(id: String) -> bool:
	return TINTS.has(id) and ResourceLoader.exists(DIR + id + ".png")


## The texture drawn on `card`, or null when its kind has no picture.
static func texture(card: Dictionary) -> Texture2D:
	var id := glyph_of(card)
	var skill: ActionData = card.get("skill")
	match str(card.get("kind", "")):
		"empower":
			var base := glyph(id)
			if base == null or skill == null:
				return base
			var badge := SkillIcons.colored(STYLE, skill, BADGE_SIZE)
			return _laid(base, badge, BADGE_AT, BADGE_SIZE, "%s|%s" % [id, skill.resource_path])
		"upgrade", "evolve":
			if skill == null:
				return glyph(id)
			# The Skill's glyph with its status mark only: the card's own
			# mark takes a corner, and the card's words name the Skill.
			var type := SkillIcons.element(skill)
			var own := SkillIcons._recolor(STYLE, SkillIcons.texture(skill, true), type,
				"card_skill/%s/%s" % [skill.resource_path, type])
			return _laid(own, glyph(id), MARK_AT, MARK_SIZE, "%s|%s" % [id, skill.resource_path])
		"heal":
			return ItemIcons.potion_texture(PickupState.Kind.HEALTH_POTION)
		"stat":
			if id.begins_with("stat_") and id != "stat_health":
				return _stat(StringName(id.substr(5)))
	return glyph(id)


## Card glyph `id` recolored in its tint (null when there is none).
static func glyph(id: String) -> Texture2D:
	if not has_glyph(id):
		return null
	var key := "glyph|" + id
	if not _cache.has(key):
		_cache[key] = SkillIcons._recolor(STYLE, load(DIR + id + ".png"), TINTS[id], "card/" + id)
	return _cache[key]


## `base` with `mark` laid on a dark disc at `at`.
static func _laid(base: Texture2D, mark: Texture2D, at: Vector2i, size: int, key: String) -> Texture2D:
	if base == null or mark == null:
		return base
	if not _cache.has(key):
		var img: Image = base.get_image().duplicate()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		SkillIcons._lay(img, mark, at, size)
		_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]


## Stat `stat`'s mark at full size in its StatMarks color.
static func _stat(stat: StringName) -> Texture2D:
	var key := "stat|%s" % stat
	if _cache.has(key):
		return _cache[key]
	var path: String = SkillIcons.MARK_DIR + str(StatMarks.FILES.get(stat, "")) + ".png"
	if not StatMarks.FILES.has(stat) or not ResourceLoader.exists(path):
		return null
	var img: Image = (load(path) as Texture2D).get_image().duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var tint := StatMarks.color(stat)
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			if p.a > 0.0:
				var lum := clampf((p.r + p.g + p.b) / 3.0 * STAT_LIGHT, STAT_DARKEST, 1.0)
				img.set_pixel(x, y, Color(tint.r * lum, tint.g * lum, tint.b * lum, p.a))
	_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]
