#!/usr/bin/env python3
"""Scores every race on the race star chart (docs/design/races.md), checks it against the budget
and rewrites docs/content/race-charts.md.

Reads the races' .tres data (no Godot needed): data/races/*.tres, the budget in
data/races/budget.tres and the unit types in data/units/*.tres.

    python3 tools/race_chart.py           # rewrite race-charts.md
    python3 tools/race_chart.py --print   # print every race's points and flags
    python3 tools/race_chart.py --check   # exit 1 when a race is out of budget

The budget is flexible (decided 2026-10-24): the 8 stats are not worth the same, so each has a weight
(points per percent away from the humans' 100%), a race's net is the sum, and every race has to stay
within the tolerance of 0 with at least one con for any benefit. The same rules are in
scripts/sim/race_budget.gd, which tests/test_races.gd runs on every race.
"""
import glob
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from skill_chart import parse  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CHARTS = os.path.join(ROOT, "docs/content/race-charts.md")

STATS = ["health", "mana", "endurance", "spirit", "damage", "speed", "size", "carry_weight"]
NAMES = {"health": "Health", "mana": "Mana", "endurance": "Endurance", "spirit": "Spirit", "damage": "Damage",
         "speed": "Speed", "size": "Size", "carry_weight": "Carry Weight"}
RANKS = ["Normal", "Champion", "Elite", "Boss"]
BAR_CELLS = 10   # a bar of this many blocks is 100%
MIN_CONS = 1


def load(folder):
    return [parse("res://%s/%s" % (folder, os.path.basename(p))) for p in sorted(glob.glob(os.path.join(ROOT, folder, "*.tres")))]


def budget():
    return parse("res://data/races/budget.tres")


def races():
    found = [r for r in load("data/races") if "display_name" in r]
    return sorted(found, key=lambda r: (r["id"] != "human", r["id"]))


def units():
    order = ["fighter", "grunt", "champion", "elite"]
    found = {u["id"]: u for u in load("data/units")}
    return [found[k] for k in order if k in found] + [u for k, u in found.items() if k not in order]


def points(race, b):
    return {k: (race.get(k + "_percent", 100) - 100) * b[k + "_weight"] for k in STATS}


def score(race, b):
    p = points(race, b)
    net = sum(p.values())
    flags = []
    for k in STATS:
        v = race.get(k + "_percent", 100)
        if v < b["min_percent"] or v > b["max_percent"]:
            flags.append("%s %d%% is outside %d%% to %d%%" % (NAMES[k], v, b["min_percent"], b["max_percent"]))
    if abs(net) > b["tolerance"]:
        flags.append("net %+d is past the tolerance of %d" % (net, b["tolerance"]))
    over = sum(1 for k in STATS if race.get(k + "_percent", 100) > 100)
    under = sum(1 for k in STATS if race.get(k + "_percent", 100) < 100)
    if over and under < MIN_CONS:
        flags.append("benefits without a con")
    if not race.get("passive_name") and race["id"] != "human":
        flags.append("no passive")
    return {"points": p, "net": net, "benefits": sum(v for v in p.values() if v > 0),
            "cons": sum(v for v in p.values() if v < 0), "flags": flags}


def bar(percent):
    cells = max(0, round(percent * BAR_CELLS / 100))
    return "█" * cells + "·" * max(0, 2 * BAR_CELLS - cells)


def stacked(race, unit, key):
    """A stat of a race and unit together, in percent (units only change four of the stats)."""
    value = race.get(key + "_percent", 100)
    if key in ("health", "damage", "speed", "size"):
        value = value * unit.get(key + "_percent", 100) // 100
    return value


def abilities(u):
    can = ["light"]
    if u.get("allow_medium"):
        can.append("medium")
    if u.get("allow_heavy"):
        can.append("heavy")
    out = [", ".join(can)]
    out.append("blocks" if u.get("can_block") else "can't block")
    out.append("dodges" if u.get("can_dodge") else "can't dodge")
    out.append("Skills" if u.get("uses_skills") else "no Skills")
    out.append("Mana" if u.get("has_mana") else "no Mana")
    out.append("Super gauge" if u.get("has_super_gauge") else "no Super gauge")
    return "; ".join(out)


def report():
    b = budget()
    return b, [(r, score(r, b)) for r in races()], units()


def write_charts(b, scored, us):
    out = []
    out.append("# Race Charts\n")
    out.append("Every race's **star chart** (see the [races design](../design/races.md)), scored against the budget so no race ends up better than the others without a price. Humans are 100% on every stat and the frame of reference.\n")
    out.append("**Generated**: `python3 tools/race_chart.py` rewrites this page from `data/races/` and `data/units/`. Run it after adding or changing a race or a unit type; `python3 tools/race_chart.py --check` fails when a race is out of budget, and `tests/test_races.gd` checks the same rules on every race.\n")
    out.append("## The budget\n")
    out.append("The budget is **flexible** (decided 2026-10-24): the stats are not worth the same, so each has a weight (**Proposed**, in `data/races/budget.tres`), in points per percent away from the humans' 100%. A race's **net** is its stats' points added up (humans: 0). The passive is flavor and sits outside the budget.\n")
    out.append("| Stat | What it multiplies | Points per 1% |")
    out.append("|---|---|---|")
    what = {"health": "the amount of Health", "mana": "Mana and its regeneration", "endurance": "Stamina and its regeneration",
            "spirit": "the Super gauge's capacity and how fast it fills", "damage": "all damage dealt",
            "speed": "movement and action speed, on top of Dexterity", "size": "the body, its hitbox and the reach of attacks and Skills",
            "carry_weight": "carry capacity, so how heavy an armor"}
    for k in STATS:
        out.append("| %s | %s | %d |" % (NAMES[k], what[k], b[k + "_weight"]))
    out.append("")
    out.append("Rules checked (flags):\n")
    out.append("- **Net** within **±%d** points of the humans (a race is neither strictly better nor strictly worse)." % b["tolerance"])
    out.append("- **Every benefit has a con**: any stat over 100%% needs at least %d stat under 100%%." % MIN_CONS)
    out.append("- Every stat within **%d%% to %d%%**." % (b["min_percent"], b["max_percent"]))
    out.append("- Every race but the humans has a **passive**.\n")
    out.append("## Races\n")
    head = "| Race | " + " | ".join(NAMES[k] for k in STATS) + " | Benefits | Cons | Net | Passive | Flags |"
    out.append(head)
    out.append("|" + "---|" * (len(STATS) + 6))
    for r, s in scored:
        cells = " | ".join("%d%%" % r.get(k + "_percent", 100) for k in STATS)
        passive = ("%s: %s" % (r["passive_name"], r["passive_text"])) if r.get("passive_name") else "—"
        out.append("| %s | %s | +%d | %d | **%+d** | %s | %s |" % (r["display_name"], cells, s["benefits"], s["cons"], s["net"],
                                                                passive, "; ".join(s["flags"]) or "—"))
    out.append("")
    out.append("### Star charts\n")
    out.append("Each block is 10%; the first 10 blocks are the humans' 100%.\n")
    for r, s in scored:
        out.append("**%s**\n" % r["display_name"])
        out.append("```")
        for k in STATS:
            v = r.get(k + "_percent", 100)
            out.append("%-13s %-20s %4d%%  %+d" % (NAMES[k], bar(v), v, s["points"][k]))
        out.append("```\n")
    out.append("## Unit types\n")
    out.append("Unit types change a few numbers and what a unit can do. Their percents **stack** on the race's: an Elite human is 130% of a human's size, an Elite goblin 130% of a goblin's (**Proposed** numbers, a first pass).\n")
    out.append("| Unit | Health | Damage | Speed | Size | Poise breaks on | Can do |")
    out.append("|---|---|---|---|---|---|---|")
    for u in us:
        out.append("| %s | %d%% | %d%% | %d%% | %d%% | %s | %s |" % (
            u["display_name"], u["health_percent"], u["damage_percent"], u["speed_percent"], u["size_percent"],
            {0: "any attack", 1: "mediums and up", 2: "heavies and up", 3: "Ultimates"}[u["rank"]], abilities(u)))
    out.append("")
    out.append("### Race and unit together\n")
    out.append("The percents a unit of each race ends up with (race × unit).\n")
    out.append("| Race | Unit | Health | Damage | Speed | Size |")
    out.append("|---|---|---|---|---|---|")
    for r, _ in scored:
        for u in us:
            out.append("| %s | %s | %s |" % (r["display_name"], u["display_name"],
                                              " | ".join("%d%%" % stacked(r, u, k) for k in ("health", "damage", "speed", "size"))))
    out.append("")
    with open(CHARTS, "w") as f:
        f.write("\n".join(out))


def main(argv):
    b, scored, us = report()
    if "--print" in argv or "--check" in argv:
        bad = 0
        for r, s in scored:
            print("%-8s net %+5d (benefits %+d, cons %d)  %s" % (r["display_name"], s["net"], s["benefits"], s["cons"],
                                                              ("! " + "; ".join(s["flags"])) if s["flags"] else "ok"))
            bad += bool(s["flags"])
        if "--check" in argv:
            sys.exit(1 if bad else 0)
        return
    write_charts(b, scored, us)
    print("Scored %d races into %s" % (len(scored), os.path.relpath(CHARTS, ROOT)))


if __name__ == "__main__":
    main(sys.argv[1:])
