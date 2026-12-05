extends SceneTree
## Writes every `.tres` under res://data (and the other folders given) as JSON, so the TypeScript port reads the same numbers.
##   godot --headless --path . --script res://tools/export_data.gd -- <out dir> [folder ...]
## One JSON file per resource at <out dir>/<path under res://>.json. A resource is {"$class": "ActionData", "$path": "res://...", fields...};
## a resource kept in its own file is written as {"$ref": "res://..."}; one declared inside the file is written inline.
## Types: Vector2i {"$v2i":[x,y]}, Vector2 {"$v2":[x,y]}, Vector3i {"$v3i":[x,y,z]}, PackedVector2Array a list of {"$v2"}, Rect2i {"$r2i":[x,y,w,h]}, Color {"$color":"#rrggbbaa"}, StringName as text,
## packed arrays as plain arrays, enums as their integer.
## Part of the migration (docs: "Migration plan: Kingdom Fighters to PixiJS and TypeScript", Phase 1).

var _count := 0
var _failed: Array[String] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "/tmp/kf-data"
	var folders: Array[String] = []
	for i in range(1, args.size()):
		folders.append(args[i])
	if folders.is_empty():
		folders = ["res://data"]
	for folder in folders:
		_walk(folder, out_dir)
	print("exported ", _count, " resources to ", out_dir, ", ", _failed.size(), " failed")
	for f in _failed:
		print("  failed: ", f)
	quit(1 if _failed.size() > 0 else 0)


func _walk(dir_path: String, out_dir: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for sub in dir.get_directories():
		_walk(dir_path.path_join(sub), out_dir)
	for file in dir.get_files():
		if file.ends_with(".tres") or file.ends_with(".res"):
			_export(dir_path.path_join(file), out_dir)


func _export(path: String, out_dir: String) -> void:
	var res := ResourceLoader.load(path)
	if res == null:
		_failed.append(path)
		return
	var json := JSON.stringify(_value(res, path), "\t", false)
	var rel := path.trim_prefix("res://")
	var target := out_dir.path_join(rel + ".json")
	DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	var f := FileAccess.open(target, FileAccess.WRITE)
	if f == null:
		_failed.append(path + " (cannot write)")
		return
	f.store_string(json)
	f.close()
	_count += 1


func _value(v: Variant, owner_path: String = "") -> Variant:
	match typeof(v):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING:
			return v
		TYPE_STRING_NAME:
			return String(v)
		TYPE_VECTOR2I:
			return {"$v2i": [v.x, v.y]}
		TYPE_VECTOR2:
			return {"$v2": [v.x, v.y]}
		TYPE_VECTOR3I:
			return {"$v3i": [v.x, v.y, v.z]}
		TYPE_PACKED_VECTOR2_ARRAY:
			var pts := []
			for pt in v:
				pts.append({"$v2": [pt.x, pt.y]})
			return pts
		TYPE_RECT2I:
			return {"$r2i": [v.position.x, v.position.y, v.size.x, v.size.y]}
		TYPE_COLOR:
			return {"$color": "#" + v.to_html(true)}
		TYPE_ARRAY:
			var out := []
			for item in v:
				out.append(_value(item, owner_path))
			return out
		TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_STRING_ARRAY, TYPE_PACKED_BYTE_ARRAY:
			return Array(v)
		TYPE_DICTIONARY:
			var out := {}
			for k in v:
				out[str(k)] = _value(v[k], owner_path)
			return out
		TYPE_OBJECT:
			if v == null:
				return null
			if v is Resource:
				var r: Resource = v
				var own_file := r.resource_path != "" and not r.resource_path.contains("::")
				if own_file and r.resource_path != owner_path:
					return {"$ref": r.resource_path}
				return _resource(r)
			return null
	return str(v)


func _resource(r: Resource) -> Dictionary:
	var out := {"$class": r.get_script().get_global_name() if r.get_script() else r.get_class()}
	if r.resource_path != "" and not r.resource_path.contains("::"):
		out["$path"] = r.resource_path
	for p in r.get_property_list():
		if not (p.usage & PROPERTY_USAGE_STORAGE):
			continue
		var name: String = p.name
		if name == "script" or name.begins_with("resource_") or name == "metadata/_custom_type_script":
			continue
		out[name] = _value(r.get(name), r.resource_path)
	return out
