class_name SkillOffers
extends RefCounted
## Picks the Skills offered at a level-up (see docs/design/skills.md): a
## raffle (decided 2026-10-18).
##
## Every Skill of the kind the character doesn't know yet gets raffle
## tickets: the character's points in the stats the Skill requires, added up,
## minus `offer_missing_point_penalty` (2) for every point the character is
## short of its requirements (all its required stats added up). With Int 21,
## an Int 10 Skill gets 21 tickets and an Int 30 Skill 21 - 9 × 2 = 3. A Skill
## more than `offer_lookahead_points` (9) short, or with no tickets left, can't
## be drawn. A Skill with no requirements (the Neutral body Skills) always gets
## `free_skill_weight` (1). A Skill learned before its requirements are met is
## locked until they are (CharacterSheet.usable).
## Going down the list, each Skill takes the next `weight` numbers (a first
## Skill of weight 20 takes 1 to 20, a second of weight 10 takes 21 to 30,
## ...), a number from 1 to the total is drawn, and the Skill holding it is
## offered. The draw repeats without that Skill until the offer is full.
## A Skill whose purpose (SkillPurposes) none of the known Skills has takes
## `offer_new_purpose_percent` of its tickets (150: a kit gets variety).
## `rules` default to StatRules' defaults.


## The stat points `s` is short of `skill`'s requirements, added up.
static func missing_points(skill: ActionData, s: FighterStats) -> int:
	return (maxi(0, skill.requires_strength - s.strength) + maxi(0, skill.requires_intelligence - s.intelligence)
		+ maxi(0, skill.requires_precision - s.precision) + maxi(0, skill.requires_spirit - s.spirit)
		+ maxi(0, skill.requires_dexterity - s.dexterity))


## `skill`'s raffle tickets (0 when it can't be drawn): the character's points
## in the stats it requires, minus the penalty per missing point; a Skill that
## requires nothing gets `rules.free_skill_weight`.
static func weight(skill: ActionData, s: FighterStats, rules: StatRules = null) -> int:
	if rules == null:
		rules = StatRules.new()
	if not skill.has_requirements():
		return rules.free_skill_weight
	var missing := missing_points(skill, s)
	if missing > rules.offer_lookahead_points:
		return 0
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
	return maxi(0, total - missing * rules.offer_missing_point_penalty)


## The Skills that can be drawn, in pool order: those with tickets. Known
## Skills are left out.
static func candidates(pool: Array[ActionData], s: FighterStats, known: Array[ActionData],
		rules: StatRules = null) -> Array[ActionData]:
	var out: Array[ActionData] = []
	for skill in pool:
		if skill != null and skill not in known and weight(skill, s, rules) > 0:
			out.append(skill)
	return out


## Up to `count` different Skills from `pool` (see the top of this file).
static func roll(pool: Array[ActionData], s: FighterStats, known: Array[ActionData], count: int,
		rng: RandomNumberGenerator, rules: StatRules = null) -> Array[ActionData]:
	var list := candidates(pool, s, known, rules)
	var seen := purposes_of(known)
	var out: Array[ActionData] = []
	while out.size() < count and not list.is_empty():
		var i := pick(list, s, rng, rules, seen)
		out.append(list[i])
		list.remove_at(i)
	return out


## The purposes the Skills in `known` have, as a set of ids.
static func purposes_of(known: Array[ActionData]) -> Dictionary:
	var out := {}
	for skill in known:
		var id := SkillPurposes.id_for(skill)
		if id != "":
			out[id] = true
	return out


## `skill`'s raffle tickets when `seen` holds the purposes already known: its
## weight, more if its purpose is new to the character.
static func tickets(skill: ActionData, s: FighterStats, rules: StatRules = null, seen: Dictionary = {}) -> int:
	if rules == null:
		rules = StatRules.new()
	var w := weight(skill, s, rules)
	var id := SkillPurposes.id_for(skill)
	if w > 0 and id != "" and not seen.has(id):
		return maxi(w, w * rules.offer_new_purpose_percent / 100)
	return w


## One weighted roll over `list`: the index of the Skill whose range holds a
## number from 1 to the sum of the tickets.
static func pick(list: Array[ActionData], s: FighterStats, rng: RandomNumberGenerator,
		rules: StatRules = null, seen: Dictionary = {}) -> int:
	var total := 0
	for skill in list:
		total += tickets(skill, s, rules, seen)
	return index_of_roll(list, s, rng.randi_range(1, total), rules, seen)


## The index of the Skill whose range holds `number` (1 to the total).
static func index_of_roll(list: Array[ActionData], s: FighterStats, number: int, rules: StatRules = null,
		seen: Dictionary = {}) -> int:
	var top := 0
	for i in list.size():
		top += tickets(list[i], s, rules, seen)
		if number <= top:
			return i
	return list.size() - 1

