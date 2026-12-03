#!/usr/bin/env python3
"""Skill file audit (2026-12-03): finds the files under data/specials and data/supers that nothing uses.

    python3 tools/skill_audit.py             summary, writes /tmp/skill_audit.json
    python3 tools/skill_audit.py --list      also prints every unreferenced file, by class
    python3 tools/skill_audit.py --check     exit 1 if any unreferenced Skill or helper file exists
    python3 tools/skill_audit.py --dangling  exit 1 if a res://data/specials|supers path is referenced but missing

ROOTS (what keeps a Skill alive): the ids in data/skill_trees.json, the `to` side of data/skill_swaps.json,
and every other text file under data/ and scripts/ (units, kits, quests, bosses, scripts naming a Skill by
path or by quoted id), apart from the CATALOGUES below, which only list Skills and are pruned afterwards.
EDGES: a .tres reaches the files in its `ext_resource path="res://..."` lines and the ids it names in quotes
(`id = &"..."`, follow-up ids). A reachable file is followed transitively.
A name is matched as a whole quoted string (`"viper_knife"`, `&"viper_knife"`) or as a res:// path.
"""
import json
import os
import re
import sys
from collections import defaultdict

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FOLDERS = ["data/specials", "data/supers"]
OUT = "/tmp/skill_audit.json"

# Files that only catalogue Skills: they never keep a Skill file alive (rel paths).
CATALOGUES = {
    "data/skill_charts.json", "data/skill_pools.json", "data/skill_purposes.json", "data/skill_swaps.json",
    "data/skill_trees.json",  # its keys are roots (read separately)
    "data/training_catalog.tres",  # the Training Room's picker: lists every Skill file
    "data/hit_look_audit.json", "data/audio/sound_map.tres", "data/packs/packs.json",
}
# Folders that only catalogue Skills: the Skill stages (view-side pictures keyed by Skill id).
CATALOGUE_DIRS = ("scripts/game/stages/",)
# Hand exemptions: file stem -> reason. Real special cases only.
EXEMPT = {}

TEXT_EXT = (".gd", ".json", ".tres", ".tscn", ".cfg", ".res")
PATH_RE = re.compile(r'res://data/(?:specials|supers)/[A-Za-z0-9_/]+\.tres')
STR_RE = re.compile(r'"([A-Za-z0-9_]+)"')


def rel(p):
    return os.path.relpath(p, ROOT).replace(os.sep, "/")


def read(p):
    with open(p, encoding="utf-8", errors="replace") as f:
        return f.read()


def walk(top):
    for d, _, files in os.walk(os.path.join(ROOT, top)):
        for n in sorted(files):
            if n.endswith(TEXT_EXT):
                yield os.path.join(d, n)


def load_nodes():
    nodes = {}  # res path -> info
    for folder in FOLDERS:
        for p in walk(folder):
            if not p.endswith(".tres"):
                continue
            text = read(p)
            res = "res://" + rel(p)
            stem = os.path.splitext(os.path.basename(p))[0]
            ids = set(re.findall(r'^id = &"([^"]+)"', text, re.M))
            is_action = "action_data.gd" in text
            skill = is_action and (re.search(r"^is_special = true", text, re.M) is not None
                                   or re.search(r"^super_cost = [1-9]", text, re.M) is not None)
            kind = "projectile" if "projectile_data.gd" in text else "buff" if "buff_data.gd" in text else \
                "skill" if skill else "helper"
            nodes[res] = dict(path=res, file=rel(p), stem=stem, ids=ids, kind=kind, size=os.path.getsize(p),
                              text=text, folder=folder)
    return nodes


def references(text):
    """(res paths, quoted names) in a text. A `learned_specials` / `learned_supers` line is only the
    Training Room's bookkeeping of what a preset has learned, not a use: it is skipped (the equipped
    `specials` / `supers` lines count). A preset's ext_resource lines that only a learned line uses are
    therefore skipped too, by dropping an ext_resource whose id appears nowhere else."""
    if "\nlearned_" in text:
        kept = [ln for ln in text.split("\n") if not ln.startswith("learned_")]
        body = "\n".join(ln for ln in kept if not ln.startswith("[ext_resource"))
        live = []
        for ln in kept:
            if ln.startswith("[ext_resource"):
                m = re.search(r'id="([^"]+)"', ln)
                if m and 'ExtResource("%s")' % m.group(1) not in body:
                    continue
            live.append(ln)
        text = "\n".join(live)
    return set(PATH_RE.findall(text)), set(STR_RE.findall(text))


def build():
    nodes = load_nodes()
    by_name = defaultdict(set)
    for res, n in nodes.items():
        by_name[n["stem"]].add(res)
        for i in n["ids"]:
            by_name[i].add(res)
    node_files = {n["file"] for n in nodes.values()}

    roots = defaultdict(set)  # res path -> set of root descriptions
    trees = json.loads(read(os.path.join(ROOT, "data/skill_trees.json")))["trees"]
    for p in trees:
        if p in nodes:
            roots[p].add("skill_trees")
    swaps = json.loads(read(os.path.join(ROOT, "data/skill_swaps.json")))
    for to in swaps.values():
        for folder in FOLDERS:
            p = "res://%s/%s.tres" % (folder, to)
            if p in nodes:
                roots[p].add("skill_swaps(to)")
    for stem, why in EXEMPT.items():
        for p in by_name.get(stem, ()):
            roots[p].add("exempt: " + why)

    for top in ("data", "scripts"):
        for p in walk(top):
            r = rel(p)
            if r in node_files or r in CATALOGUES or r.startswith(CATALOGUE_DIRS):
                continue
            paths, names = references(read(p))
            for q in paths:
                if q in nodes:
                    roots[q].add(r)
            for name in names:
                for q in by_name.get(name, ()):
                    roots[q].add(r)

    edges = {}
    for res, n in nodes.items():
        paths, names = references(n["text"])
        out = {q for q in paths if q in nodes}
        for name in names:
            out |= by_name.get(name, set())
        out.discard(res)
        edges[res] = out

    reach, stack = set(), list(roots)
    while stack:
        q = stack.pop()
        if q in reach:
            continue
        reach.add(q)
        stack.extend(edges.get(q, ()))
    return nodes, roots, reach


def dangling(nodes):
    """References to a Skill file that does not exist. The ids data/skill_swaps.json maps (cut earlier) are
    expected to be missing: tests name them to prove they are gone."""
    cut = set(json.loads(read(os.path.join(ROOT, "data/skill_swaps.json"))))
    bad = []
    for top in ("data", "scripts", "tools", "tests"):
        for p in walk(top):
            for q in PATH_RE.findall(read(p)):
                if q not in nodes and os.path.splitext(os.path.basename(q))[0] not in cut:
                    bad.append((rel(p), q))
    return bad


def main():
    args = sys.argv[1:]
    nodes, roots, reach = build()
    if "--dangling" in args:
        bad = dangling(nodes)
        for f, q in bad:
            print("DANGLING %s -> %s" % (f, q))
        print("%d dangling references" % len(bad))
        sys.exit(1 if bad else 0)
    dead = sorted(q for q in nodes if q not in reach)
    kinds = defaultdict(lambda: [0, 0, 0, 0])  # total, reachable, unreferenced, bytes of unreferenced
    for q, n in nodes.items():
        k = kinds[n["kind"]]
        k[0] += 1
        if q in reach:
            k[1] += 1
        else:
            k[2] += 1
            k[3] += n["size"]
    print("%-11s %6s %9s %12s %9s" % ("kind", "total", "reachable", "unreferenced", "bytes"))
    for kind in ("skill", "helper", "projectile", "buff"):
        t = kinds[kind]
        print("%-11s %6d %9d %12d %9d" % (kind, *t))
    report = dict(unreferenced=[dict(path=q, kind=nodes[q]["kind"], size=nodes[q]["size"]) for q in dead],
                  counts={k: v for k, v in kinds.items()})
    with open(OUT, "w") as f:
        json.dump(report, f, indent=1, sort_keys=True)
    if "--list" in args:
        for q in dead:
            n = nodes[q]
            m = re.search(r"^required_class = (\d+)", n["text"], re.M)
            print("%-10s class=%-3s %s" % (n["kind"], m.group(1) if m else "-", n["file"]))
    if "--check" in args and dead:
        print("FAIL: %d unreferenced Skill files (python3 tools/skill_audit.py --list)" % len(dead))
        sys.exit(1)


if __name__ == "__main__":
    main()
