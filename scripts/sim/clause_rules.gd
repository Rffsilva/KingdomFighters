class_name ClauseRules
extends RefCounted
## The rules the demons' judges lay on a party (docs/design/ember-marches.md): the Ashen Magistrate's verdicts and
## Zul'Vahar's clauses. A rule is a thing a player must not do while it holds; `broken` says whether a player did it
## on this tick. Integer math, reads the sim only.
##   dodge:  no dodge starts (the dodge action begins this tick)
##   attack: no attack action runs (Combo, Unique, Specials, Supers)
##   defend: no parry or block runs
##   still:  no walking (the player moved since the last tick)
##   heal:   Health may not rise (the fight undoes it; see ZulVaharFight)

const DODGE := &"dodge"
const ATTACK := &"attack"
const DEFEND := &"defend"
const STILL := &"still"
const HEAL := &"heal"

const NAMES := {
	&"dodge": "No dodging",
	&"attack": "No striking",
	&"defend": "No defending",
	&"still": "Stand still",
	&"heal": "No healing",
}
## One line for the screen when a rule is read out.
const LINES := {
	&"dodge": "Clause: no dodging. Parry it, or walk out of it.",
	&"attack": "Silence in court: lower your weapons.",
	&"defend": "No sanctuary: put your guard down.",
	&"still": "Stand still. The court is deciding.",
	&"heal": "Clause: no healing. Nothing mends.",
}


## Whether fighter `f` breaks `rule` right now. `was_dodging` is whether it was already dodging on the last tick (one dodge
## is one breach); `moved` whether it walked this tick.
static func broken(f: FighterState, rule: StringName, was_dodging := false, moved := false) -> bool:
	if f.status == FighterState.Status.KO:
		return false
	match rule:
		DODGE:
			return dodging(f) and not was_dodging
		ATTACK:
			return f.status == FighterState.Status.ACTION and f.action != null and f.action.kind == ActionData.Kind.ATTACK
		DEFEND:
			return f.status == FighterState.Status.ACTION and f.action != null \
				and (f.action.kind == ActionData.Kind.PARRY or f.action.kind == ActionData.Kind.BLOCK)
		STILL:
			return moved
	return false


static func dodging(f: FighterState) -> bool:
	return f.status == FighterState.Status.ACTION and f.action != null and f.action.kind == ActionData.Kind.DODGE
