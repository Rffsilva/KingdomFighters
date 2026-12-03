class_name Appearance
extends Resource
## How a character looks, picked in the character creator: sex, face, hair
## style and color, facial hair, eye color, skin color, markings and their
## color, the color of the plain clothes and the armor dye. Art only: the sim never reads it (a fighter's
## FighterStats.appearance carries it to the painter). The art for each face
## and hair style is made by tools/lowpoly/looks.py, in the order of the
## names below; skin colors are the rig's skin_tones.

const SEX_NAMES := ["Male", "Female"]
## Faces and hair styles per sex, in art order (head_<face>, hair_<hair>).
const FACE_NAMES := [
	["Stern", "Heavy", "Sharp", "Young", "Weathered", "Rugged", "Noble", "Grim", "Cheerful", "Cunning"],
	["Fierce", "Gentle", "Sharp", "Soft", "Bold", "Elegant", "Proud", "Wistful", "Merry", "Severe"],
]
## Men's facial hair (beard_<n>; 0 = none).
const FACIAL_HAIR_NAMES := ["None", "Stubble", "Full beard", "Moustache", "Goatee", "Long beard", "Mutton chops",
	"Braided beard", "Chin strap", "Pointed beard"]
## Women's jewelry (jewel_<n>; 0 = none), in the beard's place. The metal takes
## the jewelry color.
const JEWELRY_NAMES := ["None", "Studs", "Hoops", "Drops", "Pearls", "Chains", "Circlet", "Tiara", "Forehead attribute",
	"Nose stud", "Ear cuffs"]
const JEWELRY_COLOR_NAMES := ["Gold", "Silver", "Copper", "Rose gold", "Bronze", "Black iron", "Pewter", "Platinum",
	"Jade", "Bone"]
## Markings on the face (mark_<n>; 0 = none). War paint and tattoos take the
## marking color.
const MARKING_NAMES := ["None", "Scar", "Freckles", "War paint", "Tattoo"]
## The first marking that takes the marking color (War paint and Tattoo; a
## scar and freckles keep their own).
const FIRST_COLORED_MARKING := 3
const HAIR_NAMES := [
	["Spiky", "Cropped", "Long", "Mohawk", "Shaved", "Topknot", "Dreadlocks", "Wild mane", "Balding", "Warrior braid"],
	["Long", "Ponytail", "Bob", "Bun", "Braids", "Pixie", "Twin buns", "Curls", "Side swept", "Crown braid"],
]
## The hair colors' names, in the order of the rig's hair_tones.
const HAIR_COLOR_NAMES := ["Black", "Dark brown", "Brown", "Chestnut", "Auburn", "Copper", "Golden blonde",
	"Ash blonde", "Grey", "White"]
## The names of the rig's eye_tones, clothes_tones and marking_tones.
const EYE_COLOR_NAMES := ["Dark brown", "Brown", "Hazel", "Amber", "Green", "Grey", "Blue", "Ice blue", "Violet",
	"Red"]
const CLOTHES_COLOR_NAMES := ["Linen", "White", "Grey", "Black", "Red", "Blue", "Green", "Brown", "Purple", "Ochre"]
const MARKING_COLOR_NAMES := ["Blue", "Red", "Black", "White", "Green", "Gold", "Purple", "Ochre", "Teal", "Crimson"]
## Armor dyes: Original keeps each armor's colors, the others are the
## rig's dye_tones (armor_dye - 1).
const ARMOR_DYE_NAMES := ["Original", "Crimson", "Royal blue", "Forest green", "Black", "Ivory", "Purple", "Gold",
	"Teal", "Rust", "Rose"]
## Each color part's named choices (a choice one past them is the part's custom
## color, see `custom`); skin's count is the rig's, passed to from_dict.
const COLOR_PARTS := ["skin", "hair_color", "eye_color", "marking_color", "clothes_color", "armor_dye",
	"jewelry_color"]
## The skin color a character starts with (the rig's skin_tones index).
const DEFAULT_SKIN := 2

@export_range(0, 1) var sex := 0
@export_range(0, 9) var face := 0
@export_range(0, 9) var hair := 0
@export_range(0, 10) var skin := DEFAULT_SKIN
## Hair, brows and beard (the rig's hair_tones index).
@export_range(0, 10) var hair_color := 0
## Men only (women always have none).
@export_range(0, 9) var facial_hair := 0
## Women only (men always have none).
@export_range(0, 10) var jewelry := 0
@export_range(0, 10) var jewelry_color := 0
@export_range(0, 10) var eye_color := 0
@export_range(0, 4) var markings := 0
@export_range(0, 10) var marking_color := 0
@export_range(0, 10) var clothes_color := 0
@export_range(0, 11) var armor_dye := 0
## The colors picked with "Custom color", by color part (COLOR_PARTS): a part
## whose value is one past its named choices draws the color kept here.
var custom := {}
## The family color the family sash is dyed (docs/design/art-style.md, Family color): view data only, never saved
## with the look (it is the account's, FamilyColor) and never read by the sim. Alpha 0 draws no sash.
var family := Color(1, 1, 1, 0)


func to_dict() -> Dictionary:
	return {"sex": sex, "face": face, "hair": hair, "skin": skin, "hair_color": hair_color,
		"facial_hair": facial_hair, "eye_color": eye_color, "markings": markings, "marking_color": marking_color,
		"clothes_color": clothes_color, "armor_dye": armor_dye, "jewelry": jewelry, "jewelry_color": jewelry_color,
		"custom": custom.duplicate()}


## A look from to_dict's data; anything out of range falls back to the first
## choice (or the default skin), so a saved or received look always draws.
static func from_dict(d: Dictionary, skins: int) -> Appearance:
	var a := Appearance.new()
	a.sex = _pick(d.get("sex", 0), SEX_NAMES.size(), 0)
	a.face = _pick(d.get("face", 0), FACE_NAMES[a.sex].size(), 0)
	a.hair = _pick(d.get("hair", 0), HAIR_NAMES[a.sex].size(), 0)
	a.skin = _pick(d.get("skin", DEFAULT_SKIN), skins + 1, DEFAULT_SKIN)
	a.hair_color = _pick(d.get("hair_color", 0), HAIR_COLOR_NAMES.size() + 1, 0)
	a.facial_hair = _pick(d.get("facial_hair", 0), FACIAL_HAIR_NAMES.size(), 0) if a.sex == 0 else 0
	a.jewelry = _pick(d.get("jewelry", 0), JEWELRY_NAMES.size(), 0) if a.sex == 1 else 0
	a.jewelry_color = _pick(d.get("jewelry_color", 0), JEWELRY_COLOR_NAMES.size() + 1, 0)
	a.eye_color = _pick(d.get("eye_color", 0), EYE_COLOR_NAMES.size() + 1, 0)
	a.markings = _pick(d.get("markings", 0), MARKING_NAMES.size(), 0)
	a.marking_color = _pick(d.get("marking_color", 0), MARKING_COLOR_NAMES.size() + 1, 0)
	a.clothes_color = _pick(d.get("clothes_color", 0), CLOTHES_COLOR_NAMES.size() + 1, 0)
	a.armor_dye = _pick(d.get("armor_dye", 0), ARMOR_DYE_NAMES.size() + 1, 0)
	var saved: Variant = d.get("custom", {})
	if saved is Dictionary:
		for part in COLOR_PARTS:
			if saved.has(part) and saved[part] is String and Color.html_is_valid(saved[part]):
				a.custom[part] = saved[part]
	if not d.has("markings"):
		a._from_old_faces()
	return a


## Looks saved before facial hair and markings were their own choices
## (2026-10-24): the old faces that had a beard, a moustache, a scar,
## freckles or war paint get them as choices, on the nearest face.
func _from_old_faces() -> void:
	# Old face -> [new face, facial hair, markings], per sex.
	var old: Dictionary = [
		{1: [0, 2, 0], 2: [2, 0, 1], 3: [1, 3, 0], 4: [3, 0, 0]},
		{2: [0, 0, 1], 3: [1, 0, 2], 4: [0, 0, 3]},
	][sex]
	if old.has(face):
		var to: Array = old[face]
		face = to[0]
		facial_hair = to[1]
		markings = to[2]


static func _pick(value: Variant, count: int, fallback: int) -> int:
	var v := int(value) if value is int or value is float else fallback
	return v if v >= 0 and v < count else fallback


## Whether the marking color shows on the current marking.
func marking_takes_color() -> bool:
	return markings >= FIRST_COLORED_MARKING


## How many named choices a color part has (the custom color is the next).
func named_count(part: String, skins: int) -> int:
	match part:
		"skin": return skins
		"hair_color": return HAIR_COLOR_NAMES.size()
		"eye_color": return EYE_COLOR_NAMES.size()
		"marking_color": return MARKING_COLOR_NAMES.size()
		"clothes_color": return CLOTHES_COLOR_NAMES.size()
		"armor_dye": return ARMOR_DYE_NAMES.size()
		"jewelry_color": return JEWELRY_COLOR_NAMES.size()
	return 0


## Whether the color part shows its custom color.
func is_custom(part: String, skins: int) -> bool:
	return int(get(part)) >= named_count(part, skins) and custom.has(part)


func custom_color(part: String) -> Color:
	return Color.html(custom.get(part, "#ffffff"))


## Makes `color` the part's custom color and picks it.
func set_custom(part: String, color: Color, skins: int) -> void:
	custom[part] = "#" + color.to_html(false)
	set(part, named_count(part, skins))


func face_name() -> String:
	return FACE_NAMES[sex][face]


func hair_name() -> String:
	return HAIR_NAMES[sex][hair]
