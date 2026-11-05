class_name UniqueData
extends Resource
## One boss unique (docs/design/boss-uniques.md): a rare piece only its boss
## drops, with a fixed effect no attribute gives. The numbers are data
## (`values`), the piece is a normal ArmorData or WeaponData that carries
## `unique_id`, and the sim reads the effect through `Uniques`.

## Upgrade levels Increase a unique's growing numbers by this percent each.
const GROWTH_PERCENT := 5

@export var id: StringName
@export var display_name: String
## The unit id of the boss that drops it (UnitData.id).
@export var boss: StringName
## The archetype it is built for (for the even count per archetype).
@export var archetype: StringName
## The piece (ArmorData or WeaponData). Its `unique_id` is this id.
@export var piece: Resource
## Which rule the sim runs (Uniques.EFFECTS).
@export var effect: StringName
## The effect's numbers. Those listed in `grows` Increase by 5% per upgrade
## level of the piece; counts and timers stay.
@export var values: Array[int] = []
@export var grows: Array[bool] = []
## The sentence on the card; "%d" marks take `values` in order.
@export_multiline var text := ""


## The sentence with the numbers filled in (at upgrade level `level`).
func plain(level := 0) -> String:
	var shown: Array = []
	for i in values.size():
		shown.append(value(i, level))
	return text % shown.slice(0, text.count("%d"))


## Value `index` at upgrade level `level`.
func value(index: int, level := 0) -> int:
	var v := values[index]
	if index < grows.size() and grows[index] and level > 0:
		v = v * (100 + GROWTH_PERCENT * level) / 100
	return v
