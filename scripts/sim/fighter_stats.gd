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
## The 4 combat stats (Strength, Intelligence, Dexterity (shown as Precision), Spirit), Carry Weight and the Health
## stat. All start at 0 (the Speed stat went in the trinity rework, 2026-11-26). What
## each one does is in StatRules; they count after diminishing returns.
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

## The Skill slots of the kit: 2 Specials and 1 Super (the Ultimate slot was
## retired, docs/design/skill-rework.md).
const SPECIAL_SLOTS := 2
const SUPER_SLOTS := 1
## How many Specials the fighter uses: SPECIAL_SLOTS, more in a Survivors run
## (docs/design/survivors.md), where they all fire by themselves.
@export var special_slots := SPECIAL_SLOTS

@export_group("Loadout")
## Main hand. With both hands empty the fighter uses the default weapon
## (Fists). A one-handed weapon alone gives all 4 of its moves.
@export var weapon: WeaponData
## The picked Combo ender and Unique of the weapon's family (0 is the family's own), for presets and Race
## Fighters; read by WeaponPicks.baked where the stats become a fighter, never by the sim.
@export var ender_pick := 0
@export var unique_pick := 0
## Off hand: a one-handed weapon or a shield. It gives the medium attack and
## the defense when the main hand also holds a weapon. Ignored next to a
## two-handed weapon.
@export var off_hand: WeaponData
@export var dodge: ActionData

## Specials on LB and RB, in that order. Empty entries mean no Special.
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
## The upgrade nodes picked, by Skill file (CharacterSheet.upgrades): what the
## menus show; the equipped Skills already carry them baked in.
@export var upgrades := {}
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
## another. Team 0 (the default) is on nobody's side: Versus, the arena and
## the Training Room are everyone against everyone. See CombatSim.hostile.
@export var team := 0

@export_group("Prototype")
## Refill health when it reaches 0, instead of dying.
@export var refill_on_ko := true
## A defeat leaves a tombstone that the fighter's team can break to bring them
## back (co-op dungeons, SimConfig.tombstone_hits).
@export var tombstone := false
## Training options: dodge charges always full, Specials always ready.
@export var infinite_dodges := false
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
		copy.off_hand = null
	elif race:
		var options := race.soldier_weapons_for(unit.id, dungeon_only)
		var bow := race.archer_weapon_for(unit.id) if archer else null
		if bow:
			copy.weapon = bow
			copy.off_hand = null
		elif not options.is_empty():
			copy.weapon = options[variant % options.size()]
			copy.off_hand = null
	if not unit.specials.is_empty():
		copy.specials = unit.specials.duplicate()
		copy.supers = []
	if unit.ai:
		copy.ai = unit.ai
	return copy


func health_percent() -> int:
	return _stacked(&"health_percent", &"health_percent") * curse_health_percent / 100


func recharge_percent() -> int:
	return _stacked(&"recharge_percent", &"")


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


func can_block() -> bool:
	return unit == null or unit.can_block


func uses_skills() -> bool:
	return unit == null or unit.uses_skills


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


## The weapons that attack: those in hand, but an off hand (it only blocks).
## Fists with none.
func attack_weapons(default_weapon: WeaponData) -> Array[WeaponData]:
	var out: Array[WeaponData] = []
	var dual := off_hand_weapon()
	for w in held_weapons(null):
		if not w.is_off_hand() and w != dual:
			out.append(w)
	if out.is_empty() and default_weapon:
		out.append(default_weapon)
	return out


## The one-handed weapon in the off hand (dual wield), or null: none next to a
## two-handed weapon, and none for an off hand that blocks. It gives the parry
## and a share of its damage and scaling (StatRules.power, CombatSim). It is
## held (its types open Skills, its gems count) but makes no attacks.
func off_hand_weapon() -> WeaponData:
	if off_hand and off_hand.can_off_hand() and not (weapon and weapon.two_handed):
		return off_hand
	return null


## The off hand that blocks, or null: none next to a two-handed weapon.
func blocking_off_hand() -> WeaponData:
	if off_hand and off_hand.is_off_hand() and not (weapon and weapon.two_handed):
		return off_hand
	return null


## The shield that blocks, or null: Y is Block only with one in hand.
func shield_off_hand() -> WeaponData:
	var off := blocking_off_hand()
	return off if off != null and off.off_hand_kind == WeaponData.OffHand.SHIELD else null


## The weapons in hand: the main hand first, then the off hand (none next to
## a two-handed weapon). Both hands empty: `default_weapon` (Fists).
func held_weapons(default_weapon: WeaponData) -> Array[WeaponData]:
	var held: Array[WeaponData] = []
	var main := weapon
	var off := off_hand
	if main:
		held.append(main)
	if off and not (main and main.two_handed):
		held.append(off)
	if held.is_empty() and default_weapon:
		held.append(default_weapon)
	return held


## The Specials (SPECIAL_SLOTS of them). The
## kit has 2 Specials and 1 Super (docs/design/combat-rework.md); the third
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


## Flat max Health the worn armor's gems add (Add Health). No armor piece gives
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


# --- Gems (docs/design/equipment-and-loot.md, Gems and Crafting) ---

## What the armor worn adds up to for armor gem `effect`.
func armor_attribute(effect: int) -> int:
	var total := 0
	for piece in armor():
		total += GearAttributes.sum(piece, effect)
	return total


## What weapon gem `effect` adds up to in `w` (an attacking weapon's gems).
func weapon_attribute(w: WeaponData, effect: int) -> int:
	return GearAttributes.sum(w, effect)


## What weapon gem `effect` adds up to over the weapons in hand (the Skills
## take the gems of both hands).
func worn_attribute(effect: int) -> int:
	var total := 0
	for w in held_weapons(null):
		total += GearAttributes.sum(w, effect)
	return total


## Whether any weapon carries a gem (a quick way out for the sim).
func has_weapon_attributes() -> bool:
	for w in [weapon, off_hand]:
		if w and not w.gems.is_empty():
			return true
	return false


## The weight of everything equipped: the armor (weapons weigh nothing since
## 2026-10-27, carry capacity is the armor's limit).
func equip_weight() -> int:
	var total := 0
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
