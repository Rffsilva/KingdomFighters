#!/usr/bin/env python3
"""Trinity step 3: Mana became Special cooldowns (docs/design/roles-and-stats.md, specs/trinity-step-3).

One-shot, idempotent. In every .tres under data/ it:
  - turns `mana_cost = N` into `cooldown_ticks = T` (N > 0; a Special with no Mana cost has no cooldown),
  - drops the retired Mana lines (has_mana, max_mana, infinite_mana, refill_mana_percent).
`cooldown_ticks_for_mana` is the one place the Mana -> cooldown line lives: Mana 20 -> 4 s, 40 -> 20 s, linear
between and held at the ends, rounded to 0.5 s. Other generators import it.
Run: python3 tools/gen_cooldowns.py
"""
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TICKS = 60
LOW_MANA, LOW_SECONDS = 20, 4.0
HIGH_MANA, HIGH_SECONDS = 40, 20.0
ROUND_TICKS = TICKS // 2


def cooldown_ticks_for_mana(mana):
    if mana <= 0:
        return 0
    m = min(max(mana, LOW_MANA), HIGH_MANA)
    seconds = LOW_SECONDS + (m - LOW_MANA) * (HIGH_SECONDS - LOW_SECONDS) / (HIGH_MANA - LOW_MANA)
    return int(round(seconds * TICKS / ROUND_TICKS)) * ROUND_TICKS


DROP = re.compile(r"^(has_mana|max_mana|infinite_specials|refill_mana_percent) = .*\n", re.M)
COST = re.compile(r"^mana_cost = (\d+)\n", re.M)


def convert(text):
    def cost(m):
        t = cooldown_ticks_for_mana(int(m.group(1)))
        return "cooldown_ticks = %d\n" % t if t else ""
    return DROP.sub("", COST.sub(cost, text))


def main():
    changed = 0
    for base, _, files in os.walk(os.path.join(ROOT, "data")):
        for name in files:
            if not name.endswith(".tres"):
                continue
            path = os.path.join(base, name)
            with open(path) as f:
                text = f.read()
            new = convert(text)
            if new != text:
                with open(path, "w") as f:
                    f.write(new)
                changed += 1
    print("changed", changed, "files")


if __name__ == "__main__":
    main()
