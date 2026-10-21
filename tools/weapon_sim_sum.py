#!/usr/bin/env python3
"""Adds up the REC lines of several tools/weapon_sim.gd runs (one per `part=`) and prints
each move set's duel win rate and mob pack clear time.

    python3 tools/weapon_sim_sum.py part1.txt part2.txt ...
"""
import sys

duel, clear = {}, {}
for path in sys.argv[1:]:
    for line in open(path):
        f = line.rstrip("\n").split("\t")
        if f[0] == "REC duel":
            d = duel.setdefault(f[1], [0, 0, 0])
            for k in range(3):
                d[k] += int(f[2 + k])
        elif f[0] == "REC clear":
            clear[f[1]] = int(f[2])
print("Duel win rate (weapon attacks only), mean round, mob pack clear:")
for n, (w, r, t) in sorted(duel.items(), key=lambda x: -x[1][0] / max(1, x[1][1])):
    c = clear.get(n)
    print("  %-34s %3d%%  (%d of %d)  %5.1fs   %s" % (n, 100 * w // max(1, r), w, r, t / max(1, r) / 60,
                                                    "%.1fs" % (c / 60) if c is not None else "-"))
