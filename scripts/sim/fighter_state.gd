class_name FighterState
extends RefCounted
## Everything the simulation knows about one fighter on the current tick.
## Positions are in sim units (1 pixel = CombatSim.UNITS_PER_PX units).
## Health is stored ×1000 so per-tick regen stays an integer.

## KO = defeated: can't act or be hit (only without refill_on_ko).
enum Status { FREE, ACTION, HITSTUN, BLOCKSTUN, KO }
enum Phase { NONE, STARTUP, ACTIVE, RECOVERY }

var stats: FighterStats
## What levels and stats add (CombatSim's config.stat_rules).
var rules: StatRules
var pos := Vector2i.ZERO
var facing := 0
var health_milli := 0
## Stamina x1000: the dodge, the Unique and Block take it, time refills it (StatRules.stamina_*).
var stamina_milli := 0
## Mana x1000: Specials cost it, Combo and Unique damage and time refill it (StatRules, SimConfig.mana_gain_percent).
var mana_milli := 0
## Ticks left on each control Special slot's cooldown (CombatSim.special_slot); grows when a slot first starts.
## Only Specials that Stun, Root, Knock back or Interrupt have one (ActionData.cooldown_ticks).
var special_cd: Array[int] = []
## Barrier ×1000 (from Arcane armor), and the ticks left before it starts
## refilling (any damage taken resets it).
var barrier_milli := 0
var barrier_delay_ticks := 0
## Delayed damage ×1000 (Delayed damage, from Duelist armor): damage put
## off, taken a share at a time every stagger_interval_ticks (stagger_ticks
## left before the next). Dealing damage takes it down.
var stagger_milli := 0
var stagger_ticks := 0
## Poise bar ×1000 (SimConfig.poise_damage): fills with hits, flinch when full.
## It waits poise_delay_ticks after a hit, then drains.
var poise_milli := 0
var poise_delay_ticks := 0
## Super gauge points ×1000 (one bar = SimConfig.super_bar_size points).
var super_milli := 0
## Stamina paid for the current action, and the Special slot whose cooldown it set (-1: none), both given back if a
## Super replaces it during its SF (the two-button input rule).
var paid_stamina_milli := 0
var paid_cd_slot := -1
## Mana paid for the current action, given back like the cooldown.
var paid_mana_milli := 0
## Action frame on which a re-hitting attack last reset its targets.
var rehit_tick := -1
## action_serial of the action whose projectile was last fired: an attack fires
## it once, even when a hit freeze holds its first active frame for a while.
var projectile_serial := 0
## Active buff and the frames it has left.
var buff: BuffData
var buff_ticks := 0

## Ticks left before a defeated fighter whose race comes back (skeletons,
## RaceData.revive_ticks) gets up from its pile of bones. 0: not a pile of
## bones (alive, or defeated for good). A hit on the pile breaks it.
var bones_ticks := 0

## A boss's fight: the phases (UnitData.phases) it has started, and the
## actions they ordered that it hasn't started yet (BossRules).
var boss_phase := 0
var boss_queue: Array[ActionData] = []
## Times a unit that comes back from its bones (UnitData.revives) has fallen
## into a pile, and the hits that pile still takes to break (UnitData.bones_hits).
var bones_falls := 0
var bones_hits_left := 0
## Hits a fallen player's tombstone still takes before it breaks and brings
## them back (0: not a tombstone). See FighterStats.tombstone.
var tombstone_hits_left := 0

## A sleeping computer-controlled fighter does nothing until it is woken (a
## dungeon's monsters wait for a player to enter their room).
var dormant := false
## The fighter that last hit this one (-1: none): a computer-controlled fighter
## goes after it even from outside its aggro range.
var provoked_by := -1
## Threat (docs/design/roles-and-stats.md): what each fighter (by index) has earned with this one, in
## thousandths, grown by poise damage, damage and heals (CombatSim.add_threat); a computer-controlled
## fighter goes for the highest. `threat_target` is who it holds now (-1 none). A taunt (ActionData.taunt_ticks)
## holds it on `taunt_by` for `taunt_ticks`.
var threat: Array[int] = []
var threat_target := -1
var taunt_by := -1
var taunt_ticks := 0

var status := Status.FREE
var action: ActionData
var action_tick := 0
## The action frame whose movement was last applied, so a frame frozen by
## hitstop doesn't move twice.
var moved_on_tick := -1
## Aim assist for the action's movement, picked on its first movement frame
## (`aim_serial` = the action_serial it was picked for): the exact direction
## (a Facing.SCALE long vector, ZERO = along the facing).
var aim_serial := -1
var aim_dir := Vector2i.ZERO
## Leftover of a faster action speed (percent points), for the next skipped frame.
var speed_carry := 0
## Unique number of the current action, across all fighters. Lets the AI
## react to each action once.
var action_serial := 0
## The current action connected with a hit (enables on-hit cancels).
var hit_landed := false
## The current action connected, on hit or on block.
var contact := false
## The projectile the current action fired connected, on hit or on block,
## while the action is still going (a projectile heavy can then be canceled
## into a Skill for the rest of its frames).
var projectile_contact := false
## The defense button is held this tick.
var defense_held := false
## Cast on release: ticks each Skill button (LB, RB, RT) has been held, 0 when up; bits of the buttons whose
## hold another action cancelled (their release casts nothing); the last direction held while aiming.
var cast_hold: Array[int] = [0, 0, 0, 0]
var cast_cancelled := 0
var cast_aim := -1
## The ally a single-target heal in this action lands on (a fighter index), -1 for the caster.
var heal_target := -1
## A channel heal (ActionData.channel_heal_percent): ticks since the cast ended and pulses done.
var channel_ticks := 0
var channel_pulses := 0
## Zone capstones (bundle B2): the action serial whose landing burst went off; the beats a Skill with `pulses` still
## owes (how many, ticks to the next, the Skill); per special slot the charges left in a window and its ticks left.
var land_serial := -1
## Wizard capstones: ticks a Special is still owed to the owls of an Owl Parliament; the image a Mirror left
## (ticks, where it stands); the action serial whose start burst and companion went off.
var carry_ticks := 0
var decoy_ticks := 0
var decoy_pos := Vector2i.ZERO
var start_serial := -1
var end_serial := -1
var held_dir := -1
var pulse_left := 0
var pulse_ticks := 0
var pulse_action: ActionData
var charge_left: Array[int] = []
var charge_window: Array[int] = []
var charge_cd: Array[int] = []
## Druid capstones (ActionData "Druid capstones"): the echo running on this fighter (ticks left, the flat bite, the
## percent of the hit, the status the target must be under, the triggers left), the ticks the next cast bar is skipped
## for, the familiar boost (ticks, percent), the enemies the current action has trampled, the barrage's next blow.
var echo_ticks := 0
var echo_milli := 0
var echo_hit_percent := 0
var echo_need: StringName = &""
var echo_left := 0
var snap_ticks := 0
var boost_ticks := 0
var boost_percent := 0
var trample_count := 0
var rehit_next := 0
var rehit_count := 0
## Venom (ActionData.venom_seconds): ticks left and the damage of each beat (after defense).
var venom_ticks := 0
var chimera_count := 0
var echo_splash := 0
var venom_milli := 0
## Barbarian capstones: the fighters this one carries on its horns (ActionData.carry_count) until its movement ends.
var carried: Array[int] = []
## The leap to an ally (ActionData.leap_ally_px): how far, in px, the movement of the current action goes (0: not set).
var leap_px := 0
## Unbreakable: the damage stored while the iron buff lasts (x1000) and the shock it will be released as.
var iron_milli := 0
var iron_action: ActionData
## Headsman: the Grunts the last strokes felled, each making the next stroke cost less (reset when one is paid).
var reaper_kills := 0
## Ranger capstones: the direction held this tick (a storm steers by it); where a movement Skill started and the ticks its
## step-back window has left; ticks the Skill's button was held for a charge; ticks left unseen; the strikes of a chain
## already struck (a bit per fighter); the Mark's jump flag and who marked it; the echoes owed (target, ticks, percent, in threes).
var step_origin := Vector2i.ZERO
var path_origin := Vector2i.ZERO
var step_ticks := 0
var hold_count := 0
## Signature Uniques (SignatureRules): ticks a held Unique has been held, the verses a Recitation has, the knives stuck in
## this fighter and how long they stay.
var sig_ticks := 0
var sig_verses := 0
var knife_count := 0
var knife_ticks := 0
## Whether the held Unique in play was started without Y held (auto combat, the enemy AI): it holds `sig_hold_min` ticks.
var sig_auto := false
## The held Block: ticks Y has been held in this guard (a tap is let go within SimConfig.block_tap_ticks), and the ticks the
## enemy AI still holds its guard.
var guard_ticks := 0
## Shield Uniques (ShieldRules): the ticks of the hits this shield blocked lately (Skull Splitter); the ticks and the percent
## an enemy deals less (Arena Cleave) and who it still hurts in full; the poise fill (Gut Hook); the Stamina Arena Charge spent;
## the blessed blocks left (Censer Smite); a Chain Hook's link on an ally (ticks, the chained fighter, percent); Briar Lash's
## thorns on an enemy (ticks, damage); the Barrier gifts a Root Rush gave.
var block_log: Array[int] = []
var weak_ticks := 0
var weak_percent := 0
var weak_by := -1
var poise_fill_ticks := 0
var poise_fill_percent := 0
var spent_stamina := 0
var bless_hits := 0
var bless_ticks := 0
var link_ticks := 0
var link_with := -1
var link_percent := 0
var briar_ticks := 0
var briar_milli := 0
var briar_by := -1
var barrier_gifts := 0
var ai_guard_ticks := 0
var sig_serial := -1
## Reaper's Hook: ticks left on an enemy that drops a Health orb when it dies.
var reap_ticks := 0
## The last fifteen Uniques (SignatureRules): Consecrate's ward ticks; Thorn Burst's ticks and damage; Frost Nova's mark (who
## and how much more); Gloam Dash's delayed cut (ticks, who, damage); Verse of Binding's bond (ticks, with whom); Halberd
## Hook's landing (ticks, who threw, damage, radius); Sun Palm's crash (ticks, who, damage, where it should end up);
## Dawn Step's steps in a row and the ticks left to press again.
var sig_ward_ticks := 0
var sig_thorn_ticks := 0
var sig_thorn_milli := 0
var sig_shatter_by := -1
var sig_shatter_percent := 0
var sig_cut_ticks := 0
var sig_cut_by := -1
var sig_cut_milli := 0
var sig_bind_ticks := 0
var sig_bind_with := -1
var sig_slam_ticks := 0
var sig_slam_by := -1
var sig_slam_milli := 0
var sig_slam_radius := 0
var sig_crash_ticks := 0
var sig_crash_by := -1
var sig_crash_milli := 0
var sig_crash_dest := Vector2i.ZERO
var sig_chain := 0
var sig_bind_percent := 0
var sig_done := -1
var sig_chain_ticks := 0
var unseen_ticks := 0
var strike_mask := 0
var next_hit_percent := 0
var next_hit_ticks := 0
var mark_jump := false
var mark_action: ActionData
var blur_action: ActionData
var blur_serial := -1
var mark_owner := -1
var echo_queue: Array[int] = []
var echo_action: ActionData
## Fighters the current action already hit or was blocked by.
var connected_with: Array[int] = []
## Fighters that evaded the current action (so the event is sent once).
var evaded_by: Array[int] = []

## Number of attacks in the current gatling chain (1 = no chain yet).
var chain_length := 0
## Poise of the chain's first attack that hit, or -1 if none has hit yet.
var chain_poise := -1
## The attack that started the chain. Pressing it again gatlings.
var chain_start: ActionData

var stun_ticks := 0
## Hits taken in the current combo: hits that landed while this fighter was
## still in hitstun. Back to 0 when the hitstun ends.
var combo_hits := 0
## Push from the last hit that made this fighter flinch, in sim units, spread
## over push_frames ticks. push_done counts the ticks already applied.
var push_total := Vector2i.ZERO
var push_frames := 0
var push_done := 0
## Frames left in the hit freeze. While frozen, nothing advances except the
## button presses being recorded.
var hitstop_ticks := 0
## Countdown set by a successful parry: its blockstun plus the parry's own
## recovery, and the SF and AF of the action cancelled out of it. Immune
## while it runs.
var parry_immunity_ticks := 0
## Status effect (slow, root, damage over time) put on by a hit, and the
## frames it has left. Separate from `buff`, the fighter's own.
var status_effect: BuffData
var status_ticks := 0
## Frames left before a root can take hold again.
var root_immunity_ticks := 0
## Stunned: a hard stop held in hitstun (stun_ticks counts it down) that
## further hits do not shorten; and the frames before a stun can take hold again.
var stunned := false
var stun_immunity_ticks := 0
## Frames left of the Momentum attributes' speed (after a hit) and of the Riposte
## attributes' extra damage (after a parry).
var momentum_ticks := 0
var riposte_ticks := 0
## Mark (docs/design/class-identity.md): frames left, and the percent more
## damage every hostile hit deals while it lasts.
var mark_ticks := 0
var mark_percent := 0
## Mark of Life (ActionData.mark_heal_percent): the share of a hit's damage on the mark healed to its hitter.
var mark_heal_percent := 0
## Incense Trail (ActionData.pass_heal): the fighters (bit per index) the running dash has mended.
var pass_healed_mask := 0
## A hex on this fighter (ActionData.hex_frames): ticks left, the fighter (index) that hexed it, and the
## share of the damage it deals that feeds that fighter's Barrier.
var hex_ticks := 0
var hex_owner := -1
var hex_percent := 0
## Boss uniques: Ribcage of the Bone King used up (once a run), its pile (only teammates break it), and
## the frames before Gloves of the Grasping Dead can raise another Grave Circle.
var rise_used := false
var bones_unique := false
var grasp_ticks := 0
## Skullmask thralls: frames left before a raised thrall crumbles (0: not a thrall); Ram: the action serial of
## the dodge that last rammed.
var thrall_ticks := 0
## Stoneskin Slab: frames standing still; Bracers of the Ice Troll: chills received (and the frames before they
## are forgotten) and the frames left frozen solid.
var still_ticks := 0
## Forgelord's Hammer: Heat built up; Warden's Chainhook / Ashen Step Boots: the action serial that last hooked / left ash.
var heat := 0
## Cut set bonuses (S1): the action serial of the last Quake crack, Volley's shot count, the sim tick of the last Frost barrier.
var barbarian_crack_serial := -1
var ranger_volley_count := 0
var wizard_barrier_at := -100000
## A boss's banner bearer (index of the fighter, -1: none) and damage a shell has taken.
var banner_index := -1
## Hunted (UnitData.hunts): the fighter this boss is hunting (-1 none) and the frames left before the next is
## picked. Heat gauge (UnitData.heat_max): the heat it has built. Ice walls: the frames to the next wall.
var hunt_index := -1
var hunt_ticks := 0
var boss_heat := 0
var wall_ticks := 0
var beam_serial := -1
var crack_milli := 0
## The ramp (UnitData.ramp_damage_percent): the steps of Health the boss has lost, as last told to the view.
var boss_ramp := 0
## The molt (UnitData.molt_hits): the hits taken toward the next crack, and the cracks so far.
var molt_count := 0
## A sweeping attack (ActionData.sweep_turns): the action it last turned for, the turns done and the way (1 or -1).
var sweep_serial := -1
var sweep_done := 0
var sweep_way := 1
## The beam that never stops (UnitData.beam_phase): the frames to the next one.
var beam_ticks := 0
var molt_cracks := 0
## Plague (UnitData.plague_seconds): the frames to the next spread. Frenzy: where the last pool was left.
var plague_ticks := 0
var frenzy_at := Vector2i.ZERO
var frenzy_on := false
## Blink (UnitData.blink_seconds): the frames before the boss may blink again. The closing ring (UnitData.ring_phase):
## whether it burns, where its centre is and how long it has closed.
var blink_ticks := 0
var ring_on := false
var ring_center := Vector2i.ZERO
var ring_ticks := 0
## The burning floor (UnitData.floor_phase): whether it is lit, its centre and how long it has been.
var floor_on := false
var floor_center := Vector2i.ZERO
var floor_ticks := 0
## Raised once already by a boss's Raise the Fallen (ActionData.raise_fallen): it stays down the next time.
var raised := false
## How much harder (percent, 100 = unchanged) the move playing hits for the raised dead it ate
## (ActionData.sacrifice_raised_percent); set on the move's first active frame.
var sacrifice_percent := 100
## Skyfall (Aurelion's unique): ticks left of the dive a Dodge armed, and of the rest after a dive.
var dive_ticks := 0
var dive_rest_ticks := 0
## Line Breaker (Gor'Thak's unique): ticks left before the next guard it can break.
var breaker_rest_ticks := 0
## Drumbeat: ticks to the next beat. Blood Bond: the fighter the wearer last hit (-1: none).
var chant_ticks := 0
var bond_target := -1
## Storm Arc (Skaldrake's unique): Combo hits landed since the last arc.
var arc_count := 0
## Black Veil (Morwen): ticks until the veil can swallow a hit again. Dirge (Hollow Choir): the kind of the last hit
## (0 Combo, 1 Unique, 2 Special, -1 none). Plume (Sir Marrow): the last target hit and the plume count.
var veil_rest_ticks := 0
var last_kind := -1
var plume_target := -1
var plume_stacks := 0
## Zul'Vahar's Contract of Ash: the Combo and Unique hits landed since the last collection.
var debt_hits := 0
## Forgeborn Axel's Reforge: hits landed since the wearer was last hit (the stacks of hardening).
var reforge_stacks := 0
## Cairn (Ulgrim's unique): stones a healer stacked on this fighter, and ticks left before they crumble (and how
## much damage each stone takes off, as the healer's unique says).
var cairn_stones := 0
var cairn_ticks := 0
var unique_stone_percent := 0
## Reworked uniques (UniqueRules): Rockhide's ticks left; Slick's rest and the enemy it slipped (a fighter index, -1 none);
## Venom Hex's and Passing Bell's rests; the Dodge a Wyrmwing snare was last dropped for.
var unique_rock_ticks := 0
var unique_slip_rest := 0
var unique_slip_target := -1
var unique_mend_rest := 0
var unique_bell_rest := 0
var unique_snare_serial := -1
## Regrowth (Mossback's unique): Health still to mend (x1000) and the ticks it is spread over.
var regrow_milli := 0
var regrow_ticks := 0
## Wyrmwing Mantle: frames left airborne (ground rings, spikes, bombs and zones miss); Drakeheel Greaves: frames before
## the next burning patch; Seal of Winter: frames left in an enemy wearer's cold field.
var airborne_ticks := 0
var trail_ticks := 0
var trail_last := Vector2i.ZERO
var whiteout_ticks := 0
var hook_serial := -1
var ash_serial := -1
var still_pos := Vector2i.ZERO
var chill_count := 0
var chill_ticks := 0
var frozen_ticks := 0
var ram_serial := -1
## The last pressed action that hasn't started yet, and how many more ticks
## (including the current one) it stays in the buffer.
## Boss uniques worn (Uniques.bit of each rule), computed when the fighter enters the sim;
## the kills in a row of Crown of Nails' Rally and the ticks left to make the next.
var unique_mask := 0
var rally_kills := 0
var rally_ticks := 0

var buffered: ActionData
var buffer_ticks := 0

## AI memory (only used when stats.ai is set). Kept here so a snapshot
## holds the whole state of the sim.
var ai_mode := 0
## Ticks left before the AI picks its next attack.
var ai_cooldown := 0
## Combat options (AutoFlags) this fighter's input carried on the last tick.
var auto_flags := 0
## Auto combat (AutoCombat): ticks before the Unique goes off again.
var auto_unique_ticks := 0
## The attack the AI is closing in to use.
var ai_intent: ActionData
## Backing off after an attack string (AIProfile.retreat_after_string_ticks).
var ai_string_ticks := 0
var ai_retreat_ticks := 0
## Serials of the last actions the AI already rolled a reaction for.
var ai_defend_serial := 0
var ai_punish_serial := 0
var ai_combo_serial := 0
## The cast the AI last rolled an Interrupt for (the cast's action serial), and the painted zone it last rolled to leave.
var ai_interrupt_serial := 0
var ai_avoid_serial := 0
var ai_avoid_ticks := 0
## A painted attack (CombatSim.is_telegraphed_by): its action is painted on the ground while it winds up, holding
## its first frame for windup_ticks more of the windup_total frames added to its startup.
var painted := false
var windup_total := 0
var windup_ticks := 0
## The AI dash attacks at the end of its current dodge.
var ai_dash_attack := false
## The Skill the AI chose on its heavy's contact; it presses it as the heavy ends (the Skill queue).
var ai_queued: ActionData
## Set during the AI's own Super: once free, it may follow up.
var ai_followup_armed := false
## A goal an AI fighter walks to when nothing is in its way (Battles): a spot (sim units), how far from it (px) it
## fights before it turns back (negative: never turns back, it only walks there when it has nobody to fight), and the
## fighter (a tombstone) it goes to break instead, -1 for none. Off (`ai_goal_on` false) for every other mode.
var ai_goal_on := false
var ai_goal := Vector2i.ZERO
var ai_goal_leash := -1
## Px from the goal at which the fighter has arrived.
var ai_goal_radius := 50
var ai_rescue := -1
## Crusader capstones (ActionData "Crusader capstones", scripts/sim/crusader_rules.gd): the next-blow bonus (ticks,
## percent), the kindling (ticks, px), the damage taken in a Reckoning stance (running, taken, the bonus the answer
## carries and its percent), the chain this fighter is held by (ticks, the owner), the Martyr's rise (ticks), the
## turns of a Hundred Blows played, the action serials whose start and end effects went off, the leap's heading and
## length (and the serial it was picked for), the health a stance started with.
var blow_more_ticks := 0
var blow_more_percent := 0
var kindle_ticks := 0
var kindle_px := 0
var reckon_on := false
var reckon_last := 0
var reckon_milli := 0
var reckon_bonus := 0
var reckon_percent := 0
var tether_ticks := 0
var tether_to := -1
var martyr_ticks := 0
## Set bonuses of the Druid, Crusader and Gladiator cuts (docs/content/gear-sets-uniques-spec.md); the checksum text is
## CrusaderRules.snapshot.
var druid_regen_ticks := 0
var druid_root_ticks := 0
var druid_root_percent := 0
var druid_wild_from := 0
var druid_wild_serial := -1
var druid_wild_bonus := 0
var crusader_ward_ticks := 0
var crusader_ward_percent := 0
var crusader_zeal_heal := false
var crusader_zeal_serial := -1
var crusader_zeal_hit_serial := -1
var crusader_zeal_melee := false
var gladiator_dodge_rest := 0
var gladiator_throw_ticks := 0
var gladiator_throw_by := -1
var loop_count := 0
var crus_start_serial := -1
var crus_end_serial := -1
var leap_serial := -1
var leap_dir := Vector2i.ZERO
var cru_leap_px := 0
# Monk capstones (MonkRules): the window a Skill opened (mode, ticks, Health, the Skill) and the action that last used a rule.
var mnk_mode := 0
var mnk_ticks := 0
var mnk_amount := 0
var mnk_ring: ActionData = null
var mnk_wheel_serial := -1
var mnk_feed := 0
var mnk_bell_ticks := 0
var mnk_rebirth_used := false

## Gladiator capstones (scripts/sim/gladiator_rules.gd): kept in one block so merges stay clean.
## Hit and Run: the action tick a hop last moved on. Opening Act: ticks left, the percent, the action serial that flies
## at three. Press again: ticks left, the slot (0 to 2 a Special, 3 the Super), the enemy the Skill hit and where it
## stood, and a leap's start and end. Juggle (on the lifted target): frames per hit and what is left to give. Duel (on
## the challenged enemy): ticks left, the percent less, who challenged. Thumbs Down: ticks left, the enemy, the slot
## and the Mana to give back. Mercy: px left to run, the times the Skill went on (Mercy, Encore), the tick a blade
## last flew on, the action serial whose one-time effects were done.
var glad_hop_tick := -1
var glad_open_ticks := 0
var glad_open_percent := 0
var glad_open_serial := -1
var glad_recast_ticks := 0
var glad_recast_slot := -1
var glad_recast_target := -1
var glad_recast_pos := Vector2i.ZERO
var glad_leap_from := Vector2i.ZERO
var glad_leap_to := Vector2i.ZERO
var glad_juggle := 0
var glad_juggle_left := 0
var glad_soft_ticks := 0
var glad_soft_percent := 0
var glad_soft_by := -1
var glad_thumb_ticks := 0
var glad_thumb_target := -1
var glad_thumb_slot := -1
var glad_thumb_mana := 0
var glad_dash_px := 0
var glad_ext_count := 0
var glad_along_tick := -1
var glad_done_serial := -1
var glad_encore_tick := -1
## Arena Quake's wall: ticks left, its centre and radius, the Sand (Mark percent) and Games (Super percent) of the Skill
## that raised it, and the Pit (percent, the enemy kept inside, ticks left). Spear Dance: the enemies already visited.
## Crowd's Champion: the kills that lengthened the buff.
var glad_arena_ticks := 0
var glad_arena_pos := Vector2i.ZERO
var glad_arena_radius := 0
var glad_arena_sand := 0
var glad_arena_games := 0
var glad_pit_ticks := 0
var glad_pit_target := -1
var glad_pit_percent := 0
var glad_dance_mask := 0
var glad_kill_count := 0

## The Scholar's Skill trees (ScholarRules): the verses a hymn still owes (count left, ticks to the next, the number
## sung, the Skill), Apocrypha's book (Specials still to be cast twice, ticks it lasts, the Skill waiting for its second
## cast, whether the cast now playing is the hymn, the percent every heal under it burns) and the damage taken in the
## last five seconds (a bucket a second, ticks into the current one).
var sch_verse_left := 0
var sch_verse_ticks := 0
var sch_verse_n := 0
var sch_verse_action: ActionData
var sch_book_left := 0
var sch_book_ticks := 0
var sch_book_burn := 0
var sch_again: ActionData
var sch_hymn := false
var sch_log: Array[int] = [0, 0, 0, 0, 0]
var sch_log_tick := 0
## Assassin capstones (AssassinRules): the action serial whose first active frame was handled; the copy window (every
## Special is also cut by each Shade); a contract this fighter bears (who made it, passes left, what it pays back).
var asn_serial := -1
var asn_copy_ticks := 0
var asn_copy_percent := 0
var asn_contract_ticks := 0
var asn_contract_by := -1
var asn_contract_left := 0
var asn_contract_mana_milli := 0
var asn_contract_slot := -1
var asn_contract_super_milli := 0
## Set bonuses of the Assassin, Scholar and Monk cuts (docs/content/gear-sets-uniques-spec.md): the last target hit
## (Blade), the percent less damage this fighter deals while a wearer's Slow holds it (Shadow), the mend a heal left
## (Cantor: Health x 1000 still to give, ticks left), the enemies the current arc hit and its action serial (Reaper), the
## damage cut an Abbot's heal gave this fighter (percent, ticks).
var assassin_last_target := -1
var assassin_slow_cut := 0
var scholar_mend_milli := 0
var scholar_mend_ticks := 0
var monk_arc_serial := -1
var monk_arc_targets: Array[int] = []
var monk_ward_percent := 0
var monk_ward_ticks := 0

## The Cleric's Super trees: ticks of a Second Life still standing over this fighter's side (the caster's), and the hover's
## ticks since the last mend.
var clr_life_ticks := 0
var clr_hover_ticks := 0


func _init(fighter_stats: FighterStats, stat_rules: StatRules = null) -> void:
	stats = fighter_stats
	rules = stat_rules if stat_rules else StatRules.new()
	health_milli = max_health() * 1000
	mana_milli = max_mana() * 1000
	stamina_milli = max_stamina() * 1000
	barrier_milli = max_barrier() * 1000
	unique_mask = Uniques.mask_of(fighter_stats)


# --- Totals from base numbers, level, stats and armor (see StatRules) ---

func max_health() -> int:
	var m := rules.max_health(stats)
	if buff != null and buff.max_health_percent != 100:
		m = m * buff.max_health_percent / 100
	return m


func max_mana() -> int:
	return rules.max_mana(stats)


func max_stamina() -> int:
	return rules.max_stamina(stats)


func mana() -> int:
	return mana_milli / 1000


func max_barrier() -> int:
	return stats.max_barrier(rules)


func barrier() -> int:
	return barrier_milli / 1000


func phase() -> Phase:
	if status != Status.ACTION:
		return Phase.NONE
	if action_tick < action.startup:
		return Phase.STARTUP
	if action_tick < action.startup + action.active:
		return Phase.ACTIVE
	return Phase.RECOVERY


func is_in(kind: ActionData.Kind, p: Phase) -> bool:
	return status == Status.ACTION and action.kind == kind and phase() == p


## Whether the fighter's unit still comes back from a pile of bones (a boss
## does so a set number of times, see UnitData.revives).
func can_revive() -> bool:
	var unit := stats.unit
	return unit == null or unit.revives < 0 or bones_falls < unit.revives


## True when the fighter lies as a pile of bones that a hit would break.
func is_bones() -> bool:
	return status == Status.KO and bones_ticks > 0


## True when the fighter lies as a tombstone that its team's hits break.
func is_tombstone() -> bool:
	return status == Status.KO and tombstone_hits_left > 0


## True when the fighter is defeated and nothing can hit it any more.
func lies_dead() -> bool:
	return status == Status.KO and bones_ticks <= 0 and tombstone_hits_left <= 0


func is_invulnerable() -> bool:
	return (parry_immunity_ticks > 0
		or in_dodge_iframes()
		or in_invulnerable_frames())


## In a dodge's AF.
func in_dodge_iframes() -> bool:
	if status != Status.ACTION or action.kind != ActionData.Kind.DODGE:
		return false
	var end := action.startup + action.active
	return action_tick >= action.startup and action_tick < mini(end, action.total_frames())


## Inside the current action's own invulnerable frames (e.g. a reversal's SF).
func in_invulnerable_frames() -> bool:
	if status != Status.ACTION:
		return false
	# A Super is invulnerable through its SF and AF (never its RF).
	if action.is_gauge_move and action_tick < action.startup + action.active:
		return true
	if action.invulnerable_frames <= 0:
		return false
	var k := action_tick - action.invulnerable_from
	return k >= 0 and k < action.invulnerable_frames


## The weapon in hand.
func main_hand() -> WeaponData:
	return stats.weapon


## The Specials and the Super.
func specials() -> Array[ActionData]:
	return stats.specials_of()


func supers() -> Array[ActionData]:
	return stats.supers_of()


## A guard in its startup or its active frames (not its recovery).
func is_blocking_or_starting() -> bool:
	return status == Status.ACTION and action != null and action.kind == ActionData.Kind.BLOCK \
			and action_tick < action.startup + action.active


func is_blocking() -> bool:
	return is_in(ActionData.Kind.BLOCK, Phase.ACTIVE)


func health() -> int:
	return health_milli / 1000


func stagger() -> int:
	return stagger_milli / 1000


## Guarding (ActionData.guard_cut_percent) a hit that comes from `dir_to_it`:
## in the action's active frames, inside its block arc around the facing.
func guards_from(dir_to_it: int) -> bool:
	if status != Status.ACTION or action.guard_cut_percent <= 0 or phase() != Phase.ACTIVE:
		return false
	if dir_to_it == Facing.NONE:
		return true
	var steps := absi(dir_to_it - facing) % Facing.COUNT
	return mini(steps, Facing.COUNT - steps) <= action.block_arc

	ai_queued = null
func clear_action() -> void:
	guard_ticks = 0
	sig_ticks = 0
	sig_verses = 0
	channel_ticks = 0
	channel_pulses = 0
	pass_healed_mask = 0
	action = null
	action_tick = 0
	painted = false
	windup_total = 0
	windup_ticks = 0
	hit_landed = false
	contact = false
	projectile_contact = false
	moved_on_tick = -1
	rehit_tick = -1
	connected_with.clear()
	evaded_by.clear()


## A stable text dump of the state, used to check determinism.
func snapshot() -> String:
	var text := "%s|%d|%d|%d|%d|%d|%s|%d|%d|%d|%d|%d|%s|%d|%d|%s|%d|%d|%d|%d|%d|%d|%s|%s|%d|%d|%d" % [
		pos, facing, health_milli, stamina_milli, special_cd.hash(), status,
		action.id if action else &"-", action_tick * 1000 + moved_on_tick + 1, stun_ticks, buffer_ticks,
		chain_length, chain_poise, chain_start.id if chain_start else &"-", hitstop_ticks, combo_hits, push_total, push_frames, push_done, action_serial, parry_immunity_ticks,
		ai_mode, ai_cooldown, ai_intent.id if ai_intent else &"-", ai_string_ticks * 1000 + ai_retreat_ticks,
		ai_defend_serial, ai_punish_serial, ai_combo_serial,
	] + "|%s" % ai_followup_armed + "|%d|%d|%d|%d|%s|%d" % [
		super_milli, paid_stamina_milli, paid_cd_slot, rehit_tick,
		buff.id if buff else &"-", buff_ticks,
	] + "|%d|%d|%d|%d|%d|%d" % [barrier_milli, barrier_delay_ticks, stagger_milli, stagger_ticks, poise_milli, poise_delay_ticks] + "|%d|%d|%s|%s|%d|%s" % [speed_carry, 0, false, &"-", 0, defense_held] + "|%s|%d" % [projectile_contact, projectile_serial] + "|%s|%d|%d" % [
		status_effect.id if status_effect else &"-", status_ticks, root_immunity_ticks] + "|%d|%d|%d" % [bones_ticks, momentum_ticks, riposte_ticks] + "|%d|%d" % [boss_phase, boss_queue.size()] + "|%d|%d" % [bones_falls, bones_hits_left] + "|%d|%d|%d" % [0, 0, 0] + "|%d|%d" % [mark_ticks, mark_percent] + "|%d|%d|%d" % [hex_ticks, hex_owner, hex_percent] + "|%d|%d|%d" % [int(rise_used), int(bones_unique), grasp_ticks] + "|%d|%d" % [thrall_ticks, ram_serial] + "|%d|%d|%d|%d" % [still_ticks, chill_count, chill_ticks, frozen_ticks] + "|%d|%d|%d" % [heat, hook_serial, ash_serial] + "|%d|%d|%d" % [airborne_ticks, trail_ticks, whiteout_ticks] + "|%d|%d" % [banner_index, crack_milli] + "|%d|%d|%d" % [dive_ticks, dive_rest_ticks, arc_count] + "|%d" % debt_hits + "|%d|%d|%d|%d" % [veil_rest_ticks, last_kind, plume_target, plume_stacks] + "|%d" % breaker_rest_ticks + "|%d" % reforge_stacks + "|%d|%d|%d|%d" % [cairn_stones, cairn_ticks, regrow_milli, regrow_ticks] + "|%d|%d" % [chant_ticks, bond_target] + "|%d|%d|%d|%d" % [hunt_index, hunt_ticks, boss_heat, wall_ticks] + "|%d" % beam_serial + "|%d|%d|%d" % [molt_count, molt_cracks, beam_ticks] + "|%d|%d" % [sweep_done, sweep_way] + ("|g%s|%d|%d" % [ai_goal, ai_goal_leash, ai_rescue] if ai_goal_on else "") + ("|t%s|%d|%d|%d" % [threat, threat_target, taunt_by, taunt_ticks] if not threat.is_empty() or taunt_ticks > 0 else "") + "|%d|%d|%d|%d|%d|%d" % [cast_hold[0], cast_hold[1], cast_hold[2], cast_cancelled, cast_aim, heal_target] + "|%d|%d|%d|%d" % [ai_interrupt_serial, ai_avoid_serial, windup_total, windup_ticks] + "|%d|%d" % [int(stunned), stun_immunity_ticks] + "|%d|%d" % [mark_heal_percent, pass_healed_mask] + "|%d|%d" % [mana_milli, paid_mana_milli] + "|%d|%d" % [channel_ticks, channel_pulses] + "|%d|%d|%d|%s|%s" % [land_serial, pulse_left, pulse_ticks, charge_left, charge_window] + "|%d|%d|%s|%d|%d|%d" % [carry_ticks, decoy_ticks, decoy_pos, start_serial, end_serial, held_dir] + ("|e%d|%d|%d|%d|%d|%d|%d" % [echo_ticks, echo_milli, echo_hit_percent, echo_left, snap_ticks, boost_ticks, trample_count] if echo_ticks > 0 or snap_ticks > 0 or boost_ticks > 0 or trample_count > 0 else "") + ("|v%d|%d" % [venom_ticks, venom_milli] if venom_ticks > 0 else "") + ("|c%d" % chimera_count if chimera_count > 0 else "") + ("|c%s" % [carried] if not carried.is_empty() else "") + ("|i%d|%d" % [iron_milli, reaper_kills] if iron_milli > 0 or reaper_kills > 0 else "") + ("|k%d|%d|%d|%d" % [sig_ticks, sig_verses, knife_count, knife_ticks] if sig_ticks > 0 or sig_verses > 0 or knife_count > 0 else "") + ("|r%d" % reap_ticks if reap_ticks > 0 else "")
	# Crusader capstones (a statement of their own: nothing above it grows).
	text += CrusaderRules.snapshot(self)
	if glad_active():
		text += GladiatorRules.snapshot(self)
	# The Scholar's state, in a statement of its own.
	if sch_verse_left > 0 or sch_book_ticks > 0 or sch_again != null or sch_hymn or sch_log_tick > 0 or sch_log.any(func(x): return x > 0):
		text += "|s%d|%d|%d|%d|%d|%d|%s|%s|%s|%d" % [sch_verse_left, sch_verse_ticks, sch_verse_n, sch_book_left, sch_book_ticks, sch_book_burn, sch_again.id if sch_again else &"-", sch_hymn, sch_log, sch_log_tick]
	if asn_serial >= 0 or asn_copy_ticks > 0 or asn_contract_ticks > 0:
		text += "|a%d|%d|%d|%d|%d|%d" % [asn_serial, asn_copy_ticks, asn_copy_percent, asn_contract_ticks, asn_contract_by, asn_contract_left]
	text += MonkRules.snapshot(self)
	if unique_rock_ticks > 0 or unique_slip_rest > 0 or unique_slip_target >= 0 or unique_mend_rest > 0 or unique_bell_rest > 0 \
			or unique_stone_percent > 0 or unique_snare_serial >= 0:
		text += "|u%d|%d|%d|%d|%d|%d|%d" % [unique_rock_ticks, unique_slip_rest, unique_slip_target, unique_mend_rest, unique_bell_rest, unique_stone_percent, unique_snare_serial]
	if barbarian_crack_serial >= 0 or ranger_volley_count > 0 or wizard_barrier_at > -100000:
		text += "|k%d|%d|%d" % [barbarian_crack_serial, ranger_volley_count, wizard_barrier_at]
	text += AssassinRules.cut_snapshot(self) + ScholarRules.cut_snapshot(self) + MonkRules.cut_snapshot(self)
	# The Cleric's Super state, in a statement of its own.
	text += ClericRules.snapshot(self)
	text += SignatureRules.snapshot(self)
	return text


## Whether any Gladiator state is running (the checksum only mentions it then).
func glad_active() -> bool:
	return (glad_open_ticks > 0 or glad_recast_ticks > 0 or glad_juggle > 0 or glad_soft_ticks > 0 or glad_thumb_ticks > 0
		or glad_dash_px > 0 or glad_ext_count > 0 or glad_done_serial >= 0 or glad_arena_ticks > 0 or glad_pit_ticks > 0
		or glad_dance_mask != 0 or glad_kill_count > 0)
