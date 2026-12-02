class_name UnitData
extends Resource
## A unit type inside a race (docs/design/races.md): Soldiers (Grunt,
## Champion, Elite), Fighters (the same as players), later Bosses and
## Civilians. The percents stack on the race's: an Elite human is 130% of a
## human's size, an Elite goblin 130% of a goblin's. A fighter with no unit
## is a Fighter: everything on, 100% on every number.

enum Category { SOLDIER, FIGHTER, BOSS, CIVILIAN }

@export var id: StringName
@export var display_name: String
@export var category: Category = Category.SOLDIER
@export_multiline var description := ""

@export_group("Percent of the race")
@export var health_percent := 100
@export var damage_percent := 100
## Movement and action speed.
@export var speed_percent := 100
## Extra attack speed on top of `speed_percent`, for attacks only (below 100:
## the startup and recovery frames play again, so every swing is slower and
## easier to read).
@export var attack_speed_percent := 100
## A unit that stands in one place (speed_percent 1) but acts at a normal pace: its speed slows its walk only, not
## its moves. Grasha's Spirit Totems, Azrakul's forge anvils.
@export var stands_still := false
## Body size, and with it the reach of attacks.
@export var size_percent := 100

## Online combat step 4: this unit's heavy, Unique and Skills wind up for at least SimConfig.telegraph_min_frames
## and are painted on the ground. Monster and race soldiers; never bosses, fighters or sworn fighters.
@export var telegraphs := false

@export_group("Soldier gear")
## The armor the unit type wears, whatever its race (soldiers only), so the
## rank shows at a glance. Empty = whatever the fighter already wears.
@export var helm: ArmorData
@export var gloves: ArmorData
@export var chest: ArmorData
@export var pants: ArmorData

@export_group("Kit (Bosses and special soldiers)")
## The weapon the unit carries in both hands, over the race's soldier weapons.
@export var weapon: WeaponData
## The unit's own Skills, on X, B and Y: moves it picks by itself (the AI's
## `special_weight`). They have no cooldown.
@export var specials: Array[ActionData] = []
## How the unit fights. Empty: the fighter's own.
@export var ai: AiProfile
## Bosses: the steps of the fight, in order of falling Health (BossRules).
@export var phases: Array[BossPhase] = []
## Bosses: a Barrier fed by living soldiers of unit type `ward_unit` of its team
## (every one adds `ward_gain_per_second` Barrier a second, up to `ward_max`), so
## the soldiers come first. Empty `ward_unit`: no ward.
@export var ward_unit: StringName
@export var ward_gain_per_second := 0
@export var ward_max := 0
## The drawing floats this many pixels over its shadow (the hitbox stays on the
## ground). View only.
@export var hover_px := 0
## How many times it comes back from a pile of bones when its race does
## (RaceData.revive_ticks): -1 as often as the race does (soldiers), 0 never,
## N that many times. The hits that break the pile: `bones_hits`. A move it
## starts when it gets up: `rise_action`.
@export var revives := -1
@export var bones_hits := 1
@export var rise_action: ActionData

@export_group("Poise")
## Which attack poise makes the unit flinch: Normal on a light, Champion on
## a medium, Elite on a heavy, Boss on an Ultimate (FighterStats.Rank).
@export_enum("Normal", "Champion", "Elite", "Boss") var rank := 0
## The size of the unit's poise bar (SimConfig.rank_poise_max by rank when 0).
@export var poise_max := 0

## Whether the race's regeneration passive works on this unit: a god's Health is solved from the damage a player
## deals, and a race's percent of a god's Health a second would outheal it (Ulgrim turns it off).
@export var race_regen := true

@export_group("Drops")
## Chance, in percent, that a unit of this type drops a potion when it dies.
@export var potion_drop_percent := 0

@export_group("What it can do")
## The light attack is always allowed.
@export var allow_medium := true
@export var allow_heavy := true
## Block and parry (the weapon's defense).
@export var can_block := true
@export var can_dodge := true
## Specials and Supers.
@export var uses_skills := true
## Soldiers have no Super gauge ("Spirit").
@export var has_super_gauge := true


## Whether the unit has every attack of a weapon (a gatling needs more than
## the light).
func uses_all_attacks() -> bool:
	return allow_medium and allow_heavy

## A boss that guards (ActionData.guard_cut_percent) turns the projectiles that hit its guard round, back at
## whoever fired them, for this percent of their damage (0: it just blocks them). The Grave Knight's Shield Wall.
@export var reflect_percent := 0

## A boss that keeps a buff only while one of its banner bearers lives (the first soldier of unit type `grunt` on its
## team after it calls them): the buff goes when the bearer falls, and the next soldier takes up the banner.
## Gruk's Rallied.
@export var banner_buff: BuffData

## A unit that bursts when it is defeated: every fighter hostile to it within this many pixels takes this much damage
## (0: no burst). Vexara's ash doubles.
@export var death_burst_radius := 0
@export var death_burst_damage := 0

## A boss whose hits that slow stack chills on a target: the third chill freezes it solid (rooted) for a moment.
## Frostgrim.
@export var chill_freezes := false

## Hunted: the boss paints one living enemy as its prey and goes only for that fighter (its charges and leaps
## included); every `hunt_seconds` it moves on to the next. Throk Bloodaxe.
@export var hunts := false
@export var hunt_seconds := 12

## Heat gauge: every hit the boss lands adds `heat_per_hit`; at `heat_max` it vents (the move `heat_vent` starts as
## soon as it is free) and the gauge empties. Azrakul's armor glows with it.
@export var heat_max := 0
@export var heat_per_hit := 0
@export var heat_vent: ActionData

## Ice walls: every `wall_seconds` the boss raises a slab of ice (`wall_length_px` long, `wall_thick_px` thick)
## between itself and the nearest enemy; a slab stands `wall_life_seconds`, at most `wall_max` at once, and stops
## everyone, boss included (CombatSim.ice_walls). Frostgrim.
@export var wall_seconds := 0
@export var wall_life_seconds := 12
@export var wall_length_px := 260
@export var wall_thick_px := 36
@export var wall_max := 3

## Plague: every `plague_seconds`, a fighter hostile to the boss that carries `plague_status` passes it to its own
## side within `plague_radius_px` (0: no plague). Murkgut.
@export var plague_status: BuffData
@export var plague_radius_px := 0
@export var plague_seconds := 2
## Frenzy: from boss phase `frenzy_phase` on (0: never), every `frenzy_step_px` the boss walks leaves the projectile
## of `frenzy_pool` where it stood. Murkgut's Rot Frenzy.
@export var frenzy_phase := 0
@export var frenzy_step_px := 90
@export var frenzy_pool: ActionData
## Blizzard: from boss phase `blizzard_phase` on (0: never) the view closes in round the players. View only.
@export var blizzard_phase := 0

## Unbound: from boss phase `unbound_phase` on (0: never) the boss's hits add `unbound_heat_percent` of their heat and
## a full gauge fires `unbound_vent` instead of `heat_vent`. Azrakul.
@export var unbound_phase := 0
@export var unbound_heat_percent := 200
@export var unbound_vent: ActionData

## Blink: every `blink_seconds` at the soonest, when an enemy stands within `blink_range_px` and the boss is free, it
## vanishes to a spot `blink_distance_px` away (never through a wall), leaves the projectile of `blink_cloud` where
## it stood and calls `blink_doubles` soldiers of `blink_double` to that spot (one more from boss phase
## `blink_late_phase` on, 0: never). 0 range: no blink. Vexara.
@export var blink_range_px := 0
@export var blink_seconds := 7
@export var blink_distance_px := 380
@export var blink_cloud: ActionData
@export var blink_double: StringName = &""
@export var blink_doubles := 1
@export var blink_late_phase := 0
## Veil: from boss phase `veil_phase` on (0: never) the view goes dark round the players. View only.
@export var veil_phase := 0

## The closing ring: from boss phase `ring_phase` on (0: never) a ring of fire centred where the boss stood closes
## from `ring_start_px` to `ring_end_px` over `ring_seconds`; every second an enemy outside it takes `ring_damage`
## and `ring_status`. Malphas's The Pit Closes.
@export var ring_phase := 0
@export var ring_start_px := 520
@export var ring_end_px := 240
@export var ring_seconds := 40
@export var ring_damage := 30
@export var ring_status: BuffData

## The burning floor: from boss phase `floor_phase` on (0: never) the whole floor hurts but for `floor_islands` safe
## spots of `floor_island_px` radius, set evenly `floor_spread_px` from where the boss stood. After
## `floor_warn_seconds` of warning, every second an enemy off the islands takes `floor_damage` and `floor_status`.
## `floor_look` tells the view what the floor and the islands are (&"embers": stone islands; &"frost": braziers).
## Skarn's Inferno, Nyssara's Absolute Zero.
@export var floor_phase := 0
@export var floor_islands := 3
@export var floor_island_px := 110
@export var floor_spread_px := 260
@export var floor_warn_seconds := 4
@export var floor_damage := 20
@export var floor_status: BuffData
@export var floor_look: StringName = &"embers"
## Dry stone: the floor itself never hurts; the islands are the only ground the boss's own lying pools (its frenzy
## pools and any projectile of its that does not move) cannot poison: none is left on one, and a fighter standing on
## one is not hit by them. `floor_look` &"bog". Murkgut's Rot Frenzy.
@export var floor_dry := false

## The ramp: for every `ramp_step_percent` of its Health the boss has lost, its hits deal `ramp_damage_percent`
## more and its ring moves (ActionData.area_radius) reach `ramp_area_percent` further. Throk's Bloodrage.
@export var ramp_step_percent := 10
@export var ramp_damage_percent := 0
@export var ramp_area_percent := 0

## The beam that never stops: from boss phase `beam_phase` on (0: never) the boss fires `beam_move` again every
## `beam_seconds`, as soon as it is free. Nyssara's Absolute Zero.
@export var beam_phase := 0
@export var beam_seconds := 0
@export var beam_move: ActionData

## Bare hands: while a weapon the unit threw to come back (ProjectileData.returns) is in the air, its weapon attacks
## are this weapon's instead of its own. Throk's fists while his axe flies.
@export var unarmed_weapon: WeaponData

## The molt: every `molt_hits` hits the boss takes crack its scales once (`molt_max` cracks at most), and each crack
## makes its moves and its walk `molt_speed_percent` faster. Skarn.
@export var molt_hits := 0
@export var molt_max := 0
@export var molt_speed_percent := 0
