class_name DungeonLook
extends Resource
## How a dungeon theme is drawn (art only): the floor, the walls and what
## lies on the ground. The sim never reads it; the list of looks is
## art/style/dungeon_looks.tres (DungeonLooks), written by tools/gen_dungeon_looks.py. A theme with no look is drawn
## in the ArtStyle's keep stones (the Crypt).

@export var theme_id: StringName
## Beyond the map, and the three shades the floor tiles alternate between.
@export var void_color := Color(0.07, 0.06, 0.09)
@export var floor_colors: Array[Color] = []
## The floor's stone: `` (flagstones), `plank`, `cobble` or `slab` (TerrainArt.FLOOR_STYLES).
@export var floor_style: StringName = &""
## The walls: the face and the top, and the bars or bricks drawn on the face.
@export var wall_face := Color(0.16, 0.14, 0.19)
@export var wall_top := Color(0.23, 0.2, 0.26)
@export var wall_line := Color(0.1, 0.09, 0.11)
## `brick` (lines across the face) or `fence` (iron bars with pointed tips).
@export var wall_style: StringName = &"brick"
## The scene's light where nothing lights it (SceneLight multiplies the scene by it): the theme's
## mood, cold in a crypt, red in a forge. White is no darkness.
@export var ambient := Color(0.5, 0.5, 0.62)
## The set dressing (DungeonProp): floor decals, wall art, torches and rugs,
## in priority order. See DungeonDressing.
@export var props: Array[DungeonProp] = []
