class_name AutoFlags
extends RefCounted
## Combat options (docs/design/combat-options.md): which kinds of attack a
## fighter fires by itself, one bit each. The mask travels in every tick's
## input (`SimInput.auto_flags`), so every machine of an Online game and every
## rollback resimulation work out the same attacks. Defend (parry and block)
## and the dash have no bit: they are never automated.

const COMBO := 1
const UNIQUE := 2
const SPECIALS := 4
const SUPERS := 8
const ULTIMATES := 16
const ALL := 31

## The presets. Anything else is Custom.
const MANUAL := 0
const SURVIVOR := COMBO | UNIQUE | SPECIALS
const FULLY := ALL

const KINDS := [COMBO, UNIQUE, SPECIALS, SUPERS, ULTIMATES]
const NAMES := {
	COMBO: "Combo",
	UNIQUE: "Unique",
	SPECIALS: "Specials",
	SUPERS: "Supers",
	ULTIMATES: "Ultimates",
}
const PRESETS := [
	{"name": "Manual", "mask": MANUAL},
	{"name": "Survivor", "mask": SURVIVOR},
	{"name": "Fully", "mask": FULLY},
]


## The preset a mask is, or "Custom".
static func preset_name(mask: int) -> String:
	for p in PRESETS:
		if p.mask == mask & ALL:
			return p.name
	return "Custom"
