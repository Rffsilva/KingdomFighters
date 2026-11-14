class_name WeaponMastery
extends RefCounted
## Weapon customization (decided 2026-11-03, docs/design/weapon-customization.md):
## each main hand family has 3 Combo enders and 3 Uniques (WeaponMoveSet); a
## character equips one of each at the Weapon Master. The extras unlock with
## the family's **mastery**: points earned by landing the weapon's hits in
## dungeons, Survivor runs and the Duel Pit (a Combo hit 1, a Unique hit 3).
## With nothing picked the weapon plays exactly as before: a new player never
## has to open any of this. Numbers Proposed.

const INDEX: WeaponMoveIndex = preload("res://data/weapon_moves/index.tres")

## Points for each mastery rank (about 5, 15, 30 and 50 minutes of play with
## the weapon, at ~60 Combo hits a minute).
const RANKS: Array[int] = [300, 1000, 2200, 4000]
## Points a Combo hit and a Unique hit earn.
const COMBO_POINTS := 1
const UNIQUE_POINTS := 3
## What each rank unlocks, in order: [kind, index]. Rank 1 the second ender,
## rank 2 the second Unique, rank 3 the third ender, rank 4 the third Unique.
const UNLOCKS: Array = [[&"ender", 1], [&"unique", 1], [&"ender", 2], [&"unique", 2]]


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


static func points(sheet: CharacterSheet, ms: WeaponMoveSet) -> int:
	if sheet == null or ms == null:
		return 0
	return int(sheet.weapon_mastery.get(String(ms.family), 0))


## The mastery rank, 0 to RANKS.size().
static func rank(sheet: CharacterSheet, ms: WeaponMoveSet) -> int:
	var p := points(sheet, ms)
	var r := 0
	for need in RANKS:
		if p >= need:
			r += 1
	return r


## The rank that unlocks ender or Unique `i` (`kind` &"ender" or &"unique"):
## 0 for the default.
static func rank_needed(kind: StringName, i: int) -> int:
	if i <= 0:
		return 0
	for k in UNLOCKS.size():
		if UNLOCKS[k][0] == kind and UNLOCKS[k][1] == i:
			return k + 1
	return RANKS.size() + 1


static func unlocked(sheet: CharacterSheet, ms: WeaponMoveSet, kind: StringName, i: int) -> bool:
	return rank(sheet, ms) >= rank_needed(kind, i)


## The points the next rank needs (0 once every rank is earned).
static func next_rank_points(sheet: CharacterSheet, ms: WeaponMoveSet) -> int:
	var r := rank(sheet, ms)
	return RANKS[r] if r < RANKS.size() else 0


## The picked [ender, Unique] for the family, each 0 (the default) when the
## pick is not unlocked (any more).
static func picks(sheet: CharacterSheet, ms: WeaponMoveSet) -> Array[int]:
	var out: Array[int] = [0, 0]
	if sheet == null or ms == null:
		return out
	var saved = sheet.weapon_picks.get(String(ms.family), [])
	if saved is Array and saved.size() >= 2:
		var e := int(saved[0])
		var u := int(saved[1])
		if e > 0 and e < ms.enders.size() and unlocked(sheet, ms, &"ender", e):
			out[0] = e
		if u > 0 and u < ms.uniques.size() and unlocked(sheet, ms, &"unique", u):
			out[1] = u
	return out


## Equips ender or Unique `i` of `kind` for the family (if unlocked).
static func pick(sheet: CharacterSheet, ms: WeaponMoveSet, kind: StringName, i: int) -> bool:
	if sheet == null or ms == null or not unlocked(sheet, ms, kind, i):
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


## The Recommended set: the newest unlocked ender and Unique (they come later
## because they suit a player who has learned the weapon). Equally strong
## moves, so any pick is fine; this only saves a choice.
static func recommended(sheet: CharacterSheet, ms: WeaponMoveSet) -> Array[int]:
	var out: Array[int] = [0, 0]
	for i in ms.enders.size():
		if unlocked(sheet, ms, &"ender", i):
			out[0] = i
	for i in ms.uniques.size():
		if unlocked(sheet, ms, &"unique", i):
			out[1] = i
	return out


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


## The ids of the hits that earn mastery with weapon `w`: its light and
## medium, and every ender and Unique of its family. {id: points}.
static func scoring_ids(w: WeaponData) -> Dictionary:
	var out := {}
	var ms := set_for(w)
	if ms == null:
		return out
	for a in [w.light_attack, w.medium_attack]:
		if a:
			out[a.id] = COMBO_POINTS
	for a in ms.enders:
		if a:
			out[(a as ActionData).id] = COMBO_POINTS
	for a in ms.uniques:
		if a:
			out[(a as ActionData).id] = UNIQUE_POINTS
	return out


## Counts fighter `me`'s hits in `events` (a sim step's) for `sheet`'s main
## hand. Returns the ranks newly earned (0 when none).
static func note_events(sheet: CharacterSheet, me: int, events: Array) -> int:
	var w := main_hand(sheet)
	var ms := set_for(w)
	if ms == null:
		return 0
	var ids := scoring_ids(w)
	var gained := 0
	for e in events:
		if e.get("type", "") != "hit" or e.get("attacker", -1) != me:
			continue
		gained += int(ids.get(e.get("action", &""), 0))
	if gained == 0:
		return 0
	var before := rank(sheet, ms)
	var key := String(ms.family)
	# The School of arms: a share more points, the part short of a whole point kept for next time.
	gained = YardPerks.boosted(gained, YardPerks.school_percent, sheet.quest_flags, "wm+%" + key)
	sheet.weapon_mastery[key] = int(sheet.weapon_mastery.get(key, 0)) + gained
	return rank(sheet, ms) - before


## The line a new rank shows in a fight: what it unlocked and where.
static func rank_line(sheet: CharacterSheet) -> String:
	var ms := set_for(main_hand(sheet))
	var r := rank(sheet, ms)
	var a := unlock_of(ms, r) if ms else null
	if a == null:
		return "Weapon mastery up"
	return "%s mastery %d: %s unlocked at the Weapon Master" % [ms.display_name, r, a.display_name]


## What rank `r` of `ms` unlocks: the move, or null.
static func unlock_of(ms: WeaponMoveSet, r: int) -> ActionData:
	if r < 1 or r > UNLOCKS.size():
		return null
	var u: Array = UNLOCKS[r - 1]
	return ms.ender(u[1]) if u[0] == &"ender" else ms.unique(u[1])
