#!/usr/bin/env python3
"""Finds test functions that are written but never called (so they never run).

A test file runs what its _init() calls. A `func _test_x` / `func test_x` that is
named only once in its file is dead. Usage: python3 tools/check_unused_tests.py
[tests/test_a.gd ...]. Exits 1 when it finds any."""
import re
import sys
from pathlib import Path

files = [Path(a) for a in sys.argv[1:]] or sorted(Path("tests").glob("test_*.gd"))
bad = 0
for f in files:
    text = f.read_text(encoding="utf-8")
    for m in re.finditer(r"^func (_?test\w*)\(", text, re.M):
        name = m.group(1)
        if len(re.findall(r"\b" + re.escape(name) + r"\b", text)) < 2:
            print(f"{f}: {name} is never called")
            bad += 1
print("unused tests:", bad)
sys.exit(1 if bad else 0)
