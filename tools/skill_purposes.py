#!/usr/bin/env python3
"""Gives every Skill a purpose (docs/design/skill-purposes.md).

Reads the same data and scores as tools/skill_chart.py, picks each Skill's one primary
purpose by the rules in purpose(), and writes the list to docs/content/skill-purposes.md and
data/skill_purposes.json (res:// path -> purpose id).

    python3 tools/skill_purposes.py            # rewrite both files
    python3 tools/skill_purposes.py --check    # also fail when a Skill fits no purpose

A judgment call the rules get wrong goes in PURPOSE_OVERRIDES.
"""
import json
import os
import sys

import skill_chart as sc

ROOT = sc.ROOT
DOC = os.path.join(ROOT, "docs/content/skill-purposes.md")
GAME = os.path.join(ROOT, "data/skill_purposes.json")

# id: (name, what it is for, who may have it); the game reads these names and texts from data/skill_purposes.json
PURPOSES = {
    "reversal": ("Reversal", "Invulnerable from the first frame, then hits: escapes pressure and punishes. Specials only.", "special"),
    "mobility": ("Mobility", "Its goal is to move the user (dash, blink, hop back and shoot); it may deal damage.", "any"),
    "starter": ("Combo starter", "Moves you in and leaves the target in high hitstun, so a follow-up connects.", "any"),
    "extender": ("Combo extender", "Pulls the target closer in high hitstun, so the combo keeps going.", "any"),
    "finisher": ("Combo finisher", "High damage that pushes enemies away: it ends the combo.", "any"),
    "control": ("Control", "Strong crowd control (root, slow, bind, damage over time) locks enemies down.", "any"),
    "crowd": ("Crowd clear", "A large area, made for hordes.", "any"),
    "burst": ("Burst", "Very high damage, paid for in cast time or cost.", "any"),
    "displacement": ("Displacement", "Pulls groups in or pushes them away to set up or escape a fight.", "any"),
    "zoning": ("Zoning", "Long range: damage or pressure from afar.", "any"),
    "buff": ("Buff", "Empowers the user or the team; no attack.", "any"),
    "sustain": ("Sustain", "Heals.", "any"),
    "poke": ("Poke", "Quick, light damage with a small effect: chips and pressures without committing.", "any"),
}
ORDER = list(PURPOSES)

# The thresholds are Proposed, like the star chart's breakpoints.
HITSTUN = 5        # Hit score for a combo Skill
PUSH = 5           # Disp score for pushing / pulling
FINISH_DMG = 7     # Dmg score for a finisher
BIG_DMG = 8
BIG_AREA = 6
BIG_CC = 6
LIGHT_CC = 4       # a lighter status still makes a Skill a Control Skill when nothing else fits
BIG_RANGE = 6
MOVE_PX = 90       # a Skill that travels this far (either way) is mobility
REVERSAL_FRAMES = 6

PURPOSE_OVERRIDES = {}


def features(action):
    st = sc.stages(action)
    hits = [s for s in st if not s.get("no_hitbox")]
    return {
        "move": sum(s.get("move_distance", 0) for s in st),
        "push": max([s.get("push_distance", 0) for s in hits] or [0]),
        "pull": min([s.get("push_distance", 0) for s in hits] or [0]),
        "heal": sum(s.get("heal", 0) for s in st),
        "buff": any(s.get("self_buff") or s.get("contact_buff") for s in st),
        "hits": bool(hits),
        "invuln_first": st[0].get("invulnerable_from", 0) == 0 and st[0].get("invulnerable_frames", 0) >= REVERSAL_FRAMES,
    }


def purpose(action, scores, special):
    """The Skill's one primary purpose: the first rule that fits."""
    if action["id"] in PURPOSE_OVERRIDES:
        return PURPOSE_OVERRIDES[action["id"]]
    f = features(action)
    s = scores
    if f["heal"] > 0:
        return "sustain"
    if (not f["hits"] and f["move"] == 0) or (s["dmg"] == 0 and f["buff"] and abs(f["move"]) < MOVE_PX):
        return "buff"
    if special and f["invuln_first"] and f["hits"]:
        return "reversal"
    if abs(f["move"]) >= MOVE_PX and (not f["hits"] or s["hs"] < HITSTUN or f["move"] < 0):
        return "mobility"
    if s["disp"] >= PUSH and f["push"] > 0 and s["dmg"] >= FINISH_DMG:
        return "finisher"
    if s["hs"] >= HITSTUN and f["pull"] < 0:
        return "extender"
    if s["hs"] >= HITSTUN and f["move"] > 0:
        return "starter"
    if s["cc"] >= BIG_CC:
        return "control"
    if s["area"] >= BIG_AREA:
        return "crowd"
    if s["dmg"] >= BIG_DMG:
        return "burst"
    if s["disp"] >= PUSH:
        return "displacement"
    if s["hs"] >= HITSTUN:
        return "starter"
    if s["rng"] >= BIG_RANGE:
        return "zoning"
    if s["cc"] >= LIGHT_CC:
        return "control"
    return "poke"


def assign(skills):
    out = {}
    for sid, e in skills.items():
        out[sid] = purpose(e["action"], dict(e["scores"], cc=e["raw"]["cc_score"]), e["cat"] == "learned_specials")
    return out


def render(skills, purposes):
    lines = ["# Skill Purposes", "",
             "Every Skill has one **primary purpose** (see the [design](../design/skill-purposes.md)). "
             "**Generated** by `python3 tools/skill_purposes.py`; run it after adding or changing a Skill.", ""]
    for key, title in sc.CATEGORIES:
        lines += ["## " + title, "", "| Purpose | Count | Skills |", "|---|---|---|"]
        for pid in ORDER:
            names = sorted(e["action"]["display_name"] for sid, e in skills.items() if e["cat"] == key and purposes[sid] == pid)
            if names:
                lines.append("| **%s** | %d | %s |" % (PURPOSES[pid][0], len(names), ", ".join(names)))
        none = sorted(e["action"]["display_name"] for sid, e in skills.items() if e["cat"] == key and purposes[sid] is None)
        if none:
            lines.append("| *No purpose yet* | %d | %s |" % (len(none), ", ".join(none)))
        lines.append("")
    return "\n".join(lines)


def by_archetype(skills, purposes):
    """Per archetype and Skill type, how many Skills have each purpose (a shared Skill counts for each of its archetypes)."""
    names = sorted({a for e in skills.values() for a in e["archetypes"] if a != "prototype"})
    lines = ["## Per archetype", "",
             "How many Skills of each purpose each archetype's pool holds, per Skill type. A Skill shared by two archetypes counts for both; Skills no archetype's pool holds are left out.", ""]
    for key, title in sc.CATEGORIES:
        shown = [pid for pid in ORDER if any(purposes[s] == pid and e["cat"] == key for s, e in skills.items())]
        lines += ["### " + title, "", "| Archetype | " + " | ".join(PURPOSES[p][0] for p in shown) + " | Total |",
                  "|" + "---|" * (len(shown) + 2)]
        for name in names:
            row = [sum(1 for s, e in skills.items() if e["cat"] == key and name in e["archetypes"] and purposes[s] == pid) for pid in shown]
            lines.append("| %s | %s | **%d** |" % (name, " | ".join(str(n) if n else "." for n in row), sum(row)))
        lines.append("")
    return "\n".join(lines)


def main(argv):
    skills = sc.collect()
    purposes = assign(skills)
    open(DOC, "w").write(render(skills, purposes) + "\n" + by_archetype(skills, purposes))
    out = {"purposes": {pid: {"name": v[0], "text": v[1], "specials_only": v[2] == "special"} for pid, v in PURPOSES.items()},
           "order": ORDER,
           "skills": {skills[sid]["action"]["_path"]: (p or "") for sid, p in sorted(purposes.items())}}
    with open(GAME, "w") as f:
        json.dump(out, f, indent=1, sort_keys=True)
        f.write("\n")
    missing = [skills[s]["action"]["display_name"] for s, p in purposes.items() if p is None]
    print("%d Skills, %d without a purpose" % (len(purposes), len(missing)))
    for key, _ in sc.CATEGORIES:
        for pid in ORDER:
            n = sum(1 for s, e in skills.items() if e["cat"] == key and purposes[s] == pid)
            if n:
                print("  %-10s %-13s %d" % (key[8:], pid, n))
    if "--check" in argv and missing:
        print("No purpose:", ", ".join(sorted(missing)))
        sys.exit(1)


if __name__ == "__main__":
    main(sys.argv[1:])
