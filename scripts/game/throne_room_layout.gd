class_name ThroneRoomLayout
extends Resource
## The throne room's floor plan (The castle, step 1): one hall, the door at the south end, the dais and throne at the
## far end, the castle table in the middle, the map table by the west wall, the roll of fighters on a lectern by the east wall, the Steward beside the
## throne. All in pixels, the sim's ground. data/kingdom/throne_room.tres.

const OPEN_LEVEL := 10
const ENABLED_FOR_ALL := true
## Tests turn the room on without anything else.
static var force_on := false
## Walking is faster here than in a fight, like the courtyard (percent).
@export var walk_speed_increase_percent := 25


## Whether the room is shown to players (the one place that says so).
static func available() -> bool:
	return ENABLED_FOR_ALL or force_on or DevTools.enabled()


## The room, centred on 0.
@export var bounds := Rect2i(-420, -330, 840, 640)
@export var spawn := Vector2i(0, 230)
## The door back to the courtyard.
@export var door := Rect2i(-50, 270, 100, 30)
## The dais with the throne, and where the Steward stands.
@export var throne := Rect2i(-80, -280, 160, 60)
@export var steward := Rect2i(110, -280, 50, 22)
@export var table := Rect2i(-100, -60, 200, 100)
@export var roll := Rect2i(300, -40, 70, 40)
## The map table by the west wall (the realm map, 2026-11-13).
@export var map_table := Rect2i(-370, -50, 100, 60)
## The Great Tree's tapestry on the back wall, left of the throne (the passive tree; shown to a level 30 account).
@export var tree := Rect2i(-300, -300, 120, 50)
## How far from a station the character may stand to use it.
@export var reach := 70
## How far round the map table a member may stand to march with the party on a territory (Online, Friends in an
## attack): the table grown by this, so up to three stand side by side. The same rule as the Marshal's yard.
@export var map_party_reach := 70
## Solid pieces the character walks round (the table and the lectern's stand).
@export var solid: Array[Rect2i] = [Rect2i(-100, -60, 200, 100), Rect2i(300, -40, 70, 40), Rect2i(-370, -50, 100, 60)]
@export var dais_rise := 14


## The map table's staging area (pixels): the members standing in it go to an attack together.
func map_yard() -> Rect2i:
	return map_table.grow(map_party_reach)


func half_width() -> int:
	return maxi(-bounds.position.x, bounds.end.x)


func half_height() -> int:
	return maxi(-bounds.position.y, bounds.end.y)


## The sim's rules in the hall: `base`'s, with the room's size and its solid pieces (the game and the server share it).
func room_config(base: SimConfig) -> SimConfig:
	var config: SimConfig = base.duplicate()
	var walls: Array[Rect2i] = []
	walls.append_array(solid)
	config.walls = walls
	config.arena_half_width = half_width()
	config.arena_half_height = half_height()
	config.walk_speed_increase_percent = walk_speed_increase_percent
	return config


## The stations: {id, name, area}. The door is one: Use leaves.
func spots() -> Array[Dictionary]:
	return [
		{"id": &"throne", "name": "Throne", "area": throne.grow(reach / 2)},
		{"id": &"table", "name": "Castle table", "area": table.grow(reach)},
		{"id": &"roll", "name": "Roll of fighters", "area": roll.grow(reach)},
		{"id": &"map", "name": "Map table", "area": map_table.grow(reach)},
		{"id": &"tree", "name": "Great Tree", "area": tree.grow(reach / 2)},
		{"id": &"door", "name": "Door", "area": door.grow(reach / 2)},
	]


func spot_at(p: Vector2i) -> Dictionary:
	for s in spots():
		if (s.area as Rect2i).has_point(p):
			return s
	return {}
