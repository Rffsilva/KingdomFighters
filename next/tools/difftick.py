#!/usr/bin/env python3
"""Shows where the TypeScript sim's state differs from Godot's at one tick: python3 next/tools/difftick.py <scenario> <tick>.
Runs tools/sim_trace.gd (full_tick) and test/golden/dump_tick.ts, then prints the first differing fields."""
import subprocess, sys, os, re
root = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
scn, tick = sys.argv[1], sys.argv[2]
path = os.path.join(root, 'next/test/scenarios', scn + '.json')
subprocess.run(['godot', '--headless', '--path', root, '--script', 'res://tools/sim_trace.gd', '--', path, '/tmp/_g.json', 'full_tick', tick, '/tmp/_g.txt'], check=True, capture_output=True)
subprocess.run(['npx', 'vite-node', 'test/golden/dump_tick.ts'], cwd=os.path.join(root, 'next'), check=True, env=dict(os.environ, SCN=path, TICK=tick, OUT='/tmp/_t.txt'))
a, b = open('/tmp/_g.txt').read(), open('/tmp/_t.txt').read()
def toks(s):
    return re.split(r'(?<=[,{}\[\]|])', s)
ta, tb = toks(a), toks(b)
shown = 0
i = j = 0
# simple positional diff on the token streams
n = 0
for x, y in zip(ta, tb):
    if x != y:
        ctx = ''.join(ta[max(0, n - 6):n])[-120:]
        which = ''.join(ta[:n]).count('"action_serial"')
        print('godot:', repr(x), ' ts:', repr(y), ' (record #%d)' % which, '\n   after:', ctx)
        shown += 1
        if shown >= int(sys.argv[3]) if len(sys.argv) > 3 else shown >= 8:
            break
    n += 1
if a == b:
    print('identical')
print('lengths', len(a), len(b))
