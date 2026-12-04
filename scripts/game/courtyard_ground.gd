extends RefCounted
## The castle's ground (courtyard look pass 2026-11-14, view only): packed earth with grass only along the walls and in
## the corners, and the two main streets cobbled and kerbed (the gatehouse to the square, the square to the keep's
## steps). The quarters' own ground patches and roads are drawn by the painter. Drawn once on the floor's canvas, after
## the turf.

const Outside := preload("res://scripts/game/courtyard_outside.gd")

## How far inside the outline the grass fringe reaches (courtyard pixels).
const FRINGE := 150.0
## Cobbled streets as [from, to, half width] (courtyard pixels): the two main roads, from the gatehouse to the square and
## from the square to the keep's steps. The side quarters' roads are worn earth paths (`CourtyardLayout.paths`).
const STREETS := [
	[Vector2(0, 990), Vector2(0, 340), 64.0],
	[Vector2(0, -70), Vector2(0, -440), 64.0],
]


## The earth polygon: the outline moved inward by the fringe.
static func earth_polygon(layout: CourtyardLayout) -> PackedVector2Array:
	return Outside.offset(layout.outline, -FRINGE)


static func in_earth(layout: CourtyardLayout, q: Vector2) -> bool:
	for quarter in layout.quarters:
		if (quarter.rect as Rect2i).grow(10).has_point(Vector2i(q)):
			return true
	return false


## The castle's ground between the quarters is turf; only the quarters' patches (`CourtyardPainter._draw_quarter_ground`),
## the roads and the clearings at their ends are packed earth (2026-12-04), so empty ground separates the quarters. A
## few scuffs only along the grass fringe's inner edge keep the turf from reading as one flat sheet.
static func draw_earth(p, canvas: CanvasItem) -> void:
	var layout: CourtyardLayout = p.layout
	var style: ArtStyle = p.style
	var poly := earth_polygon(layout)
	var tone := style.dirt.lerp(style.hay, 0.28).lightened(0.12)
	var bounds := Rect2(layout.bounds)
	for k in 70:
		var q := bounds.position + Vector2(p._noise(k * 3 + 601) * bounds.size.x, p._noise(k * 3 + 602) * bounds.size.y)
		if not Geometry2D.is_point_in_polygon(q, poly):
			continue
		canvas.draw_colored_polygon(p._blob(q, 50.0 + p._noise(k * 3 + 603) * 80.0, k + 90), Color(tone.darkened(0.25), 0.16))


## The cobbled streets: flagstones by the stone (counted as paving, so the kerbs ring them).
static func draw_streets(p, canvas: CanvasItem) -> void:
	var style: ArtStyle = p.style
	var stones := [style.stone_light.lightened(0.2), style.stone_light.lightened(0.3), style.stone_light.lightened(0.14), style.stone_light.lightened(0.25)]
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
