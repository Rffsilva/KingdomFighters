#!/usr/bin/env python3
"""Writes `stamina_cost` on every weapon Unique (a weapon's `unique`, the alternative Uniques of
data/weapon_moves/, the Uniques of transformation forms and fighter weapons) and on the dodge
(Stamina, 2026-12-09, Proposed; docs/design/combat.md). Run: python3 tools/gen_stamina_costs.py [--check]"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from signature_uniques import stamina_costs  # noqa: E402

SIGNATURE_COSTS = stamina_costs()  # the 16 signature Uniques cost what tools/signature_uniques.py says
UNIQUE_COST = 35
DODGE_COST = 25
EXT = re.compile(r'\[ext_resource type="Resource"[^\]]*path="res://([^"]+)"[^\]]*id="([^"]+)"')
USE = re.compile(r'^(unique|uniques) = (.*)$', re.M)
COST = re.compile(r"^stamina_cost = \d+\n", re.M)


def targets():
    out = {}
    for f in (ROOT / "data").rglob("*.tres"):
        text = f.read_text()
        if "unique" not in text:
            continue
        ids = {i: p for p, i in EXT.findall(text)}
        for m in USE.finditer(text):
            for i in re.findall(r'ExtResource\("([^"]+)"\)', m.group(2)):
                if i in ids:
                    out[ROOT / ids[i]] = UNIQUE_COST
    out[ROOT / "data/actions/dodge.tres"] = DODGE_COST
    for p, cost in SIGNATURE_COSTS.items():
        out[ROOT / p] = cost
    return out


def main():
    check = "--check" in sys.argv
    bad = 0
    for path, cost in sorted(targets().items()):
        if not path.exists():
            continue
        text = path.read_text()
        if 'script_class="ActionData"' not in text:
            continue
        line = "stamina_cost = %d\n" % cost
        new = COST.sub("", text)
        if not new.endswith("\n"):
            new += "\n"
        new += line
        if text != new:
            bad += 1
            if not check:
                path.write_text(new)
    print(("%d files differ" if check else "%d files written") % bad)
    sys.exit(1 if check and bad else 0)


main()
