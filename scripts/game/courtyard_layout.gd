class_name CourtyardLayout
extends Resource
## Where things stand in the castle (Kingdom and Online modes), in the sim's pixels: the origin is the middle of the
## castle's ground, y grows toward the camera. Since 2026-12-04 the courtyard is one open castle in quarters
## (docs: specs/courtyard-quarters.md): you arrive in the round square with the well, a road leads north to the keep
## and one road to each other quarter. The quarters: the Keep (north: the great hall with the throne, the castle table,
## the map table, the roll of fighters, the Great Tree and the Marshal), the Work yards (north-west: the Cookhouse with
## the hearth and the long table, the four trade yards), the Friends' yard (north-east: the Herald's tower, the staging
## yard, the tiltyard with its stands and the Pit Marshal), Fighters' row (west: the training pen, the Armory, the
## Skill book, the barracks, the Trainer and the Weapon Master), the Market (east: the Smithy, the Tavern and the Kingdom
## Bank) and the Gates (south: the Open World gate, the Clock tower, the Descent with its gate hall and the sally port
## of the Survive door). The walls, the fences, the well and the tables are solid (SimConfig.walls); the places the
## character can use are `spots`. The outline is a polygon cut out of the rectangle with stepped solid rects
## (`outline_cuts`).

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
@export var bounds := Rect2i(-1450, -1060, 2900, 2120)
## The corners of the wall's outline, clockwise from the keep's north-west corner: an octagon. `outline_cuts` turns
## what lies outside it into solid stepped rects.
@export var outline: PackedVector2Array = PackedVector2Array([
	Vector2(-360, -960), Vector2(360, -960), Vector2(1000, -740), Vector2(1300, -400), Vector2(1340, 300),
	Vector2(1080, 800), Vector2(228, 980), Vector2(170, 980), Vector2(-170, 980), Vector2(-228, 980),
	Vector2(-1080, 800), Vector2(-1340, 300), Vector2(-1300, -400), Vector2(-1000, -740)])
## How tall the steps of the cut corners are (pixels).
@export var cut_step := 60
## How far in front of a station, chest or gate the character can use it.
@export var reach := 70

## The Work yards quarter (north-west; Trades): the Cookhouse (a solid building), the hearth in front of it and the
## long table beside it, then the threshing floor, the woodyard, the stoneyard and the scaffold. Each yard is its own
## spot on free ground (not solid), from level 1.
@export var cookhouse := Rect2i(-1040, -540, 180, 80)
@export var work_farm := Rect2i(-700, -520, 100, 60)
@export var work_lumber := Rect2i(-620, -380, 110, 70)
@export var work_build := Rect2i(-780, -260, 110, 70)
@export var work_quarry := Rect2i(-1000, -280, 110, 70)
## Trades step 3: the Angler's pond (its water is solid, the jetty on its bank is the spot), the Armourer's bench in the Work yards
## and the Merchant's stall in the Market (spots on free ground).
@export var work_pond := Rect2i(-520, -525, 90, 45)
@export var pond_water := Rect2i(-560, -610, 140, 65)
@export var work_bench := Rect2i(-600, -205, 110, 60)
@export var work_stall := Rect2i(1060, 195, 110, 60)
## Trades step 4: the Smith's forge, south of the Stoneyard (the Work yards quarter grew to hold it).
@export var work_forge := Rect2i(-1040, -150, 110, 60)
const WORK_YARDS: Array[StringName] = [&"work_farm", &"work_lumber", &"work_quarry", &"work_build", &"work_pond", &"work_bench", &"work_stall", &"work_forge"]

## The quarters: {id, name, rect (the ground patch and what belongs to it), ground (the look of the patch), road (where
## its road ends, courtyard pixels)}. Their rects never overlap; `quarter_at` tells which one a point is in. The square
## (`square`) is no quarter: it is the round ground in the middle where the roads meet.
@export var quarters: Array[Dictionary] = [
	{"id": &"keep", "name": "The Keep", "rect": Rect2i(-360, -960, 720, 520), "ground": &"stone", "road": Vector2i(0, -440)},
	{"id": &"work", "name": "Work yards", "rect": Rect2i(-1100, -610, 700, 520), "ground": &"earth", "road": Vector2i(-560, -250)},
	{"id": &"friends", "name": "Friends' yard", "rect": Rect2i(400, -720, 830, 650), "ground": &"sand", "road": Vector2i(520, -330)},
	{"id": &"fighters", "name": "Fighters' row", "rect": Rect2i(-1290, 20, 950, 410), "ground": &"packed", "road": Vector2i(-840, 260)},
	{"id": &"market", "name": "Market", "rect": Rect2i(470, 20, 730, 280), "ground": &"cobble", "road": Vector2i(1000, 250)},
	{"id": &"gates", "name": "The Gates", "rect": Rect2i(-780, 440, 1560, 560), "ground": &"gate", "road": Vector2i(0, 980)},
]
## The square: a round paved ground (x, y, radius) with the well in the middle, where the character arrives.
@export var square := Vector3i(0, 150, 220)

## The keep (north): a hall whose inside (`great_hall`) is walkable ground, solid walls on its west, north and east
## sides and an open front `keep_steps_width` wide with steps (`keep_steps`). Its north wall is the castle's north wall.
@export var keep_steps_x := 0
@export var keep_steps_width := 200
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
## Trades step 2 (the Cook): the hearth before the Cookhouse, where the pot is stirred, and the long table beside it
## where the feasts wait (open ground in the Work yards, not solid, with gaps over 50 px around them).
@export var hearth := Rect2i(-1030, -445, 70, 50)
@export var feast_table := Rect2i(-890, -440, 135, 44)
## How far round the map table a member may stand to march with the party on a territory (Online, Friends in an
## attack): the table grown by this, so up to three stand side by side. The same rule as the Marshal's yard.
@export var map_party_reach := 70

## The Herald's tower (Online) in the Friends' yard: its lectern, the staging yard in front of it, and the tower itself.
@export var herald_tower := Rect2i(430, -700, 160, 120)
@export var herald := Rect2i(470, -575, 80, 30)
@export var herald_yard := Rect2i(420, -575, 280, 230)
## The sally port (Survive) in the Gates, a free-standing postern: the Warden's lectern, his yard in front of it and the
## port itself.
@export var port := Rect2i(-720, 470, 150, 110)
@export var arena_master := Rect2i(-685, 590, 80, 30)
@export var survive_yard := Rect2i(-770, 585, 270, 150)
## The Descent (the dungeon stair) in the Gates: the Gatekeeper's lectern, the gate hall where the party gathers
## before it descends (`hall`, in front of the building) and the great gate's middle (x) in the building's south
## face and its width.
@export var descent := Rect2i(480, 440, 260, 170)
@export var gatekeeper := Rect2i(570, 635, 80, 30)
@export var hall := Rect2i(460, 610, 300, 230)
@export var great_gate_x := 610
@export var great_gate_width := 120
## Where the character appears coming back from a dungeon: in front of the Gatekeeper, and beside the Descent's
## yard.
@export var hall_arrival := Vector2i(610, 740)
@export var spawn_door := Vector2i(420, 700)

## The training pen (Fighters' row): the ground inside its fence, where the fight kit works. Its gate is a gap in the
## east side of the fence (the side toward the road), from gate_top to gate_bottom (y).
@export var pen := Rect2i(-1240, 40, 380, 340)
@export var pen_gate_top := 190
@export var pen_gate_bottom := 330
## The gate's two tall posts stand at the gap's ends and stick up this far (pixels) over the fence, so the way out
## is easy to see.
@export var pen_gate_post_extra := 22
@export var fence_thickness := 10
## Fence posts along the fence, this far apart.
@export var fence_post_step := 44
## Where the training dummy stands, inside the pen.
@export var dummy_spot := Vector2i(-1050, 210)
## The barracks in Fighters' row, the front the Trainer stands before.
@export var barracks := Rect2i(-540, 50, 170, 90)

## The tiltyard in the Friends' yard: a fenced sand ring where two players fight each other for real (Online mode, and
## the Duel Pit's two players on one device, the Pit Marshal's menu). Its gate is a gap in the west side of the fence,
## from duel_gate_top to duel_gate_bottom (y); the Pit Marshal stands by the gate.
@export var duel_ground := Rect2i(700, -370, 500, 300)
@export var duel_gate_top := -290
@export var duel_gate_bottom := -150
## Where the two duelists stand (P1, P2), and how close counts as on a mark.
@export var duel_marks: Array[Vector2i] = [Vector2i(830, -220), Vector2i(1070, -220)]
@export var duel_mark_radius := 38
## The Pit Marshal's lectern by the tiltyard's gate (the NPC stands behind it, to the north).
@export var pit_marshal := Rect2i(615, -130, 70, 30)
## The spectator stands north of the ring (solid): a player standing on the walkway in front of them can take a seat
## and watch the duel (Online mode).
@export var stands := Rect2i(710, -490, 480, 40)
@export var stands_walkway := 48
## Where the character appears coming back from the Duel Pit.
@export var spawn_duel_pit := Vector2i(650, -220)

## The Celestial Blacksmith's counter (he stands behind it, to the north) and the forge (the Smithy, solid) in the
## Market: upgrade levels with jewels (celestial_blacksmith.gd).
@export var blacksmith := Rect2i(522, 160, 96, 36)
@export var forge := Rect2i(500, 50, 140, 70)
## The Tavern: the Gambler's dice table (she stands behind it, to the north) before the building (solid): gold for a
## piece of gear in a chosen slot (gambler.gd).
@export var tavern := Rect2i(720, 60, 180, 60)
@export var gambler := Rect2i(762, 150, 96, 36)

## The Trainer's practice rack (he stands behind it, to the north), before the barracks: where levels are picked and
## stat points reset (trainer in characters_screen.gd).
@export var trainer := Rect2i(-520, 160, 96, 36)
## The Helper, a figure in the square west of the well, who teaches the tutorial a level at a time (helper.gd). Not solid.
@export var helper := Rect2i(-180, 250, 60, 24)
## The Weapon Master, a figure by a weapon stand south of the road in Fighters' row who sets each weapon family's Combo
## ender and Unique (weapon_master.gd). Not solid.
@export var weapon_master := Rect2i(-600, 330, 70, 24)
## The Marshal (Battles step 1), at his map table in the keep's great hall, east of the castle table: the Kingdom's army,
## hiring and the sieges (marshal.gd). Not solid. Hidden until the mode is on (Marshal.available()).
@export var marshal := Rect2i(190, -560, 80, 24)
## The Marshal's staging area (Online lanes): the party that stands round his map table rides out together.
func marshal_yard() -> Rect2i:
	return marshal.grow(reach)
## The Wardrobe, in the square east of the well: opens the Characters screen to pick, edit or create a
## character (wardrobe in characters_screen.gd). Not solid.
@export var wardrobe := Rect2i(130, 250, 110, 30)
## The Skill book (a big book on a lectern) in Fighters' row between the Armory and the Trainer, where the Skill quests'
## themes are read (the Armory's Skill book tab). Not solid.
@export var book := Rect2i(-660, 215, 50, 24)

## The Clock tower in the Gates: the Timeline Manager's counter (he stands behind it, to the
## north) rewinds the Open World's boss yards (timeline_manager.gd, WorldTimeline), the building and the great clock
## on its counter's west end (a tall case clock whose hands run backward). Solid.
@export var clock_tower := Rect2i(-350, 700, 200, 70)
@export var timeline := Rect2i(-290, 785, 96, 36)
@export var timeline_clock := Rect2i(-286, 753, 26, 18)
## The Kingdom Bank (a stone strongroom, the Kingdom's storage as the Armory is the account's) in the Market
## (kingdom_bank.gd). Solid.
@export var kingdom_bank := Rect2i(980, 40, 170, 80)
## The Armory (a timber pavilion with a weapon rack, an armor stand and the account's chest) in Fighters' row. Solid.
## Its menu is the Equipment and Skills screen (gear_chest.gd).
@export var armory := Rect2i(-820, 50, 150, 90)
## The well in the middle of the square.
@export var well := Rect2i(-55, 115, 110, 70)

## The Open World gate: a gatehouse in the south wall where the road out of the castle starts. Two towers flank a
## passage `open_world_passage` wide in its middle, shut at the wall's face by a portcullis `open_world_portcullis`
## deep; the towers and the portcullis are solid (open_world_walls). The character uses it from `open_world_spot`,
## the passage and the ground north of it; while `open_world_open` is false it is shut.
@export var open_world_gate := Rect2i(-170, 980, 340, 80)
@export var open_world_passage := 120
@export var open_world_portcullis := 20
@export var open_world_spot := Rect2i(-90, 880, 180, 160)
@export var open_world_open := true

## Extra solid corners and bays (the outline's cuts are `outline_cuts`).
@export var bastions: Array[Rect2i] = []

## Paved squares, each a circle (x, y, radius; courtyard pixels): the keep's forecourt, the square and the apron of the
## Open World gate. Art only.
@export var plazas: Array[Vector3i] = [Vector3i(0, -380, 130), Vector3i(0, 150, 220), Vector3i(0, 900, 130)]
## Packed earth clearings (x, y, radius) where each side quarter's road ends. Art only.
@export var earth_yards: Array[Vector3i] = [Vector3i(-560, -250, 90), Vector3i(520, -330, 90), Vector3i(-840, 260, 80),
	Vector3i(1000, 250, 90)]
## Worn roads, as lines of points (courtyard pixels) the painter smooths into curves: from the square to the keep's
## steps and to the gate (cobbled streets over them, `CourtyardGround`), one curved road into each side quarter, and two
## short branches in the Gates. Art only: walking is free everywhere.
@export var paths: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(0, -70), Vector2(0, -250), Vector2(0, -440)]),
	PackedVector2Array([Vector2(0, 370), Vector2(0, 640), Vector2(0, 980)]),
	# The Work yards: from the square's north-west, bending west.
	PackedVector2Array([Vector2(-120, 60), Vector2(-300, -70), Vector2(-450, -170), Vector2(-560, -250)]),
	# The Friends' yard: north-east, to the staging yard's foot.
	PackedVector2Array([Vector2(120, 60), Vector2(280, -80), Vector2(420, -240), Vector2(520, -330)]),
	# Fighters' row: west along y 260 to the pen's gate.
	PackedVector2Array([Vector2(-200, 270), Vector2(-400, 262), Vector2(-640, 260), Vector2(-840, 260)]),
	# The Market: east along y 260.
	PackedVector2Array([Vector2(200, 270), Vector2(400, 262), Vector2(700, 255), Vector2(1000, 250)]),
	# The Gates: the branches at y 640 to the sally port and to the Descent's yard.
	PackedVector2Array([Vector2(0, 640), Vector2(-250, 645), Vector2(-500, 650)]),
	PackedVector2Array([Vector2(0, 640), Vector2(250, 650), Vector2(460, 660)]),
]
## The set dressing: {kind, at (courtyard pixels, the footprint's middle)}. Each kind's footprint (DRESSING_FOOTPRINTS)
## is solid; kinds without one (flowers, weeds) are art only. Drawn by the painter. Only nature and lamps (Ricardo
## 2026-11-06: stalls, carts and crates looked usable and weren't), and since 2026-12-04 far less: lamps only along the
## two main roads, trees only in the castle's empty corners, nothing inside a quarter's ground.
@export var dressing: Array[Dictionary] = [
	# The keep's road and the road to the gate.
	{"kind": &"lamp", "at": Vector2i(-110, -420)}, {"kind": &"lamp", "at": Vector2i(110, -420)},
	{"kind": &"lamp", "at": Vector2i(-90, -230)}, {"kind": &"lamp", "at": Vector2i(90, -230)},
	{"kind": &"lamp", "at": Vector2i(-90, 470)}, {"kind": &"lamp", "at": Vector2i(90, 470)},
	{"kind": &"lamp", "at": Vector2i(-90, 800)}, {"kind": &"lamp", "at": Vector2i(90, 800)},
	# The empty corners: north between the keep and the quarters, and the south-east and south-west bays.
	{"kind": &"tree", "at": Vector2i(-700, -770)}, {"kind": &"pine", "at": Vector2i(-500, -840)},
	{"kind": &"tree", "at": Vector2i(700, -790)}, {"kind": &"pine", "at": Vector2i(520, -850)},
	{"kind": &"tree", "at": Vector2i(-1100, 580)}, {"kind": &"pine", "at": Vector2i(-1000, 660)},
	{"kind": &"tree", "at": Vector2i(1100, 560)}, {"kind": &"pine", "at": Vector2i(1000, 660)},
]
## The solid footprint (width, depth; courtyard pixels) of each dressing kind.
const DRESSING_FOOTPRINTS := {
	&"tree": Vector2i(26, 18), &"pine": Vector2i(22, 16), &"lamp": Vector2i(12, 10), &"banner_pole": Vector2i(12, 10),
}

## Where the character appears: coming from the Kingdom screen (the square), and back from a shop or a station. An
## unknown or retired id (`throne`, the old `duel_pit` yard) is the square.
@export var spawn := Vector2i(0, 300)
@export var spawn_armory := Vector2i(-745, 168)
@export var spawn_blacksmith := Vector2i(570, 224)
@export var spawn_kingdom_bank := Vector2i(1065, 148)
@export var spawn_trainer := Vector2i(-472, 224)
@export var spawn_helper := Vector2i(-150, 302)
@export var spawn_wardrobe := Vector2i(185, 308)
@export var spawn_weapon_master := Vector2i(-565, 382)
@export var spawn_book := Vector2i(-635, 267)
@export var spawn_open_world := Vector2i(0, 905)
@export var spawn_timeline := Vector2i(-242, 849)
@export var spawn_gambler := Vector2i(810, 214)
@export var spawn_marshal := Vector2i(230, -508)
@export var spawn_arena := Vector2i(-645, 648)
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
	return Rect2i(keep_steps_x - keep_steps_width / 2, keep.end.y - keep_wall_thickness, keep_steps_width, keep_wall_thickness)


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


## The quarter of a point (pixels): the id of the quarter whose rect holds it, &"square" in the square, else &"".
func quarter_at(p: Vector2i) -> StringName:
	for q in quarters:
		if (q.rect as Rect2i).has_point(p):
			return q.id
	if Vector2(p - Vector2i(square.x, square.y)).length() <= square.z:
		return &"square"
	return &""


## The quarter `id`'s entry, or {}.
func quarter(id: StringName) -> Dictionary:
	for q in quarters:
		if q.id == id:
			return q
	return {}


## The ids of the great hall's stations (the throne room's, folded into the courtyard).
const HALL_STATIONS: Array[StringName] = [&"throne", &"table", &"roll", &"map", &"tree"]


## The places the character can use: {id, name, area (Rect2i the character's feet must be in)}. The hearth and the long
## table (the Cook's) are in the Work yards, not the hall.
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
		{"id": &"work_pond", "name": "Fish pond", "area": work_pond},
		{"id": &"work_bench", "name": "Armourer's bench", "area": work_bench},
		{"id": &"work_stall", "name": "Merchant's stall", "area": work_stall},
		{"id": &"work_forge", "name": "The forge", "area": work_forge},
		{"id": &"hearth", "name": "Hearth", "area": hearth.grow(reach / 2)},
		{"id": &"feast", "name": "Long table", "area": feast_table.grow(reach / 2)},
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


## The fence around the pen, a gap left for the gate (on the east side, toward the road), as wall rectangles.
func fence() -> Array[Rect2i]:
	var t := fence_thickness
	var outer := pen.grow(t)
	var out: Array[Rect2i] = [
		Rect2i(outer.position.x, outer.position.y, outer.size.x, t),
		Rect2i(outer.position.x, pen.end.y, outer.size.x, t),
		Rect2i(outer.position.x, pen.position.y, t, pen.size.y),
		Rect2i(pen.end.x, pen.position.y, t, pen_gate_top - pen.position.y),
		Rect2i(pen.end.x, pen_gate_bottom, t, pen.end.y - pen_gate_bottom),
	]
	return out


## The fence around the tiltyard's ring, a gap left for its gate (on the west side, toward the Herald's yard).
func duel_fence() -> Array[Rect2i]:
	var t := fence_thickness
	var outer := duel_ground.grow(t)
	var out: Array[Rect2i] = [
		Rect2i(outer.position.x, outer.position.y, outer.size.x, t),
		Rect2i(outer.position.x, duel_ground.end.y, outer.size.x, t),
		Rect2i(duel_ground.end.x, duel_ground.position.y, t, duel_ground.size.y),
		Rect2i(outer.position.x, duel_ground.position.y, t, duel_gate_top - duel_ground.position.y),
		Rect2i(outer.position.x, duel_gate_bottom, t, duel_ground.end.y - duel_gate_bottom),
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
		forge, tavern, clock_tower, barracks, descent, herald_tower, port, cookhouse, east_wall(), south_wall(), north_wall(),
		gatekeeper, herald, arena_master, pit_marshal, pond_water]
	out.append_array(hall_solid())
	out.append_array(keep_sides())
	out.append_array(keep_front())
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
