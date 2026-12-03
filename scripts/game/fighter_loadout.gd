extends RefCounted
## Small helpers shared by the Duel Pit, the character pages and the gear chest (moved here from the removed
## Versus mode, 2026-12-03): putting a preset's gear on a fighter, and naming a fighter's weapon.


## Puts a preset's weapons, armor, stats and Skills on a fighter.
static func dress(f: FighterStats, p: FighterStats) -> void:
	f.display_name = p.display_name
	f.appearance = p.appearance
	f.weapon = WeaponPicks.baked(p.weapon, p.ender_pick, p.unique_pick)
	f.helm = p.helm
	f.gloves = p.gloves
	f.chest = p.chest
	f.pants = p.pants
	f.specials = p.specials.duplicate()
	f.supers = p.supers.duplicate()
	f.level = p.level
	for key in [&"strength", &"intelligence", &"dexterity", &"spirit",
			&"carry_weight", &"vitality"]:
		f.set(key, p.get(key))
	f.learned_specials = p.learned_specials.duplicate()
	f.learned_supers = p.learned_supers.duplicate()


## The weapon's name ("Fists" with none).
static func loadout_name(p: FighterStats) -> String:
	var hands := PackedStringArray()
	for w in [p.main_hand()]:
		if w:
			hands.append(w.display_name)
	return " + ".join(hands) if not hands.is_empty() else "Fists"
