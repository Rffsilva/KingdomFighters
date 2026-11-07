class_name RaceLook
extends Resource
## How a race looks (art only, docs/design/races.md): the humans' body, arms
## and legs, recolored, with a head of its own. The sim never reads it; the
## list of looks is art/style/races.tres (RaceLooks).

@export var race_id: StringName
## Folder with the race's head_0_<dir> and hair_0_<dir> (art/human/goblin,
## made by tools/lowpoly/goblin.py). Empty: the human's head.
@export_dir var folder := ""
## The folder also holds the race's own body_<dir>, arm and legs_<dir>_<frame>
## (art/human/skeleton, tools/lowpoly/skeleton.py), drawn in place of the
## humans'. The same sizes and places, so every armor and weapon still fits.
@export var own_body := false
## A pile of bones (<folder>/pile.png) is drawn when a fighter of the race is
## defeated and can rise again (RaceData.revive_ticks).
## The skin, eyes, hair and plain clothes' colors, in place of the ones
## a character picks. Alpha 0 leaves that one alone.
@export var skin_color := Color(0, 0, 0, 0)
@export var eye_color := Color(0, 0, 0, 0)
@export var hair_color := Color(0, 0, 0, 0)
@export var clothes_color := Color(0, 0, 0, 0)
## How much bigger the head is drawn than a human's.
@export var head_scale := 1.0

## How the race moves (art only, a multiplier or an offset on the rig's numbers,
## 1 and 0 leave the human's motion alone). Monsters move through the same rig as
## the players, so these are what make a goblin skitter, a troll stomp and a
## skeleton rattle (docs/design/art-style.md, art-bible "Monsters").
## The walk's bob (a troll's footfalls are heavy, a demon glides).
@export var walk_bob_scale := 1.0
## Idle breathing: how deep and how fast.
@export var breathe_scale := 1.0
@export var breathe_speed_scale := 1.0
## How far the body leans into its blows (rig lean_active, motion leans).
@export var lean_scale := 1.0
## The wind-up cue: how far the body leans back and crouches through SF, so a
## soldier's blow reads before it lands (rig lean_startup and a motion's crouch).
@export var windup_scale := 1.0
## Standing posture in px along the facing: positive is hunched forward,
## negative is upright and proud.
@export var hunch := 0.0
## Side to side jitter in px while walking (a goblin's skitter, rattling bones).
@export var skitter := 0.0
## How far the body steps into a blow (rig attack_step): a troll lunges, a skeleton barely moves.
@export var step_scale := 1.0
## An idle shiver in px (rattling bones), fast and small.
@export var rattle := 0.0

## Body language (art only): how the race carries its arms while free, added to
## the guard or rest-hold pose (x forward, y out to the side, z up; see
## CharacterPainter.GUARD). A troll's hang low and out, a goblin's reach forward.
@export var rest_arms := Vector3.ZERO
## How far the arms swing while walking (rig walk_arm_swing): stiff bones swing little.
@export var arm_swing_scale := 1.0
## The arms' wind-up in SF is pushed this much further from the guard, so a big
## race's blow reads from across the room. AF and RF are never touched.
@export var windup_arm_scale := 1.0

## Race effects (view only, off with Reduced effects; ArenaView._race_effects).
## Dust thrown up at each footfall, as a share of a full puff (0 = none).
@export var footfall_dust := 0.0
## px the screen shakes at a footfall near the player (0 = none).
@export var footfall_shake := 0.0
## Motes the body sheds: "" none, "embers" (rise and glow), "bone_dust" (with each
## rattle and footfall), "breath" (a puff from the head now and then).
@export var motes := ""
@export var mote_color := Color(1, 1, 1, 0)
## A glow on the floor under the fighter (a demon's heat), its alpha.
@export var heat_glow := 0.0
