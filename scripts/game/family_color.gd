class_name FamilyColor
extends RefCounted
## The account is a family and has one family color (docs/design/art-style.md, Family color; numbers Proposed,
## 2026-11-13): saved in the account's chest (AccountChest.family_color, so an Online account keeps it), drawn as the
## family sash on every character and as a thin band on slot banners and name plates, and sent with a character's
## code so Versus, the Duel Pit and Online show each player's own family. View only: the sim never reads it.
## "" is never picked (nothing drawn, an old save is unchanged); NONE is a picked "no sash".

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const NONE := "none"


## The 8 heraldic colors a family picks from.
static func palette() -> Array[Color]:
	return STYLE.family_colors


## "#rrggbb" of a color.
static func to_hex(color: Color) -> String:
	return "#" + color.to_html(false)


## A saved or received value made safe: "" , NONE or a valid "#rrggbb".
static func clean(value: Variant) -> String:
	var text := str(value)
	if text == NONE:
		return NONE
	if text.begins_with("#") and text.length() == 7 and Color.html_is_valid(text):
		return text.to_lower()
	return ""


## The color of a value, alpha 0 (no sash) for "" and NONE.
static func parse(value: String) -> Color:
	var hex := clean(value)
	if hex == "" or hex == NONE:
		return Color(1, 1, 1, 0)
	return Color(hex)


## The default a new account gets: one of the palette, the same for the same seed (the first character's name).
static func default_for(seed_text: String) -> String:
	var colors := palette()
	return to_hex(colors[absi(seed_text.hash()) % colors.size()])


## A new account's first character gives it a default when the chest has no choice yet. True when it set one.
static func ensure_default(chest: AccountChest, seed_text: String) -> bool:
	if chest.family_color != "":
		return false
	chest.family_color = default_for(seed_text)
	return true


## The family color of the chest in use ("" none).
static func saved_hex() -> String:
	var hex := AccountStore.load_saved().family_color
	return "" if hex == NONE else hex


## Picks the chest in use's family color ("#rrggbb" or NONE) and saves it.
static func save_pick(hex: String) -> void:
	var chest := AccountStore.load_saved()
	chest.family_color = clean(hex) if clean(hex) != "" else NONE
	AccountStore.save(chest)
