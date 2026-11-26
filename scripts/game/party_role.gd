class_name PartyRole
extends RefCounted
## A fighter's role icon (docs/design/roles-and-stats.md, Threat and roles), read from the loadout and never
## picked: a shield in hand is a tank; any Skill that heals, with Spirit the top stat, a healer; the rest deal
## damage. View only: the sim never reads it.

enum Role { DAMAGE, TANK, HEALER }

const ICON_KEYS := {Role.DAMAGE: &"role_damage", Role.TANK: &"role_tank", Role.HEALER: &"role_healer"}


static func role_of(s: FighterStats) -> Role:
	if s == null:
		return Role.DAMAGE
	if s.shield_off_hand() != null or (s.weapon != null and s.weapon.is_shield):
		return Role.TANK
	if _heals(s) and s.spirit > 0 and s.spirit >= maxi(s.strength, maxi(s.intelligence, s.dexterity)):
		return Role.HEALER
	return Role.DAMAGE


static func _heals(s: FighterStats) -> bool:
	for a in s.specials_of() + s.supers_of():
		if a != null and (a.heal > 0 or (a.projectile != null and a.projectile.heal_pulse > 0)):
			return true
	return false


static func icon(role: Role) -> Texture2D:
	return ItemIcons.menu_texture(ICON_KEYS[role])


static func word(role: Role) -> String:
	return ["Damage", "Tank", "Healer"][role]
