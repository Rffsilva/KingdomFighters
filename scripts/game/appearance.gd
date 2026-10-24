class_name Appearance
extends Resource
## How a character looks, picked in the character creator: sex, face, hair
## style, hair color and skin color. Art only: the sim never reads it (a fighter's
## FighterStats.appearance carries it to the painter). The art for each face
## and hair style is made by tools/lowpoly/looks.py, in the order of the
## names below; skin colors are the rig's skin_tones.

const SEX_NAMES := ["Male", "Female"]
## Faces and hair styles per sex, in art order (head_<face>, hair_<hair>).
const FACE_NAMES := [
	["Stern", "Bearded", "Scarred", "Moustache", "Young"],
	["Fierce", "Gentle", "Scarred", "Freckled", "War paint"],
]
const HAIR_NAMES := [
	["Spiky", "Cropped", "Long", "Mohawk", "Shaved"],
	["Long", "Ponytail", "Bob", "Bun", "Braids"],
]
## The hair colors' names, in the order of the rig's hair_tones.
const HAIR_COLOR_NAMES := ["Black", "Dark brown", "Brown", "Chestnut", "Auburn", "Copper", "Golden blonde",
	"Ash blonde", "Grey", "White"]
## The skin color a character starts with (the rig's skin_tones index).
const DEFAULT_SKIN := 2

@export_range(0, 1) var sex := 0
@export_range(0, 4) var face := 0
@export_range(0, 4) var hair := 0
@export_range(0, 9) var skin := DEFAULT_SKIN
## Hair, brows and beard (the rig's hair_tones index).
@export_range(0, 9) var hair_color := 0


func to_dict() -> Dictionary:
	return {"sex": sex, "face": face, "hair": hair, "skin": skin, "hair_color": hair_color}


## A look from to_dict's data; anything out of range falls back to the first
## choice (or the default skin), so a saved or received look always draws.
static func from_dict(d: Dictionary, skins: int) -> Appearance:
	var a := Appearance.new()
	a.sex = _pick(d.get("sex", 0), SEX_NAMES.size(), 0)
	a.face = _pick(d.get("face", 0), FACE_NAMES[a.sex].size(), 0)
	a.hair = _pick(d.get("hair", 0), HAIR_NAMES[a.sex].size(), 0)
	a.skin = _pick(d.get("skin", DEFAULT_SKIN), skins, DEFAULT_SKIN)
	a.hair_color = _pick(d.get("hair_color", 0), HAIR_COLOR_NAMES.size(), 0)
	return a


static func _pick(value: Variant, count: int, fallback: int) -> int:
	var v := int(value) if value is int or value is float else fallback
	return v if v >= 0 and v < count else fallback


func face_name() -> String:
	return FACE_NAMES[sex][face]


func hair_name() -> String:
	return HAIR_NAMES[sex][hair]
