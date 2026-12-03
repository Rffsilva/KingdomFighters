#!/usr/bin/env python3
"""Scores every Skill on the Skill star chart (docs/design/skill-design-guide.md).

Reads the Skills' .tres data (no Godot needed), scores each axis from 0 to 10 and
rewrites the tables in docs/content/skill-charts.md and the game's copy of the
scores, data/skill_charts.json (drawn as each Skill's star chart).

    python3 tools/skill_chart.py                 # rewrite skill-charts.md
    python3 tools/skill_chart.py data/specials/fireball.tres   # print one Skill's scores
    python3 tools/skill_chart.py --json out.json # also dump every score and raw value

The scores come from the data and the breakpoints below; the user can override a
judgment call by editing SCORE_OVERRIDES.
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CHARTS = os.path.join(ROOT, "docs/content/skill-charts.md")
# The scores the game draws as each Skill's star chart (Characters screen).
GAME_CHARTS = os.path.join(ROOT, "data/skill_charts.json")

# CC left the chart and joined Utility, Duration took its axis (docs/design/class-identity.md, 2026-10-31).
AXES = ["dmg", "cast", "rng", "area", "hs", "dur", "disp", "util"]
AXIS_NAMES = {"dmg": "Damage", "cast": "Cast time", "rng": "Range", "area": "Area", "hs": "Hitstun",
              "dur": "Duration", "disp": "Displacement", "util": "Utility"}

# An attack Skill (Melee or Ranged) deals a percent of the held weapon's damage:
# it is scored against this reference base damage, so the score doesn't depend on the weapon.
REFERENCE_WEAPON_DAMAGE = 15

# Score n (1 to 10) when the raw value reaches BREAKPOINTS[axis][n - 1]; below the first one it scores 0.
BREAKPOINTS = {
    "dmg": [1, 8, 12, 16, 20, 26, 34, 44, 56, 70],        # damage of every hit, follow-ups and damage over time
    "rng": [40, 80, 120, 160, 200, 260, 340, 420, 500, 600],  # px: projectile range, or movement + reach
    "area": [16, 24, 32, 44, 56, 80, 120, 170, 230, 280],  # px: hitbox width (2 x half_width, area_radius, projectile radius)
    "hs": [1, 16, 20, 24, 28, 32, 36, 42, 50, 60],         # frames of hitstun
    "dur": [0.5, 1, 1.5, 2, 3, 4, 5, 6, 8, 10],            # seconds the Skill's own zone or hitbox stays (see duration_seconds)
    "disp": [1, 10, 20, 30, 40, 55, 70, 90, 110, 130],     # px of push back or pull in
    "util": [1, 3, 5, 8, 12, 17, 24, 32, 42, 55],          # CC x CC_WEIGHT + utility_value (CC, buffs, heal, i-frames)
}
# The old CC scale, kept to read the CC part of Utility (the control purpose, the card's CC / Buff / Heal parts).
CC_BREAKPOINTS = [1, 3, 5, 6, 8, 10, 12, 15, 20, 25]
CC_WEIGHT = 1.5
# A zone or channel must outlast this many frames before its length counts as Duration.
DURATION_GRACE_FRAMES = 15
# Cast time is the other way round: score n when SF + RF (the last follow-up's RF) is at most CAST_FRAMES[n - 1].
CAST_FRAMES = [54, 48, 44, 40, 36, 32, 28, 24, 20, 16]
# A CAST Special is scored on its real cast bar (its startup alone: the bar is the wait, the recovery follows a bar the player
# chose to stand through); every other Skill on SF + RF. The two cast nodes (docs/design/skill-design-guide.md, "Cast time as a
# lever"; numbers read from data/skill_trees.json): Patient cast makes the bar CAST_LONGER_PERCENT longer, Snap cast makes the
# Skill an INSTANT that starts in cast_snap_startup frames (SF + RF again).
CAST_SHAPE_CAST = 1
# Specials also spend budget on Poise (the user, 2026-10-16): light, medium, heavy.
POISE_POINTS = [0, 3, 6]

# Judgment calls the formulas get wrong: {"skill_id": {"axis": score}}.
SCORE_OVERRIDES = {}

CATEGORIES = [("learned_specials", "Specials"), ("learned_supers", "Supers"), ("learned_ultimates", "Ultimates")]
CATALOG_KEYS = {"specials": "learned_specials", "supers": "learned_supers", "ultimates": "learned_ultimates"}
TYPES = {0: "Neutral", 1: "Melee", 2: "Magic", 3: "Holy", 4: "Ranged"}

_cache = {}


def parse(path):
    """Reads a .tres file into a dict, resolving its sub- and external resources."""
    if path in _cache:
        return _cache[path]
    text = open(os.path.join(ROOT, path.replace("res://", ""))).read()
    ext = {m.group(2): m.group(1) for m in re.finditer(r'\[ext_resource[^\]]*path="([^"]+)"[^\]]*id="([^"]+)"', text)}
    subs, main, cur = {}, {}, None
    for line in text.splitlines():
        m = re.match(r'\[sub_resource[^\]]*id="([^"]+)"', line)
        if m:
            cur = subs.setdefault(m.group(1), {})
        elif line.startswith("[resource]"):
            cur = main
        elif line.startswith("["):
            cur = None
        else:
            m = re.match(r"(\w+) = (.*)", line)
            if m and cur is not None:
                cur[m.group(1)] = m.group(2)

    def value(v):
        m = re.fullmatch(r'ExtResource\("([^"]+)"\)', v)
        if m:
            p = ext[m.group(1)]
            return parse(p) if p.endswith(".tres") else None
        m = re.fullmatch(r'SubResource\("([^"]+)"\)', v)
        if m:
            return build(subs[m.group(1)])
        if v in ("true", "false"):
            return v == "true"
        if re.fullmatch(r"-?\d+", v):
            return int(v)
        if v.startswith("Array"):
            items = [value(x) for x in re.findall(r'(?:Ext|Sub)Resource\("[^"]+"\)', v.split("](", 1)[-1])]
            return [x for x in items if isinstance(x, dict)]
        return v.strip('"').replace('&"', "")

    def build(d):
        return {k: value(v) for k, v in d.items() if k != "script"}

    result = build(main)
    result["_path"] = path
    _cache[path] = result
    return result


def stages(action):
    out = [action]
    while isinstance(action.get("next_action"), dict):
        action = action["next_action"]
        out.append(action)
    return out


def buff_value(b):
    """How much a buff is worth: its effects, times how long it lasts (capped at 20 s), plus refills."""
    if not b:
        return 0
    seconds = b.get("duration", 1200) / 60
    effect = (b.get("poise_bonus", 0) * 2
              + abs(100 - b.get("move_speed_percent", 100)) / 10
              + abs(100 - b.get("action_speed_percent", 100)) / 10
              + b.get("hit_bonus_damage", 0) / 2)
    return effect * min(seconds, 20) / 5 + 3 * (b.get("refill_dodge_percent", 0)) / 100


def cc_value(status):
    """A status effect's strength (Root 5, Slow 1 per 10%, damage over time 2) times its seconds (capped at 10)."""
    strength = ((5 if status.get("rooted") else 0)
                + (100 - status.get("move_speed_percent", 100)) / 10
                + (100 - status.get("action_speed_percent", 100)) / 10
                + (2 if status.get("dot_damage") else 0))
    return strength * min(status.get("duration", 0) / 60, 10)


def duration_seconds(stage, hits_per_stage):
    """Seconds the stage's own hitbox, planted projectile or channel stays and keeps acting after the cast."""
    p = stage.get("projectile")
    if stage.get("no_hitbox") and not p:
        return 0
    if p:
        # Planted zones, orbs circling the user and familiars stay for their lifetime.
        frames = p["lifetime"] if p["speed"] == 0 or p.get("motion", 0) else 0
    else:
        frames = stage["active"] if stage.get("rehit_interval", 0) else 0
    return max(0, frames - DURATION_GRACE_FRAMES) / 60


def utility_value(stage):
    """Invulnerable frames (1 per 5), healing (1 per 2), buffs (2 x buff_value), passing through enemies (2),
    Hyperarmor (1 per 5% through the action's frames, capped) and Mark (1 per 2% x seconds / 5)."""
    frames = stage.get("startup", 0) + stage.get("active", 0) + stage.get("recovery", 0)
    hyper = stage.get("hyperarmor_percent", 0) / 5 * min(frames, 60) / 30
    mark = stage.get("mark_percent", 0) / 2 * min(stage.get("mark_frames", 0) / 60, 10) / 5
    return (stage.get("invulnerable_frames", 0) / 5 + stage.get("heal", 0) / 2 + hyper + mark
            + 2 * buff_value(stage.get("self_buff")) + 2 * buff_value(stage.get("contact_buff"))
            + 2 * stage.get("pass_through", False))


def raw_values(action):
    raw = dict.fromkeys(AXES + ["cc"], 0)
    for s in stages(action):
        p = s.get("projectile")
        if s.get("no_hitbox"):
            hits = 0
        elif p:
            hits = p.get("max_hits", 1) or 1
        elif s.get("rehit_interval", 0):
            hits = max(1, s["active"] // s["rehit_interval"])
        else:
            hits = 1
        if s.get("required_class", 0) in (1, 4):
            per_hit = s.get("damage_percent", 100) * REFERENCE_WEAPON_DAMAGE / 100
        else:
            per_hit = s.get("damage", 0)
        raw["dmg"] += per_hit * hits
        if p:
            raw["rng"] = max(raw["rng"], p["speed"] * p["lifetime"] / 60 + p.get("spawn_distance", 0))
        raw["rng"] = max(raw["rng"], s.get("move_distance", 0) + s.get("reach", 0))
        raw["area"] = max(raw["area"], 2 * s.get("half_width", 0), 2 * s.get("area_radius", 0), 2 * (p["radius"] if p else 0))
        raw["dur"] += duration_seconds(s, hits)
        tile = s.get("trail_action")
        if isinstance(tile, dict) and tile.get("projectile") and s.get("trail_interval"):
            # A carpet: a tile every trail_interval active frames, each staying its lifetime.
            tiles = max(1, -(-s["active"] // s["trail_interval"]))
            tp = tile["projectile"]
            per_tile = tile.get("damage_percent", 100) * REFERENCE_WEAPON_DAMAGE / 100 if tile.get("required_class", 0) in (1, 4) else tile.get("damage", 0)
            raw["dmg"] += per_tile * tiles * max(1, tp.get("max_hits", 1) or 1)
            raw["dur"] += max(0, s["active"] + tp["lifetime"] - DURATION_GRACE_FRAMES) / 60
            raw["area"] = max(raw["area"], 2 * tp["radius"])
            status = tile.get("hit_status")
            if status:
                raw["cc"] = max(raw["cc"], cc_value(status))
        status = s.get("hit_status")
        if status:
            raw["cc"] = max(raw["cc"], cc_value(status))
            if status.get("dot_damage"):
                raw["dmg"] += status["dot_damage"] * status.get("duration", 0) // max(1, status.get("dot_interval", 30))
        if hits:
            raw["hs"] = max(raw["hs"], s.get("hitstun", 0))
            raw["disp"] = max(raw["disp"], abs(s.get("push_distance", 0)))
        raw["util"] += utility_value(s)
    raw["cast"] = cast_frames(action)
    raw["other_util"] = raw["util"]
    raw["util"] = raw["other_util"] + CC_WEIGHT * raw["cc"]
    return raw


def cast_frames(action):
    """The raw Cast time axis: a CAST's bar (startup), else startup + the last follow-up's recovery."""
    if action.get("cast_shape", 0) == CAST_SHAPE_CAST:
        return action["startup"]
    return action["startup"] + stages(action)[-1]["recovery"]


def cast_score(frames):
    return sum(1 for b in CAST_FRAMES if frames <= b)


def cast_node_scores(action):
    """For a CAST Special: {base, patient, snap} as (frames, score), or {} for any other Skill. Reads the nodes' numbers from the tree data."""
    if action.get("cast_shape", 0) != CAST_SHAPE_CAST or not action.get("is_special"):
        return {}
    trees = _trees()
    tree = trees["trees"].get(action["_path"])
    if not tree:
        return {}
    nodes = {n["id"]: n for n in tree["nodes"]}
    if "patient" not in nodes or "snap" not in nodes:
        return {}
    base = cast_frames(action)
    longer = (action["startup"] * (100 + nodes["patient"]["fx"]["cast_time"]) + 50) // 100
    snap = min(action["startup"], trees["cast_snap_startup"]) + stages(action)[-1]["recovery"]
    return {"base": (base, cast_score(base)), "patient": (longer, cast_score(longer)), "snap": (snap, cast_score(snap))}


_tree_data = {}


def _patient_percent():
    for t in _trees()["trees"].values():
        for n in t["nodes"]:
            if n["id"] == "patient":
                return n["fx"]["cast_time"]
    return 0


def _trees():
    if not _tree_data:
        _tree_data.update(json.load(open(os.path.join(ROOT, "data/skill_trees.json"))))
    return _tree_data


def score(action, special):
    raw = raw_values(action)
    s = {}
    for ax in AXES:
        if ax == "cast":
            s[ax] = cast_score(raw[ax])
        else:
            s[ax] = sum(1 for b in BREAKPOINTS[ax] if raw[ax] >= b)
    # The CC part of Utility on the old scale, for the control purpose and the card; not an axis, not budget.
    raw["cc_score"] = sum(1 for b in CC_BREAKPOINTS if raw["cc"] >= b)
    if special:
        s["poise"] = POISE_POINTS[min(action.get("poise", 0), 2)]
    s.update(SCORE_OVERRIDES.get(action["id"], {}))
    return s, raw


def collect():
    """Every Skill a preset learns or the Training Room offers, with the archetypes that use it."""
    skills = {}
    presets = sorted(os.listdir(os.path.join(ROOT, "data/presets")))
    for f in presets:
        preset = parse("res://data/presets/" + f)
        for key, _ in CATEGORIES:
            for a in preset.get(key) or []:
                e = skills.setdefault(a["id"], {"action": a, "cat": key, "archetypes": []})
                e["archetypes"].append(preset.get("display_name", f[:-5]))
    catalog = parse("res://data/training_catalog.tres")
    for key, cat in CATALOG_KEYS.items():
        for a in catalog.get(key) or []:
            skills.setdefault(a["id"], {"action": a, "cat": cat, "archetypes": []})
    # The archetypes' Skill pools (tools/gen_skill_pools.py): a pool Skill belongs to its archetype.
    pools = json.load(open(os.path.join(ROOT, "data/skill_pools.json")))
    for archetype, kinds in pools.items():
        for paths in kinds.values():
            for p in paths:
                a = parse(p)
                e = skills.get(a["id"])
                if e and archetype.capitalize() not in e["archetypes"]:
                    e["archetypes"].append(archetype.capitalize())
    for e in skills.values():
        e["scores"], e["raw"] = score(e["action"], e["cat"] == "learned_specials")
        e["budget"] = sum(e["scores"].values())
    return skills


def skill_cost(action, cat):
    """What a Skill costs to use: its Mana (Mana costs stand in for the cooldown line, bundle A); a Super its bars; a control
    Special (a status that roots or slows or an interrupt) also its cooldown in seconds, since that is its price."""
    if cat != "learned_specials":
        return {"bars": action.get("super_cost", 1)}
    cost = {"mana": action.get("mana_cost", 0)}
    status = action.get("hit_status")
    if action.get("interrupts") or (isinstance(status, dict) and (status.get("rooted") or status.get("move_speed_percent", 100) < 100)):
        cost["cooldown_s"] = action.get("cooldown_ticks", 0) / 60
    return cost


def table(skills, key):
    special = key == "learned_specials"
    head = "| Skill | Archetypes | Type | Dmg | Cast | Rng | Area | Hit | Dur | Disp | Util |" + (" Poise |" if special else "") + " Budget |"
    rows = [head, "|" + "---|" * (head.count("|") - 1)]
    for e in sorted((e for e in skills.values() if e["cat"] == key), key=lambda e: e["action"]["display_name"]):
        a, s = e["action"], e["scores"]
        archs = ", ".join(e["archetypes"]) or "prototype"
        cells = [a["display_name"], archs, TYPES.get(a.get("required_class", 0), "?")] + [str(s[ax]) for ax in AXES]
        if special:
            cells.append(str(s["poise"]))
        cells.append("**%d**" % e["budget"])
        rows.append("| " + " | ".join(cells) + " |")
    return "\n".join(rows)


def averages(skills):
    """Each archetype's average score per axis, by category: the shape of its star."""
    archetypes = []
    for e in skills.values():
        for name in e["archetypes"]:
            if name not in archetypes:
                archetypes.append(name)
    out = []
    for key, title in CATEGORIES:
        out.append("**%s**\n" % title)
        out.append("| Archetype | " + " | ".join(AXIS_NAMES[ax] for ax in AXES) + " |")
        out.append("|" + "---|" * (len(AXES) + 1))
        for name in archetypes:
            xs = [e for e in skills.values() if e["cat"] == key and name in e["archetypes"]]
            if xs:
                out.append("| %s | " % name + " | ".join("%.1f" % (sum(e["scores"][ax] for e in xs) / len(xs)) for ax in AXES) + " |")
        out.append("")
    return "\n".join(out)


def cast_nodes_section(skills):
    """The cast nodes' effect on the Cast time axis, for every CAST Special of the pools."""
    head = ("## Cast nodes\n\nThe two Skill tree nodes of every CAST Special (Patient cast: the bar +%d%%; Snap cast: no bar, SF + RF) and "
            "what they do to the Cast time score (raw frames, then the score). Written by `tools/skill_chart.py`.\n\n"
            "| Skill | Cast bar | Score | Patient cast | Score | Snap cast | Score |\n|---|---|---|---|---|---|---|\n") % _patient_percent()
    rows = []
    pools = json.load(open(os.path.join(ROOT, "data/skill_pools.json")))
    for kinds in pools.values():
        for p in kinds["special"]:
            a = parse(p)
            n = cast_node_scores(a)
            if n:
                rows.append((a["display_name"], n))
    rows.sort(key=lambda r: r[0])
    body = "".join("| %s | %d | %d | %d | %d | %d | %d |\n" % ((name,) + n["base"] + n["patient"] + n["snap"]) for name, n in rows)
    return head + body


def write_charts(skills):
    text = open(CHARTS).read()
    for key, title in CATEGORIES:
        text = re.sub(r"(## %s\n\n)(\|.*?\n)(?=\n## |\Z)" % title, lambda m: m.group(1) + table(skills, key) + "\n", text, flags=re.S)
    head = "## Archetype averages\n\nEach archetype's average score on each axis, per category: the shape of its star. A balanced archetype has no axis near 0 and none far above the rest.\n\n"
    if "## Archetype averages" in text:
        text = re.sub(r"## Archetype averages\n.*?(?=\n## |\Z)", lambda m: head + averages(skills), text, flags=re.S)
    else:
        text = text.rstrip("\n") + "\n\n" + head + averages(skills)
    section = cast_nodes_section(skills)
    if "## Cast nodes" in text:
        text = re.sub(r"## Cast nodes\n.*?(?=\n## |\Z)", lambda m: section, text, flags=re.S)
    else:
        text = text.rstrip("\n") + "\n\n" + section
    open(CHARTS, "w").write(text)


def write_game_charts(skills):
    """Every Skill's scores by its res:// path, for the game's star charts."""
    out = {e["action"]["_path"]: e["scores"] for e in sorted(skills.values(), key=lambda e: e["action"]["_path"])}
    with open(GAME_CHARTS, "w") as f:
        json.dump(out, f, indent=1, sort_keys=True)
        f.write("\n")


def main(argv):
    if argv and argv[0].endswith(".tres"):
        action = parse("res://" + os.path.relpath(os.path.abspath(argv[0]), ROOT))
        special = bool(action.get("is_special"))
        s, raw = score(action, special)
        for ax in AXES + (["poise"] if special else []):
            print("%-13s %2d   (raw %s)" % (AXIS_NAMES.get(ax, "Poise"), s[ax], round(raw.get(ax, action.get("poise", 0)), 1)))
        print("Budget        %d" % sum(s.values()))
        return
    skills = collect()
    write_charts(skills)
    write_game_charts(skills)
    if "--json" in argv:
        out = {k: {"name": e["action"]["display_name"], "category": e["cat"], "archetypes": e["archetypes"],
                   "scores": e["scores"], "raw": e["raw"], "budget": e["budget"],
                   "cost": skill_cost(e["action"], e["cat"])} for k, e in skills.items()}
        json.dump(out, open(argv[argv.index("--json") + 1], "w"), indent=1)
    print("Scored %d Skills into %s" % (len(skills), os.path.relpath(CHARTS, ROOT)))


if __name__ == "__main__":
    main(sys.argv[1:])
