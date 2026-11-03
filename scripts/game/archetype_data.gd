class_name ArchetypeData
extends Resource
## An archetype a new character starts as (decided 2026-10-25): it spends
## level 1's stat points and gives the starting gear, and the character's
## chest starts empty. Nothing else is locked in: stats and weapons decide
## what the character becomes. The 10 are listed in data/archetypes/all.tres.

@export var id: StringName
@export var display_name: String
## One line for the creator's archetype page.
@export_multiline var description: String
## Level 1's stat points, in CharacterSheet.STAT_KEYS order: 6 in a pure
## archetype's stat, 3 in each of a hybrid's two.
@export var starting_stats: Array[int] = [0, 0, 0, 0, 0, 0, 0]
## The recommended build (2026-11-02, Proposed): how the Recommended button and
## Auto-spend share a level's stat points, as weights in CharacterSheet.STAT_KEYS
## order (the stats stay as close to these shares as the points allow); the
## offer cards star the Skill whose required stats weigh most here.
## See `RecommendedBuild`. Empty: a share to every stat.
@export var recommended_stats: Array[int] = []
## Starting weapons: main hand and off hand (null = empty).
@export var weapons: Array[WeaponData] = [null, null]
## The weapon whose icon stands for the archetype, when it is not the starting
## main hand (the Ranger starts with knives but is shown by a bow). Null = the
## first starting weapon.
@export var icon_weapon: WeaponData
## Starting armor by ArmorData.Slot (helm, gloves, chest, pants). Until each
## archetype has its tier 1 set, the Light tier of its armor type stands in.
@export var armor: Array[ArmorData] = [null, null, null, null]

## The starter shelf: the Skills a new character's fixed kit comes from
## (`fixed_kit`: 2 of the Specials and the first Super) (tools/gen_starter_kits.py). They ignore
## their stat requirements (CharacterSheet.starter); the Supers are 1-bar
## Neutral body Skills, which have none.
@export var starter_specials: Array[ActionData] = []
@export var starter_supers: Array[ActionData] = []


## The shelf of `kind`.
func shelf(kind: int) -> Array[ActionData]:
	return [starter_specials, starter_supers][kind]


## The fixed starting kit (skill rework 2 step 3, 2026-11-03): the first 2
## Specials of the shelf the weapons in `hands` (CharacterSheet.hands) can use,
## then any others to fill, and the first Super. Specials, Specials, Super.
func fixed_kit(hands: Array = []) -> Array[ActionData]:
	var out: Array[ActionData] = []
	for usable_only in [true, false]:
		for s in starter_specials:
			if out.size() < 2 and s not in out and (not usable_only or hands.is_empty() or CharacterSheet.usable(s, hands)):
				out.append(s)
	while out.size() < 2:
		out.append(null)
	out.append(starter_supers[0] if not starter_supers.is_empty() else null)
	return out


## Every starting item: weapons (the archetype's, or `picked` ones), then
## armor, without empties. The same weapon in both hands is two pieces (two
## copies), so gems or unequipping one hand leave the other alone.
func starting_gear(picked: Array[WeaponData] = []) -> Array[Resource]:
	var out: Array[Resource] = []
	for item in (picked if picked.size() == 2 else weapons) + armor:
		if item:
			out.append(item)
	return out


## Whether a new character of this archetype meets `w`'s requirement with its
## starting stat points.
func can_start_with(w: WeaponData, in_off_hand := false) -> bool:
	for key in w.required_stats():
		if starting_stats[CharacterSheet.STAT_KEYS.find(key)] < w.requirement_in(in_off_hand):
			return false
	return true


## The weapons a new character can start with in one hand (2026-10-28): the
## tier 1 weapons (`pool`, e.g. the training catalog's) whose requirement the
## starting stats meet. Hybrids get their pure parents' off hands too, since an
## off hand needs half of a main hand's requirement.
func starting_weapons(pool: Array[WeaponData], off_hand: bool) -> Array[WeaponData]:
	var out: Array[WeaponData] = []
	for w in pool:
		if w.tier != 1 or w.soldier_unit != &"":
			continue
		# The off hand also takes a one-handed weapon (it parries), for half its requirement.
		if off_hand and w.can_off_hand():
			if can_start_with(w, true):
				out.append(w)
		elif w.is_off_hand() == off_hand and can_start_with(w):
			out.append(w)
	return out
