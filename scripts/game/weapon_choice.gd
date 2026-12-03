class_name WeaponChoice
extends RefCounted
## Weapon customization (decided 2026-11-03, docs/design/weapon-customization.md):
## each main hand family has 3 Combo enders and 3 Uniques (WeaponMoveSet); a
## character equips one of each at the Weapon Master. Since 2026-12-03 every
## move is open from the start (mastery, its points and ranks were removed):
## the Weapon Master is only a picker. With nothing picked the weapon plays
## exactly as before: a new player never has to open any of this.

const INDEX: WeaponMoveIndex = preload("res://data/weapon_moves/index.tres")

static func sets() -> Array[WeaponMoveSet]:
	var out: Array[WeaponMoveSet] = []
	for s in INDEX.sets:
		if s is WeaponMoveSet:
			out.append(s)
	return out


## The move set of weapon `w`'s family, or null (Fists, off hands, soldier gear).
static func set_for(w: WeaponData) -> WeaponMoveSet:
	if w == null:
		return null
	for s in sets():
		if s.fits(w):
			return s
	return null


static func set_by_family(family: StringName) -> WeaponMoveSet:
	for s in sets():
		if s.family == family:
			return s
	return null


## The main hand the character wears (the first weapon slot).
static func main_hand(sheet: CharacterSheet) -> WeaponData:
	if sheet == null or sheet.weapons.is_empty():
		return null
	return sheet.weapons[0]


## The picked [ender, Unique] for the family, each 0 (the default) when
## nothing is picked or the saved index is out of range.
static func picks(sheet: CharacterSheet, ms: WeaponMoveSet) -> Array[int]:
	var out: Array[int] = [0, 0]
	if sheet == null or ms == null:
		return out
	var saved = sheet.weapon_picks.get(String(ms.family), [])
	if saved is Array and saved.size() >= 2:
		var e := int(saved[0])
		var u := int(saved[1])
		if e > 0 and e < ms.enders.size():
			out[0] = e
		if u > 0 and u < ms.uniques.size():
			out[1] = u
	return out


## Equips ender or Unique `i` of `kind` for the family (false when out of range).
static func pick(sheet: CharacterSheet, ms: WeaponMoveSet, kind: StringName, i: int) -> bool:
	if sheet == null or ms == null or i < 0:
		return false
	if i >= (ms.enders.size() if kind == &"ender" else ms.uniques.size()):
		return false
	var now := picks(sheet, ms)
	if kind == &"ender":
		now[0] = i
	else:
		now[1] = i
	if now[0] == 0 and now[1] == 0:
		sheet.weapon_picks.erase(String(ms.family))
	else:
		sheet.weapon_picks[String(ms.family)] = [now[0], now[1]]
	return true


## The picked moves baked into a copy of the main hand of `s` (a fighter built
## from `sheet`): its heavy (the Combo's third hit) and its Unique. Nothing
## picked: the weapon stays as it is. The sim reads the copy like any weapon.
static func bake(s: FighterStats, sheet: CharacterSheet) -> void:
	if s == null or s.weapon == null:
		return
	var ms := set_for(s.weapon)
	if ms == null:
		return
	var p := picks(sheet, ms)
	if p[0] == 0 and p[1] == 0:
		return
	s.weapon = WeaponPicks.baked(s.weapon, p[0], p[1])
