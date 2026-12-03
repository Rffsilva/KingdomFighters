class_name CourtyardLayout
extends Resource
## Where things stand in the castle (Kingdom and Online modes), in the sim's pixels: the origin is the middle of the
## castle's ground, y grows toward the camera. Since 2026-11-14 the courtyard is one castle in three wards joined by
## wide stairs (docs/design in specs/castle-courtyard.md): the lower bailey in the south (the gatehouse that is the
## Open World gate, the market street, the Smithy, the Tavern, the Kingdom Bank and the Clock tower), the middle ward
## (the well square, the Armory, the tiltyard to the west with the Pit Marshal at its gate, the training pen and the
## barracks to the east) and the upper ward (the keep with its great hall open at the front, the Helper, the Wardrobe,
## the Skill book, the Herald's tower, the Descent and the sally port). The throne room is the keep's great hall: its
## stations (throne, castle table, map table, roll of fighters, Great Tree) are spots inside it. The walls, the
## fences, the well and the tables are solid (SimConfig.walls); the places the character can use are `spots`. The
## outline is an octagon cut out of the rectangle with stepped solid rects (`outline_cuts`).

## The level the great hall opens at (StopReveal `throne`): from level 1 since 2026-12-03 (Trades; the Marshal stays at 10).
const OPEN_LEVEL := 1
const ENABLED_FOR_ALL := true
## Tests turn the hall on without anything else.
static var force_on := false


## Whether the great hall is shown to players (the one place that says so).
static func hall_available() -> bool:
	return ENABLED_FOR_ALL or force_on or DevTools.enabled()


## The ground of the castle. The sim's arena is as wide as its left and right sides (see half_width) and as tall as
## the higher of its top and bottom; what lies outside the outline is solid.
@export var bounds := Rect2i(-1190, -1060, 2380, 1860)
## The corners of the wall's outline, clockwise from the keep's north-west corner: an octagon. `outline_cuts` turns
## what lies outside it into solid stepped rects.
@export var outline: PackedVector2Array = PackedVector2Array([
	Vector2(-360, -960), Vector2(360, -960), Vector2(820, -740), Vector2(1045, -423), Vector2(1083, 166),
	Vector2(855, 560), Vector2(228, 720), Vector2(170, 720), Vector2(-170, 720), Vector2(-228, 720),
	Vector2(-855, 560), Vector2(-1083, 166), Vector2(-1045, -423), Vector2(-820, -740)])
## How tall the steps of the cut corners are (pixels).
@export var cut_step := 60
## How far in front of a station, chest or gate the character can use it.
@export var reach := 70

## The work yards (Trades step 1), on free ground of the lower bailey, not solid: the threshing floor and the woodyard
## in the east, the scaffold and the stoneyard in the west. Each is its own spot, from level 1.
@export var work_farm := Rect2i(650, 285, 100, 60)
@export var work_lumber := Rect2i(690, 400, 110, 70)
@export var work_build := Rect2i(-700, 285, 110, 70)
@export var work_quarry := Rect2i(-690, 400, 110, 70)
const WORK_YARDS: Array[StringName] = [&"work_farm", &"work_lumber", &"work_quarry", &"work_build"]

## The wards: two inner walls run across the castle, each broken by one wide stair gap in the middle. The upper
## wall (y) lies between the upper ward and the middle ward, the lower wall between the middle ward and the lower
## bailey.
@export var wall_upper_y := -260
@export var wall_lower_y := 250
@export var ward_wall_thickness := 30
@export var stair_x := 0
@export var stair_width := 200

## The keep (upper ward, north): a hall whose inside (`great_hall`) is walkable ground, solid walls on its west,
## north and east sides and an open front `stair_width` wide with steps (`keep_steps`). Its north wall is the
## castle's north wall.
@export var keep := Rect2i(-360, -960, 720, 520)
@export var keep_wall_thickness := 40
## The hall's stations (the throne room's, folded in): the dais with the throne, the Steward beside it, the Great
## Tree's tapestry back left, the castle table in the middle (solid), the map table west (solid), the roll of
## fighters east (solid). Use works inside `reach`.
@export var throne := Rect2i(-80, -895, 160, 60)
@export var steward := Rect2i(110, -895, 50, 22)
@export var tree := Rect2i(-290, -895, 120, 50)
@export var table := Rect2i(-100, -690, 200, 100)
@export var map_table := Rect2i(-290, -690, 100, 60)
@export var roll := Rect2i(190, -690, 70, 40)
@export var dais_rise := 14
## Trades step 2 (the Cook): the hearth in the hall's north-east corner, where the pot is stirred, and the long table to its
## south where the feasts wait (both in the hall's open floor, not solid, with gaps over 50 px around them).
@export var hearth := Rect2i(240, -880, 70, 62)
@export var feast_table := Rect2i(175, -560, 135, 44)
## How far round the map table a member may stand to march with the party on a territory (Online, Friends in an
## attack): the table grown by this, so up to three stand side by side. The same rule as the Marshal's yard.
@export var map_party_reach := 70

## The Herald's tower (Online) west of the keep: its lectern, the staging yard in front of it, and the tower itself.
@export var herald_tower := Rect2i(-740, -690, 160, 120)
@export var herald := Rect2i(-700, -565, 80, 30)
@export var herald_yard := Rect2i(-750, -565, 280, 305)
## The sally port (Survive) at the west wall: the Warden's lectern, his yard in front of it and the port itself.
@export var port := Rect2i(-1010, -520, 150, 110)
@export var arena_master := Rect2i(-960, -405, 80, 30)
@export var survive_yard := Rect2i(-1040, -410, 270, 150)
## The Descent (the dungeon stair) east of the keep: the Gatekeeper's lectern, the gate hall where the party gathers
## before it descends (`hall`, in front of the building) and the great gate's middle (x) in the building's south
## face and its width.
@export var descent := Rect2i(540, -700, 260, 170)
@export var gatekeeper := Rect2i(630, -505, 80, 30)
@export var hall := Rect2i(520, -530, 300, 270)
@export var great_gate_x := 670
@export var great_gate_width := 120
## Where the character appears coming back from a dungeon: in front of the Gatekeeper, and beside the Descent's
## yard.
@export var hall_arrival := Vector2i(670, -400)
@export var spawn_door := Vector2i(480, -350)

## The training pen: the ground inside its fence, where the fight kit works. Its gate is a gap in the left side of
## the fence, from gate_top to gate_bottom (y).
@export var pen := Rect2i(530, -190, 400, 360)
@export var pen_gate_top := -100
@export var pen_gate_bottom := 40
## The gate's two tall posts stand at the gap's ends and stick up this far (pixels) over the fence, so the way out
## is easy to see.
@export var pen_gate_post_extra := 22
@export var fence_thickness := 10
## Fence posts along the fence, this far apart.
@export var fence_post_step := 44
## Where the training dummy stands, inside the pen.
@export var dummy_spot := Vector2i(730, -10)
## The barracks east of the well square, the front the Trainer, the Marshal and the Weapon Master stand before.
@export var barracks := Rect2i(230, -200, 170, 90)

## The tiltyard to the west: a fenced sand ring where two players fight each other for real (Online mode, and the
## Duel Pit's two players on one device, the Pit Marshal's menu). Its gate is a gap in the right side of the fence,
## from duel_gate_top to duel_gate_bottom (y); the Pit Marshal stands at the gate.
@export var duel_ground := Rect2i(-1010, -80, 520, 310)
@export var duel_gate_top := 20
@export var duel_gate_bottom := 160
## Where the two duelists stand (P1, P2), and how close counts as on a mark.
@export var duel_marks: Array[Vector2i] = [Vector2i(-880, 75), Vector2i(-620, 75)]
@export var duel_mark_radius := 38
## The Pit Marshal's lectern at the tiltyard's gate (the NPC stands behind it, to the north).
@export var pit_marshal := Rect2i(-470, -35, 70, 30)
## The spectator stands north of the ring, against the middle ward's upper wall (solid): a player standing on the
## walkway in front of them can take a seat and watch the duel (Online mode).
@export var stands := Rect2i(-1000, -225, 500, 40)
@export var stands_walkway := 48
## Where the character appears coming back from the Duel Pit.
@export var spawn_duel_pit := Vector2i(-430, 45)

## The Celestial Blacksmith's counter (he stands behind it, to the north) and the forge (the Smithy, solid) in the
## lower bailey's west side: upgrade levels with jewels (celestial_blacksmith.gd).
@export var blacksmith := Rect2i(-498, 440, 96, 36)
@export var forge := Rect2i(-520, 330, 140, 70)
## The Tavern: the Gambler's dice table (she stands behind it, to the north) before the building (solid): gold for a
## piece of gear in a chosen slot (gambler.gd).
@export var tavern := Rect2i(-340, 370, 180, 60)
@export var gambler := Rect2i(-290, 445, 96, 36)

## The Trainer's practice rack (he stands behind it, to the north), before the barracks: where levels are picked and
## stat points reset (trainer in characters_screen.gd).
@export var trainer := Rect2i(250, -95, 96, 36)
## The Helper, a figure on the keep's forecourt west of the stairs, who teaches the tutorial a level at a time
## (helper.gd). Not solid.
@export var helper := Rect2i(-230, -405, 60, 24)
## The Weapon Master, a figure by a weapon stand south of the Marshal who sets each weapon family's Combo ender and
## Unique (weapon_master.gd). Not solid.
@export var weapon_master := Rect2i(270, 120, 70, 24)
## The Marshal (Battles step 1), at his map table before the barracks between the Trainer and the Weapon Master: the
## Kingdom's army, hiring and the sieges (marshal.gd). Not solid. Hidden until the mode is on (Marshal.available()).
@export var marshal := Rect2i(275, 15, 80, 24)
## The Marshal's staging area (Online lanes): the party that stands round his map table rides out together.
func marshal_yard() -> Rect2i:
	return marshal.grow(reach)
## The Wardrobe, on the keep's forecourt east of the stairs: opens the Characters screen to pick, edit or create a
## character (wardrobe in characters_screen.gd). Not solid.
@export var wardrobe := Rect2i(140, -405, 110, 30)
## The Skill book (a big book on a lectern) by the Wardrobe, where the Skill quests' themes are read (the Armory's
## Skill book tab). Not solid.
@export var book := Rect2i(320, -405, 50, 24)

## The Clock tower in the lower bailey's east side: the Timeline Manager's counter (he stands behind it, to the
## north) rewinds the Open World's boss yards (timeline_manager.gd, WorldTimeline), the building and the great clock
## on its counter's west end (a tall case clock whose hands run backward). Solid.
@export var clock_tower := Rect2i(100, 370, 200, 70)
@export var timeline := Rect2i(160, 455, 96, 36)
@export var timeline_clock := Rect2i(164, 423, 26, 18)
## The Kingdom Bank (a stone strongroom, the Kingdom's storage as the Armory is the account's) on the lower
## bailey's east side (kingdom_bank.gd). Solid.
@export var kingdom_bank := Rect2i(330, 340, 170, 80)
## The Armory (a timber pavilion with a weapon rack, an armor stand and the account's chest) north-west of the well
## square. Solid. Its menu is the Equipment and Skills screen (gear_chest.gd).
@export var armory := Rect2i(-320, -200, 150, 90)
## The well in the middle of the well square.
@export var well := Rect2i(-55, -59, 110, 70)

## The Open World gate: a gatehouse in the south wall where the road out of the castle starts. Two towers flank a
## passage `open_world_passage` wide in its middle, shut at the wall's face by a portcullis `open_world_portcullis`
## deep; the towers and the portcullis are solid (open_world_walls). The character uses it from `open_world_spot`,
## the passage and the ground north of it; while `open_world_open` is false it is shut.
@export var open_world_gate := Rect2i(-170, 720, 340, 80)
@export var open_world_passage := 120
@export var open_world_portcullis := 20
@export var open_world_spot := Rect2i(-90, 620, 180, 160)
@export var open_world_open := true

## Extra solid corners and bays (the outline's cuts are `outline_cuts`).
@export var bastions: Array[Rect2i] = []

## Paved squares, each a circle (x, y, radius; courtyard pixels): the keep's steps, the well square and the apron
## of the Open World gate. Art only.
@export var plazas: Array[Vector3i] = [Vector3i(0, -380, 150), Vector3i(0, -24, 210), Vector3i(0, 640, 150)]
## Packed earth yards (x, y, radius): the forge and the Smithy's yard.
@export var earth_yards: Array[Vector3i] = [Vector3i(-450, 460, 190), Vector3i(-740, 45, 240), Vector3i(730, 0, 260)]
## Worn paths, as lines of points (courtyard pixels) the painter smooths into curves. Art only: walking is free
## everywhere.
@export var paths: Array[PackedVector2Array] = [
	# The keep's steps and the stairs of the upper wall down to the well square.
	PackedVector2Array([Vector2(0, -440), Vector2(0, -250), Vector2(0, -100)]),
	# The forecourt: west to the Herald's tower and the sally port, east to the Descent.
	PackedVector2Array([Vector2(-100, -340), Vector2(-300, -340), Vector2(-640, -340), Vector2(-900, -330)]),
	PackedVector2Array([Vector2(-640, -340), Vector2(-640, -520)]),
	PackedVector2Array([Vector2(100, -340), Vector2(300, -340), Vector2(520, -350), Vector2(670, -420)]),
	# The tiltyard: the well square to its gate.
	PackedVector2Array([Vector2(-60, 60), Vector2(-250, 90), Vector2(-420, 90), Vector2(-500, 90)]),
	# The training yard: the well square along the barracks' front to the pen's gate.
	PackedVector2Array([Vector2(60, 0), Vector2(250, -30), Vector2(420, -30), Vector2(520, -30)]),
	# The market street: the well square, the lower stairs, the street to the gatehouse.
	PackedVector2Array([Vector2(0, 40), Vector2(0, 250), Vector2(0, 450), Vector2(0, 700)]),
	# The street's branches: the Smithy and the Tavern, the Bank and the Clock tower.
	PackedVector2Array([Vector2(0, 400), Vector2(-250, 410), Vector2(-430, 420)]),
	PackedVector2Array([Vector2(0, 400), Vector2(250, 400), Vector2(400, 440)]),
	PackedVector2Array([Vector2(0, 500), Vector2(-240, 500)]),
	PackedVector2Array([Vector2(0, 500), Vector2(210, 500)]),
]
## The set dressing: {kind, at (courtyard pixels, the footprint's middle)}. Each kind's footprint (DRESSING_FOOTPRINTS)
## is solid; kinds without one (flowers, weeds) are art only. Drawn by the painter. Only nature, lamps and banners
## (Ricardo 2026-11-06: stalls, carts and crates looked usable and weren't).
@export var dressing: Array[Dictionary] = [
	# The keep's steps.
	{"kind": &"lamp", "at": Vector2i(-130, -420)}, {"kind": &"lamp", "at": Vector2i(130, -420)},
	{"kind": &"banner_pole", "at": Vector2i(-150, -300)}, {"kind": &"banner_pole", "at": Vector2i(150, -300)},
	# The forecourt's corners and the sally port.
	{"kind": &"pine", "at": Vector2i(-420, -400)}, {"kind": &"pine", "at": Vector2i(420, -330)},
	{"kind": &"pine", "at": Vector2i(-1060, -330)}, {"kind": &"tree", "at": Vector2i(-470, -300)},
	# The well square.
	{"kind": &"lamp", "at": Vector2i(-160, 40)}, {"kind": &"lamp", "at": Vector2i(160, 40)},
	{"kind": &"tree", "at": Vector2i(-300, -30)}, {"kind": &"flowers", "at": Vector2i(-150, -150)},
	{"kind": &"flowers", "at": Vector2i(150, -150)}, {"kind": &"tree", "at": Vector2i(-300, 200)},
	{"kind": &"tree", "at": Vector2i(400, 200)}, {"kind": &"pine", "at": Vector2i(-540, 200)},
	# The market street.
	{"kind": &"lamp", "at": Vector2i(-80, 330)}, {"kind": &"lamp", "at": Vector2i(80, 330)},
	{"kind": &"lamp", "at": Vector2i(-80, 520)}, {"kind": &"lamp", "at": Vector2i(80, 520)},
	{"kind": &"tree", "at": Vector2i(-760, 420)}, {"kind": &"pine", "at": Vector2i(-880, 330)},
	{"kind": &"tree", "at": Vector2i(640, 420)}, {"kind": &"pine", "at": Vector2i(780, 330)},
	{"kind": &"tree", "at": Vector2i(-760, 560)}, {"kind": &"tree", "at": Vector2i(640, 560)},
	{"kind": &"flowers", "at": Vector2i(-620, 520)}, {"kind": &"weeds", "at": Vector2i(560, 600)},
	{"kind": &"weeds", "at": Vector2i(-560, 620)}, {"kind": &"flowers", "at": Vector2i(500, 520)},
]
## The solid footprint (width, depth; courtyard pixels) of each dressing kind.
const DRESSING_FOOTPRINTS := {
	&"tree": Vector2i(26, 18), &"pine": Vector2i(22, 16), &"lamp": Vector2i(12, 10), &"banner_pole": Vector2i(12, 10),
}

## Where the character appears: coming from the Kingdom screen (the keep's steps), and back from a shop or a
## station. An unknown or retired id (`throne`, the old `duel_pit` yard) is the keep's steps.
@export var spawn := Vector2i(0, -380)
@export var spawn_armory := Vector2i(-245, -80)
@export var spawn_blacksmith := Vector2i(-450, 500)
@export var spawn_kingdom_bank := Vector2i(415, 450)
@export var spawn_trainer := Vector2i(308, -35)
@export var spawn_helper := Vector2i(-200, -362)
@export var spawn_wardrobe := Vector2i(195, -362)
@export var spawn_weapon_master := Vector2i(305, 175)
@export var spawn_book := Vector2i(345, -362)
@export var spawn_open_world := Vector2i(0, 650)
@export var spawn_timeline := Vector2i(208, 525)
@export var spawn_gambler := Vector2i(-242, 515)
@export var spawn_marshal := Vector2i(315, 68)
@export var spawn_arena := Vector2i(-920, -335)
## In the great hall, south of the map table: where a march or a siege comes back to.
@export var spawn_map := Vector2i(-240, -598)


## The yards, west to east, with the id of the handler's spot: where a party gathers.
const YARD_IDS: Array[StringName] = [&"arena", &"online", &"duel_pit", &"dungeon"]


## The ground of the yard of the handler `id` (&"online", &"arena", &"duel_pit" or &"dungeon").
func yard_rect(id: StringName) -> Rect2i:
	match id:
		&"online":
			return herald_yard
		&"arena":
			return survive_yard
		&"duel_pit":
			return pit_yard()
	return hall


## The tiltyard with its gate and the Pit Marshal: where a challenge may be made.
func pit_yard() -> Rect2i:
	return duel_ground.grow(fence_thickness).merge(pit_marshal.grow(reach / 2))


## The lectern of a yard's handler by the handler's spot id.
func lectern_of(id: StringName) -> Rect2i:
	match id:
		&"online":
			return herald
		&"arena":
			return arena_master
		&"duel_pit":
			return pit_marshal
	return gatekeeper


## The inside of the keep's great hall (walkable ground), and its stairs at the front.
func great_hall() -> Rect2i:
	var t := keep_wall_thickness
	return Rect2i(keep.position.x + t, keep.position.y + t, keep.size.x - 2 * t, keep.size.y - 2 * t - keep_wall_thickness)


## The open front of the hall: the gap the front wall leaves, the stairs' ground.
func keep_steps() -> Rect2i:
	return Rect2i(stair_x - stair_width / 2, keep.end.y - keep_wall_thickness, stair_width, keep_wall_thickness)


## The hall's front wall, in two pieces beside the steps.
func keep_front() -> Array[Rect2i]:
	var t := keep_wall_thickness
	var steps := keep_steps()
	return [Rect2i(keep.position.x, steps.position.y, steps.position.x - keep.position.x, t),
		Rect2i(steps.end.x, steps.position.y, keep.end.x - steps.end.x, t)]


## The keep's west and east walls (its north wall is the castle's).
func keep_sides() -> Array[Rect2i]:
	var t := keep_wall_thickness
	return [Rect2i(keep.position.x, keep.position.y, t, keep.size.y), Rect2i(keep.end.x - t, keep.position.y, t, keep.size.y)]


## The wall across the steps while the hall is shut (below the hall's level, StopReveal `throne`).
func hall_door() -> Rect2i:
	return keep_steps()


## The map table's staging area (pixels): the members standing in it go to an attack together.
func map_yard() -> Rect2i:
	return map_table.grow(map_party_reach)


## The hall's solid pieces the character walks round (the tables and the roll's lectern).
func hall_solid() -> Array[Rect2i]:
	return [table, roll, map_table]


## The inner walls: each of the two is broken by the stair gap.
func ward_walls() -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	var gap := stair_width / 2
	for y in [wall_upper_y, wall_lower_y]:
		out.append(Rect2i(bounds.position.x, y, stair_x - gap - bounds.position.x, ward_wall_thickness))
		out.append(Rect2i(stair_x + gap, y, bounds.end.x - stair_x - gap, ward_wall_thickness))
	return out


## The stairs through the upper wall and the lower wall (art, and the ground the gap leaves).
func stairs_upper() -> Rect2i:
	return Rect2i(stair_x - stair_width / 2, wall_upper_y, stair_width, ward_wall_thickness)


func stairs_lower() -> Rect2i:
	return Rect2i(stair_x - stair_width / 2, wall_lower_y, stair_width, ward_wall_thickness)


## The ward of a point (pixels): &"upper", &"middle" or &"lower".
func ward_at(p: Vector2i) -> StringName:
	if p.y < wall_upper_y:
		return &"upper"
	if p.y < wall_lower_y:
		return &"middle"
	return &"lower"


## The ids of the great hall's stations (the throne room's, folded into the courtyard).
const HALL_STATIONS: Array[StringName] = [&"throne", &"table", &"roll", &"map", &"tree", &"hearth", &"feast"]


## The places the character can use: {id, name, area (Rect2i the character's feet must be in)}. The wards' stairs
## aren't one: walking is enough.
func spots() -> Array[Dictionary]:
	var out: Array[Dictionary] = [
		{"id": &"online", "name": "Herald", "area": herald.grow(reach / 2)},
		{"id": &"arena", "name": "Warden", "area": arena_master.grow(reach / 2)},
		{"id": &"duel_pit", "name": "Pit Marshal", "area": pit_marshal.grow(reach / 2)},
		{"id": &"gatekeeper", "name": "Gatekeeper", "area": gatekeeper.grow(reach / 2)},
		{"id": &"armory", "name": "Armory", "area": armory.grow(reach / 2)},
		{"id": &"blacksmith", "name": "Celestial Blacksmith", "area": blacksmith.grow(reach / 2)},
		{"id": &"kingdom_bank", "name": "Kingdom Bank", "area": kingdom_bank.grow(reach / 2)},
		{"id": &"trainer", "name": "Trainer", "area": trainer.grow(reach / 2)},
		{"id": &"helper", "name": "Helper", "area": helper.grow(reach / 2)},
		{"id": &"wardrobe", "name": "Wardrobe", "area": wardrobe.grow(reach / 2)},
		{"id": &"weapon_master", "name": "Weapon Master", "area": weapon_master.grow(reach / 2)},
		{"id": &"book", "name": "Skill book", "area": book.grow(reach / 2)},
		{"id": &"open_world", "name": "Open World gate", "area": open_world_spot},
		{"id": &"timeline", "name": "Timeline Manager", "area": timeline.grow(reach / 2)},
		{"id": &"gambler", "name": "Gambler", "area": gambler.grow(reach / 2)},
	]
	out.append_array([
		{"id": &"work_farm", "name": "Threshing floor", "area": work_farm},
		{"id": &"work_lumber", "name": "Woodyard", "area": work_lumber},
		{"id": &"work_quarry", "name": "Stoneyard", "area": work_quarry},
		{"id": &"work_build", "name": "Scaffold", "area": work_build},
	])
	if Marshal.available():
		out.append({"id": &"marshal", "name": "Marshal", "area": marshal.grow(reach / 2)})
	if hall_available():
		out.append_array([
			{"id": &"throne", "name": "Throne", "area": throne.grow(reach / 2)},
			{"id": &"table", "name": "Castle table", "area": table.grow(reach / 2)},
			{"id": &"roll", "name": "Roll of fighters", "area": roll.grow(reach / 2)},
			{"id": &"map", "name": "Map table", "area": map_table.grow(reach / 2)},
			{"id": &"tree", "name": "Great Tree", "area": tree.grow(reach / 2)},
			{"id": &"hearth", "name": "Hearth", "area": hearth.grow(reach / 2)},
			{"id": &"feast", "name": "Long table", "area": feast_table.grow(reach / 2)},
		])
	out.append({"id": &"stands", "name": "Spectator stands", "area": stands_spot()})
	for k in duel_marks.size():
		var r := duel_mark_radius
		out.append({"id": StringName("duel%d" % k), "name": "Duel mark", "area": Rect2i(duel_marks[k] - Vector2i(r, r),
			Vector2i(r, r) * 2)})
	return out


## The walkway in front of the stands, where a seat is taken.
func stands_spot() -> Rect2i:
	return Rect2i(stands.position.x, stands.end.y, stands.size.x, stands_walkway)


## The mark (0 or 1) whose spot id is `id` ("duel0", "duel1"), or -1.
static func duel_mark_of(id: StringName) -> int:
	# "duel_pit" (the Pit Marshal) is no mark: only the digit after the prefix makes one.
	if String(id).begins_with("duel") and String(id).substr(4).is_valid_int():
		return int(String(id).substr(4))
	return -1


## The spot ids of mark `k` (0 or 1).
static func mark_ids(k: int) -> Array[StringName]:
	return [StringName("duel%d" % k)]


## The fence around the pen, a gap left for the gate, as wall rectangles.
func fence() -> Array[Rect2i]:
	var t := fence_thickness
	var outer := pen.grow(t)
	var out: Array[Rect2i] = [
		Rect2i(outer.position.x, outer.position.y, outer.size.x, t),
		Rect2i(outer.position.x, pen.end.y, outer.size.x, t),
		Rect2i(pen.end.x, pen.position.y, t, pen.size.y),
		Rect2i(outer.position.x, pen.position.y, t, pen_gate_top - pen.position.y),
		Rect2i(outer.position.x, pen_gate_bottom, t, pen.end.y - pen_gate_bottom),
	]
	return out


## The fence around the tiltyard's ring, a gap left for its gate (on the right).
func duel_fence() -> Array[Rect2i]:
	var t := fence_thickness
	var outer := duel_ground.grow(t)
	var out: Array[Rect2i] = [
		Rect2i(outer.position.x, outer.position.y, outer.size.x, t),
		Rect2i(outer.position.x, duel_ground.end.y, outer.size.x, t),
		Rect2i(outer.position.x, duel_ground.position.y, t, duel_ground.size.y),
		Rect2i(duel_ground.end.x, duel_ground.position.y, t, duel_gate_top - duel_ground.position.y),
		Rect2i(duel_ground.end.x, duel_gate_bottom, t, duel_ground.end.y - duel_gate_bottom),
	]
	return out


## The castle's north edge: everything north of the keep's wall and the outline's top.
func north_wall() -> Rect2i:
	var top := int(outline[0].y)
	return Rect2i(bounds.position.x, bounds.position.y, bounds.size.x, top - bounds.position.y)


## Whether a point (pixels) is in a yard (the Dungeon's is the gate hall).
func in_hall(p: Vector2i) -> bool:
	return hall.has_point(p)


## The id of the yard a point (pixels) is in ("online", "arena", "duel_pit" or "dungeon"), or &"".
func yard_at(p: Vector2i) -> StringName:
	for id in YARD_IDS:
		if yard_rect(id).has_point(p):
			return id
	return &""


## The wall along the east edge, and everything beyond it.
func east_wall() -> Rect2i:
	return Rect2i(bounds.end.x, bounds.position.y, bounds.size.x, bounds.size.y)


## The ground south of the castle, solid (the sim's arena is as tall above the middle as below it).
func south_wall() -> Rect2i:
	return Rect2i(bounds.position.x, bounds.end.y, bounds.size.x, half_height() - bounds.end.y)


## What lies outside the outline, as solid stepped rects: the four corners as blocks, and each side that runs
## aslant as bands `cut_step` tall (or wide), each never reaching into the castle.
func outline_cuts() -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	var b := bounds
	var n := outline.size()
	var mid_y := float(b.position.y + b.end.y) / 2.0
	for i in n:
		var a := outline[i]
		var c := outline[(i + 1) % n]
		# The keep's north wall and the Open World gate's face are solid already.
		if is_equal_approx(a.y, c.y) and absf(c.x - a.x) >= 300.0:
			continue
		if absf(c.y - a.y) >= absf(c.x - a.x):
			# Steep: bands by y, solid on the west or the east.
			var west := (a.x + c.x) / 2.0 < 0.0
			var y := minf(a.y, c.y)
			while y < maxf(a.y, c.y):
				var y1 := minf(y + cut_step, maxf(a.y, c.y))
				var xs := [_x_at(a, c, y), _x_at(a, c, y1)]
				if west:
					var x := minf(xs[0], xs[1])
					out.append(Rect2i(b.position.x, int(y), int(x) - b.position.x, int(y1 - y)))
				else:
					var x := maxf(xs[0], xs[1])
					out.append(Rect2i(int(ceilf(x)), int(y), b.end.x - int(ceilf(x)), int(y1 - y)))
				y = y1
		else:
			# Shallow: bands by x, solid on the north or the south.
			var north := (a.y + c.y) / 2.0 < mid_y
			var x := minf(a.x, c.x)
			while x < maxf(a.x, c.x):
				var x1 := minf(x + cut_step, maxf(a.x, c.x))
				var ys := [_y_at(a, c, x), _y_at(a, c, x1)]
				if north:
					var y := minf(ys[0], ys[1])
					out.append(Rect2i(int(x), b.position.y, int(x1 - x), int(y) - b.position.y))
				else:
					var y := maxf(ys[0], ys[1])
					out.append(Rect2i(int(x), int(ceilf(y)), int(x1 - x), b.end.y - int(ceilf(y))))
				x = x1
	# The four corner blocks beyond the first slanted corner of each side.
	for k in [2, 5, 10, 13]:
		var v := outline[k]
		if v.x > 0.0:
			var x := int(v.x)
			out.append(Rect2i(x, b.position.y, b.end.x - x, int(v.y) - b.position.y) if v.y < mid_y else
				Rect2i(x, int(v.y), b.end.x - x, b.end.y - int(v.y)))
		else:
			var x := int(v.x)
			out.append(Rect2i(b.position.x, b.position.y, x - b.position.x, int(v.y) - b.position.y) if v.y < mid_y else
				Rect2i(b.position.x, int(v.y), x - b.position.x, b.end.y - int(v.y)))
	return out


static func _x_at(a: Vector2, c: Vector2, y: float) -> float:
	return a.x + (c.x - a.x) * (y - a.y) / (c.y - a.y)


static func _y_at(a: Vector2, c: Vector2, x: float) -> float:
	return a.y + (c.y - a.y) * (x - a.x) / (c.x - a.x)


## The solid footprint of each piece of set dressing that has one.
func dressing_walls() -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	for d in dressing:
		var size: Vector2i = DRESSING_FOOTPRINTS.get(d.kind, Vector2i.ZERO)
		if size != Vector2i.ZERO:
			out.append(Rect2i(d.at - size / 2, size))
	return out


## The Open World gate's passage (between its towers, up to the portcullis).
func open_world_lane() -> Rect2i:
	var g := open_world_gate
	return Rect2i(g.get_center().x - open_world_passage / 2, g.position.y, open_world_passage,
		g.size.y - open_world_portcullis)


## The Open World gate's solid parts: its two towers and, while it is shut, the portcullis across the end of its passage.
func open_world_walls() -> Array[Rect2i]:
	var g := open_world_gate
	var lane := open_world_lane()
	var out: Array[Rect2i] = [Rect2i(g.position.x, g.position.y, lane.position.x - g.position.x, g.size.y),
		Rect2i(lane.end.x, g.position.y, g.end.x - lane.end.x, g.size.y)]
	if not open_world_open:
		out.append(Rect2i(lane.position.x, lane.end.y, lane.size.x, open_world_portcullis))
	return out


## Everything solid, for SimConfig.walls.
func walls() -> Array[Rect2i]:
	var out: Array[Rect2i] = [stands, armory, blacksmith, timeline, timeline_clock, gambler, kingdom_bank, trainer, well,
		forge, tavern, clock_tower, barracks, descent, herald_tower, port, east_wall(), south_wall(), north_wall(),
		gatekeeper, herald, arena_master, pit_marshal]
	out.append_array(hall_solid())
	out.append_array(keep_sides())
	out.append_array(keep_front())
	out.append_array(ward_walls())
	out.append_array(outline_cuts())
	out.append_array(open_world_walls())
	out.append_array(bastions)
	out.append_array(dressing_walls())
	out.append_array(fence())
	out.append_array(duel_fence())
	return out


## The arena's half width and half height the sim needs to hold the castle.
func half_width() -> int:
	return maxi(-bounds.position.x, bounds.end.x)


func half_height() -> int:
	return maxi(-bounds.position.y, bounds.end.y)


## Whether a point (pixels) is on the tiltyard's ring, inside its fence.
func in_duel_ground(p: Vector2i) -> bool:
	return duel_ground.has_point(p)


## Whether a point (pixels) is inside the pen.
func in_pen(p: Vector2i) -> bool:
	return pen.has_point(p)
