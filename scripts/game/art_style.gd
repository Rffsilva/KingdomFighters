class_name ArtStyle
extends Resource
## The game's look as data: the palette, the effect colors of each element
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
## circle, embers in the air, UI trim and the Super gauge.
@export var grace := Color("e8b84a")
@export var grace_dark := Color("8c6a2c")
@export var grace_pale := Color("f6e3a8")
## Parchment: the color of text.
@export var bone := Color("ecdfc4")

@export_group("Light and depth")
## One light for the whole world (art revamp, depth pass 2026-11-07): the
## fighters' models are lit from the upper left and in front
## (`tools/lowpoly/mesh.py` LIGHT), so every painter's shadows fall along
## `shadow_dir` (screen pixels per pixel of height: to the right and a little toward the
## camera, so a shadow peeks out beside its caster instead of hiding behind it)
## and every prop's lit side is the left, its shaded side the right. `Depth`
## draws with these.
@export var shadow_dir := Vector2(0.7, 0.2)
## How dark a cast shadow is at its foot (it fades toward its tip).
@export var shadow_alpha := 0.6
## How much a prop's lit side is lightened and its shaded side darkened.
@export var lit_side := 0.12
@export var shade_side := 0.28

@export_group("Resources")
@export var health := Color("b8323a")
@export var stamina := Color("6f9a4a")
@export var mana := Color("4a7fd0")
## Arcane armor's Barrier, over the Health bar.
@export var barrier := Color("b9a6f2")
## Delayed damage (Delayed damage): the end of the Health bar it will
## still take.
@export var staggered := Color("9a9298")

@export_group("Fighters")
## The ring under each fighter: the player's, then the opponents'.
@export var team_colors: Array[Color] = [Color("e8b84a"), Color("b8323a")]
## The 8 heraldic family colors an account's family sash is dyed (FamilyColor): crimson, azure, emerald, gold,
## violet, orange, teal, silver. Proposed, 2026-11-13.
@export var family_colors: Array[Color] = [Color("c23a3f"), Color("3f78d0"), Color("3f9a5a"), Color("e0b040"),
	Color("8a55c8"), Color("e07a30"), Color("38a6a0"), Color("c8ccd4")]
@export var parry := Color("8fd3e8")
## The red aura that grows with every Perfect parry in a row.
@export var parry_aura := Color("e0343c")
@export var parry_aura_core := Color("ffb3a0")
## Hyperarmor (the Barbarian's unique): the iron sheen over a fighter whose
## Skill goes through hits, and its hot rim.
@export var hyperarmor := Color("c9d2dc")
@export var hyperarmor_rim := Color("ff8a3d")
## Mark (the Ranger's unique): the hunter's sigil over a marked target.
@export var mark := Color("ffd23f")
@export var mark_core := Color("ff3b30")
## Familiars (the Wizard's unique): the spirit glow of a summoned animal.
@export var familiar_glow := Color("8fe3ff")
@export var familiar_eye := Color("fff7c2")
## The improved parry's flash (Throwing Weapons) and the magic parry's bubble
## (Catalysts). The holy block takes the holy element's colors.
@export var parry_flash := Color("ffd84a")
@export var parry_magic := Color("a66cff")
@export var ko := Color("4a4450")

@export_group("Damage types")
## [glow, core] per element: projectiles, areas and auras of that type.
@export var element_colors := {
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
	&"ki": [Color("3ec9a7"), Color("e6fff8")],
}

## [glow, core] a physical (blunt, slash, pierce) Skill of rung 2 and up takes from its user's archetype
## instead of near white (skill look pass 2026-11-12), from the archetypes' materials and colors in
## docs/design/art-style.md: Barbarian ochre and bone, Wizard violet, Ranger the red sash, Cleric gold,
## Gladiator bronze, Crusader flame, Druid moss, Assassin night blue, Scholar rose ink, Monk saffron.
@export var archetype_accents := {
	&"barbarian": [Color("b8742c"), Color("f4dcae")],
	&"wizard": [Color("8a5cf0"), Color("e6dcff")],
	&"ranger": [Color("d8433c"), Color("ffe6dc")],
	&"cleric": [Color("e8b83e"), Color("fff4d0")],
	&"gladiator": [Color("c98a3a"), Color("ffe2b0")],
	&"crusader": [Color("f05a22"), Color("ffe2a8")],
	&"druid": [Color("6aa83a"), Color("dcf2a6")],
	&"assassin": [Color("4c5ed8"), Color("dce4ff")],
	&"scholar": [Color("d8648e"), Color("ffe2ec")],
	&"monk": [Color("f09a1a"), Color("fff0c4")],
}

## Auras of buffs that aren't an element, [glow, core]: Rage (Enraged).
@export var buff_colors := {
	&"rage": [Color("b8323a"), Color("f6a48a")],
}

@export_group("Buff icons")
## Tint of each buff effect's icon (art/ui/buffs/), by BuffTiers effect.
@export var buff_icon_colors := {
	&"poise": Color("e8b84a"),
	&"cost": Color("f6e3a8"),
	&"move_speed": Color("ecdfc4"),
	&"action_speed": Color("8fd3e8"),
	&"hit_damage": Color("6fa8ff"),
	&"stamina": Color("8fc25e"),
	&"mana": Color("6f9ef0"),
}
## Arrows under a buff icon: up for a tier, down for a drawback.
@export var buff_up := Color("e8b84a")
@export var buff_down := Color("d0464e")

@export_group("Item icons")
## The frame of an item icon by rarity (Normal, Uncommon, Rare, Legendary).
@export var rarity_colors: Array[Color] = [Color("6e6a78"), Color("5fa0d8"), Color("e8b84a"), Color("f08a2e")]
## The tier pips under an icon, and the padlock of
## gear that is locked.
@export var tier_pip := Color("f6e3a8")
## Behind an icon: lighter than the ink, so dark gear still reads. The
## lighter lower half is the shelf the item sits on.
@export var icon_back := Color("373040")
@export var icon_shelf := Color("463e52")
@export var lock_color := Color("c9c2d0")

@export_group("Effects")
## Warm white for flashes and the bright center of impacts (never pure white).
@export var flash := Color("fff3dc")
## Swing smears: this much of the element's core color.
@export var trail_alpha := 0.5
## Arrows.
@export var fletching := Color("8c2a2e")
@export var arrowhead := Color("9aa0a8")
## Debug hitboxes (Training menu): active, and startup (outline).
@export var hitbox_active := Color(0.72, 0.2, 0.23, 0.45)
@export var hitbox_startup := Color(0.91, 0.72, 0.29, 0.9)
## The zone a boss's telegraphed move will hit, drawn while it winds up (the
## fill grows until the hit lands), and a bomb's blast ring.
@export var telegraph := Color(0.86, 0.2, 0.18, 1.0)
## The melee timing overlay (Settings): orange, so it never reads as damage red.
@export var timing := Color(1.0, 0.55, 0.1, 1.0)

@export_group("State tints")
## Sprite tints by state, multiplied over the art: keep them light and warm.
@export var tint_invulnerable := Color(1.0, 1.0, 1.0, 0.45)
## Hitstun during the hit freeze, then after it (a lighter tint).
@export var tint_hitstun := Color("f2a597")
@export var tint_hitstun_after := Color("f7ddd3")
@export var tint_blockstun := Color("bcd9ea")
@export var tint_startup := Color("fff1d6")
@export var tint_recovery := Color("dcd8e2")

@export_group("Castle courtyard")
## The keep's wall and the well: lit faces, faces in shade, the mortar.
@export var keep_light := Color("4a4252")
@export var keep_stone := Color("3a3341")
@export var keep_dark := Color("2a2430")
## Wood: the pen's fence, the doors and the gear chest.
@export var wood_light := Color("8a6444")
@export var wood := Color("6b4a32")
@export var wood_dark := Color("47301f")
## Iron: the chest's bands, the portcullis, torch brackets.
@export var iron := Color("5a5c66")
## The pen's packed earth, moss between the stones and the well's water.
@export var dirt := Color("4b3c2d")
@export var dirt_dark := Color("3d3125")
@export var moss := Color("3d4a2e")
@export var water := Color("1d3247")
## The bailey's turf, the trees' leaves (a lit and a shaded facet, the pines'
## darker needles) and hay (2026-11-04, the organic courtyard).
@export var grass := Color("36402a")
@export var leaf := Color("4f6a34")
@export var leaf_dark := Color("33472a")
@export var needle := Color("2c3f2c")
@export var hay := Color("b89a52")
## The keep's banners.
@export var banner := Color("8c2a2e")
## The three roof colors of the castle (courtyard look pass 2026-11-14): red tile for the keep and the towers, slate for
## the stone buildings, thatch for the timber ones; and the moat's lighter edge and ripples.
@export var roof_tile := Color("6e2226")
@export var roof_slate := Color("4d5563")
@export var roof_thatch := Color("a88c4a")
@export var water_light := Color("3c607e")

@export_group("Realm map")
## The painted realm map (2026-11-13): the parchment, its shaded edge and ink lines, and each land's tint by its
## race (race id -> colour). Held land wears `banner`, a waiting chest `grace`, a fight `telegraph`.
@export var realm_parchment := Color("c9b48a")
@export var realm_parchment_dark := Color("9c8660")
@export var realm_line := Color("4b3c2d")
@export var realm_land_colors := {
	&"goblin": Color("7d9a4e"), &"skeleton": Color("9a98a8"), &"orc": Color("9a6a42"),
	&"troll": Color("4a7a5e"), &"demon": Color("b85c38"), &"dragonkin": Color("7a6a8c"),
}

@export_group("Type")
## Titles, names, big numbers. Body text keeps the engine's default font.
@export var title_font: Font


## The frame color of rarity `rarity` (0 Normal, 1 Uncommon, 2 Rare, 3 Legendary).
func rarity_color(rarity: int) -> Color:
	return rarity_colors[clampi(rarity, 0, rarity_colors.size() - 1)]


## [glow, core] of a buff's aura: a buff color (Rage) or an element's.
func aura_colors(key: StringName) -> Array:
	return buff_colors.get(key, type_colors(key))


## [glow, core] for an element, or Blunt's for an unknown one.
func type_colors(element: StringName) -> Array:
	return element_colors.get(element, element_colors[&"blunt"])
