extends SceneTree
## Renders a portrait of every Open World field boss, every god and every dungeon boss (head
## and shoulders, in its own body, armor and weapon, the way the game draws it) to
## art/icons/bosses/<unit id>.png, for the Timeline Manager's tiles (polish round 7,
## 2026-11-12) and wherever a menu names a boss (the Gatekeeper, the Glossary's lands; gods
## and dungeon bosses added in the to-do sweep, 2026-11-12). Needs a display:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##     --script res://tools/gen_boss_portraits.gd -- [ids=<unit id>,...] [facing=1] [size=128]
## The figure is drawn twice: without its weapons to find the body (head top, width), then
## whole; the crop is a square from just above the head, so a tall staff or spear never
## pushes the face out of the frame. Deterministic: same art, same portraits.

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const RIG: SpriteRig = preload("res://art/human/rig.tres")
const OUT := "res://art/icons/bosses/%s.png"
const CELL := Vector2i(900, 1100)
const ZOOM := 2.6
const Y_SCALE := 0.8
const WARMUP := 40
## The crop's side as a share of the body's height, and how far above the head it starts.
const CROP_OF_HEIGHT := 0.62
const HEAD_ROOM := 0.1

var args := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_run.call_deferred()


## The unit ids of every field boss of every land, in the lands' order.
static func field_boss_units() -> Array[String]:
	var out: Array[String] = []
	for region in WorldRun.REGIONS:
		for id in region.boss_camps:
			out.append(region.unit_prefix + String(id))
	return out


## The unit ids of the gods, in the lands' order.
static func god_units() -> Array[String]:
	var out: Array[String] = []
	for region in WorldRun.ALL:
		if region.god != null:
			out.append(String(region.god.unit))
	return out


## The unit ids of every dungeon's bosses, in the dungeons' order.
static func dungeon_boss_units() -> Array[String]:
	var out: Array[String] = []
	for theme in DungeonRun.THEMES:
		for id in theme.bosses:
			out.append(String(id))
	return out


## Every boss with a portrait.
static func all_units() -> Array[String]:
	return field_boss_units() + god_units() + dungeon_boss_units()


func _run() -> void:
	var ids: Array = Array(args.ids.split(",")) if args.has("ids") else all_units()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://art/icons/bosses"))
	for id in ids:
		var bare := await _render(id, false)
		var whole := await _render(id, true)
		var body := bare.get_used_rect()
		if body.size.x <= 0:
			printerr("no figure for ", id)
			continue
		var side := int(body.size.y * CROP_OF_HEIGHT)
		side = maxi(side, int(body.size.x * 0.9))
		var top := body.position.y - int(body.size.y * HEAD_ROOM)
		var cx := body.position.x + body.size.x / 2
		var origin := Vector2i(cx - side / 2, top)
		var crop := Rect2i(origin, Vector2i(side, side)).intersection(Rect2i(Vector2i.ZERO, CELL))
		var img := Image.create(side, side, false, Image.FORMAT_RGBA8)
		img.blit_rect(whole, crop, crop.position - origin)
		var n := int(args.get("size", "128"))
		img.resize(n, n, Image.INTERPOLATE_LANCZOS)
		img.save_png(ProjectSettings.globalize_path(OUT % id))
		print("portrait ", id, " ", crop)
	quit()


## The boss drawn idle on a clear viewport, with or without its weapons.
func _render(id: String, weapons: bool) -> Image:
	var vp := SubViewport.new()
	vp.size = CELL
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var unit: UnitData = load("res://data/units/%s.tres" % id)
	var race: RaceData = load("res://data/races/%s.tres" % id.split("_")[0])
	var stats: FighterStats = DUMMY.with_race(race, unit).equipped_as_soldier()
	stats.ai_attack_interval = 0
	if not weapons:
		stats.weapon = null
		stats.off_hand = null
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(stats, Vector2i(0, 0), int(args.get("facing", "1")))
	var painter := CharacterPainter.new(RIG)
	var feet := Vector2(CELL.x * 0.5, CELL.y - 40) / ZOOM
	for t in WARMUP:
		var idle: Array[SimInput] = [SimInput.new()]
		sim.step(idle)
		for f in sim.fighters:
			painter.simulate(f, feet, Y_SCALE, 0, sim.tick)
	var node := Node2D.new()
	node.scale = Vector2(ZOOM, ZOOM)
	node.draw.connect(func(): painter.draw(node, sim.fighters[0], feet, Y_SCALE, 0, sim.tick, Color.WHITE))
	vp.add_child(node)
	for k in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	vp.queue_free()
	return img
