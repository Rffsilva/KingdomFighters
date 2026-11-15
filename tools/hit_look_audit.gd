extends SceneTree
## Hit area against picture, measured on the pixels (2026-11-15, Ricardo: "The hitboxes of the skills and their
## animations have nothing to do with each other"). Every Skill (and any other action given by path) is cast
## in an empty arena and drawn by the real ArenaView; each sampled frame is compared with the still arena, and
## the columns that changed are the picture's reach to the left and right of the caster. The sim says where
## the action can hit over the same ticks (the melee box or area on its active frames, every projectile it
## owns, bursts). Screen x is world x whatever the height of a thing, so:
##   scene `e`     caster faces East, nobody near: how far ahead and behind the picture goes against the hit
##   scene `decoy` caster faces East, a dummy stands just past the hit's far end: the picture must not go to it
##   scene `s`     caster faces South: how wide the picture is against the hit
## Flags: FAR (drawn past the hit ahead), SHORT (drawn short of it), BACK (drawn behind where nothing hits),
## WIDE / NARROW (to the sides), DECOY (drawn out to a target the hit cannot reach), NOTHING (nothing drawn).
##
## Needs a display: run under xvfb with the opengl3 driver (tools/hit_look.sh does both, in parallel parts).
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --audio-driver Dummy \
##       --script res://tools/hit_look_audit.gd -- out=/tmp/hla [ids=a,b] [group=might] [stage=look,look]
##       [paths=res://..tres,..] [part=0/4]
##       [set=skills|weapons|bosses] [scenes=e,decoy,s] [step=4] [max=200] [shots=1] [preset=barbarian]
## Writes <out>/rows_<part>.json (one row per action and scene) and, with shots=1, <out>/shots/<id>_<scene>.png:
## the busiest frame with the hit's span (green) and the picture's span (red) marked.
## tools/hit_look_report.py turns the rows into the table and the committed data/hit_look_audit.json.

const ArenaView := preload("res://scripts/game/arena_view.gd")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const Rows := preload("res://tools/hit_look_rows.gd")
const INVENTORY := "res://data/skill_stages_inventory.json"

## The viewport is half the game's 1280x720 and the view is drawn at zoom 0.5; the mask is a quarter of that
## (8 game px a cell: coarse on purpose, the loop over it is the tool's cost).
const VIEW := Vector2i(640, 360)
const ZOOM := 0.5
const CELL := 4
## A pixel counts as picture when a colour channel moved by more than this (of 255): faint washes do not.
const DIFF := 34
## A column counts when at least this many of its mask pixels changed.
const COLUMN_MIN := 2
## Bodies are left out of the picture: this box round a fighter's feet, in game px.
const BODY_HALF := 30.0
const BODY_UP := 118.0
const BODY_DOWN := 14.0
## Anything this close to the caster is its own dressing (a cast mark, an aura, the weapon): never a flag.
const NEAR_PX := 60.0
## The picture may differ from the hit by this much: the larger of TOL_PX and TOL_SHARE of the hit's span.
const TOL_PX := 40.0
const TOL_SHARE := 0.35
## A hit lands on a body whose edge it touches: the hit's span is widened by a body's radius on each side.
const BODY_R := 20.0
## The decoy stands this far past the hit's far end.
const DECOY_GAP := 90.0
const SETTLE := 30
## Ticks measured after the action and its projectiles are over (the after of a stage).
const TAIL := 40
## The dummy that keeps projectiles alive stands this far behind the caster (the arena's wall stops it sooner).
const FAR_PX := 2400
const BOSS_LEVEL := 15

const PRESETS := {
	"barbarian": "barbarian_war_hammer", "gladiator": "gladiator_colosseum_halberd", "wizard": "wizard_staff",
	"scholar": "scholar_litany_scroll", "ranger": "ranger_kestrel_knives", "assassin": "assassin_gloamfrost_spellblade",
	"cleric": "cleric_last_rite_sceptre", "crusader": "crusader_dawnbreaker", "druid": "druid_elderthorn_spear",
	"monk": "monk_windreaper",
}

var args := {}
var _vp := SubViewport.new()
## The twin: the same arena on the same ticks where nobody casts, the still picture each frame is compared with
## (the braziers flicker by the tick).
var _vp_still := SubViewport.new()
var _rows: Array = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_vp.size = VIEW
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.disable_3d = true
	root.add_child(_vp)
	_vp_still.size = VIEW
	_vp_still.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp_still.disable_3d = true
	root.add_child(_vp_still)
	ViewSettings.screen_shake = false
	_run.call_deferred()


func _run() -> void:
	var out: String = args.get("out", "/tmp/hit_look")
	DirAccess.make_dir_recursive_absolute(out + "/shots")
	var jobs := _jobs()
	var part: PackedStringArray = args.get("part", "0/1").split("/")
	var scenes: PackedStringArray = args.get("scenes", "e,decoy,s").split(",")
	var n := 0
	for k in jobs.size():
		if k % int(part[1]) != int(part[0]):
			continue
		var job: Dictionary = jobs[k]
		var action: ActionData = load(job.path)
		if action == null:
			continue
		var stats := _stats(job)
		var reach := {}
		for scene in scenes:
			var row: Dictionary = await _measure(action, stats, scene, reach, out)
			row.id = job.id
			row.path = job.path
			row.kind = job.kind
			row.group = job.get("group", "")
			row.stage = job.get("stage", "")
			row.fingerprint = Rows.fingerprint(action)
			_rows.append(row)
			if scene == "e":
				reach = row
		n += 1
		if n % 10 == 0:
			print("hit_look_audit: %d actions" % n)
			_save(out, part[0])
	_save(out, part[0])
	print("hit_look_audit: done, %d actions, %d rows" % [n, _rows.size()])
	quit()


func _save(out: String, part: String) -> void:
	var f := FileAccess.open("%s/rows_%s.json" % [out, part], FileAccess.WRITE)
	f.store_string(JSON.stringify(_rows, "\t"))
	f.close()


## The actions to measure: every Skill of the inventory and its follow-ups (ids=... picks some), then paths=...
func _jobs() -> Array:
	var jobs := []
	var only: PackedStringArray = args.get("ids", "").split(",", false)
	var seen := {}
	if not args.has("paths") or args.has("ids"):
		var inv: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(INVENTORY))
		for s in inv.skills:
			var chain := [[s.id, s.path]]
			var a: ActionData = load(s.path)
			var guard := 0
			while a != null and a.next_action != null and guard < 6:
				a = a.next_action
				chain.append([String(a.id), a.resource_path])
				guard += 1
			if (args.has("group") and s.group != args.group) or (args.has("stage") and not s.stage in args.stage.split(",")):
				continue
			for link in chain:
				if seen.has(link[0]) or (not only.is_empty() and not link[0] in only):
					continue
				seen[link[0]] = true
				jobs.append({"id": link[0], "path": link[1], "kind": s.kind, "group": s.group, "stage": s.stage,
					"archetype": s.archetype})
	var set_name: String = args.get("set", "skills")
	if set_name == "weapons":
		return _weapon_jobs(only)
	if set_name == "bosses":
		return _boss_jobs(only)
	for p in args.get("paths", "").split(",", false):
		var a: ActionData = load(p)
		if a != null and not seen.has(String(a.id)):
			seen[String(a.id)] = true
			jobs.append({"id": String(a.id), "path": p, "kind": args.get("kind", "move"), "archetype": args.get("preset", "barbarian")})
	return jobs


## set=weapons: every weapon's own attacks (Combo and Unique) with that weapon in hand, and every move of the
## Weapon Master's move sets (enders and Uniques) with the first weapon its family fits.
func _weapon_jobs(only: PackedStringArray) -> Array:
	var jobs := []
	var seen := {}
	var weapons: Array[WeaponData] = []
	for d in DirAccess.open("res://data/weapons").get_directories():
		var path := "res://data/weapons/%s/%s.tres" % [d, d]
		if not ResourceLoader.exists(path):
			continue
		var w: WeaponData = load(path)
		weapons.append(w)
		for a: ActionData in [w.light_attack, w.medium_attack, w.heavy_attack, w.unique]:
			_add_chain(jobs, seen, only, a, {"kind": "weapon", "group": "weapons", "stage": d, "weapon": path})
	var index: WeaponMoveIndex = load("res://data/weapon_moves/index.tres")
	for ms: WeaponMoveSet in index.sets:
		for w in weapons:
			if ms.fits(w):
				for a: ActionData in ms.enders + ms.uniques:
					_add_chain(jobs, seen, only, a, {"kind": "move", "group": "weapons", "stage": String(ms.family),
						"weapon": w.resource_path})
				break
	return jobs


## set=bosses: every special move of every unit (bosses, gods, field bosses, soldiers with a move of their
## own), cast by that unit of its race (the id's first word, else goblin).
func _boss_jobs(only: PackedStringArray) -> Array:
	var jobs := []
	var seen := {}
	for file in DirAccess.get_files_at("res://data/units"):
		if not file.ends_with(".tres"):
			continue
		var unit: UnitData = load("res://data/units/" + file)
		if unit == null or unit.specials.is_empty():
			continue
		var id := file.get_basename()
		var race := id.get_slice("_", 0)
		if not ResourceLoader.exists("res://data/races/%s.tres" % race):
			race = "goblin"
		for a in unit.specials:
			_add_chain(jobs, seen, only, a, {"kind": "boss", "group": "bosses", "stage": id, "unit": id, "race": race})
	return jobs


func _add_chain(jobs: Array, seen: Dictionary, only: PackedStringArray, a: ActionData, base: Dictionary) -> void:
	var guard := 0
	while a != null and guard < 6:
		if not seen.has(String(a.id)) and (only.is_empty() or String(a.id) in only) and a.resource_path != "":
			seen[String(a.id)] = true
			var job := base.duplicate()
			job.id = String(a.id)
			job.path = a.resource_path
			jobs.append(job)
		a = a.next_action
		guard += 1


func _stats(job: Dictionary) -> FighterStats:
	if job.has("unit"):
		# The unit stands still but for the move it is put in (no AI), so its twin stays the still picture.
		var unit: FighterStats = DungeonRunner.soldier_stats(load("res://data/races/%s.tres" % job.race), StringName(job.unit), BOSS_LEVEL)
		unit.ai = null
		unit.ai_attack_interval = 0
		return unit
	if job.has("weapon"):
		var held: FighterStats = PLAYER.duplicate()
		held.weapon = load(job.weapon)
		return held
	var archetype: String = args.get("preset", job.get("archetype", "barbarian"))
	var p: FighterStats = load("res://data/presets/%s.tres" % PRESETS.get(archetype, PRESETS.barbarian))
	var s: FighterStats = PLAYER.duplicate()
	for key in ["weapon", "off_hand", "helm", "gloves", "chest", "pants", "specials", "supers", "strength",
			"intelligence", "dexterity", "spirit", "speed", "carry_weight", "vitality", "level"]:
		s.set(key, p.get(key))
	# A Skill is cast bare-handed unless weapon=<id> says otherwise: the swing of a long weapon (its arc and smear)
	# is the body's motion, measured with the weapons (set=weapons, tests/test_animation_hitbox.gd), not the Skill's
	# picture.
	s.weapon = load("res://data/weapons/%s/%s.tres" % [args.weapon, args.weapon]) if args.has("weapon") else null
	s.off_hand = null
	return s


## Casts `action` once in `scene` and returns the row: the hit's and the picture's span in px from where the
## caster stood (x: ahead for the East scenes, to the side for the South one), and the flags.
func _measure(action: ActionData, stats: FighterStats, scene: String, reach: Dictionary, out: String) -> Dictionary:
	var facing := 2 if scene == "s" else 0
	var decoy_x := maxf(float(reach.get("hit_max", 0.0)), NEAR_PX) + DECOY_GAP if scene == "decoy" else 0.0
	var sim := _sim(stats, facing, decoy_x)
	var still := _sim(stats, facing, decoy_x)
	var view := _view(sim, _vp)
	var still_view := _view(still, _vp_still)
	for t in SETTLE:
		_step(sim, view)
		_step(still, still_view)
	var caster := sim.fighters[0]
	var origin := view.to_screen(caster.pos)
	sim._enter_action(caster, action)
	var w := VIEW.x / CELL
	var h := VIEW.y / CELL
	var hit_min := INF
	var hit_max := -INF
	var union := PackedByteArray()
	union.resize(w * h)
	var best_count := 0
	var best_frame: Image = null
	var step := int(args.get("step", "4"))
	var most := int(args.get("max", "200"))
	var idle := 0
	var frames := 0
	var hit_decoy := false
	for t in most:
		_step(sim, view)
		_step(still, still_view)
		for e in sim.events:
			if e.get("type", "") == "hit" and int(e.get("attacker", -1)) == 0:
				hit_decoy = true
		# Where the action can hit this tick, in px from where the caster stood.
		for span in _hit_spans(sim, caster):
			hit_min = minf(hit_min, span.x - BODY_R)
			hit_max = maxf(hit_max, span.y + BODY_R)
		var busy := caster.status == FighterState.Status.ACTION or _owns_projectile(sim)
		idle = 0 if busy else idle + 1
		if t % step == 0:
			await process_frame
			await RenderingServer.frame_post_draw
			var img := _grab(_vp)
			var data := img.get_data()
			var base_data := _grab(_vp_still).get_data()
			var skip: Array[Rect2] = []
			for f in sim.fighters + still.fighters:
				var feet := view.to_screen(f.pos) * ZOOM / CELL
				var big := maxf(1.0, float(f.stats.radius()) / BODY_R)
				skip.append(Rect2(feet.x - BODY_HALF * big * ZOOM / CELL, feet.y - BODY_UP * big * ZOOM / CELL,
					2.0 * BODY_HALF * big * ZOOM / CELL, (BODY_UP * big + BODY_DOWN) * ZOOM / CELL))
			var count := _mask(base_data, data, w, h, skip, union)
			frames += 1
			if count > best_count:
				best_count = count
				best_frame = img
		if idle > TAIL:
			break
	var seen_min := INF
	var seen_max := -INF
	for x in w:
		var c := 0
		for y in h:
			c += union[y * w + x]
		if c >= COLUMN_MIN:
			var px := (float(x * CELL) + CELL * 0.5) / ZOOM - origin.x
			seen_min = minf(seen_min, px)
			seen_max = maxf(seen_max, px)
	var row := {"scene": scene, "frames": frames, "hit_decoy": hit_decoy, "decoy": decoy_x,
		"hit_min": hit_min if hit_min != INF else 0.0, "hit_max": hit_max if hit_max != -INF else 0.0,
		"hits": hit_min != INF, "drawn": seen_min != INF,
		"seen_min": seen_min if seen_min != INF else 0.0, "seen_max": seen_max if seen_max != -INF else 0.0}
	row.flags = _flags(row)
	if args.get("shots", "0") == "1" and best_frame != null:
		_shot(best_frame, row, origin, "%s/shots/%s_%s.png" % [out, action.id, scene])
	_vp.remove_child(view)
	view.free()
	_vp_still.remove_child(still_view)
	still_view.free()
	return row


## The arena: the caster at the origin, the decoy when `decoy_x` is set, and a dummy at the wall behind the
## caster (a projectile with nobody left to hit is taken away after a few ticks, so somebody must be left;
## behind, so nothing is aimed at it and its being hit does not count as picture).
func _sim(stats: FighterStats, facing: int, decoy_x: float) -> CombatSim:
	var sim := CombatSim.new(CONFIG, 1)
	sim.add_fighter(stats, Vector2i.ZERO, facing)
	var spots := [-Vector2i(Facing.VECTORS[facing]) * FAR_PX / Facing.SCALE]
	if decoy_x > 0.0:
		spots.append(Vector2i(int(decoy_x), 0))
	for spot in spots:
		var d: FighterStats = (PLAYER if stats.unit != null else DUMMY).duplicate()
		d.ai_attack_interval = 0
		sim.add_fighter(d, spot, 4)
	for f in sim.fighters:
		f.super_milli = sim.super_max_milli(f)
	return sim


func _view(sim: CombatSim, vp: SubViewport) -> ArenaView:
	var view := ArenaView.new()
	view.sim = sim
	view.show_hitboxes = false
	view.show_hud = false
	view.play_sounds = false
	view.halo_bars = false
	view.unit_bars = false
	view.zoom = ZOOM
	vp.add_child(view)
	# The light map (soft pools round every effect) and the camera's punch and pull are not the picture's reach.
	view.set_process(false)
	return view


func _step(sim: CombatSim, view: ArenaView) -> void:
	var inputs: Array[SimInput] = []
	for f in sim.fighters:
		inputs.append(SimInput.new())
	sim.step(inputs)
	view.on_step(sim.events)
	view._combos.clear()
	view._popups.clear()
	view._process(0.0)
	view.position = Vector2.ZERO
	view.scale = Vector2(ZOOM, ZOOM)
	if view.scene_light != null:
		view.scene_light.set_process(false)
		view.scene_light.visible = false


func _grab(vp: SubViewport) -> Image:
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.shrink_x2()
	img.shrink_x2()
	return img


func _owns_projectile(sim: CombatSim) -> bool:
	for p in sim.projectiles:
		if p.owner == 0:
			return true
	return false


## The x spans (min, max in px from the arena's origin, where the caster stood) the caster can hit this tick.
func _hit_spans(sim: CombatSim, f: FighterState) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var u := float(CombatSim.UNITS_PER_PX)
	if f.status == FighterState.Status.ACTION and f.phase() == FighterState.Phase.ACTIVE and f.action.has_melee_hitbox():
		if f.action.area_radius > 0:
			var r := float(sim.area_radius_of(f))
			out.append(Vector2(f.pos.x / u - r, f.pos.x / u + r))
		elif f.action.reach > 0:
			var lo := INF
			var hi := -INF
			for c in sim.hitbox_corners(f):
				lo = minf(lo, c.x / u)
				hi = maxf(hi, c.x / u)
			# The cone a Combo attack also covers widens the far end of the box.
			var cone := sim.cone_percent_of(f.action)
			if cone > 0:
				var corners := sim.hitbox_corners(f)
				var tip := (Vector2(corners[1]) + Vector2(corners[2])) * 0.5 / u
				var along := tip - Vector2(f.pos) / u
				var side := along.orthogonal() * cone / 100.0
				lo = minf(lo, minf(tip.x + side.x, tip.x - side.x))
				hi = maxf(hi, maxf(tip.x + side.x, tip.x - side.x))
			out.append(Vector2(lo, hi))
	for p in sim.projectiles:
		if p.owner != 0:
			continue
		var data := p.action.projectile
		var r := float(maxi(data.radius, data.burst_radius))
		if data.burst_radius > 0 and p.ticks_left > 1 and data.speed > 0:
			continue
		out.append(Vector2(p.pos.x / u - r, p.pos.x / u + r))
	return out


## A whole-screen tint (a Super's dimmed room, a sky wash) is mood, not reach: the frame's border says how the
## still picture was tinted (per channel, data = k * base + m, fitted twice, the second time without the
## pixels that did not follow), and the still picture is tinted the same before the two are compared.
const BORDER := 5
const FIT_OUTLIER := 14.0
func _tint(base: PackedByteArray, data: PackedByteArray, w: int, h: int) -> Array:
	var fit := []
	for ch in 3:
		var k := 1.0
		var m := 0.0
		for round in 2:
			var n := 0.0
			var sx := 0.0
			var sy := 0.0
			var sxx := 0.0
			var sxy := 0.0
			for y in h:
				var edge_row := y < BORDER or y >= h - BORDER
				var x := 0
				while x < w:
					if not edge_row and x == BORDER:
						x = w - BORDER
					var i := (y * w + x) * 3 + ch
					var bx := float(base[i])
					var dy := float(data[i])
					x += 1
					if round == 1 and absf(dy - (k * bx + m)) > FIT_OUTLIER:
						continue
					n += 1.0
					sx += bx
					sy += dy
					sxx += bx * bx
					sxy += bx * dy
			var den := n * sxx - sx * sx
			if n < 50.0 or absf(den) < 1.0:
				break
			k = (n * sxy - sx * sy) / den
			m = (sy - k * sx) / n
		fit.append(Vector2(k, m))
	return fit


## Marks in `union` the mask pixels of `data` that differ from `base` outside the `skip` boxes; returns how many.
func _mask(base: PackedByteArray, data: PackedByteArray, w: int, h: int, skip: Array[Rect2], union: PackedByteArray) -> int:
	var fit := _tint(base, data, w, h)
	var plain: bool = absf(fit[0].x - 1.0) < 0.02 and absf(fit[0].y) < 2.0 and absf(fit[1].x - 1.0) < 0.02 \
		and absf(fit[1].y) < 2.0 and absf(fit[2].x - 1.0) < 0.02 and absf(fit[2].y) < 2.0
	var kr: float = fit[0].x
	var mr: float = fit[0].y
	var kg: float = fit[1].x
	var mg: float = fit[1].y
	var kb: float = fit[2].x
	var mb: float = fit[2].y
	var count := 0
	var i := 0
	for y in h:
		for x in w:
			var d := 0
			if plain:
				d = absi(data[i] - base[i])
				if d <= DIFF:
					d = absi(data[i + 1] - base[i + 1])
					if d <= DIFF:
						d = absi(data[i + 2] - base[i + 2])
			else:
				d = absi(data[i] - int(kr * base[i] + mr))
				if d <= DIFF:
					d = absi(data[i + 1] - int(kg * base[i + 1] + mg))
					if d <= DIFF:
						d = absi(data[i + 2] - int(kb * base[i + 2] + mb))
			i += 3
			if d <= DIFF:
				continue
			var inside := false
			for r in skip:
				if r.has_point(Vector2(x, y)):
					inside = true
					break
			if inside:
				continue
			union[y * w + x] = 1
			count += 1
	return count


func _flags(row: Dictionary) -> Array:
	var flags := []
	if not row.drawn:
		if row.hits:
			flags.append("NOTHING")
		return flags
	if not row.hits:
		# A buff, a heal, a familiar: nothing to compare, but a big picture is noted.
		if maxf(absf(row.seen_min), absf(row.seen_max)) > 4.0 * NEAR_PX:
			flags.append("BIGBUFF")
		return flags
	var span: float = row.hit_max - row.hit_min
	var tol := maxf(TOL_PX, TOL_SHARE * span)
	var side: bool = row.scene == "s"
	if row.seen_max > maxf(row.hit_max + tol, NEAR_PX):
		flags.append("WIDE" if side else "FAR")
	if row.seen_max < row.hit_max - tol and row.hit_max > NEAR_PX:
		flags.append("NARROW" if side else "SHORT")
	if row.seen_min < minf(row.hit_min - tol, -NEAR_PX):
		flags.append("WIDE" if side else "BACK")
	if row.seen_min > row.hit_min + tol and row.hit_min < -NEAR_PX:
		flags.append("NARROW" if side else "NOBACK")
	if row.scene == "decoy" and not row.hit_decoy and row.seen_max > row.decoy - BODY_HALF and row.seen_max > row.hit_max + tol:
		flags.append("DECOY")
	var unique := []
	for f in flags:
		if not f in unique:
			unique.append(f)
	return unique


## The busiest frame with the hit's span as green lines and the picture's span as red lines.
func _shot(img: Image, row: Dictionary, origin: Vector2, path: String) -> void:
	var out: Image = img.duplicate()
	var h := out.get_height()
	for pair in [[row.hit_min, Color(0.2, 1.0, 0.3)], [row.hit_max, Color(0.2, 1.0, 0.3)],
			[row.seen_min, Color(1.0, 0.2, 0.2)], [row.seen_max, Color(1.0, 0.2, 0.2)]]:
		var x := int((float(pair[0]) + origin.x) * ZOOM / CELL)
		if x >= 0 and x < out.get_width():
			var green: bool = pair[1].g > 0.5
			out.fill_rect(Rect2i(x, 0 if green else h / 2, 1, h / 2), pair[1])
	out.save_png(path)
