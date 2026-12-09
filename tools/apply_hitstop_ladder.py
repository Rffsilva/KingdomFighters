#!/usr/bin/env python3
"""Sets `hitstop` on the hand-kept ActionData files by the hit freeze ladder
(tools/hitstop_ladder.json, impact pass 2026-11-11, Proposed).

Skills (data/specials, data/supers incl. forms and trophies): the rung comes
from the Skill's root (a Special 3, a Super of 1 bar 4, of 2 or 3 bars 5); every
action the root reaches (follow-up stages, tiles, trail and tile actions)
shares it; a stage with a next_action keeps a short freeze. A form's `_unique`
file is the form's Unique (rung 2).
Weapons (data/weapons): light and medium 1, heavy, `*_ender*` and `*_unique*` 2.
Never touched: data/bosses, data/uniques, counters, strikes, parries, blocks.

Idempotent. Run from the repo root:
    python3 tools/apply_hitstop_ladder.py [--check] [--list]
--check changes nothing and exits 1 when a file would change; --list prints the
multi-hit melee actions that keep their value.
"""
import re
import sys
from collections import Counter, deque
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import hitstop_ladder as ladder

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"


def read(path):
    text = path.read_text()
    fields = dict(re.findall(r"^(\w+) = (.*)$", text, re.M))
    cls = re.search(r'script_class="(\w+)"', text)
    refs = re.findall(r'path="res://([^"]+\.tres)"', text)
    return text, fields, cls.group(1) if cls else "", refs


def set_hitstop(path, text, value):
    new = re.sub(r"^hitstop = \d+$", "hitstop = %d" % value, text, count=1, flags=re.M)
    if new != text:
        path.write_text(new)
        return True
    return False


def skills():
    """Rung for every ActionData with hitstop under data/specials and data/supers."""
    files = {}
    for sub in ("specials", "supers"):
        for p in sorted((DATA / sub).rglob("*.tres")):
            files[p.relative_to(ROOT).as_posix()] = (p,) + read(p)
    rung = {}
    queue = deque()
    for rel, (p, text, f, cls, refs) in files.items():
        if cls == "ActionData" and (f.get("is_special") == "true" or int(f.get("super_cost", "0")) > 0) \
                and not rel.endswith("_unique.tres"):
            r = ladder.rung_of_cost(f.get("is_special") == "true", int(f.get("super_cost", "0")))
            rung[rel] = r
            queue.append(rel)
    while queue:
        rel = queue.popleft()
        for ref in files[rel][4]:
            if ref in files and ref not in rung and not ref.endswith("_unique.tres"):
                rung[ref] = rung[rel]
                queue.append(ref)
    for rel in files:
        if "/forms/" in rel and rel.endswith("_unique.tres"):
            rung[rel] = ladder.ENDER_UNIQUE
    return files, rung


def weapon_rung(name):
    base = name[:-5]
    if base in ("light", "medium"):
        return 1
    if base == "heavy" or "_ender" in base or "_unique" in base:
        return 2
    return None


def main():
    check = "--check" in sys.argv
    changed = Counter()
    kept = []
    orphans = []
    files, rung = skills()
    for rel, (p, text, f, cls, refs) in files.items():
        if cls != "ActionData" or "hitstop" not in f:
            continue
        if rel not in rung:
            orphans.append(rel)
            continue
        has_next = "next_action" in f
        # A held signature Unique (2026-12-09) hits again and again like a barrage: it keeps its small hitstop too.
        rehit_melee = (int(f.get("rehit_interval", "0")) > 0 or int(f.get("sig_hold_stamina", "0")) > 0) and "projectile" not in f
        cur = int(f["hitstop"])
        new = ladder.freeze(cur, rung[rel], has_next, rehit_melee)
        if rehit_melee and not has_next and cur > 0:
            kept.append("%s (%d)" % (rel, cur))
        if new != cur:
            changed[rel.split("/")[1]] += 1
            if not check:
                set_hitstop(p, text, new)
    for p in sorted((DATA / "weapons").rglob("*.tres")):
        r = weapon_rung(p.name)
        if r is None:
            continue
        text, f, cls, _ = read(p)
        if cls != "ActionData" or "hitstop" not in f:
            continue
        cur = int(f["hitstop"])
        # A held signature Unique (2026-12-09) hits again and again like a barrage: it keeps its small hitstop.
        new = ladder.freeze(cur, r, False, int(f.get("sig_hold_stamina", "0")) > 0)
        if new != cur:
            changed["weapons"] += 1
            if not check:
                set_hitstop(p, text, new)
    print("changed:", dict(changed), "total", sum(changed.values()))
    print("multi-hit melee actions keeping their value:", len(kept))
    if "--list" in sys.argv:
        print("\n".join(kept))
    if orphans:
        print("no root reaches (left alone):", len(orphans))
        print("\n".join(orphans))
    if check and changed:
        sys.exit(1)


if __name__ == "__main__":
    main()
