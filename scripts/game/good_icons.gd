class_name GoodIcons
extends RefCounted
## The castle's three goods as pictures (docs/design/castle.md): the icons rendered from the low-poly models
## (art/icons/castle/food, timber, stone; tools/gen_item_icons.py castle). Every caller uses `texture`.

const NAMES := {"food": "Food", "timber": "Timber", "stone": "Stone"}
const COLORS := {"food": Color("d9b44a"), "timber": Color("8a5a35"), "stone": Color("8f949c")}

static var _cache := {}


static func color_of(good: StringName) -> Color:
	return COLORS.get(str(good), Color.WHITE)


static func texture(good: StringName) -> Texture2D:
	if not _cache.has(str(good)):
		_cache[str(good)] = load("res://art/icons/castle/%s.png" % good)
	return _cache[str(good)]


## The oath mark, for sworn fighters.
static func oath() -> Texture2D:
	return texture(&"oath")
