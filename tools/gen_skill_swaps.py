#!/usr/bin/env python3
"""Writes data/skill_swaps.json: for every Skill the trinity step 6a cut (2026-12-02,
docs/content/skill-cut.md) the closest kept Skill of the same class, so a save that holds a
cut Skill gets the kept one once, at load (SkillSwaps, CharacterSheet.from_code).

"Closest" means, in order: the same kind (Special for Special, Super for Super), the same school
(the stats the Skill asks for: an exact match, then a shared stat), the same purpose
(data/skill_purposes.json), then the nearest total stat requirement, then the pool's order.

The cut Skills' files are gone from the tree, so their numbers are read from a git ref that still
has them (default `HEAD` before the cut commit; pass `--ref <commit>` after it).

    python3 tools/gen_skill_swaps.py [--ref <commit>]

Also used by tools/gen_race_fighters.py and tools/gen_presets.py through `swap_for()` and
`ranked()` to rebuild the kits that named a cut Skill.
"""
import json
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "data", "skill_swaps.json")
REQ = ["strength", "intelligence", "dexterity", "spirit"]
REF = "HEAD"


def show(ref, path):
    return subprocess.run(["git", "show", "%s:%s" % (ref, path)], cwd=ROOT, capture_output=True, text=True, check=True).stdout


def facts(text):
    """The school stats and total requirement of a Skill file's text."""
    reqs = {k: int(v) for k, v in re.findall(r"^requires_(%s) = (\d+)" % "|".join(REQ), text, re.M)}
    return reqs


def load_all(ref):
    """{res path: dict(arch, kind, reqs, purpose, order)} for every pool Skill of `ref`."""
    pools = json.loads(show(ref, "data/skill_pools.json"))
    purposes = json.loads(show(ref, "data/skill_purposes.json"))["skills"]
    out = {}
    for arch, kinds in pools.items():
        for cat, paths in kinds.items():
            kind = "special" if cat == "special" else "super"
            for i, p in enumerate(paths):
                text = show(ref, p.replace("res://", ""))
                out[p] = dict(arch=arch, kind=kind, reqs=facts(text), purpose=purposes.get(p, ""), order=i)
    return out


def distance(a, b):
    """Smaller is closer: (school mismatch, purpose mismatch, requirement gap, order)."""
    ka, kb = set(a["reqs"]), set(b["reqs"])
    school = 0 if ka == kb else (1 if ka & kb else 2)
    purpose = 0 if a["purpose"] and a["purpose"] == b["purpose"] else 1
    gap = abs(sum(a["reqs"].values()) - sum(b["reqs"].values()))
    return (school, purpose, gap, b["order"])


def ranked(cut, kept, skills):
    """The kept Skills of the cut Skill's class and kind, closest first."""
    me = skills[cut]
    pool = [p for p in kept if skills[p]["arch"] == me["arch"] and skills[p]["kind"] == me["kind"]]
    return sorted(pool, key=lambda p: distance(me, skills[p]))


def main():
    ref = REF
    if "--ref" in sys.argv:
        ref = sys.argv[sys.argv.index("--ref") + 1]
    skills = load_all(ref)
    kept_now = json.load(open(os.path.join(ROOT, "data", "skill_pools.json")))
    kept = {p for kinds in kept_now.values() for paths in kinds.values() for p in paths}
    kept = [p for p in skills if p in kept]
    table = {}
    for p in skills:
        if p in kept:
            continue
        best = ranked(p, kept, skills)[0]
        table[os.path.basename(p)[:-5]] = os.path.basename(best)[:-5]
    with open(OUT, "w") as f:
        json.dump(dict(sorted(table.items())), f, indent=1)
        f.write("\n")
    print("Wrote %d swaps to %s" % (len(table), OUT))


if __name__ == "__main__":
    main()
