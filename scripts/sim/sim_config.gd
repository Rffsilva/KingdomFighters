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
## Block (decided 2026-12-03, no Perfect tier): a hit caught in the Block window
## deals no damage, adds poise damage to the attacker (the ordinary poise rule
## stuns a full bar) and fills the Super gauge. Nothing else.
@export var block_poise_percent := 100
## A Block freezes both fighters for this many frames, so it lands with weight.
@export var block_hitstop_frames := 8
## The blocker's short stop after a successful Block (Proposed; one number for every attack,
## the per-action blockstun was removed 2026-12-03).
@export var block_stun_frames := 14
## Tap Y strikes, hold Y blocks (2026-12-09, Proposed): a shield weapon's guard goes up when Y goes down and stays up
## while it is held; Y let go within this many ticks is a tap (the guard ends, the equipped Unique starts). A guard
## walks at this percent of walking speed, and the enemy AI holds a guard it raised for this many ticks.
@export var block_tap_ticks := 10
@export var block_walk_percent := 50
@export var ai_guard_ticks := 16
## A Block (either kind) fills the Super gauge as if it had dealt this percent of
## the blocked hit's damage (at the rate damage dealt fills it).
@export var block_gauge_percent := 50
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
## Mana restored by Combo and Unique damage, in percent of the damage dealt (the same for every fighter; Intelligence
## does not change it). Special and Super damage restores none.
@export var mana_gain_percent := 100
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
## Heal capstones (docs/content/skill-tree-capstones-spec.md, bundle B1; Proposed): a chained heal jumps to an ally
## within this many pixels of the one just healed; a burning heal hurts enemies within this many pixels of whoever
## is healed; "low Health" for the low-Health heal bonus (percent of max Health); a channel pulses every
## `channel_pulse_ticks`, at most `channel_max_pulses` times, and the button need be held only after
## `channel_grace_ticks` from the end of the cast (a Skill cast on release has its button up by then).
@export var heal_chain_range_px := 200
@export var heal_burn_radius_px := 90
@export var low_heal_health_percent := 25
@export var channel_pulse_ticks := 60
@export var channel_max_pulses := 6
@export var channel_grace_ticks := 30
## Zone capstones (bundle B2; Proposed): a fan's shots turn this sine and cosine (x 1000, 15 degrees) apart; a
## status burst reaches this far; a standing zone hits every `zone_tick_ticks` for `zone_tick_percent`; a charged
## Skill's window; a landing burst's size and knockback; the radius of a left-behind healing zone with no area.
@export var shot_fan_sin_permille := 259
@export var shot_fan_cos_permille := 966
@export var status_burst_radius_px := 90
@export var zone_tick_percent := 30
@export var zone_tick_ticks := 60
@export var charge_window_ticks := 180
@export var land_burst_radius_px := 80
@export var land_burst_push_px := 80
@export var land_burst_push_frames := 12
@export var after_zone_radius_px := 120
## Wizard capstones: how far a Forked Lightning jump reaches, and how many heaps of rubble close a Ring of Fire.
@export var chain_jump_px := 160
@export var ring_heaps := 12
## Cat's Grace (ActionData.snap_next_seconds): the frames of its cast bar the next Skill with a cast bar still plays.
@export var snap_cast_frames := 10
## Venom (ActionData.venom_seconds): the ticks between its beats of damage.
@export var venom_beat_ticks := 30
## The Chimera (BuffData.chimera): the bear's taunt in frames, the cat's bite as a percent of the hit.
@export var chimera_taunt_ticks := 300
@export var chimera_bite_percent := 50
## The Barbarian's capstones (Proposed): each Grunt a Headsman fells makes the next one this percent cheaper (it never
## costs less than a quarter); a rift's slab is this thick.
@export var fell_discount_percent := 25
@export var rift_width_px := 24
## Ranger capstones (Proposed): how far a Mark's spread, a bounce, a split or a jumping Mark looks for the next enemy; how
## far from the path of a movement a hit reaches; the longest a chain dash goes on; a trap's radius when it has none; the most
## a deepening Mark reaches; a split's angle (the fan's); the delay of an echo.
@export var ranger_spread_radius_px := 160
@export var ranger_bounce_range_px := 260
@export var ranger_path_radius_px := 70
@export var ranger_chain_range_px := 320
@export var ranger_trap_radius_px := 70
@export var ranger_mark_cap := 100
@export var ranger_echo_delay_ticks := 24
@export var ranger_split_percent := 50
@export var ranger_strike_range_px := 600
@export var ranger_chain_percent := 70
@export var ranger_stalk_ticks := 240
## Walking speed, in percent, while an automatic attack plays (one that
## doesn't move the fighter itself).
@export var auto_walk_percent := 70
## Ticks before the Unique goes off again on auto combat.
@export var auto_unique_cooldown_ticks := 90

## Crusader capstones (docs/content/skill-tree-capstones-spec.md, "Crusader"), Proposed. The ally a leap can land on
## (px), the leash of a chained enemy (px) and how far a tick pulls it back (px), the Health a Martyr rises with (percent
## of the maximum), the burst radius of a Pyre (px), the most turns of a Hundred Blows.
@export var leap_ally_px := 320
@export var tether_leash_px := 130
@export var tether_pull_px := 3
@export var martyr_health_percent := 50
@export var pyre_radius_px := 90
@export var loop_cap := 10
@export var field_heal_px := 2400
## Gladiator capstones (scripts/sim/gladiator_rules.gd): the longest a Juggle keeps a lifted enemy up, the frames a
## Hit and Run hop and a Drag Net pull take, how close a drag brings an enemy and a leap lands, the frames between a
## Spear Dance's leaps and how far it looks for its next enemy, the radius a Spear Dance blow hits, and how many
## times a Mercy or Encore may add to one Skill.
@export var glad_juggle_cap_frames := 90
@export var glad_hop_frames := 10
@export var glad_drag_frames := 8
@export var glad_drag_stop_px := 40
## Signature Uniques: the gap in px a Blink Slash leaves between the user and the back of its target.
@export var blink_gap_px := 6
@export var glad_leap_stop_px := 30
@export var glad_dance_gap := 8
@export var glad_dance_range_px := 420
@export var glad_dance_radius_px := 60
@export var glad_extend_max := 4
@export var glad_giant_range_px := 420
@export var glad_giant_radius_px := 40
@export var glad_sand_beat_ticks := 30
@export var glad_sand_mark_frames := 60
@export var glad_pit_push_px := 60
@export var glad_follow_up_px := 260
## How many kills a Crowd's Champion titan may be lengthened by, and how many seconds of the buff a kill is worth.
@export var glad_kill_extend_max := 6
## The Scholar's Skill trees (Proposed): how far from the user a mend of a two-part Skill looks for its ally, and how wide
## around the enemy hit it reaches when it mends everyone near it.
@export var sch_mend_range_px := 320
@export var sch_mend_radius_px := 140
## A hit with `sch_weak_percent` does more to a target under this percent of its Health.
@export var sch_weak_health_percent := 50
@export_group("Assassin capstones")
## Px: how near a familiar or Shade must stand to a target to be "on" it (From the Dark); how far a contract goes on
## to the nearest enemy (Fine Print).
@export var asn_beast_radius_px := 90
@export var asn_pass_range_px := 400


## Monk capstones (MonkRules): how far an ally can be tethered, the smoke's reach, the Wheel's flash range and how
## many it flashes at most, the ring a Toll rings.
@export var mnk_tether_px := 500
@export var mnk_smoke_px := 160
@export var mnk_wheel_range_px := 400
@export var mnk_wheel_percent := 60
@export var mnk_toll_ring_px := 90
## Monk Supers: Temple of Dawn's bell rings at most every mnk_bell_cooldown_ticks; the Black Moon's Dodge crescent (a
## ring of mnk_crescent_px, at mnk_crescent_percent of the Super's damage); Samsara: what counts as inside the wheel (and
## how far each death widens it), the ticks each death adds; the Gate of Life's reach; a risen ally's Health.
@export var mnk_bell_cooldown_ticks := 90
@export var mnk_crescent_px := 90
@export var mnk_crescent_percent := 40
@export var mnk_inside_px := 150
@export var mnk_feed_px := 12
@export var mnk_feed_ticks := 60
@export var mnk_gate_px := 140
@export var mnk_rebirth_percent := 50
@export var mnk_tide_stop_px := 24

## The Cleric's Super trees (Proposed). Hover (Angelic Descent): the held flight's speed (px a tick), the ring and
## the pace at which it mends allies it passes; Carry and the Guardian Angel look for their ally this far from the
## user; Second Life, tombstones and the Martyr's Gift: the Health the saved or risen get, the Super gauge the gift gives (milli).
@export var clr_hover_px := 5
@export var clr_hover_mend_px := 110
@export var clr_hover_every := 20
@export var clr_ally_range_px := 700
@export var clr_life_health_percent := 50
@export var clr_gift_super_milli := 1000
