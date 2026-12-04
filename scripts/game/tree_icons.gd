class_name TreeIcons
extends RefCounted
## The picture on a Skill tree node (docs/design/skill-upgrades.md "Node icons",
## docs/design/item-icons.md): the glyph of what the node does, named by the node's
## `icon` ("<folder>/<file>" under art/icons/, picked by tools/tree_icons.py when
## data/skill_trees.json is written). The glyphs are greys; a capstone is colored
## in its play style's color and a plain node in its Skill's element, so the three
## choices of a tree read apart by shape and by color.

const DIR := "res://art/icons/"
## How dark the darkest grey of a glyph becomes, and how far its lightest goes to white.
const DARKEN := 0.75
const LIGHTEN := 0.55

static var _cache := {}


## Whether `n` (a node of SkillUpgrades.nodes) names a picture that exists.
static func has_icon(n: Dictionary) -> bool:
	var icon := str(n.get("icon", ""))
	return icon != "" and ResourceLoader.exists(DIR + icon + ".png")


## Node `n`'s glyph recolored around `color`; null when it has none.
static func texture(n: Dictionary, color: Color) -> Texture2D:
	if not has_icon(n):
		return null
	var icon := str(n.icon)
	var key := "%s|%s" % [icon, color.to_html(false)]
	if _cache.has(key):
		return _cache[key]
	var img: Image = (load(DIR + icon + ".png") as Texture2D).get_image().duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var dark := color.darkened(DARKEN)
	var light := color.lightened(LIGHTEN)
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			if p.a > 0.0:
				var l := clampf((p.r * 0.299 + p.g * 0.587 + p.b * 0.114) / 0.7, 0.0, 1.0)
				var shade := dark.lerp(color, l / 0.5) if l < 0.5 else color.lerp(light, (l - 0.5) / 0.5)
				img.set_pixel(x, y, Color(shade, p.a))
	var out := ImageTexture.create_from_image(img)
	_cache[key] = out
	return out
