class_name DungeonProp
extends Resource
## One kind of set dressing in a theme's look (DungeonLook.props): what it is,
## where it goes and how often. Art only: nothing here touches the sim, and the
## same dungeon seed always dresses the same tiles (see DungeonDressing).

## What is drawn; the kinds are listed in DungeonDressing.FLOOR_KINDS,
## WALL_KINDS and ROOM_KINDS.
@export var kind: StringName
## `floor` (a decal on a floor tile, first matching prop wins the tile), `wall`
## (on the face of a wall segment that looks onto the floor) or `room` (one
## piece for a whole room, such as a rug).
@export_enum("floor", "wall", "room") var placement := "floor"
## One tile (segment, room) in this many gets it: a higher number is sparser.
@export var every := 10
## The room kinds it appears in (start, combat, ambush, trap, rest, mini_boss,
## chest, boss, or corridor); empty means every room but the start room.
@export var rooms: Array[StringName] = []
## Main and second color (a rug's border, a banner's emblem, a flame's core).
@export var color := Color.WHITE
@export var color2 := Color.WHITE
## A light source: the glow it casts on the floor (alpha 0 is none), and how
## far, in dungeon pixels.
@export var light := Color(1, 1, 1, 0)
@export var light_radius := 150.0
