class_name DungeonRng
extends RefCounted
## The dungeon generator's random numbers: a xorshift32 over plain integers,
## so a seed gives the same dungeon on every machine and engine version (the
## engine's own generator may change between versions). Online co-op sends
## only the seed.

const MASK := 0xFFFFFFFF

var _state := 1


func _init(seed_value := 1) -> void:
	_state = mix(seed_value)


## Turns any integer into a non-zero 32 bit state.
static func mix(v: int) -> int:
	var x := (v * 2654435761 + 1013904223) & MASK
	x = (x ^ (x >> 15)) & MASK
	x = (x * 2246822519) & MASK
	x = (x ^ (x >> 13)) & MASK
	return x if x != 0 else 1


func next_int() -> int:
	var x := _state
	x = (x ^ (x << 13)) & MASK
	x = x ^ (x >> 17)
	x = (x ^ (x << 5)) & MASK
	_state = x
	return x


## A number from lo to hi, both included.
func range_int(lo: int, hi: int) -> int:
	if hi <= lo:
		return lo
	return lo + next_int() % (hi - lo + 1)


## True `percent` times in 100.
func chance(percent: int) -> bool:
	return next_int() % 100 < percent


## One of the array's items.
func pick(items: Array) -> Variant:
	return items[next_int() % items.size()]


## The key of a {key: weight} dictionary, chosen by weight.
func pick_weighted(weights: Dictionary) -> Variant:
	var total := 0
	for k in weights:
		total += weights[k]
	var roll := next_int() % maxi(total, 1)
	for k in weights:
		roll -= weights[k]
		if roll < 0:
			return k
	return weights.keys()[0]


## The array's items in a seeded random order (a copy).
func shuffled(items: Array) -> Array:
	var out := items.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := next_int() % (i + 1)
		var t = out[i]
		out[i] = out[j]
		out[j] = t
	return out
