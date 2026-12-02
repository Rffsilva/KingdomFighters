#!/usr/bin/env python3
"""Writes each archetype's starter shelf into data/archetypes/<id>.tres
(docs/design/skill-upgrades.md): the Skills a new character picks its first kit from (2 of 4
Specials, 1 of 3 Supers; the Ultimates were retired 2026-11-03, docs/design/skill-rework.md).
The Specials are the archetype's own Skills with the lowest stat requirements; the Supers are
the archetype's own 1-bar Supers with the lowest requirements (trinity step 6a, 2026-12-02:
the early class Super is the level 1 Super; the generic Neutral shelf Supers left the pools).
Starter Skills ignore their requirements (CharacterSheet.starter).

    python3 tools/gen_starter_kits.py
"""
import json
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHELF = {"special": 4, "super": 3}
FIELD = {"special": "starter_specials", "super": "starter_supers"}
# The catalog arrays the Neutral body Supers are read from.
NEUTRAL = {}


def req_total(path):
    text = open(os.path.join(ROOT, path.replace("res://", ""))).read()
    return sum(int(v) for v in re.findall(r"requires_\w+ = (\d+)", text))


def neutral_skills(cat):
    """The training catalog's Skills of `cat` with no stat requirements, in catalog order."""
    text = open(os.path.join(ROOT, "data/training_catalog.tres")).read()
    paths = {rid: p for p, rid in re.findall(r'\[ext_resource [^\n]*path="([^"]+)" id="([^"]+)"\]', text)}
    line = re.search(r"^%s = [^\n]*" % NEUTRAL[cat], text, re.M).group(0)
    skills = [paths[rid] for rid in re.findall(r'ExtResource\("([^"]+)"\)', line) if paths[rid].endswith(".tres")]
    # 1-bar Supers only: the catalog's Supers include the 2-bar old Ultimates.
    return [s for s in skills if req_total(s) == 0 and bars(s) <= 1]


def bars(path):
    m = re.search(r"^super_cost = (\d+)", open(os.path.join(ROOT, path.replace("res://", ""))).read(), re.M)
    return int(m.group(1)) if m else 0


def main():
    pools = json.load(open(os.path.join(ROOT, "data/skill_pools.json")))
    neutral = {cat: neutral_skills(cat) for cat in NEUTRAL}
    for n, (arch, cats) in enumerate(pools.items()):
        path = os.path.join(ROOT, "data/archetypes/%s.tres" % arch)
        text = open(path).read()
        # drop what an earlier run wrote
        text = re.sub(r'\[ext_resource [^\n]*id="(?:sk_action|sk_\w+)"\]\n', "", text)
        text = re.sub(r"starter_\w+ = [^\n]*\n", "", text)
        ext = ['[ext_resource type="Script" path="res://scripts/sim/action_data.gd" id="sk_action"]']
        fields = []
        for cat, count in SHELF.items():
            if cat in neutral:
                pool = neutral[cat]
                ranked = [(None, pool[(n * count + k) % len(pool)]) for k in range(count)]
            else:
                paths = cats[cat] + (cats.get("ultimate", []) if cat == "super" else [])
                if cat == "super":
                    paths = [p for p in paths if bars(p) <= 1]
                ranked = sorted(enumerate(paths), key=lambda p: (req_total(p[1]), p[0]))[:count]
            refs = []
            for i, (_, skill) in enumerate(ranked):
                rid = "sk_%s_%d" % (cat, i)
                ext.append('[ext_resource type="Resource" path="%s" id="%s"]' % (skill, rid))
                refs.append('ExtResource("%s")' % rid)
            fields.append('%s = Array[ExtResource("sk_action")]([%s])' % (FIELD[cat], ", ".join(refs)))
        head, body = text.split("\n[resource]\n")
        text = head.rstrip("\n") + "\n" + "\n".join(ext) + "\n\n[resource]\n" + body.rstrip("\n") + "\n" + "\n".join(fields) + "\n"
        open(path, "w").write(text)
        print(arch, [os.path.basename(f) for f in re.findall(r'path="(res://data/\w+/\w+\.tres)" id="sk_', text)])


if __name__ == "__main__":
    main()
