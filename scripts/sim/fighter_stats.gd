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
## Pixels per second.
@export var move_speed := 150
## Pixels.
@export var body_radius := 16
@export var rank: Rank = Rank.NORMAL

@export_group("Loadout")
## Leave empty for no weapon: the fighter uses the default weapon (Fists).
@export var weapon: WeaponData
@export var dodge: ActionData

@export_group("AI")
## Set for computer-controlled fighters. The AI ignores the fighter's input.
@export var ai: AiProfile

@export_group("Prototype")
## Refill health when it reaches 0, instead of dying.
@export var refill_on_ko := true
## When above 0, the fighter is a training dummy that presses light attack
## toward the nearest fighter every this many ticks.
@export var ai_attack_interval := 0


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
