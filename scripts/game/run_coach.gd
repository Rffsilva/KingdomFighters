class_name RunCoach
extends RefCounted
## The one lesson a run's summary ends on (2026-11-02, docs/design/guidance.md):
## counts what the followed fighter did and was done to, from the sim's events,
## and `lesson()` picks the first rule that fits: an Ultimate never used, hits
## taken in the middle of swings, no block, no dash, empty Stamina... View side:
## it reads the sim and never changes it. The ArenaView feeds it every tick.

## A run shorter than this (30 seconds) teaches nothing.
const MIN_TICKS := 1800
## Ticks a Super or Ultimate must have been ready, unused, to be called forgotten (10 s).
const READY_TICKS := 600
## Hits taken before the block, dash and swing rules speak.
const MIN_HITS := 8
## The share of hits taken mid swing (in percent) that is too many.
const SWING_HIT_PERCENT := 50
## The share of the run (in percent) spent with the Stamina nearly empty that is too much.
const EMPTY_STAMINA_PERCENT := 15
## Stamina under this share of the maximum counts as empty.
const EMPTY_STAMINA_SHARE := 10

var enabled := false
var ticks := 0
var hits_taken := 0
var hits_while_acting := 0
var blocks := 0
var parries := 0
var perfect_parries := 0
var dashes := 0
var specials_used := 0
var supers_used := 0
var ultimates_used := 0
var ultimate_ready_ticks := 0
var super_ready_ticks := 0
var empty_stamina_ticks := 0
var has_special := false
var has_super := false
var has_ultimate := false

var _was_acting := false
var _serial := -1


func reset() -> void:
	var fresh := RunCoach.new()
	for p in get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			set(p.name, fresh.get(p.name))


## One tick of the run for fighter `me`.
func observe(sim: CombatSim, me: int, events: Array[Dictionary]) -> void:
	if not enabled or sim == null or me < 0 or me >= sim.fighters.size():
		return
	var f := sim.fighters[me]
	ticks += 1
	for e in events:
		if e.get("target", -1) != me:
			continue
		match e.type:
			"hit":
				hits_taken += 1
				if _was_acting:
					hits_while_acting += 1
			"block":
				blocks += 1
			"parry":
				parries += 1
				if e.get("perfect", false):
					perfect_parries += 1
	var acting := f.status == FighterState.Status.ACTION
	if acting and f.action_serial != _serial:
		_serial = f.action_serial
		_count_action(f)
	_was_acting = acting
	var super_skill: ActionData = null
	for a in f.supers():
		if a != null:
			super_skill = a
			break
	has_special = f.specials().any(func(a): return a != null)
	has_super = super_skill != null
	has_ultimate = f.ultimate() != null
	if has_ultimate and f.super_milli >= sim.super_cost_milli(f.ultimate(), f):
		ultimate_ready_ticks += 1
	if has_super and f.super_milli >= sim.super_cost_milli(super_skill, f):
		super_ready_ticks += 1
	var max_stamina := f.max_stamina()
	if max_stamina > 0 and f.stamina() * 100 < max_stamina * EMPTY_STAMINA_SHARE:
		empty_stamina_ticks += 1


func _count_action(f: FighterState) -> void:
	var a := f.action
	if a == null:
		return
	if a.kind == ActionData.Kind.DODGE:
		dashes += 1
	elif a == f.ultimate():
		ultimates_used += 1
	elif a in f.supers():
		supers_used += 1
	elif a.is_special:
		specials_used += 1


## The lesson of the run so far, "" when nothing stands out.
func lesson() -> String:
	if not enabled or ticks < MIN_TICKS:
		return ""
	if has_ultimate and ultimates_used == 0 and ultimate_ready_ticks >= READY_TICKS:
		return "You never used your Ultimate, though the gauge was full for %d seconds. It costs two bars and nothing else: spend it when a fight gets hard." % (ultimate_ready_ticks / 60)
	if has_super and supers_used == 0 and super_ready_ticks >= READY_TICKS:
		return "You never used your Super, though the gauge could pay for it for %d seconds. Supers cost no Stamina and protect you while they start." % (super_ready_ticks / 60)
	if hits_taken >= MIN_HITS and hits_while_acting * 100 >= hits_taken * SWING_HIT_PERCENT:
		return "%d of the %d hits you took landed while you were mid attack. An attack commits you: look for the moment the enemy is not about to swing." % [hits_while_acting, hits_taken]
	if hits_taken >= MIN_HITS and blocks + parries == 0:
		return "You took %d hits and never blocked. Hold Defend as a hit lands: a block costs less than the damage, and a Perfect parry stuns the attacker." % hits_taken
	if hits_taken >= MIN_HITS and dashes == 0:
		return "You took %d hits and never dashed. The dash makes you hard to hit for a moment: use it to leave an attack, not only to run." % hits_taken
	if empty_stamina_ticks * 100 >= ticks * EMPTY_STAMINA_PERCENT:
		return "You were out of Stamina for %d seconds. Attacks, blocks and dashes cost it, and it only refills while you hold back." % (empty_stamina_ticks / 60)
	if has_special and specials_used == 0:
		return "You never used a Special. They cost Mana, which your weapon hits fill: they are the moves a build is made around."
	if hits_taken <= 2:
		return "A clean run: you took only %d hit%s. Keep fighting like this." % [hits_taken, "" if hits_taken == 1 else "s"]
	return ""
