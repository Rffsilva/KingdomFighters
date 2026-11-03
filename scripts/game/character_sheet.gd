class_name CharacterSheet
extends RefCounted
## One character made on the Characters screen: a name, a level, the 6 stats
## and the Skills learned on the way, one level at a time (see
## docs/design/progression.md). Saved by CharacterRoster.

## The Ultimates were retired into 2-bar Supers (docs/design/skill-rework.md,
## 2026-11-03): a save's Ultimates are read as Supers.
enum Kind { SPECIAL, SUPER }

const STAT_NAMES := ["Strength", "Intelligence", "Dexterity", "Spirit", "Speed", "Carry Weight", "Health"]
const STAT_KEYS := [&"strength", &"intelligence", &"dexterity", &"spirit", &"speed",
	&"carry_weight", &"vitality"]
const KIND_NAMES := ["Special", "Super"]
## The stats rework (2026-11-01: Stamina on Dexterity, Precision renamed Dexterity,
## Dexterity renamed Speed) reset every character: a saved character from
## before it (`stats_v` below this) is dropped, not migrated.
const STATS_VERSION := 3

var name := ""
## How the character looks, picked in the character creator.
var appearance := Appearance.new()
var level := 1
## Experience held toward the next level (docs/design/experience.md).
var xp := 0
## The farthest floor this character has cleared in each dungeon: theme id -> floor (the boss
## floor opens the next dungeon, see DungeonRun.floor_open).
var dungeon_floors := {}
## The Kingdom quests (docs/design/quests.md): the ids of the finished ones, and
## the best value of each event counter ("arena_round", "visit_armory", ...).
var quests_done: Array[String] = []
## Quests taken at the Helper, and the one the top bar tracks ("" = the first taken).
var quests_accepted: Array[String] = []
var quest_active := ""
var quest_flags := {}
## Weapon customization (2026-11-03, WeaponMastery): the picked Combo ender
## and Unique of each weapon family, {family: [ender, unique]} (0 = the
## family's own; none saved = both defaults), and the mastery points earned
## with each family, {family: points}.
var weapon_picks := {}
var weapon_mastery := {}
## When this character was last changed on a device or an account (seconds since
## 1970), written by CharacterRoster.save; 0 for a save from before. It lets the
## sign-in to the game server tell which copy of a character is the newer one.
var saved_at := 0
## The highest level whose stat points and Skill offers were handled on the
## level-up pages. XP raises `level` as it fills, so a level earned in a
## dungeon waits (`levels_to_pick`) until the player has picked its points
## and Skills. -1: all of them (the level itself) until XP is gained.
var picked_level := -1
## Points in each stat, in STAT_KEYS order.
var stats: Array[int] = [0, 0, 0, 0, 0, 0, 0]
## Learned Skills, in the order they were picked.
var specials: Array[ActionData] = []
var supers: Array[ActionData] = []
## The Skills picked at creation from the archetype's starter shelf: usable from
## level 1 whatever their stat requirements (docs/design/skill-upgrades.md).
var starter: Array[ActionData] = []
## The upgrades picked, by Skill: the Skill's data file -> the node ids picked
## in its tree, in order (docs/design/skill-upgrades.md).
var upgrades := {}
## The modifiers each Super carries (SuperMods, skill rework 2 step 2b): the
## Super's data file -> the modifier ids, in order. A Super with no entry
## carries its first modifier.
var super_mods := {}
## Upgrade picks freed by resetting a tree and not spent yet, per kind (Kind
## order): the Trainer spends them in any tree of that kind.
var upgrade_credits: Array[int] = [0, 0]
## Auto-spend (2026-11-02): the Trainer spends this character's stat points by
## the archetype's recommended build (RecommendedBuild) as they are earned.
var auto_spend := false
## Rerolls spent, per kind (Kind order).
var rerolls_used: Array[int] = [0, 0]
## The offers rolled for `offer_level` and not answered yet, by kind: kept
## so leaving a level halfway and coming back shows the same offers.
var offer_level := 0
var offers := {}
## The unlock level each pending offer was rolled for, by kind (a Special and a
## Super are picked on their own at the Trainer, so each offer has its
## own level). `offer_level` is kept for saves from before.
var offer_levels := {}
## Skill picks taken so far, per kind (Kind order): a learned Skill or an
## upgrade each counts. Picks owed = unlocks up to the level minus these
## (`skill_picks_owed`). The starter kit isn't a pick.
var skill_picks: Array[int] = [0, 0]
## The weapons picked at the end of creation: the main and the off hand
## (null = empty). Until they're picked (`weapons_chosen`), the closest
## archetype preset's are used. A save from the two weapon sets keeps its
## first set; the second set's pieces become spares the Armory takes in
## (AccountChest.tuck_spares).
var weapons: Array[WeaponData] = [null, null]
var weapons_chosen := false
## The armor picked at the end of creation, by ArmorData.Slot (helm, gloves,
## chest, pants; null = none). Until it's picked (`armor_chosen`), the
## closest archetype preset's is worn.
var armor: Array[ArmorData] = [null, null, null, null]
var armor_chosen := false
## The Skills equipped, picked from the learned ones: SET_SIZE of them, in
## SET_KINDS order (null = empty slot). Until they're picked (`skills_chosen`),
## the character equips the learned Skills its weapons can use, in the order
## they were learned.
var set_skills: Array[ActionData] = []
var skills_chosen := false
## The archetype picked when the character was made (ArchetypeData.id): it
## spent level 1's stat points and gave the starting gear. Empty for a
## character made before archetypes (2026-10-25), whose gear chest still
## holds every weapon and armor piece.
var archetype: StringName = &""
## The weapons and armor the character has, worn or not: the starting gear
## (the chest starts empty). The gear chest lists only these.
var owned: Array[Resource] = []

const WEAPON_KEYS := [&"weapon", &"off_hand"]
const ARMOR_KEYS := [&"helm", &"gloves", &"chest", &"pants"]
## The Skill slots: 2 Specials and a Super (the Ultimate slot was retired
## 2026-11-03; a save's Ultimate fills an empty Super slot).
const SET_KINDS := [Kind.SPECIAL, Kind.SPECIAL, Kind.SUPER]
const SET_SIZE := 3
## Where the slots of a character saved with 3 Specials, 2 Supers and an Ultimate go.
const OLD_SLOTS := [0, 1, 3]
const OLD_ULTIMATE_SLOT := 5
## The Ultimate's slot in a save with 2 Specials, a Super and an Ultimate.
const ULTIMATE_SLOT := 3
## Only resources from here are loaded from a saved or received character.
const DATA_PREFIX := "res://data/"
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
## The skin colors a character can pick are the rig's skin_tones.
const RIG: SpriteRig = preload("res://art/human/rig.tres")


func _init() -> void:
	set_skills.resize(SET_SIZE)


## Starts the character as `a`: its starting stat points and gear, worn,
## and nothing else owned. `picked` are the main and off hand weapons chosen
## at creation (2026-10-28); none: the archetype's own.
func start_as(a: ArchetypeData, picked: Array[WeaponData] = []) -> void:
	archetype = a.id
	stats.assign(a.starting_stats.duplicate())
	while stats.size() < STAT_KEYS.size():
		stats.append(0)
	weapons.assign(picked.duplicate() if picked.size() == 2 else a.weapons.duplicate())
	armor.assign(a.armor.duplicate())
	weapons_chosen = true
	armor_chosen = true
	owned = a.starting_gear(weapons)


## Gives the character its first kit: `picks` are the Specials (2) and the Super
## chosen from the archetype's shelf. They are learned,
## equipped and usable whatever their requirements.
func start_kit(picks: Array[ActionData]) -> void:
	var kinds := SET_KINDS
	for i in mini(picks.size(), SET_SIZE):
		var skill := picks[i]
		if skill == null:
			continue
		if skill not in learned(kinds[i]):
			learned(kinds[i]).append(skill)
		if skill not in starter:
			starter.append(skill)
		set_skills[i] = skill
	skills_chosen = true


## Learns every Skill that requires no stats (the Neutral body Skills) that the
## character doesn't know yet. No longer called when a character is made or
## loaded (2026-10-28): they now come only from the level-up offers, where they
## weigh 1; kept for tests and tools. Returns how many were added.
func grant_free_skills() -> int:
	var added := 0
	for kind in Kind.size():
		var known := learned(kind)
		for skill in [CATALOG.specials, CATALOG.supers][kind]:
			if skill and not skill.has_requirements() and skill not in known:
				known.append(skill)
				added += 1
	return added


## Whether the gear chest lists only what the character owns (made with an
## archetype) rather than everything (made before archetypes).
func owns_gear() -> bool:
	return archetype != &""


func stat(key: StringName) -> int:
	return stats[STAT_KEYS.find(key)]


func spent_points() -> int:
	var total := 0
	for v in stats:
		total += v
	return total


## Stat points the character has had by its level, level 1's included (its
## archetype's starting points).
static func points_at(lvl: int, rules: StatRules) -> int:
	return clampi(lvl, 1, rules.max_level) * rules.stat_points_per_level


## The Skill offers a character gets on reaching `lvl`, in the order they
## are made: a Special, then a Super.
static func unlocks_at(lvl: int, rules: StatRules) -> Array[Kind]:
	var out: Array[Kind] = []
	for pair in [[Kind.SPECIAL, rules.special_every_levels], [Kind.SUPER, rules.super_every_levels]]:
		if pair[1] > 0 and lvl % pair[1] == 0:
			out.append(pair[0])
	return out


static func rerolls_for(kind: Kind, rules: StatRules) -> int:
	return [rules.special_rerolls, rules.super_rerolls][kind]


func rerolls_left(kind: Kind, rules: StatRules) -> int:
	return maxi(rerolls_for(kind, rules) - rerolls_used[kind], 0)


## The offer of `kind` rolled for `lvl` and not answered yet (empty if none).
func offer_for(lvl: int, kind: Kind) -> Array[ActionData]:
	var out: Array[ActionData] = []
	if int(offer_levels.get(kind, 0)) == lvl:
		out.assign(offers.get(kind, []))
	return out


func set_offer(lvl: int, kind: Kind, offer: Array[ActionData]) -> void:
	offer_levels[kind] = lvl
	offers[kind] = offer.duplicate()


func clear_offers() -> void:
	offers = {}
	offer_levels = {}
	offer_level = 0


## Forgets the offer of `kind` (its pick was made).
func clear_offer(kind: Kind) -> void:
	offers.erase(kind)
	offer_levels.erase(kind)


## How many levels up to `lvl` give a pick of `kind`: 1 per 3 levels for
## Specials, 5 for Supers (StatRules).
static func picks_at(lvl: int, kind: Kind, rules: StatRules) -> int:
	var every: int = [rules.special_every_levels, rules.super_every_levels][kind]
	return clampi(lvl, 0, rules.max_level) / every if every > 0 else 0


## The picks of `kind` the character has earned and not taken.
func skill_picks_owed(kind: Kind, rules: StatRules) -> int:
	return maxi(picks_at(level, kind, rules) - skill_picks[kind], 0)


## The level the next pick of `kind` unlocked at (what its offer is keyed by).
func next_pick_level(kind: Kind, rules: StatRules) -> int:
	var every: int = [rules.special_every_levels, rules.super_every_levels][kind]
	return (skill_picks[kind] + 1) * every


## Stat points earned and not spent yet.
func stat_points_owed(rules: StatRules) -> int:
	return maxi(points_at(level, rules) - spent_points(), 0)


## After the level was lowered: picks already taken can't exceed those earned.
func clamp_picks(rules: StatRules) -> void:
	for k in Kind.size():
		skill_picks[k] = mini(skill_picks[k], picks_at(level, k, rules))


func learned(kind: Kind) -> Array[ActionData]:
	return [specials, supers][kind]


func knows(skill: ActionData) -> bool:
	return skill in specials or skill in supers


## The nodes picked in `skill`'s upgrade tree, in order.
func upgrade_picks(skill: ActionData) -> Array:
	return upgrades.get(skill.data_path(), [])


## Whether `skill` is known and its tree has a tier left.
func can_upgrade(skill: ActionData) -> bool:
	return knows(skill) and not SkillUpgrades.finished(upgrade_picks(skill))


## Picks node `id` next in `skill`'s tree. False (nothing changes) when the
## Skill isn't known or `id` isn't one of its next choices.
func pick_upgrade(skill: ActionData, id: String) -> bool:
	var picks := upgrade_picks(skill)
	if not can_upgrade(skill) or id not in SkillUpgrades.choices(picks) or SkillUpgrades.node(skill, id).is_empty():
		return false
	upgrades[skill.data_path()] = picks + [id]
	return true


## The modifiers `skill` (a Super) carries now.
func mod_picks(skill: ActionData) -> Array:
	return SuperMods.picks_for(skill, super_mods)


## (Locked modifiers are refused when they are picked, not when the fighter is
## built: a character sent as text has no quest flags, and both sides of an
## Online fight must build the same Super.)
## Sets the modifiers `skill` carries; locked ones, repeats and those past
## the gauge are dropped. Returns what it carries now.
func set_mod_picks(skill: ActionData, picks: Array) -> Array:
	var kept := SuperMods.cleaned(skill, picks, quest_flags)
	super_mods[skill.data_path()] = kept
	return kept


## The kind of a learned Skill, -1 when it isn't learned.
func kind_of(skill: ActionData) -> int:
	for k in Kind.size():
		if skill in learned(k):
			return k
	return -1


## Takes back every upgrade of `skill`'s tree (free): each becomes a pick to
## spend again in a tree of its kind. Returns how many were freed.
func reset_tree(skill: ActionData) -> int:
	var n := upgrade_picks(skill).size()
	var kind := kind_of(skill)
	if n == 0 or kind < 0:
		return 0
	upgrades.erase(skill.data_path())
	upgrade_credits[kind] += n
	return n


## Resets every tree. Returns how many picks were freed.
func reset_all_trees() -> int:
	var n := 0
	for kind in Kind.size():
		for skill in learned(kind):
			n += reset_tree(skill)
	return n


## Spends a freed pick of `skill`'s kind on node `id` (the Trainer's).
func credit_pick(skill: ActionData, id: String) -> bool:
	var kind := kind_of(skill)
	if kind < 0 or upgrade_credits[kind] <= 0 or not pick_upgrade(skill, id):
		return false
	upgrade_credits[kind] -= 1
	return true


## How many upgrades have been picked in all.
func upgrades_picked() -> int:
	var n := 0
	for key in upgrades:
		n += upgrades[key].size()
	return n


## A FighterStats with this character's level and stats, for StatRules
## totals and Skill requirements: a copy of `base` (its base numbers) when
## given.
func fighter_stats(base: FighterStats = null) -> FighterStats:
	var s: FighterStats = base.duplicate() if base else FighterStats.new()
	s.display_name = name
	s.appearance = appearance
	s.level = level
	for k in STAT_KEYS.size():
		s.set(STAT_KEYS[k], stats[k] if k < stats.size() else 0)
	s.free_skills = starter.duplicate()
	s.upgrades = upgrades.duplicate(true)
	s.learned_specials = specials.duplicate()
	s.learned_supers = supers.duplicate()
	return s


## A ready-to-fight fighter for the Training Room and Versus: this
## character's level, stats and learned Skills on top of `base`, with its
## picked weapons and armor (those of the archetype preset closest to its
## combat stats, `presets`, until they're picked; no stat
## requirements). The picked Skills are equipped, those the weapons can use
## and whose requirements are met; until they're picked, the learned Skills
## the weapons can use (Neutral ones always) in the order they were learned,
## 2 Specials and a Super.
func to_preset(presets: Array[FighterStats], base: FighterStats = null) -> FighterStats:
	var s := fighter_stats(base)
	var gear := closest_preset(presets)
	if gear:
		for key in WEAPON_KEYS + ARMOR_KEYS:
			s.set(key, gear.get(key))
	if weapons_chosen:
		for k in WEAPON_KEYS.size():
			var w := weapons[k]
			s.set(WEAPON_KEYS[k], w)
	if armor_chosen:
		for k in ARMOR_KEYS.size():
			s.set(ARMOR_KEYS[k], armor[k])
	else:
		# Borrowed armor sheds its heaviest pieces until it fits the carry
		# capacity.
		var rules: StatRules = CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()
		var worn: Array = ARMOR_KEYS.map(func(key): return s.get(key))
		var fitted := fit_armor(worn, rules.carry_capacity(s))
		for k in ARMOR_KEYS.size():
			s.set(ARMOR_KEYS[k], fitted[k])
	# An off hand next to a two-handed weapon is ignored.
	if s.weapon and s.weapon.two_handed:
		s.off_hand = null
	var in_hand := hands(s)
	if skills_chosen:
		s.specials = set_slots(Kind.SPECIAL, in_hand, s)
		s.supers = set_slots(Kind.SUPER, in_hand, s)
		SkillUpgrades.bake_kit(s, upgrades, super_mods)
		WeaponMastery.bake(s, self)
		return s
	s.specials = _equip(specials, FighterStats.SPECIAL_SLOTS, in_hand, [], s)
	s.supers = _equip(supers, FighterStats.SUPER_SLOTS, in_hand, [], s)
	SkillUpgrades.bake_kit(s, upgrades, super_mods)
	WeaponMastery.bake(s, self)
	return s


## The picked Skills of `kind`, in slot order, those `hands` can't use,
## locked for `s` (see usable) or no longer known as null.
func set_slots(kind: Kind, hands: Array, s: FighterStats = null) -> Array[ActionData]:
	var out: Array[ActionData] = []
	for i in SET_SIZE:
		if SET_KINDS[i] != kind:
			continue
		var a := set_skills[i]
		out.append(a if a and a in learned(kind) and usable(a, hands, s) else null)
	return out


## Picks the Skills from what `p` (to_preset with skills not picked yet)
## equips, so the picker starts from the automatic loadout.
func pick_skills_from(p: FighterStats) -> void:
	var list: Array = p.specials + p.supers
	for i in SET_SIZE:
		set_skills[i] = list[i] if i < list.size() else null


## The weight of armor pieces (nulls allowed): limited by the carry capacity.
static func armor_weight(pieces: Array) -> int:
	var total := 0
	for piece in pieces:
		if piece:
			total += piece.weight
	return total


## `pieces` (by slot, nulls allowed) with the heaviest taken off until they
## weigh no more than `capacity`.
static func fit_armor(pieces: Array, capacity: int) -> Array:
	var out := pieces.duplicate()
	while armor_weight(out) > capacity:
		var heaviest := -1
		for k in out.size():
			if out[k] and (heaviest == -1 or out[k].weight > out[heaviest].weight):
				heaviest = k
		out[heaviest] = null
	return out


## A Skill just learned goes into the first empty slot of its kind when the
## Skills were picked (e.g. at the courtyard's chest before level 30); else
## the automatic loadout equips it anyway.
func equip_new(skill: ActionData, kind: Kind) -> void:
	if not skills_chosen:
		return
	for i in SET_SIZE:
		if SET_KINDS[i] == kind and set_skills[i] == null:
			set_skills[i] = skill
			return


## The preset whose share of Strength, Intelligence, Dexterity and Spirit
## overlaps this character's the most (the first one on a tie or with no
## combat stats).
func closest_preset(presets: Array[FighterStats]) -> FighterStats:
	var best: FighterStats = null
	var best_score := -1
	var mine := _combat_shares(stats[0], stats[1], stats[2], stats[3])
	for p in presets:
		var theirs := _combat_shares(p.strength, p.intelligence, p.dexterity, p.spirit)
		var score := 0
		for k in 4:
			score += mini(mine[k], theirs[k])
		if score > best_score:
			best_score = score
			best = p
	return best


## Each combat stat's share of their total, in thousandths.
static func _combat_shares(a: int, b: int, c: int, d: int) -> Array[int]:
	var total := a + b + c + d
	if total == 0:
		return [0, 0, 0, 0]
	return [a * 1000 / total, b * 1000 / total, c * 1000 / total, d * 1000 / total]


## Up to `count` of `skills` that `hands` can use (and `s` has unlocked), those not in `taken`
## first, then the taken ones; padded with nulls.
static func _equip(skills: Array[ActionData], count: int, hands: Array, taken: Array,
		s: FighterStats = null) -> Array[ActionData]:
	var out: Array[ActionData] = []
	# Skills with requirements first: the Neutral ones every character is
	# granted fill what is left.
	for free in [false, true]:
		for pass_taken in [false, true]:
			for a in skills:
				if out.size() >= count:
					break
				if a.has_requirements() != free and (a in taken) == pass_taken and a not in out \
						and usable(a, hands, s):
					out.append(a)
	out.resize(count)
	return out


## The weapons `p` holds, Fists (the default weapon) with both hands empty.
static func hands(p: FighterStats) -> Array:
	var out: Array = []
	out.assign(p.held_weapons(CONFIG.default_weapon))
	return out


## Whether `hands` (weapons, nulls allowed) can use Skill `a`: a Neutral one
## always, a typed one with a weapon of its type. With `s`, a Skill whose
## requirements `s` doesn't meet is locked (learned early from an offer).
static func usable(a: ActionData, hands: Array, s: FighterStats = null) -> bool:
	if s and not meets(a, s):
		return false
	if a.required_class == ActionData.WeaponClass.NONE:
		return true
	for w in hands:
		if w and w.has_type(a.required_class):
			return true
	return false


## Whether `s` meets `a`'s stat requirements, a starter Skill's waived.
static func meets(a: ActionData, s: FighterStats) -> bool:
	return a.requirements_met(s) or a in s.free_skills


## How many earned levels still wait for their stat points.
func levels_to_pick() -> int:
	return maxi(level - picked(), 0)


## Whether anything waits at the Trainer: stat points or a Skill pick.
func has_pending(rules: StatRules = null) -> bool:
	if rules == null:
		rules = _default_rules()
	return levels_to_pick() > 0 or skill_picks_owed(Kind.SPECIAL, rules) > 0 \
		or skill_picks_owed(Kind.SUPER, rules) > 0


## The highest level whose stat points and offers were handled.
func picked() -> int:
	return level if picked_level < 0 else picked_level


## The farthest floor cleared in dungeon `theme_id` (0 for none).
func floors_cleared(theme_id: StringName) -> int:
	return int(dungeon_floors.get(String(theme_id), 0))


## Writes down that floor `floor_number` of dungeon `theme_id` was cleared. Returns whether
## it was a new best.
func record_clear(theme_id: StringName, floor_number: int) -> bool:
	if floor_number <= floors_cleared(theme_id):
		return false
	dungeon_floors[String(theme_id)] = floor_number
	return true


## Writes down that quest event `key` reached `value` (the best value is kept).
## Returns whether it was new.
func note_quest(key: String, value := 1) -> bool:
	if value <= int(quest_flags.get(key, 0)):
		return false
	quest_flags[key] = value
	return true


## Counts one more of quest event `key` (a gem set, an upgrade, ...).
func bump_quest(key: String) -> void:
	note_quest(key, int(quest_flags.get(key, 0)) + 1)


## Adds experience: levels rise as it fills (the level-up pages are shown for
## them later), and it is dropped at the highest level. Returns the levels
## gained.
func gain_xp(amount: int, rules: StatRules, config: XpConfig) -> int:
	var before := level
	picked_level = picked()
	var result := XpRules.add_xp(config, level, xp, amount, rules.max_level)
	level = result[0]
	xp = result[1]
	return level - before


## `inline_worn`: gear with gems is written whole instead of pointing into
## `owned` (a character sent as text has no owned list).
func to_dict(inline_worn := false) -> Dictionary:
	var out := {
		"name": name,
		"appearance": appearance.to_dict(),
		"level": level,
		"xp": xp,
		"dungeon_floors": dungeon_floors.duplicate(),
		"quests_done": quests_done.duplicate(),
		"quest_flags": quest_flags.duplicate(),
		"quests_accepted": quests_accepted.duplicate(),
		"quest_active": quest_active,
		"picked_level": picked(),
		"skill_picks": skill_picks.duplicate(),
		"offer_levels": _offer_levels_dict(),
		"stats": stats.duplicate(),
		"stats_v": STATS_VERSION,
		"specials": _paths(specials),
		"supers": _paths(supers),
		"rerolls_used": rerolls_used.duplicate(),
		"auto_spend": auto_spend,
		"upgrades": upgrades.duplicate(true),
		"weapon_picks": weapon_picks.duplicate(true),
		"weapon_mastery": weapon_mastery.duplicate(),
		"super_mods": super_mods.duplicate(true),
		"starter": _paths(starter),
		"upgrade_credits": upgrade_credits.duplicate(),
		"offer_level": offer_level,
		"offers": _offer_paths(),
		"weapons": weapons.map(func(w: WeaponData): return _worn_entry(w, inline_worn)),
		"weapons_chosen": weapons_chosen,
		"armor": armor.map(func(a: ArmorData): return _worn_entry(a, inline_worn)),
		"armor_chosen": armor_chosen,
		"set_skills": set_skills.map(func(a: ActionData): return a.resource_path if a else ""),
		"skills_chosen": skills_chosen,
		"archetype": String(archetype),
		"owned": owned.map(func(item: Resource): return GearInstance.to_entry(item)),
	}
	if saved_at > 0:
		out["saved_at"] = saved_at
	return out


## Whether a saved character is in the current stats format (see STATS_VERSION).
static func is_current(d: Dictionary) -> bool:
	return int(d.get("stats_v", 0)) >= STATS_VERSION


static func from_dict(d: Dictionary) -> CharacterSheet:
	var c := CharacterSheet.new()
	c.name = str(d.get("name", ""))
	var look = d.get("appearance", {})
	c.appearance = Appearance.from_dict(look if look is Dictionary else {}, RIG.skin_tones.size())
	c.level = int(d.get("level", 1))
	c.xp = maxi(int(d.get("xp", 0)), 0)
	var floors = d.get("dungeon_floors", {})
	if floors is Dictionary:
		for key in floors:
			c.dungeon_floors[str(key)] = maxi(int(floors[key]), 0)
	for id in d.get("quests_done", []):
		if str(id) not in c.quests_done:
			c.quests_done.append(str(id))
	for id in d.get("quests_accepted", []):
		if str(id) not in c.quests_accepted:
			c.quests_accepted.append(str(id))
	c.quest_active = str(d.get("quest_active", ""))
	# A character from before the Helper handed out quests has met him.
	if not c.quests_done.is_empty() and "meet_helper" not in c.quests_done:
		c.quests_done.append("meet_helper")
	var flags = d.get("quest_flags", {})
	if flags is Dictionary:
		for key in flags:
			c.quest_flags[str(key)] = maxi(int(flags[key]), 0)
	c.saved_at = maxi(int(d.get("saved_at", 0)), 0)
	# A save from before levels were earned has all its levels picked.
	c.picked_level = clampi(int(d.get("picked_level", c.level)), 1, maxi(c.level, 1))
	if c.picked_level == c.level:
		c.picked_level = -1
	var saved: Array = d.get("stats", [])
	# stats_v 2 (2026-10-31) has the Health stat as its 7th entry; a 7 entry list
	# without it is the Endurance format.
	if saved.size() == 7 and not d.has("stats_v"):
		# Saved with Endurance (before 2026-10-27): its points go to Strength,
		# which gives the Stamina now.
		saved = [int(saved[0]) + int(saved[5]), saved[1], saved[2], saved[3], saved[4], saved[6]]
	for k in mini(saved.size(), c.stats.size()):
		c.stats[k] = int(saved[k])
	c.specials = _skills(d.get("specials", []))
	c.supers = _skills(d.get("supers", []))
	# A save from before 2026-11-03: its Ultimates are 2-bar Supers now.
	for a in _skills(d.get("ultimates", [])):
		if a not in c.supers:
			c.supers.append(a)
	var used: Array = d.get("rerolls_used", [])
	for k in mini(used.size(), c.rerolls_used.size()):
		c.rerolls_used[k] = int(used[k])
	c.auto_spend = bool(d.get("auto_spend", false))
	c.starter = _skills(d.get("starter", []))
	var credits: Array = d.get("upgrade_credits", [])
	for k in mini(credits.size(), Kind.size()):
		c.upgrade_credits[k] = maxi(int(credits[k]), 0)
	var saved_upgrades = d.get("upgrades", {})
	if saved_upgrades is Dictionary:
		for key in saved_upgrades:
			var skill := _load(str(key)) as ActionData
			var picks: Array = []
			if saved_upgrades[key] is Array:
				picks = saved_upgrades[key].map(func(id): return str(id))
			if skill != null and SkillUpgrades.valid(skill, picks) and not picks.is_empty():
				c.upgrades[str(key)] = picks
	var saved_weapon_picks = d.get("weapon_picks", {})
	if saved_weapon_picks is Dictionary:
		for key in saved_weapon_picks:
			var pair = saved_weapon_picks[key]
			if pair is Array and pair.size() >= 2:
				c.weapon_picks[str(key)] = [clampi(int(pair[0]), 0, 9), clampi(int(pair[1]), 0, 9)]
	var saved_mastery = d.get("weapon_mastery", {})
	if saved_mastery is Dictionary:
		for key in saved_mastery:
			c.weapon_mastery[str(key)] = maxi(int(saved_mastery[key]), 0)
	var saved_mods = d.get("super_mods", {})
	if saved_mods is Dictionary:
		for key in saved_mods:
			var sup := _load(str(key)) as ActionData
			if sup != null and saved_mods[key] is Array:
				c.super_mods[str(key)] = SuperMods.cleaned(sup, saved_mods[key])
	c.offer_level = int(d.get("offer_level", 0))
	# A save from before Skill picks were separate has handled every unlock up to
	# its picked level; one with picks keeps its counts.
	var rules := _default_rules()
	var saved_picks = d.get("skill_picks", null)
	for k in Kind.size():
		c.skill_picks[k] = clampi(int(saved_picks[k]), 0, 99) if saved_picks is Array and saved_picks.size() > k \
			else picks_at(c.picked(), k, rules)
	var saved_levels = d.get("offer_levels", {})
	if saved_levels is Dictionary:
		for key in saved_levels:
			if int(key) < Kind.size():
				c.offer_levels[int(key)] = int(saved_levels[key])
	if c.offer_level > 0:
		for key in d.get("offers", {}):
			if int(key) < Kind.size() and not c.offer_levels.has(int(key)):
				c.offer_levels[int(key)] = c.offer_level
	var saved_offers: Dictionary = d.get("offers", {})
	for key in saved_offers:
		if int(key) >= Kind.size():
			continue
		# A Skill granted since the offer was rolled can't be picked twice.
		var offered := _skills(saved_offers[key]).filter(func(a: ActionData): return not c.knows(a))
		var kept: Array[ActionData] = []
		kept.assign(offered)
		c.offers[int(key)] = kept
	for entry in d.get("owned", []):
		var item := GearInstance.from_entry(entry, _load)
		if item is WeaponData or item is ArmorData:
			c.owned.append(item)
	var saved_weapons: Array = d.get("weapons", [])
	for k in mini(saved_weapons.size(), c.weapons.size()):
		c.weapons[k] = c._worn(saved_weapons[k]) as WeaponData
	# Saves from before 2026-10-30 own one copy of a weapon worn in both hands.
	for k in c.weapons.size():
		var w := c.weapons[k]
		if w != null and not GearInstance.is_instance(w) and c.owned.count(w) < c.weapons.count(w):
			c.owned.append(w)
	c.weapons_chosen = bool(d.get("weapons_chosen", false))
	var saved_armor: Array = d.get("armor", [])
	for k in mini(saved_armor.size(), c.armor.size()):
		var piece := c._worn(saved_armor[k]) as ArmorData
		c.armor[k] = piece if piece and piece.slot == k else null
	c.armor_chosen = bool(d.get("armor_chosen", false))
	var saved_skills: Array = d.get("set_skills", [])
	var ult_slot := -1
	if saved_skills.size() >= 6:
		# Saved with 3 Specials, 2 Supers and an Ultimate: the first 2 Specials and the first Super stay.
		for k in OLD_SLOTS.size():
			c.set_skills[k] = _load(str(saved_skills[OLD_SLOTS[k]])) as ActionData
		ult_slot = OLD_ULTIMATE_SLOT
	else:
		for k in mini(saved_skills.size(), c.set_skills.size()):
			c.set_skills[k] = _load(str(saved_skills[k])) as ActionData
		ult_slot = ULTIMATE_SLOT if saved_skills.size() > ULTIMATE_SLOT else -1
	# The retired Ultimate slot (2026-11-03): its Skill takes an empty Super slot.
	var super_slot := SET_KINDS.find(Kind.SUPER)
	if ult_slot >= 0 and c.set_skills[super_slot] == null:
		c.set_skills[super_slot] = _load(str(saved_skills[ult_slot])) as ActionData
	c.skills_chosen = bool(d.get("skills_chosen", false))
	c.archetype = StringName(str(d.get("archetype", "")))
	return c


## The character as one line of text, to send to the other player in
## Online Versus: name, look, level, stats, learned Skills, weapons, armor and
## the equipped Skills (not the rerolls or pending offers).
func to_code() -> String:
	var d := to_dict(true)
	d.erase("xp")
	d.erase("dungeon_floors")
	d.erase("quests_done")
	d.erase("quest_flags")
	d.erase("quests_accepted")
	d.erase("quest_active")
	d.erase("picked_level")
	d.erase("rerolls_used")
	d.erase("auto_spend")
	d.erase("offer_level")
	d.erase("offer_levels")
	d.erase("skill_picks")
	d.erase("offers")
	d.erase("owned")
	d.erase("saved_at")
	return JSON.stringify(d)


## A character from to_code's text, or null if it isn't one. Levels and
## stats are clamped to what a character can have.
static func from_code(code: String, rules: StatRules) -> CharacterSheet:
	var json := JSON.new()
	if json.parse(code) != OK or not json.data is Dictionary:
		return null
	var d: Dictionary = json.data
	var c := from_dict(d)
	c.name = c.name.left(24)
	c.level = clampi(c.level, 1, rules.max_level)
	var budget := points_at(c.level, rules)
	for k in c.stats.size():
		c.stats[k] = clampi(c.stats[k], 0, budget)
		budget -= c.stats[k]
	return c


## How a worn piece is saved: "" for none, its data path, or for a piece with
## gems "@" and its place in `owned` (written whole when `inline` or not owned).
func _worn_entry(item: Resource, inline: bool):
	if item == null:
		return ""
	if GearInstance.is_instance(item) and not inline and item in owned:
		return "@%d" % owned.find(item)
	return GearInstance.to_entry(item)


## A worn piece from how _worn_entry saved it.
func _worn(entry) -> Resource:
	if entry is String and entry.begins_with("@"):
		var at := int(entry.substr(1))
		return owned[at] if at >= 0 and at < owned.size() else null
	if entry is String and entry == "":
		return null
	return GearInstance.from_entry(entry, _load)


## `new` takes the place of one copy of `old`: in owned and, when every copy
## owned is worn, in the slot that wears it (when a piece turns into its own
## copy, see GearInstance). Two equal plain pieces are two copies.
func replace_item(old: Resource, new: Resource) -> void:
	var at := owned.find(old)
	if at < 0:
		return
	var worn_slots := AccountChest.worn_count(self, old)
	owned[at] = new
	if worn_slots < owned.count(old) + 1:
		return
	for k in weapons.size():
		if weapons[k] == old:
			weapons[k] = new
			return
	for k in armor.size():
		if armor[k] == old:
			armor[k] = new
			return


func _offer_levels_dict() -> Dictionary:
	var out := {}
	for kind in offer_levels:
		out[str(kind)] = offer_levels[kind]
	return out


static func _default_rules() -> StatRules:
	return CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()


func _offer_paths() -> Dictionary:
	var out := {}
	for kind in offers:
		out[str(kind)] = _paths(offers[kind])
	return out


static func _paths(skills: Array[ActionData]) -> Array:
	return skills.map(func(a: ActionData): return a.resource_path)


## Skills from their paths; a path that no longer exists is skipped.
static func _skills(paths: Array) -> Array[ActionData]:
	var out: Array[ActionData] = []
	for p in paths:
		var a := _load(str(p)) as ActionData
		if a:
			out.append(a)
	return out


## The game data resource at `path`, or null if it's not one.
static func _load(path: String) -> Resource:
	if not path.begins_with(DATA_PREFIX) or not path.ends_with(".tres") or ".." in path:
		return null
	return load(path) if ResourceLoader.exists(path) else null
