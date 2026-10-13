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
@export var walk_frames := 4
## Ticks each walk frame is shown.
@export var walk_frame_ticks := 6
## How each attack swings the arm, by action id: "forward" (jab or thrust),
## "outward" (hook, a horizontal swing in from the side), "updown" (overhead
## swing), "uppercut" (low to overhead), "dash" (both arms trail behind),
## "beam" (both hands pushed out), "barrage" (arms take turns punching) or
## "grab" (both arms reach out).
## Attacks not listed use "forward".
@export var attack_motions := {}
