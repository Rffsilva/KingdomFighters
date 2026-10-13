class_name ArtStyle
extends Resource
## The game's look as data: the palette, the effect colors of each damage type
## and the title font. Art only: the sim never reads this. Swapping this
## resource for another one restyles the arena, the HUD and the menus.
## See docs/design/art-style.md.

@export_group("World")
## Outlines, panel backgrounds, shadows.
@export var ink := Color("1a1418")
## Behind the arena.
@export var void_color := Color("120f16")
## Flagstones: three tones picked per tile.
@export var stone_dark := Color("221d27")
@export var stone := Color("29232e")
@export var stone_light := Color("302935")
## The golden light of grace: the light at the arena's center, the ritual
## circle, embers in the air, UI trim and the Special gauge.
@export var grace := Color("e8b84a")
@export var grace_dark := Color("8c6a2c")
@export var grace_pale := Color("f6e3a8")
## Parchment: the color of text.
@export var bone := Color("ecdfc4")

@export_group("Resources")
@export var health := Color("b8323a")
@export var stamina := Color("6f9a4a")
@export var mana := Color("4a7fd0")

@export_group("Fighters")
## The ring under each fighter: the player's, then the opponents'.
@export var team_colors: Array[Color] = [Color("e8b84a"), Color("b8323a")]
@export var parry := Color("8fd3e8")
@export var ko := Color("4a4450")

@export_group("Damage types")
## [glow, core] per damage type: projectiles, areas and auras of that type.
@export var damage_type_colors := {
	&"blunt": [Color("c8873a"), Color("f2d29a")],
	&"slash": [Color("d9dde4"), Color("ffffff")],
	&"pierce": [Color("e8d9b8"), Color("ffffff")],
	&"arcane": [Color("9b5cff"), Color("eadcff")],
	&"holy": [Color("f2c14e"), Color("fff6d8")],
	&"fire": [Color("ff6a2b"), Color("ffd27a")],
	&"nature": [Color("7fb83a"), Color("e2f5b0")],
	&"ice": [Color("7fd8e8"), Color("f0fdff")],
	&"sacred": [Color("e88aa8"), Color("fff0f5")],
	&"lightning": [Color("6fa8ff"), Color("f4f9ff")],
}

@export_group("Type")
## Titles, names, big numbers. Body text keeps the engine's default font.
@export var title_font: Font


## [glow, core] for a damage type, or Blunt's for an unknown one.
func type_colors(damage_type: StringName) -> Array:
	return damage_type_colors.get(damage_type, damage_type_colors[&"blunt"])
