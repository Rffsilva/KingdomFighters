class_name LoadoutCheck
extends RefCounted
## The starter loadout check (first-hour streamlining): before a run, one line
## each on Weapon, Armor, Skills and Level, and a fix for what the game can
## put right by itself (an empty Skill slot, when a learned Skill of that kind
## waits unused; better gear waiting in the Armory, when the caller counted it
## with GearChest.better_waiting and wears it with equip_best_for). A bare main
## hand can only be put right in the Armory, and levels at the Trainer. Reads
## the character only; nothing is saved here.

## The check's lines: {label, ok, text, fixable}. `better_gear` is how many
## slots a better piece from the Armory would fill (0 when nobody counted).
static func report(sheet: CharacterSheet, better_gear := 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if sheet == null:
		return out
	var has_weapon: bool = sheet.weapons[0] != null
	out.append(_line("Weapon", has_weapon, "none in your main hand: open the Armory", false))
	var worn := 0
	for piece in sheet.armor:
		if piece != null:
			worn += 1
	out.append(_line("Armor", worn > 0, "none worn: open the Armory", false))
	if better_gear > 0:
		out.append(_line("Gear", false,
			"%d better piece%s in the Armory" % [better_gear, " waits" if better_gear == 1 else "s wait"], true))
	var empty := empty_slots(sheet)
	out.append(_line("Skills", empty.is_empty(),
		"%d slot%s empty with a Skill to put in" % [empty.size(), "" if empty.size() == 1 else "s"], true))
	out.append(_line("Level", not sheet.has_pending(),
		"stat points wait at the Trainer", false))
	return out


static func _line(label: String, ok: bool, problem: String, fixable: bool) -> Dictionary:
	return {"label": label, "ok": ok, "text": "ok" if ok else problem, "fixable": fixable and not ok}


## Whether anything is wrong.
static func has_problem(sheet: CharacterSheet, better_gear := 0) -> bool:
	for line in report(sheet, better_gear):
		if not line.ok:
			return true
	return false


## Whether something can be fixed by `fix`.
static func fixable(sheet: CharacterSheet, better_gear := 0) -> bool:
	return better_gear > 0 or not empty_slots(sheet).is_empty()


## "Weapon: ok   Armor: ok   Skills: ok   Level: ok", or what is wrong.
static func summary(sheet: CharacterSheet, better_gear := 0) -> String:
	var parts: Array[String] = []
	for line in report(sheet, better_gear):
		parts.append("%s: %s" % [line.label, line.text])
	return "   ".join(parts)


const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")


## The Skill slots (indexes into set_skills) that are empty, or hold a Skill the
## hands can't use, while a usable learned Skill of their kind is in no slot.
## Only a character that picked its Skills has such slots (until then the
## automatic loadout fills them).
static func empty_slots(sheet: CharacterSheet) -> Array[int]:
	var out: Array[int] = []
	out.assign(_plan(sheet).keys())
	return out


## Puts a usable learned Skill into each slot `empty_slots` names. Returns how many.
static func fix(sheet: CharacterSheet) -> int:
	var plan := _plan(sheet)
	for i in plan:
		sheet.set_skills[i] = plan[i]
	return plan.size()


## {slot index: the Skill that would fill it}.
static func _plan(sheet: CharacterSheet) -> Dictionary:
	var out := {}
	if sheet == null or not sheet.skills_chosen:
		return out
	var fighter := sheet.to_preset(CATALOG.presets, BASE)
	var in_hand := CharacterSheet.hands(fighter)
	var taken: Array = []
	var open: Array[int] = []
	for i in CharacterSheet.SET_SIZE:
		var kind: CharacterSheet.Kind = CharacterSheet.SET_KINDS[i]
		var a := sheet.set_skills[i]
		if a != null and a in sheet.learned(kind) and CharacterSheet.usable(a, in_hand, fighter):
			taken.append(a)
		else:
			open.append(i)
	for i in open:
		var kind: CharacterSheet.Kind = CharacterSheet.SET_KINDS[i]
		for s in sheet.learned(kind):
			if s not in taken and CharacterSheet.usable(s, in_hand, fighter):
				taken.append(s)
				out[i] = s
				break
	return out
