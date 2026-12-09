#!/bin/sh
# Re-records what the body does every tick in the Godot game (CharacterPainter._animate) for the scenarios test/anim_parity.test.ts checks:
# next/test/anim_golden/<name>.json.gz (the first 500 ticks). Run after a change to character_painter.gd's motion or art/human/rig.tres, then
# make the same change in next/src/view/fighter_motion.ts until the test passes.   sh tools/regen_anim_golden.sh [part of a name]
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d)
ls next/test/anim_golden/*.json.gz | grep "${1:-.}" | xargs -P 4 -I{} sh -c 'n=$(basename {} .json.gz); godot --headless --path . --script res://tools/sim_trace.gd -- next/test/scenarios/$n.json '"$tmp"'/$n.hash anim '"$tmp"'/$n.json > '"$tmp"'/$n.log 2>&1; grep -q "SCRIPT ERROR" '"$tmp"'/$n.log && echo FAIL $n'
python3 - "$tmp" <<'PY'
import glob, gzip, json, os, sys
for p in glob.glob(sys.argv[1] + "/*.json"):
    d = json.load(open(p)); d["rows"] = d["rows"][:500]
    with gzip.GzipFile("next/test/anim_golden/" + os.path.basename(p) + ".gz", "wb", 9, mtime=0) as f: f.write(json.dumps(d, separators=(",", ":")).encode())
PY
