class_name SkillOffers
extends RefCounted
## Picks the Skills offered at a level-up (see docs/design/skills.md).
##
## Every Skill of the kind the character doesn't know yet gets a weight: the
## character's points in the stats the Skill requires, added up (Str 20 and
## Int 5 give a Str / Int Skill a weight of 25, a Str Skill 20, a Spirit
## Skill 0). A Skill with no requirements (the Neutral body Skills) always
## weighs StatRules.free_skill_weight (1). Only Skills whose requirements the
## character meets are offered (decided 2026-10-16), so an offer can hold
## fewer Skills, or none. `rules` default to StatRules' defaults.
## Going down the list, each Skill takes the next `weight` numbers (a first
## Skill of weight 20 takes 1 to 20, a second of weight 10 takes 21 to 30,
## ...), a number from 1 to the total is rolled, and the Skill holding it is
## offered. The roll repeats without that Skill until the offer is full.


## The character's points in the stats `skill` requires, added up; a Skill
## that requires nothing weighs `rules.free_skill_weight`.
static func weight(skill: ActionData, s: FighterStats, rules: StatRules = null) -> int:
	if not skill.has_requirements():
		return rules.free_skill_weight if rules else StatRules.new().free_skill_weight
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


## The Skills that can be offered, in pool order: those whose requirements
## the character meets, with a weight above 0. Known Skills are left out.
static func candidates(pool: Array[ActionData], s: FighterStats, known: Array[ActionData],
		rules: StatRules = null) -> Array[ActionData]:
	var met: Array[ActionData] = []
	for skill in pool:
		if skill == null or skill in known or weight(skill, s, rules) <= 0:
			continue
		if skill.requirements_met(s):
			met.append(skill)
	return met


## Up to `count` different Skills from `pool` (see the top of this file).
static func roll(pool: Array[ActionData], s: FighterStats, known: Array[ActionData], count: int,
		rng: RandomNumberGenerator, rules: StatRules = null) -> Array[ActionData]:
	var list := candidates(pool, s, known, rules)
	var out: Array[ActionData] = []
	while out.size() < count and not list.is_empty():
		var i := pick(list, s, rng, rules)
		out.append(list[i])
		list.remove_at(i)
	return out


## One weighted roll over `list`: the index of the Skill whose range holds a
## number from 1 to the sum of the weights.
static func pick(list: Array[ActionData], s: FighterStats, rng: RandomNumberGenerator,
		rules: StatRules = null) -> int:
	var total := 0
	for skill in list:
		total += weight(skill, s, rules)
	return index_of_roll(list, s, rng.randi_range(1, total), rules)


## The index of the Skill whose range holds `number` (1 to the total).
static func index_of_roll(list: Array[ActionData], s: FighterStats, number: int, rules: StatRules = null) -> int:
	var top := 0
	for i in list.size():
		top += weight(list[i], s, rules)
		if number <= top:
			return i
	return list.size() - 1

