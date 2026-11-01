class_name GearOrder
extends RefCounted
## The one order every gear list uses (Armory, Kingdom Bank, Gemsmith, Celestial
## Blacksmith, the character panel's pickers): what the character wears first,
## then what the character can use, then the rest. Each group keeps the order
## it came in.


## `list` regrouped: pieces for which `is_worn` is true, then those for which
## `is_usable` is true, then the rest.
static func three_groups(list: Array, is_worn: Callable, is_usable: Callable) -> Array:
	var worn: Array = []
	var usable: Array = []
	var rest: Array = []
	for item in list:
		if is_worn.call(item):
			worn.append(item)
		elif is_usable.call(item):
			usable.append(item)
		else:
			rest.append(item)
	return worn + usable + rest
