class_name SkillOffers
extends RefCounted
## Picks the Skills offered at a level-up (see docs/design/skills.md).
##
## Every Skill of the kind the character doesn't know yet gets a weight: the
## character's points in the stats the Skill requires, added up (Str 20 and
## Int 5 give a Str / Int Skill a weight of 25, a Str Skill 20, a Spirit
## Skill 0). Skills whose requirements the character meets come first; the
## others with a weight above 0 only fill the offer when too few qualify.
## Going down the list, each Skill takes the next `weight` numbers (a first
## Skill of weight 20 takes 1 to 20, a second of weight 10 takes 21 to 30,
## ...), a number from 1 to the total is rolled, and the Skill holding it is
## offered. The roll repeats without that Skill until the offer is full.


## The character's points in the stats `skill` requires, added up.
static func weight(skill: ActionData, s: FighterStats) -> int:
	var total := 0
	if skill.requires_strength > 0:
		total += s.strength
	if skill.requires_intelligence > 0:
		total += s.intelligence
	if skill.requires_precision > 0:
		total += s.precision
	if skill.requires_spirit > 0:
		total += s.spirit
	if skill.requires_dexterity > 0:
		total += s.dexterity
	return total


## The Skills that can be offered, as two lists in pool order: [those whose
## requirements are met, the other ones with a weight above 0]. Known Skills
## are left out.
static func candidates(pool: Array[ActionData], s: FighterStats, known: Array[ActionData]) -> Array:
	var met: Array[ActionData] = []
	var rest: Array[ActionData] = []
	for skill in pool:
		if skill == null or skill in known or weight(skill, s) <= 0:
			continue
		if skill.requirements_met(s):
			met.append(skill)
		else:
			rest.append(skill)
	return [met, rest]


## Up to `count` different Skills from `pool` (see the top of this file).
static func roll(pool: Array[ActionData], s: FighterStats, known: Array[ActionData], count: int,
		rng: RandomNumberGenerator) -> Array[ActionData]:
	var lists := candidates(pool, s, known)
	var out: Array[ActionData] = []
	for list: Array[ActionData] in lists:
		while out.size() < count and not list.is_empty():
			var i := pick(list, s, rng)
			out.append(list[i])
			list.remove_at(i)
	return out


## One weighted roll over `list`: the index of the Skill whose range holds a
## number from 1 to the sum of the weights.
static func pick(list: Array[ActionData], s: FighterStats, rng: RandomNumberGenerator) -> int:
	var total := 0
	for skill in list:
		total += weight(skill, s)
	return index_of_roll(list, s, rng.randi_range(1, total))


## The index of the Skill whose range holds `number` (1 to the total).
static func index_of_roll(list: Array[ActionData], s: FighterStats, number: int) -> int:
	var top := 0
	for i in list.size():
		top += weight(list[i], s)
		if number <= top:
			return i
	return list.size() - 1

