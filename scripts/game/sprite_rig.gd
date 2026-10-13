class_name SpriteRig
extends Resource
## How a character sprite is put together: where its 4 parts sit and how the
## arms move. Art only: the sim never reads this. Heights and lengths are in
## screen pixels at 1x, measured up from the feet.

## Art is drawn at 2x and shown at this scale (a bit over half size).
@export var art_scale := 0.5

@export_group("Folders")
## Base body parts: head_<dir>.png, body_<dir>.png, legs_<dir>_<frame>.png, arm.png.
@export_dir var base_folder := "res://art/human/base"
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

@export_group("Animation")
## Walk frames: legs_<dir>_1 to legs_<dir>_<walk_frames>. legs_<dir>_0 is standing.
@export var walk_frames := 4
## Ticks each walk frame is shown.
@export var walk_frame_ticks := 6
## How far the body and head rise mid-step while walking (px).
@export var walk_bob := 1.5
## How far the arms swing forward and back while walking (pose units).
@export var walk_arm_swing := 0.35
## Idle breathing: how far the head rises (px) and how fast (radians per tick).
@export var breathe_amount := 0.8
@export var breathe_speed := 0.07
## Body lean along the facing (px, the head leans 1.5x as far): back in an
## attack's SF, forward in its AF, back when hit or blocking.
@export var lean_startup := -1.5
@export var lean_active := 3.0
@export var lean_hit := -3.0
@export var lean_block := -1.5
## Squash on the hit freeze when hit (x grows, y shrinks by this much), and
## the stretch in the first frames of an attack's AF.
@export var hit_squash := 0.08
@export var attack_stretch := 0.04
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
## How each attack swings the arm, by action id: "forward" (jab or thrust),
## "outward" (hook, a horizontal swing in from the side), "updown" (overhead
## swing), "uppercut" (low to overhead), "dash" (both arms trail behind),
## "beam" (both hands pushed out), "barrage" (arms take turns punching) or
## "grab" (both arms reach out).
## Attacks not listed use "forward".
@export var attack_motions := {}
