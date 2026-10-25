class_name DungeonLook
extends Resource
## How a dungeon theme is drawn (art only): the floor, the walls and what
## lies on the ground. The sim never reads it; the list of looks is
## art/style/dungeon_looks.tres (DungeonLooks). A theme with no look is drawn
## in the ArtStyle's keep stones (the Crypt).

@export var theme_id: StringName
## Beyond the map, and the three shades the floor tiles alternate between.
@export var void_color := Color(0.07, 0.06, 0.09)
@export var floor_colors: Array[Color] = []
## The walls: the face and the top, and the bars or bricks drawn on the face.
@export var wall_face := Color(0.16, 0.14, 0.19)
@export var wall_top := Color(0.23, 0.2, 0.26)
@export var wall_line := Color(0.1, 0.09, 0.11)
## `brick` (lines across the face) or `fence` (iron bars with pointed tips).
@export var wall_style: StringName = &"brick"
## `none` or `graves`: mounds with headstones scattered on the floor of the
## rooms.
@export var decor: StringName = &"none"
## One floor tile in this many has a grave (graves decor).
@export var decor_every := 8
@export var grave_mound := Color(0.24, 0.19, 0.14)
@export var grave_stone := Color(0.55, 0.55, 0.58)
