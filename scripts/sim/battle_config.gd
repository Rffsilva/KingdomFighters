class_name BattleConfig
extends Resource
## Every number of Battles, step 1: defend the castle (docs/design/battles.md, Proposed 2026-11-11): the Kingdom's
## army and its prices, the field and its lanes, the waves by threat, the gate, the clock, the pay. Nothing about a
## siege is hard-coded in BattleRunner or KingdomState; they read this.

## The soldier kinds, in the order they are listed and dealt into battalions.
const KINDS: Array[StringName] = [&"elite", &"champion", &"archer", &"grunt"]
## Orders a leader gives (SimInput.order): 0 keeps the last one.
const ORDER_NONE := 0
const ORDER_PUSH := 1
const ORDER_HOLD := 2
const ORDER_FALL_BACK := 3

@export_group("Army")
## Gold each soldier costs, from the Kingdom's treasury.
@export var price_grunt := 50
@export var price_archer := 80
@export var price_champion := 200
@export var price_elite := 600
## Soldiers in a battalion (one lane's).
@export var battalion_size := 12
## The battalions the army holds at most (one for each lane).
@export var max_battalions := 3
## Archers are at most one in this many of the army.
@export var archer_one_in := 5
## Elites a battalion may hold (counted over the battalions the army fills).
@export var elites_per_battalion := 1
## What a full army holds, for the spoils' ceiling: elites, champions, archers, grunts (KINDS order).
@export var full_army_mix: Array[int] = [3, 6, 7, 20]
## The weapons of the Kingdom's soldiers by kind: the Kingdom's own (tools/gen_kingdom_soldiers.py), each the twin
## of a soldier weapon in its moves and numbers.
@export var weapon_elite: WeaponData
@export var weapon_champion: WeaponData
@export var weapon_archer: WeaponData
@export var weapon_grunt: WeaponData
## The Kingdom's soldier armor (tools/gen_kingdom_soldiers.py): a helm, gloves, chest and pants for each unit type,
## its `soldier_unit` naming the type, as much defense and weight as the shared soldier pieces it replaces.
@export var soldier_armor: Array[ArmorData] = []

@export_group("Field")
## Lanes between the enemy's camp and the gate, and the one the player leads (the middle).
@export var lanes := 3
@export var leader_lane := 1
## The order a battalion starts on (2 Hold).
@export var default_order := 2
## Pixels between the centres of two lanes.
@export var lane_spacing_px := 380
## The field is this many pixels from the middle sideways and lengthwise (the sim's walls).
@export var field_half_x_px := 760
@export var field_half_y_px := 1500
## The gate stands this far from the middle toward the castle (negative y), the enemy camp as far the other way.
@export var gate_y_px := -1250
## The castle's outer wall's front face stands this far in front of the gate's line (pixels, drawn by BattlePainter);
## the sim's wall fills the field from its top edge to there, so no fighter walks behind it.
@export var wall_front_px := 34
## The gate's gap in the sim's wall: its half width (pixels), a little over the gate body's radius so only the gate fits.
@export var wall_gate_gap_px := 26
@export var spawn_y_px := 1250
## Hold: the line is this far in front of the gate, a soldier keeps within this of its spot.
@export var hold_line_px := 420
@export var hold_leash_px := 240
## The castle's Watchtower (docs/design/castle.md): wall archers stand this far behind the gate line, spread across this
## width, hold within this leash, and never more than the maximum.
@export var wall_archer_spread_px := 260
@export var wall_archer_back_px := 70
@export var wall_archer_leash_px := 30
@export var max_wall_archers := 6
## A sworn fighter leading a side lane stands this many ranks behind the hold line's first rank.
@export var sworn_lane_back_ranks := 2
## Push: the goal is this far in front of the enemy camp, no leash.
@export var push_stop_px := 500
## Fall back to me: soldiers stay within this of their leader.
@export var fall_back_leash_px := 170
## A soldier is at its goal when this near it.
@export var goal_radius_px := 50
## Sideways spread of the places soldiers of a battalion stand at, and of the enemy's goal at the gate by lane.
@export var rank_spacing_px := 64
@export var gate_goal_spread_px := 110
## The enemy walks to a spot this far in front of the gate, and fights what is in reach there.
@export var gate_front_px := 100

@export_group("Waves")
## The highest threat.
@export var max_threat := 5
## Enemy level = the player's level + the threat, never past this.
@export var enemy_level_cap := 60
## Waves of each threat (index threat - 1), the tick the first comes at and the gap between two.
@export var waves_per_threat: Array[int] = [5, 5, 6, 6, 6]
@export var wave_first_tick := 1200
@export var wave_interval_ticks := 6000
## A wave comes one soldier every this many ticks.
@export var wave_trickle_ticks := 20
## Soldiers in a wave by threat: grunts, archers (one in five at most), Champions, Elites (from `elite_from_wave`).
@export var wave_grunts: Array[int] = [6, 8, 10, 12, 14]
@export var wave_archers: Array[int] = [0, 2, 2, 3, 3]
@export var wave_champions: Array[int] = [0, 1, 2, 2, 3]
@export var wave_elites: Array[int] = [0, 0, 1, 1, 2]
@export var elite_from_wave := 3
## The warlord comes this long after the last wave, with a war band of Champions and Elites by threat.
@export var warlord_delay_ticks := 1500
@export var warband_champions: Array[int] = [2, 3, 4, 4, 5]
@export var warband_elites: Array[int] = [0, 1, 1, 2, 2]
## A fallen enemy's slot may be used again after this long.
@export var corpse_ticks := 360
## Sideways scatter of where a soldier enters its lane.
@export var spawn_spread_px := 70

@export_group("Gate")
## The gate's strength is (base + per level x the enemy's level) x the threat's percent.
@export var gate_base := 1200
@export var gate_per_level := 150
@export var gate_percent: Array[int] = [100, 120, 140, 160, 185]
## The attackers' final push once the clock runs out: the gate loses this many thousandths of its strength a second.
@export var final_push_permille_per_second := 25

@export_group("Attack")
## Attack sieges (docs/design/battles.md, Attack sieges): the Kingdom's army and leaders march on the defender's gate.
## The order a battalion starts on (1 Push), how far in front of the spawn line the first rank stands, and the clock
## after which the attack is lost.
@export var attack_default_order := 1
@export var attack_start_px := 250
@export var attack_clock_ticks := 36000
## The standard garrison by threat (index threat - 1) when a defender kit names no soldiers: grunts, archers,
## Champions, Elites.
@export var garrison_grunts: Array[int] = [8, 10, 12, 14, 16]
@export var garrison_archers: Array[int] = [0, 2, 3, 3, 4]
@export var garrison_champions: Array[int] = [0, 1, 2, 3, 4]
@export var garrison_elites: Array[int] = [0, 0, 1, 1, 2]

@export_group("Outpost")
## Defending a territory (docs/design/battles.md): its Fort level (0 to `max_fort`, index = the level) sets the gate's
## strength in percent of the castle's base, the Walls level and the Watchtower level the wall is drawn and armed by
## (the castle's own stages: 1 a palisade, 2 iron-bound stone, 3 the full wall).
@export var max_fort := 5
@export var fort_gate_percent: Array[int] = [25, 50, 75, 100, 130, 160]
@export var fort_walls_level: Array[int] = [1, 2, 4, 6, 8, 10]
@export var fort_watch_level: Array[int] = [0, 1, 4, 6, 8, 10]
## The garrison's soldiers by kind in percent, in KINDS order (elite, champion, archer, grunt); grunts take the rest,
## and a garrison is at most `outpost_garrison_cap` soldiers.
@export var outpost_garrison_split: Array[int] = [0, 10, 20, 70]
@export var outpost_garrison_cap := 36

@export_group("Balance knobs")
## Percent of Health and damage on top of the unit types' own, for the Kingdom's soldiers and for the attackers.
@export var ally_health_percent := 100
@export var ally_damage_percent := 100
@export var enemy_health_percent := 100
@export var enemy_damage_percent := 100

@export_group("Clock and the fallen leader")
## The siege's clock; past it the attackers push the gate down unless the fight is won (about ten minutes).
@export var clock_ticks := 36000
## A fallen leader's tombstone must be raised within this many ticks, or the siege is lost.
@export var tombstone_ticks := 1800
## Soldiers sent to raise a leader's tombstone (the nearest melee ones of the leader's battalion).
@export var rescuers := 2

@export_group("Pay")
## Gold into the treasury for a win, as a percent of a full army's cost, by threat.
@export var spoils_percent: Array[int] = [8, 12, 16, 20, 25]
## Renown for the Kingdom for a win, by threat.
@export var renown_per_win: Array[int] = [600, 1000, 1500, 2200, 3000]
## What a win's kills and chest pay on top of a dungeon's: the XP at this percent, one more gear roll and jewel roll,
## and the gold lump at its own percent (ChestRoller.roll's `bonus`).
@export var kill_xp_bonus_percent := 150
@export var chest_extra_gear_rolls := 1
@export var chest_extra_jewel_rolls := 1
@export var chest_gold_percent := 150
## The chest's depth by threat (a camp is 2, a field boss 3, a god 4; loot-drops.md).
@export var chest_depth: Array[int] = [2, 2, 3, 3, 4]
## A lost siege's repair bill from the treasury (what it holds, at most), by threat.
@export var repair_cost: Array[int] = [150, 300, 500, 800, 1200]
## The least real seconds a siege takes: a server pays no result that comes sooner after the siege began.
@export var min_real_seconds := 60


## The price of one soldier of `kind`, 0 for an unknown kind.
func price_of(kind: StringName) -> int:
	match kind:
		&"grunt": return price_grunt
		&"archer": return price_archer
		&"champion": return price_champion
		&"elite": return price_elite
	return 0


func weapon_of(kind: StringName) -> WeaponData:
	match kind:
		&"grunt": return weapon_grunt
		&"archer": return weapon_archer
		&"champion": return weapon_champion
		&"elite": return weapon_elite
	return null


## The Kingdom's armor for unit type `unit_id` (the pieces whose soldier_unit is it).
func armor_for(unit_id: StringName) -> Array[ArmorData]:
	var out: Array[ArmorData] = []
	for a in soldier_armor:
		if a.soldier_unit == unit_id:
			out.append(a)
	return out


## The unit type (data/units/) a kind is built on.
static func unit_of(kind: StringName) -> StringName:
	return &"grunt" if kind == &"archer" else kind


## Soldiers the army holds at most.
func army_cap() -> int:
	return battalion_size * max_battalions


## What a full army costs.
func full_army_cost() -> int:
	var total := 0
	for k in KINDS.size():
		total += price_of(KINDS[k]) * (full_army_mix[k] if k < full_army_mix.size() else 0)
	return total


func _at(list: Array[int], threat: int) -> int:
	return list[clampi(threat - 1, 0, list.size() - 1)] if not list.is_empty() else 0


func waves_of(threat: int) -> int:
	return _at(waves_per_threat, threat)


func spoils_of(threat: int) -> int:
	return full_army_cost() * _at(spoils_percent, threat) / 100


func renown_of(threat: int) -> int:
	return _at(renown_per_win, threat)


func chest_depth_of(threat: int) -> int:
	return _at(chest_depth, threat)


func repair_of(threat: int) -> int:
	return _at(repair_cost, threat)


## The monster level of a siege at `threat` against a leader of `player_level`.
func enemy_level(player_level: int, threat: int) -> int:
	return clampi(player_level + threat, 1, enemy_level_cap)


## The gate's strength against attackers of `level` at `threat`.
func gate_strength(level: int, threat: int) -> int:
	return (gate_base + gate_per_level * level) * _at(gate_percent, threat) / 100


## The soldiers of wave `wave` (from 0) at `threat`: {kind: count}.
func wave_mix(threat: int, wave: int) -> Dictionary:
	var mix := {&"grunt": _at(wave_grunts, threat), &"archer": _at(wave_archers, threat),
		&"champion": _at(wave_champions, threat), &"elite": _at(wave_elites, threat) if wave + 1 >= elite_from_wave else 0}
	return mix


## How many soldiers `kind` the army may hold with `total` soldiers in all: archers at most one in `archer_one_in`,
## Elites `elites_per_battalion` for each battalion that has soldiers in it.
func allowed_of(kind: StringName, total: int) -> int:
	match kind:
		&"archer": return total / maxi(archer_one_in, 1)
		&"elite": return elites_per_battalion * ((total + battalion_size - 1) / maxi(battalion_size, 1))
	return army_cap()


## The standard garrison of a defender at `threat`: {kind: count}.
func garrison_of(threat: int) -> Dictionary:
	return {"grunt": _at(garrison_grunts, threat), "archer": _at(garrison_archers, threat),
		"champion": _at(garrison_champions, threat), "elite": _at(garrison_elites, threat)}


## The gate's strength in percent of the base for a territory's Fort level.
func fort_gate_percent_of(fort: int) -> int:
	return _at(fort_gate_percent, fort + 1)


## The Walls and Watchtower levels a Fort level is built and drawn as.
func fort_walls_level_of(fort: int) -> int:
	return _at(fort_walls_level, fort + 1)


func fort_watch_level_of(fort: int) -> int:
	return _at(fort_watch_level, fort + 1)


## The kinds of a garrison of `count` soldiers, in KINDS order: the split's share of each kind, grunts the rest.
func garrison_kinds(count: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for k in KINDS.size() - 1:
		var share: int = outpost_garrison_split[k] if k < outpost_garrison_split.size() else 0
		for i in count * share / 100:
			out.append(KINDS[k])
	while out.size() < count:
		out.append(KINDS[KINDS.size() - 1])
	return out


## The chest's own pay on top (ChestRoller.roll's `bonus`).
func chest_bonus() -> Dictionary:
	return {"gear_rolls": chest_extra_gear_rolls, "jewel_rolls": chest_extra_jewel_rolls, "gold_percent": chest_gold_percent}
