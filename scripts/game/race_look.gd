class_name RaceLook
extends Resource
## How a race looks (art only, docs/design/races.md): the humans' body, arms
## and legs, recolored, with a head of its own. The sim never reads it; the
## list of looks is art/style/races.tres (RaceLooks).

@export var race_id: StringName
## Folder with the race's head_0_<dir> and hair_0_<dir> (art/human/goblin,
## made by tools/lowpoly/goblin.py). Empty: the human's head.
@export_dir var folder := ""
## The skin, eyes, hair and plain clothes' colors, in place of the ones
## a character picks. Alpha 0 leaves that one alone.
@export var skin_color := Color(0, 0, 0, 0)
@export var eye_color := Color(0, 0, 0, 0)
@export var hair_color := Color(0, 0, 0, 0)
@export var clothes_color := Color(0, 0, 0, 0)
## How much bigger the head is drawn than a human's.
@export var head_scale := 1.0
