class_name StatRules
extends Resource
## What levels and stats do (see docs/design/soft-classes/stats.md). Every
## number is a variable; all of them are first passes (Proposed) unless the
## design says otherwise. Effects are counted on effective points in
## thousandths ("milli-points"); there are no diminishing returns (decided
## 2026-12-02): a point is a point, so effective points are the raw points.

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
## A Boss made for a party of 3 or more hits this many percent harder for each player past 2
## (FighterStats.party_scale), so roles matter. Solo and duo bosses are unchanged (Proposed).
@export var boss_party_damage_percent_per_player := 10
## Seconds a fighter that regenerates takes to heal from empty to full Health,
## the same for everyone (decided 2026-10-27): no stat or gear changes it.
@export var health_regen_seconds := 60
## Mana: seconds to refill from empty (a percent of the bar a second, so a bigger bar refills more points; no stat
## or gear speeds it up: Intelligence only makes the bar bigger). Proposed, 2026-12-03.
@export var mana_regen_seconds := 30
## Mana at each level past the first (the base is FighterStats.max_mana).
@export var mana_per_level := 1
## Stamina (2026-12-09, Proposed; docs/design/combat.md): the bar the dodge, the Unique and Block draw on. Base size
## (FighterStats-independent), seconds to refill from empty (a share of the bar a second; time only, hits give none).
@export var stamina_base := 100
@export var stamina_regen_seconds := 8
## A Block needs at least this much Stamina to start, and each blocked hit takes Stamina by the attacker's action:
## a Combo hit, a Unique or heavy, and a Special, Super or any boss move.
@export var block_min_stamina := 10
@export var block_stamina_combo := 10
@export var block_stamina_unique := 20
@export var block_stamina_skill := 30
## Auto combat presses the Unique by itself only while Stamina is above this percent of the bar, so a manual dodge always has room.
@export var auto_unique_min_stamina_percent := 50
@export var carry_capacity_per_level := 1
## Soldiers have no stats to spend, so their level scales their damage on a
## straight line instead (decided 2026-10-25): each level past 1 adds this
## percent of the base damage, so level 30 deals 245%. Health already grows
## linearly (health_per_level).
@export var soldier_damage_per_level_percent := 5
## Carry capacity at level 1 with no Carry Weight.
@export var base_carry_capacity := 26
## Super gauge gain at level 1, in percent: it slides down evenly to 100% at
## max_level, so low levels, which deal and take less damage, still build
## some gauge (decided 2026-10-18).
@export var super_gain_percent_at_first_level := 175

@export_group("Weapons")
@export_group("Skill damage")
## A Special's and Super's damage times this percent (2026-11-01 balance
## pass; 100 = the Skill's own numbers). At level 1 a Special was worth about half a
## Combo's third hit; this puts it at about 1.5 to 2 hits. Bosses keep their authored
## numbers.
@export var special_damage_percent := 250
@export var super_damage_percent := 250

@export_group("Schools")
## The trinity rework (docs/design/roles-and-stats.md, 2026-11-26): the stat that owns an action's school grows its
## damage: Combo and Unique by their weapon's school, a Skill by its own type (Melee Strength, Ranged Agility,
## Magic Intelligence, Holy Spirit), a Neutral Skill by the stat it names. In tenths of a percent per effective
## point (5 = +0.5% a point). Weapons carry no scaling weights any more: their base damage is solved to this rate
## by tools/gen_gear_tiers.py (Proposed; calibrated in docs/content/trinity-stats-calibration.md).
## This is the rate of a PURE action (one school); a hybrid action has its own two below.
@export var school_damage_tenths_per_point := 34
## Spell power (weapon step, 2026-12-04): a Spell, an Incantation or a heal is its own base times
## (1 + Spell power x this / 1000), in tenths of a percent a point (15 = +1.5% a point). The weapon is how casting scales.
@export var spell_power_tenths_per_point := 15
## A heal is divided by this permille of Spell power's factor (1150 = tier 1 pure caster weapon's factor with
## Spell power 10), so a tier 1 caster heals as before; no Spell power weapon of the Skill's type heals 87%.
@export var heal_spell_power_base_permille := 1150
## A HYBRID action (a hybrid weapon's own moves, a Skill with two nonzero requirements; decided 2026-12-02): its
## damage is base x hybrid_base_percent x (1 + (stat A + stat B) x hybrid_damage_tenths_per_point), lower scaling
## but a higher base, so it is ahead of a pure build below about 100 points in all and behind above. Units as the
## pure rate: tenths of a percent a point (25 = +2.5% a point, 34 = +3.4% a point), so 100 pure points are x4.4 and
## 100 hybrid points x1.26 x 3.5 = x4.41.
@export var hybrid_base_percent := 126
@export var hybrid_damage_tenths_per_point := 25

@export_group("Strength")
## Max poise and poise damage dealt, percent per effective point (the same rule for every fighter).
@export var poise_percent_per_point := 1

@export_group("Agility")
## Max Stamina per effective point of Agility (key `dexterity`). This is all Agility does here; the Agility amplifier
## on damage and heals was deleted 2026-12-09.
@export var stamina_per_point := 2

@export_group("Intelligence")
## Max Mana per effective point. This is all Intelligence does for Mana: no faster refill, no more Mana from hits.
@export var mana_per_point := 4

@export_group("Spirit")
## Super gauge capacity per effective point, in thousandths of a gauge point
## (4000 = +4 points, so 20 Spirit, worth 24, holds about 4 bars at 100
## points a bar). Heals also grow by the school rate per point of Spirit.
@export var super_capacity_milli_per_point := 4000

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


## Rules with the Skill damage boost off: tests that check a Skill's own numbers set it
## on the config so they keep testing the Skill's data, not the balance pass. The hybrid base
## is off too (a hybrid weapon or Skill grows like a pure one): the fixtures that carry two
## types for their Skills' sake would otherwise deal 143% of the data's numbers.
static func unboosted() -> StatRules:
	var r := StatRules.new()
	r.special_damage_percent = 100
	r.super_damage_percent = 100
	r.hybrid_base_percent = 100
	r.hybrid_damage_tenths_per_point = r.school_damage_tenths_per_point
	return r


## The percent a Skill's damage gets from the Skill damage group (100 for a weapon's move).
func skill_damage_percent(a: ActionData) -> int:
	if a.super_cost >= 1:
		return super_damage_percent
	if a.is_special:
		return special_damage_percent
	return 100


## `points` of a stat in thousandths: no diminishing returns, a point is a point (decided 2026-12-02).
func effective_milli(points: int) -> int:
	return points * 1000


func eff(points: int) -> int:
	return effective_milli(points)


# --- Totals for a fighter: base numbers + level + stats ---

## Levels past level 1 that count, up to max_level.
func levels_past_first(s: FighterStats) -> int:
	return clampi(s.level, 1, max_level) - 1 + maxi(s.deep_levels, 0)


## A soldier's or a boss's damage for its level, in percent (100 at level 1;
## 100 for anyone else: their stats scale them).
func soldier_level_damage_percent(s: FighterStats) -> int:
	# A Deep Fighter (built like a player) grows only by the levels past the top.
	if s.unit != null and s.unit.category == UnitData.Category.FIGHTER and s.deep_levels > 0:
		return 100 + soldier_damage_per_level_percent * s.deep_levels
	if s.unit == null or (s.unit.category != UnitData.Category.SOLDIER and s.unit.category != UnitData.Category.BOSS):
		return 100
	return 100 + soldier_damage_per_level_percent * levels_past_first(s)


## Base Health, levels and armor (Vestments and its hybrids), times the
## race and unit's Health.
func max_health(s: FighterStats) -> int:
	# The flat parts (base, levels, Add Health attributes) grow by the armor's Percent
	# Health, then by the race and co-op percentages.
	var flat := s.max_health + health_per_level * levels_past_first(s) + s.armor_health(self) + eff(s.vitality) * health_per_point / 1000
	return GearCuts.more(flat * (100 + s.armor_health_percent(self)) / 100 * s.health_percent() * coop_percent(s, coop_health_percent_per_player) / 10000, s.cut_line(GearCuts.HEALTH))


## A Boss's damage percent for its party (see `boss_party_damage_percent_per_player`); 100 for all else.
func boss_party_damage_percent(s: FighterStats) -> int:
	if s.unit == null or s.unit.category != UnitData.Category.BOSS or s.party_scale <= 2:
		return 100
	return 100 + boss_party_damage_percent_per_player * (mini(s.party_scale, coop_max_players) - 2)


## A monster made for a party has this many percent more Health (and poise,
## through the same rule in SimConfig) for each player past the first, up to
## `coop_max_players`. 100 for a monster made for one, and for every player.
func coop_percent(s: FighterStats, per_extra_player: int) -> int:
	return 100 + per_extra_player * (clampi(s.party_scale, 1, coop_max_players) - 1)


## Health regenerated a second, in thousandths: max Health over
## health_regen_seconds, whatever the stats and the gear.
func health_regen_milli_per_second(s: FighterStats) -> int:
	return max_health(s) * 1000 / health_regen_seconds


## The permille factor Spell power `points` gives a Spell, an Incantation or a heal (1000 with none).
func spell_power_permille(points: int, skill_percent: int = 100) -> int:
	return 1000 + points * skill_percent * spell_power_tenths_per_point / 100


func carry_capacity(s: FighterStats) -> int:
	return (base_carry_capacity + carry_capacity_per_level * levels_past_first(s)
		+ eff(s.carry_weight) * carry_capacity_per_point / 1000) * s.carry_weight_percent() / 100


## What a weapon's school stat adds to its Combo and Unique damage, in hundredths of a percent (for the menus).
func school_bonus_hundredths(s: FighterStats, w: WeaponData) -> int:
	return (action_permille(s, w.school_stats()) - 1000) * 10


## The effective points (thousandths) in stat `key` (`strength`, `dexterity`, `intelligence` or `spirit`).
func stat_eff(s: FighterStats, key: StringName) -> int:
	return eff(int(s.get(key)))


## The permille a school's stat grows damage by: 1000 plus tenths of a percent per effective point.
func school_permille(s: FighterStats, key: StringName) -> int:
	return 1000 + stat_eff(s, key) * school_damage_tenths_per_point / 1000


## The permille factor of an action whose school stats are `keys`: one key is a pure action (1 + the stat x the
## school rate); two keys a hybrid one (base x hybrid_base_percent x (1 + the two stats x the hybrid rate)).
func action_permille(s: FighterStats, keys: Array) -> int:
	if keys.size() == 1:
		return school_permille(s, keys[0])
	if keys.size() >= 2:
		var sum := stat_eff(s, keys[0]) + stat_eff(s, keys[1])
		return (1000 + sum * hybrid_damage_tenths_per_point / 1000) * hybrid_base_percent / 100
	return 1000


## The permille factor of an action whose school stats are `keys`, as if the fighter had no Intelligence: what Mana
## gained from a hit is measured against, so Intelligence never makes a hit refill more.
func action_permille_without_intelligence(s: FighterStats, keys: Array) -> int:
	if not keys.has(&"intelligence"):
		return action_permille(s, keys)
	var plain: FighterStats = s.duplicate()
	plain.intelligence = 0
	return action_permille(plain, keys)


## `amount` grown by the stat `key`.
func grow(amount: int, s: FighterStats, key: StringName) -> int:
	return amount * school_permille(s, key) / 1000


## `amount` grown by an action's school stats (`keys`: none, one or two, see action_permille).
func grow_by(amount: int, s: FighterStats, keys: Array) -> int:
	return amount * action_permille(s, keys) / 1000


## Heals grow by Spirit at the school rate.
func heal_permille(s: FighterStats, keys: Array = [&"spirit"]) -> int:
	return action_permille(s, keys)


## Strength's percent more max poise and poise dealt, as a permille factor.
func poise_permille(s: FighterStats) -> int:
	return 1000 + eff(s.strength) * poise_percent_per_point / 100


## Soldiers have no Mana. Intelligence adds to the bar's size and to nothing else.
func max_mana(s: FighterStats) -> int:
	if not s.has_mana():
		return 0
	return GearCuts.more((s.max_mana + mana_per_level * levels_past_first(s) + eff(s.intelligence) * mana_per_point / 1000
		+ s.armor_attribute(AttributeData.Effect.ADD_MAX_MANA)) * s.mana_percent() / 100, s.cut_line(GearCuts.MANA))


## Max Stamina: the base and 2 a point of Agility.
func max_stamina(s: FighterStats) -> int:
	return stamina_base + eff(s.dexterity) * stamina_per_point / 1000


## Stamina refilled a second, in thousandths: max Stamina over stamina_regen_seconds (a share of the bar).
func stamina_regen_milli_per_second(s: FighterStats) -> int:
	return max_stamina(s) * 1000 / stamina_regen_seconds


## Stamina (x1000) a blocked hit of `a` takes: the Combo's, the Unique's and heavy's, a Skill's (Special, Super, boss move).
func block_stamina_milli(a: ActionData, boss := false) -> int:
	if boss or a.is_special or a.super_cost > 0:
		return block_stamina_skill * 1000
	if a.poise >= ActionData.Poise.HEAVY or a.stamina_cost > 0:
		return block_stamina_unique * 1000
	return block_stamina_combo * 1000


## Mana refilled a second, in thousandths: max Mana over mana_regen_seconds (a percent of the bar, whatever the stats).
func mana_regen_milli_per_second(s: FighterStats) -> int:
	return max_mana(s) * 1000 / mana_regen_seconds * (100 + s.armor_attribute(AttributeData.Effect.INCREASE_MANA_REFILL)) / 100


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
