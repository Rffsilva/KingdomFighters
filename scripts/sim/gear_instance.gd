class_name GearInstance
extends RefCounted
## A piece of gear with a rarity, attributes or a upgrade level is its own copy of the
## shared data piece (`source_path` names the data file it came from); a plain
## piece stays the shared resource. Saved as the data path alone, or a
## dictionary {path, rarity, attributes, level, cut}: a saved armor piece without a cut keeps the data piece's.


static func is_instance(item) -> bool:
	return item != null and item.source_path != ""


static func source_of(item) -> String:
	return item.source_path if is_instance(item) else item.resource_path


## The shared data piece `item` is (or is a copy of): its source file's.
static func base_of(item: Resource) -> Resource:
	if not is_instance(item):
		return item
	return load(item.source_path)


## A copy of `item` with `rarity`, `attributes` and gear `level`; the shared
## resource itself when it has none of them.
static func make(item: Resource, rarity: int, attributes: Array[int] = [], level := 0, cut: StringName = &"") -> Resource:
	# A cut other than the data piece's makes an owned copy too (armor only; weapons have none).
	var recut: bool = cut != &"" and item is ArmorData and cut != item.cut
	if rarity == 0 and attributes.is_empty() and level == 0 and not recut:
		return item
	var piece: Resource = item.duplicate()
	piece.source_path = source_of(item)
	piece.rarity = rarity
	piece.attributes = attributes.duplicate()
	piece.gear_level = level
	if recut:
		piece.cut = cut
	return piece


## `item` as its own copy (the same piece, so attributes can go in).
static func ensure(item: Resource) -> Resource:
	if is_instance(item):
		return item
	return make(item, item.rarity, [], 0) if item.rarity > 0 else item


## `item` as its own copy whatever it carries (so its upgrade level can grow).
static func own(item: Resource) -> Resource:
	if is_instance(item):
		return item
	var piece: Resource = item.duplicate()
	piece.source_path = source_of(item)
	piece.attributes = item.attributes.duplicate()
	return piece


static func to_entry(item: Resource):
	if not is_instance(item):
		return item.resource_path
	var entry := {"path": item.source_path, "rarity": int(item.rarity), "attributes": item.attributes.duplicate(),
		"level": item.gear_level}
	if item is ArmorData and item.cut != &"":
		entry["cut"] = String(item.cut)
	return entry


## The piece saved as `entry`, its data loaded by `loader` (a Callable from a
## path to a Resource or null).
static func from_entry(entry, loader: Callable) -> Resource:
	if entry is Dictionary:
		var base: Resource = loader.call(str(entry.get("path", "")))
		if base == null:
			return null
		var rarity := clampi(int(entry.get("rarity", 0)), 0, 3)
		var cut: StringName = GearCuts.valid_cut(base, StringName(str(entry.get("cut", "")))) if base is ArmorData else &""
		return make(base, rarity, valid_attributes(base, rarity, entry.get("attributes", entry.get("gems", []))), clampi(int(entry.get("level", 0)), 0, GearLevels.TABLE.max_level), cut)
	return loader.call(str(entry))


## The codes in `saved` that fit a piece of `base`'s face, as many as its
## `rarity` has slots.
static func valid_attributes(base: Resource, rarity: int, saved: Array) -> Array[int]:
	var out: Array[int] = []
	for code in saved:
		var c := int(code)
		if c >= 0 and c < GearAttributes.TABLE.code_count() and out.size() < GearAttributes.TABLE.slots(rarity) \
				and GearAttributes.TABLE.attribute_of(c).face == GearAttributes.face_of(base):
			out.append(GearAttributes.TABLE.canonical(c))
	return out
