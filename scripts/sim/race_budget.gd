class_name RaceBudget
extends Resource
## Keeps the races in check (decided 2026-10-24: a flexible budget, since the
## stats are not worth the same, and every benefit comes with a con). Each
## stat has a worth: points per percent over (or under) the humans' 100%. A
## race's net is the sum of its stats' points; humans are 0. See
## docs/content/race-charts.md, written by tools/race_chart.py.

## Points per percent away from 100, per stat. First pass (Proposed):
## Damage and Speed are worth the most, Size and Carry Weight the least.
@export var health_weight := 10
@export var recharge_weight := 5
@export var stamina_weight := 8
@export var spirit_weight := 5
@export var damage_weight := 15
@export var speed_weight := 12
@export var size_weight := 3
@export var carry_weight_weight := 4
## A race's net may stray this far from 0 (up or down).
@export var tolerance := 60
## No stat goes below or above these (percent).
@export var min_percent := 50
@export var max_percent := 200
## A race with any benefit needs at least this many cons (a stat under 100).
@export var min_cons := 1


func weight_of(key: StringName) -> int:
	return int(get(String(key) + "_weight"))


## Points a race's stat is worth: positive for a benefit, negative for a con.
func stat_points(race: RaceData, key: StringName) -> int:
	return (race.percent_of(key) - 100) * weight_of(key)


## The race's net points over all 8 stats.
func net(race: RaceData) -> int:
	var total := 0
	for key in RaceData.STATS:
		total += stat_points(race, key)
	return total


## Points from benefits only, and from cons only (negative).
func benefits(race: RaceData) -> int:
	var total := 0
	for key in RaceData.STATS:
		total += maxi(0, stat_points(race, key))
	return total


func cons_points(race: RaceData) -> int:
	return net(race) - benefits(race)


## How many stats are over / under 100.
func count_over(race: RaceData) -> int:
	var n := 0
	for key in RaceData.STATS:
		if race.percent_of(key) > 100:
			n += 1
	return n


func count_under(race: RaceData) -> int:
	var n := 0
	for key in RaceData.STATS:
		if race.percent_of(key) < 100:
			n += 1
	return n


## What is wrong with the race, one line each; empty when it is in budget.
func problems(race: RaceData) -> Array[String]:
	var out: Array[String] = []
	for key in RaceData.STATS:
		var p := race.percent_of(key)
		if p < min_percent or p > max_percent:
			out.append("%s is %d%%, outside %d%% to %d%%" % [key, p, min_percent, max_percent])
	var n := net(race)
	if absi(n) > tolerance:
		out.append("net %+d points, past the tolerance of %d" % [n, tolerance])
	if count_over(race) > 0 and count_under(race) < min_cons:
		out.append("has benefits but fewer than %d cons" % min_cons)
	if race.passive_name.is_empty() and race.id != &"human":
		out.append("has no passive")
	return out
