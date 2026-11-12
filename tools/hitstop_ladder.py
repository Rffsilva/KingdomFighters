"""The hit freeze ladder (impact pass, 2026-11-11, Proposed): one place for the
numbers (tools/hitstop_ladder.json) and the rule that turns a rung into the
frames of one action. Generators import this; nothing repeats a number.

    freeze(current, rung, has_next=False, rehit_melee=False)

- an action whose hitstop is 0 stays 0 (casts, buffs, heals rely on it);
- a stage that is not the last of its Skill (it has a next_action) keeps a short
  freeze: at most `short`, or its current value if lower;
- a melee action that hits again and again (rehit_interval > 0, no projectile)
  has one value for every hit, so there is no "last hit" to give the rung to:
  it keeps its current value (the apply tool lists these);
- anything else takes the rung's freeze (a multi-hit projectile freezes nobody
  in the sim, so its value is only kept in step).
"""
import json
from pathlib import Path

_DATA = json.loads((Path(__file__).resolve().parent / "hitstop_ladder.json").read_text())
RUNGS = {int(k): v for k, v in _DATA["rungs"].items()}
SHORT = _DATA["short"]

COMBO, ENDER_UNIQUE, SPECIAL, SUPER, BIG_SUPER = 1, 2, 3, 4, 5


def rung_of_cost(is_special, super_cost):
    """Rung of a Skill's root: a Special 3, a 1 bar Super 4, 2 or 3 bars 5."""
    if is_special:
        return SPECIAL
    return BIG_SUPER if super_cost >= 2 else SUPER


def freeze(current, rung, has_next=False, rehit_melee=False):
    if current <= 0:
        return 0
    if has_next:
        return min(current, SHORT)
    if rehit_melee:
        return current
    return RUNGS[rung]
