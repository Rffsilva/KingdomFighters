class_name CharacterSheet
extends RefCounted
## One character made on the Characters screen: a name, a level, the 6 stats
## and the Skills learned on the way, one level at a time (see
## docs/design/progression.md). Saved by CharacterRoster.

## The Ultimates were retired into 2-bar Supers (docs/design/skill-rework.md,
## 2026-11-03): a save's Ultimates are read as Supers.
enum Kind { SPECIAL, SUPER }

## Precision is the `dexterity` key (kept in saves, data and requirements); Speed is gone (2026-11-26).
const STAT_NAMES := ["Strength", "Intelligence", "Precision", "Spirit", "Carry Weight", "Health"]
const STAT_KEYS := [&"strength", &"intelligence", &"dexterity", &"spirit",
	&"carry_weight", &"vitality"]
const KIND_NAMES := ["Special", "Super"]
## The stats rework (2026-11-01: Stamina on Dexterity, Precision renamed Dexterity,
## Dexterity renamed Speed) reset every character: a saved character from
## before it (`stats_v` below this) is dropped, not migrated. The trinity rework (2026-11-26: five stats, Precision
## replaces Dexterity and Speed) resets every character once more.
const STATS_VERSION := 4
## Skill rework 2 step 3 (2026-11-03): saves before it drop their Skill upgrade picks. Version 3
## (trinity step 6b, 2026-12-02): Skill trees. An older save's tier upgrades and Super modifiers turn into Skill
## levels and tree points once, on load (`_convert_old_upgrades`).
const SKILLS_VERSION := 3

var name := ""
## How the character looks, picked in the character creator.
var appearance := Appearance.new()
## The account's family color ("#rrggbb", "" none): view data stamped on by CharacterRoster.load_saved, sent with
## to_code and never saved in the character itself (it is the account's, FamilyColor).
var family_color := ""
var level := 1
## Experience held toward the next level (docs/design/experience.md).
var xp := 0
## Renown this character earned for its Kingdom and has not handed in yet (XP past the highest level, field
## bosses, gods): the courtyard pays it into the Kingdom on arrival (KingdomState.add_renown).
var renown_owed := 0
## The farthest floor this character has cleared in each dungeon: theme id -> floor (the boss
## floor opens the next dungeon, see DungeonRun.floor_open).
var dungeon_floors := {}
## The Deep (docs/design/the-deep.md): the highest Depth open to this character (0 until the Deep has been
## entered once; DeepRules.open_depth counts it as 1 from the day it opens) and the best Depth cleared, in time or late.
var deep_open := 0
var deep_best := 0
## This week's Depth (DeepConfig.weekly_depth): the calendar week the best time was made in and the clear time in
## ticks (0 for none); a new week forgets it.
var weekly_week := 0
var weekly_ticks := 0
## True for a character that came as text (`from_code`): its floors are not sent, so its `deep_open` already counts
## whether the Deep is open to it (0 when it is not).
var deep_remote := false
## The Kingdom quests (docs/design/quests.md): the ids of the finished ones, and
## the best value of each event counter ("arena_round", "visit_armory", ...).
var quests_done: Array[String] = []
## Side quests taken at the Helper (main quests take themselves), and the one the top bar tracks ("" = the first taken).
var quests_accepted: Array[String] = []
var quest_active := ""
var quest_flags := {}
## Weapon customization (2026-11-03, WeaponChoice): the picked Combo ender
## and Unique of each weapon family, {family: [ender, unique]} (0 = the
## family's own; none saved = both defaults). All moves are open (mastery was
## removed 2026-12-03); an old save's "weapon_mastery" is ignored on load.
var weapon_picks := {}
## When this character was last changed on a device or an account (seconds since
## 1970), written by CharacterRoster.save; 0 for a save from before. It lets the
## sign-in to the game server tell which copy of a character is the newer one.
var saved_at := 0
## The highest level whose stat points were handled on the
## level-up pages. XP raises `level` as it fills, so a level earned in a
## dungeon waits (`levels_to_pick`) until the player has picked its points
## and Skills. -1: all of them (the level itself) until XP is gained.
var picked_level := -1
## Points in each stat, in STAT_KEYS order.
var stats: Array[int] = [0, 0, 0, 0, 0, 0]
## Learned Skills, in the order they were picked.
var specials: Array[ActionData] = []
var supers: Array[ActionData] = []
## The Skills picked at creation from the archetype's starter shelf: usable from
## level 1 whatever their stat requirements (docs/design/skill-upgrades.md).
var starter: Array[ActionData] = []
## The tree points the player spent, by Skill: the Skill's data file -> the node ids, one a point, in
## the order taken (SkillUpgrades). The points not spent follow the Skill's default path.
var upgrades := {}
## The experience each Skill has earned by hitting and healing: the Skill's data file -> damage and
## healing done (SkillUpgrades.level_of).
var skill_xp := {}
## The order the nodes were first taken in ("<file>|<id>"), for the budget (SkillUpgrades.plan).
var tree_log: Array = []
## Auto-spend (2026-11-02): the Trainer spends this character's stat points by
## the archetype's recommended build (RecommendedBuild) as they are earned.
var auto_spend := false
## The weapon picked at the end of creation (a list of one: a fighter holds one weapon, trinity step 4b;
## null = empty). Until it is picked (`weapons_chosen`), the closest archetype preset's is used. A save from
## the two hands keeps its main hand; the off hand's piece becomes a spare the Armory takes in
## (AccountChest.tuck_spares), a retired one (Shield, Seal, Catalyst, Buckler) gold (RetiredGear).
var weapons: Array[WeaponData] = [null]
var weapons_chosen := false
## Gold from retired pieces (RetiredGear) this save held and how many they were, set when it is read (never
## saved): the account that loads the character takes them in once, then clears them.
var retired_gold := 0
var retired_count := 0
## Where an "@index" worn entry of a read save points now that retired pieces left `owned`.
var _owned_map := {}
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

const WEAPON_KEYS := [&"weapon"]
const ARMOR_KEYS := [&"helm", &"gloves", &"chest", &"pants"]
## The Skill slots: Special 1 (LB), Special 2 (RB), the Super (RT) and Special 3 (LT, trinity step 4b: last, so a
## save of 3 slots still reads as it was). The Ultimate slot was retired 2026-11-03; a save's Ultimate fills an
## empty Super slot.
const SET_KINDS := [Kind.SPECIAL, Kind.SPECIAL, Kind.SUPER, Kind.SPECIAL]
const SET_SIZE := 4
## The save's slot format: 2 has the LT slot, older saves read their slots as before.
const SLOTS_VERSION := 2
## Where the slots of a character saved with 3 Specials, 2 Supers and an Ultimate go.
const OLD_SLOTS := [0, 1, 3]
const OLD_ULTIMATE_SLOT := 5
## The Ultimate's slot in a save with 2 Specials, a Super and an Ultimate (a save before SLOTS_VERSION 2).
const ULTIMATE_SLOT := 3
## Only resources from here are loaded from a saved or received character.
const DATA_PREFIX := "res://data/"
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const KINGDOM: KingdomConfig = preload("res://data/kingdom/kingdom_config.tres")
## The skin colors a character can pick are the rig's skin_tones.
const RIG: SpriteRig = preload("res://art/human/rig.tres")


func _init() -> void:
	set_skills.resize(SET_SIZE)


## Starts the character as `a`: its starting stat points and gear, worn,
## and nothing else owned. `picked` is the weapon chosen at creation
## (2026-10-28); none: the archetype's own.
func start_as(a: ArchetypeData, picked: Array[WeaponData] = []) -> void:
	archetype = a.id
	stats.assign(a.starting_stats.duplicate())
	while stats.size() < STAT_KEYS.size():
		stats.append(0)
	weapons.assign(picked.duplicate() if picked.size() == 1 else a.weapons.duplicate())
	armor.assign(a.armor.duplicate())
	weapons_chosen = true
	armor_chosen = true
	owned = a.starting_gear(weapons)


## Gives the character its archetype's fixed kit (ArchetypeData.fixed_kit) for
## the weapons it holds.
func start_fixed_kit(a: ArchetypeData) -> void:
	start_kit(a.fixed_kit([weapons[0]]))


## Gives the character its first kit: `picks` are the Specials (3) and the Super
## chosen from the archetype's shelf, in slot order (SET_KINDS). They are learned,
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
			if skill and skill.is_body_skill() and skill not in known:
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


## Stat points earned and not spent yet.
func stat_points_owed(rules: StatRules) -> int:
	return maxi(points_at(level, rules) - spent_points(), 0)


func learned(kind: Kind) -> Array[ActionData]:
	return [specials, supers][kind]


func knows(skill: ActionData) -> bool:
	return skill in specials or skill in supers


## The tree points the player spent on `skill`, in order.
func upgrade_picks(skill: ActionData) -> Array:
	return upgrades.get(skill.data_path(), [])


## The Skill's level, 1 to 20.
func skill_level(skill: ActionData) -> int:
	return SkillUpgrades.level_of(int(skill_xp.get(skill.data_path(), 0)))


## The Skill levels by file, for the fighter.
func skill_levels() -> Dictionary:
	var out := {}
	for path in skill_xp:
		out[path] = SkillUpgrades.level_of(int(skill_xp[path]))
	return out


## Adds `amount` experience to the Skill file `path`. Returns the levels gained.
func add_skill_xp(path: String, amount: int) -> int:
	if amount <= 0 or path == "":
		return 0
	var before := SkillUpgrades.level_of(int(skill_xp.get(path, 0)))
	var top := SkillUpgrades.xp_at(SkillUpgrades.max_level())
	skill_xp[path] = mini(int(skill_xp.get(path, 0)) + amount, top)
	return SkillUpgrades.level_of(int(skill_xp[path])) - before


## The points of `skill` the player has not spent (they follow the default path by themselves).
func points_left(skill: ActionData) -> int:
	return maxi(SkillUpgrades.points_at(skill_level(skill)) - upgrade_picks(skill).size(), 0)


## Whether `skill` is known, has a point left and a node to put it in.
func can_upgrade(skill: ActionData) -> bool:
	return knows(skill) and points_left(skill) > 0 and not SkillUpgrades.choices(skill, upgrade_picks(skill)).is_empty()


## Spends a point of `skill` on node `id`. False (nothing changes) when the Skill isn't known,
## it has no point left (`free` ignores the points: a Survivor run's cards) or `id` isn't one of
## its next choices.
func pick_upgrade(skill: ActionData, id: String, free := false) -> bool:
	var picks := upgrade_picks(skill)
	if not knows(skill) or (not free and points_left(skill) <= 0) or id not in SkillUpgrades.choices(skill, picks):
		return false
	if SkillUpgrades.rank_of(picks, id) == 0:
		tree_log.append("%s|%s" % [skill.data_path(), id])
	upgrades[skill.data_path()] = picks + [id]
	return true


## Spends points to reach node `id`: the nodes above it that hold no point of the player's yet
## (one each), then one in `id`. False (nothing changes) when the points left do not cover them
## or the node is full.
func pick_toward(skill: ActionData, id: String) -> bool:
	var picks := upgrade_picks(skill)
	if SkillUpgrades.node(skill, id).is_empty() or SkillUpgrades.rank_of(picks, id) >= SkillUpgrades.max_rank(skill, id):
		return false
	var chain: Array[String] = []
	var n := SkillUpgrades.node(skill, id)
	while not n.is_empty() and n.parent != "":
		if SkillUpgrades.rank_of(picks, str(n.parent)) == 0:
			chain.push_front(str(n.parent))
		n = SkillUpgrades.node(skill, str(n.parent))
	if SkillUpgrades.is_capstone(SkillUpgrades.node(skill, id)):
		# A capstone needs the tree to hold its points first: the points unspent follow the default path to there.
		var held: Array = picks.duplicate()
		for d in SkillUpgrades.default_picks(skill):
			if held.size() >= SkillUpgrades.capstone_points():
				break
			if str(d) in SkillUpgrades.choices(skill, held):
				held.append(str(d))
				chain.append(str(d))
		if held.size() < SkillUpgrades.capstone_points():
			return false
	if chain.size() + 1 > points_left(skill):
		return false
	for link in chain:
		pick_upgrade(skill, link)
	return pick_upgrade(skill, id)


## Gives the points of `skill` (all Skills when null) back: they follow the default path again.
## Free, any time.
func reset_tree(skill: ActionData = null) -> void:
	if skill == null:
		upgrades.clear()
		tree_log.clear()
		return
	var path := skill.data_path()
	upgrades.erase(path)
	tree_log = tree_log.filter(func(e): return not str(e).begins_with(path + "|"))


## The old tier upgrades and Super modifiers of a save from before the Skill trees, turned into
## Skill levels and tree points once: each old tier picked is 3 Skill levels (a full old tree is
## level 10); a Super modifier carried is a point in the node of the same id and a level.
func _convert_old_upgrades(old_upgrades, old_mods) -> void:
	if old_upgrades is Dictionary:
		for key in old_upgrades:
			var skill := _load(str(key)) as ActionData
			if skill == null or SkillSwaps.is_retired(str(key)) or not old_upgrades[key] is Array:
				continue
			var level := mini(1 + 3 * old_upgrades[key].size(), SkillUpgrades.max_level())
			skill_xp[str(key)] = maxi(int(skill_xp.get(str(key), 0)), SkillUpgrades.xp_at(level))
	if old_mods is Dictionary:
		for key in old_mods:
			var sup := _load(str(key)) as ActionData
			if sup == null or SkillSwaps.is_retired(str(key)) or not old_mods[key] is Array:
				continue
			var picks: Array = []
			for id in old_mods[key]:
				var chain := []
				var n := SkillUpgrades.node(sup, str(id))
				while not n.is_empty():
					chain.push_front(str(n.id))
					n = SkillUpgrades.node(sup, str(n.parent)) if n.parent != "" else {}
				if chain.is_empty():
					continue
				for link in chain:
					if SkillUpgrades.rank_of(picks, link) == 0:
						picks.append(link)
			if SkillUpgrades.valid(sup, picks) and not picks.is_empty():
				upgrades[str(key)] = picks
				for link in picks:
					var entry := "%s|%s" % [key, link]
					if entry not in tree_log:
						tree_log.append(entry)
				skill_xp[str(key)] = maxi(int(skill_xp.get(str(key), 0)), SkillUpgrades.xp_at(1 + picks.size()))


## The kind of a learned Skill, -1 when it isn't learned.
func kind_of(skill: ActionData) -> int:
	for k in Kind.size():
		if skill in learned(k):
			return k
	return -1


## A FighterStats with this character's level and stats, for StatRules
## totals and Skill requirements: a copy of `base` (its base numbers) when
## given.
func fighter_stats(base: FighterStats = null) -> FighterStats:
	var s: FighterStats = base.duplicate() if base else FighterStats.new()
	s.display_name = name
	s.appearance = appearance
	appearance.family = FamilyColor.parse(family_color)
	s.level = level
	for k in STAT_KEYS.size():
		s.set(STAT_KEYS[k], stats[k] if k < stats.size() else 0)
	s.free_skills = starter.duplicate()
	s.upgrades = upgrades.duplicate(true)
	s.skill_levels = skill_levels()
	s.tree_log = tree_log.duplicate()
	s.learned_specials = specials.duplicate()
	s.learned_supers = supers.duplicate()
	# Its picked weapons are in its hands, so a question about what it holds
	# (a typed Skill's weapon, the loot's lean) never falls back to the Fists.
	if weapons_chosen:
		for k in WEAPON_KEYS.size():
			s.set(WEAPON_KEYS[k], weapons[k] if k < weapons.size() else null)
	return s


## A ready-to-fight fighter for the Training Room and the Duel Pit: this
## character's level, stats and learned Skills on top of `base`, with its
## picked weapons and armor (those of the archetype preset closest to its
## combat stats, `presets`, until they're picked; no stat
## requirements). The picked Skills are equipped, those the weapons can use
## and whose requirements are met; until they're picked, the learned Skills
## the weapons can use (Neutral ones always) in the order they were learned,
## 3 Specials and a Super.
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
		var fitted := fit_armor(worn, rules.carry_capacity(s) - weapon_weight(s))
		for k in ARMOR_KEYS.size():
			s.set(ARMOR_KEYS[k], fitted[k])
	var in_hand := hands(s)
	if skills_chosen:
		s.specials = set_slots(Kind.SPECIAL, in_hand, s)
		s.supers = set_slots(Kind.SUPER, in_hand, s)
		SkillUpgrades.bake_kit(s, upgrades, skill_levels(), tree_log)
		WeaponChoice.bake(s, self)
		return s
	s.specials = _equip(specials, FighterStats.SPECIAL_SLOTS, in_hand, [], s)
	s.supers = _equip(supers, FighterStats.SUPER_SLOTS, in_hand, [], s)
	SkillUpgrades.bake_kit(s, upgrades, skill_levels(), tree_log)
	WeaponChoice.bake(s, self)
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
	var next := {Kind.SPECIAL: 0, Kind.SUPER: 0}
	for i in SET_SIZE:
		var list: Array = p.specials if SET_KINDS[i] == Kind.SPECIAL else p.supers
		var n: int = next[SET_KINDS[i]]
		set_skills[i] = list[n] if n < list.size() else null
		next[SET_KINDS[i]] = n + 1


## The weight of armor pieces (nulls allowed): limited by the carry capacity.
static func armor_weight(pieces: Array) -> int:
	var total := 0
	for piece in pieces:
		if piece:
			total += piece.weight
	return total


## What the weapon in hand weighs (it is never the piece that comes off: the armor fits the room it leaves).
static func weapon_weight(s: FighterStats) -> int:
	return s.weapon.weight if s.weapon != null else 0


## `pieces` (by slot, nulls allowed) with pieces taken off, from the top
## (helm, gloves, chest, pants) down, until they weigh no more than
## `capacity`. Carry capacity is a hard limit: a piece fits or it does not.
static func fit_armor(pieces: Array, capacity: int) -> Array:
	var out := pieces.duplicate()
	for k in out.size():
		if armor_weight(out) <= capacity:
			break
		out[k] = null
	return out


## Takes off the worn armor that is over the carry capacity, from the top
## down (a respec can lower the capacity). The pieces stay in `owned`, and
## the Armory takes them in as spares. Returns how many came off.
func shed_overweight(rules: StatRules) -> int:
	if not armor_chosen:
		return 0
	var stats := fighter_stats()
	var fitted := fit_armor(armor, rules.carry_capacity(stats) - weapon_weight(stats))
	var removed := 0
	for k in armor.size():
		if armor[k] != null and fitted[k] == null:
			armor[k] = null
			removed += 1
	return removed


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


## Whether anything waits at the Trainer: stat points (levels give stats only
## since skill rework 2, step 3).
func has_pending(_rules: StatRules = null) -> bool:
	return levels_to_pick() > 0


## The highest level whose stat points were handled.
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


## Writes down that Depth `depth` of the Deep was cleared, `in_time` or late (DeepRules.record). Returns
## {first: whether it is a new best Depth, opened: whether it opened the next Depth}.
func record_deep(depth: int, in_time: bool, last_depth: int) -> Dictionary:
	var first := depth > deep_best
	if first:
		deep_best = depth
	var opened := false
	if in_time and depth >= deep_open and depth < last_depth:
		deep_open = depth + 1
		opened = true
	elif deep_open < 1:
		deep_open = 1
	return {"first": first, "opened": opened}


## Writes down a clear of this week's Depth in `ticks` of the sand clock; the best time of the week is kept.
## Returns whether it is a new best (a new week starts again).
func record_weekly(week: int, ticks: int) -> bool:
	if ticks <= 0:
		return false
	if week != weekly_week:
		weekly_week = week
		weekly_ticks = 0
	if weekly_ticks > 0 and ticks >= weekly_ticks:
		return false
	weekly_ticks = ticks
	return true


## This character's best time of `week` in ticks, 0 for none.
func weekly_best(week: int) -> int:
	return weekly_ticks if weekly_week == week else 0


## Writes down that quest event `key` reached `value` (the best value is kept).
## Returns whether it was new.
func note_quest(key: String, value := 1) -> bool:
	if value <= int(quest_flags.get(key, 0)):
		return false
	quest_flags[key] = value
	return true


## Counts one more of quest event `key` (a attribute set, an upgrade, ...).
func bump_quest(key: String) -> void:
	note_quest(key, int(quest_flags.get(key, 0)) + 1)


## What `amount` XP becomes when paid to this character with the Training yard's `bonus_tenths`. gain_xp pays exactly this,
## and every place that shows XP before it is paid (end screens, the XP bar, reward lines) shows this, so they cannot drift.
func xp_with_bonus(amount: int, rules: StatRules, bonus_tenths := 0) -> int:
	if bonus_tenths > 0 and level < rules.max_level:
		return amount + amount * bonus_tenths / 1000
	return amount


## Adds experience: levels rise as it fills (the level-up pages are shown for
## them later), and it is dropped at the highest level. Returns the levels
## gained.
## `bonus_tenths` is the Training yard's tenths of a percent more, for a character under the highest level.
func gain_xp(amount: int, rules: StatRules, config: XpConfig, bonus_tenths := 0) -> int:
	var before := level
	amount = xp_with_bonus(amount, rules, bonus_tenths)
	picked_level = picked()
	var spilled := XpRules.spill(config, level, xp, amount, rules.max_level)
	var renown := spilled * KINGDOM.xp_renown_percent / 100 + (maxi(amount, 0) - spilled) * KINGDOM.renown_share_percent / 100
	renown_owed += renown * (100 + feast_renown) / 100
	feast_renown = 0
	var result := XpRules.add_xp(config, level, xp, amount, rules.max_level)
	level = result[0]
	xp = result[1]
	return level - before


## Honey cake (Trades step 2): the percent more Renown the next `gain_xp` hands in, set by the pay point just before it
## (KingdomDues.note_pay, DungeonRewards.grant) and used up by it. Never saved.
static var feast_renown := 0


## Renown earned for the Kingdom by a deed (a field boss, a god), kept until the courtyard hands it in.
func earn_renown(amount: int) -> void:
	renown_owed += maxi(amount, 0)


## `inline_worn`: gear with attributes is written whole instead of pointing into
## `owned` (a character sent as text has no owned list).
func to_dict(inline_worn := false) -> Dictionary:
	var out := {
		"name": name,
		"appearance": appearance.to_dict(),
		"level": level,
		"xp": xp,
		"renown_owed": renown_owed,
		"dungeon_floors": dungeon_floors.duplicate(),
		"deep_open": deep_open,
		"deep_best": deep_best,
		"weekly_week": weekly_week,
		"weekly_ticks": weekly_ticks,
		"quests_done": quests_done.duplicate(),
		"quest_flags": quest_flags.duplicate(),
		"quests_accepted": quests_accepted.duplicate(),
		"quest_active": quest_active,
		"picked_level": picked(),
		"stats": stats.duplicate(),
		"stats_v": STATS_VERSION,
		"specials": _paths(specials),
		"supers": _paths(supers),
		"auto_spend": auto_spend,
		"upgrades": upgrades.duplicate(true),
		"weapon_picks": weapon_picks.duplicate(true),
		"skill_xp": skill_xp.duplicate(),
		"tree_log": tree_log.duplicate(),
		"starter": _paths(starter),
		"skills_v": SKILLS_VERSION,
		"slots_v": SLOTS_VERSION,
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
	c.deep_open = maxi(int(d.get("deep_open", 0)), 0)
	c.deep_best = maxi(int(d.get("deep_best", 0)), 0)
	c.weekly_week = maxi(int(d.get("weekly_week", 0)), 0)
	c.weekly_ticks = maxi(int(d.get("weekly_ticks", 0)), 0)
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
	c.renown_owed = maxi(int(d.get("renown_owed", 0)), 0)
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
	# Before the trinity rework (stats_v 4) Speed was the 5th entry: its points go to Precision.
	if int(d.get("stats_v", 0)) < 4 and saved.size() >= 5:
		saved = saved.duplicate()
		saved[2] = int(saved[2]) + int(saved[4])
		saved.remove_at(4)
	for k in mini(saved.size(), c.stats.size()):
		c.stats[k] = int(saved[k])
	c.specials = _skills(d.get("specials", []))
	c.supers = _skills(d.get("supers", []))
	# A save from before 2026-11-03: its Ultimates are 2-bar Supers now.
	for a in _skills(d.get("ultimates", [])):
		if a not in c.supers:
			c.supers.append(a)
	c.auto_spend = bool(d.get("auto_spend", false))
	c.starter = _skills(d.get("starter", []))
	# Skill trees (skills_v 3): the points spent, the Skills' experience and the order nodes were taken.
	var saved_skill_v := int(d.get("skills_v", 0))
	var saved_xp = d.get("skill_xp", {})
	if saved_xp is Dictionary:
		for key in saved_xp:
			if not SkillSwaps.is_retired(str(key)) and int(saved_xp[key]) > 0:
				c.skill_xp[str(key)] = clampi(int(saved_xp[key]), 0, SkillUpgrades.xp_at(SkillUpgrades.max_level()))
	if saved_skill_v >= SKILLS_VERSION:
		var saved_upgrades = d.get("upgrades", {})
		if saved_upgrades is Dictionary:
			for key in saved_upgrades:
				if SkillSwaps.is_retired(str(key)):
					continue
				var skill := _load(str(key)) as ActionData
				var picks: Array = []
				if saved_upgrades[key] is Array:
					picks = saved_upgrades[key].map(func(id): return str(id))
				if skill != null and SkillUpgrades.valid(skill, picks) and not picks.is_empty():
					c.upgrades[str(key)] = picks
		var saved_log = d.get("tree_log", [])
		if saved_log is Array:
			c.tree_log = saved_log.map(func(e): return str(e))
	elif saved_skill_v >= 2:
		c._convert_old_upgrades(d.get("upgrades", {}), d.get("super_mods", {}))
	var saved_weapon_picks = d.get("weapon_picks", {})
	if saved_weapon_picks is Dictionary:
		for key in saved_weapon_picks:
			var pair = saved_weapon_picks[key]
			if pair is Array and pair.size() >= 2:
				c.weapon_picks[str(key)] = [clampi(int(pair[0]), 0, 9), clampi(int(pair[1]), 0, 9)]
	# Retired pieces (RetiredGear) are not kept: they are turned into gold, which the account takes in
	# (`retired_gold`). The worn "@index" entries follow the list's new positions (`_owned_map`).
	var saved_owned: Array = d.get("owned", [])
	for i in saved_owned.size():
		var entry = saved_owned[i]
		var gold := RetiredGear.gold_of_entry(entry)
		if gold > 0:
			c.retired_gold += gold
			c.retired_count += 1
			continue
		var item := GearInstance.from_entry(entry, _load)
		if item is WeaponData or item is ArmorData:
			c._owned_map[i] = c.owned.size()
			c.owned.append(item)
	var saved_weapons: Array = d.get("weapons", [])
	# A worn piece written whole (no "@index") that was retired also turns into gold.
	for entry in saved_weapons:
		var gold := RetiredGear.gold_of_entry(entry)
		if gold > 0 and not (entry is String and entry.begins_with("@")):
			c.retired_gold += gold
			c.retired_count += 1
	# A save from the two hands keeps its main hand; the off hand's piece stays owned (a spare for the Armory)
	# unless it was a retired item (RetiredGear turns those into gold when the save is read).
	for k in mini(saved_weapons.size(), c.weapons.size()):
		c.weapons[k] = c._worn(saved_weapons[k]) as WeaponData
	if saved_weapons.size() > 1 and saved_weapons[1] != null and not RetiredGear.is_retired(RetiredGear.path_of(saved_weapons[1])):
		var off := c._worn(saved_weapons[1]) as WeaponData
		if off != null and not GearInstance.is_instance(off) and c.owned.count(off) == 0:
			c.owned.append(off)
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
	if int(d.get("slots_v", 1)) >= SLOTS_VERSION:
		for k in mini(saved_skills.size(), c.set_skills.size()):
			c.set_skills[k] = _load(str(saved_skills[k])) as ActionData
	elif saved_skills.size() >= 6:
		# Saved with 3 Specials, 2 Supers and an Ultimate: the first 2 Specials and the first Super stay.
		for k in OLD_SLOTS.size():
			c.set_skills[k] = _load(str(saved_skills[OLD_SLOTS[k]])) as ActionData
		ult_slot = OLD_ULTIMATE_SLOT
	else:
		for k in mini(saved_skills.size(), c.set_skills.size()):
			c.set_skills[k] = _load(str(saved_skills[k])) as ActionData
		# A save before the LT slot: its 4th entry, if any, is the retired Ultimate, never a Special.
		c.set_skills[3] = null
		ult_slot = ULTIMATE_SLOT if saved_skills.size() > ULTIMATE_SLOT else -1
	# The retired Ultimate slot (2026-11-03): its Skill takes an empty Super slot.
	var super_slot := SET_KINDS.find(Kind.SUPER)
	if ult_slot >= 0 and c.set_skills[super_slot] == null:
		c.set_skills[super_slot] = _load(str(saved_skills[ult_slot])) as ActionData
	# Two cut Skills swapped for the same kept one (SkillSwaps) take one slot.
	for k in c.set_skills.size():
		if c.set_skills[k] != null and c.set_skills.find(c.set_skills[k]) < k:
			c.set_skills[k] = null
	c.skills_chosen = bool(d.get("skills_chosen", false))
	c.archetype = StringName(str(d.get("archetype", "")))
	c._owned_map = {}
	return c


## The character as one line of text, to send to the other player in
## Online duels: name, look, level, stats, learned Skills, weapons, armor and
## the equipped Skills.
func to_code() -> String:
	var d := to_dict(true)
	d.erase("xp")
	d.erase("renown_owed")
	d.erase("dungeon_floors")
	# The Deep's open Depth, as the Gatekeeper's party rule and the banner need it (the floors it comes from stay home).
	d["deep_open"] = DeepRules.open_depth(self)
	var family := FamilyColor.clean(family_color)
	if family != "" and family != FamilyColor.NONE:
		d["family"] = family
	d.erase("quests_done")
	d.erase("quest_flags")
	d.erase("quests_accepted")
	d.erase("quest_active")
	d.erase("picked_level")
	d.erase("auto_spend")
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
	c.family_color = FamilyColor.clean(d.get("family", ""))
	c.appearance.family = FamilyColor.parse(c.family_color)
	c.deep_remote = true
	c.name = c.name.left(24)
	c.level = clampi(c.level, 1, rules.max_level)
	var budget := points_at(c.level, rules)
	for k in c.stats.size():
		c.stats[k] = clampi(c.stats[k], 0, budget)
		budget -= c.stats[k]
	return c


## How a worn piece is saved: "" for none, its data path, or for a piece with
## attributes "@" and its place in `owned` (written whole when `inline` or not owned).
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
		if not _owned_map.is_empty():
			at = int(_owned_map.get(at, -1))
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


static func _default_rules() -> StatRules:
	return CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()


static func _paths(skills: Array[ActionData]) -> Array:
	return skills.map(func(a: ActionData): return a.resource_path)


## Skills from their paths; a path that no longer exists is skipped.
static func _skills(paths: Array) -> Array[ActionData]:
	var out: Array[ActionData] = []
	for p in paths:
		var a := _load(str(p)) as ActionData
		if a and a not in out:
			out.append(a)
	return out


## The game data resource at `path`, or null if it's not one.
static func _load(path: String) -> Resource:
	path = SkillSwaps.of(path)
	if not path.begins_with(DATA_PREFIX) or not path.ends_with(".tres") or ".." in path:
		return null
	return load(path) if ResourceLoader.exists(path) else null
