class_name SkillTags
extends RefCounted
## A Skill's tags (docs/design/skill-upgrades.md): its element, how it travels
## (Projectile, Area, Dash) and any tag its upgrades added. Two equipped Skills
## sharing a tag resonate (SkillUpgrades.resonance). Read from the Skill's
## data; nothing is stored.

const LOOKS: EffectLooks = preload("res://art/style/effects.tres")
## A forward or backward travel at least this long makes a Skill a Dash (the
## same 90 px as the Mobility purpose).
const DASH_DISTANCE := 90


## The tag of `skill`'s damage type (Fire, Ice, Blade, ...), "" for none.
static func element_of(skill: ActionData) -> String:
	return SkillUpgrades.elements().get(str(LOOKS.damage_type(skill.id)), {}).get("tag", "")


## `skill`'s tags, in a stable order: the element, then Projectile, Area and
## Dash, then those `added` (an upgrade's) it hadn't got.
static func of(skill: ActionData, added: Array = []) -> Array[String]:
	var out: Array[String] = []
	var element := element_of(skill)
	if element != "":
		out.append(element)
	if skill.projectile != null:
		out.append("Projectile")
	if skill.area_radius > 0:
		out.append("Area")
	if skill.move_distance >= DASH_DISTANCE:
		out.append("Dash")
	for tag in added:
		if str(tag) not in out:
			out.append(str(tag))
	return out
