class_name TraceSheetSummary
extends RefCounted
## A Resource as its scalar script variables (a nested Resource is its path, or its class when it has none): what the golden
## traces record of a baked fighter or Skill (tools/golden/trace_*.gd), read by next/test/game/setup.ts summaryDiff.


static func of(r: Variant) -> Variant:
	if r == null:
		return null
	var out := {}
	for p in r.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not String(p.name).begins_with("_"):
			out[p.name] = _flat(r.get(p.name))
	return out


static func _flat(v: Variant) -> Variant:
	if v is Resource:
		return v.resource_path if v.resource_path != "" else "@anon:" + str(v.get_script().get_global_name() if v.get_script() else v.get_class())
	if v is Array:
		return v.map(_flat)
	if v is Dictionary:
		var d := {}
		for k in v:
			d[k] = _flat(v[k])
		return d
	return v
