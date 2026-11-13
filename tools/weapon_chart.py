#!/usr/bin/env python3
"""Scores every weapon attack (light, medium, heavy) on the weapon attack star chart
(docs/design/weapon-attack-design.md).

Reads the weapons' .tres data (no Godot needed), scores each of the 8 axes from 0 to 20,
checks the design document's rules and rewrites docs/content/weapon-charts.md.

    python3 tools/weapon_chart.py                  # rewrite weapon-charts.md
    python3 tools/weapon_chart.py --print          # print every attack's scores and flags
    python3 tools/weapon_chart.py --json out.json  # also dump every score and raw value

The scores come from the data and the scales below (Proposed); the budget each button
should sit at is BUDGET.
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from skill_chart import parse  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CHARTS = os.path.join(ROOT, "docs/content/weapon-charts.md")

AXES = ["reach", "area", "hs", "sf", "af", "rf", "dmg", "disp"]
AXIS_NAMES = {"reach": "Reach", "area": "Area", "hs": "Hitstun", "sf": "Startup", "af": "Active",
              "rf": "Recovery", "dmg": "Damage", "disp": "Displacement"}
MAX_POINTS = 20
BUTTONS = [("light_attack", "Light"), ("medium_attack", "Medium"), ("heavy_attack", "Heavy")]
# The budget each button should sit at on this scale (the design document's example is light
# 40, medium 70, heavy 100; these are the built weapons' medians before the 2026-10-21 rework)
# and how far an attack may stray from it before it is an outlier, in percent of the budget.
BUDGET = {"Light": 62, "Medium": 78, "Heavy": 88}
TOLERANCE_PERCENT = 10
# "No light, medium or heavy should be really slow" (Proposed caps on SF, per button).
MAX_STARTUP = {"Light": 10, "Medium": 16, "Heavy": 24}
# A gatling combos when the hit's hitstun covers the next attack's SF plus this (balance.md).
GATLING_MARGIN = 2
# Half a body: area attacks' circles reach their range past the body (range + 24).
BODY_HALF = 24


def lerp_points(raw, lo, hi):
    """0 points at `lo`, MAX_POINTS at `hi` (either way round), clamped, to one decimal."""
    t = (raw - lo) / (hi - lo)
    return round(max(0.0, min(1.0, t)) * MAX_POINTS, 1)


# Each axis: the raw value that scores 0 and the one that scores 20 (Proposed).
SCALES = {
    "reach": (0, 360),      # px from the body's front: hitbox + step-in, or the projectile's flight
    "area": None,           # px² of hitbox, on a log scale (see area_points)
    "hs": (0, 40),          # frames of hitstun
    "sf": (32, 0),          # startup frames: fewer is better
    "af": (0, 10),          # active frames: more is better, up to 10
    "rf": (44, 0),          # recovery frames: fewer is better
    "dmg": (0, 200),        # percent of the weapon's base damage, every hit counted
    "disp": (0, 50),        # px of push back or pull in
}
AREA_LOG = (1000, 120000)   # px² scoring 0 and 20


def area_points(px2):
    if px2 <= AREA_LOG[0]:
        return 0.0
    t = math.log(px2 / AREA_LOG[0]) / math.log(AREA_LOG[1] / AREA_LOG[0])
    return round(min(1.0, t) * MAX_POINTS, 1)


def raw_values(a):
    p = a.get("projectile")
    if p:
        hits = p.get("max_hits", 1) or 1
    elif a.get("rehit_interval", 0):
        hits = max(1, a["active"] // a["rehit_interval"])
    else:
        hits = 1
    reach = a.get("reach", 0) + a.get("move_distance", 0) if a.get("stop_in_range") or a.get("move_distance", 0) > 0 else a.get("reach", 0)
    area = 2 * a.get("half_width", 0) * a.get("reach", 0)
    r = a.get("area_radius", 0)
    if r:
        reach = max(reach, r - BODY_HALF)
        area = max(area, math.pi * r * r)
    if p:
        reach = max(reach, p["speed"] * p["lifetime"] / 60 + p.get("spawn_distance", 28) - BODY_HALF)
        area = max(area, math.pi * p["radius"] ** 2)
    return {
        "reach": reach, "area": area, "hs": a.get("hitstun", 0), "sf": a["startup"], "af": a["active"],
        "rf": a["recovery"], "dmg": a.get("damage_percent", 100) * hits, "disp": abs(a.get("push_distance", 0)),
        "hits": hits,
    }


def score(a):
    raw = raw_values(a)
    s = {}
    for ax in AXES:
        s[ax] = area_points(raw[ax]) if ax == "area" else lerp_points(raw[ax], *SCALES[ax])
    s["total"] = round(sum(s[ax] for ax in AXES), 1)
    return s, raw


def collect():
    """Every weapon (one entry per move set), with the weapons that share it."""
    sets = {}
    for d in sorted(os.listdir(os.path.join(ROOT, "data/weapons"))):
        path = f"res://data/weapons/{d}/{d}.tres"
        if d == "training_dummy" or not os.path.exists(path[6:]):
            continue
        w = parse(path)
        if "light_attack" not in w:
            continue  # monster and Kingdom army weapons are not player move sets
        key = tuple(w[k]["_path"] for k, _ in BUTTONS)
        e = sets.setdefault(key, {"weapons": [], "data": w})
        e["weapons"].append(w.get("display_name", d))
    return list(sets.values())



def flags(w):
    """The design document's rules each attack of weapon `w` breaks, as {button: [text]}."""
    out = {name: [] for _, name in BUTTONS}
    attacks = [w[k] for k, _ in BUTTONS]
    for (k, name), a in zip(BUTTONS, attacks):
        s, raw = score(a)
        low = BUDGET[name] * (100 - TOLERANCE_PERCENT) / 100
        high = BUDGET[name] * (100 + TOLERANCE_PERCENT) / 100
        if s["total"] > high:
            out[name].append("over budget (%.0f, target %d)" % (s["total"], BUDGET[name]))
        elif s["total"] < low:
            out[name].append("under budget (%.0f, target %d)" % (s["total"], BUDGET[name]))
        if raw["hits"] > 1:
            out[name].append("hits a target %d times (one hit per attack)" % raw["hits"])
        if not (a.get("reach", 0) > 0 or a.get("area_radius", 0) > 0) or a.get("no_hitbox"):
            out[name].append("no melee hitbox")
        if a["startup"] > MAX_STARTUP[name]:
            out[name].append("really slow (SF %d, cap %d)" % (a["startup"], MAX_STARTUP[name]))
    for i in (1, 2):
        prev, cur, name = attacks[i - 1], attacks[i], BUTTONS[i][1]
        if cur["startup"] < prev["startup"] and cur["recovery"] < prev["recovery"] or (
                cur["startup"] <= prev["startup"] and cur["recovery"] <= prev["recovery"]):
            out[name].append("no more committal than the %s (SF and RF don't go up)" % BUTTONS[i - 1][1].lower())
        if prev.get("hitstun", 0) < cur["startup"] + GATLING_MARGIN:
            out[name].append("the %s's hitstun (%d) doesn't cover its SF (%d) + %d: no gatling" % (
                BUTTONS[i - 1][1].lower(), prev.get("hitstun", 0), cur["startup"], GATLING_MARGIN))
    return out


def report():
    """Every move set's scores, raw values and flags."""
    out = []
    for e in collect():
        w = e["data"]
        f = flags(w)
        attacks = {}
        for k, name in BUTTONS:
            s, raw = score(w[k])
            attacks[name] = {"scores": s, "raw": {ax: round(v, 1) for ax, v in raw.items()}, "flags": f[name]}
        out.append({"weapons": e["weapons"], "attacks": attacks})
    return out


def write_charts(rep):
    lines = [
        "# Weapon Charts",
        "",
        "Every weapon attack's **star chart** values (see the [weapon attack design](../design/weapon-attack-design.md)), "
        "so a new weapon can be compared with the built ones. Weapons that share a move set share a row.",
        "",
        "Axes: **Reach**, **Area**, **Hit** Hitstun, **SF** Startup, **AF** Active, **RF** Recovery, **Dmg** Damage, "
        "**Disp** Displacement. **Budget** is the sum.",
        "",
        "Scale: each axis is 0 to %d (**Proposed**, so the design document's budgets fit). Budget targets on this scale: "
        "light **%d**, medium **%d**, heavy **%d**, within %d%%." % (
            MAX_POINTS, BUDGET["Light"], BUDGET["Medium"], BUDGET["Heavy"], TOLERANCE_PERCENT),
        "",
        "**Generated**: `python3 tools/weapon_chart.py` scores every weapon from its data and rewrites this page. "
        "Run it after adding or changing a weapon. The scales are at the top of the script (**Proposed**):",
        "",
    ]
    for ax in AXES:
        if ax == "area":
            lines.append("- **Area**: the hitbox's size in px² (rectangle, circle around the user, or projectile), "
                         "on a log scale: %d px² scores 0, %d px² scores %d." % (AREA_LOG[0], AREA_LOG[1], MAX_POINTS))
            continue
        lo, hi = SCALES[ax]
        unit = {"reach": "px from the body's front (hitbox plus step-in, or the projectile's flight)",
                "hs": "frames of hitstun", "sf": "frames of startup", "af": "active frames",
                "rf": "frames of recovery", "dmg": "percent of the weapon's base damage, every hit counted",
                "disp": "px of push back or pull in"}[ax]
        lines.append("- **%s**: %s; %s scores 0, %s scores %d." % (AXIS_NAMES[ax], unit, lo, hi, MAX_POINTS))
    lines += ["", "Rules checked (flags): budget within %d%% of the target; one hit per target; a melee hitbox; "
              "SF at most %d / %d / %d (no attack really slow); SF and RF go up from light to medium to heavy; "
              "the hitstun covers the next attack's SF + %d (the gatling)." % (
                  TOLERANCE_PERCENT, MAX_STARTUP["Light"], MAX_STARTUP["Medium"], MAX_STARTUP["Heavy"], GATLING_MARGIN)]
    for _, name in BUTTONS:
        lines += ["", "## " + name + "s", "",
                  "| Weapon | Reach | Area | Hit | SF | AF | RF | Dmg | Disp | Budget | Flags |",
                  "|---|---|---|---|---|---|---|---|---|---|---|"]
        for e in sorted(rep, key=lambda e: e["weapons"][0]):
            a = e["attacks"][name]
            s = a["scores"]
            lines.append("| %s | %s | **%.0f** | %s |" % (
                ", ".join(e["weapons"]), " | ".join("%.0f" % s[ax] for ax in AXES), s["total"],
                "; ".join(a["flags"]) or "—"))
    open(CHARTS, "w").write("\n".join(lines) + "\n")


def main(argv):
    rep = report()
    if "--print" in argv:
        for e in rep:
            print(" / ".join(e["weapons"]))
            for name, a in e["attacks"].items():
                s = a["scores"]
                print("  %-6s %5.1f  " % (name, s["total"]) + "  ".join("%s %4.1f" % (ax, s[ax]) for ax in AXES)
                      + ("   ! " + "; ".join(a["flags"]) if a["flags"] else ""))
        return
    if "--json" in argv:
        json.dump(rep, open(argv[argv.index("--json") + 1], "w"), indent=1)
    write_charts(rep)
    print("Scored %d move sets into %s" % (len(rep), os.path.relpath(CHARTS, ROOT)))


if __name__ == "__main__":
    main(sys.argv[1:])
