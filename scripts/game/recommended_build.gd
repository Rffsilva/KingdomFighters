class_name RecommendedBuild
extends RefCounted
## The recommended level-up (2026-11-02, Proposed): where an archetype's stat
## points go (`ArchetypeData.recommended_stats`, weights in
## CharacterSheet.STAT_KEYS order) and which offered Skill fits it. Used by the
## level-up page's Recommended button, the per character Auto-spend and the
## star on an offer card. Plain data in, plain data out: nothing is saved here.

const ARCHETYPES: ArchetypeList = preload("res://data/archetypes/all.tres")


## The weights of `archetype` (an id): its recommended stats, or an equal share
## to every stat for a character made before archetypes.
static func weights(archetype: StringName) -> Array[int]:
	var a := ARCHETYPES.find(archetype)
	var out: Array[int] = []
	if a != null:
		out.assign(a.recommended_stats)
	while out.size() < CharacterSheet.STAT_KEYS.size():
		out.append(0)
	if out.max() <= 0:
		out.fill(1)
	return out


## How `points` more points are spent on top of `stats`: the returned array
## (one number per stat) is what to add. Each point goes to the stat furthest
## below its share of the total, the first on a tie.
static func spread(stats: Array[int], points: int, weight: Array[int]) -> Array[int]:
	var add: Array[int] = []
	add.resize(stats.size())
	add.fill(0)
	var sum := 0
	for w in weight:
		sum += w
	if sum <= 0:
		return add
	var total := 0
	for s in stats:
		total += s
	for _i in maxi(points, 0):
		total += 1
		var best := -1
		var best_gap := -1
		for k in stats.size():
			var w: int = weight[k] if k < weight.size() else 0
			if w <= 0:
				continue
			# Its share of the new total minus what it holds, times the weight sum.
			var gap := w * total - sum * (stats[k] + add[k])
			if best < 0 or gap > best_gap:
				best = k
				best_gap = gap
		add[best] += 1
	return add


## How well `skill` fits the weights: the shares of the stats it requires,
## added up (0 for a Skill that requires nothing).
static func skill_fit(skill: ActionData, weight: Array[int]) -> int:
	var needs := [skill.requires_strength, skill.requires_intelligence, skill.requires_dexterity,
		skill.requires_spirit, skill.requires_speed]
	var fit := 0
	for k in needs.size():
		if needs[k] > 0 and k < weight.size():
			fit += weight[k]
	return fit


## The offered Skill that fits the archetype best and is not locked for
## `s`, or null when none fits (all Neutral).
static func starred(offer: Array[ActionData], s: FighterStats, archetype: StringName) -> ActionData:
	var weight := weights(archetype)
	var best: ActionData = null
	var best_fit := 0
	for skill in offer:
		if SkillOffers.missing_points(skill, s) > 0:
			continue
		var fit := skill_fit(skill, weight)
		if fit > best_fit:
			best = skill
			best_fit = fit
	return best
