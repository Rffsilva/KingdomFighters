class_name GoodIcons
extends RefCounted
## The castle's three goods as small pictures (docs/design/castle.md). PLACEHOLDERS drawn from rectangles here, in one
## place: the final icons come from the art pass (tools/lowpoly/menu_glyphs.py); keep every caller on `texture`.

const SIZE := 32
const NAMES := {"food": "Food", "timber": "Timber", "stone": "Stone"}
const COLORS := {"food": Color("d9b44a"), "timber": Color("8a5a35"), "stone": Color("8f949c")}

static var _cache := {}


static func color_of(good: StringName) -> Color:
	return COLORS.get(str(good), Color.WHITE)


static func texture(good: StringName) -> Texture2D:
	if not _cache.has(str(good)):
		_cache[str(good)] = ImageTexture.create_from_image(_draw(good))
	return _cache[str(good)]


static func _draw(good: StringName) -> Image:
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var c := color_of(good)
	var dark := c.darkened(0.45)
	match str(good):
		"food":  # a sheaf: stalks bound in the middle
			for i in 5:
				img.fill_rect(Rect2i(6 + i * 5, 4 + abs(i - 2) * 2, 3, 22 - abs(i - 2) * 2), c)
			img.fill_rect(Rect2i(4, 16, 24, 3), dark)
		"timber":  # three logs
			for row in 3:
				var y := 6 + row * 7
				img.fill_rect(Rect2i(3 + (row % 2) * 3, y, 24, 6), c)
				img.fill_rect(Rect2i(3 + (row % 2) * 3, y + 4, 24, 2), dark)
		_:  # a block
			img.fill_rect(Rect2i(4, 8, 24, 18), c)
			img.fill_rect(Rect2i(4, 22, 24, 4), dark)
			img.fill_rect(Rect2i(4, 8, 24, 3), c.lightened(0.3))
	return img
