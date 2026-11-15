#!/usr/bin/env python3
"""Turn the rows of tools/hit_look_audit.gd into the table and the committed data/hit_look_audit.json.

usage: python3 tools/hit_look_report.py <out dir of the audit> [--write] [--table table.md] [--group might]

  --write   merge the rows into data/hit_look_audit.json (rows of Skills not in this run are kept), which
            tests/test_hit_look.gd reads: every Skill has a row, no row is flagged, every fingerprint is current
  --table   write the flagged rows as a Markdown table (default: print a summary and the flagged ids)
"""
import argparse
import glob
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, "data", "hit_look_audit.json")
SCENES = ["e", "decoy", "s"]


def load(out):
    rows = []
    for path in sorted(glob.glob(os.path.join(out, "rows_*.json"))):
        rows += json.load(open(path))
    skills = {}
    for r in rows:
        s = skills.setdefault(r["id"], {"id": r["id"], "kind": r["kind"], "group": r.get("group", ""),
                                        "stage": r.get("stage", ""), "fingerprint": r.get("fingerprint", ""),
                                        "scenes": {}})
        s["scenes"][r["scene"]] = {"hit": [round(r["hit_min"]), round(r["hit_max"])] if r["hits"] else None,
                                   "seen": [round(r["seen_min"]), round(r["seen_max"])] if r["drawn"] else None,
                                   "flags": r["flags"]}
    return skills


def flags_of(s):
    out = []
    for scene in SCENES:
        for f in s["scenes"].get(scene, {}).get("flags", []):
            if f not in out:
                out.append(f)
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("--write", action="store_true")
    ap.add_argument("--table")
    ap.add_argument("--group")
    args = ap.parse_args()
    skills = load(args.out)
    if args.group:
        skills = {k: v for k, v in skills.items() if v["group"] == args.group}
    flagged = {k: v for k, v in skills.items() if flags_of(v)}
    by_group = {}
    for s in skills.values():
        g = by_group.setdefault(s["group"] or "-", [0, 0])
        g[0] += 1
        g[1] += 1 if flags_of(s) else 0
    print("hit look: %d actions, %d flagged" % (len(skills), len(flagged)))
    for g in sorted(by_group):
        print("  %-8s %3d of %3d flagged" % (g, by_group[g][1], by_group[g][0]))
    lines = ["| Skill | group | stage | flags | ahead: hit / seen | side: hit / seen |", "|---|---|---|---|---|---|"]
    for k in sorted(flagged, key=lambda k: (flagged[k]["group"], flagged[k]["stage"], k)):
        s = flagged[k]
        e = s["scenes"].get("decoy") or s["scenes"].get("e") or {}
        side = s["scenes"].get("s") or {}
        fmt = lambda sc: "%s / %s" % (sc.get("hit"), sc.get("seen"))
        lines.append("| %s | %s | %s | %s | %s | %s |" % (k, s["group"], s["stage"], " ".join(flags_of(s)), fmt(e), fmt(side)))
    if args.table:
        open(args.table, "w").write("\n".join(lines) + "\n")
        print("table: %s" % args.table)
    else:
        for k in sorted(flagged):
            print("  %s: %s" % (k, " ".join(flags_of(flagged[k]))))
    if args.write:
        data = json.load(open(DATA)) if os.path.exists(DATA) else {"generated_by": "tools/hit_look_audit.gd", "skills": {}}
        data["skills"].update(skills)
        data["skills"] = {k: data["skills"][k] for k in sorted(data["skills"])}
        json.dump(data, open(DATA, "w"), indent="\t", sort_keys=True)
        open(DATA, "a").write("\n")
        print("wrote %s (%d actions)" % (DATA, len(data["skills"])))
    return 0


if __name__ == "__main__":
    sys.exit(main())
