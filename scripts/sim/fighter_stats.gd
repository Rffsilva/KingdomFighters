class_name FighterStats
extends Resource
## Tunable numbers for one fighter: its base numbers (at level 1, with no
## stats), level, stats, loadout and armor. What levels and stats add on top
## is in StatRules (see FighterState for the totals).

## Which poise levels a fighter flinches from. Players are always NORMAL.
enum Rank { NORMAL, CHAMPION, ELITE, BOSS }

@export var display_name: String
@export var max_health := 100
## Whether Health regenerates: 1% of max Health a second (StatRules), nothing
## else adds to it. Players and the tutorial's students do, soldiers and dummies don't.
@export var health_regen := false
## Base max Mana at level 1 (StatRules adds levels, Intelligence and armor).
@export var max_mana := 100
## Pixels per second.
@export var move_speed := 260
## Pixels.
@export var body_radius := 24
@export var rank: Rank = Rank.NORMAL

@export_group("Race")
## The race (multipliers on a human) and the unit type inside it. Empty:
## a human Fighter. Units that can't do something (a Grunt can't block) are
## held back by the sim, whatever the loadout.
@export var race: RaceData
@export var unit: UnitData
## The named Fighter of a race this is (RaceFighterData id), empty for anyone else.
@export var race_fighter: StringName = &""

@export_group("Stats")
## 1 to 30 (StatRules.max_level). Each level past 1 adds Health and carry capacity
## (see StatRules) and stat points to spend.
@export var level := 1
## Levels a Deep monster has past StatRules.max_level (docs/design/the-deep.md): they count as levels for Health
## and a monster's damage. 0 for everyone else (a player's level stops at the top).
@export var deep_levels := 0
## The Deep's curses on a monster (docs/design/the-deep.md): its damage and Health in percent on top of its race's
## and unit's, and whether it drops no potions.
@export var curse_damage_percent := 100
@export var curse_health_percent := 100
@export var curse_no_potions := false
## The 4 combat stats (Strength, Intelligence, Dexterity (shown as Agility, once Precision), Spirit), Carry Weight and the Health
## stat. All start at 0 (the Speed stat went in the trinity rework, 2026-11-26). What
## each one does is in StatRules; they count as raw points.
@export var strength := 0
@export var intelligence := 0
@export var dexterity := 0
@export var spirit := 0
@export var carry_weight := 0
## The Health stat (key `vitality`, shown as "Health"): flat Health per point.
@export var vitality := 0

## How the fighter looks (an Appearance: sex, face, hair, skin), for the
## painter only; null = the default look. The sim never reads it.
@export var appearance: Resource

## The Skill slots of the kit: 3 Specials (LB, RB, LT) and 1 Super (the Ultimate slot was
## retired, docs/design/skill-rework.md).
const SPECIAL_SLOTS := 3
const SUPER_SLOTS := 1
## How many Specials the fighter uses: SPECIAL_SLOTS, more in a Survivors run
## (docs/design/survivors.md), where they all fire by themselves.
@export var special_slots := SPECIAL_SLOTS

@export_group("Loadout")
## The one weapon the fighter holds (trinity step 4b: no off hand). With none the fighter uses the
## default weapon (Fists). A shield weapon also gives Block on Y.
@export var weapon: WeaponData
## The picked Combo ender and Unique of the weapon's family (0 is the family's own), for presets and Race
## Fighters; read by WeaponPicks.baked where the stats become a fighter, never by the sim.
@export var ender_pick := 0
@export var unique_pick := 0
@export var dodge: ActionData

## Specials on LB, RB and LT, in that order. Empty entries mean no Special.
@export var specials: Array[ActionData] = []
## The Super (later entries are unused).
@export var supers: Array[ActionData] = []

@export_group("Learned")
## Every Skill the fighter has learned on the way to its level (one Special
## every 3 levels, a Super every 5), equipped or not.
## Only shown for now: the Character tab can still equip any Skill.
## Skills whose stat requirements don't apply (a character's starter Skills, see
## CharacterSheet.starter).
@export var free_skills: Array[ActionData] = []
## The tree points the player spent, by Skill file (CharacterSheet.upgrades); the equipped
## Skills already carry the active ones baked in (SkillUpgrades.bake_kit).
@export var upgrades := {}
## The Skill levels by Skill file (CharacterSheet.skill_levels), 1 when missing, and the order
## the nodes were first taken in (CharacterSheet.tree_log): what the tree plan is built from.
@export var skill_levels := {}
@export var tree_log: Array = []
## What the last bake made of the equipped Skills' trees (SkillUpgrades.plan): the points they
## have, the active ones and the nodes the budget left inactive. View side, for the menus.
@export var skill_plan := {}
@export var learned_specials: Array[ActionData] = []
@export var learned_supers: Array[ActionData] = []

@export_group("Armor")
@export var helm: ArmorData
@export var gloves: ArmorData
@export var chest: ArmorData
@export var pants: ArmorData

@export_group("AI")
## Set for computer-controlled fighters. The AI ignores the fighter's input.
@export var ai: AiProfile

@export_group("Drops")
## What a fighter drops when it dies, besides the potion its unit type may
## drop (UnitData.potion_drop_percent): a mini-boss's burst of gold coins (how
## many, and what each is worth) and potions that always drop.
@export var drop_coins := 0
@export var coin_value := 0
@export var drop_potions := 0

@export_group("Team")
## Fighters of the same team (1 or more) never hit each other and the AI never
## targets them: the players of a dungeon party are one team, its monsters
## another. Team 0 (the default) is on nobody's side: duels, the arena and
## the Training Room are everyone against everyone. See CombatSim.hostile.
@export var team := 0

@export_group("Prototype")
## Refill health when it reaches 0, instead of dying.
@export var refill_on_ko := true
## A defeat leaves a tombstone that the fighter's team can break to bring them
## back (co-op dungeons, SimConfig.tombstone_hits).
@export var tombstone := false
## Training options: Stamina always full (a dodge is always free), Specials always ready.
@export var infinite_dodges := false
## Bosses and gods never tire (Stamina, 2026-12-09): they pay no Stamina, so their kits never stall. Every boss is
## tireless by its category; this flag gives it to any other unit.
@export var tireless := false
@export var infinite_specials := false
@export var infinite_super := false
## When above 0, the fighter is a training dummy that presses light attack
## toward the nearest fighter every this many ticks.
@export var ai_attack_interval := 0
## A copy of a fighter who plays on someone else's screen (Online mode): it
## walks and acts from the inputs it is sent, but can't hit or be hit, and
## nobody's attack locks onto it.
@export var replica := false
## How many players the monster was made for (dungeon party, Arena party): a
## monster made for more than one has more Health and a bigger poise bar
## (StatRules.coop_health_percent, CombatSim.poise_max_of). Players and
## everyone in a duel stay at 1, so PvP never changes.
@export var party_scale := 1
## Survivor mode run boons (docs/design/survivors.md): every area action's
## radius, and Special recharge and Super gauge gain, in percent of normal.
@export var run_area_percent := 100
@export var run_recovery_percent := 100


# --- Race and unit: multipliers on a human Fighter (percent) ---

## Ticks a defeated fighter of this race lies as a pile of bones before it
## gets up (0: it stays down), see RaceData.revive_ticks.
func revive_ticks() -> int:
	return race.revive_ticks if race else 0


## A copy of these stats of race `r` and unit `u` (either may be null: a
## human Fighter).
func with_race(r: RaceData, u: UnitData) -> FighterStats:
	var copy: FighterStats = duplicate()
	copy.race = r
	copy.unit = u
	return copy


## A copy wearing a soldier's gear (decided 2026-10-25): the unit type's armor
## and, from the race's soldier weapons, the `variant`th one its unit type
## carries (a Grunt's cleaver, then its bow). Without a unit, or a race or unit
## with nothing set, that part stays as it is. The weapon fills both hands. A
## unit with a weapon, Skills or an AI of its own (a Boss) brings those.
## The upgrade nodes picked for `skill`, in order.
func upgrades_of(skill: ActionData) -> Array:
	return upgrades.get(skill.data_path(), [])


func equipped_as_soldier(variant := 0, dungeon_only := false, archer := false) -> FighterStats:
	var copy: FighterStats = duplicate()
	if unit == null:
		return copy
	for slot in ["helm", "gloves", "chest", "pants"]:
		if unit.get(slot):
			copy.set(slot, unit.get(slot))
	# A race with armor of its own for this unit type wears it instead (a boss keeps its own: no unit id matches).
	if race:
		for piece in race.soldier_armor_for(unit.id):
			copy.set(["helm", "gloves", "chest", "pants"][piece.slot], piece)
	if unit.weapon:
		copy.weapon = unit.weapon
	elif race:
		var options := race.soldier_weapons_for(unit.id, dungeon_only)
		var bow := race.archer_weapon_for(unit.id) if archer else null
		if bow:
			copy.weapon = bow
		elif not options.is_empty():
			copy.weapon = options[variant % options.size()]
	if not unit.specials.is_empty():
		copy.specials = unit.specials.duplicate()
		copy.supers = []
	if unit.ai:
		copy.ai = unit.ai
	return copy


func health_percent() -> int:
	return _stacked(&"health_percent", &"health_percent") * curse_health_percent / 100


func mana_percent() -> int:
	return _stacked(&"mana_percent", &"")


func dodge_percent() -> int:
	return _stacked(&"dodge_percent", &"")


func spirit_percent() -> int:
	return _stacked(&"spirit_percent", &"")


func damage_percent() -> int:
	return _stacked(&"damage_percent", &"damage_percent") * curse_damage_percent / 100


func speed_percent() -> int:
	return _stacked(&"speed_percent", &"speed_percent")


func size_percent() -> int:
	return _stacked(&"size_percent", &"size_percent")


func carry_weight_percent() -> int:
	return _stacked(&"carry_weight_percent", &"")


## The race's percent times the unit's, each 100 when absent.
func _stacked(race_key: StringName, unit_key: StringName) -> int:
	var percent := int(race.get(race_key)) if race else 100
	if unit and unit_key != &"":
		percent = percent * int(unit.get(unit_key)) / 100
	return percent


## `px` (a reach, a half width) scaled by the body size.
func scaled(px: int) -> int:
	return px * size_percent() / 100


## The body's radius in the sim, after the race and unit's size.
func radius() -> int:
	return maxi(1, scaled(body_radius))


## The name to show: "Goblin Grunt" for a race and unit, else the fighter's own.
func title() -> String:
	if unit and unit.category == UnitData.Category.BOSS:
		return unit.display_name
	if race_fighter != &"":
		return display_name
	var parts: Array[String] = []
	if race and race.id != &"human":
		parts.append(race.display_name)
	if unit and unit.category == UnitData.Category.SOLDIER:
		parts.append(unit.display_name)
	return " ".join(parts) if not parts.is_empty() else display_name


## The rank in play: the unit's, else the fighter's own.
func effective_rank() -> int:
	return unit.rank if unit else rank


## Whether this fighter's strong attacks are painted and wound up (UnitData.telegraphs).
func telegraphs() -> bool:
	return unit != null and unit.telegraphs


func can_block() -> bool:
	return unit == null or unit.can_block


func uses_skills() -> bool:
	return unit == null or unit.uses_skills


## Soldiers and dummies (units with no Skills) have no Mana.
func has_mana() -> bool:
	return uses_skills()


func has_super_gauge() -> bool:
	return unit == null or unit.has_super_gauge


## The dodge, or null for a unit that can't dodge.
func usable_dodge() -> ActionData:
	return dodge if unit == null or unit.can_dodge else null


## The percent of the damage the race deals while under its rage's Health (see
## RaceData.rage_damage_percent), and the Health it starts under (percent of the maximum).
func rage_damage_percent() -> int:
	return race.rage_damage_percent if race else 100


func rage_below_health_percent() -> int:
	return race.rage_below_health_percent if race else 0


## Health regained per second, in percent of the maximum (a race's passive).
func race_regen_percent() -> int:
	if unit != null and not unit.race_regen:
		return 0
	return race.regen_percent_per_second if race else 0


## The status the race's hits add (RaceData.touch_status), or null.
func touch_status() -> BuffData:
	return race.touch_status if race else null


## The percent of the damage taken that the race keeps (RaceData.damage_taken_percent).
func damage_taken_percent() -> int:
	return race.damage_taken_percent if race else 100


## The dodge's distance, in percent (a race's passive can lengthen it).
func dodge_distance_percent() -> int:
	return race.dodge_distance_percent if race else 100


## The main-hand weapon.
func main_hand() -> WeaponData:
	return weapon


## The weapons that attack: the one in hand, Fists with none.
func attack_weapons(default_weapon: WeaponData) -> Array[WeaponData]:
	return held_weapons(default_weapon)


## Whether Y is Block: the weapon in hand is a shield weapon (WeaponData.blocks).
func has_shield() -> bool:
	return weapon != null and weapon.blocks()


## The weapon in hand (a list of one), or `default_weapon` (Fists) with none.
func held_weapons(default_weapon: WeaponData) -> Array[WeaponData]:
	var held: Array[WeaponData] = []
	if weapon:
		held.append(weapon)
	elif default_weapon:
		held.append(default_weapon)
	return held


## The Specials (SPECIAL_SLOTS of them). The
## kit has 2 Specials and 1 Super (docs/design/archive/combat-rework.md); the third
## Special and the second Super that older data lists stay unused until the
## Skill pools are redone (stage 6).
func specials_of() -> Array[ActionData]:
	if not uses_skills():
		return []
	return specials if is_boss() else _first(specials, special_slots)


## The Super (SUPER_SLOTS of them).
func supers_of() -> Array[ActionData]:
	if not uses_skills():
		return []
	return supers if is_boss() else _first(supers, SUPER_SLOTS)


## Whether this fighter pays no Stamina (a boss or god, or the data flag).
func is_tireless() -> bool:
	return tireless or is_boss()


## A boss keeps the kit its data lists (docs/design/bosses.md).
func is_boss() -> bool:
	return unit != null and unit.category == UnitData.Category.BOSS


static func _first(list: Array[ActionData], count: int) -> Array[ActionData]:
	var out: Array[ActionData] = []
	for k in mini(count, list.size()):
		out.append(list[k])
	return out



## The armor pieces worn, in slot order (empty slots left out).
func armor() -> Array[ArmorData]:
	var worn: Array[ArmorData] = []
	for piece in [helm, gloves, chest, pants]:
		if piece:
			worn.append(piece)
	return worn


## The armor pieces that count: every piece worn whose stat requirements
## are met (a piece worn short of them, after a stat reset, gives nothing).
func active_armor() -> Array[ArmorData]:
	var active: Array[ArmorData] = []
	for piece in armor():
		if meets_requirement(piece):
			active.append(piece)
	return active


## A hybrid piece needs its requirement in both of its stats.
func meets_requirement(piece: ArmorData) -> bool:
	for stat in piece.required_stats():
		if int(get(stat)) < piece.requirement:
			return false
	return true


## Defense from the armor worn (Plate and its hybrids). This and the other
## armor totals below grow with the wearer's stats (ArmorData.scaling),
## counted by `rules` (the default StatRules without one). The pieces add up
## in hundredths (ArmorData.scaled_hundredths) and round once.
func total_defense(rules: StatRules = null) -> int:
	var total := 0
	for piece in active_armor():
		total += piece.scaled_hundredths(piece.defense, self, rules)
	return (total + 50) / 100


## Max Barrier from the armor worn (Arcane and its hybrids).
func max_barrier(rules: StatRules = null) -> int:
	var total := 0
	for piece in active_armor():
		total += piece.scaled_hundredths(piece.barrier, self, rules)
	return (total + 50) / 100 + armor_attribute(AttributeData.Effect.ADD_BARRIER)


## Delayed damage percent from the armor worn (Duelist and its hybrids).
func glancing_percent(rules: StatRules = null) -> int:
	var total := 0
	for piece in active_armor():
		total += piece.scaled_hundredths(piece.glancing_percent, self, rules)
	return (total + 50) / 100


## Flat max Health the worn armor's attributes add (Add Health). No armor piece gives
## flat Health since 2026-10-31; see `armor_health_percent`.
func armor_health(_rules: StatRules = null) -> int:
	return armor_attribute(AttributeData.Effect.ADD_HEALTH)


## Percent Health the armor worn gives (Vestments and its hybrids): max Health
## is multiplied by 1 + this / 100.
func armor_health_percent(rules: StatRules = null) -> int:
	var total := 0
	for piece in active_armor():
		total += piece.scaled_hundredths(piece.health_percent, self, rules)
	return (total + 50) / 100


## Health regeneration, in thousandths of Health per second: max
## Health over StatRules.health_regen_seconds for a fighter that regenerates.
func health_regen_milli(rules: StatRules = null) -> int:
	if not health_regen:
		return 0
	var r := rules if rules else StatRules.new()
	return r.health_regen_milli_per_second(self)


# --- Attributes (docs/design/equipment-and-loot.md, Attributes and Crafting) ---

## What the armor worn adds up to for armor attribute `effect` (a piece worn short of its requirement gives nothing,
## like the rest of what armor gives: `active_armor`).
func armor_attribute(effect: int) -> int:
	var total := 0
	for piece in active_armor():
		total += GearAttributes.sum(piece, effect)
	return total


## Cuts (docs/content/gear-cuts-spec.md, GearCuts): what the worn armor's cuts add to `line` (hundredths of a percent;
## a piece worn short of its requirement gives nothing), and the value of set-bonus `rule` that is on.
func cut_line(line: StringName) -> int:
	return GearCuts.line_total(active_armor(), line) if has_cut_armor() else 0


func cut_rule(rule: StringName, index := 0) -> int:
	return GearCuts.rule_value(active_armor(), rule, index) if has_cut_armor() else 0


func cut_rule_on(rule: StringName) -> bool:
	return has_cut_armor() and GearCuts.rule_on(active_armor(), rule)


## Whether any worn piece carries a cut (a quick way out for the sim).
func has_cut_armor() -> bool:
	return (helm != null and helm.cut != &"") or (gloves != null and gloves.cut != &"") \
		or (chest != null and chest.cut != &"") or (pants != null and pants.cut != &"")


## What weapon attribute `effect` adds up to in `w` (an attacking weapon's attributes).
func weapon_attribute(w: WeaponData, effect: int) -> int:
	return GearAttributes.sum(w, effect)


## What weapon attribute `effect` adds up to over the weapons in hand (the Skills
## take the attributes of both hands).
func worn_attribute(effect: int) -> int:
	var total := 0
	for w in held_weapons(null):
		total += GearAttributes.sum(w, effect)
	return total


## Whether any weapon carries a attribute (a quick way out for the sim).
func has_weapon_attributes() -> bool:
	return weapon != null and not weapon.attributes.is_empty()


## The weight of everything equipped: the armor and the weapon in hand (weapon step, 2026-12-04).
func equip_weight() -> int:
	var total := weapon.weight if weapon != null else 0
	for piece in armor():
		total += piece.weight
	return total


## Stat points spent: 5 per level past 1 for a fighter built by the rules.
func stat_points_spent() -> int:
	return strength + intelligence + dexterity + spirit + carry_weight + vitality


## The lowest attack poise level this fighter flinches from.
func flinch_threshold() -> int:
	match effective_rank():
		Rank.CHAMPION:
			return ActionData.Poise.MEDIUM
		Rank.ELITE:
			return ActionData.Poise.HEAVY
		Rank.BOSS:
			return ActionData.Poise.ULTIMATE
	return ActionData.Poise.LIGHT
