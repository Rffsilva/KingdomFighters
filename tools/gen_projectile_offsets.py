#!/usr/bin/env python3
"""Sets `projectile_offset` on every weapon from where its hand or weapon tip is drawn.

A projectile spawns `spawn_distance` from the fighter plus the weapon's `projectile_offset`
(CombatSim.spawn_distance_of), so it leaves the drawn hand or weapon tip (decided 2026-10-31).
The reach comes from `tools/projectile_offsets.gd` (median `best_fwd` over the weapon's projectile
Skills); the offset is that minus 40, rounded to 5, clamped to 0..60 (Proposed). A tiered weapon
takes its family's offset. Usage:  python3 tools/gen_projectile_offsets.py [offsets.txt]
(without a file it runs Godot for the OFFSET lines).
"""
import glob, re, subprocess, sys

BASE, STEP, LO, HI = 40, 5, 0, 60


def offset_of(reach):
    if reach < 0:
        return 0
    return max(LO, min(HI, round((reach - BASE) / STEP) * STEP))


def main():
    if len(sys.argv) > 1:
        text = open(sys.argv[1]).read()
    else:
        text = subprocess.run(["godot", "--headless", "--path", ".", "--script",
                               "res://tools/projectile_offsets.gd"], capture_output=True, text=True).stdout
    reach = {}
    for m in re.finditer(r"^OFFSET (\S+) (-?\d+) \d+", text, re.M):
        reach[m.group(1)] = int(m.group(2))
    changed = 0
    for path in sorted(glob.glob("data/weapons/*/*.tres")):
        src = open(path).read()
        if 'script_class="WeaponData"' not in src:
            continue
        wid = re.search(r'^id = &"([^"]+)"', src, re.M).group(1)
        fam = re.search(r'^family = &"([^"]+)"', src, re.M)
        key = fam.group(1) if fam else wid
        if key not in reach:
            continue
        line = "projectile_offset = %d\n" % offset_of(reach[key])
        if re.search(r"^projectile_offset = ", src, re.M):
            new = re.sub(r"^projectile_offset = .*\n", line, src, flags=re.M)
        else:
            new = re.sub(r"(^display_name = .*\n)", r"\1" + line, src, count=1, flags=re.M)
        if new != src:
            open(path, "w").write(new)
            changed += 1
    print("updated %d weapons" % changed)


main()
