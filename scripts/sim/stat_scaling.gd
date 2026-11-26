class_name StatScaling
extends Resource
## Which stats a weapon (or a Neutral Skill) names, with a weight each. Since the trinity rework (2026-11-26) the
## weights no longer grow damage (the school's stat does, StatRules.school_percent_permille): they name the stats the
## weapon needs (WeaponData.required_stats), size an off hand's effect (StatRules.off_hand_effect) and tell a
## Neutral Skill which stat grows it. Weights are in hundredths of a percent, as they were.
## The Speed stat is gone: Precision (`dexterity`) took its place.

@export var strength := 0
@export var intelligence := 0
@export var dexterity := 0
@export var spirit := 0


## The largest weight, in hundredths of a percent: the tier's strength of an
## off hand's effect (docs/design/combat-rework.md).
func top_weight() -> int:
	return maxi(maxi(strength, intelligence), maxi(dexterity, spirit))


## The wielder's points (before diminishing returns) in the stats this scaling names.
func points(s: FighterStats) -> int:
	var total := 0
	for pair in [[s.strength, strength], [s.intelligence, intelligence], [s.dexterity, dexterity], [s.spirit, spirit]]:
		if pair[1] != 0:
			total += pair[0]
	return total


## The wielder's best stat among those this scaling names, as its key ("" for none): the stat that grows a
## Neutral Skill. A tie goes to the wielder's higher points.
func best_stat(s: FighterStats) -> StringName:
	var best: StringName = &""
	var best_points := -1
	for key in [&"strength", &"intelligence", &"dexterity", &"spirit"]:
		if int(get(key)) > 0 and int(s.get(key)) > best_points:
			best = key
			best_points = int(s.get(key))
	return best
