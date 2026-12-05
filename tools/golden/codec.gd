class_name GoldenCodec
extends RefCounted
## Turns sim values into plain JSON the TypeScript side decodes exactly (the migration's golden traces, `next/test/golden`).
## ints stay ints, StringName and String are strings, Vector2i is {"$v2": [x, y]}, Rect2i is {"$r2": [x, y, w, h]},
## PackedByteArray is {"bytes": "<hex>"} (a long one is {"bytes_len", "fnv1a"}), a Dictionary is an object when every key is a string (insertion order kept)
## and {"dict": [[key, value], ...]} otherwise, a Resource is {"res": "<script class>", "p": {exported properties}}.
## Floats are written as {"f": "<text>"} so a float never turns into an int by accident.


static func encode(v: Variant) -> Variant:
	match typeof(v):
		TYPE_NIL, TYPE_BOOL, TYPE_INT:
			return v
		TYPE_FLOAT:
			return {"f": str(v)}
		TYPE_COLOR:
			return {"$color": "#" + (v as Color).to_html(true)}
		TYPE_VECTOR2:
			return {"$v2f": [{"f": str(v.x)}, {"f": str(v.y)}]}
		TYPE_STRING, TYPE_STRING_NAME:
			return str(v)
		TYPE_VECTOR2I:
			return {"$v2": [v.x, v.y]}
		TYPE_RECT2I:
			return {"$r2": [v.position.x, v.position.y, v.size.x, v.size.y]}
		TYPE_PACKED_BYTE_ARRAY:
			var bytes: PackedByteArray = v
			if bytes.size() <= 256:
				return {"bytes": bytes.hex_encode()}
			return {"bytes_len": bytes.size(), "fnv1a": fnv1a(bytes)}
		TYPE_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_STRING_ARRAY:
			var out: Array = []
			for item in v:
				out.append(encode(item))
			return out
		TYPE_DICTIONARY:
			var all_strings := true
			for k in v:
				if typeof(k) != TYPE_STRING and typeof(k) != TYPE_STRING_NAME:
					all_strings = false
					break
			if all_strings:
				var obj := {}
				for k in v:
					obj[str(k)] = encode(v[k])
				return obj
			var pairs: Array = []
			for k in v:
				pairs.append([encode(k), encode(v[k])])
			return {"dict": pairs}
		TYPE_OBJECT:
			if v == null:
				return null
			if v is Resource:
				return encode_resource(v)
	push_error("GoldenCodec: cannot encode type %d" % typeof(v))
	return null


## A Resource's script variables (its `@export` fields and plain vars), by name.
static func encode_resource(res: Resource) -> Dictionary:
	var props := {}
	for p in res.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not String(p.name).begins_with("_"):
			props[p.name] = encode(res.get(p.name))
	var script: Script = res.get_script()
	return {"res": script.get_global_name() if script else res.get_class(), "p": props}


static func write(path: String, data: Variant) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(encode(data), "", false))
	f.close()
	print("wrote ", path)


## FNV-1a 32 bit over the bytes (the TypeScript side computes the same).
static func fnv1a(bytes: PackedByteArray) -> int:
	var h := 0x811C9DC5
	for b in bytes:
		h = ((h ^ b) * 0x01000193) & 0xFFFFFFFF
	return h
