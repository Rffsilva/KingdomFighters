class_name SurvivorCards
extends RefCounted
## The cards of a Survivor mode run level (docs/design/survivors.md): empower
## a carried Skill on one axis of the star chart, upgrade its tree, train a
## stat the character has, Magnet or Second Breath.
## Works on a copy of the character (`sheet`) that is never saved: what the
## cards give lasts for the run. `stats()` builds the fighter the run plays.

const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const BASE: FighterStats = preload("res://data/fighters/player.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
## The stats a card can train (Carry Weight only moves armor limits).
const TRAINED := [0, 1, 2, 3, 5]
const STAT_TEXT := ["More damage from Melee, more max poise and poise damage", "More damage from Spells, shorter Special cooldowns",
	"More damage from Ranged, a flat amplifier on all damage and healing, max Stamina",
	"More damage and healing from Incantations, the Super gauge", "", "More max Health"]
## How often each kind of card is drawn, against the others: a kind is
## drawn first, then one of its cards.
## The Empower slots of the weapon's own moves.
const COMBO := "combo"
const UNIQUE := "unique"
## Axes that mean nothing for a weapon move.
const NOT_FOR_WEAPONS := ["cost", "heal"]
const WEIGHTS := {"empower": 7, "upgrade": 3, "stat": 3, "magnet": 1, "heal": 1, "boon": 3, "evolve": 2}
## Run boons: not a Skill's, the whole fighter's. Their numbers are in
## SurvivorConfig; the sim reads them through FighterStats.move_speed,
## run_area_percent and run_recovery_percent.
const BOONS := [
	{"id": "speed", "name": "Fleet Foot", "text": "+%d%% movement speed"},
	{"id": "area", "name": "Broad Strokes", "text": "+%d%% radius on every area attack"},
	{"id": "recovery", "name": "Quickening", "text": "+%d%% faster Special recharge and Super gauge gain"},
]
## What an evolved Skill gains (SkillUpgrades.apply_fx).
const EVOLVE_FX := {"damage": 50, "range": 20, "span": 20, "cost": -20}
const STAT_OF_NAME := {"Str": 0, "Int": 1, "Prec": 2, "Spirit": 3}
## Empower cards: one per axis of the Skill star chart. `fx` is what one card
## adds (SkillUpgrades.apply_fx), `max` how many a Skill takes.
const EMPOWER := [
	{"axis": "damage", "name": "Power", "fx": {"damage": 15}, "max": 5, "text": "+15% damage"},
	{"axis": "cast", "name": "Haste", "fx": {"startup": -1, "recovery": -2}, "max": 4, "text": "Starts 1 frame sooner, recovers 2 sooner"},
	{"axis": "range", "name": "Reach", "fx": {"range": 15}, "max": 4, "text": "+15% range: reach, shot speed, seek range"},
	{"axis": "area", "name": "Spread", "fx": {"span": 15}, "max": 4, "text": "+15% area and blast size"},
	{"axis": "hitstun", "name": "Stagger", "fx": {"hitstun": 4}, "max": 4, "text": "Enemies stay stunned 4 frames longer"},
	{"axis": "poise", "name": "Breaker", "fx": {"poise": 1}, "max": 2, "text": "Breaks poise one step harder"},
	{"axis": "duration", "name": "Lingering", "fx": {"duration": 25}, "max": 4, "text": "+25% shots, zones and statuses last"},
	{"axis": "knock", "name": "Impact", "fx": {"knock": 30}, "max": 4, "text": "+30% knockback"},
	{"axis": "cost", "name": "Efficient", "fx": {"cost": -15}, "max": 4, "text": "Costs 15% less Super gauge, Specials recharge 15% sooner"},
	{"axis": "heal", "name": "Vital", "fx": {"heal": 20}, "max": 4, "text": "Heals 20% more"},
]

var config: SurvivorConfig
var rules: StatRules
## The run's copy of the character.
var sheet: CharacterSheet
## The Specials the run carries, in rotation order (unbaked).
var carried: Array[ActionData] = []
var rng := RandomNumberGenerator.new()
## Empower cards taken: Skill file -> axis -> count.
var empowered := {}
## Boon cards taken: boon id -> count.
var boons := {}
## Skills evolved (by file) and stat cards taken (stat -> count).
var evolved := {}
var trained := {}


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
		specials.append(_built(a))
	s.specials = specials
	var supers: Array[ActionData] = []
	for a in s.supers:
		supers.append(_built(_source(a)) if a else null)
	s.supers = supers
	_empower_weapon(s)
	s.move_speed = s.move_speed * (100 + config.speed_boon_percent * int(boons.get("speed", 0))) / 100
	s.run_area_percent = 100 + config.area_boon_percent * int(boons.get("area", 0))
	s.run_recovery_percent = 100 + config.recovery_boon_percent * int(boons.get("recovery", 0))
	s.special_slots = maxi(specials.size(), FighterStats.SPECIAL_SLOTS)
	s.refill_on_ko = false
	return s


# --- Saving (a party's rollback and late joiners) ---

## The cards' state as plain data: the character's copy, the Specials carried,
## the Empower cards taken and the random numbers' place.
func save() -> Dictionary:
	var paths: Array = []
	for a in carried:
		paths.append(a.resource_path)
	return {"sheet": sheet.to_dict(true), "carried": paths, "empowered": empowered.duplicate(true),
		"boons": boons.duplicate(), "evolved": evolved.duplicate(), "trained": trained.duplicate(), "rng": rng.state,
		"seed": rng.seed}


func load(state: Dictionary) -> void:
	sheet = CharacterSheet.from_dict(state.sheet)
	carried.clear()
	for path in state.carried:
		if ResourceLoader.exists(path):
			carried.append(ResourceLoader.load(path))
	empowered = state.empowered.duplicate(true)
	boons = state.get("boons", {}).duplicate()
	evolved = state.get("evolved", {}).duplicate()
	trained = state.get("trained", {}).duplicate()
	rng.seed = state.seed
	rng.state = state.rng


## A card as plain data (its Skill by file) and back.
static func card_to_dict(card: Dictionary) -> Dictionary:
	var out := card.duplicate()
	if card.has("skill"):
		out.erase("skill")
		out["skill_path"] = card.skill.data_path()
	return out


static func card_from_dict(d: Dictionary) -> Dictionary:
	var out := d.duplicate()
	if d.has("skill_path"):
		out.erase("skill_path")
		if d.skill_path != "" and ResourceLoader.exists(d.skill_path):
			out["skill"] = ResourceLoader.load(d.skill_path)
	return out


## `skill` (a file's Skill) with its upgrades and Empower cards baked in.
func _built(skill: ActionData) -> ActionData:
	var picks := sheet.upgrade_picks(skill)
	var fx := SkillUpgrades.fx_of(skill, picks)
	var taken: Dictionary = empowered.get(skill.data_path(), {})
	for e in EMPOWER:
		for k in int(taken.get(e.axis, 0)):
			SkillUpgrades.add_fx(fx, e.fx)
	if evolved.has(skill.data_path()):
		SkillUpgrades.add_fx(fx, EVOLVE_FX)
	if not skill.is_special:
		var mods := sheet.mod_picks(skill)
		SkillUpgrades.add_fx(fx, SuperMods.fx_of(skill, mods))
		picks = picks + mods.map(func(id): return "m:" + str(id))
	if fx.is_empty():
		return skill
	return SkillUpgrades.from_fx(skill, fx, picks)


## The weapon's moves with the Combo and Unique Empower cards baked in: the
## main hand is copied, its hits swapped for empowered copies.
func _empower_weapon(s: FighterStats) -> void:
	var w := s.weapon
	if w == null:
		return
	var combo := _fx_of_slot(COMBO)
	var unique := _fx_of_slot(UNIQUE)
	if combo.is_empty() and unique.is_empty():
		return
	w = w.duplicate()
	if not combo.is_empty():
		w.light_attack = _weapon_move(w.light_attack, combo)
		w.medium_attack = _weapon_move(w.medium_attack, combo)
		w.heavy_attack = _weapon_move(w.heavy_attack, combo)
	if not unique.is_empty():
		w.unique = _weapon_move(w.unique, unique)
	s.weapon = w


func _fx_of_slot(slot: String) -> Dictionary:
	var fx := {}
	var taken: Dictionary = empowered.get(slot, {})
	for e in EMPOWER:
		for k in int(taken.get(e.axis, 0)):
			SkillUpgrades.add_fx(fx, e.fx)
	return fx


## A weapon move with `fx` applied. Weapon hits deal a percent of the weapon's
## damage; a swing's cone widens with Spread; Stamina costs are free in a run.
static func _weapon_move(a: ActionData, fx: Dictionary) -> ActionData:
	if a == null:
		return null
	var rest := fx.duplicate()
	var damage := int(rest.get("damage", 0))
	rest.erase("damage")
	var out := SkillUpgrades._copy(a, rest, true)
	_weapon_extras(out, a, damage, int(fx.get("span", 0)), 0)
	return out


static func _weapon_extras(out: ActionData, src: ActionData, damage: int, span: int, depth: int) -> void:
	out.damage_percent = SkillUpgrades._pct(src.damage_percent, damage)
	if span != 0 and out.area_radius == 0 and src.cone_percent >= 0:
		var base := src.cone_percent if src.cone_percent != 0 else CONFIG.normal_cone_percent
		out.cone_percent = SkillUpgrades._pct(base, span)
	if out.next_action != null and src.next_action != null and depth < 4:
		_weapon_extras(out.next_action, src.next_action, damage, span, depth + 1)


## Whether Empower axis `axis` does anything to `a`.
static func _fits(a: ActionData, axis: String) -> bool:
	var attack := not a.no_hitbox and (a.damage > 0 or a.damage_percent > 0 or a.projectile != null)
	var p := a.projectile
	match axis:
		"damage":
			return attack
		"cast":
			return true
		"range":
			return a.reach > 0 or a.move_distance > 0 or (p != null and p.motion != ProjectileData.Motion.ORBIT)
		"area":
			return a.area_radius > 0 or a.half_width > 0 or (p != null and p.radius > 0)
		"hitstun":
			return a.hitstun > 0
		"poise":
			return attack and int(a.poise) < int(ActionData.Poise.SUPER)
		"duration":
			return a.hit_status != null or (p != null and p.lifetime > 0)
		"knock":
			return a.push_distance > 0
		"cost":
			return a.cooldown_ticks > 0 or a.is_gauge_move
		"heal":
			return a.heal > 0
	return false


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
	var skills: Array[ActionData] = []
	skills.assign(carried)
	for a in s.supers:
		if a:
			skills.append(_source(a))
	var w := s.weapon
	if w != null:
		var combo: Array[ActionData] = []
		for m in [w.light_attack, w.medium_attack, w.heavy_attack]:
			if m != null:
				combo.append(m)
		_weapon_cards(out, COMBO, "Combo", combo)
		if w.unique != null:
			_weapon_cards(out, UNIQUE, "Unique", [w.unique] as Array[ActionData])
	for a in skills:
		var taken: Dictionary = empowered.get(a.data_path(), {})
		for e in EMPOWER:
			if int(taken.get(e.axis, 0)) >= int(e.max) or not _fits(a, e.axis):
				continue
			out.append({"kind": "empower", "key": "%s:%s" % [a.resource_path, e.axis], "skill": a, "slot": a.data_path(), "axis": e.axis,
				"title": "%s: %s" % [a.display_name, e.name], "text": e.text})
		if not sheet.knows(a):
			sheet.specials.append(a)
		var picks := sheet.upgrade_picks(a)
		if SkillUpgrades.finished(picks):
			if can_evolve(a):
				out.append({"kind": "evolve", "key": "evolve:" + a.resource_path, "skill": a, "slot": a.data_path(),
					"title": "Evolve %s" % a.display_name,
					"text": "+%d%% damage, +%d%% range, +%d%% area, %d%% cooldown" % [EVOLVE_FX.damage, EVOLVE_FX.range, EVOLVE_FX.span, EVOLVE_FX.cost]})
			continue
		for id in SkillUpgrades.choices(picks):
			var n := SkillUpgrades.node(a, id)
			if n.is_empty():
				continue
			out.append({"kind": "upgrade", "key": a.resource_path, "skill": a, "node": id,
				"title": "%s: %s" % [a.display_name, n.get("name", id)], "text": str(n.get("text", ""))})
	for k in TRAINED:
		# Only stats the character has points in.
		if sheet.stats[k] <= 0:
			continue
		out.append({"kind": "stat", "key": "stat%d" % k, "stat": k,
			"title": "+%d %s" % [config.stat_points, CharacterSheet.STAT_NAMES[k]], "text": STAT_TEXT[k]})
	for b in BOONS:
		if int(boons.get(b.id, 0)) < config.boon_max:
			out.append({"kind": "boon", "key": "boon:" + b.id, "boon": b.id, "title": b.name,
				"text": b.text % _boon_step(b.id)})
	if pull_bonus_px < config.magnet_step_px * 5:
		out.append({"kind": "magnet", "key": "magnet", "title": "Magnet",
			"text": "Soul shards fly to you from %d px farther." % config.magnet_step_px})
	if health_share < 70:
		out.append({"kind": "heal", "key": "heal", "title": "Second Breath",
			"text": "Heal %d%% of your max Health." % config.heal_percent})
	return out


func _weapon_cards(out: Array[Dictionary], slot: String, label: String, moves: Array[ActionData]) -> void:
	if moves.is_empty():
		return
	var taken: Dictionary = empowered.get(slot, {})
	for e in EMPOWER:
		if e.axis in NOT_FOR_WEAPONS or int(taken.get(e.axis, 0)) >= int(e.max):
			continue
		var fits := false
		for m in moves:
			fits = fits or _fits(m, e.axis) or (e.axis == "area" and m.area_radius == 0 and m.cone_percent >= 0)
		if fits:
			out.append({"kind": "empower", "key": "%s:%s" % [slot, e.axis], "skill": moves[0], "slot": slot,
				"axis": e.axis, "title": "%s: %s" % [label, e.name], "text": e.text})


## Applies `card` to the run's character. Returns whether the fighter's
## stats changed (empower, upgrade, stat): the run then plays `stats()`.
func apply(card: Dictionary) -> bool:
	match card.kind:
		"empower":
			var taken: Dictionary = empowered.get(card.slot, {})
			taken[card.axis] = int(taken.get(card.axis, 0)) + 1
			empowered[card.slot] = taken
			return true
		"upgrade":
			var a: ActionData = card.skill
			if not sheet.knows(a):
				sheet.specials.append(a)
			return sheet.pick_upgrade(a, card.node)
		"stat":
			sheet.stats[card.stat] += config.stat_points
			trained[card.stat] = int(trained.get(card.stat, 0)) + 1
			return true
		"boon":
			boons[card.boon] = int(boons.get(card.boon, 0)) + 1
			return true
		"evolve":
			evolved[card.slot] = true
			return true
	return false


func _boon_step(id: String) -> int:
	match id:
		"speed":
			return config.speed_boon_percent
		"area":
			return config.area_boon_percent
	return config.recovery_boon_percent


## Whether the carried Skill `a` (tree finished) may evolve: not yet evolved,
## enough Empower cards on it, and a stat card taken in a stat it needs (any
## stat for a Skill that needs none).
func can_evolve(a: ActionData) -> bool:
	var path := a.data_path()
	if evolved.has(path):
		return false
	var taken := 0
	for n in (empowered.get(path, {}) as Dictionary).values():
		taken += int(n)
	if taken < config.evolve_empower_cards:
		return false
	var needs := a.requirements()
	if needs.is_empty():
		return not trained.is_empty()
	for pair in needs:
		if trained.has(STAT_OF_NAME[pair[0]]):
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
	for kind in CharacterSheet.SET_KINDS:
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
	c.stats[CharacterSheet.STAT_KEYS.find(&"vitality")] += extra - given
	if c.level >= 15:
		# By then a character wears better than tier 1: the archetype preset's gear.
		c.weapons_chosen = false
		c.armor_chosen = false
	return c
