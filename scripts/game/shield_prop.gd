class_name ShieldProp
extends RefCounted
## The shield a shield weapon carries (trinity step 4b): a view-only stand-in the painters hold in the off hand,
## made from the weapon's `shield_look` (the art id under art/weapons/). It has no moves and never reaches the sim.

static var _props := {}


## The prop for `weapon`'s shield, or null when it has none (not a shield weapon, a two-hander, no look).
static func of(weapon: WeaponData) -> WeaponData:
	if weapon == null or not weapon.shield or weapon.two_handed or weapon.shield_look == &"":
		return null
	if not _props.has(weapon.shield_look):
		var p := WeaponData.new()
		p.id = weapon.shield_look
		p.display_name = String(weapon.shield_look).capitalize()
		p.shield = true
		_props[weapon.shield_look] = p
	return _props[weapon.shield_look]
