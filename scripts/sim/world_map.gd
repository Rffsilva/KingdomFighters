class_name WorldMap
extends RefCounted
## One region's map for one seed (WorldGenerator): where the outpost, camps,
## landmarks and gates stand, the obstacles in the way, the ground it is made
## of and the dressing around each place. Pixels, the origin at the middle of
## the map. Plain data; the same seed gives the same map on every machine.

var region: WorldRegion
var seed_value := 1
## The party size and the monsters' level the map was made for.
var party_size := 1
var monster_level := 1
## Half the map's size in pixels.
var half_px := 3000
## Where the party arrives, and the safe ring round the outpost.
var spawn := Vector2i.ZERO
var outpost := Vector2i.ZERO
var outpost_radius := 380
## The castle gate at the south edge: Interact here leaves for the courtyard (in a god's arena it stands behind the party).
var gate := Vector2i.ZERO
## The lattice's cell size in pixels, and the carved tree (zones; empty in a god's arena: everything is open).
var cell_px := 1200
## Every open cell (x, y in the lattice, row by row); a cell not here is solid.
var open_cells: Array[Vector2i] = []
## The four branches, each a list of cells from the hub outwards, the tip (a boss yard) last.
var branches: Array = []
## The spurs (dungeon mouth, spring, beacon): lists of 1 to 2 cells, tip last. The trunk: cells from the gate's up to the hub.
var spurs: Array = []
var trunk: Array[Vector2i] = []
## The hub clearing: its 2 x 2 cells and its middle in pixels.
var hub_cells: Array[Vector2i] = []
var hub := Vector2i.ZERO
var _open_set := {}
## [{id, purpose, center, radius, chest, fighter (bool), spawns: [{rank, tile (the recipe's tile), pos, fighter}]}]
var camps: Array[Dictionary] = []
## Landmarks: the Beacon Mast (reveals camps) and the Soak Spring (heals).
var mast := Vector2i.ZERO
var spring := Vector2i.ZERO
## The Crypt's mouth, and the leaning gate to the next region.
var crypt_gate := Vector2i.ZERO
## The Hoard Gate (opens once all four field bosses are down) and the four braziers at the outpost, one per boss in
## `region.boss_camps` order.
var hoard_gate := Vector2i.ZERO
var braziers: Array[Vector2i] = []
## The four boss flames, one per boss in `region.boss_camps` order: each stands in its boss's yard, by the chest. Beaten, a
## flame carries the party to that boss's brazier at the hub, and a lit brazier carries it back (WorldRunner.ride_flame).
var flames: Array[Vector2i] = []
## A god's arena rather than a zone: one yard, no landmarks (their places are far off the map).
var arena := false
## The outpost's Quartermaster and bounty board (pixels).
var quartermaster := Vector2i.ZERO
var board := Vector2i.ZERO
## Patrols: [{id, loop: Array[Vector2i] (the points they walk, there and back), spawns: [{rank, tile, off}]}].
var patrols: Array[Dictionary] = []
## The wandering ambush (empty: none): {fighter: Race Fighter id, after: ticks, angle: degrees it comes from}.
var ambush := {}
## The field bosses already beaten by this character (ids), from the sheet; their yards start cleared.
var beaten: Array[StringName] = []
var region_gate := Vector2i.ZERO
## Solid obstacles: [{rect: Rect2i, kind: reeds | wagon | crates | boat | post | wild (a run of solid cells)}].
var obstacles: Array[Dictionary] = []
## The ground in PATCH_PX squares: kind names per row (`ground` is rows x columns).
var ground: Array = []
const PATCH_PX := 600
## Dressing round the places (view only): [{kind, pos, seed}].
var decor: Array[Dictionary] = []


func wall_rects() -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	for o in obstacles:
		out.append(o.rect)
	return out


## The ground kind under pixel `p`.
func ground_at(p: Vector2i) -> StringName:
	var n := ground.size()
	var c := clampi((p.x + half_px) / PATCH_PX, 0, n - 1)
	var r := clampi((p.y + half_px) / PATCH_PX, 0, n - 1)
	return ground[r][c]


## The lattice cell holding pixel `p`.
func cell_of(p: Vector2i) -> Vector2i:
	return Vector2i(floori(float(p.x + half_px) / cell_px), floori(float(p.y + half_px) / cell_px))


## Whether `p` is on open ground: inside an open cell (a god's arena is open all over).
func is_open(p: Vector2i) -> bool:
	if not bounds().has_point(p):
		return false
	if open_cells.is_empty():
		return true
	if _open_set.size() != open_cells.size():
		_open_set.clear()
		for c in open_cells:
			_open_set[c] = true
	return _open_set.has(cell_of(p))


func bounds() -> Rect2i:
	return Rect2i(-half_px, -half_px, half_px * 2, half_px * 2)


## Every place a player must be able to walk to: the gate, camp hearts and chests, landmarks and gates.
func places() -> Array[Vector2i]:
	var out: Array[Vector2i] = [gate, mast, spring, crypt_gate, region_gate, hoard_gate]
	for c in camps:
		out.append(c.center)
		out.append(c.chest)
	return out
