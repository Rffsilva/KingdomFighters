#!/usr/bin/env python3
"""Online combat step 3: cast shapes (docs/design/online-combat.md, "Cast times").

Deterministic and idempotent. For every Special .tres under data/specials/ it sets `cast_shape`
(0 INSTANT, 1 CAST, 2 CHANNEL) and the cast time (the action's startup, SF), and flags ONE Special
per archetype `interrupts = true`; every boss action under data/bosses/ gets `interruptible = false`.
  - Melee-school and Neutral Skills stay INSTANT, unchanged. Supers are never touched.
  - Magic and Holy Specials (spells, incantations, heals) and Ranged Specials with a projectile or an area
    become CAST, SF = max(old SF, clamp(cooldown seconds * 6, 30, 150)) * CAST_TIME_PERCENT / 100 (75, 2026-12-03). Skills that move the caster or make
    it invulnerable (teleports, dashes) stay INSTANT: they are mobility, not cast time.
  - A standing multi-hit Skill (3 or more hits in place, from `rehit_interval`) of those schools becomes CHANNEL
    with its SF as it is.
  - The ten Interrupt Skills (one per archetype) stay INSTANT.
The old SF of every Skill is kept in tools/cast_shapes_base.json (written on the first run), so a re-run
gives the same files. Also writes the table to --table (default /mnt/project-files/specs/cast-shapes-table.md).
Run: python3 tools/gen_cast_shapes.py
"""
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_cooldowns import cooldown_ticks_for_mana  # noqa: E402  (a Special's cast time still follows its old cooldown line)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TICKS = 60
SF_PER_SECOND = 6
SF_MIN, SF_MAX = 30, 150
CAST_TIME_PERCENT = 75  # Ricardo 2026-12-03: the cast times were a tad too long; every CAST's time x0.75 (the one lever)
CHANNEL_HITS = 3
SCHOOLS = {0: "Neutral", 1: "Melee", 2: "Magic", 3: "Holy", 4: "Ranged"}
SHAPES = ["INSTANT", "CAST", "CHANNEL"]
BASE_PATH = os.path.join(ROOT, "tools", "cast_shapes_base.json")
TABLE_PATH = "/mnt/project-files/specs/cast-shapes-table.md"
# Interrupt candidates by the Skill's purpose, best first (data/skill_purposes.json).
INTERRUPT_PURPOSES = ["control", "displacement", "poke", "reversal", "starter"]
OWN = re.compile(r"^(cast_shape|interrupts|interruptible) = .*\n", re.M)


def get(text, key, default=0):
    m = re.search(r"^%s = (-?\d+)\n" % key, text, re.M)
    return int(m.group(1)) if m else default


def has(text, key):
    return re.search(r"^%s = " % key, text, re.M) is not None


def is_action(text):
    return 'script_class="ActionData"' in text


def set_lines(text, startup, extra):
    """Removes the generator's own lines, sets startup, adds `extra` lines after `recovery`."""
    text = OWN.sub("", text)
    text = re.sub(r"^startup = -?\d+\n", "startup = %d\n" % startup, text, count=1, flags=re.M)
    block = "".join("%s = %s\n" % kv for kv in extra)
    if block:
        text = re.sub(r"^(recovery = -?\d+\n)", lambda m: m.group(1) + block, text, count=1, flags=re.M)
    return text


def read(path):
    with open(path) as f:
        return f.read()


def write(path, text):
    old = read(path)
    if old != text:
        with open(path, "w") as f:
            f.write(text)
        return 1
    return 0


def specials():
    out = []
    base = os.path.join(ROOT, "data", "specials")
    for d, _, files in os.walk(base):
        for n in sorted(files):
            if n.endswith(".tres"):
                p = os.path.join(d, n)
                t = read(p)
                if is_action(t) and re.search(r"^is_special = true$", t, re.M):
                    out.append(p)
    return sorted(out)


def schooled(t):
    return get(t, "required_class") in (2, 3, 4)


def spell_like(t):
    c = get(t, "required_class")
    if c in (2, 3):
        pass
    elif c == 4:
        if not (has(t, "projectile") or get(t, "area_radius") > 0):
            return False
    else:
        return False
    return get(t, "move_distance") == 0 and get(t, "invulnerable_frames") == 0


def hits_in_place(t):
    ri = get(t, "rehit_interval")
    if ri <= 0 or get(t, "move_distance") != 0:
        return 0
    return 1 + max(0, get(t, "active") - 1) // ri


def interrupt_picks(base):
    """One per archetype: the fastest short-cooldown control or strike Skill of its pool."""
    pools = json.load(open(os.path.join(ROOT, "data", "skill_pools.json")))
    purposes = json.load(open(os.path.join(ROOT, "data", "skill_purposes.json")))["skills"]
    picks = {}
    taken = set()
    for arch in sorted(pools):
        best = None
        for res in pools[arch]["special"]:
            path = os.path.join(ROOT, res.replace("res://", ""))
            if not os.path.exists(path) or res in taken:
                continue
            t = read(path)
            purpose = purposes.get(res, "")
            cd = cooldown_ticks_for_mana(get(t, "mana_cost"))
            if purpose not in INTERRUPT_PURPOSES or cd <= 0 or has(t, "no_hitbox") and "no_hitbox = true" in t:
                continue
            if get(t, "damage") + get(t, "damage_percent", 0) <= 0 and not has(t, "hit_status"):
                continue
            sf = base.get(res, get(t, "startup"))
            key = (INTERRUPT_PURPOSES.index(purpose), cd, sf, res)
            if best is None or key < best[0]:
                best = (key, res)
        picks[arch] = best[1]
        taken.add(best[1])
    return picks


def main():
    table = TABLE_PATH
    if "--table" in sys.argv:
        table = sys.argv[sys.argv.index("--table") + 1]
    files = specials()
    if os.path.exists(BASE_PATH):
        base = json.load(open(BASE_PATH))
    else:
        base = {}
    for p in files:
        res = "res://" + os.path.relpath(p, ROOT)
        base.setdefault(res, get(read(p), "startup"))
    with open(BASE_PATH, "w") as f:
        json.dump(base, f, indent=1, sort_keys=True)
        f.write("\n")
    picks = interrupt_picks(base)
    interrupt = {v: k for k, v in picks.items()}
    rows = []
    changed = 0
    for p in files:
        res = "res://" + os.path.relpath(p, ROOT)
        t = read(p)
        old = base[res]
        cd = cooldown_ticks_for_mana(get(t, "mana_cost"))
        shape = 0
        sf = old
        hits = hits_in_place(t)
        if res in interrupt:
            shape = 0
        elif schooled(t) and hits >= CHANNEL_HITS and spell_like(t):
            shape = 2
        elif spell_like(t):
            shape = 1
            sf = max(old, min(SF_MAX, max(SF_MIN, cd * SF_PER_SECOND // TICKS)))
            sf = (sf * CAST_TIME_PERCENT + 50) // 100
        extra = []
        if shape:
            extra.append(("cast_shape", shape))
        if res in interrupt:
            extra.append(("interrupts", "true"))
        changed += write(p, set_lines(t, sf, extra))
        rows.append((os.path.basename(p)[:-5], SCHOOLS[get(t, "required_class")], old, sf, SHAPES[shape],
                     "yes: " + interrupt[res] if res in interrupt else ""))
    # Boss actions are never interruptible.
    boss = 0
    for d, _, names in os.walk(os.path.join(ROOT, "data", "bosses")):
        for n in sorted(names):
            if n.endswith(".tres"):
                p = os.path.join(d, n)
                t = read(p)
                if is_action(t):
                    new = OWN.sub("", t)
                    new = re.sub(r"^(recovery = -?\d+\n)", lambda m: m.group(1) + "interruptible = false\n", new, count=1, flags=re.M)
                    boss += write(p, new)
    counts = {s: sum(1 for r in rows if r[4] == s) for s in SHAPES}
    lines = ["# Cast shapes table (online combat, step 3)", "",
             "Written by `tools/gen_cast_shapes.py`. CAST: SF is the cast time, walk at half speed, dodge cancels free. "
             "CHANNEL: stand still, dodge ends it. INSTANT: unchanged.", "",
             "Specials: %d, INSTANT %d, CAST %d, CHANNEL %d. Boss actions marked not interruptible: see data/bosses." % (
                 len(rows), counts["INSTANT"], counts["CAST"], counts["CHANNEL"]), "",
             "## The ten Interrupt Skills (one per archetype)", ""]
    for arch in sorted(picks):
        lines.append("- %s: %s" % (arch, os.path.basename(picks[arch])[:-5]))
    lines += ["", "## Table", "", "| Skill | School | Old SF | New SF | Shape | Interrupt |", "|---|---|---|---|---|---|"]
    for r in rows:
        if r[4] != "INSTANT" or r[5]:
            lines.append("| %s | %s | %d | %d | %s | %s |" % r)
    try:
        with open(table, "w") as f:
            f.write("\n".join(lines) + "\n")
    except OSError as e:
        print("table not written:", e)
    print("changed %d files (+%d boss), CAST %d CHANNEL %d INSTANT %d" % (changed, boss, counts["CAST"], counts["CHANNEL"], counts["INSTANT"]))
    for a in sorted(picks):
        print(a, os.path.basename(picks[a]))


if __name__ == "__main__":
    main()
