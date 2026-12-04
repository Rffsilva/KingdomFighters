class_name CharacterStats
extends RefCounted
## The character's numbers in one list (2026-10-27): damage, its bonus, Health,
## defenses, regeneration and the rest, read through the same rules the sim
## uses (StatRules, WeaponReadout, FighterStats), and the before / after of
## wearing another item. The Armory's Character panel draws it. Pure numbers,
## no nodes. "Add" is a flat increase, "Increase" a percentage.

## How a row's `value` is written: whole numbers, thousandths (one decimal),
## percent in hundredths (the damage bonus) or percent in tenths.
## `ON` is a set bonus that is on (its sentence is the row's `sentence`).
enum Fmt { INT, MILLI, HUNDREDTH_PERCENT, TENTH_PERCENT, PERCENT, ON }

## `better`: 1 when a higher number is better, 0 when it just is (weight).
const GROUPS := ["Stats", "Damage", "Vitals", "Defense", "Other", "Gear cuts", "Set bonuses"]


## Every row for `p` as {group, label, value, fmt, better}, in display order. A row may carry an `icon` key (&"mana":
## the Mana drop) that the panels draw before its name.
static func rows(p: FighterStats, rules: StatRules, config: SimConfig) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	# The stat points themselves (2026-11-03): what the levels bought, and what
	# each counts for. Gear and attributes give no stat points.
	var points := [p.strength, p.intelligence, p.dexterity, p.spirit, p.carry_weight, p.vitality]
	var stat_names := ["Strength", "Intelligence", "Precision", "Spirit", "Carry Weight", "Health points"]
	for k in points.size():
		var counts: int = rules.eff(points[k]) / 1000
		var row: Dictionary = _add(out, "Stats", stat_names[k], points[k], Fmt.INT)
		row.stat = k if k < StatMarks.KEYS.size() else -1
		row.note = "counts as %d" % counts if k < 5 and counts != points[k] else ""
	var attackers := p.attack_weapons(config.default_weapon)
	var w: WeaponData = attackers[0] if not attackers.is_empty() else null
	if w != null:
		var damage := WeaponReadout.attack_damage_list(w, p, rules)
		var names := ["Combo hit 1", "Combo hit 2", "Combo hit 3", "Unique"]
		for k in damage.size():
			_add(out, "Damage", names[k], damage[k], Fmt.INT)
		_add(out, "Damage", "Damage bonus (%s)" % WeaponReadout.SCHOOL_NAMES[w.school], rules.school_bonus_hundredths(p, w),
			Fmt.HUNDREDTH_PERCENT)
	_add(out, "Vitals", "Health", rules.max_health(p), Fmt.INT)
	_add(out, "Vitals", "Health regen a second", p.health_regen_milli(rules) + p.armor_attribute(AttributeData.Effect.ADD_HEALTH_REGEN), Fmt.MILLI)
	_add(out, "Vitals", "Dodge charges", rules.dodge_charges, Fmt.INT)
	_add(out, "Vitals", "Dodge charge back in (s)", rules.dodge_recharge_ticks * 100 / maxi(1, p.dodge_percent()) / 60, Fmt.INT)
	if p.has_mana():
		_add(out, "Vitals", "Max Mana", rules.max_mana(p), Fmt.INT).icon = &"mana"
		_add(out, "Vitals", "Mana refill a second", rules.mana_regen_milli_per_second(p) + p.armor_attribute(AttributeData.Effect.ADD_MANA_REGEN), Fmt.MILLI).icon = &"mana"
	var armor := p.total_defense(rules)
	_add(out, "Defense", "Armor", armor, Fmt.INT)
	_add(out, "Defense", "Hit damage cut by Armor", DefenseReadout.armor_cut_percent(config, armor), Fmt.PERCENT)
	_add(out, "Defense", "Barrier", p.max_barrier(rules), Fmt.INT)
	_add(out, "Defense", "Delayed damage share", p.glancing_percent(rules), Fmt.PERCENT)
	_add(out, "Defense", "Percent Health (Increase to max Health)", p.armor_health_percent(rules), Fmt.PERCENT)
	_add(out, "Other", "Damage and healing amplifier (Precision)", rules.amplifier_permille(p) - 1000, Fmt.TENTH_PERCENT)
	_add(out, "Other", "Max poise and poise damage (Strength)", rules.poise_permille(p) - 1000, Fmt.TENTH_PERCENT)
	_add(out, "Other", "Armor weight", CharacterSheet.armor_weight(p.armor()), Fmt.INT, 0)
	_add(out, "Other", "Carry capacity", rules.carry_capacity(p), Fmt.INT)
	# The cuts of the worn armor (docs/content/gear-cuts-spec.md): what each line adds up to, and the set bonuses on.
	var worn := p.active_armor()
	for t in CutView.totals(worn):
		_add(out, "Gear cuts", CutView.LINE_NAMES[t.line], t.hundredths, Fmt.HUNDREDTH_PERCENT).optional = true
	for b in CutView.active_bonuses(worn):
		var row := _add(out, "Set bonuses", "%s %d" % [CutView.chip_name(b.cut), b.need], 1, Fmt.ON)
		row.optional = true
		row.sentence = b.text
	return out


static func _add(out: Array[Dictionary], group: String, label: String, value: int, fmt: Fmt, better := 1) -> Dictionary:
	var row := {"group": group, "label": label, "value": value, "fmt": fmt, "better": better}
	out.append(row)
	return row


## `value` written the way its row's `fmt` says: "142", "2.5", "+34.5%".
static func format(value: int, fmt: int) -> String:
	match fmt:
		Fmt.MILLI:
			return "%d.%d" % [value / 1000, absi(value) % 1000 / 100]
		Fmt.HUNDREDTH_PERCENT:
			return "%s%%" % String.num(value / 100.0, 1)
		Fmt.TENTH_PERCENT:
			return "%s%%" % String.num(value / 10.0, 1)
		Fmt.PERCENT:
			return "%d%%" % value
		Fmt.ON:
			return "On" if value > 0 else "Off"
	return str(value)


## The change from `before` to `after` as "+12" or "-0.5%", "" for none.
static func delta_text(before: int, after: int, fmt: int) -> String:
	if before == after:
		return ""
	var d := after - before
	return ("+" if d > 0 else "-") + format(absi(d), fmt)


## The rows of `after` set against `before` (same rows, same order): each
## gets `delta` (after - before), `delta_text`, and `mood`: 1 better, -1
## worse, 0 unchanged or neutral.
static func compare(before: Array[Dictionary], after: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var later := {}
	for r in after:
		later[r.label] = r
	for r in before:
		var row := r.duplicate()
		var other: Dictionary = later.get(r.label, r)
		if r.get("optional", false) and not later.has(r.label):
			other = r.duplicate()
			other.value = 0
		row.delta = other.value - r.value
		row.delta_text = delta_text(r.value, other.value, r.fmt)
		row.mood = 0 if row.delta == 0 or r.better == 0 else (1 if row.delta > 0 else -1)
		row.after = other.value
		out.append(row)
	# A cut line or set bonus only the `after` has (a swap that gains it) counts up from nothing.
	var seen := {}
	for r in before:
		seen[r.label] = true
	for r in after:
		if r.get("optional", false) and not seen.has(r.label):
			var row := r.duplicate()
			row.value = 0
			row.delta = r.value
			row.delta_text = delta_text(0, r.value, r.fmt)
			row.mood = 1
			row.after = r.value
			out.append(row)
	return out
