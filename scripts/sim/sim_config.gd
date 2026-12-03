class_name SimConfig
extends Resource
## Global combat tunables.

## What levels and stats do. Empty = the StatRules defaults.
@export var stat_rules: StatRules

## How many frames early a button can be pressed and still come out on the
## first frame it's allowed (SF6 style: 4 early = a 5-frame window).
@export var input_buffer_frames_early := 4
## The dodge gets a longer buffer, like dashes and wakeup reversals in SF6.
@export var dodge_buffer_frames_early := 7
## Dash attacks: the medium attack can be pressed in this many last frames of
## the dodge. It cancels the rest of the dodge and skips its own SF.
@export var dash_attack_window_frames := 10
## The parry counter: for this many frames after a parry (after the hit
## freeze), the medium attack cancels the parry's blockstun. Like the guard
## counter, it is invulnerable through its SF.
@export var parry_counter_frames := 12
## Parry rewards (docs: offhand-parry proposal, decided 2026-10-30). A parry
## whose first `perfect_parry_frames` active frames catch the hit is Perfect.
## Every parry in the game is the same, so this is the only Perfect window.
@export var perfect_parry_frames := 5
## The parried attacker's poise bar takes the blocked hit's poise damage times
## this percent. A full bar stuns it; a Perfect parry stuns it whatever its bar
## (not bosses). Both go through the one stun function, so its immunity applies.
@export var parry_poise_percent := 100
@export var perfect_parry_poise_percent := 250
## The riposte: the first hit within this many frames after a parry deals this
## percent more damage (Riposte attributes add to it).
@export var parry_riposte_frames := 90
@export var parry_riposte_percent := 40
@export var perfect_parry_riposte_percent := 60
## A parry freezes both fighters for at least this many frames (the hit
## freeze), a Perfect one longer, so it lands with weight.
@export var parry_hitstop_frames := 8
@export var perfect_parry_hitstop_frames := 14
## A parry fills the Super gauge as if it had dealt this percent of the
## parried hit's damage (at the rate damage dealt fills them).
@export var parry_gauge_percent := 50
@export var perfect_parry_gauge_percent := 100
## A parried projectile flies back at its shooter for this percent of its
## damage (Perfect: the second number). Bombs and beams are not deflected.
@export var deflect_percent := 100
@export var perfect_deflect_percent := 150
## Each Perfect parry in a row adds a stack (at most `parry_streak_max`) that
## makes the riposte hit this percent harder per stack. A hit taken, or this
## many frames without another Perfect parry, ends the streak.
@export var parry_streak_max := 10
@export var parry_streak_riposte_percent := 10
@export var parry_streak_frames := 240
## An action cancelled out of a parry is immune through its SF and at most this
## many of its AF.
@export var parry_cancel_immune_active_cap := 20
## Once a root wears off, the fighter can't be rooted again for this many
## frames (so roots can't chain forever in PvP).
@export var root_immunity_frames := 90
## No flinch (online combat, step 2, 2026-12-02): a hit deals damage and poise
## damage and never interrupts by itself. The one stop from hits is the poise
## bar filling: the fighter is Stunned for these frames, the bar empties, and
## after the stun it can't be stunned again for the immunity frames (the bar
## does not fill while immune). By rank (Normal, Champion, Elite, Boss; a
## Normal's short stun is the Grunts' stagger, with no immunity; a boss is never
## stunned) and for players. 0 frames switches stuns off.
@export var rank_stun_frames: Array[int] = [30, 120, 150, 0]
@export var rank_stun_immunity_frames: Array[int] = [0, 240, 360, 0]
@export var player_stun_frames := 90
@export var player_stun_immunity_frames := 360
## Hitstop (the freeze of both fighters on a hit, a parry or a block) leaves the
## sim: false means no hit freezes anyone. The hit event still carries the
## frames and the view holds the drawn pose for them.
@export var sim_hitstop := false
## A Skill (Special or Super) pressed during any action waits this many frames
## and starts when the action ends.
@export var skill_queue_frames := 24
## Casting (online combat, step 3): a caster in the SF of a CAST walks at this percent of its speed; an
## Interrupt (or a Stun) on a cast locks the Skill for this many frames.
@export var cast_walk_percent := 50
@export var interrupt_lock_frames := 180
## A CAST Skill's damage and healing grow by this percent for each second of its cast time (0 switches it off).
@export var cast_power_percent_per_second := 25
## Enemy attacks you can read (step 4): a fighter whose unit `telegraphs` winds up its heavy, its Unique and its
## Skills for at least this many frames (0.6 s), the view painting where they land. Light and medium swings stay.
@export var telegraph_min_frames := 36
## Attributes: how long the Momentum speed lasts after a hit and the Riposte damage
## after a parry, and the Health percent under which Executioner works.
@export var momentum_ticks := 120
@export var riposte_ticks := 180
@export var finisher_health_percent := 30
## Status effects last this much less per rank above Normal, in percent
## (Champion 30% shorter, Elite 60%, Boss 90%).
@export var status_rank_cut_percent := 30
## The weapon of any fighter with no weapon equipped.
@export var default_weapon: WeaponData
## The Combo's cone (combat rework stage 2): a melee Combo or Unique also
## hits everything inside a cone in front of the attacker, on top of its box.
## The cone's half angle as a tangent in percent (100 = 45 degrees, 58 = 30, 40 = 22).
## An action's own `cone_percent` wins over this.
@export var normal_cone_percent := 40
## Aim assist: a Unique or Skill that travels or fires steers toward the
## opponent closest to the direction it faces, when one is within this many
## pixels (body edge) and inside the cone below. Cosine of the cone's half
## angle, times 1000 (800 = 37 degrees).
@export var aim_assist_range := 420
## Familiars (ProjectileData.familiar) one fighter keeps alive at once; a new
## one sends the oldest away (docs/design/class-identity.md).
@export var familiars_per_player := 2
## A familiar's hit adds only this percent of the poise damage its level says:
## familiars are damage sources, not crowd control (Ricardo 2026-10-31).
@export var familiar_poise_percent := 10
@export var aim_assist_cone_cos := 800
## A Combo pressed again this many frames into the recovery of a hit that
## connected still continues the chain.
@export var chain_window_frames := 8
## Poise (combat rework stage 3): every fighter has a poise bar. A hit adds
## poise damage by the attack's poise level (ActionData.Poise: Light, Medium,
## Heavy, Super, Ultimate), plus the attacker's Strength; the fighter flinches
## when the bar is full, and the bar then empties.
@export var poise_damage: Array[int] = [40, 70, 100, 150, 300]
## The bar of a player (static: nothing raises it, so Combos and Uniques
## stagger each other in PvP) and of a soldier without its own (UnitData.poise_max),
## by rank: Normal, Champion, Elite, Boss.
@export var player_poise_max := 300
@export var rank_poise_max: Array[int] = [70, 200, 400, 300]
## A poise buff tier adds this much to the bar.
@export var poise_buff_step := 40
## Co-op scaling (FighterStats.party_scale): a monster made for a party has this
## many percent more poise bar for each player past the first (the count caps at
## StatRules.coop_max_players). Players never get it, so PvP keeps its bar.
@export var coop_poise_percent_per_player := 25
## The bar waits this many frames after a hit, then drains this much a second.
@export var poise_drain_delay_frames := 60
@export var poise_drain_per_second := 60
## Damage taken is multiplied by scale / (scale + total defense): with a
## scale of 50, 10 defense takes about 17% off every hit and 30 about 38%.
@export var defense_scale := 50
## Ticks a Combo or Unique hit takes off every running Special cooldown (6 = 0.1 s). Special damage takes none.
@export var cooldown_shave_ticks_per_hit := 6
## The Super gauge (SG): bars of this many points each. Supers cost 1 to 3
## bars. Damage from weapon attacks and Specials fills it, in
## thousandths of a gauge point per point of damage: the attacker gains
## super_gain_milli_per_damage per point dealt, the target
## super_taken_milli_per_damage per point taken (half: dealing fills twice as
## fast). Set from the average duel round of the level 30 presets without
## Supers (tools/balance_sim.gd gauge=0, 2026-10-18: 775 dealt
## and 775 taken per fighter): 775 × 0.3 + 775 × 0.15 ≈ 349 points, about
## 3.5 bars a round at 0 Spirit.
@export var super_bars := 3
@export var super_bar_size := 100
@export var super_gain_milli_per_damage := 300
@export var super_taken_milli_per_damage := 150
## Threat (docs/design/roles-and-stats.md): a monster goes for whoever earned the most. Each hit adds its damage
## times its poise damage (Ricardo, 2026-11-27), over `threat_poise_unit` poise points (a heavy hit: its damage), a heal on an ally
## `threat_per_heal` (to every monster already fighting); a fighter with a shield in hand makes
## `shield_threat_percent`. It decays `threat_decay_percent_per_second`. A new target must beat the current
## one by `threat_switch_percent` (percent of it). A taunt sets the taunter to the top plus `taunt_top_percent`.
@export var threat_poise_unit := 100
@export var threat_per_heal := 50
@export var shield_threat_percent := 200
@export var threat_decay_percent_per_second := 10
@export var threat_switch_percent := 110
@export var taunt_top_percent := 10
## Arena size in pixels, centered on the origin.
@export var arena_half_width := 560
@export var arena_half_height := 400
## Solid rectangles inside the arena, in pixels like the arena: fighters
## can't walk, dash or be knocked through them (e.g. the castle courtyard's
## walls and fences). Projectiles fly over them.
@export var walls: Array[Rect2i] = []
## Walking speed, an Increase in percent over the fighter's own (0 = none).
## The courtyard sets it (+25%, 2026-10-29); `walk_speed_exempt` lists the
## ground (pixels) where it does not apply, like the training pen.
@export var walk_speed_increase_percent := 0
@export var walk_speed_exempt: Array[Rect2i] = []
## Co-op dungeons (docs/design/dungeons.md): a fallen player whose
## FighterStats.tombstone is set lies as a tombstone that a teammate's hits
## break (one hit counts once per attack), bringing the player back with
## `revive_health_percent` of their Health and `revive_grace_ticks` of
## invulnerability. Proposed numbers.
@export var tombstone_hits := 5
@export var revive_health_percent := 30
@export var revive_grace_ticks := 120
## Potions and gold on the floor (docs/design/loot-drops.md). Empty = nothing drops.
@export var loot: LootConfig

@export_group("Survivor mode (docs/design/survivors.md)")
## Auto combat (Combat options, AutoFlags): a fighter whose input names kinds
## of attack to automate fires them by themselves at the nearest opponent in
## range (AutoCombat).
## Opponents farther than this (pixels, edge to edge) are never aimed at.
@export var auto_combat_range := 460
## Self buffs and heals with no reach go off when an opponent is this close.
@export var auto_support_range := 160
## A heal goes off only below this percent of max Health.
@export var auto_heal_below_percent := 70
## Cast on release: a Skill button let go within this many ticks is a tap (the Skill goes where the stick pointed
## at the release); held longer, it was aimed (the cast indicator shows from here). Proposed.
@export var cast_tap_ticks := 8
## A single-target heal aimed with a direction reaches the ally nearest that direction within this many pixels
## (an ActionData's own `heal_range` first), and only one inside the cone of this cosine (x 1000, 500 is 60 degrees).
@export var heal_aim_range_px := 260
@export var heal_aim_min_permille := 500
## Walking speed, in percent, while an automatic attack plays (one that
## doesn't move the fighter itself).
@export var auto_walk_percent := 70
## Ticks before the Unique goes off again on auto combat.
@export var auto_unique_cooldown_ticks := 90
