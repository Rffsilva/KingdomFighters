class_name FighterStats
extends Resource
## Tunable numbers for one fighter: its base numbers (at level 1, with no
## stats), level, stats, loadout and armor. What levels and stats add on top
## is in StatRules (see FighterState for the totals).

## Which poise levels a fighter flinches from. Players are always NORMAL.
enum Rank { NORMAL, CHAMPION, ELITE, BOSS }

@export var display_name: String
@export var max_health := 100
@export var max_stamina := 100
@export var health_regen_per_second := 0
@export var stamina_regen_per_second := 0
@export var max_mana := 100
@export var mana_regen_per_second := 0
## Pixels per second.
@export var move_speed := 150
## Pixels.
@export var body_radius := 24
@export var rank: Rank = Rank.NORMAL

@export_group("Race")
## The race (multipliers on a human) and the unit type inside it. Empty:
## a human Fighter. Units that can't do something (a Grunt can't block) are
## held back by the sim, whatever the loadout.
@export var race: RaceData
@export var unit: UnitData

@export_group("Stats")
## 1 to 30 (StatRules.max_level). Each level past 1 adds Health, Mana, Stamina and carry capacity
## (see StatRules) and stat points to spend.
@export var level := 1
## The 4 combat stats (Strength, Intelligence, Precision, Spirit) and the 3
## secondary stats (Dexterity, Endurance, Carry Weight). All start at 0. What
## each one does is in StatRules; they count after diminishing returns.
@export var strength := 0
@export var intelligence := 0
@export var precision := 0
@export var spirit := 0
@export var dexterity := 0
@export var endurance := 0
@export var carry_weight := 0

## How the fighter looks (an Appearance: sex, face, hair, skin), for the
## painter only; null = the default look. The sim never reads it.
@export var appearance: Resource

## The Skill slots of the kit: 2 Specials, 1 Super, 1 Ultimate.
const SPECIAL_SLOTS := 2
const SUPER_SLOTS := 1

@export_group("Loadout")
## Main hand. With both hands empty the fighter uses the default weapon
## (Fists). A one-handed weapon alone gives all 4 of its moves.
@export var weapon: WeaponData
## Off hand: a one-handed weapon or a shield. It gives the medium attack and
## the defense when the main hand also holds a weapon. Ignored next to a
## two-handed weapon.
@export var off_hand: WeaponData
## The second weapon set, switched to in combat (RT + LT).
@export var weapon_2: WeaponData
@export var off_hand_2: WeaponData
@export var dodge: ActionData

## Specials on LB and RB, in that order. Empty entries mean no Special.
@export var specials: Array[ActionData] = []
## The Super (later entries are unused).
@export var supers: Array[ActionData] = []
@export var ultimate: ActionData
## The Skills of weapon set 2, slot by slot. An empty slot uses set 1's Skill
## in that slot, so a fighter with no set 2 Skills keeps the same ones.
@export var specials_2: Array[ActionData] = []
@export var supers_2: Array[ActionData] = []
@export var ultimate_2: ActionData

@export_group("Learned")
## Every Skill the fighter has learned on the way to its level (one Special
## every 3 levels, a Super every 5, an Ultimate every 10), equipped or not.
## Only shown for now: the Character tab can still equip any Skill.
@export var learned_specials: Array[ActionData] = []
@export var learned_supers: Array[ActionData] = []
@export var learned_ultimates: Array[ActionData] = []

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
## Training options: Stamina or Mana always full.
@export var infinite_stamina := false
@export var infinite_mana := false
@export var infinite_super := false
## When above 0, the fighter is a training dummy that presses light attack
## toward the nearest fighter every this many ticks.
@export var ai_attack_interval := 0
## A copy of a fighter who plays on someone else's screen (Online mode): it
## walks and acts from the inputs it is sent, but can't hit or be hit, and
## nobody's attack locks onto it.
@export var replica := false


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
func equipped_as_soldier(variant := 0, dungeon_only := false) -> FighterStats:
	var copy: FighterStats = duplicate()
	if unit == null:
		return copy
	for slot in ["helm", "gloves", "chest", "pants"]:
		if unit.get(slot):
			copy.set(slot, unit.get(slot))
	if unit.weapon:
		copy.weapon = unit.weapon
		copy.off_hand = null
	elif race:
		var options := race.soldier_weapons_for(unit.id, dungeon_only)
		if not options.is_empty():
			copy.weapon = options[variant % options.size()]
			copy.off_hand = null
	if not unit.specials.is_empty():
		copy.specials = unit.specials.duplicate()
		copy.specials_2 = []
		copy.supers = []
		copy.supers_2 = []
		copy.ultimate = null
		copy.ultimate_2 = null
	if unit.ai:
		copy.ai = unit.ai
	return copy


func health_percent() -> int:
	return _stacked(&"health_percent", &"health_percent")


func mana_percent() -> int:
	return _stacked(&"mana_percent", &"")


func endurance_percent() -> int:
	return _stacked(&"endurance_percent", &"")


func spirit_percent() -> int:
	return _stacked(&"spirit_percent", &"")


func damage_percent() -> int:
	return _stacked(&"damage_percent", &"damage_percent")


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


func has_mana() -> bool:
	return unit == null or unit.has_mana


func has_super_gauge() -> bool:
	return unit == null or unit.has_super_gauge


## The dodge, or null for a unit that can't dodge.
func usable_dodge() -> ActionData:
	return dodge if unit == null or unit.can_dodge else null


## The dodge's distance, in percent (a race's passive can lengthen it).
func dodge_distance_percent() -> int:
	return race.dodge_distance_percent if race else 100


## The main-hand and off-hand weapons of weapon set `set` (0 or 1).
func main_hand(set: int) -> WeaponData:
	return weapon_2 if set == 1 else weapon


func off_hand_of(set: int) -> WeaponData:
	return off_hand_2 if set == 1 else off_hand


## The weapons in hand in weapon set `set`: the main hand first, then the off
## hand (none next to a two-handed weapon). Both hands empty: `default_weapon`
## (Fists).
func held_weapons(set: int, default_weapon: WeaponData) -> Array[WeaponData]:
	var held: Array[WeaponData] = []
	var main := main_hand(set)
	var off := off_hand_of(set)
	if main:
		held.append(main)
	if off and not (main and main.two_handed):
		held.append(off)
	if held.is_empty() and default_weapon:
		held.append(default_weapon)
	return held


## The Specials (SPECIAL_SLOTS of them) of weapon set `set` (0 or 1). The
## kit has 2 Specials and 1 Super (docs/design/combat-rework.md); the third
## Special and the second Super that older data lists stay unused until the
## Skill pools are redone (stage 6).
func specials_of(set: int) -> Array[ActionData]:
	if not uses_skills():
		return []
	var list := specials if set == 0 else _with_fallback(specials_2, specials)
	return list if is_boss() else _first(list, SPECIAL_SLOTS)


## The Super (SUPER_SLOTS of them) of weapon set `set`.
func supers_of(set: int) -> Array[ActionData]:
	if not uses_skills():
		return []
	var list := supers if set == 0 else _with_fallback(supers_2, supers)
	return list if is_boss() else _first(list, SUPER_SLOTS)


## A boss keeps the kit its data lists (docs/design/bosses.md).
func is_boss() -> bool:
	return unit != null and unit.category == UnitData.Category.BOSS


static func _first(list: Array[ActionData], count: int) -> Array[ActionData]:
	var out: Array[ActionData] = []
	for k in mini(count, list.size()):
		out.append(list[k])
	return out


## The Ultimate of weapon set `set`.
func ultimate_of(set: int) -> ActionData:
	if not uses_skills():
		return null
	return ultimate_2 if set == 1 and ultimate_2 else ultimate


## `own`, with its empty slots filled from `base`.
static func _with_fallback(own: Array[ActionData], base: Array[ActionData]) -> Array[ActionData]:
	var out: Array[ActionData] = []
	for k in maxi(own.size(), base.size()):
		var a: ActionData = own[k] if k < own.size() else null
		out.append(a if a else (base[k] if k < base.size() else null))
	return out


## The armor pieces worn, in slot order (empty slots left out).
func armor() -> Array[ArmorData]:
	var worn: Array[ArmorData] = []
	for piece in [helm, gloves, chest, pants]:
		if piece:
			worn.append(piece)
	return worn


## The armor pieces that count: every piece worn (armor has had no stat
## requirements since 2026-10-24, only weight).
func active_armor() -> Array[ArmorData]:
	return armor()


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
	return (total + 50) / 100


## Delayed damage percent from the armor worn (Duelist and its hybrids).
func glancing_percent(rules: StatRules = null) -> int:
	var total := 0
	for piece in active_armor():
		total += piece.scaled_hundredths(piece.glancing_percent, self, rules)
	return (total + 50) / 100


## Max Health the armor worn adds (Vestments and its hybrids).
func armor_health(rules: StatRules = null) -> int:
	var total := 0
	for piece in active_armor():
		total += piece.scaled_hundredths(piece.health, self, rules)
	return (total + 50) / 100 + armor_gem(GemData.Effect.ADD_HEALTH)


## Health regeneration, in thousandths of Health per second: the fighter's
## own plus what the armor worn adds.
func health_regen_milli(rules: StatRules = null) -> int:
	var armor_total := 0
	for piece in active_armor():
		armor_total += piece.scaled_hundredths(piece.health_regen_milli, self, rules)
	return health_regen_per_second * 1000 + (armor_total + 50) / 100


# --- Gems (docs/design/equipment-and-loot.md, Gems and Crafting) ---

## What the armor worn adds up to for armor gem `effect`.
func armor_gem(effect: int) -> int:
	var total := 0
	for piece in armor():
		total += GearGems.sum(piece, effect)
	return total


## What weapon gem `effect` adds up to in `w` (an attacking weapon's gems).
func weapon_gem(w: WeaponData, effect: int) -> int:
	return GearGems.sum(w, effect)


## What weapon gem `effect` adds up to over the weapons of weapon set `set`
## (the Skills of a set take the gems of both its hands).
func set_gem(set: int, effect: int) -> int:
	var total := 0
	for w in held_weapons(set, null):
		total += GearGems.sum(w, effect)
	return total


## Whether any weapon carries a gem (a quick way out for the sim).
func has_weapon_gems() -> bool:
	for w in [weapon, off_hand, weapon_2, off_hand_2]:
		if w and not w.gems.is_empty():
			return true
	return false


## The weight of everything equipped: armor and the weapons of both sets.
func equip_weight() -> int:
	var total := 0
	for piece in armor():
		total += piece.weight
	for w in [weapon, off_hand, weapon_2, off_hand_2]:
		if w:
			total += w.weight
	return total


## Stat points spent: 5 per level past 1 for a fighter built by the rules.
func stat_points_spent() -> int:
	return strength + intelligence + precision + spirit + dexterity + endurance + carry_weight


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
