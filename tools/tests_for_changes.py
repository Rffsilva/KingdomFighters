#!/usr/bin/env python3
"""Lists the tests that probably cover a change (for the pre-merge-check skill).

Usage: python3 tools/tests_for_changes.py [base ref, default origin/main]
Takes the files changed against the base, finds each one's class_name and file
name, and lists every tests/test_*.gd that mentions them. Server and net code
always add the server tests. Edited test files are listed too. A heuristic: it
can miss a data-only link, so read docs/dependency-map.md for the rest."""
import re
import subprocess
import sys
from pathlib import Path

base = sys.argv[1] if len(sys.argv) > 1 else "origin/main"
changed = subprocess.run(["git", "diff", "--name-only", f"{base}...HEAD"], capture_output=True, text=True).stdout.split()
changed += subprocess.run(["git", "diff", "--name-only"], capture_output=True, text=True).stdout.split()
tests = {t: t.read_text(encoding="utf-8", errors="ignore") for t in sorted(Path("tests").glob("test_*.gd"))}
picked = set()
needles = set()
for c in changed:
    p = Path(c)
    if p.parts[0] == "tests" and p.name.startswith("test_") and p.suffix == ".gd":
        picked.add(p)
        continue
    if p.suffix == ".gd" and p.exists():
        m = re.search(r"^class_name (\w+)", p.read_text(encoding="utf-8"), re.M)
        if m:
            needles.add(m.group(1))
        needles.add(p.stem)
    elif p.suffix in (".tres", ".json", ".py"):
        needles.add(p.stem)
        needles.add(p.parent.name) if p.parent.name not in ("data", "tools") else None
    if p.parts[:2] in (("scripts", "server"), ("scripts", "net")) or "character_sheet" in p.name or "character_stats" in p.name or "account" in p.name:
        picked.update(t for t in tests if re.search(r"server|vault|accounts|online|rollback", t.name))
    # A stage, a Skill's data or the hit shape changed: the measured audit's rows may be stale.
    if p.parts[:3] == ("scripts", "game", "stages") or p.parts[:2] in (("data", "specials"), ("data", "supers")) or p.name == "hit_shape.gd":
        picked.add(Path("tests/test_hit_look.gd"))
for t, text in tests.items():
    if any(len(n) > 4 and re.search(r"\b" + re.escape(n) + r"\b", text) for n in needles):
        picked.add(t)
for t in sorted(picked):
    print(t)
