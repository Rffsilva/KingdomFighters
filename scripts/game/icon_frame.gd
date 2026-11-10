class_name IconFrame
extends RefCounted
## The drawing shared by every icon: the tile (a back, a lighter shelf under
## the item and a rim), the tier pips, the weapon type of a Skill, the padlock
## and the rest of the marks. ItemIcon draws them on its nodes; the fight HUD
## draws Skills with them straight on the arena view.

const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")


## The tile: `back` and `shelf` fill it, `rim` outlines it; a `selected` tile
## has a gold wash and a `glow` rim has a faint inner line.
static func draw_tile(canvas: CanvasItem, box: Rect2, back: Color, shelf: Color, rim: Color, selected := false,
		glow := false) -> void:
	var s := box.size.x
	canvas.draw_rect(box, back)
	canvas.draw_rect(Rect2(box.position + Vector2(0, s * 0.62), Vector2(s, s * 0.38)), shelf)
	if selected:
		canvas.draw_rect(box, Color(STYLE.grace_dark, 0.55))
	canvas.draw_rect(box.grow(-1), rim, false, maxf(2.0, s * 0.04))
	if glow:
		canvas.draw_rect(box.grow(-s * 0.06), Color(rim, 0.22), false, maxf(1.0, s * 0.03))


static func draw_pips(canvas: CanvasItem, box: Rect2, tier: int) -> void:
	var s := box.size.x
	var r := s * 0.055
	for k in tier:
		var c := box.position + Vector2(s * 0.12 + k * r * 2.7, s - s * 0.1)
		var diamond := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
		canvas.draw_colored_polygon(diamond, STYLE.tier_pip)
		diamond.append(diamond[0])
		canvas.draw_polyline(diamond, STYLE.ink, 1.0)


## One small round stone per attribute along the top right.
static func draw_attributes(canvas: CanvasItem, box: Rect2, count: int) -> void:
	var s := box.size.x
	var r := s * 0.05
	for k in count:
		var c := Vector2(box.end.x - s * 0.11 - k * r * 2.8, box.position.y + s * 0.11)
		canvas.draw_circle(c, r + 1.0, STYLE.ink)
		canvas.draw_circle(c, r, STYLE.grace_pale)


static func draw_weapon_type(canvas: CanvasItem, box: Rect2, weapon_type: int) -> void:
	var s := box.size.x
	var c := box.position + Vector2(s * 0.2, s * 0.2)
	var r := s * 0.13
	canvas.draw_circle(c, r + 1.5, STYLE.ink)
	match weapon_type:
		ActionData.WeaponClass.MELEE:
			# A sword: the blade up to the right, a guard across it near the hilt.
			canvas.draw_line(c + Vector2(-r * 0.55, r * 0.55), c + Vector2(r * 0.8, -r * 0.8), STYLE.bone, 2.4)
			canvas.draw_line(c + Vector2(-r * 0.7, -r * 0.1), c + Vector2(0.1 * r, r * 0.7), STYLE.bone, 2.0)
			canvas.draw_line(c + Vector2(-r * 0.7, r * 0.7), c + Vector2(-r * 0.4, r * 0.4), STYLE.grace_dark, 2.4)
		ActionData.WeaponClass.MAGIC:
			var star := PackedVector2Array()
			for k in 8:
				star.append(c + Vector2.from_angle(PI / 2 + PI * k / 4.0) * (r * 0.95 if k % 2 == 0 else r * 0.35))
			canvas.draw_colored_polygon(star, STYLE.barrier)
		ActionData.WeaponClass.HOLY:
			var w := r * 0.28
			canvas.draw_rect(Rect2(c + Vector2(-w, -r * 0.9), Vector2(w * 2, r * 1.8)), STYLE.grace_pale)
			canvas.draw_rect(Rect2(c + Vector2(-r * 0.9, -w * 1.5), Vector2(r * 1.8, w * 2)), STYLE.grace_pale)
		ActionData.WeaponClass.RANGED:
			canvas.draw_line(c + Vector2(-r * 0.8, r * 0.8), c + Vector2(r * 0.7, -r * 0.7), STYLE.stamina, 2.0)
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.95, -r * 0.95), c + Vector2(r * 0.2, -r * 0.7),
				c + Vector2(r * 0.7, -r * 0.2)]), STYLE.stamina)
