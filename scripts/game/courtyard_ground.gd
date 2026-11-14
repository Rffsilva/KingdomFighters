extends RefCounted
## The castle's ground (courtyard look pass 2026-11-14, view only): the wards are packed earth with grass only along
## the walls and in the corners, the streets are cobbled and kerbed (the market street from the gatehouse to the lower
## stair, the road through the well square to the upper stair, a branch to each building's door), and each stop's
## yard is packed earth. Drawn once on the floor's canvas, after the turf.

const Outside := preload("res://scripts/game/courtyard_outside.gd")

## How far inside the outline the grass fringe reaches (courtyard pixels).
const FRINGE := 105.0
## Streets as [from, to, half width] (courtyard pixels): the market street and the road to the upper stair are wide,
## the branches to each building's door narrow.
const STREETS := [
	[Vector2(0, 730), Vector2(0, 60), 64.0],
	[Vector2(0, -60), Vector2(0, -440), 64.0],
	[Vector2(0, 410), Vector2(-440, 440), 36.0],
	[Vector2(0, 410), Vector2(410, 450), 36.0],
	[Vector2(0, 530), Vector2(-240, 530), 36.0],
	[Vector2(0, 530), Vector2(210, 530), 36.0],
	[Vector2(-60, 50), Vector2(-250, 92), 36.0],
	[Vector2(-250, 92), Vector2(-490, 92), 36.0],
	[Vector2(60, 10), Vector2(300, -30), 36.0],
	[Vector2(300, -30), Vector2(520, -30), 36.0],
	[Vector2(-250, 92), Vector2(-250, -70), 30.0],
	[Vector2(-100, -340), Vector2(-640, -340), 36.0],
	[Vector2(-640, -340), Vector2(-640, -530), 36.0],
	[Vector2(-640, -340), Vector2(-900, -330), 36.0],
	[Vector2(100, -340), Vector2(520, -350), 36.0],
	[Vector2(520, -350), Vector2(660, -420), 36.0],
]
## Packed earth yards before the stops, as [x, y, radius].
const YARDS := [Vector3(415, 450, 96), Vector3(-240, 520, 80), Vector3(208, 520, 80), Vector3(315, 20, 130), Vector3(-245, -70, 100)]


## The earth polygon: the outline moved inward by the fringe.
static func earth_polygon(layout: CourtyardLayout) -> PackedVector2Array:
	return Outside.offset(layout.outline, -FRINGE)


static func in_earth(layout: CourtyardLayout, q: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(q, earth_polygon(layout))


## Packed earth over the wards, scuffed and darker in patches, leaving a grass fringe along the walls.
static func draw_earth(p, canvas: CanvasItem) -> void:
	var layout: CourtyardLayout = p.layout
	var style: ArtStyle = p.style
	var poly := earth_polygon(layout)
	var pts := PackedVector2Array()
	for v in poly:
		pts.append(p.at(v))
	var tone := style.dirt.lightened(0.16)
	TerrainArt.fill(canvas, pts, "earth_0", tone)
	# A ragged soft edge, so the earth meets the turf in patches and not a line.
	var closed := pts.duplicate()
	closed.append(pts[0])
	canvas.draw_polyline(closed, Color(style.dirt_dark, 0.5), 16.0)
	canvas.draw_polyline(closed, Color(style.grass, 0.5), 6.0)
	var bounds := Rect2(layout.bounds)
	for k in 120:
		var q := bounds.position + Vector2(p._noise(k * 3 + 601) * bounds.size.x, p._noise(k * 3 + 602) * bounds.size.y)
		if not Geometry2D.is_point_in_polygon(q, poly):
			continue
		var color := tone.lightened(0.05) if k % 2 == 0 else tone.darkened(0.12)
		canvas.draw_colored_polygon(p._blob(q, 50.0 + p._noise(k * 3 + 603) * 80.0, k + 90), Color(color, 0.5))
	for k in 160:
		var q := bounds.position + Vector2(p._noise(k * 7 + 611) * bounds.size.x, p._noise(k * 7 + 612) * bounds.size.y)
		if not Geometry2D.is_point_in_polygon(q, poly):
			continue
		TerrainArt.draw_prop(canvas, "prop_scuff_%d" % (k % 2), p.at(q), style.dirt_dark, Vector2.ONE * (0.5 + p._noise(k) * 0.6))
	for yard in YARDS:
		p._draw_patch(canvas, Vector2(yard.x, yard.y), yard.z, style.dirt.lightened(0.04), style.dirt_dark, int(yard.x) + 7)


## The cobbled streets: flagstones by the stone (counted as paving, so the kerbs ring them).
static func draw_streets(p, canvas: CanvasItem) -> void:
	var style: ArtStyle = p.style
	var stones := [style.stone_light.lightened(0.06), style.stone_light.lightened(0.12), style.stone_light.lightened(0.02), style.stone_light.lightened(0.09)]
	var step: int = p.STONE_SIZE
	var seen := {}
	for street in STREETS:
		var a: Vector2 = street[0]
		var b: Vector2 = street[1]
		var half: float = street[2]
		var lo := Vector2(minf(a.x, b.x) - half, minf(a.y, b.y) - half)
		var hi := Vector2(maxf(a.x, b.x) + half, maxf(a.y, b.y) + half)
		var y := int(floorf(lo.y / step)) * step
		while y < hi.y:
			var x := int(floorf(lo.x / step)) * step
			while x < hi.x:
				var mid := Vector2(x + step / 2.0, y + step / 2.0)
				var key := Vector2i(x, y)
				if not seen.has(key) and Geometry2D.get_closest_point_to_segment(mid, a, b).distance_to(mid) < half:
					seen[key] = true
					var from: Vector2 = p.at(Vector2(x, y))
					var pick := absi(x * 73856093 ^ y * 19349663) % 7
					TerrainArt.draw_floor(canvas, Rect2(from, p.at(Vector2(x + step, y + step)) - from), pick + int(y / step),
						stones[pick % 4])
					p._paved.append(Rect2(x, y, step, step))
				x += step
			y += step
