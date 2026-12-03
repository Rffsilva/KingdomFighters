#!/usr/bin/env python3
"""Mana returns (2026-12-03, specs/mana-returns.md): the inverse of tools/gen_cooldowns.py.

One-shot, idempotent. In every .tres under data/ that has `cooldown_ticks = T` (a Special written by gen_cooldowns.py)
it writes `mana_cost = N`, the old cost back (cooldown 4 s = 20 Mana, 20 s = 40, linear, held at the ends), and keeps a
cooldown only on a control Special: one that Stuns (8 s) or Roots, Knocks back or Interrupts (6 s), flat. A file that
already has `mana_cost` keeps it; only its cooldown line is set again from its class.

A Special is a control Special when it, its follow-up stages or its projectile (the .tres it points at under data/)
  - puts the `stunned` status (Stun) or the `rooted` status (Root) on a hit,
  - has `interrupts = true` (Interrupt), or
  - pushes the target KNOCKBACK_PUSH_PX pixels or more (Knockback, the heavy throw-back moves).
Run: python3 tools/gen_mana_costs.py [--check]
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TICKS = 60
LOW_COOLDOWN, LOW_MANA = 4.0, 20
HIGH_COOLDOWN, HIGH_MANA = 20.0, 40
STUN_COOLDOWN_TICKS = 8 * TICKS
CONTROL_COOLDOWN_TICKS = 6 * TICKS
KNOCKBACK_PUSH_PX = 80

COOLDOWN = re.compile(r"^cooldown_ticks = (\d+)\n", re.M)
MANA = re.compile(r"^mana_cost = (\d+)\n", re.M)


def mana_for_cooldown(ticks):
    """The old Mana cost of a Special whose cooldown was `ticks` (the line gen_cooldowns.py drew, run backwards)."""
    if ticks <= 0:
        return 0
    s = min(max(ticks / TICKS, LOW_COOLDOWN), HIGH_COOLDOWN)
    return int(round(LOW_MANA + (s - LOW_COOLDOWN) * (HIGH_MANA - LOW_MANA) / (HIGH_COOLDOWN - LOW_COOLDOWN)))


def control_kinds(path, seen=None):
    """The control kinds ('stun', 'root', 'interrupt', 'knockback') the .tres at `path` and what it points at give."""
    seen = seen if seen is not None else set()
    if path in seen or not os.path.exists(path):
        return set()
    seen.add(path)
    text = open(path).read()
    kinds = set()
    ids = dict(re.findall(r'\[ext_resource [^\]]*?path="res://([^"]+)" id="([^"]+)"\]', text))
    ids = {v: k for k, v in ids.items()}
    m = re.search(r"^hit_status = ExtResource\(\"([^\"]+)\"\)", text, re.M)
    if m:
        target = ids.get(m.group(1), "")
        if target.endswith("statuses/stunned.tres"):
            kinds.add("stun")
        if target.endswith("statuses/rooted.tres"):
            kinds.add("root")
    if re.search(r"^interrupts = true", text, re.M):
        kinds.add("interrupt")
    m = re.search(r"^push_distance = (-?\d+)", text, re.M)
    if m and int(m.group(1)) >= KNOCKBACK_PUSH_PX:
        kinds.add("knockback")
    for rel in ids.values():
        if rel.startswith("data/specials/") or rel.startswith("data/bosses/"):
            kinds |= control_kinds(os.path.join(ROOT, rel), seen)
    return kinds


def cooldown_for(kinds):
    if "stun" in kinds:
        return STUN_COOLDOWN_TICKS
    return CONTROL_COOLDOWN_TICKS if kinds else 0


def convert(path, text):
    cd = COOLDOWN.search(text)
    mc = MANA.search(text)
    if not cd and not mc:
        return text
    if mc:
        mana = int(mc.group(1))
    else:
        mana = mana_for_cooldown(int(cd.group(1)))
    cooldown = cooldown_for(control_kinds(path))
    lines = ("mana_cost = %d\n" % mana if mana else "") + ("cooldown_ticks = %d\n" % cooldown if cooldown else "")
    if cd:
        text = MANA.sub("", text) if mc else text
        text = COOLDOWN.sub(lambda m: lines, text, count=1)
    else:
        text = MANA.sub(lambda m: lines, text, count=1)
    return text


def main():
    check = "--check" in sys.argv
    changed = 0
    controls = 0
    for base, _, files in os.walk(os.path.join(ROOT, "data")):
        for name in files:
            if not name.endswith(".tres"):
                continue
            path = os.path.join(base, name)
            with open(path) as f:
                text = f.read()
            new = convert(path, text)
            if "cooldown_ticks =" in new:
                controls += 1
            if new != text:
                changed += 1
                if not check:
                    with open(path, "w") as f:
                        f.write(new)
    print("changed", changed, "files;", controls, "with a cooldown (control Specials)")


if __name__ == "__main__":
    main()
