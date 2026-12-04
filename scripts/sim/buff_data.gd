class_name BuffData
extends Resource
## A temporary state on a fighter, e.g. Enraged from a Super.

@export var id: StringName
@export var display_name: String
## Frames it lasts (paused during hitstop, like every timer).
@export var duration := 1200
## Poise levels added to the fighter's rank when attacked: 1 means light
## attacks no longer make a Normal-rank fighter flinch.
@export var poise_bonus := 0
## Movement speed, in percent of the fighter's own (130 = 30% faster).
@export var move_speed_percent := 100
## Attack and Special speed, in percent: their SF and RF play this much faster
## (AF stays, so hits and cancel windows keep their length). Supers
## and defense aren't affected.
@export var action_speed_percent := 100
## Extra damage on every hit of a weapon attack or Special (a small lightning
## strike on the target). Goes through armor like any damage.
@export var hit_bonus_damage := 0

@export_group("Status effect (put on whoever an attack hits)")
## Can't walk (attacks, Skills and dodges still work, with their own movement).
@export var rooted := false
## Damage over time: this much damage every dot_interval frames, after armor,
## with no hitstun and no Super gauge. 0 = none.
@export var dot_damage := 0
@export var dot_interval := 30

## The percent of damage the fighter under this status or buff deals (85 = its hits 15% softer, 120 = 20% harder).
@export var damage_dealt_percent := 100

## Iron (Unbreakable): this percent of the damage the wearer takes is stored, and when the buff ends it is released as
## `shock_action` (an area hit around the wearer for the stored damage).
@export var absorb_percent := 0
@export var shock_action: ActionData
## Every hit of the wearer's also hits the enemies next to its target for this percent (Living Weapon).
@export var burst_percent := 0
## Blur (a Ranger capstone): while it lasts every weapon attack of the wearer that fires a shot fires this many more.
@export var combo_shots := 0

## Thorns (a Skill tree capstone): a status put on whoever hits the wearer (on a hit that lands, melee or not).
@export var thorns_status: BuffData

@export_group("When applied")
## Percent of the dodge charges refilled when the buff starts (a BuffTiers refill step).
@export var refill_dodge_percent := 0

@export_group("While it lasts")
## Percent faster running Special cooldowns (20 = they count down 20% faster).
@export var cooldown_cut_percent := 0

@export_group("Transformation")
## A transformation (skill rework 2, 3-bar Supers): while the buff lasts, the
## moves this holds replace the fighter's Combo chain (light, medium, heavy)
## and Unique; the defense stays the fighter's own. Combo moves hit with the
## main hand's damage, like its own; the Unique is the form's own Skill.
@export var form_moves: WeaponData
## Damage of the form's moves, in percent (120 = 20% more).
@export var form_damage_percent := 100
## Damage taken, in percent (60 = 40% less), and a shell that cracks: once the wearer has taken this percent of its max
## Health in damage the buff ends. Mogrash's Stoneskin.
@export var damage_taken_percent := 100
## A bigger body (the Druid's bear shape, trinity step 6a): max Health in percent (150 = half as much again) while
## the buff lasts; the extra is given as the buff starts and taken back as it ends (Health never above the max).
@export var max_health_percent := 100
@export var crack_percent := 0


func is_form() -> bool:
	return form_moves != null


## Druid capstones: a status put on whoever the wearer hits with a Combo or Unique (the Wolf's bites), and the
## percent the wearer's Specials cost in Mana while it lasts (100: no change).
@export var hit_status: BuffData
@export var spell_cost_percent := 100
## Druid Supers: a taunt (this many frames) put on whoever the wearer hits with a Combo or Unique, and the Chimera:
## each such hit is a different beast's in turn (the bear taunts, the wolf makes Bleed, the cat bites for half again).
@export var hit_taunt_ticks := 0
@export var chimera := false


## Crusader capstones: a target under this status takes this percent more holy damage (Judged); a wearer whose heals
## reach every ally on the field (Ascension).
@export var holy_taken_percent := 0
@export var heal_field := false
## Gladiator capstones: every enemy the wearer fells makes the buff last this many seconds longer (a titan, up to
## SimConfig.glad_kill_extend_max kills).
@export var glad_kill_seconds := 0
@export_group("Scholar")
## A status on an enemy: it takes this percent more from every hit; and this much more from familiars' hits.
@export var sch_taken_more_percent := 0
@export var sch_familiar_more_percent := 0
## A status: its bearer cannot start a Special or a Super.
@export var sch_no_skills := false
## A status: whoever hits its bearer is healed for this percent of the damage dealt.
@export var sch_mend_on_hit_percent := 0
## Assassin capstones: the wearer's hits do this percent more to an enemy under the status `asn_edge_need` (its id; empty:
## any status); and the wearer's knives (Ranged Skills, Combo and Unique hits) and shadow beasts (familiars, Shades)
## strike a second time for this percent of the hit.
@export var asn_edge_percent := 0
@export var asn_edge_need: StringName = &""
@export var asn_twice_percent := 0

## Monk capstones: the wearer's hits on a Marked enemy do this percent more (Vault of Heaven).
@export var mnk_marked_more_percent := 0

## The Cleric's Super trees (Proposed): `clr_no_control` the bearer cannot be Slowed, Rooted or Stunned (Fortress);
## `clr_absolve_percent` (a status on an enemy) when the bearer dies, every ally of whoever hit it is mended for this
## percent of their Health (Absolution).
@export var clr_no_control := false
@export var clr_absolve_percent := 0
