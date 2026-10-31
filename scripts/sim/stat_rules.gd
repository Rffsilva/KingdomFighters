class_name StatRules
extends Resource
## What levels and stats do (see docs/design/soft-classes/stats.md). Every
## number is a variable; all of them are first passes (Proposed) unless the
## design says otherwise. Effects are counted on effective points, after
## diminishing returns, in thousandths ("milli-points").

@export_group("Diminishing returns")
## Points up to each threshold are worth the matching percent; points past
## the last threshold are worth the last percent (decided 2026-10-14:
## 100% to 60, 75% to 80, 50% after; the 120% start to 20 went 2026-10-27).
@export var thresholds: Array[int] = [60, 80]
@export var percents: Array[int] = [100, 75, 50]

@export_group("Levels")
## The highest level a fighter can reach (decided 2026-10-16). Levels past
## it count as this one.
@export var max_level := 30
## Stat points gained per level, level 1 included: a new character's
## archetype spends level 1's (decided 2026-10-25: 6 a level, 180 at 30).
@export var stat_points_per_level := 6
## What each level past level 1 adds on top of the fighter's base numbers.
@export var health_per_level := 22
## Co-op scaling of monsters (FighterStats.party_scale): percent more Health
## for each player past the first, and the most players it counts.
@export var coop_health_percent_per_player := 30
@export var coop_max_players := 8
## Seconds a fighter that regenerates takes to heal from empty to full Health,
## the same for everyone (decided 2026-10-27): no stat or gear changes it.
@export var health_regen_seconds := 60
## The same for Mana and Stamina: seconds to refill from empty, so Stamina
## comes back in 15 seconds, Mana in 30 and Health in a minute.
@export var mana_regen_seconds := 30
@export var stamina_regen_seconds := 10
@export var mana_per_level := 1
@export var stamina_per_level := 4
@export var carry_capacity_per_level := 1
## Soldiers have no stats to spend, so their level scales their damage on a
## straight line instead (decided 2026-10-25): each level past 1 adds this
## percent of the base damage, so level 30 deals 245%. Health already grows
## linearly (health_per_level).
@export var soldier_damage_per_level_percent := 5
## Carry capacity at level 1 with no Carry Weight.
@export var base_carry_capacity := 20
## Super gauge gain at level 1, in percent: it slides down evenly to 100% at
## max_level, so low levels, which deal and take less damage, still build
## some gauge (decided 2026-10-18).
@export var super_gain_percent_at_first_level := 175

@export_group("Skill unlocks")
## A new Special, Super or Ultimate is offered every this many levels (see
## docs/design/skills.md): levels 3, 6, ... for Specials, 5, 10, ... for
## Supers, 10, 20, 30 for Ultimates.
@export var special_every_levels := 3
@export var super_every_levels := 5
@export var ultimate_every_levels := 10
## How many Skills each offer shows; the player picks one.
@export var offer_choices := 3
## The offer weight of a Skill with no stat requirements (the Neutral body
## Skills, decided 2026-10-16): always this, whatever the character's stats.
@export var free_skill_weight := 1
## Offers look ahead (decided 2026-10-18): a Skill can be offered while the
## character is at most this many stat points short of its requirements
## (all its required stats added up: 3 levels of 3 points).
@export var offer_lookahead_points := 9
## Raffle tickets a Skill loses per stat point the character is short of.
@export var offer_missing_point_penalty := 2
## A Skill whose purpose none of the Skills the character already knows has
## (docs/design/skill-purposes.md) gets this percent of its raffle tickets
## (**Proposed**, 2026-10-27), so a kit gets variety. 100 turns it off.
@export var offer_new_purpose_percent := 150
## Rerolls of an offer, for a character's whole life, per kind.
@export var special_rerolls := 5
@export var super_rerolls := 2
@export var ultimate_rerolls := 1

@export_group("Weapons")
## Two-handed weapons get this percent of their scalings (120 = +20%).
@export var two_handed_scaling_percent := 120
## When a Skill uses both hands, its damage gets this much extra, in percent
## (0 = none; the parked dual wielding bonus).
@export var dual_wield_bonus_percent := 0
## A one-handed weapon in the off hand (decided 2026-10-30) adds this percent
## of its base damage to the base of the wearer's attacks, and this percent of
## its scaling bonus to the wearer's Power.
@export var off_hand_weapon_damage_percent := 10
@export var off_hand_weapon_scaling_percent := 10

@export_group("Off hands")
## What an off hand's scaling does for the block (docs/design/combat-rework.md).
## `eff` of the stat points it scales with times these, in tenths of a percent
## (capped), except the Catalyst's: effective points per extra step of block arc.
@export var shield_block_cost_cut_per_point := 8
@export var shield_block_cost_cut_cap := 600
@export var seal_drain_cut_per_point := 10
@export var seal_drain_cut_cap := 700
@export var catalyst_points_per_arc_step := 20
@export var catalyst_arc_steps_max := 2
@export var buckler_speed_per_point := 8
@export var buckler_speed_cap := 500

@export_group("Strength")
## Flat damage added to the base damage of every melee hit, before its
## attack percent and scaling, in thousandths of a damage point per
## effective point (200 = +0.2 damage per point).
@export var melee_bonus_milli_per_point := 125
## Max Stamina per effective point of Strength (Endurance's job until 2026-10-27).
@export var stamina_per_point := 3

@export_group("Intelligence")
## Max Mana per effective point.
@export var mana_per_point := 4

@export_group("Precision")
## Stamina cost reduction per effective point, in tenths of a percent, and
## its cap (8 = -0.8% per point, capped at -50%).
@export var stamina_cost_cut_per_point := 8
@export var stamina_cost_cut_cap := 500
## Extra dodge invulnerability frames: one per this many effective points,
## up to the cap. They come out of the dodge's RF: its length stays the same.
@export var points_per_dodge_iframe := 6
@export var dodge_iframes_cap := 6

@export_group("Spirit")
## Super gauge gain per effective point, in percent (+3% per point).
@export var super_gain_percent_per_point := 3
## Super gauge capacity per effective point, in thousandths of a gauge point
## (4000 = +4 points, so 20 Spirit, worth 24, holds about 4 bars at 100
## points a bar).
@export var super_capacity_milli_per_point := 4000

@export_group("Dexterity")
## Speed of attacks and Specials, and movement speed, per effective point,
## in tenths of a percent.
@export var action_speed_per_point := 4
@export var move_speed_per_point := 4

@export_group("Carry Weight")
@export var carry_capacity_per_point := 1

@export_group("Health stat")
## Flat Health per effective point (Proposed, 2026-10-31); the armor's Percent
## Health multiplies it with the rest of the flat Health.
@export var health_per_point := 4

@export_group("Barrier")
## Arcane armor's Barrier: after this many ticks with no damage taken it
## refills, from empty to full in refill_ticks. The hit that breaks it passes
## this percent of the rest of its damage into Health.
@export var barrier_delay_ticks := 480
@export var barrier_refill_ticks := 300
@export var barrier_overflow_percent := 100

@export_group("Delayed damage")
## Duelist armor's Delayed damage: every interval it deals this percent of
## what's left (at least the minimum, at most all of it), Barrier first.
## Dealing damage takes this percent of it (after the target's armor) off.
@export var stagger_interval_ticks := 60
@export var stagger_tick_percent := 10
@export var stagger_min_tick_damage := 10
@export var stagger_recovery_percent := 100


## `points` of a stat after diminishing returns, in thousandths. With the
## default rules, 20 points give 24000 and 60 give 64000.
func effective_milli(points: int) -> int:
	var total := 0
	var below := 0
	for k in percents.size():
		var top := thresholds[k] if k < thresholds.size() else points
		var n := clampi(points, below, maxi(top, below)) - below
		total += n * percents[k] * 10
		below = maxi(top, below)
		if points <= below:
			break
	return total


func eff(points: int) -> int:
	return effective_milli(points)


# --- Totals for a fighter: base numbers + level + stats ---

## Levels past level 1 that count, up to max_level.
func levels_past_first(s: FighterStats) -> int:
	return clampi(s.level, 1, max_level) - 1


## A soldier's or a boss's damage for its level, in percent (100 at level 1;
## 100 for anyone else: their stats scale them).
func soldier_level_damage_percent(s: FighterStats) -> int:
	if s.unit == null or (s.unit.category != UnitData.Category.SOLDIER and s.unit.category != UnitData.Category.BOSS):
		return 100
	return 100 + soldier_damage_per_level_percent * levels_past_first(s)


## Base Health, levels and armor (Vestments and its hybrids), times the
## race and unit's Health.
func max_health(s: FighterStats) -> int:
	# The flat parts (base, levels, Add Health gems) grow by the armor's Percent
	# Health, then by the race and co-op percentages.
	var flat := s.max_health + health_per_level * levels_past_first(s) + s.armor_health(self) + eff(s.vitality) * health_per_point / 1000
	return flat * (100 + s.armor_health_percent(self)) / 100 * s.health_percent() * coop_percent(s, coop_health_percent_per_player) / 10000


## A monster made for a party has this many percent more Health (and poise,
## through the same rule in SimConfig) for each player past the first, up to
## `coop_max_players`. 100 for a monster made for one, and for every player.
func coop_percent(s: FighterStats, per_extra_player: int) -> int:
	return 100 + per_extra_player * (clampi(s.party_scale, 1, coop_max_players) - 1)


## Health regenerated a second, in thousandths: max Health over
## health_regen_seconds, whatever the stats and the gear.
func health_regen_milli_per_second(s: FighterStats) -> int:
	return max_health(s) * 1000 / health_regen_seconds


## Soldiers have no Mana.
func max_mana(s: FighterStats) -> int:
	if not s.has_mana():
		return 0
	return (s.max_mana + mana_per_level * levels_past_first(s) + eff(s.intelligence) * mana_per_point / 1000
		+ s.armor_gem(GemData.Effect.ADD_MAX_MANA)) * s.mana_percent() / 100


func max_stamina(s: FighterStats) -> int:
	return (s.max_stamina + stamina_per_level * levels_past_first(s) + eff(s.strength) * stamina_per_point / 1000
		+ s.armor_gem(GemData.Effect.ADD_MAX_STAMINA)) * s.stamina_percent() / 100


func mana_regen_milli_per_second(s: FighterStats) -> int:
	return max_mana(s) * 1000 / mana_regen_seconds


func stamina_regen_milli_per_second(s: FighterStats) -> int:
	return max_stamina(s) * 1000 / stamina_regen_seconds


func carry_capacity(s: FighterStats) -> int:
	return (base_carry_capacity + carry_capacity_per_level * levels_past_first(s)
		+ eff(s.carry_weight) * carry_capacity_per_point / 1000) * s.carry_weight_percent() / 100


## Two hands' values combined (decided 2026-10-14): a stat-weighted average,
## (v1 × p1 + v2 × p2) / (p1 + p2), where each p is the wielder's points in
## the stats that hand's weapon scales with. With no points in either, a
## plain average. The values are scaling bonuses (spells) or damages (attack
## Skills). Kept in one place so the formula is easy to tinker with.
func combine_hands(values: Array[int], points: Array[int]) -> int:
	if values.size() == 1:
		return values[0]
	var total_points := 0
	var weighted := 0
	var plain := 0
	for k in values.size():
		total_points += points[k]
		weighted += values[k] * points[k]
		plain += values[k]
	return weighted / total_points if total_points > 0 else plain / values.size()


## Power (decided 2026-10-16), in hundredths of a percent: the scaling bonus
## of everything the fighter deals (weapon attacks and typed Skills). Each
## hand brings its weapon's scaling bonus, every stat it scales with counted,
## and the hands combine by combine_hands, whatever their types. `hands` is
## what's held (FighterStats.held_weapons).
func power(hands: Array[WeaponData], s: FighterStats) -> int:
	var values: Array[int] = []
	var points: Array[int] = []
	for w in hands:
		values.append(w.scaling_bonus(s, self))
		points.append(w.scaling_points(s))
	var main := combine_hands(values, points) if not values.is_empty() else 0
	var off := s.off_hand_weapon()
	return main + off.scaling_bonus(s, self) * off_hand_weapon_scaling_percent / 100 if off else main


## Flat damage (×1000) Strength adds to a melee hit's base damage.
func melee_bonus_milli(s: FighterStats) -> int:
	return eff(s.strength) * melee_bonus_milli_per_point / 1000


## What the off hand `w` does for its wearer `s`: tenths of a percent for a
## Shield (block cost cut), Seal (drain cut) and Buckler (speed), steps of
## block arc for a Catalyst.
func off_hand_effect(w: WeaponData, s: FighterStats) -> int:
	if w.scaling == null:
		return 0
	# The tier's weight (40 / 100 / 150 / 200%) and the upgrade level scale it.
	var points := eff(w.scaling_points(s)) * w.scaling.top_weight() / 100 * GearLevels.percent(w) / 100
	match w.off_hand_kind:
		WeaponData.OffHand.SHIELD:
			return mini(shield_block_cost_cut_cap, points * shield_block_cost_cut_per_point / 1000)
		WeaponData.OffHand.SEAL:
			return mini(seal_drain_cut_cap, points * seal_drain_cut_per_point / 1000)
		WeaponData.OffHand.CATALYST:
			return mini(catalyst_arc_steps_max, points / (catalyst_points_per_arc_step * 1000))
		WeaponData.OffHand.BUCKLER:
			return mini(buckler_speed_cap, points * buckler_speed_per_point / 1000)
	return 0


## Stamina cost cut by Precision, in tenths of a percent.
func stamina_cost_cut(s: FighterStats) -> int:
	return mini(stamina_cost_cut_cap, eff(s.precision) * stamina_cost_cut_per_point / 1000)


func dodge_extra_iframes(s: FighterStats) -> int:
	if points_per_dodge_iframe <= 0:
		return 0
	return mini(dodge_iframes_cap, eff(s.precision) / (points_per_dodge_iframe * 1000))


## Extra Super gauge gain from Spirit, in percent.
func super_gain_bonus_percent(s: FighterStats) -> int:
	return eff(s.spirit) * super_gain_percent_per_point / 1000


## Super gauge gain for the fighter's level, in percent: from
## super_gain_percent_at_first_level at level 1 down to 100 at max_level.
func super_gain_level_percent(s: FighterStats) -> int:
	var span := max_level - 1
	if span <= 0:
		return 100
	return 100 + (super_gain_percent_at_first_level - 100) * (span - levels_past_first(s)) / span


## Extra Super gauge capacity from Spirit, ×1000 gauge points.
func super_capacity_bonus_milli(s: FighterStats) -> int:
	return eff(s.spirit) * super_capacity_milli_per_point / 1000


## Extra action and movement speed from Dexterity, in tenths of a percent.
func action_speed_bonus(s: FighterStats) -> int:
	return eff(s.dexterity) * action_speed_per_point / 1000


func move_speed_bonus(s: FighterStats) -> int:
	return eff(s.dexterity) * move_speed_per_point / 1000
