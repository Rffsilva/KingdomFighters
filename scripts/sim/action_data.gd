class_name ActionData
extends Resource
## One Action: anything a character does except moving.
## Every Action has startup (SF), active (AF) and recovery (RF) frames.

## BLOCK: a shield's block (directional, held past its AF).
enum Kind { ATTACK, BLOCK, DODGE }

## Poise level of an attack, lowest to highest.
enum Poise { LIGHT, MEDIUM, HEAVY, SUPER, ULTIMATE }

## Place in the gatling chain: light → medium → heavy. NONE = not part of it.
enum GatlingSlot { NONE, LIGHT, MEDIUM, HEAVY }

## Weapon and Skill types. A weapon has one or more; a Special or Super
## of a type needs a weapon of that type in hand. NONE = a Neutral
## Skill (no weapon needed).
enum WeaponClass { NONE, MELEE, MAGIC, HOLY, RANGED }

## How a Skill's startup (SF) plays (online combat, step 3). INSTANT: nothing special. CAST: the SF is a cast
## time (a bar over the head, the caster walks at SimConfig.cast_walk_percent, a dodge cancels it and gives
## the cooldown back). CHANNEL: the caster stands still through SF and AF; a dodge ends it (the cooldown is kept).
enum CastShape { INSTANT, CAST, CHANNEL }

@export var id: StringName
@export var display_name: String
## Specials and Supers: what the Skill does, in a sentence or two,
## for menus (the Characters screen's offers).
@export_multiline var description := ""
@export var kind: Kind = Kind.ATTACK

@export_group("Frame Data")
@export var startup := 1
## See CastShape. Set by tools/gen_cast_shapes.py.
@export var cast_shape: CastShape = CastShape.INSTANT
## An Interrupt Skill: a hit of it on a fighter in the SF of a CAST or in a CHANNEL ends the cast and locks
## that Skill (SimConfig.interrupt_lock_frames). One Special per archetype.
@export var interrupts := false
## False: a cast of this action can't be interrupted (every boss action).
@export var interruptible := true
@export var active := 1
@export var recovery := 1

@export_group("Attack")
## Spells (Magic and Holy Skills) and Neutral Skills: damage per hit, before
## stats. Attacks use damage_percent instead.
@export var damage := 0
## Attacks (a weapon's own moves, and Melee and Ranged Skills): the percent
## of the weapon's damage each hit deals (defaults for new attacks: light 60,
## medium 100, heavy 150). Spells and Neutral Skills use damage instead.
@export var damage_percent := 100
## How much of the weapon's Spell power a Spell, an Incantation or a heal takes (100 = all of it): a lever for later
## tuning of single Skills.
@export var spell_power_percent := 100
@export var poise: Poise = Poise.LIGHT
## Frames both fighters freeze on contact (hit or block). Cancels can be
## input during the freeze and come out right after it.
@export var hitstop := 0
## Hitbox length in front of the body edge, in pixels.
@export var reach := 0
## Hitbox half-width, in pixels.
@export var half_width := 0
## When above 0, the hitbox is a circle of this radius (pixels) around the
## user instead of a rectangle in front: an area attack. Targets are pushed
## away from the user.
## A cone in front of the attacker the hit also covers, on top of the
## reach / half_width box: the tangent of its half angle in percent (100 = 45
## degrees). 0 = SimConfig.normal_cone_percent for a melee Combo; negative = no cone.
@export var cone_percent := 0
## A Unique a Combo hit that connected can cancel into, in the hit's AF and
## the chain window after it (CombatSim.is_unique_cancel).
@export var combo_cancel := false
@export var area_radius := 0
## Proximity lock: when the action starts, the character turns to face the
## nearest opponent whose body edge is at most this many pixels away,
## whatever the stick says. 0 = off.
@export var auto_face_range := 0
## Aim assist (CombatSim.aim_target): a Unique or Skill that moves the user
## forward or fires a projectile steers toward the opponent closest to the
## direction it faces. Off for moves where the fixed line is the point.
## Combo hits, dodges and telegraphed moves never use it.
@export var aim_assist := true
## During AF, the hitbox can hit the same target again every this many frames
## (a barrage). 0 = once per action.
@export var rehit_interval := 0
@export var gatling_slot: GatlingSlot = GatlingSlot.NONE

@export_group("Type")
## Specials and Supers: the weapon type needed in hand (in either
## hand of the current weapon set) to start it. Melee and Ranged Skills are
## attacks (a percent of the held weapon's damage), Magic and Holy Skills
## spells (their own damage); both scale with the fighter's Power, from both
## hands whatever their types (StatRules.power).
## NONE = Neutral: no weapon needed, scales with own_scaling.
## Follow-ups (next_action) share their action's type.
@export var required_class: WeaponClass = WeaponClass.NONE
## A weapon's own attacks: which type the attack is (e.g. a staff's melee
## swing is Magic). NONE = the weapon's first type. Its damage scales with
## the fighter's Power, like every attack (StatRules.power).
@export var scaling_type: WeaponClass = WeaponClass.NONE
## Neutral Skills: their built-in stat scaling (none = no scaling).
@export var own_scaling: StatScaling

## Two-part Skills (the hybrid classes, docs/content/skill-tree-capstones-spec.md "Two-part hybrid Skills"): a second
## part that plays in the same press and adds its damage to every hit of this action. The part is an ActionData of
## its own that only gives a damage kind (its `required_class`) and a stat (the class's, or its `requires_*`) with a
## base (`damage` for Magic and Holy, `damage_percent` for Melee and Ranged); this action's own fields are the
## first part, so the first part scales with one parent's stat and the second with the other's. Its requirements
## count toward the Skill's. Its frames, status and shape are not used (this action's are).
@export var part2: ActionData

@export_group("Requirements")
## Specials and Supers: the stat points needed to learn and use
## the Skill (see docs/design/soft-classes/archetypes.md). Shown in the
## training menu; the sim doesn't enforce them yet.
@export var requires_strength := 0
@export var requires_intelligence := 0
@export var requires_dexterity := 0
@export var requires_spirit := 0

@export_group("Special")
## Specials (LB, RB, LT) cost Mana, deal Special damage (which restores no Mana) and can cancel a heavy attack on
## contact. Only the ones that Stun, Root, Knock back or Interrupt also wait on a cooldown.
@export var is_special := false
## Ticks a control Special's slot waits after it starts before it can start again (0: none, every other Special).
## Flat: Stun 8 s, Root, Knockback and Interrupt 6 s. Written by tools/gen_mana_costs.py; no stat or gear changes it.
@export var cooldown_ticks := 0
## Mana a Special costs (0: none; Supers and weapon moves never cost Mana). Written by tools/gen_mana_costs.py:
## the inverse of the old cooldown line (cooldown 4 s = 20 Mana, 20 s = 40, linear).
@export var mana_cost := 0
## Stamina paid when the action starts (weapon Uniques and the dodge; written by tools/gen_stamina_costs.py, 2026-12-09, Proposed).
@export var stamina_cost := 0
## Fired on the first active frame, with its own hitbox (its radius). Every
## weapon attack also has a melee hitbox (a reach or area); Skills that fire a
## projectile don't. The melee hit can start or continue a gatling, the
## projectile can't. One attack hits a target once: by the melee hitbox or the
## projectile, whichever connects first; the other passes through it.
@export var projectile: ProjectileData
## Health restored to the user on the first active frame (e.g. a heal).
## Scales with stats like damage.
@export var heal := 0
## A party heal (docs/design/class-identity.md): every ally within this many
## pixels of the user (centre to centre) is healed by the same `heal`.
## 0: the user alone.
@export var heal_radius := 0
## A single-target heal (no heal_radius) held toward an ally lands on the one within this many pixels; 0 uses
## SimConfig.heal_aim_range_px.
@export var heal_range := 0
## The action hits nothing: no melee hitbox (e.g. a heal or a buff).
@export var no_hitbox := false

@export_group("Heal capstones")
## Skill tree capstones (docs/content/skill-tree-capstones-spec.md, bundle B1), all set by SkillUpgrades.apply_fx.
## An aimed heal reaches this percent farther (on SimConfig.heal_aim_range_px or `heal_range`).
@export var heal_range_percent := 0
## Chain: the heal jumps to this many more allies (the nearest to the one just healed, within
## SimConfig.heal_chain_range_px), each `heal_chain_falloff` percent weaker than the one before.
@export var heal_chain := 0
@export var heal_chain_falloff := 0
## Burn: enemies within SimConfig.heal_burn_radius_px of whoever is healed take this percent of that heal as damage
## (through armor, threat and events) and `heal_burn_status`.
@export var heal_burn_percent := 0
@export var heal_burn_status: BuffData
## The heal lands on the most wounded ally within heal range (the user when none).
@export var heal_lowest := false
## Percent more healing on an ally under SimConfig.low_heal_health_percent of max Health.
@export var low_heal_bonus_percent := 0
## Percent of max Health the user pays when it starts (never kills: leaves 1 Health). `heal_others_only`: the user
## is not healed by this Skill's own heal.
@export var health_cost_percent := 0
@export var heal_others_only := false
## `self_buff` also goes on allies within this many pixels.
@export var buff_radius := 0
## A buff put on allies standing in the hit area.
@export var area_ally_buff: BuffData
## Aimed at an ally within heal range: the heal and the hit area centre on them.
@export var at_ally := false
## A channel after the cast (cast_shape CHANNEL): while the Skill's button is held every
## SimConfig.channel_pulse_ticks it heals this percent of `heal` again and drains `channel_mana` Mana; it ends on
## release, on empty Mana or after SimConfig.channel_max_pulses pulses.
@export var channel_heal_percent := 0
@export var channel_mana := 0

@export_group("Zone capstones")
## Skill tree capstones (docs/content/skill-tree-capstones-spec.md, bundle B2), all set by SkillUpgrades.apply_fx.
## Shots: the projectile is fired at `shots` distinct enemies, the nearest first (a ground cast lands on each), or
## in a fan of `shots` (SimConfig.shot_fan_*), each for `shot_percent` of the damage. With one enemy to aim at and
## no fan, the lone shot keeps its full damage.
@export var shots := 0
@export var shot_percent := 100
@export var shot_fan := false
## A hit on a target already under this Skill's `hit_status` also hits every enemy within
## SimConfig.status_burst_radius_px of it for this percent of the damage.
@export var status_burst_percent := 0
## Allies the projectile touches (once each, the user not) are healed for this percent of its damage number.
@export var ally_heal_percent := 0
## A planted zone, when it ends, bursts over its radius for this percent of its damage and puts `expire_status`.
@export var expire_burst_percent := 0
@export var expire_status: BuffData
## A planted projectile that stays this many seconds: after its first hit it hits once every
## SimConfig.zone_tick_ticks for SimConfig.zone_tick_percent of the damage.
@export var zone_seconds := 0
## The Skill holds this many uses: the first opens a SimConfig.charge_window_ticks window, uses inside it wait on no
## cooldown (the cooldown starts with the last charge, or when the window closes). Only a Skill with a cooldown.
@export var charges := 0
## When the movement ends an area hit of this percent of the Skill's damage (of its trail's when it has none; radius and
## knockback SimConfig.land_burst_*); 0 = none.
@export var land_burst_percent := 0
## The heal and the area hit beat again `pulses` times, every `pulse_interval` ticks, each for `pulse_percent`.
@export var pulses := 0
@export var pulse_percent := 100
@export var pulse_interval := 0
## A healing zone left where the user stood on the Skill's first active frame (a tile action with a projectile).
@export var after_zone: ActionData

@export_group("Wizard capstones")
## Wizard Skill trees (docs/content/skill-tree-capstones-spec.md, "Wizard"), all set by SkillUpgrades._apply_wizard_fx
## on the baked copy (or, for a Super's base idea, in its file).
## A projectile that is not planted bursts where it ends (a hit or its last tick) for `expire_burst_percent` over this many px.
@export var end_burst_radius := 0
## When the Skill starts, an area hit of this percent of its damage around where the user stands (radius SimConfig.land_burst_radius_px).
@export var start_burst_percent := 0
## A hit then jumps to this many other enemies, each the nearest within SimConfig.chain_jump_px of the last, each
## `chain_falloff` percent weaker than the one before.
@export var chain_jump := 0
@export var chain_falloff := 0
## Zones laid along the line of the shot (`line_zone_count` of them, `line_zone_spacing` px apart from the user on).
@export var line_zone: ActionData
@export var line_zone_count := 0
@export var line_zone_spacing := 0
## A second thing that comes with the Skill (its projectile, usually a familiar): where the projectile lands, or
## (`companion_at_end`) where the user stands when the movement ends.
@export var companion: ActionData
@export var companion_at_end := false
## When the movement ends: a ring of rubble this many px wide round the user, standing `ring_seconds`.
@export var ring_px := 0
@export var ring_seconds := 0
## The user leaves an image where it stood: for this many ticks monsters aim at the image.
@export var mirror_ticks := 0
## The held direction turns the user while the Skill's movement lasts (a ride).
@export var steer := false
## The next Special of the user inside this many ticks is cast again by each familiar of this Skill, from where it flies.
@export var carry_ticks := 0
## The held direction turns the user one step every this many ticks while the Skill is on, and the trail tile is
## a slice of the beam (a swept beam).
@export var sweep_ticks := 0
## A second shot, this many px to the side of the first, for `twin_percent` of the damage.
@export var twin_px := 0
@export var twin_percent := 100
## While the zone stands, a stone falls every `hail_interval` ticks on a random enemy inside it and bursts over
## `hail_radius` px for `hail_percent` of the damage.
@export var hail_percent := 0
@export var hail_interval := 30
@export var hail_radius := 60
## A hit by this Skill's projectile splits two thinner beams off the target, each this percent of the damage.
@export var split_percent := 0
@export_group("Barbarian capstones")
## Skill tree capstones of the Barbarian (docs/content/skill-tree-capstones-spec.md, "The Barbarian"), all set by
## SkillUpgrades._apply_barbarian_fx on the baked copy.
## A hit also hits this many other enemies next to its target (the nearest first, SimConfig.status_burst_radius_px) for
## `splash_percent` of the damage.
@export var splash_count := 0
@export var splash_percent := 100
## The first `carry_count` enemies the action's movement hits are carried along with the user until the movement
## ends (a boss never); then thrown `carry_throw_px` ahead and left in `carry_status`.
@export var carry_count := 0
@export var carry_throw_px := 0
@export var carry_status: BuffData
## Lines of ground tiles laid when the action's active frames begin: `line_count` tiles `line_spacing` px apart from the
## user, in `line_dirs` directions (1: the facing; 2: both ways along it; 3: the facing and the two sides of it; 4: the
## four straight ways, 8: all eight).
@export var line_tile: ActionData
@export var line_count := 0
@export var line_spacing := 0
@export var line_dirs := 1
## Each enemy this action hits that is Bleeding gives this much Mana back.
@export var bleed_mana := 0
## The user walks at this percent of its speed while the action lasts (0: no).
@export var walk_percent := 0
## The movement takes the user to the nearest ally within `leap_ally_px` instead of ahead (0: no).
@export var leap_ally_px := 0
## The movement goes the opposite way from the facing.
@export var face_back := false
## `self_buff` goes on allies in `buff_radius` as this buff instead (a weaker copy, Shared Fury), when set.
@export var ally_buff: BuffData
## Percent more damage on a target that is Staggered or Stunned.
@export var stagger_bonus_percent := 0
## Raging Bull: the stick steers the movement while it lasts (the facing follows the held direction).
@export var steers := false
## Spirit bulls: instead of one shot the projectile is two, `flank_px` to each side of the user, each for `flank_percent`.
@export var flank_px := 0
@export var flank_percent := 100
## The shot of a spirit bull (set on the Skill's file, used when `flank_px` is set).
@export var flank_projectile: ProjectileData
## On its first active frame every enemy on the field is taunted for this many ticks.
@export var taunt_all_ticks := 0
## Headsman: a hit fells any Grunt (a Normal-rank unit, never a player or a boss) outright; every kill makes the
## user's next Headsman cost `SimConfig.fell_discount_percent` less. `kill_heal_percent`: each kill mends the user that
## percent of its max Health.
@export var fells_grunts := false
@export var kill_heal_percent := 0
## A rift: on its first active frame a slab of stone `rift_px` long (`SimConfig.rift_width_px` thick) stands ahead of the
## user for `rift_ticks`; nobody can cross it (CombatSim.ice_walls). `rift_ring`: four slabs round the user instead, at
## `rift_px` from it.
@export var rift_px := 0
@export var rift_ticks := 0
@export var rift_ring := false
## The line tiles start this far ahead of the user.
@export var line_offset_px := 0
## A tile that stops hostile shots flying into it (the Barbarian's wall of stone).
@export var blocks_shots := false
## A hit of this action always shoves its target (`push_distance`), not only a stunning one.
@export var shoves := false
@export_group("Ranger capstones")
## Skill tree capstones of the Ranger (docs/content/skill-tree-capstones-spec.md, "Ranger"), all set by
## SkillUpgrades._apply_ranger_fx; the rules are in RangerRules. Mark: the Marked enemy is the only one marked by the user
## (`mark_single`), the Mark also falls on the `mark_spread` enemies nearest the target, jumps to the nearest enemy of the
## Marked one when it dies (`mark_jump`), and grows by `mark_deepen` points with every hit on it.
@export var mark_single := false
@export var mark_spread := 0
@export var mark_jump := false
@export var mark_deepen := 0
## A hit also puts `splash_status` on every other enemy within `splash_radius` px of the target (no damage).
@export var splash_status: BuffData
@export var splash_radius := 0
## A hit on a Marked target puts this status (a stronger copy of the Skill's own) after it.
@export var marked_status: BuffData
## Projectile hits: each hit on the same target after the first deals `ramp_percent` more per hit already landed (only
## on a Marked target with `ramp_marked`); the first hit of a projectile puts `first_status`, its last `last_status`.
@export var ramp_percent := 0
@export var ramp_marked := false
@export var first_status: BuffData
@export var last_status: BuffData
## A shot that hits an enemy goes on to `bounce` more enemies (the nearest not yet hit); it splits into `split` shots
## behind the first enemy it hits; it bounces off the arena's walls `wall_bounce` times.
@export var bounce := 0
@export var split := 0
@export var wall_bounce := 0
## `shots` fly in a ring all around the user instead of a fan or at enemies.
@export var shot_ring := false
## A movement Skill: enemies near the path of its movement are hit for `path_hit_percent` of its damage when it ends;
## a second use within `step_back_seconds` returns to where the first started; it dashes on to a second enemy
## (`chain_dash`); every strike of a chain goes to an enemy not yet struck (`spread_strikes`).
@export var path_hit_percent := 0
@export var step_back_seconds := 0
@export var chain_dash := false
@export var spread_strikes := false
@export var home_strike := false
## Any hit of the Skill fells a Marked enemy under `fell_percent` of its Health (a boss never).
@export var fell_percent := 0
## Each hit is followed, SimConfig.ranger_echo_delay_ticks later, by a second at `strike_echo_percent` of its damage on the same target.
@export var strike_echo_percent := 0
## The user is unseen for this many seconds after the action's first active frame: enemies pick no target but others.
@export var unseen_seconds := 0
## A Skill the user holds the button of: its startup waits up to `hold_ticks` while the button is held, and the shot
## deals `hold_percent` more at the full hold (in proportion before that).
@export var hold_ticks := 0
@export var hold_percent := 0
## The trap tile (`after_zone`) is laid where the planted projectile ends instead of where the user stood.
@export var trap_at_end := false
## A trap tile's hit pulls its target this many px toward the middle of the tile.
@export var pull_to_centre := 0
## The Marked enemy, when it dies, starts the Skill's contact buff on the user again.
@export var mark_renew := false
## Stalker: the user's next hit deals this percent more, for SimConfig.ranger_stalk_ticks after the first active frame.
@export var stalk_percent := 0
## Blur: the arrow a Combo attack fires while the contact buff's `combo_shots` last (set when the Skill is used).
@export var blur_shot: ActionData

@export_group("Super gauge")
## Supers: bars of the Super gauge spent to start Their damage builds no gauge and shortens no cooldown, and they
## keep their own poise inside a chain.
@export var super_cost := 0
## Percent of `super_cost` really spent (Survivor "Efficient" cards lower it).
@export var super_cost_percent := 100
## Part of a Super (including follow-up actions it chains into).
@export var is_gauge_move := false
## A big Super (the old Ultimates): cancels any action, at any time, even on
## whiff.
@export var cancels_anything := false
## Applied to the attacker when this action makes contact (hit or block).
@export var contact_buff: BuffData
## A status effect (slow, root, damage over time) put on the target when
## this hits (not on block). It replaces the target's current one.
@export var hit_status: BuffData
## Taunt (docs/design/roles-and-stats.md, Threat): a hit sets the target's threat for the user to the
## top plus `SimConfig.taunt_top_percent` and holds it on the user for this many frames. 0 = none.
@export var taunt_ticks := 0
## Applied to the user on the action's first active frame, hit or not.
@export var self_buff: BuffData
## Starts by itself when this action ends, at no cost (e.g. a barrage's
## finishing blow).
@export var next_action: ActionData

@export_group("Boss")
## The zone the action will hit is drawn on the floor while it winds up (SF),
## filling as the hit gets close, so a slow, heavy move can be read and
## avoided. Bosses' moves have it; it is only the view's.
@export var telegraphed := false
## A race or boss Skill (tools/gen_trophy_skills.gd): a boss move made a
## player's, learned by its own quest (not a Neutral body Skill).
@export var trophy := false
## Soldiers called in on the first active frame: how many, of which unit type
## (data/units/), around the room. The sim reports a `summon` event; the host
## (the dungeon's runner) brings them in. 0 = none.
@export var summon_unit: StringName
@export var summon_count := 0
## Tempered: while a living fighter of unit `summon_temper_at` stands on the user's side, the soldiers called are of
## `summon_tempered_unit` instead. Azrakul's imps come armored while a forge anvil stands.
@export var summon_temper_at: StringName = &""
@export var summon_tempered_unit: StringName = &""
## Flight (view only): the user is drawn this many px off the floor at the move's start and at the end of its
## active frames, rising or sinking between the two. A boss that takes off, stays up, and lands.
@export var fly_from_px := 0
@export var fly_to_px := 0
## Usable only from this boss phase (FighterState.boss_phase: the phases the
## boss has started) on, and only up to that phase (-1: no limit). A boss
## loses a move or gains a new one as its fight goes on.
@export var min_boss_phase := 0
@export var max_boss_phase := -1
## A guard: in its active frames, a hit from the front (inside `block_arc`)
## does `100 - guard_cut_percent` of its damage and doesn't make the fighter
## flinch or interrupt this action (a Boss's shield wall). 0 = no guard.
@export_range(0, 100) var guard_cut_percent := 0

@export_group("Identity")
## Hyperarmor (the Barbarian's unique, docs/design/class-identity.md): while
## this action runs, a hit never interrupts or flinches its user, and the
## damage it takes is Decreased by this percent. 0 = none.
@export_range(0, 100) var hyperarmor_percent := 0
## Mark (the Ranger's unique): a hit marks the target for `mark_frames`; every
## hostile hit on a marked target deals `mark_percent` more (the whole party's,
## not only the marker's). A new Mark replaces a weaker or shorter one. 0 = none.
@export var mark_percent := 0
@export var mark_frames := 0
## Mark of Life (the Monk's signature, trinity step 6a): hits on the mark this action puts on its target heal the
## fighter who lands them by this percent of the damage dealt (any hitter, the whole party's). 0 = none.
@export var mark_heal_percent := 0
## Execute (the Gladiator's Emperor's Decree, trinity step 6a): this action's hit deals this percent more to a
## target under SimConfig.finisher_health_percent of its Health. 0 = none.
@export var execute_percent := 0
## A dash that mends (the Monk's Incense Trail, trinity step 6a): every ally the user passes through during its
## movement frames is healed by `heal`, once each.
@export var pass_heal := false
## A blink to the shade (the Assassin's Umbral Step, trinity step 6a): on the first movement frame, if one of the
## user's Shades (ProjectileData.shade) is alive, the user rises at the farthest one within twice `move_distance`
## instead of walking the dash; with none it dashes as usual.
@export var blink_to_shade := false
## Hex (Zhog the Hexmaster, 2026-11-05): a hit hexes the target for `hex_frames`; while it lasts,
## `hex_ward_percent` of the damage the hexed fighter deals refills the Barrier of whoever hexed it.
@export var hex_frames := 0
@export var hex_ward_percent := 0
## A carpet: every `trail_interval` frames of the active frames, the user lays
## this action's projectile (planted: speed 0) where it stands, hitting with
## this action's damage and status, so a dash leaves a trail of fire
## behind it. Null = none.
@export var trail_action: ActionData
@export var trail_interval := 0

@export_group("Block")
## Block (kind BLOCK, a shield's Y): its AF catches a hit from any direction, 2 / 14 / 6, a Perfect Block in the first
## frames. Directions on each side of the facing a boss's guard (`guard_cut_percent`) covers: 1 = the front 3 of the 8.
@export var block_arc := 1

@export_group("Invulnerability")
## Frames of the action (0 = first SF frame) during which nothing can hit
## the character, e.g. a reversal that is invulnerable during its SF.
@export var invulnerable_from := 0
@export var invulnerable_frames := 0

## Pushes the target along the attacker's facing when the attack makes it
## flinch (never on block, or on targets whose rank ignores the poise).
## Pixels: positive pushes back, negative pulls in.
@export var push_distance := 0
## Frames the push is spread over, after the hit freeze.
@export var push_frames := 1

@export_group("Movement")
## Pixels the character travels in its facing direction during the action
## (e.g. the dodge dash, a step-in hook). Negative moves backward.
@export var move_distance := 0
## Frame of the action the movement starts on (0 = first SF frame).
@export var move_start := 0
## Frames the movement is spread over.
@export var move_frames := 1
## During its movement frames the character passes through other fighters
## instead of pushing them (e.g. a dash through the enemy).
@export var pass_through := false
## The movement stops once the action makes contact (e.g. a dash-in grab).
@export var stop_on_contact := false
## The movement stops once another fighter is inside the hitbox: a step-in
## that only closes the gap to the attack's full range (weapon attacks whose
## weapon art is shorter than their range).
@export var stop_in_range := false


## A Skill copied with its upgrades baked into its numbers
## (docs/design/skill-upgrades.md): the data file it is a copy of and the
## upgrade nodes applied. Empty for the shared data resource itself.
var baked_from := ""
## A copy made at run time with no file of its own (a card's Empower on a weapon move): the move's file, so another
## machine of a party shows the plain move (OwnerSession).
var shown_as := ""
var baked_nodes: PackedStringArray = PackedStringArray()
## The effects baked in (the upgrades added up), so the copy can be rebuilt.
var baked_fx := {}
## A zone action a capstone made on a baked Skill ("trail": its trail_action, "after": its after_zone): the Skill it
## sits on is rebuilt from `baked_from` and `baked_fx`, and this names the part of it (StateCodec).
var baked_tile := ""


## The data file this Skill comes from (a baked copy's source).
func data_path() -> String:
	return baked_from if baked_from != "" else resource_path


func has_melee_hitbox() -> bool:
	return kind == Kind.ATTACK and not no_hitbox and (projectile == null or reach > 0 or area_radius > 0)


## Skills open at a low base requirement (trinity step 6b, Proposed): the file's stat points
## divided by BASE_REQ_DIVISOR, at least BASE_REQ_MIN. The rest is the Skill tree's budget.
const BASE_REQ_DIVISOR := 4
const BASE_REQ_MIN := 3


## The base requirement for a stat the Skill's file asks `points` of (0: none). A class's
## transformation (its pinnacle Super, learned when the stats reach its level 30 build) keeps its
## whole requirement: the Ascension is the stats.
func base_requirement(points: int) -> int:
	if self_buff != null and self_buff.is_form():
		return points
	return maxi(points / BASE_REQ_DIVISOR, BASE_REQ_MIN) if points > 0 else 0


## The Skill's base stat requirements, as [stat name, points] pairs (only the
## ones above 0).
func requirements() -> Array:
	var out := []
	for pair in [["Str", requires_strength, "strength"], ["Int", requires_intelligence, "intelligence"],
			["Agi", requires_dexterity, "dexterity"], ["Spirit", requires_spirit, "spirit"]]:
		var points: int = pair[1]
		# A two-part Skill asks for the stats of its second part too (the larger when both name one), and so
		# does a trail of another kind (Thornpath Charge's thorns).
		for other in [part2, trail_action]:
			if other != null:
				points = maxi(points, int(other.get("requires_" + pair[2])))
		if points > 0:
			out.append([pair[0], base_requirement(points)])
	return out


## Whether the Skill requires any stat (the Neutral body Skills don't).
func has_requirements() -> bool:
	return not requirements().is_empty()


## A Neutral body Skill: no stat needed, and not a race or boss Skill.
func is_body_skill() -> bool:
	return not trophy and not has_requirements()


## Whether `s` has the stats this Skill requires.
func requirements_met(s: FighterStats) -> bool:
	var have := {"Str": s.strength, "Int": s.intelligence, "Agi": s.dexterity, "Spirit": s.spirit}
	for pair in requirements():
		if int(have[pair[0]]) < int(pair[1]):
			return false
	return true


func requirements_text() -> String:
	var parts := PackedStringArray()
	for pair in requirements():
		parts.append("%s %d" % pair)
	return " / ".join(parts)


func total_frames() -> int:
	return startup + active + recovery


func frame_data_text() -> String:
	return "%d / %d / %d" % [startup, active, recovery]


## The type's name as Skills show it: Neutral, Melee, Magic, Holy or Ranged.
static func skill_class_name(c: WeaponClass) -> String:
	return ["Neutral", "Melee", "Magic", "Holy", "Ranged"][c]


## The type's name as weapons show it: Melee, Magic, Holy or Ranged.
static func weapon_class_name(c: WeaponClass) -> String:
	return ["None", "Melee", "Magic", "Holy", "Ranged"][c]

## A boss's charge that ends against a wall or pillar (the sim moved it back out of it): it crashes and is
## stunned for this many frames, the one time a boss can be stunned (and only by its own mistake). 0: no crash.
## Dukar's Ram Charge.
@export var wall_crash_frames := 0
## Raise the Fallen: on its first active frame, up to this many of the user's own side that lie dead (never a boss,
## never one raised before) get up as ghosts with `raise_health_percent` of their Health. Grasha.
@export var raise_fallen := 0
@export var raise_health_percent := 50
## Sacrifice: on its first active frame the user's own raised dead (FighterState.raised, alive) fall for good, and
## each one Increases this move's damage by this percent, up to `sacrifice_max` of them. Grasha's Ghost Wail.
@export var sacrifice_raised_percent := 0
@export var sacrifice_max := 4
## Whiteout: on its first active frame every slab of ice in the room bursts (CombatSim.shatter_ice_walls): whoever
## stands within `shatter_radius` px of a slab takes `shatter_damage`. Frostgrim.
@export var shatter_walls := false
@export var shatter_damage := 0
@export var shatter_radius := 0
## A sweeping attack: over its active frames the user turns `sweep_turns` eighths of a turn, one after another,
## toward the side its nearest enemy stands on, and the hitbox turns with it. Vyrathax's Dragonfire Sweep.
@export var sweep_turns := 0

@export_group("Bouncing beam")
## A boss move whose first line (the hit box) is followed by a beam that bounces: it bends toward the next living
## `beam_unit` helper (a crystal) up to this many times, then toward the nearest enemy, and hurts every enemy within
## `beam_width_px` of its lines once (BossRules._beam). 0: no beam. Nyssara's Frost Beam.
@export var beam_bounces := 0
@export var beam_unit: StringName
@export var beam_width_px := 40
@export var beam_damage := 0

@export_group("Druid capstones")
## Echo (docs/content/skill-tree-capstones-spec.md, "Druid"): for `echo_seconds` after the Skill starts, every Combo or
## Unique hit of the user on an enemy also deals an echo: `echo_percent` of the Skill's own hit damage (of its second
## part, or its trail's thorns when it has none of its own), and `echo_hit_percent` of the hit's own damage. Only on a
## target under the status `echo_need` when set, and at most `echo_hits` times (0: no limit). Wolves that bite along,
## hornets that sting, roots that burst.
@export var echo_seconds := 0
@export var echo_percent := 0
@export var echo_hit_percent := 0
@export var echo_need: StringName = &""
@export var echo_hits := 0
## Spread: a hit that puts this Skill's status on a target not already under it puts it on every other enemy within
## `spread_radius` px of the target too, for `spread_percent` of its time.
@export var spread_radius := 0
@export var spread_percent := 100
## The hit does this percent more to a target held by Rooted.
@export var held_bonus_percent := 0
## For this many seconds after the Skill starts, the user's next Skill with a cast bar skips it (SimConfig.cast_snap_startup frames remain).
@export var snap_next_seconds := 0
## The user's familiars (a Skill's projectile that hunts on its own) hit this percent harder for this many seconds after the Skill starts.
@export var familiar_boost_percent := 0
@export var familiar_boost_seconds := 0
## A trail's tiles hit this percent harder for every enemy the Skill's own hit has trampled so far.
@export var trail_grow_percent := 0
## Each blow of a barrage (rehit_interval) comes this many frames sooner than the one before (never under 2 frames apart).
@export var rehit_ramp := 0
## The buff goes to allies within buff_radius as this copy instead of the user's own.
@export var buff_ally: BuffData
## Venom: a hit that lands leaves a poison on top of its status (it never replaces it): `venom_percent` of the hit's
## damage, spread over `venom_seconds` in beats of SimConfig.venom_beat_ticks. 0: none.
@export var venom_seconds := 0
@export var venom_percent := 0
## The Druid's Supers: a Skill's hit grows this percent harder for every hit of its own the user has landed so far
## in this action (Lead Bull); an echo that also hits every other enemy within `echo_splash` px of the target for half
## its damage (Yggdrasil); a status the user puts on itself when the Skill starts (Ironwood's root).
@export var trample_damage_percent := 0
## Migration (Stampede): the herd's first run remembers where it set off (`FighterState.path_origin`, the Ranger's field for where a movement began), and each run
## that follows sets off from there again, not from where the user stands after the charge.
@export var rerun_mark := false
@export var rerun_replay := false
@export var echo_splash := 0
@export var self_status: BuffData

@export_group("Crusader capstones")
## Docs: skill-tree-capstones-spec.md, "Crusader". Rules in scripts/sim/crusader_rules.gd.
## A melee hit connects with at most this many enemies, the nearest first (0: all in the hitbox).
@export var max_targets := 0
## Every hit of the Skill (or of its trail tile) mends the user by this many Health points (Spirit grows it).
@export var hit_heal := 0
## Every hit of the Skill mends the ally nearest to the user by this many Health points.
@export var blow_heal := 0
## For `blow_more_seconds` after the Skill starts, the user's next Combo or Unique hit does this percent more (once).
@export var blow_more_percent := 0
@export var blow_more_seconds := 0
## For `kindle_seconds` after the Skill starts, a Combo or Unique hit on a Burning enemy sets every enemy within
## `kindle_px` of it Burning too.
@export var kindle_px := 0
@export var kindle_seconds := 0
## Every enemy the Skill hits heals the allies of its heal ring this percent of the Skill's heal again.
@export var heal_per_hit := 0
## The movement goes out for its first half and comes back along the same line for its second.
@export var charge_back := false
## The movement lands on the nearest ally within SimConfig.leap_ally_px (or goes its usual way with none near).
@export var leap_ally := false
## Reckoning: the damage the user takes while this Skill's stance lasts comes back, this percent of it, as extra
## damage on the blow that answers it (the Skill's next_action).
@export var reckon_percent := 0
## Pyre: an enemy that dies inside the Skill's zone bursts (pyre_percent of the zone's damage over SimConfig.pyre_radius_px)
## and mends the allies near by `pyre_heal` Health points.
@export var pyre_percent := 0
@export var pyre_heal := 0
## Ball and Chain: whoever the Skill hits is chained to the user for this many seconds and cannot go farther than
## SimConfig.tether_leash_px from it (a boss is never pulled).
@export var tether_seconds := 0
## Hundred Blows: when the Skill's active frames end, it begins them again while the user pays this much Mana a turn.
@export var loop_mana := 0
## The Skill's after_zone is planted where its movement ends, not where it starts.
@export var after_zone_at_end := false
## A ring of rubble this wide (px) closes round the Skill's zone (or the user when it has none) for ring_zone_seconds.
@export var ring_zone_px := 0
@export var ring_zone_seconds := 0
## For this many seconds after the Skill starts, the user rises once at half Health from a blow that would kill.
@export var martyr_seconds := 0
## The chain's yank: whoever the Skill hits is pulled this many px toward the user, hit or stun (a boss is never moved).
@export var yank_px := 0
@export_group("Gladiator capstones")
## A hit that lands puts a non-boss target in the air for this many frames: it is held like a stun (never a boss).
@export var lift_frames := 0
## Hit and Run: when its movement ends the user hops back this many px.
@export var hop_px := 0
## Opening Act: for this many seconds the user's next Skill that throws something flies at three enemies, each at
## `opening_percent` of the damage.
@export var opening_seconds := 0
@export var opening_percent := 70
## Press again (Follow the Axe, Leap to the Pin, the Rain of Spears' pulled spear): for `recast_seconds` after the Skill
## hits (or after it starts, with `recast_on_start`) its button plays `recast` instead, once. A `leap_to` recast carries
## the user to the enemy the Skill hit before its own hit lands.
@export var recast: ActionData
@export var recast_seconds := 0
@export var recast_on_start := false
@export var leap_to := false
## Juggle: each hit on an enemy this Skill lifted keeps it up this many frames longer (SimConfig.glad_juggle_cap_frames
## in all).
@export var juggle_frames := 0
## Volley: after the hit this many more bites land on the target, each `volley_percent` of the Skill's whole hit.
@export var volley_count := 0
@export var volley_percent := 0
## Drag: every hit pulls the target this many px toward the user (never a boss).
@export var drag_px := 0
## Duel: the enemy this Skill's hit challenged deals this percent less to everyone but the user, for this many seconds.
@export var soften_percent := 0
@export var soften_seconds := 0
## Crowd Favorite: the Mark this Skill puts on a target is put on every enemy within this many px of it too.
@export var mark_spread_px := 0
## Thumbs Down: if the enemy this Skill hit dies within this many seconds the Skill is ready again and its Mana is back.
@export var thumbs_seconds := 0
## Arena Floor: a zone of this Skill makes its owner hit this percent harder while standing inside it.
@export var floor_percent := 0
## Encore: each hit adds one more turn (this many frames) to the Skill, at most `encore_max` times.
@export var encore_frames := 0
@export var encore_max := 0
## Blades along the way: during its movement the Skill throws `along_count` blades, evenly along the path, each
## hitting everyone within `along_radius` px of the user for `along_percent` of its damage.
@export var along_count := 0
@export var along_percent := 0
@export var along_radius := 0
## Mercy: each enemy this Skill fells makes it go on this many px (the dash and its hitbox last that much longer).
@export var mercy_px := 0
## Spinning Titan: an enemy this Skill fells throws off its weapon as a blade: everyone within `felled_radius` px of it
## takes `felled_percent` of the Skill's damage.
@export var felled_percent := 0
@export var felled_radius := 0
## Arena Quake: when the Skill starts the sand rises as a wall `arena_px` px wide round the user for `arena_seconds`
## (bodies cannot cross it). Inside it: `sand_percent` (enemies are Slowed and Marked for that percent more damage),
## `games_percent` (each enemy that dies inside gives the party that percent of a Super bar), `pit_percent` (the
## strongest enemy stays, the others are thrown out, and the user and it hit that percent harder to each other).
@export var arena_px := 0
@export var arena_seconds := 0
@export var sand_percent := 0
@export var games_percent := 0
@export var pit_percent := 0
## One Great Spear: once the Skill's startup is over one hit of `giant_percent` of its damage lands on the biggest enemy
## within SimConfig.glad_giant_range_px.
@export var giant_percent := 0
## Spear Dance: the user leaps from enemy to enemy `dance_count` times (one every SimConfig.glad_dance_gap frames from
## the end of the startup), a blow of `dance_percent` of the Skill's damage at each.
@export var dance_count := 0
@export var dance_percent := 0
## Forest of Spears: a ring of rubble `pen_px` px wide for `pen_seconds` round where the Skill's projectile lands.
@export var pen_px := 0
@export var pen_seconds := 0
## Ave Imperator: whoever is under half Health takes this percent more from the Skill, and with `fell` (the last blow
## of the show) a non-boss under half Health is felled outright and the show goes on to the next enemy near it.
@export var verdict_percent := 0
@export var fell := false
@export_group("Scholar capstones")
## A two-part Skill's second part (ActionData.part2) that heals (the Scholar's Illuminated Bolt and Owl of Mercy): its
## damage number is not dealt but healed, by whoever `sch_mend_who` names: 0 the ally nearest to the enemy the hit
## landed on (another fighter in range, else the user), 1 the user, 2 the most wounded ally within SimConfig.sch_mend_range_px of the user, 3 every
## ally within that range of the user, 4 every ally within SimConfig.sch_mend_radius_px of the enemy hit.
@export var sch_mends := false
@export var sch_mend_who := 0
## A hit of this action also mends the ally nearest the enemy it hit (the user too) for this percent of the damage it dealt.
@export var sch_mend_hit_percent := 0
## Every this many ticks a projectile of this action (a familiar) lays `trail_action` (a zone tile) where it is. 0: none.
@export var sch_trail_every := 0
## A planted zone of this action: an enemy that falls inside it rises as a spirit (the tile in `line_tile`).
@export var sch_rise := false
## Verses (a hymn): after the first, this many more, one every `sch_verse_ticks`, each `sch_verse_grow` px wider than
## the last, hitting and mending for `sch_verse_percent`; `sch_canon_percent`: each of the user's familiars sings it too,
## from where it is, at that percent.
@export var sch_verses := 0
@export var sch_verse_ticks := 40
@export var sch_verse_grow := 0
@export var sch_verse_percent := 100
@export var sch_canon_percent := 0
## The hit does this percent more to a target under SimConfig.sch_weak_health_percent of its Health.
@export var sch_weak_percent := 0
## The book (Apocrypha): the next `sch_book` Specials the user casts within `sch_book_seconds` are cast a second time as
## a hymn (the other school: Magic and Holy swap, Intelligence and Spirit with them); `sch_book_burn_percent`: every heal
## of the user's Skills in that time also burns (heal burn); `sch_unwritten`: when it opens, allies near the user are
## healed for what they took in the last five seconds.
@export var sch_book := 0
@export var sch_book_seconds := 30
@export var sch_book_burn_percent := 0
@export var sch_unwritten := false
## A channel (channel_heal) of a projectile Skill fires its projectile again at every pulse (Vigil Light).
@export var sch_refire := false
@export_group("Assassin capstones")
## Assassin Skill trees (docs/content/skill-tree-capstones-spec.md, "Assassin"); all rules in `AssassinRules`.
## Where the Skill's `companion` tile (a Shade, a zone) is made: 0 as the projectile is fired (or, with
## `companion_at_end`, where the movement ends), 1 where the user stands on the Skill's first active frame, 2 where
## a projectile of the Skill ends its time.
@export var asn_where := 0
## Every Shade of the user (the nearest `asn_cut_count` of them, 0: all) repeats the Skill's hit once on its first
## active frame: a hit of this percent of its damage on everyone within `asn_cut_radius` px of the Shade.
@export var asn_cut_percent := 0
@export var asn_cut_radius := 0
@export var asn_cut_count := 0
## A hit of this Skill is struck once more by a Shade of the user (when one stands) for this percent of its damage.
@export var asn_blade_percent := 0
## The hit does this percent more to a target already under a status (poisoned, slowed, held ...).
@export var asn_prey_percent := 0
## The hit does this percent more when a familiar or a Shade of the user stands within SimConfig.asn_beast_radius_px of the target.
@export var asn_beast_percent := 0
## The hit does up to this percent more the less Health the user has (1% of it for each 1% missing, at 100).
@export var asn_blood_percent := 0
## The hit does this percent more for every enemy on the field that is under a status.
@export var asn_finale_percent := 0
## A contract: a target this Skill hits carries it for this many seconds; if it dies in that time the Skill is paid
## back (a Special's Mana and cooldown, a Super's bars). `asn_contract_pass` times the contract goes on to the
## nearest enemy when its bearer dies (each time paying back half as much).
@export var asn_contract_seconds := 0
@export var asn_contract_pass := 0
## Every hit of this Skill gives the user this percent of the damage it deals as Mana.
@export var asn_steal_percent := 0
## For this many seconds after the Skill every Special the user starts is also cut by each of its Shades for this percent.
@export var asn_copy_seconds := 0
@export var asn_copy_percent := 0
## The blink of the Skill (blink_to_shade) trades places with its Shade: the Shade stands where the user began.
@export var asn_swap := false

@export_group("Monk capstones")
## Monk Skill trees (docs/content/skill-tree-capstones-spec.md, "Monk"), all set by SkillUpgrades._apply_monk_fx on the
## baked copy (or in a Skill's file). The after_zone light lies this many px ahead of the user (0: where he stands).
@export var mnk_ahead_px := 0
## A window the Skill opens on its user: `mnk_window_mode` 1 Offering (his cuts on a Burning enemy mend him), 2 Smoke
## (every cut he lands mends the allies near him), 3 Toll (each enemy he Marks rings the Skill's ring again);
## `mnk_window_amount` is the Health (modes 1 and 2), for `mnk_window_seconds`.
@export var mnk_window_mode := 0
@export var mnk_window_seconds := 0
@export var mnk_window_amount := 0
## A hit on a Marked enemy lands a second time at once (Judging Bolt).
@export var mnk_twice_marked := false
## The nearest ally within SimConfig.mnk_tether_px is pulled to the user and mended (Tether an Ally).
@export var mnk_ally_pull := false
## After the movement, the user flashes on to this many more enemies that bear the Mark of Life, hitting each (Turning Wheel).
@export var mnk_wheel := 0
## A Super's projectile (zone or crescent) pulls every enemy it touches this many px a tick toward its middle (Tide), or
## toward the nearest enemy that bears the Mark of Life when `mnk_tide_mark` (Tidal Lock). A boss is never moved.
@export var mnk_tide_px := 0
@export var mnk_tide_mark := false
## Temple of Dawn's bell: any attack of the user while the zone stands rings a wave that knocks enemies in it this many px.
@export var mnk_bell_px := 0
## The user appears where the Skill's zone lands (Thunder Step).
@export var mnk_step := false
## Every hit of the Skill on a Marked enemy mends the whole party this much (Rain of Mercy).
@export var mnk_rain := 0
## An enemy that dies inside the Skill's zone puts the Mark of Life (this percent) on the enemies near it (Gate of Life).
@export var mnk_gate := 0
## Samsara's capstones (the wheel's window, mode 5): an ally who falls inside rises once (Rebirth), the damage an enemy
## deals inside comes back on it for this percent (Karma), the wheel bursts at the end and mends the party (Nirvana).
@export var mnk_rebirth := false
@export var mnk_karma := 0
@export var mnk_nirvana := false

## The Cleric's Super trees (Proposed, docs/content/skill-tree-capstones-spec.md, "Cleric Supers").
## Hover: a held Skill (hold_ticks) flies the user with the held direction at SimConfig.clr_hover_px a tick, mending
## allies within SimConfig.clr_hover_mend_px every SimConfig.clr_hover_every ticks for `clr_hover_heal`, and laying
## `trail_action` (feathers) at the same pace.
@export var clr_hover_heal := 0
@export var clr_hover := false
## Fallen allies (tombstones) within this many px of the user rise at this percent of their Health when the Skill's
## active frames begin (0: none).
@export var clr_rise_percent := 0
@export var clr_rise_px := 0
## Carry: when the active frames begin the most wounded ally in range is set down beside the user, mended for this
## percent of the Skill's heal and given `clr_carry_buff`.
@export var clr_carry_percent := 0
@export var clr_carry_buff: BuffData
## Guardian Angel: `clr_angel_buff` goes on the most wounded ally in range (the user when alone).
@export var clr_angel_buff: BuffData
## Verdict: the hit does up to this percent more, in proportion to the Health the user's side has lost.
@export var clr_verdict_percent := 0
## Cathedral: the zone destroys the shots of enemies that enter it.
@export var clr_shot_wall := false
## Second Life: for this many seconds the first ally who would fall stays at SimConfig.clr_life_health_percent.
@export var clr_life_seconds := 0
## Martyr's Gift: the user drops to 1 Health, every ally is healed to the brim and gains SimConfig.clr_gift_super_milli.
@export var clr_gift := false

@export_group("Signature Uniques")
## A weapon family's signature Unique rule (docs/design/weapon-customization.md, "Signature Uniques", 2026-12-09,
## Proposed). Every number is data; the rules are in SignatureRules, the same for every fighter that holds the weapon.
## A held Unique (the Y button) stays on its active frames while Y is held: it takes `sig_hold_stamina` Stamina a second,
## its melee hitbox hits again every `sig_hold_beat` ticks, it holds at least `sig_hold_min` ticks (a tap, auto combat
## and the enemy AI hold that long) and at most `sig_hold_max`. It ends on release, on empty Stamina or at the cap.
@export var sig_hold_stamina := 0
@export var sig_hold_beat := 0
@export var sig_hold_min := 0
@export var sig_hold_max := 0
## Verses (Recitation): the Unique waits on the last tick of its startup while Y is held; the first verse is paid by
## `stamina_cost`, every `sig_verse_ticks` held adds one (up to `sig_verse_max`, each `sig_verse_stamina`), and the ray
## deals `sig_verse_percent` more per verse. A tap, auto combat and the AI hold `sig_hold_min` ticks.
@export var sig_verse_ticks := 0
@export var sig_verse_max := 0
@export var sig_verse_stamina := 0
@export var sig_verse_percent := 0
## Stuck knives: each hit leaves a knife in the target (up to `sig_knife_max`, for `sig_knife_seconds` after the last),
## and every knife already stuck adds `sig_knife_percent` to this hit.
@export var sig_knife_max := 0
@export var sig_knife_seconds := 0
@export var sig_knife_percent := 0
## Scourge: `sig_scourge_percent` of the damage dealt heals the most hurt ally within `sig_scourge_range` px (the user
## when nobody is hurt more).
@export var sig_scourge_percent := 0
@export var sig_scourge_range := 0
## A back hit: percent more damage when the target faces away from the attacker (by facing, not by timing).
@export var sig_back_percent := 0
## The last enemy a charge hit gets this status when the movement ends (never a boss: bosses cannot be rooted).
@export var sig_root_last: BuffData
## Blink: on start the user appears behind the nearest enemy within this many px (edge to edge) and cuts.
@export var sig_blink_range := 0

@export_group("Signature Uniques, the second and third (2026-12-09)")
## The two alternative Uniques of each family (docs/design/weapon-customization.md, "Signature Uniques"): one rule each.
## Arcane Lance: the hit does `sig_dist_near` percent of its damage point blank and `sig_dist_far` percent at `sig_dist_range` px
## (edge to edge) or more, in a straight line between.
@export var sig_dist_near := 0
@export var sig_dist_far := 0
@export var sig_dist_range := 0
## Judgment Bolt: up to this percent more damage as the target's Health drops (all of it at 0).
@export var sig_low_percent := 0
## Hex Bolt: a hit gives the user this much Mana back.
@export var sig_mana_back := 0
## Shadow Lunge: a hit that kills gives the whole Stamina cost back.
@export var sig_kill_refund := false
## Knife Dance: each enemy hit gives `sig_hit_refund` Stamina back, at most `sig_hit_refund_max` times a use.
@export var sig_hit_refund := 0
@export var sig_hit_refund_max := 0
## Sunwheel: each enemy hit heals the user this percent of max Health, at most `sig_heal_max` times a use.
@export var sig_heal_percent := 0
@export var sig_heal_max := 0
## Titan Sweep: every enemy in the circle takes `sig_crowd_percent` more damage per other enemy in it, at most
## `sig_crowd_max` percent more.
@export var sig_crowd_percent := 0
@export var sig_crowd_max := 0
## Codex Pull: a hit that stops a cast gives the whole Stamina cost back.
@export var sig_interrupt_refund := false
## Kick Away: the user hops back (away from the target) this many px when the hit lands.
@export var sig_hop_px := 0
## Radiant Rush: every enemy the action hits is taunted for this many ticks (the existing taunt rule).
@export var sig_taunt_ticks := 0
## Reaper's Hook: an enemy this hit marks drops a Health orb if it dies within this many ticks.
@export var sig_reap_ticks := 0
## Judgment Crack: the Unique paid in Health (`health_cost_percent`) cannot be started at or below that Health.
@export var sig_health_gate := false

@export_group("Signature Uniques, the last fifteen (2026-12-09, Bundle S3b)")
## Ground Breaker: held Y winds the swing up (`sig_hold_max` ticks at most, `sig_hold_min` for auto and the AI); the quake's
## area grows by `sig_charge_radius` px and its damage by `sig_charge_percent` percent at the full hold, in a straight line.
@export var sig_charge := false
@export var sig_charge_radius := 0
@export var sig_charge_percent := 0
## Shadow Step: the thrown knife's target and the user swap places when it hits (never a boss).
@export var sig_swap := false
## Consecrate: on the first active frame the nearest ally within `sig_ward_range` px (the user if none) is warded: the next
## hit on them within `sig_ward_ticks` deals nothing.
@export var sig_ward_ticks := 0
@export var sig_ward_range := 0
## Lash Pull: on the first active frame the most hurt ally within `sig_pull_range` px in front is pulled to the user's side;
## with no hurt ally the nearest enemy there is pulled instead (never a boss).
@export var sig_pull_range := 0
## Halberd Hook: the first enemy the hit lands on is thrown `sig_hook_px` behind the user; when it lands it and every enemy
## within `sig_hook_radius` px take `sig_hook_percent` percent of this action's damage (never a boss).
@export var sig_hook_px := 0
@export var sig_hook_percent := 0
@export var sig_hook_radius := 0
## Thorn Burst: for `sig_thorn_ticks` ticks every enemy that hits the user takes `sig_thorn_percent` percent of this action's
## damage back.
@export var sig_thorn_ticks := 0
@export var sig_thorn_percent := 0
## Javelin: where the projectile ends it stays as this marker (an action whose projectile has `marker`) until it runs out; the
## Unique pressed again then plays `sig_follow` (an action with `sig_leap`, which carries the user to the marker for free).
@export var sig_marker: ActionData
@export var sig_follow: ActionData
@export var sig_leap := false
## Frost Nova: the enemies this hit Chills take `sig_shatter_percent` percent more from the user's next Combo hit, which also
## ends the Chill.
@export var sig_shatter_percent := 0
## Gloam Dash: every enemy the action hits is cut again `sig_cut_ticks` ticks later for `sig_cut_percent` percent of this
## action's damage.
@export var sig_cut_ticks := 0
@export var sig_cut_percent := 0
## Verse of Binding: the target and the nearest other enemy within `sig_bind_range` px of it are bound for `sig_bind_ticks`
## ticks: `sig_bind_percent` percent of the damage a hit does to one also hurts the other (never looping back).
@export var sig_bind_ticks := 0
@export var sig_bind_range := 0
@export var sig_bind_percent := 0
## Holy Word: on the first active frame every ally within `area_radius` px (the user too) loses its Slowed, Rooted and Burning
## and is healed this percent of max Health for each effect removed.
@export var sig_cleanse_percent := 0
## Sun Palm: the enemy knocked back (`shoves`) that meets a wall or another enemy takes this percent of this action's damage
## more, and so does the enemy it meets.
@export var sig_crash_percent := 0
## Dawn Step: the Unique pressed again within `sig_chain_ticks` ticks of the last step cancels what is left of it and steps again,
## up to `sig_chain_max` steps in a row.
@export var sig_chain_max := 0
@export var sig_chain_ticks := 0

@export_group("Shield Uniques")
## The twelve Uniques of the shield families (Bundle S4, 2026-12-09, numbers Proposed; ShieldRules).
## Earthshaker: the quake's poise damage is this percent of the usual (300 = three times).
@export var sig_poise_percent := 0
## Skull Splitter: +`sig_block_percent` percent damage for each hit the user's shield blocked in the last `sig_block_ticks`
## ticks, at most `sig_block_max` of them.
@export var sig_block_percent := 0
@export var sig_block_max := 0
@export var sig_block_ticks := 0
## Hammer Rush: while the action's startup and active frames last, a hit from the front is blocked and costs no Stamina.
@export var sig_guard_charge := false
## Arena Cleave: every enemy hit deals `sig_weak_percent` percent less damage to everyone but the user for `sig_weak_ticks`.
@export var sig_weak_ticks := 0
@export var sig_weak_percent := 0
## Gut Hook: the enemy hit has its poise bar filled `sig_poise_fill` percent as fast (200 = twice) for `sig_poise_fill_ticks`.
@export var sig_poise_fill := 0
@export var sig_poise_fill_ticks := 0
## Arena Charge: spends all the Stamina left when it starts (it needs its `stamina_cost` in the bar); the damage grows by
## `sig_spend_damage` percent and the knockback by `sig_spend_push` px for each point spent.
@export var sig_spend_damage := 0
@export var sig_spend_push := 0
## Censer Smite: a hit blesses the user's shield: the next `sig_bless_hits` blocked hits within `sig_bless_ticks` cost no Stamina.
@export var sig_bless_hits := 0
@export var sig_bless_ticks := 0
## Chain Hook: on the first active frame the user is chained to the nearest ally within `sig_link_range` px for
## `sig_link_ticks`: `sig_link_percent` percent of the damage that ally takes goes to the user instead.
@export var sig_link_ticks := 0
@export var sig_link_range := 0
@export var sig_link_percent := 0
## Briar Lash: the enemy hit takes `sig_briar_percent` percent of this action's damage (set when it is hit) every time it
## starts an attack, for `sig_briar_ticks`.
@export var sig_briar_ticks := 0
@export var sig_briar_percent := 0
## Root Rush: each enemy hit gives the user a Barrier of `sig_barrier_percent` percent of max Health, at most `sig_barrier_max` times.
@export var sig_barrier_percent := 0
@export var sig_barrier_max := 0
