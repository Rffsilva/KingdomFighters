#!/usr/bin/env python3
"""Writes the golden-trace scenarios (next/test/scenarios/*.json). Both Godot (tools/sim_trace.gd) and the TypeScript sim
run each one; the hashes must match tick for tick. Usage: python3 next/tools/make_scenarios.py"""
import json, os, glob
root = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
out = os.path.join(root, 'next/test/scenarios')
os.makedirs(out, exist_ok=True)
for f in glob.glob(out + '/*.json'):
    os.remove(f)
presets = sorted(os.path.basename(p)[:-5] for p in glob.glob(os.path.join(root, 'data/presets/*.tres')))
units = sorted(os.path.basename(p)[:-5] for p in glob.glob(os.path.join(root, 'data/units/*.tres')))
RACES = ['demon', 'dragonkin', 'goblin', 'orc', 'skeleton', 'troll']
GENERIC = {'grunt', 'champion', 'elite', 'fighter'}


def save(name, spec):
    spec['name'] = name
    with open(os.path.join(out, name + '.json'), 'w') as f:
        json.dump(spec, f, indent=1)


def player(p, x, y, team=0, level=None):
    d = {'kind': 'preset', 'res': 'res://data/presets/%s.tres' % p, 'pos': [x, y], 'facing': 0, 'team': team}
    if level:
        d['level'] = level
    return d


def mob(race, unit, level, x, y, variant=0, archer=False):
    return {'kind': 'soldier', 'race': race, 'unit': unit, 'level': level, 'pos': [x, y], 'facing': 4, 'variant': variant, 'archer': archer}


# A: every preset against a goblin pack (a grunt, a champion, an elite, an archer)
for i, p in enumerate(presets):
    save('class_' + p, {'seed': 100 + i, 'ticks': 1200, 'input_seed': 7 + i, 'hold': 18, 'driven': [0], 'fighters': [
        player(p, -320, 0), mob('goblin', 'grunt', 12, 280, -60), mob('goblin', 'champion', 14, 340, 40),
        mob('goblin', 'elite', 16, 400, -20), mob('goblin', 'grunt', 12, 360, 90, archer=True)]})

# B: a preset against each boss unit
n = 0
for u in units:
    race = next((r for r in RACES if u.startswith(r + '_')), None)
    if race is None:
        continue
    p = presets[n % len(presets)]
    n += 1
    save('boss_' + u, {'seed': 300 + n, 'ticks': 1500, 'input_seed': 11 + n, 'hold': 22, 'driven': [0], 'fighters': [
        player(p, -360, 0, level=30), mob(race, u, 30, 320, 0)]})

# C: two players against each other, both driven (each other's team)
for i in range(0, len(presets), 2):
    a, b = presets[i], presets[(i + 7) % len(presets)]
    save('duel_%s_vs_%s' % (a, b), {'seed': 500 + i, 'ticks': 1000, 'input_seed': 21 + i, 'hold': 15, 'driven': [0, 1], 'fighters': [
        player(a, -200, 0, team=0), player(b, 200, 0, team=1)]})

# D: a party of four against a mixed horde
horde = [mob('orc', 'grunt', 20, 300, -160), mob('troll', 'champion', 22, 380, -60), mob('skeleton', 'grunt', 20, 340, 40),
         mob('demon', 'elite', 24, 420, 120), mob('dragonkin', 'champion', 22, 460, 0), mob('goblin', 'grunt', 20, 280, 160)]
party = [player(presets[k], -380, -120 + 80 * j) for j, k in enumerate((0, 6, 10, 18))]
save('party_horde', {'seed': 901, 'ticks': 2400, 'input_seed': 5, 'hold': 16, 'driven': [0, 1, 2, 3], 'fighters': party + horde})
print(len(os.listdir(out)), 'scenarios')
