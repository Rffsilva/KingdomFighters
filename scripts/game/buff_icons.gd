extends RefCounted
## The icons of a buff's effects (decided 2026-10-18): one icon per effect
## (art/ui/buffs/, tinted with the ArtStyle's buff_icon_colors) with 1 to 3
## arrows for its tier, up for a boost and down for a drawback. Drawn next to
## Health and Mana, and shown in the Glossary.

const TIERS: BuffTiers = preload("res://data/buff_tiers.tres")
const ARROW: Texture2D = preload("res://art/ui/buffs/arrow.svg")
## Icon art and color key of each BuffTiers.Effect, in Effect order.
const KEYS: Array[StringName] = [&"poise", &"cost", &"move_speed", &"action_speed", &"hit_damage", &"stamina", &"mana"]
const ICONS: Array[Texture2D] = [
	preload("res://art/ui/buffs/poise.svg"), preload("res://art/ui/buffs/cost.svg"),
	preload("res://art/ui/buffs/move_speed.svg"), preload("res://art/ui/buffs/action_speed.svg"),
	preload("res://art/ui/buffs/hit_damage.svg"), preload("res://art/ui/buffs/stamina.svg"),
	preload("res://art/ui/buffs/mana.svg"),
]
## The effects' names, in Effect order.
const NAMES: Array[String] = ["Poise", "Cheaper costs", "Movement speed", "Attack speed", "Bonus damage on hit",
	"Stamina refill", "Mana refill"]
## Icon size and the gap between icons, in px.
const SIZE := 24.0
const GAP := 8.0
## Arrow size, in px.
const ARROW_SIZE := 11.0


static func color(style: ArtStyle, effect: int) -> Color:
	return style.buff_icon_colors.get(KEYS[effect], style.bone)


## Draws `b`'s effect icons on `canvas` in a row from `pos` (the first icon's
## top left), toward the left when `leftwards`, each with its tier's arrows
## beside it. Returns the row's width.
static func draw_row(canvas: CanvasItem, style: ArtStyle, b: BuffData, pos: Vector2, leftwards := false) -> float:
	var tiers := TIERS.tiers(b)
	var step := SIZE + ARROW_SIZE + GAP
	var x := 0.0
	for effect in tiers:
		var at := pos + Vector2(-x - SIZE - ARROW_SIZE if leftwards else x, 0)
		_draw_icon(canvas, style, effect, tiers[effect], at)
		x += step
	return x


## One icon at `at` (top left) and its arrows on its right: one per tier,
## stacked from the bottom.
static func _draw_icon(canvas: CanvasItem, style: ArtStyle, effect: int, tier: int, at: Vector2) -> void:
	var rect := Rect2(at, Vector2(SIZE, SIZE))
	canvas.draw_rect(rect.grow(2), Color(style.ink, 0.8))
	canvas.draw_texture_rect(ICONS[effect], rect, false, color(style, effect))
	var tint := style.buff_up if tier > 0 else style.buff_down
	var half := Vector2(ARROW_SIZE, ARROW_SIZE) / 2
	for k in absi(tier):
		# Stacked from the bottom; a drawback's arrows point down, from the top.
		var y := SIZE - (k + 1) * ARROW_SIZE * 0.8 if tier > 0 else k * ARROW_SIZE * 0.8
		var center := at + Vector2(SIZE + 1, y) + half
		canvas.draw_set_transform(center, 0.0 if tier > 0 else PI, Vector2.ONE)
		canvas.draw_texture_rect(ARROW, Rect2(-half, half * 2), false, tint)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## BBCode for `effect`'s icon, `size` px tall, for a RichTextLabel.
static func bbcode(style: ArtStyle, effect: int, size := 20) -> String:
	return "[img=%d color=#%s]%s[/img]" % [size, color(style, effect).to_html(false), ICONS[effect].resource_path]


## BBCode for a tier's arrows, `size` px tall each.
static func arrows_bbcode(style: ArtStyle, tier: int, size := 14) -> String:
	var one := "[img=%d color=#%s]%s[/img]" % [size, style.buff_up.to_html(false), ARROW.resource_path]
	return one.repeat(tier)
