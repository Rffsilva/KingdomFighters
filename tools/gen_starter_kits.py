#!/usr/bin/env python3
"""Writes each archetype's starter shelf into data/archetypes/<id>.tres
(docs/design/skill-upgrades.md): the Skills a new character picks its first kit from (2 of 4
Specials, 1 of 3 Supers, 1 of 3 Ultimates), the archetype's own Skills with the lowest stat
requirements. Starter Skills ignore their requirements (CharacterSheet.starter).

    python3 tools/gen_starter_kits.py
"""
import json
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHELF = {"special": 4, "super": 3, "ultimate": 3}
FIELD = {"special": "starter_specials", "super": "starter_supers", "ultimate": "starter_ultimates"}


def req_total(path):
    text = open(os.path.join(ROOT, path.replace("res://", ""))).read()
    return sum(int(v) for v in re.findall(r"requires_\w+ = (\d+)", text))


def main():
    pools = json.load(open(os.path.join(ROOT, "data/skill_pools.json")))
    for arch, cats in pools.items():
        path = os.path.join(ROOT, "data/archetypes/%s.tres" % arch)
        text = open(path).read()
        # drop what an earlier run wrote
        text = re.sub(r'\[ext_resource [^\n]*id="(?:sk_action|sk_\w+)"\]\n', "", text)
        text = re.sub(r"starter_\w+ = [^\n]*\n", "", text)
        ext = ['[ext_resource type="Script" path="res://scripts/sim/action_data.gd" id="sk_action"]']
        fields = []
        for cat, count in SHELF.items():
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
