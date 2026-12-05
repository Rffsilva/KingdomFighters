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

# B2: long boss fights: an endless player (huge Health, endless Mana and Super) so every phase, summon and boss clause runs
n = 0
for u in units:
    race = next((r for r in RACES if u.startswith(r + '_')), None)
    if race is None:
        continue
    p = presets[(n * 5 + 3) % len(presets)]
    n += 1
    pl = player(p, -360, 0, level=30)
    pl.update({'infinite': True, 'max_health': 1000000})
    save('long_' + u, {'seed': 700 + n, 'ticks': 4000, 'input_seed': 41 + n, 'hold': 18, 'driven': [0], 'fighters': [pl, mob(race, u, 30, 320, 0)]})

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

# E: every Special and Super, three Specials and a Super at a time, with endless Mana and Super gauge
import random
specials = sorted('res://data/specials/%s' % os.path.basename(p) for p in glob.glob(os.path.join(root, 'data/specials/*.tres')))
specials = [x for x in specials if 'projectile' not in x]
supers = sorted('res://data/supers/%s' % os.path.basename(p) for p in glob.glob(os.path.join(root, 'data/supers/*.tres')))
supers = [x for x in supers if 'projectile' not in x and 'buff' not in x]
import re as _re
def _is_action(path):
    t = open(os.path.join(root, path.replace('res://', ''))).read(400)
    m = _re.search(r'script_class="(\w+)"', t)
    return bool(m and m.group(1) == 'ActionData')
specials = [x for x in specials if _is_action(x)]
supers = [x for x in supers if _is_action(x)]
SKILL_CUTS = [8, 14, 20, 36, 52, 68, 84, 92]
mobs_by_k = [('goblin', 'champion'), ('orc', 'grunt'), ('troll', 'champion'), ('skeleton', 'elite'), ('demon', 'grunt'), ('dragonkin', 'champion')]
for k in range(max((len(specials) + 2) // 3, len(supers))):
    sp = [specials[(3 * k + j) % len(specials)] for j in range(3)]
    su = [supers[k % len(supers)]]
    p = presets[k % len(presets)]
    race, unit = mobs_by_k[k % len(mobs_by_k)]
    me = player(p, -300, 0, level=30)
    me.update({'specials': sp, 'supers': su, 'infinite': True, 'max_health': 20000})
    ally = player('cleric_last_rite_sceptre', -380, 80, level=30)
    save('skills_%03d' % k, {'seed': 1000 + k, 'ticks': 900, 'input_seed': 31 + k, 'hold': 12, 'cuts': SKILL_CUTS, 'driven': [0], 'fighters': [
        me, ally, mob(race, unit, 25, 260, -50), mob(race, 'grunt', 22, 320, 60), mob(race, 'elite', 26, 380, -10)]})

# E2: the same Skills with their trees baked in (capstones other than the default, 20 levels, a big budget)
trees = json.load(open(os.path.join(root, 'data/skill_trees.json')))['trees']
for k in range(max((len(specials) + 2) // 3, len(supers))):
    sp = [specials[(3 * k + j) % len(specials)] for j in range(3)]
    su = [supers[k % len(supers)]]
    ups = {}
    for j, path in enumerate(sp + su):
        t = trees.get(path)
        if not t:
            continue
        nodes = t['nodes']
        caps = [n['id'] for n in nodes if n.get('capstone')]
        plain = [n['id'] for n in nodes if not n.get('capstone')]
        picks = ([caps[(k + j) % len(caps)]] if caps else []) + plain
        ups[path] = picks
    p = presets[(k + 5) % len(presets)]
    race, unit = mobs_by_k[(k + 2) % len(mobs_by_k)]
    me = player(p, -300, 0, level=30)
    me.update({'specials': sp, 'supers': su, 'infinite': True, 'max_health': 20000, 'strength': 60, 'intelligence': 60, 'dexterity': 60, 'spirit': 60,
               'bake': {'level': 20, 'upgrades': ups}})
    ally = player('cleric_last_rite_sceptre', -380, 80, level=30)
    save('baked_%03d' % k, {'seed': 3000 + k, 'ticks': 900, 'input_seed': 61 + k, 'hold': 12, 'cuts': SKILL_CUTS, 'driven': [0], 'fighters': [
        me, ally, mob(race, unit, 25, 260, -50), mob(race, 'grunt', 22, 320, 60), mob(race, 'elite', 26, 380, -10)]})

# F: gear: every armor set (four pieces), uniques, weapons, combat options
sets = sorted(d for d in os.listdir(os.path.join(root, 'data/armor')) if os.path.isdir(os.path.join(root, 'data/armor', d)))
weapons = []
for d in sorted(os.listdir(os.path.join(root, 'data/weapons'))):
    f = os.path.join(root, 'data/weapons', d, d + '.tres')
    if os.path.exists(f):
        weapons.append('res://data/weapons/%s/%s.tres' % (d, d))
rnd = random.Random(42)
gi = 0
for sname in sets:
    files = sorted(glob.glob(os.path.join(root, 'data/armor', sname, '*.tres')))
    slots = {}
    for f in files:
        b = os.path.basename(f)[:-5]
        for sl in ('helm', 'gloves', 'chest', 'pants'):
            if b.endswith('_' + sl):
                slots[sl] = 'res://data/armor/%s/%s.tres' % (sname, b)
    if sname == 'bosses' or len(slots) < 4:
        # boss uniques: one piece at a time over a plain set
        for b_i, f in enumerate(files):
            b = os.path.basename(f)[:-5]
            sl = next((x for x in ('helm', 'gloves', 'chest', 'pants') if x in b), None)
            if sl is None:
                continue
            me = player(presets[gi % len(presets)], -300, 0, level=30)
            me.update({sl: 'res://data/armor/%s/%s.tres' % (sname, b), 'max_health': 20000, 'infinite': True})
            gi += 1
            save('gear_%s_%s' % (sname, b), {'seed': 2000 + gi, 'ticks': 700, 'input_seed': 41 + gi, 'hold': 14, 'driven': [0], 'fighters': [
                me, mob('goblin', 'champion', 25, 280, -40), mob('orc', 'grunt', 25, 340, 50)]})
        continue
    me = player(presets[gi % len(presets)], -300, 0, level=30)
    me.update(slots)
    me.update({'weapon': weapons[gi % len(weapons)], 'max_health': 20000, 'infinite': True, 'auto_flags': gi % 16, 'unique_pick': gi % 3, 'ender_pick': gi % 3})
    gi += 1
    save('gear_set_%s' % sname, {'seed': 2500 + gi, 'ticks': 900, 'input_seed': 51 + gi, 'hold': 14, 'driven': [0], 'fighters': [
        me, mob('troll', 'champion', 25, 280, -40), mob('skeleton', 'grunt', 25, 340, 50), mob('demon', 'elite', 25, 380, 0)]})
print(len(os.listdir(out)), 'scenarios')
