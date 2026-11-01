class_name SurvivorCards
extends RefCounted
## The cards of a Kingdom Survivors run level (docs/design/survivors.md): learn
## a Special, upgrade a carried Skill, train a stat, Magnet or Second Breath.
## Works on a copy of the character (`sheet`) that is never saved: what the
## cards give lasts for the run. `stats()` builds the fighter the run plays.

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
## The stats a card can train (Carry Weight only moves armor limits).
const TRAINED := [0, 1, 2, 3, 4, 6]
const STAT_TEXT := ["Power of Strength weapons and Skills, max Stamina", "Power of Intelligence weapons and spells, max Mana",
	"Power of Precision weapons, cheaper Stamina", "Power of Holy weapons and heals, the Super gauge",
	"Faster actions and longer dodges", "", "More max Health"]
## How often each kind of card is drawn, against the others: a kind is
## drawn first, then one of its cards.
const WEIGHTS := {"learn": 4, "upgrade": 4, "stat": 3, "magnet": 1, "heal": 1}

var config: SurvivorConfig
var rules: StatRules
## The run's copy of the character.
var sheet: CharacterSheet
## The Specials the run carries, in rotation order (unbaked).
var carried: Array[ActionData] = []
var rng := RandomNumberGenerator.new()


func _init(character: CharacterSheet, run_config: SurvivorConfig, seed_value: int) -> void:
	config = run_config
	rules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	sheet = CharacterSheet.from_dict(character.to_dict(true))
	rng.seed = seed_value
	var start := sheet.to_preset(CATALOG.presets, BASE)
	for a in start.specials:
		if a != null:
			carried.append(_source(a))


## The fighter the run plays: the character with what the cards gave, every
## carried Special (with its upgrades) in rotation.
func stats() -> FighterStats:
	var s := sheet.to_preset(CATALOG.presets, BASE)
	var specials: Array[ActionData] = []
	for a in carried:
		specials.append(SkillUpgrades.bake(a, sheet.upgrade_picks(a)))
	s.specials = specials
	s.special_slots = maxi(specials.size(), FighterStats.SPECIAL_SLOTS)
	s.refill_on_ko = false
	return s


## Up to config.cards different cards: {kind, title, text, ...}. `health_share`
## is the player's Health in percent of its max (Second Breath comes only when hurt).
func draw(pull_bonus_px: int, health_share: int) -> Array[Dictionary]:
	var pool := _candidates(pull_bonus_px, health_share)
	var out: Array[Dictionary] = []
	while out.size() < config.cards and not pool.is_empty():
		var kinds: Array[String] = []
		var total := 0
		for c in pool:
			if c.kind not in kinds:
				kinds.append(c.kind)
				total += int(WEIGHTS[c.kind])
		var roll := rng.randi_range(0, total - 1)
		var kind := kinds[0]
		for k in kinds:
			roll -= int(WEIGHTS[k])
			if roll < 0:
				kind = k
				break
		var of_kind := pool.filter(func(c): return c.kind == kind)
		var card: Dictionary = of_kind[rng.randi_range(0, of_kind.size() - 1)]
		out.append(card)
		# One card per Skill or stat in a draw.
		pool = pool.filter(func(c): return c.key != card.key)
	return out


func _candidates(pull_bonus_px: int, health_share: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var s := stats()
	var hands := CharacterSheet.hands(s)
	if carried.size() < config.max_specials:
		var known: Array[ActionData] = []
		known.assign(carried + sheet.specials)
		var usable: Array[ActionData] = []
		for a in SkillOffers.candidates(CATALOG.specials, s, known, rules):
			if CharacterSheet.usable(a, hands, s):
				usable.append(a)
		for a in SkillOffers.roll(usable, s, known, 2, rng, rules):
			out.append({"kind": "learn", "key": a.resource_path, "skill": a, "title": "Learn %s" % a.display_name,
				"text": a.description if a.description != "" else "A new Special for the rotation."})
	var skills: Array[ActionData] = []
	skills.assign(carried)
	for a in s.supers:
		if a:
			skills.append(_source(a))
	if s.ultimate:
		skills.append(_source(s.ultimate))
	for a in skills:
		if not sheet.knows(a):
			sheet.specials.append(a)
		var picks := sheet.upgrade_picks(a)
		if SkillUpgrades.finished(picks):
			continue
		for id in SkillUpgrades.choices(picks):
			var n := SkillUpgrades.node(a, id)
			if n.is_empty():
				continue
			out.append({"kind": "upgrade", "key": a.resource_path, "skill": a, "node": id,
				"title": "%s: %s" % [a.display_name, n.get("name", id)], "text": str(n.get("text", ""))})
	for k in TRAINED:
		out.append({"kind": "stat", "key": "stat%d" % k, "stat": k,
			"title": "+%d %s" % [config.stat_points, CharacterSheet.STAT_NAMES[k]], "text": STAT_TEXT[k]})
	if pull_bonus_px < config.magnet_step_px * 5:
		out.append({"kind": "magnet", "key": "magnet", "title": "Magnet",
			"text": "Soul shards fly to you from %d px farther." % config.magnet_step_px})
	if health_share < 70:
		out.append({"kind": "heal", "key": "heal", "title": "Second Breath",
			"text": "Heal %d%% of your max Health." % config.heal_percent})
	return out


## Applies `card` to the run's character. Returns whether the fighter's
## stats changed (learn, upgrade, stat): the run then plays `stats()`.
func apply(card: Dictionary) -> bool:
	match card.kind:
		"learn":
			var a: ActionData = card.skill
			carried.append(a)
			if not sheet.knows(a):
				sheet.specials.append(a)
			return true
		"upgrade":
			var a: ActionData = card.skill
			if not sheet.knows(a):
				sheet.specials.append(a)
			return sheet.pick_upgrade(a, card.node)
		"stat":
			sheet.stats[card.stat] += config.stat_points
			return true
	return false


## The Skill a baked copy was made from (or the Skill itself).
static func _source(a: ActionData) -> ActionData:
	if a.baked_from != "" and ResourceLoader.exists(a.baked_from):
		return load(a.baked_from)
	return a


## A character of archetype `archetype_id` at `level`, its points spent like
## its starting stats (two thirds on them, a third on Health), with its
## starter kit, in its tier 1 gear (from level 15, its archetype preset's):
## for tests and tools (tools/survivor_sim.gd).
static func sample_character(archetype_id: StringName, level: int) -> CharacterSheet:
	var a: ArchetypeData = load("res://data/archetypes/%s.tres" % archetype_id)
	var c := CharacterSheet.new()
	c.name = "Sample %s" % a.display_name
	c.start_as(a)
	var picks: Array[ActionData] = []
	for kind in [CharacterSheet.Kind.SPECIAL, CharacterSheet.Kind.SPECIAL, CharacterSheet.Kind.SUPER, CharacterSheet.Kind.ULTIMATE]:
		var shelf := a.shelf(kind)
		var pick: ActionData = null
		for s in shelf:
			if s not in picks:
				pick = s
				break
		picks.append(pick)
	c.start_kit(picks)
	var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
	c.level = clampi(level, 1, rules.max_level)
	var extra := (c.level - 1) * rules.stat_points_per_level
	var main := 0
	for k in a.starting_stats.size():
		main += a.starting_stats[k]
	var given := 0
	for k in a.starting_stats.size():
		if a.starting_stats[k] > 0 and main > 0:
			var share := extra * 2 / 3 * a.starting_stats[k] / main
			c.stats[k] += share
			given += share
	c.stats[6] += extra - given
	if c.level >= 15:
		# By then a character wears better than tier 1: the archetype preset's gear.
		c.weapons_chosen = false
		c.armor_chosen = false
	return c
