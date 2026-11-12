class_name SpriteRig
extends Resource
## How a character sprite is put together: where its 4 parts sit and how the
## arms move. Art only: the sim never reads this. Heights and lengths are in
## screen pixels at 1x, measured up from the feet.

## Art is drawn at 3x and shown at this scale (a third).
@export var art_scale := 0.5

@export_group("Folders")
## Base body parts both sexes share: legs_<dir>_<frame>.png, arm.png.
@export_dir var base_folder := "res://art/human/base"
## Per sex (Appearance.sex): body_<dir>.png, each face's head_<face>_<dir>.png
## and each hair style's hair_<hair>_<dir>.png.
@export var sex_folders: Array[String] = ["res://art/human/male", "res://art/human/female"]
## One folder per armor id, with the same file names for the part it covers.
@export_dir var armor_folder := "res://art/armor"
## One folder per weapon id, with weapon.png (grip at the top).
@export_dir var weapon_folder := "res://art/weapons"

@export_group("Body")
## Bottom of the body part (top of the legs).
@export var hip_height := 18
## Bottom of the head part.
@export var neck_height := 39
@export var shoulder_height := 36
## Shoulders sit this far to each side of the body's center line.
@export var shoulder_half_width := 9
## Shoulder to hand, when the arm is seen at full length.
@export var arm_length := 22
## A held weapon is never drawn shorter than this share of its art when its aim
## points toward or away from the camera, so every weapon keeps one size in every facing.
@export var weapon_min_scale := 0.8
## How far each part's canvas reaches below its anchor (px): the legs' below
## the feet, the body's below the hips (coat tails, capes, skirts), the
## head's below the neck (hoods, mantles). 0 = anchored at the bottom.
@export var legs_drop := 0.0
@export var body_drop := 0.0
@export var head_drop := 0.0
## Top of the hair above the neck (px), for things drawn over the head;
## 0 = the head canvas's top.
@export var head_top_height := 0.0
## How far the hair's canvas reaches below the neck (long hair, braids).
@export var hair_drop := 0.0
## Helms (art folders) that cover the hair: no hair is drawn under them, so
## none pokes through.
@export var hair_hidden_by: Array[StringName] = []

@export_group("Skin and hair")
## The skin colors a character can pick (Appearance.skin), light to dark.
## A part's skin is drawn on its own layer (<file>_skin.png) in a grey and
## tinted with the color over skin_key, the grey's share of white.
@export var skin_tones := PackedColorArray([Color("d9a77c")])
## The hair colors (Appearance.hair_color), drawn the same way on
## <file>_hair.png: hair, brows and beards.
@export var hair_tones := PackedColorArray([Color("36323a")])
## Eye colors (<file>_eyes.png), the plain clothes' colors (<file>_cloth.png:
## the shirt and sleeves under no armor) and painted markings' colors
## (<file>_mark.png), by the Appearance property of the same name.
@export var eye_tones := PackedColorArray([Color("1c1618")])
@export var clothes_tones := PackedColorArray([Color("cbbd9c")])
@export var marking_tones := PackedColorArray([Color("3f6fae")])
## Jewelry's metals (Appearance.jewelry_color), on <file>_metal.png.
@export var metal_tones := PackedColorArray([Color("d9b13f")])
@export var skin_key := 0.9216
## Armor dyes (Appearance.armor_dye, 1 on; 0 is the armor's own colors):
## each armor set's dyeable colors are drawn again on <file>_dye.png in a
## grey, the main one at dye_key of white, and tinted with the dye over it.
@export var dye_tones := PackedColorArray([Color("9c1e28")])
@export var dye_key := 0.6667

## The shadow and team ring under the feet, times the fighter's body radius
## in the sim: the sprite is drawn wider than the body it collides with.
@export var shadow_scale := 1.1

@export_group("Upgrade levels")
## How a piece's upgrade level shows (JewelTable sets from which levels): each
## level up to the intensity cap adds this much saturation, contrast and
## brightness to the piece's colors (1 = its own).
@export var level_saturation := 0.12
@export var level_contrast := 0.03
@export var level_brightness := 0.025
## The glint sweeping across a piece from its shine level: its color, its
## alpha at the top level before the glow, its width (a share of the piece's),
## its slant (how far its top leads its bottom, a share of the piece's height),
## how often it comes (ticks) and the share of that time it takes to cross.
@export var shine_color := Color(1.0, 0.97, 0.85)
@export var shine_alpha := 0.55
@export var shine_width := 0.22
@export var shine_slant := 0.4
@export var shine_period_ticks := 150
@export var shine_sweep_part := 0.35
## The glow ringing a piece from its glow level: a color per level (the last
## serves any higher one), its rings (how far each reaches past the piece, in
## art px, and its share of the alpha), and the alpha, which breathes between
## min and max.
@export var glow_colors := PackedColorArray([Color("ffc94a"), Color("6fe3ff"), Color("ff5ad9")])
@export var glow_rings := PackedInt32Array([3, 6, 10, 15])
@export var glow_ring_alpha := PackedFloat32Array([0.26, 0.2, 0.14, 0.08])
@export var glow_alpha_min := 0.45
@export var glow_alpha_max := 0.8
@export var glow_period_ticks := 120
## Before the glow level a piece already has a faint pale glow from `preglow_level` (art review
## 2026-11-10: +1 to +9 could not be told apart): its color and its share of the glow's alpha.
@export var preglow_level := 6
@export var preglow_color := Color("fff1c4")
@export var preglow_alpha := 0.55
## Sparks rising round a fighter whose gear is at its glow level, in the glow's color: how many, how
## high they rise (px), how long one takes (ticks), how wide they spread (px) and their size (px).
@export var spark_count := 6
@export var spark_rise := 78.0
@export var spark_ticks := 80
@export var spark_spread := 26.0
@export var spark_size := 2.2

@export_group("Animation")
## Walk frames: legs_<dir>_1 to legs_<dir>_<walk_frames>. legs_<dir>_0 is standing.
@export var walk_frames := 4
## Ticks each walk frame is shown.
@export var walk_frame_ticks := 6
## How far the body and head rise mid-step while walking (px).
@export var walk_bob := 3.0
## How far the arms swing forward and back while walking (pose units).
@export var walk_arm_swing := 0.5
## How much broader a soldier is drawn by rank (Grunt, Champion, Elite): view only, the sim's size is unchanged.
@export var rank_width: Array[float] = [1.0, 1.07, 1.16]
## Idle breathing: how far the head rises (px) and how fast (radians per tick).
@export var breathe_amount := 0.8
@export var breathe_speed := 0.07
## Bosses and gods move with weight (art pass 2026-11-07, Ricardo: "reflect power and
## strength"): these multiply the lean, the wind-up dip and the step of an attack, the
## idle breath (also slower), the walk bob (a stomp) and add a slow weight shift (px).
@export var boss_lean_mult := 2.2
@export var boss_dip_mult := 5.0
@export var boss_step_mult := 3.0
@export var boss_breathe_mult := 5.0
@export var boss_breathe_speed_mult := 0.45
@export var boss_walk_bob_mult := 2.2
@export var boss_sway := 2.5
## A boss eases into its wind-up pose this much as fast as a fighter, so the telegraph reads from the body.
@export var boss_windup_follow := 0.6
## A boss's strike shakes the screen like a hit of this share of Health (see ArenaView).
@export var boss_slam_shake_share := 22
## Body lean along the facing (px, the head leans 1.5x as far): back in an
## attack's SF, forward in its AF, back when hit or blocking. (Art revamp
## 2026-11-05: about doubled, so the whole body joins a swing.)
@export var lean_startup := -4.0
@export var lean_active := 7.0
@export var lean_hit := -7.0
@export var lean_block := -3.0
## The whole-body move of an attack (art revamp 2026-11-05, render only, the sim's
## position doesn't move): the fighter steps this far along the facing over the
## first `attack_step_ticks` of AF and settles back through RF, and dips this far
## down through SF (a wind-up crouch).
@export var attack_step := 9.0
@export var attack_step_ticks := 4
@export var attack_dip := 3.0
## A dodge: a low crouch (px), a squash and a lean along the way it goes (px).
@export var dodge_crouch := 7.0
@export var dodge_squash := Vector2(1.12, 0.86)
@export var dodge_lean := 9.0
## Torso twist (art revamp 2026-11-06, Ricardo: "still very arm only based"),
## in radians around the vertical axis. A swing coils the torso away from the
## swinging arm through SF and unwinds through it in AF (to `twist_release` of
## the coil past the facing), settling back in RF. Shoulders turn with it; the
## body sprite switches to the next facing once the twist passes 22.5 degrees,
## the head follows at `head_twist_follow` of it, the arm's reach at
## `twist_arm_follow` (so the weapon still lands on the facing at the hit).
## A motion's lateral travel (windup to strike, sideways) scales it from half
## (a straight thrust) to all of it (a sweep); a motion can set "twist" itself.
@export var twist_swing := 0.7
@export var twist_release := 0.8
## The share of SF spent coiling; the rest unwinds to square for the hit.
@export var twist_coil_part := 0.7
@export var head_twist_follow := 0.6
@export var twist_arm_follow := 0.5
## Twist when hit (snapped away from the blow), and the counter-twist of the
## shoulders against the stride while walking.
@export var hit_twist := 0.5
@export var walk_twist := 0.14
## The torso tilts (radians per px of lean) around the hips, toward the way it
## leans, so a lean bends the body instead of sliding it.
@export var tilt_per_lean := 0.012
## The legs plant in a lunge (the walk cycle's stride frame) through an attack's
## AF and this share of its RF, and through a dodge.
@export var lunge_recovery_part := 0.5
## Squash on the hit freeze when hit (x grows, y shrinks by this much), and
## the stretch in the first frames of an attack's AF.
@export var hit_squash := 0.16
## How far the head snaps back in a hit, compared with the usual head lean.
@export var hit_head_snap := 2.6
## A hit knocks the upper body the way it was pushed (art pass 2026-11-10, view only): a jolt of
## `hit_knock` px a tick that a spring pulls back (`hit_knock_stiffness`, `hit_knock_damping`), never
## past `hit_knock_max` px; the head goes `hit_knock_head` as far. A heavier hit (a longer hitstun,
## against `hit_weight_ticks`) leans and knocks more, between `hit_weight_min` and `hit_weight_max`.
@export var hit_knock := 3.2
@export var hit_knock_stiffness := 0.16
@export var hit_knock_damping := 0.7
@export var hit_knock_max := 12.0
@export var hit_knock_head := 1.7
@export var hit_weight_ticks := 20
@export var hit_weight_min := 0.6
@export var hit_weight_max := 1.8
## The attacker bites into a hit that lands: through its hit freeze the lean grows by this and the stretch holds.
@export var impact_lean := 1.4
## The impact ladder in motion (impact pass 2026-11-11, specs/impact-pass.md, view only): how much an
## attack commits the body by its size. Each table has one entry per rung of `ImpactWeight.rung`
## (1 Combo hit, 2 Combo ender and Unique, 3 Special, 4 Super, 5 big Super); a boss's own moves and
## anything that is not an attack keep the plain numbers (as rung 2). Rung 2 is the look from before the
## pass; rung 1 stays quick and near the guard; rungs 4 and 5 are whole-body.
## - `rung_twist`: times the torso's coil in SF and its unwind (twist_swing).
## - `rung_dip`: times the wind-up dip (attack_dip).
## - `rung_lean`: times the lean back in SF and forward in AF (lean_startup, lean_active).
## - `rung_step`: times the step into the blow (attack_step).
## - `rung_head_lead`: px the head leads the body along the facing through the wind-up and the strike.
## - `rung_overshoot`: how far the follow-through carries the swinging arm past its last strike pose
##   (a share of the swing's own travel), early in RF.
## - `rung_hold`: the share of RF that holds the end pose (and the planted legs, the step and the twist)
##   before the return to guard.
## - `rung_freeze_push`: px the attacker drives on into the target through its hit freeze (the strike pose
##   is held at full extension meanwhile: no spring relaxes or overshoots).
## - `rung_off_throw`: how far the free off arm (empty or a shield; not a two-handed grip, a book or a
##   second weapon) reaches out in SF (`off_reach_pose`) and is thrown back for balance in AF
##   (`off_throw_pose`), unless the motion sets its own "off".
@export var rung_twist: Array[float] = [0.75, 1.0, 1.1, 1.4, 1.65]
@export var rung_dip: Array[float] = [0.6, 1.0, 1.4, 2.2, 3.0]
@export var rung_lean: Array[float] = [0.8, 1.0, 1.15, 1.45, 1.75]
@export var rung_step: Array[float] = [0.9, 1.0, 1.1, 1.3, 1.45]
@export var rung_head_lead: Array[float] = [0.0, 0.5, 1.0, 2.5, 4.0]
@export var rung_overshoot: Array[float] = [0.0, 0.12, 0.18, 0.3, 0.4]
@export var rung_hold: Array[float] = [0.0, 0.08, 0.12, 0.22, 0.32]
@export var rung_freeze_push: Array[float] = [0.5, 1.0, 1.5, 2.5, 3.0]
@export var rung_off_throw: Array[float] = [0.0, 0.0, 0.35, 0.8, 1.0]
@export var off_reach_pose := Vector3(0.85, 0.25, 0.1)
@export var off_throw_pose := Vector3(-0.55, 0.65, -0.05)
## Casters plant (round 2, 2026-11-12): a cast is a move of rung `cast_from_rung` or more that swings no
## weapon at a target (reach 0: a projectile, an area or a buff) and is not a Melee Skill (a Melee slam
## or throw with an area keeps its step). A cast takes `cast_step` of the step and of the freeze push, and
## its torso's coil (and unwind) is capped at `cast_twist_max` radians, under the 22.5 degrees where the
## body turns to the next facing, so the chest stays toward the target through a long cast.
@export var cast_from_rung := 3
@export var cast_step := 0.15
@export var cast_twist_max := 0.3
## A long AF (`long_active_ticks` or more, a Starfall or a Cataclysm): the step out holds for
## `active_step_hold` ticks after it lands, then eases back to `active_step_rest` of itself by the last
## AF frame, so the fighter comes back over its shadow instead of standing off it through the whole move.
@export var long_active_ticks := 24
@export var active_step_hold := 10
@export var active_step_rest := 0.3
## The Super's gather (the Super beat): through a Super's SF the fighter crouches and coils with the
## arms drawn in toward `gather_pose` (by `gather_arms` at most) and the body set low (`gather_squash`), peaking at `gather_part` of SF, then
## rises slowly into the motion's own wind-up for the release, lifting `gather_rise` px onto the toes as
## SF ends. `gather_crouch` is times attack_dip. One entry per rung as above (rungs 1 to 3 do not gather).
@export var gather_crouch: Array[float] = [0.0, 0.0, 0.0, 2.5, 3.8]
@export var gather_part: Array[float] = [0.5, 0.5, 0.5, 0.5, 0.6]
@export var gather_rise: Array[float] = [0.0, 0.0, 0.0, 1.5, 3.0]
@export var gather_arms := 0.75
@export var gather_pose := Vector3(0.4, -0.2, -0.55)
## How much the body squashes (wider, shorter) at the deepest of the gather.
@export var gather_squash := 0.06
## The victim sells the blow by the rung of what hit it (ArenaView tells the painter, `note_hit`; with
## no word the plain numbers, as rung 2): times the knock's jolt (`victim_knock`) and its reach
## (`victim_knock_max`, on hit_knock_max), the hit lean (`victim_lean`), the head snap (`victim_head`),
## the freeze squash (`victim_squash`), the knock spring's damping for a longer settle (`victim_settle`,
## never past 0.9) and a fold: px the body and head drop through the hitstun (`victim_fold`).
## A boss is never moved: it only takes `boss_knock` of the jolt, never more than a rung 2 one.
## The jolt is the only reaction of a fighter a blow does not stagger (see unflinched_knock).
@export var victim_knock: Array[float] = [0.55, 1.0, 1.5, 1.9, 2.3]
@export var victim_knock_max: Array[float] = [0.7, 1.0, 1.15, 1.3, 1.4]
@export var victim_lean: Array[float] = [0.6, 1.0, 1.35, 1.6, 1.8]
@export var victim_head: Array[float] = [0.6, 1.0, 1.5, 1.7, 1.9]
@export var victim_squash: Array[float] = [0.5, 1.0, 1.3, 1.6, 1.9]
@export var victim_settle: Array[float] = [0.95, 1.0, 1.0, 1.08, 1.12]
@export var victim_fold: Array[float] = [0.0, 0.0, 1.0, 4.0, 7.0]
@export var boss_knock := 0.35
## A blow that lands without staggering (the target's poise holds, hyperarmor) jolts the upper body by
## this share of a staggering one of its rung.
@export var unflinched_knock := 1.0
## The farthest the head is drawn from where the body puts it (px): a snap, a lead or a trail never takes
## it off the neck (before 2026-11-11 a heavy hit's head snap could float the head a head's width away).
@export var head_reach_max := 6.0
## The farthest the torso is drawn off the hips by the lean and a knock together (px); the tilt carries the rest.
@export var body_reach_max := 15.0
## A fighter leans into a walk (px along the facing); stopping, the spring rocks it back.
@export var walk_lean := 3.0
## Hair trails the head: it lags this share of the head's speed on screen, at most `hair_trail_max` px.
@export var hair_trail := 0.6
@export var hair_trail_max := 3.0
## Rim light (art review 2026-11-10: dark figures vanished on dark floors): the figure's shape in
## `rim_color`, drawn behind it and shifted `rim_offset` px toward the scene's light, so a thin bright
## edge shows on its lit side. Alpha 0 turns it off; off with Reduced effects.
@export var rim_color := Color(1.0, 0.93, 0.8, 0.5)
@export var rim_offset := Vector2(-1.7, -1.3)
## A fighter who is down kneels: squash (wider, shorter) and a lean forward (px).
@export var ko_squash := Vector2(1.1, 0.72)
@export var ko_lean := 4.0
## Down (KO): how far the figure topples over backward around its feet (radians;
## about 1.35 lies it on the floor) and in how many ticks, weapons and all.
@export var ko_fall_angle := 1.35
@export var ko_fall_ticks := 14
@export var attack_stretch := 0.08
## Ticks of AF that stretch.
@export var stretch_ticks := 3
## How the wrist aims a weapon: this much of the facing is added to the arm's
## direction, and lowered arms lift the weapon up by this much times how low
## they hang.
@export var weapon_forward := 0.8
@export var weapon_lift := 1.2
## The smear behind a swing: how many ticks it spans and its color.
@export var trail_length := 4
@export var trail_color := Color(1.0, 0.98, 0.92, 0.55)
## How much of the way to the new arm pose and lean is covered each tick
## outside AF (1 = snap). AF always snaps, so swings stay crisp.
@export var pose_follow := 0.45
## Outside SF and AF the arms, the lean and the dip follow their target on a spring
## (art slice 2026-11-10): each tick the speed keeps `spring_damping` of itself and
## gains `spring_stiffness` of the gap, so a swing overshoots its end pose and
## settles, a heavy weapon bounces as it lands and a hit rocks the body. A strike
## hands `spring_carry` of its own speed to the spring (at most `spring_max_speed`
## a tick). Stiffness 0 turns the spring off (the old ease by pose_follow).
@export var spring_stiffness := 0.2
@export var spring_damping := 0.72
@export var spring_carry := 0.3
@export var spring_max_speed := 0.4
## The head trails the body on a softer spring of its own, so it lags into a lean
## and nods as the body stops.
@export var head_stiffness := 0.16
@export var head_damping := 0.74
## A dodge leaves afterimages: how many, one every this many ticks, each fading
## over `dodge_ghost_life` ticks from `dodge_ghost_color`'s alpha. Off with Reduced effects.
@export var dodge_ghosts := 4
@export var dodge_ghost_every := 3
@export var dodge_ghost_life := 14
@export var dodge_ghost_color := Color(0.72, 0.84, 1.0, 0.34)
## The wind-up (SF) eases faster than other poses, and its pose curve peaks by
## this share of SF and then holds, so the telegraph reads early instead of
## only arriving as the strike lands (Ricardo 2026-11-07: "the telegraphing of
## the moves is a bit too slow"). View only: frame data is untouched.
@export var windup_follow := 0.8
@export var windup_peak := 0.6
## Which motion each attack plays, by action id (a key of `motions`).
## Attacks not listed play `default_motion`.
@export var attack_motions := {}
@export var default_motion := "forward"
## The arm motions, by name. Poses are (forward, outward, up) directions of
## the arm, outward pointing away from the body on that arm's side:
## - "windup": the swinging arm's pose at the end of SF.
## - "strike": the poses it sweeps through in AF (one or more).
## - "off": the other arm's pose through the move (default: its guard).
## - "draw": a bow shot: the string is pulled to the drawing hand through SF
##   (the windup pose is the full draw), let go at AF, with an arrow nocked.
## - "both": true when both arms play the swing (pushes, grabs, slams).
## - "spin": true when the fighter turns around through AF.
## - "barrage": true when the arms take turns punching through AF.
## - "hop": px the whole fighter rises, in an arc over the move's travel (or
##   its AF): jumping kicks and knees.
## - "crouch": px the body and head drop through SF and AF: sweeps, stances.
## - "lean": the body's lean through AF (px, see lean_active), for a whole-body
##   strike like a headbutt or a shoulder.
## - "stride": true to plant the legs wide (walk frame 2) through SF and AF.
## - "kick": a leg kicks out through AF, rising to this many radians above
##   level (see kick_low, kick_length).
## - "kick_flurry": true when the kicks snap out high and low by turns.
## - "unarmed": true for a body move (a knee, a kick, a shout): the weapon
##   hangs low (the rest hold "lowered") instead of being swung.
## - "releases": true when the weapon is thrown: it leaves the hand from AF to
##   the end of the move, when the weapon's own attack is the throw.
## - "wrist": how much the wrist turns the weapon ahead of the arm (default 1,
##   see weapon_forward). Low values let the weapon follow the arm, so an
##   overhead smash raises the weapon high and brings it down on the target.
@export var motions := {}
## Kicking legs (motions with "kick"): how far the foot reaches from the hip,
## the angle it starts from (radians, below level), its width and colors.
@export var kick_length := 30.0
@export var kick_low := -0.5
## RF frames the kicking leg takes to pull back in.
@export var kick_retract_ticks := 6
@export var kick_width := 11.0
@export var kick_leg_color := Color("7a6450")
@export var kick_foot_color := Color("3b2f28")
@export var kick_outline := Color("1a1418")
## How much the kicking leg's lit facets brighten and its shaded ones darken.
@export var kick_facet_contrast := 0.18
## Ticks per 45° turn in a spinning move's AF.
@export var spin_ticks_per_step := 2

@export_group("Rest holds")
## How a weapon is carried while its fighter is free (idle and walking), as
## games and film carry it (docs/content/pose-review.md): raised, near the
## head, not level at the hip. By name: "pose" is the weapon arm's pose
## (forward, outward, up), "aim" the direction the weapon points (the same
## frame, outward turns with the arm's side), "free_off" true to leave the off
## hand free of a two-handed shaft (a staff held in one hand), "sway" how far
## the aim swings forward and back with the stride (0 = rest_sway).
@export var rest_holds := {}
## The hold of each weapon family (a tiered weapon takes its family's), and
## the holds of weapons not listed: one-handed and two-handed.
@export var rest_hold_of := {}
@export var rest_default_one := &"ready"
@export var rest_default_two := &"shoulder"
## How far a carried weapon's aim swings with the stride (pose units).
@export var rest_sway := 0.15
## How much of a weapon's length (weapon.png, grip at the top) lies behind
## the hand, by weapon family: a staff or spear is held a third of the way up
## its shaft, with the butt behind the hand. Default 0 (the art starts at the grip).
@export var grip_behind := {}

@export_group("Guard holds")
## How a weapon is held while its fighter parries, blocks or is in blockstun,
## by name, with the same keys as a rest hold ("pose", "aim", "free_off"): a
## sword's flat held up, a staff or spear across the body, a bow stave held
## upright out in front.
@export var guard_holds := {}
## The guard of each weapon family (a tiered weapon takes its family's), and
## the guards of weapons not listed: one-handed and two-handed.
@export var guard_hold_of := {}
@export var guard_default_one := &"blade"
@export var guard_default_two := &"cross"

@export_group("Dangling weapons")
## Weapons with a chain or a lash that swings freely (flails, whips), by
## weapon id: their weapon.png is only the handle, and the rest is a chain
## of `links` points `link` px apart, swung by physics in the painter. Keys:
## links, link, width, tip_width, color, color_dark, whip (a tapering lash
## whose tip trails), tip_color (no head.png), head_turn (how much head.png
## turns with the last link), gravity, damping, and how hard the chain is
## pulled straight each tick at rest, in SF and in AF (pull_rest,
## pull_startup, pull_active). A head.png is drawn centered on the last link.
@export var dangling := {}
## How far below the feet (px) a dangling chain may hang: the floor.
@export var chain_floor := 2.0
## How much a link resting on the floor is held back from sliding (0 to 1).
@export var chain_floor_friction := 0.6

@export_group("Books")
## Weapons held like a book, not swung (tomes, scrolls), by weapon id: drawn
## upright at the hand, with the point `anchor` (a fraction of weapon.png's
## size) in the hand, and never smeared by the swing trail. A two-handed
## book is held in the off hand, so the main hand is free to cast. With
## "both_hands" it is held between both hands; with "turns" it turns with
## the fighter (weapon_<dir>.png for each art direction, its open face
## toward the fighter's front).
@export var books := {}

@export_group("Bows")
## A bow's string is drawn in code (weapon.png has none): straight between the
## tips at rest, pulled to the drawing hand through the startup of a motion
## with "draw": true, with an arrow nocked until the shot is away.
@export var bow_string := Color("ece0c4")
@export var bow_string_of := {}
@export var bow_string_width := 1.0
@export var bow_arrow_color := Color("a07a46")
@export var bow_arrow_head := Color("c9ced6")
## The arrow's length and how far it flies from the string through AF (px).
@export var bow_arrow_length := 26.0
@export var bow_arrow_fly := 22.0

@export_group("Two-handed weapons")
## Two-handed weapons held in the off hand (bows): drawn centered on the
## hand, across the aim, while the main hand draws.
@export var off_hand_held: Array[StringName] = []
## How far up the shaft from the main hand the off hand grips (px, in 3D).
@export var two_hand_grip := 13.0
## The main hand is pulled back to this much of its reach, holding the butt
## of the shaft near the hip.
@export var two_hand_main_reach := 0.8
## How much of the facing is added to a two-handed shaft's aim, keeping it
## nearer level and pointing ahead.
@export var two_hand_level := 0.6
## How far the off arm may stretch to reach the shaft (x arm length).
@export var grip_stretch := 1.35


## The lengths that grow with the body (px), scaled by `scaled`.
const BODY_LENGTHS: Array[StringName] = [&"art_scale", &"hip_height", &"neck_height", &"shoulder_height",
	&"shoulder_half_width", &"arm_length", &"legs_drop", &"body_drop", &"head_drop", &"head_top_height",
	&"hair_drop", &"walk_bob", &"lean_startup", &"lean_active", &"lean_hit", &"lean_block", &"breathe_amount",
	&"hit_knock", &"hit_knock_max", &"head_reach_max", &"body_reach_max", &"walk_lean", &"hair_trail_max",
	&"kick_length", &"kick_width", &"bow_arrow_length", &"bow_arrow_fly", &"two_hand_grip", &"chain_floor", &"ko_lean"]


## This rig for a body `percent` percent the usual size (races and units
## change the size, docs/design/races.md): every length grows with it, the
## art is drawn that much bigger. 100 is this rig itself.
func scaled(percent: int) -> SpriteRig:
	if percent == 100:
		return self
	var k := percent / 100.0
	var copy: SpriteRig = duplicate()
	for key in BODY_LENGTHS:
		var v: Variant = get(key)
		copy.set(key, roundi(v * k) if v is int else v * k)
	# Chains hang from the hand: their links shrink and grow too.
	copy.dangling = {}
	for id in dangling:
		var spec: Dictionary = dangling[id].duplicate()
		for key in [&"link", &"width", &"tip_width"]:
			if spec.has(key):
				spec[key] = float(spec[key]) * k
		copy.dangling[id] = spec
	return copy
