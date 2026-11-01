#!/usr/bin/env python3
"""Writes each archetype's starter shelf into data/archetypes/<id>.tres
(docs/design/skill-upgrades.md): the Skills a new character picks its first kit from (2 of 4
Specials, 1 of 3 Supers, 1 of 3 Ultimates). The Specials are the archetype's own Skills with
the lowest stat requirements; the Supers and Ultimates are Neutral body Skills (no
requirements, 2026-11-01: the archetypes' own need 24 to 108 points, far past level 1's 6),
a different three for each archetype in turn. Starter Skills ignore their requirements
(CharacterSheet.starter).

    python3 tools/gen_starter_kits.py
"""
import json
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHELF = {"special": 4, "super": 3, "ultimate": 3}
FIELD = {"special": "starter_specials", "super": "starter_supers", "ultimate": "starter_ultimates"}
# The catalog arrays the Neutral body Supers and Ultimates are read from.
NEUTRAL = {"super": "supers", "ultimate": "ultimates"}


def req_total(path):
    text = open(os.path.join(ROOT, path.replace("res://", ""))).read()
    return sum(int(v) for v in re.findall(r"requires_\w+ = (\d+)", text))


def neutral_skills(cat):
    """The training catalog's Skills of `cat` with no stat requirements, in catalog order."""
    text = open(os.path.join(ROOT, "data/training_catalog.tres")).read()
    paths = {rid: p for p, rid in re.findall(r'\[ext_resource [^\n]*path="([^"]+)" id="([^"]+)"\]', text)}
    line = re.search(r"^%s = [^\n]*" % NEUTRAL[cat], text, re.M).group(0)
    skills = [paths[rid] for rid in re.findall(r'ExtResource\("([^"]+)"\)', line) if paths[rid].endswith(".tres")]
    return [s for s in skills if req_total(s) == 0]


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
                ranked = sorted(enumerate(cats[cat]), key=lambda p: (req_total(p[1]), p[0]))[:count]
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
