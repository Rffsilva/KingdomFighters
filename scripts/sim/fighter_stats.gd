class_name FighterStats
extends Resource
## Tunable numbers for one fighter. Prototype only: in the full game these
## come from stats, level and equipment.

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
@export var body_radius := 16
@export var rank: Rank = Rank.NORMAL

@export_group("Stats")
## The 5 stats. For now they only scale damage (and heals), through the
## weapons' scaling (see StatScaling). 0 = base damage.
@export var strength := 0
@export var dexterity := 0
@export var endurance := 0
@export var intelligence := 0
@export var precision := 0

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

## Specials on X, B and Y, in that order. Empty entries mean no Special.
@export var specials: Array[ActionData] = []
## Super 1 and Super 2, in that order.
@export var supers: Array[ActionData] = []
@export var ultimate: ActionData
## The Skills of weapon set 2, slot by slot. An empty slot uses set 1's Skill
## in that slot, so a fighter with no set 2 Skills keeps the same ones.
@export var specials_2: Array[ActionData] = []
@export var supers_2: Array[ActionData] = []
@export var ultimate_2: ActionData

@export_group("Armor")
@export var helm: ArmorData
@export var gloves: ArmorData
@export var chest: ArmorData
@export var pants: ArmorData

@export_group("AI")
## Set for computer-controlled fighters. The AI ignores the fighter's input.
@export var ai: AiProfile

@export_group("Prototype")
## Refill health when it reaches 0, instead of dying.
@export var refill_on_ko := true
## Training options: Stamina or Mana always full.
@export var infinite_stamina := false
@export var infinite_mana := false
@export var infinite_super := false
## When above 0, the fighter is a training dummy that presses light attack
## toward the nearest fighter every this many ticks.
@export var ai_attack_interval := 0


## The main-hand and off-hand weapons of weapon set `set` (0 or 1).
func main_hand(set: int) -> WeaponData:
	return weapon_2 if set == 1 else weapon


func off_hand_of(set: int) -> WeaponData:
	return off_hand_2 if set == 1 else off_hand


## The Specials (X, B, Y) of weapon set `set` (0 or 1).
func specials_of(set: int) -> Array[ActionData]:
	return specials if set == 0 else _with_fallback(specials_2, specials)


## Super 1 and Super 2 of weapon set `set`.
func supers_of(set: int) -> Array[ActionData]:
	return supers if set == 0 else _with_fallback(supers_2, supers)


## The Ultimate of weapon set `set`.
func ultimate_of(set: int) -> ActionData:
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


func total_defense() -> int:
	var total := 0
	for piece in armor():
		total += piece.defense
	return total


func equip_weight() -> int:
	var total := 0
	for piece in armor():
		total += piece.weight
	return total


## The lowest attack poise level this fighter flinches from.
func flinch_threshold() -> int:
	match rank:
		Rank.CHAMPION:
			return ActionData.Poise.MEDIUM
		Rank.ELITE:
			return ActionData.Poise.HEAVY
		Rank.BOSS:
			return ActionData.Poise.ULTIMATE
	return ActionData.Poise.LIGHT
