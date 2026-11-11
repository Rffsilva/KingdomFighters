class_name CharacterStats
extends RefCounted
## The character's numbers in one list (2026-10-27): damage, Power, Health,
## defenses, regeneration and the rest, read through the same rules the sim
## uses (StatRules, WeaponReadout, FighterStats), and the before / after of
## wearing another item. The Armory's Character panel draws it. Pure numbers,
## no nodes. "Add" is a flat increase, "Increase" a percentage.

## How a row's `value` is written: whole numbers, thousandths (one decimal),
## percent in hundredths (Power) or percent in tenths.
enum Fmt { INT, MILLI, HUNDREDTH_PERCENT, TENTH_PERCENT, PERCENT }

## `better`: 1 when a higher number is better, 0 when it just is (weight).
const GROUPS := ["Stats", "Damage", "Vitals", "Defense", "Other"]


## Every row for `p` as {group, label, value, fmt, better}, in display order.
static func rows(p: FighterStats, rules: StatRules, config: SimConfig) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	# The stat points themselves (2026-11-03): what the levels bought, and what
	# each counts for after diminishing returns. Gear and gems give no stat points.
	var points := [p.strength, p.intelligence, p.dexterity, p.spirit, p.speed, p.carry_weight, p.vitality]
	var stat_names := ["Strength", "Intelligence", "Dexterity", "Spirit", "Speed", "Carry Weight", "Health points"]
	for k in points.size():
		var counts: int = rules.eff(points[k]) / 1000
		var row: Dictionary = _add(out, "Stats", stat_names[k], points[k], Fmt.INT)
		row.stat = k if k < StatMarks.KEYS.size() else -1
		row.note = "counts as %d" % counts if k < 6 and counts != points[k] else ""
	var attackers := p.attack_weapons(config.default_weapon)
	var w: WeaponData = attackers[0] if not attackers.is_empty() else null
	var partner: WeaponData = attackers[1] if attackers.size() > 1 else null
	if w != null:
		var damage := WeaponReadout.attack_damage_list(w, p, rules, partner)
		var names := ["Combo hit 1", "Combo hit 2", "Combo hit 3", "Unique"]
		for k in damage.size():
			_add(out, "Damage", names[k], damage[k], Fmt.INT)
		_add(out, "Damage", "Power", rules.power(WeaponReadout.hands(w, partner), p),
			Fmt.HUNDREDTH_PERCENT)
	_add(out, "Vitals", "Health", rules.max_health(p), Fmt.INT)
	_add(out, "Vitals", "Health regen a second", p.health_regen_milli(rules) + p.armor_attribute(AttributeData.Effect.ADD_HEALTH_REGEN), Fmt.MILLI)
	_add(out, "Vitals", "Stamina", rules.max_stamina(p), Fmt.INT)
	_add(out, "Vitals", "Stamina regen a second", rules.stamina_regen_milli_per_second(p) + p.armor_attribute(AttributeData.Effect.ADD_STAMINA_REGEN), Fmt.MILLI)
	if p.has_mana():
		_add(out, "Vitals", "Mana", rules.max_mana(p), Fmt.INT)
		_add(out, "Vitals", "Mana regen a second", rules.mana_regen_milli_per_second(p) + p.armor_attribute(AttributeData.Effect.ADD_MANA_REGEN), Fmt.MILLI)
	var armor := p.total_defense(rules)
	_add(out, "Defense", "Armor", armor, Fmt.INT)
	_add(out, "Defense", "Hit damage cut by Armor", DefenseReadout.armor_cut_percent(config, armor), Fmt.PERCENT)
	_add(out, "Defense", "Barrier", p.max_barrier(rules), Fmt.INT)
	_add(out, "Defense", "Delayed damage share", p.glancing_percent(rules), Fmt.PERCENT)
	_add(out, "Defense", "Percent Health (Increase to max Health)", p.armor_health_percent(rules), Fmt.PERCENT)
	_add(out, "Other", "Movement speed (Increase)", rules.move_speed_bonus(p), Fmt.TENTH_PERCENT)
	_add(out, "Other", "Action speed (Increase)", rules.action_speed_bonus(p), Fmt.TENTH_PERCENT)
	_add(out, "Other", "Combo and Unique damage (Increase)", rules.attack_damage_bonus_tenths(p), Fmt.TENTH_PERCENT)
	_add(out, "Other", "Armor weight", CharacterSheet.armor_weight(p.armor()), Fmt.INT, 0)
	_add(out, "Other", "Carry capacity", rules.carry_capacity(p), Fmt.INT)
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
		row.delta = other.value - r.value
		row.delta_text = delta_text(r.value, other.value, r.fmt)
		row.mood = 0 if row.delta == 0 or r.better == 0 else (1 if row.delta > 0 else -1)
		row.after = other.value
		out.append(row)
	return out
