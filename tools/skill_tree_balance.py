#!/usr/bin/env python3
"""Reads the Skill tree sim's tables and tunes base Skills that sit far from the rest
(docs/content/skill-tree-balance.md; only on a balance pass Ricardo asked for).

  for c in <classes>: godot --headless --path . --script res://tools/skill_tree_sim.gd -- class=$c > out/$c.tsv
  python3 tools/skill_tree_balance.py out               # the report: base Skills by class, capstones against plain
  python3 tools/skill_tree_balance.py out --apply       # scales the damage of base Skills outside the band
  python3 tools/skill_tree_balance.py out --level 0.7 1.5 [--apply]   # scales a whole class's Specials or Supers whose
                                                        # own median sits outside 0.7 to 1.5 times the median of all

Worth of a cast = damage on the first dummy + SPLASH of the damage on the other four + healing, in the sim's
15 seconds. A Special's cost = its Mana + CAST_COST for every second of its cast; a Super's = its bars.
Band (Proposed): a base Skill stays between FLOOR and CAP times the median worth per cost of its kind over all ten
classes (a Mana point, or a bar, buys about the same in every class).
Above CAP its damage is cut to CAP; below FLOOR it is raised to FLOOR when damage is its job (DAMAGE_JOBS) and
the cast landed. A capstone is flagged when it is worth more than CAPSTONE_CAP times the plain Skill for its cost.
Rerun the sim after --apply: a Skill that also heals, or hits in steps, lands near the band, not on it.
"""
import glob
import json
import os
import re
import statistics
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SPLASH = 0.35
CAST_COST = 10      # Mana a second of cast time counts as
CAP = 2.5
FLOOR = 0.5
CAPSTONE_CAP = 2.0
DAMAGE_JOBS = {"burst", "finisher", "crowd", "poke", "starter", "extender", "zoning", "reversal"}
MIN_STEP, MAX_STEP = 0.2, 3.0
DEAD_ZONE = 0.1     # a change smaller than this is not worth making


def read(folder):
    rows = []
    for name in sorted(glob.glob(os.path.join(folder, "*.tsv"))):
        for line in open(name):
            c = line.rstrip("\n").split("\t")
            if len(c) < 14 or c[0] == "class":
                continue
            rows.append(dict(cls=c[0], kind=c[1], skill=c[2], var=c[3], style=c[4], default=c[5] == "1", mana=int(c[6]),
                             cooldown=int(c[7]), bars=int(c[8]), cast=int(c[9]), single=int(c[10]), total=int(c[11]),
                             heal=int(c[12]), hit=int(c[13])))
    return rows


def damage(r):
    return r["single"] + SPLASH * (r["total"] - r["single"])


def worth(r):
    return damage(r) + r["heal"]


def cost(r):
    if r["kind"] == "super":
        return max(r["bars"], 1)
    return (r["mana"] or 30) + r["cast"] / 60.0 * CAST_COST


def per_cost(r):
    return worth(r) / cost(r)


def skill_path(r):
    return "res://data/%s/%s.tres" % ("supers" if r["kind"] == "super" else "specials", r["skill"])


def own_files(path):
    """The Skill's file and the files only it pulls in (its shots, tiles, parts)."""
    users = {}
    deps = {}
    for f in glob.glob(os.path.join(ROOT, "data/specials/**/*.tres"), recursive=True) + \
            glob.glob(os.path.join(ROOT, "data/supers/**/*.tres"), recursive=True):
        found = re.findall(r'path="res://(data/(?:specials|supers)/[^"]+\.tres)"', open(f).read())
        deps[f] = [os.path.join(ROOT, d) for d in found]
        for d in deps[f]:
            users.setdefault(d, set()).add(f)
    start = os.path.join(ROOT, path.replace("res://", ""))
    seen = []

    def walk(f):
        if f in seen or f not in deps:
            return
        seen.append(f)
        for d in deps[f]:
            walk(d)
    walk(start)
    return [f for f in seen if f == start or users.get(f, set()) <= set(seen)]


def scale(path, factor):
    changed = []
    for f in own_files(path):
        text = open(f).read()

        def grow(m):
            new = max(1, round(int(m.group(2)) * factor))
            changed.append("%s %s %s -> %d" % (os.path.basename(f), m.group(1), m.group(2), new))
            return "%s = %d" % (m.group(1), new)
        new_text = re.sub(r"^(damage|damage_percent) = (\d+)$", grow, text, flags=re.M)
        if new_text != text:
            open(f, "w").write(new_text)
    return changed


def main():
    folder = sys.argv[1]
    apply = "--apply" in sys.argv
    rows = read(folder)
    jobs = json.load(open(os.path.join(ROOT, "data/skill_purposes.json")))["skills"]
    plain = [r for r in rows if r["var"] == "plain"]
    print("## Base Skills: worth per cost against the median of all classes")
    medians = {}
    for kind in ("special", "super"):
        medians[kind] = statistics.median([per_cost(r) for r in plain if r["kind"] == kind and worth(r) > 0])
        print("%s median: %.1f" % (kind, medians[kind]))
    for cls in sorted(set(r["cls"] for r in rows)):
        for kind in ("special", "super"):
            group = [r for r in plain if r["cls"] == cls and r["kind"] == kind]
            landed = [per_cost(r) for r in group if worth(r) > 0]
            if not landed:
                continue
            median = medians[kind]
            print("%s %s (its own median %.1f) | %s" % (cls, kind, statistics.median(landed) / median, "  ".join(
                "%s %.1f" % (r["skill"], per_cost(r) / median) for r in sorted(group, key=per_cost))))
            for r in group:
                ratio = per_cost(r) / median
                target = None
                if ratio > CAP:
                    target = CAP
                elif ratio < FLOOR and jobs.get(skill_path(r)) in DAMAGE_JOBS and damage(r) > 0:
                    target = FLOOR
                if target is None:
                    continue
                want = target * median * cost(r) - r["heal"]
                if want <= 0 or damage(r) <= 0:
                    print("   %s at %.1f: healing alone puts it there, not tuned" % (r["skill"], ratio))
                    continue
                factor = min(max(want / damage(r), MIN_STEP), MAX_STEP)
                if abs(factor - 1.0) < DEAD_ZONE:
                    continue
                print("   %s at %.1f -> %.1f: damage x%.2f" % (r["skill"], ratio, target, factor))
                if apply:
                    for line in scale(skill_path(r), factor):
                        print("      " + line)
    if "--level" in sys.argv:
        at = sys.argv.index("--level")
        low, high = float(sys.argv[at + 1]), float(sys.argv[at + 2])
        print("\n## Classes pulled between %.1f and %.1f times the median" % (low, high))
        factors = {}
        for cls in sorted(set(r["cls"] for r in rows)):
            for kind in ("special", "super"):
                group = [r for r in plain if r["cls"] == cls and r["kind"] == kind]
                landed = [per_cost(r) for r in group if worth(r) > 0]
                own = statistics.median(landed) / medians[kind]
                target = high if own > high else low if own < low else own
                if abs(target / own - 1.0) < DEAD_ZONE:
                    continue
                print("%s %s: %.2f -> %.2f, damage x%.2f" % (cls, kind, own, target, target / own))
                for r in group:
                    # a Skill two classes share takes the gentler change
                    path = skill_path(r)
                    f = target / own
                    if damage(r) > 0 and (path not in factors or abs(f - 1.0) < abs(factors[path] - 1.0)):
                        factors[path] = f
        if apply:
            for path, f in sorted(factors.items()):
                for line in scale(path, f):
                    print("   " + line)
        return
    print("\n## Capstones worth more than %.1f times the plain Skill for their cost" % CAPSTONE_CAP)
    by = {}
    for r in rows:
        by.setdefault((r["cls"], r["kind"], r["skill"]), {})[r["var"]] = r
    spread = {"under 0.9": 0, "0.9 to 1.1": 0, "1.1 to 1.5": 0, "1.5 to 2": 0, "over 2": 0, "plain does nothing here": 0}
    for key, variants in sorted(by.items()):
        base = variants["plain"]
        for name, r in variants.items():
            if name == "plain":
                continue
            if worth(base) <= 0:
                spread["plain does nothing here"] += 1
                continue
            ratio = per_cost(r) / per_cost(base)
            spread["under 0.9" if ratio < 0.9 else "0.9 to 1.1" if ratio < 1.1 else "1.1 to 1.5" if ratio < 1.5
                   else "1.5 to 2" if ratio <= CAPSTONE_CAP else "over 2"] += 1
            if ratio > CAPSTONE_CAP:
                print("%.2f  %s %s / %s%s: damage %d -> %d, healing %d -> %d, Mana %d -> %d" % (
                    ratio, key[0], key[2], name, " (default)" if r["default"] else "", damage(base), damage(r),
                    base["heal"], r["heal"], base["mana"], r["mana"]))
    print("\n## Capstones by worth against plain: " + ", ".join("%s: %d" % kv for kv in spread.items()))


if __name__ == "__main__":
    main()
