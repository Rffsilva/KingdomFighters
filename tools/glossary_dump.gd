extends SceneTree
## Dumps the Glossary for the new client (next/src/ui/data/glossary.json): every part's blocks with the
## entry icons, the buff rows, the attribute rows and the lands, wording untouched.
##   godot --headless --path . --script res://tools/glossary_dump.gd -- out=<file.json>

const Glossary := preload("res://scripts/game/glossary.gd")
const View := preload("res://scripts/game/glossary_view.gd")
const STYLE: ArtStyle = preload("res://art/style/kingdom.tres")
const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const BuffIcons := preload("res://scripts/game/buff_icons.gd")

func _initialize() -> void:
	var out_path := "/tmp/glossary.json"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out_path = a.substr(4)
	var res := {"groups": [], "parts": {}}
	for g in View.GROUPS:
		res.groups.append({"name": g[0], "parts": g[1].map(func(x): return String(x))})
	for id in Glossary.TOPICS.keys():
		var blocks := []
		for b in Glossary.blocks(id, CONFIG, STYLE.grace):
			var o := {"kind": String(b.kind), "title": b.title, "text": b.text}
			if b.kind == &"entry":
				o["icon"] = _icon_for(b.title)
			blocks.append(o)
		var pi: Array = View.PART_ICONS.get(id, ["", &""])
		res.parts[String(id)] = {"title": Glossary.TOPICS[id], "icon": _spec(pi[0]), "tint": _hex(pi[1]), "blocks": blocks}
	res["buffs"] = _buffs()
	res["attributes"] = _attributes()
	res["lands"] = _lands()
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(res, "  "))
	f.close()
	quit()


func _hex(key) -> String:
	if key == &"" or key == "":
		return ""
	var c = STYLE.get(key)
	return "#" + (c as Color).to_html(false) if c is Color else ""


func _spec(s: String) -> String:
	if s.begins_with("archetype:"):
		var path := "res://data/archetypes/%s.tres" % s.substr(10)
		var tex: Texture2D = ItemIcons.archetype_texture(load(path)) if ResourceLoader.exists(path) else null
		return _spec(tex.resource_path) if tex else ""
	if s.begins_with("rank:"):
		return "menu/rank_" + s.substr(5)
	return s.replace("res://art/icons/", "").replace("res://art/ui/", "ui/").replace("res://art/", "art/").trim_suffix(".png")


func _icon_for(title: String) -> Dictionary:
	if View.TERM_ICONS.has(title):
		var t: Array = View.TERM_ICONS[title]
		return {"i": _spec(t[0]), "tint": _hex(t[1])}
	var d := View._data_icons()
	if d.has(title):
		var tex: Texture2D = d[title]
		return {"i": _spec(tex.resource_path), "tint": ""}
	return {}


func _buffs() -> Array:
	var rows := []
	for effect in BuffTiers.Effect.values():
		var chips := []
		for v in BuffIcons.TIERS.steps(effect):
			chips.append(Glossary.BUFF_FORMATS[effect] % v)
		rows.append({"key": String(BuffIcons.KEYS[effect]), "name": BuffIcons.NAMES[effect], "tint": "#" + BuffIcons.color(STYLE, effect).to_html(false), "chips": chips})
	return rows


func _attributes() -> Array:
	var out := []
	var t: AttributeTable = GearAttributes.TABLE
	for group in View.ATTRIBUTE_SCOPES:
		var rows := []
		for g in t.attributes:
			if g.retired_into != &"" or g.scope != group[0]:
				continue
			var look: Array = View.ATTRIBUTE_ICONS.get(AttributeData.Effect.keys()[g.effect], [])
			var unit := "%" if g.description.contains("{v}%") else ""
			var chips := []
			for k in AttributeTable.SIZES:
				chips.append(g.value_text(k) + unit)
			var spec := _spec(look[0]) if not look.is_empty() else ""
			var tint := _hex(look[1]) if not look.is_empty() else ""
			if spec.begins_with("ui/buffs/"):
				var bi := BuffIcons.KEYS.find(StringName(spec.get_file()))
				if bi >= 0:
					tint = "#" + BuffIcons.color(STYLE, bi).to_html(false)
			rows.append({"id": String(g.id), "name": g.display_name, "text": g.description.replace("{v}", "X"), "icon": spec, "tint": tint, "chips": chips})
		out.append({"name": group[2], "icon": _spec(group[1]), "rows": rows})
	return out


func _lands() -> Array:
	var out := []
	var lands: Array[WorldRegion] = WorldRun.REGIONS.duplicate()
	lands.sort_custom(func(a: WorldRegion, b: WorldRegion): return a.levels.x < b.levels.x)
	for region in lands:
		var o := {"name": region.name, "levels": [region.levels.x, region.levels.y], "emblem": _spec(TimelineManager.emblem_path(region)), "god": "", "godIcon": ""}
		if region.arena != null and region.arena.god != null:
			o["god"] = region.arena.god.display_name
			o["godIcon"] = "bosses/" + String(region.arena.god.unit)
		o["bosses"] = region.boss_camps.map(func(id): return {"name": WorldRun.boss_name(region, id), "icon": _spec(TimelineManager.portrait_path(region, id))})
		out.append(o)
	return out
